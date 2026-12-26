-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import Plasm.Replay

/-
The proofs apply to the models under their stated assumptions. The replay
program predicts outcomes for finite traces supplied by the host tests.
See docs/VERIFICATION.md for the implementation checks and their limits.

Deferred to follow-up PRs are live promotion and recovery beyond the golden-only
supervisor (D1), managed Qwen4 inference (D2), Gates 2–4 and protected
evaluation and signing (D3), and checkpoint capture, restoration, service
resumption and physical gfx1201 and gfx1250 bare-metal GPU qualification (D4).
-/
