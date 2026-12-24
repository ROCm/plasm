# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Single-slot restore histories against the serving assembly and a delayed copy queue."""

import ctypes as ct
import tempfile
import unittest
from pathlib import Path

from replay import PLASM, ROOT, assemble, compare, fields, link, predict

U32, U64, PTR = ct.c_uint32, ct.c_uint64, ct.c_void_p
ADDR, BUFFER = ct.addressof, ct.create_string_buffer
SUBMIT = ct.CFUNCTYPE(U64, PTR, U32, U32, U32, PTR)
DONE = ct.CFUNCTYPE(U64, PTR)


def build(folder, offload):
    objects = [
        assemble(
            folder, path, includes=["serving"], defines=["KV_SWA_WINDOW_DEFAULT=128", "KV_SWA_MAX_PAGES_DEFAULT=8"]
        )
        for path in [Path(f"serving/{name}.asm") for name in ("paged_kv", "radix_tree", "kv_host_tier", "scheduler")]
        + [offload]
    ]
    lib = ct.CDLL(str(link(folder, offload.stem, objects)))
    for name, args in {
        "kv_pool_init": [PTR, U32, PTR],
        "kv_pool_alloc": [PTR],
        "kv_pool_free_count": [PTR],
        "radix_init": [PTR, U32, U32, PTR, PTR, PTR],
        "radix_hash_block": [U64, PTR],
        "radix_match_prefix": [PTR, PTR, U32, PTR, PTR, PTR],
        "radix_match_prefix_swa": [PTR, PTR, U32, PTR, PTR, PTR],
        "radix_insert": [PTR, PTR, U32, PTR, PTR],
        "sched_init": [PTR, PTR],
        "sched_submit_req": [PTR, U64, PTR, U32, U32, U32],
        "sched_build_batch": [PTR, PTR],
        "sched_step_complete": [PTR, U32, U32, U32],
        "host_tier_init": [PTR, PTR, U32, PTR, PTR, U64],
        "host_tier_put_begin": [PTR, U64, PTR],
        "host_tier_put_end": [PTR, U32],
        "kv_offload_init": [PTR],
        "kv_offload_plan_restore": [PTR, PTR],
        "kv_offload_plan_release": [PTR, PTR],
        "kv_offload_restore_begin": [PTR] * 5,
        "kv_offload_restore_state": [PTR, U32],
        "kv_offload_restore_cancel": [PTR, U32],
        "kv_offload_restore_finish": [PTR, U32],
        "kv_offload_poll": [PTR],
    }.items():
        getattr(lib, name).argtypes = args
    lib.radix_hash_block.restype = U64
    return lib


