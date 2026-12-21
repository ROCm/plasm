#!/usr/bin/env python3
"""kbundle.py - build, statically check and seal Plasm kernel bundles (all eight GPU targets).

A kernel bundle is one immutable, self-describing code object (layout: hotswap/kbundle.inc):

    +0x000  64-byte HSA kernel descriptor (the target's native launch descriptor)
    +0x040  192-byte bundle header, sealed by a CRC-32C over the whole bundle
    +0x100  machine code

    kbundle.py pack  --target gfx1201 --elf k.o --symbol k_name [options] -o k.kbn
    kbundle.py pack  --target gfx1201 --blob k.bin [options] -o k.kbn     (legacy descriptor|pad|code blob)
    kbundle.py check k.kbn [--target gfx1201]
    kbundle.py dump  k.kbn

`pack` runs the static gate before it sets the VERIFIED flag and seals the image, so a
bundle that carries the flag has passed these rules (rule set KB_RULESET):

  * every code word decodes with llvm-objdump for the target (toolchain/verify/amdgpu.py);
    a candidate may not rely on any non-canonical encoding
  * the stream ends with s_endpgm
  * no instruction that leaves the image, changes privileged state or addresses registers
    indirectly, and no write to a trap-handler register
  * every branch lands on an instruction boundary inside the image
  * no vector or scalar register above what the header declares; the header declares no
    more than the descriptor allocates
  * LDS instructions only with an LDS allocation, constant LDS offsets inside it
  * descriptor and header agree, and both fit the target (wave size, RSRC1/2/3, limits)

This is a floor, not a proof: it does not show termination, memory safety or wait
correctness. It needs python3 and llvm-objdump; nothing here runs on a GPU.
"""

import argparse
import hashlib
import re
import struct
import sys
from dataclasses import dataclass
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import amdgpu

KB_MAGIC = 0x424B4C50
KB_ABI_VERSION = 1
KB_HDR_OFF = 64
KB_HDR_BYTES = 192
KB_CODE_OFF = 256
KB_GUARD_BYTES = 4096
KB_SLOT_ANY = 0xFFFFFFFF
KB_NAME_BYTES = 64

KB_F_GOLDEN = 1
KB_F_CANDIDATE = 2
KB_F_VERIFIED = 4
KB_F_NONCANONICAL = 8
KB_F_KNOWN = 0xF

KB_Q_PM4, KB_Q_AQL = 1, 2
KB_R3_ZERO, KB_R3_INST_PREF, KB_R3_ACCUM = 0, 1, 2
KB_FLUSH_NONE, KB_FLUSH_HDP = 0, 1

KD_KCP_KERNARG_PTR = 0x0008
KD_KCP_WAVE32 = 0x0400

# The static rule set a VERIFIED bundle has passed. Change the string whenever a rule changes.
KB_RULESET = "plasm-kbundle-static-gate/1"

# Header after the descriptor: see hotswap/kbundle.inc for the meaning of every field.
HDR_STRUCT = struct.Struct("<IHHHBBIQIIIIIIIHBBHHHHIIIIIIIIQQQ64sII")
HDR_FIELDS = [
    "magic",
    "abi",
    "hdr_bytes",
    "target",
    "wave",
    "queue",
    "flags",
    "generation",
    "slot",
    "contract",
    "bundle_bytes",
    "code_bytes",
    "rsrc1",
    "rsrc2",
    "rsrc3",
    "kcp",
    "rsrc3_kind",
    "barrier",
    "vgprs",
    "sgprs",
    "agprs",
    "user_sgprs",
    "lds_bytes",
    "lds_dyn_max",
    "scratch_bytes",
    "kernarg_bytes",
    "wg_size",
    "grid_mul",
    "grid_shr",
    "guard",
    "isa_hash",
    "verifier_hash",
    "source_hash",
    "name",
    "rsvd",
    "crc",
]
assert HDR_STRUCT.size == KB_HDR_BYTES, HDR_STRUCT.size
KB_CRC_OFF = KB_HDR_OFF + KB_HDR_BYTES - 4


