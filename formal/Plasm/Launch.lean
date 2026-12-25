-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import Plasm.Descriptor

namespace Plasm.Launch

structure Grid where
  threads : Nat
  groups : Nat
  deriving DecidableEq, Repr

/-- The caller supplies a dimension. The two ceilings are for active threads and
    whole workgroups, respectively. Firmware dispatch uses groups directly. -/
def shape (n mul shr wg : Nat) : Grid :=
  let active := ceilDiv (n * mul) (2^shr)
  ⟨active, ceilDiv active wg⟩

def check (t : Target) (q : Queue) (n mul shr wg : Nat) : Option Grid :=
  if t.supports q wg ∧ 0 < n ∧ n < 2^32 ∧ 0 < mul ∧ mul < 2^32 ∧ shr ≤ 31 ∧ wg < 2^32 then
    let g := shape n mul shr wg
    if g.groups * wg < 2^32 then some g else none
  else none

/-- Direct kfd_enqueue divides a thread count by the block size. Check the
    caller's units before that division discards a partial workgroup. -/
def directPm4 (t : Target) (threads wg : Nat) : Option Nat :=
  if t.supports .pm4 wg ∧ 0 < threads ∧ threads < 2^32 ∧ threads % wg = 0 then
    some (threads / wg)
  else none

/-- Direct Linux writer admission is stricter than offline descriptor
    arithmetic. No nonzero gfx1250 PM4 allocation is device-qualified. -/
def directLds (t : Target) (word fixed requested : Nat) : Option Nat :=
  if t.name = "gfx1250" ∧ max fixed requested ≠ 0 then none
  else Descriptor.launchWord t .pm4 word (max fixed requested)

theorem direct_lds {t : Target} {word fixed requested out : Nat} :
    directLds t word fixed requested = some out ↔
    (t.name = "gfx1250" → fixed = 0 ∧ requested = 0) ∧
    Descriptor.launchWord t .pm4 word (max fixed requested) = some out := by
  by_cases h : t.name = "gfx1250"
  · by_cases zero : fixed = 0 ∧ requested = 0
    · simp [directLds, h, zero.1, zero.2]
    · have pos : max fixed requested ≠ 0 := by omega
      simp [directLds, h, pos, zero]
  · simp [directLds, h]

theorem direct_exact {t : Target} {threads wg groups : Nat}
    (ok : directPm4 t threads wg = some groups) :
    .pm4 ∈ t.queues ∧ 0 < wg ∧ wg ≤ t.wgMax ∧ wg % t.wave = 0 ∧
    0 < groups ∧ groups * wg = threads ∧ threads < 2^32 := by
  simp only [directPm4] at ok
  split at ok <;> try contradiction
  rename_i inputs
  cases ok
  obtain ⟨supported, pos, bound, whole⟩ := inputs
  unfold Target.supports at supported
  obtain ⟨mem, _, hw, limit, wave⟩ := of_decide_eq_true supported
  have exactSize := Nat.div_add_mod threads wg
  rw [whole, Nat.add_zero, Nat.mul_comm] at exactSize
  refine ⟨mem, hw, limit, wave, ?_, exactSize, bound⟩
  apply Nat.pos_of_ne_zero
  intro zero
  rw [zero, Nat.zero_mul] at exactSize
  omega

theorem rounded {n mul shr wg : Nat} (hn : 0 < n) (hm : 0 < mul) (hw : 0 < wg) :
    let g := shape n mul shr wg
    0 < g.threads ∧ n * mul ≤ g.threads * 2^shr ∧ g.threads * 2^shr < n * mul + 2^shr ∧
    g.threads ≤ g.groups * wg ∧ g.groups * wg < g.threads + wg := by
  have power : 0 < 2^shr := Nat.pow_pos (by decide)
  have h := ceilDiv_bounds (n * mul) power
  exact ⟨ceilDiv_pos (Nat.mul_pos hn hm) power, h.1, h.2, ceilDiv_bounds _ hw⟩

