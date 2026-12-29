-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import Plasm.History

namespace Plasm.Offload

/-- One KV restore slot in one epoch. Assume a distinct, truthful,
    exactly-once completion for each pending copy. This is page ownership.
    Service checkpoint capture and restoration are deferred to follow-up PRs (D4). -/
structure State where
  generation : Nat := 0
  busy : Bool := false
  pending : Nat := 0
  cancelled : Bool := false
  deriving DecidableEq, Repr

inductive Event where
  | start (queued : Nat) (refusedNext : Bool)
  | cancel (id : Nat)
  | complete (id : Nat)
  | finish (id : Nat)
  deriving Repr

inductive Result where
  | callerOwns | admitted | marked | landed | discard | publish | denied
  deriving DecidableEq, Repr

def idle (s : State) : State := {generation := s.generation}

def step (s : State) : Event → State × Result
  | .start n failed =>
    if s.busy ∨ s.generation ≥ 32767 ∨ n ≥ 2^32 ∨ (failed ∧ n = 0) then (s, .callerOwns)
    else (⟨s.generation + 1, true, n, failed⟩, .admitted)
  | .cancel id =>
    if s.busy ∧ id = s.generation then
      if s.pending = 0 then (idle s, .discard) else ({s with cancelled := true}, .marked)
    else (s, .denied)
  | .complete id =>
    if s.busy ∧ id = s.generation ∧ 0 < s.pending then
      if s.cancelled ∧ s.pending = 1 then (idle s, .discard)
      else ({s with pending := s.pending - 1}, .landed)
    else (s, .denied)
  | .finish id =>
    if s.busy ∧ id = s.generation ∧ s.pending = 0 ∧ s.cancelled = false then (idle s, .publish)
    else (s, .denied)

def Valid (s : State) : Prop :=
  s.generation ≤ 32767 ∧ (s.busy = true → 0 < s.generation) ∧
  (0 < s.pending → s.busy = true) ∧ (s.cancelled = true → 0 < s.pending)

theorem valid_step (s : State) (e : Event) (h : Valid s) : Valid (step s e).1 := by
  cases e <;> simp only [step] <;> split <;> try exact h
  all_goals try split
  all_goals simp [Valid, idle] at * <;> grind

theorem valid_history (es : List Event) : Valid (run step {} es) :=
  preserves valid_step _ (by simp [Valid]) es

theorem only_ready (s : State) (e : Event) (h : (step s e).2 = .publish) :
    e = .finish s.generation ∧ s.busy = true ∧ s.pending = 0 ∧ s.cancelled = false ∧
    (step s e).1 = idle s := by
  cases e <;> simp only [step] at * <;> split at h <;> simp_all
  all_goals split at h <;> contradiction

theorem pinned (s : State) (e : Event) (busy : s.busy = true) (pending : 0 < s.pending)
    (delay : e ≠ .complete s.generation ∨ 1 < s.pending) :
    let r := step s e
    r.1.busy = true ∧ r.1.generation = s.generation ∧ r.2 ≠ .discard ∧ r.2 ≠ .publish ∧
    (s.cancelled = true → r.1.cancelled = true) := by
  cases e <;> simp [step, busy, pending, Nat.ne_of_gt pending]
  all_goals split <;> simp_all
  all_goals split <;> simp_all <;> omega

theorem first_refusal (s : State) : step s (.start 0 true) = (s, .callerOwns) := by
  simp [step]

theorem retire {s : State} (limit : s.generation = 32767) (n : Nat) (failed : Bool) :
    step s (.start n failed) = (s, .callerOwns) := by
  simp [step, limit]

example : step {generation := 32766} (.start 1 false) =
    (⟨32767, true, 1, false⟩, .admitted) := by decide

theorem no_wrap (s : State) (es : List Event) :
    s.generation ≤ (run step s es).generation := by
  refine preserves (step := step) (P := fun x => s.generation ≤ x.generation) ?_ s (Nat.le_refl _) es
  intro x e h
  cases e <;> simp only [step] <;> split <;> try exact h
  all_goals try split
  all_goals simp [idle, h] <;> omega