@dataclass(frozen=True)
class Target:
    """Per-target facts; mirrors KB_TARGET_ROW in hotswap/kbundle.inc."""

    ident: int
    name: str
    wave: int
    queue: int
    gfx_version: int
    vgpr_max: int
    sgpr_max: int
    vgpr_granule: int
    sgpr_granule: int
    rsrc3_kind: int
    flush: int
    rsrc3_mask: int
    rsrc3_legacy: int
    kcp: int
    lds_max: int
    endpgm: int
    mc_attrs: tuple = ()
    rsrc1_counts: int = 0x3FF
    lds_unit_log2: int = 9
    lds_field_shift: int = 15
    lds_field_mask: int = 0x1FF
    wg_max: int = 1024

    def row(self) -> bytes:
        """The 64-byte row hotswap/kbundle.inc emits for this target."""
        return struct.pack(
            "<HBBIHHBBBBIIIHBBIIII16s",
            self.ident,
            self.wave,
            self.queue,
            self.gfx_version,
            self.vgpr_max,
            self.sgpr_max,
            self.vgpr_granule,
            self.sgpr_granule,
            self.rsrc3_kind,
            self.flush,
            self.rsrc1_counts,
            self.rsrc3_mask,
            self.rsrc3_legacy,
            self.kcp,
            self.lds_unit_log2,
            self.lds_field_shift,
            self.lds_field_mask,
            self.lds_max,
            self.wg_max,
            self.endpgm,
            self.name.encode(),
        )


W32 = ("-mattr=+wavefrontsize32",)
TARGETS = {
    t.name: t
    for t in (
        Target(1, "gfx1201", 32, KB_Q_PM4, 120001, 256, 106, 8, 0, KB_R3_INST_PREF, KB_FLUSH_HDP, 0xFF0, 0x10, 0x0408, 65536, 0xBFB00000),
        Target(2, "gfx1250", 32, KB_Q_AQL, 120500, 256, 106, 16, 0, KB_R3_INST_PREF, KB_FLUSH_HDP, 0xFF0, 0x10, 0x0408, 327680, 0xBFB00000),
        Target(3, "gfx1151", 32, KB_Q_PM4, 110501, 256, 106, 8, 0, KB_R3_INST_PREF, KB_FLUSH_NONE, 0x3F0, 0x10, 0x0408, 65536, 0xBFB00000, W32),
        Target(4, "gfx1100", 32, KB_Q_PM4, 110000, 256, 106, 8, 0, KB_R3_INST_PREF, KB_FLUSH_HDP, 0x3F0, 0x10, 0x0408, 65536, 0xBFB00000, W32),
        Target(5, "gfx1030", 32, KB_Q_PM4, 100300, 256, 106, 8, 0, KB_R3_ZERO, KB_FLUSH_HDP, 0x000, 0x00, 0x0408, 65536, 0xBF810000, W32),
        Target(6, "gfx950", 64, KB_Q_AQL, 90500, 512, 102, 8, 8, KB_R3_ACCUM, KB_FLUSH_HDP, 0x03F, 0x00, 0x0008, 65536, 0xBF810000),
        Target(7, "gfx942", 64, KB_Q_AQL, 90402, 512, 102, 8, 8, KB_R3_ACCUM, KB_FLUSH_HDP, 0x03F, 0x00, 0x0008, 65536, 0xBF810000),
        Target(8, "gfx90a", 64, KB_Q_AQL, 90010, 512, 102, 8, 8, KB_R3_ACCUM, KB_FLUSH_HDP, 0x03F, 0x00, 0x0008, 65536, 0xBF810000),
    )
}  # fmt: skip
TARGET_BY_ID = {t.ident: t for t in TARGETS.values()}

