-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import Plasm.History

namespace Plasm.Ring

structure Placement where
  start : Nat
  next : Nat
  deriving DecidableEq, Repr

def pad (cap w budget : Nat) : Nat :=
  if w % cap + budget ≤ cap then 0 else cap - w % cap

/-- Positions count words (PM4) or whole slots (AQL) monotonically. Charge the
    worst case including wrap, then advance by only the actual packet size. -/
def take (cap floor w size budget keep : Nat) : Option Placement :=
  let start := w + pad cap w budget
  if floor ≤ w ∧ 0 < size ∧ size ≤ budget ∧
      start + budget + keep < floor + cap ∧ start + budget + keep < 2^64 then
    some ⟨start, start + size⟩
  else none

theorem room {c f w n b k : Nat} {p : Placement} (h : take c f w n b k = some p) :
    f ≤ w ∧ w ≤ p.start ∧ 0 < n ∧ p.next = p.start + n ∧
    p.next + k < f + c ∧ p.next + k < 2^64 ∧ p.start % c + n ≤ c := by
  simp only [take] at h
  split at h <;> try contradiction
  rename_i fits
  cases h
  simp only
  have hc : 0 < c := by omega
  have hb : b < c := by omega
  refine ⟨fits.1, by omega, fits.2.1, True.intro, by omega, by omega, ?_⟩
  unfold pad
  split
  · rw [Nat.add_zero]
    omega
  · rw [← Nat.mod_add_mod, Nat.add_sub_of_le (Nat.le_of_lt (Nat.mod_lt _ hc)), Nat.mod_self]
    omega

/-- Even a padding word cannot alias an unread location from the previous lap. -/
theorem no_overwrite {c f w n b k : Nat} {p : Placement} (h : take c f w n b k = some p)
    {old new : Nat} (unread : f ≤ old ∧ old < w) (writing : w ≤ new ∧ new < p.next) :
    old % c ≠ new % c := by
  have space := room h
  intro same
  have left := Nat.mod_add_div old c
  have right := Nat.mod_add_div new c
  by_cases earlier : old / c < new / c
  · have lap := Nat.mul_le_mul_left c (show (old / c).succ ≤ new / c from earlier)
    rw [Nat.mul_succ] at lap
    omega
  · have reversed := Nat.mul_le_mul_left c (show new / c ≤ old / c by omega)
    omega

/-- Recorded AQL shape. Both arguments are 32-bit. The first is a dword
    count, the requested early prefix and both results count whole packets.
    The caller owns the memory. Each live packet still requires a reservation. -/
def aqlSplit (words head : Nat) : Option (Nat × Nat) :=
  if words < 2^32 ∧ head < 2^32 ∧ words % 16 = 0 then
    let prefixWords := min words (min head 4096 * 16)
    some (prefixWords / 16, (words - prefixWords) / 16)
  else none

theorem aql_split {words head first rest : Nat} :
    aqlSplit words head = some (first, rest) ↔
    words < 2^32 ∧ head < 2^32 ∧ first = min (min head 4096) (words / 16) ∧
    words = (first + rest) * 16 := by
  simp only [aqlSplit]
  split
  · simp only [Option.some.injEq, Prod.mk.injEq]
    omega
  · constructor
    · intro h
      contradiction
    · intro h
      omega

inductive Policy where
  | pm4 (chunk reserve : Nat) -- chunk = 0 charges the actual size
  | aql (headroom : Nat)
  deriving Repr

structure State where
  written : Nat := 0
  read : Nat := 0
  marker : Nat := 0
  completed : Nat := 0
  lost : Bool := false
  deriving DecidableEq, Repr

inductive Event where
  | dispatch (size : Nat)
  | consumed (pos : Nat)
  | fence (size : Nat)
  | arrived (pos : Nat)
  | finish
  deriving Repr

inductive Result where
  | ok | refused | waiting | failed | success
  deriving DecidableEq, Repr

