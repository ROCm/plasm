#!/usr/bin/env python3
"""amdgpu.py - RDNA2 (gfx1030), RDNA4 (gfx1201) & CDNA/GFX1250 machine-code verifier.

Wraps raw assembled AMDGPU code bytes (or extracts a symbol from an ELF .o)
into a minimal ELF64 AMDGPU object and verifies every instruction decodes
cleanly with `/opt/rocm/llvm/bin/llvm-objdump -d --mcpu=<arch>`.

A word that llvm-objdump cannot decode is printed as raw data (`.long 0x...`).
That is a verification failure on every architecture: a stream such as
`0xDEADBEEF 0xCAFEBABE` must never pass. The only exception is the short,
reviewed list of NON-CANONICAL ENCODINGS below: instructions the hardware
executes but whose unused operand fields are filled with a value LLVM does not
emit. For those the verifier rewrites a private copy of the stream into the
canonical form and requires that copy to decode completely; the kernel bytes
themselves are never changed. `--strict` (used for hot-swap candidate bundles)
accepts no such rewrite: every word must decode as shipped.

Every kernel must also contain an `s_endpgm` terminator.
"""

import argparse
import re
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

ELF_MACH_FLAGS = {
    "gfx90a": 0x3F,  # EF_AMDGPU_MACH_AMDGCN_GFX90A
    "gfx1030": 0x36,  # EF_AMDGPU_MACH_AMDGCN_GFX1030
    "gfx1100": 0x41,  # EF_AMDGPU_MACH_AMDGCN_GFX1100
    "gfx1151": 0x4A,  # EF_AMDGPU_MACH_AMDGCN_GFX1151
    "gfx942": 0x4C,  # EF_AMDGPU_MACH_AMDGCN_GFX942
    "gfx950": 0x4F,  # EF_AMDGPU_MACH_AMDGCN_GFX950
    "gfx1201": 0x4E,  # EF_AMDGPU_MACH_AMDGCN_GFX1201
    "gfx1250": 0x49,  # EF_AMDGPU_MACH_AMDGCN_GFX1250
    "gfx1250-strict": 0xEB,  # EF_AMDGPU_MACH_AMDGCN_GFX1250_STRICT
}

STRICT_ARCHES = frozenset({"gfx1250-strict"})
OBJDUMP_MCPU = {
    "gfx1030": "gfx1030",
    "gfx1201": "gfx1201",
    "gfx1250": "gfx1250",
    "gfx1250-strict": "gfx1250",
}

GFX1250_MAX_LDS_BYTES = 320 * 1024  # 320 KiB max LDS per workgroup
HSA_KCP_WAVEFRONT_SIZE32 = 0x0400  # kernel_code_properties bit 10 (Wave32)

# llvm-objdump line: "<tab>text  // 000000000154: D7690030 02025328", a branch also names its target:
# "<tab>s_cbranch_execz 6  // 000000000020: BFA50006 <kernel+0x3c>"
INSN_RE = re.compile(
    r"^\s*(?P<text>\S.*?)\s*//\s*(?P<off>[0-9A-Fa-f]+):\s*(?P<words>[0-9A-Fa-f ]+?)(?:\s*<[^>]*>)?\s*$"
)
RAW_DIRECTIVES = (".long", ".byte", ".short", ".word", ".int", ".quad", ".2byte", ".4byte", ".8byte")

# ---------------------------------------------------------------------------
# Reviewed non-canonical encodings (never applied with --strict).
#
# Each rule looks at the dwords starting at a word llvm-objdump printed as raw
# data and returns the canonical dwords for it, or None when the rule does not
# apply. The canonical form must then decode as real instructions, so LLVM stays
# the oracle for the opcode and every operand; only the listed filler is waived.
#
#  vop3-unused-src   64-bit VOP3 / VOP3P instruction that takes fewer than three
#                    sources, with the unused source field(s) set to 0x80 (the
#                    inline constant 0) instead of 0. Examples in the tree:
#                    v_cvt_pk_fp8_f32, v_readlane_b32, v_cvt_pk_f32_fp8_e64,
#                    v_wmma_ld_scale_paired_b32.
#  tdm-null-fill     gfx1250 tensor_load_to_lds with the unused high byte of the
#                    second dword filled with S_NULL (0x7C).
# ---------------------------------------------------------------------------
VOP3_SRC1_MASK = 0x1FF << 9
VOP3_SRC2_MASK = 0x1FF << 18
VOP3_INLINE0_SRC1 = 0x80 << 9
VOP3_INLINE0_SRC2 = 0x80 << 18


