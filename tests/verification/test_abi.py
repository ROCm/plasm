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
import efi_stack
import kbundle
import plasm_prof_report
import x86_call_clobber as x86
from x86_stack import check_batch_calls, check_calls, check_prefill_calls, engine_slots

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
extern int kv_pool_try_retain(void *, uint64_t);
extern int kv_pool_release(void *, uint64_t);
int main(void) {
    uint64_t pool[4];
    // Two u32 free slots, two u16 counts and two u16 sentinels.
    _Alignas(8) uint16_t arena[8] = {0, 0, 0, 0, 0, 0, 1, 0xa55a};
    uint64_t high = UINT64_C(1) << 55;
    kv_pool_init(pool, 2, arena);
    assert(kv_pool_alloc(pool) == 0);
    assert(kv_pool_alloc(pool) == 1);
    assert(kv_pool_try_retain(pool, high | 1) == 1);
    assert(kv_pool_release(pool, high | 1) == 0);
    assert(kv_pool_release(pool, high | 2) == 0);
    assert(arena[6] == 1 && arena[7] == 0xa55a);
    assert(kv_pool_try_retain(pool, high | 2) == 0);
    assert(arena[6] == 1 && arena[7] == 0xa55a);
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
    def test_prefill_calls(self):
        arch = Path("arch/gfx1201")
        engine = arch / "engines/qwen4"
        dirs = (engine, arch / "runtime", "toolchain/isa", "tools/prof", "serving")
        flags = ("PF_GEMV_FALLBACK", "PF_CHUNK", "MTP_K=3")
        cb = ("SERVE_CB", "CB_PREFIX_CACHE", "Q4_MAX_SLOTS=8", "PF_QSA", "QSA_CTX", "Q4_MAX_SEQ=32768", "QSA_KV_F16")
        # Only the read-only GPU blobs are placeholders. The matrix checks
        # the production GEMM builds with generated blobs and pf_abi.inc.
        source = (ROOT / engine / "prefill_qwen4.asm").read_text().replace("incbin %%p", "dd 0")
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            path = folder / "prefill.asm"

            def build(text, options):
                path.write_text(text)
                return x86.Obj(str(assemble(folder, path, includes=dirs, defines=flags + options)))

            for options in ((), cb):
                obj = build(source, options)
                count = check_prefill_calls(obj, continuous=bool(options))
                self.assertGreater(count, 100)
                self.assertEqual(count, sum(ins.mnemonic == "call" for ins in obj.insns))
            for original, fault, reason in (
                ("pf_copy_last_hidden:\n    sub rsp,8", "pf_copy_last_hidden:", "misaligned call"),
                ("qwen4_prefill_head:\n    sub rsp,8", "qwen4_prefill_head:", "misaligned call"),
                ("global qwen4_prefill_head", "", "unexpected prefill exports"),
                ("    syscall\n    ud2", "    syscall\n    ret", "unrecognized exit"),
                ("\npf_sync:", "\nunreachable: call pf_sync\npf_sync:", "unvisited calls"),
            ):
                with self.subTest(original=original):
                    self.assertIn(original, source)
                    obj = build(source.replace(original, fault, 1), cb)
                    with self.assertRaisesRegex(AssertionError, reason):
                        check_prefill_calls(obj, continuous=True)

    def test_batch_calls(self):
        arch = Path("arch/gfx1250")
        includes = ("toolchain/isa", arch / "runtime", "tools/prof", "serving")
        muse = arch / "engines/muse_spark/serving"
        ergo = arch / "engines/ergo/serve"
        tp = ("MS_SPX_TP4",)
        profile = ("CB_PROFILE",)
        options = ("CB_S3", "CB_S4", "CB_S7", "CB_D3", "CB_DECODE_KNOBS", "CB_KV_SWA_128K", "CB_META_VRAM")
        base = tp + ("KV_SWA_WINDOW_DEFAULT=512", "CB_H1")
        default = base + ("ERGO_MOE_TEP4", "ERGO_SHARED_TOKPAR", "ERGO_SHTP_MIN_M=192")
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            for path, configs in (
                (muse, ((), profile, tp, tp + profile, tp + profile + options)),
                (ergo, (base, default)),
            ):
                for flags in configs:
                    for kind in ("serve", "batch"):
                        with self.subTest(path=path, flags=flags, kind=kind):
                            src = f"ergo_{kind}.asm" if path == ergo else f"muse_{kind}_816b.asm"
                            dirs = (path, path.parent, *includes)
                            out = assemble(folder, path / src, includes=dirs, defines=flags)
                            obj = x86.Obj(str(out))
                            count = check_batch_calls(obj, ergo=path == ergo, server=kind == "serve")
                            self.assertGreater(count, 200)
                            self.assertEqual(count, sum(ins.mnemonic == "call" for ins in obj.insns))

    def test_batch_call_controls(self):
        arch = Path("arch/gfx1250")
        muse = arch / "engines/muse_spark/serving"
        dirs = (muse, muse.parent, "toolchain/isa", arch / "runtime", "tools/prof", "serving")
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            for server, routine, change, fault, reason in (
                (True, "muse_serve_loop", "sub     rsp, 8", "sub     rsp, 0", "misaligned call"),
                (True, "sv_cb_run_engine", "kps_http, aligned", "kps_http", "misaligned call"),
                (False, "muse_cb_dflash2_step", "sub     rsp, 56", "sub     rsp, 48", "misaligned call"),
                (False, "muse_cb_dflash2_step", "rsi, [rsp + 48]", "rsi, [rsp + 40]", "incorrect draft"),
                (False, "cb_disp_gemm_fp8_opt", "rax, [rsp + 136]", "rax, [rsp + 128]", "incoming stack"),
                (
                    False,
                    "muse_cb_forward_816b",
                    "mov     r13, rsp",
                    "mov r13, rsp\n    xor r13d, r13d",
                    "overwritten frame",
                ),
            ):
                with self.subTest(routine=routine, change=change):
                    src = "muse_serve_816b.asm" if server else "muse_batch_816b.asm"
                    source = (ROOT / muse / src).read_text()
                    start = source.index(f"\n{routine}:\n")
                    pos = source.index(change, start)
                    path = folder / src
                    path.write_text(source[:pos] + fault + source[pos + len(change) :])
                    obj = assemble(folder, path, includes=dirs, defines=("MS_SPX_TP4", "CB_PROFILE"))
                    with self.assertRaisesRegex(AssertionError, reason):
                        check_batch_calls(x86.Obj(str(obj)), ergo=False, server=server)

    def test_ergo_batch_controls(self):
        arch = Path("arch/gfx1250")
        ergo = arch / "engines/ergo/serve"
        dirs = (ergo, ergo.parent, "toolchain/isa", arch / "runtime", "tools/prof", "serving")
        flags = ("MS_SPX_TP4", "KV_SWA_WINDOW_DEFAULT=512", "CB_H1")
        for file, label, original, fault, reason in (
            ("ergo_batch.asm", ".mono_ok", "call    rax", "call    rbx", "unexpected Ergo sample callback"),
            ("ergo_batch.asm", ".lm_argmax", "call    cb_reduce_argmax_host", "call    rax", "unresolved call"),
            ("ergo_mono.inc", "cb_mono_setup", "sub     rsp, 8", "sub     rsp, 0", "misaligned call"),
        ):
            with self.subTest(label=label), tempfile.TemporaryDirectory() as tmp:
                folder = Path(tmp)
                source = (ROOT / ergo / file).read_text()
                pos = source.index(original, source.index(f"\n{label}:\n"))
                (folder / file).write_text(source[:pos] + fault + source[pos + len(original) :])
                batch = folder / file if file.endswith(".asm") else ergo / "ergo_batch.asm"
                obj = assemble(folder, batch, includes=dirs, defines=flags)
                with self.assertRaisesRegex(AssertionError, reason):
                    check_batch_calls(x86.Obj(str(obj)), ergo=True, server=False)

    def test_efi_frames(self):
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)

            def check(**changes):
                options = {
                    "CALLBACK_DELTA": 0,
                    "SMP_SLOT": 0,
                    "FATAL_SLOT": 0,
                    "FRAME_SIZE": 640,
                    "SOURCE_STRIDE": 8192,
                } | changes
                defines = [f"{k}={v}" for k, v in options.items()]
                src = Path(__file__).with_name("efi_frames.asm")
                image = assemble(folder, src, defines=defines, flat=True)
                return efi_stack.check_paths(image.read_bytes(), *efi_stack.decoder(image, folder / "fixture.map"))

            # Five startup calls, 16 tap calls, three fatal-path calls and one callback call.
            self.assertEqual(check(), (25, 0))
            for field in ("SWAP_SCRATCH", "WRONG_SOURCE"):
                with self.subTest(field=field), self.assertRaisesRegex(AssertionError, "wrong saved register"):
                    check(**{field: 1})
            for field in ("WRONG_DEST", "OMIT_POP", "EXTRA_POP"):
                with self.subTest(field=field), self.assertRaisesRegex(ValueError, "scratch transfer"):
                    check(**{field: 1})
            with self.assertRaisesRegex(ValueError, "wrong Qwen4 tap frame"):
                check(PAD_AFTER_SAVE=1)
            with self.assertRaisesRegex(ValueError, "wrong Qwen4 tap frame"):
                check(SOURCE_STRIDE=8196)
            with self.assertRaisesRegex(ValueError, "branch into Qwen4 tap"):
                check(TAP_INTERIOR=1)
            with self.assertRaisesRegex(ValueError, "incorrect replacement backend table"):
                check(CALLBACK_DELTA=1)
            for field, value in (("SMP_SLOT", 8), ("FATAL_SLOT", 8), ("FRAME_SIZE", 624)):
                with self.subTest(field=field), self.assertRaisesRegex(ValueError, "unexpected frame at"):
                    check(**{field: value})

    def test_exl3_dense_slots(self):
        # Assemble the entry object with inert kernel data. Only inspect
        # the host instructions. The matrix checks the production builds.
        root = ROOT / "arch/gfx1201"
        src = root / "engines/qwen4-exl3"
        text = (src / "exl3_main.asm").read_text().replace("incbin %2", "dd 0")
        name = "run_exl3_dense_common"
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            path = folder / "entry.asm"

            def check(body):
                path.write_text(body)
                obj = x86.Obj(
                    assemble(folder, path, includes=(src, root / "runtime", "toolchain/isa", "tools/prof", "serving"))
                )
                (address,) = (pc for pc, label in obj.syms.items() if label == name)
                engine_slots(obj, {name: (address, "t")})

            check(text)
            begin = text.index("    sub rsp,8", text.index(name + ":"))
            end = text.index("    push r10", begin)
            pad = "    sub rsp,8\n"
            self.assertTrue(text.startswith(pad, begin))
            with self.assertRaisesRegex(AssertionError, "EXL3 dense argument"):
                check(text[:begin] + text[begin + len(pad) : end] + pad + text[end:])
            with self.assertRaisesRegex(AssertionError, "EXL3 dense argument"):
                check(text[:end] + text[end:].replace("mov rax,[rsp+48]", "mov rax,[rsp+40]", 1))

    def test_raw_unwind(self):
        with tempfile.TemporaryDirectory() as tmp:

            def check(save, load):
                defines = (f"SAVE_DELTA={save}", f"LOAD_DELTA={load}")
                src = Path(__file__).with_name("raw_unwind.asm")
                obj = assemble(Path(tmp), src, defines=defines)
                return check_calls(x86.Obj(str(obj)), engine=True)

            self.assertEqual(check(0, 0), 1)
            for save, load in ((8, 0), (0, 8), (8, 8)):
                with (
                    self.subTest(save=save, load=load),
                    self.assertRaisesRegex(AssertionError, "wrong raw test stack slot"),
                ):
                    check(save, load)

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

    def test_smoke_failure(self):
        # Two diagnostic paths per object. Neither needs a GPU.
        for target in ("gfx1030", "gfx1201", "gfx1250", "gfx90a", "gfx942", "gfx950"):
            root = ROOT / "arch" / target
            src = root / "tests/smoke"
            variants = [(), ("MGPU_TEST=1",)] if target == "gfx1250" else [()]
            for defines in variants:
                with self.subTest(target=target, defines=defines), tempfile.TemporaryDirectory() as tmp:
                    folder = Path(tmp)
                    build = folder / "build"
                    build.mkdir()
                    assemble(build, src / "k_smoke.asm", includes=("toolchain/isa",), flat=True)
                    obj = assemble(folder, src / "kfd_smoke.asm", includes=(root / "runtime",), defines=defines)
                    check_calls(x86.Obj(str(obj)), engine=True)
                    backend = assemble(folder, Path(__file__).with_name("smoke_failure.asm"))
                    exe = folder / "smoke"
                    subprocess.run(["ld", "-z", "noexecstack", "-o", exe, obj, backend], check=True)
                    mismatch = 5 if target in ("gfx90a", "gfx942", "gfx950") else 2
                    for args, status, value in ((["reject"], 1, -37), ([], mismatch, 0x89ABCDEF)):
                        result = subprocess.run([exe, *args], capture_output=True, timeout=5, check=False)
                        self.assertEqual(result.returncode, status, result.stderr)
                        self.assertEqual(
                            result.stdout, (1).to_bytes(8, "little") + value.to_bytes(8, "little", signed=True)
                        )

    def test_model_paths(self):
        # Check each included routine at its own SysV boundary, independent
        # of which callers and command-line paths a particular engine links.
        copies = sorted((ROOT / "arch").glob("gfx*/runtime/model_paths.inc"))
        self.assertEqual({p.parents[1].name for p in copies}, {"gfx1030", "gfx1201", "gfx90a", "gfx942", "gfx950"})
        for path in copies:
            with self.subTest(path=path), tempfile.TemporaryDirectory() as tmp:
                folder = Path(tmp)
                src = folder / "resolver.asm"
                src.write_text(
                    'default rel\n%include "kfd_consts.inc"\nglobal mp_resolve_path\n%include "model_paths.inc"\n'
                )
                code = x86.Obj(assemble(folder, src, includes=(path.parent,)))
                self.assertEqual(check_calls(code), 6)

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
            *(ROOT / f"hotswap/{name}.asm" for name in ("hotswap_core", "managed", "supervisor", "plan_supervisor")),
            ROOT / "tools/prof/plasm_prof.asm",
            *(ROOT / f"serving/{name}.asm" for name in sorted(modules)),
        ]
        retains, pins = [], []
        for src in sources:
            with self.subTest(module=src.name), tempfile.TemporaryDirectory() as tmp:
                obj = assemble(Path(tmp), src, includes=(src.parent,))
                code = x86.Obj(str(obj))
                check_calls(code)
                if src.name == "kv_offload.asm":
                    exports = subprocess.check_output(["nm", "-g", obj], text=True)
                    self.assertNotIn("ofl_next_epoch", exports)
                    updates = [op for op in code.insns if op.mnemonic == "cmpxchg"]
                    self.assertEqual(len(updates), 2)
                    for op in updates:
                        self.assertTrue(op.text.startswith("lock cmpxchg "), op.text)
                        self.assertEqual(op.ops, ["[rip+0x0]", "ecx"])
                        self.assertEqual(x86.effects(op.mnemonic, op.rep, op.ops), ({"rax", "rcx"}, {"rax"}))
                    with self.assertRaises(x86.CheckError):
                        x86.effects("cmpxchg", False, ["rsp", "rcx"])
                for i, ins in enumerate(code.insns):
                    # Local calls to host_tier_try_pin have no external relocation.
                    callee = ins.extern or code.syms.get(ins.target)
                    if callee in ("kv_pool_try_retain", "radix_try_pin_path", "host_tier_try_pin"):
                        test, branch = code.insns[i + 1 : i + 3]
                        self.assertEqual(ins.mnemonic, "call")
                        self.assertEqual(test.text, "test eax,eax")
                        self.assertIn(branch.target, code.index)
                        edge = src.stem, branch.mnemonic, code.where(branch.target)
                        if callee == "kv_pool_try_retain":
                            retains.append(edge)
                        else:
                            pins.append((callee, *edge))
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

        self.assertEqual(
            pins,
            [
                ("host_tier_try_pin", "kv_host_tier", "je", "host_tier_lookup_run.done"),
                ("host_tier_try_pin", "kv_host_tier", "je", "kv_offload_plan_restore.undo_window"),
                ("radix_try_pin_path", "kv_host_tier", "je", "kv_offload_plan_restore.undo_plan"),
                ("radix_try_pin_path", "scheduler", "jne", "sched_build_batch_rr.admit_done_match"),
            ],
        )

        # An old void caller must not silently bind to an acquisition that can refuse.
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            objs = [assemble(folder, Path(f"serving/{name}.asm"), includes=["serving"]) for name in sorted(modules)]
            for old, new in [
                ("kv_pool_retain", "kv_pool_try_retain"),
                ("host_tier_pin", "host_tier_try_pin"),
                ("radix_pin_path", "radix_try_pin_path"),
                ("kv_offload_restore_begin", "kv_offload_restore_begin64"),
                ("kv_offload_restore_cancel", "kv_offload_restore_cancel64"),
                ("kv_offload_restore_finish", "kv_offload_restore_finish64"),
                ("kv_offload_restore_state", "kv_offload_restore_state64"),
            ]:
                for name in (new, old):
                    probe = folder / "client.asm"
                    probe.write_text(f"bits 64\nextern {name}\nglobal _start\n_start: jmp {name}\n")
                    obj = assemble(folder, probe)
                    result = subprocess.run(
                        ["ld", "-o", folder / "client", obj, *objs], capture_output=True, text=True, check=False
                    )
                    if name == new:
                        self.assertEqual(result.returncode, 0, result.stderr)
                    else:
                        self.assertNotEqual(result.returncode, 0)
                        self.assertIn(name, result.stderr)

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

    def test_argument_slots(self):
        # Each variant keeps call depth, padding and register saves identical.
        # Only the address of a stack operand changes.
        layer = "mov rax,[rsp]"
        body = [
            "global _start",
            "df_absorb_n:",
            ".abs_lyr: sub rsp,8",
            "push rax",
            layer,
            "pop rax",
            "add rsp,8",
            "ret",
            "df_draft_b8:",
            ".rb_ok: push rax",
            ".df_lyr: push rax",
            *([layer] * 6),
            "mov eax,[rsp+8]",
            *([layer] * 9),
            "pop rax",
            "pop rax",
            "ret",
            "enq_gemv_fp8: jmp enq_gemv_fp8_ex",
            "enq_gemv_fp8_nobar: nop",
            "enq_gemv_fp8_ex:",
            "push rbx",
            "push r12",
            "push r13",
            "push r14",
            "push r15",
            "mov r10d,[rsp+48]",
            "ud2",
            "_start:",
        ]
        for dimension in (4096, 4096, 1536, 8192, 4096, 4096, 6144):
            body.extend(
                [
                    "sub rsp,16",
                    f"mov qword [rsp],{dimension}",
                    "times 6 nop",
                    "call enq_gemv_fp8",
                    "add rsp,16",
                ]
            )
        source = "\n".join([*body, "ud2"])
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            src = folder / "slots.asm"

            def check(text):
                src.write_text(text)
                check_calls(x86.Obj(str(assemble(folder, src))), engine=True)

            check(source)
            for good, bad, error in (
                (".rb_ok: push rax", ".rb_ok: push rdx", "missing ring save"),
                (layer, "mov rax,[rsp+8]", "layer or ring"),
                ("mov eax,[rsp+8]", "mov eax,[rsp]", "layer or ring"),
                ("qword [rsp]", "qword [rsp+8]", "outgoing FP8"),
                ("[rsp+48]", "[rsp+56]", "incoming FP8"),
            ):
                with self.subTest(good=good), self.assertRaisesRegex(AssertionError, error):
                    check(source.replace(good, bad, 1))

    def test_entry_alignment(self):
        for body, error in (
            ("call helper\n ud2", None),
            ("push rax\n and rsp,-16\n call helper\n ud2", None),
            ("push rax\n and rsp,-16\n add rsp,8\n call helper\n ud2", "misaligned call"),
            ("push rax\n and rsp,-16\n pop rax\n call helper\n ud2", "pop without push"),
            ("sub rsp,8\n push rdx\n call helper\n pop rax\n add rsp,8\n ud2", None),
            ("push rdx\n sub rsp,8\n call helper\n pop rax\n add rsp,8\n ud2", "pop without push"),
            ("push r12\n push r13\n call helper\n pop r12\n pop r13\n ud2", "wrong saved register"),
            ("push r12\n push r13\n call helper\n pop r13\n pop r12\n call helper\n ud2", None),
            # The two branches reach the same instruction with the same
            # depth but only one has saved the register that will be read.
            ("jz bad\n push r12\n jmp join\nbad: sub rsp,8\njoin: pop r12\n call helper\n ud2", "pop without push"),
            ("push r12\n add rsp,8\n sub rsp,8\n pop r12\n call helper\n ud2", "pop without push"),
            ("push r15\n sub rsp,8\n mov [rsp],rax\n add rsp,8\n pop r15\n call helper\n ud2", None),
            ("push r15\n sub rsp,8\n mov [rsp+8],rax\n add rsp,8\n pop r15\n call helper\n ud2", "overwrite"),
            ("push r12\n sub rsp,8\n mov [rsp+5],eax\n add rsp,8\n pop r12\n call helper\n ud2", "overwrite"),
            ("push rbx\n mov byte [rsp+7],0\n pop rbx\n call helper\n ud2", "overwrite"),
            ("bsf eax,eax\n call helper\n ud2", None),
            ("bsf rsp,rax\n call helper\n ud2", "bsf"),
            ("sub rsp,8\n call helper\n ud2", "misaligned call"),
            ("call helper\n push rax\n ret", "unbalanced return"),
            ("call helper\n push rax\n jmp external", "unbalanced tail"),
            ("call helper\n jmp external", "unbalanced tail"),
            ("call helper\n jmp edge", "fell through"),
            ("call helper\nfatal: and rsp,-16\n ret", "unrecognized exit"),
            ("call helper\nfail_exit: and rsp,-16\n ret", "unrecognized exit"),
        ):
            with self.subTest(body=body), tempfile.TemporaryDirectory() as tmp:
                folder = Path(tmp)
                src = folder / "start.asm"
                src.write_text(f"extern external\nglobal _start\n_start:\n {body}\nhelper: ret\nedge: nop\n")
                obj = x86.Obj(str(assemble(folder, src)))
                if error:
                    with self.assertRaisesRegex(AssertionError, error):
                        check_calls(obj, engine=True)
                else:
                    check_calls(obj, engine=True)

    def test_terminal_transfers(self):
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            start = folder / "start.asm"
            target = folder / "kfd.asm"
            good = "global kfd_batch_abort\nkfd_batch_abort: mov edi,5\n mov eax,231\n syscall\n ud2\n"
            start.write_text(
                "extern kfd_batch_abort\nglobal _start\n_start: call helper\n jmp kfd_batch_abort\nhelper: ret\n"
            )
            code = x86.Obj(str(assemble(folder, start)))
            with self.assertRaisesRegex(AssertionError, "missing companion"):
                check_calls(code, engine=True)
            target.write_text(good)
            assemble(folder, target)
            self.assertEqual(check_calls(code, engine=True), 1)
            for branch in ("jmp", "js"):
                for extra in ("", "+1"):
                    with self.subTest(branch=branch, extra=extra):
                        start.write_text(
                            "extern kfd_batch_abort\nglobal _start\n_start: call helper\n push rax\n"
                            f" {branch} kfd_batch_abort{extra}\n ud2\nhelper: ret\n"
                        )
                        code = x86.Obj(str(assemble(folder, start)))
                        if extra:
                            with self.assertRaisesRegex(AssertionError, "unexpected exit relocation"):
                                check_calls(code, engine=True)
                        else:
                            self.assertEqual(check_calls(code, engine=True), 1)
                            target.write_text(good.replace("syscall", "ret"))
                            assemble(folder, target)
                            with self.assertRaisesRegex(AssertionError, "unexpected stackless exit"):
                                check_calls(code, engine=True)
                            target.write_text(good)
                            assemble(folder, target)
            llama = ROOT / "arch/gfx1201"
            io = assemble(folder, llama / "engines/llama3/llama3_io.asm", includes=(llama / "runtime",))
            self.assertEqual(check_calls(x86.Obj(str(io))), 4)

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
