-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import Plasm.Words

namespace Plasm.Batch

structure Commit where
  length : Nat
  pages : Nat
  deriving DecidableEq, Repr

def commit (old pending accepted : Nat) : Option Commit :=
  let n := old + min pending accepted
  if old + pending + 15 < 2^32 ∧ accepted < 2^32 then some ⟨n, ceilDiv n 16⟩ else none

theorem exact_commit {old pending accepted : Nat} {out : Commit}
    (ok : commit old pending accepted = some out) :
    out.length = old + min pending accepted ∧ old ≤ out.length ∧ out.length ≤ old + pending ∧
    out.length + 15 < 2^32 ∧ out.length ≤ out.pages * 16 ∧
    out.pages * 16 < out.length + 16 ∧ out.pages ≤ ceilDiv (old + pending) 16 := by
  simp only [commit] at ok
  split at ok <;> try contradiction
  cases ok
  simp [ceilDiv]
  omega

/-- Page identifiers in 'resident' are logical indices within this request.
    The caller establishes that each resident mapping is still pinned. -/
def hit (query cached resident : List Nat) (window : Nat) : Bool :=
  let first := (cached.length - window) / 16
  decide (0 < window ∧ cached ≠ [] ∧ query.take cached.length = cached) &&
    (List.range (ceilDiv cached.length 16)).all (fun p => decide (p < first ∨ p ∈ resident))

theorem exact_hit {query cached resident : List Nat} {window : Nat}
    (ok : hit query cached resident window = true) :
    query.take cached.length = cached ∧ cached ≠ [] ∧
    ∀ i, cached.length - window ≤ i → i < cached.length → i / 16 ∈ resident := by
  simp only [hit, Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true, List.mem_range] at ok
  refine ⟨ok.1.2.2, ok.1.2.1, ?_⟩
  intro i lo hi
  have need : i / 16 < ceilDiv cached.length 16 := by unfold ceilDiv; omega
  exact (ok.2 _ need).resolve_left (by omega)

example : commit 15 4 1 = some ⟨16, 1⟩ ∧ commit 15 4 2 = some ⟨17, 2⟩ := by decide

end Plasm.Batch
