-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import HotSwap.BatchProofs
import Plasm.Engines.Copy

namespace HotSwap.Managed

open Plasm

/-- The managed copy fixture checks the selected record under the admission
    lock. Failure of a current, open token's copy check loses the batch.
    This event models admission only. It does not execute the kernel. -/
def copyEvent (c : Config) (s : State) (key : Token) (slot contract : Nat)
    (req : Copy.Request) (room : Bool) : Event :=
  let r := read c s.core.active slot
  let ready := room && Copy.accepts req &&
    decide (r.contract = contract ∧ r.wg = 256 ∧ r.mul = 1 ∧ r.shr = 2)
  .enqueue key slot req.words 0 ready

theorem copy_packet {c : Config} {s : State} {key : Token} {slot contract : Nat}
    {req : Copy.Request} {room flush : Bool} {r : Record} (h : Valid c s)
    (ok : (step c s (copyEvent c s key slot contract req room)).2 = .packet r flush) :
    r = read c s.core.active slot ∧ r.contract = contract ∧ room = true ∧
    Copy.accepts req = true ∧ r.wg = 256 ∧
    Launch.check c.target c.queue req.words r.mul r.shr r.wg = some (Copy.grid req.words) := by
  unfold copyEvent at ok
  obtain ⟨_, _, _, _, _, snap, image, compatible, ready, _⟩ := one_snapshot h ok
  rw [snap] at image
  simp only [← image, Bool.and_eq_true, decide_eq_true_eq] at ready
  obtain ⟨⟨space, good⟩, abi, wd, mul, shr⟩ := ready
  obtain ⟨_, _, _, _, _, _, _, _, g, grid⟩ := launch_bounds compatible
  refine ⟨image, abi, space, good, wd, ?_⟩
  rw [grid]
  simp only [Launch.check, mul, shr, wd] at grid
  split at grid <;> try contradiction
  split at grid <;> try contradiction
  exact grid.symm

end HotSwap.Managed
