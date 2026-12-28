# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Follow x86-64 stack changes from SysV functions or Linux process entry."""

import re
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import NamedTuple

sys.path.insert(0, str(Path(__file__).resolve().parent))
import x86_call_clobber as x86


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


class Unwind(NamedTuple):
    save: int
    restore: int
    continuation: int


def hot_swap_resume(obj, symbols):
    """Check the Linux raw test's single saved stack and fence-loss continuation."""
    saved = symbols["ht_abort_sp"]
    if saved[1] != "b":
        raise AssertionError("expected local BSS stack save")
    start = obj.index[symbols["ht_run"][0]]
    lost = obj.index[symbols["ht_lost"][0]]
    prologue = ["push rbx", "push rbp", "push r12", "push r13", "push r14", "push r15", "sub rsp,0x18"]
    if [ins.text for ins in obj.insns[start : start + len(prologue)]] != prologue:
        raise AssertionError("unexpected ht_run prologue")
    store = obj.insns[start + len(prologue)]
    load, jump = obj.insns[lost : lost + 2]
    if (
        store.text != "mov QWORD PTR [rip+0x0],rsp"
        or load.text != "mov rsp,QWORD PTR [rip+0x0]"
        or jump.mnemonic != "jmp"
        or jump.extern
        or jump.target != symbols["ht_run.lost"][0]
    ):
        raise AssertionError("unexpected raw test unwind")
    # Both moves use a 32-bit RIP-relative displacement at byte 3.
    # The PC-relative addend accounts for the four bytes to the next PC.
    records = list(text_relocations(obj.path))
    for move in (store, load):
        ((kind, value),) = ((k, v) for pos, k, v in records if pos == move.addr + 3)
        if kind != "R_X86_64_PC32" or not value.startswith(".bss+0x") or int(value[5:], 16) + 4 != saved[0]:
            raise AssertionError("wrong raw test stack slot")
    return Unwind(store.addr, load.addr, jump.target)


def text_relocations(path):
    records = subprocess.check_output(["objdump", "-r", "-j", ".text", path], text=True)
    for line in records.splitlines():
        fields = line.split()
        if len(fields) == 3 and fields[1].startswith("R_X86_64_"):
            yield int(fields[0], 16), fields[1], fields[2]


def stackless_exits(obj):
    """Check the external jumps that can abandon frames without returning.

    Require an exact branch to a stack-free exit in the companion object
    used by these static links. The symbol alone is insufficient.
    """
    # exit_group(5), ud2
    abort = bytes.fromhex("bf05000000 b8e7000000 0f05 0f0b")
    # Scan RDI for a NUL, write the message to stderr, exit(1).
    fail = bytes.fromhex("4889fe 31d2 803c1600 7404 ffc2 ebf6 bf02000000 b801000000 0f05 bf01000000 b83c000000 0f05")
    providers = {
        "kfd_batch_abort": ("kfd.o", abort),
        "kfd_mgpu_batch_abort": ("kfd_mgpu.o", abort),
        "l3_fail": ("llama3_io.o", fail),
    }
    jumps = [x for x in obj.insns if x.extern in providers and x.mnemonic.startswith("j")]
    if not jumps:
        return set()
    relocs = list(text_relocations(obj.path))
    for jump in jumps:
        pos = jump.addr + (1 if jump.mnemonic == "jmp" else 2)
        expected = (pos, "R_X86_64_PC32", f"{jump.extern}-0x0000000000000004")
        if [r for r in relocs if jump.addr <= r[0] < pos + 4] != [expected]:
            raise AssertionError(f"unexpected exit relocation at {obj.where(jump.addr)}")
    for name in {x.extern for x in jumps}:
        filename, pattern = providers[name]
        path = Path(obj.path).with_name(filename)
        if not path.is_file():
            raise AssertionError(f"missing companion for {name}")
        symbols = subprocess.check_output(["nm", "-g", "--defined-only", path], text=True)
        (entry,) = (int(a, 16) for a, k, n in map(str.split, symbols.splitlines()) if n == name and k == "T")
        end = entry + len(pattern)
        with tempfile.TemporaryDirectory() as tmp:
            out = Path(tmp) / "text.bin"
            subprocess.run(["objcopy", "-O", "binary", "-j", ".text", path, out], check=True)
            body = out.read_bytes()[entry:end]
        if body != pattern or any(entry <= offset < end for offset, _, _ in text_relocations(path)):
            raise AssertionError(f"unexpected stackless exit {name}")
    return {x.addr for x in jumps}


