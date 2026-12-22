#!/usr/bin/env python3
"""amdgpu.py - RDNA2 (gfx1030), RDNA4 (gfx1201) & CDNA/GFX1250 machine-code verifier.

Wraps raw assembled AMDGPU code bytes (or extracts a symbol from an ELF .o)
into a minimal ELF64 AMDGPU object and verifies that every word of it is an
instruction `/opt/rocm/llvm/bin/llvm-objdump -d --mcpu=<arch>` decodes cleanly.

Every word is listed (zero words included: nothing is elided) and every line of
the listing is accounted for. These are verification failures on every
architecture, so that a stream such as `0xDEADBEEF 0xCAFEBABE` never passes:

  * a word llvm-objdump cannot decode, which it prints as raw data (`.long 0x...`)
  * an instruction it decodes with a remark in its operands: `/*Invalid immediate*/`,
    `/* wave_shl is not supported starting from GFX10 */` and the like (the one
    remark that is not a complaint, the `/*v257*/` register alias of gfx1250, is fine)
  * a tensor instruction with an operand that is not a register group
  * `v_illegal` (the all-zero word on gfx10 and later) in front of the last
    `s_endpgm`. Zero padding behind it is tolerated, except with --strict
  * a listing line this file cannot read, or a word that no line lists

llvm-objdump also adds a note behind the encoding of some instructions. The one
shipping kernels produce, `; Warning: SGPR_64: scalar reg isn't aligned 73` (a
64-bit scalar operand at an odd register; the pair that is printed is then not
the one encoded), is tolerated without --strict and an error with it. Any other
note is an error.

The only exception is the short, reviewed list of NON-CANONICAL ENCODINGS below
(WAIVERS): exact instructions, named by target, opcode and width, that the
hardware executes but whose listed unused operand field holds a filler LLVM does
not emit, so that LLVM prints their first word as raw data. For exactly those the
verifier clears the listed field in a private copy and requires the copy to decode
as the named instruction; the kernel bytes themselves are never changed. Nothing
else is rewritten, and a word LLVM decoded (with or without a remark) is never
waived.

`--strict` (used for hot-swap bundles) accepts no waiver, no note and no
`v_illegal` anywhere, and requires the stream to end with `s_endpgm`.

A kernel that keeps a constant table behind its code declares it: `--data-tail BYTES`
takes the last BYTES bytes of the stream as data. Those bytes are not judged; the
instructions in front of them are, and they must end with `s_endpgm`, so that nothing
runs into the table. Not with --strict: a hot-swap bundle carries no data.

Every kernel must also contain an `s_endpgm` terminator.
"""

import argparse
import re
import struct
import subprocess
import sys
import tempfile
from dataclasses import dataclass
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

# llvm-objdump line: "<tab>text  // 000000000154: D7690030 02025328". A branch also names its target,
# "<tab>s_cbranch_execz 6  // 000000000020: BFA50006 <kernel+0x3c>", and the disassembler may add a note:
# "<tab>s_setpc_b64 s[2:3]  // 000000000000: BE804803 ; Warning: SGPR_64: scalar reg isn't aligned 3"
INSN_RE = re.compile(
    r"^\s*(?P<text>\S.*?)\s*//\s*(?P<off>[0-9A-Fa-f]+):\s*(?P<words>[0-9A-Fa-f]{8}(?: [0-9A-Fa-f]{8})*)"
    r"(?:\s*<[^>]*>)?(?:\s*;\s*(?P<note>.*?))?\s*$"
)
# The lines llvm-objdump prints around the instructions: the file, the section, a symbol.
FRAME_RE = re.compile(r"^(?:\s*|.*:\s+file format \S+|Disassembly of section .*:|[0-9A-Fa-f]+ <[^>]*>:)$")
ELIDED_RE = re.compile(r"^\s*\.\.\.\s*$")  # a run of zero words that llvm-objdump did not list
# A remark of the disassembler inside the operands, other than the register alias `/*v257*/` that gfx1250
# prints behind a VGPR whose upper bits s_set_vgpr_msb supplies.
REMARK_RE = re.compile(r"/\*(?!v\d+\*/)")
# The note behind the encoding that only says a 64-bit (or wider) scalar operand starts at an odd register.
ALIGN_NOTE_RE = re.compile(r"^(?:Warning: \w+: scalar reg isn't aligned \d+\s*)+$")
# tensor_load_to_lds / tensor_store_from_lds take register groups and nothing else. (A byte that is no
# register makes LLVM print a "literal" assembled from the instruction's own dwords, without a remark.)
TENSOR_OPERAND_RE = re.compile(r"^(?:s\[\d+:\d+\]|null)$")
TENSOR_MODIFIERS_RE = re.compile(r"(?:\s+\w+:\S+)+\s*$")
RAW_DIRECTIVES = (".long", ".byte", ".short", ".word", ".int", ".quad", ".2byte", ".4byte", ".8byte")

