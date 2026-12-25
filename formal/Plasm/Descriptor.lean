-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import Plasm.Target

namespace Plasm.Descriptor

/-- RSRC1.VGPRS and RSRC1.SGPRS hold counts of blocks minus one. -/
def setCounts (word v s : Nat) : Nat := word / 1024 * 1024 + s * 64 + v

theorem counts_roundtrip {w v s : Nat} (hw : w < 2^32) (hv : v < 64) (hs : s < 16) :
    setCounts w v s % 64 = v ∧ setCounts w v s / 64 % 16 = s ∧
    setCounts w v s / 1024 = w / 1024 ∧ setCounts w v s < 2^32 := by
  unfold setCounts
  omega

def blockField (count block : Nat) : Nat := ceilDiv count block - 1

theorem allocation_rounds_up {count block : Nat} (hc : 0 < count) (hb : 0 < block) :
    count ≤ (blockField count block + 1) * block ∧
    (blockField count block + 1) * block < count + block := by
  unfold blockField
  rw [Nat.sub_add_cancel (ceilDiv_pos hc hb)]
  exact ceilDiv_bounds count hb

/-- RSRC2.LDS_SIZE occupies bits [23:15]. -/
def setLds (word units : Nat) : Nat :=
  word / 16777216 * 16777216 + units * 32768 + word % 32768

def ldsField (word : Nat) : Nat := word / 32768 % 512

theorem lds_roundtrip {w u : Nat} (hw : w < 2^32) (hu : u < 512) :
    ldsField (setLds w u) = u ∧ setLds w u % 32768 = w % 32768 ∧
    setLds w u / 16777216 = w / 16777216 ∧ setLds w u < 2^32 := by
  unfold ldsField setLds
  omega

/-- RSRC2 as consumed by a queue. AQL carries LDS bytes in its dispatch packet. -/
def launchWord (t : Target) (q : Queue) (word bytes : Nat) : Option Nat :=
  if q ∈ t.queues ∧ word < 2^32 ∧ bytes ≤ t.ldsMax ∧ bytes < 2^32 then
    match q with
    | .aql => if ldsField word = 0 then some word else none
    | .pm4 =>
      let u := ceilDiv bytes t.ldsUnit
      if 0 < t.ldsUnit ∧ u < 512 then some (setLds word u) else none
  else none

theorem pm4_covers {t : Target} {w bytes out : Nat} (h : launchWord t .pm4 w bytes = some out) :
    bytes ≤ ldsField out * t.ldsUnit ∧ ldsField out * t.ldsUnit < bytes + t.ldsUnit ∧
    out % 32768 = w % 32768 ∧ out / 16777216 = w / 16777216 ∧ out < 2^32 := by
  simp only [launchWord] at h
  split at h <;> try contradiction
  rename_i fits
  split at h <;> try contradiction
  rename_i units
  cases h
  obtain ⟨field, rest⟩ := lds_roundtrip fits.2.1 units.2
  rw [field]
  exact ⟨(ceilDiv_bounds bytes units.1).1, (ceilDiv_bounds bytes units.1).2, rest⟩

theorem aql_unchanged {t : Target} {w bytes out : Nat} (h : launchWord t .aql w bytes = some out) :
    out = w ∧ ldsField out = 0 ∧ bytes ≤ t.ldsMax ∧ bytes < 2^32 := by
  simp only [launchWord] at h
  split at h <;> try contradiction
  rename_i fits
  split at h <;> try contradiction
  cases h
  exact ⟨rfl, by assumption, fits.2.2⟩

structure Registers where
  v : Nat
  s : Nat
  a : Nat
  deriving Repr

def Registers.within (used declared : Registers) : Prop :=
  used.v ≤ declared.v ∧ used.s ≤ declared.s ∧ used.a ≤ declared.a

instance (u d : Registers) : Decidable (u.within d) := by unfold Registers.within; infer_instance

def vectors (t : Target) (r1 : Nat) : Nat := (r1 % 64 + 1) * t.vgprBlock

def scalars (t : Target) (r1 : Nat) : Nat :=
  if t.sgprBlock = 0 then t.sgprMax else (r1 / 64 % 16 + 1) * t.sgprBlock

def accumOffset (r3 : Nat) : Nat := (r3 % 64 + 1) * 4

def reserve (t : Target) : Nat := if t.sgprBlock = 0 then 0 else 6

def scalarField (t : Target) (s : Nat) : Nat :=
  if t.sgprBlock = 0 then 0 else blockField (s + reserve t) t.sgprBlock

/-- Encode effective vector use, including any accumulator partition and padding.
    Targets with a fixed SGPR file leave its count field zero. -/
def encodeCounts (t : Target) (w v s : Nat) : Option Nat :=
  let vf := blockField v t.vgprBlock
  let sf := scalarField t s
  if w < 2^32 ∧ 0 < v ∧ 0 < t.vgprBlock ∧ s ≤ t.sgprMax ∧
      vf < 64 ∧ sf < 16 ∧ (vf + 1) * t.vgprBlock ≤ t.vgprMax then
    some (setCounts w vf sf)
  else none

