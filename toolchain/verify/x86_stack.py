# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Follow x86-64 stack changes from SysV functions or Linux process entry."""

import subprocess
import sys
from pathlib import Path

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


def check_calls(obj, *, engine=False):
    """Track the exact byte offset from an aligned caller through direct branches."""
    symbols = subprocess.check_output(["nm", "--defined-only", obj.path], text=True)
    text = {
        name: (int(addr, 16), kind) for addr, kind, name in map(str.split, symbols.splitlines()) if kind in ("T", "t")
    }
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
    if engine:
        # Linux enters _start with no return address. A nested CALL
        # pushes eight bytes and must enter its callee at offset -8.
        (start,) = (addr for addr in roots if obj.syms[addr] == "_start")
        pending = [(obj.index[start], 0, True)]
    return check_frames(obj, pending, literals=literals, engine=engine, terminal="kfd_batch_abort")


def check_frames(obj, pending, *, literals=range(0), engine=False, terminal=None, resume=None):
    """Follow direct edges, checking the original depth at each return."""
    seen, calls = {}, set()
    while pending:
        i, rsp, process = pending.pop()
        if i >= len(obj.insns):
            raise AssertionError(f"{obj.path}: execution fell through the end of .text")
        ins = obj.insns[i]
        if ins.addr < 0:
            raise AssertionError(f"{obj.path}: fall-through into omitted code or data")
        op = ins.mnemonic
        name = obj.where(ins.addr)
        where = f"{name}: {ins.text}"
        offsets = seen.setdefault((i, process), set())
        if rsp in offsets:
            continue
        # kfd_batch_abort is reached at two depths on its way to exit.
        # Reject a growing stack loop instead of dropping any path.
        if len(offsets) >= (16 if engine else 2) or rsp > (0 if process else -8) or ins.addr in literals:
            raise AssertionError(f"unexpected stack or control flow at {where}")
        offsets.add(rsp)
        if resume is not None and ins.addr == resume[0]:
            pending.append((resume[1], rsp, process))
        if (after := decimal_end(obj.insns, i)) is not None:
            pending.append((after, rsp, process))
            continue
        if ins.is_branch():
            if op == "call":
                if rsp % 16:
                    raise AssertionError(f"misaligned call (rsp mod 16 = {rsp % 16}) at {where}")
                calls.add(ins.addr)
                if not ins.extern and ins.target in obj.index:
                    pending.append((obj.index[ins.target], -8, False))
                elif not ins.extern:
                    # Only the indirect callee's identity is outside the check.
                    callbacks = {
                        "pp_calibrate": "call QWORD PTR [rip+0x0]",
                        "ofl_submit": "call QWORD PTR [r12+0x50]",
                        "kv_offload_poll": "call QWORD PTR [r12+0x58]",
                    }
                    owner = name.split("+")[0].split(".")[0]
                    allowed = "call rax" if ins.addr < literals.start else callbacks.get(owner)
                    if ins.text != allowed:
                        raise AssertionError(f"unresolved call at {where}")
            else:
                if ins.extern:
                    # An entry point can jump to its known terminal
                    # routine without a return address.
                    abort = process and rsp == 0 and ins.extern == terminal
                    if (process or rsp != -8) and not abort:
                        raise AssertionError(f"unbalanced tail transfer at {where}")
                elif ins.target in obj.index:
                    pending.append((obj.index[ins.target], rsp, process))
                else:
                    raise AssertionError(f"unresolved jump at {where}")
                if op == "jmp":
                    continue
        elif op == "ret":
            if process or rsp != -8 or ins.ops:
                raise AssertionError(f"unbalanced return (offset {rsp + 8}) at {where}")
            continue
        elif op == "ud2" or obj.no_return(i):
            continue
        elif engine and name == "fatal" and ins.text == "and rsp,0xfffffffffffffff0":
            # Qwen4 jumps here at different depths. Round down from
            # the known aligned base. Require a terminal path with no branches
            # except calls, and keep checking those calls as usual.
            body = obj.insns[i : i + 13]
            if (
                [x.mnemonic for x in body]
                != ["and", "sub", "mov", "lea", "call", "mov", "call", "lea", "call", "mov", "mov", "syscall", "ud2"]
                or [x.extern for x in body if x.is_branch()] != ["kfd_print_str", "kfd_print_hex64", "kfd_print_str"]
                or not obj.no_return(i + 11)
            ):
                raise AssertionError(f"unrecognized exit at {where}")
            rsp -= rsp % 16
        elif op in ("push", "pop"):
            if ins.ops == ["rsp"] or not ins.ops[0].startswith("r") or ins.ops[0].endswith("w"):
                raise AssertionError(where)
            rsp += -8 if op == "push" else 8
        elif op in ("add", "sub") and ins.ops[0] == "rsp":
            rsp += (1 if op == "add" else -1) * int(ins.ops[1], 0)
        elif op == "lea" and ins.ops == ["rsp", "[rsp+0x8]"]:
            rsp += 8
        elif op in ("crc32", "bswap", "bsr"):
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
        pending.append((i + 1, rsp, process))
    missing = {ins.addr for ins in obj.insns if ins.mnemonic == "call" and ins.addr not in literals} - calls
    # Engine variants link in routines their entry point never uses.
    # Ordinary library objects must cover every call in the object.
    if (missing and not engine) or not calls:
        raise AssertionError(f"unvisited calls or empty call inventory: {sorted(missing)}")
    return len(calls)


if __name__ == "__main__":
    if not sys.argv[1:]:
        raise SystemExit("expected at least one host engine object")
    for path in sys.argv[1:]:
        count = check_calls(x86.Obj(path), engine=True)
        print(f"{path} checked {count} calls reachable from _start")