def place (policy : Policy) (cap : Nat) (s : State) (n : Nat) (fence : Bool) : Option Placement :=
  match policy with
  | .pm4 chunk reserve =>
    take cap s.read s.written n (if chunk = 0 then n else chunk) (if fence then 0 else reserve)
  | .aql headroom =>
    -- The runtime checks headroom before writing the slot. 'take' charges it afterwards.
    if headroom = 0 then none else take cap s.read s.written n 1 (headroom - 1)

theorem aql_room {cap headroom : Nat} {s : State} (fence : Bool)
    (capacity : 0 < cap) (margin : 0 < headroom) (order : s.read ≤ s.written)
    (limit : s.written + headroom < 2^64) :
    place (.aql headroom) cap s 1 fence = some ⟨s.written, s.written + 1⟩ ↔
    s.written - s.read < cap - headroom := by
  have fits := Nat.mod_lt s.written capacity
  have single : pad cap s.written 1 = 0 := ite_eq_left fits
  simp [place, take, single, order, Nat.ne_of_gt margin]
  omega

/-- Recorded AQL replay under a single producer. An empty member makes
    no reservation. For a nonempty member, check the last slot against
    the read index available after any bounded wait. -/
def aqlGrant (cap margin written read words : Nat) : Bool :=
  decide (words = 0 ∨
    (0 < margin ∧ words < 2^32 ∧ words % 16 = 0 ∧ read ≤ written ∧
     written - read + words / 16 ≤ cap - margin ∧
     written + words / 16 - 1 + margin < 2^64))

theorem aql_grant {cap margin written read words head first rest : Nat}
    (shape : aqlSplit words head = some (first, rest))
    (grant : aqlGrant cap margin written read words = true)
    {i : Nat} (slot : i < first + rest) :
    first + rest ≤ cap - margin ∧ read ≤ written ∧ written + i + margin < 2^64 ∧
    place (.aql margin) cap { written := written + i, read := read } 1 false =
      some ⟨written + i, written + i + 1⟩ := by
  obtain ⟨_, _, _, size⟩ := aql_split.mp shape
  unfold aqlGrant at grant
  rcases of_decide_eq_true grant with empty | ⟨m, _, _, order, room, bound⟩
  · omega
  have limit : written + i + margin < 2^64 := by omega
  refine ⟨by omega, order, limit, ?_⟩
  apply (aql_room (s := {written := written + i, read := read}) false (by omega) m
    (by simp only; omega) limit).mpr
  simp only
  omega

/-- One producer per queue, after a grant on every queue. `done` is the progress
    of all producers in any interleaving. The next slot of an unfinished
    producer is free at the read index of its grant, so its reservation does
    not wait or publish another queue. -/
theorem aql_grants {n cap margin : Nat} {written read words done : Fin n → Nat}
    (grants : ∀ g, aqlGrant cap margin (written g) (read g) (words g) = true)
    {g : Fin n} (slot : done g < words g / 16) :
    place (.aql margin) cap { written := written g + done g, read := read g } 1 false =
      some ⟨written g + done g, written g + done g + 1⟩ := by
  have grant := grants g
  unfold aqlGrant at grant
  rcases of_decide_eq_true grant with empty | ⟨m, _, _, order, room, bound⟩
  · omega
  have limit : written g + done g + margin < 2^64 := by omega
  apply (aql_room (s := {written := written g + done g, read := read g}) false (by omega) m
    (by simp only; omega) limit).mpr
  simp only
  omega

theorem placed {policy : Policy} {cap n : Nat} {s : State} {fence : Bool} {p : Placement}
    (h : place policy cap s n fence = some p) :
    s.written < p.next ∧ p.next < s.read + cap ∧ p.next < 2^64 := by
  cases policy <;> simp only [place] at h
  · have bounds := room h
    omega
  · split at h <;> try contradiction
    have bounds := room h
    omega

