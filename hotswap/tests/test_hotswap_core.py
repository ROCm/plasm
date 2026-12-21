#!/usr/bin/env python3
"""CPU-only unit test of the hot-swap core (hotswap/hotswap_core.asm).

Links the core with a mock backend (hs_mock.asm) into a shared object and drives it with
ctypes: bundle validation (every rule, one planted violation each), golden registration,
staging, the commit sequence and what is published when, rollback, cell reuse, slot-table
capacity, backend failures, and a stage/commit round trip for each of the eight GPU targets.
Needs nasm, GNU ld, llvm-mc and llvm-objdump; no GPU.
"""

import ctypes
import mmap
import os
import struct
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "toolchain" / "verify"))
import kbundle

NASM = os.environ.get("NASM", "nasm")
LLVM = Path(os.environ.get("LLVM", "/opt/rocm/llvm/bin"))
OBJDUMP = str(LLVM / "llvm-objdump")
BUILD = Path(os.environ.get("HS_TEST_BUILD", ROOT / "hotswap" / "build"))
KERNEL_DIR = ROOT / "arch" / "gfx1201" / "tests" / "hotswap"
CONTRACT = 0x48530001
GPU_BASE = 0x0000_2000_0000_0000
PAGE = 4096
OPS = {1: "flush", 2: "drain", 3: "invalidate", 4: "icache", 5: "rebind", 6: "enqueue", 7: "sync", 8: "protect"}


def build_lib(tag: str, defines: tuple = ()) -> ctypes.CDLL:
    out = BUILD / tag
    out.mkdir(parents=True, exist_ok=True)
    inc = ["-I", str(ROOT / "hotswap") + "/"]
    for src in ("hotswap_core.asm", "tests/hs_mock.asm"):
        obj = out / (Path(src).stem + ".o")
        cmd = [NASM, *inc, *defines, "-Wall", "-Werror", "-w-reloc-rel", "-w-reloc-abs", "-f", "elf64"]
        subprocess.check_call([*cmd, str(ROOT / "hotswap" / src), "-o", str(obj)])
    so = out / "libhs_test.so"
    objs = [str(out / "hotswap_core.o"), str(out / "hs_mock.o")]
    subprocess.check_call(["ld", "-shared", "-Bsymbolic", "-z", "noexecstack", "-o", str(so), *objs])
    lib = ctypes.CDLL(str(so))
    i64, u64, u32, vp = ctypes.c_int64, ctypes.c_uint64, ctypes.c_uint32, ctypes.c_void_p
    for name, args in {
        "hs_init": (vp, vp), "hs_golden": (vp, u32, vp, u64), "hs_seal": (vp,), "hs_stage": (vp, u32, vp, u64),
        "hs_commit": (vp, u32, u64), "hs_rollback": (vp, u32), "hs_rollback_all": (vp,), "hs_release": (vp, u64),
        "hs_enqueue": (vp, u32, u64, u32, ctypes.c_int32), "hs_sync": (vp,),
        "hs_validate_image": (vp, vp, u64, u32, u32),
    }.items():  # fmt: skip
        getattr(lib, name).argtypes = args
        getattr(lib, name).restype = i64
    lib.hs_entry.argtypes, lib.hs_entry.restype = (vp, u32), u64
    lib.hs_image_crc.argtypes, lib.hs_image_crc.restype = (vp, u64), u32
    arr = (u64 * 400).in_dll(lib, "hs_layout")
    lib.L = {}
    i = 0
    while arr[i]:
        lib.L[ctypes.string_at(arr[i]).decode()] = i64(arr[i + 1]).value
        i += 2
    return lib


def assemble(tgt: kbundle.Target, src: Path | str, symbol: str, out: Path) -> tuple[bytes, bytes]:
    out.parent.mkdir(parents=True, exist_ok=True)
    if not isinstance(src, Path):
        text, src = src, out.with_suffix(".s")
        src.write_text(text)
    cmd = [str(LLVM / "llvm-mc"), "-triple=amdgcn-amd-amdhsa", f"-mcpu={tgt.name}", *tgt.mc_attrs, "-filetype=obj"]
    subprocess.check_call([*cmd, str(src), "-o", str(out)])
    return kbundle.elf_code_object(out.read_bytes(), symbol)


def tiny_kernel(tgt: kbundle.Target) -> str:
    extra = ".amdhsa_accum_offset 8" if tgt.rsrc3_kind == kbundle.KB_R3_ACCUM else ""
    if tgt.rsrc3_kind == kbundle.KB_R3_INST_PREF:
        extra = ".amdhsa_inst_pref_size 1"
    return f"""
        .text
        .globl k_tiny
        .p2align 8
        .type k_tiny,@function
k_tiny:
        s_nop 0
        s_endpgm
.Lend:
        .size k_tiny, .Lend-k_tiny
        .rodata
        .p2align 6
        .amdhsa_kernel k_tiny
                .amdhsa_kernarg_size 16
                .amdhsa_user_sgpr_count 2
                .amdhsa_user_sgpr_kernarg_segment_ptr 1
                .amdhsa_next_free_vgpr 8
                .amdhsa_next_free_sgpr 8
                {extra}
        .end_amdhsa_kernel
"""


