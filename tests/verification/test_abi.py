# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""System V AMD64 stack alignment and balance in assembled host routines."""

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


# A thread-only exit in the worker would let main return after the join.
LOST_DISPATCH = r"""
#include <pthread.h>
#include <stdint.h>
extern void kfd_enqueue(uint64_t, uint64_t, uint32_t, uint32_t, uint32_t, uint32_t);
static void *worker(void *unused) {
    kfd_enqueue(0, 0, 256, 256, UINT32_MAX, 0);
    return 0;
}
int main(void) {
    pthread_t thread;
    if (pthread_create(&thread, 0, worker, 0)) return 2;
    if (pthread_join(thread, 0)) return 3;
    return 4;
}
"""


def check_runtime_memory(obj):
    # Some assembly engines enter KFD with only eight-byte alignment.
    # Check every explicit memory operand, including indirect addressing.
    # Only the profiler's signal and code buffers use aligned vector loads.
    scalar = {
        "add",
        "bt",
        "bts",
        "call",
        "cmp",
        "dec",
        "div",
        "imul",
        "inc",
        "lea",
        "lods",
        "mov",
        "movs",
        "movzx",
        "or",
        "scas",
        "sete",
        "stos",
        "sub",
        "test",
        "xor",
    }
    streaming = {
        "prof_flush.slot": {"[r8]", "[r8+0x10]", "[r8+0x20]"},
        "pp_blob_once.cp": {"[rsi]", "[rsi+0x10]"},
    }
    for ins in obj.insns:
        if "[" not in ins.text or ins.mnemonic in scalar or ins.mnemonic == "movdqu":
            continue
        name = obj.where(ins.addr).split("+")[0]
        if ins.mnemonic == "movntdqa" and ins.ops[1] in streaming.get(name, ()):
            continue
        raise AssertionError(f"unreviewed KFD memory access at {name}: {ins.text}")


def decimal_end(insns, start):
    """Summarize the paired variable-depth digit loops only on an exact match."""
    # Starting with ECX zero, division by ten produces 1..20 digits. Every
    # push increments ECX. Every pop decrements ECX until zero. Check both
    # back edges as well as the instructions, including the counter setup.
    if insns[start].ops != ["ecx", "ecx"]:
        return None
    for divisor in ("r8d", "ebx", "r8"):
        wide = divisor == "r8"
        pattern = [
            ("xor", ["ecx", "ecx"]),
            ("mov", ["r8d" if wide else divisor, "0xa"]),
            ("xor", ["edx", "edx"]),
            ("div", [divisor]),
            ("add", ["dl", "0x30"]),
            ("push", ["rdx"]),
            ("inc", ["ecx"]),
            ("test", ["rax" if wide else "eax"] * 2),
            ("jne", []),
        ]
        if wide:
            # GNU objdump 2.46 omits the implicit ES segment on STOS.
            store = insns[start + 10 : start + 11]
            dest = "[rdi]" if store and store[0].ops == ["[rdi]", "al"] else "es:[rdi]"
            pattern += [("pop", ["rax"]), ("stos", [dest, "al"])]
        else:
            pattern += [("pop", ["rdx"]), ("mov", ["[rdi]", "dl"]), ("inc", ["rdi"])]
        pattern += [("dec", ["ecx"]), ("jne", [])]
        block = insns[start : start + len(pattern)]
        if (
            [(ins.mnemonic, ins.ops) for ins in block] == pattern
            and not any(ins.rep or ins.extern for ins in block)
            and block[8].target == block[2].addr
            and block[-1].target == block[9].addr
        ):
            return start + len(pattern)
    return None