# ---------------------------------------------------------------------------
# Reviewed non-canonical encodings (never applied with --strict).
#
# One entry per instruction that a kernel in this tree encodes with a filler in an
# operand field the instruction does not have (the list is checked against every
# kernel the make targets verify; see docs/HOTSWAP.md). An entry is exact:
#
#   target      the table is keyed by architecture; an entry does not carry over
#   opcode      dw0_mask / dw0_value: the encoding class and the opcode bits
#   width       dwords of the instruction once it decodes
#   field       fill_mask / fill_value in the second dword: the unused field(s)
#               and the one filler that was reviewed (0x80, the inline constant 0,
#               or S_NULL for the gfx1250 tensor load)
#   mnemonic    what the canonical form (the field cleared) must decode to
#
# So LLVM stays the oracle for the opcode and for every operand that exists; only
# the listed filler is waived. Any other value in the field, any other opcode,
# and any word that LLVM itself decodes (even with an `Invalid` operand) is not
# covered. To add an entry: show the hardware behaviour, name the field, and add
# its near-neighbour cases to tests/test_amdgpu_verify.py.
# ---------------------------------------------------------------------------
VOP3_SRC1_MASK = 0x1FF << 9
VOP3_SRC2_MASK = 0x1FF << 18
VOP3_INLINE0_SRC1 = 0x80 << 9
VOP3_INLINE0_SRC2 = 0x80 << 18
OPCODE_MASK = 0xFFFF0000  # encoding class [31:26] + opcode, for the VOP3 and VOP3P forms


@dataclass(frozen=True)
class Waiver:
    name: str  # rule name in the VERIFY NOTE
    mnemonic: str  # the canonical form decodes to exactly this
    width: int  # dwords of the canonical instruction
    dw0_mask: int
    dw0_value: int
    fill_mask: int  # bits of the second dword that the instruction does not use ...
    fill_value: int  # ... and the reviewed filler they must hold

    def matches(self, words: list[int]) -> bool:
        return (
            len(words) >= self.width
            and words[0] & self.dw0_mask == self.dw0_value
            and words[1] & self.fill_mask == self.fill_value
        )

    def canonical(self, words: list[int]) -> list[int]:
        return [words[0], words[1] & ~self.fill_mask, *words[2 : self.width]]


_UNUSED_SRC2 = (VOP3_SRC2_MASK, VOP3_INLINE0_SRC2)
_UNUSED_SRC1_SRC2 = (VOP3_SRC1_MASK | VOP3_SRC2_MASK, VOP3_INLINE0_SRC1 | VOP3_INLINE0_SRC2)


def _two_sources(mnemonic: str, dw0: int) -> Waiver:
    """A VOP3 / VOP3P instruction with two sources, encoded with the inline constant 0 in the third field."""
    return Waiver("vop3-unused-src", mnemonic, 2, OPCODE_MASK, dw0, *_UNUSED_SRC2)


