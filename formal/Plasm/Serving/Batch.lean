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

/-- One required token followed by the contiguous agreeing prefix of
    three drafts. The fifth slot holds the incumbent until completion. -/
def checkpoint (capacity pos current : Nat) (a b c : Bool) : Option (Nat × Nat) :=
  let count := if !a then 1 else if !b then 2 else if !c then 3 else 4
  if 0 < pos ∧ pos + 4 ≤ capacity ∧ capacity < 2^32 ∧ current < 5 then
    some (pos + count, (current + count) % 5)
  else none

theorem checkpoint_exact (capacity pos current : Nat) (a b c : Bool)
    (next slot : Nat) (ok : checkpoint capacity pos current a b c = some (next, slot)) :
    0 < pos ∧ pos < next ∧ next ≤ pos + 4 ∧ next ≤ capacity ∧ next < 2^32 ∧
    (pos + 1 < next ↔ a = true) ∧
    (pos + 2 < next ↔ a = true ∧ b = true) ∧
    (pos + 3 < next ↔ a = true ∧ b = true ∧ c = true) ∧
    slot = (current + (next - pos)) % 5 ∧ slot < 5 ∧ slot ≠ current := by
  cases a <;> cases b <;> cases c <;> simp [checkpoint] at ok ⊢ <;> omega

theorem checkpoint_admits (capacity pos current : Nat) (a b c : Bool) :
    (checkpoint capacity pos current a b c).isSome = true ↔
    0 < pos ∧ pos + 4 ≤ capacity ∧ capacity < 2^32 ∧ current < 5 := by
  simp only [checkpoint]
  split <;> simp_all

/-- After the previous verified token, stop counts drafts before the
    first terminator. A continuing step needs an acknowledged checkpoint. -/
def draftOutput (accepted budget stop : Nat) (ready : Bool) : Nat × Bool :=
  if budget ≤ accepted ∨ stop < accepted then (min budget stop, false)
  else if ready then (accepted, true) else (0, false)

theorem draft_output_exact (accepted budget stop : Nat) (ready : Bool) :
    let out := draftOutput accepted budget stop ready
    out.1 ≤ accepted ∧ out.1 ≤ budget ∧ out.1 ≤ stop ∧
    (out.2 = true ↔ accepted < budget ∧ accepted ≤ stop ∧ ready = true) ∧
    (out.2 = true → out.1 = accepted) ∧
    (budget ≤ accepted ∨ stop < accepted → out.1 = min budget stop) ∧
    (accepted < budget → accepted ≤ stop → ready = false → out.1 = 0) := by
  cases ready <;> simp only [draftOutput] <;> split <;> simp <;> omega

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

/-- Strict checkpoint trimming on a successful append. Arguments count
    complete pages. Skip recent pages and visit up to the returned count
    towards the root. Pinning and checkpoint exceptions can retain a visited
    page. Zero keep disables trimming on both paths. Finalization can
    repeat an append without advancing. A zero count means no visit. -/
def trimSpan (first : Bool) (before now prompt keep window : Nat) : Nat × Nat :=
  if keep = 0 ∨ now ≤ before then (0, 0)
  else if now ≤ prompt then
    (keep, if now ≤ keep then 0 else if first then 2^32 - 1 else now - before)
  else
    (window, now - window - max prompt (before - window))

theorem trim_span {first : Bool} {before now prompt keep window i : Nat}
    (bound : now < 2^32) :
    let span := trimSpan first before now prompt keep window
    i + span.1 < now ∧ now ≤ i + span.1 + span.2 ↔
      keep ≠ 0 ∧ before < now ∧
      ((now ≤ prompt ∧ i + keep < now ∧ (first = true ∨ before ≤ i + keep)) ∨
       (prompt < now ∧ prompt ≤ i ∧ before ≤ i + window ∧ i + window < now)) := by
  dsimp only [trimSpan]
  split
  · simp only
    omega
  rename_i active
  have keepOn : keep ≠ 0 := by omega
  have advance : before < now := by omega
  rw [and_iff_right keepOn, and_iff_right advance]
  split
  · split
    · simp only
      omega
    · cases first <;> simp <;> omega
  · simp only
    omega

/-- Reuse requires the low word stored at the previous append to match
    the full eviction counter. The owner still supplies the right tree,
    stable tokens and a counter which has not wrapped. -/
def reuseCursor (fast : Bool) (tail low current : Nat) : Bool :=
  fast && decide (tail ≠ 0 ∧ low = current)

theorem cursor_fresh {fast : Bool} {tail saved current : Nat} (mono : saved ≤ current) :
    reuseCursor fast tail (saved % 2^32) current = true ↔
    fast = true ∧ tail ≠ 0 ∧ saved = current ∧ current < 2^32 := by
  cases fast <;> simp [reuseCursor]
  omega

example : commit 15 4 1 = some ⟨16, 1⟩ ∧ commit 15 4 2 = some ⟨17, 2⟩ := by decide

end Plasm.Batch