/-- A single outstanding fence. Consumption alone never completes work.
    A lost dispatch can be reported and cleared only after a drain. -/
def step (policy : Policy) (cap : Nat) (s : State) : Event → State × Result
  | .dispatch n =>
    if s.lost then (s, .refused) else
    match place policy cap s n false with
    | none => ({s with lost := true}, .refused)
    | some p => ({s with written := p.next}, .ok)
  | .fence n =>
    if s.marker ≠ s.completed then (s, .waiting) else
    match place policy cap s n true with
    | none => (s, .refused)
    | some p => ({s with written := p.next, marker := p.next}, .ok)
  | .consumed pos =>
    if s.read ≤ pos ∧ pos ≤ s.written then ({s with read := pos}, .ok) else (s, .refused)
  | .arrived pos =>
    if pos = s.marker ∧ s.completed < pos then
      ({s with completed := pos, read := max s.read pos}, .ok)
    else (s, .refused)
  | .finish =>
    if s.completed ≠ s.written then (s, .waiting)
    else if s.lost then ({s with lost := false}, .failed) else (s, .success)

def Valid (cap : Nat) (s : State) : Prop :=
  s.completed ≤ s.read ∧ s.read ≤ s.written ∧ s.completed ≤ s.marker ∧
  s.marker ≤ s.written ∧ s.written < s.read + cap ∧ s.written < 2^64

theorem valid_step (policy : Policy) (cap : Nat) (s : State) (e : Event) (h : Valid cap s) :
    Valid cap (step policy cap s e).1 := by
  unfold Valid at *
  cases e <;> simp only [step] <;> split <;> try simp only
  all_goals try exact h
  all_goals try omega
  all_goals split <;> try simp only
  all_goals try exact h
  all_goals rename_i hp; have bounds := placed hp; omega

theorem valid_history (policy : Policy) {cap : Nat} (hc : 0 < cap) (es : List Event) :
    Valid cap (run (step policy cap) {} es) :=
  preserves (valid_step policy cap) _ (by simp [Valid, hc]) es

theorem one_fence (policy : Policy) (cap n : Nat) (s : State) (busy : s.marker ≠ s.completed) :
    step policy cap s (.fence n) = (s, .waiting) := by simp [step, busy]

/-- Either a fence was last, or the latest dispatch left the reserve intact.
    Consumer progress can only increase the available space. -/
private def Reserved (cap reserve : Nat) (s : State) : Prop :=
  s.written = s.marker ∨ s.written + reserve < s.read + cap

private theorem reserve_step (cap chunk reserve : Nat) (s : State) (e : Event) (h : Reserved cap reserve s) :
    Reserved cap reserve (step (.pm4 chunk reserve) cap s e).1 := by
  cases e <;> simp only [step]
  all_goals repeat' first | exact h | exact Or.inl rfl | split
  · rename_i placed
    have fits := room placed
    exact Or.inr fits.2.2.2.2.1
  all_goals simp only [Reserved] at *; omega

/-- A reclaiming fence fits even after refusal. Budget for the fence and
    worst-case wrap padding, and retire the counter before 64-bit exhaustion. -/
theorem fence_fits {cap chunk reserve n : Nat} (es : List Event)
    (space : reserve < cap) (size : 0 < n)
    (fits : n ≤ (if chunk = 0 then n else chunk))
    (wrap : 2 * (if chunk = 0 then n else chunk) ≤ reserve) :
    let s := run (step (.pm4 chunk reserve) cap) {} es
    s.marker = s.completed → s.written + reserve < 2^64 →
    (step (.pm4 chunk reserve) cap s (.fence n)).2 = .ok := by
  intro s done limit
  have valid : Valid cap s := valid_history _ (by omega) es
  have reserved : Reserved cap reserve s :=
    preserves (reserve_step cap chunk reserve) {} (Or.inl rfl) es
  unfold Valid at valid
  unfold Reserved at reserved
  let b := if chunk = 0 then n else chunk
  have padding : pad cap s.written b < b := by unfold pad; split <;> omega
  have ring : s.written + pad cap s.written b + b < s.read + cap := by omega
  have word : s.written + pad cap s.written b + b < 2^64 := by omega
  dsimp [b] at ring word
  simp [step, done, place, take, valid.2.1, size, fits, ring, word]