# v_cvt_pk_fp8_f32 vdst, src0, src1: VOP3 opcode 0x369, two sources
_W_CVT_PK_FP8_F32 = _two_sources("v_cvt_pk_fp8_f32", 0xD7690000)
WAIVERS = {
    "gfx1201": (_W_CVT_PK_FP8_F32,),
    "gfx1250": (
        _W_CVT_PK_FP8_F32,
        # v_cvt_pk_f32_fp8 vdst, src0: VOP3 opcode 0x1EE, one source
        Waiver("vop3-unused-src", "v_cvt_pk_f32_fp8_e64", 2, OPCODE_MASK, 0xD5EE0000, *_UNUSED_SRC1_SRC2),
        # v_readlane_b32 sdst, vsrc, lane: VOP3 opcode 0x360, two sources (lane 0 is src1 = 0x80, an operand)
        _two_sources("v_readlane_b32", 0xD7600000),
        # the other two-source instructions the gfx1250 kernels encode the same way: VOP3 opcodes 0x36D,
        # 0x2A9, 0x2A0, 0x31F and 0x116, VOP3P opcodes 0x08, 0x28 and 0x29
        _two_sources("v_cvt_pk_bf16_f32", 0xD76D0000),
        _two_sources("v_cvt_scale_pk8_bf16_fp8", 0xD6A90000),
        _two_sources("v_cvt_scale_pk8_bf16_fp4", 0xD6A00000),
        _two_sources("v_mbcnt_lo_u32_b32", 0xD71F0000),
        _two_sources("v_max_num_f32_e64", 0xD5160000),
        _two_sources("v_pk_min_i16", 0xCC080000),
        _two_sources("v_pk_mul_f32", 0xCC280000),
        _two_sources("v_pk_add_f32", 0xCC290000),
        # WMMA scale prefix (VOP3P opcode 0x35, two scale registers) + the 2-dword WMMA it applies to
        Waiver("vop3-unused-src", "v_wmma_scale_f32_16x16x128_f8f6f4", 4, OPCODE_MASK, 0xCC350000, *_UNUSED_SRC2),
        # tensor_load_to_lds: the high byte of the second dword filled with S_NULL (0x7C)
        Waiver("tdm-null-fill", "tensor_load_to_lds", 3, 0xFFFFFFFF, 0xD0710001, 0xFF00FFFF, 0x7C000000),
    ),
}
WAIVERS["gfx1250-strict"] = WAIVERS["gfx1250"]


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
    """Return llvm-objdump's listing of `code` for `arch`, every word of it (runs of zero words too)."""
    mcpu = OBJDUMP_MCPU.get(arch, arch)
    with tempfile.NamedTemporaryFile(suffix=".o", delete=False) as tf:
        tf.write(wrap_amdgpu_elf(code, sym_name, arch))
        tmp = Path(tf.name)
    try:
        return subprocess.check_output([objdump, "-d", "--disassemble-zeroes", f"--mcpu={mcpu}", str(tmp)], text=True)
    finally:
        tmp.unlink(missing_ok=True)


def parse_listing(disasm: str) -> list[tuple[int, str]]:
    """(byte offset, instruction text) for every instruction line of a listing."""
    return [(off, text) for off, text, _ndw, _note in scan_listing(disasm)[0]]


def scan_listing(disasm: str) -> tuple[list[tuple[int, str, int, str]], list[str], bool]:
    """Every line of a listing, accounted for.

    Returns (instructions, stray, elided):
      instructions  (byte offset, text, dwords, disassembler note) per instruction line
      stray         lines that are neither an instruction nor part of the frame around them
      elided        llvm-objdump left out a run of zero words (`...`)
    """
    insns, stray, elided = [], [], False
    for ln in disasm.splitlines():
        m = INSN_RE.match(ln)
        if m:
            insns.append(
                (int(m.group("off"), 16), m.group("text"), len(m.group("words").split()), m.group("note") or "")
            )
        elif ELIDED_RE.match(ln):
            elided = True
        elif not FRAME_RE.match(ln):
            stray.append(ln.strip())
    return insns, stray, elided


