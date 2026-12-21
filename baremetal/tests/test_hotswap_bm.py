#!/usr/bin/env python3
"""CPU-only test of the bare-metal live hot-swap path (drivers/amd_gfx12/amd_hotswap.inc).

Assembles tests/hotswap_host.asm, which %includes the real bare-metal sources of
BOOTX64_HOTSWAP.EFI (amd_m2.inc bring-up, flat hot-swap core, backend, hs_e2e.inc) and replaces
only BAR/MMIO/console access, links it into a shared object and runs amd_m2_init in this process.
The GPU is hotswap/tests/gfx12_model.py behind a model of the bare-metal address space:

  * VRAM is a buffer; the GPU sees CPU writes to it only after an HDP flush
  * GPU virtual addresses go through the GFX12 page tables the driver built in VRAM (PDB2 ->
    PDB1 -> PDB0 -> PTB), with a TLB that keeps a translation until the driver invalidates it
  * read / write / execute bits of the PTEs are enforced

So the test covers the M2 self tests (NOP, WRITE_DATA, k_smoke), the page-protection edits, and
the whole end-to-end hot-swap sequence, and then checks that the GPU can no longer write to a
code region or execute the data region. Needs nasm, GNU ld, llvm-objdump; no GPU, no QEMU.
"""

import argparse
import ctypes
import mmap
import struct
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(ROOT / "hotswap" / "tests"))
sys.path.insert(0, str(ROOT / "toolchain" / "verify"))
import amdgpu
import gfx12_model as gm

PAGE = 4096
VRAM_BYTES = 48 << 20
FB_START = 0x0000_0080_0000_0000  # GPU address of VRAM offset 0 (system aperture)
RING_OFF, RING_DWORDS, WPTR_OFF = 0x01000000, 65536, 0x01042000
REG_PT_BASE_LO, REG_INV_ACK = 0x168F, 0x1659
VA_BASE = 0x0000_2000_0000_0000
GOLD_OFF, STAGE_OFF, DATA_OFF = 0x02000000, 0x02100000, 0x02200000
EV_EMIT, EV_DELAY, EV_HDP, EV_TLB = 1, 2, 3, 4
PTE_VALID, PTE_EXEC, PTE_READ, PTE_WRITE, PTE_IS_LEAF = 1 << 0, 1 << 4, 1 << 5, 1 << 6, 1 << 63
TLB_REQ_LEVELS = 0x00F80000  # GCVM_INVALIDATE_ENG0_REQ: L2 PTEs, L2 PDE0..PDE2, L1 PTEs
PA_MASK = 0x0000_FFFF_FFFF_F000
# what the GPU reads through its own path and the driver writes through BAR0
HDP_WINDOWS = ((0x01000000, 0x00046000), (0x01050000, 0x00013000), (0x01100000, 0x00300000), (0x02200000, 0x00010000))
HDP_CODE_WINDOW = (GOLD_OFF, 0x00200000)  # golden region + staging arena