# Instructions a hot-swappable kernel may not contain (matched on the mnemonic, any encoding suffix).
FORBIDDEN_PREFIXES = (
    "s_setpc", "s_swappc", "s_call", "s_rfe", "s_sethalt", "s_setkill", "s_trap", "s_icache_inv", "s_dcache_inv",
    "s_code_end", "s_setreg", "s_set_gpr_idx", "s_setvskip", "s_sendmsg", "s_ttracedata", "s_incperflevel",
    "s_decperflevel", "v_movreld", "v_movrels", "v_movrelsd",
)  # fmt: skip
# Instructions whose first operand is a source, not a destination.
NO_DESTINATION_PREFIXES = ("s_cmp", "s_bitcmp", "s_cbranch", "s_branch", "s_wait", "s_barrier", "s_nop", "s_delay")
BRANCH_RE = re.compile(r"^(s_branch|s_cbranch_\w+)\s+(-?\d+|0x[0-9a-fA-F]+)")
VREG_RE = re.compile(r"(?<![\w.])v(\d+)(?!\w)|(?<![\w.])v\[(\d+):(\d+)\]")
SREG_RE = re.compile(r"(?<![\w.])s(\d+)(?!\w)|(?<![\w.])s\[(\d+):(\d+)\]")
AREG_RE = re.compile(r"(?<![\w.])acc(\d+)(?!\w)|(?<![\w.])acc\[(\d+):(\d+)\]")
DS_OFFSET_RE = re.compile(r"offset\d?:(\d+|0x[0-9a-fA-F]+)")
# widest access (bytes) of the LDS instructions with an explicit width in the mnemonic
DS_WIDTH_RE = re.compile(r"_b(8|16|32|64|96|128)\b")

_CRC_TABLE = []
for _i in range(256):
    _c = _i
    for _ in range(8):
        _c = (_c >> 1) ^ 0x82F63B78 if _c & 1 else _c >> 1
    _CRC_TABLE.append(_c)


def crc32c(data: bytes, crc: int = 0) -> int:
    """CRC-32C (Castagnoli), the checksum the x86 `crc32` instruction computes."""
    crc ^= 0xFFFFFFFF
    for b in data:
        crc = _CRC_TABLE[(crc ^ b) & 0xFF] ^ (crc >> 8)
    return crc ^ 0xFFFFFFFF


def hash64(data: bytes) -> int:
    return int.from_bytes(hashlib.sha256(data).digest()[:8], "little")


KB_VERIFIER_HASH = hash64(KB_RULESET.encode())


class BundleError(Exception):
    """A bundle (or the input for one) breaks a rule; the message names it."""


def image_crc(bundle: bytes) -> int:
    return crc32c(bundle[:KB_CRC_OFF] + b"\0\0\0\0" + bundle[KB_CRC_OFF + 4 :])


def parse_header(bundle: bytes) -> dict:
    if len(bundle) < KB_CODE_OFF + 4:
        raise BundleError(f"bundle is {len(bundle)} bytes; it needs a descriptor, a header and code")
    hdr = dict(zip(HDR_FIELDS, HDR_STRUCT.unpack_from(bundle, KB_HDR_OFF)))
    hdr["name"] = hdr["name"].split(b"\0", 1)[0].decode("ascii", "replace")
    return hdr


def parse_descriptor(bundle: bytes) -> dict:
    lds, scratch, kernarg = struct.unpack_from("<III", bundle, 0)
    (entry,) = struct.unpack_from("<q", bundle, 0x10)
    rsrc3, rsrc1, rsrc2, kcp = struct.unpack_from("<IIIH", bundle, 0x2C)
    return {
        "lds": lds,
        "scratch": scratch,
        "kernarg": kernarg,
        "entry": entry,
        "rsrc3": rsrc3,
        "rsrc1": rsrc1,
        "rsrc2": rsrc2,
        "kcp": kcp,
    }


def fold_lds(tgt: Target, rsrc2: int, lds_bytes: int) -> int:
    """RSRC2 as a PM4 host programs it: the descriptor value with the static LDS size in LDS_SIZE."""
    if tgt.queue != KB_Q_PM4:
        return rsrc2
    units = (lds_bytes + (1 << tgt.lds_unit_log2) - 1) >> tgt.lds_unit_log2
    mask = tgt.lds_field_mask << tgt.lds_field_shift
    return (rsrc2 & ~mask) | ((units & tgt.lds_field_mask) << tgt.lds_field_shift)


