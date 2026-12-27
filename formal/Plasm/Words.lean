-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import Std

namespace Plasm

def ceilDiv (n d : Nat) : Nat := (n + d - 1) / d

theorem ceilDiv_bounds (n : Nat) {d : Nat} (hd : 0 < d) :
    n ≤ ceilDiv n d * d ∧ ceilDiv n d * d < n + d := by
  unfold ceilDiv
  have h := Nat.div_mul_le_self (n + d - 1) d
  have r := Nat.mod_lt (n + d - 1) hd
  have e := Nat.div_add_mod (n + d - 1) d
  rw [Nat.mul_comm d] at e
  omega

theorem ceilDiv_pos {n d : Nat} (hn : 0 < n) (hd : 0 < d) : 0 < ceilDiv n d := by
  have h := (ceilDiv_bounds n hd).1
  cases Nat.eq_zero_or_pos (ceilDiv n d) with
  | inl hz => rw [hz, Nat.zero_mul] at h; omega
  | inr hp => exact hp

/-- A byte span uses an exclusive end, which itself need not fit in the address word. -/
structure Span where
  base : Nat
  size : Nat
  deriving DecidableEq, Repr

def Span.covers (s : Span) (n : Nat) : Prop :=
  n ≤ s.size ∧ s.base + s.size ≤ 2^64

def Span.apart (a b : Span) : Prop :=
  a.base + a.size ≤ b.base ∨ b.base + b.size ≤ a.base

instance (s : Span) (n : Nat) : Decidable (s.covers n) := by unfold Span.covers; infer_instance
instance (a b : Span) : Decidable (a.apart b) := by unfold Span.apart; infer_instance

theorem Span.address {s : Span} {n i : Nat} (h : s.covers n) (hi : i < n) :
    s.base + i < s.base + s.size ∧ s.base + i < 2^64 := by
  unfold covers at h
  omega

theorem Span.no_alias {a b : Span} {i j : Nat} (h : a.apart b) (hi : i < a.size)
    (hj : j < b.size) : a.base + i ≠ b.base + j := by
  unfold apart at h
  omega

end Plasm
