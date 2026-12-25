-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import Plasm.Words
import Plasm.History

namespace Plasm.GpuVm

structure Mapping where
  va : Nat
  pa : Nat
  size : Nat
  system : Bool
  exec : Bool
  writable : Bool
  deriving DecidableEq, Repr

def Mapping.valid (m : Mapping) : Bool :=
  decide ((m.size = 4096 ∨ m.size = 2097152) ∧ m.va % m.size = 0 ∧ m.pa % m.size = 0 ∧
    m.va + m.size ≤ 2^48 ∧ m.pa + m.size ≤ 2^48)

def covers (m : Mapping) (va : Nat) : Bool := decide (m.va ≤ va ∧ va < m.va + m.size)

def apart (a b : Mapping) : Bool := decide (a.va + a.size ≤ b.va ∨ b.va + b.size ≤ a.va)

structure Translation where
  address : Nat
  size : Nat
  system : Bool
  exec : Bool
  writable : Bool
  deriving DecidableEq, Repr

def walk (va : Nat) : List Mapping → Option Translation
  | [] => none
  | m :: ms =>
    if covers m va then some ⟨m.pa + (va - m.va), m.size, m.system, m.exec, m.writable⟩
    else walk va ms

/-- In an append-only tree the shared high bits identify an existing child table.
    PDB2 is the root. A 2 MiB leaf needs no PTB. -/
def charge (ms : List Mapping) (m : Mapping) : Nat :=
  let missing := fun bits => if ms.any (fun x => x.va / 2^bits == m.va / 2^bits) then 0 else 1
  missing 39 + missing 30 + (if m.size = 4096 then missing 21 else 0)

structure State where
  pages : List Mapping := []
  used : Nat := 1
  deriving DecidableEq, Repr

def install (cap : Nat) (s : State) (m : Mapping) : State × Bool :=
  let total := s.used + charge s.pages m
  if m.valid && s.pages.all (apart m) && decide (total ≤ cap) then
    (⟨m :: s.pages, total⟩, true)
  else (s, false)

def Valid (cap : Nat) (s : State) : Prop :=
  s.used ≤ cap ∧ (∀ p ∈ s.pages, p.valid = true) ∧ s.pages.Pairwise (fun a b => apart a b = true)

theorem valid_step (cap : Nat) (s : State) (m : Mapping) (h : Valid cap s) :
    Valid cap (install cap s m).1 := by
  simp only [install]
  split
  · rename_i ok
    simp only [Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true] at ok
    exact ⟨ok.2, List.forall_mem_cons.mpr ⟨ok.1.1, h.2.1⟩,
      List.pairwise_cons.mpr ⟨ok.1.2, h.2.2⟩⟩
  · exact h

theorem valid_history {cap : Nat} (hc : 0 < cap) (ms : List Mapping) :
    Valid cap (run (install cap) {} ms) :=
  preserves (valid_step cap) _ (by simp [Valid]; omega) ms

theorem refuse_atomic (cap : Nat) (s : State) (m : Mapping)
    (refused : (install cap s m).2 = false) : (install cap s m).1 = s := by
  simp only [install] at *
  split <;> simp_all

theorem capacity (cap : Nat) (s : State) (m : Mapping) (full : cap < s.used + charge s.pages m) :
    install cap s m = (s, false) := by
  simp [install, Nat.not_le_of_lt full]

theorem translate {cap : Nat} {s : State} {m : Mapping} (ok : (install cap s m).2 = true)
    {i : Nat} (hi : i < m.size) :
    walk (m.va + i) (install cap s m).1.pages =
      some ⟨m.pa + i, m.size, m.system, m.exec, m.writable⟩ ∧ m.pa + i < 2^48 := by
  simp only [install] at *
  split
  · rename_i good
    simp only [Bool.and_eq_true, Mapping.valid, decide_eq_true_eq] at good
    have hit : covers m (m.va + i) = true := by simp [covers, hi]
    simp only [walk, hit, ↓reduceIte, Nat.add_sub_cancel_left, true_and]
    omega
  · simp_all

theorem preserve_other {cap : Nat} {s : State} {m : Mapping} {va : Nat} (outside : covers m va = false) :
    walk va (install cap s m).1.pages = walk va s.pages := by
  simp only [install]
  split <;> simp [walk, outside]

end Plasm.GpuVm