class BareMetalMemory:
    """GPU view of the bare-metal machine: system aperture + GPUVM page tables, behind the HDP."""

    def __init__(self, vram, regs, *, honour_hdp=True):
        self.vram, self.regs, self.honour_hdp = vram, regs, honour_hdp
        self.shadow = bytearray(len(vram))
        self.tlb = {}
        self.tlb_flushes, self.tlb_requests = 0, 0

    def hdp_flush(self):
        # honour_hdp=False is the negative control: flushes do nothing for the hot-swap code regions
        for off, size in HDP_WINDOWS + ((HDP_CODE_WINDOW,) if self.honour_hdp else ()):
            self.shadow[off : off + size] = self.vram[off : off + size]

    def gpu_bytes(self, off, n):
        return bytes(self.shadow[off : off + n])

    def page(self, va):
        """(VRAM offset of the page, PTE flags) for a GPU virtual page, through the TLB."""
        key = va & -PAGE
        if key in self.tlb:
            return self.tlb[key]
        if FB_START <= va < FB_START + len(self.vram):  # system aperture: the ring, the fence, WRITE_DATA
            hit = (key - FB_START, PTE_VALID | PTE_READ | PTE_WRITE)
        else:
            table = self.regs[REG_PT_BASE_LO] & ~0xFFF
            if not self.regs[REG_PT_BASE_LO] & PTE_VALID:
                raise gm.ModelError("GPUVM access before the page-table base was programmed")
            hit = None
            for shift in (39, 30, 21, 12):
                (entry,) = struct.unpack("<Q", self.gpu_bytes(table + 8 * ((va >> shift) & 511), 8))
                if not entry & PTE_VALID:
                    raise gm.ModelError(f"GPU access to unmapped address 0x{va:x}")
                if shift == 12 or (shift == 21 and entry & PTE_IS_LEAF):
                    size = 1 << shift
                    hit = ((entry & PA_MASK & -size) + (va & (size - 1) & -PAGE), entry)
                    break
                table = entry & PA_MASK
        self.tlb[key] = hit
        return hit

    def lookup(self, va, n, need):
        """Offsets of every page of [va, va+n), after checking the access right."""
        out = []
        for page_va in range(va & -PAGE, va + n, PAGE):
            off, flags = self.page(page_va)
            if need == "x" and not flags & PTE_EXEC:
                raise gm.ModelError(f"instruction fetch from non-executable memory 0x{va:x}")
            if need == "w" and not flags & PTE_WRITE:
                raise gm.ModelError(f"GPU store to memory without write permission 0x{va:x}")
            if not flags & PTE_READ:
                raise gm.ModelError(f"GPU access to unreadable memory 0x{va:x}")
            out.append(off)
        return out

    def _span(self, va, n, need):
        pos, end = va, va + n
        for off in self.lookup(va, n, need):
            lo = pos & (PAGE - 1)
            take = min(PAGE - lo, end - pos)
            yield off + lo, take
            pos += take

    def read(self, va, n, need="r"):
        return b"".join(self.gpu_bytes(off, take) for off, take in self._span(va, n, need))

    def write(self, va, data):
        done = 0
        for off, take in self._span(va, len(data), "w"):
            self.vram[off : off + take] = data[done : done + take]
            self.shadow[off : off + take] = data[done : done + take]
            done += take

    def host_view(self, va, n):
        return b"".join(bytes(self.vram[off : off + take]) for off, take in self._span(va, n, "r"))


