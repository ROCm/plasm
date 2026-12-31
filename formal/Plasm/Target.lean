-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import Plasm.Words

namespace Plasm

inductive Queue where
  | pm4
  | aql
  deriving DecidableEq, Repr

inductive Rsrc3 where
  | zero | prefetch | accum
  deriving DecidableEq, Repr

/-- The bundle row plus the engine descriptor limit for the same register file. -/
structure Target where
  name : String
  wave : Nat
  queues : List Queue
  vgprMax : Nat
  sgprMax : Nat
  vgprBlock : Nat
  sgprBlock : Nat
  rsrc3 : Rsrc3
  rsrc3Mask : Nat
  ldsUnit : Nat
  ldsMax : Nat
  wgMax : Nat
  engineVgprMax : Nat
  deriving Repr

/-- Bundle v1 cannot address the upper VGPR banks on gfx1250. Its native
    descriptors can encode 64 blocks of 16 without changing the bundle rule. -/
def Target.forEngine (t : Target) : Target := { t with vgprMax := t.engineVgprMax }

def targets : List Target := [
  ⟨"gfx1201", 32, [.pm4],       256, 106,  8, 0, .prefetch, 0xff0,  512,  65536, 1024,  256⟩,
  ⟨"gfx1250", 32, [.pm4, .aql], 256, 106, 16, 0, .prefetch, 0xff0, 2048, 327680, 1024, 1024⟩,
  ⟨"gfx1151", 32, [.pm4],       256, 106,  8, 0, .prefetch, 0x3f0,  512,  65536, 1024,  256⟩,
  ⟨"gfx1100", 32, [.pm4],       256, 106,  8, 0, .prefetch, 0x3f0,  512,  65536, 1024,  256⟩,
  ⟨"gfx1030", 32, [.pm4],       256, 106,  8, 0, .zero,         0,  512,  65536, 1024,  256⟩,
  ⟨"gfx950",  64, [.aql],       512, 102,  8, 8, .accum,     0x3f, 1280, 163840, 1024,  512⟩,
  ⟨"gfx942",  64, [.aql],       512, 102,  8, 8, .accum,     0x3f,  512,  65536, 1024,  512⟩,
  ⟨"gfx90a",  64, [.aql],       512, 102,  8, 8, .accum,     0x3f,  512,  65536, 1024,  512⟩,
  ⟨"gfx1103", 32, [.pm4],       256, 106,  8, 0, .prefetch, 0x3f0,  512,  65536, 1024,  256⟩
]

def Target.supports (t : Target) (q : Queue) (wg : Nat) : Bool :=
  decide (q ∈ t.queues ∧ 0 < t.wave ∧ 0 < wg ∧ wg ≤ t.wgMax ∧ wg % t.wave = 0)

/-- The concrete table has distinct rows and queue kinds, and the largest
    resource fields fit their encodings. Hardware agreement is separate. -/
theorem target_bounds :
    (targets.map Target.name).Nodup ∧ targets.length = 9 ∧
    (targets.flatMap Target.queues).length = 10 ∧
    ∀ t ∈ targets, t.queues ≠ [] ∧ t.queues.Nodup ∧
      (t.wave = 32 ∨ t.wave = 64) ∧ t.wgMax = 1024 ∧
      0 < t.ldsUnit ∧ t.ldsUnit % 256 = 0 ∧ t.ldsUnit / 256 < 256 ∧
      t.ldsMax % t.ldsUnit = 0 ∧ t.ldsMax / t.ldsUnit < 512 ∧
      0 < t.vgprBlock ∧ t.vgprMax ≤ t.engineVgprMax ∧
      t.engineVgprMax % t.vgprBlock = 0 ∧ t.engineVgprMax / t.vgprBlock ≤ 64 := by
  decide

end Plasm
