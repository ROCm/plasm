# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Unit tests for ci/check_names.py: python3 -m unittest discover -s ci -p 'test_*.py'"""

import io
import os
import subprocess
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import check_names as names

BASE = {"arch", "arch/gfx950", "arch/gfx950/engines", "arch/gfx950/engines/qwen4", "arch/gfx950/engines/qwen4/kernels"}
BASE |= {"arch/gfx1201", "arch/gfx1201/engines", "arch/gfx1201/engines/qwen4-dflash2", "tools", "docs", "serving"}


def rules(*paths):
    return [rule for _, rule in names.problems(list(paths), BASE)]


class Problems(unittest.TestCase):
    def test_good_names(self):
        self.assertEqual(rules("arch/gfx950/engines/qwen4/kernels/k_gemv_q8.asm", "tools/pack_weights.py"), [])

    def test_uppercase_and_hyphen(self):
        self.assertEqual(rules("tools/PackWeights.py", "tools/pack-weights.sh"), [names.LOWERCASE] * 2)

    def test_new_folder_is_checked_once(self):
        found = names.problems(["arch/gfx950/engines/qwen5-mtp/main.asm", "arch/gfx950/engines/qwen5-mtp/a.inc"], BASE)
        self.assertEqual(found, [("arch/gfx950/engines/qwen5-mtp/", names.LOWERCASE)])

    def test_existing_folder_is_not_checked(self):
        self.assertEqual(rules("arch/gfx1201/engines/qwen4-dflash2/draft.py"), [])

    def test_revision_and_state(self):
        self.assertEqual(rules("tools/gen_attn_v3.py", "tools/router_new.py"), [names.REVISION] * 2)
        self.assertEqual(rules("arch/gfx950/engines/dsv41_flash/main.asm", "tools/kv_cache.py"), [])

    def test_kernel_prefix(self):
        self.assertEqual(rules("arch/gfx950/engines/qwen4/kernels/gemv_q8.asm"), [names.KERNEL])
        self.assertEqual(rules("arch/gfx950/engines/qwen4/kernels/layout.inc"), [])

    def test_markdown_places(self):
        ok = ["docs/RFC_KV.md", "serving/README.md", "AGENTS.md"]
        self.assertEqual(rules(*ok), [])
        self.assertEqual(rules("arch/gfx950/notes/PLAN.md", "docs/rfc/KV.md"), [names.MARKDOWN] * 2)

    def test_dotted_and_other_files_are_skipped(self):
        self.assertEqual(rules(".github/workflows/check-names.yml", "formal/HotSwap/Proofs.lean", "Makefile"), [])


class EndToEnd(unittest.TestCase):
    """main() on a real repository: only what the branch adds is checked, and a move is not an add."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.cwd = os.getcwd()
        os.chdir(self.tmp.name)
        env = {
            "GIT_AUTHOR_NAME": "t",
            "GIT_AUTHOR_EMAIL": "t@t",
            "GIT_COMMITTER_NAME": "t",
            "GIT_COMMITTER_EMAIL": "t@t",
        }
        self.env = {**os.environ, **env}
        self.git("init", "-q", "-b", "main")
        self.commit("old/Gen_V3.py", "x = 1\n")
        self.git("checkout", "-q", "-b", "topic")

    def tearDown(self):
        os.chdir(self.cwd)
        self.tmp.cleanup()

    def git(self, *args):
        subprocess.run(["git", "-c", "commit.gpgsign=false", *args], check=True, env=self.env)

    def commit(self, path, text):
        os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
        with open(path, "a") as f:
            f.write(text)
        self.git("add", path)
        self.git("commit", "-q", "-m", "c")

    def run_main(self):
        out = io.StringIO()
        old, sys.stdout = sys.stdout, out
        try:
            return names.main(["--from-ref", "main"]), out.getvalue()
        finally:
            sys.stdout = old

    def test_existing_names_are_not_checked(self):
        self.commit("old/Gen_V3.py", "y = 2\n")
        self.assertEqual(self.run_main()[0], 0)

    def test_moves_are_not_checked(self):
        self.git("mv", "old/Gen_V3.py", "Gen_V3.py")
        self.git("commit", "-q", "-m", "move")
        self.assertEqual(self.run_main()[0], 0)

    def test_added_file_is_checked(self):
        self.commit("tools/Gen_New.py", "z = 3\n")
        code, out = self.run_main()
        self.assertEqual(code, 1)
        self.assertIn("tools/Gen_New.py", out)


if __name__ == "__main__":
    unittest.main()
