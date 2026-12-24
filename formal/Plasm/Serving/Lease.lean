-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import Plasm.Serving.Offload
import Plasm.Serving.Pages

namespace Plasm.Lease

/-- Project a restore onto any one of its pages. An accepted start takes over
    one existing reference. Other clients may operate on the remaining references. -/
structure State where
  pool : Pages.Pool
  slot : Offload.State := {}

inductive Event where
  | client (e : Pages.Event)
  | restore (e : Offload.Event)

inductive Result where
  | client (r : Pages.Result)
  | restore (r : Offload.Result)
  deriving DecidableEq

def step (cap id : Nat) (s : State) : Event → State × Result
  | .client e =>
    let (p, r) := Pages.step cap s.pool e
    if s.slot.busy ∧ p.refs id = 0 then (s, .client .refused)
    else ({s with pool := p}, .client r)
  | .restore e =>
    if id < cap ∧ 0 < s.pool.refs id then
      let (t, r) := Offload.step s.slot e
      let p := if s.slot.busy ∧ t.busy = false then (Pages.step cap s.pool (.release id)).1 else s.pool
      (⟨p, t⟩, .restore r)
    else (s, .restore .denied)

def Valid (cap id : Nat) (s : State) : Prop :=
  Pages.Valid cap s.pool ∧ Offload.Valid s.slot ∧
  (s.slot.busy = true → id < cap ∧ 0 < s.pool.refs id)

theorem valid_step (cap id : Nat) (s : State) (e : Event) (h : Valid cap id s) :
    Valid cap id (step cap id s e).1 := by
  cases e with
  | client op =>
    simp only [step]
    split <;> try exact h
    rename_i allowed
    refine ⟨Pages.valid_step cap _ op h.1, h.2.1, fun busy => ⟨(h.2.2 busy).1, ?_⟩⟩
    exact Nat.pos_of_ne_zero fun zero => allowed ⟨busy, zero⟩
  | restore op =>
    simp only [step]
    split <;> try exact h
    rename_i live
    split
    · rename_i ended
      exact ⟨Pages.valid_step cap _ (.release id) h.1, Offload.valid_step _ op h.2.1,
        by simp [ended.2]⟩
    · exact ⟨h.1, Offload.valid_step _ op h.2.1, fun _ => live⟩

theorem valid_history (cap id : Nat) (es : List Event) :
    Valid cap id (run (step cap id) {pool := Pages.init cap} es) :=
  preserves (valid_step cap id) _ ⟨Pages.initial cap, by simp [Offload.Valid]⟩ es

theorem pressure {cap id : Nat} {s : State} (h : Valid cap id s)
    (copies : 0 < s.slot.pending) :
    id ∉ s.pool.free ∧ (step cap id s (.client .alloc)).2 ≠ .client (.got id) := by
  have live := (h.2.2 (h.2.1.2.2.1 copies)).2
  have absent : id ∉ s.pool.free := fun mem => Nat.ne_of_gt live ((h.1.2 id).1.mp mem).2
  refine ⟨absent, ?_⟩
  cases free : s.pool.free with
  | nil => simp [step, Pages.step, free]; split <;> simp
  | cons x xs =>
    have ne : x ≠ id := by intro eq; simp [free, eq] at absent
    simp [step, Pages.step, free]
    split <;> simp [ne]

theorem release_once {cap id : Nat} {s : State} {e : Offload.Event} (h : Valid cap id s)
    (busy : s.slot.busy = true) (ended : (Offload.step s.slot e).1.busy = false) :
    let p := (step cap id s (.restore e)).1.pool
    p.refs id + 1 = s.pool.refs id ∧ ∀ i, i ≠ id → p.refs i = s.pool.refs i := by
  simp only [step, h.2.2 busy, busy, ended, and_self, ↓reduceIte]
  exact Pages.release_one (h.2.2 busy)

example :
    let f := step 1 0
    let s := run f {pool := Pages.init 1}
      [.client .alloc, .restore (.start 1 false), .restore (.cancel 1)]
    (f s (.client (.release 0))).2 = .client .refused ∧
    (f s (.client .alloc)).2 = .client .empty ∧
    (f (f s (.restore (.complete 1))).1 (.client .alloc)).2 = .client (.got 0) := by decide

theorem publish_keeps_reference {cap id : Nat} {s : State} (h : Valid cap id s)
    (ready : (Offload.step s.slot (.finish s.slot.generation)).2 = .publish)
    (acquired : (step cap id s (.client (.retain id))).2 = .client .retained) :
    let pinned := (step cap id s (.client (.retain id))).1
    let done := step cap id pinned (.restore (.finish s.slot.generation))
    done.2 = .restore .publish ∧ done.1.pool.refs id = s.pool.refs id ∧
    id ∉ done.1.pool.free := by
  have busy := (Offload.only_ready _ _ ready).2.1
  have live := h.2.2 busy
  have ends := (Offload.only_ready _ _ ready).2.2.2.2
  have within : s.pool.refs id < 65535 := by
    by_cases full : s.pool.refs id < 65535
    · exact full
    simp [step, Pages.step, full] at acquired
  have valid := valid_step cap id _ (.client (.retain id)) h
  have after := valid_step cap id _ (.restore (.finish s.slot.generation)) valid
  have state : (step cap id s (.client (.retain id))).1.slot = s.slot := by
    simp [step, Pages.step, live, within, Pages.put]
  have before : (step cap id s (.client (.retain id))).1.pool.refs id = s.pool.refs id + 1 := by
    simp [step, Pages.step, live, within, Pages.put]
  have released := release_once (e := .finish s.slot.generation) valid (by rw [state, busy])
    (by rw [state, ends]; rfl)
  have eq := released.1
  rw [before] at eq
  have count := Nat.succ.inj eq
  refine ⟨?_, count, ?_⟩
  · have deliver (t : State) (ht : Valid cap id t) (same : t.slot = s.slot) :
        (step cap id t (.restore (.finish s.slot.generation))).2 = .restore .publish := by
      simp [step, ht.2.2 (by rw [same, busy]), same, ready]
    exact deliver _ valid state
  · intro mem
    exact Nat.ne_of_gt live.2 (count.symm.trans ((after.1.2 id).1.mp mem).2)

end Plasm.Lease