def _rule_vop3_unused_src(words: list[int], attempt: int) -> list[int] | None:
    if len(words) < 2 or (words[0] >> 26) not in (0x33, 0x35):  # VOP3P (0xCC..), VOP3 (0xD4..)
        return None
    dw1 = words[1]
    if (dw1 & VOP3_SRC2_MASK) != VOP3_INLINE0_SRC2:
        return None
    if attempt == 0:
        return [words[0], dw1 & ~VOP3_SRC2_MASK]
    if attempt == 1 and (dw1 & VOP3_SRC1_MASK) == VOP3_INLINE0_SRC1:
        return [words[0], dw1 & ~(VOP3_SRC2_MASK | VOP3_SRC1_MASK)]
    return None


def _rule_tdm_null_fill(words: list[int], attempt: int) -> list[int] | None:
    if attempt or len(words) < 3 or words[0] != 0xD0710001 or (words[1] & 0xFF00FFFF) != 0x7C000000:
        return None
    return [words[0], words[1] & 0x00FF0000, words[2]]


NONCANONICAL_RULES = {
    "gfx1201": (("vop3-unused-src", _rule_vop3_unused_src),),
    "gfx1250": (("vop3-unused-src", _rule_vop3_unused_src), ("tdm-null-fill", _rule_tdm_null_fill)),
    "gfx1250-strict": (("vop3-unused-src", _rule_vop3_unused_src), ("tdm-null-fill", _rule_tdm_null_fill)),
}
MAX_CANON_PASSES = 6


def wrap_amdgpu_elf(code: bytes, sym_name: str = "kernel", arch: str = "gfx1201") -> bytes:
    """Build a minimal ELF64 EM_AMDGPU relocatable object containing .text."""
    shstrtab = b"\x00.text\x00.shstrtab\x00.symtab\x00.strtab\x00"
    strtab = b"\x00" + sym_name.encode() + b"\x00"
    # Elf64_Sym: null + kernel symbol at .text+0
    symtab = struct.pack("<IBBHQQ", 0, 0, 0, 0, 0, 0)
    symtab += struct.pack("<IBBHQQ", 1, 0x12, 0, 1, 0, len(code))  # STB_GLOBAL|STT_FUNC

    ehdr_sz = 64
    text_off = ehdr_sz
    shstr_off = text_off + len(code)
    str_off = shstr_off + len(shstrtab)
    sym_off = (str_off + len(strtab) + 7) & ~7
    pad = b"\x00" * (sym_off - (str_off + len(strtab)))
    sh_off = sym_off + len(symtab)

    e_flags = ELF_MACH_FLAGS.get(arch, 0x4E)
    ehdr = struct.pack(
        "<16sHHIQQQIHHHHHH",
        b"\x7fELF\x02\x01\x01\x40\x02" + b"\x00" * 7,  # ELF64, LE, ELFOSABI_AMDGPU_HSA
        1,  # ET_REL
        224,  # EM_AMDGPU
        1,  # EV_CURRENT
        0,
        0,
        sh_off,
        e_flags,
        ehdr_sz,
        0,
        0,
        64,
        5,
        2,
    )
    shdrs = b"".join(
        [
            struct.pack("<IIQQQQIIQQ", 0, 0, 0, 0, 0, 0, 0, 0, 0, 0),
            struct.pack("<IIQQQQIIQQ", 1, 1, 6, 0, text_off, len(code), 0, 0, 4, 0),  # .text
            struct.pack("<IIQQQQIIQQ", 7, 3, 0, 0, shstr_off, len(shstrtab), 0, 0, 1, 0),  # .shstrtab
            struct.pack("<IIQQQQIIQQ", 17, 2, 0, 0, sym_off, len(symtab), 4, 1, 8, 24),  # .symtab
            struct.pack("<IIQQQQIIQQ", 25, 3, 0, 0, str_off, len(strtab), 0, 0, 1, 0),  # .strtab
        ]
    )
    return ehdr + code + shstrtab + strtab + pad + symtab + shdrs


def disassemble(code: bytes, objdump: str, arch: str, sym_name: str = "kernel") -> str:
    """Return llvm-objdump's listing of `code` for `arch`."""
    mcpu = OBJDUMP_MCPU.get(arch, arch)
    with tempfile.NamedTemporaryFile(suffix=".o", delete=False) as tf:
        tf.write(wrap_amdgpu_elf(code, sym_name, arch))
        tmp = Path(tf.name)
    try:
        return subprocess.check_output([objdump, "-d", f"--mcpu={mcpu}", str(tmp)], text=True)
    finally:
        tmp.unlink(missing_ok=True)


def parse_listing(disasm: str) -> list[tuple[int, str]]:
    """(byte offset, instruction text) for every instruction line of a listing."""
    out = []
    for ln in disasm.splitlines():
        m = INSN_RE.match(ln)
        if m:
            out.append((int(m.group("off"), 16), m.group("text")))
    return out