class BareMetalSim:
    def __init__(self, lib_path, objdump, *, honour_hdp=True, honour_gli_inv=True, quiet=True, dead_after=None):
        self.quiet = quiet
        self.dead_after, self.dead_polls = dead_after, 0  # the queue stops answering after that many dispatches
        self.vram = mmap.mmap(-1, VRAM_BYTES)
        self.doorbell = mmap.mmap(-1, 2 * PAGE)
        self.lib = ctypes.CDLL(str(lib_path))
        self.regs = (ctypes.c_uint32 * (2 * 0x10000)).in_dll(self.lib, "bm_gc_regs")
        self.regs[REG_INV_ACK] = 1  # the TLB invalidate engine acknowledges at once
        self.mem = BareMetalMemory(self.vram, self.regs, honour_hdp=honour_hdp)
        self.model = gm.Gfx12Model(self.mem, objdump, amdgpu.wrap_amdgpu_elf, honour_gli_inv=honour_gli_inv)
        self.executed, self.snapshot = 0, None
        self.console, self.errors, self.events = bytearray(), [], []
        ctypes.c_uint64.in_dll(self.lib, "gpu_bar0").value = ctypes.addressof(ctypes.c_char.from_buffer(self.vram))
        ctypes.c_uint64.in_dll(self.lib, "gpu_bar1").value = ctypes.addressof(ctypes.c_char.from_buffer(self.doorbell))
        ctypes.c_uint64.in_dll(self.lib, "amd_fb_start").value = FB_START
        self.hook = ctypes.CFUNCTYPE(ctypes.c_long, ctypes.c_long, ctypes.c_long)(self.event)
        ctypes.c_void_p.in_dll(self.lib, "bm_hook").value = ctypes.cast(self.hook, ctypes.c_void_p).value

    def event(self, kind, arg):
        try:
            if kind == EV_EMIT:
                self.console.append(arg & 0xFF)
                if not self.quiet:
                    sys.stdout.write(chr(arg & 0xFF))
            elif kind == EV_HDP:
                self.events.append("hdp")
                self.mem.hdp_flush()
                self.note_queued()
            elif kind == EV_TLB:
                # pessimistic: only a request for VMID 0 that names every cached level drops translations
                self.mem.tlb_requests += 1
                if arg & 1 and arg & TLB_REQ_LEVELS == TLB_REQ_LEVELS:
                    self.mem.tlb.clear()
                    self.mem.tlb_flushes += 1
            elif kind == EV_DELAY:
                self.run_gpu()
        except Exception as exc:  # noqa: BLE001 - never unwind a Python exception through assembly frames
            self.errors.append(f"{type(exc).__name__}: {exc}")
        return 0

    def ring(self, start, end):
        raw = b"".join(self.mem.gpu_bytes(RING_OFF + 4 * (i % RING_DWORDS), 4) for i in range(start, end))
        return list(struct.unpack(f"<{end - start}I", raw))

    def wptr(self):
        return struct.unpack("<Q", self.mem.gpu_bytes(WPTR_OFF, 8))[0]

    def note_queued(self):
        """At a flush the GPU can see the write pointer: remember what was queued."""
        end = self.wptr()
        if end > self.executed and (self.snapshot is None or self.snapshot[0] != end):
            self.snapshot = (end, self.ring(self.executed, end))

    def run_gpu(self):
        if self.dead_after is not None and len(self.model.dispatches) >= self.dead_after:
            self.dead_polls += 1
            return
        end = self.wptr()
        if end <= self.executed:
            return
        dwords = self.ring(self.executed, end)
        if self.snapshot and self.snapshot[0] == end and self.snapshot[1] != dwords:
            self.errors.append(f"queued PM4 dwords {self.executed}..{end} changed after they were published")
        try:
            self.model.run_pm4(dwords)
        except gm.ModelError as exc:
            self.errors.append(f"ModelError: {exc}")
            tail = [i for i, d in enumerate(dwords) if d == 0xC0064900]
            if tail:  # still signal the fence, so the driver reports the failure instead of timing out
                self.model.run_pm4(dwords[tail[-1] :])
        self.executed = end

    def forbidden(self, what, va, need):
        try:  # through the TLB as the driver left it: a stale translation would still grant the access
            self.mem.lookup(va, 4, need)
        except gm.ModelError:
            return True
        self.errors.append(f"the GPU can still {what}")
        return False


def build(args):
    out = args.build / "hotswap_host"
    out.mkdir(parents=True, exist_ok=True)
    obj, so = out / "hotswap_host.o", out / "libhotswap_host.so"
    inc = [f"-I{ROOT / 'baremetal'}/", f"-I{ROOT / 'hotswap'}/", f"-I{ROOT / 'hotswap' / 'tests'}/",
           f"-I{args.build / 'hotswap_k'}/"]  # fmt: skip
    flags = ["-Wall", "-Werror", "-w-unknown-warning", "-w-reloc-rel", "-w-reloc-abs", "-f", "elf64"]
    subprocess.check_call([args.nasm, *inc, *flags, str(HERE / "hotswap_host.asm"), "-o", str(obj)])
    subprocess.check_call(["ld", "-shared", "-Bsymbolic", "-z", "noexecstack", "-o", str(so), str(obj)])
    return so