def check_calls(obj):
    """Track the exact byte offset from an aligned caller through direct branches."""
    seen, calls = {}, set()
    symbols = subprocess.check_output(["nm", "-g", "--defined-only", obj.path], text=True)
    roots = {int(line.split()[0], 16) for line in symbols.splitlines() if line.split()[1] == "T"}
    # The hot-swap backend is a table of relative function offsets in .text.
    # The profiler calls its clock function through a runtime pointer.
    roots.update(
        addr
        for addr, name in obj.syms.items()
        if name == "kp_clock" or (name.startswith("kfd_hs_") and "." not in name)
    )
    data = {"kfd_hs_backend", "kb_targets"}
    pending = [(obj.index[addr], -8) for addr in roots if obj.syms[addr] not in data]
    # The core stores constants and a target table after the last routine.
    end = next((addr for addr, name in obj.syms.items() if name == "hs_sha_bswap"), None)
    while pending:
        i, rsp = pending.pop()
        ins = obj.insns[i]
        op = ins.mnemonic
        name = obj.where(ins.addr)
        where = f"{name}: {ins.text}"
        offsets = seen.setdefault(i, set())
        if rsp in offsets:
            continue
        # kfd_batch_abort is reached at two depths on its way to exit.
        # Reject a growing stack loop instead of dropping any path.
        if len(offsets) >= 2 or rsp > -8 or (end is not None and ins.addr >= end):
            raise AssertionError(f"unexpected stack or control flow at {where}")
        offsets.add(rsp)
        if (after := decimal_end(obj.insns, i)) is not None:
            pending.append((after, rsp))
            continue
        if ins.is_branch():
            if op == "call":
                if rsp % 16:
                    raise AssertionError(f"misaligned call (rsp mod 16 = {rsp % 16}) at {where}")
                calls.add(ins.addr)
                if not ins.extern and ins.target in obj.index:
                    pending.append((obj.index[ins.target], -8))
                elif not ins.extern:
                    # Only the indirect callee's identity is outside the check.
                    callbacks = {
                        "pp_calibrate": "call QWORD PTR [rip+0x0]",
                        "ofl_submit": "call QWORD PTR [r12+0x50]",
                        "kv_offload_poll": "call QWORD PTR [r12+0x58]",
                    }
                    owner = name.split("+")[0].split(".")[0]
                    allowed = "call rax" if end is not None else callbacks.get(owner)
                    if ins.text != allowed:
                        raise AssertionError(f"unresolved call at {where}")
            else:
                if ins.extern:
                    if rsp != -8:
                        raise AssertionError(f"unbalanced tail transfer at {where}")
                elif ins.target in obj.index:
                    pending.append((obj.index[ins.target], rsp))
                else:
                    raise AssertionError(f"unresolved jump at {where}")
                if op == "jmp":
                    continue
        elif op == "ret":
            if rsp != -8 or ins.ops:
                raise AssertionError(f"unbalanced return (offset {rsp + 8}) at {where}")
            continue
        elif op == "ud2" or obj.no_return(i):
            continue
        elif op in ("push", "pop"):
            if ins.ops == ["rsp"] or not ins.ops[0].startswith("r") or ins.ops[0].endswith("w"):
                raise AssertionError(where)
            rsp += -8 if op == "push" else 8
        elif op in ("add", "sub") and ins.ops[0] == "rsp":
            rsp += (1 if op == "add" else -1) * int(ins.ops[1], 0)
        elif op == "lea" and ins.ops == ["rsp", "[rsp+0x8]"]:
            rsp += 8
        elif op in ("crc32", "bswap"):
            if "rsp" in x86.regs_in(ins.ops[0]):
                raise AssertionError(where)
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
    missing = {ins.addr for ins in obj.insns if ins.mnemonic == "call" and (end is None or ins.addr < end)} - calls
    if missing or not calls:
        raise AssertionError(f"unvisited calls or empty call inventory: {sorted(missing)}")


class StackAlignment(unittest.TestCase):
    def test_calls(self):
        targets = [(arch, "kfd", ()) for arch in kbundle.TARGETS]
        targets += [(arch, "kfd_mgpu", ()) for arch in ("gfx1201", "gfx1250")]
        targets += [(arch, "kfd", ("N_SEQ",)) for arch in ("gfx90a", "gfx942", "gfx950")]
        targets += [("gfx1201", "kfd_hotswap", ()), ("gfx1151", "kfd", ("KFD_KPROF",))]
        for arch, module, defines in targets:
            runtime = ROOT / "arch" / arch / "runtime"
            with self.subTest(arch=arch, module=module, defines=defines), tempfile.TemporaryDirectory() as tmp:
                src = runtime / f"{module}.asm"
                obj = assemble(Path(tmp), src, includes=(runtime, "hotswap", "tools/prof"), defines=defines)
                code = x86.Obj(str(obj))
                check_calls(code)
                check_runtime_memory(code)

    def test_wave64_process_failure(self):
        for arch in ("gfx90a", "gfx942", "gfx950"):
            runtime = ROOT / "arch" / arch / "runtime"
            with self.subTest(arch=arch), tempfile.TemporaryDirectory() as tmp:
                folder = Path(tmp)
                obj = assemble(folder, runtime / "kfd.asm", includes=(runtime,))
                exe = folder / "lost"
                subprocess.run(
                    ["gcc", "-no-pie", "-pthread", "-Wl,-z,noexecstack", "-o", exe, obj, "-x", "c", "-"],
                    text=True,
                    input=LOST_DISPATCH,
                    check=True,
                )
                run = subprocess.run([exe], capture_output=True, timeout=10, check=False)
                self.assertEqual(run.returncode, 5, run.stderr)

    def test_serving_and_core(self):
        modules = {"http_epoll", "kv_host_tier", "kv_offload", "paged_kv", "radix_tree", "scheduler"}
        sources = [ROOT / "hotswap/hotswap_core.asm", *(ROOT / f"serving/{name}.asm" for name in sorted(modules))]
        for src in sources:
            with self.subTest(module=src.name), tempfile.TemporaryDirectory() as tmp:
                obj = assemble(Path(tmp), src, includes=(src.parent,))
                check_calls(x86.Obj(str(obj)))

    def test_stack_controls(self):
        # Keep the call aligned and change only the return depth. A
        # modulo-16 check alone misses the extra two slots.
        for reserve, restore, error in ((8, 8, None), (16, 16, "misaligned call"), (24, 8, "unbalanced return")):
            with self.subTest(reserve=reserve), tempfile.TemporaryDirectory() as tmp:
                folder = Path(tmp)
                src = folder / "stack.asm"
                src.write_text(
                    f"global entry\nentry:\n sub rsp,{reserve}\n call helper\n add rsp,{restore}\n ret\nhelper: ret\n"
                )
                obj = x86.Obj(str(assemble(folder, src)))
                if error:
                    with self.assertRaisesRegex(AssertionError, error):
                        check_calls(obj)
                else:
                    check_calls(obj)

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
