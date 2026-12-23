-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import Plasm.History

namespace Plasm.Boot

/-- 'version' changes on each table edit, including permission reductions. -/
inductive State where
  | services
  | kernel (version visible : Nat)
  | halted
  deriving DecidableEq, Repr

inductive Event where
  | callService
  | exitServices (mapKeyCurrent : Bool)
  | edit
  | ack (version : Nat)
  | dispatch
  | timeout
  deriving Repr

inductive Result where
  | service | retry | ok | denied | submit
  deriving DecidableEq, Repr

def step (s : State) (e : Event) : State × Result :=
  match s, e with
  | .services, .callService => (s, .service)
  | .services, .exitServices false => (s, .retry)
  | .services, .exitServices true => (.kernel 0 0, .ok)
  | .kernel v a, .edit =>
    if v + 1 < 2^64 then (.kernel (v + 1) a, .ok) else (.halted, .denied)
  | .kernel v _, .ack n => if n = v then (.kernel v v, .ok) else (s, .denied)
  | .kernel v a, .dispatch =>
    if v ≠ 0 ∧ v = a then (s, .submit) else (s, .denied)
  | _, .timeout => (.halted, .denied)
  | _, _ => (s, .denied)

def Valid : State → Prop
  | .kernel v a => a ≤ v ∧ v < 2^64
  | _ => True

theorem valid_history (es : List Event) : Valid (run step .services es) := by
  refine preserves (step := step) ?_ _ (by trivial) es
  intro s e h
  cases s <;> cases e <;> simp only [step] <;> try exact h
  all_goals try split
  all_goals simp [Valid] at * <;> omega

theorem no_return (v a : Nat) (es : List Event) :
    run step (.kernel v a) es ≠ .services := by
  refine preserves (step := step) (P := fun s : State => s ≠ .services) ?_ _ ?_ es
  · intro s e h
    cases s <;> cases e <;> simp_all [step] <;> split <;> simp
  · simp

theorem no_services {s : State} (h : s ≠ .services) (e : Event) :
    (step s e).2 ≠ .service := by
  cases s <;> cases e <;> simp_all [step] <;> split <;> simp

theorem acknowledged {s : State} (ok : (step s .dispatch).2 = .submit) :
    ∃ v, v ≠ 0 ∧ s = .kernel v v := by
  cases s <;> simp [step] at ok
  split at ok <;> simp_all <;> omega

theorem edit_blocks {v a : Nat} (h : a ≤ v) :
    (step (step (.kernel v a) .edit).1 .dispatch).2 = .denied := by
  by_cases limit : v + 1 < 2^64
  · simp only [step, limit, ↓reduceIte, show v + 1 ≠ a by omega, and_false]
  · simp only [step, limit, ↓reduceIte]

end Plasm.Boot