class Restore(unittest.TestCase):
    def exercise(self, lib):
        # Exactly one page per tier. A second successful allocation during a delay
        # would have to reuse the pending copy's destination.
        pools = [BUFFER(32) for _ in range(4)]
        arenas = [BUFFER(6) for _ in pools]
        for pool, arena in zip(pools, arenas, strict=True):
            lib.kv_pool_init(pool, 1, arena)
        tree, memory = BUFFER(128), BUFFER(4 * 132 + 8 * 16)
        self.assertEqual(lib.radix_init(tree, 4, 8, memory, *pools[:2]), 0)
        tiers, metadata = [BUFFER(128) for _ in range(2)], [BUFFER(4 * 16 + 96) for _ in range(2)]
        host, device = [U64(17), U64(93)], [U64(), U64()]
        tokens = (U32 * 17)(*range(17))
        digest = lib.radix_hash_block(0xCBF29CE484222325, tokens)
        for i in range(2):
            self.assertEqual(lib.host_tier_init(tiers[i], metadata[i], 4, pools[i + 2], ADDR(host[i]), 8), 0)
            self.assertEqual(lib.host_tier_put_begin(tiers[i], digest, tokens), 0)
            lib.host_tier_put_end(tiers[i], 0)

        copies = []
        completed = limit = 0

        @SUBMIT
        def submit(_ctx, direction, pool, page, address):
            if len(copies) == limit:
                return 0
            copies.append((direction, pool, page, address))
            return len(copies)

        done = DONE(lambda _ctx: completed)
        ops, recs, slot = BUFFER(2 * 32), BUFFER(80), (U32 * 20)()
        # OffloadEngine in kv_offload.asm, through the three u32 capacities at 0x78.
        engine = (U64 * 24)(
            ADDR(tree),
            *map(ADDR, tiers),
            *map(ADDR, pools[:2]),
            0,
            0,
            8,
            8,
            0,
            ct.cast(submit, PTR).value,
            ct.cast(done, PTR).value,
            ADDR(ops),
            ADDR(recs),
            ADDR(slot),
        )
        (U32 * 3).from_buffer(engine, 0x78)[:] = (2, 1, 1)
        self.assertEqual(lib.kv_offload_init(engine), 0)
        nodes, pids, hashes = U32(), U32(), U64()
        sources, pinned = (U32 * 8)(), (U32 * 8)()
        # OffloadPlanReq for one complete 16-token page and the next token.
        request = (U64 * 11)(
            ADDR(tree),
            *map(ADDR, tiers),
            ADDR(tokens),
            ADDR(nodes),
            ADDR(pids),
            ADDR(hashes),
            17,
            0,
            ADDR(sources),
            ADDR(pinned),
        )
        plan, full, window = BUFFER(40), U32(), U32()
        trace, seen = ["restore"], []

        # Project each destination onto the lease model. An accepted plan
        # transfers an existing page to the slot. Publication first takes
        # the radix reference. Compare at assembly call boundaries.
        lease = ["lease"]

        def project(*operations):
            lease.extend(operations)
            want = predict(PLASM, [" | ".join(lease)])[0].split(" | ")[-1]
            for arena, pool in zip(arenas[:2], pools[:2], strict=True):
                actual = fields(
                    lib.kv_pool_free_count(pool),
                    ct.c_uint16.from_buffer(arena, 4).value,
                    slot[18],
                    int(slot[0] != 0),
                    slot[1],
                    int(slot[0] == 3),
                )
                self.assertEqual(actual, want, lease)

        def observe(event, status):
            trace.append(event)
            state, pending, generation = slot[0], slot[1], slot[18]
            self.assertEqual(lib.kv_offload_restore_state(engine, generation << 16), state)
            seen.append(fields(status, generation, int(state != 0), pending, int(state == 3)))
            if status == "caller":
                project("alloc", event, "release")
            elif status == "admitted":
                project("alloc", event)
            elif status == "publish":
                project("retain", event)
            else:
                project(event)

        def begin(accepted):
            nonlocal limit
            self.assertEqual(lib.kv_offload_plan_restore(request, plan), 1)
            limit = len(copies) + accepted
            result = lib.kv_offload_restore_begin(engine, request, plan, ADDR(full), ADDR(window))
            if result < 0:
                self.assertEqual(result, -1)
                self.assertEqual([lib.kv_pool_free_count(p) for p in pools[:2]], [1, 1])
                self.assertEqual([U32.from_buffer(t, 0x48).value for t in tiers], [0, 0])
                lib.kv_offload_plan_release(request, plan)
            else:
                self.assertEqual(result, slot[18] << 16)
            observe(fields("start", accepted, int(accepted < 2)), "caller" if result < 0 else "admitted")
            return result

        def pressure():
            self.assertEqual(lib.kv_offload_poll(engine), 0)
            for pool in pools[:2]:
                self.assertEqual(lib.kv_pool_alloc(pool), -1, "premature destination reuse")
            project("alloc")
            self.assertEqual([U32.from_buffer(t, 0x48).value for t in tiers], [0, 0])

        def complete(rid):
            nonlocal completed
            direction, pool, page, address = copies[completed]
            self.assertEqual((direction, page, address), (1, 0, ADDR(host[pool])))
            ct.memmove(ADDR(device[pool]), address, 8)
            completed += 1
            self.assertEqual(lib.kv_offload_poll(engine), 1)
            observe(fields("complete", rid >> 16), "discard" if slot[0] == 0 else "landed")

        def released():
            self.assertEqual([U32.from_buffer(t, 0x48).value for t in tiers], [1, 1])
            self.assertEqual([lib.kv_pool_free_count(p) for p in pools[:2]], [1, 1])

        self.assertEqual(begin(0), -1)
        released()
        first = begin(1)
        self.assertEqual(lib.kv_offload_restore_finish(engine, first), -2)
        observe("finish 1", "denied")
        pressure()
        complete(first)
        released()
        second = begin(2)
        lib.kv_offload_restore_cancel(engine, first)
        observe("cancel 1", "denied")
        lib.kv_offload_restore_cancel(engine, second)
        observe("cancel 2", "marked")
        pressure()
        complete(second)
        pressure()
        complete(second)
        released()
        last = begin(2)
        complete(last)
        complete(last)
        self.assertGreaterEqual(lib.kv_offload_restore_finish(engine, last), 0)
        observe("finish 3", "publish")
        self.assertEqual(lib.radix_match_prefix(tree, tokens, 16, None, None, ADDR(nodes)), 1)
        self.assertEqual([word.value for word in device], [17, 93])
        compare(PLASM, [(" | ".join(trace), " | ".join(seen))])

        # Refusal to retain a resident window page yields an empty plan.
        refs = ct.c_uint16.from_buffer(arenas[1], 4)
        self.assertEqual(refs.value, 1)
        refs.value = 65535
        self.assertEqual(lib.kv_offload_plan_restore(request, plan), 0)
        lib.kv_offload_plan_release(request, plan)
        self.assertEqual(refs.value, 65535)
        refs.value = 1
        # The prefix is now resident, so these admissions need no new copies.
        # Exercise actual slot reuse up to the model's session retirement point.
        for generation in range(4, 32768):
            self.assertEqual(lib.kv_offload_plan_restore(request, plan), 1)
            rid = lib.kv_offload_restore_begin(engine, request, plan, ADDR(full), ADDR(window))
            self.assertEqual(rid, generation << 16)
            self.assertEqual(lib.kv_offload_restore_state(engine, rid), 2)
            lib.kv_offload_restore_cancel(engine, rid)
        compare(PLASM, [("restore 32767 | start 0 0", "caller 32767 0 0 0")])
        self.assertEqual(lib.kv_offload_plan_restore(request, plan), 1)
        rid = lib.kv_offload_restore_begin(engine, request, plan, ADDR(full), ADDR(window))
        self.assertEqual(rid, -1)
        self.assertEqual(slot[18], 32767)
        self.assertEqual(lib.kv_offload_restore_state(engine, first), 0)
        lib.kv_offload_plan_release(request, plan)
        self.assertEqual(refs.value, 1)
        # Exhausting one slot must not disable the remaining slots.
        slots = (U32 * 40)()
        engine[14] = ADDR(slots)
        U32.from_buffer(engine, 0x80).value = 2
        self.assertEqual(lib.kv_offload_init(engine), 0)
        slots[18] = 32767
        self.assertEqual(lib.kv_offload_plan_restore(request, plan), 1)
        rid = lib.kv_offload_restore_begin(engine, request, plan, ADDR(full), ADDR(window))
        compare(
            PLASM,
            [
                ("restore-id 1 1", str(rid)),
                ("restore-id 0 32767", str(generation << 16)),
                ("restore-id 65536 1", "refused"),
                ("restore-id 1 32768", "refused"),
            ],
        )
        self.assertEqual(lib.kv_offload_restore_state(engine, first), 0)
        lib.kv_offload_restore_cancel(engine, rid)
        self.assertEqual(refs.value, 1)

    def test_cancel_and_reuse(self):
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            source = ROOT / "serving/kv_offload.asm"
            self.exercise(build(folder, source))

            # The same schedule must catch freeing the restore as soon as it is cancelled.
            original = source.read_text()
            needle = ".copying:\n    mov     dword [rax + RestoreRec.state], RS_CANCELLED"
            self.assertEqual(original.count(needle), 1)
            mutant = folder / "early.asm"
            mutant.write_text(original.replace(needle, ".copying:\n    jmp     ofl_restore_release"))
            bad = build(folder, mutant)
            with self.assertRaisesRegex(AssertionError, "premature destination reuse|lease"):
                self.exercise(bad)


