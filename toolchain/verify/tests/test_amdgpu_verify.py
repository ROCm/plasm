#!/usr/bin/env python3
"""Tests of toolchain/verify/amdgpu.py: raw words and a missing s_endpgm fail on every architecture.

CPU-only; needs llvm-objdump (LLVM=<dir>, default /opt/rocm/llvm/bin). With NASM available it also
re-checks the one shipping gfx1201 kernel that relies on a reviewed non-canonical encoding.

No word and no line of a listing is skipped: zero words are listed and judged (v_illegal fails in
front of the last s_endpgm), an instruction llvm-objdump prints with a remark in its operands or
with a note behind its encoding fails (the alignment note of a scalar pair only with --strict), a
tensor instruction with a made-up literal fails, and a line the verifier cannot read fails.

The waiver list (amdgpu.WAIVERS) is tested entry by entry: the reviewed encoding passes and is
reported, and its near neighbours do not: another filler value, the filler in only one of two
unused fields, the neighbouring opcodes, a truncated instruction, another target, --strict. A word
that LLVM decodes with an `Invalid` operand is never waived, whatever its opcode. The expected
result of a neighbour comes from a reading of llvm-objdump's output that this file does itself
(llvm_accepts), not from the verifier under test.
"""

import contextlib
import io
import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "toolchain" / "verify"))
import amdgpu

OBJDUMP = str(Path(os.environ.get("LLVM", "/opt/rocm/llvm/bin")) / "llvm-objdump")
NOP = 0xBF800000
ENDPGM = {"gfx1201": 0xBFB00000, "gfx1250": 0xBFB00000, "gfx1151": 0xBFB00000, "gfx1100": 0xBFB00000,
          "gfx1030": 0xBF810000, "gfx950": 0xBF810000, "gfx942": 0xBF810000, "gfx90a": 0xBF810000}  # fmt: skip
SRC1, SRC2 = 9, 18  # bit positions of the VOP3 source fields in the second dword

# One shipping example of every entry of amdgpu.WAIVERS: (architecture, dwords, unused fields, note)
APPROVED = (
    ("gfx1201", [0xD7690030, 0x02025328], (SRC2,), "vop3-unused-src:v_cvt_pk_fp8_f32"),
    ("gfx1250", [0xD7690006, 0x02020F06], (SRC2,), "vop3-unused-src:v_cvt_pk_fp8_f32"),
    ("gfx1250", [0xD5EE0822, 0x02010110], (SRC1, SRC2), "vop3-unused-src:v_cvt_pk_f32_fp8_e64"),
    ("gfx1250", [0xD7600021, 0x0201030A], (SRC2,), "vop3-unused-src:v_readlane_b32"),
    ("gfx1250", [0xD7600020, 0x0201010A], (SRC2,), "vop3-unused-src:v_readlane_b32"),  # lane 0: src1 is 0x80 too
    ("gfx1250", [0xCC350000, 0x02023318, 0xCC336000, 0x04022108], (SRC2,),
     "vop3-unused-src:v_wmma_scale_f32_16x16x128_f8f6f4"),
    ("gfx1250", [0xD0710001, 0x7C100000, 0x7C7C2820], (), "tdm-null-fill:tensor_load_to_lds"),
    ("gfx1250", [0xD76D0020, 0x02024120], (SRC2,), "vop3-unused-src:v_cvt_pk_bf16_f32"),
    ("gfx1250", [0xD6A90060, 0x02023D20], (SRC2,), "vop3-unused-src:v_cvt_scale_pk8_bf16_fp8"),
    ("gfx1250", [0xD6A00058, 0x0202E168], (SRC2,), "vop3-unused-src:v_cvt_scale_pk8_bf16_fp4"),
    ("gfx1250", [0xD71F000C, 0x02010012], (SRC2,), "vop3-unused-src:v_mbcnt_lo_u32_b32"),
    ("gfx1250", [0xD5160204, 0x02022104], (SRC2,), "vop3-unused-src:v_max_num_f32_e64"),
    ("gfx1250", [0xCC08403C, 0x1A022310], (SRC2,), "vop3-unused-src:v_pk_min_i16"),
    ("gfx1250", [0xCC284010, 0x1A024110], (SRC2,), "vop3-unused-src:v_pk_mul_f32"),
    ("gfx1250", [0xCC294010, 0x1A024110], (SRC2,), "vop3-unused-src:v_pk_add_f32"),
)  # fmt: skip
# llvm-objdump line: text, offset, encoding, and what follows the encoding (a branch target, a note)
LINE_RE = re.compile(r"^\t(?P<text>\S.*?)\s*// [0-9A-F]{12}:(?: [0-9A-F]{8})+(?P<tail>.*)$")


