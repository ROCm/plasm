-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import Std

namespace Plasm.Factory

/-- Identifiers stand for equality of protected records, including the configuration
    (target, queue, runtime and placement), sealed bytes and evaluator policy. -/
structure Subject where
  session : Nat
  configuration : Nat
  slot : Nat
  contract : Nat
  image : Nat
  serial : Nat
  incumbent : Nat
  sequence : Nat
  policy : Nat
  deriving DecidableEq, Repr

inductive Gate where
  | admission | trial | parity | timing
  deriving DecidableEq, Repr

def required : List Gate := [.admission, .trial, .parity, .timing]

inductive Status where
  | passed | refused | timeout | skipped
  deriving DecidableEq, Repr

structure Report where
  subject : Subject
  gate : Gate
  status : Status
  expires : Nat
  authenticated : Bool
  deriving DecidableEq, Repr

structure Permit where
  subject : Subject
  reviewer : Nat
  expires : Nat
  authenticated : Bool
  reports : List Report
  deriving Repr

/-- The model assumes independent, truthful values for these fields and
    authentication flags. Gates 2–4 and protected evaluation and signing
    are deferred to follow-up PRs (D3). -/
structure Authority where
  now : Nat
  author : Nat
  qualified : Bool
  revoked : List Subject
  deriving Repr

inductive Decision where
  | allow | unqualified | authority | scope | revoked | expired
  | missing | extra | order | untrusted | failed
  deriving DecidableEq, Repr

def inspect (now : Nat) (s : Subject) : List Gate → List Report → Decision
  | [], [] => .allow
  | [], _ :: _ => .extra
  | _ :: _, [] => .missing
  | g :: gs, r :: rs =>
    if r.gate ≠ g then .order
    else if r.subject ≠ s then .scope
    else if !r.authenticated then .untrusted
    else if r.expires ≤ now then .expired
    else if r.status ≠ .passed then .failed
    else inspect now s gs rs

def check (a : Authority) (s : Subject) (p : Permit) : Decision :=
  if !a.qualified then .unqualified
  else if !p.authenticated || p.reviewer == a.author then .authority
  else if p.subject ≠ s then .scope
  else if s ∈ a.revoked then .revoked
  else if p.expires ≤ a.now then .expired
  else inspect a.now s required p.reports

theorem ordered {now : Nat} {s : Subject} {gs : List Gate} {rs : List Report}
    (ok : inspect now s gs rs = .allow) :
    rs.map Report.gate = gs ∧ ∀ r ∈ rs, r.subject = s ∧ r.authenticated = true ∧
    now < r.expires ∧ r.status = .passed := by
  induction gs generalizing rs with
  | nil => cases rs <;> simp_all [inspect]
  | cons g gs ih =>
    cases rs with
    | nil => contradiction
    | cons r rs =>
      simp only [inspect] at ok
      repeat first | contradiction | split at ok
      obtain ⟨order, all⟩ := ih ok
      simp only [List.map_cons, List.forall_mem_cons]
      grind

theorem authorization {a : Authority} {s : Subject} {p : Permit}
    (ok : check a s p = .allow) :
    a.qualified = true ∧ p.authenticated = true ∧ p.reviewer ≠ a.author ∧ p.subject = s ∧
    s ∉ a.revoked ∧ a.now < p.expires ∧
    p.reports.map Report.gate = [.admission, .trial, .parity, .timing] ∧
    ∀ r ∈ p.reports, r.subject = s ∧ r.authenticated = true ∧
      a.now < r.expires ∧ r.status = .passed := by
  unfold check at ok
  repeat first | contradiction | split at ok
  have gates := ordered ok
  simp only [required] at gates
  simp_all

theorem cannot_replay {a a' : Authority} {s s' : Subject} {p : Permit}
    (ok : check a s p = .allow) (changed : s'.sequence ≠ s.sequence) : check a' s' p ≠ .allow := by
  intro again
  have old := (authorization ok).2.2.2.1
  have next := (authorization again).2.2.2.1
  exact changed (congrArg Subject.sequence (next.symm.trans old))

/-- Compare supplied durations at the inclusive two-percent threshold.
    This arithmetic neither collects medians nor produces a timing report. -/
def faster (candidate incumbent : Nat) : Bool :=
  decide (0 < candidate ∧ 100 * candidate ≤ 98 * incumbent)

theorem improvement {candidate incumbent : Nat} (h : faster candidate incumbent = true) :
    candidate < incumbent ∧ 2 * incumbent ≤ 100 * (incumbent - candidate) := by
  unfold faster at h
  have := of_decide_eq_true h
  omega

end Plasm.Factory
