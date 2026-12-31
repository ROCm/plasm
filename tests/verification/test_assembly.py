# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Replay against CPU-hosted assembly. These tests never open a device."""

import ctypes as ct
import random
import re
import struct
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from typing import NamedTuple

from replay import LLVM, NASM, PLASM, ROOT, assemble, compare, fields, link

sys.path.insert(0, str(ROOT / "toolchain/verify"))
import kbundle

U32, U64, PTR = ct.c_uint32, ct.c_uint64, ct.c_void_p
PM4 = Path("tests/verification/pm4.asm")


class AqlState(NamedTuple):
    descriptor: int
    written: int
    waits: int
    published: int
    bell: int
    cached: int
    fatal: int
    sync: int


class Assembly(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.folder = Path(tmp.name)

    def library(self, source, *includes, defines=()):
        obj = assemble(self.folder, Path(source), includes=includes, defines=defines)
        return ct.CDLL(str(link(self.folder, obj.stem, [obj])))

    def test_page_pool(self):
        lib = self.library("serving/paged_kv.asm", "serving")
        lib.kv_pool_init.argtypes = [PTR, U32, PTR]
        lib.kv_pool_init.restype = None
        lib.kv_pool_alloc.argtypes = [PTR]
        lib.kv_pool_free_count.argtypes = [PTR]
        lib.kv_pool_release.argtypes = [PTR, U32]
        lib.kv_pool_try_retain.argtypes = [PTR, U32]
        lib.kv_pool_try_retain.restype = U32
        rng = random.Random(430)
        cases = []
        for cap in (1, 2, 7, 16):
            pool, arena = (U64 * 4)(), (ct.c_ubyte * (6 * cap + 2))()
            # A release just past the last page must neither decrement this
            # nonzero count nor free the out-of-range ID.
            guard = ct.c_uint16.from_buffer(arena, 6 * cap)
            guard.value = 1
            lib.kv_pool_init(pool, cap, arena)
            counts = (ct.c_uint16 * cap).from_buffer(arena, cap * 4)
            ops = ["alloc"] * (cap + 1) + [f"release {cap}", f"retain {cap}"]
            ops += ["retain 0", "release 0", "release 0", "release 0", "alloc"]
            for _ in range(300):
                i = rng.choice([rng.randrange(cap + 1), 0xFFFFFFFF])
                ops.append(rng.choice(["alloc", f"release {i}", f"retain {i}"]))
            observations = []
            for op in ops:
                if op == "alloc":
                    got = lib.kv_pool_alloc(pool)
                    status = "empty" if got == -1 else f"got {got}"
                else:
                    i = int(op.split()[1])
                    live = i < cap and counts[i] > 0
                    if op.startswith("retain"):
                        status = "retained" if lib.kv_pool_try_retain(pool, i) else "refused"
                    else:
                        freed = lib.kv_pool_release(pool, i)
                        status = "freed" if freed else "dropped" if live else "refused"
                self.assertEqual(guard.value, 1, (cap, op))
                observations.append(fields(status, lib.kv_pool_free_count(pool), *counts))
            cases.append((" | ".join([f"pages {cap}", *ops]), " | ".join(observations)))
        # Isolate the last legal retain and then cross the ABI
        # boundary in a disposable pool. A refused retain leaves 65535 intact.
        pool, arena = (U64 * 4)(), (ct.c_ubyte * 6)()
        lib.kv_pool_init(pool, 1, arena)
        self.assertEqual(lib.kv_pool_alloc(pool), 0)
        refs = ct.c_uint16.from_buffer(arena, 4)
        refs.value = 65534
        self.assertEqual(lib.kv_pool_try_retain(pool, 0), 1)
        self.assertEqual(refs.value, 65535)
        cases.append(("pages 1 65534 | retain 0", fields("retained", lib.kv_pool_free_count(pool), refs.value)))
        self.assertEqual(lib.kv_pool_try_retain(pool, 0), 0)
        cases.append(("pages 1 65535 | retain 0", fields("refused", lib.kv_pool_free_count(pool), refs.value)))
        compare(PLASM, cases)

    def test_efi_permissions(self):
        runtime = (ROOT / "baremetal/efi/runtime.inc").read_text()
        mapper = runtime[runtime.index("rt_try_map:") : runtime.index("rt_exc_handler:")]
        source = self.folder / "map.asm"
        source.write_text(
            """bits 64
default rel
%define HOTSWAP_TEST
section .bss
global rt_pml4_pa, rt_pt_next
rt_pml4_pa: resq 1
rt_pt_next: resq 1
section .text
global probe
probe:
    mov r10,rcx
    call rt_try_map
    setc al
    movzx eax,al
    ret
"""
            + mapper
        )
        lib = self.library(source)
        lib.probe.argtypes = [U64] * 6
        lib.probe.restype = ct.c_int
        pool = ct.create_string_buffer(513 * 4096)
        root = (ct.addressof(pool) + 4095) & -4096
        nxt = U64.in_dll(lib, "rt_pt_next")
        U64.in_dll(lib, "rt_pml4_pa").value = root
        huge, nx = 2**21, 2**63

        def reset():
            ct.memset(root, 0, 512 * 4096)
            nxt.value = root + 4096

        def entry(va):
            ptr = root
            for shift in (39, 30, 21, 12):
                self.assertTrue(root <= ptr < nxt.value and ptr % 4096 == 0)
                pte = U64.from_address(ptr + 8 * ((va >> shift) & 511)).value
                if shift == 12 or pte & 128:
                    return pte
                self.assertEqual(pte & (nx | 4095), 3)
                ptr = pte & -4096
            self.fail("no leaf")

        for lo in (4096, huge, huge - 4096, (1 << 30) - 4096, (1 << 32) + 4096):
            reset()
            hi = lo + 3 * 4096
            start = (lo & -huge) - huge if lo >= huge else 0
            end = (hi + 2 * huge - 1) & -huge

            def populate(va, size, flags, lo=lo, hi=hi):
                return lib.probe(va, size, flags, hi + 4096, lo, hi)

            self.assertEqual(populate(start, end - start, 0x83), 0)
            for page in range(start, end, 4096):
                base = page & -huge
                if lo <= page < hi:
                    expected = page | 1
                elif base < hi and base + huge > lo:
                    expected = page | 3 | nx
                else:
                    expected = base | 0x83 | nx
                self.assertEqual(entry(page), expected, hex(page))
            for flags in (0x8B, 0x9B):
                self.assertEqual(populate(lo, 1, flags), 1)
                self.assertEqual(entry(lo), lo | 1)
                self.assertEqual(populate(end, 1, flags), 0)
                self.assertEqual(entry(end), end | flags | nx)
            self.assertEqual(populate(2**64 - 1, 2, 0x83), 1)
            self.assertEqual(populate(2**64 - 4096, 4095, 0x83), 1)
            self.assertEqual(populate(2**47, 1, 0x83), 1)
            self.assertEqual(lib.probe(start, huge, 0x83, hi + 4096, lo + 1, hi), 1)
            self.assertEqual(lib.probe(start, huge, 0x83, hi + 4096, lo, hi - 1), 1)
            for limit in (lo, lo - 4096):
                self.assertEqual(lib.probe(start, huge, 0x83, hi + 4096, lo, limit), 1)
            for room in (0, 1, 2):
                reset()
                nxt.value = root + (512 - room) * 4096
                self.assertEqual(populate(lo, 4096, 0x83), 1)
                self.assertEqual(nxt.value, root + 512 * 4096)

    def test_efi_handoff(self):
        # Execute the retry loop with the firmware call thunk. Each successful
        # GetMemoryMap supplies a new key and reduces the reported size.
        efi = ROOT / "baremetal/efi"
        runtime = (efi / "runtime.inc").read_text()
        thunk = runtime[runtime.index("efi_call:") : runtime.index("efi_fatal:")]
        cases = []
        for file in ("entry.asm", "entry_smp_test.asm"):
            entry = (efi / file).read_text()
            macros = entry[entry.index("%macro boot_call") : entry.index('%include "efi/pe32plus.inc"')]
            begin = entry.rindex("    mov r12d,", 0, entry.index("\n.ebs_retry:"))
            stop = entry.index("    call runtime_init_cpu_and_paging", begin)
            source = self.folder / (file + ".asm")
            source.write_text(
                """bits 64
default rel
section .text
global probe_exit
probe_exit:
    push r12
    mov [statuses],rdi
    mov [observed],rsi
    mov qword [calls],0
    lea rax,[table]
    mov [boot_services],rax
    lea rcx,[get_map]
    mov [rax+56],rcx
    lea rcx,[exit_services]
    mov [rax+232],rcx
"""
                + macros
                + entry[begin:stop]
                + """
    mov eax,1
    pop r12
    ret
efi_fatal:
    mov rdx,[observed]
    mov [rdx+64],rax
    xor eax,eax
    pop r12
    ret
get_map:
    cmp qword [rcx],32768
    jne bad
    mov qword [rcx],512
    mov rax,[calls]
    inc rax
    bts rax,48
    mov [r8],rax
    mov edx,1
    jmp respond
exit_services:
    mov rax,[calls]
    bts rax,48
    cmp rdx,rax
    jne bad
    mov edx,2
respond:
    mov rcx,[calls]
    cmp rcx,8
    jae bad
    mov rax,[observed]
    mov [rax+rcx*8],rdx
    mov rax,[statuses]
    mov rax,[rax+rcx*8]
    inc qword [calls]
    ret
bad:
    mov rax,[observed]
    mov qword [rax+72],1
    mov rax,0x8000000000000001
    ret
"""
                + thunk
                + """
section .bss
boot_services: resq 1
image_handle: resq 1
efi_mmap_sz: resq 1
efi_mmap_key: resq 1
efi_desc_sz: resq 1
efi_desc_ver: resq 1
efi_mmap_buf: resb 32768
table: resb 240
calls: resq 1
statuses: resq 1
observed: resq 1
"""
            )
            lib = self.library(source)
            lib.probe_exit.argtypes = [PTR, PTR]
            # Supply errors and non-errors on each possible return. Include
            # the sign boundary, real stale-key status, and nonzero warnings.
            sign = 1 << 63
            for retries in range(4):
                for warning in (0, 1, sign - 1):
                    for error in (sign, sign + 2, 2**64 - 1):
                        for last in ([error], [warning, error], [warning, warning]):
                            statuses = [warning, error] * retries + last
                            observed = (U64 * 10)()
                            success = lib.probe_exit((U64 * 8)(*statuses), observed)
                            self.assertEqual(observed[9], 0, (source, "invalid EFI service call", statuses))
                            events = [code for code in observed[:8] if code]
                            self.assertEqual(observed[:8], events + [0] * (8 - len(events)))
                            self.assertIn(success, (0, 1))
                            self.assertGreaterEqual(len(events), len(statuses))
                            if not success:
                                self.assertEqual(observed[8], statuses[-1])
                            trace, seen = ["handoff"], []
                            for i, code in enumerate(events):
                                self.assertEqual(code, 1 + i % 2)
                                op = "map" if code == 1 else "exit"
                                status = statuses[i] if i < len(statuses) else 0
                                trace.append(fields(op, status))
                                if i == len(events) - 1:
                                    seen.append("ok" if success else "denied")
                                else:
                                    seen.append("service" if code == 1 else "retry")
                            cases.append((" | ".join(trace), " | ".join(seen)))
                            if warning == 0 and error == sign + 2:
                                # Keep the original, more abstract key-match
                                # comparison for the stale-key scenarios.
                                generic, outcomes = ["boot"], []
                                for i, code in enumerate(events):
                                    if code == 1:
                                        generic.append("service")
                                        outcomes.append("service")
                                    else:
                                        ok = i >= len(statuses) or statuses[i] == 0
                                        generic.append(fields("exit", int(ok)))
                                        outcomes.append("ok" if ok else "retry")
                                if not success:
                                    generic.append("timeout")
                                    outcomes.append("denied")
                                cases.append((" | ".join(generic), " | ".join(outcomes)))
        compare(PLASM, cases)

    def test_gpu_page_walk(self):
        lib = self.library("baremetal/drivers/amd_gfx12/amd_gpuvm.asm")
        lib.amd_gpuvm_init.argtypes = [PTR]
        lib.amd_gpuvm_map.argtypes = [PTR, U64, U64, U32, U32, U32]
        lib.amd_gpuvm_walk.argtypes = [PTR, U64, PTR]
        small, huge = 4096, 2**21
        dma = 0x10000000
        arena = (U64 * (512 * 8))()
        ctx = (U64 * 6)(ct.addressof(arena), dma + 1, 8, 0, 1, 1)
        arena[0] = 123
        self.assertEqual(lib.amd_gpuvm_init(ctx), 0)
        self.assertEqual((ctx[3], arena[0]), (0, 123))
        ctx[1] = dma
        self.assertEqual(lib.amd_gpuvm_init(ctx), 1)
        # Malformed PDE to the first unused page, inside allocated storage.
        # The CPU pointer and arena bounds are real. The DMA base is synthetic.
        arena[0] = (dma + small) | 1
        before = bytes(arena)
        self.assertEqual(lib.amd_gpuvm_map(ctx, 0, 0, 12, 0, 0), 0)
        self.assertEqual((ctx[3], bytes(arena)), (1, before))
        pages = [
            (0, 0, 2**30, 0, 0),  # aligned but unsupported leaf size
            (huge, 2 * huge, huge, 0, 1),
            (huge, 4 * huge, huge, 0, 0),
            (huge + small, 0, small, 1, 0),
            (3 * huge + small, 0, small, 1, 0),
            (3 * huge + 2 * small, small, small, 0, 1),
            (3 * huge, 0, huge, 0, 0),
            (4 * huge + 1, 0, small, 1, 0),
            (4 * huge, 1, small, 0, 0),
            # Put a leaf at the table arena's DMA base. Descent through
            # that leaf must fail even though the address is in range.
            (5 * huge, dma, huge, 0, 1),
            (5 * huge + small, 0, small, 1, 0),
            (2**30, 7 * huge, huge, 0, 0),
            (2**39, 3 * small, small, 1, 1),
            (2**48 - small, 2**48 - small, small, 0, 0),
            (2**48, 0, small, 0, 0),
        ]
        cases = []
        for cap in (1, 2, 3, 4, 8, 16):
            arena = (U64 * (512 * cap))()
            ctx = (U64 * 6)(ct.addressof(arena), dma, cap, 0, 1, 1)
            self.assertEqual(lib.amd_gpuvm_init(ctx), 1)
            trace, seen = [f"vm {cap}"], []
            for va, pa, size, sysmem, exec_bit in pages:
                trace.append(fields("map", va, pa, size, sysmem, exec_bit, 1))
                before = bytes(ctx), bytes(arena)
                ok = lib.amd_gpuvm_map(ctx, va, pa, size.bit_length() - 1, sysmem, exec_bit << 2)
                self.assertIn(ok, [0, 1])
                if not ok:
                    self.assertEqual((bytes(ctx), bytes(arena)), before)
                seen.append(fields("ok" if ok else "refused", ctx[3]))
                for addr in (va, va + 3, va + size - 1, va + size, huge + 11):
                    trace.append(f"walk {addr}")
                    out = (U64 * 4)()
                    hit = lib.amd_gpuvm_walk(ctx, addr, out)
                    self.assertIn(hit, [0, 1])
                    base, system, leaf, flags = out
                    if hit:
                        self.assertIn(leaf, (small, huge))
                        seen.append(fields(base + addr % leaf, leaf, system, flags >> 4 & 1, flags >> 6 & 1))
                    else:
                        seen.append("unmapped")
            cases.append((" | ".join(trace), " | ".join(seen)))
        compare(PLASM, cases)

    def test_pm4_room(self):
        lib = self.library(PM4, "arch/gfx1201/runtime", defines=["KFD_RING_SIZE=4096"])
        lib.probe_take.argtypes = [U64, U64, U32, PTR]
        lib.probe_take.restype = ct.c_int64
        ring = (U32 * 1024)()
        cases = []
        for size in range(1, 65):
            trace, seen = ["pm4 1024 64 128"], []
            w = floor = 0
            for i in range(17):
                n = size if i == 15 else 64
                trace.append(f"send {n}")
                ct.memset(ring, 0, 4096)
                start = lib.probe_take(floor, w, 0, ring)
                self.assertGreaterEqual(start, w)
                self.assertEqual(ring[w % 1024 : w % 1024 + start - w], [0xFFFF1000] * (start - w))
                w = start + n
                seen.append(fields("ok", w, floor, 0, 0, 0))
                if i == 9:
                    trace.append(f"read {w}")
                    floor = w
                    seen.append(fields("ok", w, floor, 0, 0, 0))
            cases.append((" | ".join(trace), " | ".join(seen)))
        # At 831 unread words a 64-word chunk and 128-word fence reserve
        # leave exactly one spare word. At 832 only the fence fits.
        for tail in ([64], [63, 1]):
            w, trace, seen = 0, ["pm4 1024 64 128"], []
            for n in [64] * 12 + tail:
                self.assertEqual(lib.probe_take(0, w, 0, ring), w, f"dispatch at {w} unread words")
                trace.append(f"send {n}")
                w += n
                seen.append(fields("ok", w, 0, 0, 0, 0))
            self.assertEqual(w, 832)
            self.assertEqual(lib.probe_take(0, w, 0, ring), -1)
            trace.append("send 64")
            seen.append(fields("refused", w, 0, 0, 0, 1))
            self.assertEqual(lib.probe_take(0, w, 1, ring), w)
            trace.append("fence 12")
            seen.append(fields("ok", w + 12, 0, w + 12, 0, 1))
            cases.append((" | ".join(trace), " | ".join(seen)))
        compare(PLASM, cases)

    def link_probe(self, *objects):
        exe = self.folder / "emit"
        subprocess.run(["ld", "-static", "-nostdlib", "-z", "noexecstack", "-o", exe, *objects], check=True, timeout=30)
        return exe

    def aql_packet(self, target, grid, wg, fixed, lds, read, *, cached=0, stall=False, mode=None):
        obj = assemble(
            self.folder,
            Path("tests/verification/aql.asm"),
            includes=[f"arch/{target}/runtime", "tools/prof"],
            defines=[
                f"PROBE_GRID={grid}",
                f"PROBE_BLOCK={wg}",
                f"PROBE_FIXED={fixed}",
                f"PROBE_LDS={lds}",
                f"PROBE_READ={read}",
                f"PROBE_CACHE={cached}",
                *(["PROBE_MGPU"] if target == "gfx1250" else []),
                *(["PROBE_STALL"] if stall else []),
                *(["PROBE_DROP"] if stall and target == "gfx1250" and mode is None else []),
                *([f"PROBE_{mode}"] if mode else []),
                *(["PROBE_SYNC"] if mode == "READ_AHEAD" else []),
                *(["PROBE_IB"] if mode == "CARRY" else []),
            ],
        )
        exe = self.link_probe(obj)
        try:
            raw = subprocess.check_output([exe], timeout=5, cwd=self.folder)
        except subprocess.CalledProcessError as exc:
            if mode in ("FATAL", "ABORT") and exc.returncode == 5:
                return None
            field = {
                1: "producer",
                2: "packet",
                3: "published position",
                4: "doorbell",
                6: "spin bound",
                7: "dropped packet carry",
            }
            if not stall or exc.returncode not in field:
                raise
            self.fail(f"{target} AQL pause hook, unexpected {field[exc.returncode]}")
        except subprocess.TimeoutExpired:
            self.fail(f"{target} AQL enqueue timed out at read index {read}, cached {cached}")
        if mode == "SIGNAL" or (mode and mode.startswith("FINI=")):
            return raw
        return raw[:64], AqlState(*struct.unpack("<6QIi", raw[64:]))

    def recorded_aql(self, first, second, devices, head, read, extra):
        obj = assemble(
            self.folder,
            Path("tests/verification/aql_replay.asm"),
            includes=["arch/gfx1250/runtime", "tools/prof"],
            defines=[
                f"FIRST={first}",
                f"SECOND={second}",
                f"DEVICES={devices}",
                f"HEAD={head}",
                f"READ={read}",
                *extra,
            ],
        )
        raw = subprocess.check_output([self.link_probe(obj)], cwd=self.folder, timeout=5)
        state = struct.unpack("<6QIIIi", raw[256:320])
        size = 337 + 16 + 128 if any(arg.startswith("BARRIER=") for arg in extra) else 320
        self.assertEqual(len(raw), 336 if "STAMP" in extra else size)
        return raw, state

    def test_aql_barrier(self):
        for entry in ("m_barrier_pkt", "kfd_mgpu_signal", "kfd_mgpu_signal_nobar", "kfd_mgpu_wait_sig"):
            self.check_aql_emitter(entry)

        for entry in (
            "m_barrier_pkt",
            "kfd_mgpu_signal",
            "kfd_mgpu_signal_nobar",
            "kfd_mgpu_wait_sig",
            "kfd_mgpu_select_queue",
        ):
            invalid = [("INVALID_GPU=2", "SELECT=0"), ("INVALID_GPU=16777216", "SELECT=0")]
            if entry == "kfd_mgpu_select_queue":
                invalid.append(("SELECT=2",))
            elif entry != "m_barrier_pkt":
                invalid.append(("NULL_SIGNAL",))
            for args in invalid:
                with self.subTest(entry=entry, args=args):
                    raw, state = self.recorded_aql(0, 0, 2, 0, 17, (f"BARRIER={entry}", "CACHED=17", *args))
                    self.assertEqual(raw[:256], b"\xcc" * 256)
                    self.assertEqual(state, (4095, 4095, 4094, 4094, 4096, 4096, 0, 0, 1, -1))
                    if entry != "kfd_mgpu_select_queue":
                        self.assertEqual(raw[320], 1)
                    self.assertEqual(raw[337:], bytes(16) + b"\xcc" * 64 + b"\xdd" * 64)

    def test_aql_stamp(self):
        self.check_aql_emitter("mgpu_stamp_emit")

    def check_aql_emitter(self, entry):
        stamp = entry == "mgpu_stamp_emit"
        cases = []
        for read, cached, options in (
            (17, 17, ()),
            (17, 0, ()),
            (16, 0, ("PROGRESS",)),
            (16, 0, ()),
            (4097, 0, ()),
            (17, 4097, ()),
            (17, 17, ("STICKY",)),
        ):
            with self.subTest(entry=entry, read=read, cached=cached, options=options):
                extra = ("STAMP" if stamp else f"BARRIER={entry}", f"CACHED={cached}", *options)
                raw, state = self.recorded_aql(0, 0, 2, 0, read, extra)
                refused = read > 4096 or cached > 4096 or "STICKY" in options or (read == 16 and not options)
                expected = bytearray(b"\xcc" * 256)
                if stamp:
                    used, lost, value = struct.unpack("<IIQ", raw[320:])
                    self.assertEqual((used, lost, value), (0, 1, 0) if refused else (1, 0, 0))
                    if not refused:
                        struct.pack_into(
                            "<6H5I4Q", expected, 0, 0x102, 1, 32, 1, 1, 0, 32, 1, 1, 0, 0, 0x4000, 0x5000, 0, 0
                        )
                else:
                    lost, signal, done = struct.unpack("<BQQ", raw[320:337])
                    armed = entry in ("kfd_mgpu_signal", "kfd_mgpu_signal_nobar")
                    # Both signal wrappers arm kind and value before reserving.
                    # A wait or plain barrier must leave both signals alone.
                    kind_value = struct.pack("<QQ", 1, 1) if armed else b"\xcc" * 16
                    self.assertEqual(raw[337:353], kind_value if read == 16 else bytes(16))
                    self.assertEqual(raw[353:], kind_value + b"\xcc" * 48 + b"\xdd" * 64)
                    self.assertEqual(lost, int(refused), "barrier return carry")
                    if not refused:
                        header = 0x0003 if entry == "kfd_mgpu_signal_nobar" else 0x0B03
                        dep = signal if entry in ("m_barrier_pkt", "kfd_mgpu_wait_sig") else 0
                        completion = done if entry == "m_barrier_pkt" else (0 if dep else signal)
                        struct.pack_into("<QQ40xQ", expected, 0, header, dep, completion)
                self.assertEqual(state[-2:], (1, -1) if refused else (0, 0))
                published = 4096 if read == 16 else 4095  # on stall both queues kick
                self.assertEqual(state[:4], (published, published, published - 1, published - 1))
                self.assertEqual(state[4:8], (4096 if refused else 4097, 4096, 0, 0))
                self.assertEqual(raw[:256], expected)
                if "STICKY" not in options:
                    observed = 17 if "PROGRESS" in options else max(read, cached)
                    cases.append((fields("aql-room", 4096, 16, 4096, observed), "refused" if lost else "ok"))
        compare(PLASM, cases)

    def test_aql_split(self):
        cases = []
        for count, head in (
            (0, 1),
            (1, 0),
            (16, 2),
            (31, 1),
            (32, 0),
            (32, 1),
            (32, 2),
            (4080 * 16, 4079),
            (4080 * 16, 4080),
            (4080 * 16, 4096),
            (4080 * 16, 0xFFFFFFFF),
            (4081 * 16, 1),
            (4096 * 16, 0),
            (4097 * 16, 4096),
            (4097 * 16, 4097),
            (4097 * 16, 0xFFFFFFFF),
            (0xFFFFFFF0, 1),
            (0xFFFFFFFF, 0),
        ):
            long = count > 32
            raw, state = self.recorded_aql(count, 0, 1, head, 4096, ("LONG",) if long else ())
            refused = count % 16 != 0 or count > 4080 * 16
            self.assertEqual(state[-2:], (1, -1) if refused else (0, 0))
            copied = 0 if refused else count // 16
            self.assertEqual(state[4:8], (4096 + copied, 4096, copied, 0))
            published = 4096 + min(head, copied) if head and copied else 4095
            self.assertEqual((state[0], state[2]), (published, published - 1))
            early = max(state[0] - 4096, 0)
            cases.append((fields("aql-grant", 4096, 16, 4096, 4096, count), "refused" if state[-2] else "ok"))
            if count <= 4080 * 16:
                observed = "refused" if state[-2] else fields(early, state[4] - 4096 - early)
                cases.append((fields("aql-split", count, head), observed))
            else:
                # The pure split operation remains defined even for recordings
                # too long for a complete group reservation.
                first = min(count // 16, head, 4096)
                result = "refused" if count % 16 else fields(first, count // 16 - first)
                cases.append((fields("aql-split", count, head), result))
        compare(PLASM, cases)

        # The single-device streaming API still reclaims and crosses a lap.
        raw, state = self.recorded_aql(4097 * 16, 0, 1, 0, 4096, ("DIRECT=0", "LONG"))
        self.assertEqual(raw[:128], b"\x77" * 64 + bytes(range(64, 128)))
        self.assertEqual(state, (8176, 4096, 8175, 4095, 8193, 4096, 4097, 0, 0, 0))

    def test_aql_group_capacity(self):
        cases = []
        for head in (0, 1, 2):
            for profile in ((), ("PROFILE",)):
                for read, cached, progress in (
                    (17, 0, False),  # room for a prefix only
                    (17, 0, True),
                    (18, 0, False),
                    (18, 18, False),
                    (4097, 0, False),
                    (18, 4097, False),
                ):
                    with self.subTest(head=head, profile=profile, read=read, cached=cached, progress=progress):
                        extra = (*profile, "GROUP_WAIT", f"SECOND_READ={read}", f"SECOND_CACHE={cached}")
                        if progress:
                            extra += ("PROGRESS",)
                        raw, state = self.recorded_aql(32, 32, 2, head, 18, extra)
                        refused = (read == 17 and not progress) or max(read, cached) > 4096
                        self.assertEqual(state[-2:], (1, -1) if refused else (0, 0))
                        packets = bytearray(range(128))
                        if profile:
                            packets[48:64] = packets[112:128] = bytes(16)
                        self.assertEqual(raw[:256], b"\xcc" * 256 if refused else packets * 2)
                        count = 0 if refused else 2
                        self.assertEqual(state[4:8], (4096 + count, 4096 + count, count, count))
                        # A slow preflight kicks only the older pending work.
                        published = 4096 if read == 17 else 4095
                        if count and head:
                            published = 4096 + head
                        self.assertEqual(state[:4], (published, published, published - 1, published - 1))
                        observed = 18 if progress else max(read, cached)
                        cases.append(
                            (fields("aql-grant", 4096, 16, 4096, observed, 32), "refused" if state[-2] else "ok")
                        )

        for start, cached in (
            (8191, 8191),
            (2**64 - 18, 2**64 - 18),
            (2**64 - 17, 2**64 - 17),
            (2**64 - 1, 2**64 - 1),
            (2**64 - 1, 0),  # a wrapped last slot would look free on this stale cache
        ):
            with self.subTest(start=start, cached=cached):
                extra = (f"SECOND_WRITE={start}", f"SECOND_READ={start}", f"SECOND_CACHE={cached}")
                raw, state = self.recorded_aql(32, 32, 2, 1, 18, extra)
                refused = start + 1 + 16 >= 2**64
                self.assertEqual(state[-2:], (1, -1) if refused else (0, 0))
                if refused:
                    self.assertEqual(raw[:256], b"\xcc" * 128 + bytes(128))
                    self.assertEqual(state[:8], (4095, start - 1, 4094, start - 2, 4096, start, 0, 0))
                else:
                    self.assertEqual(raw[:256], bytes(range(128)) * 2)
                    self.assertEqual(state[:8], (4097, start + 1, 4096, start, 4098, start + 2, 2, 2))
                cases.append((fields("aql-grant", 4096, 16, start, start, 32), "refused" if state[-2] else "ok"))
        compare(PLASM, cases)

    def test_aql_replay(self):
        def replay(first, second=0, *, devices=2, head=0, read=18, extra=(), refused=False):
            with self.subTest(first=first, second=second, devices=devices, head=head, read=read, extra=extra):
                raw, state = self.recorded_aql(first, second, devices, head, read, extra)
                self.assertEqual(state[-2:], (1, -1) if refused else (0, 0))
                for i, count in enumerate((first, second)):
                    copied = 0 if refused else count // 16
                    if "STALL" in extra:
                        copied = 1 if i == 0 else 0
                    expected = bytearray(range(64 * copied))
                    if "PROFILE" in extra:
                        # No signal slots configured. Both tag and completion must be cleared.
                        for j in range(copied):
                            expected[64 * j + 48 : 64 * j + 64] = bytes(16)
                    expected = expected.ljust(128, b"\xcc")
                    self.assertEqual(raw[i * 128 : i * 128 + 128], expected)
                    self.assertEqual((state[4 + i], state[6 + i]), (4096 + copied, copied))
                    publish = 4096 + min(copied, head) if head and not refused and (first or second) else 4095
                    if "STALL" in extra:
                        publish = 4096 + copied
                    self.assertEqual((state[i], state[2 + i]), (publish, publish - 1))

        for first in (0, 16, 32, 1, 15, 17, 31):
            invalid = first % 16 != 0
            replay(first, extra=("DIRECT=0",), refused=invalid)
            replay(first, head=1, refused=invalid)
        for head in (0, 1, 2, 0xFFFFFFFF):
            replay(32, 16, head=head)
            replay(16, 17, head=head, refused=True)
            replay(16, 4081 * 16, head=head, refused=True)
            replay(16, 16, head=head, extra=("NULL_BUFFER=1",), refused=True)
        replay(0, 16, head=1, extra=("NULL_BUFFER=0",))
        replay(16, devices=3, refused=True)
        replay(16, head=1, read=4097, refused=True)
        replay(17, extra=("DIRECT=0", "PROFILE"), refused=True)
        replay(32, extra=("DIRECT=0", "PROFILE"))
        for options in (("DIRECT=0", "STALL"), ("DIRECT=0", "PROFILE", "STALL")):
            replay(32, extra=options, read=17, refused=True)
        for fault in (("DIRECT=2",), ("DIRECT=0", "NULL_BUFFER=0"), ("NULL_ARRAY=rdi",), ("NULL_ARRAY=rsi",)):
            replay(16, extra=fault, refused=True)

    def test_aql_headroom(self):
        cases = []
        for target in kbundle.TARGETS.values():
            if kbundle.AQL not in target.queue_kinds():
                continue
            multi = target.name == "gfx1250"
            cap, margin = (4096, 16) if multi else (4194304, 64)
            with self.subTest(target=target.name):
                ready, state = self.aql_packet(target.name, 256, 256, 0, 0, margin + 1)
                self.assertEqual((state.written, state.waits, state.fatal), (cap + 1, 0, 0))
                self.assertEqual((state.published, state.bell), (cap - 1, cap - 2), "early AQL publication")
                if multi:
                    # Exactly at the margin a stale read index must be refreshed.
                    # One slot above it the fast path can keep the cached value.
                    self.assertEqual(state.cached, margin + 1)
                    for cached in (margin, margin + 1):
                        packet, after = self.aql_packet(target.name, 256, 256, 0, 0, cached + 1, cached=cached)
                        self.assertEqual(packet, ready)
                        self.assertEqual(after, state, f"cached index {cached}")
                stalled, result = self.aql_packet(
                    target.name,
                    256,
                    256,
                    0,
                    0,
                    margin,
                    cached=margin if multi else 0,
                    stall=True,
                    mode=None if multi else "PROGRESS",
                )
                self.assertEqual(result.waits, 2, "AQL writer must wait at the headroom limit")
                self.assertEqual((result.published, result.bell), (cap, cap - 1))
                if multi:
                    self.assertEqual((result.written, result.fatal, result.sync), (cap, 1, -1))
                    self.assertEqual(stalled, b"\xcc" * 64)
                else:
                    self.assertEqual(result.written, cap + 1)
                    self.assertEqual(stalled, ready)
                    blocked = (target.name, 256, 256, 0, 0, margin)
                    packet, retired = self.aql_packet(*blocked, stall=True, mode="ROOM")
                    self.assertEqual(packet, b"\xcc" * 64)
                    self.assertEqual((retired.written, retired.fatal, retired.waits), (cap, 1, 2))
                    self.assertIsNone(self.aql_packet(*blocked, stall=True, mode="FATAL"))
                    untouched, failed = self.aql_packet(*blocked, stall=True, mode="SYNC")
                    self.assertEqual(untouched, b"\xcc" * 64)
                    self.assertEqual((failed.written, failed.fatal, failed.sync, failed.waits), (cap, 1, -1, 2))
                cases.append((fields("aql-room", cap, margin, cap, margin), "refused"))
                cases.append((fields("aql-room", cap, margin, cap, margin + 1), "ok"))
        compare(PLASM, cases)

    def test_parallel_producers(self):
        source = Path("tests/verification/aql_room")
        obj = assemble(self.folder, source.with_suffix(".asm"), includes=["arch/gfx1250/runtime", "tools/prof"])
        exe = self.folder / "aql_room"
        flags = ["cc", "-std=c11", "-O2", "-Wall", "-Werror", "-no-pie", "-pthread"]
        subprocess.run([*flags, ROOT / source.with_suffix(".c"), obj, "-o", exe], check=True, timeout=30)
        *rows, verdict = subprocess.check_output([exe], text=True, timeout=60).splitlines()
        self.assertEqual(verdict, "AQL_ROOM_OK")
        answers = [tuple(map(int, row.split())) for row in rows]
        self.assertEqual((len(answers), {row[-1] for row in answers}), (4800, {0, 1}))
        cases = {
            fields("aql-grant", 4096, 16, written, read, 16 * slots): "ok" if granted else "refused"
            for written, read, slots, granted in answers
        }
        compare(PLASM, list(cases.items()))

    def test_multi_aql_admission(self):
        obj = assemble(
            self.folder, Path("tests/verification/aql_admission.asm"), includes=["arch/gfx1250/runtime", "tools/prof"]
        )
        exe = self.link_probe(obj)
        limit = 320 * 1024
        plain = (1, 1, 1)
        cases = []

        def run(
            record,
            *,
            refused=False,
            gpu=0,
            grid=(1024, 1, 1),
            cluster=plain,
            block=256,
            fixed=0,
            requested=0,
            options=0,
        ):
            data = struct.pack("<12I", gpu, *grid, *cluster, block, fixed, requested, record, options)
            raw = subprocess.check_output([exe], input=data, timeout=5)
            address, producer, words, queued, fatal, sync = struct.unpack("<QQIIIi", raw[128:])
            x, y, z = grid
            packed, wg = divmod(block, 65536)
            ext = packed > 1 or cluster != plain
            clean = [b"\xcc" * 64, b"\xdd" * 64]
            self.assertEqual(fatal, int(refused), data.hex())
            if refused:
                self.assertEqual((producer, words, queued, sync), (0, 0, 0, -1))
            else:
                self.assertEqual((producer, words, queued, sync), (1 - record, 16 * record, 1, 0))
                packet = bytearray(64)
                dims = 1 if packed > 1 or y == z == 1 else 3
                struct.pack_into("<4H", packet, 4, wg, 1, 1, 0)
                if ext:
                    cx, cy, cz = (packed, 1, 1) if packed > 1 else cluster
                    ny, nz = (1, 1) if packed > 1 else (y // cy, z // cz)
                    struct.pack_into("<HBB", packet, 0, 0x1500, 3, dims)
                    struct.pack_into("<IHH3B", packet, 12, x // (wg * cx), ny, nz, cx, cy, cz)
                else:
                    struct.pack_into("<HH", packet, 0, 0x1502, dims)
                    struct.pack_into("<III", packet, 12, x, y, z)
                    if options & 8:
                        struct.pack_into("<Q", packet, 48, 0x7321D4EF)
                struct.pack_into("<IIQQ", packet, 24, 37, max(fixed, requested), address, 0x123456789ABCDEF0)
                clean[record] = packet
            self.assertEqual(raw[:128], b"".join(clean))
            if not ext and not gpu and not (options & 5) and y == z == 1:
                query = fields("aql-packet", "gfx1250", 132, x, 1, 0, wg, fixed, requested)
                observed = raw[record * 64 : (record + 1) * 64]
                cases.append((query, "refused" if fatal else fields(*struct.unpack_from("<H6xI12xI", observed, 4))))

        for record in (0, 1):
            for options in (0, 2):
                for fixed, requested in [(0, 0), (1024, 2048), (limit, 0), (0, limit), (limit + 1, 0), (0, limit + 1)]:
                    run(
                        record, options=options, fixed=fixed, requested=requested, refused=max(fixed, requested) > limit
                    )
            for args in [
                {"grid": (512, 2, 4)},
                {"grid": (4096, 1, 1), "block": (16 << 16) | 256},
                {"grid": (1024, 3, 5), "cluster": (4, 3, 5), "block": (2 << 16) | 256},
                {"grid": (1024, 1, 1), "cluster": (2, 1, 1)},
                {"grid": (1024, 131070, 196605), "cluster": (2, 2, 3)},
                {"grid": (4096, 16, 16), "cluster": (16, 16, 16)},
                {"grid": (4096, 1, 1), "cluster": (16, 1, 1)},
                {"grid": (512, 1, 1), "block": (16 << 16) | 32},
            ]:
                run(record, fixed=512, requested=1024, **args)
            for args in [
                {"gpu": 1},
                {"gpu": 1 << 24},
                {"gpu": 2**32 - 1},
                {"options": 4},
                {"block": 0},
                {"block": 1025},
                {"grid": (0, 1, 1)},
                {"grid": (256, 0, 1)},
                {"grid": (256, 1, 0)},
                {"block": 2 << 16},
                # Exactly divisible grids isolate the size guard from the tail checks.
                {"grid": (4352, 1, 1), "cluster": (17, 1, 1)},
                {"grid": (544, 1, 1), "block": (17 << 16) | 32},
                # A premature byte truncation would turn 257 into one.
                {"grid": (8224, 1, 1), "block": (257 << 16) | 32},
                {"grid": (256, 17, 1), "cluster": (1, 17, 1)},
                {"grid": (256, 1, 17), "cluster": (1, 1, 17)},
                {"block": (17 << 16) | 32},
                {"block": (3 << 16) | 256},
                {"cluster": (3, 1, 1)},
                {"grid": (1025, 1, 1), "cluster": (2, 1, 1)},
                {"cluster": (2, 2, 1)},
                {"cluster": (2, 1, 2)},
                {"grid": (1024, 65536, 1), "cluster": (2, 1, 1)},
                {"grid": (1024, 1, 65536), "cluster": (2, 1, 1)},
            ]:
                run(record, refused=True, **args)
            for dim in range(3):
                for bad in (0, 17, 257, 2**32 - 1):
                    sizes = list(plain)
                    sizes[dim] = bad
                    run(record, refused=True, cluster=sizes)
        # Only ordinary dispatch packets may store a profiler tag at byte 48.
        for options in (8, 10):
            run(1, options=options)
            run(1, options=options, grid=(512, 2, 4))
            run(1, options=options, grid=(512, 2, 4), cluster=(2, 2, 2))
            run(1, options=options, cluster=(2, 1, 1))
            run(1, options=options, block=(2 << 16) | 256)
        run(1, refused=True, options=1)
        compare(PLASM, cases)

    def test_multi_aql_refusal(self):
        args = ("gfx1250", 256, 256, 0, 0)
        self.aql_packet(*args, 17, mode="SIGNAL")
        self.assertIsNone(self.aql_packet(*args, 17, mode="ABORT"))
        # An impossible cached position must fail before a plausible refresh
        # can conceal it. A read-ahead on the first refresh must not kick.
        for read, cached in [(17, 4097), (4097, 0)]:
            packet, state = self.aql_packet(*args, read, cached=cached, stall=True)
            self.assertEqual((state.written, state.fatal, state.sync, state.waits), (4096, 1, -1, 0))
            self.assertEqual((state.published, state.bell), (4095, 4094))
            self.assertEqual(packet, b"\xcc" * 64)
        for mode, read in [("SYNC", 4097), ("WRAP", 17), ("IB", 17), ("CARRY", 17), ("READ_AHEAD", 16)]:
            with self.subTest(mode=mode):
                packet, state = self.aql_packet(*args, read, mode=mode, stall=True)
                self.assertEqual((state.written, state.fatal, state.sync), (4096, 1, -1))
                self.assertEqual(packet, b"\xcc" * 64)

    def test_wave64_profile(self):
        profile = self.folder / "plasm_prof.bin"
        for gpu in ("gfx950", "gfx942", "gfx90a"):
            with self.subTest(gpu=gpu):
                for failed in (0, 1):
                    profile.unlink(missing_ok=True)
                    self.aql_packet(gpu, 256, 256, 0, 0, 65, mode=f"FINI={failed}")
                    if failed:
                        self.assertFalse(profile.exists())
                    else:
                        self.assertEqual(profile.read_bytes()[:4], b"PRF1")

    def test_wave64_callers(self):
        # Use the descriptor at the actual packet address, including the
        # bytes copied by the caller. The runtime only sees a GPU VA.
        # Kernel, active work-items and block size for the fixed test inputs.
        dense = [
            ("embed", 256, 64),
            ("rmsnorm", 256, 256),
            ("gemv_q8", 4096, 64),
            ("gemv_q4k", 4096, 64),
            ("rope", 512, 64),
            ("attn", 512, 64),
            ("swiglu", 700, 256),
            ("argmax", 256, 256),
        ]
        build = self.folder / "build"
        for folder in (build, self.folder / "jobs"):
            folder.mkdir()
            (folder / "test_inputs.bin").write_bytes(bytes(0x1F000))
        cases = []
        for gpu in ("gfx950", "gfx942", "gfx90a"):
            arch = ROOT / "arch" / gpu
            includes = [arch / "runtime", "tools/prof", "toolchain/isa"]
            backend = assemble(self.folder, Path("tests/verification/wave64_callers.asm"), includes=includes)
            for smoke in (False, True):
                with self.subTest(gpu=gpu, smoke=smoke):
                    path = arch / ("tests/smoke" if smoke else "engines/dense")
                    kernels = [("smoke", 16384, 256)] if smoke else dense
                    blobs = [
                        assemble(build, path / f"k_{name}.asm", includes=includes, flat=True).read_bytes()
                        for name, _, _ in kernels
                    ]
                    caller = path / ("kfd_smoke.asm" if smoke else "test_kernels.asm")
                    hooks = ["init", "alloc", "fini"] + (["dispatch", "sync"] if smoke else [])
                    defines = [f"kfd_{name}=probe_{name}" for name in hooks] + ["kfd_print_str=probe_print"]
                    obj = assemble(self.folder, caller, includes=includes, defines=defines)
                    raw = subprocess.check_output([self.link_probe(obj, backend)], cwd=self.folder, timeout=5)
                    base = struct.unpack_from("<Q", raw)[0]
                    arena = raw[8:0x8008]
                    ring = raw[0x8008:]
                    sync, dispatch, enqueue = 0x1503, 0x11502, 0x10B02
                    if smoke:
                        headers = [sync, dispatch, sync] + [enqueue] * 200 + [sync]
                    else:
                        headers = [dispatch, sync] * len(dense)
                    self.assertEqual(len(ring), 64 * len(headers))
                    index = 0
                    for i, header in enumerate(headers):
                        packet = ring[i * 64 : (i + 1) * 64]
                        self.assertEqual(struct.unpack_from("<I", packet)[0], header)
                        if header == sync:
                            continue
                        block, grid, total, address = struct.unpack_from("<H6xI12xIQ", packet, 4)
                        slot = 0 if smoke else index
                        offset = address - base
                        self.assertEqual(offset, slot * 4096)
                        blob = blobs[slot]
                        self.assertEqual(arena[offset : offset + len(blob)], blob)
                        fixed, r2 = struct.unpack_from("<I48xI", arena, offset)
                        # No additional dynamic allocation in these fixtures.
                        _, active, wg = kernels[slot]
                        query = fields("aql-packet", gpu, r2, active, 1, 0, wg, fixed, 0)
                        cases.append((query, fields(block, grid, total)))
                        index += 1
        self.assertEqual(len(cases), 627)
        compare(PLASM, cases)

    def test_queue_clocks(self):
        cases = []
        for target, flags, period, duration in (
            (1030, ["DIRECT"], 65536, 15),
            (1201, ["DIRECT"], 65536, 15),
            (1201, [], 4096, 15),
            (1201, ["ROOM"], 4096, 15),
            (1250, ["AQL", "ROOM"], 1024, 15),
            (1250, ["AQL"], 65536, 90),
            (1250, ["AQL", "SECOND"], 65536, 90),
        ):
            obj = assemble(
                self.folder,
                Path("tests/verification/queue_clock.asm"),
                includes=[f"arch/gfx{target}/runtime", "tools/prof"],
                defines=flags,
            )
            parts = [obj]
            if target == 1201 and "DIRECT" not in flags:
                runtime = Path("arch/gfx1201/runtime")
                parts.append(assemble(self.folder, runtime / "kfd.asm", includes=[runtime]))
            program = self.link_probe(*parts)
            direct = "DIRECT" in flags
            limit = 2**63 - 1
            s, f = divmod(limit - duration * 10**9, 10**9)
            for mode, start, ns, finish, fraction, first, second in [
                (0, 10, 25, 10, 25, 0, 0),
                (0, 10, 25, 10, 24, 0, 0),
                (0, 10, 25, 9, 999999999, 0, 0),
                (0, 10, 25, 10 + duration, 24, 0, 0),
                (0, 10, 25, 10 + duration, 25, 0, 0),
                (0, 10, 25, 10 + duration, 26, 0, 0),
                (0, 10, 25, 10, 25, -1, 0),
                (0, 10, 25, 10, 25, 0, -1),
                (0, 10, 10**9, 11, 0, 0, 0),
                (0, 10, 0, 11, 10**9, 0, 0),
                (0, 2**63, 0, 11, 0, 0, 0),
                (0, 10, 0, 2**63, 0, 0, 0),
                (1, 10, 25, 10 + duration, 25, 0, 0),
                (1, 10, 25, 10, 25, 0, -1),
                (2, 10, 25, 10, 25, 0, 0),
                (3, 10, 25, 10 + duration, 24, 0, 0),
                (0, s, f, s + duration, f - 1, 0, 0),
                (0, s, f + 1, s + duration, f, 0, 0),
                (0, s + duration, f + 1, s + duration, f + 1, 0, 0),
                (0, s + duration + 1, 0, s + duration + 1, 0, 0, 0),
                (0, s, f, s + duration, f + 1, 0, 0),
                (0, 0, 0, 2**63 // 10**9 + 1, 0, 0, 0),
                (0, 0, 0, 2**64 // 10**9 + 1, 0, 0, 0),
            ]:
                with self.subTest(
                    target=target,
                    flags=flags,
                    mode=mode,
                    start=start,
                    ns=ns,
                    finish=finish,
                    fraction=fraction,
                    first=first,
                    second=second,
                ):
                    data = struct.pack("<QqQQqQQ", mode, first, start, ns, second, finish, fraction)
                    run = subprocess.run([program], input=data, capture_output=True, timeout=5, check=True)
                    reads, polls, rc, retired = struct.unpack("<QQqQ", run.stdout[-32:])
                    valid = first == 0 and start < 2**63 and ns < 10**9
                    if not direct:
                        valid = valid and (start + duration) * 10**9 + ns <= limit
                    expected_polls = {0: 1, 1: period, 2: 1, 3: period + 1}[mode]
                    if "DIRECT" in flags and mode in (1, 3):
                        expected_polls -= 1
                    self.assertEqual(
                        (reads, polls),
                        ((1 if mode == 2 else 3 if mode == 3 else 2), expected_polls) if valid else (1, 0),
                    )
                    elapsed = (finish - start) * 10**9 + fraction - ns
                    allow = (
                        valid
                        and not second
                        and finish < 2**63
                        and fraction < 10**9
                        and 0 <= elapsed < duration * 10**9
                        and mode in (0, 3)
                    )
                    self.assertEqual((rc, retired), (0, 0) if allow else (-1, 1))
                    if mode != 2:
                        kind = "wait-open" if direct else fields("wait-window", duration * 10**9)
                        query = fields(kind, int(first == 0), int(second == 0), start, ns, finish, fraction)
                        cases.append((query, "ok" if rc == 0 else "refused"))
        self.assertEqual(len(cases), 154)
        compare(PLASM, cases)

    def test_wave64_deadline(self):
        # The fixture supplies timespec fields and raw syscall results. It
        # also checks that a waiting enqueue retains all packet arguments.
        cases = []
        for gpu in ("gfx90a", "gfx942", "gfx950"):
            obj = assemble(
                self.folder,
                Path("tests/verification/wave64_deadline.asm"),
                includes=[f"arch/{gpu}/runtime"],
            )
            program = self.link_probe(obj)

            def sample(mode, s, ns, t, nt, first=0, second=0, program=program):
                data = struct.pack("<QqQQqQQ", mode, first, s, ns, second, t, nt)
                raw = subprocess.check_output([program], input=data, timeout=5)
                ok, reads, polls, retired = struct.unpack("<4Q", raw[-32:])
                if mode == 0:
                    self.assertEqual((ok, reads, polls, retired), (1, 0, 0, 0))
                    return
                valid = first == 0 and s < 2**63 and ns < 10**9
                expected = {1: (2, 1), 2: (2, 1024), 3: (2, 1), 4: (2, 65536), 5: (4, 2049), 10: (2, 0)}
                self.assertEqual((reads, polls), expected[mode] if valid else (1, 0))
                elapsed = (t - s) * 10**9 + nt - ns
                allow = valid and second == 0 and t < 2**63 and nt < 10**9 and 0 <= elapsed < 15 * 10**9
                self.assertEqual((ok, retired), (int(allow), int(not allow)))
                query = fields("wait-open", int(first == 0), int(second == 0), s, ns, t, nt)
                cases.append((query, "ok" if ok else "refused"))

            # Free slot, progress during reservation, completion during sync.
            sample(0, 0, 0, 0, 0, first=-1)
            sample(5, 75, 500, 90, 499)
            for mode in (1, 3, 10):
                for secs, nanos in [(0, 0), (12, 123), (2**63 - 16, 999999999)]:
                    for delta in (-1, 0, 1, 14_999_999_999, 15_000_000_000, 15_000_000_001):
                        t, nt = divmod(secs * 10**9 + nanos + delta, 10**9)
                        sample(mode, secs, nanos, t % 2**64, nt)
                sample(mode, 1, 2, 1, 2, first=-1)
                sample(mode, 1, 2, 1, 2, second=-1)
                sample(mode, 1, 10**9, 2, 0)
                sample(mode, 1, 0, 1, 10**9)
                sample(mode, 2**63, 1, 2**63, 2)
                sample(mode, 2**63 - 1, 0, 2**63, 1)
                sample(mode, 2, 0, 1, 999999999)
            # Neither the reader nor the signal makes progress.
            for mode in (2, 4):
                sample(mode, 5, 123, 20, 123)
                sample(mode, 5, 123, 5, 124, second=-1)
        self.assertEqual(len(cases), 240)
        compare(PLASM, cases)

    def qwen4_firmware(self):
        engine = (ROOT / "baremetal/drivers/amd_gfx12/amd_qwen4.inc").read_text()
        state = (ROOT / "baremetal/efi/state.inc").read_text()
        self.assertEqual(state.count("%elifdef QWEN4_ENGINE\n"), 1)
        self.assertEqual(state.count("%elifdef HOTSWAP_TEST\n"), 1)
        bss = state.split("%elifdef QWEN4_ENGINE\n")[1].split("%elifdef HOTSWAP_TEST\n")[0]
        constants, entry = engine.split("q4_print_dec:\n")
        return constants, bss, entry

    def test_qwen4_firmware_state(self):
        # Measure the distance to the next actual label. An undersized
        # object can silently redirect later writes into another field.
        constants, bss, _ = self.qwen4_firmware()
        labels = re.findall(r"^(q4_\w+):", bss, re.MULTILINE)
        spans = dict.fromkeys(["conv_cur", "gdn_cur", "ple_cur", "ple_nc", "ple_nk", "ple_nq", "mtp_steps"], (1, 8))
        spans.update(
            ple_mult=(3, 8),
            ple_off=(16, 8),
            ple_voc=(16, 8),
            rev_bytes=(512, 1),
            byte_ids=(256, 4),
            vtable=(524288, 4),
            vstrings=(248320, 8),
            mtable=(524288, 16),
        )
        path = self.folder / "layout.asm"
        lines = ["bits 64", constants, "section .bss", "state_start:", bss, "state_end:", "section .data"]
        labels.append("state_end")
        for name in spans:
            label = "q4_" + name
            next_label = labels[labels.index(label) + 1]
            lines.append(f"dq {label} - state_start, {next_label} - {label}")
        path.write_text("\n".join(lines) + "\n")
        data = assemble(self.folder, path, flat=True).read_bytes()
        cases = []
        for (name, (count, width)), (start, size) in zip(spans.items(), struct.iter_unpack("<QQ", data), strict=True):
            with self.subTest(field=name):
                self.assertGreaterEqual(size, count * width, name)
            cases.append((fields("matrix", start, size, count, width, width), "ok"))
            cases.append((fields("matrix", start, count * width - 1, count, width, width), "refused"))
        compare(PLASM, cases)

    def test_qwen4_tokenizer(self):
        constants, bss, _ = self.qwen4_firmware()
        variants = sorted((ROOT / "baremetal/drivers/amd_gfx12").glob("amd_qwen4*.inc"))
        self.assertEqual(len(variants), 4)
        code = set()
        for path in variants:
            text = path.read_text()
            code.add(text[text.index("q4_vslot:\n") : text.index("q4_encode_piece:\n")])
        # Each image has its own copy of the same routines.
        (tokenizer,) = code
        strings = ("<|im_start|>", "<|im_end|>", "<think>", "</think>")
        labels = ("im_start", "im_end", "think", "think_end")
        data = [f"s_q4_{k}: db '{s}'" for k, s in zip(labels, strings, strict=True)]
        (self.folder / "q4_token.inc").write_text(
            "\n".join([constants, "section .bss", bss, "state_end: resq 1", "section .text", tokenizer, *data, ""])
        )

        def entry(s):
            raw = s.encode()
            return struct.pack("<Q", len(raw)) + raw

        remap = iter(range(256, 512))
        alphabet = [chr(i if 33 <= i <= 126 or 161 <= i <= 172 or i >= 174 else next(remap)) for i in range(256)]
        left, right = "X" * 256, "Y" * 256
        vocab = [*alphabet, *strings, left, right, left + right]
        (self.folder / "vocab.bin").write_bytes(b"".join(map(entry, vocab)))
        for line in (left + " " + right, " XX", "XX ", "XXX"):
            (self.folder / "merge.bin").write_bytes(entry(line))
            program = self.link_probe(assemble(self.folder, Path("tests/verification/qwen4_tokenizer.asm")))
            cases = [(len(vocab), 1, len(line), int(len(line) != 513))]
            if len(line) == 513:
                cases.extend((n, 1, 513, 1) for n in (0, 262145, 2**32 + 263))
                cases.extend((263, n, 513, 1) for n in (0, 524288, 2**32 + 1))
                cases.extend((263, 1, n, 1) for n in (0, 1, 2, 514, 2**32 + 513))
            for count, merges, length, status in cases:
                with self.subTest(count=count, merges=merges, length=length):
                    data = struct.pack("<3Q", count, merges, length)
                    run = subprocess.run([program], input=data, timeout=5, check=False)
                    self.assertEqual(run.returncode, status)

    def qwen4_vm_source(self):
        m2 = (ROOT / "baremetal/drivers/amd_gfx12/amd_m2.inc").read_text()
        defs = m2[: m2.index("amd_grbm_select:\n")]
        body = m2[m2.index("%ifdef HAVE_QWEN4\n") : m2.index("amd_m2_init:\n")]
        return defs + body

    def test_qwen4_code_slots(self):
        m2 = self.qwen4_vm_source()
        macro = m2[m2.index("%ifdef HAVE_QWEN4\n") : m2.index("amd_m2_wait_tlb:\n")]
        probe = self.folder / "slot.asm"
        for offset, size, ok in [
            (0, 257, True),
            (0x2B000, 4352, True),
            (0x140000, 257, True),
            (0x14E000, 4352, True),
            (0x140000, 256, False),
            (0, 0, False),
            (0x2B000, 4353, False),
            (1, 257, False),
            (0x2C000, 257, False),
            (0x13F000, 257, False),
            (0x14F000, 257, False),
            (0x1000, 257, False),
            (0x2000, 257, False),
        ]:
            probe.write_text(
                "%define HAVE_QWEN4\n%define QWEN4_ENGINE\n%define Q4_VRAM_ARENA_OFF 0x2000000\n"
                "%define Q4_SLOT_HOST_EMB 0x2C000\n%define Q4_SLOT_KERNARG 0x40000\n"
                + macro
                + "M2_Q4_SLOT 0x1000,0x2000,8448\n"
                + f"M2_Q4_SLOT {offset},4096,blob_size\nblob_size equ {size}\n"
            )
            result = subprocess.run(
                [NASM, "-Wall", "-Werror", "-f", "bin", "-o", self.folder / "probe.bin", probe],
                timeout=5,
                capture_output=True,
                check=False,
            )
            self.assertEqual(result.returncode == 0, ok, (offset, size, result.stderr))
            if not ok:
                self.assertRegex(result.stderr, rb"(?:division by zero|kernel slot|outside RX pages)")

    def test_qwen4_initial_vm(self):
        (self.folder / "q4_vm.inc").write_text(self.qwen4_vm_source())
        root, smoke, pool = 0x1050000, 0x1054000, 0x1100000
        page, huge = 4096, 2**21
        ptb = pool + 26 * page
        base = 0x200000000000
        layouts = {
            "QWEN4_ENGINE": set(range(44)) | set(range(320, 335)),
            "QWEN4_DFLASH2": set(range(143)),
            "QWEN4_EXL3_INT8": set(range(122)),
            "QWEN4_EXL3_INT8_B16": set(range(112)),
        }
        cases = []

        def check(variant, code):
            def probe(*defines):
                obj = assemble(
                    self.folder, Path("tests/verification/qwen4_vm.asm"), includes=["."], defines=[variant, *defines]
                )
                return subprocess.check_output([self.link_probe(obj)], timeout=5)

            raw = probe()
            self.assertEqual(probe("TIMEOUT"), raw)
            expected = bytearray(b"\xa5" * (ptb + page - root))
            expected[: 5 * page] = bytes(5 * page)
            expected[pool - root :] = bytes(27 * page)
            leaves = []

            def put(table, index, value):
                struct.pack_into("<Q", expected, table - root + 8 * index, value)

            def leaf(table, index, offset, pa, size, x, w):
                flags = (1 << 63) | 0x21 | (x << 4) | (w << 6) | ((9 << 7) if size == huge else 0)
                put(table, index, pa | flags)
                (value,) = struct.unpack_from("<Q", raw, table - root + 8 * index)
                leaves.append((base + offset, value & 0xFFFFFFFFF000, size, (value >> 4) & 1, (value >> 6) & 1))

            put(root, 64, (root + page) | 1)
            for g in range(26):
                put(root + page, g, (pool + g * page) | 1)
            put(pool, 0, smoke | 1)
            put(pool, 16, ptb | 1)
            for i, (x, w) in enumerate(((1, 0), (0, 0), (0, 1))):
                leaf(smoke, i, i * page, 0x1060000 + i * page, page, x, w)
            for i in range(512):
                off = 16 * huge + i * page
                leaf(ptb, i, off, off, page, int(i in code), int(i not in code))
            for i in range(17, 26 * 512):
                leaf(pool + (i // 512) * page, i % 512, i * huge, i * huge, huge, 0, 1)
            self.assertEqual(len(raw), len(expected))
            for pos in range(0, len(raw), 8):
                self.assertEqual(raw[pos : pos + 8], expected[pos : pos + 8], (variant, hex(root + pos)))
            # Check separation across all the chunks, including the smoke
            # pages. The replay bounds the cost of pairwise admission.
            end = 0
            for _, pa, size, x, w in leaves:
                self.assertGreaterEqual(pa, end)
                self.assertFalse(x and w)
                end = pa + size
            for first in range(0, len(leaves), 64):
                trace, results = ["private-vm 31"], []
                tables = set()
                for va, pa, size, x, w in leaves[first : first + 64]:
                    tables.update((shift, va >> shift) for shift in ((39, 30, 21) if size == page else (39, 30)))
                    trace.extend([fields("map", va, pa, size, 0, x, w), fields("walk", va + size - 1)])
                    results.extend([fields("ok", 1 + len(tables)), fields(pa + size - 1, size, 0, x, w)])
                cases.append((" | ".join(trace), " | ".join(results)))

        for variant, code in layouts.items():
            check(variant, code)
        compare(PLASM, cases)

    def test_qwen4_prompt_bounds(self):
        constants, bss, source = self.qwen4_firmware()
        encoder = source[source.index("q4_encode_piece:\n") : source.index("q4_tok_print:\n")]
        embed = source[source.index("q4_embed_token:\n") :]
        (self.folder / "q4_prompt.inc").write_text(
            "\n".join(
                [constants, "section .bss", bss, "section .text", encoder, embed[: embed.index("    mov r12,rax\n")]]
            )
        )
        program = self.link_probe(assemble(self.folder, Path("tests/verification/qwen4_prompt.asm")))
        empty = 2**32 - 1

        def run(mode, length=0, start=0, token=7):
            data = struct.pack("<4I", mode, length, start, token)
            raw = subprocess.check_output([program], input=data, timeout=5)
            failed, first, last, guard, scratch, address = struct.unpack("<5IQ", raw)
            self.assertEqual(guard, empty)
            return failed, first, last, scratch, address

        for token in (0, 248319, 248320, empty):
            valid = token < 248320
            self.assertEqual(
                run(2, token=token), (int(not valid), empty, empty, empty, 4096 + 1408 * token if valid else 0)
            )
            self.assertEqual(run(0, 1, 2047, token), (int(not valid), empty, token if valid else empty, empty, 0))
            self.assertEqual(run(1, 0, 0, token)[0], int(not valid))
        self.assertEqual(run(0, 0, 2048), (0, empty, empty, empty, 0))
        self.assertEqual(run(0, 1, 2048), (1, empty, empty, empty, 0))
        self.assertEqual(run(0, 2048), (0, 7, 7, empty, 0))
        self.assertEqual(run(0, 2049), (1, 7, 7, empty, 0))
        self.assertEqual(run(0, 4096), (1, 7, 7, 7, 0))
        self.assertEqual(run(0, 4097), (1, empty, empty, empty, 0))
        # Seven special tokens and a segment without any merges.
        self.assertEqual(run(1, 2041), (0, 0, 7, empty, 2048))
        self.assertEqual(run(1, 2042), (1, 0, 0, empty, 0))

    def test_qwen4_checkpoint(self):
        constants, bss, source = self.qwen4_firmware()
        prompt = source[source.index("q4_run_prompt:\n") :]
        iteration = prompt[prompt.index(".dec_lp:\n") + len(".dec_lp:\n") : prompt.index(".dec_done:\n")]
        planner = source[source.index("q4_forward_batch4:\n") :]
        (self.folder / "q4_commit.inc").write_text(
            "\n".join(
                [
                    constants,
                    "section .bss",
                    bss,
                    "section .text",
                    source[source.index("%macro Q4_REQUIRE_STEP 0") : source.index("%define Q4_PREFILL_COUNT")],
                    "q4_run_prompt:",
                    ".dec_lp: jmp report",
                    ".enter:",
                    iteration,
                    ".dec_done: mov dword [status],1",
                    "    jmp report",
                    planner[: planner.index("    call q4_ka_alloc\n")],
                ]
            )
        )
        program = self.link_probe(assemble(self.folder, Path("tests/verification/qwen4_checkpoint.asm")))
        base = 0x120000000
        initial = base + 0x1A250000
        cases = []

        def step(pos, slot, tokens, target, limit=10, fault=0):
            data = struct.pack("<12I", pos, slot, limit, *tokens, *target, fault)
            raw = subprocess.check_output([program], input=data, timeout=5)
            state, nxt, keep, bonus, count, steps, *tail = struct.unpack("<10I4Q", raw)
            self.assertLessEqual(count, 4)
            self.assertEqual(tail[:4], tokens[:count] + [0] * (4 - count))
            if state:
                self.assertEqual((nxt, keep, tail[4:]), (pos, slot, [0, 0, 0, initial]))
            return state, nxt, keep, bonus, count, steps, tail[4:]

        inputs = [21, 31, 41, 51]
        for pos in (0, 1, 16, 2044, 2045, 2048):
            for slot in range(6):
                for mask in range(8):
                    match = [(mask >> i) & 1 for i in range(3)]
                    outputs = [x if yes else x + 1 for x, yes in zip(inputs[1:], match, strict=True)] + [61]
                    with self.subTest(pos=pos, slot=slot, mask=mask):
                        state, nxt, keep, bonus, count, steps, ptrs = step(pos, slot, inputs, outputs)
                        query = fields("checkpoint", 2048, pos, slot, *match)
                        if slot >= 5 or not 1 <= pos <= 2044:
                            self.assertEqual((state, steps), (2, 0))
                            cases.append((query, "refused"))
                            continue
                        accepted = (match + [0]).index(0)
                        expected = (slot + 1 + accepted) % 5
                        self.assertEqual(
                            (state, nxt, keep, bonus), (0, pos + 1 + accepted, expected, outputs[accepted])
                        )
                        self.assertEqual((count, steps), (1 + accepted, 3 + int(accepted == 3)))
                        gdn = base + (expected << 26)
                        self.assertEqual(
                            ptrs, [gdn, gdn + 0x3C00000, gdn + 0x3F00000, base + 0x1A230000 + 32768 * accepted]
                        )
                        cases.append((query, fields(nxt, keep)))
        self.assertEqual(len(cases), 288)
        compare(PLASM, cases)
        target = inputs[1:] + [61]
        outputs = []
        for accepted in range(4):
            votes = target.copy()
            votes[accepted] = 61
            for stop in range(4):
                for budget in range(5):
                    with self.subTest(accepted=accepted, stop=stop, budget=budget):
                        code = 12 + stop if stop < 3 else 0
                        result = step(7, 3, inputs, votes, limit=1 + budget, fault=code)
                        continuing = accepted < budget and accepted <= stop
                        self.assertEqual(result[0], int(not continuing))
                        self.assertEqual(result[4], 1 + min(accepted, budget, stop))
                        advanced = int(result[2] != 3)
                        self.assertEqual(advanced, int(continuing))
                        query = fields("draft-output", accepted, budget, stop, 1)
                        outputs.append((query, fields(result[4] - 1, advanced)))
        for fault in (1, 2, 3, 4, 5, 6, 7, 9, 10, 11):
            with self.subTest(fault=fault):
                result = step(7, 3, inputs, target, fault=fault)
                self.assertEqual(result[0], 2)
                if fault in (1, 2, 5, 6, 7):
                    # A damaged slot or failed KV update leaves only the
                    # previous verified token on the console.
                    self.assertEqual(result[4], 1)
                    outputs.append((fields("draft-output", 3, 9, 3, 0), fields(result[4] - 1, int(result[2] != 3))))
                if fault in (3, 4):
                    # An incomplete verifier cannot emit drafts or issue
                    # the final KV write, even if a later check also fails.
                    self.assertEqual(result[4:6], (1, 3))
                if fault >= 9:
                    self.assertEqual(result[4:6], (0, 0))
        self.assertEqual(len(outputs), 85)
        compare(PLASM, outputs)
        self.assertEqual(step(7, 3, inputs, target, fault=8), step(7, 3, inputs, target))
        self.assertEqual(step(7, 3, [248319, 65535, 65535, 65535], [65535, 65535, 65535, 248319])[3], 248319)
        for limit in range(5):
            with self.subTest(limit=limit):
                result = step(7, 3, inputs, target, limit=limit)
                self.assertEqual((result[0], result[4]), (1, limit))
        for value in (248044, 248045, 248046):
            tokens = [value, *inputs[1:]]
            self.assertEqual(step(7, 3, tokens, target)[0:6], (1, 7, 3, value, 0, 0))
        for i in range(4):
            for value in (248320 if i == 0 else 65536, 2**32 - 1):
                tokens = inputs.copy()
                tokens[i] = value
                with self.subTest(token=i, value=value):
                    self.assertEqual(step(7, 3, tokens, target)[0], 2)
            for value in (248320, 2**32 - 1):
                bad = target.copy()
                bad[i] = value
                with self.subTest(vote=i, value=value):
                    self.assertEqual(step(7, 3, inputs, bad)[0], 2)

    def qwen4_producers(self):
        constants, bss, source = self.qwen4_firmware()
        m2 = (ROOT / "baremetal/drivers/amd_gfx12/amd_m2.inc").read_text()
        defs = [
            line
            for line in m2.splitlines()
            if line.startswith(("%define SH_COMPUTE_", "%define M2_VA_BASE ", "%define M2_VRAM_FENCE_OFF "))
        ]
        producer = source[source.index("q4_ring_put:\n") : source.index("q4_load_one_kernel:\n")]
        init = source[source.index("    mov dword [q4_cur_slot],0") : source.index("    mov qword [q4_mtp_steps],0")]
        (self.folder / "q4_step.inc").write_text(
            "\n".join(
                [
                    constants,
                    *defs,
                    "section .bss",
                    bss,
                    "section .text",
                    producer,
                    "initial_slots:",
                    init,
                    "    ret",
                    "",
                ]
            )
        )

    def check_qwen4_packets(self, plan, data):
        self.assertEqual(len(data), 384 * (len(plan) + 2))

        def record(i):
            start = i * 384
            (n,) = struct.unpack_from("<I", data, start)
            self.assertLessEqual(n, 63)
            return list(struct.unpack_from(f"<{n}I", data, start + 4)), struct.unpack_from("<16Q", data, start + 256)

        def regs(offset, *values):
            return [0xC0007602 | len(values) << 16, offset, *values]

        def acquire(scope):
            return [0xC0065800, 0, 0xFFFFFFFF, 0xFFFFFF, 0, 0, 10, scope]

        init = regs(0x228, 16) + regs(0x218, 0) + regs(0x21B, 0, 0, 0) + regs(0x215, 0)
        init += regs(0x204, 0, 0, 0, 0, 1, 1, 0, 0) + acquire(0x1C1C1)
        self.assertEqual(record(0)[0], init)
        event = [0xC0004600, 0x80000407]
        arena = 0x200002000000
        snapshots = []
        last_kernel = last_block = None
        cases = [(fields("matrix", arena + 0x40000, 2**20, len(plan), 128, 128), "ok")]
        for i, (kid, groups, block, barrier) in enumerate(plan):
            words, args = record(i + 1)
            expected = acquire(0x1C1C0) if i == 0 else event + acquire(0x101C0) if barrier else []
            if kid != last_kernel:
                pgm = (arena + kid * 4096) >> 8
                expected += regs(0x20C, pgm & 0xFFFFFFFF, pgm >> 32) + regs(0x212, kid, kid)
            arg = arena + 0x40000 + i * 128
            expected += regs(0x240, arg & 0xFFFFFFFF, arg >> 32)
            if block != last_block:
                expected += regs(0x207, block)
            expected += [0xC0031502, groups, 1, 1, 0x8005]
            self.assertEqual(words, expected, ("dispatch", i, kid))
            cases.append((fields("pm4-grid", "gfx1201", groups * block, block), str(words[-4])))
            last_kernel, last_block = kid, block
            snapshots.append(args)
        self.assertEqual(record(-1)[0], event + [0xC0064900, 0x6600514, 0x40000000, 0x1044000, 0, 1, 0, 0])

        return snapshots, cases

    def test_qwen4_firmware_step(self):
        self.qwen4_producers()
        program = self.link_probe(assemble(self.folder, Path("tests/verification/qwen4_step.asm")))
        data = subprocess.check_output([program], timeout=5)

        # Independent schedule for the B=1 firmware prefill. Rows name
        # the kernel, workgroups, threads per group and barrier policy.
        def mix(width):
            return [(7, 4, 256, 1), (0, width // 2, 32, 1), (18, 1, 256, 1), (0, 4096, 32, 1), (8, 8, 256, 1)]

        ple = [
            (2, 8192, 32, 1),
            (2, 2048, 32, 0),
            (7, 4, 256, 1),
            (7, 4, 256, 0),
            (10, 4, 256, 1),
            (7, 4, 256, 1),
            (11, 32, 256, 1),
        ]
        delta = [(31, 3072, 32, 1), (0, 32, 32, 0), (12, 32, 256, 1), (13, 32, 128, 1), (31, 512, 32, 1)]
        attention = [
            (31, 2048, 32, 1),
            (31, 128, 32, 0),
            (31, 128, 32, 0),
            (14, 18, 256, 1),
            (52, 16, 32, 1),
            (24, 128, 32, 1),
            (31, 512, 32, 1),
        ]
        experts = [
            (2, 256, 32, 1),
            (31, 128, 32, 0),
            (31, 128, 32, 0),
            (1, 1, 32, 0),
            (16, 1, 256, 1),
            (17, 2, 256, 0),
            (3, 4096, 32, 1),
            (4, 4096, 32, 0),
            (31, 512, 32, 0),
            (17, 16, 256, 1),
            (5, 2048, 32, 1),
        ]
        combine = (9, 32, 256, 1)
        plan = [(23, 8, 256, 1)]
        for layer in range(40):
            if layer == 1:
                plan.extend(ple)
            plan.extend(mix(260))
            plan.extend(attention if layer % 4 == 3 else delta)
            plan.append(combine)
            plan.extend(mix(260))
            plan.extend(experts)
            plan.append(combine)
        plan.append((27, 8, 256, 1))
        plan.extend(mix(256))
        plan.extend([(31, 62080, 32, 1), (20, 256, 256, 1), (21, 1, 256, 1)])
        self.assertEqual(len(plan), 1157)
        snapshots, cases = self.check_qwen4_packets(plan, data)
        arena, state = 0x200002000000, 0x200002200000
        steps = 0
        for i, ((kid, groups, block, _), args) in enumerate(zip(plan, snapshots, strict=True)):
            if i in (31, 32, 34):
                slot = (31, 32, 34).index(i) + 1
                self.assertEqual(args[2], 0x1234567800000000 + slot * 4096)
            if kid == 11:
                self.assertEqual(args[3], state + 0x3F00000)
            if kid == 12:
                self.assertEqual(args[2], state + 0x3C00000 + steps * 0x18000)
            if kid == 13:
                self.assertEqual(args[4], state + steps * 0x200000)
                steps += 1
            if kid == 27:
                self.assertEqual(args[:3], (state + 0x1A250000, state + 0x1A000000, 8192))
                dst, src, count = args[:3]
                query = fields("direct-copy", "gfx1201", count, 8192, src, 32768, dst, 32768, 1, 1, 1)
                cases.append((query, fields(groups * block, groups, 4 * count)))
        self.assertEqual(steps, 30)

        # Seed the last observed state immediately before a dispatch,
        # allocation or drain. A refusal cannot append a packet or fence.
        probe = self.link_probe(
            assemble(self.folder, Path("tests/verification/qwen4_step.asm"), defines=["CHECK_ADMISSION"])
        )

        def attempt(op, i, allocated, row, ptr, quant, expected, counters):
            request = struct.pack("<8IQ", op, i, allocated, *row, quant, ptr)
            raw = subprocess.check_output([probe], input=request, timeout=5)
            code, used, queued, index, serial = struct.unpack("<4IQ", raw)
            self.assertEqual(
                (code, used, queued, index, serial), (0, *counters) if expected else (0xE0FD, 0, i, allocated, 0)
            )
            return "refused" if code else "ok"

        base = arena + 0x40000
        gate = plan.index((3, 4096, 32, 1))
        for i in (0, 1, gate, gate + 1, gate + 4, 31, len(plan) - 1):
            row = plan[i]
            ptr = base + 128 * i
            trials = [(row, ptr, i + 1, True), (row, ptr + 128, i + 1, False), (row, ptr, i, False)]
            for j in range(4):
                other = list(row)
                other[j] ^= 1
                trials.append((tuple(other), ptr, i + 1, False))
            for values, address, n, accept in trials:
                with self.subTest(i=i, values=values, address=address, n=n):
                    result = attempt(0, i, n, values, address, 12, accept, (1, i + 1, n, 0))
                    query = fields("admit-slot", base, 2**20, len(plan), 128, 128, i, n, address, *row, *values)
                    cases.append((query, result))
        for quant, kid in [(12, 3), (13, 4), (14, 5), (23, 6), (15, None)]:
            for actual in range(3, 7):
                row = (actual, 4096, 32, 1)
                attempt(0, gate, gate + 1, row, base + gate * 128, quant, actual == kid, (1, gate + 1, gate + 1, 0))
        last = len(plan)
        for op, i, n in [
            (0, last, last + 1),
            (1, 0, 0),
            (1, last - 1, last - 1),
            (1, last - 1, last),
            (1, last, last - 1),
            (2, last, last),
            (2, 1, 2),
            (3, 0, 1),
            (3, 1, 0),
            (4, 0, 0),
            (6, 0, 1),
            (7, 0, 0),
            (8, last, last),
            (9, 0, 0),
            (10, 0, 1),
            (11, last, last),
            (12, 0, 0),
            (13, 0, 1),
            (14, last, last),
            (15, 0, 0),
        ]:
            attempt(op, i, n, plan[0], base + i * 128, 12, False, ())
        attempt(5, 0, 1, plan[0], 0, 12, False, ())
        attempt(1, last, last, plan[0], 0, 12, True, (1, 0, 0, 1))
        attempt(2, last - 1, last - 1, plan[0], 0, 12, True, (0, last - 1, last, 0))
        compare(PLASM, cases)

        # Model an incomplete reset at return from the actual drain.
        path = self.folder / "q4_step.inc"
        clean = path.read_text()
        head, tail = clean.split("q4_forward_token:\n")
        self.assertEqual(tail.count("    call q4_flush_ring\n"), 3)
        for counter in ("q4_queued_disps", "q4_ka_idx"):
            faulty = tail.replace(
                "    call q4_flush_ring\n", f"    call q4_flush_ring\n    mov dword [{counter}],1\n", 1
            )
            path.write_text(head + "q4_forward_token:\n" + faulty)
            broken = self.link_probe(
                assemble(self.folder, Path("tests/verification/qwen4_step.asm"), defines=["CHECK_DRAIN"])
            )
            self.assertEqual(subprocess.run([broken], capture_output=True, timeout=5, check=False).returncode, 42)
        path.write_text(clean)

    def test_qwen4_firmware_decode(self):
        self.qwen4_producers()
        asm = Path("tests/verification/qwen4_step.asm")
        state = 0x200002200000

        def replay(plan, *defines):
            probe = self.link_probe(assemble(self.folder, asm, defines=defines))
            raw = subprocess.check_output([probe], timeout=5)
            snapshots, cases = self.check_qwen4_packets(plan, raw)
            compare(PLASM, cases)
            return snapshots

        def mix(width):
            return [(7, 4, 256, 1), (25, width, 32, 1), (18, 1, 256, 1), (25, 8192, 32, 1), (8, 8, 256, 1)]

        # Layer 40 consumes the previous hidden state, updates KV, and
        # produces a new hidden state with or without a 64K head.
        kv = [(7, 1, 256, 1), (7, 4, 256, 0), (26, 3, 256, 1)]
        kv.extend((25, 2048, 32, int(i == 0)) for i in range(4))
        kv += mix(260)
        kv += [
            (25, 8192, 32, 1),
            (25, 512, 32, 0),
            (25, 512, 32, 0),
            (14, 18, 256, 1),
            (52, 16, 32, 1),
            (24, 128, 32, 1),
            (25, 2048, 32, 1),
            (9, 32, 256, 1),
        ]
        kv += mix(260)
        kv += [
            (2, 256, 32, 1),
            (25, 512, 32, 0),
            (25, 512, 32, 0),
            (1, 1, 32, 0),
            (16, 1, 256, 1),
            (17, 2, 256, 0),
            (3, 4096, 32, 1),
            (4, 4096, 32, 0),
            (25, 2048, 32, 0),
            (17, 16, 256, 1),
            (5, 2048, 32, 1),
            (9, 32, 256, 1),
            (27, 8, 256, 1),
        ]
        draft = kv + mix(256) + [(44, 512, 64, 1), (45, 1, 256, 1)]
        self.assertEqual((len(kv), len(draft)), (38, 45))
        prefix = replay(kv, "DRAFT_HEAD=0")
        self.assertEqual(prefix, replay(draft, "DRAFT_HEAD=1")[: len(kv)])
        self.assertEqual(prefix[1][1], state + 0x1A230000)
        self.assertEqual(prefix[-1][:3], (state + 0x1A250000, state + 0x1A000000, 8192))

        def mix4(width):
            return [(54, width, 256, 1), (18, 4, 256, 1), (53, 2048, 32, 1), (8, 32, 256, 1)]

        ple = []
        for i in range(4):
            ple.extend([(2, 8192, 32, int(i == 0)), (2, 2048, 32, 0)])
        for kid, count in ((7, 8), (10, 4), (7, 4)):
            ple.extend((kid, 4, 256, int(i == 0)) for i in range(count))
        ple += [(27, 72, 256, 1), (11, 32, 256, 1)] * 4
        delta = [(50, 12288, 64, 1), (51, 64, 64, 0), (30, 32, 256, 1), (41, 256, 32, 1), (42, 128, 32, 1)]
        attention = [(50, 8192, 64, 1), (50, 512, 64, 0), (50, 512, 64, 0)]
        attention.extend((14, 18, 256, int(i == 0)) for i in range(4))
        attention += [(52, 64, 32, 1), (24, 512, 32, 1)]
        fused = (32, 16, 256, 1)
        for gate, gkid in [(12, 40), (13, 46), (23, 47)]:
            for down, dkid in [(13, 48), (14, 49)]:
                experts = [
                    (50, 512, 64, 1),
                    (50, 512, 64, 0),
                    (2, 256, 32, 0),
                    (1, 1, 32, 0),
                    (16, 4, 256, 1),
                    (17, 8, 256, 0),
                    (37, 1, 32, 1),
                    (36, 2048, 32, 0),
                    (gkid, 16384, 32, 1),
                    (24, 512, 32, 1),
                    (dkid, 2048, 32, 1),
                ]
                plan = [(23, 32, 256, 1)]
                for layer in range(40):
                    if layer == 1:
                        plan += ple
                    if layer < 2:
                        plan.append((7, 16, 256, 1))
                    plan += mix4(260)
                    plan += attention if layer % 4 == 3 else delta
                    plan += [(50, 2048, 64, 1), fused]
                    plan += mix4(260) + experts
                    plan.append(fused if layer else (9, 128, 256, 1))
                plan += [(27, 32, 256, 1)] + mix4(256) + [(43, 1940, 64, 1), (45, 4, 256, 1)]
                self.assertEqual(len(plan), 1162)
                snapshots = replay(plan, "VERIFY_FOUR", f"GATE={gate}", f"DOWN={down}")
                recurrent = 0
                for i, (kid, *_) in enumerate(plan):
                    if kid == 41:
                        # Two fresh slots, same input and four output states.
                        self.assertEqual(snapshots[i][:12], snapshots[i + 1][:12])
                        base = state + recurrent * 2**21
                        self.assertEqual(snapshots[i][4], base)
                        self.assertEqual(snapshots[i][8:12], tuple(base + j * 2**26 for j in range(1, 5)))
                        recurrent += 1
                self.assertEqual(recurrent, 30)
                self.assertEqual(snapshots[-7][:3], (state + 0x1A230000, state + 0x1A000000, 32768))

        for name in ("t_up_exps", "stride_up_exp", "stride_gate_exp+4", "stride_down_exp+4"):
            changes = ["VERIFY_FOUR", "GATE=12", "DOWN=13", f"BREAK_FIELD=Q4Layer.{name}"]
            if name == "stride_gate_exp+4":
                changes.append("BOTH_STRIDES")
            program = self.link_probe(assemble(self.folder, asm, defines=changes))
            self.assertEqual(
                subprocess.run([program], capture_output=True, timeout=5, check=False).returncode, 42, name
            )

    def test_qwen4_inference_step(self):
        self.qwen4_producers()
        _, _, source = self.qwen4_firmware()
        state = (ROOT / "baremetal/efi/state.inc").read_text()
        m2 = (ROOT / "baremetal/drivers/amd_gfx12/amd_m2.inc").read_text()
        definitions = [
            line
            for line in m2.splitlines()
            if line.startswith(
                (
                    "%define M2_RING_",
                    "%define REG_CP_HQD_PQ_WPTR_",
                    "%define M2_VRAM_RING_OFF ",
                    "%define M2_VRAM_WPTR_OFF ",
                    "%define M2_DOORBELL_IDX ",
                )
            )
        ]
        prompt = source[source.index("q4_run_prompt:\n") :]
        (self.folder / "q4_sequence.inc").write_text(
            "\n".join(
                [
                    *definitions,
                    "section .bss",
                    state[state.index("amd_m2_wptr:") : state.index("\n\n", state.index("amd_m2_batch_err:"))],
                    "section .text",
                    m2[m2.index("amd_m2_next_fence:\n") : m2.index("amd_m2_wait_fence:\n")],
                    "%macro say 1",
                    "%endmacro",
                    "q4_run_prompt:",
                    prompt[prompt.index("    ; Prefill prompt tokens") : prompt.index(".dec_done:\n")],
                    ".dec_done: jmp report",
                    "",
                ]
            )
        )
        # Omit an entire producer after the previous producer has
        # drained. An idle ring alone cannot establish step completion.
        wrapper = self.folder / "q4_sequence.inc"
        complete = wrapper.read_text()
        for call, index, finished in (
            ("q4_forward_token", 0, 0),
            ("q4_mtp_step", 0, 1),
            ("q4_mtp_step", 1, 5),
            ("q4_mtp_step", 2, 5),
            ("q4_mtp_step", 3, 5),
            ("q4_forward_batch4", 0, 6),
            ("q4_mtp_step", 4, 7),
        ):
            with self.subTest(call=call, index=index):
                marker = f"    call {call}\n"
                parts = complete.split(marker)
                # A plausible return value prevents an unrelated token
                # bound from rejecting the omitted call first.
                parts[index] += "    mov eax,17\n" + parts.pop(index + 1)
                wrapper.write_text(marker.join(parts))
                faulty = self.link_probe(assemble(self.folder, Path("tests/verification/qwen4_sequence.asm")))
                payload = struct.pack("<IIQ", 3, 0, 0)
                raw = subprocess.check_output([faulty], input=payload, timeout=5)
                code, selected, lost, printed = struct.unpack_from("<4I", raw)
                drains = struct.unpack_from("<Q", raw, 32)[0]
                self.assertEqual((code, selected, lost, drains), (0xE0FD, 0, 0, finished))
                self.assertEqual(printed, int(index > 0 or call == "q4_forward_batch4"))
        wrapper.write_text(complete)
        program = self.link_probe(assemble(self.folder, Path("tests/verification/qwen4_sequence.asm")))
        for fault in range(9, 17):
            with self.subTest(fault=fault):
                payload = struct.pack("<IIQ", 3, fault, 0)
                raw = subprocess.check_output([program], input=payload, timeout=5)
                self.assertEqual(struct.unpack_from("<4I", raw), (0xE0FD, 0, 0, 0))
                self.assertEqual(struct.unpack_from("<Q", raw, 32)[0], int(fault <= 13))
        base = 0x200002200000

        cases = []

        def step(k, start, lose=0):
            raw = subprocess.check_output([program], input=struct.pack("<IIQ", k, lose, start), timeout=5)
            status, slot, lost, emitted, *data = struct.unpack_from("<8I4Q8I", raw)
            tokens = data[:4]
            kicks, wptr, current, hidden = data[4:8]
            counts = data[8:]
            batches = [1157, 38, 1157, 45, 45, 45, 1162] + ([38] if k == 3 else [])
            done = batches[: lose - 1] if lose else batches
            self.assertEqual((status, lost), (0xE0FE, 1) if lose else (0, 0))
            self.assertEqual((kicks, counts), (len(done), done + [0] * (8 - len(done))))
            self.assertEqual(len(raw), 96 + 4 * (wptr - start))
            self.assertEqual(slot, 0 if lose else k + 1)
            self.assertEqual(current, base + (slot << 26))
            if not lose:
                self.assertEqual(hidden, base + 0x1A230000 + k * 32768)
            n = (0 if lose <= 3 else 1) if lose else k + 1
            self.assertEqual((emitted, tokens), (n, list(range(17, 17 + n)) + [0] * (4 - n)))
            # Parse the observed stream and count dispatches between
            # ordered end-of-pipe writes. A packet may not straddle wrap.
            words = struct.unpack_from(f"<{wptr - start}I", raw, 96)
            i = dispatched = 0
            observed = []
            acknowledgments = []
            arena = 0x200002000000
            kid = resource = arg = None
            first_fetch = False
            endpoints = {1157: (23, 21), 38: (7, 27), 45: (7, 45), 1162: (23, 45)}
            while i < len(words):
                header = words[i]
                self.assertEqual(header >> 30, 3)
                size = 1 if header == 0xFFFF1000 else 2 + ((header >> 16) & 0x3FFF)
                self.assertLessEqual((start + i) % 65536 + size, 65536)
                self.assertLessEqual(i + size, len(words))
                if header == 0xC0065800 and words[i + 7] == 0x1C1C0:
                    self.assertEqual(dispatched, 0)
                    first_fetch = True
                if header == 0xC0027602:
                    offset, a, b = words[i + 1 : i + 4]
                    if offset == 0x20C:
                        kid, extra = divmod(((a + (b << 32)) << 8) - arena, 4096)
                        self.assertEqual(extra, 0)
                        self.assertIn(kid, range(55))
                    if offset == 0x212:
                        self.assertEqual(a, b)
                        resource = a
                    if offset == 0x240:
                        self.assertIsNone(arg)
                        arg = a + (b << 32)
                if header == 0xC0031502:
                    self.assertTrue(first_fetch)
                    self.assertEqual(kid, resource)
                    self.assertEqual(arg, arena + 0x40000 + 128 * dispatched)
                    if not dispatched:
                        self.assertEqual(kid, endpoints[done[len(observed)]][0])
                    arg = None
                    dispatched += 1
                if header == 0xC0064900:
                    self.assertIsNone(arg)
                    self.assertIn(dispatched, endpoints)
                    self.assertEqual(kid, endpoints[dispatched][1])
                    first_fetch = False
                    observed.append(dispatched)
                    dispatched = 0
                    serial = 0xFFFFFFFC + len(observed)
                    acknowledgments.append(fields(observed[-1], words[i + 5] + (words[i + 6] << 32)))
                    self.assertEqual(words[i + 3 : i + 8], (0x1044000, 0, serial & 0xFFFFFFFF, serial >> 32, 0))
                i += size
            self.assertEqual((observed, dispatched), (done, 0))
            query = " | ".join([fields("drains", 0xFFFFFFFC, *batches), *acknowledgments])
            cases.append((query, "refused" if status else "ok"))

        for start in (0, 65535, 2**32 - 7):
            for k in range(4):
                with self.subTest(start=start, k=k):
                    step(k, start)
        for lose in range(1, 9):
            with self.subTest(lose=lose):
                step(3, 65535, lose)
        self.assertEqual(len(cases), 20)
        cases += [
            ("drains 8 5 7 | 5 9 | 7 11", "ok"),
            ("drains 8 5 7 | 5 8 | 7 11", "refused"),
            ("drains 8 5 7 | 5 9 | 7 9", "refused"),
            ("drains 8 5 7 | 5 9 | 7 8", "refused"),
            ("drains 8 5 7 | 5 9 | 6 11", "refused"),
            ("drains 8 5 | 5 9 | 7 11", "refused"),
            ("drains 8 0 | 0 9", "refused"),
            (fields("drains 8 5 | 5", 2**64), "refused"),
        ]
        compare(PLASM, cases)

    def test_wave64_decode(self):
        # Exercise each production loop, including its retry destination.
        # A successful drain must still be followed by an acknowledgment
        # or an observed stop before the host reuses a kernarg buffer.
        cases = []
        for gpu in ("gfx90a", "gfx942", "gfx950"):
            root = ROOT / "arch" / gpu / "engines/qwen4"
            loops = [("main.asm", ".dec_lp:", ".dec_build:")]
            if gpu != "gfx90a":
                loops.append(("c4_host.inc", "c4_loop:", ".build:"))
            for name, label, end in loops:
                text = (root / name).read_text()
                self.assertEqual(text.count(label), 1)
                body = text[text.index(label) :]
                (self.folder / "poll.inc").write_text(body[: body.index(end)])
                multi = name == "c4_host.inc"
                if multi:
                    release = text[text.index("c4_out_free:") :]
                    (self.folder / "release.inc").write_text(release[: release.index("    call c4_print_seq")])
                flags = ("C4", "MULTI", "FP8", "MULTI_PROMPT", "MTP_K=3") if multi else ()
                obj = assemble(
                    self.folder, Path("tests/verification/wave64_decode.asm"), includes=[root], defines=flags
                )
                program = self.link_probe(obj)
                outcomes = [
                    (1, 0, 0, 0),  # already acknowledged
                    (1, 2, 0, 0),  # early progress
                    (5, 3, 1, 0),  # sync fails even though the mirror changes
                    (1, 3, 1, 0),  # progress during the drain
                    (5, 3, 1, 0),  # successful drain without progress
                    (2, 2, 0, 0),  # early stop
                    (2, 3, 1, 0),  # stop during drain
                ]
                # Start the wait at step 2 with ack 0, except for immediate
                # success. The probe shortens the first pause budget to 3.
                samples = [
                    [1],
                    [0, 0, 1],
                    [0, 0, 0, 1],
                    [0, 0, 0, 1],
                    [0, 0, 0, 0],
                    [0, 0, "stop"],
                    [0, 0, 0, "stop"],
                ]
                if multi:
                    # Head of the separate output routine, count at limit and above it.
                    outcomes.extend([(3, 0, 0, 0), (5, 0, 0, 0)])
                else:
                    samples.append([0, 0, 0, 0])
                    outcomes.extend([(5, 3, 1, 1), (5, 0, 0, 0)])
                for mode, expected in enumerate(outcomes):
                    with self.subTest(gpu=gpu, path=name, mode=mode):
                        raw = subprocess.check_output([program], input=struct.pack("<I", mode), timeout=5)
                        actual = struct.unpack("<4I", raw)
                        self.assertEqual(actual, expected)
                        if mode < len(samples):
                            query = fields("mirror-wait", 2, 3, int(mode != 2), *samples[mode])
                            cases.append((query, fields(*actual[:2])))
            layout = self.folder / "decode-layout.asm"
            layout.write_text(
                'bits 64\n%include "qwen4_consts.inc"\ndq KSLOT_STEP_RING, Q4_MAX_SEQ, KSLOT_KERNARG_BASE, KSLOT_ARENA_SIZE\n'
            )
            for capacity in [2048] if gpu == "gfx90a" else [2048, 4096, 8192]:
                flags = [] if capacity == 2048 else [f"Q4_MAX_SEQ={capacity}", "MTP_K=3"]
                data = assemble(self.folder, layout, includes=[root], defines=flags, flat=True).read_bytes()
                ring, n, base, size = struct.unpack("<4Q", data)
                self.assertEqual((ring, n, base % 4096, size - base), (0x48400, capacity, 0, 5632 * 128))
                self.assertGreaterEqual(base, ring + 4 * n)
                cases.append((fields("matrix", ring, base - ring, n, 4, 4), "ok"))
        cases.extend(
            [
                ("mirror-wait 2 0 1 0 1", "5 0"),
                ("mirror-wait 2 0 0 1", "1 0"),
                ("mirror-wait 2 1 1 4294967295 1", "1 1"),
                ("mirror-wait 2 1 0 4294967295 1", "5 1"),
            ]
        )
        compare(PLASM, cases)

    def test_wave64_frozen_clock(self):
        for gpu in ("gfx90a", "gfx942", "gfx950"):
            obj = assemble(
                self.folder,
                Path("tests/verification/wave64_deadline.asm"),
                includes=[f"arch/{gpu}/runtime"],
            )
            program = self.link_probe(obj)
            # One poll earlier, completion is observed before wrap and
            # samples the clock again. At wrap, the queue must retire.
            for mode, expected in [
                (7, (1, 3, 65537, 0)),
                (6, (0, 2, 65538, 1)),
                # A room grant during the last poll is still usable.
                # A later grant cannot rescue a stalled producer.
                (9, (1, 3, 1025, 0)),
                (8, (0, 2, 1025, 1)),
            ]:
                with self.subTest(gpu=gpu, mode=mode):
                    data = struct.pack("<QqQQqQQ", mode, 0, 5, 123, 0, 5, 123)
                    raw = subprocess.check_output([program], input=data, timeout=5)
                    self.assertEqual(struct.unpack("<4Q", raw[-32:]), expected)

    def test_wave64_refusal(self):
        for gpu, limit in [("gfx950", 160 * 1024), ("gfx942", 65536), ("gfx90a", 65536)]:
            with self.subTest(gpu=gpu):
                args = (gpu, 256, 256, 0)
                packet, state = self.aql_packet(*args, limit, 65)
                self.assertEqual(struct.unpack_from("<I", packet, 28)[0], limit)
                self.assertIsNone(self.aql_packet(*args, limit + 1, 65, mode="FATAL"))
                cap = 4194304
                for read, mode, waits in [(cap + 1, "SYNC", 0), (64, "WRAP", 0), (64, "READ_AHEAD", 1)]:
                    packet, state = self.aql_packet(*args, 0, read, stall=True, mode=mode)
                    self.assertEqual((state.written, state.fatal, state.waits), (cap, 1, waits))
                    self.assertEqual(packet, b"\xcc" * 64)
                self.aql_packet(*args, 0, 65, mode="SIGNAL")

    def test_aql_packets(self):
        cases = []
        for target in kbundle.TARGETS.values():
            if kbundle.AQL not in target.queue_kinds():
                continue
            multi = target.name == "gfx1250"
            shapes = [
                (1028, 1, 2, 256, 0, 1024),
                (1, 1, 0, target.wave, 4096, 0),
                (4097, 3, 5, 1024, 1024, target.lds_max),
            ]
            if multi:
                shapes.append((1024, 1, 2, 256, 0, 262144))
            for n, mul, shr, wg, fixed, requested in shapes:
                active = (n * mul + (1 << shr) - 1) >> shr
                rounded = (active + wg - 1) // wg * wg
                # The CDNA callers provide the total. gfx1250 reads the static minimum itself.
                lds = requested if multi else max(fixed, requested)
                raw, state = self.aql_packet(target.name, rounded, wg, fixed, lds, 17 if multi else 65)
                self.assertEqual(state.written, (4096 if multi else 4194304) + 1)
                header, setup, x, y, z, pad, grid, gy, gz, private, group, *tail = struct.unpack("<6H5I4Q", raw[:64])
                self.assertEqual((header, setup, y, z, pad, gy, gz, private), (0x1502, 1, 1, 1, 0, 1, 1, 0))
                self.assertEqual(tail, [state.descriptor, 0x100004000, 0, 0])
                query = fields("aql-packet", target.name, 132, n, mul, shr, wg, fixed, requested)
                cases.append((query, fields(x, grid, group)))
        self.assertTrue(cases)
        compare(PLASM, cases)

    def test_gfx1250_smoke_lds(self):
        # Keep the only direct Linux PM4 client independent of the disputed
        # unit. Observe the actual dispatch arguments in both smoke builds.
        arch = ROOT / "arch/gfx1250"
        smoke = arch / "tests/smoke"
        callers = set()
        for path in arch.rglob("*"):
            if (
                path.suffix in (".asm", ".inc", ".c", ".h")
                and arch / "runtime" not in path.parents
                and "build" not in path.relative_to(arch).parts
                and re.search(r"\bkfd_(dispatch|enqueue)\b", path.read_text())
            ):
                callers.add(path)
        self.assertEqual(callers, {smoke / "kfd_smoke.asm"})
        stub = self.folder / "backend.asm"
        stub.write_text("""
bits 64
default rel
section .bss
arena: resb 0x40000
section .text
global kfd_print_str, kfd_print_hex64, kfd_init, kfd_alloc, kfd_dispatch, kfd_fini
kfd_print_str:
kfd_init:
    xor eax,eax
    ret
kfd_alloc:
    lea rax,[arena]
    ret
kfd_dispatch:
    lea rax,[arena]
    cmp rdi,rax
    jne kfd_fini
    cmp dword [rdi],0
    jne kfd_fini
    test r8d,r8d
    jnz kfd_fini
    cmp edx,256
    jne kfd_fini
    cmp ecx,256
    jne kfd_fini
    xor edi,edi
    mov eax,60
    syscall
kfd_print_hex64:
kfd_fini:
    ud2
""")
        backend = assemble(self.folder, stub)
        build = self.folder / "build"
        build.mkdir()
        for defines in [(), ("GFX1250_STRICT=1",)]:
            with self.subTest(defines=defines):
                image = assemble(build, smoke / "k_smoke.asm", includes=("toolchain/isa",), defines=defines, flat=True)
                self.assertEqual(struct.unpack_from("<I", image.read_bytes())[0], 0)
                obj = assemble(self.folder, smoke / "kfd_smoke.asm", includes=(arch / "runtime",))
                exe = self.folder / "smoke"
                subprocess.run(["ld", "-z", "noexecstack", "-o", exe, obj, backend], check=True)
                subprocess.run([exe], check=True, timeout=5)

    def test_pm4_lds_order(self):
        runtime = Path("arch/gfx1250/runtime")
        source = (ROOT / runtime / "kfd.asm").read_text()
        # Mark entry without disturbing flags. A test sync returns failure
        # immediately so no regression can reach a device or poll a fence.
        for label, entry in (
            ("kfd_ring_submit", "mov byte [order_reserved],1"),
            ("kfd_sync", "mov byte [order_synced],1\n    mov rax,-1\n    ret"),
        ):
            anchor = f"\n{label}:\n"
            self.assertEqual(source.count(anchor), 1)
            source = source.replace(anchor, f"{anchor}    {entry}\n")
        (self.folder / "kfd.asm").write_text(source)
        for floor in (0, 1023):
            for warm in (False, True):
                # A poisoned fixed-size cache entry also tests the guard
                # independently of the cold descriptor validation.
                for fixed, requested in ((1, 0), (0, 1), (0, 0)):
                    with self.subTest(floor=floor, warm=warm, fixed=fixed, requested=requested):
                        flags = [
                            "PROBE_LDS_ORDER",
                            "KFD_RING_SIZE=4096",
                            f"PROBE_FLOOR={floor}",
                            f"PROBE_FIXED={fixed}",
                            f"PROBE_LDS={requested}",
                        ]
                        if warm:
                            flags.append("PROBE_WARM")
                        obj = assemble(self.folder, PM4, includes=[runtime], defines=flags)
                        result = subprocess.run([self.link_probe(obj)], timeout=5, check=False)
                        self.assertEqual(result.returncode, 0)

    def test_pm4_start(self):
        cases = []
        for target in kbundle.TARGETS.values():
            if kbundle.PM4 not in target.queue_kinds():
                continue
            obj = assemble(
                self.folder,
                PM4,
                includes=[f"arch/{target.name}/runtime"],
                defines=["PROBE_START", "KFD_RING_SIZE=4096"],
            )
            exe = self.link_probe(obj)
            pairs = [
                (w - max(0, written), w)
                for w in (1984, 1985, 2047, 2048, 2**64 - 193, 2**64 - 192, 2**64 - 1)
                for written in (0, 768, 769, 831, 832, 959, 960, 1024)
            ] + [(33, 32)]
            for floor, w in pairs:
                for fence in (0, 1):
                    raw = subprocess.check_output([exe], input=struct.pack("<QQQ", floor, w, fence), timeout=5)
                    start = struct.unpack("<Q", raw)[0]
                    cases.append(
                        (
                            fields("pm4-start", 1024, floor, w, 64, 0 if fence else 128),
                            "refused" if start == 2**64 - 1 else str(start),
                        )
                    )
        compare(PLASM, cases)

    def reclaim_probe(self, obj, gpu):
        result = subprocess.run(
            [self.link_probe(obj)], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, check=False, timeout=5
        )
        self.assertNotEqual(result.returncode, 2, f"{gpu}: missing PM4 reservation fence with 832 unread words")
        self.assertEqual(result.returncode, 0, f"{gpu}: PM4 reclaim or late completion failed")
        return result.stdout

    def test_pm4_late_fence(self):
        for gpu in ("gfx1030", "gfx1100", "gfx1151", "gfx1250"):
            runtime = ROOT / f"arch/{gpu}/runtime"
            source = (runtime / "kfd.asm").read_text()
            # Shorten only the wait. Exercise the original timeout, failed
            # drain, late completion and new-batch paths with a host ring.
            before, after = ("cmp rax,15", "cmp rax,0") if gpu == "gfx1030" else ("mov rcx,500000000", "mov rcx,2")
            self.assertEqual(source.count(before), 1)
            (self.folder / "kfd.asm").write_text(source.replace(before, after))
            obj = assemble(
                self.folder,
                PM4,
                includes=[runtime],
                defines=[
                    "KFD_RING_SIZE=4096",
                    "PROBE_RECLAIM",
                    "PROBE_TIMEOUT",
                    f"PROBE_RECLAIM_LDS={0 if gpu == 'gfx1250' else 1025}",
                ],
            )
            output = self.reclaim_probe(obj, gpu)
            self.assertIn(b"0000000000000001", output)

    def test_c_callers(self):
        # No kernel runs. Exercise the compiled callers with fake queue
        # entry points and inert code buffers, including the two-stage draft.
        exe = self.folder / "caller"
        flags = ["cc", "-O0", "-ffunction-sections", "-fdata-sections", "-Wl,--gc-sections"]
        for gpu in ("gfx1030", "gfx1201"):
            src = ROOT / f"arch/{gpu}/engines/qwen4-dflash2/cpu_drafter"
            for name in ("df_cpu_bridge.c", "dflash2_cpu.h"):
                (self.folder / name).write_bytes((src / name).read_bytes())
            (self.folder / "df_lmhead_kbin.h").write_text(
                "static const unsigned char k_df_lmhead_q4_0_b7_topk16_r128_bin[1], k_df_topk16_s2_r128_bin[1];\n"
            )
            subprocess.run(
                [*flags, "-mavx512f", "-I", self.folder, ROOT / "tests/verification/drafter.c", "-lm", "-o", exe],
                check=True,
                timeout=30,
            )
            subprocess.run([exe], check=True, timeout=5)
        src = ROOT / "arch/gfx1250/engines/muse_spark/serving"
        (self.folder / "build").mkdir()
        (self.folder / "build/k_cb_moe_bucket_m32.bin").write_bytes(bytes(256))
        subprocess.run([*flags, "-I", src, ROOT / "tests/verification/tp4.c", "-lm", "-o", exe], check=True, timeout=30)
        run = subprocess.run([exe], cwd=self.folder, check=True, timeout=5, capture_output=True)
        self.assertEqual(run.stderr, b"FAIL k_cb_moe_bucket_m32.bin sync\n")
        self.assertFalse(run.stdout)

    def test_p1_refusal(self):
        (self.folder / "build").mkdir()
        for name in ("k_smoke", "k_add1"):
            (self.folder / f"build/{name}.bin").write_bytes(bytes(256))
        for gpu in ("gfx1100", "gfx1151"):
            runtime = Path(f"arch/{gpu}/runtime")
            objs = [
                assemble(self.folder, src, includes=[runtime])
                for src in [
                    runtime / "kfd.asm",
                    Path(f"arch/{gpu}/tests/p1/p1_smoke.asm"),
                    Path("tests/verification/p1.asm"),
                ]
            ]
            subprocess.run(
                [sys.executable, "-I", ROOT / "toolchain/verify/x86_stack.py", objs[1]], check=True, timeout=10
            )
            exe = self.link_probe(
                *objs, *[f"--wrap=kfd_{name}" for name in ("init", "queue_create", "emit_raw", "kick")]
            )
            run = subprocess.run([exe], capture_output=True, timeout=5, check=False)
            self.assertEqual(run.returncode, 19, gpu)
            self.assertTrue(
                run.stdout.endswith(
                    b"P1 FAIL stage=0000000000000013 value=0xffffffffffffffff index=0x0000000000000000\n"
                ),
                gpu,
            )

    def test_muse_splitkv_scratch(self):
        engine = ROOT / "arch/gfx1201/engines/muse_glimmer"
        main = (engine / "main.asm").read_text()
        dispatch = main[main.index("%macro ALLOC_KA") : main.index("\nmuse_forward_cb:")]
        # Run the engine dispatcher and record each launch in the unused tail of its 96-byte kernarg.
        src = self.folder / "muse.asm"
        src.write_text(f"""
{main[: main.index("extern kfd_init")]}
{main[main.index("section .bss") : main.index('%include "model_paths.inc"')]}
section .text
{dispatch}
kfd_enqueue:
    mov [rsi+64],edi
    mov [rsi+68],edx
    mov [rsi+72],ecx
    mov [rsi+76],r9d
    ret
global capture
capture:
    push rbp
    push r12
    push r15
    mov [g_arena],rdi
    lea rax,[rdi+ARENA_KA_BASE]
    mov [g_ka_ptr],rax
    mov r12d,esi
    mov [g_dec_row0],edx
    mov rbp,rcx
    mov r15,r8
    call dispatch_dec_attn
    mov rax,[g_ka_ptr]
    pop r15
    pop r12
    pop rbp
    ret
""")
        seq = 131072
        lib = self.library(src, engine, "arch/gfx1151/runtime", defines=("GFX1151", f"MG_MAX_SEQ={seq}", "DF_B=24"))
        lib.capture.argtypes, lib.capture.restype = [PTR, U32, U32, PTR, PTR], PTR
        arena, layer = ct.create_string_buffer(2 << 20), ct.create_string_buffer(128)
        act, key, value = 1 << 32, 2 << 32, 3 << 32
        gu = act + 0x3190000
        stats = gu + (64 << 20)
        cases = [(4, 16, p) for p in (16383, 16384, 16399, 19967, 19968, 32703, 32767)]
        cases += [(1, 24, 43519), (1, 24, 43520), (1, 24, seq - 1), (16, 1, seq - 1)]
        for slots, width, last in cases:
            first = 3 if width == 1 else 0
            pos = list(range(last - width + 1, last + 1)) * slots
            for i, p in enumerate(pos):
                struct.pack_into("<II", arena, 0x1000 + (first + i) * 8, p, i // width)
            for swa in (0, 1):
                with self.subTest(slots=slots, width=width, last=last, swa=swa):
                    struct.pack_into("<QQI", layer, 80, key, value, swa)
                    end = lib.capture(arena, first + len(pos), first, layer, act) - ct.addressof(arena)
                    self.assertEqual((end - 0x60000) % 192, 0)
                    row = first
                    for off in range(0x60000, end, 192):
                        rows = struct.unpack_from("<I", arena, off + 48)[0]
                        self.assertTrue(0 < rows <= first + len(pos) - row)
                        batch = pos[row - first : row - first + rows]
                        splits = max(p // 256 - (max(0, p - 2047) // 256 if swa else 0) + 1 for p in batch)
                        q, out = act + 0x1E10000 + row * 34816, act + 0x2F10000 + row * 5120
                        meta = ct.addressof(arena) + 0x1000 + row * 8
                        stride = (4096 if swa else seq) * 512
                        s1 = struct.unpack_from("<5Q4IQ4I", arena, off)
                        s2 = struct.unpack_from("<4Q2I24x4I", arena, off + 96)
                        self.assertEqual(
                            s1,
                            (
                                gu,
                                q,
                                key,
                                value,
                                meta,
                                swa,
                                stride,
                                rows,
                                8,
                                stats,
                                0x58000,
                                rows * splits * 256,
                                128,
                                1,
                            ),
                        )
                        self.assertEqual(s2, (out, q, gu, stats, rows, splits, 0x48000, rows * 4096, 128, 1))
                        self.assertLessEqual(gu + rows * splits * 16384, stats)
                        self.assertLessEqual(stats + rows * splits * 256, act + 0x7F90000)
                        row += rows
                    self.assertEqual(row, first + len(pos))

    def test_engine_calls(self):
        # Guard the direct entry points, including otherwise dormant assembly
        # configurations. This local check does not follow indirect calls.
        checked = 0
        sites = []
        for gpu in ("gfx1100", "gfx1151"):
            tree = ROOT / "arch" / gpu
            for source in (tree / "engines").rglob("*.c"):
                self.assertNotRegex(source.read_text(), r"\bvoid\s+kfd_enqueue\s*\(", source)
            for name in ("pf_gpu_test.asm", "kfd_c.asm"):
                source = tree / "tests/qwen4ctx" / name
                self.assertNotRegex(source.read_text(), r"\bcall\s+kfd_enqueue\b", source)
        for runtime in sorted((ROOT / "arch").glob("gfx*/runtime")):
            arch = runtime.parent
            for root in ["engines", "bench"]:
                for path in sorted((arch / root).rglob("*")):
                    if path.suffix not in (".asm", ".inc"):
                        continue
                    text = path.read_text()
                    if arch.name in ("gfx1201", "gfx1151", "gfx1100", "gfx1030") and re.search(
                        r"^extern .*\bkfd_enqueue\b", text, re.MULTILINE
                    ):
                        self.assertRegex(
                            text, r"(?m)^%define kfd_enqueue kfd_enqueue_checked\nextern .*\bkfd_enqueue\b", path
                        )
                    code = [line.split(";")[0].strip() for line in text.splitlines()]
                    for index, op in enumerate(code):
                        if not re.fullmatch(
                            r"call +(?:kfd_sync|kfd_mgpu_sync_all|kfd_dispatch|reset_states|sv_run_fsm_argmax)", op
                        ):
                            continue
                        if op.endswith("sv_run_fsm_argmax") and path.name != "ergo_serve.asm":
                            continue
                        checked += 1
                        after = code[index + 1 : index + 16]
                        if after[0] == "%ifdef SYNC_RC_FAULT":
                            after = after[5:]
                        if path.name.startswith("glm53_main") and after[0].startswith("pop"):
                            self.assertIn("ret", after[:4])
                            self.assertTrue(any(re.fullmatch(r"call +reset_states", s) for s in code))
                            continue
                        if path.name == "dspark_runner.asm" and after[0].startswith("add "):
                            self.assertEqual(after[:2], ["add     rsp, 8", "ret"])
                            continue
                        where = f"{path}:{index + 1}"
                        self.assertRegex(after[0], r"^test +([re]ax), *\1$", where)
                        branch, dest = after[1].split()
                        if dest == ".sync_ok" and path.name == "muse_serve_816b.asm":
                            self.assertEqual(branch, "jns", where)
                            self.assertIn("mov     eax, SYS_exit", after[2:])
                        else:
                            self.assertIn(branch, ("js", "jnz"), where)
                        following = next(line for line in after[2:] if line)
                        self.assertFalse(following.startswith(dest + ":"), where)
                        if path.name == "df_host.inc":
                            self.assertEqual(dest, ".lost", where)
                            self.assertEqual(code.count(".lost:"), 1, where)
                            lost = code.index(".lost:")
                            self.assertEqual(code[lost + 1 : lost + 3], ["call kfd_batch_abort", "ud2"], where)
                        sites.append((path.relative_to(ROOT), op.split()[1], branch, dest))
        self.assertGreater(checked, 150)
        # Review a changed branch target or polarity at its own source site.
        # The list follows source order inside each file and omits line numbers.
        snapshot = Path(__file__).with_name("engine_branches.txt")
        actual = "".join(fields(*site) + "\n" for site in sites)
        self.assertEqual(snapshot.read_text(), actual)

    def test_pm4_engine(self):
        for gpu in ("gfx1030", "gfx1100", "gfx1151", "gfx1201"):
            for grid, expected in [(256, 0), (257, 5)]:
                with self.subTest(gpu=gpu, grid=grid):
                    flags = ["KFD_RING_SIZE=4096", "PROBE_REFUSAL", f"PROBE_ENGINE={grid}"]
                    obj = assemble(self.folder, PM4, includes=[f"arch/{gpu}/runtime"], defines=flags)
                    with tempfile.TemporaryFile() as shared:
                        shared.truncate(4096)
                        result = subprocess.run([self.link_probe(obj)], stdin=shared, timeout=5, check=False)
                        self.assertEqual(result.returncode, expected)
                        shared.seek(0)
                        fence_end = 10 if expected else 0
                        self.assertEqual(struct.unpack("<Q120xQ", shared.read(136)), (fence_end, fence_end))

    def test_pm4_cache(self):
        self.pm4_cache(initialize=False)

    def test_pm4_initialization(self):
        self.pm4_cache(initialize=True)

    def pm4_cache(self, *, initialize):
        cases = []
        for target in kbundle.TARGETS.values():
            if kbundle.PM4 not in target.queue_kinds():
                continue
            with self.subTest(gpu=target.name):
                # The one-byte request on a hit must not hide a missing
                # static minimum, even when the target granule changes.
                zero_only = target.name == "gfx1250"
                fixed = 0 if zero_only else target.lds_unit + 1
                limit = 0 if zero_only else target.lds_max
                flags = ["KFD_RING_SIZE=4096", f"PROBE_HIT={limit}", f"PROBE_STATIC={fixed}"]
                if target.name == "gfx1201":
                    flags.append("PROBE_PGM")
                runtime = ROOT / "arch" / target.name / "runtime"
                if initialize:
                    # Expose the instructions between allocation and queue
                    # creation, leaving the reset writes unchanged.
                    source = (runtime / "kfd.asm").read_text()
                    start = "    ; Zero ring, ptrs, and completion fence page; reset PM4 queue state"
                    end = "    ; 10. Create Direct PM4 compute queue"
                    self.assertEqual((source.count(start), source.count(end)), (1, 1))
                    self.assertLess(source.index(start), source.index(end))
                    source = source.replace(start, "..@probe_queue_init:").replace(end, "    ret\n" + end)
                    (self.folder / "kfd.asm").write_text(source)
                    flags.append("PROBE_INIT")
                obj = assemble(self.folder, PM4, includes=[runtime], defines=flags)
                result = subprocess.run([self.link_probe(obj)], stdout=subprocess.PIPE, timeout=5, check=False)
                self.assertNotEqual(result.returncode, 2, f"{target.name}: cache hit accepted {limit + 1} LDS bytes")
                self.assertEqual(result.returncode, 0, target.name)
                raw = result.stdout
                words = struct.unpack(f"<{len(raw) // 4}I", raw)
                [r2] = [words[i + 3] for i in range(len(words) - 3) if words[i : i + 2] == (0xC0027602, 0x212)]
                self.assertEqual(r2, kbundle.fold_lds(target, kbundle.PM4, 0, fixed))
                self.assertEqual((r2 >> 15) & 511, 0 if zero_only else 2)
                cases.append((fields("direct-lds", target.name, 0, fixed, 0 if zero_only else 1), str(r2)))
        compare(PLASM, cases)

    def test_pm4_invalid_key(self):
        for gpu in ("gfx1030", "gfx1100", "gfx1151", "gfx1201", "gfx1250"):
            for key in ["NULL", "ODD"] if gpu == "gfx1201" else ["NULL"]:
                with self.subTest(gpu=gpu, key=key):
                    flags = ["PROBE_GRID=256", "PROBE_LDS=0", f"PROBE_{key}"]
                    obj = assemble(self.folder, PM4, includes=[f"arch/{gpu}/runtime"], defines=flags)
                    self.assertEqual(subprocess.check_output([self.link_probe(obj)], timeout=5), b"")

    def test_pm4_refusal(self):
        for gpu in ("gfx1030", "gfx1100", "gfx1151", "gfx1201", "gfx1250"):
            with self.subTest(gpu=gpu):
                flags = ["KFD_RING_SIZE=4096", "PROBE_REFUSAL"]
                if gpu == "gfx1201":
                    flags.append("PROBE_PGM")
                obj = assemble(self.folder, PM4, includes=[f"arch/{gpu}/runtime"], defines=flags)
                subprocess.run([self.link_probe(obj)], check=True, timeout=5)

    def test_pm4_multi_cache(self):
        runtime = Path("arch/gfx1201/runtime")
        core = assemble(self.folder, runtime / "kfd.asm", includes=[runtime])
        obj = assemble(self.folder, Path("tests/verification/pm4_mgpu.asm"), includes=[runtime])
        exe = self.link_probe(obj, core)
        null = struct.pack("<QIIIIQ", 3, 256, 256, 0, 0, 0)
        self.assertEqual(subprocess.check_output([exe], input=null, timeout=5), b"")
        for word in (132, 0x01FFC084):
            over_limit = struct.pack("<Q4IQ", 2, 0, 0, 0, 65537, word)
            self.assertEqual(subprocess.check_output([exe], input=over_limit, timeout=5), b"")
            raw = subprocess.check_output([exe], input=struct.pack("<4Q", 2, 0, 0, word), timeout=5)
            words = struct.unpack(f"<{len(raw) // 4}I", raw)
            [r2] = [words[i + 3] for i in range(len(words) - 3) if words[i : i + 2] == (0xC0027602, 0x212)]
            self.assertEqual(r2, kbundle.fold_lds(kbundle.TARGETS["gfx1201"], kbundle.PM4, word, 1025))

    def test_pm4_multi(self):
        runtime = Path("arch/gfx1201/runtime")
        core = assemble(self.folder, runtime / "kfd.asm", includes=[runtime])
        obj = assemble(self.folder, Path("tests/verification/pm4_mgpu.asm"), includes=[runtime])
        exe = self.link_probe(obj, core)
        cases = []
        # Only device zero exists. Even a device number whose scaled
        # offset would alias it must fail without retiring that queue.
        for gpu in (1, 2, 1 << 24, 2**32 - 1):
            request = struct.pack("<Q6I", 0, 256, 256, 0, 0, 0x84, gpu)
            self.assertEqual(subprocess.check_output([exe], input=request, timeout=5), b"")
        for grid, block in [
            (0, 256),
            (257, 256),
            (256, 0),
            (64, 16),
            (96, 48),
            (2048, 2048),
            (1056, 1056),
            (32, 32),
            (18432, 1024),
        ]:
            for fixed, dynamic in [
                (0, 0),
                (512, 513),
                (1025, 0),
                (65536, 1),
                (65537, 0),
                (0, 65537),
                (262144, 0),
                (0, 2**32 - 1),
            ]:
                # All nine LDS bits set, plus the adjacent bits to preserve.
                word = 0x01FFC084
                raw = subprocess.check_output(
                    [exe], input=struct.pack("<Q4IQ", 0, grid, block, fixed, dynamic, word), timeout=5
                )
                words = struct.unpack(f"<{len(raw) // 4}I", raw)
                lds = max(fixed, dynamic)
                if not block or block % 32 or block > 1024 or not grid or grid % block:
                    self.assertFalse(raw)
                    cases.append((fields("pm4-grid", "gfx1201", grid, block), "refused"))
                    continue
                query = fields("direct-lds", "gfx1201", word, fixed, dynamic)
                if lds > 65536:
                    self.assertFalse(raw)
                    cases.append((query, "refused"))
                    continue
                self.assertEqual(words[-8:-4], (0xC0017602, 0x207, block, 0xC0031502))
                self.assertEqual(words[-3:], (1, 1, 0x8005))
                [r2] = [words[i + 3] for i in range(len(words) - 3) if words[i : i + 2] == (0xC0027602, 0x212)]
                cases.extend([(fields("pm4-grid", "gfx1201", grid, block), str(words[-4])), (query, str(r2))])
        cap = 131072
        for w in [2 * cap - 64, 2 * cap - 63, 2 * cap - 1, 2 * cap, 2**64 - 128, 2**64 - 127]:
            for used in [0, 1, cap - 129, cap - 128, cap - 127, cap - 1]:
                floor = w - used
                raw = subprocess.check_output([exe], input=struct.pack("<4Q", 1, w, floor, 0), timeout=5)
                start, limit = struct.unpack("<QQ", raw)
                self.assertEqual(limit, min(2**64 - 1, floor + cap - 128) if used <= cap - 128 else 0)
                # Charge exactly 127 words, including any wrap padding.
                tail = cap - w % cap
                keep = 63 - (tail if tail < 64 else 0)
                cases.append(
                    (fields("pm4-start", cap, floor, w, 64, keep), "refused" if start == 2**64 - 1 else str(start))
                )
        compare(PLASM, cases)

    def test_pm4_multi_wait(self):
        runtime = Path("arch/gfx1201/runtime")
        core = assemble(self.folder, runtime / "kfd.asm", includes=[runtime])
        obj = assemble(self.folder, Path("tests/verification/pm4_mgpu.asm"), includes=[runtime])
        exe = self.link_probe(obj, core)
        cap = 131072
        cases = []
        for tail in (1, 63, 64):
            write = 2 * cap - tail
            read = write - (cap - 127)
            for progress in (0, 1):
                with self.subTest(tail=tail, progress=progress):
                    data = struct.pack("<4Q", 4 + progress, write, read, 0)
                    raw = subprocess.check_output([exe], input=data, timeout=5)
                    message = b"" if progress else b"kfd_mgpu gpu=0 node=0 failed: ring timeout\n"
                    self.assertEqual(raw[:-16], message)
                    start, limit = struct.unpack("<QQ", raw[-16:])
                    self.assertEqual(limit, write if progress else 0)
                    keep = 63 - (tail if tail < 64 else 0)
                    query = fields("pm4-start", cap, read + progress, write, 64, keep)
                    cases.append((query, "refused" if start == 2**64 - 1 else str(start)))
        compare(PLASM, cases)

    def test_pm4_packets(self):
        cases = []
        for target in kbundle.TARGETS.values():
            if kbundle.PM4 not in target.queue_kinds():
                continue
            runtime = [f"arch/{target.name}/runtime"]
            for grid, block in [
                (0, 256),
                (1, 256),
                (128, 256),
                (255, 256),
                (257, 256),
                (512, 0),
                (64, 16),
                (2048, 2048),
                (1056, 1056),
                (4294967295, 32),
            ]:
                obj = assemble(
                    self.folder,
                    PM4,
                    includes=runtime,
                    defines=[f"PROBE_GRID={grid}", f"PROBE_BLOCK={block}", "PROBE_LDS=0"],
                )
                raw = subprocess.check_output([self.link_probe(obj)], timeout=5)
                self.assertEqual(raw, b"")
                cases.append((fields("pm4-grid", target.name, grid, block), "refused"))
            for lds in [
                0,
                1,
                512,
                513,
                1023,
                1024,
                1025,
                2047,
                2048,
                2049,
                65024,
                65536,
                262144,
                target.lds_max,
                target.lds_max + 1,
                2**32 - 1,
            ]:
                for fixed in (False, True):
                    # Seed the entire LDS field on static requests. Its old
                    # bits must be replaced, leaving unrelated bits alone.
                    rsrc2 = 0x84 | ((0x1FF << 15) if fixed else 0)
                    grid = 18432
                    obj = assemble(
                        self.folder,
                        PM4,
                        includes=runtime,
                        defines=[
                            f"PROBE_GRID={grid}",
                            f"PROBE_LDS={0 if fixed else lds}",
                            f"PROBE_FIXED={lds if fixed else 0}",
                            f"PROBE_RSRC2={rsrc2}",
                        ],
                    )
                    raw = subprocess.check_output([self.link_probe(obj)], timeout=5)
                    query = fields("direct-lds", target.name, rsrc2, lds if fixed else 0, 0 if fixed else lds)
                    if lds > target.lds_max or (target.name == "gfx1250" and lds):
                        self.assertEqual(raw, b"")
                        cases.append((query, "refused"))
                        continue
                    words = struct.unpack(f"<{len(raw) // 4}I", raw)
                    self.assertEqual(words[-8:-4], (0xC0017602, 0x207, 256, 0xC0031502))
                    self.assertEqual(words[-3:], (1, 1, 0x8005))
                    cases.append((fields("pm4-grid", target.name, grid, 256), str(words[-4])))
                    [r2] = [words[i + 3] for i in range(len(words) - 3) if words[i : i + 2] == (0xC0027602, 0x212)]
                    self.assertEqual(r2, kbundle.fold_lds(target, kbundle.PM4, rsrc2, lds))
                    cases.append((query, str(r2)))
            reclaim = 0 if target.name == "gfx1250" else 1025
            obj = assemble(
                self.folder,
                PM4,
                includes=runtime,
                defines=["KFD_RING_SIZE=4096", "PROBE_RECLAIM", f"PROBE_RECLAIM_LDS={reclaim}"],
            )
            raw = self.reclaim_probe(obj, target.name)
            words = struct.unpack(f"<{len(raw) // 4}I", raw)
            self.assertEqual(words[-8:], (0xC0017602, 0x207, 256, 0xC0031502, 2, 1, 1, 0x8005))
            self.assertIn(0x1234, words)
            self.assertIn(kbundle.fold_lds(target, kbundle.PM4, 132, reclaim), words)
        self.assertTrue(cases)
        compare(PLASM, cases)

    def copy_writer(self):
        lib = self.library(PM4, "arch/gfx1201/runtime")
        lib.probe_packet.argtypes = [PTR, PTR, U32, U32, U32]

        def groups(kernel, grid, wg):
            ring = (U32 * 64)()
            written = lib.probe_packet(kernel, ring, grid, wg, 0)
            if not written:
                return None
            self.assertTrue(8 <= written <= 64)
            self.assertEqual(ring[written - 8 : written - 4], [0xC0017602, 0x207, wg, 0xC0031502])
            return ring[written - 4]

        return groups

    def test_copy_f32(self):
        source = Path("arch/gfx1201/engines/qwen4/kernels/k_copy_f32.asm")
        blob = assemble(self.folder, source, includes=["toolchain/isa"], flat=True).read_bytes()
        desc = kbundle.parse_descriptor(blob)
        self.assertEqual((desc["entry"], desc["kernarg"]), (256, 24))
        _, listing, bad, waived = kbundle.amdgpu.decode_checked(
            blob[256:], str(LLVM / "llvm-objdump"), "gfx1201", strict=True, complete=True
        )
        self.assertFalse(bad or waived)
        # Re-review the access proof if any instruction affecting its footprint changes.
        instructions = [text for _, text in kbundle.amdgpu.parse_listing(listing)]
        self.assertEqual(
            instructions,
            [
                "s_mov_b32 s2, ttmp9",
                "s_load_b128 s[4:7], s[0:1], 0x0",
                "s_load_b32 s8, s[0:1], 0x10",
                "s_wait_kmcnt 0x0",
                "s_lshr_b32 s8, s8, 2",
                "s_lshl_b32 s10, s2, 8",
                "v_add_nc_u32_e32 v1, s10, v0",
                "v_cmp_gt_u32_e32 vcc_lo, s8, v1",
                "s_and_saveexec_b32 s12, vcc_lo",
                "s_cbranch_execz 17",
                "v_lshlrev_b32_e32 v2, 4, v1",
                "global_load_b128 v[4:7], v2, s[6:7]",
                "s_wait_loadcnt 0x0",
                "global_store_b32 v2, v4, s[4:5]",
                "global_store_b32 v2, v5, s[4:5] offset:4",
                "global_store_b32 v2, v6, s[4:5] offset:8",
                "global_store_b32 v2, v7, s[4:5] offset:12",
                "s_endpgm",
            ],
        )
        emit_groups = self.copy_writer()
        kernel = ct.create_string_buffer(blob)
        cases = []
        # A partial group must produce no direct dispatch.
        for n, needed in [
            (4, 1),
            (1020, 1),
            (1024, 1),
            (1028, 2),
            (2052, 3),
            (73728, 72),
        ]:
            threads = n // 4
            groups = emit_groups(kernel, threads, 256)
            self.assertEqual(groups, None if n % 1024 else needed)
            args = fields(n, n, 0, n * 4, 2**32, n * 4, 1, 1, 1)
            cases.append((f"copy {args}", fields(threads, needed, 4 * n)))
            cases.append(
                (f"direct-copy gfx1201 {args}", "refused" if groups is None else fields(threads, groups, 4 * n))
            )
        compare(PLASM, cases)

    def copy_sites(self, main, bm):
        # Take the count write and launch from every call site. The checkpoint
        # additionally supplies both address writes for the first token.
        prefix, globals_prefix = ("Q4_", "q4") if bm else ("", "g")
        macro = prefix + "ENQ"
        slot = "Q4_KID_COPY_F32" if bm else "KSLOT_COPY_F32"
        sites = []
        for call in re.finditer(rf"^ +{macro} +{slot},.*$", main, re.MULTILINE):
            if "9 * 8192" in call[0]:
                key = f"mov rdx,[{globals_prefix}_b4_bases + _t*8]"
                first = main.rindex(key, 0, call.start())
                self.assertLess(call.start() - first, 512)
                sites.append(main[first : call.end()])
            else:
                first = main.rindex("mov dword [r9+0x10],", 0, call.start())
                self.assertLess(call.start() - first, 192)
                sites.append(main[first:].splitlines()[0] + "\n" + call[0])
        if bm:
            self.assertEqual(main.count(slot), len(sites) + 2)  # definition and load
            self.assertRegex(main, r"Q4_LOAD_K Q4_KID_COPY_F32, +Q4_KSLOT_COPY_F32, +q4_bk_copy_f32\b")
            return sites

        # Linux also launches directly from the batched save path. Each
        # cb_copy_gpu_f32 caller supplies its own word count.
        self.assertEqual(main.count(slot), len(sites) + 3)  # two manual launches and load
        first, helper = [m.start() for m in re.finditer(r"add rdi,KSLOT_COPY_F32\b", main)]
        tail = "call kfd_enqueue"
        start = main.rindex("mov dword [r9+0x10],", 0, first)
        sites.append(main[start : main.index(tail, first) + len(tail)])
        start = main.rindex("mov [r9+0x00],rdi", 0, helper)
        body = main[start : main.index(tail, helper) + len(tail)]
        calls = list(re.finditer(r"^ +(mov edx,.*)\n +call cb_copy_gpu_f32$", main, re.MULTILINE))
        self.assertEqual(main.count("call cb_copy_gpu_f32"), len(calls))
        # For the prefix save, reload and last hidden row, execute the
        # address calculations immediately before the count. On a cache
        # hit the scheduler loaded the active slot into RDI before testing pf_pos.
        for call, lines in zip(calls, (0, 3, 2, 4, 0, 0), strict=True):
            setup = "mov edi,4096\nmov rsi,0x100000000"
            if lines:
                before = main[: call.start()]
                setup = "\n".join(before.splitlines()[-lines:])
                if lines == 2:
                    [active] = re.findall(r"^ +mov rdi,.*$", before[before.rindex(".pf_first:") :], re.MULTILINE)
                    setup = active + "\n" + setup
            sites.append(f"{setup}\n{call[1]}\n{body}")
        return sites

    def test_checkpoint_callers(self):
        linux = ROOT / "arch/gfx1201/engines/qwen4"
        firmware = ROOT / "baremetal/drivers/amd_gfx12/amd_qwen4.inc"
        home, active, stride = 0x100000000, 0x204000000, 0x04000000
        emit_groups = self.copy_writer()
        kernel = ct.create_string_buffer(
            assemble(self.folder, linux / "kernels/k_copy_f32.asm", includes=["toolchain/isa"], flat=True).read_bytes()
        )
        for bm, draft in [(True, 3), (False, 3), (False, 4), (False, 5)]:
            main = (firmware if bm else linux / "main.asm").read_text()
            prefix, globals_prefix = ("Q4_", "q4") if bm else ("", "g")
            macro = prefix + "ENQ"
            callee = "q4_dispatch_b" if bm else "kfd_enqueue"
            if bm:
                defines = re.findall(
                    r"^%define (?:Q4_(?:ST_PLE_CONV|KSLOT_COPY_F32|KID_COPY_F32|HC_DIM|N_EMBD)|B_VERIFY|ST_SLOT_STRIDE) +.*$",
                    main,
                    re.MULTILINE,
                )
            else:
                defines = [(linux / "qwen4_consts.inc").read_text()]
            [enqueue] = re.findall(rf"^%macro {macro} .*?^%endmacro", main, re.MULTILINE | re.DOTALL)
            sites = self.copy_sites(main, bm)
            snippets = "\n".join(
                f"global capture{i}\ncapture{i}:\nmov r9,rdi\nmov r10,rsi\npush rbp\nlea rbp,[slot]\n{site}\npop rbp\nret"
                for i, site in enumerate(sites)
            )
            src = self.folder / f"{callee}_{draft}.asm"
            src.write_text(f"""
bits 64
default rel
%define MTP_K {draft}
%assign _t 0
{chr(10).join(defines)}
{enqueue}
section .data
{globals_prefix}_b4_bases: dq 0x100001000
{globals_prefix}_ple_cur: dq 0x200002000
g_code_vram: dq 0
g_state: dq 0x200000000
slot: times 0x30 db 0
    dq {home}, {active}
    times 128 db 0
section .text
{snippets}
{callee}:
    mov [r10],edi
    mov [r10+4],edx
    mov [r10+8],ecx
    mov [r10+12],{"r8d" if bm else "r9d"}
    mov [r10+16],dword {prefix}KSLOT_COPY_F32
    mov [r10+20],{"dword 0" if bm else "r8d"}
    mov rax,{"r9" if bm else "rsi"}
    ret
""")
            lib = self.library(src)
            if bm:
                counts = [8192, 8192, 73728, 32768]
                barriers = [1, 1, 1, 1]
            else:
                counts = [2048, 8192, 8192, 73728, 2048, 2048, (draft + 1) * 8192, 8192] + [2**24] * 3 + [8192] * 3
                barriers = [1, 1, 1, 1, 1, 0, 1, 0] + [1] * 6
            self.assertEqual(len(sites), len(counts))
            prefix_copies = {
                9: (home + stride, active),
                10: (active, home + stride),
                11: (home + 2 * stride - 32768, 0x200000000 + 0x22450000),
            }
            cases = []
            for i, (words, barrier) in enumerate(zip(counts, barriers, strict=True)):
                capture = getattr(lib, f"capture{i}")
                capture.argtypes, capture.restype = [PTR, PTR], PTR
                block, launch = (ct.c_ubyte * 24)(), (U32 * 6)()
                self.assertEqual(capture(block, launch), ct.addressof(block))
                slot, grid, wg, bar, offset, lds = launch
                self.assertEqual((slot, wg, bar, offset, lds), (27 if bm else 0x1B000, 256, barrier, 0x1B000, 0))
                threads, groups = (grid * wg, grid) if bm else (grid, emit_groups(kernel, grid, wg))
                dst, src_va = prefix_copies.get(i, (4096, 2**32))
                if words == 73728:
                    dst, src_va = 0x100001000 + 0x03F00000, 0x200002000
                arg_words = struct.unpack_from("<I", block, 16)[0]
                args = fields(words, arg_words, dst, 4 * words, src_va, 4 * words, 1, 1, 1)
                if words == 73728 or (not bm and i >= 8):
                    cases.append((f"copy-args {args}", str(int.from_bytes(block, "little"))))
                cases.append((f"direct-copy gfx1201 {args}", fields(threads, groups, 4 * words)))
            compare(PLASM, cases)

    def test_unused_operands(self):
        # Model a decoder that accepts both forms without a warning.
        from unittest.mock import patch

        amd = kbundle.amdgpu
        for filler in (0, 1 << 18, 0x02000000):
            word = 0x1010A | filler
            code = struct.pack("<II", 0xD7600020, word)
            listing = f"v_readlane_b32 s32, v10, 0 // 000000000000: D7600020 {word:08X}\n"
            with self.subTest(filler=filler), patch.object(amd, "disassemble", return_value=listing):
                _, _, bad, waived = amd.decode_checked(code, "unused", "gfx1250", strict=True)
                self.assertEqual(waived, [])
                self.assertEqual(len(bad), int(bool(filler)))
                if filler:
                    self.assertIn("nonzero unused operand", bad[0][1])