def verify(words, arch, strict=False, data_tail=0):
    """(exit status, text printed) of amdgpu.verify_bin for a code stream given as dwords."""
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "k.bin"
        path.write_bytes(struct.pack(f"<{len(words)}I", *words))
        out = io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(out):
            rc = amdgpu.verify_bin(path, OBJDUMP, arch, 0, strict, data_tail)
    return rc, out.getvalue()


def llvm_accepts(words, arch):
    """True when llvm-objdump decodes every word of the stream, as shipped, to a clean instruction.

    This file's own reading of the listing (not the verifier's): no raw word, no remark in the
    operands, no note behind the encoding, no v_illegal in front of the last s_endpgm.
    """
    with tempfile.TemporaryDirectory() as tmp:
        obj = Path(tmp) / "k.o"
        obj.write_bytes(amdgpu.wrap_amdgpu_elf(struct.pack(f"<{len(words)}I", *words), "kernel", arch))
        mcpu = "gfx1250" if arch.startswith("gfx1250") else arch
        out = subprocess.check_output([OBJDUMP, "-d", "-z", f"--mcpu={mcpu}", str(obj)], text=True)
    lines = [m for m in map(LINE_RE.match, out.splitlines()) if m]
    texts = [m.group("text") for m in lines]
    assert texts and "..." not in out, out
    last_end = max((i for i, t in enumerate(texts) if t.split()[0] == "s_endpgm"), default=len(texts))
    for i, m in enumerate(lines):
        text = m.group("text")
        if (
            text.startswith(".")
            or "/*" in re.sub(r"/\*v\d+\*/", "", text)
            or "<unknown>" in text
            or ";" in m.group("tail")
        ):
            return False
        if (text.split()[0] == "v_illegal" and i < last_end) or (text.startswith("tensor_") and "lit" in text):
            return False
    return True


def not_waived(what, words, arch):
    """A neighbour of a waived encoding: LLVM alone decides, and no waiver is reported."""
    stream = [NOP, *words, NOP, ENDPGM[arch]]
    rc, text = verify(stream, arch)
    want = 0 if llvm_accepts(stream, arch) else 1
    assert rc == want and "VERIFY NOTE" not in text, f"{arch}: {what}: exit {rc}, LLVM says {want}\n{text[-500:]}"
    assert rc == 0 or "VERIFY FAIL" in text, f"{arch}: {what}\n{text[-300:]}"
    return want