/-- Both additions preceding division in hs_enqueue fit a 64-bit register. -/
theorem checked {t : Target} {q : Queue} {n mul shr wg : Nat} {g : Grid}
    (h : check t q n mul shr wg = some g) :
    q ∈ t.queues ∧ 0 < wg ∧ wg ≤ t.wgMax ∧ wg % t.wave = 0 ∧
    n * mul + 2^shr - 1 < 2^64 ∧ g.threads + wg - 1 < 2^64 ∧
    0 < g.threads ∧ g.threads ≤ g.groups * wg ∧ g.groups * wg < 2^32 ∧
    g.groups * wg < g.threads + wg := by
  simp only [check] at h
  split at h <;> try contradiction
  rename_i inputs
  split at h <;> try contradiction
  rename_i result
  cases h
  obtain ⟨supported, hn, n32, hm, m32, shift, w32⟩ := inputs
  unfold Target.supports at supported
  obtain ⟨mem, _, hw, limit, wave⟩ := of_decide_eq_true supported
  obtain ⟨hp, _, _, lo, hi⟩ := rounded (shr := shr) hn hm hw
  have prod := Nat.mul_le_mul (show n ≤ 4294967295 by omega) (show mul ≤ 4294967295 by omega)
  have pow := Nat.pow_le_pow_right (by decide : 0 < 2) shift
  exact ⟨mem, hw, limit, wave, by omega, by omega, hp, lo, result, hi⟩

/-- A linear lane in a rounded dispatch either owns one active index or is masked. -/
theorem unique_lane {wg i : Nat} (hw : 0 < wg) (g : Grid)
    (cover : g.threads ≤ g.groups * wg) (hi : i < g.threads) :
    i / wg < g.groups ∧ i % wg < wg ∧ i / wg * wg + i % wg = i ∧
    ∀ group lane, lane < wg → group * wg + lane = i → group = i / wg ∧ lane = i % wg := by
  refine ⟨(Nat.div_lt_iff_lt_mul hw).mpr (Nat.lt_of_lt_of_le hi cover), Nat.mod_lt i hw, ?_, ?_⟩
  · rw [Nat.mul_comm, Nat.div_add_mod]
  · intro group lane hl eq
    subst i
    rw [Nat.add_comm, Nat.add_mul_div_right _ _ hw, Nat.div_eq_of_lt hl,
      Nat.zero_add, Nat.add_mul_mod_self_right, Nat.mod_eq_of_lt hl]
    exact ⟨rfl, rfl⟩

/-- The plain 1-D AQL packet carries the rounded grid and a byte count. A caller
    that supplies total LDS directly must include the descriptor's fixed size. -/
structure AqlPacket where
  blockX : Nat
  gridX : Nat
  groupBytes : Nat
  deriving DecidableEq, Repr

def aqlPacket (t : Target) (r2 n mul shr wg fixed requested : Nat) : Option AqlPacket :=
  let bytes := max fixed requested
  match check t .aql n mul shr wg, Descriptor.launchWord t .aql r2 bytes with
  | some g, some _ =>
    if wg < 2^16 then some ⟨wg, g.groups * wg, bytes⟩ else none
  | _, _ => none

theorem aql_fields {t : Target} {r2 n mul shr wg fixed requested : Nat} {p : AqlPacket}
    (ok : aqlPacket t r2 n mul shr wg fixed requested = some p) :
    .aql ∈ t.queues ∧ Descriptor.ldsField r2 = 0 ∧
    p.blockX = wg ∧ 0 < p.blockX ∧ p.blockX < 2^16 ∧
    p.groupBytes = max fixed requested ∧ p.groupBytes ≤ t.ldsMax ∧ p.groupBytes < 2^32 ∧
    ∃ g, check t .aql n mul shr wg = some g ∧ p.gridX = g.groups * wg ∧
      g.threads ≤ p.gridX ∧ p.gridX < g.threads + wg ∧ p.gridX < 2^32 := by
  simp only [aqlPacket] at ok
  split at ok <;> try contradiction
  rename_i g out grid desc
  split at ok <;> try contradiction
  rename_i fits
  cases ok
  obtain ⟨q, block, _, _, _, _, _, lo, limit, hi⟩ := checked grid
  obtain ⟨rfl, clear, within, narrow⟩ := Descriptor.aql_unchanged desc
  exact ⟨q, clear, rfl, block, fits, rfl, within, narrow, g, grid, rfl, lo, hi, limit⟩

end Plasm.Launch