def reseal(bundle: bytearray) -> bytes:
    struct.pack_into("<I", bundle, kbundle.KB_CRC_OFF, kbundle.image_crc(bytes(bundle)))
    return bytes(bundle)


class Fixture:
    """One hot-swap context on anonymous memory, with the mock backend of a target."""

    def __init__(self, lib, backend="hs_mock_backend_1", nslots=None, cells=8, cell_bytes=4 * PAGE, policy=1,
                 verifier_hash=kbundle.KB_VERIFIER_HASH, golden_bytes=64 * PAGE):  # fmt: skip
        self.lib, self.L = lib, lib.L
        self.ctx = mmap.mmap(-1, (self.L["HSX_BYTES"] + PAGE - 1) & -PAGE)
        self.ctx.write(b"\xa5" * len(self.ctx))  # hs_init must not rely on zeroed memory
        self.golden = mmap.mmap(-1, golden_bytes)
        self.stage = mmap.mmap(-1, cells * cell_bytes)
        self.cell_bytes = cell_bytes
        self.ctx_p = ctypes.addressof(ctypes.c_char.from_buffer(self.ctx))
        self.gold_cpu = ctypes.addressof(ctypes.c_char.from_buffer(self.golden))
        self.stage_cpu = ctypes.addressof(ctypes.c_char.from_buffer(self.stage))
        self.gold_gpu, self.stage_gpu = GPU_BASE, GPU_BASE + 0x1000_0000
        be = ctypes.addressof(ctypes.c_char.in_dll(lib, backend))
        self.cfg = struct.pack(
            "<QQQQQQQQQIIQ", be, self.ctx_p, self.gold_cpu, self.gold_gpu, golden_bytes, self.stage_cpu,
            self.stage_gpu, cells * cell_bytes, cell_bytes, nslots or self.L["HS_SLOT_CAP"], policy, verifier_hash,
        )  # fmt: skip
        assert len(self.cfg) == self.L["HSI_BYTES"]
        self.keep = []
        self.reset_mock()

    def reset_mock(self):
        ctypes.c_uint64.in_dll(self.lib, "hs_mock_log_len").value = 0
        ctypes.memset(ctypes.addressof(ctypes.c_char.in_dll(self.lib, "hs_mock_ret")), 0, 16 * 8)
        ctypes.c_uint64.in_dll(self.lib, "hs_mock_corrupt").value = 0

    def fail(self, op: str, status: int = -1):
        num = {v: k for k, v in OPS.items()}[op]
        (ctypes.c_int64 * 16).in_dll(self.lib, "hs_mock_ret")[num] = status

    def log(self) -> list[tuple[str, int]]:
        n = ctypes.c_uint64.in_dll(self.lib, "hs_mock_log_len").value
        raw = (ctypes.c_uint64 * (2 * n)).in_dll(self.lib, "hs_mock_log")
        ctypes.c_uint64.in_dll(self.lib, "hs_mock_log_len").value = 0
        return [(OPS[raw[2 * i]], raw[2 * i + 1]) for i in range(n)]

    def last(self) -> list[int]:
        return list((ctypes.c_int64 * 8).in_dll(self.lib, "hs_mock_last"))

    def buf(self, data: bytes):
        b = ctypes.create_string_buffer(data, len(data))
        self.keep.append(b)
        return ctypes.addressof(b), len(data)

    def init(self) -> int:
        return self.lib.hs_init(self.ctx_p, self.cfg)

    def golden_add(self, slot, data) -> int:
        return self.lib.hs_golden(self.ctx_p, slot, *self.buf(data))

    def seal(self) -> int:
        return self.lib.hs_seal(self.ctx_p)

    def stage_add(self, slot, data) -> int:
        return self.lib.hs_stage(self.ctx_p, slot, *self.buf(data))

    def commit(self, slot, image) -> int:
        return self.lib.hs_commit(self.ctx_p, slot, image)

    def validate(self, data, slot=0, kind=kbundle.KB_F_CANDIDATE) -> int:
        return self.lib.hs_validate_image(self.ctx_p, *self.buf(data), slot, kind)

    def q(self, off: int) -> int:
        return struct.unpack_from("<Q", self.ctx, off)[0]

    def d(self, off: int) -> int:
        return struct.unpack_from("<I", self.ctx, off)[0]

    def active(self) -> int:
        return self.q(self.L["HSX_ACTIVE"])

    def table(self, name: str) -> int:
        return self.ctx_p + self.L[name]

    def entry(self, slot: int) -> dict:
        p = self.lib.hs_entry(self.ctx_p, slot)
        if not p:
            return {}
        raw = ctypes.string_at(p, self.L["HSE_BYTES"])
        f = struct.unpack_from("<QQIIIIIIIBBHIIII", raw)
        keys = "va generation rsrc1 rsrc2 rsrc3 lds wg grid_mul grid_shr barrier wave flags kernarg crc cell lds_dyn"
        return dict(zip(keys.split(), f), ptr=p)

    def cell_state(self, idx: int) -> int:
        return self.d(self.L["HSX_CELLS"] + idx * self.L["HSC_BYTES"] + self.L["HSC_STATE"])

    def reg(self, slot: int, field: str) -> int:
        off = self.L["HSX_REG"] + slot * self.L["HSR_BYTES"] + self.L[field]
        return self.q(off) if field == "HSR_GOLDEN_VA" else self.d(off)

    def cell_va(self, idx: int) -> int:
        return self.stage_gpu + idx * self.cell_bytes

    def stage_mem(self, idx: int, n: int) -> bytes:
        return self.stage[idx * self.cell_bytes : idx * self.cell_bytes + n]