def main():
    checks = 0
    for arch, end in ENDPGM.items():
        cases = (
            ("valid stream", [NOP, end], 0),
            ("raw words 0xDEADBEEF 0xCAFEBABE", [0xDEADBEEF, 0xCAFEBABE, NOP, end], 1),
            ("one raw word between valid instructions", [NOP, 0xDEADBEEF, NOP, end], 1),
            ("raw word after s_endpgm", [NOP, end, 0xDEADBEEF], 1),
            ("no s_endpgm", [NOP, NOP], 1),
        )
        for what, words, want in cases:
            rc, text = verify(words, arch)
            assert rc == want, f"{arch}: {what}: exit {rc}, expected {want}\n{text[-600:]}"
            if want:
                assert "VERIFY FAIL" in text and "VERIFY PASS" not in text, f"{arch}: {what}\n{text[-400:]}"
            checks += 1
        # --strict also wants s_endpgm to be the last instruction
        assert verify([end, NOP], arch)[0] == 0 and verify([end, NOP], arch, strict=True)[0] == 1, arch
        checks += 2
        # a constant table behind the code is data only when it is declared (--data-tail), with its exact
        # size, and the instructions end with s_endpgm right in front of it
        table = [0x3F800000, 0x38F22CE1, 0xDEADBEEF]
        tail = 4 * len(table)
        rc, text = verify([NOP, end, *table], arch, data_tail=tail)
        assert rc == 0 and f"{tail} bytes of declared data" in text, f"{arch}: a declared table\n{text[-400:]}"
        assert "deadbeef" not in text.lower(), f"{arch}: the table is listed as instructions"
        refused = (
            ("the table, not declared", [NOP, end, *table], 0, False),
            ("a raw word in front of the table", [NOP, 0xDEADBEEF, end, *table], tail, False),
            ("an instruction between s_endpgm and the table", [NOP, end, NOP, *table], tail, False),
            ("no s_endpgm in front of the table", [NOP, NOP, *table], tail, False),
            ("a table declared one word short", [NOP, end, *table], tail - 4, False),
            ("a table declared one word long", [NOP, end, *table], tail + 4, False),
            ("a table that is the whole stream", table, tail, False),
            ("a size that is not a multiple of 4", [NOP, end, *table], tail - 1, False),
            ("a table with --strict", [NOP, end, *table], tail, True),
        )
        for what, words, size, strict in refused:
            rc, text = verify(words, arch, strict, data_tail=size)
            assert rc == 1 and "VERIFY FAIL" in text and "VERIFY PASS" not in text, f"{arch}: {what}\n{text[-400:]}"
        checks += 2 + len(refused)

    # --- nothing in a listing is skipped -----------------------------------------------------------------------
    # s_setpc_b64 with the odd register s3 as its 64-bit operand: llvm-objdump prints `s[2:3]` and a note
    # that the register is not aligned. The line used to be dropped, and the word was never judged. It is
    # an instruction; with --strict, where register use is read from the operands, the note is an error.
    setpc_s3 = {"gfx1030": 0xBE802003, "gfx950": 0xBE801D03, "gfx942": 0xBE801D03, "gfx90a": 0xBE801D03}
    for arch, end in ENDPGM.items():
        modern = arch not in ("gfx950", "gfx942", "gfx90a")  # gfx10 and later: the all-zero word is v_illegal
        odd = setpc_s3.get(arch, 0xBE804803)
        rc, text = verify([NOP, odd, NOP, end], arch)
        assert rc == 0 and "isn't aligned 3" in text, f"{arch}: the line with the note is not in the listing"
        rc, text = verify([NOP, odd, NOP, end], arch, strict=True)
        assert rc == 1 and "isn't aligned 3" in text and "VERIFY PASS" not in text, f"{arch}\n{text[-400:]}"
        assert verify([NOP, odd - 1, NOP, end], arch, strict=True)[0] == 0, f"{arch}: the jump through s[2:3]"
        # a note does not hide what is wrong with the line it is on: raw data, an invalid operand
        for words in ([0xF4337BD1], [0xBEB341B2]) if arch in ("gfx1201", "gfx1250") else ():
            for strict in (False, True):
                rc, text = verify([NOP, *words, NOP, end], arch, strict)
                assert rc == 1 and "isn't aligned" in text, f"{arch} {hex(words[0])} strict={strict}\n{text[-400:]}"
                checks += 1
        # zero words are listed, one by one, and judged: v_illegal on gfx10 and later, an ordinary
        # v_cndmask_b32 on gfx9. Behind the last s_endpgm they are padding, which only --strict refuses.
        for strict in (False, True):
            rc, text = verify([NOP, *[0] * 8, end], arch, strict)
            assert rc == (1 if modern else 0) and "\t..." not in text, f"{arch} strict={strict}\n{text[-400:]}"
            assert text.count("v_illegal" if modern else "v_cndmask_b32") >= 8, f"{arch}: zero words are not listed"
            assert verify([NOP, 0, end], arch, strict)[0] == (1 if modern else 0), f"{arch}: one zero word"
            assert verify([NOP, end, 0, 0, 0, 0], arch, strict)[0] == (1 if strict else 0), f"{arch}: zero padding"
            assert verify([NOP, end, 0, 0, NOP, end], arch, strict)[0] == (1 if modern else 0), arch
            checks += 4
        checks += 3
    # a remark of the disassembler in the operands is an error whether or not it says "invalid" ...
    remarks = (
        ("gfx1201", [0x020004FA, 0xFF013001], "wave_shl is not supported"),
        ("gfx1250", [0x020004FA, 0xFF013C01], "is not supported"),
        ("gfx1100", [0x020004FA, 0xFF014201], "is not supported"),
        ("gfx1030", [0x7E0402FA, 0xFF013001], "wave_shl is not supported"),
        ("gfx942", [0x000004FA, 0xFF016001], "is not supported"),
        ("gfx90a", [0x080004FA, 0xFF000001], "only supports"),
    )
    for arch, words, remark in remarks:
        for strict in (False, True):
            rc, text = verify([NOP, *words, NOP, ENDPGM[arch]], arch, strict)
            assert rc == 1 and remark in text and "VERIFY PASS" not in text, f"{arch}: {remark}\n{text[-500:]}"
            checks += 1
    # ... except the register alias gfx1250 prints behind a VGPR above v255
    rc, text = verify([0xBF8600FF, 0x7E020303, NOP, ENDPGM["gfx1250"]], "gfx1250")
    assert rc == 0 and "/*v769*/" in text, text[-300:]
    # tensor instructions take register groups: a byte that is no register makes LLVM print a "literal"
    # assembled from the instruction's own dwords, without any remark
    end = ENDPGM["gfx1250"]
    for words, want in (([0xD0710001, 0x00100000, 0x7C7C2820], 0), ([0xD0710001, 0x00100000, 0x10182820], 0),
                        ([0xD0710001, 0x00100000, 0x7C7C28FE], 1), ([0xD0710001, 0x7C100000, 0x7C7C28FE], 1),
                        ([0xD0710001, 0x00100000, 0x7C7CFE20], 1), ([0xD0710001, 0x7C100000, 0xFE7C2820], 1)):  # fmt: skip
        for strict in (False, True):
            rc, text = verify([NOP, *words, NOP, end], "gfx1250", strict)
            assert rc == (1 if strict and words[1] >> 24 else want) and (rc or "lit64" not in text), (
                f"tensor {[hex(w) for w in words]} strict={strict}: exit {rc}\n{text[-400:]}"
            )
            checks += 1
    # the listing itself: a line that is neither an instruction nor part of the frame is an error, so is a
    # gap, an elision or a short listing, and an instruction line with any other note than the alignment one
    frame = "\nk.o:\tfile format elf64-amdgpu\n\nDisassembly of section .text:\n\n0000000000000000 <kernel>:\n"
    line = "\t{}  // {:012X}: {}\n".format
    good = frame + line("s_nop 0", 0, "BF800000") + line("s_endpgm", 4, "BFB00000")
    assert amdgpu.judge_listing(good, 8, True) == [] and amdgpu.parse_listing(good) == [(0, "s_nop 0"), (4, "s_endpgm")]
    two_words = frame + line("s_mov_b32 s2, 0x12345678", 0, "BE8200FF 12345678") + line("s_endpgm", 8, "BFB00000")
    assert amdgpu.judge_listing(two_words, 12, True) == [] and amdgpu.scan_listing(two_words)[0][0][2] == 2
    branch = frame + "\ts_branch 0  // 000000000000: BFA00000 <kernel+0x4>\n" + line("s_endpgm", 4, "BFB00000")
    assert amdgpu.judge_listing(branch, 8, True) == []
    aligned = frame + "\ts_setpc_b64 s[2:3]  // 000000000000: BE804803 ; Warning: SGPR_64: scalar reg isn't aligned 3\n"
    assert amdgpu.judge_listing(aligned, 4, False) == [] and amdgpu.judge_listing(aligned, 4, True)
    padded = good + line("v_illegal", 8, "00000000")
    assert amdgpu.judge_listing(padded, 12, False) == [] and amdgpu.judge_listing(padded, 12, True)
    for what, listing, nbytes, needle in (
        ("an unreadable line", good + "\ts_new_form s2 @ 000000000008\n", 8, "unreadable listing line"),
        ("another note", frame + "\ts_setpc_b64 s[2:3]  // 000000000000: BE804803 ; Warning: odd\n", 4, "Warning: odd"),
        ("a note behind a branch target", frame + "\ts_branch 0  // 000000000000: BFA00000 <kernel+0x4> ; hm\n", 4,
         "; hm"),
        ("an elided run", frame + line("s_nop 0", 0, "BF800000") + "\t\t...\n" + line("s_endpgm", 28, "BFB00000"),
         32, "not listed as instructions"),
        ("a gap", frame + line("s_nop 0", 0, "BF800000") + line("s_endpgm", 8, "BFB00000"), 12, "4 byte(s)"),
        ("a short listing", good, 12, "covers 8 of 12"),
        ("v_illegal in front of s_endpgm", frame + line("v_illegal", 0, "00000000") + line("s_endpgm", 4, "BFB00000"),
         8, "v_illegal"),
        ("a remark", frame + line("v_mov_b32_dpp v2, v1 /* not supported */ row_mask:0xf", 0, "7E0402FA FF013001"),
         8, "not supported"),
    ):  # fmt: skip
        bad = amdgpu.judge_listing(listing, nbytes, False)
        assert bad and any(needle in why for _off, why in bad), f"{what}: {bad}"
        checks += 1

    # --- a word LLVM decodes with an invalid operand is an error, never a waiver ---------------------------
    # v_cndmask_b32_e64 v1, s1, s2, <inline constant 0 where a mask register is required>: the rewrite
    # that used to clear "unused" VOP3 source fields turned it into a valid instruction with another mask.
    for arch in ("gfx1201", "gfx1250"):
        end = ENDPGM[arch]
        for words in ([0xD5010001, 0x02000401, end], [NOP, 0xD5010001, 0x02000401, NOP, end]):
            for strict in (False, True):
                rc, text = verify(words, arch, strict)
                assert rc == 1 and "Invalid immediate" in text and "VERIFY NOTE" not in text, (
                    f"{arch} strict={strict}: an invalid immediate was accepted\n{text[-500:]}"
                )
                assert "VERIFY PASS" not in text
                checks += 1
        # the same invalid operand in front of, and behind, an encoding that IS waived: still an error
        approved = next(w for a, w, _f, _n in APPROVED if a == arch)
        for words in ([0xD5010001, 0x02000401, *approved, end], [*approved, 0xD5010001, 0x02000401, end]):
            rc, text = verify(words, arch)
            assert rc == 1 and "VERIFY NOTE" not in text, f"{arch}: invalid operand beside a waiver\n{text[-500:]}"
            checks += 1

    # --- every approved exception, and its near neighbours -----------------------------------------------------
    assert {(a, n.split(":")[1]) for a, _w, _f, n in APPROVED} == {
        (a, w.mnemonic) for a, ws in amdgpu.WAIVERS.items() if a != "gfx1250-strict" for w in ws
    }, "APPROVED does not cover amdgpu.WAIVERS entry by entry"
    assert amdgpu.WAIVERS["gfx1250-strict"] is amdgpu.WAIVERS["gfx1250"]
    elsewhere = [0, 0]  # approved encodings on a target without the entry: decoded by LLVM anyway, refused
    for arch, words, unused, note in APPROVED:
        end = ENDPGM[arch]
        rc, text = verify([NOP, *words, NOP, end], arch)
        assert rc == 0 and f"{note} x1" in text and "VERIFY NOTE" in text, f"{arch} {note}\n{text[-500:]}"
        assert not llvm_accepts([NOP, *words, NOP, end], arch), f"{note}: LLVM decodes it; the waiver is not needed"
        assert verify([NOP, *words, end], arch, strict=True)[0] == 1, f"--strict accepted {note}"
        rc, text = verify([*words, *words, end], arch)  # back to back
        assert rc == 0 and f"{note} x2" in text, f"{arch} {note} twice\n{text[-500:]}"
        checks += 4
        # the canonical form (filler cleared) needs no waiver
        canon = list(words)
        if unused:
            for shift in unused:
                canon[1] &= ~(0x1FF << shift)
        else:
            canon[1] &= 0x00FF0000
        rc, text = verify([*canon, end], arch)
        assert rc == 0 and "VERIFY NOTE" not in text, f"{note}: canonical form\n{text[-400:]}"
        checks += 1

        # another value in the unused field(s)
        for shift in unused:
            for filler in (0x81, 0x7F, 0xC1, 0xFF, 0x100, 0x180):
                mutant = list(words)
                mutant[1] = (mutant[1] & ~(0x1FF << shift)) | (filler << shift)
                assert not_waived(f"{note} with 0x{filler:x} in the unused field", mutant, arch) == 1
                checks += 1
        if len(unused) == 2:  # the filler in only one of the two unused fields
            for shift in unused:
                mutant = list(words)
                mutant[1] &= ~(0x1FF << shift)
                assert not_waived(f"{note} with one unused field cleared", mutant, arch) == 1
                checks += 1
        if not unused:  # the tensor load: other fill byte, stray low bits, another first dword
            for mutant in ([words[0], (words[1] & 0x00FFFFFF) | 0x7B000000, words[2]],
                           [words[0], words[1] | 0x00000001, words[2]],
                           [words[0], words[1] | 0x00007C00, words[2]],
                           [words[0] + 1, words[1], words[2]],
                           [words[0] ^ 0x00010000, words[1], words[2]]):  # fmt: skip
                not_waived(f"{note} mutated to {[hex(w) for w in mutant]}", mutant, arch)
                checks += 1
        # the neighbouring opcodes with the same filler (unless the neighbour is an entry of its own, as
        # v_pk_add_f32 is of v_pk_mul_f32), and the other encoding class
        for delta in (-0x10000, 0x10000, -0x20000, 0x20000):
            if any((words[0] + delta) & w.dw0_mask == w.dw0_value for w in amdgpu.WAIVERS[arch]):
                continue
            not_waived(f"{note}: opcode {delta >> 16:+d}", [words[0] + delta, *words[1:]], arch)
            checks += 1
        not_waived(f"{note}: other encoding class", [words[0] ^ 0x18000000, *words[1:]], arch)
        checks += 1
        # truncated: the stream ends inside the instruction, or its tail is another instruction
        for cut in range(1, len(words)):
            for tail in ([end], [NOP, end]):
                stream = [*words[:cut], *tail]
                rc, text = verify(stream, arch)
                want = 0 if llvm_accepts(stream, arch) else 1
                if len(words) == 2 or cut == 1:
                    want = 1  # the first dword alone is raw data and stays raw data
                assert rc == want and (rc or "VERIFY NOTE" not in text), (
                    f"{arch} {note}: cut after {cut} dword(s), tail {len(tail)}: exit {rc}\n{text[-400:]}"
                )
                checks += 1
        # a waiver belongs to its target: elsewhere LLVM alone decides (on gfx1030, for one, the dwords of
        # v_cvt_pk_bf16_f32 are an ordinary v_add3_u32 with the constant 0 as its third source)
        for other, other_end in ENDPGM.items():
            if not any(a == other and n == note for a, _w, _f, n in APPROVED):
                stream = [*words, other_end]
                rc, text = verify(stream, other)
                want = 0 if llvm_accepts(stream, other) else 1
                assert rc == want and "VERIFY NOTE" not in text, f"{note} on {other}: exit {rc}\n{text[-400:]}"
                elsewhere[want] += 1
                checks += 1

    assert elsewhere[1] > 80 and elsewhere[0] < 12, elsewhere
    # the two checks on the canonical form, shown with entries that are wrong on purpose: the name it must
    # decode to, and its width
    fp8_1201 = [0xD7690030, 0x02025328, ENDPGM["gfx1201"]]
    real = amdgpu.WAIVERS["gfx1201"]
    try:
        for wrong in (amdgpu.Waiver("x", "v_cvt_pk_f32_fp8", 2, amdgpu.OPCODE_MASK, 0xD7690000, *amdgpu._UNUSED_SRC2),
                      amdgpu.Waiver("x", "v_cvt_pk_fp8_f32", 3, amdgpu.OPCODE_MASK, 0xD7690000, *amdgpu._UNUSED_SRC2)):  # fmt: skip
            amdgpu.WAIVERS["gfx1201"] = (wrong,)
            rc, text = verify(fp8_1201, "gfx1201")
            assert rc == 1 and "VERIFY NOTE" not in text, f"a waiver for {wrong.mnemonic} x{wrong.width} was applied"
            checks += 1
    finally:
        amdgpu.WAIVERS["gfx1201"] = real
    assert verify(fp8_1201, "gfx1201")[0] == 0
    # the canonical form must be the instruction of the listed width: here its second dword takes a literal
    for arch in ("gfx1201", "gfx1250"):
        rc, text = verify([0xD7690030, 0x020252FF, 0x3F800000, ENDPGM[arch]], arch)
        assert rc == 1 and "VERIFY NOTE" not in text, f"{arch}: a waived instruction with a literal operand"
    # the tail of a waived instruction is not the start of another one
    rc, text = verify([0xD0710001, 0x7C100000, 0x7C7C2821, ENDPGM["gfx1250"]], "gfx1250")
    assert rc == 1 and "VERIFY NOTE" not in text, text[-300:]
    checks += 3

    # look-alikes that no entry covers stay errors
    fp8 = [0xD7690030, 0x02025328]
    not_covered = (
        ("gfx1201", [0xD7FF0030, 0x02025328]),  # VOP3 with the 0x80 filler but an opcode LLVM does not know
        ("gfx1201", [0xD7690030, 0x04025328]),  # another value in the unused field
        ("gfx1250", [0xD0710001, 0x7B000000, 0x7C7C1000]),  # tensor_load_to_lds with another filler byte
        ("gfx1201", [0xD0710001, 0x7C000000, 0x7C7C1000]),  # the gfx1250 entry does not apply to gfx1201
        ("gfx950", fp8),  # no entry at all for gfx950
        ("gfx942", fp8),
        ("gfx1030", fp8),
    )
    for arch, words in not_covered:
        rc, text = verify(words + [ENDPGM[arch]], arch)
        assert rc == 1, f"{arch}: {[hex(w) for w in words]} was accepted\n{text[-500:]}"
        checks += 1

    # the shipping kernel with the non-canonical v_cvt_pk_fp8_f32 (needs NASM to assemble it)
    nasm = os.environ.get("NASM") or shutil.which("nasm")
    kdir = ROOT / "arch" / "gfx1201" / "engines" / "qwen4-dflash2" / "kernels"
    if nasm and (kdir / "k_df_wmma_fp4_b8.asm").exists():
        with tempfile.TemporaryDirectory() as tmp:
            blob = Path(tmp) / "k_df_wmma_fp4_b8.bin"
            inc = [f"-I{ROOT / 'toolchain' / 'isa'}/", f"-I{kdir}/"]
            subprocess.check_call([nasm, *inc, "-f", "bin", str(kdir / "k_df_wmma_fp4_b8.asm"), "-o", str(blob)])
            out = io.StringIO()
            with contextlib.redirect_stdout(out), contextlib.redirect_stderr(out):
                rc = amdgpu.verify_bin(blob, OBJDUMP, "gfx1201", 256)
                rc_strict = amdgpu.verify_bin(blob, OBJDUMP, "gfx1201", 256, True)
            assert rc == 0 and "vop3-unused-src:v_cvt_pk_fp8_f32 x4" in out.getvalue(), out.getvalue()[-600:]
            assert rc_strict == 1, "--strict accepted a non-canonical encoding"
            checks += 2
    print(f"amdgpu.py verifier test PASS ({checks} checks, {len(ENDPGM)} architectures, "
          f"{len(APPROVED)} approved encodings with their neighbours)")  # fmt: skip


if __name__ == "__main__":
    main()
