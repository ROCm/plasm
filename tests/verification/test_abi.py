# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""System V AMD64 stack alignment in the assembled Linux KFD runtimes."""

import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from replay import ROOT, assemble

sys.path.insert(0, str(ROOT / "toolchain/verify"))
sys.path.insert(0, str(ROOT / "tools/prof"))
import kbundle
import plasm_prof_report
import x86_call_clobber as x86

CALLER = r"""
#include <stdint.h>
#include <stdio.h>
extern int64_t kfd_dispatch(uint64_t, uint64_t, uint32_t, uint32_t, uint32_t);
extern uint64_t entries[3];
int main(void) {
    int64_t result = kfd_dispatch(0, 0, 64, 64, 0);
    printf("dispatch %lu enqueue %lu sync %lu result %ld\n",
           entries[0] % 16, entries[1] % 16, entries[2] % 16, result);
    return !(entries[0] && entries[1] && entries[2] == entries[0] && result == 37);
}
"""


def check_calls(obj):
    """Propagate RSP mod 16 from each function entry through direct branches."""
    seen, calls = set(), set()
    symbols = subprocess.check_output(["nm", "-g", "--defined-only", obj.path], text=True)
    roots = {int(line.split()[0], 16) for line in symbols.splitlines() if line.split()[1] == "T"}
    # The hot-swap backend is a table of relative function offsets in .text.
    # The profiler calls its clock function through a runtime pointer.
    roots.update(
        addr
        for addr, name in obj.syms.items()
        if name == "kp_clock" or (name.startswith("kfd_hs_") and "." not in name)
    )
    pending = [(obj.index[addr], 8) for addr in roots if obj.syms[addr] != "kfd_hs_backend"]
    while pending:
        i, rsp = pending.pop()
        if (i, rsp) in seen:
            continue
        seen.add((i, rsp))
        ins = obj.insns[i]
        op = ins.mnemonic
        where = f"{obj.where(ins.addr)}: {ins.text}"
        if ins.is_branch():
            if op == "call":
                if rsp:
                    raise AssertionError(f"misaligned call (rsp mod 16 = {rsp}) at {where}")
                calls.add(ins.addr)
                if not ins.extern and ins.target in obj.index:
                    pending.append((obj.index[ins.target], 8))
                elif not ins.extern and not where.startswith("pp_calibrate."):
                    raise AssertionError(f"unresolved call at {where}")
            else:
                if ins.extern:
                    if rsp != 8:
                        raise AssertionError(f"misaligned tail transfer at {where}")
                elif ins.target in obj.index:
                    pending.append((obj.index[ins.target], rsp))
                else:
                    raise AssertionError(f"unresolved jump at {where}")
                if op == "jmp":
                    continue
        elif op in ("ret", "ud2") or obj.no_return(i):
            continue
        elif op in ("push", "pop"):
            if ins.ops == ["rsp"] or not ins.ops[0].startswith("r") or ins.ops[0].endswith("w"):
                raise AssertionError(where)
            rsp ^= 8
        elif op in ("add", "sub") and ins.ops[0] == "rsp":
            rsp = (rsp + (1 if op == "add" else -1) * int(ins.ops[1], 0)) % 16
        elif op == "lea" and ins.ops == ["rsp", "[rsp+0x8]"]:
            rsp ^= 8
        elif (
            op
            not in (
                "stc",
                "clc",
                "rdtsc",
                "rdtscp",
                "cpuid",
                "clflush",
                "clflushopt",
                "movnti",
                "vzeroupper",
                "xgetbv",
            )
            and "rsp" in x86.effects(op, ins.rep, ins.ops)[1]
        ):
            raise AssertionError(f"unknown stack change at {where}")
        pending.append((i + 1, rsp))
    missing = {ins.addr for ins in obj.insns if ins.mnemonic == "call"} - calls
    if missing or not calls:
        raise AssertionError(f"unvisited calls or empty call inventory: {sorted(missing)}")


