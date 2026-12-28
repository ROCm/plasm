-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import HotSwap.Managed

namespace HotSwap.Managed

def Valid (c : Config) (s : State) : Prop :=
  HotSwap.Valid c s.core ∧ ∀ b, s.current = some b →
    b.snapshot = s.core.active ∧ b.token.session = c.session ∧ b.token.id = s.issued ∧
    b.token.sequence = s.core.sequence ∧ s.recovering = false

private theorem command_valid {c : Config} {s : Registry} (h : HotSwap.Valid c s) (op : Command) :
    HotSwap.Valid c (command c s op).1 := by
  cases op with
  | stage cell r p => exact HotSwap.valid_step c s (.stage cell r p) h
  | release r => exact HotSwap.valid_step c s (.release r) h
  | rollback i o => exact HotSwap.valid_step c s (.change i none o) h
  | promote r a p o =>
    simp only [command]
    split
    · exact HotSwap.valid_step c s (.change r.record.slot (some r) o) h
    · exact h

theorem valid_step (c : Config) (s : State) (e : Event) (h : Valid c s) :
    Valid c (step c s e).1 := by
  cases e with
  | control op =>
    simp only [step]
    split <;> try exact h
    rename_i ready
    simp at ready
    exact ⟨command_valid h.1 op, by simp [ready.2]⟩
  | beginBatch owner =>
    simp only [step]
    split <;> try exact h
    rename_i ready
    refine ⟨h.1, ?_⟩
    simp
    grind
  | emergency o =>
    exact ⟨HotSwap.valid_step c s.core (.emergency o) h.1, by simp [step]⟩
  | recover idle restored =>
    simp only [step]
    split <;> try exact h
    rename_i ok
    refine ⟨HotSwap.valid_step c s.core (.quiesce .ready) h.1, ?_⟩
    intro b current
    have := (h.2 b current).2.2.2.2
    simp [this] at ok
  | enqueue | close | finish =>
    simp only [step]
    split <;> try exact h
    rename_i b current
    have snap := h.2 b current
    repeat' first | exact h | split
    all_goals exact ⟨h.1, by simp [snap]⟩

theorem valid_history (c : Config) (es : List Event) :
    Valid c (Plasm.run (step c) {} es) :=
  Plasm.preserves (valid_step c) _ ⟨initial c, by simp⟩ es

theorem one_snapshot {c : Config} {s : State} {key : Token} {i n lds : Nat}
    {room flush : Bool} {r : Record} (h : Valid c s)
    (ok : (step c s (.enqueue key i n lds room)).2 = .packet r flush) :
    ∃ b, s.current = some b ∧ b.token = key ∧ b.closed = false ∧
      key.sequence = s.core.sequence ∧ b.snapshot = s.core.active ∧
      r = read c b.snapshot i ∧ canLaunch c i r n lds = true ∧ room = true ∧ flush = s.needsClear := by
  simp only [step] at ok
  split at ok <;> try contradiction
  rename_i b current
  split at ok <;> try contradiction
  split at ok <;> try contradiction
  rename_i ready
  cases ok
  have snap := h.2 _ current
  refine ⟨b, current, ?_, ?_, ?_, snap.1, rfl, ?_, ?_, rfl⟩ <;> simp_all

theorem no_mid_batch {c : Config} {s : State} {b : Batch} (h : s.current = some b) (op : Command) :
    step c s (.control op) = (s, .denied) := by simp [step, h]

/-- A new publication requires a clear even after a preceding batch consumed one. -/
theorem publication_clear {c : Config} {s : State} {op : Command}
    (changed : (step c s (.control op)).1.core.sequence ≠ s.core.sequence) :
    (step c s (.control op)).1.needsClear = true := by
  simp only [step] at changed ⊢
  split <;> simp_all

theorem emergency_clear (c : Config) (s : State) (o : Outcome) :
    (step c s (.emergency o)).1.needsClear = true := rfl

theorem recovery_clear {c : Config} {s : State} {idle restored : Bool}
    (ok : (step c s (.recover idle restored)).2 = .recovered) :
    idle = true ∧ restored = true ∧ (step c s (.recover idle restored)).1.needsClear = true := by
  simp only [step] at ok ⊢
  split <;> simp_all

