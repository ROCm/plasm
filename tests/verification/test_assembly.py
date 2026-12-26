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

from replay import LLVM, PLASM, ROOT, assemble, compare, fields, link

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
        lib.kv_pool_retain.argtypes = [PTR, U32]
        lib.kv_pool_retain.restype = U32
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
                        status = "retained" if lib.kv_pool_retain(pool, i) else "refused"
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
        self.assertEqual(lib.kv_pool_retain(pool, 0), 1)
        self.assertEqual(refs.value, 65535)
        cases.append(("pages 1 65534 | retain 0", fields("retained", lib.kv_pool_free_count(pool), refs.value)))
        self.assertEqual(lib.kv_pool_retain(pool, 0), 0)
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
                expected = {1: (2, 1), 2: (2, 1024), 3: (2, 1), 4: (2, 65536), 5: (4, 2049)}
                self.assertEqual((reads, polls), expected[mode] if valid else (1, 0))
                elapsed = (t - s) * 10**9 + nt - ns
                allow = valid and second == 0 and t < 2**63 and nt < 10**9 and 0 <= elapsed < 15 * 10**9
                self.assertEqual((ok, retired), (int(allow), int(not allow)))
                query = fields("wait-open", int(first == 0), int(second == 0), s, ns, t, nt)
                cases.append((query, "ok" if ok else "refused"))

            # Free slot, progress during reservation, completion during sync.
            sample(0, 0, 0, 0, 0, first=-1)
            sample(5, 75, 500, 90, 499)
            for mode in (1, 3):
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
        self.assertEqual(len(cases), 165)
        compare(PLASM, cases)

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
                raw = subprocess.check_output([self.link_probe(obj)], timeout=5)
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

        # Linux also launches directly from the batched save path, and
        # cb_copy_gpu_f32 takes its word count from three separate callers.
        self.assertEqual(main.count(slot), len(sites) + 3)  # two manual launches and load
        first, helper = [m.start() for m in re.finditer(r"add rdi,KSLOT_COPY_F32\b", main)]
        tail = "call kfd_enqueue"
        start = main.rindex("mov dword [r9+0x10],", 0, first)
        sites.append(main[start : main.index(tail, first) + len(tail)])
        start = main.rindex("mov [r9+0x00],rdi", 0, helper)
        body = main[start : main.index(tail, helper) + len(tail)]
        self.assertEqual(main.count("call cb_copy_gpu_f32"), 3)
        for count in re.findall(r"^ +(mov edx,.*)\n +call cb_copy_gpu_f32$", main, re.MULTILINE):
            sites.append(f"mov edi,4096\nmov rsi,0x100000000\n{count}\n{body}")
        return sites

    def test_checkpoint_callers(self):
        linux = ROOT / "arch/gfx1201/engines/qwen4"
        firmware = ROOT / "baremetal/drivers/amd_gfx12/amd_qwen4.inc"
        emit_groups = self.copy_writer()
        kernel = ct.create_string_buffer(
            assemble(self.folder, linux / "kernels/k_copy_f32.asm", includes=["toolchain/isa"], flat=True).read_bytes()
        )
        for bm, draft in [(True, 3), (False, 3), (False, 4), (False, 5)]:
            main = (firmware if bm else linux / "main.asm").read_text()
            constants = main if bm else (linux / "qwen4_consts.inc").read_text()
            prefix, globals_prefix = ("Q4_", "q4") if bm else ("", "g")
            macro = prefix + "ENQ"
            callee = "q4_dispatch_b" if bm else "kfd_enqueue"
            defines = re.findall(
                rf"^%define (?:{prefix}(?:ST_PLE_CONV|KSLOT_COPY_F32|KID_COPY_F32)|Q4_HC_DIM|Q4_N_EMBD|B_VERIFY|ST_SLOT_STRIDE) +.*$",
                constants,
                re.MULTILINE,
            )
            [enqueue] = re.findall(rf"^%macro {macro} .*?^%endmacro", main, re.MULTILINE | re.DOTALL)
            sites = self.copy_sites(main, bm)
            snippets = "\n".join(
                f"global capture{i}\ncapture{i}:\nmov r9,rdi\nmov r10,rsi\nsub rsp,8\n{site}\nadd rsp,8\nret"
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
                counts = [2048, 8192, 8192, 73728, 2048, 2048, (draft + 1) * 8192, 8192, 2**24, 8192, 8192]
                barriers = [1, 1, 1, 1, 1, 0, 1, 0, 1, 1, 1]
            self.assertEqual(len(sites), len(counts))
            cases = []
            for i, (words, barrier) in enumerate(zip(counts, barriers, strict=True)):
                capture = getattr(lib, f"capture{i}")
                capture.argtypes, capture.restype = [PTR, PTR], PTR
                block, launch = (ct.c_ubyte * 24)(), (U32 * 6)()
                self.assertEqual(capture(block, launch), ct.addressof(block))
                slot, grid, wg, bar, offset, lds = launch
                self.assertEqual((slot, wg, bar, offset, lds), (27 if bm else 0x1B000, 256, barrier, 0x1B000, 0))
                threads, groups = (grid * wg, grid) if bm else (grid, emit_groups(kernel, grid, wg))
                dst, src_va = 4096, 2**32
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
