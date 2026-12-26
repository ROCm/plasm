# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Check x86 call frames from the private stack switch in flat EFI images."""

import itertools
import re
import struct
import subprocess
import sys
import tempfile
from pathlib import Path
from types import SimpleNamespace

sys.path.insert(0, str(Path(__file__).resolve().parent))
import x86_call_clobber as x86
from x86_stack import check_frames


def decoder(path, symbol_map):
    lines = symbol_map.read_text().splitlines()
    symbols = {
        m[2]: int(m[1], 16)
        for line in lines
        if (m := re.fullmatch(r"\s*[0-9A-Fa-f]+\s+([0-9A-Fa-f]+)\s+(\S+)\s*", line))
    }

    def decode(start, stop, *, offsets=False):
        output = subprocess.check_output(
            [
                "objdump",
                "-D",
                "-b",
                "binary",
                "-m",
                "i386:x86-64",
                "-M",
                "intel",
                "--no-show-raw-insn",
                "-z",
                f"--start-address={symbols.get(start, start)}",
                f"--stop-address={symbols.get(stop, stop)}",
                path,
            ],
            text=True,
            timeout=5,
        )
        instructions = []
        for line in output.splitlines():
            if m := re.match(r"^\s*([0-9a-f]+):\s+(.+)$", line):
                asm, _, addr = m[2].partition("#")
                if addr:
                    asm = re.sub(r"\[rip[^\]]*\]", f"[{int(addr, 16):#x}]", asm)
                text = " ".join(asm.split())
                instructions.append((int(m[1], 16), text) if offsets else text)
        return instructions

    return symbols, decode


def backend_entries(image, symbols):
    # Check the seven operation offsets and the empty rebind slot. The
    # actual indirect target in RAX remains a runtime premise.
    table = symbols["amd_hs_backend"]
    names = ("flush_writes", "drain", "invalidate", "flush_icache", None, "enqueue", "sync", "protect")
    offsets = struct.unpack_from("<8q", image, table + 16)
    entries = [table + offset for offset in offsets if offset]
    if len(set(entries)) != 7 or offsets != tuple(symbols["amd_hs_" + k] - table if k else 0 for k in names):
        raise ValueError("incorrect replacement backend table")
    return entries


def trace(symbols, decode, roots, limit):
    jobs = list(roots)
    cache, code = {}, {}
    drafter, exits = set(), set()
    while jobs:
        addr = jobs.pop()
        if addr in code:
            continue
        if not 4096 <= addr < limit:
            raise ValueError(f"branch outside assembly at {addr:#x}")
        if addr not in cache:
            # Linear disassembly across inline data can lose sync. Restart
            # at missing targets and omit the final, possibly cut instruction.
            block = decode(addr, min(addr + 4096, limit), offsets=True)
            for (pc, line), (end, _) in itertools.pairwise(block):
                cache[pc] = line, end
        text, end = cache[addr]
        ins = x86.Insn(addr, text)
        code[addr] = ins, end
        if ins.is_branch():
            if (
                text == "call rax"
                and "amd_hs_backend" in symbols
                and symbols["hs_install"] <= addr < symbols["hs_sha_bswap"]
            ) or (
                text == "call r12"
                and "smp_dispatch" in symbols
                and symbols["smp_dispatch"] <= addr < symbols["smp_parallel_for"]
            ):
                ins.extern = "indirect"
            elif re.fullmatch(r"^\w+ 0x[0-9a-f]+$", text):
                ins.target = int(text.split()[-1], 16)
                if ins.mnemonic == "call" and "df_cpu_bm_blob" in symbols and ins.target in range(limit, limit + 56, 8):
                    ins.extern = "drafter"
                    drafter.add(addr)
                elif ins.mnemonic != "call" and ins.target == symbols.get("q4_fatal"):
                    # This path discards its caller's frame and never returns.
                    ins.extern = "q4_fatal"
                    exits.add(addr)
                else:
                    jobs.append(ins.target)
            else:
                raise ValueError(f"unexpected branch at {addr:#x}: {text}")
        if ins.mnemonic not in ("ret", "jmp", "ud2"):
            jobs.append(end)
    instructions = []
    previous = None
    for pc, (ins, end) in sorted(code.items()):
        if previous is not None and previous != pc:
            if pc < previous:
                raise ValueError(f"overlapping instructions at {pc:#x}")
            instructions.append(x86.Insn(-1, "ud2"))
        instructions.append(ins)
        previous = end
    return instructions, exits, len(drafter)


def require_body(insns, offset, expected):
    if [ins.text for ins in insns[offset : offset + len(expected)]] != expected:
        raise ValueError(f"unexpected frame at {insns[offset].addr:#x}")