def is_bad_line(text: str) -> bool:
    """True for a line that is not a decoded instruction (raw data, invalid operand, unknown opcode)."""
    low = text.lower()
    return low.split()[0] in RAW_DIRECTIVES or "invalid" in low or "<unknown>" in low or "code_end" in low


def decode_checked(code: bytes, objdump: str, arch: str, strict: bool, sym_name: str = "kernel"):
    """Decode `code` and classify every word.

    Returns (first_listing, clean_listing, bad, waived):
      first_listing  objdump output for the bytes as shipped
      clean_listing  objdump output for the canonicalized private copy (== first_listing if nothing was rewritten)
      bad            [(offset, text)] words that are not valid instructions; empty means the stream is verified
      waived         [(offset, rule name, instruction text)] non-canonical encodings that were accepted
    """
    rules = () if strict else NONCANONICAL_RULES.get(arch, ())
    work = bytearray(code)
    first = listing = disassemble(bytes(work), objdump, arch, sym_name)
    attempts: dict[int, int] = {}  # offset -> rewrite attempts made so far
    applied: dict[int, tuple[str, int]] = {}  # offset -> (rule name, dwords)
    bad: list[tuple[int, str]] = []
    for _ in range(MAX_CANON_PASSES):
        bad = [(off, text) for off, text in parse_listing(listing) if is_bad_line(text)]
        if not bad or not rules:
            break
        progressed = False
        covered = -1
        for off, _text in bad:
            if off <= covered or off % 4:
                continue
            start = off
            # a failed rewrite leaves the first dword decodable-looking or not; retry from the recorded start
            for prev, (_name, ndw) in applied.items():
                if prev <= off < prev + 4 * ndw:
                    start = prev
            words = list(struct.unpack_from(f"<{min(3, (len(code) - start) // 4)}I", code, start))
            attempt = attempts.get(start, 0)
            for name, rule in rules:
                canon = rule(words, attempt)
                if canon is None:
                    continue
                struct.pack_into(f"<{len(canon)}I", work, start, *canon)
                attempts[start] = attempt + 1
                applied[start] = (name, len(canon))
                covered = start + 4 * len(canon) - 1
                progressed = True
                break
        if not progressed:
            break
        listing = disassemble(bytes(work), objdump, arch, sym_name)
    else:
        bad = [(off, text) for off, text in parse_listing(listing) if is_bad_line(text)]

    waived = []
    if not bad and applied:
        texts = dict(parse_listing(listing))
        for off in sorted(applied):
            waived.append((off, applied[off][0], texts.get(off, "?")))
    if bad:
        # report against the bytes as shipped, not against a half-rewritten copy
        shipped_bad = [(off, text) for off, text in parse_listing(first) if is_bad_line(text)]
        bad = shipped_bad or bad
    return first, listing, bad, waived


def verify_strict_invariants(raw: bytes, disasm: str, skip_desc: int) -> list[str]:
    """Validate gfx1250-strict descriptor and ISA encoding invariants."""
    errors: list[str] = []
    if skip_desc >= 64 and len(raw) >= 64:
        lds_bytes = struct.unpack_from("<I", raw, 0x00)[0]
        entry_off = struct.unpack_from("<Q", raw, 0x10)[0]
        kcp = struct.unpack_from("<H", raw, 0x38)[0]
        if lds_bytes > GFX1250_MAX_LDS_BYTES:
            errors.append(f"LDS size {lds_bytes} exceeds gfx1250 limit ({GFX1250_MAX_LDS_BYTES} B)")
        if entry_off != skip_desc or (entry_off % 256) != 0:
            errors.append(
                f"kernel_code_entry_byte_offset={entry_off} must match skip_desc={skip_desc} and be 256-byte aligned"
            )
        if (kcp & HSA_KCP_WAVEFRONT_SIZE32) == 0:
            errors.append(f"kernel_code_properties=0x{kcp:04x} missing Wave32 bit (0x{HSA_KCP_WAVEFRONT_SIZE32:04x})")

    inst_lines = [ln.strip() for ln in disasm.splitlines() if "\t" in ln and "//" in ln]
    if not any(ln.startswith("s_endpgm") for ln in inst_lines):
        errors.append("missing s_endpgm terminator in kernel instruction stream")
    legacy_wait = [ln for ln in inst_lines if ln.startswith("s_waitcnt ") or ln == "s_waitcnt"]
    if legacy_wait:
        errors.append(f"legacy pre-GFX12 s_waitcnt found ({len(legacy_wait)} occurrence(s))")
    return errors