theorem encoded_allocation {t : Target} {w v s out : Nat} (ok : encodeCounts t w v s = some out) :
    out < 2^32 ∧ out / 1024 = w / 1024 ∧
    v ≤ vectors t out ∧ vectors t out < v + t.vgprBlock ∧ vectors t out ≤ t.vgprMax ∧
    s ≤ t.sgprMax ∧ s + reserve t ≤ scalars t out ∧
    (if t.sgprBlock = 0 then out / 64 % 16 = 0 else scalars t out < s + reserve t + t.sgprBlock) := by
  simp only [encodeCounts] at ok
  split at ok <;> try contradiction
  rename_i fits
  cases ok
  obtain ⟨word, used, width, limit, vf, sf, fitsV⟩ := fits
  obtain ⟨vfield, sfield, high, bound⟩ := counts_roundtrip word vf sf
  obtain ⟨lo, hi⟩ := allocation_rounds_up used width
  simp only [vectors, scalars, vfield, sfield]
  refine ⟨bound, high, lo, hi, fitsV, limit, ?_⟩
  by_cases fixed : t.sgprBlock = 0
  · simp [scalarField, fixed, reserve, limit]
  · simp only [scalarField, fixed, ↓reduceIte]
    exact allocation_rounds_up (by simp [reserve, fixed]) (Nat.pos_of_ne_zero fixed)

/-- Inputs include high-water marks from an independent instruction listing.
    CDNA allocates the scalar reserve inside the rounded block count. -/
def registersFit (t : Target) (r1 r2 r3 : Nat) (used declared : Registers) : Bool :=
  decide (used.within declared ∧
    0 < declared.v ∧ declared.v + declared.a ≤ vectors t r1 ∧ vectors t r1 ≤ t.vgprMax ∧
    declared.s ≤ t.sgprMax ∧ declared.s + reserve t ≤ scalars t r1 ∧
    (if t.sgprBlock = 0 then r1 / 64 % 16 = 0
     else scalars t r1 - t.sgprBlock < t.sgprMax + reserve t) ∧
    (if t.rsrc3 = .accum then declared.v ≤ accumOffset r3 ∧ accumOffset r3 + declared.a ≤ vectors t r1
     else declared.a = 0) ∧
    r1 < 2^32 ∧ r2 < 2^32 ∧ r3 < 2^32 ∧ (r3 &&& t.rsrc3Mask) = r3 ∧
    r2 / 2 % 32 = 2 ∧ 2 ≤ declared.s)

theorem register_bounds {t : Target} {r1 r2 r3 : Nat} {u d : Registers}
    (h : registersFit t r1 r2 r3 u d = true) :
    u.within d ∧ u.v + u.a ≤ vectors t r1 ∧ vectors t r1 ≤ t.vgprMax ∧
    u.s ≤ t.sgprMax ∧ u.s + reserve t ≤ scalars t r1 ∧ 2 ≤ d.s ∧ r2 / 2 % 32 = 2 := by
  unfold registersFit at h
  obtain ⟨bounds, _, v, vm, sm, s, _, _, _, _, _, _, user, declared⟩ := of_decide_eq_true h
  exact ⟨bounds, Nat.le_trans (Nat.add_le_add bounds.1 bounds.2.2) v, vm,
    Nat.le_trans bounds.2.1 sm, Nat.le_trans (Nat.add_le_add_right bounds.2.1 _) s, declared, user⟩

theorem accumulators_disjoint {t : Target} {r1 r2 r3 : Nat} {u d : Registers}
    (h : registersFit t r1 r2 r3 u d = true) (kind : t.rsrc3 = .accum) :
    u.v ≤ accumOffset r3 ∧ accumOffset r3 + u.a ≤ vectors t r1 := by
  unfold registersFit at h
  obtain ⟨bounds, _, _, _, _, _, _, splitFile, _⟩ := of_decide_eq_true h
  rw [ite_eq_left kind] at splitFile
  exact ⟨Nat.le_trans bounds.1 splitFile.1,
    Nat.le_trans (Nat.add_le_add_left bounds.2.2 _) splitFile.2⟩

theorem no_accumulators {t : Target} {r1 r2 r3 : Nat} {u d : Registers}
    (h : registersFit t r1 r2 r3 u d = true) (kind : t.rsrc3 ≠ .accum) :
    d.a = 0 ∧ u.a = 0 := by
  unfold registersFit at h
  obtain ⟨bounds, _, _, _, _, _, _, splitFile, _⟩ := of_decide_eq_true h
  rw [ite_eq_right kind] at splitFile
  exact ⟨splitFile, Nat.eq_zero_of_le_zero (Nat.le_trans bounds.2.2 (Nat.le_of_eq splitFile))⟩

end Plasm.Descriptor
