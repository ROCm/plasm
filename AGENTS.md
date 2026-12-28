# AGENTS.md

Where files go in Plasm. `ci/check_names.py` checks the names and places of new files on every PR.

| Path | Holds |
|---|---|
| `arch/<gfx>/runtime/` | The target's `/dev/kfd` host runtime. `<gfx>` is the LLVM target name, such as `gfx950`. |
| `arch/<gfx>/engines/<model>/` | One engine: `Makefile`, host `.asm`, layout `.inc`, `kernels/`. Same `<model>` on every target. |
| `arch/<gfx>/tests/<engine>/` | The target's tests of one engine; `smoke/` for the runtime, `ktest/` for the kernel runner. |
| `arch/<gfx>/{bench,tools,translate}/` | The target's benchmarks, build and run scripts, and builds from another target's sources. |
| `toolchain/{isa,verify}/` | NASM encoding macros and the `make verify` checkers, each with its `tests/`. |
| `formal/` | The Lean 4 contracts and their proofs, which `make check-formal` checks. |
| `serving/`, `hotswap/`, `baremetal/` | The shared serving core, kernel hot-swap core and UEFI boot path. |
| `tests/` | Harnesses that run the kernels of more than one target. |
| `tools/`, `ci/` | Developer tools for the whole repository; scripts only CI or a git hook runs. |
| `docs/` | Designs and RFCs that span targets. |

- Code for one target goes under `arch/<gfx>/`; code every target shares goes in a top-level folder.
- A test under `arch/` or `serving/` that needs no GPU is `test_<what>_cpu.py`.
- Measurements and the history of a design go in the PR description, not in the tree.
- One concern per PR; `make -j verify` and `make test-cpu` give the same result as on `origin/main`.
- Write only the subject of the PR title; the title bot adds the tags. No AI attribution trailers.
