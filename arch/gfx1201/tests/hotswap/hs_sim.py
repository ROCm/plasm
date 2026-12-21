#!/usr/bin/env python3
"""hs_sim.py - run the gfx1201 hot-swap host code without a GPU, against a device model.

The shared object under test is the real pure-NASM host (kfd.asm, kfd_hotswap.asm,
hotswap_core.asm, kfd_hotswap_test.asm) assembled with -DKFD_SIM, which only replaces every
`syscall` by a call into this script. The script plays /dev/kfd, the DRM render node, sysfs and
the GPU: buffer objects are real shared memory mapped at the addresses the driver asks for, and
the PM4 the driver queues is executed by hotswap/tests/gfx12_model.py (stale instruction cache
until GLI_INV, HDP shadow for BAR-mapped VRAM, RSRC1/2 allocation checks, page permissions).

Scenarios (each in its own process; all must end as stated):
  e2e/*            the whole end-to-end test of hs_e2e.inc on a large-BAR and a small-BAR node, with
                   the queue executed at every doorbell and only when the host waits, on an old kernel
                   (no GEM_VA syncobj, no HDP page), where read-only code mappings are refused, and
                   with the `rw` option of the test
  rewrite          runtime regression: a kernel rewritten in place at the same address with other
                   RSRC1/2/3 runs with its own resources after kfd_sync (the stale SH-register cache)
  control/*        negative controls: with the instruction-cache invalidate or the HDP flush made
                   ineffective in the model, the end-to-end test must FAIL

Usage: hs_sim.py --lib build/sim/libkfd_hotswap_sim.so [--objdump llvm-objdump] [--scenario NAME] [--loops N]
"""

import argparse
import ctypes
import mmap
import os
import struct
import subprocess
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
sys.path.insert(0, str(ROOT / "hotswap" / "tests"))
sys.path.insert(0, str(ROOT / "toolchain" / "verify"))
import amdgpu
import gfx12_model as gm

U64 = 0xFFFFFFFFFFFFFFFF
PAGE = 4096
SYS_READ, SYS_WRITE, SYS_CLOSE, SYS_MMAP, SYS_IOCTL, SYS_EXIT, SYS_CLOCK_GETTIME, SYS_OPENAT = (
    0,
    1,
    3,
    9,
    16,
    60,
    228,
    257,
)
EV_DOORBELL, EV_HDP = 0x51D00001, 0x51D00002
ENOENT, EINVAL, ENOMEM, EFAULT = 2, 22, 12, 14

IOC_ACQUIRE_VM, IOC_ALLOC, IOC_MAP, IOC_CREATE_QUEUE, IOC_DESTROY_QUEUE = (
    0x40084B15, 0xC0284B16, 0xC0184B18, 0xC0604B02, 0xC0084B03)  # fmt: skip
DRM_SYNCOBJ_CREATE, DRM_SYNCOBJ_DESTROY, DRM_SYNCOBJ_WAIT = 0xC00864BF, 0xC00864C0, 0xC02864C3
DRM_GEM_CREATE, DRM_GEM_VA, DRM_GEM_CLOSE = 0xC0206440, 0x40406448, 0x40086409

MEM_VRAM, MEM_GTT, MEM_MMIO_REMAP = 0x1, 0x2, 0x10
MEM_PUBLIC, MEM_EXECUTABLE, MEM_WRITABLE = 0x20000000, 0x40000000, 0x80000000
MAP_SHARED, MAP_FIXED, MAP_FIXED_NOREPLACE = 0x01, 0x10, 0x100000
FD_KFD, FD_DRM, FD_FILE0 = 40, 41, 50
BACKING_BYTES = 512 << 20
NODE, GPU_ID, RENDER_MINOR = 1, 45678, 128


