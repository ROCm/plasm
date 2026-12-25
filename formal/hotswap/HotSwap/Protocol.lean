-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import HotSwap.Contract
import Plasm.History

namespace HotSwap

/-- A GPU address alone does not distinguish two installations in the same cell. -/
structure Handle where
  session : Nat
  cell : Nat
  serial : Nat
  deriving DecidableEq, Repr

structure Resident where
  key : Handle
  record : Record
  deriving DecidableEq, Repr

abbrev Table := Nat → Option Resident

def replace {α : Type} (f : Nat → α) (i : Nat) (x : α) (j : Nat) : α :=
  if j = i then x else f j

/-- No override means the immutable golden record for that slot. -/
def read (c : Config) (t : Table) (i : Nat) : Record :=
  match t i with
  | none => c.golden i
  | some r => r.record

structure Registry where
  active : Table := fun _ => none
  cells : Nat → Option Resident := fun _ => none
  pending : Nat → Bool := fun _ => false
  everActive : Nat → Bool := fun _ => false
  serial : Nat := 0
  sequence : Nat := 1
  epoch : Nat := 1

inductive Status where
  | ok | denied | busy | pending | drain | icache | rebind
  deriving DecidableEq, Repr

/-- Ordered backend outcomes. A stream rebuild failure follows a successful
    drain and invalidation on the ordinary path. -/
inductive Outcome where
  | ready | timeout | cacheError | streamError
  deriving DecidableEq, Repr

def Outcome.status : Outcome → Status
  | .ready => .ok
  | .timeout => .drain
  | .cacheError => .icache
  | .streamError => .rebind

def selected (s : Registry) (r : Resident) : Bool :=
  decide (s.active r.record.slot = some r)

def stage (c : Config) (s : Registry) (cell : Nat) (r : Record) (proof : Receipt) :
    Registry × Status :=
  if cell < c.capacity ∧ s.cells cell = none ∧ s.serial + 1 < 2^64 ∧ admitImage c r proof then
    let fresh := ⟨⟨c.session, cell, s.serial + 1⟩, r⟩
    ({s with cells := replace s.cells cell (some fresh), serial := s.serial + 1,
             everActive := replace s.everActive cell false}, .ok)
  else (s, .denied)

def release (s : Registry) (r : Resident) : Registry × Status :=
  if s.cells r.key.cell ≠ some r then (s, .denied)
  else if selected s r then (s, .busy)
  else if s.pending r.key.cell then (s, .pending)
  else ({s with cells := replace s.cells r.key.cell none}, .ok)

/-- A failed rebuild can still discharge a previous rollback's retirement debt. -/
def settle (s : Registry) (outcome : Outcome) : Registry :=
  match outcome with
  | .ready | .streamError => {s with pending := fun _ => false}
  | _ => s

def prepared (s : Registry) (slot : Nat) : Option Resident → Bool
  | none => true
  | some r => decide (s.cells r.key.cell = some r ∧ r.record.slot = slot)

/-- The normalized ordinary publication path, including single-slot rollback. -/
def change (c : Config) (s : Registry) (slot : Nat) (next : Option Resident) (outcome : Outcome) :
    Registry × Status :=
  if slot < c.slots ∧ prepared s slot next then
    if s.active slot = next then (s, .ok)
    else if s.sequence + 1 ≥ 2^64 then (s, .denied)
    else if outcome = .ready then
      let used := match next with
        | none => s.everActive
        | some r => replace s.everActive r.key.cell true
      ({settle s outcome with
          active := replace s.active slot next, everActive := used
          sequence := s.sequence + 1, epoch := s.sequence + 1}, .ok)
    else (settle s outcome, outcome.status)
  else (s, .denied)

/-- The golden table is published before drain. Keep the union of displaced
    cells across repeated timeouts. Saturation ends ordinary publication. -/
def publishGolden (s : Registry) : Registry :=
  let pending := fun cell => s.pending cell ||
    match s.cells cell with
    | none => false
    | some r => selected s r
  {s with active := fun _ => none, epoch := 0, sequence := min (s.sequence + 1) (2^64 - 1),
          pending := pending}

/-- Epoch zero names the immutable table itself. Re-publishing it skips
    the stream callback, even if a rebuild fault was scheduled. -/
def emergencyStatus (s : Registry) (o : Outcome) : Status :=
  if s.epoch = 0 ∧ o = .streamError then .ok else o.status

inductive Event where
  | stage (cell : Nat) (r : Record) (proof : Receipt)
  | release (r : Resident)
  | change (slot : Nat) (next : Option Resident) (outcome : Outcome)
  | emergency (outcome : Outcome)
  | quiesce (outcome : Outcome)

def step (c : Config) (s : Registry) : Event → Registry × Status
  | .stage cell r proof => stage c s cell r proof
  | .release r => release s r
  | .change i next o => change c s i next o
  | .emergency o => (settle (publishGolden s) o, emergencyStatus s o)
  | .quiesce o => (settle s o, o.status)

end HotSwap
