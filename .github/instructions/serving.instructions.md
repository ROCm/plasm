---
applyTo: "serving/**"
---

# Review of the serving core

Apply `serving/AGENTS.md`.

- `serving/` stays arch- and model-agnostic. Arch or model logic belongs in the engine backend.
- The NASM objects stay zero-libc (`make -C serving verify-zero-libc`).
- A change to a shared ABI struct (`serving_consts.inc`, `scheduler_consts.inc`) lists every engine that
  includes it, and those engines are rebuilt and tested in the same PR.
- A scheduler or cache fix has a CPU test that fails before the fix (TEST-3). Each changed hunk has a case
  that turns red when the hunk is reverted.
- Policy that only one engine or partition mode needs is not a process-wide global in `serving/`.
