-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import Plasm.Launch

namespace Plasm.Copy

/-- A 24-byte k_copy_f32 argument block and trusted allocation metadata.
    The launch dimension is in words. Both spans start at the supplied pointers. -/
structure Request where
  dst : Span
  src : Span
  readable : Bool
  writable : Bool
  ordered : Bool
  argWords : Nat
  words : Nat
  deriving Repr

def accepts (r : Request) : Bool :=
  decide (r.argWords = r.words ∧ 0 < r.words ∧ r.words % 4 = 0 ∧ 4 * r.words ≤ 2^32 ∧
    r.dst.base % 16 = 0 ∧ r.src.base % 16 = 0 ∧
    r.dst.covers (4 * r.words) ∧ r.src.covers (4 * r.words) ∧ r.dst.apart r.src ∧
    r.readable ∧ r.writable ∧ r.ordered)

/-- Little-endian integer for the 24-byte argument block, with zeroed tail padding. -/
def arguments (r : Request) : Nat := r.dst.base + 2^64 * (r.src.base + 2^64 * r.argWords)

theorem argument_layout {r : Request} (h : accepts r = true) :
    arguments r % 2^64 = r.dst.base ∧ arguments r / 2^64 % 2^64 = r.src.base ∧
    arguments r / 2^128 % 2^32 = r.words ∧ arguments r < 2^160 := by
  unfold accepts at h
  obtain ⟨eq, pos, _, limit, _, _, dst, src, _⟩ := of_decide_eq_true h
  unfold Span.covers at dst src
  have hd : r.dst.base < 2^64 := by omega
  have hs : r.src.base < 2^64 := by omega
  have hn : r.words < 2^32 := by omega
  have word : 0 < (2 : Nat)^64 := by decide
  rw [show (2 : Nat)^128 = 2^64 * 2^64 by decide, ← Nat.div_div_eq_div_mul]
  simp only [arguments, eq, Nat.add_mul_mod_self_left, Nat.add_mul_div_left _ _ word,
    Nat.mod_eq_of_lt hd, Nat.mod_eq_of_lt hs, Nat.mod_eq_of_lt hn,
    Nat.div_eq_of_lt hd, Nat.div_eq_of_lt hs, Nat.zero_add, true_and]
  omega

def grid (n : Nat) : Launch.Grid := Launch.shape n 1 2 256

theorem aligned {r : Request} (ok : accepts r = true) :
    r.dst.base % 16 = 0 ∧ r.src.base % 16 = 0 := by
  unfold accepts at ok
  obtain ⟨_, _, _, _, dst, src, _⟩ := of_decide_eq_true ok
  exact ⟨dst, src⟩

/-- Direct Qwen4 paths use N / 4 threads on Linux and N >> 10 groups in
    firmware. The hot-swap adapter instead uses the rounded grid. -/
def direct (t : Target) (r : Request) : Option Nat :=
  if accepts r then Launch.directPm4 t (r.words / 4) 256 else none

theorem direct_coverage {t : Target} {r : Request} {groups : Nat}
    (ok : direct t r = some groups) :
    accepts r = true ∧ r.words % 1024 = 0 ∧ groups = r.words / 1024 ∧
    groups = (grid r.words).groups ∧ groups * 1024 = r.argWords := by
  simp only [direct] at ok
  split at ok <;> try contradiction
  rename_i valid
  refine ⟨valid, ?_⟩
  obtain ⟨_, _, _, _, _, full, _⟩ := Launch.direct_exact ok
  unfold accepts at valid
  obtain ⟨eq, _, divisible, _⟩ := of_decide_eq_true valid
  simp only [grid, Launch.shape, ceilDiv, Nat.mul_one]
  omega

/-- One SIMT thread issues a 16-byte load and four dword stores, masked by idx < N/4. -/
def writes (n i byte : Nat) : Prop :=
  i < n / 4 ∧ 16 * i ≤ byte ∧ byte < 16 * i + 16

theorem geometry {r : Request} (h : accepts r = true) :
    let g := grid r.words
    g.threads = r.argWords / 4 ∧ g.threads ≤ g.groups * 256 ∧
    g.groups * 256 < g.threads + 256 ∧ g.groups * 256 < 2^32 := by
  unfold accepts at h
  obtain ⟨eq, _, divisible, limit, _⟩ := of_decide_eq_true h
  simp only [grid, Launch.shape, ceilDiv, Nat.mul_one]
  omega

theorem exact_cover {r : Request} (h : accepts r = true) (byte : Nat) (hb : byte < 4 * r.words) :
    byte / 16 < (grid r.words).groups * 256 ∧ writes r.words (byte / 16) byte ∧
    ∀ i, writes r.words i byte → i = byte / 16 := by
  obtain ⟨active, lo, _⟩ := geometry h
  unfold accepts at h
  obtain ⟨eq, _, divisible, _⟩ := of_decide_eq_true h
  unfold writes
  constructor
  · omega
  constructor
  · exact ⟨by omega, by omega, by omega⟩
  · intro i hi
    omega

theorem access_safe {r : Request} (h : accepts r = true) {i byte : Nat}
    (hi : writes r.words i byte) :
    byte < 4 * r.words ∧ byte < 2^32 ∧
    r.src.base + byte < 2^64 ∧ r.dst.base + byte < 2^64 ∧
    ∀ j, j < 4 * r.words → r.src.base + byte ≠ r.dst.base + j := by
  unfold accepts at h
  obtain ⟨_, _, _, limit, _, _, dst, src, apart, _⟩ := of_decide_eq_true h
  unfold writes at hi
  have hb : byte < 4 * r.words := by omega
  refine ⟨hb, by omega, (Span.address src hb).2, (Span.address dst hb).2, ?_⟩
  intro j hj
  exact Ne.symm (Span.no_alias apart (Nat.lt_of_lt_of_le hj dst.1) (Nat.lt_of_lt_of_le hb src.1))

/-- The firmware shift is only valid for this checkpoint (or other whole groups). -/
theorem checkpoint :
    (grid (9 * 8192)).threads = 18432 ∧ (grid (9 * 8192)).groups = (9 * 8192) / 1024 ∧
    (grid (9 * 8192)).groups = 72 ∧ 16 * (grid (9 * 8192)).threads = 294912 := by decide

example : (grid 1028).threads = 257 ∧ (grid 1028).groups = 2 ∧ 1028 / 1024 = 1 := by decide

end Plasm.Copy
