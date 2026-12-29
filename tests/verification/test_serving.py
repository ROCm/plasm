# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Restore lifetimes against the serving assembly, compiled owner and delayed copies."""

import concurrent.futures
import ctypes as ct
import functools
import itertools
import os
import re
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from replay import PLASM, ROOT, assemble, compare, fields, link, predict

sys.path.insert(0, str(ROOT / "toolchain/verify"))
import x86_call_clobber as x86

U32, U64, PTR = ct.c_uint32, ct.c_uint64, ct.c_void_p
ADDR, BUFFER = ct.addressof, ct.create_string_buffer
SUBMIT = ct.CFUNCTYPE(U64, PTR, U32, U32, U32, PTR)
DONE = ct.CFUNCTYPE(U64, PTR)


def build(folder, offload, *, expose_counter=False, scheduler=Path("serving/scheduler.asm")):
    objects = [
        assemble(
            folder, path, includes=["serving"], defines=["KV_SWA_WINDOW_DEFAULT=128", "KV_SWA_MAX_PAGES_DEFAULT=8"]
        )
        for path in [Path(f"serving/{name}.asm") for name in ("paged_kv", "radix_tree", "kv_host_tier")]
        + [scheduler, offload]
    ]
    if expose_counter:
        # Set up near-exhaustion states in private test objects only.
        subprocess.run(["objcopy", "--globalize-symbol=ofl_next_epoch", objects[-1]], check=True, timeout=5)
    lib = ct.CDLL(str(link(folder, offload.stem, objects)))
    for name, args in {
        "kv_pool_init": [PTR, U32, PTR],
        "kv_pool_alloc": [PTR],
        "kv_pool_release": [PTR, U32],
        "kv_pool_try_retain": [PTR, U32],
        "sched_cancel_req": [PTR, U32],
        "radix_insert_resume": [PTR, PTR, U32, PTR, PTR, U64],
        "radix_swa_trim": [PTR, U32, U32],
        "radix_evict_lru": [PTR, U32, U32],
        "radix_evict_lru_ex": [PTR, U32, U32, PTR, U32, PTR],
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
        "radix_try_pin_path": [PTR, U32],
        "radix_unpin_path": [PTR, U32],
        "host_tier_try_pin": [PTR, U32],
        "host_tier_unpin": [PTR, PTR, U32],
        "host_tier_lookup_run": [PTR, U64, PTR, U32, PTR],
        "host_tier_init": [PTR, PTR, U32, PTR, PTR, U64],
        "host_tier_put_begin": [PTR, U64, PTR],
        "host_tier_put_end": [PTR, U32],
        "kv_offload_init": [PTR],
        "kv_offload_renew_ids": [PTR],
        "kv_offload_plan_restore": [PTR, PTR],
        "kv_offload_plan_release": [PTR, PTR],
        "kv_offload_restore_begin64": [PTR] * 5,
        "kv_offload_restore_state64": [PTR, U64],
        "kv_offload_restore_cancel64": [PTR, U64],
        "kv_offload_restore_finish64": [PTR, U64],
        "kv_offload_poll": [PTR],
    }.items():
        getattr(lib, name).argtypes = args
    lib.kv_offload_restore_begin64.restype = ct.c_int64
    lib.kv_offload_restore_cancel64.restype = None
    lib.radix_hash_block.restype = U64
    lib.sched_cancel_req.restype = None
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
        epoch = U32.from_buffer(engine, 0x8C)
        epoch.value = 0xDEADBEEF
        self.assertEqual(lib.kv_offload_init(engine), 0)
        self.assertEqual(epoch.value, 0)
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
            self.assertEqual(lib.kv_offload_restore_state64(engine, generation << 16), state)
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
            result = lib.kv_offload_restore_begin64(engine, request, plan, ADDR(full), ADDR(window))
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
        self.assertEqual(lib.kv_offload_restore_finish64(engine, first), -2)
        observe("finish 1", "denied")
        pressure()
        complete(first)
        released()
        second = begin(2)
        lib.kv_offload_restore_cancel64(engine, first)
        observe("cancel 1", "denied")
        lib.kv_offload_restore_cancel64(engine, second)
        observe("cancel 2", "marked")
        pressure()
        complete(second)
        pressure()
        complete(second)
        released()
        last = begin(2)
        complete(last)
        complete(last)
        self.assertGreaterEqual(lib.kv_offload_restore_finish64(engine, last), 0)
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
            rid = lib.kv_offload_restore_begin64(engine, request, plan, ADDR(full), ADDR(window))
            self.assertEqual(rid, generation << 16)
            self.assertEqual(lib.kv_offload_restore_state64(engine, rid), 2)
            lib.kv_offload_restore_cancel64(engine, rid)
        compare(PLASM, [("restore 32767 | start 0 0", "caller 32767 0 0 0")])
        self.assertEqual(lib.kv_offload_plan_restore(request, plan), 1)
        rid = lib.kv_offload_restore_begin64(engine, request, plan, ADDR(full), ADDR(window))
        self.assertEqual(rid, -1)
        self.assertEqual(slot[18], 32767)
        self.assertEqual(lib.kv_offload_restore_state64(engine, first), 0)
        lib.kv_offload_plan_release(request, plan)
        self.assertEqual(refs.value, 1)
        # The identical low word is deliberately reused on the same engine.
        # The stale ID must neither identify nor release the new restore.
        self.assertEqual(lib.kv_offload_init(engine), 0)
        self.assertEqual(epoch.value, 1)
        self.assertEqual(lib.kv_offload_plan_restore(request, plan), 1)
        replacement = lib.kv_offload_restore_begin64(engine, request, plan, ADDR(full), ADDR(window))
        self.assertEqual(replacement, first | (1 << 32))
        self.assertEqual(lib.kv_offload_restore_state64(engine, first), 0)
        self.assertEqual(lib.kv_offload_restore_finish64(engine, first), -2)
        lib.kv_offload_restore_cancel64(engine, first)
        self.assertEqual(lib.kv_offload_restore_state64(engine, replacement), 2)
        lib.kv_offload_restore_cancel64(engine, replacement)
        self.assertEqual(refs.value, 1)
        counter = U32.in_dll(lib, "ofl_next_epoch")
        # A missing table with nonzero capacity must fail before allocation.
        engine[14] = 0
        before = bytes(engine), counter.value
        self.assertEqual(lib.kv_offload_init(engine), -1)
        self.assertEqual((bytes(engine), counter.value), before)
        # Demote-only engines may have no restore table.
        U32.from_buffer(engine, 0x80).value = 0
        self.assertEqual(lib.kv_offload_init(engine), 0)
        self.assertEqual(counter.value, 2)
        self.assertEqual(lib.kv_offload_renew_ids(engine), 0)
        # Exhausting one slot must not disable the remaining slots.
        slots = (U32 * 40)()
        engine[14] = ADDR(slots)
        U32.from_buffer(engine, 0x80).value = 2
        self.assertEqual(lib.kv_offload_init(engine), 0)
        slots[18] = 32767
        self.assertEqual(lib.kv_offload_plan_restore(request, plan), 1)
        rid = lib.kv_offload_restore_begin64(engine, request, plan, ADDR(full), ADDR(window))
        compare(
            PLASM,
            [
                ("restore-id 1 1", str(rid & 0xFFFFFFFF)),
                ("restore-handle 2 1 1", str(rid)),
                ("restore-id 0 32767", str(generation << 16)),
                ("restore-id 65536 1", "refused"),
                ("restore-id 1 32768", "refused"),
            ],
        )
        self.assertEqual(lib.kv_offload_restore_state64(engine, first), 0)
        self.assertEqual(lib.kv_offload_renew_ids(engine), 0)
        self.assertEqual(slots[18], 32767)
        lib.kv_offload_restore_cancel64(engine, rid)
        self.assertEqual(refs.value, 1)
        # The owner has discarded all IDs. Another pending copy still blocks renewal.
        pending = U32.from_buffer(engine, 0x88)
        pending.value = 1
        self.assertEqual(lib.kv_offload_renew_ids(engine), 0)
        pending.value = 0
        self.assertEqual(lib.kv_offload_renew_ids(engine), 1)
        self.assertEqual(slots[18::20], [0, 0])
        self.assertEqual(lib.kv_offload_plan_restore(request, plan), 1)
        renewed = lib.kv_offload_restore_begin64(engine, request, plan, ADDR(full), ADDR(window))
        self.assertEqual(renewed, (3 << 32) | (1 << 16))
        compare(PLASM, [("restore-handle 3 0 1", str(renewed))])
        self.assertEqual(lib.kv_offload_restore_state64(engine, first), 0)
        self.assertEqual(lib.kv_offload_restore_finish64(engine, first), -2)
        lib.kv_offload_restore_cancel64(engine, first)
        self.assertEqual(lib.kv_offload_restore_state64(engine, renewed), 2)
        lib.kv_offload_restore_cancel64(engine, renewed)
        self.assertEqual(lib.kv_offload_renew_ids(engine), 0)

        # Force the last allowed epoch, reuse the same slot and generation
        # as a saved handle, and try to retire the entire table once more.
        counter.value = 2**31 - 1
        epoch.value = 2**31 - 2
        slots[18] = 32767
        self.assertEqual(lib.kv_offload_renew_ids(engine), 1)
        self.assertEqual(epoch.value, 2**31 - 1)
        self.assertEqual(lib.kv_offload_plan_restore(request, plan), 1)
        last = lib.kv_offload_restore_begin64(engine, request, plan, ADDR(full), ADDR(window))
        compare(
            PLASM,
            [
                (fields("restore-handle", 2**31 - 1, 0, 1), str(last)),
                (fields("restore-handle", 2**31 - 1, 65535, 32767), str((2**31 - 1) * 2**32 + 2**31 - 1)),
                (fields("restore-handle", 2**31, 0, 1), "refused"),
            ],
        )
        for stale in (first, renewed, last & 0xFFFFFFFF, last | 2**63):
            self.assertEqual(lib.kv_offload_restore_state64(engine, stale), 0)
            self.assertEqual(lib.kv_offload_restore_finish64(engine, stale), -2)
            lib.kv_offload_restore_cancel64(engine, stale)
            self.assertEqual(lib.kv_offload_restore_state64(engine, last), 2)
        lib.kv_offload_restore_cancel64(engine, last)
        self.assertEqual(counter.value, 2**31)
        before = bytes(engine), bytes(slots)
        self.assertEqual(lib.kv_offload_init(engine), -1)
        self.assertEqual((bytes(engine), bytes(slots)), before)
        self.assertEqual(counter.value, 2**31)
        slots[18] = slots[38] = 32767
        before = bytes(engine), bytes(slots)
        self.assertEqual(lib.kv_offload_renew_ids(engine), 0)
        self.assertEqual((bytes(engine), bytes(slots)), before)
        self.assertEqual(lib.kv_offload_plan_restore(request, plan), 1)
        self.assertEqual(lib.kv_offload_restore_begin64(engine, request, plan, ADDR(full), ADDR(window)), -1)
        lib.kv_offload_plan_release(request, plan)
        self.assertEqual(refs.value, 1)
        engine[14] = 0
        U32.from_buffer(engine, 0x80).value = 0
        self.assertEqual(lib.kv_offload_init(engine), 0)
        self.assertEqual(counter.value, 2**31)

    def test_restore_instances(self):
        with tempfile.TemporaryDirectory() as tmp:
            lib = build(Path(tmp), ROOT / "serving/kv_offload.asm", expose_counter=True)
            counter = U32.in_dll(lib, "ofl_next_epoch")

            def allocate(_):
                # Separate idle engines share only the loaded allocator.
                tree = (U64 * 16)()
                pool, ops, record, restore = BUFFER(32), BUFFER(32), BUFFER(80), (U32 * 20)()
                tree[4] = ADDR(pool)
                engine = (U64 * 24)()
                engine[0] = ADDR(tree)
                engine[3] = ADDR(pool)
                engine[7] = 8
                engine[10:15] = (1, 1, ADDR(ops), ADDR(record), ADDR(restore))
                (U32 * 3).from_buffer(engine, 0x78)[:] = (1, 1, 1)
                epoch = U32.from_buffer(engine, 0x8C)
                issued = []
                for _ in range(128):
                    self.assertEqual(lib.kv_offload_init(engine), 0)
                    issued.append(epoch.value)
                    restore[18] = 32767
                    self.assertEqual(lib.kv_offload_renew_ids(engine), 1)
                    self.assertEqual(restore[18], 0)
                    issued.append(epoch.value)
                self.assertEqual(issued, sorted(issued))
                return issued

            with concurrent.futures.ThreadPoolExecutor(max_workers=8) as executor:
                values = list(itertools.chain.from_iterable(executor.map(allocate, range(8))))
            self.assertEqual(sorted(values), list(range(2048)))
            self.assertEqual(counter.value, 2048)
            cases = [(fields("issue-epoch", i), fields(epoch, i + 1)) for i, epoch in enumerate(sorted(values))]
            cases.extend(
                [
                    (fields("issue-epoch", 2**31 - 1), fields(2**31 - 1, 2**31)),
                    (fields("issue-epoch", 2**31), "refused"),
                ]
            )
            # Compare a renewal that skips other tables' allocations, a
            # stale sequence and both sides of the terminal transition.
            table = (U32 * 20)()
            engine = (U64 * 24)()
            engine[14] = ADDR(table)
            U32.from_buffer(engine, 0x80).value = 1
            epoch = U32.from_buffer(engine, 0x8C)
            for old in (0, 1, 2047, 2**31 - 2, 2**31 - 1):
                for cursor in (0, 1, 2, 2048, 2**31 - 1, 2**31, 2**32 - 1):
                    counter.value = cursor
                    table[18] = 32767
                    epoch.value = old
                    before = bytes(engine), bytes(table)
                    ok = lib.kv_offload_renew_ids(engine)
                    self.assertIn(ok, (0, 1))
                    result = "refused"
                    if not ok:
                        self.assertEqual(before, (bytes(engine), bytes(table)))
                        self.assertEqual(counter.value, cursor)
                    else:
                        result = fields(epoch.value, counter.value, table[18])
                    cases.append((fields("renew-at", cursor, old, 0, 0, 65534), result))
            compare(PLASM, cases)

    def test_renew_table(self):
        # Encode each slot as generation * 2 + busy. The caller owns no
        # handles. The owner guard itself runs in the compiled C fixture.
        cases = []
        with tempfile.TemporaryDirectory() as tmp:
            lib = build(Path(tmp), ROOT / "serving/kv_offload.asm", expose_counter=True)
            counter = U32.in_dll(lib, "ofl_next_epoch")
            for capacity in (0, 1, 2, 64):
                for first in (5, 32767):
                    for active in (None, 0, capacity - 1):
                        if active is not None and not 0 <= active < capacity:
                            continue
                        for pending in (0, 1):
                            for previous in (0, 1, 2**31 - 2, 2**31 - 1):
                                table = (U32 * (20 * capacity))()
                                table[18::20] = [first] + [32767] * (capacity - 1) if capacity else []
                                if active is not None:
                                    table[active * 20] = 1
                                engine = (U64 * 24)()
                                engine[14] = ADDR(table) if capacity else 0
                                U32.from_buffer(engine, 0x80).value = capacity
                                U32.from_buffer(engine, 0x88).value = pending
                                packed = [2 * table[i + 18] + table[i] for i in range(0, len(table), 20)]
                                epoch = U32.from_buffer(engine, 0x8C)
                                epoch.value = previous
                                counter.value = previous + 1
                                before = bytes(table)
                                renewed = lib.kv_offload_renew_ids(engine)
                                self.assertEqual(counter.value, previous + 1 + renewed)
                                self.assertIn(renewed, (0, 1))
                                if not renewed:
                                    self.assertEqual(bytes(table), before)
                                    self.assertEqual(epoch.value, previous)
                                if previous == 0:
                                    answer = fields(*table[18::20]) if renewed else "refused"
                                    cases.append((fields("renew", 0, pending, *packed), answer))
                                answer = fields(epoch.value, *table[18::20]) if renewed else "refused"
                                cases.append((fields("renew-handles", previous, 0, pending, *packed), answer))
                                answer = fields(epoch.value, counter.value, *table[18::20]) if renewed else "refused"
                                cases.append((fields("renew-at", previous + 1, previous, 0, pending, *packed), answer))
        compare(PLASM, cases)
        compare(
            PLASM,
            [
                (
                    (
                        "restore 32766 | start 1 0 | cancel 32767 | renew 0 0 | complete 32767 | renew 1 0 | "
                        "renew 0 1 | renew 0 0 | start 1 0"
                    ),
                    (
                        "admitted 32767 1 1 0 | marked 32767 1 1 1 | refused | discard 32767 0 0 0 | "
                        "refused | refused | renewed | admitted 1 1 1 0"
                    ),
                ),
            ],
        )

    def test_restore_clients(self):
        # Review the lifetime policy of a new direct client before accepting
        # it. Include declarations and address-taking as well as calls.
        api = re.compile(rb"\bkv_offload_(?:restore_(?:begin|finish|cancel|state)64|renew_ids)\b")
        pages = re.compile(rb"\bkv_pool_(?:alloc|try_retain|release)\b")
        pins = re.compile(rb"\b(?:host_tier_(?:lookup_run|try_pin|unpin)|radix_(?:try_pin|unpin)_path)\b")
        retired = re.compile(
            rb"\b(?:kv_pool_retain|host_tier_pin|radix_pin_path|kv_offload_restore_(?:begin|finish|cancel|state))\b"
        )
        users, pool_users, pin_users = set(), set(), set()
        for folder in ("arch", "baremetal", "hotswap", "serving"):
            for path in (ROOT / folder).rglob("*"):
                if path.suffix not in (".asm", ".inc", ".c", ".h", ".cpp", ".cc", ".cxx", ".hpp", ".cu", ".S", ".s"):
                    continue
                if "build" in path.relative_to(ROOT).parts or path.is_symlink() or not path.is_file():
                    continue
                code = path.read_bytes()
                if path.suffix in (".asm", ".inc"):
                    code = re.sub(rb";[^\n]*", b"", code)
                else:
                    code = re.sub(rb"/\*.*?\*/|//[^\n]*", b"", code, flags=re.DOTALL)
                name = path.relative_to(ROOT).as_posix()
                self.assertNotRegex(code, retired, name)
                if api.search(code):
                    users.add(name)
                if pages.search(code):
                    pool_users.add(name)
                if pins.search(code):
                    pin_users.add(name)
        self.assertEqual(
            pin_users,
            {
                "serving/kv_host_tier.asm",
                "serving/kv_offload.asm",
                "serving/radix_tree.asm",
                "serving/scheduler.asm",
                "serving/test_kv_host_tier.c",
                "serving/test_kv_offload.c",
                "serving/test_serving_phase1.c",
            },
        )
        adapter = "arch/gfx1250/engines/dsv41_flash/host/serve/"
        self.assertEqual(
            users,
            {
                "serving/kv_offload.asm",
                "serving/test_kv_offload.c",
                adapter + "dsv41_offload.c",
                adapter + "test_offload.c",
            },
        )

        self.assertEqual(
            pool_users,
            {
                "serving/paged_kv.asm",
                "serving/kv_offload.asm",
                "serving/kv_host_tier.asm",
                "serving/radix_tree.asm",
                "serving/scheduler.asm",
                "serving/test_kv_host_tier.c",
                "serving/test_kv_offload.c",
                "serving/test_radix_swa_match.c",
                "serving/test_scheduler_evict.c",
                "serving/test_scheduler_swa_pressure.c",
                "serving/test_serving_phase1.c",
                "arch/gfx1250/tests/muse_spark/serve_watchdog.c",
                adapter + "test_offload.c",
                adapter + "test_radix_frontier.c",
                adapter + "test_serve.c",
            },
        )

    def test_restore_owner(self):
        host = ROOT / "arch/gfx1250/engines/dsv41_flash/host/serve"
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            build(folder, ROOT / "serving/kv_offload.asm", expose_counter=True)
            exe = folder / "owner"
            subprocess.run(
                [
                    "cc",
                    "-std=c11",
                    "-I.",
                    "-I../plan",
                    "-I../../e24a",
                    "-I../../e24b",
                    "-I../../kernels",
                    "-I../..",
                    "-no-pie",
                    "-Wl,-z,noexecstack",
                    "-D_DEFAULT_SOURCE",
                    "-I../engine",
                    "-I../../loader",
                    "-I../offload",
                    "-ffunction-sections",
                    "-fdata-sections",
                    "-Wl,--gc-sections",
                    "-Wl,--wrap=kv_offload_renew_ids",
                    "dsv41_offload.c",
                    ROOT / "tests/verification/restore_owner.c",
                    *sorted(folder.glob("*.o")),
                    "-o",
                    exe,
                ],
                cwd=host,
                check=True,
                timeout=30,
            )
            trace = subprocess.run([exe], text=True, stdout=subprocess.PIPE, check=True, timeout=5)
            rows = trace.stdout.splitlines()
            self.assertEqual(len(rows), 128)
            cases = []
            for row in rows:
                held, copies, renewed, epoch, new_epoch, *table = map(int, row.split())
                self.assertEqual(len(table), 128)
                self.assertIn(renewed, (0, 1))
                packed, after = table[:64], table[64:]
                if not renewed:
                    self.assertEqual(after, [slot // 2 for slot in packed])
                answer = fields(*after) if renewed else "refused"
                cases.append((fields("renew", held, copies, *packed), answer))
                self.assertEqual(new_epoch, epoch + renewed)
                answer = fields(new_epoch, *after) if renewed else "refused"
                cases.append((fields("renew-handles", epoch, held, copies, *packed), answer))
            compare(PLASM, cases)
            failed = subprocess.run([exe, "pending"], capture_output=True, timeout=5, check=False)
            self.assertEqual(failed.returncode, 5)
            self.assertIn(b"offload shutdown incomplete", failed.stderr)

    def test_cancel_and_reuse(self):
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            source = ROOT / "serving/kv_offload.asm"
            self.exercise(build(folder, source, expose_counter=True))

            # The same schedule must catch freeing the restore as soon as it is cancelled.
            original = source.read_text()
            needle = ".copying:\n    mov     dword [rax + RestoreRec.state], RS_CANCELLED"
            self.assertEqual(original.count(needle), 1)
            mutant = folder / "early.asm"
            mutant.write_text(original.replace(needle, ".copying:\n    jmp     ofl_restore_release"))
            bad = build(folder, mutant, expose_counter=True)
            with self.assertRaisesRegex(AssertionError, "premature destination reuse|lease"):
                self.exercise(bad)


NULL = 2**32 - 1


def bounded_walk(test):
    # Python cannot interrupt a stuck assembly call. Run cyclic graphs
    # in a child that the parent can terminate even inside the preflight.
    @functools.wraps(test)
    def run(self):
        case = self.id()
        if os.environ.get("PLASM_WALK_CASE") == case:
            return test(self)
        try:
            subprocess.run(
                [sys.executable, "-I", "-B", Path(__file__).with_name("run.py"), case],
                env=dict(os.environ, PLASM_WALK_CASE=case),
                timeout=30,
                check=True,
            )
        except subprocess.TimeoutExpired:
            self.fail(f"{case} did not finish within 30 seconds")

    return run


class Scheduler(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        folder = tempfile.TemporaryDirectory()
        cls.addClassCleanup(folder.cleanup)
        cls.lib = build(Path(folder.name), ROOT / "serving/kv_offload.asm")
        cls.scheduler = Path(folder.name) / "scheduler.o"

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

    def test_cancel_pages(self):
        # At .rel_loop the pad slot is free but [rsp+8] holds saved R15.
        # Check the actual store before an invalid index can hang the probe.
        obj = x86.Obj(str(self.scheduler))
        (loop,) = (addr for addr, name in obj.syms.items() if name == "sched_release_slot_pages.rel_loop")
        self.assertEqual(obj.insns[obj.index[loop]].text, "mov QWORD PTR [rsp],rcx")
        # Two live slots. A cancelled slot may share pages with another
        # owner and have holes in its window. The other slot must survive.
        width = 6
        cap = 2 * width
        for state in (2, 3):  # prefill, decode
            for slot in (0, 1):
                for holes in ((), (0, 2), (1, 4, 5)):
                    start = slot * width
                    pools, arenas, rows = self.pool_pair(cap, cap)
                    expected_rows, queries = [], []
                    for pool, row, skip in zip(pools, rows, [(), holes], strict=True):
                        ops = ["alloc"] * cap
                        for i in skip:
                            page = row[start + i]
                            self.assertEqual(self.lib.kv_pool_release(pool, page), 1)
                            row[start + i] = NULL
                            ops.append(fields("release", page))
                        for i in (1, 3, 5):
                            page = row[start + i]
                            if page != NULL:
                                self.assertEqual(self.lib.kv_pool_try_retain(pool, page), 1)
                                ops.append(fields("retain", page))
                        ops.extend(fields("release", p) for p in row[start : start + width] if p != NULL)
                        queries.append(" | ".join([fields("pages", cap), *ops, *(["alloc"] * width)]))
                        expected = row[:]
                        expected[start : start + width] = [NULL] * width
                        expected_rows.append(expected)

                    requests = ((U32 * 32) * 2)()
                    for i, req in enumerate(requests):
                        req[2], req[3], req[10] = state, i, NULL
                        req[11:14] = [1, width, 3]  # prefix, page count, pending
                        req[28], req[30], req[31] = 2, 5, 9  # commit and radix cursor
                    neighbor = bytes(requests[1 - slot])
                    sched = (U64 * 16)(ADDR(requests), *map(ADDR, rows), *map(ADDR, pools), 0, 2 + (width << 32))
                    sched[8], sched[9] = 2, 7  # active, finished
                    answers = [a.split(" | ") for a in predict(PLASM, queries)]
                    for _ in range(2):
                        self.lib.sched_cancel_req(sched, slot)
                        req = requests[slot]
                        self.assertEqual(bytes(requests[1 - slot]), neighbor)
                        self.assertEqual((sched[8], sched[9], req[2]), (1, 8, 4))
                        self.assertEqual(req[10:14], [NULL, 0, 0, 0])
                        self.assertEqual(req[28:32], [0] * 4)
                        for row, want in zip(rows, expected_rows, strict=True):
                            self.assertEqual(row[:], want)
                        for pool, arena, trace in zip(pools, arenas, answers, strict=True):
                            refs = (ct.c_uint16 * cap).from_buffer(arena, 4 * cap)
                            self.assertEqual(
                                fields(self.lib.kv_pool_free_count(pool), *refs), trace[-width - 1].split(" ", 1)[1]
                            )
                    # Reallocate up to one row, including exhaustion. Check the
                    # stack order as well as every remaining reference count.
                    for pool, arena, trace in zip(pools, arenas, answers, strict=True):
                        refs = (ct.c_uint16 * cap).from_buffer(arena, 4 * cap)
                        for want in trace[-width:]:
                            page = self.lib.kv_pool_alloc(pool)
                            got = "empty" if page == -1 else fields("got", page)
                            self.assertEqual(fields(got, self.lib.kv_pool_free_count(pool), *refs), want)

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
        # No backing tables are needed to refuse an overflowing decode span.
        # Leave the optional window disabled even in a faulty build.
        req = (U32 * 32)()
        req[2], req[7] = 3, 1024
        sched = (U64 * 32)(ADDR(req), *map(ADDR, rows), ADDR(pools[0]), 0, 0, 1 + (pages << 32))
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

    def test_checkpoint_span(self):
        # Capture the actual arguments across the scheduler / radix boundary
        # and tail-call both unmodified tree routines. This assembly build
        # has 16 tokens per page and an eight-page sliding window.
        scratch = tempfile.TemporaryDirectory()
        self.addCleanup(scratch.cleanup)
        folder = Path(scratch.name)
        probe = folder / "capture.asm"
        probe.write_text(
            """%define radix_insert_resume trace_insert
%define radix_swa_trim_span trace_span
%include "scheduler.asm"
%undef radix_insert_resume
%undef radix_swa_trim_span
extern radix_insert_resume, radix_swa_trim_span
section .bss
global span, cursor
cursor: resq 1
span: resd 4
section .text
trace_insert:
    mov [cursor],r9
    jmp radix_insert_resume
trace_span:
    mov [span],edx
    mov [span+4],ecx
    mov [span+8],r8d
    mov [span+12],r9d
    jmp radix_swa_trim_span
global append
append:
    push rbp
    mov rbp,r9
    call sched_radix_append
    pop rbp
    ret
"""
        )
        lib = build(folder, ROOT / "serving/kv_offload.asm", scheduler=probe)
        lib.append.argtypes = [PTR, PTR, U32, PTR, PTR, PTR]
        U32.in_dll(lib, "sched_swa_trim_keep").value = 8
        U32.in_dll(lib, "sched_swa_ckpt").value = 16
        span = (U32 * 4).in_dll(lib, "span")
        cursor = U64.in_dll(lib, "cursor")
        cases = []
        for fast, pinned in ((0, False), (1, False), (0, True), (1, True)):
            U32.in_dll(lib, "sched_fast_radix").value = fast
            pools, arenas, rows = self.pool_pair(40, 40)
            tree, memory = (U32 * 32)(), BUFFER(40 * 132 + 128 * 16)
            tokens = (U32 * 640)(*range(640))
            self.assertEqual(lib.radix_init(tree, 40, 128, memory, *pools), 0)
            self.assertEqual(lib.radix_insert(tree, tokens, 23 * 16, *rows), 22)
            # No current production caller sets PINNED_SYS. Exercise the
            # exemption on a would-be victim in the first trim span.
            if pinned:
                U32.from_buffer(memory, 64 * 2 + 56).value |= 2
            req = (U32 * 32)()
            req[4], req[28] = 26 * 16, 23
            # On the first append, trim back to the root even on a
            # cache hit. Pages 8..15 belong to the checkpoint window.
            for pages, expected, expired in (
                (24, [8, NULL, 15, 16], set(range(8))),
                (25, [8, 1, 16, 16], {16}),
                (26, [8, 1, 17, 16], {17}),
                (35, [8, 1, 26, 0], {26}),
                (38, [8, 3, 29, 0], {27, 28, 29}),
            ):
                with self.subTest(fast=fast, pages=pages, pinned=pinned):
                    if pinned:
                        expired.discard(2)
                    # Cross 2^32 without changing the low 32 bits.
                    if pages == 26:
                        tree[29] = 1
                    previous, tail, low = req[28], req[30], req[31]
                    req[6] = pages * 16
                    span[:] = [0] * 4
                    self.assertEqual(lib.append(tree, tokens, req[6], *rows, req), pages - 1)
                    self.assertEqual(cursor.value, (previous << 32) | previous if fast and pages == 25 else 0)
                    self.assertEqual(span[:], expected)
                    epoch = U64.from_buffer(tree, 0x70).value
                    cases.append((fields("reuse-cursor", fast, tail, low, epoch), "ok" if cursor.value else "refused"))
                    cases.append((fields("trim-span", int(not tail), previous, pages, 26, 8, 8), fields(*span[:2])))
                    self.assertEqual(req[30], pages)
                    req[28] = pages
                    # Each walk refills older pages from the request's
                    # private references. Only newly expired pages leave.
                    for i in range(pages):
                        flags = U32.from_buffer(memory, 64 * i + 56).value
                        self.assertEqual(bool(flags & 2), pinned and i == 2, i)
                        self.assertEqual(bool(flags & 4), i not in expired, i)
                        pid = U32.from_buffer(memory, 64 * i + 16).value
                        self.assertEqual(pid, NULL if i in expired else i, i)
                        refs = ct.c_uint16.from_buffer(arenas[1], 160 + i * 2).value
                        self.assertEqual(refs, 1 if i in expired else 2, i)

        # A first append can start below the window. Capture absence of
        # a call separately from a call with a count of zero.
        for before, now, prompt, keep, expected, expired in (
            (7, 8, 10, 8, None, set()),
            (9, 9, 10, 8, None, set()),
            (10, 9, 10, 8, None, set()),
            (13, 13, 4, 8, None, set()),
            (14, 13, 4, 8, None, set()),
            (8, 9, 10, 8, [8, NULL, 0, 16], {0}),
            (5, 13, 4, 8, [8, 1, 4, 0], {4}),
            (5, 12, 4, 8, None, set()),
            (8, 9, 10, 0, None, set()),
            (5, 13, 4, 0, None, set()),
        ):
            with self.subTest(before=before, now=now, prompt=prompt, keep=keep):
                U32.in_dll(lib, "sched_swa_trim_keep").value = keep
                pools, arenas, rows = self.pool_pair(40, 40)
                tree, memory = (U32 * 32)(), BUFFER(40 * 132 + 128 * 16)
                self.assertEqual(lib.radix_init(tree, 40, 128, memory, *pools), 0)
                self.assertEqual(lib.radix_insert(tree, tokens, before * 16, *rows), before - 1)
                req = (U32 * 32)()
                req[4], req[6], req[28] = prompt * 16, now * 16, before
                span[:] = [NULL] * 4
                self.assertEqual(lib.append(tree, tokens, req[6], *rows, req), now - 1)
                self.assertEqual(span[:], expected if expected else [NULL] * 4)
                query = fields("trim-span", 1, before, now, prompt, keep, 8)
                if expected is None:
                    # Without a call only the zero visit count is observable.
                    skip, count = map(int, predict(PLASM, [query])[0].split())
                    self.assertEqual(count, 0)
                    if not keep or now <= before:
                        self.assertEqual(skip, 0)
                else:
                    cases.append((query, fields(*span[:2])))
                for i in range(now):
                    pid = U32.from_buffer(memory, 64 * i + 16).value
                    self.assertEqual(pid, NULL if i in expired else i, i)
                    refs = ct.c_uint16.from_buffer(arenas[1], 160 + i * 2).value
                    self.assertEqual(refs, 1 if i in expired else 2, i)
        compare(PLASM, cases)

    def test_cursor_eviction(self):
        lib = self.lib
        tokens = (U32 * 32)(*range(32))
        for demote in (False, True):
            pools, _arenas, rows = self.pool_pair(4, 2)
            tree, memory = (U32 * 32)(), BUFFER(4 * 132 + 8 * 16)
            self.assertEqual(lib.radix_init(tree, 4, 8, memory, *pools), 0)
            leaf = lib.radix_insert(tree, tokens, 32, *rows)
            self.assertEqual(leaf, 1)
            for pool in pools:
                for page in range(2):
                    self.assertEqual(lib.kv_pool_release(pool, page), 0)
            parent, child = [(U32 * 16).from_buffer(memory, off) for off in (0, 64)]
            self.assertEqual(lib.radix_insert_resume(tree, tokens, 32, *rows, (2 << 32) | 2), 1)
            self.assertEqual((parent[12], child[12]), (1, 2))
            if demote:
                rec, count = (U32 * 20)(), U32()
                self.assertEqual(lib.radix_evict_lru_ex(tree, 3, 0, rec, 1, ADDR(count)), 1)
                self.assertEqual((count.value, rec[2], rec[3]), (1, 1, 1))
                for pool in pools:
                    self.assertEqual(lib.kv_pool_release(pool, 1), 1)
            else:
                self.assertEqual(lib.radix_evict_lru(tree, 3, 0), 1)
            self.assertEqual(parent[12:14], [2, 0])
            self.assertEqual(parent[6], 0)
            self.assertEqual(child[:5], [0, 0, NULL, NULL, NULL])
            self.assertEqual(child[12:15], [0, 0, 0])
            self.assertEqual(tree[15:20], [3, 1, 0, 0, 1])
            self.assertEqual(tree[30:32], [0, 0])
            for pool in pools:
                self.assertEqual(lib.kv_pool_free_count(pool), 3)

    def test_cursor_refill(self):
        lib = self.lib
        tokens = (U32 * 32)(*range(32))
        pools, arenas, rows = self.pool_pair(4, 2)
        tree, memory = (U32 * 32)(), BUFFER(4 * 132 + 8 * 16)
        self.assertEqual(lib.radix_init(tree, 4, 8, memory, *pools), 0)
        self.assertEqual(lib.radix_insert(tree, tokens, 32, *rows), 1)
        # SWA pressure can remove both pages while keeping the full cursor valid.
        lib.radix_evict_lru(tree, 0, 3)
        refs = (ct.c_uint16 * 4).from_buffer(arenas[1], 16)
        self.assertEqual(refs[:2], [1, 1])
        self.assertEqual(lib.radix_insert_resume(tree, tokens, 32, *rows, (2 << 32) | 2), 1)
        self.assertEqual(refs[:2], [2, 2])
        self.assertEqual(tree[30:32], [1, 0])

    def test_cursor_ancestor_and_depth(self):
        lib = self.lib
        tokens = (U32 * 96)(*range(96))
        pools, arenas, rows = self.pool_pair(8, 6)
        tree, memory = (U32 * 32)(), BUFFER(8 * 132 + 16 * 16)
        self.assertEqual(lib.radix_init(tree, 8, 16, memory, *pools), 0)
        # After eight nodes and sixteen hash slots, the first token block
        # has the address of a fictitious node 12. Give its bytes the
        # shape of a valid node with a null parent.
        tokens[2], tokens[14] = NULL, 1
        missing = (U32 * 2)(NULL, rows[0][1])
        self.assertEqual(lib.radix_insert(tree, tokens, 32, missing, rows[1]), 1)
        refs = (ct.c_uint16 * 8).from_buffer(arenas[0], 32)
        self.assertEqual(refs[:2], [1, 2])
        self.assertEqual(lib.radix_insert_resume(tree, tokens, 32, *rows, (2 << 32) | 2), 1)
        self.assertEqual(refs[:2], [2, 2])
        block = (U32 * 16).from_buffer(memory, 12 * 64)
        self.assertEqual(block[:], tokens[:16])
        self.assertEqual(lib.radix_insert_resume(tree, tokens, 16, None, None, (1 << 32) | 13), 0)
        self.assertEqual(block[:], tokens[:16])

        # Malformed depths and node indices must fall back to the root.
        for pages, key in ((5, 2), (1, 2), (0, 2), (9, 2), (2, 0xFFFFFFFF)):
            self.assertEqual(lib.radix_insert_resume(tree, tokens, 96, *rows, (pages << 32) | key), 5)
            self.assertEqual(refs[:6], [2] * 6)

        # This cursor has the right ancestor chain, but for a longer
        # request. The shorter call may only return its own last node.
        self.assertEqual(lib.radix_insert_resume(tree, tokens, 32, *rows, (6 << 32) | 6), 1)
        self.assertEqual(refs[:6], [2] * 6)

        # A free slot is in bounds and has a null parent. With no page
        # arrays, neither refill check can mask a missing validity check.
        self.assertEqual(lib.radix_insert_resume(tree, tokens, 16, None, None, (1 << 32) | 8), 0)
        self.assertEqual(tree[16], 6)
        self.assertEqual(refs[:6], [2] * 6)

    def test_cursor_zero_depth(self):
        lib = self.lib
        tokens = (U32 * 16)(*range(16))
        pools, arenas, rows = self.pool_pair(4, 1)
        tree, memory = (U32 * 32)(), BUFFER(4 * 132 + 8 * 16)
        self.assertEqual(lib.radix_init(tree, 4, 8, memory, *pools), 0)
        self.assertEqual(lib.radix_insert(tree, tokens, 16, None, None), 0)
        # Depth zero with a non-null node must restart before subtracting
        # one to index the page arrays. The root walk refills both pages.
        self.assertEqual(lib.radix_insert_resume(tree, tokens, 16, *rows, 1), 0)
        for arena in arenas:
            self.assertEqual(ct.c_uint16.from_buffer(arena, 16).value, 2)

    def test_new_node_failure(self):
        tokens = (U32 * 32)(*range(32))
        for tier in (0, 1):
            for depth in (0, 1):
                pools, arenas, rows = self.pool_pair(8, 2)
                tree, memory = (U32 * 32)(), BUFFER(4 * 132 + 8 * 16)
                self.assertEqual(self.lib.radix_init(tree, 4, 8, memory, *pools), 0)
                refs = [(ct.c_uint16 * 8).from_buffer(arena, 32) for arena in arenas]
                refs[tier][depth] = 65535
                self.assertEqual(self.lib.radix_insert(tree, tokens, 32, *rows), -1)
                # Check the partition before any successful reuse can mask stale metadata.
                nodes = [(U32 * 16).from_buffer(memory, i * 64) for i in range(4)]
                stack = (U32 * 4).from_buffer(memory, 4 * 128 + 8 * 16)
                self.assertCountEqual(stack[: tree[15]], range(depth, 4))
                self.assertEqual((tree[16], tree[23]), (depth, depth))
                self.assertEqual([i for i, n in enumerate(nodes) if n[14] & 1], list(range(depth)))
                slots = [(U32 * 4).from_buffer(memory, 4 * 64 + i * 16) for i in range(8)]
                self.assertEqual([s[3] for s in slots if s[0] or s[1]], list(range(depth)))
                leaf = 0 if depth else NULL
                self.assertEqual(tree[17:20], [leaf, leaf, depth])
                self.assertEqual(tree[30:32], [leaf, leaf])
                self.assertEqual(nodes[depth][2:5], [NULL] * 3)
                self.assertEqual(nodes[depth][14], 0)
                self.assertEqual(self.lib.radix_match_prefix(tree, tokens, 32, None, None, None), depth)
                for i, r in enumerate(refs):
                    self.assertEqual(r[:2], [2] * depth + [65535 if i == tier else 1] + [1] * (1 - depth))

    def test_pair_rollback(self):
        cases = []
        for full in (1, 65534, 65535):
            for window in (1, 65534, 65535):
                pools, arenas, rows = self.pool_pair(1, 1)
                tree, memory = BUFFER(128), BUFFER(4 * 132 + 8 * 16)
                self.assertEqual(self.lib.radix_init(tree, 4, 8, memory, *pools), 0)
                refs = [ct.c_uint16.from_buffer(arena, 4) for arena in arenas]
                refs[0].value, refs[1].value = full, window
                result = self.lib.radix_insert(tree, (U32 * 16)(*range(16)), 16, *rows)
                self.assertIn(result, (-1, 0))
                cases.append((fields("retain-pair", full, window), fields(result + 1, refs[0].value, refs[1].value)))
        compare(PLASM, cases)

    def test_refill_failure(self):
        tokens = (U32 * 16)(*range(16))
        for tier in (0, 1):
            pools, arenas, rows = self.pool_pair(8, 1)
            tree, memory = BUFFER(128), BUFFER(4 * 132 + 8 * 16)
            self.assertEqual(self.lib.radix_init(tree, 4, 8, memory, *pools), 0)
            self.assertEqual(self.lib.radix_insert(tree, tokens, 16, None, None), 0)
            refs = [ct.c_uint16.from_buffer(arena, 32) for arena in arenas]
            refs[tier].value = 65535
            before = memory.raw
            self.assertEqual(self.lib.radix_insert(tree, tokens, 16, *rows), -1)
            self.assertEqual(memory.raw, before)
            self.assertEqual([r.value for r in refs], [65535 if t == tier else 1 for t in (0, 1)])
            refs[tier].value = 1
            self.assertEqual(self.lib.radix_insert(tree, tokens, 16, *rows), 0)
            self.assertEqual([r.value for r in refs], [2, 2])

    @bounded_walk
    def test_pin_tree(self):
        # Isolate parent links and counts. No node in these synthetic tables
        # belongs to an LRU. The initialized-tree tests exercise both lists.
        lib = self.lib
        cases = []
        accepted = 0

        def check(start, nodes):
            nonlocal accepted
            size = len(nodes)
            tree, arena = BUFFER(128), BUFFER(64 * (size + 1))
            U64.from_buffer(tree).value = ADDR(arena)
            U32.from_buffer(tree, 0x30).value = size
            U64.from_buffer(tree, 0x50).value = 41
            counts = []
            query = [fields("pin-tree", start)]
            # A live node just past the end exposes a missing index check.
            for i, (parent, live, value) in enumerate((*nodes, (NULL, 1, 11))):
                U32.from_buffer(arena, 64 * i + 8).value = parent
                U32.from_buffer(arena, 64 * i + 0x38).value = live | 2
                pin = U32.from_buffer(arena, 64 * i + 0x14)
                pin.value = value
                if i < size:
                    counts.append(pin)
                    query.append(fields(parent, live, value))
            before = tree.raw, arena.raw
            ok = lib.radix_try_pin_path(tree, start)
            self.assertIn(ok, (0, 1))
            accepted += ok
            if not ok:
                self.assertEqual((tree.raw, arena.raw), before)
            else:
                self.assertEqual(U64.from_buffer(tree, 0x50).value, 42)
                for i, pin in enumerate(counts):
                    stamp = U64.from_buffer(arena, 64 * i + 0x30).value
                    self.assertEqual(stamp, 42 if pin.value != nodes[i][2] else 0)
                self.assertEqual(arena.raw[size * 64 :], before[1][size * 64 :])
            cases.append((" | ".join(query), fields(ok, *(pin.value for pin in counts))))

        # Check an invalid ancestor before trying cycles. A preflight that
        # stopped at the leaf could otherwise enter an unbounded update pass.
        check(0, [(1, 1, 1), (NULL, 0, 1)])
        compare(PLASM, cases)
        cases.clear()
        # Every parent map on three slots with either a sentinel or an
        # out-of-range edge, every live/free/saturated labeling and all starts.
        states = ((0, 1), (1, NULL - 1), (1, NULL))
        choices = [(p, live, n) for p in (0, 1, 2, 3, NULL) for live, n in states]
        for nodes in itertools.product(choices, repeat=3):
            for i in (0, 1, 2, 3, NULL):
                check(i, nodes)
        for size in (0, 1, 2, 4, 256):
            check(0, [(i + 1 if i + 1 < size else NULL, 1, i) for i in range(size)])
            check(0, [((i + 1) % size, 1, i) for i in range(size)])
        self.assertEqual(len(cases), 16885)
        self.assertEqual(accepted, 775)
        compare(PLASM, cases)

    @bounded_walk
    def test_pin_counts(self):
        # One serialized reader already owns the path when counts are raised
        # to boundary values. A failed acquisition cannot touch even the leaf.
        lib = self.lib
        cases = []
        tokens = (U32 * 48)(*range(48))
        # An initialized tree at capacity needs the entire preflight
        # budget, including the root token block.
        full, backing = BUFFER(128), BUFFER(3 * 132 + 8 * 16)
        self.assertEqual(lib.radix_init(full, 3, 8, backing, None, None), 0)
        self.assertEqual(lib.radix_insert(full, tokens, 48, None, None), 2)
        chain = [U32.from_buffer(backing, i * 64 + 0x14) for i in (2, 1, 0)]
        self.assertEqual(lib.radix_try_pin_path(full, 2), 1)
        self.assertEqual(tuple(pin.value for pin in chain), (1, 1, 1))
        lib.radix_unpin_path(full, 2)
        self.assertEqual(tuple(pin.value for pin in chain), (0, 0, 0))
        for counts in ((0, 0, 0), (1, 2, 3), (NULL - 1,) * 3, (1, 1, NULL), (1, NULL, NULL), (NULL,) * 3):
            tree, memory = BUFFER(128), BUFFER(4 * 132 + 8 * 16)
            self.assertEqual(lib.radix_init(tree, 4, 8, memory, None, None), 0)
            self.assertEqual(lib.radix_insert(tree, tokens, 48, None, None), 2)
            pins = [U32.from_buffer(memory, i * 64 + 0x14) for i in (2, 1, 0)]
            if counts[0]:
                self.assertEqual(lib.radix_try_pin_path(tree, 2), 1)
                for pin, value in zip(pins, counts, strict=True):
                    pin.value = value
            old = tree.raw, memory.raw
            ok = lib.radix_try_pin_path(tree, 2)
            cases.append((fields("pin-path", *counts), fields(ok, *(p.value for p in pins))))
            if ok:
                lib.radix_unpin_path(tree, 2)
                self.assertEqual(tuple(p.value for p in pins), counts)
            else:
                self.assertEqual((tree.raw, memory.raw), old)
        # Start with a free node, then an invalid ancestor and a cycle.
        for node, parent in ((3, NULL), (2, 4), (2, 3), (2, 2)):
            for pin in pins:
                pin.value = 1
            U32.from_buffer(memory, 8).value = parent
            old = tree.raw, memory.raw
            self.assertEqual(lib.radix_try_pin_path(tree, node), 0)
            self.assertEqual((tree.raw, memory.raw), old)

        pool, arena, tier, meta, data = BUFFER(32), BUFFER(6), BUFFER(128), BUFFER(4 * 16 + 96), U64(42)
        lib.kv_pool_init(pool, 1, arena)
        self.assertEqual(lib.host_tier_init(tier, meta, 4, pool, ADDR(data), 8), 0)
        seed = 0xCBF29CE484222325
        self.assertEqual(lib.host_tier_put_begin(tier, lib.radix_hash_block(seed, tokens), tokens), 0)
        self.assertEqual(lib.host_tier_try_pin(tier, 0), 0)
        lib.host_tier_put_end(tier, 0)
        self.assertEqual(lib.host_tier_try_pin(tier, 1), 0)
        pin = U32.from_buffer(meta, 4 * 16 + 16)
        lru = U32.from_buffer(tier, 0x48)
        for count in (0, 1, NULL - 1, NULL):
            if count:
                self.assertEqual(lib.host_tier_try_pin(tier, 0), 1)
                pin.value = count
            for lookup in (False, True):
                pid = U32(NULL if lookup else 0)
                if lookup:
                    ok = lib.host_tier_lookup_run(tier, seed, tokens, 1, ct.byref(pid))
                    self.assertEqual(pid.value, 0 if ok else NULL)
                else:
                    ok = lib.host_tier_try_pin(tier, 0)
                cases.append((fields("pin-path", count), fields(ok, pin.value)))
                self.assertEqual(lru.value, 0)
                if ok:
                    lib.host_tier_unpin(tier, ct.byref(pid), 1)
                self.assertEqual((pin.value, lru.value), (count, int(count == 0)))
            if count:
                pin.value = 1
                lib.host_tier_unpin(tier, ct.byref(U32(0)), 1)
        compare(PLASM, cases)

    def test_window_unwind(self):
        # Two resident pages followed by a host page. Refuse the second
        # resident retain after the plan already owns a host and an HBM pin.
        lib = self.lib
        pools, arenas, rows = self.pool_pair(8, 2)
        tree, memory = BUFFER(128), BUFFER(4 * 132 + 8 * 16)
        tokens = (U32 * 49)(*range(49))
        self.assertEqual(lib.radix_init(tree, 4, 8, memory, *pools), 0)
        self.assertEqual(lib.radix_insert(tree, tokens, 32, *rows), 1)
        digest = 0xCBF29CE484222325
        for p in range(3):
            digest = lib.radix_hash_block(digest, ADDR(tokens) + 64 * p)
        tiers = [BUFFER(128), BUFFER(128)]
        keep = []
        for tier in tiers:
            pool, arena, meta, data = BUFFER(32), BUFFER(6), BUFFER(4 * 16 + 96), U64(42)
            keep.append((pool, arena, meta, data))
            lib.kv_pool_init(pool, 1, arena)
            self.assertEqual(lib.host_tier_init(tier, meta, 4, pool, ADDR(data), 8), 0)
            self.assertEqual(lib.host_tier_put_begin(tier, digest, ADDR(tokens) + 128), 0)
            lib.host_tier_put_end(tier, 0)
        nodes, pids, hashes, src, pinned = [(U64 * 8)() for _ in range(5)]
        request = (U64 * 11)(*map(ADDR, [tree, *tiers, tokens, nodes, pids, hashes]), 49, 0, ADDR(src), ADDR(pinned))
        plan = (U32 * 10)()
        refs = (ct.c_uint16 * 8).from_buffer(arenas[1], 32)
        self.assertEqual(lib.kv_offload_plan_restore(request, plan), 3)
        self.assertEqual((refs[:2], plan[2], plan[9]), ([3, 3], 1, 3))
        lib.kv_offload_plan_release(request, plan)
        # Saturate the last host SWA page or the root after prior acquisitions.
        # Check that neither the error path nor a later release steals a pin.
        host_pin = U32.from_buffer(keep[1][2], 4 * 16 + 16)
        root, leaf = [U32.from_buffer(memory, i * 64 + 20) for i in (0, 1)]
        for counter in (host_pin, root):
            if counter is host_pin:
                self.assertEqual(lib.host_tier_try_pin(tiers[1], 0), 1)
            else:
                self.assertEqual(lib.radix_try_pin_path(tree, 0), 1)
            counter.value = NULL
            before = (root.value, leaf.value, host_pin.value)
            self.assertEqual(lib.kv_offload_plan_restore(request, plan), 0)
            self.assertEqual((plan[1], plan[2], plan[3], plan[5], plan[9]), (0, 0, 0, NULL, 0))
            lib.kv_offload_plan_release(request, plan)
            self.assertEqual((root.value, leaf.value, host_pin.value), before)
            self.assertEqual(refs[:2], [2, 2])
            self.assertEqual(U32.from_buffer(tiers[0], 0x48).value, 1)
            counter.value = 1
            if counter is host_pin:
                lib.host_tier_unpin(tiers[1], ct.byref(U32(0)), 1)
            else:
                lib.radix_unpin_path(tree, 0)
        refs[1] = 65535
        self.assertEqual(lib.kv_offload_plan_restore(request, plan), 0)
        self.assertEqual((plan[1], plan[2], plan[3], plan[5], plan[9]), (0, 0, 0, NULL, 0))
        self.assertEqual(refs[:2], [2, 65535])
        self.assertEqual([U32.from_buffer(t, 0x48).value for t in tiers], [1, 1])
        lib.kv_offload_plan_release(request, plan)
        self.assertEqual(refs[:2], [2, 65535])

        # Trim the first resident window page. A one-page rewind now
        # chooses an approximate two-page plan. Failure to acquire its
        # second page must return a cold plan with the approximation cleared.
        refs[1] = 2
        self.assertEqual(lib.radix_swa_trim(tree, 1, 1), 1)
        request[8] = 1
        self.assertEqual(lib.kv_offload_plan_restore(request, plan), 2)
        self.assertEqual((plan[3], plan[4], plan[6], plan[9]), (2, 1, 32, 2))
        lib.kv_offload_plan_release(request, plan)
        self.assertEqual(refs[:2], [1, 2])
        refs[1] = 65535
        self.assertEqual(lib.kv_offload_plan_restore(request, plan), 0)
        self.assertEqual(plan[:], [2, 0, 0, 0, 0, NULL, 0, 49, 0, 0])
        lib.kv_offload_plan_release(request, plan)
        self.assertEqual(refs[:2], [1, 65535])
        self.assertEqual((root.value, leaf.value, host_pin.value), (0, 0, 0))

    def test_retain_rollback(self):
        for tier in (0, 1, 2):
            pools, arenas, rows = self.pool_pair(8, 2)
            tree, memory = BUFFER(128), BUFFER(4 * 132 + 8 * 16)
            tokens = (U32 * 33)(*range(33))
            self.assertEqual(self.lib.radix_init(tree, 4, 8, memory, *pools), 0)
            refs = [(ct.c_uint16 * 8).from_buffer(arena, 32) for arena in arenas]
            if tier < 2:
                refs[tier][0] = 65535
                self.assertEqual(self.lib.radix_insert(tree, tokens, 32, *rows), -1)
                self.assertEqual([r[0] for r in refs], [65535 if i == tier else 1 for i in range(2)])
                self.assertEqual(self.lib.radix_match_prefix(tree, tokens, 32, None, None, None), 0)
                refs[tier][0] = 1
            self.assertGreaterEqual(self.lib.radix_insert(tree, tokens, 32, *rows), 0)
            if tier < 2:
                refs[tier][1] = 65535
            else:
                self.assertEqual(self.lib.radix_try_pin_path(tree, 0), 1)
                U32.from_buffer(memory, 0x14).value = NULL
            entries = (U32 * 32)()
            full, swa = (U32 * 8)(), (U32 * 8)()
            cfg = (U64 * 8)(*map(ADDR, [entries, full, swa, *pools, tree]), 1 + (8 << 32), 16 + (1 << 32))
            sched, batch, meta, tiles = BUFFER(256), (U64 * 256)(), BUFFER(2048), BUFFER(2048)
            batch[5], batch[6] = ADDR(meta), ADDR(tiles)
            self.assertEqual(self.lib.sched_init(sched, cfg), 0)
            self.assertEqual(self.lib.sched_submit_req(sched, 1, tokens, 33, 4, 1), 0)
            self.assertEqual(self.lib.sched_build_batch(sched, batch), 16)
            self.assertEqual(entries[10:12], [NULL, 0])
            self.assertEqual((full[1], swa[1]), (NULL, NULL))
            if tier == 2:
                self.assertEqual([U32.from_buffer(memory, i * 64 + 20).value for i in (0, 1)], [NULL, 0])
            for i, r in enumerate(refs):
                self.assertEqual(r[:2], [2, 65535 if i == tier else 2])
