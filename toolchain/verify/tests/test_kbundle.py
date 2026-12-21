#!/usr/bin/env python3
"""Tests of toolchain/verify/kbundle.py: target table, packing, the static gate, the sealed image.

CPU-only; needs llvm-mc and llvm-objdump (LLVM=<dir>, default /opt/rocm/llvm/bin).
  * the per-target facts (register granules, RSRC3 field, kernel_code_properties, s_endpgm)
    agree with what llvm-mc emits for each of the eight -mcpu values
  * a kernel packs and checks for every target
  * every rule of the static gate rejects a planted violation
  * a sealed image that was changed afterwards no longer checks
"""

import os
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "toolchain" / "verify"))
import kbundle
from kbundle import BundleError

LLVM = Path(os.environ.get("LLVM", "/opt/rocm/llvm/bin"))
OBJDUMP = str(LLVM / "llvm-objdump")
TMP = Path(tempfile.mkdtemp(prefix="kbundle-test-"))


def kernel_source(tgt, body="s_nop 0", vgprs=8, sgprs=8, lds=0, extra=""):
    if tgt.rsrc3_kind == kbundle.KB_R3_ACCUM:
        extra += f"\n .amdhsa_accum_offset {min(256, max(4, (vgprs + 3) & ~3))}"
    return f"""
        .text
        .globl k
        .p2align 8
        .type k,@function
k:
        {body}
        s_endpgm
.Lend:
        .size k, .Lend-k
        .rodata
        .p2align 6
        .amdhsa_kernel k
         .amdhsa_group_segment_fixed_size {lds}
         .amdhsa_kernarg_size 16
         .amdhsa_user_sgpr_count 2
         .amdhsa_user_sgpr_kernarg_segment_ptr 1
         .amdhsa_next_free_vgpr {vgprs}
         .amdhsa_next_free_sgpr {sgprs}
         {extra}
        .end_amdhsa_kernel
"""


def assemble(tgt, source, raw_tail=b""):
    src, obj = TMP / "k.s", TMP / "k.o"
    src.write_text(source)
    cmd = [str(LLVM / "llvm-mc"), "-triple=amdgcn-amd-amdhsa", f"-mcpu={tgt.name}", *tgt.mc_attrs, "-filetype=obj"]
    subprocess.run([*cmd, str(src), "-o", str(obj)], check=True, capture_output=True)
    desc, code = kbundle.elf_code_object(obj.read_bytes(), "k")
    return desc, code + raw_tail


def pack(tgt, desc, code, **kw):
    args = {"golden": False, "generation": 1, "slot": kbundle.KB_SLOT_ANY, "contract": 1, "wg_size": 4 * tgt.wave}
    args.update(kw)
    return kbundle.pack_bundle(tgt, desc, code, OBJDUMP, **args)


def rejects(what, needle, fn):
    try:
        fn()
    except BundleError as exc:
        assert needle in str(exc), f"{what}: rejected for another reason: {exc}"
        return 1
    raise AssertionError(f"{what}: was accepted")


