# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""CPU-only comparisons with the assembly loader and the two gfx1201 backends."""

import ctypes as ct
import itertools
import os
import random
import resource
import struct
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import patch

from replay import HS, LLVM, PLASM, ROOT, assemble, compare, fields, link, predict

RUNTIME = Path("arch/gfx1201/runtime")
KERNELS = Path("arch/gfx1201/tests/hotswap")
sys.path[:0] = [str(ROOT / p) for p in ("hotswap/tests", "baremetal/tests", KERNELS, "toolchain/verify")]
import efi_stack
import hs_sim
import test_hotswap_bm as bm
import test_hotswap_core as core
import x86_call_clobber as x86
from test_hotswap_core import kbundle as kb
from x86_stack import Unwind, check_frames

OBJDUMP = str(LLVM / "llvm-objdump")


def fixtures(folder, target, queue, *, real, fixed=256, dynamic=0):
    """Use the verifier itself for every positive receipt, including the mock backend."""
    images = {}
    for gen in range(4 if real else 2):
        if real:
            sym = f"k_hs_gen{gen}"
            src = ROOT / KERNELS / f"{sym}.s"
        else:
            sym = "k_tiny"
            src = core.tiny_kernel(target, lds=fixed * gen)
        path = folder / f"k_hs_gen{gen}"
        desc, code = core.assemble(target, src, sym, path.with_suffix(".o"))
        image = kb.pack_bundle(
            target,
            desc,
            code,
            OBJDUMP,
            golden=gen == 0,
            generation=gen,
            slot=kb.KB_SLOT_ANY,
            contract=core.CONTRACT,
            queue=queue,
            name=sym,
            wg_size=(256, 64, 128, 64)[gen],
            grid_shr=2 if gen == 2 else 0,
            lds_dyn_max=8192 if gen == 3 else dynamic if gen == 1 else 0,
        )
        proof = kb.issue_receipt(image, OBJDUMP, target.name, queue=queue)
        path.with_suffix(".kbn").write_bytes(image)
        path.with_suffix(".rcpt").write_bytes(proof)
        images[gen] = image, proof
    return images


def registry_steps(seed, generations):
    """Choose requests independently of both the model and the assembly."""
    rng = random.Random(seed)
    steps = []
    for lap in range(3):
        # Recycle every cell at a known point so even the randomly chosen
        # commits carry the handle for this installation of the image.
        for cell in range(4):
            gen = rng.randrange(1, generations)
            steps.append(f"stage {cell} {cell % 2} {gen} ok")
        for _ in range(64):
            cell = rng.randrange(4)
            slot = cell % 2
            result = rng.choice(["ok", "ok", "cache", "timeout", "stream"])
            op = rng.choice(["commit", "commit", "dispatch", "dispatch", "rollback", "emergency", "quiesce"])
            if op == "commit":
                steps.append(fields(op, slot, cell, 4 * lap + cell + 1, result))
            elif op == "dispatch":
                n = rng.choice([0, 1, 1028, 2**32 - 1, rng.randrange(1, 2**24)])
                steps.append(fields(op, slot, n, rng.choice([0, 0, 0, 1, 256, 8192])))
            elif op == "rollback":
                steps.append(fields(op, slot, result))
            elif op == "emergency":
                steps.append(fields(op, result))
            else:
                steps.append(fields(op, rng.choice(["ok", "cache", "timeout"])))
        steps.append("emergency ok")
        steps.extend(f"release {i} {4 * lap + i + 1}" for i in range(4))
    return steps


