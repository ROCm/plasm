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

/-- A private VRAM tree. Compare physical spans as well as permissions:
    two virtual leaves must not give distinct access rights to one code byte.
    This excludes system memory. Other apertures are outside the tree. -/
def compatible (x w : Mapping) : Bool :=
  decide (x.exec = false ∨ w.writable = false ∨ x.pa + x.size ≤ w.pa ∨ w.pa + w.size ≤ x.pa)

def installPrivate (cap : Nat) (s : State) (m : Mapping) : State × Bool :=
  if !m.system && compatible m m &&
      s.pages.all (fun p => compatible p m && compatible m p) then
    install cap s m
  else (s, false)

def Separated (s : State) : Prop :=
  ∀ x ∈ s.pages, ∀ w ∈ s.pages, compatible x w = true

theorem private_step (cap : Nat) (s : State) (m : Mapping) (h : Separated s) :
    Separated (installPrivate cap s m).1 := by
  simp only [installPrivate]
  split
  · rename_i good
    simp only [Bool.and_eq_true, List.all_eq_true] at good
    simp only [install]
    split
    · intro x hx w hw
      rcases List.mem_cons.mp hx with rfl | hx'
      · rcases List.mem_cons.mp hw with rfl | hw'
        · exact good.1.2
        · exact (good.2 w hw').2
      · rcases List.mem_cons.mp hw with rfl | hw'
        · exact (good.2 x hx').1
        · exact h x hx' w hw'
    · exact h
  · exact h

theorem origin {va : Nat} {t : Translation} {ms : List Mapping} (hit : walk va ms = some t) :
    ∃ m ∈ ms, t.exec = m.exec ∧ t.writable = m.writable ∧
      m.pa ≤ t.address ∧ t.address < m.pa + m.size := by
  induction ms with
  | nil => simp [walk] at hit
  | cons m ms ih =>
    simp only [walk] at hit
    split at hit
    · rename_i inside
      have eq := Option.some.inj hit
      subst t
      refine ⟨m, List.mem_cons_self, rfl, rfl, ?_⟩
      simp only [covers, decide_eq_true_eq] at inside
      dsimp
      omega
    · obtain ⟨p, hp, rest⟩ := ih hit
      exact ⟨p, List.mem_cons_of_mem _ hp, rest⟩

theorem no_writable_code_alias (cap : Nat) (ms : List Mapping) (a b : Nat) (x w : Translation)
    (fetch : walk a (run (installPrivate cap) {} ms).pages = some x)
    (store : walk b (run (installPrivate cap) {} ms).pages = some w)
    (exec : x.exec = true) (write : w.writable = true) : x.address ≠ w.address := by
  have sep : Separated (run (installPrivate cap) {} ms) :=
    preserves (private_step cap) _ (by simp [Separated]) ms
  obtain ⟨p, hp, px, _, lo, hi⟩ := origin fetch
  obtain ⟨q, hq, _, qw, low, high⟩ := origin store
  have disjoint := sep p hp q hq
  simp [compatible, ← px, ← qw, exec, write] at disjoint
  omega

end Plasm.GpuVm