def allocated_vgprs(tgt: Target, rsrc1: int) -> int:
    return ((rsrc1 & 0x3F) + 1) * tgt.vgpr_granule


def _reg_max(regex: re.Pattern, text: str) -> int:
    top = -1
    for m in regex.finditer(text):
        top = max(top, int(m.group(1)) if m.group(1) is not None else int(m.group(3)))
    return top


def static_gate(code: bytes, tgt: Target, hdr: dict, objdump: str, candidate: bool) -> list[tuple[int, str, str]]:
    """Check the machine code of a bundle; raise BundleError on the first broken rule.

    Returns the accepted non-canonical encodings (always empty for a candidate).
    """
    if not code or len(code) % 4:
        raise BundleError(f"code is {len(code)} bytes; it must be a positive multiple of 4")
    _first, clean, bad, waived = amdgpu.decode_checked(code, objdump, tgt.name, strict=candidate)
    if bad:
        words = ", ".join(f"+0x{off:x} {text}" for off, text in bad[:6])
        raise BundleError(f"code has {len(bad)} word(s) that are not {tgt.name} instructions: {words}")
    insns = amdgpu.parse_listing(clean)
    if not insns:
        raise BundleError("code decodes to no instruction")
    if insns[-1][1].split()[0] != "s_endpgm":
        raise BundleError(f"code must end with s_endpgm, it ends with `{insns[-1][1]}`")
    starts = {off for off, _text in insns}
    for off, text in insns:
        op = text.split()[0]
        if op.startswith(FORBIDDEN_PREFIXES):
            raise BundleError(f"+0x{off:x}: `{op}` is not allowed in a hot-swappable kernel")
        operands = text[len(op) :]
        dst = operands.split(",", 1)[0]
        if "ttmp" in dst and not op.startswith(NO_DESTINATION_PREFIXES):
            raise BundleError(f"+0x{off:x}: `{text}` writes a trap-handler register")
        m = BRANCH_RE.match(text)
        if m:
            (word,) = struct.unpack_from("<I", code, off)
            simm = word & 0xFFFF
            target = off + 4 + 4 * (simm - 0x10000 if simm & 0x8000 else simm)
            if target not in starts:
                raise BundleError(f"+0x{off:x}: `{text}` branches to +0x{target:x}, which is not an instruction here")
        vmax, smax, amax = _reg_max(VREG_RE, operands), _reg_max(SREG_RE, operands), _reg_max(AREG_RE, operands)
        if vmax >= hdr["vgprs"]:
            raise BundleError(f"+0x{off:x}: `{text}` uses v{vmax}, the bundle declares {hdr['vgprs']} VGPRs")
        if smax >= tgt.sgpr_max:
            raise BundleError(f"+0x{off:x}: `{text}` uses s{smax}, {tgt.name} has {tgt.sgpr_max} SGPRs")
        if amax >= hdr["agprs"]:
            raise BundleError(f"+0x{off:x}: `{text}` uses acc{amax}, the bundle declares {hdr['agprs']} AGPRs")
        if op.startswith("ds_") and not op.startswith("ds_bpermute"):  # ds_bpermute is a lane permute, not LDS
            lds = max(hdr["lds_bytes"], hdr["lds_dyn_max"])
            if lds == 0:
                raise BundleError(f"+0x{off:x}: `{op}` needs LDS, the bundle allocates none")
            width = DS_WIDTH_RE.search(op)
            span = int(width.group(1)) // 8 if width else 4
            for mo in DS_OFFSET_RE.finditer(operands):
                if int(mo.group(1), 0) + span > lds:
                    raise BundleError(f"+0x{off:x}: `{text}` reaches past the {lds}-byte LDS allocation")
    return waived