/-- Only a packet carrying the obligation can discharge a pending clear. -/
theorem clear_persists (c : Config) (s : State) (e : Event) (pending : s.needsClear = true) :
    let result := step c s e
    result.1.needsClear = true ∨ ∃ r, result.2 = .packet r true := by
  cases e <;> simp only [step] <;> repeat' split
  all_goals simp [pending]

theorem rebind_blocks {c : Config} {s : State} {op : Command}
    (failed : (step c s (.control op)).2 = .control .rebind) :
    (step c s (.control op)).1.recovering = true := by
  simp only [step] at failed ⊢
  split <;> simp_all

theorem recovery_blocks (c : Config) (s : State) (owner : Nat) (e : Event) (h : s.recovering = true) :
    step c s (.beginBatch owner) = (s, .denied) ∧
    ((step c s e).1.recovering = true ∨ (step c s e).2 = .recovered) := by
  refine ⟨by simp [step, h], ?_⟩
  cases e <;> simp [step, h] <;> repeat' split
  all_goals simp [h]

theorem packet_source {c : Config} {s : State} {k : Token} {i n lds : Nat}
    {room flush : Bool} {r : Record} (h : Valid c s)
    (ok : (step c s (.enqueue k i n lds room)).2 = .packet r flush) :
    r = c.golden i ∨ ∃ x p, s.core.active i = some x ∧ r = x.record ∧
      Pinned s.core x ∧ admitImage c r p = true := by
  obtain ⟨_, _, _, _, _, snap, image, _⟩ := one_snapshot h ok
  rw [snap] at image
  cases installed : s.core.active i with
  | none => exact Or.inl (by simpa [read, installed] using image)
  | some x =>
    obtain ⟨cell, slot⟩ := h.1.2 i x installed
    obtain ⟨_, _, _, p, receipt⟩ := h.1.1 _ _ cell
    have eq : r = x.record := by simpa [read, installed] using image
    refine Or.inr ⟨x, p, rfl, eq, ⟨cell, Or.inl ?_⟩, eq.symm ▸ receipt⟩
    simp [selected, slot, installed]

theorem completed {c : Config} {s : State} {k : Token} {drained : Bool}
    (ok : (step c s (.finish k drained)).2 = .success k) :
    drained = true ∧ ∃ b, s.current = some b ∧ b.token = k ∧ b.closed = true ∧
      b.submitted = true ∧ b.lost = false := by
  simp only [step] at ok
  repeat first | contradiction | split at ok
  all_goals simp_all

private theorem command_sequence (c : Config) (s : Registry) (op : Command) :
    s.sequence ≤ (command c s op).1.sequence := by
  have settled (o : Outcome) : (settle s o).sequence = s.sequence := by cases o <;> rfl
  cases op <;> simp only [command, stage, release, change]
  all_goals repeat' first | exact Nat.le_refl _ | exact Nat.le_succ _ | split
  all_goals simp [settled]

private theorem sequence_floor (c : Config) {floor : Nat} (bound : floor < 2^64)
    (s : State) (e : Event) (h : floor ≤ s.core.sequence) :
    floor ≤ (step c s e).1.core.sequence := by
  cases e with
  | control op =>
    simp only [step]
    split
    · exact h
    · exact Nat.le_trans h (command_sequence c s.core op)
  | emergency o =>
    have le : floor ≤ min (s.core.sequence + 1) (2^64 - 1) := by omega
    cases o <;> exact le
  | _ =>
    simp only [step]
    repeat' first | exact h | split

open Plasm.Factory in
private theorem published {c : Config} {s : State} {r : Resident} {a : Authority}
    {p : Permit} {o : Outcome}
    (ok : (step c s (.control (.promote r a p o))).2 = .control .ok) :
    check a (subject c s.core r) p = .allow ∧
    (step c s (.control (.promote r a p o))).1.core.sequence = s.core.sequence + 1 ∧
    s.core.sequence + 1 < 2^64 := by
  simp only [step] at *
  split at ok <;> try contradiction
  have approved := promotion (Result.control.inj ok)
  split <;> try contradiction
  exact ⟨approved.1, approved.2.2.2⟩

