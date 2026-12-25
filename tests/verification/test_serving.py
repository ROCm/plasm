# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Single-slot restore histories against the serving assembly and a delayed copy queue."""

import ctypes as ct
import tempfile
import unittest
from pathlib import Path

from replay import PLASM, ROOT, assemble, compare, fields, link

U32, U64, PTR = ct.c_uint32, ct.c_uint64, ct.c_void_p
ADDR, BUFFER = ct.addressof, ct.create_string_buffer
SUBMIT = ct.CFUNCTYPE(U64, PTR, U32, U32, U32, PTR)
DONE = ct.CFUNCTYPE(U64, PTR)


def build(folder, offload):
    objects = [
        assemble(
            folder, path, includes=["serving"], defines=["KV_SWA_WINDOW_DEFAULT=128", "KV_SWA_MAX_PAGES_DEFAULT=8"]
        )
        for path in [Path(f"serving/{name}.asm") for name in ("paged_kv", "radix_tree", "kv_host_tier")] + [offload]
    ]
    lib = ct.CDLL(str(link(folder, offload.stem, objects)))
    for name, args in {
        "kv_pool_init": [PTR, U32, PTR],
        "kv_pool_alloc": [PTR],
        "kv_pool_free_count": [PTR],
        "radix_init": [PTR, U32, U32, PTR, PTR, PTR],
        "radix_hash_block": [U64, PTR],
        "radix_match_prefix": [PTR, PTR, U32, PTR, PTR, PTR],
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

        def observe(event, status):
            trace.append(event)
            state, pending, generation = slot[0], slot[1], slot[18]
            self.assertEqual(lib.kv_offload_restore_state(engine, generation << 16), state)
            seen.append(fields(status, generation, int(state != 0), pending, int(state == 3)))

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
        if rid == -1:
            lib.kv_offload_plan_release(request, plan)
        else:
            self.assertEqual(rid, first)
            lib.kv_offload_restore_cancel(engine, rid)
            print("Restore ID recurs after 32767 further admissions. Callers must retire stale IDs.")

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
            with self.assertRaisesRegex(AssertionError, "premature destination reuse"):
                self.exercise(bad)
