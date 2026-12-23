# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""CPU-only comparisons with the assembly loader and the two gfx1201 backends."""

import ctypes as ct
import random
import struct
import sys
import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import patch

from replay import HS, LLVM, PLASM, ROOT, assemble, compare, fields, link, predict

RUNTIME = Path("arch/gfx1201/runtime")
KERNELS = Path("arch/gfx1201/tests/hotswap")
sys.path[:0] = [str(ROOT / p) for p in ("hotswap/tests", "baremetal/tests", KERNELS)]
import hs_sim
import test_hotswap_bm as bm
import test_hotswap_core as core
from test_hotswap_core import kbundle as kb

OBJDUMP = str(LLVM / "llvm-objdump")


def fixtures(folder, target, queue, *, real):
    """Use the verifier itself for every positive receipt, including the mock backend."""
    images = {}
    for gen in range(4 if real else 2):
        if real:
            sym = f"k_hs_gen{gen}"
            src = ROOT / KERNELS / f"{sym}.s"
        else:
            sym = "k_tiny"
            src = core.tiny_kernel(target, lds=256 * gen)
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
            lds_dyn_max=8192 if gen == 3 else 0,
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
            cls.lib = core.build_lib("mock", ("-DHS_TEST_HOOKS",))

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
        fx = core.Fixture(lib, backend=backend, cells=4)
        fx.zero_counters()
        self.assertEqual(fx.init(), 0)
        for slot in (0, 1):
            self.assertGreater(fx.golden_add(slot, *images[0]), 0)
        self.assertEqual(fx.seal(), 0)
        statuses = {
            0: "ok",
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
            if op == "emergency":
                self.assertEqual("rebind" in calls, backend == "hs_mock_backend_full" and old != tables[0], line)
            for call, table in log:
                if call == "drain":
                    self.assertEqual(table, tables[0] if op == "emergency" else old, line)
            self.assertIn(fx.active(), tables)
            epoch = ct.c_uint64.from_address(fx.active() + layout["HST_EPOCH"]).value
            gens = [fx.entry(i)["generation"] for i in (0, 1)]
            cells = "".join(states[fx.cell_state(i)] for i in range(4))
            seen.append(fields(status, fx.q(layout["HSX_EPOCH_SEQ"]), epoch, *gens, cells))
        compare(HS, [(" | ".join([header, *steps]), " | ".join(seen))])
        self.assertEqual(lib.hs_sync(fx.ctx_p), 0)
        # The mock's mid-sequence counter assumes every drain succeeds.
        for name in ("hs_mock_stale", "hs_mock_overlap", "hs_mock_unproved"):
            self.assertEqual(fx.counter(name), 0, name)

    def random_histories(self, header, images, backend):
        for seed in range(8):
            with self.subTest(backend=backend, seed=seed):
                self.mock_trace(header, images, backend, registry_steps(seed, len(images)))

    def test_mock_queues(self):
        tiny = self.folder / "tiny"
        tiny.mkdir()
        for target in kb.TARGETS.values():
            for q in target.queue_kinds():
                with self.subTest(target=target.name, queue=q):
                    images = fixtures(tiny, target, q, real=False)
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

    def firmware(self, *, expose_reclaim=False):
        # Each shared object has its own queue and fence counters.
        folder = self.folder / self._testMethodName
        folder.mkdir()
        (folder / "hotswap_k").symlink_to(self.folder / "build", target_is_directory=True)
        args = SimpleNamespace(nasm=core.NASM, build=folder)
        if expose_reclaim:
            # Observe a single reclaim before the writer can enter its retry loop.
            (folder / "hotswap_host.asm").write_text('global amd_m2_ring_reclaim\n%include "tests/hotswap_host.asm"\n')
            with patch.object(bm, "HERE", folder):
                return bm.BareMetalSim(bm.build(args), OBJDUMP, quiet=True)
        return bm.BareMetalSim(bm.build(args), OBJDUMP, quiet=True)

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
        # The refused sync takes a sequence number without publishing its fence.
        self.assertEqual((seq.value, w.value, sim.published), (2, marker, marker))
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
        self.assertEqual((seq.value, marker, sim.executed), (3, start + 10, start + 10))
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
        self.assertEqual((seq.value, sim.published, sim.executed), (4, mark + 8, mark + 8))
        self.assertEqual(struct.unpack_from("<Q", sim.vram, bm.FENCE_OFF)[0], 4)
        observe("send 8", "ok")
        send(64, 1022)
        send(37)
        self.assertEqual(w.value - floor.value, bm.RING_DWORDS - 33)
        before = w.value
        lib.amd_m2_ring_reclaim.argtypes = []
        lib.amd_m2_ring_reclaim.restype = ct.c_int
        self.assertEqual(lib.amd_m2_ring_reclaim(), 0)
        self.assertEqual(floor.value, mark, "completed engine fence must advance the read floor")
        self.assertEqual((seq.value, w.value), (4, before), "reclaim must use the existing engine fence")
        observe(f"read {mark}", "ok")
        send(50)
        self.assertEqual(w.value - floor.value, bm.RING_DWORDS - 33)
        self.assertEqual(sim.errors, [])
        compare(PLASM, [(" | ".join(trace), " | ".join(seen))])

    def test_baremetal(self):
        sim = self.firmware()
        lib = sim.lib
        self.assertEqual(lib.bm_test_main(), 0, sim.errors[:3])
        self.assertIn("BARE-METAL PASS", sim.text())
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

    def test_linux(self):
        sources = [
            RUNTIME / "kfd.asm",
            RUNTIME / "kfd_hotswap.asm",
            Path("hotswap/hotswap_core.asm"),
            KERNELS / "kfd_hotswap_test.asm",
            KERNELS / "kfd_sim_glue.asm",
        ]
        objects = [
            assemble(self.folder, src, includes=["hotswap", "hotswap/tests", RUNTIME], defines=["KFD_SIM"])
            for src in sources
        ]
        args = SimpleNamespace(lib=link(self.folder, "sim", objects), objdump=OBJDUMP)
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
