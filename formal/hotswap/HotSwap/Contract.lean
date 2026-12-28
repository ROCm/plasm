-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import Plasm.Launch
import Plasm.Factory.Decision

namespace HotSwap

open Plasm

/-- The v1 descriptor, header and code occupy [0,64), [64,256) and [256,total).
    The guard is mapped in the cell after the sealed bytes. -/
def layout (actual total entry code guard cell flags generation : Nat) : Bool :=
  decide (actual = total ∧ total < 2^32 ∧ entry = 256 ∧ 0 < code ∧ code % 4 = 0 ∧
    entry + code = total ∧ 4096 ≤ guard ∧ guard < 2^32 ∧ guard % 4096 = 0 ∧
    ceilDiv total 4096 * 4096 + guard ≤ cell ∧ cell % 4096 = 0 ∧ cell ≤ 2^64 ∧ generation < 2^64 ∧
    ((generation = 0 ∧ (flags = 1 ∨ flags = 9)) ∨ (0 < generation ∧ flags = 2)))

theorem layout_bounds {actual total entry code guard cell flags generation : Nat}
    (ok : layout actual total entry code guard cell flags generation = true) :
    entry = 256 ∧ entry < actual ∧ entry + code = actual ∧ actual + guard ≤ cell ∧
    4096 ≤ guard ∧ guard % 4096 = 0 ∧ ceilDiv actual 4096 * 4096 + guard ≤ cell ∧
    actual < 2^32 ∧ code < 2^32 ∧ code % 4 = 0 ∧ cell % 4096 = 0 ∧
    (generation ≠ 0 → flags = 2) := by
  unfold layout at ok
  have := of_decide_eq_true ok
  rw [this.1]
  have cover := ceilDiv_bounds total (by decide : 0 < 4096)
  omega

/-- 'image' identifies the immutable sealed bytes, including every launch field.
    'minimum' comes from the reviewed resource contract for those bytes. -/
structure Record where
  image : Nat
  generation : Nat
  slot : Nat
  contract : Nat
  target : String
  queue : Queue
  wg : Nat
  mul : Nat
  shr : Nat
  lds : Nat
  dynamic : Nat
  minimum : Nat
  deriving DecidableEq, Repr

structure Config where
  session : Nat
  configuration : Nat
  policy : Nat
  rules : Nat
  target : Target
  queue : Queue
  slots : Nat
  capacity : Nat
  golden : Nat → Record
  catalog : Nat → Nat → Option Record

structure Receipt where
  image : Nat
  installed : Nat
  rules : Nat
  authenticated : Bool
  readOnly : Bool
  flushed : Bool
  deriving DecidableEq, Repr

def compatible (c : Config) (i : Nat) (r : Record) : Bool :=
  decide (i < c.slots ∧ r.slot = i ∧ r.contract = (c.golden i).contract ∧
    r.target = c.target.name ∧ r.queue = c.queue ∧ c.target.supports c.queue r.wg ∧
    0 < r.mul ∧ r.mul < 2^32 ∧ r.shr ≤ 31 ∧ (r.dynamic = 0 ∨ r.lds ≤ r.dynamic) ∧
    max r.lds r.dynamic ≤ c.target.ldsMax ∧ r.minimum ≤ max r.lds r.dynamic ∧
    (c.target.name = "gfx1250" → c.queue = .pm4 → r.lds = 0 ∧ r.dynamic = 0) ∧
    c.catalog i r.image = some r)

def admitImage (c : Config) (r : Record) (receipt : Receipt) : Bool :=
  decide (compatible c r.slot r ∧ 0 < r.generation ∧ r.generation < 2^64 ∧
    receipt.authenticated ∧ receipt.flushed ∧ receipt.readOnly ∧
    receipt.image = r.image ∧ receipt.installed = r.image ∧
    receipt.rules = c.rules ∧ c.rules ≠ 0)