def check_bundle(bundle: bytes, objdump: str, target: str | None = None, decode: bool = True) -> dict:
    """Validate a sealed bundle completely; return its header. Raises BundleError."""
    hdr = parse_header(bundle)
    desc = parse_descriptor(bundle)
    if hdr["magic"] != KB_MAGIC:
        raise BundleError(f"bad magic 0x{hdr['magic']:08x}")
    if hdr["abi"] != KB_ABI_VERSION or hdr["hdr_bytes"] != KB_HDR_BYTES:
        raise BundleError(f"unsupported bundle ABI {hdr['abi']} / header size {hdr['hdr_bytes']}")
    tgt = TARGET_BY_ID.get(hdr["target"])
    if tgt is None:
        raise BundleError(f"unknown target id {hdr['target']}")
    if target is not None and tgt.name != target:
        raise BundleError(f"bundle is for {tgt.name}, expected {target}")
    if hdr["wave"] != tgt.wave or hdr["queue"] != tgt.queue:
        raise BundleError(f"wave size {hdr['wave']} / queue kind {hdr['queue']} do not match {tgt.name}")
    if hdr["flags"] & ~KB_F_KNOWN or hdr["rsvd"]:
        raise BundleError("reserved header bits are set")
    golden, candidate = bool(hdr["flags"] & KB_F_GOLDEN), bool(hdr["flags"] & KB_F_CANDIDATE)
    if golden == candidate:
        raise BundleError("exactly one of GOLDEN and CANDIDATE must be set")
    if golden and hdr["generation"] != 0 or candidate and hdr["generation"] == 0:
        raise BundleError("generation 0 is the golden image and only that")
    if candidate and hdr["flags"] & KB_F_NONCANONICAL:
        raise BundleError("a candidate may not rely on a non-canonical encoding")
    if hdr["bundle_bytes"] != len(bundle) or hdr["code_bytes"] != len(bundle) - KB_CODE_OFF:
        raise BundleError(f"size fields ({hdr['bundle_bytes']}, {hdr['code_bytes']}) do not match {len(bundle)} bytes")
    if hdr["code_bytes"] <= 0 or hdr["code_bytes"] % 4:
        raise BundleError(f"code size {hdr['code_bytes']} must be a positive multiple of 4")
    if hdr["guard"] < KB_GUARD_BYTES or hdr["guard"] % 4096:
        raise BundleError(f"guard {hdr['guard']} must be a multiple of 4096, at least {KB_GUARD_BYTES}")
    if image_crc(bundle) != hdr["crc"]:
        raise BundleError(f"CRC mismatch: header 0x{hdr['crc']:08x}, image 0x{image_crc(bundle):08x}")

    if desc["entry"] != KB_CODE_OFF:
        raise BundleError(f"descriptor entry offset {desc['entry']} must be {KB_CODE_OFF}")
    for field, key in (("lds_bytes", "lds"), ("scratch_bytes", "scratch"), ("kernarg_bytes", "kernarg"),
                       ("rsrc1", "rsrc1"), ("rsrc3", "rsrc3"), ("kcp", "kcp")):  # fmt: skip
        if hdr[field] != desc[key]:
            raise BundleError(f"header {field}=0x{hdr[field]:x} differs from the descriptor (0x{desc[key]:x})")
    if hdr["rsrc2"] != fold_lds(tgt, desc["rsrc2"], hdr["lds_bytes"]):
        raise BundleError(f"header rsrc2=0x{hdr['rsrc2']:08x} is not the descriptor value with the LDS size folded in")
    if desc["kcp"] != tgt.kcp:
        raise BundleError(f"kernel_code_properties 0x{desc['kcp']:04x} must be 0x{tgt.kcp:04x} on {tgt.name}")
    if hdr["rsrc3_kind"] != tgt.rsrc3_kind or desc["rsrc3"] & ~tgt.rsrc3_mask:
        raise BundleError(f"RSRC3 0x{desc['rsrc3']:08x} (kind {hdr['rsrc3_kind']}) is not valid on {tgt.name}")
    total = hdr["vgprs"] + hdr["agprs"]
    if not 1 <= hdr["vgprs"] or total > tgt.vgpr_max or total > allocated_vgprs(tgt, desc["rsrc1"]):
        raise BundleError(
            f"{hdr['vgprs']} VGPRs + {hdr['agprs']} AGPRs declared, RSRC1 allocates "
            f"{allocated_vgprs(tgt, desc['rsrc1'])}, {tgt.name} has {tgt.vgpr_max}"
        )
    if hdr["sgprs"] > tgt.sgpr_max:
        raise BundleError(f"{hdr['sgprs']} SGPRs declared, {tgt.name} has {tgt.sgpr_max}")
    if hdr["lds_bytes"] > tgt.lds_max or hdr["lds_dyn_max"] > tgt.lds_max:
        raise BundleError(f"LDS {hdr['lds_bytes']} / {hdr['lds_dyn_max']} exceeds {tgt.lds_max} bytes on {tgt.name}")
    if hdr["lds_dyn_max"] and hdr["lds_dyn_max"] < hdr["lds_bytes"]:
        raise BundleError("lds_dyn_max is smaller than the static LDS size")
    if not 0 < hdr["wg_size"] <= tgt.wg_max or hdr["wg_size"] % tgt.wave:
        raise BundleError(f"workgroup size {hdr['wg_size']} must be a multiple of {tgt.wave}, at most {tgt.wg_max}")
    if hdr["grid_mul"] == 0 or hdr["grid_shr"] > 31 or hdr["barrier"] > 2:
        raise BundleError("launch rule is out of range (grid_mul 0, grid_shr > 31 or barrier class > 2)")
    if hdr["flags"] & KB_F_VERIFIED and hdr["verifier_hash"] != KB_VERIFIER_HASH:
        raise BundleError(f"VERIFIED by an unknown rule set 0x{hdr['verifier_hash']:016x}")
    if decode:
        waived = static_gate(bundle[KB_CODE_OFF:], tgt, hdr, objdump, candidate)
        if bool(waived) != bool(hdr["flags"] & KB_F_NONCANONICAL):
            raise BundleError("the NONCANONICAL flag does not match the code")
    return hdr