class HotSwap(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        tmp = tempfile.TemporaryDirectory()
        cls.addClassCleanup(tmp.cleanup)
        cls.folder = Path(tmp.name)
        build = cls.folder / "build"
        build.mkdir()
        cls.images = fixtures(build, kb.TARGETS["gfx1201"], kb.PM4, real=True)
        with patch.object(core, "BUILD", cls.folder):
            cls.lib = core.build_lib("mock", ("-DHS_TEST_HOOKS", "-DHS_TEST_PERMITS"), managed=True)
        cls.lib.hsm_init.argtypes = [ct.c_void_p] * 2 + [ct.c_uint64] * 3
        cls.lib.hsm_step.argtypes = [ct.c_void_p] * 3
        cls.lib.hsm_init.restype = cls.lib.hsm_step.restype = ct.c_int64

    def controller(self, policy=3, images=None):
        fx = core.Fixture(self.lib, backend="hs_mock_backend_full", nslots=2, cells=4, policy=policy)
        fx.zero_counters()
        self.assertEqual(fx.init(), 0)
        for slot in (0, 1):
            self.assertGreater(fx.golden_add(slot, *(images or self.images)[0]), 0)
        self.assertEqual(fx.seal(), 0)
        extra = 16 if hasattr(self.lib, "hsm_plan_init") else 0
        manager = ct.create_string_buffer(72 + 4 * self.lib.L["HS_CELL_CAP"] + extra)
        ct.memset(manager, 0xA5, len(manager))
        rc = self.lib.hsm_init(manager, fx.ctx_p, 1, 2, 3)
        self.assertEqual(rc, 0 if policy == 3 else self.lib.L["HS_E_STATE"])
        return fx, manager

    def permit(self, fx, cell, serial, seq, slot):
        subject = [1, 2, slot, core.CONTRACT, fx.cell_va(cell), serial, fx.entry(slot)["va"], seq, 3]
        return self.evidence(subject)

    def evidence(self, subject):
        ctl = (ct.c_uint64 * 74)(0, 0, 0, 10, 4, 5, 1, 0, 4)
        for i in range(5):
            offset = 9 + 13 * i
            ctl[offset : offset + 13] = [*subject, 1, 11, i, 1]
        return ctl

    def call_managed(self, fx, manager, command, slots):
        op, *args = command.split()
        names = [
            "begin",
            "enqueue",
            "close",
            "finish",
            "stage",
            "release",
            "promote",
            "rollback",
            "emergency",
            "recover",
        ]
        req = (ct.c_uint64 * 11)(names.index(op) + 1, 1)
        ctl = (ct.c_uint64 * 74)()
        fx.reset_mock()
        if args[-1] in ("timeout", "cache", "stream"):
            fx.fail({"timeout": "drain", "cache": "icache", "stream": "rebind"}[args[-1]])
        if op == "stage":
            cell, slot, gen = map(int, args[:3])
            image, receipt = self.images[gen]
            req[5], req[8], req[9] = slot, fx.buf(image), len(image)
            ctl[0], ctl[1] = fx.buf(receipt), 6400 if gen == 3 else 0
        elif op == "release":
            req[6:8] = list(map(int, args))
        elif op == "promote":
            cell, serial, seq = map(int, args[:3])
            req[6:8] = [cell, serial]
            ctl = self.permit(fx, cell, serial, seq, slots[cell])
        elif op == "rollback":
            req[5] = int(args[0])
        elif op == "begin":
            req[2] = int(args[0])
            if hasattr(self.lib, "hsm_plan_step"):
                ctl[0] = fx.buf(struct.pack("<5Q", 2, 0, 0x1234000, 256, 0))
                ctl[1] = 1
        elif op == "recover":
            ctl[2] = int(args[1])
            if not int(args[0]):
                fx.fail("drain")
        elif op in ("enqueue", "close", "finish"):
            req[2:5] = list(map(int, args[:3]))
            if op == "enqueue":
                req[5], req[9], req[10] = map(int, args[3:6])
                req[8] = 0x1234000
                if args[6] == "0":
                    fx.fail("enqueue")
            if op == "finish" and args[3] == "0":
                fx.fail("sync")
        rc = self.lib.hsm_step(manager, req, ctl)
        calls = [name for name, _ in fx.log()]
        if rc == 0:
            status = {"finish": "success", "close": "closed", "recover": "recovered"}.get(op, "ok")
            if op == "stage":
                self.assertEqual(req[6], cell)
                slots[cell] = slot
            if op == "begin":
                status = fields("opened", req[3])
                self.assertEqual(req[4], fx.q(self.lib.L["HSX_EPOCH_SEQ"]))
            if op == "enqueue":
                self.assertEqual(calls[-1], "enqueue")
                self.assertEqual(fx.last()[1], req[8])
                status = fields("packet", fx.last_record()["generation"], int("icache" in calls))
        else:
            status = {
                -2: "denied",
                -4: "denied",
                -23: "waiting" if op == "finish" else "denied" if op == "recover" else "drain",
                -24: "icache",
                -25: "rebind",
                -27: "busy",
                -28: "failed",
                -29: "pending",
                -30: "lost",
            }[rc]
        if status == "denied" and op != "recover":
            self.assertEqual(calls, [], command)
        epoch = ct.c_uint64.from_address(fx.active() + self.lib.L["HST_EPOCH"]).value
        states = "FSARD"
        return fields(
            status,
            fx.q(self.lib.L["HSX_EPOCH_SEQ"]),
            epoch,
            fx.entry(0)["generation"],
            fx.entry(1)["generation"],
            "".join(states[fx.cell_state(i)] for i in range(4)),
        )

    def test_controller_admission(self):
        for session, config, policy in [(0, 2, 3), (1, 0, 3), (1, 2, 0)]:
            fx, manager = self.controller()
            before = bytes(manager)
            self.assertEqual(self.lib.hsm_init(manager, fx.ctx_p, session, config, policy), -2)
            self.assertEqual(bytes(manager), before)
        pinned = self.lib.L["KB_RULESET_HASH"] % (1 << 64)
        for name, value in [
            ("HSX_RULESET", 0),
            ("HSX_RULESET", pinned ^ 1),
            ("HSX_RULESET", pinned ^ (1 << 63)),
            ("HSX_EPOCH_SEQ", 2),
            ("HSX_STAT_STAGES", 1),
        ]:
            fx, manager = self.controller()
            ct.c_uint64.from_address(fx.ctx_p + self.lib.L[name]).value = value
            ct.memset(manager, 0xA5, len(manager))
            before = bytes(manager)
            self.assertEqual(self.lib.hsm_init(manager, fx.ctx_p, 1, 2, 3), -2, (name, value))
            self.assertEqual(bytes(manager), before, (name, value))
        fx, manager = self.controller()
        # Isolate the state check from the other post-seal invariants.
        ct.c_uint32.from_address(fx.ctx_p + self.lib.L["HSX_STATE"]).value = 1
        self.assertEqual(self.lib.hsm_init(manager, fx.ctx_p, 1, 2, 3), -2)
        fx, manager = self.controller()
        gate = ct.c_uint32.from_buffer(manager, 56)
        gate.value = 1
        before = bytes(manager)
        self.assertEqual(self.lib.hsm_step(manager, (ct.c_uint64 * 11)(1, 1), None), -27)
        self.assertEqual(bytes(manager), before)
        for gen, maximum in ((1, 256), (3, 8192)):
            fx, manager = self.controller()
            image, receipt = self.images[gen]
            req = (ct.c_uint64 * 11)(5, 1, 0, 0, 0, 0, 0, 0, fx.buf(image), len(image))
            ctl = (ct.c_uint64 * 74)(fx.buf(receipt), maximum)
            fx.reset_mock()
            for size, minimum in [(len(image), 2**32), (len(image), maximum + 1), (128, 0)]:
                req[9], ctl[1] = size, minimum
                self.assertEqual(self.lib.hsm_step(manager, req, ctl), -2)
                self.assertEqual(fx.q(self.lib.L["HSX_STAT_STAGES"]), 0)
                self.assertEqual(fx.log(), [])
            start = req[8]
            rejects = fx.q(self.lib.L["HSX_STAT_REJECTS"])
            for data, size in [(0, len(image)), (2**64 - 256, 256), (start, 255)]:
                # A missing guard may fault on the first header read. Keep
                # each invalid range in its own process and observe the exit.
                pid = os.fork()
                if pid == 0:
                    resource.setrlimit(resource.RLIMIT_CORE, (0, 0))
                    req[8], req[9], ctl[1] = data, size, 0
                    rc = self.lib.hsm_step(manager, req, ctl)
                    untouched = fx.q(self.lib.L["HSX_STAT_REJECTS"]) == rejects
                    untouched &= fx.q(self.lib.L["HSX_STAT_STAGES"]) == 0 and not fx.log()
                    os._exit(0 if rc == -2 and untouched else 1)
                self.assertEqual(os.waitstatus_to_exitcode(os.waitpid(pid, 0)[1]), 0, (data, size))
            req[9], ctl[1] = len(image), maximum
            self.assertEqual(self.lib.hsm_step(manager, req, None), -2)
            self.assertEqual(fx.q(self.lib.L["HSX_STAT_REJECTS"]), rejects)
            self.assertEqual(self.lib.hsm_step(manager, req, ctl), 0)
            self.assertEqual(req[7], 1)

    def test_manager_ranges(self):
        # Reject before narrowing a slot or dereferencing a cell. Include
        # in-range empty records to distinguish the checks from the bounds.
        for cell in (0, 4, 2**32):
            fx, manager = self.controller()
            req = (ct.c_uint64 * 11)(6, 1, 0, 0, 0, 0, cell, 0)
            self.assertEqual(self.lib.hsm_step(manager, req, None), -2)
        for slot in (2, 2**32):
            fx, manager = self.controller()
            self.assertEqual(self.lib.hsm_step(manager, (ct.c_uint64 * 11)(8, 1, 0, 0, 0, slot), None), -2)
        for bad in ("slot", "entry", "sequence", "count", "lds"):
            fx, manager = self.controller()
            self.call_managed(fx, manager, "begin 7", {})
            req = (ct.c_uint64 * 11)(2, 1, 7, 1, 1, 0, 0, 0, 0x1234000, 1024)
            if bad == "slot":
                # The allocated table is larger than nslots. Poison the first
                # unused record so only the logical bound prevents a drain.
                req[5] = 2
                base = fx.entry(0)["ptr"]
                size = self.lib.L["HSE_BYTES"]
                ct.memmove(base + 2 * size, base, size)
            elif bad == "entry":
                ct.c_uint64.from_address(fx.entry(0)["ptr"]).value = 0
            elif bad == "sequence":
                ct.c_uint64.from_buffer(manager, 48).value += 1
            else:
                req[{"count": 9, "lds": 10}[bad]] += 2**32
            fx.reset_mock()
            self.assertEqual(self.lib.hsm_step(manager, req, None), -2 if bad == "sequence" else -30, bad)
            self.assertEqual(fx.log(), [], bad)

    def test_managed_assembly(self):
        for history in [
            "begin 7 | close 7 1 1 | finish 7 1 1 1 | begin 7 | enqueue 7 1 1 0 256 0 1 | enqueue 7 2 2 0 256 0 1 | close 7 2 1 | enqueue 7 2 1 0 256 0 1 | finish 7 2 1 1",
            "begin 7 | enqueue 7 1 1 0 256 0 1 | enqueue 7 1 1 0 256 0 0 | close 7 1 1 | finish 7 1 1 1",
            "recover 1 1 | stage 0 0 1 ok | begin 7 | enqueue 7 1 1 0 256 0 1 | close 7 1 1 | finish 7 1 1 1 | promote 0 1 1 ok | promote 0 1 2 ok | begin 7 | enqueue 7 2 2 0 128 0 1",
            "stage 0 0 1 ok | stage 1 0 1 ok | stage 2 0 1 ok | stage 3 0 1 ok | stage 0 0 1 ok",
            "stage 0 0 1 ok | stage 1 1 2 ok | promote 0 1 1 ok | begin 7 | enqueue 7 1 2 0 1028 0 1 | promote 1 2 2 ok | enqueue 7 1 2 1 1024 0 1 | close 7 1 2 | finish 7 1 2 0 | finish 7 1 2 1 | promote 1 2 2 ok | rollback 0 ok | release 0 1",
            "begin 8 | enqueue 9 1 1 0 256 0 1 | enqueue 8 1 1 0 256 0 0 | enqueue 8 1 1 0 256 0 1 | close 8 1 1 | finish 8 1 1 1 | begin 8 | enqueue 8 2 1 0 256 0 1 | finish 8 2 1 1 | close 8 2 1 | finish 8 2 1 1",
            "stage 0 0 3 ok | promote 0 1 1 ok | begin 7 | enqueue 7 1 2 0 1028 0 1 | close 7 1 2 | finish 7 1 2 1 | begin 7 | enqueue 7 2 2 0 1028 8192 1 | emergency timeout | finish 7 2 2 1 | begin 7 | recover 0 1 | recover 1 0 | recover 1 1 | release 0 1",
            "stage 0 0 1 ok | promote 0 1 1 stream | begin 9 | recover 1 1 | promote 0 1 1 ok | rollback 0 stream | recover 1 1 | begin 9 | enqueue 9 1 2 0 128 0 1 | emergency ok | recover 1 1 | begin 9 | enqueue 9 2 3 0 128 0 1",
            "stage 0 0 1 ok | release 0 1 | stage 1 0 1 ok | stage 2 0 1 ok | stage 3 0 1 ok | stage 0 0 1 ok | release 0 1 | promote 0 1 1 ok | promote 0 5 1 ok | rollback 0 ok | promote 0 5 1 ok",
        ]:
            fx, manager = self.controller()
            slots = {}
            seen = [self.call_managed(fx, manager, op, slots) for op in history.split(" | ")]
            compare(HS, [("batch gfx1201 pm4 | " + history, " | ".join(seen))])
            self.assertEqual(fx.stale(), 0)

    def test_managed_interleavings(self):
        cases = []
        for seed in range(24):
            fx, manager = self.controller()
            slots = {}
            rng = random.Random(seed)
            history = ["stage 0 0 1 ok", "stage 1 1 2 ok"]
            for batch in range(1, 9):
                owner = rng.randrange(1, 4)
                token = fields(owner, batch, 1)
                stale = fields(owner, batch - 1, 1)
                history.extend([fields("begin", owner), fields("begin", owner + 1), fields("close", stale)])
                for _ in range(rng.randrange(1, 6)):
                    used = rng.choice([token, token, token, stale])
                    if rng.randrange(3) == 0:
                        history.append(fields("promote", 0, 1, 1, "ok"))
                    history.append(fields("enqueue", used, rng.randrange(2), 256, 0, rng.randrange(2)))
                history.extend([fields("close", token), fields("finish", stale, 1)])
                if rng.randrange(2):
                    history.append(fields("finish", token, 0))
                history.append(fields("finish", token, 1))
            observed = [self.call_managed(fx, manager, op, slots) for op in history]
            self.assertEqual(fx.stale(), 0)
            cases.append(("batch gfx1201 pm4 | " + " | ".join(history), " | ".join(observed)))
        compare(HS, cases)

    def test_duration_threshold(self):
        faster = self.lib.hsm_faster
        faster.argtypes = [ct.c_uint64] * 2
        faster.restype = ct.c_uint64
        cases = []
        for base in (0, 1, 99, 100, 101, 10**9, 2**63, 2**64 - 1):
            threshold = 98 * base // 100
            for sample in (0, 1, max(0, threshold - 1), threshold, threshold + 1, 2**64 - 1):
                result = faster(sample, base)
                self.assertIn(result, (0, 1))
                cases.append((fields("faster", sample, base), "ok" if result else "refused"))
        compare(PLASM, cases)

    def bind_planned(self, lib):
        # The planned manager has two more words. An old unplanned object
        # must fail to link, even when its caller ignores the new arguments.
        self.assertFalse(hasattr(lib, "hsm_init"))
        self.assertFalse(hasattr(lib, "hsm_step"))
        lib.hsm_init = lib.hsm_plan_init
        lib.hsm_step = lib.hsm_plan_step
        lib.hsm_init.argtypes = self.lib.hsm_init.argtypes
        lib.hsm_step.argtypes = self.lib.hsm_step.argtypes
        lib.hsm_init.restype = lib.hsm_step.restype = ct.c_int64

    def test_scheduled_batches(self):
        with patch.object(core, "BUILD", self.folder):
            lib = core.build_lib("planned", ("-DHS_TEST_HOOKS",), managed=True)
        self.bind_planned(lib)
        with patch.object(self, "lib", lib):
            fx, manager = self.controller()

        def schedule(address, size):
            return (ct.c_uint64 * 2)(address, size)

        # Header checks precede ticket allocation. The length product and
        # its addition to the start must both fit without wrapping.
        for header in (None, schedule(0, 1), schedule(8, 0), schedule(8, 2**64 // 40 + 1), schedule(2**64 - 40, 1)):
            request = (ct.c_uint64 * 11)(1, 1, 7)
            before = bytes(manager), bytes(request)
            self.assertEqual(lib.hsm_step(manager, request, header), -2)
            self.assertEqual(before, (bytes(manager), bytes(request)))

        cases = []
        first = (2, 0, 0x1234000, 256, 0)
        second = (2, 1, 0x1235000, 512, 0)

        def run(plan, actual, lost=None):
            data = b"".join(struct.pack("<5Q", *row) for row in plan)
            rows = fx.buf(data)
            req = (ct.c_uint64 * 11)(1, 1, 7)
            self.assertEqual(lib.hsm_step(manager, req, schedule(rows, len(plan))), 0)
            accepted = 0
            failed = False
            # Stale tokens do not advance or poison this batch.
            req[0] = 2
            req[3] -= 1
            self.assertEqual(lib.hsm_step(manager, req, None), -2)
            req[3] += 1
            trace = [fields("scheduled-batch", len(plan)), *(fields(*row) for row in plan)]
            for i, row in enumerate(actual):
                req[0], req[5], req[8], req[9], req[10] = row
                fx.reset_mock()
                if i == lost:
                    fx.fail("enqueue")
                rc = lib.hsm_step(manager, req, None)
                calls = [name for name, _ in fx.log()]
                trace.append(fields(int(i != lost), *row))
                if failed or i >= len(plan) or plan[i] != row:
                    self.assertEqual(calls, [])
                    failed = True
                else:
                    self.assertEqual(calls[-1], "enqueue")
                    failed = i == lost
                    if not failed:
                        accepted += 1
                        self.assertEqual(fx.last()[1], row[2])
                self.assertEqual(rc, -30 if failed else 0, (plan, actual, i))
                self.assertEqual(
                    struct.unpack_from("<QQ", manager, len(manager) - 16), (rows + 40 * accepted, rows + len(data))
                )
            req[0] = 3
            self.assertEqual(lib.hsm_step(manager, req, None), 0)
            req[0] = 4
            if accepted:
                fx.reset_mock()
                fx.fail("sync")
                self.assertEqual(lib.hsm_step(manager, req, None), -23)
            fx.reset_mock()
            status = lib.hsm_step(manager, req, None)
            self.assertIn(status, (0, -28))
            self.assertEqual(status == 0, not failed and accepted == len(plan))
            self.assertEqual(ct.string_at(rows, len(data)), data)
            cases.append((" | ".join(trace), "success" if status == 0 else "failed"))

        for size in range(5):
            for actual in itertools.product((first, second), repeat=size):
                run([first, second], actual)
        for delta in (1, 2**32):
            for field in range(1, 5):
                wrong = list(second)
                wrong[field] += delta
                run([first, second], [first, tuple(wrong), second])
                # Isolate the schedule check. When only the expected row
                # differs, a missing comparison would send a valid request.
                run([first, tuple(wrong)], [first, second])
        # HM_COPY is another submission kind. It cannot stand in for
        # HM_ENQUEUE and an invalid argument pointer must not be loaded.
        run([first], [(11, *first[1:])])
        run([(11, *first[1:])], [first])
        for fault in (0, 1):
            run([first, second], [first, second], fault)
        run([first] * 257, [first] * 257)
        compare(HS, cases)

    def test_restricted_history(self):
        # Compare the default controller with the model before and after
        # every emergency outcome, including repeated recovery claims.
        cases = []
        for registry in ((), ("-DHS_GOLDEN_ONLY",)):
            with patch.object(core, "BUILD", self.folder):
                lib = core.build_lib("stop" + str(len(registry)), ("-DHS_TEST_HOOKS", *registry), managed=True)
            self.bind_planned(lib)
            with patch.object(self, "lib", lib):
                for outcome in ("ok", "timeout", "cache", "stream"):
                    fx, manager = self.controller()
                    slots = {}
                    history = [
                        "recover 1 1",
                        "stage 0 0 1 ok",
                        "promote 0 1 1 ok",
                        "begin 7",
                        "enqueue 7 1 1 0 256 0 1",
                        "emergency " + outcome,
                        "recover 0 1",
                        "recover 1 0",
                        "recover 1 1",
                        "begin 7",
                        "enqueue 7 1 1 0 256 0 1",
                        "close 7 1 1",
                        "finish 7 1 1 1",
                        "promote 0 1 2 ok",
                        "release 0 1",
                        "rollback 0 ok",
                        "stage 1 1 2 ok",
                        "emergency ok",
                        "recover 1 1",
                        "begin 8",
                    ]
                    seen = []
                    for op in history:
                        seen.append(self.call_managed(fx, manager, op, slots))
                        if op.startswith("recover"):
                            self.assertEqual(fx.log(), [], (registry, outcome, op))
                            self.assertTrue(seen[-1].startswith("denied "), (registry, outcome, op))
                    self.assertEqual(fx.stale(), 0)
                    cases.append(("restricted gfx1201 pm4 | " + " | ".join(history), " | ".join(seen)))
        compare(HS, cases)

    def test_untrusted_permit(self):
        # Use the same well-formed records accepted by the conformance
        # fixture. The default controller must fail even without the
        # second line of defense in the golden-only registry.
        for registry in ((), ("-DHS_GOLDEN_ONLY",)):
            with patch.object(core, "BUILD", self.folder):
                lib = core.build_lib("denied" + str(len(registry)), ("-DHS_TEST_HOOKS", *registry), managed=True)
            self.bind_planned(lib)
            with patch.object(self, "lib", lib):
                fx, manager = self.controller()
                self.call_managed(fx, manager, "stage 0 0 1 ok", {})
                permit = self.permit(fx, 0, 1, 1, 0)
                req = (ct.c_uint64 * 11)(7, 1, 0, 0, 0, 0, 0, 1)
                fx.reset_mock()
                self.assertEqual(lib.hsm_step(manager, req, permit), -2)
                if registry:
                    self.assertEqual(lib.hs_commit(fx.ctx_p, 0, fx.cell_va(0)), -2)
                self.assertEqual(fx.log(), [])
                self.assertEqual(fx.entry(0)["generation"], 0)

    def test_managed_permit(self):
        self.controller(policy=1)
        fx, manager = self.controller()
        slots = {}
        self.call_managed(fx, manager, "stage 0 0 1 ok", slots)
        req = (ct.c_uint64 * 11)(7, 1, 0, 0, 0, 0, 0, 1)
        permit = self.permit(fx, 0, 1, 1, 0)
        fx.reset_mock()
        # Corrupt each binding of the permit and all four authenticated reports.
        for i in range(9, len(permit)):
            bad = type(permit)(*permit)
            bad[i] ^= 1
            self.assertEqual(self.lib.hsm_step(manager, req, bad), -2, i)
        for i, value in [(3, 11), (4, 5), (5, 4), (6, 0), (7, 1), (8, 3), (8, 5)]:
            bad = type(permit)(*permit)
            bad[i] = value
            self.assertEqual(self.lib.hsm_step(manager, req, bad), -2, i)
        req[1] = 2
        self.assertEqual(self.lib.hsm_step(manager, req, permit), -2)
        req[1] = 1
        self.assertEqual(fx.log(), [])
        self.assertEqual(self.lib.hsm_step(manager, req, permit), 0)
        self.assertEqual(fx.entry(0)["generation"], 1)
        self.assertEqual(self.lib.hsm_step(manager, req, permit), -2)
        self.call_managed(fx, manager, "rollback 0 ok", slots)
        self.assertEqual(self.lib.hsm_step(manager, req, permit), -2)
        self.assertEqual(fx.entry(0)["generation"], 0)

    def test_session_exhaustion(self):
        fx, manager = self.controller()
        self.call_managed(fx, manager, "stage 0 0 1 ok", {})
        top = 2**64 - 1
        for name in ("HSX_STAT_STAGES", "HSX_EPOCH_SEQ"):
            ct.c_uint64.from_address(fx.ctx_p + self.lib.L[name]).value = top
        self.assertEqual(fx.stage_add(0, *self.images[1]), -2)
        self.assertEqual(fx.commit(0, fx.cell_va(0)), -2)
        self.assertEqual(self.lib.hs_rollback_all(fx.ctx_p), 0)
        self.assertEqual(fx.q(self.lib.L["HSX_EPOCH_SEQ"]), top)
        self.assertEqual(fx.active(), fx.table("HSX_TBL_GOLDEN"))
        ct.c_uint64.from_buffer(manager, 32).value = top
        self.assertEqual(self.lib.hsm_step(manager, (ct.c_uint64 * 11)(1, 1), None), -2)

    def test_receipt_ruleset(self):
        pinned = self.lib.L["KB_RULESET_HASH"] % (1 << 64)
        for gen, (_, receipt) in self.images.items():
            _, _, issued, _ = kb.RECEIPT_STRUCT.unpack(receipt)
            self.assertEqual(
                issued,
                pinned,
                f"generation {gen}, kbundle.py issued {issued:#018x} but kbundle.inc pins KB_RULESET_HASH {pinned:#018x}",
            )

    def mock_trace(self, header, images, backend, steps):
        lib, layout = self.lib, self.lib.L
        fx = core.Fixture(lib, backend=backend, cells=4, nslots=2)
        fx.zero_counters()
        self.assertEqual(fx.init(), 0)
        for slot in (0, 1):
            self.assertGreater(fx.golden_add(slot, *images[0]), 0)
        self.assertEqual(fx.seal(), 0)
        statuses = {
            0: "ok",
            layout["HS_E_BADIMAGE"]: "denied",
            layout["HS_E_SLOT"]: "denied",
            **{layout[f"HS_E_{s}"]: s.lower() for s in ("BUSY", "DRAIN", "ICACHE", "REBIND", "PENDING")},
        }

        def response(code):
            return statuses.get(code, f"unexpected({code})")

        states = {layout[f"HSC_{s}"]: s[0] for s in ("FREE", "STAGED", "ACTIVE", "RETIRED", "DRAINING")}
        tables = [fx.table(f"HSX_TBL_{t}") for t in ("GOLDEN", "A", "B")]
        seen = []
        for line in steps:
            op, *args = line.split()
            fx.reset_mock()
            old = fx.active()
            if args[-1] in ("timeout", "cache", "stream"):
                fx.fail({"timeout": "drain", "cache": "icache", "stream": "rebind"}[args[-1]])
            if op == "stage":
                cell, slot, gen, evidence = args
                image, receipt = images[int(gen)]
                if evidence == "changed":
                    self.assertEqual(fx.stage_add(int(slot), image, images[0][1]), layout["HS_E_UNVERIFIED"])
                    status = "denied"
                else:
                    self.assertEqual(fx.stage_add(int(slot), image, receipt), fx.cell_va(int(cell)))
                    self.assertEqual(fx.stage_mem(int(cell), len(image)), image)
                    status = "ok"
            elif op == "dispatch":
                slot, n, lds = map(int, args)
                if header.startswith("raw-copy "):
                    ka = fx.buf(struct.pack("<QQI4x", 4096, 2**32, n))
                    code = fx.enqueue(slot, n, lds=lds, kernarg=ka)
                    self.assertEqual((code, fx.last()[1], fx.last()[4]), (0, ka, 1))
                else:
                    code = fx.enqueue(slot, n, lds=lds)
                if code == 0:
                    record = fx.last_record()
                    status = fields("packet", record["generation"], record["wg"], *fx.last()[2:4])
                elif code in (layout["HS_E_LDS"], layout["HS_E_LAUNCH"]):
                    status = "denied"
                else:
                    status = response(code)
            elif op == "commit":
                status = response(fx.commit(int(args[0]), fx.cell_va(int(args[1]))))
            elif op == "rollback":
                status = response(lib.hs_rollback(fx.ctx_p, int(args[0])))
            elif op == "emergency":
                status = response(lib.hs_rollback_all(fx.ctx_p))
            elif op == "quiesce":
                status = response(lib.hs_quiesce(fx.ctx_p))
            elif op == "release":
                status = response(fx.release(fx.cell_va(int(args[0]))))
            else:
                self.fail(line)
            log = fx.log()
            calls = [call for call, _ in log]
            self.assertEqual(calls.count("enqueue"), int(status.startswith("packet ")), line)
            if op in ("commit", "release") and status == "denied":
                self.assertEqual((fx.active(), calls), (old, []), line)
            if op == "emergency":
                self.assertEqual("rebind" in calls, backend == "hs_mock_backend_full" and old != tables[0], line)
            for call, table in log:
                if call == "drain":
                    self.assertEqual(table, tables[0] if op == "emergency" else old, line)
            self.assertIn(fx.active(), tables)
            epoch = ct.c_uint64.from_address(fx.active() + layout["HST_EPOCH"]).value
            entries = [fx.entry(i) for i in (0, 1)]
            self.assertTrue(all(entries), line)
            gens = [entry["generation"] for entry in entries]
            cells = "".join(states[fx.cell_state(i)] for i in range(4))
            seen.append(fields(status, fx.q(layout["HSX_EPOCH_SEQ"]), epoch, *gens, cells))
        compare(HS, [(" | ".join([header, *steps]), " | ".join(seen))])
        self.assertEqual(lib.hs_sync(fx.ctx_p), 0)
        # The mock's mid-sequence counter assumes every drain succeeds.
        for name in ("hs_mock_stale", "hs_mock_overlap", "hs_mock_unproved"):
            self.assertEqual(fx.counter(name), 0, name)

    def random_histories(self, header, images, backend):
        # No cell reuse here. A raw address cannot distinguish installations
        # once another image has been staged in the same cell.
        self.mock_trace(
            header,
            images,
            backend,
            [
                "stage 0 0 1 ok",
                "stage 1 1 1 ok",
                "commit 1 0 1 ok",  # wrong slot, staged
                "commit 0 0 1 ok",
                "commit 1 0 1 timeout",  # active, must not even try to drain
                "commit 2 1 2 ok",  # past the two configured slots
                "rollback 0 ok",
                "commit 1 0 1 ok",  # retired, still bound to slot zero
                "release 0 1",
                "commit 0 0 1 ok",  # released
                "release 0 1",
                "release 1 2",
                "commit 1 1 2 ok",
            ],
        )
        for seed in range(8):
            with self.subTest(backend=backend, seed=seed):
                self.mock_trace(header, images, backend, registry_steps(seed, len(images)))

    def test_raw_refusals(self):
        target = kb.TARGETS["gfx1201"]

        def verified(body, *, golden=False):
            src = core.tiny_kernel(target, body=body)
            desc, code = core.assemble(target, src, "k_tiny", self.folder / "guard.o")
            blob = kb.pack_bundle(
                target,
                desc,
                code,
                OBJDUMP,
                golden=golden,
                generation=0 if golden else 1,
                slot=kb.KB_SLOT_ANY,
                contract=core.CONTRACT,
                queue=kb.PM4,
                wg_size=64,
                grid_mul=2,
                name="k_tiny",
            )
            return blob, kb.issue_receipt(blob, OBJDUMP, target.name, queue=kb.PM4)

        # Unlike the two populated slots in the model fixture, slot one
        # here is configured but empty. Slot two is outside the registry.
        fx = core.Fixture(self.lib, nslots=2, cells=4, cell_bytes=2 * core.PAGE)
        layout = fx.L
        self.assertEqual(fx.init(), 0)
        golden = fx.golden_add(0, *verified("s_nop 0", golden=True))
        self.assertGreater(golden, 0)
        self.assertEqual(fx.seal(), 0)
        old = fx.active()
        fx.reset_mock()
        candidate = verified("s_nop 0")
        self.assertEqual(fx.stage_add(1, *candidate), layout["HS_E_SLOT"])
        self.assertEqual(fx.commit(1, golden), layout["HS_E_SLOT"])
        # A missing empty-slot check should fail the assertion, not divide
        # by zero when it reaches the uninitialized workgroup width.
        empty = old + layout["HST_ENTRIES"] + layout["HSE_BYTES"]
        ct.c_uint32.from_address(empty + layout["HSE_WG_SIZE"]).value = 64
        self.assertEqual(fx.enqueue(1), layout["HS_E_EMPTY"])
        # Seed unused metadata within the allocated context. Otherwise
        # the next check (no golden / free cell) masks a missing bound.
        self.assertGreater(layout["HS_SLOT_CAP"], 2)
        self.assertGreater(layout["HS_CELL_CAP"], 4)
        reg = layout["HSX_REG"] + 2 * layout["HSR_BYTES"] + layout["HSR_GOLDEN_VA"]
        ct.c_uint64.from_buffer(fx.ctx, reg).value = golden
        self.assertEqual(fx.commit(2, fx.cell_va(0)), layout["HS_E_SLOT"])
        spare = layout["HSX_CELLS"] + 4 * layout["HSC_BYTES"] + layout["HSC_STATE"]
        ct.c_uint32.from_buffer(fx.ctx, spare).value = layout["HSC_STAGED"]
        self.assertEqual(fx.release(fx.cell_va(4)), layout["HS_E_BADIMAGE"])
        self.assertEqual(fx.cell_state(4), layout["HSC_STAGED"])
        self.assertEqual((fx.active(), fx.log()), (old, []))

        # 1,024 instructions and a terminator need two code pages plus a guard.
        large = verified(".rept 1024\ns_nop 0\n.endr")
        self.assertEqual(fx.stage_add(0, *large), layout["HS_E_TOOBIG"])
        self.assertEqual((fx.active(), fx.log(), bytes(fx.stage)), (old, [], bytes(len(fx.stage))))
        handle = fx.stage_add(0, *candidate)
        self.assertEqual(handle, fx.cell_va(0))
        fx.reset_mock()
        for bad in (handle - 1, handle + 1, handle + fx.cell_bytes - 1):
            self.assertEqual(fx.commit(0, bad), layout["HS_E_BADIMAGE"])
            self.assertEqual(fx.release(bad), layout["HS_E_BADIMAGE"])
        self.assertEqual((fx.active(), fx.cell_state(0), fx.log()), (old, layout["HSC_STAGED"], []))
        self.assertEqual(fx.commit(0, handle), 0)
        cases = []
        for n in (2**31 - 32, 2**31 - 1, 2**31, 2**31 + 1):
            fx.reset_mock()
            status = fx.enqueue(0, n)
            if status == 0:
                grid = fx.last()[2]
                self.assertEqual(grid, 2**32 - 64)
                result = fields(2 * n, grid // 64, grid)
            else:
                self.assertEqual((status, fx.log()), (layout["HS_E_LAUNCH"], []))
                result = "refused"
            cases.append((fields("grid", "gfx1201", "pm4", n, 2, 0, 64), result))
        compare(PLASM, cases)
        self.assertEqual(self.lib.hs_sync(fx.ctx_p), 0)

    def test_loader_zero_unit(self):
        fx, _ = self.controller()
        image, receipt = self.images[1]
        self.assertEqual(fx.validate(image, receipt=receipt), 0)
        # Redirect only this fresh context to a private copy of its row.
        table = ct.c_uint64.from_address(fx.ctx_p + fx.L["HSX_TARGET"])
        row = (ct.c_uint8 * fx.L["KBT_BYTES"]).from_buffer_copy(ct.string_at(table.value, fx.L["KBT_BYTES"]))
        table.value = ct.addressof(row)
        self.assertEqual(fx.validate(image, receipt=receipt), 0)
        row[fx.L["KBT_LDS_UNIT_256"]] = 0
        self.assertEqual(fx.validate(image, receipt=receipt), fx.L["HS_E_DESC"])

    def test_loader_lds(self):
        # Offline encoding crosses the disputed boundaries. The loader
        # checks static and dynamic admission independently of the header.
        target = kb.TARGETS["gfx1250"]
        words, admission = [], []
        bounds = [(n, 0) for n in (0, 1, 512, 513, 1024, 1025, 2048, 2049, 4096, 327680)]
        bounds += [(0, 1), (0, 2049), (0, 327680), (512, 1024)]
        for queue, kind, backend in (
            (kb.PM4, "pm4", "hs_mock_backend_2"),
            (kb.AQL, "aql", "hs_mock_backend_gfx1250_aql"),
        ):
            for fixed, dynamic in bounds:
                with self.subTest(kind=kind, fixed=fixed, dynamic=dynamic):
                    denied = queue == kb.PM4 and (fixed or dynamic)
                    if denied:
                        why = "gfx1250 PM4 requires zero static LDS and zero dynamic maximum"
                        with self.assertRaisesRegex(kb.BundleError, why):
                            fixtures(self.folder, target, queue, real=False, fixed=fixed, dynamic=dynamic)
                        images = fixtures(self.folder, target, queue, real=False, fixed=0)
                        aql = fixtures(self.folder, target, kb.AQL, real=False, fixed=fixed, dynamic=dynamic)
                        image = core.rejected_pm4_image(aql[1][0])
                        with self.assertRaisesRegex(kb.BundleError, why):
                            kb.check_bundle(image, OBJDUMP, decode=False)
                        with self.assertRaisesRegex(kb.BundleError, why):
                            kb.issue_receipt(image, OBJDUMP, target.name, queue=queue)
                        # Only the negative loader probe supplies a synthetic receipt.
                        receipt = core.receipt_for(image)
                    else:
                        images = fixtures(self.folder, target, queue, real=False, fixed=fixed, dynamic=dynamic)
                        image, receipt = images[1]
                    rsrc2 = kb.parse_descriptor(image)["rsrc2"]
                    header = kb.parse_header(image)["rsrc2"]
                    words.append((fields("lds gfx1250", kind, rsrc2, fixed), str(header)))
                    fx = core.Fixture(self.lib, backend=backend)
                    self.assertEqual(fx.init(), 0)
                    self.assertGreater(fx.golden_add(0, *images[0]), 0)
                    self.assertEqual(fx.seal(), 0)
                    fx.reset_mock()
                    before = fx.entry(0)
                    rc = fx.validate(image, receipt=receipt)
                    addr = fx.stage_add(0, image, receipt)
                    query = fields("image-lds gfx1250", kind, fixed, dynamic)
                    admission.append((query, "ok" if rc == 0 else "denied"))
                    if denied:
                        self.assertEqual((rc, addr), (fx.L["HS_E_LDS"],) * 2)
                        self.assertEqual(fx.entry(0), before)
                        self.assertEqual(fx.log(), [])
                        continue
                    self.assertEqual(rc, 0)
                    self.assertGreater(addr, 0)
                    self.assertEqual(fx.commit(0, addr), 0)
                    if queue == kb.PM4:
                        fx.reset_mock()
                        self.assertEqual(fx.enqueue(0, lds=1), fx.L["HS_E_LDS"])
                        self.assertEqual(fx.log(), [])
                    for requested in sorted({0, dynamic}):
                        self.assertEqual(fx.enqueue(0, lds=requested), 0)
                        self.assertEqual(fx.last()[3], requested or fixed)
                        self.assertEqual(fx.last_record()["rsrc2"], header)
                        self.assertEqual(fx.entry(0)["rsrc2"], header)
                        self.assertEqual(self.lib.hs_sync(fx.ctx_p), 0)
        compare(PLASM, words)
        compare(HS, admission)

    def test_mock_queues(self):
        tiny = self.folder / "tiny"
        tiny.mkdir()
        for target in kb.TARGETS.values():
            for q in target.queue_kinds():
                with self.subTest(target=target.name, queue=q):
                    fixed = 0 if target.name == "gfx1250" and q == kb.PM4 else 256
                    images = fixtures(tiny, target, q, real=False, fixed=fixed)
                    backend = f"hs_mock_backend_{target.ident}"
                    if target.name == "gfx1250" and q == kb.AQL:
                        backend = "hs_mock_backend_gfx1250_aql"
                    header = fields("raw", target.name, "pm4" if q == kb.PM4 else "aql", "no-rebind")
                    self.mock_trace(
                        header,
                        images,
                        backend,
                        [
                            "stage 0 0 1 changed",
                            "stage 0 0 1 ok",
                            "commit 0 0 1 stream",
                            "dispatch 0 1028 0",
                            "dispatch 1 1028 0",
                            "rollback 0 timeout",
                            "emergency timeout",
                            "release 0 1",
                            "quiesce ok",
                            "release 0 1",
                            "emergency stream",
                        ],
                    )
                    self.random_histories(header, images, backend)

    def test_stream_rebuild(self):
        backend = "hs_mock_backend_full"
        self.mock_trace("raw gfx1201 pm4", self.images, backend, ["emergency ok", "emergency stream"])
        self.mock_trace(
            "raw gfx1201 pm4",
            self.images,
            backend,
            [
                "stage 0 0 1 ok",
                "commit 0 0 1 ok",
                "stage 1 1 2 ok",
                "emergency timeout",
                "release 0 1",
                "commit 1 1 2 stream",
                "release 0 1",
                "commit 1 1 2 ok",
                "emergency stream",
                "emergency stream",
            ],
        )
        self.random_histories("raw gfx1201 pm4", self.images, backend)

    def test_publication(self):
        self.mock_trace(
            "raw gfx1201 pm4",
            self.images,
            "hs_mock_backend_full",
            [
                "stage 0 0 1 ok",
                "commit 0 0 1 ok",
                "dispatch 0 1003 0",
                "stage 1 0 2 ok",
                "commit 0 1 2 timeout",
                "release 0 1",
                "commit 0 1 2 cache",
                "commit 0 1 2 stream",
                "dispatch 0 1003 0",
                "commit 0 1 2 ok",
                "dispatch 0 1003 0",
                "stage 2 1 3 ok",
                "commit 1 2 3 ok",
                "dispatch 1 1003 0",
                "dispatch 1 1003 8192",
                "rollback 1 timeout",
                "emergency timeout",
                "release 1 2",
                "release 2 3",
                "emergency cache",
                "quiesce timeout",
                "release 2 3",
                "quiesce ok",
                "release 0 1",
                "release 1 2",
                "release 2 3",
                "stage 3 1 2 ok",
                "stage 0 0 3 ok",
                "commit 0 0 5 ok",
                "dispatch 0 1003 8192",
                "commit 1 3 4 ok",
                "rollback 0 ok",
                "emergency stream",
                "release 3 4",
            ],
        )

    def test_copy_contract(self):
        # One actual engine kernel packaged twice. The mock observes the launch
        # boundary only, without executing a candidate on the device.
        src = Path("arch/gfx1201/engines/qwen4/kernels/k_copy_f32.asm")
        blob = assemble(self.folder, src, includes=["toolchain/isa"], flat=True).read_bytes()
        target = kb.TARGETS["gfx1201"]
        images = {}
        for gen in (0, 1):
            data = kb.pack_bundle(
                target,
                blob[:64],
                blob[256:],
                OBJDUMP,
                golden=not gen,
                generation=gen,
                slot=kb.KB_SLOT_ANY,
                contract=2,
                wg_size=256,
                grid_shr=2,
            )
            receipt = kb.issue_receipt(data, OBJDUMP, target.name)
            h = kb.parse_header(data)
            d = kb.parse_descriptor(data)
            compare(
                HS,
                [
                    (
                        fields(
                            "layout",
                            len(data),
                            h["bundle_bytes"],
                            d["entry"],
                            h["code_bytes"],
                            h["guard"],
                            4 * core.PAGE,
                            h["flags"],
                            gen,
                        ),
                        "ok",
                    )
                ],
            )
            compare(
                PLASM,
                [
                    (
                        fields(
                            "registers gfx1201",
                            d["rsrc1"],
                            d["rsrc2"],
                            d["rsrc3"],
                            8,
                            13,
                            0,
                            h["vgprs"],
                            h["sgprs"],
                            h["agprs"],
                        ),
                        "8 106",
                    )
                ],
            )
            images[gen] = data, receipt
        self.managed_copies(images)
        self.planned_copies(images)
        # Exercise the linked golden supervisor against a real sealed copy
        # record. Only the queue backend is a mock.
        obj = assemble(self.folder, Path("hotswap/supervisor.asm"), includes=["hotswap"])
        supervisor = ct.CDLL(str(link(self.folder, "fixed", [obj])))
        fx, manager = self.controller(images=images)
        ka = fx.buf(struct.pack("<QQI4x", 0, 8192, 1028))
        bounds = (ct.c_uint64 * 6)(2, 4112, 4112, 1, 1, 1)
        fx.reset_mock()
        self.fixed_batches(supervisor, manager, ka, bounds, lambda: sum(op == "enqueue" for op, _ in fx.log()))
        self.mock_trace(
            "raw-copy gfx1201 pm4",
            images,
            "hs_mock_backend_full",
            [
                "stage 0 0 1 ok",
                "commit 0 0 1 ok",
                "dispatch 0 1024 0",
                "dispatch 0 1028 0",
                "dispatch 0 73728 0",
            ],
        )

    def fixed_batches(self, lib, manager, args, bounds, packets):
        # Use a valid token throughout. A wrong submission consumes no queue
        # space and poisons finish even if the expected count was reached.
        lib.hsm_step.argtypes = self.lib.hsm_step.argtypes
        lib.hsm_step.restype = ct.c_int64
        boot = bounds is None
        required, submit, words = (2, 2, 5003) if boot else (1, 11, 1028)
        cases = []

        def run(attempts):
            req = (ct.c_uint64 * 11)(1, 1, 7)
            before = packets()
            self.assertEqual(lib.hsm_step(manager, req, bounds), 0)
            accepted = 0
            lost = False
            for bad in attempts:
                req[0], req[5] = submit, 0
                req[8:11] = [args, words, 0]
                if bad is not None:
                    req[bad] = 13 - submit if bad == 0 else req[bad] + 1
                lost |= bad is not None or accepted >= required
                self.assertEqual(lib.hsm_step(manager, req, bounds), -30 if lost else 0, attempts)
                accepted += int(not lost)
            req[0] = 3
            self.assertEqual(lib.hsm_step(manager, req, bounds), 0)
            req[0] = 4
            result = lib.hsm_step(manager, req, bounds)
            self.assertIn(result, (0, -28))
            self.assertEqual(result == 0, not lost and accepted == required, attempts)
            self.assertEqual(packets() - before, accepted)
            query = fields("fixed-batch", required, *(int(field is None) for field in attempts))
            cases.append((query, "success" if result == 0 else "failed"))

        for length in range(required + 2):
            for attempts in itertools.product((None, 0), repeat=length):
                run(attempts)
        for field in [5, 8, 9, 10] if boot else [5, 9, 10]:
            run([None] * (required - 1) + [field])
        compare(HS, cases)

        # Exercise each linked supervisor too. Revoke an actual token.
        # Neither a repeated emergency nor a supplied restoration bit
        # can authorize the old handle or start a new batch.
        req = (ct.c_uint64 * 11)(1, 1, 7)
        self.assertEqual(lib.hsm_step(manager, req, None), 0)
        req[8:11] = [args, words, 0]
        ctl = (ct.c_uint64 * 74)(0, 0, 1)
        before = packets()
        for _ in range(2):
            req[0] = 9
            self.assertEqual(lib.hsm_step(manager, req, None), 0)
            stopped = ct.string_at(manager, 72 + 4 * self.lib.L["HS_CELL_CAP"])
            # Changing the session ID does not make this an unused context.
            lib.hsm_init.argtypes = self.lib.hsm_init.argtypes
            lib.hsm_init.restype = ct.c_int64
            self.assertEqual(lib.hsm_init(manager, struct.unpack_from("<Q", stopped)[0], 2, 2, 3), -2)
            for op, control in [(10, None), (10, ctl), (10, ctl), (1, None), (submit, bounds), (4, None)]:
                req[0] = op
                self.assertEqual(lib.hsm_step(manager, req, control), -2, (boot, op))
                self.assertEqual(ct.string_at(manager, len(stopped)), stopped)
            self.assertEqual(packets(), before)

    def managed_copies(self, images):
        # Mock GPU addresses allow exercising the inclusive last byte of a span.
        valid = [1028, 1028, 0, 4112, 8192, 4112, 1, 1, 1]
        cases = [
            valid,
            [73728, 73728, 4096, 294912, 2**32, 294912, 1, 1, 1],
            [1028, 1028, 2**64 - 4096, 4112, 0, 4112, 1, 1, 1],
            [1028, 1028, 8192, 4112, 0, 8193, 1, 1, 1],
            [1028, 1028, 8192, 4112, 0, 8192, 1, 1, 1],
            [1028, 1028, 0, 8193, 8192, 4112, 1, 1, 1],
            [1028, 1028, 0, 8192, 8192, 4112, 1, 1, 1],
            [0, 0, *valid[2:]],
        ]
        for bad in (
            "HSE_WG_SIZE",
            "HSE_GRID_SHR",
            "HSE_GRID_MUL",
            "HSE_KERNARG_BYTES",
            "HSE_CELL",
            "contract",
            "lds",
            "null bounds",
            "null data",
            "drain",
        ):
            fx, manager = self.controller(images=images)
            self.call_managed(fx, manager, "begin 7", {})
            ka = fx.buf(struct.pack("<QQI4x", 0, 8192, 1028))
            req = (ct.c_uint64 * 11)(11, 1, 7, 1, 1, 0, 0, 0, ka, 1028, int(bad == "lds"))
            bounds = (ct.c_uint64 * 6)(3 if bad == "contract" else 2, 4112, 4112, 1, 1, 1)
            if bad.startswith("HSE"):
                field = ct.c_uint32.from_address(fx.entry(0)["ptr"] + self.lib.L[bad])
                field.value = fx.d(self.lib.L["HSX_NCELLS"]) if bad == "HSE_CELL" else field.value ^ 1
            fx.reset_mock()
            if bad in ("null data", "null bounds"):
                # Run missing-pointer probes out of process so an absent
                # guard cannot crash the rest of the test suite.
                pid = os.fork()
                if pid == 0:
                    resource.setrlimit(resource.RLIMIT_CORE, (0, 0))
                    if bad == "null data":
                        req[8] = 0
                    rc = self.lib.hsm_step(manager, req, None if bad == "null bounds" else bounds)
                    os._exit(0 if rc == -30 and not fx.log() else 1)
                self.assertEqual(os.waitstatus_to_exitcode(os.waitpid(pid, 0)[1]), 0, bad)
                continue
            if bad == "drain":
                fx.fail("drain")
            self.assertEqual(self.lib.hsm_step(manager, req, bounds), -30, bad)
            self.assertEqual([name for name, _ in fx.log()], ["drain"] if bad == "drain" else [], bad)
        for field, value in [
            (0, 1024),
            (1, 1024),
            (2, 1),
            (3, 4111),
            (4, 4096),
            (5, 4111),
            (4, 2**64 - 4112),
            (4, 2**64 - 4096),
            (6, 0),
            (7, 0),
            (8, 0),
        ]:
            case = valid.copy()
            case[field] = value
            cases.append(case)
        for n in (0, 1, 2**30, 2**30 + 4):
            cases.append([n, n, 0, 4 * n, 2**33, 4 * n, 1, 1, 1])
        for args in cases:
            n, arg, dst, ds, src, ss, read, write, ordered = args
            fx, manager = self.controller(images=images)
            seen = [self.call_managed(fx, manager, "begin 7", {})]
            ka = fx.buf(struct.pack("<QQI4x", dst, src, arg))
            req = (ct.c_uint64 * 11)(11, 1, 7, 1, 1, 0, 0, 0, ka, n)
            bounds = (ct.c_uint64 * 6)(2, ds, ss, read, write, ordered)
            fx.reset_mock()
            code = self.lib.hsm_step(manager, req, bounds)
            if code == 0:
                calls = [name for name, _ in fx.log()]
                self.assertEqual(calls[-1], "enqueue")
                self.assertEqual(fx.last()[1], ka)
                seen.append(
                    fields(
                        "packet", fx.last_record()["generation"], int("icache" in calls), fx.last()[2], "1 1 0 0 FFFF"
                    )
                )
            else:
                self.assertEqual(code, -30)
                self.assertEqual(fx.log(), [])
                seen.append("lost 1 1 0 0 FFFF")
            seen.extend(self.call_managed(fx, manager, op, {}) for op in ["close 7 1 1", "finish 7 1 1 1"])
            query = f"copy gfx1201 pm4 | begin 7 | enqueue 7 1 1 0 1 {fields(*args)} | close 7 1 1 | finish 7 1 1 1"
            compare(HS, [(query, " | ".join(seen))])

    def check_dispatches(self, lib, ctx, sim, dispatch):
        # The firmware fixture starts after its built-in test, already back on golden.
        # Compare the dispatch projection, independent of absolute serials and addresses.
        ops = []
        for gen in (1, 2, 3):
            ops.extend(
                [
                    f"stage {gen - 1} 0 {gen} ok",
                    f"commit 0 {gen - 1} {gen} ok",
                    f"dispatch 0 1003 {8192 if gen == 3 else 0}",
                ]
            )
        ops.extend(["emergency ok", "dispatch 0 1003 0"])
        predicted = predict(HS, [" | ".join(["raw gfx1201 pm4", *ops])])[0].split(" | ")
        addresses = {}
        packet_count = 0
        for op, expected in zip(ops, predicted, strict=True):
            name, *args = op.split()
            if name == "stage":
                gen = int(args[2])
                data = ct.addressof(ct.c_char.in_dll(lib, f"ht_gen{gen}"))
                receipt = ct.addressof(ct.c_char.in_dll(lib, f"ht_rc{gen}"))
                addresses[int(args[0])] = lib.hs_stage(ctx, 0, data, len(self.images[gen][0]), receipt)
                self.assertGreater(addresses[int(args[0])], 0)
            elif name == "commit":
                self.assertEqual(lib.hs_commit(ctx, 0, addresses[int(args[1])]), 0)
            elif name == "emergency":
                self.assertEqual(lib.hs_rollback_all(ctx), 0)
            else:
                self.assertEqual(name, "dispatch")
                before = len(sim.model.dispatches)
                matches = dispatch(int(args[2]))
                self.assertEqual(sim.errors, [])
                self.assertEqual(len(sim.model.dispatches), before + 1)
                packet = sim.model.dispatches[-1]
                self.assertFalse(packet["stale"])
                self.assertEqual(len(matches), 1, "output must identify exactly one image")
                actual = matches[0]
                if actual:
                    self.assertEqual(packet["code_va"], addresses[actual - 1] + 256)
                _, gen, block, grid, lds, *_ = expected.split()
                self.assertEqual(
                    (actual, packet["threads"], packet["workgroups"] * packet["threads"]),
                    (int(gen), int(block), int(grid)),
                )
                d = kb.parse_descriptor(self.images[actual][0])
                self.assertEqual((packet["rsrc1"], packet["rsrc3"]), (d["rsrc1"], d["rsrc3"]))
                compare(PLASM, [(fields("lds gfx1201 pm4", d["rsrc2"], lds), str(packet["rsrc2"]))])
                packet_count += 1
                continue
            self.assertEqual(expected.split()[0], "ok")
        self.assertEqual(packet_count, 4)

    def firmware(self, *, expose_reclaim=False, source="amd_qwen4.inc", suffix=""):
        # Each shared object has its own queue and fence counters.
        folder = self.folder / (self._testMethodName + suffix)
        folder.mkdir()
        (folder / "hotswap_k").symlink_to(self.folder / "build", target_is_directory=True)
        args = SimpleNamespace(nasm=core.NASM, build=folder)
        if expose_reclaim:
            # Expose individual fence and reclaim routines in the hosted fixture.
            (folder / "hotswap_host.asm").write_text(
                "global q4_plan_rows, q4_plan_count, q4_step_open, q4_step_left\n"
                "global amd_m2_ring_reclaim, amd_m2_wait_fence, amd_hs_sync, amd_hs_sh_init, hsbm_queued\n"
                '%include "tests/hotswap_host.asm"\n'
            )
            with patch.object(bm, "HERE", folder):
                return bm.BareMetalSim(bm.build(args, source), OBJDUMP, quiet=True)
        return bm.BareMetalSim(bm.build(args, source), OBJDUMP, quiet=True)

    def test_m2_engine_fences(self):
        # A full ring requires its own fence. Polling the *first* value
        # must never release the second fence's buffers. Use real numbered
        # writes as the occupied prefix, not an artificial write pointer.
        cases = []
        for path in (
            "generic",
            "hotswap",
            "amd_qwen4.inc",
            "amd_qwen4_dflash2.inc",
            "amd_qwen4_exl3_int8.inc",
            "amd_qwen4_exl3_int8_b16.inc",
        ):
            size = 8 if path == "generic" else 10
            # Full, one word short, and an exact fit with the 32-word reserve.
            for free in (33, 32 + size, 33 + size):
                with self.subTest(path=path, free=free):
                    source = path if path.endswith(".inc") else "amd_qwen4.inc"
                    sim = self.firmware(expose_reclaim=True, source=source, suffix=path + str(free))
                    lib = sim.lib
                    seq = ct.c_uint64.in_dll(lib, "amd_m2_fence_seq")
                    w = ct.c_uint64.in_dll(lib, "amd_m2_wptr")
                    data = ct.c_uint32.in_dll(lib, "bm_flood_data")
                    data.value = 60
                    for _ in range(1023):
                        self.assertEqual(lib.bm_ring_flood(1, 0), 1)
                    data.value = 60 - free
                    self.assertEqual(lib.bm_ring_flood(1, 0), 1)
                    start = w.value
                    self.assertEqual(start, bm.RING_DWORDS - free)
                    if path == "generic":
                        self.assertEqual(lib.bm_ring_sync(), 1)
                    elif path == "hotswap":
                        queued = ct.c_uint32.in_dll(lib, "hsbm_queued")
                        queued.value = 1
                        lib.amd_hs_sync.restype = ct.c_int64
                        self.assertEqual(lib.amd_hs_sync(), 0)
                        self.assertEqual(queued.value, 0)
                    else:
                        # Qwen polls BAR directly. Let the consumer run on each kick.
                        sim.eager = True
                        queued = ct.c_uint32.in_dll(lib, "q4_queued_disps")
                        idx = ct.c_uint32.in_dll(lib, "q4_ka_idx")
                        queued.value = idx.value = 1
                        if path == "amd_qwen4.inc":
                            # A completed standard prefix needs its plan.
                            # The counters alone cannot authorize a fence.
                            self.assertEqual(lib.bm_q4_flush(), 0xE0FD)
                            self.assertEqual((seq.value, w.value, queued.value, idx.value), (0, start, 1, 1))
                            row = (ct.c_uint16 * 4)(0, 1, 32, 1)
                            ct.c_uint64.in_dll(lib, "q4_plan_rows").value = ct.addressof(row)
                            ct.c_uint32.in_dll(lib, "q4_plan_count").value = 1
                            ct.c_uint64.in_dll(lib, "q4_step_left").value = 1
                            self.assertEqual(lib.bm_q4_flush(), 0xE0FD)
                            ct.c_uint32.in_dll(lib, "q4_step_open").value = 1
                            self.assertEqual((seq.value, w.value, queued.value, idx.value), (0, start, 1, 1))
                        self.assertEqual(lib.bm_q4_flush(), 0)
                        self.assertEqual((queued.value, idx.value), (0, 0))
                    self.assertEqual(sim.errors, [])
                    reclaimed = free <= size + 32
                    final = 2 if reclaimed else 1
                    self.assertEqual((seq.value, sim.published, sim.executed), (final, w.value, w.value))
                    self.assertEqual(w.value, start + (10 if reclaimed else 0) + size)
                    packet = sim.ring(start, w.value)
                    if reclaimed:
                        self.assertEqual(packet[7:9], [1, 0])
                    self.assertEqual(packet[-3:], [final, 0, 0])
                    self.assertEqual(struct.unpack_from("<Q", sim.vram, bm.FENCE_OFF)[0], final)
                    query = fields("engine-fence", bm.RING_DWORDS, 0, start, size, 32, 0)
                    cases.append((query, fields(w.value, seq.value)))
                    ct.c_void_p.in_dll(lib, "bm_hook").value = None
                    sim.hook = None
        compare(PLASM, cases)

    def test_m2_hotswap_queued_wrap(self):
        for path in ("enqueue", "sh_init"):
            with self.subTest(path=path):
                sim = self.firmware(expose_reclaim=True, suffix=path)
                lib = sim.lib
                self.assertEqual(lib.bm_test_main(), 0, sim.errors)
                queued = ct.c_uint32.in_dll(lib, "hsbm_queued")
                w = ct.c_uint64.in_dll(lib, "amd_m2_wptr")
                seq = ct.c_uint64.in_dll(lib, "amd_m2_fence_seq")
                start, fence = w.value, seq.value
                count = len(sim.model.dispatches)
                queued.value = 2**32 - 1
                if path == "enqueue":
                    self.assertEqual(lib.bm_hs_flood(1), 1)
                else:
                    lib.amd_hs_sh_init.restype = ct.c_int64
                    self.assertEqual(lib.amd_hs_sh_init(), 0)
                self.assertGreater(w.value, start)
                self.assertEqual((seq.value, sim.published, sim.executed), (fence, start, start))
                pending = queued.value
                self.assertEqual(lib.bm_hs_sync(), 0)
                self.assertEqual((seq.value, sim.published, sim.executed), (fence + 1, w.value, w.value))
                self.assertEqual(struct.unpack_from("<Q", sim.vram, bm.FENCE_OFF)[0], fence + 1)
                self.assertEqual((pending, queued.value), (1, 0))
                self.assertEqual(len(sim.model.dispatches), count + (path == "enqueue"))
                self.assertEqual(sim.errors, [])

    def test_m2_wrong_signal(self):
        sim = self.firmware(expose_reclaim=True)
        lib = sim.lib
        queued = ct.c_uint32.in_dll(lib, "hsbm_queued")
        queued.value = 1
        lib.amd_hs_sync.restype = ct.c_int64
        sim.dead = True
        struct.pack_into("<Q", sim.vram, bm.FENCE_OFF, 2)
        self.assertEqual(lib.amd_hs_sync(), -1)
        self.assertEqual(ct.c_uint64.in_dll(lib, "amd_m2_fence_seq").value, 1)
        self.assertEqual((queued.value, sim.delays, sim.executed), (1, 3000, 0))

    def test_m2_counter_limits(self):
        sim = self.firmware(expose_reclaim=True)
        lib = sim.lib
        w = ct.c_uint64.in_dll(lib, "amd_m2_wptr")
        floor = ct.c_uint64.in_dll(lib, "amd_m2_rfloor")
        seq = ct.c_uint64.in_dll(lib, "amd_m2_fence_seq")
        failed = ct.c_uint32.in_dll(lib, "amd_m2_batch_err")
        limit = 2**64 - 1
        seq.value = limit - 1
        self.assertEqual(lib.bm_ring_sync(), 1)
        self.assertEqual((w.value, seq.value, sim.executed), (8, limit, 8))
        self.assertEqual(sim.ring(0, 8)[5:7], [2**32 - 1, 2**32 - 1])
        cases = [(fields("engine-fence", bm.RING_DWORDS, 0, 0, 8, 32, limit - 1), fields(8, limit))]
        # Independent corrupt or exhausted states. No consumer is allowed
        # to rescue a wrapped issue, a wrapped pointer or a reversed floor.
        sim.dead = True
        for low, pos, serial in (
            (8, 8, limit),
            (0, bm.RING_DWORDS - 33, limit),
            (limit - 31, limit - 31, 0),
            (1, 0, 0),
            (limit, 0, 0),
        ):
            failed.value = 0
            floor.value, w.value, seq.value = low, pos, serial
            # Never ask the simulator to materialize a 64-bit span if a
            # counter check regresses. No doorbell may be published here.
            with patch.object(sim, "note_queued") as published:
                self.assertEqual(lib.bm_ring_sync(), 0)
                published.assert_not_called()
            self.assertEqual((w.value, seq.value, failed.value, sim.published), (pos, serial, 1, 8))
            cases.append((fields("engine-fence", bm.RING_DWORDS, low, pos, 8, 32, serial), "refused"))
        compare(PLASM, cases)
        lib.amd_m2_wait_fence.argtypes = [ct.c_uint64, ct.c_uint32]
        self.assertEqual(lib.amd_m2_wait_fence(limit - 1, 0), 0)
        self.assertEqual(lib.amd_m2_wait_fence(limit, 0), 1)

    def test_m2_ring(self):
        sim = self.firmware(expose_reclaim=True)
        lib = sim.lib
        w = ct.c_uint64.in_dll(lib, "amd_m2_wptr")
        floor = ct.c_uint64.in_dll(lib, "amd_m2_rfloor")
        seq = ct.c_uint64.in_dll(lib, "amd_m2_fence_seq")
        lost = ct.c_uint32.in_dll(lib, "amd_m2_batch_err")
        data = ct.c_uint32.in_dll(lib, "bm_flood_data")
        trace, seen = [f"pm4 {bm.RING_DWORDS} 0 32"], []
        marker = completed = 0

        def observe(op, result, *, end=None, read=None):
            trace.append(op)
            seen.append(
                fields(
                    result,
                    w.value if end is None else end,
                    floor.value if read is None else read,
                    marker,
                    completed,
                    lost.value,
                )
            )

        def send(size, count=1):
            data.value = size - 4
            for _ in range(count):
                self.assertEqual(lib.bm_ring_flood(1, 0), 1)
                observe(f"send {size}", "ok")

        # Stop the consumer. The next 5 dwords would leave exactly 32 free,
        # one too few because a full ring must be distinguishable from empty.
        sim.dead = True
        send(64, 1023)
        send(27)
        start = w.value
        data.value = 1
        self.assertEqual(lib.bm_ring_flood(1, 0), 0)
        self.assertEqual((seq.value, w.value, sim.published, sim.executed), (1, start + 10, start + 10, 0))
        self.assertGreater(sim.dead_polls, 0)
        # A single failed append also issued a reclaiming fence. Split out
        # that packet only after checking its contents and published position.
        addr = bm.FB_START + bm.FENCE_OFF
        self.assertEqual(
            sim.ring(start, w.value),
            [
                0xC0004600,
                0x80000407,
                0xC0064900,
                0x06600514,
                0x40000000,
                addr & 0xFFFFFFFF,
                addr >> 32,
                seq.value,
                0,
                0,
            ],
        )
        observe("send 5", "refused", end=start)
        marker = sim.published
        observe("fence 10", "ok")
        self.assertEqual(lib.bm_ring_reset(), -1)
        observe("finish", "waiting")
        self.assertEqual(lib.bm_ring_flood(1, 0), 0)
        observe("send 5", "refused")
        self.assertTrue(sim.check_published())
        sim.dead = False
        sim.run_gpu()
        self.assertEqual(sim.errors, [])
        writes = [body[3:] for op, _, body in sim.model.packets if op == bm.gm.OP_WRITE_DATA]
        self.assertEqual(len(writes), 1024)
        for i, payload in enumerate(writes):
            self.assertEqual(list(payload), [bm.FLOOD_MARK | i] * (60 if i < 1023 else 23))
        self.assertEqual(struct.unpack_from("<Q", sim.vram, bm.FENCE_OFF)[0], seq.value)
        completed = sim.executed
        # Lean records the certified floor on arrival. M2 copies it into
        # rfloor on reset, after the owner has observed the failed sync.
        observe(f"arrive {completed}", "ok", read=completed)
        self.assertEqual(lib.bm_ring_sync(), 0)
        # The refused sync cannot issue another fence.
        self.assertEqual((seq.value, w.value, sim.published), (1, marker, marker))
        self.assertEqual(lib.bm_ring_reset(), 0)
        observe("finish", "failed")
        send(28)
        self.assertEqual(struct.unpack_from("<27I", sim.vram, bm.RING_OFF + 4 * marker), (0xC0191000, *([0] * 26)))
        self.assertEqual(struct.unpack_from("<I", sim.vram, bm.RING_OFF)[0], 0xC01A3700)
        send(64, 1022)
        send(40)
        self.assertEqual(w.value - floor.value, bm.RING_DWORDS - 33)

        # With a running consumer the writer can reclaim and retry. There
        # are exactly 60 words left for its ten-word fence and a 50-word write.
        start, old_floor = w.value, floor.value
        self.assertEqual(start, 2 * bm.RING_DWORDS - 60)
        data.value = 46
        self.assertEqual(lib.bm_ring_flood(1, 0), 1)
        marker = sim.published
        self.assertEqual((seq.value, marker, sim.executed), (2, start + 10, start + 10))
        self.assertEqual(floor.value, marker, "writer fence must advance the read floor")
        self.assertEqual(w.value, marker + 50, "a packet that fits exactly needs no padding")
        self.assertEqual(struct.unpack_from("<I", sim.vram, bm.RING_OFF + 4 * (marker % bm.RING_DWORDS))[0], 0xC0303700)
        observe("fence 10", "ok", end=marker, read=old_floor)
        completed = sim.executed
        observe(f"arrive {completed}", "ok", end=completed)
        observe("send 50", "ok")

        # Engine RELEASE_MEM is a regular append charged the full reserve.
        # On reclamation it certifies the position *before* that packet.
        mark = w.value
        self.assertEqual(lib.bm_ring_sync(), 1)
        self.assertEqual((seq.value, sim.published, sim.executed), (3, mark + 8, mark + 8))
        self.assertEqual(struct.unpack_from("<Q", sim.vram, bm.FENCE_OFF)[0], 3)
        observe("send 8", "ok")
        send(64, 1022)
        send(37)
        self.assertEqual(w.value - floor.value, bm.RING_DWORDS - 33)
        before = w.value
        lib.amd_m2_ring_reclaim.argtypes = []
        lib.amd_m2_ring_reclaim.restype = ct.c_int
        self.assertEqual(lib.amd_m2_ring_reclaim(), 0)
        self.assertEqual(floor.value, mark, "completed engine fence must advance the read floor")
        self.assertEqual((seq.value, w.value), (3, before), "reclaim must use the existing engine fence")
        observe(f"read {mark}", "ok")
        send(50)
        self.assertEqual(w.value - floor.value, bm.RING_DWORDS - 33)
        self.assertEqual(sim.errors, [])
        compare(PLASM, [(" | ".join(trace), " | ".join(seen))])

    def test_initial_invalidation(self):
        sim = self.firmware()
        sim.initial_ack_after = None
        self.assertEqual(sim.lib.bm_test_main(), -2, sim.errors)
        self.assertIn("initial GPUVM invalidation timeout", sim.text())
        self.assertEqual(sim.mem.tlb_requests, 1)
        self.assertEqual(sim.semaphore, [1, 0])
        self.assertEqual((sim.initial_reads, sim.initial_sleeps), (2100, 100))
        self.assertEqual(sim.model.dispatches, [])
        self.assertIsNone(sim.hotswap_from)
        self.assertEqual(sim.errors, [])
        compare(PLASM, [("boot | exit 1 | edit | timeout | dispatch", "ok | ok | denied | denied")])

    def test_last_fast_poll(self):
        sim = self.firmware()
        sim.initial_ack_after = None
        sim.initial_ack_read = 2000
        self.assertEqual(sim.lib.bm_test_main(), 0, sim.errors)
        self.assertEqual((sim.initial_reads, sim.initial_sleeps), (2000, 0))
        self.assertEqual(sim.semaphore, [1, 0])
        self.assertEqual(sim.errors, [])

    def test_last_invalidation_poll(self):
        sim = self.firmware()
        sim.initial_ack_after = 100
        self.assertEqual(sim.lib.bm_test_main(), 0, sim.errors)
        self.assertEqual(sim.semaphore, [1, 0])
        self.assertEqual((sim.initial_reads, sim.initial_sleeps), (2100, 100))
        self.assertIsNotNone(sim.hotswap_from)
        self.assertTrue(sim.model.dispatches)
        self.assertEqual(sim.errors, [])

    def test_baremetal(self):
        sim = self.firmware()
        lib = sim.lib
        self.assertEqual(lib.bm_test_main(), 0, sim.errors[:3])
        self.assertIn("BARE-METAL PASS", sim.text())
        self.assertEqual(sim.semaphore, [1, 0])
        self.assertEqual((sim.initial_reads, sim.initial_sleeps), (1, 0))
        self.assertGreaterEqual(sim.mem.tlb_flushes, 3)
        self.assertTrue(sim.forbidden("write to golden", bm.VA_BASE + bm.GOLD_OFF, "w"))
        ctx = ct.addressof(ct.c_char.in_dll(lib, "ht_ctx"))
        u32, u64, ptr = ct.c_uint32, ct.c_uint64, ct.c_void_p
        for name, args in {
            "hs_stage": (ptr, u32, ptr, u64, ptr),
            "hs_commit": (ptr, u32, u64),
            "hs_rollback_all": (ptr,),
            "hs_enqueue": (ptr, u32, u64, u32, ct.c_int32, u32),
            "hs_sync": (ptr,),
        }.items():
            getattr(lib, name).argtypes, getattr(lib, name).restype = args, ct.c_int64

        def dispatch(lds):
            args, out, n = bm.DATA_OFF, bm.DATA_OFF + bm.PAGE, 1003
            base = 0x7000 + len(sim.model.dispatches)
            sim.vram[args : args + 16] = struct.pack("<QII", bm.VA_BASE + out, base, n)
            sim.vram[out : out + n * 4] = b"\xee" * (n * 4)
            self.assertEqual(lib.hs_enqueue(ctx, 0, bm.VA_BASE + args, n, -1, lds), 0)
            self.assertEqual(lib.hs_sync(ctx), 0)
            got = struct.unpack_from(f"<{n}I", sim.vram, out)
            return [g for g in range(4) if all(x == bm.expected(g, i, base) for i, x in enumerate(got))]

        self.check_dispatches(lib, ctx, sim, dispatch)
        # Include an agent-scope barrier between dispatches on the same queue.
        before = len(sim.model.dispatches)
        self.assertEqual(lib.bm_hs_flood(3), 3)
        self.assertEqual(lib.bm_hs_sync(), 0)
        self.assertEqual(len(sim.model.dispatches), before + 3)
        self.assertEqual(sim.errors, [])
        self.assertEqual(bm.check_stream(sim), [])

    def managed_backend(self, lib, ctx, sim, kernarg, prepare, exact):
        # Inputs represent a test supervisor. Exercise a real backend from seal.
        u64, ptr = ct.c_uint64, ct.c_void_p
        lib.hsm_init.argtypes = [ptr, ptr, u64, u64, u64]
        lib.hsm_step.argtypes = [ptr, ptr, ptr]
        lib.hsm_init.restype = lib.hsm_step.restype = ct.c_int64
        manager = ct.create_string_buffer(72 + 4 * self.lib.L["HS_CELL_CAP"])
        self.assertEqual(lib.hsm_init(manager, ctx, 1, 2, 3), 0)
        req = (u64 * 11)(0, 1, 7)
        ctrl = (u64 * 74)()

        def step(op, expected=0):
            req[0] = op
            self.assertEqual(lib.hsm_step(manager, req, ctrl), expected, (op, sim.errors[:2]))

        def batch(gen, seq):
            before = len(sim.model.dispatches)
            prepare()
            step(1)
            self.assertEqual(req[4], seq)
            req[8:11] = [kernarg, 1003, 0]
            step(2)
            step(8, -2)  # no ordinary rollback inside a batch
            step(2)
            step(3)
            step(4)
            self.assertEqual(len(sim.model.dispatches), before + 2)
            self.assertTrue(exact(gen))
            self.assertFalse(sim.model.dispatches[-1]["stale"])

        batch(0, 1)
        data, receipt = (ct.create_string_buffer(b) for b in self.images[1])
        req[8:10] = [ct.addressof(data), len(self.images[1][0])]
        ctrl[0] = ct.addressof(receipt)
        step(5)
        self.assertEqual(req[6:8], [0, 1])
        step(7, -2)  # a receipt alone cannot publish
        staged = u64.from_address(ctx + self.lib.L["HSX_STAGE_GPU"]).value
        golden = u64.from_address(ctx + self.lib.L["HSX_GOLD_GPU"]).value
        ctrl = self.evidence([1, 2, 0, core.CONTRACT, staged, 1, golden, 1, 3])
        step(7)
        batch(1, 2)
        step(8)
        step(7, -2)  # stale permit
        step(6)
        batch(0, 3)
        self.assertEqual(sim.errors, [])

    def test_supervisor_exports(self):
        obj = assemble(self.folder, Path("hotswap/supervisor.asm"), includes=["hotswap"])
        symbols = subprocess.check_output(["nm", "-g", "--defined-only", obj], text=True, timeout=5)
        names = {row.split()[-1] for row in symbols.splitlines()}
        self.assertEqual(names, {"hs_init", "hs_golden", "hs_seal", "hsm_init", "hsm_step", "hsm_faster"})
        caller = self.folder / "caller.asm"
        for target in ["hsm_step", "hs_stage", "hs_enqueue", "hs_commit", "hs_rollback_all", "hs_release"]:
            caller.write_text(f"bits 64\nextern {target}\nglobal _start\n_start: jmp {target}\n")
            entry = assemble(self.folder, caller)
            proc = subprocess.run(
                ["ld", "-static", "-z", "noexecstack", entry, obj, "-o", self.folder / "app"],
                check=False,
                capture_output=True,
                timeout=5,
            )
            self.assertEqual(proc.returncode == 0, target == "hsm_step")
            if proc.returncode:
                self.assertIn(target.encode(), proc.stderr)

    def check_golden_only(self, supervisor):
        # Try the private commit entry directly against a valid staged mock image.
        supervisor.hs_commit.argtypes = self.lib.hs_commit.argtypes
        supervisor.hs_commit.restype = ct.c_int64
        fx, manager = self.controller()
        self.call_managed(fx, manager, "stage 0 0 1 ok", {})
        fx.reset_mock()
        golden = fx.entry(0)["va"]
        self.assertEqual(supervisor.hs_commit(fx.ctx_p, 0, golden), 0)
        self.assertEqual(supervisor.hs_commit(fx.ctx_p, 0, fx.cell_va(0)), fx.L["HS_E_STATE"])
        self.assertEqual(fx.log(), [])
        self.assertEqual(fx.entry(0)["generation"], 0)

    def test_planned_policy(self):
        src = Path("hotswap/plan_supervisor.asm")
        obj = assemble(self.folder, src, includes=["hotswap"])
        probe = self.folder / "planned-probe.o"
        subprocess.run(["objcopy", "--globalize-symbol=hs_commit", obj, probe], check=True)
        self.check_golden_only(ct.CDLL(str(link(self.folder, "planned-probe", [probe]))))
        result = subprocess.run(
            [
                core.NASM,
                "-I",
                str(ROOT / "hotswap") + "/",
                "-DHS_TEST_PERMITS",
                "-f",
                "elf64",
                ROOT / src,
                "-o",
                self.folder / "forbidden.o",
            ],
            check=False,
            capture_output=True,
            text=True,
            timeout=10,
        )
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("a scheduled supervisor cannot accept test permits", result.stderr)

    def test_supervisor_policy(self):
        # Expose the supervisor's private entry only in this test copy.
        src = Path("hotswap/supervisor.asm")
        obj = assemble(self.folder, src, includes=["hotswap"])
        probe = self.folder / "exposed.o"
        subprocess.run(["objcopy", "--globalize-symbol=hs_commit", obj, probe], check=True)
        supervisor = ct.CDLL(str(link(self.folder, "exposed", [probe])))
        self.check_golden_only(supervisor)
        # The flat image must reject the test-only permit configuration at assembly time.
        run = subprocess.run(
            [
                core.NASM,
                "-I",
                str(ROOT / "hotswap") + "/",
                "-DHS_TEST_PERMITS",
                "-f",
                "bin",
                ROOT / src,
                "-o",
                self.folder / "forbidden.bin",
            ],
            capture_output=True,
            check=False,
            text=True,
            timeout=10,
        )
        self.assertNotEqual(run.returncode, 0)
        self.assertIn("synthetic permits are forbidden in flat managed images", run.stderr)

    def test_managed_placements(self):
        build = self.folder / "placements"
        subprocess.run(
            ["make", "-C", ROOT / KERNELS, f"BUILD={build}", f"NASM={core.NASM}", "managed-copy"],
            check=True,
            timeout=30,
        )
        # Relink each real client object to a recorder. Stop at backend
        # setup, before any device access or managed request.
        recorder = build / "placement.asm"
        recorder.write_text(
            """bits 64
default rel
section .bss
data: resb 0x95000
section .text
global kfd_init, kfd_alloc, kfd_hs_open, kfd_fini, kfd_print_str, hs_golden, hs_seal, hsm_init, hsm_step
kfd_init:
    xor eax,eax
    ret
kfd_alloc:
    cmp edi,0x95000
    jne unexpected
    cmp esi,0xa6000002
    jne unexpected
    lea rax,[data]
    ret
kfd_hs_open:
    mov edx,72
    mov edi,1
    mov eax,1
    syscall
    xor edi,edi
    mov eax,60
    syscall
unexpected:
kfd_fini:
kfd_print_str:
hs_golden:
hs_seal:
hsm_init:
hsm_step:
    ud2
"""
        )
        stub = assemble(build, recorder)
        for placement, client in enumerate(("managed_copy", "managed_copy_vram")):
            with self.subTest(client=client):
                exe = build / "probe"
                obj = build / (client + ".o")
                subprocess.run(["ld", "-static", "-z", "noexecstack", obj, stub, "-o", exe], check=True, timeout=5)
                cfg = subprocess.check_output([exe], timeout=5)
                rules = self.lib.L["KB_RULESET_HASH"] % (1 << 64)
                self.assertEqual(
                    struct.unpack("<II3QII3QII", cfg),
                    (placement, 1, 0x4000, 0x10000, 0x4000, 3, 0, rules, 0, 0, 0, 0),
                )

    def test_managed_link(self):
        build = self.folder / "managed"
        obj = build / "managed_backend.o"
        subprocess.run(
            ["make", "-C", ROOT / KERNELS, f"BUILD={build}", f"NASM={core.NASM}", obj],
            check=True,
            capture_output=True,
            timeout=30,
        )
        sections = subprocess.check_output(["readelf", "-SW", obj], text=True, timeout=5)
        stack = [line for line in sections.splitlines() if ".note.GNU-stack " in line]
        self.assertEqual(len(stack), 1)
        self.assertNotRegex(stack[0], r"\s[A-Z]*X[A-Z]*\s")
        names = subprocess.check_output(["nm", "-g", obj], text=True, timeout=5)
        self.assertEqual(
            {line.split()[-1] for line in names.splitlines()},
            {
                "kfd_init",
                "kfd_fini",
                "kfd_alloc",
                "kfd_print_str",
                "kfd_hs_open",
                "hs_golden",
                "hs_seal",
                "hsm_init",
                "hsm_step",
            },
        )
        for target in (
            "hsm_step",
            "hs_commit",
            "hs_enqueue",
            "kfd_enqueue",
            "kfd_enqueue_pgm",
            "kfd_hs_backend",
            "kfd_sync",
        ):
            caller = build / "client.asm"
            caller.write_text(f"bits 64\nextern {target}\nglobal _start\n_start: jmp {target}\n")
            entry = assemble(build, caller)
            proc = subprocess.run(
                ["ld", "-static", "-z", "noexecstack", entry, obj, "-o", build / "app"],
                check=False,
                capture_output=True,
                timeout=5,
            )
            self.assertEqual(proc.returncode == 0, target == "hsm_step")
            if proc.returncode:
                self.assertIn(target.encode(), proc.stderr)

    def observe_initial_tables(self, sim):
        # Observe what the GPU can walk at the first invalidation, before
        # k_smoke or the backend's later permission changes. Start dirty.
        root, pool = 0x01050000, 0x01100000
        for start, length in [(root, 5 * bm.PAGE), (pool, 768 * bm.PAGE)]:
            sim.vram[start : start + length] = b"\xff" * length
        observed = []
        event = sim.event

        def observe(kind, arg):
            if kind == bm.EV_TLB and not observed:
                observed.append(
                    (
                        len(sim.model.dispatches),
                        sim.regs[bm.REG_PT_BASE_LO],
                        sim.mem.gpu_bytes(root, 5 * bm.PAGE),
                        sim.mem.gpu_bytes(pool, 768 * bm.PAGE),
                    )
                )
            return event(kind, arg)

        hook = type(sim.hook)(observe)
        ct.c_void_p.in_dll(sim.lib, "bm_hook").value = ct.cast(hook, ct.c_void_p).value
        try:
            self.assertEqual(sim.lib.bm_test_main(), 0, sim.errors)
        finally:
            ct.c_void_p.in_dll(sim.lib, "bm_hook").value = ct.cast(sim.hook, ct.c_void_p).value
        ((executed, base, tables, leaves),) = observed
        self.assertEqual((executed, base), (0, root | 1))
        directory, arena = bytearray(len(tables)), bytearray(len(leaves))
        for index, offset in [(64, 1), (512, 2), (513, 3), (1024, 4)]:
            struct.pack_into("<Q", directory, index * 8, (root + offset * bm.PAGE) | 1)
        for i in range(768):
            struct.pack_into("<Q", directory, (1024 + 16 + i) * 8, (pool + i * bm.PAGE) | 1)
        history, results = ["private-vm 6"], []
        regions = set()

        def check_page(buf, index, va, pa, x, w):
            flags = (1 << 63) | 0x21 | x << 4 | w << 6
            struct.pack_into("<Q", buf, index * 8, pa | flags)
            # Walk the actual bytes in a new GPU view, without warming
            # the simulation's TLB during an in-progress invalidation.
            found, pte = view.page(va)
            regions.add(va >> 21)
            history.extend([fields("map", va, pa, 4096, 0, x, w), fields("walk", va + 4095)])
            # Abstract charge counts the root, the two shared directory
            # pages, and one leaf table for each populated 2 MiB region.
            results.extend(
                [
                    fields("ok", 3 + len(regions)),
                    fields(found + 4095, 4096, (pte >> 1) & 1, (pte >> 4) & 1, (pte >> 6) & 1),
                ]
            )

        view = bm.BareMetalMemory(bytearray(), {bm.REG_PT_BASE_LO: base})
        view.shadow = bytearray(pool + len(leaves))
        view.shadow[root : root + len(tables)] = tables
        view.shadow[pool:] = leaves
        for i, (x, w) in enumerate([(1, 0), (0, 0), (0, 1)]):
            check_page(directory, 2048 + i, bm.VA_BASE + i * bm.PAGE, 0x01060000 + i * bm.PAGE, x, w)
        for offset, pages, x, w in [(bm.GOLD_OFF, 64, 1, 0), (bm.STAGE_OFF, 244, 1, 0), (bm.DATA_OFF, 16, 0, 1)]:
            for i in range(pages):
                pa = offset + i * bm.PAGE
                check_page(arena, (pa - bm.GOLD_OFF) // bm.PAGE, bm.VA_BASE + pa, pa, x, w)
        compare(PLASM, [(" | ".join(history), " | ".join(results))])
        # Check the entire tables too, including every unused entry and
        # possible writable alias, without dumping megabytes on failure.
        for start, seen, expected in [(root, tables, directory), (pool, leaves, arena)]:
            if seen != expected:
                diff = next(i for i, (a, b) in enumerate(zip(seen, expected, strict=True)) if a != b)
                self.fail(f"initial page table mismatch at {start + diff:#x}")

    def check_boot_frames(self, image, symbols, decode, managed, *, smp=False):
        # Decode actual instruction ranges, stopping before data. Follow
        # selected routines from the private stack switch. Remaining direct
        # callees have to preserve their caller's frame.
        init = "efi_main.ebs_ok"
        intervals = [
            (init, "k_plasm_banner"),
            ("gpu_probe", "k_amdfw_utf16"),
            ("amd_m1_init", "amd_psp_bl_order"),
            ("amd_m2_init", "amd_m2_k_smoke"),
            ("amd_hotswap_run", "k_hsbm_banner"),
            ("ht_run", "ht_s_pass"),
            ("ht_puts", "ht_open"),
            ("ht_open", "ht_expect"),
            ("ht_expect", "ht_run"),
        ]
        if managed:
            intervals.extend([("ht_managed_boot", "amd_hotswap_run"), ("hsm_step", "amd_hs_backend")])
        callbacks = ("worker_check_avx512", "worker_nop", "worker_bar1000") if smp else ()
        if smp:
            intervals = list(zip((init, *callbacks), (*callbacks, "gpu_pci_id_table"), strict=True))
        code, names = [], {}
        for owner, end in intervals:
            block = list(decode(owner, end, offsets=True))
            self.assertEqual(block[0][0], symbols[owner])
            if owner == init:
                self.assertEqual(
                    [text for _, text in block[:3]],
                    [
                        f"call {symbols['runtime_init_cpu_and_paging']:#x}",
                        f"lea rsp,[{symbols['rt_stack_top']:#x}]",
                        "and rsp,0xfffffffffffffff0",
                    ],
                )
                block = block[3:]
            for addr, text in block:
                ins = x86.Insn(addr, text)
                if ins.is_branch():
                    ins.target = int(text.split()[-1], 16)
                names[addr] = f"{owner}+{addr - symbols[owner]:#x}"
                code.append(ins)
            # A fall-through across an omitted range must fail.
            code.append(x86.Insn(-1, "ud2"))
        index = {x.addr: i for i, x in enumerate(code) if x.addr != -1}
        self.assertEqual(len(index) + len(intervals), len(code))
        targets = set()
        tail_names = ("acpi_shutdown",) if smp else ("acpi_shutdown", "hex", "putdec64", "hs_stage")
        tails = {symbols[name]: name for name in tail_names}
        for ins in code:
            if not ins.is_branch():
                continue
            targets.add(ins.target)
            if ins.target not in index:
                if ins.mnemonic == "call":
                    ins.extern = hex(ins.target)
                else:
                    self.assertEqual(ins.mnemonic, "jmp")
                    self.assertIn(ins.target, tails)
                    ins.extern = tails[ins.target]
        for name, _ in intervals[1:]:
            if name not in callbacks:
                self.assertIn(symbols[name], targets)
        resume = None
        if not managed and not smp:
            # ht_lost restores the ht_run frame on a lost fence. Follow
            # its continuation at the depth actually saved by ht_run.
            saved = symbols["ht_abort_sp"]
            self.assertEqual(
                decode("ht_lost", "ht_stage_gen"),
                [f"mov rsp,QWORD PTR [{saved:#x}]", f"jmp {symbols['ht_run.lost']:#x}"],
            )
            (store,) = (ins for ins in code if ins.text == f"mov QWORD PTR [{saved:#x}],rsp")
            resume = Unwind(store.addr, symbols["ht_lost"], symbols["ht_run.lost"])
        obj = SimpleNamespace(
            insns=code,
            index=index,
            where=names.__getitem__,
            no_return=lambda _: False,
            path="EFI",
        )
        pending = [(0, 0, True)] + [(index[symbols[name]], -8, False) for name in callbacks]
        check_frames(obj, pending, terminal="acpi_shutdown", resume=resume)
        if not smp:
            efi_stack.check_paths(image, symbols, decode, resume=resume)

    def efi_decoder(self, image, includes, defines, source):
        # A sidecar symbol map supplies offsets only. Compare the complete
        # flat image before trusting the map, then decode the real bytes.
        wrapper = self.folder / "symbols.asm"
        wrapper.write_text(f'[map symbols takeover.map]\n%include "efi/{source}"\n')
        path = assemble(self.folder, wrapper, includes=includes, defines=defines, flat=True)
        self.assertTrue(image == path.read_bytes())
        return efi_stack.decoder(path, self.folder / "takeover.map")

    def test_smp_frames(self):
        includes = ["baremetal"]
        image = assemble(self.folder, Path("baremetal/efi/entry_smp_test.asm"), includes=includes, flat=True)
        symbols, decode = self.efi_decoder(image.read_bytes(), includes, [], "entry_smp_test.asm")
        self.check_boot_frames(image.read_bytes(), symbols, decode, False, smp=True)

    def check_takeover(self, image, options, includes):
        symbols, decode = self.efi_decoder(image, includes, ["HOTSWAP_TEST", *options], "entry.asm")
        self.check_boot_frames(image, symbols, decode, bool(options))
        # Check which saved words are reported, independent of call alignment.
        field = f"call {symbols['amd_field_reg']:#x}"
        self.assertEqual(
            decode("amd_m2_init.out_mismatch", "amd_m2_init.nop_fail"),
            [
                "push rdx",
                "push rax",
                "mov esi,ecx",
                f"lea rdi,[{symbols['k_m2a_mis']:#x}]",
                field,
                "mov rsi,QWORD PTR [rsp]",
                f"lea rdi,[{symbols['k_m2a_exp']:#x}]",
                field,
                "mov rsi,QWORD PTR [rsp+0x8]",
                "add rsp,0x10",
                f"lea rdi,[{symbols['k_m2a_got']:#x}]",
                field,
                f"call {symbols['nl']:#x}",
                f"jmp {symbols['amd_m2_init.done']:#x}",
            ],
        )
        if options:
            # Golden LDS and copy checks downstream can mask missing admission
            # checks. Require the boot image itself to reject before delegation.
            admission = decode("hsm_step.enqueue", "hsm_step.resources")
            lost = f"jne {symbols['hsm_step.lost']:#x}"
            self.assertEqual(
                admission[4:12],
                [
                    "cmp QWORD PTR [r12+0x28],0x0",
                    lost,
                    "cmp rax,0x2",
                    lost,
                    "cmp QWORD PTR [r12+0x48],0x138b",
                    lost,
                    "cmp QWORD PTR [r12+0x50],0x0",
                    lost,
                ],
            )
        init = "runtime_init_cpu_and_paging"
        load = init + ".load_cr3"
        mapper = "rt_map_2m_range"
        reject = symbols["rt_refuse_paging"]
        gdt = symbols["rt_gdt"]
        gdtr = symbols["rt_gdtr"]
        end = symbols["_bss_end"]
        self.assertEqual(struct.unpack_from("<3Q", image, gdt), (0, 0x00AF9B000000FFFF, 0x00CF93000000FFFF))
        setup = decode(init, load)
        self.assertEqual(
            setup[:5],
            [
                "cli",
                f"mov WORD PTR [{gdtr:#x}],0x17",
                f"lea rax,[{gdt:#x}]",
                f"mov QWORD PTR [{gdtr + 2:#x}],rax",
                f"lgdt [{gdtr:#x}]",
            ],
        )
        checks = [
            f"mov QWORD PTR [{symbols['rt_pt_next']:#x}],rax",
            "mov rax,cr4",
            "test eax,0x1000",
            f"jne {reject:#x}",
            "movabs rdx,0x1000000000",
            f"lea rax,[{end:#x}]",
            "cmp rax,rdx",
            f"ja {reject:#x}",
            "cmp rsp,rdx",
            f"jae {reject:#x}",
            "mov eax,0x80000000",
            "cpuid",
            "cmp eax,0x80000001",
            f"jb {reject:#x}",
            "mov eax,0x80000001",
            "cpuid",
            "test edx,0x100000",
            f"je {reject:#x}",
            "sub rsp,0x8",
            "xor edi,edi",
            "movabs rsi,0x1000000000",
            "mov edx,0x83",
            f"call {symbols[mapper]:#x}",
        ]
        start = setup.index(checks[0])
        self.assertEqual(setup[start : start + len(checks)], checks)
        self.assertEqual(setup.count(checks[-1]), 5)
        self.assertIn(f"jae {symbols[load]:#x}", setup)
        self.assertEqual(
            decode(load, mapper),
            [
                "lea rsp,[rsp+0x8]",
                "mov ecx,0xc0000080",
                "rdmsr",
                "or eax,0x800",
                "wrmsr",
                "mov rax,cr4",
                "and rax,0xffffffffffffff7f",
                "mov cr4,rax",
                "mov rax,cr0",
                "or eax,0x10000",
                "mov cr0,rax",
                f"mov rax,QWORD PTR [{symbols['rt_pml4_pa']:#x}]",
                "mov cr3,rax",
                "ret",
            ],
        )
        self.assertEqual(
            decode(mapper, "rt_try_map"),
            [
                "lea r8,[0x1000]",
                f"lea r9,[{len(image):#x}]",
                f"lea r10,[{end:#x}]",
                "sub rsp,0x8",
                f"call {symbols['rt_try_map']:#x}",
                "lea rsp,[rsp+0x8]",
                f"jb {reject:#x}",
                "ret",
            ],
        )
        handler = decode("rt_refuse_paging", "acpi_shutdown")
        shutdown = symbols["acpi_shutdown"]
        self.assertEqual(
            handler,
            [
                f"lea rsi,[{symbols['k_paging_refused']:#x}]",
                "mov ah,BYTE PTR [rsi]",
                "test ah,ah",
                f"je {shutdown:#x}",
                "mov ecx,0x10000",
                "mov dx,0x3fd",
                "in al,dx",
                "test al,0x20",
                f"jne {symbols['rt_refuse_paging.ready']:#x}",
                "pause",
                "dec ecx",
                f"jne {symbols['rt_refuse_paging.wait']:#x}",
                f"jmp {shutdown:#x}",
                "mov dx,0x3f8",
                "mov al,ah",
                "out dx,al",
                "inc rsi",
                f"jmp {symbols['rt_refuse_paging.next']:#x}",
            ],
        )
        self.assertTrue(image.startswith(b"PLASM FATAL: paging takeover refused\r\n\0", symbols["k_paging_refused"]))

    def check_drafter_layout(self, image, pe, table, start):
        # Exercise the layout checker on a real PE using its last page
        # as a stand-in for the separate, GCC-built drafter blob.
        from efi_drafter import check_image

        code = image[-4096:]
        self.assertEqual(check_image(image, code), start)
        bss = table + 40
        # Move both ends together. Contiguity alone must not admit an
        # unaligned start for the writable state.
        shifted = bytearray(image)
        va = struct.unpack_from("<I", image, table + 12)[0]
        struct.pack_into("<I", shifted, table + 12, va + 1)
        struct.pack_into("<I", shifted, bss + 12, start + 1)
        with self.assertRaisesRegex(ValueError, "BSS boundary"):
            check_image(shifted, code)
        for field, offset, value, failure in [
            ("I", table + 16, 0, "RX text"),
            ("H", pe + 6, 3, "two-section"),
            ("I", table + 36, 0xE0000020, "RX text"),
            ("I", table + 36, 0xC0000040, "RX text"),
            ("I", bss + 36, 0xE0000080, "RW state"),
            ("I", bss + 36, 0x40000080, "RW state"),
            ("I", bss + 8, 4, "RW state"),
            ("I", bss + 12, start + 4096, "BSS boundary"),
            ("I", bss + 16, 512, "RW state"),
            ("I", bss + 20, 4096, "RW state"),
            ("B", len(image) - len(code), code[0] ^ 1, "missing drafter"),
            ("B", len(image) - 1, code[-1] ^ 1, "missing drafter"),
        ]:
            with self.subTest(offset=offset, value=value):
                bad = bytearray(image)
                struct.pack_into("<" + field, bad, offset, value)
                with self.assertRaisesRegex(ValueError, failure):
                    check_image(bad, code)

    def test_efi_sections(self):
        for options in ((), ("HS_MANAGED_BOOT",)):
            includes = [
                "baremetal",
                "toolchain/isa",
                "tools/prof",
                "serving",
                "hotswap",
                "hotswap/tests",
                self.folder / "build",
            ]
            image = assemble(
                self.folder,
                Path("baremetal/efi/entry.asm"),
                includes=includes,
                defines=["HOTSWAP_TEST", *options],
                flat=True,
            ).read_bytes()
            self.check_takeover(image, options, includes)
            (pe,) = struct.unpack_from("<I", image, 60)
            self.assertEqual(image[pe : pe + 4], b"PE\0\0")
            self.assertEqual(struct.unpack_from("<HH", image, pe + 4), (0x8664, 2))
            opt = pe + 24
            raw, init, bss, entry = struct.unpack_from("<IIII", image, opt + 4)
            self.assertEqual((raw % 4096, len(image), init, entry), (0, 4096 + raw, 0, 4096))
            self.assertGreater(bss, 0)
            self.assertEqual(struct.unpack_from("<I", image, opt + 56)[0], (4096 + raw + bss + 4095) & -4096)
            table = opt + struct.unpack_from("<H", image, pe + 20)[0]
            text = struct.unpack_from("<8sIIII12xI", image, table)
            data = struct.unpack_from("<8sIIII12xI", image, table + 40)
            self.assertEqual(text, (b".text".ljust(8, b"\0"), raw, 4096, raw, 4096, 0x60000020))
            self.assertEqual(data, (b".bss".ljust(8, b"\0"), bss, 4096 + raw, 0, 0, 0xC0000080))
            self.check_drafter_layout(image, pe, table, 4096 + raw)

    def test_initial_tables(self):
        sim = self.firmware()
        self.observe_initial_tables(sim)
        self.assertEqual(sim.errors, [])

    def test_managed_boot(self):
        folder = self.folder / self._testMethodName
        folder.mkdir()
        (folder / "hotswap_k").symlink_to(self.folder / "build", target_is_directory=True)
        host = (ROOT / "baremetal/tests/hotswap_host.asm").read_text()
        (folder / "hotswap_host.asm").write_text(
            "%define HS_MANAGED_BOOT 1\nglobal ht_manager, ht_kernarg_gpu\n" + host
        )
        with patch.object(bm, "HERE", folder):
            lib = bm.build(SimpleNamespace(nasm=core.NASM, build=folder))
        sim = bm.BareMetalSim(lib, OBJDUMP, quiet=True)
        self.check_golden_only(sim.lib)
        self.observe_initial_tables(sim)
        self.assertEqual(len(sim.model.dispatches), 3)
        self.assertEqual(bm.check_stream(sim), [])
        lib = sim.lib
        manager = ct.addressof(ct.c_char.in_dll(lib, "ht_manager"))
        ka = ct.c_uint64.in_dll(lib, "ht_kernarg_gpu").value
        self.fixed_batches(lib, manager, ka, None, lambda: len(sim.model.dispatches))
        self.assertEqual(sim.errors, [])

    def planned_copies(self, images):
        # Seal once. The explicit schedule must agree with both the operation
        # and the argument address, and must not replace the span checks.
        lib = self.planned_supervisor()
        fx = core.Fixture(self.lib, backend="hs_mock_backend_full", nslots=2, cells=4, policy=3)
        self.assertEqual(fx.init(), 0)
        for slot in (0, 1):
            self.assertGreater(fx.golden_add(slot, *images[0]), 0)
        self.assertEqual(fx.seal(), 0)
        manager = ct.create_string_buffer(88 + 4 * self.lib.L["HS_CELL_CAP"])
        self.assertEqual(lib.hsm_plan_init(manager, fx.ctx_p, 1, 2, 3), 0)
        ka = fx.buf(struct.pack("<QQI4x", 0, 8192, 1028))
        first = (11, 0, ka, 1028, 0)
        second = (11, 1, ka, 1028, 0)
        rows = (ct.c_uint64 * 10)(*first, *second)
        schedule = (ct.c_uint64 * 2)(ct.addressof(rows), 2)
        cases = []
        for fault in ("short", "wrong kind", "wrong argument", "span", "no fault"):
            bounds = (ct.c_uint64 * 6)(2, 4112, 4112, 1, 1, 1)
            req = (ct.c_uint64 * 11)(1, 1, 7)
            self.assertEqual(lib.hsm_plan_step(manager, req, schedule), 0)
            trace = ["scheduled-batch 2", fields(*first), fields(*second)]
            fx.reset_mock()
            for i, row in enumerate((first, second)):
                if i and fault == "short":
                    break
                req[0], req[5], req[8], req[9], req[10] = row
                if i and fault == "wrong kind":
                    req[0] = 2
                if i and fault == "wrong argument":
                    req[8] = 0
                if i and fault == "span":
                    bounds[1] -= 1
                trace.append(fields(int(bounds[1] == 4112), req[0], req[5], *req[8:11]))
                rc = lib.hsm_plan_step(manager, req, bounds)
                self.assertEqual(rc, 0 if i == 0 or fault == "no fault" else -30)
            req[0] = 3
            self.assertEqual(lib.hsm_plan_step(manager, req, None), 0)
            req[0] = 4
            rc = lib.hsm_plan_step(manager, req, None)
            self.assertEqual(rc, 0 if fault == "no fault" else -28)
            self.assertEqual(sum(op == "enqueue" for op, _ in fx.log()), 2 if fault == "no fault" else 1)
            cases.append((" | ".join(trace), "success" if rc == 0 else "failed"))
        compare(HS, cases)

    def planned_supervisor(self):
        obj = assemble(self.folder, Path("hotswap/plan_supervisor.asm"), includes=["hotswap"])
        symbols = subprocess.check_output(["nm", "-g", "--defined-only", obj], text=True, timeout=5)
        self.assertEqual(
            {row.split()[-1] for row in symbols.splitlines()},
            {"hs_init", "hs_golden", "hs_seal", "hsm_plan_init", "hsm_plan_step", "hsm_faster"},
        )
        lib = ct.CDLL(str(link(self.folder, self._testMethodName, [obj])))
        self.bind_planned(lib)
        return lib

    def planned_backend(self, ctx, sim, kernarg, prepare, exact):
        # The fixture bootstraps a fresh sealed context. Only the linked,
        # golden-only planned supervisor drives this queue after handoff.
        lib = self.planned_supervisor()
        manager = ct.create_string_buffer(88 + 4 * self.lib.L["HS_CELL_CAP"])
        self.assertEqual(lib.hsm_plan_init(manager, ctx, 1, 2, 3), 0)
        row = (2, 0, kernarg, 1003, 0)
        wrong = (2, 0, kernarg, 1004, 0)
        rows = (ct.c_uint64 * 10)(*row, *row)
        schedule = (ct.c_uint64 * 2)(ct.addressof(rows), 2)
        for actual, count, result in (
            ((row,), 1, -28),
            ((wrong, row), 0, -28),
            ((row, row, row), 2, -28),
            ((row, row), 2, 0),
        ):
            prepare()
            before = len(sim.model.dispatches)
            req = (ct.c_uint64 * 11)(1, 1, 7)
            self.assertEqual(lib.hsm_plan_step(manager, req, schedule), 0)
            for i, op in enumerate(actual):
                req[0], req[5], req[8], req[9], req[10] = op
                self.assertEqual(lib.hsm_plan_step(manager, req, None), 0 if i < count else -30)
            req[0] = 3
            self.assertEqual(lib.hsm_plan_step(manager, req, None), 0)
            req[0] = 4
            self.assertEqual(lib.hsm_plan_step(manager, req, None), result)
            self.assertEqual(len(sim.model.dispatches), before + count)
            self.assertEqual(exact(0), count > 0)
            self.assertFalse(any(d["stale"] for d in sim.model.dispatches[before:]))
            self.assertEqual(sim.errors, [])

    def test_managed_firmware(self):
        self.firmware_controller(planned=False)

    def test_planned_firmware(self):
        self.firmware_controller(planned=True)

    def firmware_controller(self, *, planned):
        # Stop the existing end-to-end driver immediately after seal, before
        # any raw stage or dispatch. Keep the M2 initialization and callbacks.
        folder = self.folder / self._testMethodName
        folder.mkdir()
        (folder / "hotswap_k").symlink_to(self.folder / "build", target_is_directory=True)
        driver = (ROOT / "hotswap/tests/hs_e2e.inc").read_text()
        stop = "    HT_CHECK ht_l_g0, HT_SLOT, 0"
        self.assertEqual(driver.count(stop), 1)
        (folder / "sealed.inc").write_text(driver.replace(stop, "    jmp .out"))
        backend = (ROOT / "baremetal/drivers/amd_gfx12/amd_hotswap.inc").read_text()
        (folder / "backend.inc").write_text(backend.replace('"hs_e2e.inc"', f'"{folder}/sealed.inc"'))
        host = (ROOT / "baremetal/tests/hotswap_host.asm").read_text()
        (folder / "hotswap_host.asm").write_text(
            host.replace('"drivers/amd_gfx12/amd_hotswap.inc"', f'"{folder}/backend.inc"')
        )
        with patch.object(bm, "HERE", folder):
            obj = bm.build(SimpleNamespace(nasm=core.NASM, build=folder)).with_name("hotswap_host.o")
        objects = [obj]
        if not planned:
            objects.append(
                assemble(folder, Path("hotswap/managed.asm"), includes=["hotswap"], defines=["HS_TEST_PERMITS"])
            )
        sim = bm.BareMetalSim(link(folder, "firmware", objects), OBJDUMP, quiet=True)
        self.assertEqual(sim.lib.bm_test_main(), 0, sim.errors)
        self.assertGreaterEqual(sim.mem.tlb_flushes, 3)
        ctx = ct.addressof(ct.c_char.in_dll(sim.lib, "ht_ctx"))
        args, out, n = bm.DATA_OFF, bm.DATA_OFF + bm.PAGE, 1003
        base = 0

        def prepare():
            nonlocal base
            base += 127
            sim.vram[args : args + 16] = struct.pack("<QII", bm.VA_BASE + out, base, n)
            sim.vram[out : out + n * 4] = b"\xee" * (n * 4)

        def exact(gen):
            actual = struct.unpack_from(f"<{n}I", sim.vram, out)
            return all(x == bm.expected(gen, i, base) for i, x in enumerate(actual))

        if planned:
            self.planned_backend(ctx, sim, bm.VA_BASE + args, prepare, exact)
        else:
            self.managed_backend(sim.lib, ctx, sim, bm.VA_BASE + args, prepare, exact)
        self.assertEqual(bm.check_stream(sim), [])

    def linux(self, managed=False, planned=False, small_ring=False):
        folder = self.folder / self._testMethodName
        folder.mkdir()
        (folder / "build").symlink_to(self.folder / "build", target_is_directory=True)
        sources = [
            RUNTIME / "kfd.asm",
            RUNTIME / "kfd_hotswap.asm",
            Path("hotswap/hotswap_core.asm"),
            KERNELS / "kfd_hotswap_test.asm",
            KERNELS / "kfd_sim_glue.asm",
        ]
        if managed:
            # Select the existing strict read-only option before ht_open.
            wrapper = folder / "strict.asm"
            wrapper.write_text(f'global ht_mode\n%include "{ROOT / sources[3]}"\n')
            sources[3] = wrapper
            if not planned:
                sources.append(Path("hotswap/managed.asm"))
        defines = ["KFD_SIM"] if planned else ["KFD_SIM", "HS_TEST_PERMITS"]
        if small_ring:
            defines.append("KFD_RING_SIZE=0x4000")
            wrapper = folder / "loss.asm"
            wrapper.write_text(f'global batch_err\n%include "{ROOT / sources[0]}"\n')
            sources[0] = wrapper
        objects = [
            assemble(folder, src, includes=["hotswap", "hotswap/tests", RUNTIME], defines=defines) for src in sources
        ]
        return SimpleNamespace(lib=link(folder, "sim", objects), objdump=OBJDUMP)

    def test_managed_linux(self):
        self.linux_controller(planned=False)

    def test_planned_linux(self):
        self.linux_controller(planned=True)

    def linux_controller(self, *, planned):
        # The KFD simulator reserves fixed virtual addresses until process exit.
        if "PLASM_MANAGED_SIM_CHILD" not in os.environ:
            subprocess.run(
                [sys.executable, "-I", "-B", ROOT / "tests/verification/run.py", self.id()],
                env={**os.environ, "PLASM_MANAGED_SIM_CHILD": "1"},
                check=True,
                timeout=60,
            )
            return
        args = self.linux(managed=True, planned=planned)
        lib = ct.CDLL(str(args.lib))
        ct.c_uint32.in_dll(lib, "ht_mode").value = hs_sim.HT_MODE_RO
        with patch.object(hs_sim, "HERE", self.folder):
            swap = hs_sim.Swapper(args)
            if planned:
                self.planned_backend(swap.ctx, swap.sim, swap.kernarg, swap.prepare, swap.exact)
            else:
                self.managed_backend(swap.lib, swap.ctx, swap.sim, swap.kernarg, swap.prepare, swap.exact)
            self.assertTrue(swap.finish(), swap.why)

    def test_lost_batch_owner(self):
        # Isolate KFD's fixed mappings from the other simulator runs.
        if "PLASM_LOSS_CHILD" not in os.environ:
            subprocess.run(
                [sys.executable, "-I", "-B", ROOT / "tests/verification/run.py", self.id()],
                env={**os.environ, "PLASM_LOSS_CHILD": "1"},
                check=True,
                timeout=90,
            )
            return
        records = []

        def loss(capacity, start, end, rc, latched):
            records.append((capacity, start, end, rc, latched))

        args = self.linux(small_ring=True)
        with patch.object(hs_sim, "HERE", self.folder):
            self.assertTrue(hs_sim.scenario_ring_dead_core(args, "linux-loss", lib_path=args.lib, observe_loss=loss))
        folder = self.folder / "firmware-loss"
        folder.mkdir()
        (folder / "hotswap_k").symlink_to(self.folder / "build", target_is_directory=True)
        args = SimpleNamespace(nasm=core.NASM, build=folder, objdump=OBJDUMP, verbose=False)
        self.assertTrue(bm.scenario_ring_dead(args, "firmware-loss", through_core=True, observe_loss=loss))
        # Model the consumed, fully executed prefix at the control
        # boundary. Observe the actual latch after each operation.
        self.assertEqual(len(records), 8)
        cases = []
        for group in (records[:4], records[4:]):
            cap, cursor = group[0][:2]
            self.assertEqual({r[:2] for r in group}, {(cap, cursor)})
            ops, replies = [fields("lost-pm4", cap, cursor)], []
            status = {0: "success", -23: "failed"}
            before = 1
            for op, (_, _, end, rc, lost) in zip(("quiesce", "quiesce", "finish", "finish"), group, strict=True):
                # Linux emits an additional completion fence on each
                # call. Firmware reports the loss without another kick.
                if cap == 4096:
                    self.assertEqual(end, cursor + 10)
                    ops.extend(["fence 10", fields("arrive", end)])
                    replies.extend(
                        [fields("ok", end, cursor, end, cursor, before), fields("ok", end, end, end, end, before)]
                    )
                else:
                    self.assertEqual(end, cursor)
                ops.append(op)
                replies.append(fields(status[rc], end, end, end, end, lost))
                cursor, before = end, lost
            cases.append((" | ".join(ops), " | ".join(replies)))
        compare(PLASM, cases)

    def test_linux(self):
        args = self.linux()
        with patch.object(hs_sim, "HERE", self.folder):
            swap = hs_sim.Swapper(args)

            def dispatch(lds):
                swap.prepare()
                self.assertEqual(swap.lib.hs_enqueue(swap.ctx, 0, swap.kernarg, swap.N, -1, lds), 0)
                self.assertEqual(swap.lib.hs_sync(swap.ctx), 0)
                return [g for g in range(4) if swap.exact(g)]

            self.check_dispatches(swap.lib, swap.ctx, swap.sim, dispatch)
            self.assertTrue(swap.finish(), swap.why)


class Managed(unittest.TestCase):
    """Specification cases. The mock and simulators implement the raw interface."""

    def test_copy(self):
        ops = ["copy gfx1201 pm4", "stage 0 0 1 ok", "promote 0 1 1 ok", "begin 7"]
        expected = ["ok 1 1 0 0 SFFF", "ok 2 2 1 0 AFFF", "opened 1 2 2 1 0 AFFF"]
        for n, clear, threads in [(1024, 1, 256), (1028, 0, 512), (73728, 0, 18432)]:
            args = fields(n, n, 4096, 4 * n, 2**32, 4 * n, 1, 1, 1)
            ops.append(f"enqueue 7 1 2 0 1 {args}")
            expected.append(fields("packet 1", clear, threads, "2 2 1 0 AFFF"))
        ops.extend(["close 7 1 2", "finish 7 1 2 1"])
        expected.extend(["closed 2 2 1 0 AFFF", "success 2 2 1 0 AFFF"])
        compare(HS, [(" | ".join(ops), " | ".join(expected))])

    def test_copy_mismatch(self):
        compare(
            HS,
            [
                (
                    "copy gfx1201 pm4 | begin 7 | enqueue 7 1 1 0 1 1024 1028 0 4112 8192 4112 1 1 1 | close 7 1 1 | finish 7 1 1 1",
                    "opened 1 1 1 0 0 FFFF | lost 1 1 0 0 FFFF | closed 1 1 0 0 FFFF | failed 1 1 0 0 FFFF",
                )
            ],
        )

    def test_layout(self):
        compare(
            HS,
            [
                ("layout 260 260 256 4 4096 8192 2 1", "ok"),
                ("layout 260 260 256 4 4096 8192 9 0", "ok"),
                ("layout 259 260 256 4 4096 8192 2 1", "denied"),
                ("layout 260 260 252 8 4096 8192 2 1", "denied"),
                ("layout 261 261 256 5 4096 8192 2 1", "denied"),
                ("layout 260 260 256 4 4096 8193 2 1", "denied"),
                ("layout 260 260 256 4 4096 4356 2 1", "denied"),
                ("layout 260 260 256 4 4097 12288 2 1", "denied"),
                ("layout 260 260 256 4 4096 8192 10 1", "denied"),
                ("layout 260 260 256 4 4096 8192 2 0", "denied"),
                ("layout 4294967296 4294967296 256 4294967040 4096 8589934592 2 1", "denied"),
            ],
        )

    def test_batch(self):
        compare(
            HS,
            [
                (
                    (
                        "batch gfx1201 pm4 | stage 0 0 1 ok | stage 1 1 2 ok | promote 0 1 1 ok | begin 7"
                        " | enqueue 7 1 2 0 1024 0 1 | promote 1 2 2 ok | enqueue 7 1 2 1 1024 0 1"
                        " | close 7 1 2 | finish 7 1 2 1 | promote 1 2 2 ok | rollback 0 ok"
                    ),
                    (
                        "ok 1 1 0 0 SFFF | ok 1 1 0 0 SSFF | ok 2 2 1 0 ASFF | opened 1 2 2 1 0 ASFF"
                        " | packet 1 1 2 2 1 0 ASFF | denied 2 2 1 0 ASFF | packet 0 0 2 2 1 0 ASFF"
                        " | closed 2 2 1 0 ASFF | success 2 2 1 0 ASFF | ok 3 3 1 2 AAFF | ok 4 4 0 2 RAFF"
                    ),
                ),
                (
                    (
                        "batch gfx950 aql | begin 8 | enqueue 8 1 1 0 256 0 0 | enqueue 8 1 1 0 256 0 1"
                        " | close 8 1 1 | finish 8 1 1 0 | finish 8 1 1 1 | begin 8 | enqueue 8 2 1 0 256 0 1"
                    ),
                    (
                        "opened 1 1 1 0 0 FFFF | lost 1 1 0 0 FFFF | lost 1 1 0 0 FFFF"
                        " | closed 1 1 0 0 FFFF | waiting 1 1 0 0 FFFF | failed 1 1 0 0 FFFF"
                        " | opened 2 1 1 0 0 FFFF | packet 0 1 1 1 0 0 FFFF"
                    ),
                ),
            ],
        )

    def test_clear_after_publication_and_recovery(self):
        # Consume the prior clear before every change. The first packet in
        # each new epoch must use the new image and carry a fresh clear.
        first = "2 2 1 0 ASFF"
        second = "3 3 1 2 AAFF"
        golden = "4 0 0 0 RRFF"
        events = [
            ("stage 0 0 1 ok", "ok", "1 1 0 0 SFFF"),
            ("stage 1 1 2 ok", "ok", "1 1 0 0 SSFF"),
            ("promote 0 1 1 ok", "ok", first),
            ("begin 7", "opened 1", first),
            ("enqueue 7 1 2 0 1028 0 1", "packet 1 1", first),
            ("close 7 1 2", "closed", first),
            ("finish 7 1 2 1", "success", first),
            ("promote 1 2 2 ok", "ok", second),
            ("begin 7", "opened 2", second),
            ("enqueue 7 2 3 1 1028 0 1", "packet 2 1", second),
            ("close 7 2 3", "closed", second),
            ("finish 7 2 3 1", "success", second),
            ("rollback 1 stream", "rebind", second),
            ("begin 7", "denied", second),
            ("recover 1 1", "recovered", second),
            ("begin 7", "opened 3", second),
            ("enqueue 7 3 3 1 1028 0 1", "packet 2 1", second),
            ("emergency ok", "ok", golden),
            ("begin 7", "denied", golden),
            ("recover 1 1", "recovered", golden),
            ("begin 7", "opened 4", golden),
            ("enqueue 7 4 4 1 1028 0 1", "packet 0 1", golden),
            ("enqueue 7 4 4 0 1028 0 1", "packet 0 0", golden),
        ]
        query = " | ".join(["batch gfx1201 pm4", *(op for op, _, _ in events)])
        expected = " | ".join(fields(reply, state) for _, reply, state in events)
        compare(HS, [(query, expected)])

    def test_minimum_and_emergency(self):
        compare(
            HS,
            [
                (
                    (
                        "batch gfx1201 pm4 | stage 0 0 3 ok | promote 0 1 1 ok | begin 7 | enqueue 7 1 2 0 1028 0 1"
                        " | close 7 1 2 | finish 7 1 2 1 | begin 7 | enqueue 7 2 2 0 1028 8192 1 | emergency timeout"
                        " | finish 7 2 2 1 | begin 7 | recover 0 1 | recover 1 0 | recover 1 1 | release 0 1"
                    ),
                    (
                        "ok 1 1 0 0 SFFF | ok 2 2 3 0 AFFF | opened 1 2 2 3 0 AFFF | lost 2 2 3 0 AFFF"
                        " | closed 2 2 3 0 AFFF | failed 2 2 3 0 AFFF | opened 2 2 2 3 0 AFFF | packet 3 1 2 2 3 0 AFFF"
                        " | drain 3 0 0 0 DFFF | denied 3 0 0 0 DFFF | denied 3 0 0 0 DFFF"
                        " | denied 3 0 0 0 DFFF | denied 3 0 0 0 DFFF | recovered 3 0 0 0 RFFF | ok 3 0 0 0 FFFF"
                    ),
                ),
            ],
        )

    def test_completion(self):
        ops = [
            ("begin 7", "opened 1"),
            ("finish 7 1 1 1", "denied"),
            ("close 7 1 1", "closed"),
            ("finish 7 1 1 1", "failed"),
            ("begin 7", "opened 2"),
            ("enqueue 7 1 1 0 1024 0 1", "denied"),
            ("enqueue 8 2 1 0 1024 0 1", "denied"),
            ("enqueue 7 2 2 0 1024 0 1", "denied"),
            ("enqueue 7 2 1 0 1024 0 1", "packet 0 1"),
            ("close 7 2 1", "closed"),
            ("enqueue 7 2 1 0 1024 0 1", "denied"),
            ("finish 7 2 1 0", "waiting"),
            ("begin 7", "denied"),
            ("finish 7 2 1 1", "success"),
            ("finish 7 2 1 1", "denied"),
        ]
        query = " | ".join(["batch gfx942 aql", *(op for op, _ in ops)])
        expected = " | ".join(f"{reply} 1 1 0 0 FFFF" for _, reply in ops)
        compare(HS, [(query, expected)])

    def test_receipts_and_reuse(self):
        cases = [
            (f"batch gfx1151 pm4 | stage 0 0 1 {fault}", "denied 1 1 0 0 FFFF")
            for fault in ["rules", "untrusted", "changed", "writable", "queue"]
        ]
        cases.append(
            (
                "batch gfx1250 aql | stage 0 0 1 ok | promote 0 1 1 ok | promote 0 1 1 ok | promote 0 1 2 ok | emergency ok | promote 0 1 1 ok",
                "ok 1 1 0 0 SFFF | ok 2 2 1 0 AFFF | denied 2 2 1 0 AFFF | denied 2 2 1 0 AFFF | ok 3 0 0 0 RFFF | denied 3 0 0 0 RFFF",
            )
        )
        cases.append(
            (
                (
                    "batch gfx1201 pm4 | stage 0 0 1 ok | release 0 1 | stage 0 0 2 ok"
                    " | release 0 1 | promote 0 1 1 ok | promote 0 2 1 ok | rollback 0 ok | promote 0 2 1 ok"
                ),
                (
                    "ok 1 1 0 0 SFFF | ok 1 1 0 0 FFFF | ok 1 1 0 0 SFFF | denied 1 1 0 0 SFFF"
                    " | denied 1 1 0 0 SFFF | ok 2 2 2 0 AFFF | ok 3 3 0 0 RFFF | denied 3 3 0 0 RFFF"
                ),
            )
        )
        compare(HS, cases)