open Plasm.Factory in
/-- A successful promotion in the model prevents reuse of that permit in
    the session even after returning to the same winner or table epoch. -/
theorem one_use {c : Config} {s : State} {r : Resident} {a : Authority} {p : Permit} {o : Outcome}
    (ok : (step c s (.control (.promote r a p o))).2 = .control .ok)
    (es : List Event) (next : Resident) (a' : Authority) (o' : Outcome) :
    let after := (step c s (.control (.promote r a p o))).1
    let later := Plasm.run (step c) after es
    (step c later (.control (.promote next a' p o'))).2 ≠ .control .ok := by
  obtain ⟨approved, inc, bound⟩ := published ok
  intro after later again
  have le : s.core.sequence + 1 ≤ later.core.sequence :=
    Plasm.preserves (step := step c) (P := fun t => s.core.sequence + 1 ≤ t.core.sequence)
      (sequence_floor c bound) after (Nat.le_of_eq inc.symm) es
  have changed : (subject c later.core next).sequence ≠ (subject c s.core r).sequence := by
    simp only [subject]
    omega
  exact cannot_replay approved changed (published again).1

/-- A lost or revoked token cannot be used for a later successful finish. -/
def Failed (k : Token) (s : State) : Prop :=
  k.id ≤ s.issued ∧ ∀ b, s.current = some b → b.token = k → b.lost = true

theorem loss {c : Config} {s : State} {k : Token} {i n lds : Nat} {room : Bool}
    (h : Valid c s) (lost : (step c s (.enqueue k i n lds room)).2 = .lost) :
    Failed k (step c s (.enqueue k i n lds room)).1 ∧
    (step c s (.enqueue k i n lds room)).1.needsClear = s.needsClear := by
  generalize eq : step c s (.enqueue k i n lds room) = result at *
  simp only [step] at eq
  split at eq <;> try (subst result; contradiction)
  rename_i b current
  repeat' split at eq
  all_goals subst result; try contradiction
  have id := (h.2 _ current).2.2.1
  exact ⟨⟨by simp; grind, by simp⟩, rfl⟩

theorem revoke {c : Config} {s : State} {b : Batch} (h : Valid c s)
    (active : s.current = some b) (o : Outcome) :
    Failed b.token (step c s (.emergency o)).1 ∧ (step c s (.emergency o)).1.recovering = true :=
  ⟨⟨Nat.le_of_eq (h.2 _ active).2.2.1, by simp [step]⟩, rfl⟩

/-- Once issued, a token cannot be reassigned to a different batch. -/
private def Tracked (k : Token) (P : Batch → Prop) (s : State) : Prop :=
  k.id ≤ s.issued ∧ ∀ b, s.current = some b → b.token = k → P b

