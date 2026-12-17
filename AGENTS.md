# plasm: rules for agents and people

This file is the single source of rules for plasm. The rules apply to AI agents and to people.
Before you edit a folder, read the `AGENTS.md` of that folder and of each parent folder up to the root.
A `CLAUDE.md` next to an `AGENTS.md` only imports it; never put rules in a `CLAUDE.md`.
`CONTRIBUTING.md` sets up the git hooks and holds the comment rules.

## What plasm is

Hand-written AMDGPU kernels in NASM (and some LLVM assembly), zero-libc x86-64 host engines that drive
the GPU through `/dev/kfd`, a shared serving core, and bare-metal UEFI code.

| Arch | Family | Wave | Shared encoders | Area rules |
| --- | --- | --- | --- | --- |
| gfx950 | CDNA4 (MI355X) | 64 | `toolchain/isa/cdna4_gfx950.inc` | `arch/gfx950/AGENTS.md` |
| gfx1250 | MI455X | 32 | `toolchain/isa/gfx1250_strict.inc` | `arch/gfx1250/AGENTS.md` |
| gfx1201 | RDNA4 (R9700) | 32 | `toolchain/isa/rdna4_gfx12.inc` | `arch/gfx1201/AGENTS.md` |
| gfx1151 | RDNA3.5 (Strix Halo) | 32 | translated from gfx1201 | `arch/gfx1151/AGENTS.md` |
| gfx942 | CDNA3 (MI300X) | 64 | `toolchain/isa/cdna3_gfx942.inc` (port of gfx950) | `arch/gfx942/AGENTS.md` |
| gfx90a | CDNA2 (MI250, MI210) | 64 | `toolchain/isa/cdna2_gfx90a.inc` (port of gfx950) | `arch/gfx90a/AGENTS.md` |
| gfx1030 | RDNA2 (Navi 21) | 32 | `toolchain/isa/rdna2_gfx1030.inc` (port of gfx1201) | `arch/gfx1030/AGENTS.md` |
| gfx1100 | RDNA3 (RX 7900 XTX) | 32 | translated from gfx1201 | `arch/gfx1100/AGENTS.md` |

## Map

| Folder | Holds | Rules |
| --- | --- | --- |
| `arch/<gfx>/` | `runtime/`, `engines/<engine>/`, `tests/`, `bench/`, `tools/` of one arch | `arch/AGENTS.md`, `arch/<gfx>/AGENTS.md`, `arch/<gfx>/engines/<engine>/AGENTS.md` |
| `serving/` | Arch- and model-agnostic serving core (HTTP, paged KV, radix cache, scheduler, OpenAI proxy) | `serving/AGENTS.md` |
| `toolchain/` | Shared encoders (`isa/`) and static ISA verifiers (`verify/`) | `toolchain/AGENTS.md` |
| `baremetal/` | UEFI boot code, bare-metal drivers and their tests | `baremetal/AGENTS.md` |
| `tools/` | Shared tools (`prof/`) | this file |
| `tests/` | Cross-arch tests (rocjitsu, proxy) | `arch/AGENTS.md` (test rules) |
| `docs/` | Architecture, playbook, RFCs; `docs/README.md` lists the allowed md kinds | `docs/README.md` |
| `ci/` | Checks that CI and the git hooks run (`check_comment_slop.py`) | `CONTRIBUTING.md` |
| `.agents/skills/` | Shared agent skills, one folder per skill with a `SKILL.md` | this file |

## Build and verify

| ID | Rule |
| --- | --- |
| BUILD-1 | Before you push, run `pre-commit run --from-ref origin/main --to-ref HEAD` (the hooks on every file your branch changes), `make -j verify` and `make test-cpu`. These need no GPU. Do not run the hooks with `--all-files`: the license-header hook would rewrite every file that lacks the header. |
| BUILD-2 | Assemble every kernel with warnings as errors. The ISA verifier must report `0 invalid instructions`. |
| BUILD-3 | Where llvm-mc can re-assemble the disassembly, run that check too. It finds register-alignment and constant-bus errors that the disassembler accepts. |
| BUILD-4 | Engines link static and zero-libc where the area says so (`nm -u` empty), with a non-executable stack. |
| BUILD-5 | A build flag that changes geometry (for example `SPX_TP4`) goes to every `make` call, `verify` included, and is listed in the engine `AGENTS.md`. |
| BUILD-6 | If you could not run a check (no GPU, no node, missing tool), say so and why. Never write "passes" for a check you did not run. |

