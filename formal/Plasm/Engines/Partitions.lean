-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import Plasm.Words

namespace Plasm.Partitions

/-- Divide a grid among ranks in contiguous chunks. An idle rank owns an empty interval. -/
def owns (n ranks rank i : Nat) : Prop :=
  rank < ranks ∧ rank * ceilDiv n ranks ≤ i ∧ i < min n ((rank + 1) * ceilDiv n ranks)

theorem partition {n ranks i : Nat} (hr : 0 < ranks) (hi : i < n) :
    owns n ranks (i / ceilDiv n ranks) i ∧
    ∀ rank, owns n ranks rank i → rank = i / ceilDiv n ranks := by
  have chunk := ceilDiv_pos (Nat.zero_lt_of_lt hi) hr
  have cover := (ceilDiv_bounds n hr).1
  rw [Nat.mul_comm] at cover
  have idx := (Nat.div_lt_iff_lt_mul chunk).mpr (Nat.lt_of_lt_of_le hi cover)
  constructor
  · have upper := (Nat.div_lt_iff_lt_mul chunk).mp (Nat.lt_succ_self (i / ceilDiv n ranks))
    have h : i < (i / ceilDiv n ranks + 1) * ceilDiv n ranks := upper
    exact ⟨idx, Nat.div_mul_le_self _ _, by omega⟩
  · rintro rank ⟨_, lo, upper⟩
    have left := (Nat.le_div_iff_mul_le chunk).mpr lo
    have right := (Nat.div_lt_iff_lt_mul chunk).mpr (show i < (rank + 1) * ceilDiv n ranks by omega)
    omega

end Plasm.Partitions