theorem stale_cancel {old : Nat} {s : State} (stale : old < s.generation) (es : List Event) :
    step (run step s es) (.cancel old) = (run step s es, .denied) := by
  have lt := Nat.lt_of_lt_of_le stale (no_wrap s es)
  simp [step, Nat.ne_of_lt lt]

/-- The signed ABI reserves negative results for failure. -/
def restoreId (slot generation : Nat) : Option Nat :=
  if slot < 65536 ∧ 0 < generation ∧ generation ≤ 32767 then
    some (generation * 65536 + slot)
  else none

theorem restore_id_fields {slot generation id : Nat}
    (ok : restoreId slot generation = some id) :
    0 < id ∧ id < 2^31 ∧ id % 65536 = slot ∧ id / 65536 = generation := by
  simp only [restoreId] at ok
  split at ok <;> try contradiction
  cases ok
  omega

theorem never_reissued (s : State) (events : List Event) (slot id : Nat)
    (old : restoreId slot s.generation = some id) (n : Nat) (failed : Bool)
    (admit : (step (run step s events) (.start n failed)).2 = .admitted) :
    restoreId slot (step (run step s events) (.start n failed)).1.generation ≠ some id := by
  have mono : s.generation ≤ (run step s events).generation := by
    refine preserves (step := step) (P := fun t => s.generation ≤ t.generation) ?_ s (by omega) events
    intro t e h
    cases e <;> simp only [step] <;> split <;> try exact h
    all_goals try split
    all_goals simp [idle] <;> omega
  intro again
  have past := (restore_id_fields old).2.2.2
  simp only [step] at admit again
  split at admit
  · contradiction
  · rename_i accepted
    rw [ite_eq_right accepted] at again
    have future := (restore_id_fields again).2.2.2
    simp only at future
    omega

/-- Between sessions the sole owner must have dropped all handles, including
    completed handles kept for retry. The backend must have no live tickets.
    Slot zero retiring triggers a scan of the entire table, even the last slot. -/
def renew (held copies : Nat) (slots : List State) : Option (List State) :=
  if held = 0 ∧ copies = 0 ∧ slots.head?.map State.generation = some 32767 ∧
      slots.all (fun s => !s.busy) then
    some (List.replicate slots.length {})
  else none