def is_bad_line(text: str, note: str = "", strict: bool = False) -> bool:
    """True for a listing line that is not a cleanly decoded instruction.

    Raw data, an unknown opcode, a remark of the disassembler in the operands, a tensor instruction
    with something else than register groups, or a note behind the encoding (with `strict` any
    note; without it any but the one about a scalar operand at an odd register).
    """
    low = text.lower()
    if is_raw_line(text) or "invalid" in low or "<unknown>" in low or "code_end" in low or REMARK_RE.search(text):
        return True
    op = text.split()[0]
    if op.startswith("tensor_"):
        operands = TENSOR_MODIFIERS_RE.sub("", text[len(op) :]).strip()  # (tensor_stop has none)
        if operands and not all(TENSOR_OPERAND_RE.match(operand.strip()) for operand in operands.split(",")):
            return True
    return bool(note) and (strict or not ALIGN_NOTE_RE.match(note))


def is_raw_line(text: str) -> bool:
    """True for a word llvm-objdump printed as raw data: it could not decode an instruction there."""
    return text.lower().split()[0] in RAW_DIRECTIVES


def judge_listing(disasm: str, nbytes: int, strict: bool) -> list[tuple[int, str]]:
    """[(offset, why)] for everything in a listing of `nbytes` of code that is not a valid instruction.

    Bad lines (is_bad_line), lines that could not be read, and words that no line lists: the
    instructions must cover the code word for word, from the first byte to the last, without a
    gap, an overlap or an elided run. `v_illegal` is bad in front of the last `s_endpgm`, and
    with `strict` everywhere.
    """
    insns, stray, elided = scan_listing(disasm)
    bad = [
        (off, f"{text} ; {note}" if note else text)
        for off, text, _ndw, note in insns
        if is_bad_line(text, note, strict)
    ]
    bad += [(-1, f"unreadable listing line: {ln}") for ln in stray]
    ends = [off for off, text, _ndw, _note in insns if text.split()[0] == "s_endpgm"]
    padding_from = nbytes if strict or not ends else ends[-1]
    bad += [(off, text) for off, text, _ndw, _note in insns if text.split()[0] == "v_illegal" and off < padding_from]
    at = 0
    for off, _text, ndw, _note in insns:
        if off != at:
            bad.append((at, f"{off - at} byte(s) from here are not listed as instructions"))
        at = off + 4 * ndw
    if at != nbytes or elided:
        bad.append((min(at, nbytes), f"the listing covers {at} of {nbytes} code bytes"))
    return sorted(set(bad))