def elf_code_object(elf: bytes, symbol: str) -> tuple[bytes, bytes]:
    """(descriptor, code) of kernel `symbol` in an llvm-mc object or a linked code object."""
    if elf[:4] != b"\x7fELF" or struct.unpack_from("<H", elf, 0x12)[0] != 224:
        raise BundleError("not an AMDGPU ELF file")
    (shoff,) = struct.unpack_from("<Q", elf, 0x28)
    shentsize, shnum = struct.unpack_from("<HH", elf, 0x3A)
    secs = [struct.unpack_from("<IIQQQQIIQQ", elf, shoff + i * shentsize) for i in range(shnum)]
    found = {}
    for sh in secs:
        if sh[1] not in (2, 11):  # SHT_SYMTAB, SHT_DYNSYM
            continue
        strtab = secs[sh[6]]
        for j in range(sh[5] // 24):
            st_name, _info, _other, st_shndx, st_value, st_size = struct.unpack_from("<IBBHQQ", elf, sh[4] + j * 24)
            if st_shndx == 0 or st_shndx >= len(secs):
                continue
            name = elf[strtab[4] + st_name : elf.index(b"\0", strtab[4] + st_name)].decode()
            sec = secs[st_shndx]
            found[name] = (sec[4] + (st_value - sec[3]), st_size)
    if symbol not in found or symbol + ".kd" not in found:
        raise BundleError(f"`{symbol}` and `{symbol}.kd` are not both defined in the ELF file")
    kd_off, kd_size = found[symbol + ".kd"]
    code_off, code_size = found[symbol]
    if kd_size != 64 or code_size <= 0 or code_size % 4:
        raise BundleError(f"unexpected sizes: descriptor {kd_size}, code {code_size}")
    return elf[kd_off : kd_off + 64], elf[code_off : code_off + code_size]


def pack_bundle(
    tgt: Target,
    descriptor: bytes,
    code: bytes,
    objdump: str,
    *,
    golden: bool,
    generation: int,
    slot: int,
    contract: int,
    wg_size: int,
    grid_mul: int = 1,
    grid_shr: int = 0,
    barrier: int = 1,
    lds_dyn_max: int = 0,
    vgprs: int | None = None,
    sgprs: int | None = None,
    agprs: int = 0,
    name: str = "",
    isa_id: str = "",
    source: bytes = b"",
) -> bytes:
    """Build, statically check and seal one bundle. Raises BundleError when a rule is broken."""
    if len(descriptor) != 64:
        raise BundleError("the kernel descriptor must be 64 bytes")
    desc = bytearray(descriptor)
    struct.pack_into("<q", desc, 0x10, KB_CODE_OFF)
    d = parse_descriptor(bytes(desc) + bytes(KB_HDR_BYTES + 4))
    # Declared register use defaults to what the code references, checked against the allocation below.
    _first, clean, _bad, _waived = amdgpu.decode_checked(code, objdump, tgt.name, strict=False)
    listing = amdgpu.parse_listing(clean)
    used_v = max((_reg_max(VREG_RE, text) for _off, text in listing), default=-1) + 1
    used_s = max((_reg_max(SREG_RE, text) for _off, text in listing), default=-1) + 1
    hdr = {
        "magic": KB_MAGIC,
        "abi": KB_ABI_VERSION,
        "hdr_bytes": KB_HDR_BYTES,
        "target": tgt.ident,
        "wave": tgt.wave,
        "queue": tgt.queue,
        "flags": KB_F_GOLDEN if golden else KB_F_CANDIDATE,
        "generation": generation,
        "slot": slot,
        "contract": contract,
        "bundle_bytes": KB_CODE_OFF + len(code),
        "code_bytes": len(code),
        "rsrc1": d["rsrc1"],
        "rsrc2": fold_lds(tgt, d["rsrc2"], d["lds"]),
        "rsrc3": d["rsrc3"],
        "kcp": d["kcp"],
        "rsrc3_kind": tgt.rsrc3_kind,
        "barrier": barrier,
        "vgprs": max(1, used_v) if vgprs is None else vgprs,
        "sgprs": used_s if sgprs is None else sgprs,
        "agprs": agprs,
        "user_sgprs": (d["rsrc2"] >> 1) & 0x1F,
        "lds_bytes": d["lds"],
        "lds_dyn_max": lds_dyn_max,
        "scratch_bytes": d["scratch"],
        "kernarg_bytes": d["kernarg"],
        "wg_size": wg_size,
        "grid_mul": grid_mul,
        "grid_shr": grid_shr,
        "guard": KB_GUARD_BYTES,
        "isa_hash": hash64(isa_id.encode()),
        "verifier_hash": KB_VERIFIER_HASH,
        "source_hash": hash64(source or code),
        "name": name.encode()[: KB_NAME_BYTES - 1],
        "rsvd": 0,
        "crc": 0,
    }
    waived = static_gate(code, tgt, hdr, objdump, candidate=not golden)
    hdr["flags"] |= KB_F_VERIFIED | (KB_F_NONCANONICAL if waived else 0)
    bundle = bytearray(bytes(desc) + HDR_STRUCT.pack(*(hdr[f] for f in HDR_FIELDS)) + code)
    struct.pack_into("<I", bundle, KB_CRC_OFF, image_crc(bytes(bundle)))
    check_bundle(bytes(bundle), objdump, tgt.name)
    return bytes(bundle)


def describe(hdr: dict) -> str:
    tgt = TARGET_BY_ID[hdr["target"]]
    kind = "golden" if hdr["flags"] & KB_F_GOLDEN else "candidate"
    slot = "any" if hdr["slot"] == KB_SLOT_ANY else str(hdr["slot"])
    return (
        f"{hdr['name'] or '?'}: {tgt.name} {kind} gen {hdr['generation']} slot {slot} contract 0x{hdr['contract']:x} "
        f"code {hdr['code_bytes']} B rsrc1 0x{hdr['rsrc1']:08x} rsrc2 0x{hdr['rsrc2']:08x} rsrc3 0x{hdr['rsrc3']:08x} "
        f"vgprs {hdr['vgprs']} lds {hdr['lds_bytes']} wg {hdr['wg_size']} grid n*{hdr['grid_mul']}>>{hdr['grid_shr']} "
        f"crc 0x{hdr['crc']:08x}"
    )


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--objdump", default="/opt/rocm/llvm/bin/llvm-objdump")
    sub = ap.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("pack", help="build, check and seal a bundle")
    p.add_argument("--target", required=True, choices=sorted(TARGETS))
    p.add_argument("--elf", type=Path, help="llvm-mc object or linked code object")
    p.add_argument("--symbol", help="kernel symbol in --elf")
    p.add_argument("--blob", type=Path, help="legacy blob: 64-byte descriptor, padding, code at byte 256")
    p.add_argument("--golden", action="store_true", help="reviewed baseline image (generation 0)")
    p.add_argument("--generation", type=lambda s: int(s, 0), default=0)
    p.add_argument("--slot", default="any", help="kernel slot id, or `any`")
    p.add_argument("--contract", type=lambda s: int(s, 0), default=0)
    p.add_argument("--wg-size", type=int, required=True, help="threads per workgroup")
    p.add_argument("--grid-mul", type=int, default=1)
    p.add_argument("--grid-shr", type=int, default=0)
    p.add_argument("--barrier", type=int, default=1, choices=(0, 1, 2))
    p.add_argument("--lds-dyn-max", type=int, default=0)
    p.add_argument("--vgprs", type=int, help="declared VGPRs (default: highest register the code references + 1)")
    p.add_argument("--agprs", type=int, default=0)
    p.add_argument("--name", default="")
    p.add_argument("--isa-id", default="", help="identity of the assembler, e.g. its version line")
    p.add_argument("-o", "--output", type=Path, required=True)
    c = sub.add_parser("check", help="validate a sealed bundle")
    c.add_argument("bundle", type=Path)
    c.add_argument("--target", choices=sorted(TARGETS))
    d = sub.add_parser("dump", help="print the header of a bundle")
    d.add_argument("bundle", type=Path)
    args = ap.parse_args()

    try:
        if args.cmd == "pack":
            if (args.elf is None) == (args.blob is None):
                raise BundleError("give exactly one of --elf and --blob")
            if args.elf is not None:
                if not args.symbol:
                    raise BundleError("--elf needs --symbol")
                raw = args.elf.read_bytes()
                descriptor, code = elf_code_object(raw, args.symbol)
            else:
                raw = args.blob.read_bytes()
                descriptor, code = raw[:64], raw[KB_CODE_OFF:]
                if any(raw[64:KB_CODE_OFF]) and struct.unpack_from("<I", raw, KB_HDR_OFF)[0] != KB_MAGIC:
                    raise BundleError("bytes 64..255 of the blob are neither zero nor a bundle header")
            bundle = pack_bundle(
                TARGETS[args.target],
                descriptor,
                code,
                args.objdump,
                golden=args.golden,
                generation=args.generation,
                slot=KB_SLOT_ANY if args.slot == "any" else int(args.slot, 0),
                contract=args.contract,
                wg_size=args.wg_size,
                grid_mul=args.grid_mul,
                grid_shr=args.grid_shr,
                barrier=args.barrier,
                lds_dyn_max=args.lds_dyn_max,
                vgprs=args.vgprs,
                agprs=args.agprs,
                name=args.name or (args.symbol or args.blob.stem),
                isa_id=args.isa_id,
                source=raw,
            )
            args.output.write_bytes(bundle)
            print("KBUNDLE PACK OK " + describe(parse_header(bundle)))
        elif args.cmd == "check":
            hdr = check_bundle(args.bundle.read_bytes(), args.objdump, args.target)
            print("KBUNDLE CHECK PASS " + describe(hdr))
        else:
            data = args.bundle.read_bytes()
            for key, val in parse_header(data).items():
                print(f"{key:14} {val if isinstance(val, str) else hex(val)}")
            for key, val in parse_descriptor(data).items():
                print(f"desc.{key:9} {hex(val)}")
    except BundleError as exc:
        print(f"KBUNDLE FAIL: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
