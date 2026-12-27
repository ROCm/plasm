-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import Plasm.Words

namespace Plasm.Layout

/-- Strided rows, including padding between rows but no required trailing padding. -/
structure Matrix where
  storage : Span
  rows : Nat
  stride : Nat
  bytes : Nat
  deriving Repr

def valid (m : Matrix) : Bool :=
  decide (0 < m.rows ∧ 0 < m.bytes ∧ m.bytes ≤ m.stride ∧ m.stride < 2^64 ∧
    m.storage.covers ((m.rows - 1) * m.stride + m.bytes))

theorem in_bounds {m : Matrix} (h : valid m = true) {i b : Nat}
    (row : i < m.rows) (col : b < m.bytes) :
    i * m.stride + b < m.storage.size ∧ m.storage.base + (i * m.stride + b) < 2^64 := by
  unfold valid at h
  obtain ⟨_, _, _, _, fits⟩ := of_decide_eq_true h
  have bound := Nat.mul_le_mul_right m.stride (show i ≤ m.rows - 1 by omega)
  have index : i * m.stride + b < (m.rows - 1) * m.stride + m.bytes := by omega
  exact ⟨Nat.lt_of_lt_of_le index fits.1, (Span.address fits index).2⟩

theorem separate {m : Matrix} (h : valid m = true) {i j b : Nat} (rows : i < j)
    (col : b < m.bytes) : i * m.stride + b < j * m.stride := by
  unfold valid at h
  obtain ⟨_, _, width, _⟩ := of_decide_eq_true h
  have next := Nat.mul_le_mul_right m.stride (show i + 1 ≤ j from rows)
  rw [Nat.succ_mul] at next
  omega

/-- A serialized producer owns one argument row per submitted operation.
    Its plan fixes the kernel, group count, block size and barrier at each
    index. The plan, layout and previous rows remain stable until drain. -/
def admit (m : Matrix) (sent allocated arg : Nat)
    (expected actual : Nat × Nat × Nat × Nat) : Bool :=
  valid m && decide (sent < m.rows ∧ allocated = sent + 1 ∧ actual = expected ∧
    arg = m.storage.base + sent * m.stride)

theorem admitted_slot {m : Matrix} {sent allocated arg : Nat}
    {expected actual : Nat × Nat × Nat × Nat}
    (ok : admit m sent allocated arg expected actual = true) :
    sent < m.rows ∧ allocated = sent + 1 ∧ actual = expected ∧
    arg = m.storage.base + sent * m.stride ∧
    (∀ b, b < m.bytes → arg + b < m.storage.base + m.storage.size ∧ arg + b < 2^64) ∧
    (∀ i b, i < sent → b < m.bytes → m.storage.base + i * m.stride + b < arg) := by
  simp only [admit, Bool.and_eq_true, decide_eq_true_eq] at ok
  obtain ⟨bounds, row, count, same, slot⟩ := ok
  refine ⟨row, count, same, slot, ?_, ?_⟩
  · intro b within
    have bound := in_bounds bounds row within
    omega
  · intro i b before within
    have disjoint := separate bounds before within
    omega

end Plasm.Layout