theorem exact_install {c : Config} {r : Record} {proof : Receipt}
    (ok : admitImage c r proof = true) :
    compatible c r.slot r ∧ proof.image = r.image ∧ proof.installed = r.image ∧
    proof.authenticated ∧ proof.readOnly ∧ proof.flushed ∧ proof.rules = c.rules ∧ c.rules ≠ 0 := by
  unfold admitImage at ok
  obtain ⟨fit, _, _, auth, flush, ro, image, installed, rules⟩ := of_decide_eq_true ok
  exact ⟨fit, image, installed, auth, ro, flush, rules⟩

def ldsBytes (r : Record) (requested : Nat) : Nat :=
  if requested = 0 then r.lds else requested

/-- The installed launch record supplies the static and dynamic bounds to hs_enqueue.
    Only managed admission checks the operation's reviewed minimum. -/
def rawLaunch (c : Config) (i : Nat) (r : Record) (n requested : Nat) : Option Launch.Grid :=
  let size := ldsBytes r requested
  if i < c.slots ∧ r.lds ≤ size ∧ size ≤ max r.lds r.dynamic then
    Launch.check c.target c.queue n r.mul r.shr r.wg
  else none

theorem raw_bounds {c : Config} {i n req : Nat} {r : Record} {g : Launch.Grid}
    (ok : rawLaunch c i r n req = some g) :
    i < c.slots ∧ r.lds ≤ ldsBytes r req ∧ ldsBytes r req ≤ max r.lds r.dynamic ∧
    Launch.check c.target c.queue n r.mul r.shr r.wg = some g := by
  simp only [rawLaunch] at ok
  split at ok <;> grind

theorem pm4_zero_lds {c : Config} {i n req : Nat} {r : Record} {g : Launch.Grid}
    (arch : c.target.name = "gfx1250") (queue : c.queue = .pm4)
    (fit : compatible c i r = true) (launch : rawLaunch c i r n req = some g) :
    r.lds = 0 ∧ r.dynamic = 0 ∧ req = 0 ∧ ldsBytes r req = 0 := by
  unfold compatible at fit
  obtain ⟨_, _, _, _, _, _, _, _, _, _, _, _, bound, _⟩ := of_decide_eq_true fit
  obtain ⟨fixed, dynamic⟩ := bound arch queue
  obtain ⟨_, _, upper, _⟩ := raw_bounds launch
  rw [fixed, dynamic, Nat.max_self] at upper
  have zero := Nat.eq_zero_of_le_zero upper
  refine ⟨fixed, dynamic, ?_, zero⟩
  by_cases h : req = 0
  · exact h
  · rw [ldsBytes, ite_eq_right h] at zero
    exact zero

def canLaunch (c : Config) (i : Nat) (r : Record) (n requested : Nat) : Bool :=
  compatible c i r && decide (r.minimum ≤ ldsBytes r requested) && (rawLaunch c i r n requested).isSome

theorem launch_bounds {c : Config} {i n req : Nat} {r : Record} (ok : canLaunch c i r n req = true) :
    i < c.slots ∧ r.slot = i ∧ r.contract = (c.golden i).contract ∧
    r.target = c.target.name ∧ r.queue = c.queue ∧ c.catalog i r.image = some r ∧ r.minimum ≤ ldsBytes r req ∧
    ldsBytes r req ≤ c.target.ldsMax ∧
    ∃ g, Launch.check c.target c.queue n r.mul r.shr r.wg = some g := by
  simp only [canLaunch, Bool.and_eq_true, compatible, decide_eq_true_eq, Option.isSome_iff_exists] at ok
  obtain ⟨⟨⟨slot, bound, abi, arch, queue, _, _, _, _, _, limit, _, _, reviewed⟩, lo⟩, g, raw⟩ := ok
  obtain ⟨_, _, hi, grid⟩ := raw_bounds raw
  exact ⟨slot, bound, abi, arch, queue, reviewed, lo, Nat.le_trans hi limit, g, grid⟩

end HotSwap