theorem fence_prefix {policy : Policy} {cap pos : Nat} {s : State}
    (ok : (step policy cap s (.arrived pos)).2 = .ok) :
    (step policy cap s (.arrived pos)).1.completed = s.marker ∧ pos = s.marker := by
  simp only [step] at *
  split <;> simp_all

theorem refusal_latched {policy : Policy} {cap n : Nat} {s : State}
    (lost : (step policy cap s (.dispatch n)).2 = .refused) :
    (step policy cap s (.dispatch n)).1 = {s with lost := true} := by
  simp only [step] at *
  split
  · rename_i h
    rw [← h]
  · split <;> simp_all

theorem loss_persists {policy : Policy} {cap : Nat} {s : State} (e : Event) (lost : s.lost = true) :
    let r := step policy cap s e
    r.2 ≠ .success ∧ (r.1.lost = true ∨ (r.2 = .failed ∧ s.completed = s.written)) := by
  cases e <;> simp [step, lost] <;> split <;> try simp_all
  all_goals split <;> simp_all

/-- The Linux writers charge wrap and a fixed budget before subtracting
    the last certified floor. Check the addition for carry first. -/
def pm4Start (cap floor w budget keep : Nat) : Option Nat :=
  let offset := w % cap
  let start := if offset ≤ cap - budget then w else w + (cap - offset)
  let charged := start + budget + keep
  if floor ≤ w ∧ charged < 2^64 ∧ charged - floor < cap then some start else none

theorem pm4_refines {cap floor w n budget keep : Nat} (size : 0 < n)
    (fits : n ≤ budget) (chunk : budget ≤ cap) :
    pm4Start cap floor w budget keep = (take cap floor w n budget keep).map Placement.start := by
  have same : w % cap ≤ cap - budget ↔ w % cap + budget ≤ cap := by omega
  simp only [pm4Start, take, pad, same]
  split <;> try simp only [Nat.add_zero]
  all_goals split <;> split <;> simp_all <;> omega

theorem cached_pm4_room {cap floor w n budget : Nat}
    (order : floor ≤ w) (size : 0 < n) (fits : n ≤ budget)
    (grant : w - floor + 2 * budget ≤ cap) (counter : w + 2 * budget ≤ 2^64) :
    take cap floor w n budget 0 =
      some ⟨w + pad cap w budget, w + pad cap w budget + n⟩ := by
  have padding : pad cap w budget < budget := by
    unfold pad
    split <;> omega
  simp only [take]
  split
  · rfl
  · omega

/-- Linux Wave64 slow path. Seconds and nanoseconds are unsigned views
    of the signed timespec fields. Count completed seconds with a borrow. -/
def waitOpen (first second : Bool) (s ns t nt : Nat) : Bool :=
  decide (first ∧ second ∧ s < 2^63 ∧ t < 2^63 ∧ ns < 1000000000 ∧ nt < 1000000000 ∧
    s ≤ t ∧ if nt < ns then s < t ∧ t - s - 1 < 15 else t - s < 15)

theorem wait_open_exact (first second : Bool) (s ns t nt : Nat) :
    waitOpen first second s ns t nt = true ↔
      first = true ∧ second = true ∧ s < 2^63 ∧ t < 2^63 ∧ ns < 1000000000 ∧ nt < 1000000000 ∧
      s * 1000000000 + ns ≤ t * 1000000000 + nt ∧
      t * 1000000000 + nt < s * 1000000000 + ns + 15000000000 := by
  by_cases f : first = true <;> by_cases b : second = true <;> simp [waitOpen, f, b]
  split <;> omega

