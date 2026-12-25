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
from x86_stack import check_calls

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


# Intentionally set the unspecified upper half of the u32 page ID argument.
# Run in its own process so a bad indexed address identifies this case.
PAGE_ID = r"""
#include <stdint.h>
#include <assert.h>
extern void kv_pool_init(void *, uint32_t, void *);
extern int kv_pool_alloc(void *);
extern int kv_pool_retain(void *, uint64_t);
extern int kv_pool_release(void *, uint64_t);
int main(void) {
    uint64_t pool[4], arena[2];
    uint64_t high = UINT64_C(1) << 55;
    kv_pool_init(pool, 2, arena);
    assert(kv_pool_alloc(pool) == 0);
    assert(kv_pool_alloc(pool) == 1);
    assert(kv_pool_retain(pool, high | 1) == 1);
    assert(kv_pool_release(pool, high | 1) == 0);
    assert(kv_pool_release(pool, high | 2) == 0);
    assert(kv_pool_release(pool, high | 1) == 1);
    assert(kv_pool_alloc(pool) == 1);
    assert(kv_pool_release(pool, high) == 1);
    assert(kv_pool_alloc(pool) == 0);
    return 0;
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
    # Assembly callers outside the audited set can be misaligned.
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
                if (arch, module) == ("gfx1201", "kfd"):
                    # Qwen4 may jump here from process entry without a return address.
                    (entry,) = (addr for addr, name in code.syms.items() if name == "kfd_batch_abort")
                    i = code.index[entry]
                    self.assertEqual(
                        [x.text for x in code.insns[i : i + 4]], ["mov edi,0x5", "mov eax,0xe7", "syscall", "ud2"]
                    )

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

    def test_page_id(self):
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            obj = assemble(folder, Path("serving/paged_kv.asm"), includes=("serving",))
            exe = folder / "page_id"
            subprocess.run(
                ["cc", "-no-pie", "-Wl,-z,noexecstack", "-o", exe, obj, "-x", "c", "-"],
                text=True,
                input=PAGE_ID,
                check=True,
            )
            subprocess.run([exe], check=True, timeout=5)

    def test_serving_and_core(self):
        modules = {"http_epoll", "kv_host_tier", "kv_offload", "paged_kv", "radix_tree", "scheduler"}
        sources = [
            *(ROOT / f"hotswap/{name}.asm" for name in ("hotswap_core", "managed", "supervisor")),
            ROOT / "tools/prof/plasm_prof.asm",
            *(ROOT / f"serving/{name}.asm" for name in sorted(modules)),
        ]
        retains = []
        for src in sources:
            with self.subTest(module=src.name), tempfile.TemporaryDirectory() as tmp:
                obj = assemble(Path(tmp), src, includes=(src.parent,))
                code = x86.Obj(str(obj))
                check_calls(code)
                for i, ins in enumerate(code.insns):
                    if ins.extern == "kv_pool_retain":
                        test, branch = code.insns[i + 1 : i + 3]
                        self.assertEqual(ins.mnemonic, "call")
                        self.assertEqual(test.text, "test eax,eax")
                        retains.append((src.stem, branch.mnemonic, code.where(branch.target)))
        # A zero return must not publish an unowned page. Check the assembled
        # branches in addition to exercising their rollback paths in the pool tests.
        self.assertEqual(
            retains,
            [
                ("kv_host_tier", "jne", "kv_offload_plan_restore.win_next"),
                ("radix_tree", "je", "radix_insert_resume.fail"),
                ("radix_tree", "je", "radix_insert_resume.undo_refill"),
                ("radix_tree", "je", "radix_insert_resume.undo_node"),
                ("radix_tree", "jne", "radix_insert_resume.update_parent"),
                ("scheduler", "je", "sched_build_batch_rr.undo_hit"),
                ("scheduler", "je", "sched_build_batch_rr.undo_full"),
            ],
        )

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

    def test_entry_alignment(self):
        for body, error in (
            ("call helper\n ud2", None),
            ("sub rsp,8\n call helper\n ud2", "misaligned call"),
            ("call helper\n push rax\n ret", "unbalanced return"),
            ("call helper\n push rax\n jmp external", "unbalanced tail"),
            ("call helper\n jmp kfd_batch_abort", None),
            ("call helper\n jmp external", "unbalanced tail"),
            ("call helper\n jmp edge", "fell through"),
            ("call helper\nfatal: and rsp,-16\n ret", "unrecognized exit"),
        ):
            with self.subTest(body=body), tempfile.TemporaryDirectory() as tmp:
                folder = Path(tmp)
                src = folder / "start.asm"
                src.write_text(
                    f"extern external, kfd_batch_abort\nglobal _start\n_start:\n {body}\nhelper: ret\nedge: nop\n"
                )
                obj = x86.Obj(str(assemble(folder, src)))
                if error:
                    with self.assertRaisesRegex(AssertionError, error):
                        check_calls(obj, engine=True)
                else:
                    check_calls(obj, engine=True)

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
