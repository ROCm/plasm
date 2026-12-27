-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import Plasm.History

namespace Plasm.Pages

/-- The stack head is the next free page, corresponding to free_stack[free_top-1]. -/
structure Pool where
  free : List Nat
  refs : Nat → Nat

def init (capacity : Nat) : Pool := ⟨List.range capacity, fun _ => 0⟩

inductive Event where
  | alloc
  | retain (id : Nat)
  | release (id : Nat)
  deriving Repr

inductive Result where
  | got (id : Nat)
  | empty | retained | dropped | freed | refused
  deriving DecidableEq, Repr

def put (f : Nat → Nat) (id n i : Nat) : Nat := if i = id then n else f i

def step (cap : Nat) (s : Pool) : Event → Pool × Result
  | .alloc =>
    match s.free with
    | [] => (s, .empty)
    | id :: tail => (⟨tail, put s.refs id 1⟩, .got id)
  | .retain id =>
    if id < cap ∧ 0 < s.refs id ∧ s.refs id < 65535 then
      (⟨s.free, put s.refs id (s.refs id + 1)⟩, .retained)
    else (s, .refused)
  | .release id =>
    if id < cap ∧ 0 < s.refs id then
      if s.refs id = 1 then (⟨id :: s.free, put s.refs id 0⟩, .freed)
      else (⟨s.free, put s.refs id (s.refs id - 1)⟩, .dropped)
    else (s, .refused)

def Valid (cap : Nat) (s : Pool) : Prop :=
  s.free.Nodup ∧ ∀ i, (i ∈ s.free ↔ i < cap ∧ s.refs i = 0) ∧ s.refs i ≤ 65535

theorem initial (cap : Nat) : Valid cap (init cap) := by
  simp [Valid, init, List.nodup_range]

private theorem update_live {cap id n : Nat} {s : Pool} (h : Valid cap s)
    (live : 0 < s.refs id) (new : 0 < n ∧ n ≤ 65535) :
    Valid cap ⟨s.free, put s.refs id n⟩ := by
  refine ⟨h.1, fun i => ?_⟩
  by_cases eq : i = id
  · subst i
    simp [put, (h.2 id).1, Nat.ne_of_gt live, Nat.ne_of_gt new.1, new.2]
  · simpa [put, eq] using h.2 i

theorem valid_step (cap : Nat) (s : Pool) (e : Event) (h : Valid cap s) :
    Valid cap (step cap s e).1 := by
  cases e with
  | alloc =>
    simp only [step]
    split
    · exact h
    · rename_i id tail eq
      have nodup := h.1
      rw [eq, List.nodup_cons] at nodup
      refine ⟨nodup.2, fun i => ?_⟩
      by_cases same : i = id
      · subst i
        simp [put, nodup.1]
      · simpa [eq, same, put] using h.2 i
  | retain id =>
    simp only [step]
    split
    · rename_i ok
      exact update_live h ok.2.1 ⟨by omega, by omega⟩
    · exact h
  | release id =>
    simp only [step]
    split
    · rename_i ok
      split
      · have absent : id ∉ s.free := by simp [(h.2 id).1, Nat.ne_of_gt ok.2]
        refine ⟨List.nodup_cons.mpr ⟨absent, h.1⟩, fun i => ?_⟩
        by_cases same : i = id
        · subst i
          simp [put, ok.1]
        · simpa [put, same] using h.2 i
      · have bound := (h.2 id).2
        exact update_live h ok.2 ⟨by omega, by omega⟩
    · exact h

theorem valid_history (cap : Nat) (es : List Event) :
    Valid cap (run (step cap) (init cap) es) :=
  preserves (valid_step cap) _ (initial cap) es

theorem owned_never_free (cap : Nat) (es : List Event) (i : Nat) :
    let s := run (step cap) (init cap) es
    0 < s.refs i → i ∉ s.free ∧ s.refs i < 2^16 := by
  have rule := (valid_history cap es).2 i
  intro s live
  refine ⟨fun mem => ?_, ?_⟩
  · exact Nat.ne_of_gt live (rule.1.mp mem).2
  · exact Nat.lt_succ_of_le rule.2