/-- The multi-device paths use nonnegative signed nanoseconds.
    The unsigned comparison is on deadline minus current time minus one.
    With valid samples the subtraction wraps at most once. -/
def windowOpen (budget : Nat) (first second : Bool) (s ns t nt : Nat) : Bool :=
  let deadline := s * 1000000000 + ns + budget
  let now := t * 1000000000 + nt
  let remaining := if now < deadline then deadline - now - 1 else 2^64 + deadline - now - 1
  decide (first ∧ second ∧ ns < 1000000000 ∧ nt < 1000000000 ∧
    deadline < 2^63 ∧ now < 2^63 ∧ remaining < budget)

theorem window_open_exact (budget : Nat) (first second : Bool)
    (s ns t nt : Nat) :
    windowOpen budget first second s ns t nt = true ↔
      first = true ∧ second = true ∧ ns < 1000000000 ∧ nt < 1000000000 ∧
      s * 1000000000 + ns + budget < 2^63 ∧
      s * 1000000000 + ns ≤ t * 1000000000 + nt ∧
      t * 1000000000 + nt < s * 1000000000 + ns + budget := by
  by_cases f : first = true <;> by_cases b : second = true <;> simp [windowOpen, f, b]
  split <;> omega

/-- Project a serialized producer onto its mirror reads after printing any
    pending tokens. None means the engine stopped. At the final pause the
    producer drains once and must still observe progress. The result is
    the engine action (build 1, stop 2, abort 5) and number of pauses. -/
def mirrorWait (stepId : Nat) (drained : Bool) : Nat → List (Option Nat) → Nat × Nat
  | _, [] => (5, 0)
  | _, none :: _ => (2, 0)
  | budget, some acc :: rest =>
    if stepId ≤ (acc + 1) % 2^32 then (1, 0)
    else match budget with
    | 0 => (5, 0)
    | n + 1 =>
      if n = 0 ∧ drained = false then (5, 1)
      else
        let result := mirrorWait stepId drained n rest
        (result.1, result.2 + 1)

theorem mirror_progress (stepId : Nat) (drained : Bool) (budget : Nat) (reads : List (Option Nat)) :
    let result := mirrorWait stepId drained budget reads
    result.2 ≤ budget ∧ (result.1 = 1 →
      (0 < budget → result.2 = budget → drained = true) ∧
      ∃ acc, reads[result.2]? = some (some acc) ∧ stepId ≤ acc + 1) := by
  induction reads generalizing budget with
  | nil => simp [mirrorWait]
  | cons head rest ih =>
    cases head with
    | none => simp [mirrorWait]
    | some acc =>
      by_cases ok : stepId ≤ (acc + 1) % 2^32
      · have bound := Nat.mod_le (acc + 1) (2^32)
        cases budget <;> simp [mirrorWait, ok] <;> omega
      cases budget with
      | zero => simp [mirrorWait, ok]
      | succ n =>
        by_cases fail : n = 0 ∧ drained = false
        · simp [mirrorWait, ok, fail]
        have h := ih n
        simp only [mirrorWait, ok, fail, ite_false, Nat.add_le_add_iff_right]
        refine ⟨h.1, fun success => ?_⟩
        obtain ⟨last, acc', read, enough⟩ := h.2 success
        refine ⟨?_, acc', ?_, enough⟩
        · intro _ eq
          cases drained with
          | true => rfl
          | false =>
            simp only [and_true] at fail
            exact last (by omega) (by omega)
        · simpa using read

/-- Serialized PM4 producer after crediting any completed mark. When the
    engine packet does not fit, the producer issues a ten-word reclaim
    fence and waits for it before numbering the engine packet. A successful
    result gives the next write position and the engine fence number. -/
