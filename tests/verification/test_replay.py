# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Boundary cases and histories that require stronger guarantees than the current ABI."""

import subprocess
import unittest

from replay import HS, PLASM, compare, fields


def trace(header, pairs):
    return " | ".join([header, *(e for e, _ in pairs)]), " | ".join(r for _, r in pairs)


class Replay(unittest.TestCase):
    def test_protocol_errors(self):
        for program, extra in [
            (
                PLASM,
                [
                    "v1 pages 2",
                    "v1 pages 1 65536 | retain 0",
                    "v1 vm 4 | typo",
                    "v1 boot | edit | ack 01",
                    "v1 handoff | map 18446744073709551616",
                    "v1 handoff | service",
                    "v1 handoff | exit -1",
                    "v1 grid gfx950 bad 1 1 1 64",
                    "v1 restore 32768 | start 1 0",
                    "v1 issue-epoch -1",
                    "v1 renew-at 5 3 0 0 65536",
                    "v1 boot | ack 18446744073709551617",
                    "v1 boot | ack " + "9" * 128,
                    "v1 boot" + " | edit" * 4097,
                ],
            ),
            (
                HS,
                [
                    "v1 batch gfx1201 pm4",
                    "v1 raw gfx950 pm4 | quiesce ok",
                    "v1 raw gfx950 aql | emergency typo",
                ],
            ),
        ]:
            for query in [
                "",
                "\n",
                "v2 targets",
                "v1",
                "v1 unknown",
                "v1 boot | exit 2",
                *extra,
            ]:
                with self.subTest(program=program, query=query):
                    run = subprocess.run(
                        [program],
                        input=query,
                        capture_output=True,
                        text=True,
                        timeout=5,
                        check=False,
                    )
                    self.assertEqual(run.returncode, 2)
                    self.assertTrue(run.stderr)
                    self.assertEqual(run.stdout, "")

    def test_handoff_terminal(self):
        # Disallow out-of-order events and further calls on a terminal path.
        compare(
            PLASM,
            [
                ("handoff | exit 0 | map 0", "denied | denied"),
                ("handoff | map 0 | map 0 | exit 0", "service | denied | denied"),
                ("handoff | map 0 | exit 0 | map 0", "service | ok | denied"),
                (
                    "handoff" + " | map 0 | exit 9223372036854775810" * 4 + " | map 0",
                    "service | retry | " * 3 + "service | denied | denied",
                ),
            ],
        )

    def test_first_difference(self):
        history = "boot | exit 1 | edit | dispatch | ack 1"
        with self.assertRaises(AssertionError) as failure:
            compare(PLASM, [(history, "ok | ok | submit | ok")])
        self.assertIn("event 3 model ['denied'] vs reference ['submit']", str(failure.exception))
        self.assertIn("'v1 boot | exit 1 | edit | dispatch'", str(failure.exception))

    def test_copy_layout(self):
        cases = [
            ("grid gfx950 aql 4000012 1 2 256", "1000003 3907 1000192"),
            ("copy 1024 1024 0 4096 4096 4096 1 1 1", "256 1 4096"),
            ("copy 1028 1028 0 4112 8192 4112 1 1 1", "257 2 4112"),
            ("copy 4 4 18446744073709551600 16 0 16 1 1 1", "1 1 16"),
            ("copy 1073741824 1073741824 0 4294967296 4294967296 4294967296 1 1 1", "268435456 1048576 4294967296"),
            ("matrix 16 40 3 16 8", "ok"),
            ("matrix 16 39 3 16 8", "refused"),
            ("matrix 16 128 3 4 8", "refused"),
            ("matrix 16 128 18446744073709551615 8 8", "refused"),
        ]
        for bad in [
            "0 0 0 16 16 16 1 1 1",
            "5 5 0 32 32 32 1 1 1",
            "1024 1028 0 4096 4096 4096 1 1 1",
            "4 4 1 16 32 16 1 1 1",
            "4 4 0 16 33 16 1 1 1",
            "4 4 0 32 16 16 1 1 1",
            "4 4 0 15 16 16 1 1 1",
            "4 4 0 16 16 15 1 1 1",
            "4 4 0 16 16 16 0 1 1",
            "4 4 0 16 16 16 1 0 1",
            "4 4 0 16 16 16 1 1 0",
            "8 8 18446744073709551600 32 0 32 1 1 1",
            "1073741828 1073741828 0 4294967312 8589934592 4294967312 1 1 1",
        ]:
            cases.append((f"copy {bad}", "refused"))
        for n, ranks in [(1, 8), (17, 4), (256, 8)]:
            for i in range(n):
                cases.append((fields("partition", n, ranks, i), str(i // ((n + ranks - 1) // ranks))))
        compare(PLASM, cases)

    def test_late_fence(self):
        compare(
            PLASM,
            [
                trace(
                    "pm4 16 0 3",
                    [
                        ("send 6", "ok 6 0 0 0 0"),
                        ("fence 2", "ok 8 0 8 0 0"),
                        ("fence 2", "waiting 8 0 8 0 0"),
                        ("send 4", "ok 12 0 8 0 0"),
                        ("read 12", "ok 12 12 8 0 0"),
                        ("arrive 8", "ok 12 12 8 8 0"),
                        ("finish", "waiting 12 12 8 8 0"),
                        ("fence 2", "ok 14 12 14 8 0"),
                        ("arrive 8", "refused 14 12 14 8 0"),
                        ("arrive 14", "ok 14 14 14 14 0"),
                        ("finish", "success 14 14 14 14 0"),
                        ("send 3", "ok 19 14 14 14 0"),
                    ],
                ),
                trace(
                    "aql 67",
                    [
                        ("send 1", "ok 1 0 0 0 0"),
                        ("send 1", "ok 2 0 0 0 0"),
                        ("fence 1", "ok 3 0 3 0 0"),
                        ("send 1", "refused 3 0 3 0 1"),
                        ("read 3", "ok 3 3 3 0 1"),
                        ("fence 1", "waiting 3 3 3 0 1"),
                        ("finish", "waiting 3 3 3 0 1"),
                        ("arrive 3", "ok 3 3 3 3 1"),
                        ("finish", "failed 3 3 3 3 0"),
                    ],
                ),
                trace(
                    "aql 18 16",
                    [
                        ("send 1", "ok 1 0 0 0 0"),
                        ("send 1", "ok 2 0 0 0 0"),
                        ("send 1", "refused 2 0 0 0 1"),
                        ("read 2", "ok 2 2 0 0 1"),
                        ("send 1", "refused 2 2 0 0 1"),
                    ],
                ),
                ("aql-packet gfx1201 132 1024 1 2 256 0 0", "refused"),
                ("aql-packet gfx1250 32900 1024 1 2 256 0 0", "refused"),
                ("aql-packet gfx942 132 1024 1 2 256 65537 0", "refused"),
                ("aql-packet gfx950 132 1024 1 2 256 0 163841", "refused"),
                ("aql-packet gfx90a 132 4294967295 1 0 256 0 0", "refused"),
            ],
        )

    def test_handoff_and_permissions(self):
        compare(
            PLASM,
            [
                (
                    (
                        "boot | exit 0 | service | exit 1 | service | dispatch | edit | ack 1 | dispatch | edit | ack 1 | dispatch"
                        " | ack 2 | dispatch | timeout | dispatch"
                    ),
                    "retry | service | ok | denied | denied | ok | ok | submit | ok | denied | denied | ok | submit | denied | denied",
                ),
                (
                    "vm 4 | map 0 4096 4096 0 1 0 | walk 4095 | map 0 0 4096 0 0 1 | walk 1",
                    "ok 4 | 8191 4096 0 1 0 | refused 4 | 4097 4096 0 1 0",
                ),
            ],
        )

    def test_private_vm(self):
        cases = []
        for x, w in ((1, 0), (0, 1)):
            # Different virtual spans, mixed sizes, same physical byte.
            cases.append(
                (
                    (
                        f"private-vm 8 | map 0 0 2097152 0 {x} {w} | map 2097152 2093056 4096 0 {w} {x}"
                        f" | walk 2097152 | map 2097152 2097152 4096 0 {w} {x} | walk 2097152"
                    ),
                    f"ok 3 | refused 3 | unmapped | ok 4 | 2097152 4096 0 {w} {x}",
                )
            )
        cases.append(
            ("private-vm 4 | map 0 0 4096 0 1 1 | map 0 4096 4096 1 0 1 | walk 0", "refused 1 | refused 1 | unmapped")
        )
        compare(PLASM, cases)

    def test_serving(self):
        tokens = fields(*range(17))
        prefix = f"query {tokens} 17 | cached {tokens}"
        compare(
            PLASM,
            [
                ("commit 1000000 4 2", "1000002 62501"),
                ("commit 15 4 0", "15 1"),
                ("commit 15 4 1", "16 1"),
                ("commit 15 4 2", "17 2"),
                ("commit 15 4 8", "19 2"),
                ("commit 4294967280 1 1", "refused"),
                (f"prefix 17 | {prefix} | resident 1", "refused"),
                (f"prefix 1 | {prefix} | resident 1", "ok"),
                (f"prefix 17 | {prefix} | resident 1 0", "ok"),
                ("prefix 1 | query 1 2 | cached 1 3 | resident 0", "refused"),
                ("prefix 1 | query 1 | cached 1 2 | resident 0", "refused"),
                trace(
                    "restore 32766",
                    [
                        ("start 0 1", "caller 32766 0 0 0"),
                        ("start 1 1", "admitted 32767 1 1 1"),
                        ("complete 32767", "discard 32767 0 0 0"),
                        ("start 1 0", "caller 32767 0 0 0"),
                        ("cancel 1", "denied 32767 0 0 0"),
                    ],
                ),
                trace(
                    "restore",
                    [
                        ("start 0 1", "caller 0 0 0 0"),
                        ("start 2 1", "admitted 1 1 2 1"),
                        ("cancel 1", "marked 1 1 2 1"),
                        ("finish 1", "denied 1 1 2 1"),
                        ("complete 1", "landed 1 1 1 1"),
                        ("start 2 0", "caller 1 1 1 1"),
                        ("complete 1", "discard 1 0 0 0"),
                        ("start 1 0", "admitted 2 1 1 0"),
                        ("cancel 1", "denied 2 1 1 0"),
                        ("complete 2", "landed 2 1 0 0"),
                        ("finish 2", "publish 2 0 0 0"),
                        ("finish 2", "denied 2 0 0 0"),
                    ],
                ),
            ],
        )

    def test_gates(self):
        subject = fields(*range(1, 10))
        run = f"decision 10 1 1 0 {subject}"
        permit = f"permit 2 11 1 {subject}"
        gates = [f"{name} pass 11 1 {subject}" for name in ("admission", "trial", "parity", "timing")]

        def decision(result, reports=gates, authority=run, approval=permit):
            return " | ".join([authority, approval, *reports]), result

        cases = [
            decision("allow"),
            decision("missing", []),
            decision("missing", gates[:-1]),
            decision("extra", gates * 2),
            decision("order", gates[::-1]),
            decision("order", [f"trial pass 11 1 {subject[:-1]}8", *gates[1:]]),
            decision("order", [gates[0], *gates]),
            decision("expired", approval=f"permit 2 10 1 {subject}"),
            decision("authority", approval=f"permit 1 11 1 {subject}"),
            decision("authority", approval=f"permit 2 11 0 {subject}"),
            decision("unqualified", authority=f"decision 10 1 0 0 {subject}"),
            decision("revoked", authority=f"decision 10 1 1 1 {subject}"),
            decision("scope", authority=f"decision 10 1 1 1 {subject}", approval=f"permit 2 11 1 {subject[:-1]}8"),
            ("faster 98 100", "ok"),
            ("faster 990099 1000100", "refused"),
            ("faster 981 1000", "refused"),
            ("faster 0 1", "refused"),
        ]
        later = [report.replace("pass 11", "pass 3000") for report in gates]
        cases.append(decision("authority", later, f"decision 2000 1 1 0 {subject}", f"permit 1 3000 1 {subject}"))
        for i in range(9):
            changed = subject.split()
            changed[i] = "17"
            other = fields(*changed)
            cases.append(decision("scope", approval=f"permit 2 11 1 {other}"))
            cases.append(decision("scope", [*gates[:3], f"timing pass 11 1 {other}"]))
        for i in range(4):
            for value, error in [
                ("pass 10 1", "expired"),
                ("pass 11 0", "untrusted"),
                ("pass 500 0", "untrusted"),
                ("fail 11 1", "failed"),
                ("skip 11 1", "failed"),
                ("timeout 11 1", "failed"),
            ]:
                edited = gates.copy()
                edited[i] = edited[i].replace("pass 11 1", value)
                cases.append(decision(error, edited))
        compare(PLASM, cases)
