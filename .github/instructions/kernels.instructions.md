---
applyTo: "arch/**,toolchain/**,tests/**"
---

# Review of kernels, engines and tests

Apply `arch/AGENTS.md`, the `arch/<gfx>/AGENTS.md` of the arch, and the engine `AGENTS.md`.

- A new or changed kernel assembles with `-Wall -Werror` and is in a `make verify` target, so the ISA
  verifier sees it (BUILD-2).
- A new or changed kernel has a numerical test at the engine's real shapes plus tails (TEST-1, TEST-2).
- The engine `AGENTS.md` kernel table matches the kernarg layout that the host fills and the kernel reads (CODE-1).
- Hazards follow CODE-5: the shared hazard macros on gfx950, the hazard facts of `arch/<gfx>/AGENTS.md` elsewhere.
- Immediate offsets stay in the field range of the arch, with `%if` checks where NASM masks the field (CODE-6).
- Each new constant (grid size, split count, slot size, kernel id) has its derivation and is defined in one
  place (CODE-4). Two open PRs must not claim the same kernel id or slot.
- A variant that differs by a flag is a `-D` build of the same source, not a copied file (REUSE-4). A copied
  env parser or helper is a finding.
- A flag or env var name says what it switches (CODE-7). A bad value fails with a message (REUSE-6).
- No `DEAD-*` technique from `docs/OPTIMIZATION_PLAYBOOK.md` comes back without new evidence (REUSE-7).
- Shared encoders, verifiers and runtime files change only in their own PR (NEVER-6, PLACE-2).