def engineFence (cap floor w size reserve seq : Nat) : Option (Nat × Nat) :=
  match take cap floor w size size reserve with
  | some p => if seq + 1 < 2^64 then some (p.next, seq + 1) else none
  | none => do
    let reclaim ← take cap floor w 10 10 0
    let p ← take cap reclaim.next reclaim.next size size reserve
    if seq + 2 < 2^64 then some (p.next, seq + 2) else none

theorem engine_fence_order (cap floor w size reserve seq : Nat) (result : Nat × Nat)
    (h : engineFence cap floor w size reserve seq = some result) :
    seq < result.2 ∧ result.2 < 2^64 ∧ result.1 + reserve < 2^64 ∧
    w + size ≤ result.1 ∧
    (take cap floor w size size reserve = none → seq + 1 < result.2) := by
  unfold engineFence at h
  split at h
  · rename_i p placed
    have bound := room placed
    split at h <;> try contradiction
    cases h
    simp only [placed, reduceCtorEq, false_implies, and_true]
    omega
  · cases first : take cap floor w 10 10 0 with
    | none => simp [first] at h
    | some reclaim =>
      cases second : take cap reclaim.next reclaim.next size size reserve with
      | none => simp [first, second] at h
      | some p =>
        have left := room first
        have right := room second
        simp [first, second] at h
        obtain ⟨fits, rfl⟩ := h
        simp only
        omega

/-- A plan gives the number of dispatches before each required drain.
    The observer reports that count and the acknowledged fence ID.
    Intervening ring reclamations can consume additional IDs. -/
def drains (previous : Nat) : List Nat → List (Nat × Nat) → Bool
  | [], [] => true
  | n :: ns, (count, serial) :: rest =>
    decide (0 < n ∧ count = n ∧ previous < serial ∧ serial < 2^64) && drains serial ns rest
  | _, _ => false

theorem drains_exact (previous : Nat) (plan : List Nat) (observed : List (Nat × Nat))
    (ok : drains previous plan observed = true) :
    observed.map Prod.fst = plan ∧
    (∀ e ∈ observed, 0 < e.1 ∧ previous < e.2 ∧ e.2 < 2^64) ∧
    observed.Pairwise (fun a b => a.2 < b.2) := by
  induction plan generalizing previous observed with
  | nil =>
    cases observed <;> simp_all [drains]
  | cons n ns ih =>
    cases observed with
    | nil => simp [drains] at ok
    | cons e rest =>
      obtain ⟨count, serial⟩ := e
      simp only [drains, Bool.and_eq_true, decide_eq_true_eq] at ok
      obtain ⟨⟨pos, rfl, fresh, bound⟩, next⟩ := ok
      obtain ⟨counts, bounds, order⟩ := ih serial rest next
      refine ⟨by simp [counts], ?_, List.pairwise_cons.mpr ⟨?_, order⟩⟩
      · intro row member
        rcases List.mem_cons.mp member with same | later
        · subst row
          exact ⟨pos, fresh, bound⟩
        · obtain ⟨a, b, c⟩ := bounds row later
          exact ⟨a, Nat.lt_trans fresh b, c⟩
      · intro row later
        exact (bounds row later).2.1

/-- Quiescence observes the queue without consuming the owner's failure.
    As for finish, the caller supplies evidence of any device progress. -/
def quiesce (s : State) : State × Result :=
  if s.lost then (s, .failed)
  else if s.completed = s.written then (s, .success) else (s, .waiting)

theorem owner_failure (policy : Policy) (cap : Nat) (s : State)
    (lost : s.lost = true) (idle : s.completed = s.written) :
    let q := quiesce s
    let finish := step policy cap q.1 .finish
    q = (s, .failed) ∧ finish = ({s with lost := false}, .failed) ∧
      step policy cap finish.1 .finish = (finish.1, .success) := by
  simp [quiesce, step, lost, idle]

end Plasm.Ring