private theorem tracked_step (c : Config) (k : Token) (P : Batch → Prop)
    (keep : ∀ b, P b → P {b with submitted := true} ∧ P {b with lost := true} ∧ P {b with closed := true})
    (s : State) (e : Event) (h : Tracked k P s) : Tracked k P (step c s e).1 := by
  cases e with
  | beginBatch owner =>
    simp only [step]
    split <;> try exact h
    refine ⟨Nat.le.step h.1, ?_⟩
    have id := h.1
    simp
    grind
  | enqueue | close =>
    simp only [step]
    split <;> try exact h
    rename_i b current
    have prior := h.2 b current
    repeat' first | exact h | split
    all_goals
      refine ⟨h.1, ?_⟩
      simp only [Option.some.injEq, forall_eq']
      intro same
      have next := keep b (prior same)
      first | exact next.1 | exact next.2.1 | exact next.2.2
  | finish | emergency | recover | control =>
    simp only [step]
    repeat' first | exact h | split
    all_goals exact ⟨h.1, by simp⟩

/-- Every accepted launch with this token sees the record as it was at begin,
    even with arbitrary intervening control, cancellation and recovery attempts. -/
theorem batch_history {c : Config} {s : State} {owner : Nat} {k : Token}
    (h : Valid c s) (opened : (step c s (.beginBatch owner)).2 = .opened k) (es : List Event)
    {i n lds : Nat} {room flush : Bool} {r : Record}
    (ok : (step c (Plasm.run (step c) (step c s (.beginBatch owner)).1 es)
      (.enqueue k i n lds room)).2 = .packet r flush) :
    r = read c s.core.active i := by
  let P := fun b : Batch => b.snapshot = s.core.active
  have init : Tracked k P (step c s (.beginBatch owner)).1 := by
    simp only [step] at opened ⊢
    split at opened <;> try contradiction
    rename_i ready
    cases opened
    rw [ite_eq_right ready]
    simp [Tracked, P]
  have fixed := Plasm.preserves (tracked_step c k P (by simp [P])) _ init es
  have valid := Plasm.preserves (valid_step c) _ (valid_step c s (.beginBatch owner) h) es
  obtain ⟨b, current, same, _, _, _, image, _⟩ := one_snapshot valid ok
  have captured : b.snapshot = s.core.active := fixed.2 b current same
  rw [captured] at image
  exact image

theorem no_false_success (c : Config) {s : State} {k : Token} (h : Failed k s)
    (es : List Event) (drained : Bool) :
    (step c (Plasm.run (step c) s es) (.finish k drained)).2 ≠ .success k := by
  have bad := Plasm.preserves (tracked_step c k (fun b => b.lost = true) (by simp)) _ h es
  simp only [step]
  split <;> try simp
  rename_i b current
  have lost := bad.2 b current
  repeat' split
  all_goals simp_all

theorem no_packet_after_loss (c : Config) {s : State} {k : Token} (h : Failed k s)
    (es : List Event) (i n lds : Nat) (room flush : Bool) (r : Record) :
    (step c (Plasm.run (step c) s es) (.enqueue k i n lds room)).2 ≠ .packet r flush := by
  have bad := Plasm.preserves (tracked_step c k (fun b => b.lost = true) (by simp)) _ h es
  simp only [step]
  split <;> try simp
  rename_i b current
  have lost := bad.2 b current
  split <;> simp_all

/-- The two device images require a fixed number of submissions. Between
    open and close, project each in-token submission onto its operation,
    resource and backend checks. An excess or failed submission is sticky.
    This is the additional finish guard, after a successful drain. -/
def fixedBatch (required sent : Nat) : List Bool → Bool
  | [] => sent == required
  | ok :: tail => ok && decide (sent < required) && fixedBatch required (sent + 1) tail

theorem fixed_batch (required sent : Nat) (checks : List Bool) :
    fixedBatch required sent checks = true ↔
      sent + checks.length = required ∧ ∀ check ∈ checks, check = true := by
  induction checks generalizing sent with
  | nil => simp [fixedBatch]
  | cons ok tail ih =>
    simp only [fixedBatch, Bool.and_eq_true, decide_eq_true_eq, ih,
      List.length_cons, List.forall_mem_cons]
    constructor
    · rintro ⟨⟨accepted, _⟩, count, rest⟩
      exact ⟨by omega, accepted, rest⟩
    · rintro ⟨count, accepted, rest⟩
      exact ⟨⟨accepted, by omega⟩, by omega, rest⟩

private def Stopped (s : State) : Prop :=
  s.recovering = true ∧ s.current = none ∧ s.needsClear = true

private theorem stopped_denies (c : Config) (s : State) (e : Event) (h : Stopped s)
    (ordinary : ∀ o, e ≠ .emergency o) : withoutAuthority c s e = (s, .denied) := by
  cases e with
  | emergency o => exact False.elim (ordinary o rfl)
  | control op => cases op <;> simp [withoutAuthority, step, h.1]
  | _ => simp [withoutAuthority, step, h.1, h.2.1]

private theorem stays_stopped (c : Config) (s : State) (e : Event) (h : Stopped s) :
    Stopped (withoutAuthority c s e).1 := by
  by_cases emergency : ∃ o, e = .emergency o
  · obtain ⟨o, rfl⟩ := emergency
    exact ⟨rfl, rfl, rfl⟩
  · rw [stopped_denies c s e h (fun o eq => emergency ⟨o, eq⟩)]
    exact h

/-- Even a successful retry of the emergency drain cannot reopen admission. -/
theorem emergency_stop (c : Config) (s : State) (o : Outcome) (es : List Event)
    (e : Event) (ordinary : ∀ outcome, e ≠ .emergency outcome) :
    let stopped := (withoutAuthority c s (.emergency o)).1
    let later := Plasm.run (withoutAuthority c) stopped es
    later.recovering = true ∧ later.current = none ∧ later.needsClear = true ∧
      withoutAuthority c later e = (later, .denied) := by
  intro stopped later
  have h : Stopped later := Plasm.preserves (stays_stopped c) stopped ⟨rfl, rfl, rfl⟩ es
  exact ⟨h.1, h.2.1, h.2.2, stopped_denies c later e h ordinary⟩

private theorem remains_golden (c : Config) (s : State) (e : Event)
    (h : Valid c s ∧ ∀ i, s.core.active i = none) :
    Valid c (withoutAuthority c s e).1 ∧ ∀ i, (withoutAuthority c s e).1.core.active i = none := by
  have safe := valid_step c s e h.1
  cases e with
  | recover => exact h
  | control op =>
    cases op with
    | promote => exact h
    | stage | release | rollback =>
      refine ⟨safe, ?_⟩
      simp only [withoutAuthority, step, command, stage, release, change, h.2]
      repeat' first | exact h.2 | split
      all_goals simp [h.2] at *
  | emergency o =>
    refine ⟨safe, ?_⟩
    cases o <;> intro i <;> rfl
  | _ =>
    refine ⟨safe, ?_⟩
    simp only [withoutAuthority, step]
    repeat' first | exact h.2 | split

/-- From the initial state, the default managed model can emit only the
    golden record for the requested slot. This excludes raw registry calls. -/
theorem golden_packet (c : Config) (es : List Event) {k : Token} {i n lds : Nat}
    {room flush : Bool} {r : Record}
    (ok : (withoutAuthority c (Plasm.run (withoutAuthority c) {} es)
      (.enqueue k i n lds room)).2 = .packet r flush) :
    r = c.golden i := by
  have inv := Plasm.preserves (remains_golden c) {} ⟨⟨initial c, by simp⟩, by simp⟩ es
  obtain ⟨_, _, _, _, _, snap, record, _⟩ := one_snapshot inv.1 ok
  simpa [snap, read, inv.2] using record

/-- Operation, slot, argument address, count and requested LDS. The caller
    must supply the complete plan and pin the arguments through last use.
    Managed Qwen4 inference is deferred to a follow-up PR (D2). -/
abbrev Submission := Nat × Nat × Nat × Nat × Nat

/-- Project the current token's submissions onto their request fields and
    the result of the remaining admission and backend checks. A wrong or
    extra submission fails immediately. Closing early leaves a nonempty suffix. -/
def matchSubmissions : List Submission → List (Submission × Bool) → Bool
  | [], [] => true
  | row :: rest, (actual, ok) :: tail =>
      decide (row = actual) && ok && matchSubmissions rest tail
  | _, _ => false

def scheduledBatch (plan : List Submission) (attempts : List (Submission × Bool)) : Bool :=
  !plan.isEmpty && matchSubmissions plan attempts

theorem scheduled_batch (plan : List Submission) (attempts : List (Submission × Bool)) :
    scheduledBatch plan attempts = true ↔
      plan ≠ [] ∧ plan = attempts.map Prod.fst ∧ ∀ item ∈ attempts, item.2 = true := by
  have exactRows : matchSubmissions plan attempts = true ↔
      plan = attempts.map Prod.fst ∧ ∀ item ∈ attempts, item.2 = true := by
    induction plan generalizing attempts with
    | nil => cases attempts <;> simp [matchSubmissions]
    | cons row rest ih =>
      cases attempts with
      | nil => simp [matchSubmissions]
      | cons pair tail =>
        obtain ⟨actual, ok⟩ := pair
        simp [matchSubmissions, ih, and_assoc, and_left_comm, and_comm]
  simp only [scheduledBatch, Bool.and_eq_true, exactRows]
  cases plan <;> simp

end HotSwap.Managed
