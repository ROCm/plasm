# arch/: rules

These rules apply to every arch folder. The root `AGENTS.md` also applies. Each `arch/<gfx>/AGENTS.md`
adds the facts of that arch, and each engine folder has its own `AGENTS.md`.

## Scope

One folder per arch: `gfx950`, `gfx942`, `gfx90a`, `gfx1250`, `gfx1201`, `gfx1151`, `gfx1100`, `gfx1030`. Each arch
folder has `runtime/` (the
`/dev/kfd` runtime and constants), `engines/<engine>/` (one model engine with its kernels), `tests/`,
`bench/` and `tools/`.

## Tests

| ID | Rule |
| --- | --- |
| TEST-1 | Each new or changed kernel has a numerical test against a NumPy or float64 reference, at the engine's real launch shapes plus odd sizes and tails. |
| TEST-2 | Integer and index outputs (argmax, router, dedup, top-k) must match exactly. Float outputs report the max absolute and max relative error against a stated bound. |
| TEST-3 | A fix shows the test failing on the base commit and passing on the PR head, with both commands and their output in the PR. |
| TEST-4 | Never make a test pass by a skip, a deleted case, a retry loop or a wider tolerance. |
| TEST-5 | A test must be able to fail. No self-comparison, no reference copied from the kernel, no "it ran" check. Know which change turns it red. |
| TEST-6 | New tests go in `arch/<gfx>/tests/<engine>/<group>/`, and a make or pytest target selects them. |
| TEST-7 | Address math that grows with a runtime count (tokens, pages, experts) has one test at the far end of its 32-bit or immediate-field range. |
| TEST-8 | A CPU-emulator (rocjitsu) test does not replace a GPU test for a hardware or performance claim. |

## Performance evidence

| ID | Rule |
| --- | --- |
| PERF-1 | A performance claim gives numbers with units (us, tok/s, GB/s, TFLOPS) and the percent of roofline or of measured peak. |
| PERF-2 | Before and after run on one machine, in one session, alternating. Report the number of runs and the spread. |
| PERF-3 | Each number states the commit, hardware (gfx, SKU, partition mode, GPU count), driver or ROCm version, checkpoint and quantization, TP/EP, concurrency, ISL/OSL and the exact command. |
| PERF-4 | Microbenchmarks use a cold L2 (flush it, or rotate inputs larger than L2) unless a hot L2 is the real pattern and you say why. |
| PERF-5 | A kernel speedup alone is not enough. Show the engine step time or the end-to-end tok/s of the target workload. |
| PERF-6 | Use the engine's real shapes and configs (M, batch, TP), not toy shapes. |
| PERF-7 | Nothing slower merges. A regression on any supported config of the touched engine blocks the PR unless a maintainer accepts it in writing. |
| PERF-8 | New numbers go into the Performance table of the engine `AGENTS.md` in the same PR, and nowhere else. |

## Placement

| ID | Rule |
| --- | --- |
| PLACE-1 | Arch code lives in `arch/<gfx>/{runtime,engines,tests,bench,tools}`. A new kind of subfolder needs a maintainer's OK. |
| PLACE-2 | Shared encoders live only in `toolchain/isa/`. A new encoder starts in the engine (`kernels/<isa>_extra_<group>.inc` with test lines) and moves to `toolchain/` in its own PR. |
| PLACE-3 | Use arch names (`gfx950`) in code, file and folder names. Product names (MI355X) appear only in prose. |
| PLACE-4 | New folders and files: lowercase, words joined by `_`. Existing names change only in a rename-only PR. |
| PLACE-5 | Never commit build outputs, weights, firmware, logs, job or output binaries, or media over 1 MB. |

## Reuse

| ID | Rule |
| --- | --- |
| REUSE-1 | Before you add a kernel, search all arches for one with the same function. Port or extend it. |
| REUSE-2 | A port keeps the kernarg ABI and outputs of its source kernel. Only the launch shape may change, and the engine `AGENTS.md` kernel table records the change. |
| REUSE-3 | Fix, then sweep: search every arch and engine for the same pattern. Fix all sites in the same PR, or list the ones left in the PR body. |
| REUSE-4 | A variant that differs by a flag is a `-D` build of the same source (Makefile pattern `X_SRC_* := k_base -DFLAG`), not a copied file. |
| REUSE-5 | Modes are build or run parameters of one engine, not copies of the engine. |
| REUSE-6 | Limits on shapes, GPU counts or modes come from correctness or measurements. Reject an unsupported config with a clear error message, never with a silent fallback or a bare exit code. |
| REUSE-7 | Read the `DEAD-*` entries of `docs/OPTIMIZATION_PLAYBOOK.md` before an optimization. Do not bring back a dead end without new evidence in the PR. |

## Code, comments and names

| ID | Rule |
| --- | --- |
| CODE-1 | The engine `AGENTS.md` kernel table owns each kernel's ABI: kernarg layout (offset, type, meaning), launch (grid, block, LDS) and slot. The kernel file starts with one comment that says what it computes and points to that table. |
| CODE-2 | One name threads the stack: file name, kernel symbol, slot constant suffix and test name agree. |
| CODE-3 | Comments follow `CONTRIBUTING.md` ("Comments"): the non-obvious why, no repeated explanations, no claims without evidence, no change history. `ci/check_comment_slop.py` checks them. |
| CODE-4 | Each magic constant (slot size, split count, grid size, offset) has its derivation in a comment, and is defined once. |
| CODE-5 | Where the arch has shared hazard macros (gfx950: `C4_HAZ_*` in `toolchain/isa/cdna4_gfx950.inc`), use them, not hand-counted `s_nop`. On other arches, follow the hazard facts in `arch/<gfx>/AGENTS.md`. |
| CODE-6 | Range-check immediate offsets with `%if` where NASM masks the field without an error. |
| CODE-7 | Rename when the behaviour changes. A name says what the code does. Flag and env var names say what they switch, not a ticket or stage code. |

## Verify

`make -j verify` and `make test-cpu` from the root build and check every arch without a GPU. Each
`arch/<gfx>/AGENTS.md` lists the GPU tests of that arch.
