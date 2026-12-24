# AGENTS.md

Where things go in Plasm and what each kind of file may hold. This is the only agent-instruction file in
the repository. It gives patterns, not inventories: `ls` and `git ls-files` say what exists today.

If a change does not fit a pattern here, ask in the PR before you create a new kind of folder or file.
Files that already break these rules get moved in their own PRs; do not move them as part of an
unrelated change.

## Layout

| Path | Holds |
|---|---|
| `arch/<gfx>/` | Everything built for one GPU target. `<gfx>` is the LLVM target name: `gfx950`, not `MI355X` or `cdna4`. |
| `arch/<gfx>/runtime/` | The `/dev/kfd` host runtime of that target. No model code. |
| `arch/<gfx>/engines/<model>/` | One inference engine: its `Makefile`, its host `.asm` files, the `.inc` files that define its layouts, and `kernels/` with its GPU kernels. |
| `arch/<gfx>/tests/<name>/` | That target's tests. `<name>` is the engine under test, `smoke/` for the runtime, or `ktest/` for the kernel test runner. |
| `arch/<gfx>/bench/` | That target's benchmarks; `bench/<engine>/` for one engine's. |
| `arch/<gfx>/tools/` | Scripts that build, pack or run that target's engines. |
| `arch/<gfx>/translate/` | The build of this target's kernels from another target's sources, and the lists of which kernels. |
| `toolchain/isa/` | NASM encoding macros, one `.inc` per ISA, and their encoding tests in `tests/`. |
| `toolchain/verify/` | The checkers `make verify` runs on built kernels, and their tests in `tests/`. |
| `serving/` | The serving core every target and model shares. Its tests sit beside it: `test_*.c`, `test_*_cpu.py`. |
| `hotswap/` | The target-neutral kernel hot-swap core, with its tests in `tests/`. |
| `baremetal/` | The UEFI boot path: `efi/`, `drivers/`, `tests/`. |
| `tests/` | Harnesses that run the kernels of more than one target, such as the rocjitsu emulator. |
| `tools/` | Developer tools for the whole repository. |
| `ci/` | Scripts that only CI or a git hook runs, with their tests as `ci/test_*.py`. |
| `docs/` | Design docs and RFCs that span targets, and the charts `README.md` shows. |

Engine, runtime and test code for one target goes under `arch/<gfx>/`. Code that every target shares goes
in a top-level folder, never inside one target's folder.

## Names

- New folders and source files use lowercase letters, digits and `_`. `Makefile` and the Markdown names
  below are the exceptions.
- An engine for one model has the same folder name on every target, so `arch/*/engines/<model>/` finds
  every port of it.
- A GPU kernel's file name starts with `k_`, then its op and a suffix for each thing that differs:
  `k_gemv_q4k.asm`, `k_gemv_q8.asm`.
- Never name a file by revision, date, author or state: no `_v2`, `_new`, `_old`, `_fixed`, `_tmp` or
  `_backup`. Change the file, or name the new variant by what differs from the old one. A model's own
  version is part of its name (`dsv41_flash`); a revision of your file is not.
- A test under `arch/` or `serving/` that needs no GPU ends in `_cpu`: `test_<what>_cpu.py`.

## Which file holds what

Every fact has one home. Put it there, and point to it from anywhere else; never copy it.

| Fact | Home |
|---|---|
| What code does, and the non-obvious why | A comment at that code, under the rules in `CONTRIBUTING.md`. |
| A layout several files share: kernargs, buffers, descriptors | The `.inc` the assembler reads. Every user includes it; no Markdown copy. |
| How to build, test or run something | A `Makefile` target. A README names the target; it does not repeat the recipe. |
| Measurements, profiles, A/B results | The PR description. The tree keeps only the benchmark table in `README.md` and its charts in `docs/`. |
| Why a design was chosen, and what was tried and dropped | The PR description, or an RFC in `docs/` when it spans targets. |
| What changed, and when | The commit message. |
| Rules for agents | This file. |

## Markdown

Only these Markdown files may be added or extended:

- `README.md` and `CONTRIBUTING.md` at the root, and this file.
- `docs/<NAME>.md`: a design or an RFC that spans targets.
- `README.md` in a folder that is not built or run with a plain `make`: the commands and what they need,
  nothing else.

Nothing else: no notes, perf reports, plans, porting logs, playbooks, skills, or a second agent file in a
sub-folder. Do not extend the other Markdown files already in the tree; the maintainers decide, file by
file, where their content goes.

## Changes

- One concern per PR. A move, a refactor and a behaviour change are three PRs.
- A move and an edit of the moved file are separate commits, so git shows the move as a rename.
- `make -j verify` and `make test-cpu` give the same result as on `origin/main`. Install the hooks as
  `CONTRIBUTING.md` says.
- Write only the subject of the PR title; the title bot adds the `[<gfx>][<area>]` tags.
- No `Co-authored-by` or other AI attribution trailers.
- Never commit build outputs, logs, dumps, model weights or editor files. If a build writes files into
  the tree, add them to `.gitignore`.