theorem refuse_overflow {cap id : Nat} {s : Pool} (full : s.refs id = 65535) :
    step cap s (.retain id) = (s, .refused) := by simp [step, full]

theorem retain_one {cap id : Nat} {s : Pool}
    (h : id < cap ∧ 0 < s.refs id ∧ s.refs id < 65535) :
    (step cap s (.retain id)).2 = .retained ∧
    (step cap s (.retain id)).1.refs id = s.refs id + 1 := by
  simp [step, h, put]

theorem release_one {cap id : Nat} {s : Pool} (h : id < cap ∧ 0 < s.refs id) :
    let next := (step cap s (.release id)).1
    next.refs id + 1 = s.refs id ∧ ∀ i, i ≠ id → next.refs i = s.refs i := by
  rw [step, ite_eq_left h]
  split
  · rename_i one
    exact ⟨by simp [put, one], fun i hi => by simp [put, hi]⟩
  · exact ⟨by simp [put]; omega, fun i hi => by simp [put, hi]⟩

/-- Acquire the full and sliding-window references for one node. If the
    second retain fails, run the same compensating release as the inserter. -/
def acquirePair (c d i j : Nat) (full window : Pool) : Pool × Pool × Bool :=
  let a := step c full (.retain i)
  if a.2 = .retained then
    let b := step d window (.retain j)
    if b.2 = .retained then (a.1, b.1, true)
    else ((step c a.1 (.release i)).1, b.1, false)
  else (a.1, window, false)

theorem pair_rollback (c d i j : Nat) (full window : Pool)
    (failed : (acquirePair c d i j full window).2.2 = false) :
    acquirePair c d i j full window = (full, window, false) := by
  by_cases first : i < c ∧ 0 < full.refs i ∧ full.refs i < 65535
  · by_cases second : j < d ∧ 0 < window.refs j ∧ window.refs j < 65535
    · simp [acquirePair, step, first, second] at failed
    · have live : full.refs i ≠ 0 := by omega
      have undo : put (put full.refs i (full.refs i + 1)) i (full.refs i) = full.refs := by
        funext k
        by_cases same : k = i <;> simp [put, same]
      have atId : put full.refs i (full.refs i + 1) i = full.refs i + 1 := by simp [put]
      simp [acquirePair, step, first, second, atId, live, undo]
  · simp [acquirePair, step, first]

/-- Pin a nonempty sequence of distinct, live metadata records. The caller
    supplies a stable path from leaf to root, or one ready host page.
    Unlike a pool reference, a reader pin can start at zero. -/
def pinPath (counts : List Nat) : List Nat × Bool :=
  if counts ≠ [] ∧ counts.all (fun n => n < 4294967295) then
    (counts.map Nat.succ, true)
  else (counts, false)

theorem pin_exact (counts : List Nat) (ok : (pinPath counts).2 = true) :
    (pinPath counts).1 = counts.map Nat.succ ∧
    (∀ n ∈ (pinPath counts).1, 0 < n ∧ n < 2^32) ∧
    (pinPath counts).1.map Nat.pred = counts := by
  unfold pinPath at *
  split
  · rename_i room
    refine ⟨rfl, ?_, ?_⟩
    · intro n mem
      obtain ⟨m, inside, rfl⟩ := List.mem_map.mp mem
      have h : m < 4294967295 := of_decide_eq_true (List.all_eq_true.mp room.2 m inside)
      omega
    · simp [List.map_map, Function.comp_def]
  · split at ok <;> simp_all

theorem pin_saturated (counts : List Nat) (full : 4294967295 ∈ counts) :
    pinPath counts = (counts, false) := by
  unfold pinPath
  split
  · rename_i room
    have h := List.all_eq_true.mp room.2 4294967295 full
    contradiction
  · rfl

/-- The node table stays fixed between the preflight and the update pass.
    Parent index 0xffffffff marks the end of the path. -/
structure PinTree where
  size : Nat
  live : Nat → Bool
  parent : Nat → Nat
  count : Nat → Nat

