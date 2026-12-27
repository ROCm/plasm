-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import Plasm.History

namespace Plasm.Boot

/-- The version changes on each accepted table edit. An acknowledgment
    is an input. Physical gfx1201 and gfx1250 bare-metal GPU qualification
    is deferred to follow-up PRs (D4). -/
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

/-- Remaining map/exit pairs, whether a map awaits exit, and the boot phase.
The event is (isExit, EFI status). EFI errors set bit 63. These are observed
statuses, not an assertion that firmware validates map keys correctly. -/
def handoff (s : Nat × Bool × State) (e : Bool × Nat) : (Nat × Bool × State) × Result :=
  if s.2.2 ≠ .services then (s, .denied)
  else if s.1 = 0 ∨ s.2.1 ≠ e.1 ∨ 2^64 ≤ e.2 then ((0, false, .halted), .denied)
  else if e.1 then
    if e.2 < 2^63 then ((0, false, .kernel 0 0), .ok)
    else if 1 < s.1 then ((s.1 - 1, false, .services), .retry)
    else ((0, false, .halted), .denied)
  else if e.2 < 2^63 then ((s.1, true, .services), .service)
  else ((0, false, .halted), .denied)

def callsLeft (s : Nat × Bool × State) : Nat :=
  if s.2.2 = .services then 2 * s.1 - (if s.2.1 then 1 else 0) else 0

/-- The remaining service-call budget decreases on every return until zero. -/
theorem handoff_bound (s : Nat × Bool × State) (es : List (Bool × Nat)) :
    callsLeft (run handoff s es) ≤ callsLeft s - es.length := by
  induction es generalizing s with
  | nil => simp [run]
  | cons e es ih =>
    have dec : callsLeft (handoff s e).1 ≤ callsLeft s - 1 := by
      rcases s with ⟨n, pending, phase⟩
      rcases e with ⟨exit, status⟩
      by_cases h : phase = .services
      · subst phase
        cases exit <;> cases pending <;> simp [handoff] <;>
          (repeat' split) <;> simp [callsLeft] <;> omega
      · simp [handoff, callsLeft, h]
    change callsLeft (run handoff (handoff s e).1 es) ≤ _
    have := ih (handoff s e).1
    simp only [List.length_cons]
    omega

theorem handoff_exit (n status : Nat) :
    (handoff (n, true, .services) (true, status) =
      ((0, false, .kernel 0 0), .ok) ↔ 0 < n ∧ status < 2^63) ∧
    (handoff (n, true, .services) (true, status) =
      ((n - 1, false, .services), .retry) ↔ 1 < n ∧ 2^63 ≤ status ∧ status < 2^64) ∧
    (n = 1 → 2^63 ≤ status → handoff (n, true, .services) (true, status) =
      ((0, false, .halted), .denied)) := by
  simp [handoff]
  (repeat' split) <;> simp <;> omega

theorem handoff_map (n status : Nat) :
    (handoff (n, false, .services) (false, status) =
      ((n, true, .services), .service) ↔ 0 < n ∧ status < 2^63) ∧
    (0 < n → 2^63 ≤ status → handoff (n, false, .services) (false, status) =
      ((0, false, .halted), .denied)) := by
  simp [handoff]
  (repeat' split) <;> simp <;> omega

/-- Even a malformed history cannot admit a ninth call in the four-pair loop. -/
theorem handoff_limit (es : List (Bool × Nat)) (h : 8 ≤ es.length) (e : Bool × Nat) :
    (handoff (run handoff (4, false, .services) es) e).2 = .denied := by
  have bound := handoff_bound (4, false, .services) es
  generalize run handoff (4, false, .services) es = s at *
  rcases s with ⟨n, pending, phase⟩
  by_cases hs : phase = .services
  · subst phase
    have zero : n = 0 := by
      cases pending <;> simp [callsLeft] at bound <;> omega
    simp [handoff, zero]
  · simp [handoff, hs]

end Plasm.Boot