class StackAlignment(unittest.TestCase):
    def test_calls(self):
        targets = [(arch, "kfd", ()) for arch in kbundle.TARGETS]
        targets += [(arch, "kfd_mgpu", ()) for arch in ("gfx1201", "gfx1250")]
        targets += [("gfx1201", "kfd_hotswap", ()), ("gfx1151", "kfd", ("KFD_KPROF",))]
        for arch, module, defines in targets:
            runtime = ROOT / "arch" / arch / "runtime"
            with self.subTest(arch=arch, module=module, defines=defines), tempfile.TemporaryDirectory() as tmp:
                src = runtime / f"{module}.asm"
                obj = assemble(Path(tmp), src, includes=(runtime, "hotswap", "tools/prof"), defines=defines)
                check_calls(x86.Obj(str(obj)))

    def test_dispatch(self):
        # Record the actual entry stack before each prologue. Stop at the
        # two callees before they access a device, leaving the wrapper intact.
        self.assertEqual(set(kbundle.TARGETS), {p.parents[1].name for p in ROOT.glob("arch/*/runtime/kfd.asm")})
        for arch in kbundle.TARGETS:
            runtime = ROOT / "arch" / arch / "runtime"
            with self.subTest(arch=arch), tempfile.TemporaryDirectory() as tmp:
                folder = Path(tmp)
                source = (runtime / "kfd.asm").read_text()
                for i, (label, stub) in enumerate(
                    (("dispatch", ""), ("enqueue", "xor eax,eax\nret\n"), ("sync", "mov eax,37\nret\n"))
                ):
                    entry = f"kfd_{label}:\n"
                    self.assertEqual(source.count(entry), 1)
                    source = source.replace(entry, entry + f"mov [rel entries+{8 * i}],rsp\n" + stub)
                asm = folder / "observe.asm"
                asm.write_text(source + "\nsection .bss\nalignb 8\nglobal entries\nentries: resq 3\n")
                obj = assemble(folder, asm, includes=(runtime,))
                exe = folder / "observe"
                subprocess.run(
                    ["gcc", "-no-pie", "-Wl,-z,noexecstack", "-o", exe, obj, "-x", "c", "-"],
                    text=True,
                    input=CALLER,
                    check=True,
                )
                output = subprocess.check_output([exe], text=True, timeout=10)
                self.assertEqual(output, "dispatch 8 enqueue 8 sync 8 result 37\n")

    def test_profiler(self):
        # The gfx1250 runtime includes this assembly. Exercise the enabled
        # path with a CPU completion and a synthetic backend clock.
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            obj = assemble(folder, Path("tools/prof/plasm_prof.asm"), includes=("tools/prof",))
            exe = folder / "profiler"
            fixture = Path(__file__).with_name("profiler.c")
            subprocess.run(["gcc", "-O2", "-no-pie", "-Wl,-z,noexecstack", "-o", exe, obj, fixture], check=True)
            output = folder / "profile.bin"
            subprocess.run(
                [exe], cwd=folder, env={"PLASM_KPROF": "2", "PLASM_KPROF_OUT": str(output)}, check=True, timeout=10
            )
            profile = plasm_prof_report.parse(output)
            self.assertFalse(profile.truncated)
            self.assertEqual((profile.backend, profile.header["mode"]), ("cpu-fixture", 2))
            self.assertEqual(len(profile.disp), 1)
            queue, start, end, code, _, step, grid, block, tag, flags = profile.disp[0]
            self.assertEqual((queue, start, end, step, grid, block, tag, flags), (0, 100, 200, 0, 256, 64, 17, 0))
            self.assertEqual(profile.knames[code], "fixture")
            self.assertEqual(profile.blobs[code], b"\xa5" + bytes(4095))
            self.assertEqual(
                [(flag, profile.strings[key]) for _, flag, key, _, _ in profile.host[:2]], [(0, "test"), (1, "test")]
            )
            self.assertEqual(profile.calib[0][0][:4], (400, 23, 50, 1000000000))
            self.assertEqual(profile.stats[0][0], 0)