NULL = 2**32 - 1


class Scheduler(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        folder = tempfile.TemporaryDirectory()
        cls.addClassCleanup(folder.cleanup)
        cls.lib = build(Path(folder.name), ROOT / "serving/kv_offload.asm")

    def pool_pair(self, cap, n):
        pools, arenas, rows = [], [], []
        for _ in range(2):
            pool, arena = BUFFER(32), BUFFER(cap * 6)
            self.lib.kv_pool_init(pool, cap, arena)
            rows.append((U32 * cap)(*[self.lib.kv_pool_alloc(pool) for _ in range(n)]))
            self.assertEqual(rows[-1][:n], list(range(n)))
            pools.append(pool)
            arenas.append(arena)
        return pools, arenas, rows

    def test_commit(self):
        cases = []
        for old in (0, 1, 15, 16, 17, 31, 63):
            for pending in (1, 4, 8, 17):
                for accepted in (*range(pending + 1), NULL):
                    pages = (old + pending + 15) // 16
                    pools, arenas, rows = self.pool_pair(pages, pages)
                    req = (U32 * 32)()
                    req[2], req[6], req[7], req[12], req[13] = 3, old, 1024, pages, pending
                    sched = (U64 * 16)(ADDR(req), *map(ADDR, rows), *map(ADDR, pools), 0, 1 + (pages << 32))
                    self.assertEqual(self.lib.sched_step_complete(sched, 0, accepted, 0), 3)
                    cases.append((fields("commit", old, pending, accepted), fields(req[6], req[12])))
                    self.assertEqual((req[8], req[13]), (min(accepted, pending), 0))
                    for row, pool, arena in zip(rows, pools, arenas, strict=True):
                        self.assertEqual(row[:], list(range(req[12])) + [NULL] * (pages - req[12]))
                        self.assertEqual(self.lib.kv_pool_free_count(pool), pages - req[12])
                        counts = (ct.c_uint16 * pages).from_buffer(arena, 4 * pages)
                        self.assertEqual(counts[:], [1] * req[12] + [0] * (pages - req[12]))
        for old in (2**32 - 16, NULL):
            req[6], req[13] = old, 1
            before = bytes(req)
            self.assertEqual(self.lib.sched_step_complete(sched, 0, 1, 0), -1)
            self.assertEqual(bytes(req), before)
            cases.append((fields("commit", old, 1, 1), "refused"))
        compare(PLASM, cases)

    def test_prefix(self):
        n = 12
        cached = list(range(16 * n))
        tokens = (U32 * len(cached))(*cached)
        for holes in ([], [0], [4], [2, 9], [0, 11], [1, 2, 7, 8]):
            pools, _arenas, rows = self.pool_pair(n, n)
            tree, memory = BUFFER(128), BUFFER(16 * 132 + 32 * 16)
            self.assertEqual(self.lib.radix_init(tree, 16, 32, memory, *pools), 0)
            for i in holes:
                rows[1][i] = NULL
            self.assertGreaterEqual(self.lib.radix_insert(tree, tokens, len(cached), *rows), 0)
            resident = [i for i in range(n) if i not in holes]
            for diff in (0, 15, 16, 48, 127, 128, 174, 191, 192):
                q = cached.copy()
                if diff < len(q):
                    q[diff] += 1
                queries = [
                    " | ".join(
                        [
                            "prefix 128",
                            fields("query", *q),
                            fields("cached", *cached[: 16 * h]),
                            fields("resident", *resident),
                        ]
                    )
                    for h in range(1, n + 1)
                ]
                answers = predict(PLASM, queries)
                want = max([i for i, a in enumerate(answers, 1) if a == "ok"], default=0)
                out = [(U32 * n)(*([NULL] * n)) for _ in range(2)]
                tail = U32()
                got = self.lib.radix_match_prefix_swa(tree, (U32 * len(q))(*q), len(q), *out, ADDR(tail))
                self.assertEqual(got, want, (diff, holes))
                self.assertEqual(tail.value, got - 1 if got else NULL)
                for row, seen in zip(rows, out, strict=True):
                    self.assertEqual(seen[:], row[:got] + [NULL] * (n - got))

    def test_retain_rollback(self):
        for tier in (0, 1):
            pools, arenas, rows = self.pool_pair(8, 2)
            tree, memory = BUFFER(128), BUFFER(4 * 132 + 8 * 16)
            tokens = (U32 * 33)(*range(33))
            self.assertEqual(self.lib.radix_init(tree, 4, 8, memory, *pools), 0)
            refs = [(ct.c_uint16 * 8).from_buffer(arena, 32) for arena in arenas]
            refs[tier][0] = 65535
            self.assertEqual(self.lib.radix_insert(tree, tokens, 32, *rows), -1)
            self.assertEqual([r[0] for r in refs], [65535 if i == tier else 1 for i in range(2)])
            self.assertEqual(self.lib.radix_match_prefix(tree, tokens, 32, None, None, None), 0)
            refs[tier][0] = 1
            self.assertGreaterEqual(self.lib.radix_insert(tree, tokens, 32, *rows), 0)
            refs[tier][1] = 65535
            entries = (U32 * 32)()
            full, swa = (U32 * 8)(), (U32 * 8)()
            cfg = (U64 * 8)(*map(ADDR, [entries, full, swa, *pools, tree]), 1 + (8 << 32), 16 + (1 << 32))
            sched, batch, meta, tiles = BUFFER(256), (U64 * 256)(), BUFFER(2048), BUFFER(2048)
            batch[5], batch[6] = ADDR(meta), ADDR(tiles)
            self.assertEqual(self.lib.sched_init(sched, cfg), 0)
            self.assertEqual(self.lib.sched_submit_req(sched, 1, tokens, 33, 4, 1), 0)
            self.assertEqual(self.lib.sched_build_batch(sched, batch), 16)
            self.assertEqual(entries[11], 0)
            for i, r in enumerate(refs):
                self.assertEqual(r[:2], [2, 65535 if i == tier else 2])