def pinWalk (t : PinTree) : Nat → Nat → Option (List Nat)
  | 0, _ => none
  | fuel + 1, i =>
    if i < t.size ∧ t.live i ∧ t.count i < 4294967295 then
      if t.parent i = 4294967295 then some [i]
      else (pinWalk t fuel (t.parent i)).map (i :: ·)
    else none

/-- Nonempty, exact leaf-to-root chain with room for one reader. -/
def pinChain (t : PinTree) : Nat → List Nat → Prop
  | _, [] => False
  | i, j :: tail =>
    i = j ∧ i < t.size ∧ t.live i = true ∧ t.count i < 4294967295 ∧
      if t.parent i = 4294967295 then tail = [] else pinChain t (t.parent i) tail

theorem pin_walk_iff (t : PinTree) (fuel i : Nat) (path : List Nat) :
    pinWalk t fuel i = some path ↔ pinChain t i path ∧ path.length ≤ fuel := by
  induction fuel generalizing i path with
  | zero => cases path <;> simp [pinWalk, pinChain]
  | succ fuel ih =>
    by_cases ok : i < t.size ∧ t.live i ∧ t.count i < 4294967295
    · rw [pinWalk, ite_eq_left ok]
      by_cases stop : t.parent i = 4294967295
      · cases path <;> simp [pinChain, stop, ok.1, ok.2.1, ok.2.2] <;> grind
      · cases path <;> simp [pinChain, stop, ok.1, ok.2.1, ok.2.2, Option.map_eq_some_iff, ih] <;> grind
    · rw [pinWalk, ite_eq_right ok]
      cases path <;> simp [pinChain] <;> grind

private theorem pin_chain_unique {t : PinTree} {i : Nat} {p q : List Nat}
    (x : pinChain t i p) (y : pinChain t i q) : p = q := by
  induction p generalizing i q with
  | nil => simp [pinChain] at x
  | cons a p ih =>
    cases q with
    | nil => simp [pinChain] at y
    | cons b q =>
      simp only [pinChain] at x y
      obtain ⟨rfl, _, _, _, xp⟩ := x
      obtain ⟨rfl, _, _, _, yq⟩ := y
      split at xp <;> rename_i h
      · rw [ite_eq_left h] at yq
        rw [xp, yq]
      · rw [ite_eq_right h] at yq
        rw [ih xp yq]

private theorem pin_chain_suffix {t : PinTree} {i j : Nat} {p : List Nat}
    (x : pinChain t i p) (mem : j ∈ p) :
    ∃ q, pinChain t j q ∧ q.length ≤ p.length := by
  induction p generalizing i with
  | nil => simp at mem
  | cons a p ih =>
    rcases List.mem_cons.mp mem with eq | inside
    · have head := x
      rw [pinChain] at head
      have h : i = a := head.1
      rw [eq, ← h]
      exact ⟨_, x, Nat.le_refl _⟩
    · rw [pinChain] at x
      obtain ⟨_, _, _, _, parent⟩ := x
      split at parent
      · simp [parent] at inside
      · obtain ⟨q, chain, len⟩ := ih parent inside
        exact ⟨q, chain, Nat.le_trans len (Nat.le_succ _)⟩

theorem pin_chain_distinct {t : PinTree} {i : Nat} {path : List Nat}
    (chain : pinChain t i path) : path.Nodup := by
  induction path generalizing i with
  | nil => simp
  | cons a path ih =>
    have full := chain
    rw [pinChain] at chain
    obtain ⟨rfl, _, _, _, parent⟩ := chain
    split at parent
    · simp [parent]
    · refine List.nodup_cons.mpr ⟨?_, ih parent⟩
      intro mem
      obtain ⟨q, suffixChain, len⟩ := pin_chain_suffix parent mem
      rw [pin_chain_unique suffixChain full, List.length_cons] at len
      omega