def scenario(args, name, *, expect_fail=False, **kw):
    sim = BareMetalSim(build(args), args.objdump, quiet=not args.verbose, **kw)
    sim.lib.bm_test_main.restype = ctypes.c_int
    rc = sim.lib.bm_test_main()
    text = sim.console.decode(errors="replace")
    d = sim.model.dispatches
    stale = [x for x in d if x["stale"]]
    info = (f"rc={rc} dispatches={len(d)} icache invalidates={sim.model.stats['icache_invalidate']} "
            f"hdp flushes={sim.events.count('hdp')} tlb flushes={sim.mem.tlb_flushes} model errors={len(sim.errors)}")  # fmt: skip
    if kw.get("dead_after") is not None:
        # one fence timeout (3000 polls of 1 ms) ends the run; it must not be waited for again and again
        ok = rc == 1 and "ABORT the queue stopped answering" in text and text.count("SUMMARY") == 1
        ok = ok and "BARE-METAL FAIL" in text and not sim.errors and 2900 <= sim.dead_polls <= 3100
        info += f" timeout polls={sim.dead_polls}"
    elif expect_fail:
        ok = rc != 0 and (sim.errors or stale)
    else:
        ok = rc == 0 and not sim.errors and not stale and "M2-AMD PASS" in text and "BARE-METAL PASS" in text
        ok = ok and "FAIL" not in text and text.count("SUMMARY") == 1
        # every generation ran with its own resources (the first dispatch is the M2 k_smoke)
        want = {(0xE00F0000, 0x84, 0x10, 256), (0xE00F0005, 0x8084, 0x20, 64), (0xE00F0002, 0x40084, 0x30, 128)}
        ok = ok and {(x["rsrc1"], x["rsrc2"], x["rsrc3"], x["threads"]) for x in d} == want
        ok = ok and all(set(gm.PER_KERNEL_REGS) <= x["programmed"] for x in d[1:])
        # containment: no write to a page the GPU can execute, no execute of a page it can write
        ok = ok and sim.forbidden("write to the golden region", VA_BASE + GOLD_OFF, "w")
        ok = ok and sim.forbidden("write to the staging arena", VA_BASE + STAGE_OFF + 0x4000, "w")
        ok = ok and sim.forbidden("execute the kernarg/output region", VA_BASE + DATA_OFF, "x")
        # three protection changes (staging arena, data, golden region), each followed by a full invalidate
        ok = ok and sim.mem.tlb_flushes >= 3 and sim.mem.lookup(VA_BASE + GOLD_OFF, 4, "x")
    print(f"  {'ok  ' if ok else 'FAIL'} {name}: {info}" + ("" if ok else f" {sim.errors[:3]}"))
    if not ok and not args.verbose:
        print(text[-2500:])
    return ok


SCENARIOS = {
    "bare-metal/e2e": lambda a, n: scenario(a, n),
    "control/no-icache-invalidate": lambda a, n: scenario(a, n, expect_fail=True, honour_gli_inv=False),
    "control/no-hdp-flush": lambda a, n: scenario(a, n, expect_fail=True, honour_hdp=False),
    "control/dead-queue": lambda a, n: scenario(a, n, expect_fail=True, dead_after=6),
}


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--nasm", default="nasm")
    ap.add_argument("--objdump", default="/opt/rocm/llvm/bin/llvm-objdump")
    ap.add_argument("--build", type=Path, default=ROOT / "baremetal" / "build")
    ap.add_argument("--scenario")
    ap.add_argument("--verbose", action="store_true")
    args = ap.parse_args()
    args.build = args.build.resolve()
    if args.scenario:
        return 0 if SCENARIOS[args.scenario](args, args.scenario) else 1
    print(f"bare-metal hot-swap path against the device model ({len(SCENARIOS)} scenarios):")
    failed = 0
    for name in SCENARIOS:  # one process each: the code under test keeps its state in static memory
        cmd = [sys.executable, "-B", __file__, "--nasm", args.nasm, "--objdump", args.objdump, "--build",
               str(args.build), "--scenario", name] + (["--verbose"] if args.verbose else [])  # fmt: skip
        failed += subprocess.run(cmd, check=False).returncode != 0
    print(f"bare-metal hot-swap device-model test {'PASS' if not failed else 'FAIL'} "
          f"({len(SCENARIOS) - failed}/{len(SCENARIOS)} scenarios)")  # fmt: skip
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