def verify_gfx1030_invariants(raw: bytes, disasm: str, skip_desc: int) -> list[str]:
    """Check the wave32 ABI used by the RDNA2 kernels (workgroup id in s2)."""
    errors = []
    if skip_desc:
        if skip_desc < 64 or len(raw) < 64:
            return ["truncated kernel descriptor"]
        entry = struct.unpack_from("<Q", raw, 0x10)[0]
        rsrc3, rsrc1, rsrc2, kcp = struct.unpack_from("<IIIH", raw, 0x2C)
        if entry != 256 or entry != skip_desc:
            errors.append(f"entry offset {entry} and --skip-desc {skip_desc} must both be 256")
        if rsrc3 != 0:
            errors.append(f"COMPUTE_PGM_RSRC3=0x{rsrc3:x} must be zero")
        if rsrc1 & (1 << 23):
            errors.append("IEEE_MODE must be clear for min/max_num")
        if not rsrc2 & 0x80:
            errors.append("COMPUTE_PGM_RSRC2 missing TGID_X_EN")
        if (rsrc2 >> 1) & 0x1F != 2 or not kcp & 8:
            errors.append("expected USER_SGPR_COUNT=2 and kernarg_segment_ptr in s[0:1]")
        if not kcp & HSA_KCP_WAVEFRONT_SIZE32:
            errors.append("kernel_code_properties missing Wave32 bit")

    ops = {ln.split()[0] for ln in disasm.splitlines() if "\t" in ln and "//" in ln}
    if "s_endpgm" not in ops:
        errors.append("missing s_endpgm terminator in kernel instruction stream")
    for op in sorted(ops):
        if op.startswith(("v_dual_", "v_wmma_", "s_barrier_", "s_wait_", "s_load_b96")):
            errors.append(f"unexpected instruction {op}")
    return errors


def verify_bin(path: Path, objdump: str, arch: str, skip_desc: int, strict: bool = False) -> int:
    raw = path.read_bytes()
    code = raw[skip_desc:]
    assert len(code) > 0 and len(code) % 4 == 0, f"bad code length {len(code)}"
    out, clean, bad, waived = decode_checked(code, objdump, arch, strict, path.stem)
    print(out)
    if bad:
        print("VERIFY FAIL — invalid/unknown instructions:", file=sys.stderr)
        for off, text in bad:
            print(f"  +0x{off:04x}: {text}", file=sys.stderr)
        return 1
    insns = parse_listing(clean)
    if not any(text.split()[0] == "s_endpgm" for _off, text in insns):
        print(f"VERIFY FAIL ({arch}): missing s_endpgm terminator in kernel instruction stream", file=sys.stderr)
        return 1
    if strict and insns[-1][1].split()[0] != "s_endpgm":
        print(f"VERIFY FAIL ({arch}): --strict requires the stream to end with s_endpgm", file=sys.stderr)
        return 1
    if arch == "gfx1030":
        errors = verify_gfx1030_invariants(raw, clean, skip_desc)
        if errors:
            print("VERIFY FAIL (gfx1030): " + "; ".join(errors), file=sys.stderr)
            return 1
    if waived:
        kinds: dict[str, int] = {}
        for _off, name, text in waived:
            key = f"{name}:{text.split()[0]}"
            kinds[key] = kinds.get(key, 0) + 1
        summary = ", ".join(f"{k} x{n}" for k, n in sorted(kinds.items()))
        print(f"VERIFY NOTE: {path.name}: {len(waived)} non-canonical encoding(s) accepted ({summary})")
    if arch in STRICT_ARCHES:
        strict_errs = verify_strict_invariants(raw, clean, skip_desc)
        if strict_errs:
            print(f"STRICT VERIFY FAIL ({arch}):", file=sys.stderr)
            for err in strict_errs:
                print("  " + err, file=sys.stderr)
            return 1
        print(
            f"GFX1250-STRICT VERIFY PASS: {path.name} "
            f"({len(code)} bytes, 0 invalid instructions, strict invariants OK on {arch})"
        )
        return 0
    print(f"RDNA VERIFY PASS: {path.name} ({len(code)} bytes, 0 invalid instructions on {arch})")
    return 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("bin_file", type=Path)
    ap.add_argument("--arch", default="gfx1201")
    ap.add_argument("--objdump", default="/opt/rocm/llvm/bin/llvm-objdump")
    ap.add_argument("--skip-desc", type=int, default=64, help="bytes of HSA kernel descriptor to skip")
    ap.add_argument(
        "--strict",
        action="store_true",
        help="accept no non-canonical encoding and require the stream to end with s_endpgm",
    )
    args = ap.parse_args()
    sys.exit(verify_bin(args.bin_file, args.objdump, args.arch, args.skip_desc, args.strict))


if __name__ == "__main__":
    main()