def main() -> None:
    lib = build_lib("cap256")
    L = lib.L
    E = {k[5:]: v for k, v in L.items() if k.startswith("HS_E_")}
    g1201 = kbundle.TARGETS["gfx1201"]

    # --- 1. the NASM and Python definitions of the bundle and of the target table agree -------------------
    for i, field in enumerate(kbundle.HDR_FIELDS):
        off = kbundle.KB_HDR_OFF + struct.calcsize("<" + kbundle.HDR_STRUCT.format[1:][: len(_fmt_prefix(i))])
        assert off == L[_NASM_NAME[field]], (field, hex(off), hex(L[_NASM_NAME[field]]))
    rows = ctypes.string_at(ctypes.addressof(ctypes.c_char.in_dll(lib, "kb_targets")), 8 * L["KBT_BYTES"])
    for t in kbundle.TARGETS.values():
        assert rows[(t.ident - 1) * 64 : t.ident * 64] == t.row(), f"kb_targets row for {t.name} differs"
    assert L["HS_SLOT_CAP"] >= 256 and L["KB_MAGIC"] == kbundle.KB_MAGIC and L["KB_GUARD_BYTES"] == 4096
    assert L["KB_VERIFIER_HASH_V1"] == kbundle.KB_VERIFIER_HASH, "kbundle.inc and kbundle.py name different rule sets"

    # --- bundles of the three test generations (gfx1201) ----------------------------------------------------
    def gen(n: int, **kw) -> bytes:
        desc, code = assemble(g1201, KERNEL_DIR / f"k_hs_gen{n}.s", f"k_hs_gen{n}", BUILD / f"k_hs_gen{n}.o")
        args = {"golden": n == 0, "generation": n, "slot": kbundle.KB_SLOT_ANY, "contract": CONTRACT, "name": f"k_hs_gen{n}",
                    "wg_size": (256, 64, 128)[n], "grid_shr": (0, 0, 2)[n]}  # fmt: skip
        args.update(kw)
        return kbundle.pack_bundle(g1201, desc, code, OBJDUMP, **args)

    g0, g1, g2 = gen(0), gen(1), gen(2)
    raw = ctypes.create_string_buffer(g1, len(g1))
    assert lib.hs_image_crc(raw, len(g1)) == kbundle.parse_header(g1)["crc"], "CRC-32C: asm != python"

    # --- 2. hs_init argument checks ---------------------------------------------------------------------------
    fx = Fixture(lib)
    assert fx.init() == 0 and fx.d(L["HSX_STATE"]) == 1 and fx.d(L["HSX_NCELLS"]) == 8
    assert fx.active() == 0, "nothing is published before hs_seal"
    for bad in (
        Fixture(lib, nslots=L["HS_SLOT_CAP"] + 1),
        Fixture(lib, cell_bytes=PAGE),
        Fixture(lib, golden_bytes=PAGE),
    ):
        assert bad.init() == E["ARG"]
    bad = Fixture(lib)
    bad.cfg = bad.cfg[:16] + struct.pack("<Q", bad.gold_cpu + 8) + bad.cfg[24:]
    assert bad.init() == E["ARG"], "unaligned golden region"
    # a backend descriptor must provide every operation except rebind and protect
    be = ctypes.string_at(ctypes.addressof(ctypes.c_char.in_dll(lib, "hs_mock_backend_1")), L["HSB_BYTES"])
    for op, ok in (("FLUSH_WRITES", False), ("DRAIN", False), ("INVALIDATE", False), ("FLUSH_ICACHE", False),
                   ("ENQUEUE", False), ("SYNC", False), ("REBIND", True), ("PROTECT", True)):  # fmt: skip
        desc = ctypes.create_string_buffer(be[: L[f"HSB_{op}"]] + bytes(8) + be[L[f"HSB_{op}"] + 8 :], len(be))
        bad = Fixture(lib)
        bad.cfg = struct.pack("<Q", ctypes.addressof(desc)) + bad.cfg[8:]
        assert bad.init() == (0 if ok else E["ARG"]), f"backend without {op}"
    assert fx.stage_add(0, g1) == E["STATE"] and fx.commit(0, 1) == E["STATE"], "not live before hs_seal"
    # hs_validate_image: the same rules without side effects; it checks its own arguments
    assert L["KB_F_GOLDEN"] == kbundle.KB_F_GOLDEN and L["KB_F_CANDIDATE"] == kbundle.KB_F_CANDIDATE
    assert fx.validate(g0, 0, kbundle.KB_F_GOLDEN) == 0
    assert fx.validate(g0, L["HS_SLOT_CAP"], kbundle.KB_F_GOLDEN) == E["SLOT"]
    assert fx.validate(g1, 0xFFFFFF) == E["SLOT"], "slot far outside the registry"
    assert fx.validate(g1, 0) == E["SLOT"], "a candidate needs the golden of its slot"
    never = Fixture(lib, golden_bytes=PAGE)
    assert never.init() == E["ARG"] and never.validate(g0, 0, kbundle.KB_F_GOLDEN) == E["STATE"]

    # --- 3. golden registration ----------------------------------------------------------------------------------
    assert fx.golden_add(0, g1) == E["FLAGS"], "a candidate is not a golden"
    va0 = fx.golden_add(0, g0)
    assert va0 == fx.gold_gpu, hex(va0)
    assert fx.golden[: len(g0)] == g0
    fill = struct.pack("<I", g1201.endpgm)
    assert fx.golden[len(g0) : 2 * PAGE] == fill * ((2 * PAGE - len(g0)) // 4), "guard is not s_endpgm"
    assert fx.golden_add(0, g0) == E["SLOT"], "one golden per slot"
    assert fx.golden_add(L["HS_SLOT_CAP"], g0) == E["SLOT"]
    va85, va255 = fx.golden_add(85, g0), fx.golden_add(L["HS_SLOT_CAP"] - 1, g0)
    assert (va85, va255) == (fx.gold_gpu + 2 * PAGE, fx.gold_gpu + 4 * PAGE), "each image: own page + guard"
    assert [op for op, _ in fx.log()] == ["flush"] * 3, "one host-write flush per installed image"
    small = Fixture(lib, golden_bytes=2 * PAGE)
    assert small.init() == 0 and small.golden_add(0, g0) > 0 and small.golden_add(1, g0) == E["NOSPACE"]
    fx.log()  # the call log is shared by every context of the library

    # --- 4. seal ------------------------------------------------------------------------------------------------------
    assert fx.seal() == 0 and fx.d(L["HSX_STATE"]) == 2
    assert [op for op, _ in fx.log()] == ["flush", "drain", "invalidate", "icache"]
    assert fx.active() == fx.table("HSX_TBL_A") and fx.q(L["HSX_EPOCH_SEQ"]) == 1
    assert fx.seal() == E["STATE"] and fx.golden_add(1, g0) == E["STATE"], "goldens are frozen after hs_seal"
    e = fx.entry(0)
    assert (e["va"], e["rsrc1"], e["rsrc2"], e["rsrc3"], e["lds"], e["wg"]) == (va0, 0xE00F0000, 0x84, 0x10, 0, 256)
    assert fx.entry(1) == {} and fx.entry(255)["va"] == va255 and fx.entry(85)["cell"] == 0xFFFFFFFF

    # --- 5. stage: written, verified, not published -----------------------------------------------------------
    img1 = fx.stage_add(0, g1)
    assert img1 == fx.cell_va(0) and fx.stage_mem(0, len(g1)) == g1 and fx.cell_state(0) == 1
    assert fx.stage_mem(0, 2 * PAGE)[len(g1) :] == fill * ((2 * PAGE - len(g1)) // 4)
    assert fx.entry(0)["va"] == va0 and fx.active() == fx.table("HSX_TBL_A"), "staging must not publish"
    assert [op for op, _ in fx.log()] == ["flush"]

    # --- 6. commit: order of the sequence, and nothing is published before its last step --------------------
    old = fx.active()
    assert fx.commit(0, img1) == 0
    assert fx.log() == [("flush", old), ("drain", old), ("invalidate", old), ("icache", old)], (
        "published too early or out of order"
    )
    assert fx.active() == fx.table("HSX_TBL_B") != old and fx.q(L["HSX_EPOCH_SEQ"]) == 2
    e = fx.entry(0)
    assert (e["va"], e["generation"], e["rsrc1"], e["rsrc2"], e["rsrc3"]) == (img1, 1, 0xE00F0005, 0x8084, 0x20)
    assert (e["lds"], e["wg"], e["grid_mul"], e["grid_shr"], e["cell"]) == (256, 64, 1, 0, 0)
    assert fx.entry(85)["va"] == va85, "other slots keep their image"
    assert fx.cell_state(0) == 2 and fx.reg(0, "HSR_COMMITS") == 1 and fx.q(L["HSX_LAST_SWAP_TSC"]) > 0
    assert fx.commit(0, img1) == 0 and fx.log() == [], "re-committing the published image is a no-op"
    assert struct.unpack_from("<Q", fx.ctx, L["HSX_TBL_A"] + L["HST_ENTRIES"])[0] == va0, "old epoch table was edited"

    # --- 7. dispatch through the published epoch: launch shape comes from the image ----------------------------
    for slot, n, grid, lds, wg in ((0, 1003, 1024, 256, 64), (85, 1003, 1024, 0, 256), (0, 1, 64, 256, 64)):
        assert lib.hs_enqueue(fx.ctx_p, slot, 0x1234000, n, -1) == 0
        entry, kernarg, grid_x, lds_bytes, barrier = fx.last()[:5]
        assert (entry, kernarg, grid_x, lds_bytes, barrier) == (fx.entry(slot)["ptr"], 0x1234000, grid, lds, 1)
    assert lib.hs_enqueue(fx.ctx_p, 0, 0, 5, 2) == 0 and fx.last()[4] == 2, "explicit barrier class"
    assert lib.hs_enqueue(fx.ctx_p, 1, 0, 5, -1) == E["EMPTY"] and lib.hs_enqueue(fx.ctx_p, 256, 0, 5, -1) == E["SLOT"]
    assert lib.hs_enqueue(fx.ctx_p, 0, 0, 0, -1) == E["LAUNCH"]
    assert lib.hs_sync(fx.ctx_p) == 0
    fx.log()

    # --- 8. second generation, pointer-only flips, release ---------------------------------------------------------
    img2 = fx.stage_add(0, g2)
    assert img2 == fx.cell_va(1) and fx.commit(0, img2) == 0
    e = fx.entry(0)
    assert (e["va"], e["rsrc1"], e["rsrc2"], e["rsrc3"], e["lds"], e["wg"], e["grid_shr"]) == (
        img2, 0xE00F0002, 0x40084, 0x30, 4096, 128, 2)  # fmt: skip
    assert fx.active() == fx.table("HSX_TBL_A") and (fx.cell_state(0), fx.cell_state(1)) == (3, 2)
    assert lib.hs_enqueue(fx.ctx_p, 0, 0, 1003, -1) == 0 and fx.last()[2:4] == [256, 4096]
    fx.log()
    assert fx.commit(0, img1) == 0, "a retired image is still resident: flip without staging"
    assert [op for op, _ in fx.log()] == ["flush", "drain", "invalidate", "icache"] and fx.entry(0)["va"] == img1
    assert lib.hs_release(fx.ctx_p, img1) == E["BUSY"] and lib.hs_release(fx.ctx_p, img2) == 0
    assert fx.commit(0, img2) == E["BADIMAGE"] and fx.entry(0)["va"] == img1, "a released image cannot be published"
    assert fx.commit(0, img1 + 4) == E["BADIMAGE"] and fx.commit(0, 0x1000) == E["BADIMAGE"]
    assert fx.commit(85, img1) == E["BADIMAGE"], "an image belongs to the slot it was staged for"
    assert fx.commit(1, img1) == E["SLOT"]

    # --- 9. rollback ----------------------------------------------------------------------------------------------------
    assert lib.hs_rollback(fx.ctx_p, 0) == 0 and fx.entry(0)["va"] == va0 and fx.reg(0, "HSR_ROLLBACKS") == 1
    assert fx.cell_state(0) == 3 and fx.reg(0, "HSR_ACTIVE_CELL") == 0xFFFFFFFF
    assert lib.hs_rollback(fx.ctx_p, 1) == E["SLOT"]
    img85 = fx.stage_add(85, g2)
    assert fx.commit(0, img1) == 0 and fx.commit(85, img85) == 0
    fx.log()
    assert lib.hs_rollback_all(fx.ctx_p) == 0
    ops = fx.log()
    assert fx.active() == fx.table("HSX_TBL_GOLDEN") and ops[0] == ("invalidate", fx.table("HSX_TBL_GOLDEN"))
    assert [op for op, _ in ops] == ["invalidate", "drain", "icache"], "instant rollback publishes before anything else"
    assert all(active == fx.table("HSX_TBL_GOLDEN") for _, active in ops)
    assert fx.entry(0)["va"] == va0 and fx.entry(85)["va"] == va85 and fx.cell_state(0) == 3
    assert fx.reg(85, "HSR_ACTIVE_CELL") == 0xFFFFFFFF and fx.d(L["HSX_TBL_GOLDEN"] + L["HST_FLAGS"]) == 1
    epoch = fx.q(L["HSX_EPOCH_SEQ"])
    assert fx.commit(0, img1) == 0 and fx.active() in (fx.table("HSX_TBL_A"), fx.table("HSX_TBL_B"))
    assert fx.q(L["HSX_EPOCH_SEQ"]) == epoch + 1 and fx.entry(0)["va"] == img1 and fx.entry(85)["va"] == va85
    assert fx.q(L["HSX_TBL_GOLDEN"] + L["HST_ENTRIES"]) == va0, "the golden table never changes"
    fx.fail("drain")
    assert lib.hs_rollback_all(fx.ctx_p) == E["DRAIN"] and fx.active() == fx.table("HSX_TBL_GOLDEN"), (
        "a rollback is published even when the queue does not drain"
    )
    fx.reset_mock()
    assert fx.commit(0, img1) == 0 and fx.entry(0)["va"] == img1
    fx.fail("icache")
    assert lib.hs_rollback_all(fx.ctx_p) == E["ICACHE"] and fx.active() == fx.table("HSX_TBL_GOLDEN"), (
        "a rollback is published even when the cache invalidate does not complete"
    )
    fx.reset_mock()

    # --- 10. every validation rule, one planted violation each; nothing is published ----------------------------
    def mut(base: bytes, off: int, fmt: str, value, seal: bool = True) -> bytes:
        b = bytearray(base)
        struct.pack_into(fmt, b, off, value)
        return reseal(b) if seal else bytes(b)

    K = L
    flags1 = kbundle.parse_header(g1)["flags"]
    cases = [
        ("MAGIC", mut(g1, K["KB_MAGIC_OFF"], "<I", 0x12345678)),
        ("ABI", mut(g1, K["KB_ABI"], "<H", 2)),
        ("ABI", mut(g1, K["KB_HDR_SIZE"], "<H", 128)),
        ("TARGET", mut(g1, K["KB_TARGET"], "<H", 2)),
        ("TARGET", mut(g1, K["KB_WAVE"], "<B", 64)),
        ("TARGET", mut(g1, K["KB_QUEUE"], "<B", 2)),
        ("FLAGS", mut(g1, K["KB_FLAGS"], "<I", flags1 | 0x100)),
        ("FLAGS", mut(g1, K["KB_FLAGS"], "<I", flags1 | kbundle.KB_F_GOLDEN)),
        ("FLAGS", mut(g1, K["KB_FLAGS"], "<I", flags1 | kbundle.KB_F_NONCANONICAL)),
        ("FLAGS", mut(g1, K["KB_RSVD"], "<I", 1)),
        ("UNVERIFIED", mut(g1, K["KB_FLAGS"], "<I", flags1 & ~kbundle.KB_F_VERIFIED)),
        ("UNVERIFIED", mut(g1, K["KB_VERIFIER_HASH"], "<Q", 0x1111)),
        ("GENERATION", mut(g1, K["KB_GENERATION"], "<Q", 0)),
        ("SIZE", mut(g1, K["KB_BUNDLE_BYTES"], "<I", len(g1) + 4)),
        ("SIZE", mut(g1, K["KB_CODE_BYTES"], "<I", len(g1) - 256 - 4)),
        ("SIZE", mut(g1, K["KB_GUARD"], "<I", 0)),
        ("SIZE", mut(g1, K["KB_GUARD"], "<I", 4100)),
        ("SIZE", g1[:200]),
        ("DESC", mut(g1, 0x10, "<q", 64)),
        ("DESC", mut(g1, K["KB_LDS_BYTES"], "<I", 512)),
        ("DESC", mut(g1, K["KB_SCRATCH_BYTES"], "<I", 16)),
        ("DESC", mut(g1, K["KB_RSRC1"], "<I", 0xE00F0006)),
        ("DESC", mut(g1, K["KB_RSRC3"], "<I", 0x30)),
        ("DESC", mut(g1, K["KB_RSRC2"], "<I", 0x84)),  # LDS not folded in
        ("TARGET", mut(mut(g1, 0x38, "<H", 0x0008, seal=False), K["KB_KCP"], "<H", 0x0008)),  # wave64 properties
        ("RSRC3", mut(g1, K["KB_RSRC3_KIND"], "<B", 2)),
        ("RSRC3", mut(mut(g1, 0x2C, "<I", 0x1010, seal=False), K["KB_RSRC3"], "<I", 0x1010)),
        ("REGS", mut(g1, K["KB_VGPRS"], "<H", 49)),
        ("REGS", mut(g1, K["KB_VGPRS"], "<H", 0)),
        ("REGS", mut(g1, K["KB_SGPRS"], "<H", 107)),
        (
            "LDS",
            mut(
                mut(mut(g1, 0x00, "<I", 65537, seal=False), K["KB_LDS_BYTES"], "<I", 65537, seal=False),
                K["KB_RSRC2"],
                "<I",
                0x408084,
            ),
        ),  # 129 LDS units: consistent, but past the 64 KiB limit
        ("LDS", mut(g1, K["KB_LDS_DYN_MAX"], "<I", 128)),
        ("LAUNCH", mut(g1, K["KB_WG_SIZE"], "<I", 48)),
        ("LAUNCH", mut(g1, K["KB_WG_SIZE"], "<I", 2048)),
        ("LAUNCH", mut(g1, K["KB_GRID_MUL"], "<I", 0)),
        ("LAUNCH", mut(g1, K["KB_GRID_SHR"], "<I", 32)),
        ("LAUNCH", mut(g1, K["KB_BARRIER"], "<B", 3)),
        ("SLOT", mut(g1, K["KB_SLOT"], "<I", 7)),
        ("CONTRACT", mut(g1, K["KB_CONTRACT"], "<I", CONTRACT + 1)),
        ("PINNED", mut(mut(g1, 0x30, "<I", 0xE01F0005, seal=False), K["KB_RSRC1"], "<I", 0xE01F0005)),  # PRIV
        ("PINNED", mut(mut(g1, 0x34, "<I", 0xC4, seal=False), K["KB_RSRC2"], "<I", 0x80C4)),  # TRAP_PRESENT
        ("PINNED", mut(mut(g1, 0x08, "<I", 24, seal=False), K["KB_KERNARG_BYTES"], "<I", 24)),
        ("CRC", mut(g1, 0x104, "<I", 0xDEADBEEF, seal=False)),
        ("CRC", mut(g1, K["KB_CRC"], "<I", 0, seal=False)),
    ]
    published = fx.active()
    snapshot = bytes(fx.ctx[L["HSX_TBL_GOLDEN"] :])
    rejects = fx.q(L["HSX_STAT_REJECTS"])
    for want, data in cases:
        got = fx.stage_add(0, data)
        assert got == E[want], f"planted {want}: got {got}"
        assert fx.validate(data) == E[want]
    assert fx.q(L["HSX_STAT_REJECTS"]) == rejects + len(cases) and fx.reg(0, "HSR_REJECTS") >= len(cases)
    assert fx.active() == published and bytes(fx.ctx[L["HSX_TBL_GOLDEN"] :]) == snapshot, (
        "a rejected image changed state"
    )
    assert fx.log() == [], "a rejected image reached the backend"
    assert fx.validate(g1) == 0 and fx.validate(g0, kind=kbundle.KB_F_GOLDEN) == 0
    assert fx.validate(g0) == E["FLAGS"] and fx.validate(g1, kind=kbundle.KB_F_GOLDEN) == E["FLAGS"]
    assert fx.validate(mut(g1, K["KB_SLOT"], "<I", 0)) == 0, "a bundle built for exactly this slot"
    # policy: the receipt is required unless the host turns that off; any rule set when no hash is pinned
    lax = Fixture(lib, policy=0)
    assert lax.init() == 0 and lax.golden_add(0, g0) > 0 and lax.seal() == 0
    assert lax.stage_add(0, mut(g1, K["KB_FLAGS"], "<I", flags1 & ~kbundle.KB_F_VERIFIED)) > 0
    anyset = Fixture(lib, verifier_hash=0)
    assert anyset.init() == 0 and anyset.golden_add(0, g0) > 0 and anyset.seal() == 0
    assert anyset.stage_add(0, mut(g1, K["KB_VERIFIER_HASH"], "<Q", 0x1111)) > 0
    # a backend that cannot program RSRC3 per image accepts only the value its runtime programs at init
    legacy = Fixture(lib, backend="hs_mock_backend_legacy_1")
    assert legacy.init() == 0 and legacy.golden_add(0, g0) > 0 and legacy.seal() == 0
    assert legacy.stage_add(0, g1) == E["RSRC3"] and legacy.stage_add(0, gen(1, generation=5)) == E["RSRC3"]
    same_r3 = bytearray(g1)
    struct.pack_into("<I", same_r3, 0x2C, 0x10)
    struct.pack_into("<I", same_r3, K["KB_RSRC3"], 0x10)
    assert legacy.stage_add(0, reseal(same_r3)) > 0

    # --- 11. backend failures: the swap is refused and the published epoch stays --------------------------------
    fb = Fixture(lib, backend="hs_mock_backend_full", cells=4)
    assert fb.init() == 0 and fb.golden_add(0, g0) > 0
    fb.log()
    fb.fail("protect")
    assert fb.seal() == E["BACKEND"] and fb.active() == 0
    fb.reset_mock()
    assert fb.seal() == 0 and [op for op, _ in fb.log()] == ["protect", "flush", "drain", "invalidate", "icache"]
    assert fb.last()[7] == fb.gold_gpu
    img = fb.stage_add(0, g1)
    fb.log()
    for op, err in (("drain", "DRAIN"), ("icache", "ICACHE"), ("rebind", "REBIND")):
        fb.fail(op)
        before = fb.active()
        assert fb.commit(0, img) == E[err] and fb.active() == before and fb.entry(0)["generation"] == 0
        assert fb.cell_state(0) == 1 and fb.q(L["HSX_EPOCH_SEQ"]) == 1
        fb.reset_mock()
    old = fb.active()
    assert fb.commit(0, img) == 0
    assert fb.log() == [("flush", old), ("drain", old), ("invalidate", old), ("icache", old), ("rebind", old)]
    assert fb.last()[5:7] == [old, fb.active()], "rebind sees the published table and the one about to be published"
    # a torn write (the GPU-visible copy differs from the source) is caught by the read-back
    ctypes.c_uint64.in_dll(lib, "hs_mock_corrupt").value = fb.stage_cpu + 1 * fb.cell_bytes + 0x108
    assert fb.stage_add(0, g2) == E["READBACK"] and fb.cell_state(1) == 0, "a torn image must not become resident"
    img_b = fb.stage_add(0, g2)
    assert img_b == fb.cell_va(1), "the cell of the torn image is free again"

    # --- 12. staging arena: exhaustion, release, an address is reused as late as possible -------------------------
    imgs = [fb.stage_add(0, gen(1, generation=10 + i)) for i in range(3)]
    assert imgs[:2] == [fb.cell_va(2), fb.cell_va(3)] and imgs[2] == E["NOSPACE"]
    assert lib.hs_release(fb.ctx_p, fb.cell_va(1)) == 0 and lib.hs_release(fb.ctx_p, fb.cell_va(3)) == 0
    assert lib.hs_release(fb.ctx_p, fb.cell_va(3)) == E["BADIMAGE"], "double release"
    assert fb.stage_add(0, g2) == fb.cell_va(1) and fb.stage_add(0, g2) == fb.cell_va(3)
    big = gen(2, generation=3)
    tiny_cells = Fixture(lib, cell_bytes=2 * PAGE)
    assert tiny_cells.init() == 0 and tiny_cells.golden_add(0, g0) > 0 and tiny_cells.seal() == 0
    assert tiny_cells.stage_add(0, big) > 0
    huge = bytearray(big + b"\0" * 2 * PAGE)  # code longer than one page: image + guard no longer fits a 2-page cell
    huge[256 + len(big) - 256 - 4 : 256 + len(big) - 256] = b"\0\0\x80\xbf"
    struct.pack_into("<II", huge, K["KB_BUNDLE_BYTES"], len(huge), len(huge) - 256)
    assert tiny_cells.stage_add(0, reseal(huge)) == E["TOOBIG"]

    # --- 13. capacity is a build parameter; all eight targets go through the same core ---------------------------
    lib512 = build_lib("cap512", ("-DHS_SLOT_CAP=512", "-DHS_CELL_CAP=16"))
    f512 = Fixture(lib512, cells=32)
    assert f512.init() == 0 and f512.d(lib512.L["HSX_NCELLS"]) == 16, "cells are capped at HS_CELL_CAP"
    assert f512.golden_add(511, g0) > 0 and f512.seal() == 0
    i511 = f512.stage_add(511, g1)
    assert f512.commit(511, i511) == 0 and f512.entry(511)["va"] == i511 and f512.entry(510) == {}
    for t in kbundle.TARGETS.values():
        desc, code = assemble(t, tiny_kernel(t), "k_tiny", BUILD / f"k_tiny_{t.name}.o")
        common = {"slot": 3, "contract": 7, "wg_size": 4 * t.wave, "name": f"k_tiny_{t.name}"}
        gold = kbundle.pack_bundle(t, desc, code, OBJDUMP, golden=True, generation=0, **common)
        cand = kbundle.pack_bundle(t, desc, code, OBJDUMP, golden=False, generation=1, **common)
        for backend in (f"hs_mock_backend_{t.ident}", f"hs_mock_backend_legacy_{t.ident}"):
            ft = Fixture(lib, backend=backend)
            assert ft.init() == 0 and ft.golden_add(3, gold) > 0 and ft.seal() == 0, t.name
            image = ft.stage_add(3, cand)
            assert image > 0 and ft.commit(3, image) == 0 and ft.entry(3)["generation"] == 1, (t.name, image)
            assert ft.entry(3)["wave"] == t.wave and ft.stage_mem(0, 2 * PAGE)[-4:] == struct.pack("<I", t.endpgm)
            other = g1 if t.name != "gfx1201" else None
            if other:
                assert ft.stage_add(3, other) == E["TARGET"], f"{t.name} accepted a gfx1201 image"
        assert Fixture(lib).init() == 0
        f1201 = Fixture(lib)
        assert f1201.init() == 0 and f1201.golden_add(0, g0) > 0 and f1201.seal() == 0
        if t.name != "gfx1201":
            assert f1201.stage_add(0, cand) == E["TARGET"], f"gfx1201 accepted a {t.name} image"

    # --- 14. every backend operation was called with a 16-byte aligned stack (SysV), on every path above ---------
    for name, each in (("default", lib), ("512 slots", lib512)):
        bad_ops = ctypes.c_uint64.in_dll(each, "hs_mock_misaligned").value
        assert not bad_ops, (
            f"{name}: misaligned stack in backend operations {[OPS[i] for i in OPS if bad_ops >> i & 1]}"
        )

    print(f"hot-swap core unit test PASS ({len(cases)} planted violations rejected, 8 targets, "
          f"{L['HS_SLOT_CAP']} and 512 slot tables)")  # fmt: skip


_NASM_NAME = {
    "magic": "KB_MAGIC_OFF", "abi": "KB_ABI", "hdr_bytes": "KB_HDR_SIZE", "target": "KB_TARGET", "wave": "KB_WAVE", "queue": "KB_QUEUE",
    "flags": "KB_FLAGS", "generation": "KB_GENERATION", "slot": "KB_SLOT", "contract": "KB_CONTRACT",
    "bundle_bytes": "KB_BUNDLE_BYTES", "code_bytes": "KB_CODE_BYTES", "rsrc1": "KB_RSRC1", "rsrc2": "KB_RSRC2", "rsrc3": "KB_RSRC3",
    "kcp": "KB_KCP", "rsrc3_kind": "KB_RSRC3_KIND", "barrier": "KB_BARRIER", "vgprs": "KB_VGPRS", "sgprs": "KB_SGPRS",
    "agprs": "KB_AGPRS", "user_sgprs": "KB_USER_SGPRS", "lds_bytes": "KB_LDS_BYTES", "lds_dyn_max": "KB_LDS_DYN_MAX",
    "scratch_bytes": "KB_SCRATCH_BYTES", "kernarg_bytes": "KB_KERNARG_BYTES", "wg_size": "KB_WG_SIZE", "grid_mul": "KB_GRID_MUL",
    "grid_shr": "KB_GRID_SHR", "guard": "KB_GUARD", "isa_hash": "KB_ISA_HASH", "verifier_hash": "KB_VERIFIER_HASH",
    "source_hash": "KB_SOURCE_HASH", "name": "KB_NAME", "rsvd": "KB_RSVD", "crc": "KB_CRC",
}  # fmt: skip


def _fmt_prefix(n: int) -> str:
    """struct format characters of the first n header fields ("64s" counts as one field)."""
    out, fields, fmt = "", 0, kbundle.HDR_STRUCT.format[1:]
    i = 0
    while fields < n:
        j = i
        while fmt[j].isdigit():
            j += 1
        out += fmt[i : j + 1]
        i = j + 1
        fields += 1
    return out


if __name__ == "__main__":
    main()