def engine_slots(obj, text):
    """Check selected layer, ring and argument slots in decoded Linux entry objects."""
    code = obj.insns

    def at(name):
        return obj.index[text[name][0]]

    # DFlash2 saves the ring start, then pushes a fresh layer pointer each
    # iteration. Absorb has a single layer pointer above alignment padding.
    absorb = "df_absorb_from.abs_lyr" if "df_absorb_from.abs_lyr" in text else "df_absorb_n.abs_lyr"
    if "df_draft_b8.df_lyr" in text or absorb in text:
        layer = "mov rax,QWORD PTR [rsp]"
        ring = "mov eax,DWORD PTR [rsp+0x8]"
        tail = 8 if "df_draft_b8.df_b_ok" in text else 9
        for name, reads in (
            (absorb, [layer]),
            ("df_draft_b8.df_lyr", [layer] * 6 + [ring] + [layer] * tail),
        ):
            stack = []
            for ins in code[at(name) :]:
                if ins.mnemonic in ("push", "pop") or "rsp" in ins.text:
                    stack.append(ins.text)
                if ins.mnemonic == "pop":
                    break
            padding = ["sub rsp,0x8"] if name == absorb else []
            if stack != [*padding, "push rax", *reads, "pop rax"]:
                raise AssertionError(f"{obj.path}: wrong layer or ring stack slot at {name}")
        if code[at("df_draft_b8.rb_ok")].text != "push rax":
            raise AssertionError(f"{obj.path}: missing ring save")

    if "run_exl3_dense_common" in text:
        # The pad precedes all five arguments. Two additional saves shift
        # the kernel argument reads by 16 bytes until the reduction step.
        stack = []
        for ins in code[at("run_exl3_dense_common") :]:
            if ins.mnemonic in ("push", "pop") or "rsp" in ins.text:
                stack.append(ins.text)
            if ins.mnemonic == "ret":
                break
        preserved = ("rbx", "r12", "r13", "r14", "r15")
        args = ("r8", "rdx", "rax", "r10", "r11")
        expected = [
            *(f"push {reg}" for reg in preserved),
            "sub rsp,0x8",
            *(f"push {reg}" for reg in args),
            "mov edx,DWORD PTR [rsp+0x10]",
            "push r10",
            "push rdx",
            "mov eax,DWORD PTR [rsp+0x18]",
            "mov rax,QWORD PTR [rsp+0x30]",
            "mov eax,DWORD PTR [rsp+0x20]",
            "mov eax,DWORD PTR [rsp+0x10]",
            "mov eax,DWORD PTR [rsp]",
            "mov rax,QWORD PTR [rsp+0x28]",
            "pop rdx",
            "pop r10",
            "mov eax,DWORD PTR [rsp+0x8]",
            "mov edx,DWORD PTR [rsp]",
            "add rsp,0x30",
            *(f"pop {reg}" for reg in reversed(preserved)),
        ]
        if stack != expected:
            raise AssertionError(f"{obj.path}: wrong EXL3 dense argument stack slot")

    # The seventh SysV argument is K, stored at the caller's RSP. The
    # return address and five pushes put it at RSP + 48 in the common body.
    if "enq_gemv_fp8_ex" in text:
        start = at("enq_gemv_fp8_ex")
        prefix = [f"push {reg}" for reg in ("rbx", "r12", "r13", "r14", "r15")]
        if [i.text for i in code[start : start + 6]] != [*prefix, "mov r10d,DWORD PTR [rsp+0x30]"]:
            raise AssertionError(f"{obj.path}: wrong incoming FP8 dimension slot")
        targets = {text[name][0] for name in ("enq_gemv_fp8", "enq_gemv_fp8_nobar")}
        sites = [i for i, ins in enumerate(code) if ins.mnemonic == "call" and ins.target in targets]
        sizes = (4096, 4096, 1536, 8192, 4096, 4096, 6144)
        for i, size in zip(sites, sizes, strict=True):
            args = [x.text for x in code[i - 8 : i + 2] if "rsp" in x.text or x.mnemonic in ("push", "pop")]
            if args != ["sub rsp,0x10", f"mov QWORD PTR [rsp],{size:#x}", "add rsp,0x10"]:
                raise AssertionError(f"{obj.path}: wrong outgoing FP8 dimension slot at {code[i].addr:#x}")