def check_paths(image, symbols, decode, *, resume=None):
    head = decode("efi_main.ebs_ok", "k_plasm_banner", offsets=True)
    if [line for _, line in head[:3]] != [
        f"call {symbols['runtime_init_cpu_and_paging']:#x}",
        f"lea rsp,[{symbols['rt_stack_top']:#x}]",
        "and rsp,0xfffffffffffffff0",
    ]:
        raise ValueError("unexpected private stack switch")
    start = head[3][0]
    callbacks = backend_entries(image, symbols) if "amd_hs_backend" in symbols else []
    jobs = [start, *callbacks]
    if resume is not None:
        jobs.append(resume.continuation)
    if "q4_fatal" in symbols:
        jobs.append(symbols["q4_fatal"])
    limit = symbols.get("df_cpu_bm_blob", len(image))
    insns, exits, compiled = trace(symbols, decode, jobs, limit)
    index = {ins.addr: i for i, ins in enumerate(insns) if ins.addr >= 0}
    names = {pc: name for name, pc in symbols.items()}
    obj = SimpleNamespace(
        insns=insns, index=index, where=lambda pc: names.get(pc, hex(pc)), path="EFI", no_return=lambda _: False
    )
    pending = [(index[start], 0, True)] + [(index[pc], -8, False) for pc in callbacks]
    frames = {}
    if "df_cpu_bm_blob" in symbols:
        # The SMP banner must print the number of online CPUs returned in
        # EAX. Balanced frames alone cannot detect a wrong saved value.
        require_body(
            insns,
            index[symbols["smp_init.done"]],
            [
                f"mov eax,DWORD PTR [{symbols['smp_online_cnt']:#x}]",
                "pop r15",
                "pop r14",
                "pop r13",
                "pop r12",
                "pop rbx",
                "ret",
            ],
        )
        require_body(
            insns,
            index[start],
            [
                f"call {symbols['smp_init']:#x}",
                "sub rsp,0x10",
                "mov QWORD PTR [rsp],rax",
                f"lea rdi,[{symbols['k_plasm_smp']:#x}]",
                f"call {symbols['puts']:#x}",
                "mov rax,QWORD PTR [rsp]",
                "add rsp,0x10",
                f"call {symbols['putdec64']:#x}",
            ],
        )
    if "q4_fatal" in symbols:
        fatal = index[symbols["q4_fatal"]]
        require_body(
            insns,
            fatal,
            [
                "and rsp,0xfffffffffffffff0",
                "sub rsp,0x10",
                "mov QWORD PTR [rsp],rdi",
                f"lea rdi,[{symbols['k_q4_fatal']:#x}]",
                f"call {symbols['puts']:#x}",
                "mov rax,QWORD PTR [rsp]",
                f"call {symbols['hex']:#x}",
                f"call {symbols['nl']:#x}",
                f"jmp {symbols['halt']:#x}",
            ],
        )
        pending.append((fatal + 1, 0, True))
    if "q4_build_w2bit_from_q8" in symbols:
        # RBP retains the base of this single 32-byte-aligned local frame.
        # Use a representative 16-byte aligned depth after masking. Both
        # possible roundings have the same parity until the LEA restores RSP.
        func = index[symbols["q4_build_w2bit_from_q8"]]
        require_body(
            insns,
            func,
            [
                "push rbp",
                "mov rbp,rsp",
                "push rbx",
                "push r12",
                "push r13",
                "push r14",
                "push r15",
                "and rsp,0xffffffffffffffe0",
                "sub rsp,0x280",
            ],
        )
        (end,) = (i for i, x in enumerate(insns) if x.text == "lea rsp,[rbp-0x28]")
        require_body(
            insns, end, ["lea rsp,[rbp-0x28]", "pop r15", "pop r14", "pop r13", "pop r12", "pop rbx", "pop rbp", "ret"]
        )
        if end <= func + 8 or any("rbp" in x86.regs_in(x.text) for x in insns[func + 9 : end]):
            raise ValueError("unexpected frame register use")
        for i, ins in enumerate(insns):
            if ins.target in index and func < index[ins.target] <= end + 7 and not func <= i <= end + 7:
                raise ValueError("branch into the middle of the aligned frame")
        frames[insns[func + 7].addr] = (-56, -64)
        frames[insns[end].addr] = (-704, -56)
    count = check_frames(obj, pending, exits=exits, resume=resume, efi_frames=frames)
    return count, compiled


def verify(image, expected, command):
    # Read addresses from a separate assembly only after comparing every byte.
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp)
        wrapper = folder / "symbols.asm"
        output = folder / "image.efi"
        symbol_map = folder / "image.map"
        wrapper.write_text(f'[map symbols {symbol_map}]\n%include "efi/entry.asm"\n')
        subprocess.run([*command, "-f", "bin", "-o", output, wrapper], check=True)
        data = image.read_bytes()
        if data != output.read_bytes():
            raise ValueError(f"{image}: symbol map assembly differs")
        symbols, decode = decoder(output, symbol_map)
        count, compiled = check_paths(data, symbols, decode)
        if compiled != expected:
            raise ValueError(f"{image}: found {compiled} calls into the CPU drafter, expected {expected}")
        print(f"{image}: checked {count} call sites from private stack, including {compiled} to the CPU drafter")


if __name__ == "__main__":
    verify(Path(sys.argv[1]), int(sys.argv[2]), sys.argv[3:])
