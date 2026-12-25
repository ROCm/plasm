-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import HotSwap.Invariants

namespace HotSwap

theorem stage_invisible (c : Config) (s : Registry) (cell : Nat) (r : Record) (p : Receipt) :
    let t := (stage c s cell r p).1
    t.active = s.active ∧ t.sequence = s.sequence := by
  unfold stage
  split <;> exact ⟨rfl, rfl⟩

theorem ordinary_failure {c : Config} {s : Registry} {i : Nat} {next : Option Resident} {o : Outcome}
    (fail : (change c s i next o).2 ≠ .ok) :
    let t := (change c s i next o).1
    t.active = s.active ∧ t.sequence = s.sequence ∧ t.epoch = s.epoch := by
  generalize eq : change c s i next o = result at *
  simp only [change] at eq
  repeat' split at eq
  all_goals subst result
  all_goals first | exact ⟨rfl, rfl, rfl⟩ | exact (fail rfl).elim | cases o <;> exact ⟨rfl, rfl, rfl⟩

theorem unchanged_slot (c : Config) (s : Registry) (i : Nat) (next : Option Resident) (o : Outcome)
    {j : Nat} (other : j ≠ i) : (change c s i next o).1.active j = s.active j := by
  simp only [change]
  repeat first | rfl | split
  all_goals cases o <;> simp [settle, replace, other]

theorem repair_spare (current spare : Table) (last i : Nat) (next : Option Resident)
    (synced : ∀ j, j ≠ last → spare j = current j) :
    replace (replace spare last (current last)) i next = replace current i next := by
  funext j
  by_cases prev : j = last
  · simp [replace, prev]
  · simp [replace, prev, synced j prev]

theorem emergency_first (c : Config) (s : Registry) (o : Outcome) :
    let t := (step c s (.emergency o)).1
    t.active = (fun _ => none) ∧ t.epoch = 0 ∧ t.sequence = min (s.sequence + 1) (2^64 - 1) := by
  cases o <;> exact ⟨rfl, rfl, rfl⟩

theorem emergency_rebuild (c : Config) (s : Registry) :
    let result := step c s (.emergency .streamError)
    result.2 = (if s.epoch = 0 then .ok else .rebind) ∧ ∀ cell, result.1.pending cell = false := by
  simp [step, emergencyStatus, Outcome.status, settle]

theorem rebind_settles {c : Config} {s : Registry} {i : Nat} {next : Option Resident} {o : Outcome}
    (failed : (change c s i next o).2 = .rebind) :
    ∀ cell, (change c s i next o).1.pending cell = false := by
  generalize eq : change c s i next o = result at *
  simp only [change] at eq
  repeat' split at eq
  all_goals subst result; try contradiction
  cases o <;> first | contradiction | exact fun _ => rfl

/-- Admission serializes readers and publication. A live stream or packet can
    keep using an old image up to an idle proof, so pin the entire displaced set. -/
def Pinned (s : Registry) (r : Resident) : Prop :=
  s.cells r.key.cell = some r ∧ (selected s r = true ∨ s.pending r.key.cell = true)

theorem no_reuse {s : Registry} {r : Resident} (h : Pinned s r)
    (c : Config) (new : Record) (proof : Receipt) :
    (release s r).2 ≠ .ok ∧ (stage c s r.key.cell new proof).2 = .denied := by
  obtain ⟨installed, live | waiting⟩ := h
  · simp [release, stage, installed, live]
  · simp [release, stage, installed, waiting]
    split <;> simp

def noIdle : Event → Bool
  | .change _ _ o | .emergency o | .quiesce o => o == .timeout || o == .cacheError
  | _ => true

theorem pin_preserved (c : Config) (s : Registry) (e : Event) {r : Resident}
    (h : Pinned s r) (delay : noIdle e = true) : Pinned (step c s e).1 r := by
  cases e with
  | stage cell new proof =>
    simp only [step, stage]
    split
    · rename_i ok
      have ne : r.key.cell ≠ cell := by
        intro eq
        have contradiction := h.1
        rw [eq, ok.2.1] at contradiction
        contradiction
      exact ⟨by simp [replace, ne, h.1], h.2⟩
    · exact h
  | release x =>
    simp only [step, release]
    split <;> try exact h
    rename_i installed
    split <;> try exact h
    rename_i notActive
    split <;> try exact h
    rename_i notWaiting
    have ne : r.key.cell ≠ x.key.cell := by
      intro eq
      have same := h.1
      rw [eq, show s.cells x.key.cell = some x by simpa using installed] at same
      cases same
      exact h.2.elim notActive notWaiting
    exact ⟨by simp [replace, ne, h.1], h.2⟩
  | change i x o =>
    cases o <;> simp [noIdle] at delay
    all_goals simp only [step, change]; repeat first | exact h | split | contradiction
  | emergency o =>
    have pending : (publishGolden s).pending r.key.cell = true := by
      simp only [publishGolden, h.1, Bool.or_eq_true]
      exact h.2.symm
    cases o <;> simp [noIdle] at delay <;> exact ⟨h.1, Or.inr pending⟩
  | quiesce o => cases o <;> simp [noIdle] at delay <;> exact h

theorem emergency_pending (c : Config) (s : Registry) (o : Outcome) {r : Resident}
    (pinned : Pinned s r) (failed : o = .timeout ∨ o = .cacheError) :
    (step c s (.emergency o)).1.pending r.key.cell = true := by
  have kept := pin_preserved c s (.emergency o) pinned (by rcases failed with rfl | rfl <;> rfl)
  simpa [selected, (emergency_first c s o).1] using kept.2

def Stale (r : Resident) (s : Registry) : Prop :=
  r.key.serial ≤ s.serial ∧ s.cells r.key.cell ≠ some r

theorem released_stale {c : Config} {s : Registry} {r : Resident} (valid : Valid c s)
    (ok : (release s r).2 = .ok) : Stale r (release s r).1 := by
  generalize eq : release s r = result at *
  unfold release at eq
  repeat' split at eq
  all_goals subst result; try contradiction
  rename_i installed _ _
  have stored : s.cells r.key.cell = some r := by simpa using installed
  exact ⟨(valid.1 _ _ stored).2.2.1, by simp [replace]⟩

private theorem stale_step (c : Config) (r : Resident) (s : Registry) (e : Event) (h : Stale r s) :
    Stale r (step c s e).1 := by
  cases e with
  | stage cell new proof =>
    simp only [step, stage]
    split <;> try exact h
    refine ⟨Nat.le.step h.1, ?_⟩
    simp only [replace]
    split
    · intro eq
      have serial := congrArg (fun x : Resident => x.key.serial) (Option.some.inj eq)
      have bound := h.1
      simp only at serial
      omega
    · exact h.2
  | release x =>
    simp only [step, release]
    repeat first | exact h | split
    exact ⟨h.1, by simp only [replace]; split <;> simp [h.2]⟩
  | change i x o =>
    cases o <;> simp only [step, change] <;> repeat first | exact h | split
  | emergency o | quiesce o => cases o <;> exact h

theorem stale_forever {s : Registry} {r : Resident} (c : Config) (h : Stale r s) (es : List Event) :
    Stale r (Plasm.run (step c) s es) := Plasm.preserves (stale_step c r) _ h es

end HotSwap