def check_calls(obj, *, engine=False):
    """Track the exact byte offset from an aligned caller through direct branches."""
    symbols = subprocess.check_output(["nm", "--defined-only", obj.path], text=True)
    definitions = {name: (int(addr, 16), kind) for addr, kind, name in map(str.split, symbols.splitlines())}
    text = {name: pair for name, pair in definitions.items() if pair[1] in ("T", "t")}
    roots = {addr for addr, kind in text.values() if kind == "T"}
    # The supervisor includes the managed controller after the core's
    # constants. nm retains both names where kb_targets_end aliases hsm_faster.
    literals = range(0)
    if "hs_sha_bswap" in text:
        first = text["hs_sha_bswap"][0]
        last = text["kb_targets_end"][0]
        # One byte-swap mask, 64 round constants, eight 64-byte rows.
        if text["kb_targets"][0] != first + 16 + 64 * 4 or last != text["kb_targets"][0] + 8 * 64:
            raise AssertionError("invalid core data bounds")
        literals = range(first, last)
        # The combined object makes the raw API local. Include even those
        # entry points unreachable under the golden-only policy.
        roots.update(
            addr for name, (addr, _) in text.items() if name.startswith("hs_") and "." not in name and addr < first
        )
    # The hot-swap backend is a table of relative function offsets in .text.
    # The profiler calls its clock function through a runtime pointer.
    roots.update(
        addr
        for addr, name in obj.syms.items()
        if name == "kp_clock" or (name.startswith("kfd_hs_") and "." not in name)
    )
    data = {"kfd_hs_backend", "kb_targets"}
    pending = [(obj.index[addr], -8, False) for addr in roots if obj.syms[addr] not in data]
    resume = None
    if engine:
        engine_slots(obj, text)
        # Linux enters _start with no return address. A nested CALL
        # pushes eight bytes and must enter its callee at offset -8.
        (start,) = (addr for addr in roots if obj.syms[addr] == "_start")
        pending = [(obj.index[start], 0, True)]
        if "hs_test_main" in text:
            resume = hot_swap_resume(obj, definitions)
    exits = stackless_exits(obj) if engine else set()
    # Entry objects can contain routines unused by this variant of _start.
    return check_frames(
        obj, pending, literals=literals, engine=engine, exits=exits, resume=resume, require_all=not engine
    )


def check_prefill_calls(obj, *, continuous):
    """Verify the separate gfx1201 Qwen4 prefill object at SysV entry depth."""
    symbols = subprocess.check_output(["nm", "--defined-only", obj.path], text=True)
    text = {
        name: (int(addr, 16), kind) for addr, kind, name in map(str.split, symbols.splitlines()) if kind in ("T", "t")
    }
    exports = {"qwen4_prefill_alloc", "qwen4_prefill_chunk"}
    if continuous:
        exports.add("qwen4_prefill_head")
    if {name for name, (_, kind) in text.items() if kind == "T"} != exports:
        raise AssertionError(f"{obj.path}: unexpected prefill exports")
    # The GEMM builds retain two unused fallback routines. Other local
    # labels such as pf_init_gpu continue with their caller's stack.
    roots = exports | {"pf_dense", "pf_moe_experts"}
    if not roots <= text.keys():
        raise AssertionError(f"{obj.path}: missing prefill fallback")
    pending = [(obj.index[text[name][0]], -8, False) for name in roots]
    return check_frames(obj, pending, engine=True)