def main():
    checks = 0
    # --- 1. target facts against llvm-mc ------------------------------------------------------------------
    for tgt in kbundle.TARGETS.values():
        cdna = tgt.rsrc3_kind == kbundle.KB_R3_ACCUM
        for vg in (1, 8, 9, 16, 17, 41, 48, 64, 128, 256):
            desc, _code = assemble(tgt, kernel_source(tgt, vgprs=vg))
            d = kbundle.parse_descriptor(desc + bytes(196))
            got = kbundle.allocated_vgprs(tgt, d["rsrc1"])
            want = -(-vg // tgt.vgpr_granule) * tgt.vgpr_granule
            assert got == want, f"{tgt.name}: {vg} VGPRs -> RSRC1 0x{d['rsrc1']:08x} allocates {got}, expected {want}"
            assert d["kcp"] == tgt.kcp, f"{tgt.name}: kernel_code_properties 0x{d['kcp']:04x}"
            assert bool(d["kcp"] & kbundle.KD_KCP_WAVE32) == (tgt.wave == 32), tgt.name
            assert d["rsrc3"] & ~tgt.rsrc3_mask == 0, f"{tgt.name}: RSRC3 0x{d['rsrc3']:x} outside the mask"
            assert cdna or d["rsrc3"] == 0, f"{tgt.name}: RSRC3 0x{d['rsrc3']:x} without a directive"
            checks += 1
        if tgt.rsrc3_kind == kbundle.KB_R3_INST_PREF:
            top = tgt.rsrc3_mask >> 4
            desc, _ = assemble(tgt, kernel_source(tgt, extra=f".amdhsa_inst_pref_size {top}"))
            assert kbundle.parse_descriptor(desc + bytes(196))["rsrc3"] == tgt.rsrc3_mask, tgt.name
            desc, _ = assemble(tgt, kernel_source(tgt, extra=".amdhsa_inst_pref_size 1"))
            assert kbundle.parse_descriptor(desc + bytes(196))["rsrc3"] == tgt.rsrc3_legacy == 0x10, tgt.name
        _desc, code = assemble(tgt, kernel_source(tgt))
        assert struct.unpack("<I", code[-4:])[0] == tgt.endpgm, f"{tgt.name}: s_endpgm encoding"
        desc, code = assemble(tgt, kernel_source(tgt, lds=1024))
        hdr = kbundle.parse_header(pack(tgt, desc, code))
        want_rsrc2 = kbundle.parse_descriptor(desc + bytes(196))["rsrc2"] | (
            (2 << 15) if tgt.queue == kbundle.KB_Q_PM4 else 0
        )
        assert hdr["rsrc2"] == want_rsrc2 and hdr["lds_bytes"] == 1024, f"{tgt.name}: rsrc2 0x{hdr['rsrc2']:x}"

        # --- 2. pack + check round trip -----------------------------------------------------------------------
        for golden in (True, False):
            b = pack(tgt, desc, code, golden=golden, generation=0 if golden else 3, slot=5, name=f"t_{tgt.name}")
            hdr = kbundle.check_bundle(b, OBJDUMP, tgt.name)
            assert hdr["flags"] == (kbundle.KB_F_GOLDEN if golden else kbundle.KB_F_CANDIDATE) | kbundle.KB_F_VERIFIED
            assert (hdr["target"], hdr["wave"], hdr["slot"], hdr["name"]) == (tgt.ident, tgt.wave, 5, f"t_{tgt.name}")
            assert len(b) == 256 + len(code) and b[:16] == desc[:16] and b[256:] == code
            checks += 1
        other = next(t for t in kbundle.TARGETS.values() if t.wave != tgt.wave or t.endpgm != tgt.endpgm)
        checks += rejects(
            f"{tgt.name} image checked as {other.name}",
            "expected",
            lambda b=b, o=other: kbundle.check_bundle(b, OBJDUMP, o.name),
        )

    # --- 3. the static gate (gfx1201) --------------------------------------------------------------------------
    g = kbundle.TARGETS["gfx1201"]

    def gate(what, needle, body, raw_tail=b"", **kw):
        src_kw = {k: kw.pop(k) for k in ("vgprs", "lds") if k in kw}
        desc, code = assemble(g, kernel_source(g, body, **src_kw), raw_tail)
        return rejects(what, needle, lambda: pack(g, desc, code, **kw))

    for op in ("s_setpc_b64 s[2:3]", "s_swappc_b64 s[2:3], s[4:5]", "s_sethalt 1", "s_trap 2", "s_icache_inv",
               "s_rfe_b64 s[2:3]", "v_movreld_b32 v0, v1", "s_sendmsg sendmsg(MSG_INTERRUPT)",
               "s_setreg_b32 hwreg(HW_REG_MODE), s2", "s_setkill 1"):  # fmt: skip
        checks += gate(op, "is not allowed", op)
    checks += gate("write to a trap-handler register", "trap-handler register", "s_mov_b32 ttmp4, s2")
    checks += gate("branch out of the image", "which is not an instruction", "s_branch 100")
    checks += gate("branch into the middle of an instruction", "which is not an instruction",
                   "s_branch 1\n s_mov_b32 s2, 0x12345678")  # fmt: skip
    checks += rejects("register above the declared count", "uses v20",
                      lambda: pack(g, *assemble(g, kernel_source(g, "v_mov_b32 v20, v1", vgprs=24)), vgprs=8))  # fmt: skip
    checks += rejects("more VGPRs declared than RSRC1 allocates", "RSRC1 allocates 8",
                      lambda: pack(g, *assemble(g, kernel_source(g, vgprs=8)), vgprs=40))  # fmt: skip
    checks += gate("LDS instruction without an LDS allocation", "needs LDS", "ds_store_b32 v1, v2")
    checks += gate(
        "LDS offset past the allocation", "reaches past the 512-byte LDS", "ds_load_b32 v1, v2 offset:510", lds=512
    )
    checks += gate(
        "stream that does not end with s_endpgm",
        "must end with s_endpgm",
        "s_nop 0",
        raw_tail=struct.pack("<I", 0xBF800000),
    )
    checks += gate("raw word in the code", "not gfx1201 instructions", ".long 0xdeadbeef")
    checks += rejects("workgroup size that is not whole waves", "workgroup size",
                      lambda: pack(g, *assemble(g, kernel_source(g)), wg_size=48))  # fmt: skip
    # legal neighbours of the rules above still pack
    for body, kw in (("ds_bpermute_b32 v1, v2, v3", {}), ("ds_load_b32 v1, v2 offset:508", {"lds": 512}),
                     ("s_mov_b32 s2, ttmp9", {}), ("s_branch 0", {}), ("s_cmp_eq_u32 ttmp9, s2", {})):  # fmt: skip
        pack(g, *assemble(g, kernel_source(g, body, **kw)))
        checks += 1
    # a reviewed non-canonical encoding: a golden may carry it (flagged), a candidate may not
    desc, code = assemble(g, kernel_source(g, vgprs=56))
    odd = struct.pack("<2I", 0xD7690030, 0x02025328) + code
    hdr = kbundle.parse_header(pack(g, desc, odd, golden=True, generation=0))
    assert hdr["flags"] & kbundle.KB_F_NONCANONICAL
    checks += rejects("candidate with a non-canonical encoding", "not gfx1201 instructions", lambda: pack(g, desc, odd))

    # --- 4. a sealed image that changed no longer checks --------------------------------------------------------
    good = pack(g, *assemble(g, kernel_source(g, "v_mov_b32 v1, v0")))
    for what, off, needle in (("code byte", 0x100, "CRC mismatch"), ("descriptor byte", 0x30, "CRC mismatch"),
                              ("header byte", 0x90, "CRC mismatch")):  # fmt: skip
        bad = bytearray(good)
        bad[off] ^= 0x40
        checks += rejects(f"changed {what}", needle, lambda bad=bad: kbundle.check_bundle(bytes(bad), OBJDUMP))
    resealed = bytearray(good)
    struct.pack_into("<I", resealed, 0x104, 0xDEADBEEF)  # a raw word under a fresh seal: the decode catches it
    struct.pack_into("<I", resealed, kbundle.KB_CRC_OFF, kbundle.image_crc(bytes(resealed)))
    checks += rejects(
        "raw word under a valid seal",
        "not gfx1201 instructions",
        lambda: kbundle.check_bundle(bytes(resealed), OBJDUMP),
    )
    checks += rejects("truncated image", "bundle is", lambda: kbundle.check_bundle(good[:200], OBJDUMP))

    # --- 5. command line ---------------------------------------------------------------------------------------------
    tool = [sys.executable, "-B", str(ROOT / "toolchain" / "verify" / "kbundle.py"), "--objdump", OBJDUMP]
    assemble(g, kernel_source(g, "v_mov_b32 v1, v0"))
    out = TMP / "k.kbn"
    subprocess.run([*tool, "pack", "--target", "gfx1201", "--elf", str(TMP / "k.o"), "--symbol", "k", "--golden",
                    "--wg-size", "64", "-o", str(out)], check=True, capture_output=True)  # fmt: skip
    r = subprocess.run([*tool, "check", str(out), "--target", "gfx1201"], capture_output=True, text=True, check=False)
    assert r.returncode == 0 and "KBUNDLE CHECK PASS" in r.stdout, r.stdout + r.stderr
    r = subprocess.run([*tool, "check", str(out), "--target", "gfx950"], capture_output=True, text=True, check=False)
    assert r.returncode == 1 and "KBUNDLE FAIL" in r.stderr
    assert "magic" in subprocess.run([*tool, "dump", str(out)], capture_output=True, text=True, check=True).stdout
    legacy = TMP / "legacy.bin"  # a legacy blob (descriptor, zero padding, code) packs too
    legacy.write_bytes(out.read_bytes()[:64] + bytes(192) + out.read_bytes()[256:])
    subprocess.run([*tool, "pack", "--target", "gfx1201", "--blob", str(legacy), "--golden", "--wg-size", "64",
                    "-o", str(TMP / "legacy.kbn")], check=True, capture_output=True)  # fmt: skip
    assert (TMP / "legacy.kbn").read_bytes()[256:] == out.read_bytes()[256:]
    checks += 4
    print(f"kbundle.py test PASS ({checks} checks, {len(kbundle.TARGETS)} targets against llvm-mc)")


if __name__ == "__main__":
    main()