class KfdSim:
    def __init__(self, lib_path, objdump, *, large_bar=True, syncobj=True, hdp_page=True, ro_code=True, eager=True,
                 honour_gli_inv=True, honour_hdp=True, quiet=False, no_code_in=0, dead_after=None):  # fmt: skip
        self.large_bar, self.syncobj, self.hdp_page, self.ro_code = large_bar, syncobj, hdp_page, ro_code
        self.eager, self.honour_hdp, self.quiet = eager, honour_hdp, quiet
        self.no_code_in = no_code_in  # MEM_GTT or MEM_VRAM: executable buffers of that kind cannot be allocated
        self.dead_after = dead_after  # the queue stops answering after this many dispatches
        self.dead_polls, self.clock_skew = 0, 0
        self.libc = ctypes.CDLL(None, use_errno=True)
        self.libc.mmap.restype = ctypes.c_void_p
        self.libc.mmap.argtypes = (
            ctypes.c_void_p,
            ctypes.c_size_t,
            ctypes.c_int,
            ctypes.c_int,
            ctypes.c_int,
            ctypes.c_long,
        )
        self.memfd = os.memfd_create("kfd-sim")
        os.ftruncate(self.memfd, BACKING_BYTES)
        self.backing = mmap.mmap(self.memfd, BACKING_BYTES)
        self.next_off = 0
        self.mem = gm.Memory()
        self.model = gm.Gfx12Model(self.mem, objdump, amdgpu.wrap_amdgpu_elf, honour_gli_inv=honour_gli_inv)
        self.bos, self.files, self.next_handle, self.next_fd = {}, {}, 1, FD_FILE0
        self.queue = None
        self.pending = []  # ring snapshots queued by a doorbell, not executed yet (lazy mode)
        self.executed = 0  # ring dwords executed so far
        self.hdp_addr = 0
        self.vm = {"syncobj": 0, "gem": 0, "signalled": False, "mapped": False, "fenced": False}
        self.output, self.errors, self.events = b"", [], []
        self.lib = ctypes.CDLL(str(lib_path))
        self.hook = ctypes.CFUNCTYPE(ctypes.c_long, *([ctypes.c_long] * 7))(self.syscall)
        ctypes.c_void_p.in_dll(self.lib, "kfd_sim_hook").value = ctypes.cast(self.hook, ctypes.c_void_p).value

    # --- the pretend kernel ---------------------------------------------------------------------------------
    def syscall(self, nr, a1, a2, a3, a4, a5, a6):
        try:
            return self.dispatch_syscall(nr & U64, a1 & U64, a2 & U64, a3 & U64, a4 & U64, a5 & U64, a6 & U64)
        except Exception as exc:  # noqa: BLE001 - a Python exception must not unwind through assembly frames
            self.errors.append(f"{type(exc).__name__}: {exc}")
            return -EFAULT

    def dispatch_syscall(self, nr, a1, a2, a3, a4, a5, a6):
        if nr == EV_DOORBELL:
            return self.on_doorbell()
        if nr == EV_HDP:
            if ctypes.c_uint32.from_address(self.hdp_addr).value != 1:
                raise gm.ModelError("HDP flush event without a write to HDP_MEM_FLUSH_CNTL")
            ctypes.c_uint32.from_address(self.hdp_addr).value = 0
            self.events.append("hdp")
            if self.honour_hdp:
                self.mem.hdp_flush()
            return 0
        if nr == SYS_WRITE:
            data = ctypes.string_at(a2, a3)
            self.output += data
            if not self.quiet:
                os.write(1, data)
            return a3
        if nr == SYS_OPENAT:
            return self.sys_open(ctypes.string_at(a2).decode())
        if nr == SYS_READ:
            f = self.files.get(a1)
            if f is None:
                return -EINVAL
            chunk = f["data"][f["pos"] : f["pos"] + a3]
            ctypes.memmove(a2, chunk, len(chunk))
            f["pos"] += len(chunk)
            return len(chunk)
        if nr == SYS_CLOSE:
            self.files.pop(a1, None)
            return 0
        if nr == SYS_CLOCK_GETTIME:
            self.run_pending()  # the host is about to wait: let the GPU catch up
            if self.is_dead():  # the host is waiting for a fence that will not come: let its timeout expire
                self.dead_polls += 1
                self.clock_skew += 16 * 10**9
            now = time.clock_gettime_ns(time.CLOCK_MONOTONIC) + self.clock_skew
            ctypes.memmove(a2, struct.pack("<qq", now // 10**9, now % 10**9), 16)
            return 0
        if nr == SYS_MMAP:
            return self.sys_mmap(a1, a2, a5, a6)
        if nr == SYS_IOCTL:
            return self.kfd_ioctl(a2, a3) if a1 == FD_KFD else self.drm_ioctl(a2, a3) if a1 == FD_DRM else -EINVAL
        if nr == SYS_EXIT:
            raise gm.ModelError(f"the host called exit({a1})")
        raise gm.ModelError(f"system call {nr} is not modelled")

    def sys_open(self, path):
        nodes = "/sys/class/kfd/kfd/topology/nodes/"
        table = {
            "/proc/self/environ": b"",
            f"{nodes}0/gpu_id": b"0\n",
            f"{nodes}{NODE}/gpu_id": f"{GPU_ID}\n".encode(),
            f"{nodes}{NODE}/properties": (
                f"cpu_cores_count 0\nsimd_count 128\nmem_banks_count 1\ngfx_target_version 120001\n"
                f"vendor_id 4098\ndevice_id 30032\ndrm_render_minor {RENDER_MINOR}\nnum_xcc 1\n").encode(),
            f"{nodes}{NODE}/mem_banks/0/properties": (
                f"heap_type {1 if self.large_bar else 2}\nsize_in_bytes 34208743424\nflags 0\nwidth 0\n").encode(),
        }  # fmt: skip
        if path == "/dev/kfd":
            return FD_KFD
        if path == f"/dev/dri/renderD{RENDER_MINOR}":
            return FD_DRM
        if path not in table:
            return -ENOENT
        self.next_fd += 1
        self.files[self.next_fd] = {"data": table[path], "pos": 0}
        return self.next_fd

    def sys_mmap(self, addr, length, fd, offset):
        prot = mmap.PROT_READ | mmap.PROT_WRITE
        if fd == FD_DRM:  # CPU mapping of a buffer object at its GPU address
            bo = self.bos.get(offset >> 12 & 0xFFFFFF)
            if bo is None or addr != bo["va"] or length != bo["size"]:
                return -EINVAL
            got = self.libc.mmap(
                addr, length, prot, MAP_SHARED | MAP_FIXED | MAP_FIXED_NOREPLACE, self.memfd, bo["off"]
            )
            if got != addr:
                raise gm.ModelError(f"cannot map a buffer at 0x{addr:x} in this process (errno {ctypes.get_errno()})")
            return addr
        if fd == FD_KFD:  # doorbell or HDP register page: plain memory the host can store to
            got = self.libc.mmap(None, length, prot, 0x22, -1, 0)  # MAP_PRIVATE | MAP_ANONYMOUS
            if offset >> 40 == 2:
                self.hdp_addr = got
            return got
        return -EINVAL

    def kfd_ioctl(self, cmd, arg):
        if cmd == IOC_ACQUIRE_VM:
            drm_fd, gpu = struct.unpack("<II", ctypes.string_at(arg, 8))
            if drm_fd != FD_DRM or gpu != GPU_ID:
                return -EINVAL
            if self.large_bar and self.syncobj and not self.vm["fenced"]:
                raise gm.ModelError("ACQUIRE_VM on a large-BAR GPU before the graphics VM was fenced")
            self.events.append("acquire_vm")
            return 0
        if cmd == IOC_ALLOC:
            va, size, _h, _o, gpu, flags = struct.unpack("<QQQQII", ctypes.string_at(arg, 40))
            if gpu != GPU_ID or size == 0 or size % PAGE or va % PAGE:
                return -EINVAL
            if flags & MEM_MMIO_REMAP:
                if not self.hdp_page or size != PAGE:
                    return -ENOMEM
                ctypes.memmove(arg + 16, struct.pack("<QQ", 0xFFFF, 2 << 40), 16)
                return 0
            if flags & MEM_VRAM and flags & MEM_PUBLIC and not self.large_bar:
                return -EINVAL  # small BAR: VRAM cannot be CPU-visible
            if flags & MEM_EXECUTABLE and not flags & MEM_WRITABLE and not self.ro_code:
                return -EINVAL  # this pretend kernel refuses read-only executable mappings
            if flags & MEM_EXECUTABLE and flags & self.no_code_in and self.queue is not None:
                return -ENOMEM  # planted: no memory of that kind for code (after kfd_init)
            handle = self.next_handle
            self.next_handle += 1
            self.bos[handle] = {"va": va, "size": size, "flags": flags, "off": self.next_off, "mapped": False}
            self.next_off += size
            if self.next_off > BACKING_BYTES:
                return -ENOMEM
            ctypes.memmove(arg + 16, struct.pack("<QQ", handle, (3 << 40) | (handle << 12)), 16)
            return 0
        if cmd == IOC_MAP:
            handle, _ids, _n, _ok = struct.unpack("<QQII", ctypes.string_at(arg, 24))
            bo = self.bos.get(handle)
            if bo is None or bo["mapped"]:
                return -EINVAL
            bo["mapped"] = True
            fl = bo["flags"]
            self.mem.add(gm.Region(
                bo["va"], bo["size"], self.backing, bo["off"], writable=bool(fl & MEM_WRITABLE),
                executable=bool(fl & MEM_EXECUTABLE), hdp=bool(fl & MEM_VRAM and fl & MEM_PUBLIC),
                name=f"bo{handle}@0x{bo['va']:x}"))  # fmt: skip
            ctypes.memmove(arg + 20, struct.pack("<I", 1), 4)
            return 0
        if cmd == IOC_CREATE_QUEUE:
            ring, wptr, rptr, _db, ring_size, gpu, qtype = struct.unpack("<QQQQIII", ctypes.string_at(arg, 44))
            if gpu != GPU_ID or qtype != 0 or ring_size & (ring_size - 1):
                return -EINVAL
            self.mem.lookup(ring, ring_size, "r")
            self.queue = {"ring": ring, "dwords": ring_size // 4, "wptr": wptr, "rptr": rptr}
            ctypes.memmove(arg + 24, struct.pack("<Q", (1 << 40) | 0x118), 8)
            ctypes.memmove(arg + 52, struct.pack("<I", 3), 4)
            return 0
        if cmd == IOC_DESTROY_QUEUE:
            self.queue = None
            return 0
        return -EINVAL

    def drm_ioctl(self, cmd, arg):
        vm = self.vm
        if cmd == DRM_SYNCOBJ_CREATE:
            vm["syncobj"] = 7
            ctypes.memmove(arg, struct.pack("<I", 7), 4)
            return 0
        if cmd == DRM_GEM_CREATE:
            size, align, domains = struct.unpack("<QQQ", ctypes.string_at(arg, 24))
            if (size, align, domains) != (PAGE, PAGE, 2):
                return -EINVAL
            vm["gem"] = 9
            ctypes.memmove(arg, struct.pack("<II", 9, 0), 8)
            return 0
        if cmd == DRM_GEM_VA:
            handle, _pad, op, flags, va, off, size, point, sync_out, n_in, in_ptr = struct.unpack(
                "<IIIIQQQQIIQ", ctypes.string_at(arg, 64))  # fmt: skip
            if handle != vm["gem"] or va != 0x10000 or size != PAGE or off or point or n_in or in_ptr:
                return -EINVAL
            if op == 1 and not vm["mapped"] and flags == 2:
                vm["mapped"] = True
            elif op == 2 and vm["mapped"]:
                vm["mapped"] = False
                vm["unmapped_once"] = True
            else:
                return -EINVAL
            if self.syncobj and sync_out == vm["syncobj"]:
                vm["signalled"] = True
            return 0
        if cmd == DRM_SYNCOBJ_WAIT:
            ptr, timeout, count, flags = struct.unpack("<QqII", ctypes.string_at(arg, 24))
            (handle,) = struct.unpack("<I", ctypes.string_at(ptr, 4))
            now = time.clock_gettime_ns(time.CLOCK_MONOTONIC)
            if handle != vm["syncobj"] or count != 1 or flags or not now < timeout < now + 60 * 10**9:
                return -EINVAL
            if not vm["signalled"]:
                return -EINVAL  # no fence in the syncobj: a kernel without the GEM_VA timeline output
            vm["signalled"] = False
            if vm.get("unmapped_once"):
                vm["fenced"] = True
            return 0
        if cmd == DRM_GEM_CLOSE:
            vm["gem"] = 0
            return 0
        if cmd == DRM_SYNCOBJ_DESTROY:
            vm["syncobj"] = 0
            return 0
        return -EINVAL

    # --- the pretend GPU ------------------------------------------------------------------------------------------
    def ring_dwords(self, start, end):
        q = self.queue
        out = []
        for pos in range(start, end):
            out.append(self.mem.read(q["ring"] + 4 * (pos % q["dwords"]), 4))
        return list(struct.unpack(f"<{len(out)}I", b"".join(out)))

    def is_dead(self):
        return self.dead_after is not None and len(self.model.dispatches) >= self.dead_after

    def on_doorbell(self):
        if self.queue is None:
            raise gm.ModelError("doorbell without a queue")
        if self.is_dead():
            return 0
        (wptr,) = struct.unpack("<Q", self.mem.read(self.queue["wptr"], 8))
        queued = self.pending[-1][1] if self.pending else self.executed
        if wptr > queued:
            self.pending.append((queued, wptr, self.ring_dwords(queued, wptr)))
        self.events.append("doorbell")
        if self.eager:
            self.run_pending()
        return 0

    def run_pending(self):
        while self.pending and not self.is_dead():
            start, end, snapshot = self.pending.pop(0)
            if self.ring_dwords(start, end) != snapshot:
                self.errors.append(f"queued PM4 dwords {start}..{end} changed after the doorbell")
            try:
                self.model.run_pm4(snapshot)
            except gm.ModelError as exc:
                # keep going so that the host is not left waiting for its fence: skip to the fence packets
                self.errors.append(f"ModelError: {exc}")
                tail = [i for i, d in enumerate(snapshot) if d == 0xC0064900]
                if tail:
                    self.model.run_pm4(snapshot[tail[-1] :])
            self.executed = end
            if self.queue is not None:
                self.mem.write(self.queue["rptr"], struct.pack("<Q", end))


# ----------------------------------------------------------------------------------------------------------------------
def expected(gen, i, base):
    m = 0xFFFFFFFF
    if gen == 0:
        return (i * 3 + base) & m

    def t(j):
        return ((j ^ 0xA5A5A5) * 7 + base) & m

    if gen == 1:
        return (t(i) + 2 * t(i ^ 63)) & m
    return (i * 0x9E3779B1 + ((i >> 2) ^ 127 ^ 0x5A5A5A5A) + base) & m


def scenario_e2e(args, name, *, expect_fail=False, placements=2, force_rw=False, **sim_kw):
    sim = KfdSim(args.lib, args.objdump, quiet=not args.verbose, **sim_kw)
    sim.lib.hs_test_main.argtypes, sim.lib.hs_test_main.restype = (ctypes.c_uint32, ctypes.c_uint32), ctypes.c_int
    rc = sim.lib.hs_test_main(args.loops, int(force_rw))
    out = sim.output.decode()
    d = sim.model.dispatches
    stale = [x for x in d if x["stale"]]
    missing = [x for x in d if not set(gm.PER_KERNEL_REGS) <= x["programmed"]]
    summary = (f"rc={rc} dispatches={len(d)} icache invalidates={sim.model.stats['icache_invalidate']} "
               f"hdp flushes={sim.events.count('hdp')} model errors={len(sim.errors)}")  # fmt: skip
    if expect_fail:
        ok = rc == 1 and "FAIL" in out and (sim.errors or stale)
        why = "" if ok else " (the planted fault was NOT detected)"
    else:
        ok = (rc == 0 and not sim.errors and not stale and not missing and out.count("SUMMARY") == placements
              and "FAIL" not in out and f"placements run: {placements} ***" in out)  # fmt: skip
        ok = ok and (not sim.large_bar or not sim.syncobj or sim.vm["fenced"])
        why = "" if ok else f" errors={sim.errors[:3]} stale={len(stale)} unprogrammed={len(missing)}"
        if ok:
            # every generation ran with its own resources, and code regions honour the mapping that was granted
            rsrc = {(x["rsrc1"], x["rsrc2"], x["rsrc3"], x["threads"]) for x in d}
            want = {(0xE00F0000, 0x84, 0x10, 256), (0xE00F0005, 0x8084, 0x20, 64), (0xE00F0002, 0x40084, 0x30, 128)}
            ok = rsrc == want
            why = "" if ok else f" resources seen {sorted(rsrc)}"
            ro = "(GPU access: read + execute)" in out
            ok = ok and ro == (sim.ro_code and not force_rw)
    print(f"  {'ok  ' if ok else 'FAIL'} {name}: {summary}{why}")
    if not ok and not args.verbose:
        print(out[-2500:])
    return ok


def scenario_refused(args, name, *, want, absent, max_dead_polls=0, **sim_kw):
    """Failures of the machine: the test reports them, does not hide them and does not hang on them."""
    sim = KfdSim(args.lib, args.objdump, quiet=not args.verbose, **sim_kw)
    sim.lib.hs_test_main.argtypes, sim.lib.hs_test_main.restype = (ctypes.c_uint32, ctypes.c_uint32), ctypes.c_int
    rc = sim.lib.hs_test_main(args.loops, 0)
    out = sim.output.decode()
    ok = rc == 1 and all(w in out for w in want) and not any(a in out for a in absent) and not sim.errors
    ok = ok and "HOTSWAP-GFX1201 FAIL: failed checks" in out and sim.dead_polls <= max_dead_polls
    print(f"  {'ok  ' if ok else 'FAIL'} {name}: rc={rc} dispatches={len(sim.model.dispatches)} "
          f"timeout polls={sim.dead_polls} model errors={len(sim.errors)}")  # fmt: skip
    if not ok and not args.verbose:
        print(out[-2500:], sim.errors[:3])
    return ok


def scenario_rewrite(args, name):
    """A kernel rewritten in place at one address, with other resources, after a drained batch."""
    sim = KfdSim(args.lib, args.objdump, quiet=not args.verbose)
    lib = sim.lib
    u64 = ctypes.c_uint64
    lib.kfd_init.restype = ctypes.c_int64
    lib.kfd_alloc.argtypes, lib.kfd_alloc.restype = (u64, u64), u64
    lib.kfd_enqueue.argtypes = (u64, u64, ctypes.c_uint32, ctypes.c_uint32, ctypes.c_uint32, ctypes.c_uint32)
    lib.kfd_sync.restype = lib.kfd_cache_flush.restype = ctypes.c_int64
    assert lib.kfd_init() == 0, "kfd_init"
    arena = lib.kfd_alloc(0x40000, 0xE6000002)  # KFD_ALLOC_GTT_EXEC: one address for descriptor and code
    assert arena, "kfd_alloc"
    n, ok = 1000, True
    kernarg, out = arena + 0x10000, arena + 0x20000
    for step, (gen, block, base) in enumerate(((0, 256, 0x100), (1, 64, 0x200), (0, 256, 0x300), (2, 128, 0x400))):
        bundle = (HERE / "build" / f"k_hs_gen{gen}.kbn").read_bytes()
        ctypes.memmove(arena, bundle + struct.pack("<I", 0xBFB00000) * 64, len(bundle) + 256)
        ctypes.memmove(kernarg, struct.pack("<QII", out, base, n), 16)
        ctypes.memset(out, 0xEE, 4 * n)
        if step:
            assert lib.kfd_cache_flush() == 0  # new code at an address that already ran
        threads = (n + 3) // 4 if gen == 2 else n
        grid = (threads + block - 1) // block * block
        lib.kfd_enqueue(arena, kernarg, grid, block, 0, 1)  # same descriptor address, same lds_bytes every time
        assert lib.kfd_sync() == 0
        got = struct.unpack(f"<{n}I", ctypes.string_at(out, 4 * n))
        good = all(got[i] == expected(gen, i, base) for i in range(n))
        ok = ok and good and not sim.errors
        if not good or sim.errors:
            print(
                f"       step {step} (generation {gen} in place): output {'exact' if good else 'WRONG'} {sim.errors[:2]}"
            )
    d = sim.model.dispatches
    ok = ok and [x["rsrc1"] for x in d] == [0xE00F0000, 0xE00F0005, 0xE00F0000, 0xE00F0002]
    ok = ok and [x["rsrc3"] for x in d] == [0x10, 0x20, 0x10, 0x30] and all(not x["stale"] for x in d)
    print(f"  {'ok  ' if ok else 'FAIL'} {name}: in-place rewrite at one address: RSRC1 seen "
          f"{[hex(x['rsrc1']) for x in d]} RSRC3 {[hex(x['rsrc3']) for x in d]}")  # fmt: skip
    return ok


SCENARIOS = {
    "e2e/large-bar": lambda a, n: scenario_e2e(a, n),
    "e2e/large-bar-lazy": lambda a, n: scenario_e2e(a, n, eager=False),
    "e2e/small-bar": lambda a, n: scenario_e2e(a, n, large_bar=False, placements=1),
    "e2e/old-kernel": lambda a, n: scenario_e2e(a, n, syncobj=False, hdp_page=False, placements=1),
    "e2e/no-readonly-code": lambda a, n: scenario_e2e(a, n, ro_code=False),
    "e2e/writable-code-option": lambda a, n: scenario_e2e(a, n, force_rw=True),
    "rewrite": scenario_rewrite,
    "control/no-icache-invalidate": lambda a, n: scenario_e2e(a, n, expect_fail=True, honour_gli_inv=False),
    "control/no-hdp-flush": lambda a, n: scenario_e2e(a, n, expect_fail=True, honour_hdp=False),
    # a code region that cannot be allocated is a failed run, never a skipped placement
    "control/no-code-memory-gtt": lambda a, n: scenario_refused(
        a, n, no_code_in=MEM_GTT, want=("FATAL setup failed", "SUMMARY"), absent=("SKIP", "ABORT")
    ),
    "control/no-code-memory-vram": lambda a, n: scenario_refused(
        a, n, no_code_in=MEM_VRAM, want=("FATAL setup failed", "SUMMARY"), absent=("SKIP", "ABORT")
    ),
    # a queue that stops answering: one timeout ends the placement and the next placement fails at its first
    # fence (a timeout costs two or three polls of the clock; waiting in every later step would cost dozens).
    # Noticed by the drain of a commit (after 7 dispatches) and by the sync of a dispatch (after 6).
    "control/dead-queue-commit": lambda a, n: scenario_refused(
        a,
        n,
        dead_after=7,
        max_dead_polls=8,
        want=("ABORT the queue stopped answering", "SUMMARY", "FATAL setup failed"),
        absent=("SKIP",),
    ),
    "control/dead-queue-dispatch": lambda a, n: scenario_refused(
        a,
        n,
        dead_after=6,
        max_dead_polls=8,
        want=("ABORT the queue stopped answering", "SUMMARY", "FATAL setup failed"),
        absent=("SKIP",),
    ),
}
QUICK = ("e2e/large-bar", "e2e/small-bar", "rewrite", "control/no-icache-invalidate")


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--lib", type=Path, required=True)
    ap.add_argument("--objdump", default="/opt/rocm/llvm/bin/llvm-objdump")
    ap.add_argument("--scenario", help="run one scenario in this process")
    ap.add_argument("--loops", type=int, default=130, help="swap-loop iterations (two laps of the 61 staging cells)")
    ap.add_argument("--quick", action="store_true", help="a representative subset")
    ap.add_argument("--verbose", action="store_true", help="show the output of the host under test")
    args = ap.parse_args()
    if args.scenario:
        return 0 if SCENARIOS[args.scenario](args, args.scenario) else 1
    names = QUICK if args.quick else tuple(SCENARIOS)
    print(f"gfx1201 hot-swap, host code against the device model ({len(names)} scenarios, {args.loops} swaps each):")
    failed = 0
    for name in names:  # one process per scenario: the driver maps buffers at fixed addresses
        cmd = [sys.executable, "-B", __file__, "--lib", str(args.lib), "--objdump", args.objdump, "--scenario", name,
               "--loops", str(args.loops)] + (["--verbose"] if args.verbose else [])  # fmt: skip
        failed += subprocess.run(cmd, check=False).returncode != 0
    print(
        f"hot-swap device-model test {'PASS' if not failed else 'FAIL'} ({len(names) - failed}/{len(names)} scenarios)"
    )
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
