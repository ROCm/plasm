-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import HotSwap.Proofs

namespace HotSwap.Managed

open Plasm.Factory

def subject (c : Config) (s : Registry) (r : Resident) : Subject :=
  let i := r.record.slot
  ⟨c.session, c.configuration, i, (c.golden i).contract, r.record.image, r.key.serial,
   (read c s.active i).image, s.sequence, c.policy⟩

/-- The model's step function blocks ordinary control while a batch is open
    or the session is stopped. The command function alone lacks this guard. -/
inductive Command where
  | stage (cell : Nat) (r : Record) (proof : Receipt)
  | release (r : Resident)
  | promote (r : Resident) (a : Authority) (p : Permit) (o : Outcome)
  | rollback (slot : Nat) (o : Outcome)

def command (c : Config) (s : Registry) : Command → Registry × HotSwap.Status
  | .stage cell r proof => stage c s cell r proof
  | .release r => release s r
  | .promote r a p o =>
    if check a (subject c s r) p = .allow ∧ s.active r.record.slot ≠ some r then
      change c s r.record.slot (some r) o
    else (s, .denied)
  | .rollback i o => change c s i none o

theorem promotion {c : Config} {s : Registry} {r : Resident} {a : Authority} {p : Permit} {o : Outcome}
    (ok : (command c s (.promote r a p o)).2 = .ok) :
    check a (subject c s r) p = .allow ∧ s.cells r.key.cell = some r ∧
    (command c s (.promote r a p o)).1.active r.record.slot = some r ∧
    (command c s (.promote r a p o)).1.sequence = s.sequence + 1 ∧ s.sequence + 1 < 2^64 := by
  generalize eq : command c s (.promote r a p o) = result at *
  simp only [command, change] at eq
  split at eq <;> try (subst result; contradiction)
  rename_i approved
  split at eq <;> try (subst result; contradiction)
  rename_i ready
  have stored := (of_decide_eq_true ready.2).1
  refine ⟨approved.1, stored, ?_⟩
  rw [ite_eq_right approved.2] at eq
  split at eq <;> try (subst result; contradiction)
  rename_i available
  split at eq
  · subst result
    simp [replace, Nat.lt_of_not_ge available]
  · subst result
    cases o <;> contradiction

structure Token where
  session : Nat
  owner : Nat
  id : Nat
  sequence : Nat
  deriving Repr, DecidableEq

structure Batch where
  token : Token
  snapshot : Table
  closed : Bool := false
  lost : Bool := false
  submitted : Bool := false

structure State where
  core : Registry := {}
  current : Option Batch := none
  issued : Nat := 0
  recovering : Bool := false
  needsClear : Bool := true

inductive Event where
  | control (op : Command)
  | beginBatch (owner : Nat)
  | enqueue (key : Token) (slot n lds : Nat) (room : Bool)
  | close (key : Token)
  | finish (key : Token) (drained : Bool)
  | emergency (o : Outcome)
  | recover (idleAndInvalidated restored : Bool)

inductive Result where
  | control (status : HotSwap.Status)
  | opened (key : Token)
  | packet (record : Record) (invalidateFirst : Bool)
  | success (key : Token)
  | denied | lost | closed | waiting | failed | recovered
  deriving DecidableEq, Repr

/-- Model one ordered queue and one admission lock. A packet with a pending
    clear requires invalidation before fetch. A refusal leaves the obligation.
    Promotion and recovery here take reports and restoration as inputs.
    The conformance build supplies synthetic records. Production promotion
    and checkpoint recovery are deferred to follow-up PRs (D1 and D4). -/
def step (c : Config) (s : State) : Event → State × Result
  | .control op =>
    if s.recovering || s.current.isSome then (s, .denied) else
      let (core, status) := command c s.core op
      ({s with core, recovering := status == .rebind,
               needsClear := s.needsClear || core.sequence != s.core.sequence}, .control status)
  | .beginBatch owner =>
    if s.recovering ∨ s.current.isSome ∨ s.issued + 1 ≥ 2^64 then (s, .denied) else
      let key := ⟨c.session, owner, s.issued + 1, s.core.sequence⟩
      let batch := {token := key, snapshot := s.core.active : Batch}
      ({s with current := some batch, issued := key.id}, .opened key)
  | .enqueue key i n lds room =>
    match s.current with
    | none => (s, .denied)
    | some b =>
      if b.token ≠ key ∨ b.closed then (s, .denied)
      else
        let r := read c b.snapshot i
        if !b.lost && room && canLaunch c i r n lds then
          ({s with current := some {b with submitted := true}, needsClear := false}, .packet r s.needsClear)
        else ({s with current := some {b with lost := true}}, .lost)
  | .close key =>
    match s.current with
    | none => (s, .denied)
    | some b =>
      if b.token = key ∧ b.closed = false then ({s with current := some {b with closed := true}}, .closed)
      else (s, .denied)
  | .finish key drained =>
    match s.current with
    | none => (s, .denied)
    | some b =>
      if b.token ≠ key ∨ !b.closed then (s, .denied)
      else if !drained then (s, .waiting)
      else ({s with current := none}, if b.lost || !b.submitted then .failed else .success key)
  | .emergency o =>
    let (core, status) := HotSwap.step c s.core (.emergency o)
    ({s with core, current := none, recovering := true, needsClear := true}, .control status)
  | .recover idleAndInvalidated restored =>
    if s.recovering && idleAndInvalidated && restored then
      ({s with core := settle s.core .ready, recovering := false, needsClear := true}, .recovered)
    else (s, .denied)

/-- The default controller has neither a protected publisher nor a checkpoint
    service. Supplied reports and restoration flags cannot authorize either. -/
def withoutAuthority (c : Config) (s : State) : Event → State × Result
  | .control (.promote _ _ _ _) | .recover _ _ => (s, .denied)
  | e => step c s e

end HotSwap.Managed
