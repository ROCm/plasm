# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Compare shared contracts to assembled tables, descriptor macros, LLVM and the Python verifier."""

import re
import struct
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from replay import LLVM, PLASM, ROOT, assemble, compare, fields

sys.path.insert(0, str(ROOT / "toolchain/verify"))
import kbundle

MACROS = {
    "gfx1030": ("rdna2_gfx1030.inc", "RDNA4_KERNEL_DESC"),
    "gfx1201": ("rdna4_gfx12.inc", "RDNA4_KERNEL_DESC"),
    "gfx1250": ("gfx1250_strict.inc", "GFX1250_KERNEL_DESC"),
    "gfx950": ("cdna4_gfx950.inc", "CDNA4_KERNEL_DESC"),
    "gfx942": ("cdna3_gfx942.inc", "CDNA4_KERNEL_DESC"),
    "gfx90a": ("cdna2_gfx90a.inc", "CDNA4_KERNEL_DESC"),
}


def llvm_descriptor(folder, target, vectors, scalars):
    extra = ""
    if target.rsrc3_kind == kbundle.KB_R3_ACCUM:
        extra = f".amdhsa_accum_offset {(vectors + 3) // 4 * 4}"
    source = f"""
    .text
    .globl probe
    .type probe,@function
probe:
    s_endpgm
    .size probe, .-probe
    .rodata
    .p2align 6
    .amdhsa_kernel probe
      .amdhsa_user_sgpr_count 2
      .amdhsa_user_sgpr_kernarg_segment_ptr 1
      .amdhsa_next_free_vgpr {vectors}
      .amdhsa_next_free_sgpr {scalars}
      {extra}
    .end_amdhsa_kernel
"""
    obj = folder / "probe.o"
    subprocess.run(
        [
            LLVM / "llvm-mc",
            "-triple=amdgcn-amd-amdhsa",
            f"-mcpu={target.name}",
            *target.mc_attrs,
            "-filetype=obj",
            "-o",
            obj,
        ],
        input=source,
        text=True,
        check=True,
        timeout=30,
    )
    desc, code = kbundle.elf_code_object(obj.read_bytes(), "probe")
    return kbundle.parse_descriptor(desc), code


