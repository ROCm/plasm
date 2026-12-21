#!/usr/bin/env python3
"""CPU-only test of the bare-metal live hot-swap path (drivers/amd_gfx12/amd_hotswap.inc).

Assembles tests/hotswap_host.asm, which %includes the real bare-metal sources of
BOOTX64_HOTSWAP.EFI (amd_m2.inc bring-up, flat hot-swap core, backend, hs_e2e.inc) and replaces
only BAR/MMIO/console access, links it into a shared object and runs amd_m2_init in this process.
The GPU is hotswap/tests/gfx12_model.py behind a model of the bare-metal address space:

  * VRAM is a buffer; the GPU sees CPU writes to it only after an HDP flush
  * GPU virtual addresses go through the GFX12 page tables the driver built in VRAM (PDB2 ->
    PDB1 -> PDB0 -> PTB), with a TLB that keeps a translation until the driver's invalidate
    request is processed; the invalidate engine acknowledges a request at once, late, or never
  * read / write / execute bits of the PTEs are enforced
  * the command ring is read only when the driver sleeps: the consumer lags the producer

Scenarios:
  bare-metal/e2e   the M2 self tests (NOP, WRITE_DATA, k_smoke), the page-protection edits, the whole
                   end-to-end hot-swap sequence; then the GPU can no longer write to a code region or
                   execute the data region, and every ACQUIRE_MEM / RELEASE_MEM of the hot-swap
                   backend matches the Linux gfx12 definitions field by field
  tlb/*            the TLB invalidate is acknowledged late (still passes), or never: with warm,
                   writable translations in the TLB the protection change is reported as failed and
                   nothing is published; also when the acknowledge is missing only at hs_seal
  ring/*           numbered packets through amd_m2_ring_append with the consumer held behind for
                   several laps of the ring: none lost, repeated, reordered or overwritten; a
                   consumer that never comes back makes the writer refuse instead (also through
                   hs_enqueue: HS_E_NOROOM)
  control/*        negative controls: instruction-cache, L1, L2 invalidate or HDP flush made
                   ineffective must fail; a dead queue ends the run at its first fence timeout

Needs nasm, GNU ld, llvm-objdump; no GPU, no QEMU.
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
import gfx12_pm4 as pm4

PAGE = 4096
VRAM_BYTES = 48 << 20
FB_START = 0x0000_0080_0000_0000  # GPU address of VRAM offset 0 (system aperture)
RING_OFF, RING_DWORDS, WPTR_OFF, FENCE_OFF = 0x01000000, 65536, 0x01042000, 0x01044000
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
BANNER = "HOTSWAP-GFX1201: bare-metal live kernel hot-swap"
FLOOD_MARK = 0x5EC00000  # BM_FLOOD_MARK of hotswap_host.asm
HS_E_NOROOM = -30
RESOURCES = {(0xE00F0000, 0x84, 0x10, 256), (0xE00F0005, 0x8084, 0x20, 64), (0xE00F0002, 0x40084, 0x30, 128),
             (0xE00F0001, 0x80084, 0x40, 64)}  # fmt: skip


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
    def __init__(self, lib_path, objdump, *, honour_hdp=True, honour_gli_inv=True, honour_gl1_inv=True,
                 honour_gl2_inv=True, quiet=True, dead_after=None, ack_after=0, ack_from=None):  # fmt: skip
        self.quiet = quiet
        self.dead_after, self.dead_polls = dead_after, 0  # the queue stops answering after that many dispatches
        self.dead = False  # set by a test: the consumer does not read the ring at all
        # TLB invalidate engine: it acknowledges a request after `ack_after` sleeps of the driver (0 = at
        # once), and never from request number `ack_from` on
        self.ack_after, self.ack_from, self.ack_wait, self.full_requests = ack_after, ack_from, None, 0
        self.rewarm = ack_from is not None  # the GPU keeps touching the regions between the invalidates
        self.vram = mmap.mmap(-1, VRAM_BYTES)
        self.doorbell = mmap.mmap(-1, 2 * PAGE)
        self.lib = ctypes.CDLL(str(lib_path))
        self.regs = (ctypes.c_uint32 * (2 * 0x10000)).in_dll(self.lib, "bm_gc_regs")
        self.mem = BareMetalMemory(self.vram, self.regs, honour_hdp=honour_hdp)
        self.model = gm.Gfx12Model(self.mem, objdump, amdgpu.wrap_amdgpu_elf, honour_gli_inv=honour_gli_inv,
                                   honour_gl1_inv=honour_gl1_inv, honour_gl2_inv=honour_gl2_inv)  # fmt: skip
        self.executed, self.published, self.queued = 0, 0, {}  # ring positions; published dwords not yet executed
        self.max_behind, self.delays = 0, 0
        self.console, self.errors, self.events = bytearray(), [], []
        self.hotswap_from = None  # index into model.packets where the hot-swap test begins
        self.warm = {}  # translations the GPU held when the hot-swap test began
        ctypes.c_uint64.in_dll(self.lib, "gpu_bar0").value = ctypes.addressof(ctypes.c_char.from_buffer(self.vram))
        ctypes.c_uint64.in_dll(self.lib, "gpu_bar1").value = ctypes.addressof(ctypes.c_char.from_buffer(self.doorbell))
        ctypes.c_uint64.in_dll(self.lib, "amd_fb_start").value = FB_START
        self.hook = ctypes.CFUNCTYPE(ctypes.c_long, ctypes.c_long, ctypes.c_long)(self.event)
        ctypes.c_void_p.in_dll(self.lib, "bm_hook").value = ctypes.cast(self.hook, ctypes.c_void_p).value
        for name, args, res in (("bm_test_main", (), ctypes.c_int), ("bm_ring_sync", (), ctypes.c_int),
                                ("bm_ring_flood", (ctypes.c_uint32, ctypes.c_uint32), ctypes.c_uint32),
                                ("bm_hs_flood", (ctypes.c_uint32,), ctypes.c_uint32), ("bm_hs_sync", (), ctypes.c_int64)):  # fmt: skip
            getattr(self.lib, name).argtypes, getattr(self.lib, name).restype = args, res

    def event(self, kind, arg):
        try:
            if kind == EV_EMIT:
                self.console.append(arg & 0xFF)
                if not self.quiet:
                    sys.stdout.write(chr(arg & 0xFF))
                if arg == 10 and self.hotswap_from is None and BANNER in self.console.decode(errors="replace"):
                    self.on_hotswap_start()
            elif kind == EV_HDP:
                self.events.append("hdp")
                self.mem.hdp_flush()
                self.note_queued()
            elif kind == EV_TLB:
                # pessimistic: only a request for VMID 0 that names every cached level drops translations,
                # and only when the engine gets to process it (then it acknowledges)
                self.mem.tlb_requests += 1
                self.regs[REG_INV_ACK] = 0
                if not (arg & 1 and arg & TLB_REQ_LEVELS == TLB_REQ_LEVELS):
                    self.regs[REG_INV_ACK] = 1  # the VMID-only request of the GPUVM setup: not under test
                    return 0
                self.full_requests += 1
                if self.ack_from is not None and self.full_requests >= self.ack_from:
                    self.ack_wait = None  # the engine never answers this one
                elif self.ack_after == 0:
                    self.tlb_done()
                else:
                    self.ack_wait = self.ack_after
            elif kind == EV_DELAY:
                self.delays += 1
                if self.ack_wait is not None:
                    self.ack_wait -= 1
                    if self.ack_wait <= 0:
                        self.ack_wait = None
                        self.tlb_done()
                self.run_gpu()
        except Exception as exc:  # noqa: BLE001 - never unwind a Python exception through assembly frames
            self.errors.append(f"{type(exc).__name__}: {exc}")
        return 0

    def tlb_done(self):
        self.mem.tlb.clear()
        self.mem.tlb_flushes += 1
        self.regs[REG_INV_ACK] = 1
        if self.rewarm:  # the GPU uses the pages again: it holds their translations as they are now
            for va in self.warm.values():
                self.mem.lookup(va, 4, "r")

    def on_hotswap_start(self):
        """The M2 bring-up is done. Warm the TLB the way a GPU that has used these pages would have it."""
        self.hotswap_from, self.delays_at_start = len(self.model.packets), self.delays
        for name, va in (("golden region", VA_BASE + GOLD_OFF), ("staging arena", VA_BASE + STAGE_OFF),
                         ("kernarg/output region", VA_BASE + DATA_OFF)):  # fmt: skip
            self.mem.lookup(va, 4, "w")  # writable and executable so far
            self.mem.lookup(va, 4, "x")
            self.warm[name] = va

    def ring(self, start, end):
        raw, pos = b"", start
        while pos < end:
            at = pos % RING_DWORDS
            take = min(end - pos, RING_DWORDS - at)
            raw += self.mem.gpu_bytes(RING_OFF + 4 * at, 4 * take)
            pos += take
        return list(struct.unpack(f"<{end - start}I", raw))

    def wptr(self):
        return struct.unpack("<Q", self.mem.gpu_bytes(WPTR_OFF, 8))[0]

    def note_queued(self):
        """At a flush the GPU can see the write pointer: remember every dword that was published."""
        end = self.wptr()
        if end > self.published:
            behind = end - self.executed
            self.max_behind = max(self.max_behind, behind)
            if behind > RING_DWORDS - 1:
                self.errors.append(f"the writer lapped the consumer: write pointer {end}, read pointer {self.executed}")
            for i, dword in enumerate(self.ring(self.published, end), self.published):
                self.queued[i] = dword
            self.published = end

    def check_published(self):
        """Every published dword the consumer has not executed is still what it was when it was published."""
        now = self.ring(self.executed, self.published)
        changed = [i for i, dword in enumerate(now, self.executed) if self.queued[i] != dword]
        if changed:
            self.errors.append(f"queued PM4 dwords changed after they were published (first at {changed[0]})")
        return not changed

    def run_gpu(self):
        if self.dead or (self.dead_after is not None and len(self.model.dispatches) >= self.dead_after):
            self.dead_polls += 1
            return
        end = self.published
        if end <= self.executed:
            return
        self.check_published()
        dwords = [self.queued.pop(i) for i in range(self.executed, end)]
        try:
            self.model.run_pm4(dwords)
        except gm.ModelError as exc:
            self.errors.append(f"ModelError: {exc}")
            tail = [i for i, d in enumerate(dwords) if d == 0xC0064900]
            if tail:  # still signal the fence, so the driver reports the failure instead of timing out
                self.model.run_pm4(dwords[tail[-1] :])
        self.executed = end

    def allowed(self, va, need):
        """Whether the GPU may access va right now: through the TLB as the driver left it."""
        try:
            self.mem.lookup(va, 4, need)
        except gm.ModelError:
            return False
        return True

    def forbidden(self, what, va, need):
        if not self.allowed(va, need):
            return True
        self.errors.append(f"the GPU can still {what}")
        return False

    def text(self):
        return self.console.decode(errors="replace")

    def hotswap_packets(self):
        return self.model.packets[self.hotswap_from :] if self.hotswap_from is not None else []

    def flood_values(self, fixed=0):
        """Sequence numbers of the bm_ring_flood packets the GPU executed, in order (one per packet).

        A packet carries 1 + (number % 7) data dwords, or `fixed` of them where the test asked for that.
        """
        out = []
        for opcode, _hdr, body in self.model.packets:
            if opcode == gm.OP_WRITE_DATA and body[3] & 0xFFF00000 == FLOOD_MARK:
                if len(set(body[3:])) != 1 or len(body) - 3 not in ((body[3] & 0xFFFFF) % 7 + 1, fixed):
                    self.errors.append(f"flood packet {body[3] & 0xFFFFF} arrived damaged")
                out.append(body[3] & 0xFFFFF)
        return out


def check_stream(sim) -> list[str]:
    """Every ACQUIRE_MEM and RELEASE_MEM of the hot-swap backend, field by field (gfx12_pm4.py)."""
    errors, seq, packets = [], None, sim.hotswap_packets()
    for i, (opcode, hdr, body) in enumerate(packets):
        if opcode == gm.OP_ACQUIRE_MEM:
            as_system = pm4.check_acquire_mem(hdr, list(body), pm4.GCR_SYSTEM)
            if as_system and pm4.check_acquire_mem(hdr, list(body), pm4.GCR_AGENT):
                errors += [f"packet {i}: {e}" for e in as_system]
        elif opcode == gm.OP_RELEASE_MEM:
            seq = body[4] | body[5] << 32 if seq is None else seq + 1
            errors += [f"packet {i}: {e}" for e in pm4.check_fence(hdr, list(body), FB_START + FENCE_OFF, seq)]
            if i == 0 or packets[i - 1][0] != gm.OP_EVENT_WRITE:
                errors.append(f"packet {i}: fence without a CS_PARTIAL_FLUSH in front of it")
        elif opcode == gm.OP_EVENT_WRITE and (hdr != 0xC0004600 or body != (0x80000407,)):
            errors.append(f"packet {i}: EVENT_WRITE 0x{hdr:08x} {body} is not CS_PARTIAL_FLUSH with offload")
    kinds = {body[6] for opcode, _hdr, body in packets if opcode == gm.OP_ACQUIRE_MEM}
    if kinds != {0x0001C3F1, 0x000101C0}:  # system scope at a batch start and a cache flush, agent scope inside
        errors.append(f"GCR_CNTL values {sorted(hex(k) for k in kinds)}, expected 0x1c3f1 and 0x101c0")
    return errors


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
    rc = sim.lib.bm_test_main()
    text = sim.text()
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
        ok = ok and {(x["rsrc1"], x["rsrc2"], x["rsrc3"], x["threads"]) for x in d} == RESOURCES
        ok = ok and all(set(gm.PER_KERNEL_REGS) <= x["programmed"] for x in d[1:])
        # containment: no write to a page the GPU can execute, no execute of a page it can write
        ok = ok and sim.forbidden("write to the golden region", VA_BASE + GOLD_OFF, "w")
        ok = ok and sim.forbidden("write to the staging arena", VA_BASE + STAGE_OFF + 0x4000, "w")
        ok = ok and sim.forbidden("execute the kernarg/output region", VA_BASE + DATA_OFF, "x")
        # three protection changes (staging arena, data, golden region), each acknowledged by the engine
        ok = ok and sim.mem.tlb_flushes >= 3 and sim.mem.lookup(VA_BASE + GOLD_OFF, 4, "x")
        # one more batch, of three dispatches without a sync in between: the agent-scope barrier
        ran = len(d)
        ok = ok and sim.lib.bm_hs_flood(3) == 3 and sim.lib.bm_hs_sync() == 0 and len(d) == ran + 3
        packet_errors = check_stream(sim) if ok else []
        ok = ok and not packet_errors
        info += f" {packet_errors[:2]}" if packet_errors else ""
    print(f"  {'ok  ' if ok else 'FAIL'} {name}: {info}" + ("" if ok else f" {sim.errors[:3]}"))
    if not ok and not args.verbose:
        print(text[-2500:])
    return ok


def scenario_tlb_withheld(args, name, *, ack_from):
    """The invalidate engine does not acknowledge: the protection change is reported, not assumed."""
    sim = BareMetalSim(build(args), args.objdump, quiet=not args.verbose, ack_from=ack_from)
    rc = sim.lib.bm_test_main()
    text, why = sim.text(), []

    def need(cond, what):
        if not cond:
            why.append(what)

    hot = sim.model.dispatches[1:]  # dispatches after the M2 k_smoke
    need(
        rc != 0 and "FATAL setup failed" in text and "BARE-METAL FAIL" in text, f"rc={rc}: the failure was not reported"
    )
    need("BARE-METAL PASS" not in text and "PASS  generation" not in text and not hot, "something was dispatched")
    need(text.count("TLB invalidate was not acknowledged") == 1, "the driver did not say why")
    need(sim.full_requests == ack_from and sim.mem.tlb_flushes == ack_from - 1, f"{sim.full_requests} requests")
    need(not sim.errors, f"model errors {sim.errors[:2]}")
    # the driver waited its bounded time, once: the 100 one-millisecond sleeps of the timeout (+ the clock calibration)
    waited = sim.delays - sim.delays_at_start
    need(100 <= waited <= 105, f"the driver slept {waited} times for the acknowledge")
    # The GPU still holds the translations it had: had the driver gone on, the GPU could write to pages that
    # are meant to be read + execute only. That is what the refused protection change says.
    stale = {what: sim.allowed(va, "w") for what, va in sim.warm.items()}
    target = "staging arena" if ack_from == 1 else "golden region"
    need(stale[target], f"the model lost the stale writable translation of the {target}")
    if ack_from > 1:  # the two earlier changes were acknowledged and are in effect
        need(not stale["staging arena"] and not sim.allowed(sim.warm["kernarg/output region"], "x"), "earlier changes")
    ok = not why
    print(f"  {'ok  ' if ok else 'FAIL'} {name}: rc={rc}, invalidate {ack_from} of the hot-swap backend never "
          f"acknowledged: reported as a failed setup after {waited} ms, nothing published or dispatched; the GPU "
          f"could still write to the {target} through its stale translation {why[:3]}")  # fmt: skip
    if not ok and not args.verbose:
        print(text[-1500:])
    return ok


def scenario_ring(args, name, *, packets=30000):
    """amd_m2_ring_append with the consumer reading only when the writer sleeps: several laps of the ring."""
    sim = BareMetalSim(build(args), args.objdump, quiet=not args.verbose)
    assert sim.lib.bm_test_main() == 0 and not sim.errors, sim.errors[:3]
    start, fences = sim.published, sim.model.fences
    appended = sim.lib.bm_ring_flood(packets, 37)
    ok = appended == packets and sim.lib.bm_ring_sync() == 1
    laps = (sim.published - start) / RING_DWORDS
    values = sim.flood_values()
    forced = sim.model.fences - fences - 1
    ok = ok and values == list(range(packets)) and not sim.errors and not sim.queued
    ok = ok and laps >= 3 and 0.9 * RING_DWORDS <= sim.max_behind <= RING_DWORDS - 1 and forced >= int(laps) - 1
    print(f"  {'ok  ' if ok else 'FAIL'} {name}: {appended} numbered packets over {laps:.1f} laps of the "
          f"{RING_DWORDS}-dword ring, consumer up to {sim.max_behind} dwords behind, {forced} fences forced by a "
          f"full ring; executed once each, in order: {values == list(range(packets))} {sim.errors[:2]}")  # fmt: skip
    return ok


def scenario_ring_padding(args, name):
    """64-dword packets into a full ring whose end is near: the padding in front of a packet that does not
    fit before the ring end counts against the room like the packet itself.

    The writer's floor is the last fence the consumer answered. It is put a little behind the ring start,
    so that the ring is full again just in front of the ring end, at many distances from it.
    """
    sim = BareMetalSim(build(args), args.objdump, quiet=not args.verbose)
    assert sim.lib.bm_test_main() == 0 and not sim.errors, sim.errors[:3]
    wptr = ctypes.c_uint64.in_dll(sim.lib, "amd_m2_wptr")
    floor = ctypes.c_uint64.in_dll(sim.lib, "amd_m2_rfloor")
    size = ctypes.c_uint32.in_dll(sim.lib, "bm_flood_data")
    why, floors, total, big = [], set(), 0, 60

    def need(cond, what):
        if not cond:
            why.append(what)

    def flood(count, data_dwords, kick=0):
        nonlocal total
        size.value = data_dwords
        got = sim.lib.bm_ring_flood(count, kick)
        total += got
        return got

    for target in range(20, 110, 3):
        # large packets up to the ring end, small ones across it and on to `target` dwords behind the start
        to_end = RING_DWORDS - wptr.value % RING_DWORDS
        need(flood(max(0, (to_end - 96) // (big + 4)), big, 64) == max(0, (to_end - 96) // (big + 4)), "walk")
        while not target <= wptr.value % RING_DWORDS < RING_DWORDS // 2:
            need(flood(1, 0) == 1, "a small packet was refused")
        at = wptr.value % RING_DWORDS
        need(sim.lib.bm_ring_sync() == 1, "the fence that is to be the floor")
        # the consumer stops; 64-dword packets until the writer refuses (it first moves its floor up to that fence)
        sim.dead = True
        got = flood(1200, big, 16)
        need(0 < got < 1200 and floor.value % RING_DWORDS == at, f"{got} packets, floor at {floor.value % RING_DWORDS}")
        floors.add(at)
        sim.note_queued()
        need(wptr.value - floor.value <= RING_DWORDS - 1 and sim.max_behind <= RING_DWORDS - 1,
             f"floor at {at}: {wptr.value - floor.value} dwords in use, consumer {sim.max_behind} behind")  # fmt: skip
        need(sim.check_published() and not sim.errors, f"floor at {at}: {sim.errors[:1]}")
        sim.dead = False
        sim.run_gpu()
        need(sim.lib.bm_ring_sync() == 1, "the fence after the consumer came back")
        if why:
            break
    need(sim.flood_values(big) == list(range(total)), "packets lost, repeated or reordered")
    need(not sim.errors and not sim.queued and len(floors) >= 25, f"{len(floors)} floors {sim.errors[:2]}")
    ok = not why
    print(f"  {'ok  ' if ok else 'FAIL'} {name}: {total} packets, 64-dword ones into a full ring that ends just in "
          f"front of the ring end, for {len(floors)} positions of the floor ({min(floors, default=0)}.."
          f"{max(floors, default=0)} dwords behind the ring start); never lapped, executed once each, in order {why[:3]}")  # fmt: skip
    return ok


def scenario_ring_dead(args, name, *, through_core):
    """A consumer that never reads: the writer refuses, before it reaches a published dword."""
    sim = BareMetalSim(build(args), args.objdump, quiet=not args.verbose)
    assert sim.lib.bm_test_main() == 0 and not sim.errors, sim.errors[:3]
    status = ctypes.c_int64.in_dll(sim.lib, "bm_hs_status")
    flood = (lambda n: sim.lib.bm_hs_flood(n)) if through_core else (lambda n: sim.lib.bm_ring_flood(n, 37))
    start, why, total = sim.published, [], 12000

    def need(cond, what):
        if not cond:
            why.append(what)

    sim.dead = True
    first = flood(total)
    delays = sim.delays
    need(0 < first < total, f"{first} of {total} were accepted")
    need(sim.published - start < RING_DWORDS and sim.max_behind <= RING_DWORDS - 1, "the ring was lapped")
    need(sim.max_behind >= 0.9 * RING_DWORDS, f"the ring was only {sim.max_behind}/{RING_DWORDS} dwords full")
    waited = sim.dead_polls
    need(15000 <= waited <= 15200, f"the writer waited {waited} ms for the GPU, not its 15 s")
    # full and stalled: every further append is refused at once, and nothing that was published changes
    need(all(flood(1) == 0 for _ in range(50)), "an append was accepted into a full ring")
    need(sim.delays == delays, f"a full, stalled ring was waited for again ({sim.delays - delays} sleeps)")
    if through_core:
        need(status.value == HS_E_NOROOM, f"hs_enqueue returned {status.value}, not HS_E_NOROOM")
        need(sim.lib.bm_hs_sync() != 0, "hs_sync succeeded on a dead queue")
    else:
        need(sim.lib.bm_ring_sync() == 0, "the fence wait succeeded on a dead queue")
    need(sim.delays == delays, f"a fence that could not be queued was waited for ({sim.delays - delays} sleeps)")
    sim.note_queued()
    need(sim.check_published() and not sim.errors, f"published packets: {sim.errors[:2]}")
    executed = len(sim.model.dispatches)
    # the consumer comes back: everything that was queued runs, exactly once, and the ring is usable again
    sim.dead = False
    sim.run_gpu()
    if through_core:
        need(sim.lib.bm_hs_sync() == 0, "hs_sync after the consumer came back")
        need(len(sim.model.dispatches) - executed == first, "the queued dispatches did not all run")
        need(flood(300) == 300 and sim.lib.bm_hs_sync() == 0, "the ring is not usable again")
        need(len(sim.model.dispatches) - executed == first + 300, "dispatches after the recovery")
        need(all(not x["stale"] for x in sim.model.dispatches), "stale dispatch")
    else:
        need(sim.lib.bm_ring_sync() == 1, "the fence after the consumer came back")
        need(flood(total - first) == total - first and sim.lib.bm_ring_sync() == 1, "the ring is not usable again")
        need(sim.flood_values() == list(range(total)), "packets lost, repeated or reordered")
    need(not sim.errors and not sim.queued, f"model errors {sim.errors[:2]}")
    ok = not why
    what = "hs_enqueue (HS_E_NOROOM)" if through_core else "amd_m2_ring_append"
    print(f"  {'ok  ' if ok else 'FAIL'} {name}: {what} refused after {first} with the ring {sim.max_behind}/"
          f"{RING_DWORDS} dwords full and one bounded wait of {waited} ms; 50 more refused without "
          f"waiting; nothing published was touched; all of it ran after the consumer came back {why[:3]}")  # fmt: skip
    return ok


SCENARIOS = {
    "bare-metal/e2e": lambda a, n: scenario(a, n),
    "tlb/ack-late": lambda a, n: scenario(a, n, ack_after=40),
    "tlb/ack-withheld": lambda a, n: scenario_tlb_withheld(a, n, ack_from=1),
    "tlb/ack-withheld-at-seal": lambda a, n: scenario_tlb_withheld(a, n, ack_from=3),
    "ring/multi-wrap": scenario_ring,
    "ring/padding": scenario_ring_padding,
    "ring/dead-consumer": lambda a, n: scenario_ring_dead(a, n, through_core=False),
    "ring/dead-consumer-hs-enqueue": lambda a, n: scenario_ring_dead(a, n, through_core=True),
    "control/no-icache-invalidate": lambda a, n: scenario(a, n, expect_fail=True, honour_gli_inv=False),
    "control/no-l1-invalidate": lambda a, n: scenario(a, n, expect_fail=True, honour_gl1_inv=False),
    "control/no-l2-invalidate": lambda a, n: scenario(a, n, expect_fail=True, honour_gl2_inv=False),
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
