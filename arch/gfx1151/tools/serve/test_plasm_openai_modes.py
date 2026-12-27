#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""CPU-only unit tests for plasm_openai.py WMMA INT8 (0/1/2) and KV8 CLI/env precedence."""

import contextlib
import io
import json
import os
import stat
import sys
import tempfile
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
if str(HERE) not in sys.path:
    sys.path.insert(0, str(HERE))

import plasm_openai as po


def parse_cli(extra_args, env=None):
    return po.build_arg_parser(env=env).parse_args(["--engine", "/bin/true", "--gguf", "m.gguf", *extra_args])


class TestPlasmOpenAIModePrecedence(unittest.TestCase):
    def test_wmma_i8_defaults_and_env(self):
        a = parse_cli([], env={})
        self.assertIsNone(a.wmma_i8_mode)
        self.assertEqual(po.resolve_wmma_i8_mode(a.wmma_i8_mode, {}), 0)
        self.assertEqual(po.resolve_wmma_i8_mode(a.wmma_i8_mode, {"PLASM_WMMA_I8": "0"}), 0)
        self.assertEqual(po.resolve_wmma_i8_mode(a.wmma_i8_mode, {"PLASM_WMMA_I8": "1"}), 1)
        self.assertEqual(po.resolve_wmma_i8_mode(a.wmma_i8_mode, {"PLASM_WMMA_I8": "2"}), 2)
        self.assertEqual(po.resolve_wmma_i8_mode(a.wmma_i8_mode, {"PLASM_WMMA_I8_DECODE": "1"}), 2)
        # Explicit PLASM_WMMA_I8 overrides legacy PLASM_WMMA_I8_DECODE
        self.assertEqual(
            po.resolve_wmma_i8_mode(a.wmma_i8_mode, {"PLASM_WMMA_I8": "0", "PLASM_WMMA_I8_DECODE": "1"}),
            0,
        )
        self.assertEqual(
            po.resolve_wmma_i8_mode(a.wmma_i8_mode, {"PLASM_WMMA_I8": "1", "PLASM_WMMA_I8_DECODE": "1"}),
            1,
        )
        # Invalid / malformed PLASM_WMMA_I8 falls back to PLASM_WMMA_I8_DECODE or 0
        self.assertEqual(
            po.resolve_wmma_i8_mode(a.wmma_i8_mode, {"PLASM_WMMA_I8": "invalid", "PLASM_WMMA_I8_DECODE": "1"}),
            2,
        )
        self.assertEqual(po.resolve_wmma_i8_mode(a.wmma_i8_mode, {"PLASM_WMMA_I8": "invalid"}), 0)
        self.assertEqual(po.resolve_wmma_i8_mode(a.wmma_i8_mode, {"PLASM_WMMA_I8": "10"}), 0)
        self.assertEqual(
            po.resolve_wmma_i8_mode(a.wmma_i8_mode, {"PLASM_WMMA_I8": "10", "PLASM_WMMA_I8_DECODE": "1"}), 2
        )

    def test_wmma_i8_cli_overrides_env(self):
        a1 = parse_cli(["--wmma-i8"], env={})
        self.assertEqual(a1.wmma_i8_mode, 1)
        self.assertEqual(
            po.resolve_wmma_i8_mode(a1.wmma_i8_mode, {"PLASM_WMMA_I8": "0", "PLASM_WMMA_I8_DECODE": "1"}),
            1,
        )
        self.assertEqual(po.resolve_wmma_i8_mode(a1.wmma_i8_mode, {"PLASM_WMMA_I8": "2"}), 1)

        a2 = parse_cli(["--wmma-i8-decode"], env={})
        self.assertEqual(a2.wmma_i8_mode, 2)
        self.assertEqual(po.resolve_wmma_i8_mode(a2.wmma_i8_mode, {"PLASM_WMMA_I8": "0"}), 2)
        self.assertEqual(po.resolve_wmma_i8_mode(a2.wmma_i8_mode, {"PLASM_WMMA_I8": "1"}), 2)

        with contextlib.redirect_stderr(io.StringIO()), self.assertRaises(SystemExit):
            parse_cli(["--wmma-i8", "--wmma-i8-decode"], env={})

    def test_kv8_cli_and_env_precedence(self):
        a_none = parse_cli([], env={})
        self.assertIsNone(a_none.kv8)
        self.assertFalse(po.resolve_kv8_mode(a_none.kv8, {}))
        self.assertFalse(po.resolve_kv8_mode(a_none.kv8, {"PLASM_KV8": "0"}))
        self.assertFalse(po.resolve_kv8_mode(a_none.kv8, {"PLASM_KV8": "2"}))
        self.assertTrue(po.resolve_kv8_mode(a_none.kv8, {"PLASM_KV8": "1"}))

        a_cli = parse_cli(["--kv8"], env={})
        self.assertTrue(a_cli.kv8)
        self.assertTrue(po.resolve_kv8_mode(a_cli.kv8, {"PLASM_KV8": "0"}))

    def test_engine_child_env_propagation(self):
        with tempfile.TemporaryDirectory() as td:
            dump_path = Path(td) / "env.json"
            fake_engine = Path(td) / "fake_engine.py"
            fake_engine.write_text(
                f"#!{sys.executable}\n"
                "import json, os, sys\n"
                f"with open({str(dump_path)!r}, 'w') as f:\n"
                "    json.dump({\n"
                "        'PLASM_WMMA_I8': os.environ.get('PLASM_WMMA_I8'),\n"
                "        'PLASM_WMMA_I8_DECODE': os.environ.get('PLASM_WMMA_I8_DECODE'),\n"
                "        'PLASM_KV8': os.environ.get('PLASM_KV8'),\n"
                "    }, f)\n"
                "print('C:0000000000001000', flush=True)\n"
                "print('READY', flush=True)\n"
                "sys.stdin.read()\n"
            )
            fake_engine.chmod(fake_engine.stat().st_mode | stat.S_IXUSR)

            old_env = {k: os.environ.get(k) for k in ("PLASM_WMMA_I8", "PLASM_WMMA_I8_DECODE", "PLASM_KV8")}
            try:
                os.environ["PLASM_WMMA_I8_DECODE"] = "1"
                os.environ["PLASM_WMMA_I8"] = "2"
                os.environ["PLASM_KV8"] = "1"
                for mode, kv8 in ((0, False), (1, False), (2, True)):
                    eng = po.Engine(str(fake_engine), wmma_i8=mode, kv8=kv8)
                    try:
                        got = json.loads(dump_path.read_text())
                        self.assertEqual(got["PLASM_WMMA_I8"], str(mode))
                        self.assertIsNone(got["PLASM_WMMA_I8_DECODE"])
                        self.assertEqual(got["PLASM_KV8"], "1" if kv8 else "0")
                    finally:
                        eng.stop()
                        if eng.p and eng.p.stdout:
                            eng.p.stdout.close()
            finally:
                for k, v in old_env.items():
                    if v is None:
                        os.environ.pop(k, None)
                    else:
                        os.environ[k] = v

    def test_gfx1100_proxy_mode_parity(self):
        import importlib.util

        p1100 = HERE.parent.parent.parent / "gfx1100" / "tools" / "serve" / "plasm_openai.py"
        spec = importlib.util.spec_from_file_location("plasm_openai_gfx1100", p1100)
        mod = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(mod)

        a = mod.build_arg_parser().parse_args(["--engine", "/bin/true", "--gguf", "m.gguf", "--udata", "u.cpp"])
        self.assertEqual(mod.resolve_wmma_i8_mode(a.wmma_i8_mode, {"PLASM_WMMA_I8": "2"}), 2)
        self.assertEqual(mod.resolve_wmma_i8_mode(a.wmma_i8_mode, {"PLASM_WMMA_I8": "10"}), 0)
        self.assertTrue(mod.resolve_kv8_mode(a.kv8, {"PLASM_KV8": "1"}))
        self.assertFalse(mod.resolve_kv8_mode(a.kv8, {"PLASM_KV8": "2"}))
        a2 = mod.build_arg_parser().parse_args(
            ["--engine", "/bin/true", "--gguf", "m.gguf", "--udata", "u.cpp", "--wmma-i8-decode", "--kv8"]
        )
        self.assertEqual(mod.resolve_wmma_i8_mode(a2.wmma_i8_mode, {"PLASM_WMMA_I8": "0"}), 2)
        self.assertTrue(mod.resolve_kv8_mode(a2.kv8, {"PLASM_KV8": "0"}))

    def test_mistral5_app_init_sampling_and_image_grid_validation(self):
        import base64
        import struct

        with tempfile.TemporaryDirectory() as td:
            td_path = Path(td)
            vocab = [{"rank": b, "token_bytes": base64.b64encode(bytes([b])).decode("ascii")} for b in range(256)]
            tekken_path = td_path / "tekken.json"
            tekken_path.write_text(
                json.dumps(
                    {
                        "config": {"default_num_special_tokens": 40, "default_vocab_size": 296},
                        "special_tokens": [
                            {"rank": 1, "token_str": "<s>", "is_control": True},
                            {"rank": 2, "token_str": "</s>", "is_control": True},
                            {"rank": 3, "token_str": "[INST]", "is_control": True},
                            {"rank": 4, "token_str": "[/INST]", "is_control": True},
                        ],
                        "vocab": vocab,
                    }
                )
            )
            dump_hdr = td_path / "cmd3_hdr.bin"
            fake_engine = td_path / "fake_m5_engine.py"
            fake_engine.write_text(
                f"#!{sys.executable}\n"
                "import struct, sys\n"
                "print('C:0000000000001000', flush=True)\n"
                "print('READY', flush=True)\n"
                "raw = sys.stdin.buffer.read(40)\n"
                "if len(raw) == 40:\n"
                f"    open({str(dump_hdr)!r}, 'wb').write(raw)\n"
                "    n_prompt = struct.unpack('<IIIIffIfQ', raw)[2]\n"
                "    sys.stdin.buffer.read(n_prompt * 4)\n"
                "    print('T:0000000000000069', flush=True)\n"
                "    print('READY', flush=True)\n"
                "sys.stdin.buffer.read()\n"
            )
            fake_engine.chmod(fake_engine.stat().st_mode | stat.S_IXUSR)

            args = po.build_arg_parser(env={}).parse_args(
                ["--engine", str(fake_engine), "--arch", "mistral5-nano", "--tekken", str(tekken_path)]
            )
            with contextlib.redirect_stderr(io.StringIO()):
                app = po.App(args)
            try:
                self.assertEqual(app.arch, "mistral5-nano")
                self.assertEqual(app.vocab.n_vocab, 296)
                self.assertEqual(app.vocab.n_vocab, app.vocab.vocab_size)

                seed64 = 0x123456789ABCDEF0
                ids, mt, stops, sampling = app.prepare(
                    {
                        "messages": [{"role": "user", "content": "hi"}],
                        "max_tokens": 4,
                        "temperature": 0.75,
                        "top_p": 0.9,
                        "top_k": 50,
                        "min_p": 0.05,
                        "seed": seed64,
                    },
                    chat=True,
                )
                self.assertEqual(mt, 4)
                self.assertEqual(stops, [])
                self.assertAlmostEqual(sampling["min_p"], 0.05, places=6)
                self.assertEqual(sampling["seed"], seed64)

                with app.eng.lock:
                    events = list(app.eng.generate(ids, mt, sampling=sampling))
                self.assertEqual(events[0], ("tok", 0x69))
                self.assertEqual(events[-1][0], "end")
                hdr = struct.unpack("<IIIIffIfQ", dump_hdr.read_bytes())
                self.assertEqual(hdr[0], 0xFFFFFFFF)
                self.assertEqual(hdr[1], 3)
                self.assertEqual(hdr[2], len(ids))
                self.assertEqual(hdr[3], 4)
                self.assertAlmostEqual(hdr[4], 0.75, places=6)
                self.assertAlmostEqual(hdr[5], 0.9, places=6)
                self.assertEqual(hdr[6], 50)
                self.assertAlmostEqual(hdr[7], 0.05, places=6)
                self.assertEqual(hdr[8], seed64)

                for bad_part in (
                    {"type": "image_grid"},
                    {"type": "image_grid", "merged_rows": 2},
                    {"type": "image_grid", "merged_rows": 0, "merged_cols": 2},
                    {"type": "image_grid", "merged_rows": True, "merged_cols": 2},
                    {"type": "image_grid", "merged_rows": 1.5, "merged_cols": 2},
                    {"type": "image_grid", "merged_rows": 1, "merged_cols": 10**30},
                ):
                    with self.assertRaises(po.BadRequest):
                        app.prepare({"messages": [{"role": "user", "content": [bad_part]}]}, chat=True)

                with self.assertRaises(po.BadRequest):
                    app.prepare({"messages": [{"role": "user", "content": "hi"}], "min_p": 0.99999999}, chat=True)
                with self.assertRaises(po.BadRequest):
                    app.prepare({"messages": [{"role": "user", "content": "hi"}], "temperature": 1e39}, chat=True)
            finally:
                app.eng.stop()
                if app.eng.p and app.eng.p.stdout:
                    app.eng.p.stdout.close()

    def test_submit_cb_pack_error_does_not_leak_slot(self):
        with tempfile.TemporaryDirectory() as td:
            fake_cb = Path(td) / "fake_cb_engine.py"
            fake_cb.write_text(
                f"#!{sys.executable}\n"
                "import sys\n"
                "print('C:0000000000001000', flush=True)\n"
                "print('S:0000000000000001', flush=True)\n"
                "print('READY', flush=True)\n"
                "sys.stdin.buffer.read()\n"
            )
            fake_cb.chmod(fake_cb.stat().st_mode | stat.S_IXUSR)
            with contextlib.redirect_stderr(io.StringIO()):
                eng = po.Engine(str(fake_cb))
            try:
                self.assertTrue(eng.is_cb)
                bad_sampling = {
                    "temperature": 1e39,
                    "top_p": 1.0,
                    "top_k": 0,
                    "min_p": 0.0,
                    "seed": 0,
                }
                with self.assertRaises(OverflowError):
                    eng.submit_cb([1, 2], 4, sampling=bad_sampling)
                self.assertEqual(eng.queues, {})
                self.assertTrue(eng.slot_sem.acquire(blocking=False))
                eng.slot_sem.release()
            finally:
                eng.stop()
                if eng.p and eng.p.stdout:
                    eng.p.stdout.close()


if __name__ == "__main__":
    unittest.main()