private theorem member_bounds {t : PinTree} {i j : Nat} {p : List Nat}
    (x : pinChain t i p) (mem : j ∈ p) :
    j < t.size ∧ t.live j = true ∧ t.count j < 4294967295 := by
  obtain ⟨q, chain, _⟩ := pin_chain_suffix x mem
  cases q with
  | nil => simp [pinChain] at chain
  | cons a q =>
    rw [pinChain] at chain
    exact ⟨chain.2.1, chain.2.2.1, chain.2.2.2.1⟩

theorem pin_walk_capacity (t : PinTree) (i : Nat) (path : List Nat) :
    pinWalk t t.size i = some path ↔ pinChain t i path := by
  rw [pin_walk_iff]
  refine ⟨fun h => h.1, fun chain => ⟨chain, ?_⟩⟩
  have size := (pin_chain_distinct chain).length_le_of_subset
    (l₂ := List.range t.size) (fun _ mem => List.mem_range.mpr (member_bounds chain mem).1)
  simpa using size

/-- Count projection of the second pass. Each visit increments one node. -/
def applyPins (counts : Nat → Nat) : List Nat → Nat → Nat
  | [], j => counts j
  | k :: rest, j => if k = j then applyPins counts rest j + 1 else applyPins counts rest j

def pinTree (t : PinTree) (i : Nat) : (Nat → Nat) × Bool :=
  match pinWalk t t.size i with
  | none => (t.count, false)
  | some path => (applyPins t.count path, true)

private theorem apply_distinct (counts : Nat → Nat) (path : List Nat) (j : Nat)
    (unique : path.Nodup) :
    applyPins counts path j = if j ∈ path then counts j + 1 else counts j := by
  induction path with
  | nil => simp [applyPins]
  | cons k path ih =>
    obtain ⟨fresh, tail⟩ := List.nodup_cons.mp unique
    rw [applyPins, ih tail]
    by_cases h : k = j
    · subst k
      simp [fresh]
    · simp [h, Ne.symm h]

theorem pin_tree_refusal (t : PinTree) (i : Nat) :
    pinTree t i = (t.count, false) ↔ ¬ ∃ path, pinChain t i path := by
  unfold pinTree
  cases h : pinWalk t t.size i with
  | none =>
    refine ⟨fun _ => ?_, fun _ => rfl⟩
    rintro ⟨path, chain⟩
    rw [(pin_walk_capacity t i path).mpr chain] at h
    contradiction
  | some path =>
    have chain := (pin_walk_capacity t i path).mp h
    simp [show ∃ p, pinChain t i p from ⟨path, chain⟩]

theorem pin_tree_acquired {t : PinTree} {i : Nat} {path : List Nat}
    (chain : pinChain t i path) :
    (pinTree t i).2 = true ∧
    (∀ j ∈ path, (pinTree t i).1 j = t.count j + 1 ∧ (pinTree t i).1 j < 2^32) ∧
    (∀ j, j ∉ path → (pinTree t i).1 j = t.count j) ∧
    pinPath (path.map t.count) = (path.map (pinTree t i).1, true) := by
  unfold pinTree
  rw [(pin_walk_capacity t i path).mpr chain]
  have exactCount := fun j => apply_distinct t.count path j (pin_chain_distinct chain)
  refine ⟨rfl, ?_, ?_, ?_⟩
  · intro j mem
    have bound := (member_bounds chain mem).2.2
    simp [exactCount, mem]
    omega
  · intro j absent
    simp [exactCount, absent]
  · have nonempty : path ≠ [] := by
      intro empty
      simp [empty, pinChain] at chain
    have space : (path.map t.count).all (fun n => n < 4294967295) = true := by
      apply List.all_eq_true.mpr
      intro n mem
      obtain ⟨j, inside, rfl⟩ := List.mem_map.mp mem
      exact decide_eq_true (member_bounds chain inside).2.2
    rw [pinPath, ite_eq_left ⟨by simpa using nonempty, space⟩, List.map_map]
    have same : path.map (Nat.succ ∘ t.count) = path.map (applyPins t.count path) := by
      apply List.map_congr_left
      intro j mem
      simp [exactCount, mem]
    exact congrArg (fun xs => (xs, true)) same

end Plasm.Pages
