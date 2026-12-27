-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import HotSwap.Protocol

namespace HotSwap

/-- A published candidate is backed by its exact, admitted installation. A
    displaced cell may remain pinned even when it has no active slot. -/
def Valid (c : Config) (s : Registry) : Prop :=
  (∀ cell r, s.cells cell = some r →
    r.key.session = c.session ∧ r.key.cell = cell ∧ r.key.serial ≤ s.serial ∧
    ∃ proof, admitImage c r.record proof = true) ∧
  (∀ i r, s.active i = some r → s.cells r.key.cell = some r ∧ r.record.slot = i)

theorem initial (c : Config) : Valid c {} := by simp [Valid]

private theorem stage_valid {c : Config} {s : Registry} (h : Valid c s)
    (cell : Nat) (r : Record) (proof : Receipt) : Valid c (stage c s cell r proof).1 := by
  unfold stage
  split
  · rename_i ok
    constructor
    · intro i x atCell
      simp only [replace] at atCell
      split at atCell
      · rename_i eq
        cases atCell
        exact ⟨rfl, eq.symm, Nat.le_refl _, proof, ok.2.2.2⟩
      · obtain ⟨session, key, serial, receipt⟩ := h.1 _ _ atCell
        exact ⟨session, key, Nat.le.step serial, receipt⟩
    · intro i x active
      obtain ⟨stored, slot⟩ := h.2 _ _ active
      have distinct : x.key.cell ≠ cell := by
        intro eq
        rw [eq, ok.2.1] at stored
        contradiction
      exact ⟨by simp [replace, distinct, stored], slot⟩
  · exact h

private theorem release_valid {c : Config} {s : Registry} (h : Valid c s)
    (r : Resident) : Valid c (release s r).1 := by
  unfold release
  split <;> try exact h
  rename_i installed
  split <;> try exact h
  rename_i inactive
  split <;> try exact h
  constructor
  · intro i x atCell
    simp only [replace] at atCell
    split at atCell <;> try contradiction
    exact h.1 i x atCell
  · intro i x active
    obtain ⟨stored, slot⟩ := h.2 i x active
    have distinct : x.key.cell ≠ r.key.cell := by
      intro same
      rw [same, show s.cells r.key.cell = some r by simpa using installed] at stored
      cases stored
      exact inactive (by simp [selected, slot]; exact active)
    exact ⟨by simp [replace, distinct, stored], slot⟩

private theorem settled {c : Config} {s : Registry} (h : Valid c s) (o : Outcome) :
    Valid c (settle s o) := by
  cases o <;> exact h

private theorem change_valid {c : Config} {s : Registry} (h : Valid c s)
    (i : Nat) (next : Option Resident) (o : Outcome) : Valid c (change c s i next o).1 := by
  simp only [change]
  split <;> try exact h
  rename_i ok
  split <;> try exact h
  split <;> try exact h
  split
  · subst o
    refine ⟨h.1, ?_⟩
    intro j x active
    simp only [replace] at active
    split at active
    · rename_i eq
      subst j next
      exact of_decide_eq_true ok.2
    · exact h.2 _ _ active
  · exact settled h o

theorem valid_step (c : Config) (s : Registry) (e : Event) (h : Valid c s) :
    Valid c (step c s e).1 := by
  cases e with
  | stage cell r proof => exact stage_valid h cell r proof
  | release r => exact release_valid h r
  | change i next o => exact change_valid h i next o
  | emergency o => exact settled (s := publishGolden s) ⟨h.1, by simp [publishGolden]⟩ o
  | quiesce o => exact settled h o

theorem valid_history (c : Config) (es : List Event) : Valid c (Plasm.run (step c) {} es) :=
  Plasm.preserves (valid_step c) _ (initial c) es

end HotSwap
