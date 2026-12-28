-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import Std

namespace Plasm

/-- External observations (e.g. fence arrivals) are explicit events. -/
def run {S E R : Type} (step : S → E → S × R) (s : S) (events : List E) : S :=
  events.foldl (fun current event => (step current event).1) s

theorem preserves {S E R : Type} {step : S → E → S × R} {P : S → Prop}
    (next : ∀ s e, P s → P (step s e).1) (s : S) (init : P s) (es : List E) :
    P (run step s es) := by
  induction es generalizing s with
  | nil => exact init
  | cons e es ih => exact ih _ (next s e init)

end Plasm
