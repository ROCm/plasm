#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""run950 and the BAREMETAL runtime against a model of the device; needs no GPU.

  test_run950.py RUN950 CLIENT

The BARs are sparse files. A thread plays the engines run950 talks to: the PSP ring, the SMU mailbox, the
RLC's safe mode, the GFXHUB's TLB flush, the dequeue of a queue and the AQL queue itself (it consumes packets
and completes signals, it runs no kernels). CLIENT is run950_client.asm linked with the runtime.
"""

import ctypes
import mmap
import os
import struct
import subprocess
import sys
import tempfile
import threading
import time
import unittest
from pathlib import Path

RUN950, CLIENT = (str(Path(p).resolve()) for p in sys.argv[1:3])
XCC = 8
NBIO, MP0, MP1 = 0xD20, 0x16000, 0x16000
GC0 = [0x2000 + 0x10000 * k for k in range(XCC)]
GC1 = [0xA000 + 0x10000 * k for k in range(XCC)]
MEMSIZE_MB = 0x47FF0
FB_BASE = 0x20000 << 24
WINDOW, UNCACHED = 8 << 30, 9 << 30
QUEUE = 0x10000000  # amd_queue_t in the uncached heap, behind the ring

LOADED = {  # registers of an XCC under amdgpu (segment 0, segment 1)
    0: {0x963: 0x1859, 0x820: 0x80603, 0x822: 0x80100007, 0x8D: 0, 0x105D: 0xF8},
    1: {0x4C00: 1, 0x4C49: 0x27103F, 0x2200: 0xE0000000},
}
UNLOADED = {
    0: {
        0x963: 0x1858,
        0x820: 0x80602,
        0x822: 0,
        0x8D: 0x503F0000,
        0x105D: 0xF8,
        0x961: 0x800000,
        0x962: 0x10FFFC0,
        0x95F: 0xFFFFFF,
    },
    1: {0x4C00: 0, 0x4C49: 0x27103C, 0x2200: 0xE0000000},
}


def discovery():
    """a binary with the IP table and the GC table that run950 reads"""
    ips = [(255, 0, [MP0]), (1, 0, [MP1]), (108, 0, [0, 0x14, NBIO])]
    ips += [(11, k, [GC0[k], GC1[k]]) for k in range(XCC)]
    die = struct.pack("<HH", 0, len(ips))
    for hw, inst, base in ips:
        die += struct.pack(f"<HBB4B{len(base)}I", hw, inst, len(base), 9, 5, 0, 0, *base)
    ip = struct.pack("<IHHIH", 0x53445049, 4, 0, 0, 1) + struct.pack("<HH", 0, 0x40 + 80) + bytes(60) + bytes(2)
    gc = struct.pack("<IHHI3I", 0x4347, 2, 0, 0, 4, 10, 1)
    head = (
        struct.pack("<IHHHH", 0x28211407, 1, 0, 0, 0)
        + struct.pack("<4H", 0x40, 0, 0, 0)
        + struct.pack("<4H", 0x800, 0, 0, 0)
    )
    b = bytearray(0x10000)
    for at, x in ((0, head), (0x40, ip), (0x40 + 80, die), (0x800, gc)):
        b[at : at + len(x)] = x
    return bytes(b)


def firmware(directory):
    def write(name, major, minor, header, body, fields):
        h = bytearray(header)
        struct.pack_into("<IIHHHHIII", h, 0, header + len(body), header, major, minor, 9, 5, 1, len(body), header)
        for at, v in fields.items():
            struct.pack_into("<I", h, at, v)
        (directory / name).write_bytes(bytes(h) + body)

    body = bytes(range(256)) * 32
    write("gc_9_5_0_mec.bin", 1, 0, 44, body, {36: 1024, 40: 16})
    parts = {116 + 16 * i: 256 for i in range(3)} | {120 + 16 * i: 172 + 256 * i for i in range(3)}
    write("gc_9_5_0_rlc.bin", 2, 2, 172, body, parts | {156: 512, 160: 1024, 164: 512, 168: 2048})


class Device(threading.Thread):
    def __init__(self, directory):
        super().__init__(daemon=True)
        self.dir = Path(directory)
        self.halt = self.psp_silent = self.queue_stuck = False
        self.psp_commands, self.smu_messages, self.packets, self.pages = [], [], 0, []
        with open(self.dir / "resource0", "wb") as f:
            f.truncate(512 << 30)
            f.seek((MEMSIZE_MB << 20) - 0x10000)
            f.write(discovery())
        os.link(self.dir / "resource0", self.dir / "resource0_wc")
        (self.dir / "resource2").write_bytes(bytes(8192))
        (self.dir / "resource5").write_bytes(bytes(2 << 20))
        self.reg = self.map("resource5", 0, 2 << 20, ctypes.c_uint32)
        self.bell = self.map("resource2", 0, 4096, ctypes.c_uint64)
        self.win = self.map("resource0", WINDOW, 8 << 20, ctypes.c_uint32)
        self.queue = self.map("resource0", UNCACHED, QUEUE + 0x20000, ctypes.c_uint64)
        r = self.reg
        r[NBIO + 0xC3], r[NBIO + 0x12D], r[NBIO + 0xC0] = MEMSIZE_MB, 0x1A000, 1
        r[MP0 + 0x91], r[MP0 + 0x80], r[MP1 + 0x29A] = 0x6F612038, 0x80C20000, 1
        for k in range(XCC):
            r[GC0[k] + 0x95C], r[GC0[k] + 0x957], r[GC0[k] + 0x958] = 0x20000, 0x76, 0x4800
        self.node = 6 * (0x4800 << 24)
        self.vram = FB_BASE + self.node
        self.set(LOADED)
        self.memory(1)

    def memory(self, halves):
        """NPS1 and SPX, or NPS2 and DPX"""
        self.reg[NBIO + 0x164] = 0x10 * halves
        self.partition(halves)

    def partition(self, n):
        for k in range(XCC):
            self.reg[GC1[k] + 0x5828] = XCC // n << 3 | k % (XCC // n)

    def map(self, name, offset, size, kind):
        with open(self.dir / name, "r+b") as f:
            m = mmap.mmap(f.fileno(), size, offset=offset)
        return (kind * (size // ctypes.sizeof(kind))).from_buffer(m)

    def set(self, state):
        self.reg[NBIO + 0xC0] = int(state is LOADED)
        for k in range(XCC):
            for off, v in state[0].items():
                self.reg[GC0[k] + off] = v
            for off, v in state[1].items():
                self.reg[GC1[k] + off] = v

    def run(self):
        r, wptr, rung = self.reg, 0, 0
        while not self.halt:
            if not r[MP0 + 0x80] >> 31 and not self.psp_silent:
                r[MP0 + 0x80] |= 1 << 31
            if r[MP0 + 0x83] != wptr:
                f = wptr
                wptr = r[MP0 + 0x83]
                self.psp(f)
            if not r[MP1 + 0x29A]:
                time.sleep(0.001)
                self.smu_messages.append(r[MP1 + 0x282])
                r[MP1 + 0x29A] = 1
            for k in range(XCC):
                if r[GC1[k] + 0x4C05] & 1:  # RLC_SAFE_MODE.CMD
                    r[GC1[k] + 0x4C05] &= ~1
                if r[GC0[k] + 0x883]:  # VM_INVALIDATE_ENG0_REQ
                    r[GC0[k] + 0x895] = 1
                if r[GC0[k] + 0x125D] and not self.queue_stuck:  # CP_HQD_DEQUEUE_REQUEST
                    r[GC0[k] + 0x1247] = 0
            end = self.queue[(QUEUE + 56) // 8]  # write_dispatch_id; the doorbell carries end - 1
            if self.bell[8] + 1 == end != rung and all(r[g + 0x1247] & 1 and not r[g + 0x8D] for g in GC0):
                if not self.queue_stuck:
                    self.aql(end)
                rung = end
            time.sleep(0.0001)

    def word(self, address):
        return (address - self.vram - WINDOW) // 4

    def psp(self, frame):
        if self.psp_silent:
            return
        w = self.win
        cmd, fence = (self.word(w[frame + i] | w[frame + i + 1] << 32) for i in (0, 3))
        code, data = w[cmd + 2], [w[cmd + 7 + i] for i in range(4)]
        if code == 6:  # LOAD_IP_FW: keep what the PSP would load
            at = self.word(data[0] | data[1] << 32)
            data = (data[3], bytes(memoryview(w).cast("B")[4 * at : 4 * at + data[2]]))
        if code == 0x27:  # SRIOV_SPATIAL_PART
            data = data[0]
            self.partition(data)
        self.psp_commands.append((code, data))
        w[cmd + 216] = 0
        w[fence] = w[frame + 5]

    def aql(self, end):
        q, base = self.queue, self.vram + UNCACHED
        if not self.pages:  # GiB of VRAM behind every page of the data heap, and the page's memory type
            pt = memoryview(self.win).cast("B").cast("Q")[0x400000 // 8 : 0x400000 // 8 + 64]
            self.pages = [((e & 0xFFFFFFFFF000) - self.node >> 30, e >> 57 & 3) for e in pt]
        while q[(QUEUE + 128) // 8] < end:
            p = 8 * (q[(QUEUE + 128) // 8] % (1 << 22))
            if (q[p] & 0xFF) == 3:  # barrier-AND
                q[(q[p + 7] - base) // 8 + 1] = 0
            self.packets += 1
            q[(QUEUE + 128) // 8] += 1


class Run950(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.dir = Path(self.tmp.name)
        self.dev = self.dir / "dev"
        self.dev.mkdir()
        firmware(self.dir)
        self.model = Device(self.dev)
        self.model.start()
        self.state = str(self.dir / "state")
        self.assertEqual(self.call("save", self.dev, self.state).returncode, 0)

    def tearDown(self):
        self.model.halt = True
        self.model.join()
        self.tmp.cleanup()

    def call(self, *args):
        return subprocess.run([RUN950, *map(str, args)], capture_output=True, text=True, timeout=60, check=False)

    def run_on(self, *command, seconds=20):
        self.before = bytes(self.model.reg)
        p = self.call("run", self.dev, self.state, self.dir, seconds, *command)
        self.log = p.stdout + p.stderr
        return p.returncode

    def changed(self):
        """registers that differ from before the run, without mailboxes and self-clearing triggers"""
        old = struct.unpack(f"<{2 << 18}I", self.before)
        skip = {MP0 + i for i in (0x80, 0x83, 0x85, 0x86, 0x87)} | {MP1 + i for i in (0x282, 0x292, 0x29A)}
        for k in range(XCC):
            skip |= {GC0[k] + i for i in (0x37B, 0x821, 0x883, 0x895, 0x8A7, 0x8A8, 0x1084, 0x126D)} | {GC1[k] + 0x4C05}
            skip |= {GC0[k] + i for i in range(0x1245, 0x1280)}  # the queue's own registers: next test
        return [hex(i) for i, v in enumerate(self.model.reg) if v != old[i] and i not in skip]

    def test_run(self):
        self.model.set(UNLOADED)
        self.assertEqual(self.run_on(CLIENT), 0, self.log)
        self.assertEqual(self.changed(), [], self.log)
        for g in GC0:
            self.assertEqual([self.model.reg[g + i] for i in (0x1245, 0x1247, 0x124D, 0x1254, 0x1256)], [0] * 5)
        codes = [c for c, _ in self.model.psp_commands]
        self.assertEqual(codes, [5] + [6] * 8 + [7])
        mec = (self.dir / "gc_9_5_0_mec.bin").read_bytes()[44:]
        rlc = (self.dir / "gc_9_5_0_rlc.bin").read_bytes()
        loaded = [d for c, d in self.model.psp_commands if c == 6]
        want = [(4, mec[:-64]), (5, mec[4096:4160]), (22, rlc[172:428]), (20, rlc[428:684]), (21, rlc[684:940])]
        want += [(26, rlc[1024:1536]), (48, rlc[2048:2560]), (8, rlc[172:])]
        self.assertEqual(loaded, want)
        self.assertEqual(self.model.smu_messages, [0x34])
        self.assertGreaterEqual(self.model.packets, 5)
        self.assertEqual(self.model.pages, [(16 + g, 1) for g in range(64)])

    def test_two_halves(self):
        self.model.set(UNLOADED)
        self.model.memory(2)
        self.assertEqual(self.run_on(CLIENT), 0, self.log)
        self.assertEqual(self.changed(), [], self.log)
        self.assertEqual(self.model.psp_commands[9:], [(0x27, 1), (0x27, 2), (7, [0] * 4)])
        near = [16, 144, 32, 160]
        self.assertEqual(self.model.pages, [(near[g // 16] + g % 16, 0) for g in range(64)])
        with open(self.dev / "resource0", "rb") as f:  # the client's marks: address, in both halves
            for offset, address in ((16 << 30, 0x1000000000), (144 << 30, 0x1400000000)):
                f.seek(offset)
                self.assertEqual(struct.unpack("<Q", f.read(8))[0], address)

    def test_not_spx(self):
        self.model.set(UNLOADED)
        self.model.partition(2)
        self.assertEqual(self.run_on(CLIENT), 4, self.log)
        self.assertEqual(self.changed(), [], self.log)

    def test_twice(self):
        self.model.set(UNLOADED)
        for _ in range(2):
            self.assertEqual(self.run_on(CLIENT), 0, self.log)

    def test_driver_loaded(self):
        self.assertEqual(self.run_on(CLIENT), 3)
        self.assertEqual(bytes(self.model.reg), self.before)

    def test_driver_bound(self):
        self.model.set(UNLOADED)
        (self.dev / "driver").mkdir()
        self.assertEqual(self.run_on(CLIENT), 3)
        self.assertEqual(bytes(self.model.reg), self.before)

    def test_psp_silent(self):
        self.model.set(UNLOADED)
        self.model.psp_silent = True
        self.assertEqual(self.run_on(CLIENT), 6)
        self.assertEqual(self.changed(), [], self.log)
        self.assertEqual(self.model.packets, 0)

    def test_command_fails(self):
        self.model.set(UNLOADED)
        self.assertEqual(self.run_on("false"), 5, self.log)
        self.assertEqual(self.changed(), [], self.log)

    def test_command_times_out(self):
        self.model.set(UNLOADED)
        self.assertEqual(self.run_on("sleep", "30", seconds=0.5), 5, self.log)
        self.assertEqual(self.changed(), [], self.log)

    def test_queue_stuck(self):
        self.model.set(UNLOADED)
        self.model.queue_stuck = True
        self.assertEqual(self.run_on(CLIENT), 6, self.log)
        self.assertEqual(self.changed(), [], self.log)

    def test_state_incomplete(self):
        self.model.set(UNLOADED)
        lines = Path(self.state).read_text().splitlines()
        Path(self.state).write_text("\n".join(lines[:-1]) + "\n")
        self.assertEqual(self.run_on(CLIENT), 1)
        self.assertEqual(bytes(self.model.reg), self.before)


if __name__ == "__main__":
    unittest.main(argv=sys.argv[:1], verbosity=2)
