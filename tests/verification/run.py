# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Require each requested test module to load and execute without skips."""

import sys
import unittest
from pathlib import Path


def main(names: list[str]) -> int:
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    suite = unittest.TestSuite()
    for name in names:
        tests = unittest.defaultTestLoader.loadTestsFromName(name)
        if not tests.countTestCases():
            raise SystemExit(f"empty module {name}")
        suite.addTests(tests)
    count = suite.countTestCases()
    if not count:
        raise SystemExit("no tests requested")
    result = unittest.TextTestRunner(verbosity=2).run(suite)
    if result.testsRun != count or result.skipped or result.expectedFailures:
        raise SystemExit(f"missing required results in {names}")
    return 0 if result.wasSuccessful() else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