theorem renewal_iff (held copies : Nat) (slots next : List State) :
    renew held copies slots = some next ↔
    held = 0 ∧ copies = 0 ∧ slots.head?.map State.generation = some 32767 ∧
    (∀ s ∈ slots, s.busy = false) ∧ next = List.replicate slots.length {} := by
  simp only [renew, List.all_eq_true, Bool.not_eq_true']
  split <;> simp only [Option.some.injEq, reduceCtorEq] <;> grind

/-- A public restore handle extends the slot and generation with a
    non-wrapping epoch. The sign bit is reserved for begin errors. -/
def restoreHandle (epoch slot generation : Nat) : Option Nat :=
  if epoch < 2^31 then
    (restoreId slot generation).map fun id => epoch * 2^32 + id
  else none

theorem handle_fields {epoch slot generation id : Nat}
    (ok : restoreHandle epoch slot generation = some id) :
    0 < id ∧ id < 2^63 ∧ id / 2^32 = epoch ∧
    restoreId slot generation = some (id % 2^32) := by
  unfold restoreHandle at ok
  split at ok <;> try contradiction
  cases low : restoreId slot generation with
  | none => simp [low] at ok
  | some value =>
    obtain ⟨_, _, _, _⟩ := restore_id_fields low
    simp only [low, Option.map_some, Option.some.injEq] at ok
    simp only [Option.some.injEq]
    omega

theorem epoch_separation {e e' slot gen slot' gen' id : Nat}
    (first : restoreHandle e slot gen = some id) (later : e < e') :
    restoreHandle e' slot' gen' ≠ some id := by
  intro again
  have old := (handle_fields first).2.2.1
  have current := (handle_fields again).2.2.1
  omega

/-- One reservation in a loaded allocator. Assume successful compare-and-exchanges
    are atomic and ordered. Initialization and renewal share this cursor.
    Its terminal value fits the counter but cannot be a handle epoch. -/
def issueEpoch (cursor : Nat) : Option (Nat × Nat) :=
  if cursor < 2^31 then some (cursor, cursor + 1) else none

theorem issue_epoch_iff {cursor epoch next : Nat} :
    issueEpoch cursor = some (epoch, next) ↔
    cursor < 2^31 ∧ epoch = cursor ∧ next = cursor + 1 := by
  unfold issueEpoch
  split <;> simp_all [eq_comm] <;> omega

/-- Other engines may take any number of intervening epochs. -/
theorem reinitialization_separation {clock e next later e' stop slot gen slot' gen' id : Nat}
    (init : issueEpoch clock = some (e, next))
    (first : restoreHandle e slot gen = some id) (advance : next ≤ later)
    (reinit : issueEpoch later = some (e', stop)) :
    restoreHandle e' slot' gen' ≠ some id := by
  obtain ⟨_, _, _⟩ := issue_epoch_iff.mp init
  obtain ⟨_, _, _⟩ := issue_epoch_iff.mp reinit
  exact epoch_separation first (by omega)

/-- The owner reports its held handles. Assembly checks table state, queued
    copies and the shared cursor, which other engines can also advance. -/
def renewAt (cursor epoch held copies : Nat) (slots : List State) :
    Option (Nat × Nat × List State) := do
  if epoch ≥ cursor then none else
    let rows ← renew held copies slots
    let (e, next) ← issueEpoch cursor
    return (e, next, rows)

theorem renewal_at_iff {cursor epoch held copies e next : Nat} {slots rows : List State} :
    renewAt cursor epoch held copies slots = some (e, next, rows) ↔
    epoch < cursor ∧ cursor < 2^31 ∧ e = cursor ∧ next = cursor + 1 ∧
      renew held copies slots = some rows := by
  unfold renewAt issueEpoch
  by_cases past : epoch ≥ cursor
  · simp [past, Nat.not_lt.mpr past]
  · have before := Nat.lt_of_not_ge past
    cases h : renew held copies slots <;>
      by_cases live : cursor < 2^31 <;> simp [past, before, live, eq_comm]

/-- The special case in which no other reservation intervenes. -/
def renewHandles (epoch held copies : Nat) (slots : List State) :
    Option (Nat × List State) :=
  if epoch + 1 < 2^31 then
    (renew held copies slots).map fun rows => (epoch + 1, rows)
  else none

theorem renewal_epoch {epoch held copies e : Nat} {slots next : List State} :
    renewHandles epoch held copies slots = some (e, next) ↔
    epoch + 1 < 2^31 ∧ e = epoch + 1 ∧ renew held copies slots = some next := by
  unfold renewHandles
  split <;> rename_i h
  · cases renew held copies slots <;> simp [h, eq_comm]
  · simp [h]

theorem renewal_successor {epoch held copies e : Nat} {slots next : List State} :
    renewAt (epoch + 1) epoch held copies slots = some (e, epoch + 2, next) ↔
    renewHandles epoch held copies slots = some (e, next) := by
  rw [renewal_at_iff, renewal_epoch]
  simp

/-- Count only completion reports for the generation that was pending
    on entry. Reports for another generation cannot release this slot. -/
def reports (generation : Nat) : List Event → Nat
  | [] => 0
  | .complete id :: es => (if id = generation then 1 else 0) + reports generation es
  | _ :: es => reports generation es

theorem renewal_waits (s : State) (es : List Event) (held copies : Nat)
    (slots next : List State) (valid : Valid s) (member : run step s es ∈ slots)
    (ok : renew held copies slots = some next) :
    s.pending ≤ reports s.generation es := by
  have quiet := ((renewal_iff held copies slots next).mp ok).2.2.2.1 _ member
  clear member ok
  induction es generalizing s with
  | nil =>
    have h := valid.2.2.1
    change s.busy = false at quiet
    have : ¬ 0 < s.pending := fun pos => Bool.noConfusion (quiet.symm.trans (h pos))
    omega
  | cons e es ih =>
    change (run step (step s e).1 es).busy = false at quiet
    have bound := ih _ (valid_step s e valid) quiet
    by_cases pos : 0 < s.pending
    · have busy := valid.2.2.1 pos
      cases e <;> simp [reports, step, busy, pos, Nat.ne_of_gt pos, idle] at bound ⊢
      all_goals grind
    · omega

end Plasm.Offload