class Targets(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.folder = Path(tmp.name)

    def test_verifier_status(self):
        # Run the actual make loops in isolation with a deceptive verifier.
        # A final line saying PASS must never mask a failing exit status.
        tools = self.folder / "toolchain/verify"
        tools.mkdir(parents=True)
        for script in ("amdgpu.py", "rdna.py"):
            (tools / script).write_text("print('injected PASS')\nraise SystemExit(3)\n")
        (self.folder / "probe.bin").touch()
        recipes = (
            "arch/gfx1201/engines/dense/Makefile",
            "arch/gfx1201/engines/qwen4-dflash2/Makefile",
            "arch/gfx1201/engines/qwen4-dflash2/Makefile_e2e",
            "arch/gfx1201/engines/qwen4-exl3/Makefile_exl3",
            "arch/gfx1250/engines/ergo/serve/dspark/Makefile",
            "arch/gfx1250/engines/kimi_k3/Makefile",
            "arch/gfx1250/engines/muse_spark/Makefile",
            "arch/gfx1250/engines/muse_spark/dflash2/Makefile",
            "arch/gfx950/engines/dense/Makefile",
            "arch/gfx950/engines/kimi_k3/Makefile",
            "arch/gfx950/engines/qwen4/Makefile",
            "arch/gfx950/engines/qwen4/kernels/Makefile.dflash",
            "arch/gfx950/engines/qwen4/kernels/Makefile.gdn",
            "arch/gfx950/engines/qwen4/kernels/Makefile.gemv",
            "arch/gfx950/engines/qwen4/kernels/Makefile.misc",
            "arch/gfx950/engines/qwen4/kernels/Makefile.moe",
        )
        for path in recipes:
            with self.subTest(path=path):
                lines = (ROOT / path).read_text().splitlines()
                [at] = [i for i, line in enumerate(lines) if re.search(r"verify/(amdgpu|rdna)\.py", line)]
                start = max(i for i in range(at) if lines[i].startswith("\t@for "))
                end = next(i for i in range(at, len(lines)) if lines[i].strip() == "done")
                variables = re.findall(r"\$\((\w+)\)", lines[start])
                self.assertTrue(variables)
                result = subprocess.run(
                    ["make", "-f", "-", "ROOT=.", "BUILD=.", *(f"{var}=probe" for var in variables)],
                    input="test:\n" + "\n".join(lines[start : end + 1]) + "\n",
                    text=True,
                    cwd=self.folder,
                    capture_output=True,
                    check=False,
                    timeout=10,
                )
                self.assertIn("injected PASS", result.stdout, result.stderr)
                self.assertNotEqual(result.returncode, 0)

    def test_every_target(self):
        src = self.folder / "table.asm"
        src.write_text('bits 64\n%include "kbundle.inc"\nKB_TARGET_TABLE\n')
        rows = assemble(self.folder, src, includes=["hotswap"], flat=True).read_bytes()
        names = list(kbundle.TARGETS)
        self.assertEqual(set(names), {p.name for p in (ROOT / "arch").glob("gfx*") if p.is_dir()})
        self.assertEqual(len(names) * 64, len(rows))
        cases = [("targets", fields(*names))]
        for index, name in enumerate(names):
            row = rows[index * 64 : index * 64 + 64]
            self.assertEqual(row, kbundle.TARGETS[name].row(), name)
            self.assertEqual(row[48:56].rstrip(b"\0").decode(), name)
            reg = struct.unpack_from("<HHBB", row, 8)
            mask = struct.unpack_from("<I", row, 20)[0]
            lds, wg = struct.unpack_from("<II", row, 36)
            cases.append((f"target {name}", fields(row[2], row[3], *reg, mask, 1 << row[30], lds, wg)))
            cases.append((f"resources {name}", fields(row[14], 1024 if name == "gfx1250" else reg[0])))
        compare(PLASM, cases)

    def test_llvm_counts_and_allocations(self):
        cases = []
        for name, t in kbundle.TARGETS.items():
            for word, v, s in [(2**32, 8, 2), (0, 0, 2), (0, t.vgpr_max + 1, 2), (0, 8, t.sgpr_max + 1)]:
                cases.append((fields("counts", name, word, v, s), "refused"))
            for v, s in ((1, 2), (8, 9), (9, 10), (16, 11), (17, 16), (96, 96), (256, 102)):
                d, code = llvm_descriptor(self.folder, t, v, s)
                self.assertEqual(struct.unpack("<I", code)[0], t.endpgm)
                r1, r2, r3 = d["rsrc1"], d["rsrc2"], d["rsrc3"]
                cases.append((fields("counts", name, r1 & ~1023, v, s), str(r1)))
                registers = fields("registers", name, r1, r2, r3)
                expected = fields(kbundle.allocated_vgprs(t, r1), kbundle.allocated_sgprs(t, r1))
                cases.append((fields(registers, v, s, 0, v, s, 0), expected))
                if t.wave == 32 and v < kbundle.allocated_vgprs(t, r1):
                    # Spare vector capacity cannot supply an accumulator file.
                    cases.append((fields(registers, v, s, 1, v, s, 1), "refused"))
                cases.append((fields(registers, v + 1, s, 0, v, s, 0), "refused"))
                cases.append((fields(registers, v, s + 1, 0, v, s, 0), "refused"))
                cases.append((fields(registers, v, 1, 0, v, 1, 0), "refused"))
                cases.append((fields("registers", name, r1, 30, r3, v, s, 0, v, s, 0), "refused"))
        compare(PLASM, cases)

    def test_engine_allocations(self):
        # Use the full allocation as the proposed vector count, without
        # inferring instruction-use high-water marks from the descriptor.
        base = Path("arch/gfx1250/engines")
        cases = []
        for kernel, allocated in [
            ("dsv41_flash/hc/hc_build/k_dsv41_router", 352),
            ("dsv41_flash/hc/hc_build/k_dsv41_router_big", 352),
            ("dsv41_flash/host/opus_build/k_dsv41_attn_a8w8_h16", 416),
            ("dsv41_flash/host/opus_build/k_dsv41_attn_a8w8_h16_inv", 416),
            ("ergo/serve/kernels/k_cb_gqa_pf_fp8_ergo", 736),
            ("ergo/serve/kernels/k_cb_gqa_verify_fp8_ergo", 1024),
        ]:
            blob = assemble(self.folder, base / f"{kernel}.asm", flat=True).read_bytes()
            desc = kbundle.parse_descriptor(blob)
            r1, r2, r3 = desc["rsrc1"], desc["rsrc2"], desc["rsrc3"]
            self.assertEqual(kbundle.allocated_vgprs(kbundle.TARGETS["gfx1250"], r1), allocated)
            regs = fields("gfx1250", r1, r2, r3, allocated, 2, 0, allocated, 2, 0)
            counts = fields("gfx1250", r1 & ~1023, allocated, 2)
            cases.extend(
                [
                    (f"registers {regs}", "refused"),
                    (f"engine-registers {regs}", fields(allocated, 106)),
                    (f"counts {counts}", "refused"),
                    (f"engine-counts {counts}", str(r1)),
                ]
            )
        for v in (257, 352, 416, 736, 1024):
            d, _ = llvm_descriptor(self.folder, kbundle.TARGETS["gfx1250"], v, 2)
            cases.append((fields("engine-counts gfx1250", d["rsrc1"] & ~1023, v, 2), str(d["rsrc1"])))
        cases.append(("engine-counts gfx1250 0 1025 2", "refused"))
        compare(PLASM, cases)

    def test_nasm_macros(self):
        cases = []
        for name, (inc, macro) in MACROS.items():
            t = kbundle.TARGETS[name]
            src = self.folder / f"{name}.asm"
            records = []
            for v in range(1, 257):
                s = 2 + (v % 101)
                acc = 8 if t.rsrc3_kind == kbundle.KB_R3_ACCUM else 0
                args = f"256, 24, 0, {v}, {s}, 0x80" + (f", {acc}" if acc else "")
                records.append((f"{macro} {args}", v, s, acc))
            src.write_text(f'bits 64\n%include "{inc}"\n' + "\n".join(rec[0] for rec in records) + "\n")
            data = assemble(self.folder, src, includes=["toolchain/isa"], flat=True).read_bytes()
            self.assertEqual(len(data), 64 * len(records))
            for i, (_, v, s, a) in enumerate(records):
                r3, r1, r2 = struct.unpack_from("<III", data, 64 * i + 44)
                total = (v + 3) // 4 * 4 + a if a else v
                cases.append((fields("counts", name, r1 & ~1023, total, s), str(r1)))
                expected = fields(kbundle.allocated_vgprs(t, r1), kbundle.allocated_sgprs(t, r1))
                cases.append((fields("registers", name, r1, r2, r3, v, s, a, v, s, a), expected))
        compare(PLASM, cases)

    def test_lds_and_launch(self):
        cases = []
        for name, t in kbundle.TARGETS.items():
            unit = 1 << t.lds_unit_log2
            for q, kind in [(kbundle.PM4, "pm4"), (kbundle.AQL, "aql")]:
                supported = q in t.queue_kinds()
                # Exercise replacement of a nonempty field on PM4, and all bits outside it.
                word = 0xA5FFFF84 if q == kbundle.PM4 else 0x84
                for size in range(0, t.lds_max + 1, unit):
                    for n in (size, size + 1, max(0, size - 1)):
                        ok = supported and n <= t.lds_max
                        value = str(kbundle.fold_lds(t, q, word, n)) if ok else "refused"
                        cases.append((fields("lds", name, kind, word, n), value))
                for n, mul, shr, wg in [(1, 1, 0, t.wave), (1028, 1, 2, 256), (4097, 3, 5, 1024)]:
                    active = (n * mul + (1 << shr) - 1) >> shr
                    groups = (active + wg - 1) // wg
                    expected = fields(active, groups, groups * wg) if supported else "refused"
                    cases.append((fields("grid", name, kind, n, mul, shr, wg), expected))
                for shape in ("0 1 0 64", "1 0 0 64", "1 1 32 64", "1 1 0 0", "1 1 0 65", "4294967295 1 0 64"):
                    cases.append((fields("grid", name, kind, shape), "refused"))
        cases.extend(
            [
                ("lds gfx1250 pm4 0 1024", "32768"),
                ("lds gfx1250 pm4 0 262144", "8388608"),
                ("lds gfx1250 aql 32768 1024", "refused"),
                ("lds gfx1250 aql 132 262144", "132"),
                ("grid gfx950 aql 1 1 0 32", "refused"),
                ("registers gfx1030 0 132 16 8 2 0 8 2 0", "refused"),
                ("registers gfx950 65 132 0 8 2 4 8 2 4", "refused"),
                ("pm4-grid gfx950 256 256", "refused"),
                ("pm4-grid gfx1201 0 256", "refused"),
                ("pm4-grid gfx1201 256 0", "refused"),
                ("pm4-grid gfx1201 4294967296 256", "refused"),
            ]
        )
        compare(PLASM, cases)