def decode_checked(
    code: bytes, objdump: str, arch: str, strict: bool, sym_name: str = "kernel", complete: bool | None = None
):
    """Decode `code` and classify every word.

    Returns (first_listing, clean_listing, bad, waived):
      first_listing  objdump output for the bytes as shipped
      clean_listing  objdump output for the canonicalized private copy (== first_listing if nothing was rewritten)
      bad            [(offset, text)] words that are not valid instructions; empty means the stream is verified
      waived         [(offset, rule name, instruction text)] non-canonical encodings that were accepted

    A waiver (WAIVERS) applies to a word only when LLVM printed it as raw data, the dwords there are
    exactly a listed encoding, and its canonical form decodes as the listed instruction of the listed
    width, without a note. One pass: a word that is still bad afterwards, or a canonical form that decodes
    as anything else, fails the whole stream, reported against the bytes as shipped.

    complete (default: the value of `strict`): judge the listing as --strict does (no note behind an
    encoding, no v_illegal anywhere) while still applying the waivers. The hot-swap gate uses it for
    golden images.
    """
    complete = strict if complete is None else complete
    first = disassemble(code, objdump, arch, sym_name)
    shipped = scan_listing(first)[0]
    shipped_bad = judge_listing(first, len(code), complete)
    waivers = () if strict else WAIVERS.get(arch, ())
    if not shipped_bad or not waivers:
        return first, first, shipped_bad, []

    work = bytearray(code)
    applied: dict[int, Waiver] = {}
    covered = 0  # every offset below this belongs to an instruction already rewritten
    for off, text, _ndw, note in shipped:
        if off < covered or off % 4 or note or not is_raw_line(text):
            continue  # decoded by LLVM (valid, or with an Invalid operand: never waived), or already covered
        words = list(struct.unpack_from(f"<{min(4, (len(code) - off) // 4)}I", code, off))
        for waiver in waivers:
            if waiver.matches(words):
                struct.pack_into(f"<{waiver.width}I", work, off, *waiver.canonical(words))
                applied[off] = waiver
                covered = off + 4 * waiver.width
                break
    if not applied:
        return first, first, shipped_bad, []

    listing = disassemble(bytes(work), objdump, arch, sym_name)
    clean = {off: (text, ndw, note) for off, text, ndw, note in scan_listing(listing)[0]}
    ok = not judge_listing(listing, len(code), complete)
    for off, waiver in applied.items():
        # the canonical form is the listed instruction, of the listed width, and LLVM has nothing to say about it
        text, ndw, note = clean.get(off, ("", 0, ""))
        ok = ok and text.split()[:1] == [waiver.mnemonic] and ndw == waiver.width and not note
    if not ok:
        return first, first, shipped_bad, []
    waived = [(off, applied[off].name, clean[off][0]) for off in sorted(applied)]
    return first, listing, [], waived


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


def verify_bin(path: Path, objdump: str, arch: str, skip_desc: int, strict: bool = False, data_tail: int = 0) -> int:
    raw = path.read_bytes()
    code = raw[skip_desc:]
    assert len(code) > 0 and len(code) % 4 == 0, f"bad code length {len(code)}"
    if data_tail:
        if strict or data_tail < 0 or data_tail % 4 or data_tail >= len(code):
            why = "--strict takes no data" if strict else f"not a multiple of 4 inside the {len(code)} code bytes"
            print(f"VERIFY FAIL ({arch}): --data-tail {data_tail}: {why}", file=sys.stderr)
            return 1
        code = code[:-data_tail]
    out, clean, bad, waived = decode_checked(code, objdump, arch, strict, path.stem)
    print(out)
    if bad:
        print("VERIFY FAIL — invalid/unknown instructions:", file=sys.stderr)
        for off, text in bad:
            print(f"  +0x{off:04x}: {text}" if off >= 0 else f"  {text}", file=sys.stderr)
        return 1
    insns = parse_listing(clean)
    if not any(text.split()[0] == "s_endpgm" for _off, text in insns):
        print(f"VERIFY FAIL ({arch}): missing s_endpgm terminator in kernel instruction stream", file=sys.stderr)
        return 1
    if (strict or data_tail) and insns[-1][1].split()[0] != "s_endpgm":
        what = "--strict requires the stream" if strict else "the instructions in front of --data-tail have"
        print(f"VERIFY FAIL ({arch}): {what} to end with s_endpgm", file=sys.stderr)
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
    data = f"; {data_tail} bytes of declared data behind them, not judged" if data_tail else ""
    print(f"RDNA VERIFY PASS: {path.name} ({len(code)} bytes, 0 invalid instructions on {arch}{data})")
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
        help="accept no non-canonical encoding, no note of the disassembler and no v_illegal, and require the "
        "stream to end with s_endpgm",
    )
    ap.add_argument(
        "--data-tail",
        type=int,
        default=0,
        metavar="BYTES",
        help="the last BYTES bytes of the stream are a constant table: not judged, and the instructions in front "
        "of them must end with s_endpgm (not with --strict)",
    )
    args = ap.parse_args()
    sys.exit(verify_bin(args.bin_file, args.objdump, args.arch, args.skip_desc, args.strict, args.data_tail))


if __name__ == "__main__":
    main()
