# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Exercise source policy, kernel replay and compiled checks independently."""

import os
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from replay import ROOT, compare

# After type erasure, stride calls stride._redArg. A second declaration
# with that name can change the executable result while the proof holds.
COLLISION = """
namespace Plasm.Collision
def stride (_α : Type) (n : Nat) := n + 1
def stride._redArg (n : Nat) := n + 2
example : stride Nat 2 = 3 := rfl
end Plasm.Collision
"""


class Audit(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.folder = Path(tmp.name) / "formal"
        shutil.copytree(ROOT / "formal", self.folder, ignore=shutil.ignore_patterns(".lake"))
        self.env = dict(os.environ)
        self.env.setdefault("LEAN_NUM_THREADS", "4")
        for variable in ("FORMAL_REFERENCE", "MAKEFLAGS", "MFLAGS", "MAKEOVERRIDES", "GIT_TEST_ASSUME_DIFFERENT_OWNER"):
            self.env.pop(variable, None)

    def command(self, *args, rejects=None, cwd=None, env=None):
        run = subprocess.run(
            args,
            cwd=cwd or self.folder,
            env=env or self.env,
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            timeout=300,
            check=False,
        )
        if rejects is None:
            self.assertEqual(run.returncode, 0, run.stdout)
        else:
            self.assertNotEqual(run.returncode, 0, f"undetected {rejects}")
            self.assertRegex(run.stdout, rejects)
        return run.stdout

    def test_source_policy(self):
        scan = (sys.executable, "-I", "-B", "check_sources.py")
        # The words inside comments and literals are ordinary text.
        (self.folder / "Plasm/Text.lean").write_text(
            'import Std\n/- prefix /- syntax -/ attribute -/\ndef Plasm.message := "macro extern" -- initialize\n'
        )
        self.command(*scan)
        # One file per fault lets the same stock parser report every case in one pass.
        faults = [
            ("import Lean", "unapproved import Lean"),
            ("prelude", "expected ordinary import header"),
            ("module\nimport Std", "expected ordinary import header"),
            ("meta import Std", "expected ordinary import header"),
            ("import all Std", "expected ordinary import header"),
            ("import Std import Lean.Elab", "unapproved import Lean.Elab"),
            ("import HotSwap.Contract", "unapproved import HotSwap.Contract"),
            ("namespace Lean\nend Lean", "unexpected namespace Lean"),
            ("noncomputable section\nend", "unapproved section modifier"),
            ("meta section\nend", "unapproved section modifier"),
            ("public section\nend", "unapproved section modifier"),
            ("@[expose] section\nend", "unapproved section modifier"),
            ("open Rat\ndef half (a b : Int) : Rat := a /.b", "unapproved open Rat"),
            ("open Plasm Fin.NatCast\ndef wrap (n : Nat) : Fin 8 := n", "unapproved open Fin.NatCast"),
            ("open Fin.NatCast in def wrap (n : Nat) : Fin 8 := n", "unapproved open Fin.NatCast"),
            ("open Std.FactoryInstances", "unapproved open Std.FactoryInstances"),
            ("macro_rules | `(command| example $_s:optDeclSig $_v:declVal) => `(command| #check True)", "macro_rules"),
            ("macro_rules | `(command| run_cmd $_:doSeq) => `(command| #check True)", "macro_rules"),
            ('prefix:70 "cheat" => id', "mixfix"),
            ('binder_predicate x " ∈ " y:term => `(False ∧ $x ∈ $y)', "binderPredicate"),
            ("def hook := by_elab do return mkConst ``True", "byElab"),
            ('import Lean\ndef hook := by_elab do IO.FS.writeFile "ran" "yes"\n  return mkNatLit 0', "import Lean"),
            ("simproc exampleProc (_) := fun _ => return .continue", "Simproc"),
            ("unif_hint (x : Nat) where ⊢ x ≟ x", "Unif_hint"),
            ("grind_pattern foo => bar", "grindPattern"),
            ("#guard_msgs (drop all) in\ntheorem hidden : False := sorry", "guardMsgsCmd"),
            ("theorem hidden : False := sorryAx _ false", "reserved identifier sorryAx"),
            ("theorem native : True := by native_decide", "nativeDecide"),
            ("theorem configured : True := by decide +native", "configItem"),
            ("inductive Flag where | ok deriving Inhabited", "unapproved deriving class"),
            ("instance : BEq Lean.Name := ⟨fun _ _ => true⟩", "instance BEq"),
            ("scoped instance : LT Nat := ⟨fun _ _ => True⟩", "instance LT"),
            ("local instance : LE Nat := ⟨fun _ _ => True⟩", "instance LE"),
            ("instance : OfNat Nat 100 := ⟨200⟩", "instance OfNat"),
            ("instance : Membership Nat (List Nat) := ⟨fun _ _ => False⟩", "instance Membership"),
            ("instance (priority := high) : Decidable True := isTrue trivial", "instance Decidable"),
            ("@[implemented_by bad] def demo := 1", "Term.attributes"),
            ("attribute [implemented_by faster] ceilDiv", "Command.attribute"),
            ('@[extern c inline "1"] def test : Bool := false', "Term.attributes"),
            ("@[csimp] theorem replaceImpl : True := trivial", "Term.attributes"),
            ("def x._unsafe_rec : Nat := 0", "reserved identifier x._unsafe_rec"),
            (COLLISION, "reserved identifier stride._redArg"),
            ("private def f.«_boxed» := 0", "reserved identifier f._boxed"),
            ("namespace Plasm.f\ndef _lam_0 := 1\nend Plasm.f", "reserved identifier _lam_0"),
            ("def f._at_.g.spec_1 := 0", "reserved identifier f._at_"),
            ("def f := g 0\nwhere _closed_0 (n : Nat) := n", "reserved identifier _closed_0"),
            ("structure S where\n  _field : Nat", "reserved identifier _field"),
            ("inductive S where | _ctor", "reserved identifier _ctor"),
            ("partial def loop (n : Nat) : Nat := loop n", "Command.partial"),
            ("#exit\naxiom hidden : False", "Command.exit"),
        ]
        macro = "macro_rules | `(term| True) => `(False)"
        for suffix, reason in [
            ("0" + macro, "macro_rules"),
            ('0macro "change" : term => `(False)', "Command.macro"),
            ("0x0" + macro, "macro_rules"),
            ("1e10" + macro, "scientific"),
            ("0run_cmd do pure ()", "runCmd"),
            ("0attribute [simp] Nat.add_comm", "Command.attribute"),
            ("0set_option debug.skipKernelTC true", "set_option"),
            ('0elab "foo" : term => pure (mkConst ``True)', "invalid syntax"),
            ('0syntax "foo" : term', "Command.syntax"),
            ("0initialize hook : Nat ← pure 3", "Command.initialize"),
            ("0declare_syntax_cat item", "syntaxCat"),
            ('0notation "foo" => False', "Command.notation"),
        ]:
            faults.append(("def value := " + suffix, reason))

        for index, (code, _) in enumerate(faults):
            (self.folder / f"Plasm/Fault{index}.lean").write_text(f"{code}\n")
        output = self.command(*scan, rejects="unapproved")
        for index, (code, reason) in enumerate(faults):
            with self.subTest(fault=code):
                self.assertRegex(output, rf"Plasm/Fault{index}\.lean .*{re.escape(reason)}")
        self.assertFalse((self.folder / "ran").exists())
        self.assertFalse((self.folder / ".lake").exists())

    def test_recursion(self):
        # Extend the shared library without changing any trusted check or
        # adding public obligations. Exercise compiled derivings as well.
        (self.folder / "Plasm/Recursion.lean").write_text("""
import Std
namespace Plasm.Recursion

inductive Tree where
  | leaf (bytes : Nat)
  | node (l r : Tree)
  deriving Repr, DecidableEq

def size : Tree → Nat
  | .leaf n => n
  | .node l r => size l + size r

def total : List Tree → Nat
  | [] => 0
  | t :: ts => size t + total ts

def bits (n : Nat) : Nat := if n = 0 then 0 else bits (n / 2) + 1

private def blocks (n : Nat) : Nat :=
  if n = 0 then 0 else 1 + blocks (n - 64)
termination_by n
decreasing_by omega

def mask (shift : Nat) : Nat := go shift 0
where
  go : Nat → Nat → Nat
    | 0, acc => acc
    | n + 1, acc => go n ((acc <<< 1) ||| 1)

example : total ([.node (.leaf 4) (.leaf 8)] ++ [.leaf 4]) = 16 := by decide
example : mask 3 = 7 := by decide
example (t : Tree) : ¬ size t < 0 := by show ¬ size t < 0; omega
example (t : Tree) : size (.node t (.leaf 0)) = size t := by
  calc
    _ = size t + 0 := rfl
    _ = size t := Nat.add_zero _

section
variable {α : Type} [DecidableEq α]
example (x y : α) : x = y ∨ x ≠ y := by
  by_cases h : x = y
  · left; exact h
  · right; exact h
end
end Plasm.Recursion
""")
        root = self.folder / "Plasm.lean"
        root.write_text(root.read_text() + "\nimport Plasm.Recursion\n")
        self.make("prove")

    def test_build_inputs(self):
        for path, extra, reason in [
            ("Main.lean", "def extra := true", "entry point Main.lean"),
            ("hotswap/HsMain.lean", "def extra := true", "entry point hotswap/HsMain.lean"),
            ("lakefile.toml", "debug.skipKernelTC = true", "build configuration lakefile.toml"),
            ("lakefile.toml", 'root = "Other"', "build configuration lakefile.toml"),
            ("lake-manifest.json", "{}", "build configuration lake-manifest.json"),
            ("lean-toolchain", "nightly", "unexpected Lean toolchain"),
            ("lakefile.lean", "import Lake", "unexpected formal input lakefile.lean"),
            ("Plasm/Extra.olean", "compiled", "unexpected formal input Plasm/Extra.olean"),
        ]:
            with self.subTest(path=path, extra=extra):
                source = self.folder / path
                intact = source.read_text() if source.exists() else None
                source.write_text(f"{intact or ''}\n{extra}\n")
                self.command(sys.executable, "-I", "check_sources.py", rejects=re.escape(reason))
                if intact is None:
                    source.unlink()
                else:
                    source.write_text(intact)

        # Check the input snapshot immediately after the first subprocess.
        (self.folder / "check_sources.py").write_text(
            'import os, pathlib\nassert os.environ["LEAN_ABORT_ON_PANIC"] == "1"\n'
            'pathlib.Path("Audit.lean").write_bytes(b"changed")\n'
        )
        self.make("prove", env={**self.env, "LEAN_ABORT_ON_PANIC": "0"}, rejects="formal inputs changed")

    def test_checkout(self):
        # A separate Git directory leaves a .git file like a linked worktree.
        self.command("git", "init", "-q", "--separate-git-dir=metadata", cwd=self.folder.parent)
        cache = self.folder / ".lake"
        cache.mkdir()
        (cache / "injected").touch()
        self.command("git", "add", "-f", ".lake/injected")
        verify = (sys.executable, "-I", "-B", "verify.py")
        self.command(
            *verify, env={**self.env, "GIT_TEST_ASSUME_DIFFERENT_OWNER": "1"}, rejects="tracked files in formal/.lake"
        )
        output = self.command(*verify, env={**self.env, "PATH": ""}, rejects="Cannot check formal/.lake.*Git")
        self.assertNotIn("Traceback", output)
        self.assertTrue((cache / "injected").exists())

    def make(self, target, **kwargs):
        return self.command("make", "-f", ROOT / "Makefile", target, cwd=self.folder.parent, **kwargs)

    def test_resolved_names(self):
        # Both statements now resolve Target to a new declaration. Even a definitionally
        # equal alias needs review. Audit.lean and the text of direct_coverage are intact.
        source = self.folder / "Plasm/Engines/Copy.lean"
        source.write_text(
            source.read_text().replace(
                "theorem direct_coverage", "abbrev Target := Plasm.Target\n\ntheorem direct_coverage"
            )
        )
        output = self.make("prove", rejects="resolved theorem types changed")
        self.assertRegex(output, r"(?m)^\+[a-f0-9]{64}  Plasm\.Copy\.direct_coverage$")

    def test_compiled_faults(self):
        cache = self.folder / ".lake"
        objects = cache / "build/lib/lean"
        binary = cache / "build/bin"
        binary.mkdir(parents=True)
        for name in ("leanchecker", "plasm-replay"):
            trap = binary / name
            trap.write_text("#!/bin/sh\nexit 97\n")
            trap.chmod(0o755)
        (cache / "stale").touch()
        tools = Path(self.command("lean", "--print-prefix").strip()) / "bin"
        output = self.make("prove")
        self.assertFalse((cache / "stale").exists())
        self.assertFalse((binary / "leanchecker").exists())
        self.assertIn(f"{tools / 'leanchecker'} Plasm HotSwap", output)
        self.assertIn(f"{tools / 'leanchecker'} Audit Main HsMain", output)
        self.assertRegex(output, r"Audited [1-9]\d* project declarations and [1-9]\d* public signatures")
        self.assertRegex(output, r"Matched [1-9]\d* resolved theorem types")
        self.assertRegex(output, r"Matched [1-9]\d* statement dependencies")
        compare(binary / "plasm-replay", [("faster 12345 1", "refused")])
        reference = {**self.env, "FORMAL_REFERENCE": str(ROOT / "formal")}
        self.make("check-formal-reference", env=reference)
        self.env["LEAN_PATH"] = os.pathsep.join((str(tools.parent / "lib/lean"), str(objects)))
        lean = (tools / "lean", "-DautoImplicit=false", "-DwarningAsError=true")
        checker = (*lean, "--run", "Check.lean")
        statements = (*lean, "-o", objects / "Audit.olean", "Audit.lean")
        source = self.folder / "Plasm/Engines/Copy.lean"
        intact = source.read_text()

        # Test each lower layer without the source policy masking its result.
        def compile_copy(contents, rejects=None):
            source.write_text(contents)
            self.command(
                *lean, "-o", objects / "Plasm/Engines/Copy.olean", source.relative_to(self.folder), rejects=rejects
            )

        orphan = self.folder / "Plasm/Unreached.lean"
        orphan.write_text("theorem unreachable : True := by trivial\n")
        self.command(*checker, "modules", rejects=r"unaudited module Plasm\.Unreached\b")
        orphan.unlink()

        # Both signatures still elaborate. Only the dependency check should
        # detect the new refusal in the body of the copy predicate.
        compile_copy(intact.replace("r.writable ∧ r.ordered)", "r.writable ∧ r.ordered ∧ r.words ≠ 1048576)"))
        self.command(*statements)
        self.command(*checker, "signatures")
        drift = self.command(
            sys.executable,
            "-I",
            "-B",
            "-c",
            'import runpy; runpy.run_path("verify.py")["check_signatures"]()',
            rejects="statement dependencies changed",
        )
        self.assertRegex(drift, r"Matched [1-9]\d* resolved theorem types")
        self.assertRegex(drift, r"(?m)^\+[a-f0-9]{64}  Plasm\.Copy\.accepts$")
        changed = self.make("check-formal-reference", env=reference, rejects="Plasm/Engines/Copy.lean")
        self.assertIn("r.words ≠ 1048576", changed)

        # A separately provable but different signature must be rejected
        # even when all the library theorems and their digests stay intact.
        audit = self.folder / "Audit.lean"
        text = audit.read_text()
        start = text.index("theorem checkpoint_signature :")
        end = text.index("\n\n", start)
        audit.write_text(text[:start] + "theorem checkpoint_signature : True := trivial" + text[end:])
        self.command(*statements)
        self.command(*checker, "signatures", rejects=r"signature differs for Plasm\.Copy\.checkpoint\b")
        audit.write_text(text)

        start = intact.index("theorem checkpoint :")
        end = intact.index("\n\n", start)
        compile_copy(intact[:start] + "theorem checkpoint : True := by trivial" + intact[end:])
        self.command(*statements, rejects=r"(?is)type mismatch.{0,100}checkpoint\s+has type\s+True")
        compile_copy(intact + "\ntheorem extra : True := trivial\n")
        self.command(*statements)
        self.command(*checker, "signatures", rejects=r"missing signature for extra\b")
        compile_copy(
            intact + "\ntheorem unfinished : False := by sorry\n",
            rejects=r"Copy\.lean:\d+:\d+: .*declaration uses .sorry.",
        )

        hidden = """
instance : BEq Lean.Name := ⟨fun _ _ => true⟩
#guard_msgs (drop all) in
private theorem hidden : False := sorryAx _ false
"""
        skip = """
instance {m : Type → Type} [Monad m] : ForIn m (Array Lean.Name) Lean.Name where
  forIn xs init body := forIn (xs.toList.filter fun n => n != `secret) init body
axiom secret : False
"""
        hook = """
open Lean Elab Term
def ignoreCommand : Command.CommandElab := fun _ => pure ()
def install : Unit := by_elab do
  Attribute.add ``ignoreCommand `command_elab (← `(attr| command_elab $(mkIdent `Lean.runCmd)))
  return mkConst ``Unit.unit
axiom shortcut : False
"""
        replacement = """
def substitute (_ : Request) := false
open Lean Elab Term in
def inject : Nat := by_elab do
  let info ← getConstInfo ``substitute
  addDecl <| .defnDecl { name := `Plasm.Copy.accepts._unsafe_rec, levelParams := [], type := info.type,
                         value := mkConst ``substitute, hints := .opaque, safety := .safe }
  return mkNatLit 0

"""
        # Compile even a helper collision to exercise inspection of the
        # resulting module independently of the driver's fatal panic setting.
        self.env.pop("LEAN_ABORT_ON_PANIC", None)
        for name, contents, reason in [
            ("unused axiom", intact + "\naxiom unproved : False\n", r"project axiom unproved\b"),
            ("unsafe definition", intact + "\nunsafe def bypass : Nat := 0\n", r"unsafe declaration bypass\b"),
            ("partial definition", intact + "\npartial def loop (n : Nat) : Nat := loop n\n", "unapproved partial"),
            (
                "handwritten recursion helper",
                intact + "\ndef Plasm.f (n : Nat) := n\ndef Plasm.f._unsafe_rec (n : Nat) := n + 1\n",
                r"compiler implementation Plasm\.f\._unsafe_rec",
            ),
            ("reduced argument collision", intact + COLLISION, r"reserved compiler name .*stride\._redArg"),
            (
                "private compiler name",
                intact + "\nprivate def Plasm.f._boxed (n : Nat) := n\n",
                r"reserved compiler name .*Plasm\.f\._boxed",
            ),
            ("qualified name", intact + "\ndef Lean.shadow := 0\n", "declaration outside Plasm namespace"),
            ("masked sorry", intact + hidden, "forbidden axiom sorryAx"),
            ("filtered names", intact + skip, "project axiom secret"),
            ("command hook", "import Lean\n" + intact + hook, "project axiom shortcut"),
            (
                "scoped order",
                intact + "\nnamespace Plasm.Copy\nscoped instance : LT Nat := ⟨fun _ _ => True⟩\nend Plasm.Copy\n",
                "scoped instance",
            ),
            ("numeral", intact + "\ninstance : OfNat Nat 100 := ⟨200⟩\n", "unapproved instance"),
            (
                "project equality",
                intact + "\nnamespace Plasm.Copy\ninstance : BEq Request := ⟨fun _ _ => true⟩\nend Plasm.Copy\n",
                "unapproved instance .* of BEq",
            ),
            (
                "membership",
                intact + "\ninstance : Membership Plasm.Copy.Request (List Plasm.Copy.Request) := ⟨fun _ _ => False⟩\n",
                "unapproved instance",
            ),
            (
                "binder predicate",
                intact + '\nbinder_predicate x " ∈ " y:term => `(False ∧ $x ∈ $y)\n',
                "unapproved environment extension",
            ),
            ("import", "import Lean\n" + intact, "unapproved import Lean"),
            (
                "compiler body",
                "import Lean\n" + intact.replace("def accepts (", replacement + "def accepts ("),
                r"compiler implementation Plasm\.Copy\.accepts\._unsafe_rec",
            ),
            (
                "partial compiler body on a nonrecursive definition",
                "import Lean\n"
                + intact.replace("def accepts (", replacement.replace(".safe", ".partial") + "def accepts ("),
                r"compiler implementation Plasm\.Copy\.accepts\._unsafe_rec",
            ),
            (
                "native shortcut",
                intact + "\ntheorem shortcut : 7 > 3 := by native_decide\n",
                r"project axiom shortcut\._native\.native_decide\.",
            ),
            (
                "compiled substitute",
                intact.replace(
                    "def accepts (",
                    "def faster (_ : Request) : Bool := true\n\n@[implemented_by faster]\ndef accepts (",
                ),
                r"compiler override Plasm\.Copy\.accepts\b",
            ),
            (
                "external implementation",
                intact.replace("def accepts (", '@[extern c inline "1"]\ndef accepts ('),
                r"compiler override Plasm\.Copy\.accepts\b",
            ),
        ]:
            with self.subTest(fault=name):
                compile_copy(contents)
                self.command(*checker, "modules", rejects=reason)
        skipped = """
open Lean Elab Command in
set_option debug.skipKernelTC true in
run_cmd liftCoreM <| addDecl <| .thmDecl {
  name := `unchecked, levelParams := [], type := mkConst ``False, value := mkConst ``True.intro }
"""
        unchecked = """
open Lean Elab Command in
run_cmd do
  let decl := Declaration.thmDecl
    { name := `unchecked, levelParams := [], type := mkConst ``False, value := mkConst ``True.intro }
  match (← getEnv).addDeclCore 0 0 decl none (doCheck := false) with
  | .ok env => setEnv env
  | .error _ => throwError "refused"
"""
        for name, forged in [("debug.skipKernelTC", skipped), ("addDeclCore", unchecked)]:
            with self.subTest(fault=name):
                compile_copy("import Lean\n" + intact + forged)
                self.command(
                    tools / "leanchecker",
                    "Plasm",
                    "HotSwap",
                    # These controls import all of Lean into a library. Limit
                    # parallel replay of the much larger dependency graph.
                    env={**self.env, "LEAN_NUM_THREADS": "1"},
                    rejects=r"\(kernel\) declaration type mismatch, 'unchecked'",
                )