Tools: NASM >= 3.0, GNU binutils, gcc >= 14, python3 with numpy, ROCm LLVM in `$(LLVM)` (default
`/opt/rocm/llvm/bin`). GPU tests run only on the GPU that the human named.

## Golden rules

1. Reuse first. Search every arch for a kernel or helper that already does the job (REUSE-1).
2. Fix, then sweep: find every site with the same pattern and fix all of them in the same PR, or list the ones left (REUSE-3).
3. One owner per fact. Other files link to the owner; they do not copy it (DOC-3).
4. Never buy a green check: no skip, deleted test, retry loop or wider tolerance to make it pass (TEST-4).
5. Nothing slower merges. Measure before and after on one machine, in one session (PERF-2, PERF-7).

## Pull requests and commits

| ID | Rule |
| --- | --- |
| PR-1 | Title: `[arch][area] subject`. `arch` is the one arch folder the PR touches (`gfx950`, `gfx1250`, ...), or `all`. `area` is an engine folder name, or `runtime`, `translate`, `bench`, `tools`, `serving`, `toolchain`, `baremetal`, `tests`, `ci` or `docs`. Example: `[gfx1250][muse_spark] Pack FP8 prefill64 scores`. |
| PR-2 | One problem per PR. Code changes stay in one arch or one shared area. Dependent work goes in stacked PRs that name their base PR. |
| PR-3 | Check the open PRs and issues for the same work before you start. |
| PR-4 | Fill in every section of the PR template. A fix states the root cause. |
| PR-5 | A named human owns each PR, has read every changed line and can defend it. |
| PR-6 | No AI co-author trailers or "generated with" lines in commits or PR bodies. |
| PR-7 | Push branches to `ROCm/plasm`, not to a fork. PRs are squash-merged, so the PR title becomes the commit subject. |
| PR-8 | Check the current head yourself before you ask for review. Each new push needs a new check. |

## Review

Each finding gives `file:line`, the problem, the input that triggers it (shape, arch, mode, flag) and
the fix. A finding without a trigger is "worth checking", not a blocker. Severity is `Important`,
`Nit` or `Pre-existing`. Style is not a finding; the linters own it. A new lint suppression is a finding.
`.github/copilot-instructions.md` has the full review checklist.

## Never

| ID | Rule |
| --- | --- |
| NEVER-1 | Push to `main`, force-push, merge, or delete a branch. |
| NEVER-2 | Open a PR or an issue, or post a comment, without the human's OK. |
| NEVER-3 | Weaken a check: `--no-verify`, drop `-Werror`, edit a verifier so that a kernel passes, loosen a tolerance. |
| NEVER-4 | Commit weights, firmware, logs, build outputs, job or output binaries, secrets, or internal host names. |
| NEVER-5 | Change hardware state without the human: reboot, GPU reset, partition change, firmware flash, bare-metal boot on a real machine. Use only the node and GPUs you were given. |
| NEVER-6 | Edit shared encoders, verifiers or serving ABI structs as a side effect of an engine change. Do that in its own PR. |
| NEVER-7 | Create an md file of a kind or at a path that `docs/README.md` does not list, or a report, summary or hand-off md file. |
| NEVER-8 | Add `GEMINI.md`, `.cursor/rules` or any other copy of these rules for another tool. |

## Docs

| ID | Rule |
| --- | --- |
| DOC-1 | A change to behaviour, build flags, CLI, ABI or performance updates the owning doc in the same PR. |
| DOC-2 | Docs bind code. A change that breaks a documented invariant updates the doc in the same PR, or it is a bug. |
| DOC-3 | Each fact has one owner (`docs/README.md`, "One owner per fact"). Other docs link to it. |
| DOC-4 | No run logs, hand-offs, TODO lists or "what is left" lists in md files. Use the PR body or an issue. |
| DOC-5 | Public information only: no internal host names, private repos or links, or internal dates. plasm is public. |
| DOC-6 | Plain English: short sentences, one idea in each, active voice. |
| DOC-7 | Add a rule to an `AGENTS.md` only if an agent gets the task wrong without it. Remove or merge an old rule when you add one. |

## Skills

Shared skills live in `.agents/skills/<name>/SKILL.md`. Before a task, look for a skill that matches it
and follow its `SKILL.md`. Claude Code does not load this folder by itself, so read the file directly.

## Editing agent files

- Each `AGENTS.md` has a `CLAUDE.md` next to it with the single line `@AGENTS.md`. The root `CLAUDE.md`
  also imports `@AGENTS.local.md`.
- `AGENTS.local.md` and `CLAUDE.local.md` hold personal notes. They are git-ignored; never commit them.
- Rule IDs are stable. Do not reuse the ID of a removed rule.
