-- Copyright (C) 2026 Advanced Micro Devices, Inc.
-- SPDX-License-Identifier: MIT

import HotSwap.Replay

/-
The raw registry model permits changes between dispatches. The default
managed path follows `Managed.withoutAuthority` from a fresh sealed registry.
Only the conformance build exercises positive decisions with synthetic inputs.

Deferred to follow-up PRs are production HM_PROMOTE and HM_RECOVER with a
supervisor able to select candidates (D1), end-to-end managed Qwen4 inference
(D2), Gates 2–4 and protected evaluation and signing (D3), and checkpoint
capture and restoration, service resumption and physical gfx1201 and gfx1250
bare-metal GPU qualification (D4). See docs/VERIFICATION.md.
-/