def check_batch_calls(obj, *, ergo, server):
    """Start at each procedure and local call target, including unused helpers."""
    code = obj.insns
    # nm preserves the Muse and Ergo aliases at shared entry addresses.
    symbols = subprocess.check_output(["nm", "--defined-only", obj.path], text=True)
    text = {name: int(addr, 16) for addr, kind, name in map(str.split, symbols.splitlines()) if kind in ("T", "t")}
    roots = {addr for name, addr in text.items() if "." not in name}
    calls = [ins for ins in code if ins.mnemonic == "call"]
    roots.update(ins.target for ins in calls if not ins.extern and ins.target in obj.index)
    pending = [(obj.index[addr], -8, False) for addr in roots]
    sample_call = None
    if ergo and not server:
        # The non-TEP4 build returns just before the monokernel setup
        # prologue. Walk the emitted body with the original entry depth.
        setup = obj.index[text["cb_mono_setup"]]
        guard = [op.mnemonic for op in code[setup : setup + 5]]
        if guard != ["mov", "mov", "mov", "cmp", "je"] or code[setup + 4].target != text["cb_mono_setup.ret0"]:
            raise AssertionError("unexpected monokernel setup guard")
        if code[setup + 5].text == "ret":
            pending.append((setup + 6, -8, False))

        # Only the sampling hook may call through RAX. Identify its call
        # site between the null check and the shared error handler.
        start = obj.index[text["cb_forward_inner.mono_ok"]]
        argmax = text["cb_forward_inner.lm_argmax"]
        block = code[start : obj.index[argmax]]
        load = "mov rax,QWORD PTR [rip+0x0]"
        if (
            len(block) != 12
            or [op.text for op in block[:2]] != [load, "test rax,rax"]
            or block[2].mnemonic != "je"
            or block[2].target != argmax
            or block[3].mnemonic != "call"
            or block[3].extern != "kfd_mgpu_kick_all"
            or [op.text for op in block[8:10]] != [load, "call rax"]
            or block[10].mnemonic != "call"
            or block[10].extern
            or block[10].target != text["cb_lamp_err_rc"]
        ):
            raise AssertionError("unexpected Ergo sample callback")
        sample_call = block[9].addr
    if not ergo:
        # Conditional options can emit the alternate arm with its incoming
        # branch compiled out. Check even that arm from its parent frame.
        # Both frames push six registers after the return address.
        for name, size in (
            ("muse_serve_loop.cb_init_err", 8),
            ("muse_serve_loop.run_c1_fast", 8),
            ("muse_cb_forward_816b.d2_std", 56),
            ("muse_cb_forward_816b.d3_std", 56),
            ("muse_cb_dflash2_step.df_gqa_small", 56),
        ):
            if name in text:
                pending.append((obj.index[text[name]], -8 - 48 - size, False))

    def within(name):
        start = text[name]
        end = min((addr for label, addr in text.items() if addr > start and "." not in label), default=None)
        return [ins for ins in calls if start <= ins.addr and (end is None or ins.addr < end)]

    if server:
        if not ergo:
            (i,) = (
                obj.index[a.addr]
                for a in within("sv_cb_run_engine")
                if not a.extern and a.target == text["sv_step_trace_begin"]
            )
            if (code[i - 1].text, code[i + 1].text) != ("mov QWORD PTR [rsp+0x30],r8", "mov r8,QWORD PTR [rsp+0x30]"):
                raise AssertionError("incorrect trace save slot")
        if not any(ins.target == text["sv_cb_run_engine"] and not ins.extern for ins in within("muse_serve_loop")):
            raise AssertionError("missing server batch call")
        step = "ergo_cb_dflash2_step" if ergo else "muse_cb_dflash2_step"
        if not any(ins.extern == step for ins in within("sv_cb_run_engine")):
            raise AssertionError("missing draft call")
    else:
        if not ergo:
            draft = within("muse_cb_dflash2_step")
            if not any(ins.target == text["muse_cb_init"] and not ins.extern for ins in draft):
                raise AssertionError("missing draft initialization")
            # The convolution kernel survives allocation in a dedicated
            # slot. The layer and row count remain in their original slots.
            (i,) = (
                obj.index[a.addr]
                for a in draft
                if a.target == text["cb_alloc_ka"]
                and not a.extern
                and code[obj.index[a.addr] - 3].text == "mov QWORD PTR [rsp+0x30],rax"
            )
            accesses = [a.text for a in code[i + 1 : i + 28] if "rsp" in a.text or a.mnemonic in ("push", "pop")]
            if accesses != [
                "mov r8,QWORD PTR [rsp+0x18]",
                "mov ecx,DWORD PTR [rsp+0x10]",
                "mov rsi,QWORD PTR [rsp+0x30]",
            ]:
                raise AssertionError("incorrect draft argument or kernel slot")
            if sum(ins.extern == "kfd_mgpu_enqueue_sys" for ins in draft) != 2:
                raise AssertionError("unexpected system enqueue inventory")

        # The first stack argument follows the return address. Check the
        # prologue and the loads together, since moving a load by one slot
        # does not affect call alignment or return balance.
        def args(name, size, loads):
            start = obj.index[text[name]]
            saves = ["rbx", "r12", "r13", "r14", "r15"]
            if size != 32:
                saves.insert(1, "rbp")
            offset = 8 + 8 * len(saves) + size
            expected = [f"push {reg}" for reg in saves] + [
                f"sub rsp,{size:#x}",
                "mov DWORD PTR [rsp],r8d",
                "mov DWORD PTR [rsp+0x4],r9d",
            ]
            for i, reg in enumerate(loads):
                width = "QWORD" if reg == "rax" else "DWORD"
                expected.append(f"mov {reg},{width} PTR [rsp+{offset + 8 * i:#x}]")
                if i + 1 < len(loads):
                    slot = (8, 12, 24)[i]
                    expected.append(f"mov {width} PTR [rsp+{slot:#x}],{reg}")
            stack = [
                ins.text for ins in code[start : start + 32] if "rsp" in ins.text or ins.mnemonic in ("push", "pop")
            ]
            if stack[: len(expected)] != expected:
                raise AssertionError(f"unexpected incoming stack arguments in {name}")

        args("cb_disp_gemm_bf16", 32, ("eax",))
        args("cb_disp_gemm_bf16_opt", 40, ("eax", "eax"))
        if not ergo:
            args("cb_disp_gemm_fp8_opt", 56, ("eax", "eax", "rax", "rax"))
    return check_frames(obj, pending, batch=True, sample_call=sample_call)


_STORE = re.compile(r"mov(?:abs)? (BYTE|WORD|DWORD|QWORD) PTR \[rsp([+-]0x[0-9a-f]+)?\],")
_NONVOLATILE = ("rbx", "rbp", "r12", "r13", "r14", "r15")


def check_frames(
    obj,
    pending,
    *,
    literals=range(0),
    engine=False,
    terminal=None,
    exits=(),
    resume=None,
    efi_frames=None,
    transfers=None,
    batch=False,
    sample_call=None,
    require_all=True,
):
    """Follow direct edges, checking the original depth at each return."""
    seen, calls = {}, set()
    track_saves = engine or efi_frames is not None
    if transfers is None:
        transfers = {}
    # Firmware uses a finite set of intentional cross-register transfers.
    # A POP must always consume a PUSH at that offset, never padding.
    # Keep distinct save histories at joins even when depths coincide.
    pending = [(*state, (), None) for state in pending]
    while pending:
        i, rsp, process, saved, anchor = pending.pop()
        while saved and saved[-1][0] < rsp:
            saved = saved[:-1]
        if i >= len(obj.insns):
            raise AssertionError(f"{obj.path}: execution fell through the end of .text")
        ins = obj.insns[i]
        if ins.addr < 0:
            raise AssertionError(f"{obj.path}: fall-through into omitted code or data")
        op = ins.mnemonic
        name = obj.where(ins.addr)
        where = f"{name}: {ins.text}"
        states = seen.setdefault((i, process), set())
        if (rsp, saved, anchor) in states:
            continue
        # kfd_batch_abort is reached at two depths on its way to exit.
        # Reject a growing stack loop instead of dropping any path.
        if len(states) >= (16 if track_saves else 2) or rsp > (0 if process else -8) or ins.addr in literals:
            raise AssertionError(f"unexpected stack or control flow at {where}")
        states.add((rsp, saved, anchor))
        # A matching push/pop pair alone cannot protect a spill from a
        # store into the wrong local slot. Check direct scalar MOV stores
        # through RSP including partial overlaps with nonvolatile saves.
        if engine and saved and op in ("mov", "movabs") and (store := _STORE.match(ins.text)):
            start = rsp + int(store[2] or "0", 0)
            end = start + {"BYTE": 1, "WORD": 2, "DWORD": 4, "QWORD": 8}[store[1]]
            for offset, reg in saved:
                if reg in _NONVOLATILE and start < offset + 8 and offset < end:
                    raise AssertionError(f"overwrite of saved {reg} at {where}")
        if resume is not None and ins.addr == resume.restore:
            # The restore and following jump were checked separately. The
            # destination is visited with the exact depth at the save.
            continue
        if resume is not None and ins.addr == resume.save:
            pending.append((obj.index[resume.continuation], rsp, process, saved, anchor))
        if (after := decimal_end(obj.insns, i)) is not None:
            pending.append((after, rsp, process, saved, anchor))
            continue
        if (
            batch
            and anchor
            and not ins.is_branch()
            and op not in ("rdtscp", "rdtsc", "cpuid", "vzeroupper")
            and anchor[0] in x86.effects(op, ins.rep, ins.ops)[1]
        ):
            raise AssertionError(f"overwritten frame pointer at {where}")
        if ins.is_branch():
            if op == "call":
                if rsp % 16:
                    raise AssertionError(f"misaligned call (rsp mod 16 = {rsp % 16}) at {where}")
                calls.add(ins.addr)
                if not ins.extern and ins.target in obj.index:
                    pending.append((obj.index[ins.target], -8, False, (), None))
                elif not ins.extern:
                    # Only the indirect callee's identity is outside the check.
                    callbacks = {
                        "pp_calibrate": "call QWORD PTR [rip+0x0]",
                        "ofl_submit": "call QWORD PTR [r12+0x50]",
                        "kv_offload_poll": "call QWORD PTR [r12+0x58]",
                    }
                    owner = name.split("+")[0].split(".")[0]
                    allowed = "call rax" if ins.addr < literals.start else callbacks.get(owner)
                    if batch and ins.addr == sample_call:
                        allowed = "call rax"
                    if ins.text != allowed:
                        raise AssertionError(f"unresolved call at {where}")
            else:
                if ins.extern:
                    # An entry point can jump to its known terminal
                    # routine without a return address.
                    abort = process and rsp == 0 and ins.extern == terminal
                    if (process or rsp != -8 or anchor) and not abort and ins.addr not in exits:
                        raise AssertionError(f"unbalanced tail transfer at {where}")
                elif ins.target in obj.index:
                    pending.append((obj.index[ins.target], rsp, process, saved, anchor))
                else:
                    raise AssertionError(f"unresolved jump at {where}")
                if op == "jmp":
                    continue
        elif op == "ret":
            if process or rsp != -8 or ins.ops or anchor:
                raise AssertionError(f"unbalanced return (offset {rsp + 8}) at {where}")
            continue
        elif op == "ud2" or obj.no_return(i):
            continue
        elif engine and name in ("fatal", "pf_fatal", "fail_exit") and ins.text == "and rsp,0xfffffffffffffff0":
            # Qwen4 and Glimmer jump here at different depths. Round down from
            # the known aligned base. Require a terminal path with no branches
            # except calls, and keep checking those calls as usual.
            ops = ["and", "sub", "mov", "lea", "call", "mov", "call", "lea", "call"]
            exit_calls = ["kfd_print_str", "kfd_print_hex64", "kfd_print_str"]
            if name == "fail_exit" and i + 9 < len(obj.insns) and obj.insns[i + 9].mnemonic == "call":
                ops.append("call")
                exit_calls.append("kfd_mgpu_fini")
            ops += ["mov", "mov", "syscall", "ud2"]
            body = obj.insns[i : i + len(ops)]
            if (
                [x.mnemonic for x in body] != ops
                or [x.extern for x in body if x.is_branch()] != exit_calls
                or not obj.no_return(i + len(ops) - 2)
            ):
                raise AssertionError(f"unrecognized exit at {where}")
            rsp -= rsp % 16
        elif engine and process and ins.text == "and rsp,0xfffffffffffffff0":
            rsp -= rsp % 16
        # Muse temporarily rounds RSP down for Atom calls. RBP or R13
        # preserves the original stack across calls under the System V ABI.
        # The saved depth is path-specific, as is the check for clobbers.
        elif batch and not anchor and ins.text in ("mov rbp,rsp", "mov r13,rsp"):
            anchor = ins.ops[0], rsp
        elif batch and anchor and ins.text == "and rsp,0xfffffffffffffff0":
            rsp -= rsp % 16
        elif batch and anchor and ins.text == f"mov rsp,{anchor[0]}":
            rsp, anchor = anchor[1], None
        elif (
            batch
            and anchor
            and anchor[0] == "rbp"
            and ins.text
            in (
                "lea rsp,[rbp-0x8]",
                "lea rsp,[rbp-0x10]",
                "lea rsp,[rbp-0x18]",
                "lea rsp,[rbp-0x20]",
                "lea rsp,[rbp-0x28]",
            )
        ):
            rsp, anchor = anchor[1] - int(ins.ops[1][5:-1], 16), None
        elif efi_frames is not None and ins.addr in efi_frames:
            before, after = efi_frames[ins.addr]
            if rsp != before:
                raise AssertionError(f"unexpected EFI frame at {where}")
            rsp = after
        elif efi_frames is not None and op in ("cli", "hlt", "in", "out", "rdmsr", "wrmsr"):
            pass
        elif efi_frames is not None and op == "xadd":
            if any("rsp" in x86.regs_in(operand) for operand in ins.ops):
                raise AssertionError(where)
        elif op in ("push", "pop"):
            # The EXL3 B16 path saves the current kernel argument pointer
            # in memory across a dispatch and restores the same slot.
            memory = efi_frames is not None and ins.text.startswith(f"{op} QWORD PTR [0x")
            reg = ins.ops[0]
            if not memory and (reg == "rsp" or not reg.startswith("r") or reg.endswith("w")):
                raise AssertionError(where)
            if track_saves:
                if op == "push":
                    saved += ((rsp - 8, reg),)
                elif not saved or saved[-1][0] != rsp:
                    raise AssertionError(f"pop without push at {where}")
                else:
                    src = saved[-1][1]
                    if efi_frames is not None:
                        expected = transfers.get(ins.addr, (reg, reg))
                        if (src, reg) != expected:
                            raise AssertionError(f"wrong saved register or memory slot at {where}")
                    elif reg in _NONVOLATILE and src != reg:
                        raise AssertionError(f"wrong saved register or memory slot at {where}")
            rsp += -8 if op == "push" else 8
        elif op in ("add", "sub") and ins.ops[0] == "rsp":
            rsp += (1 if op == "add" else -1) * int(ins.ops[1], 0)
        elif op == "lea" and ins.ops == ["rsp", "[rsp+0x8]"]:
            rsp += 8
        elif op in ("crc32", "bswap", "bsr", "bsf"):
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
        pending.append((i + 1, rsp, process, saved, anchor))
    if resume is not None:
        for address in (resume.save, resume.restore):
            if (obj.index[address], False) not in seen:
                raise AssertionError("unreachable stack save or restore")
    missing = {ins.addr for ins in obj.insns if ins.mnemonic == "call" and ins.addr not in literals} - calls
    if (missing and require_all) or not calls:
        raise AssertionError(f"unvisited calls or empty call inventory: {sorted(missing)}")
    return len(calls)


if __name__ == "__main__":
    if not sys.argv[1:]:
        raise SystemExit("expected at least one host engine object")
    if sys.argv[1] == "--qwen4-prefill":
        if len(sys.argv) != 4:
            raise SystemExit("expected ordinary and continuous batching prefill objects")
        for path, continuous in zip(sys.argv[2:], (False, True), strict=True):
            count = check_prefill_calls(x86.Obj(path), continuous=continuous)
            print(f"{path} checked all {count} prefill calls")
    else:
        for path in sys.argv[1:]:
            count = check_calls(x86.Obj(path), engine=True)
            print(f"{path} checked {count} calls reachable from _start")
