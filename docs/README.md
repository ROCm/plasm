# plasm docs

This file lists every kind of md file that plasm allows, where each kind lives, and which file owns
each kind of fact. An md file of another kind, or at another path, is not allowed (root `AGENTS.md`,
NEVER-7).

## Docs map

| File | What it holds |
| --- | --- |
| `README.md` (root) | What plasm is, supported hardware, results, layout, build and verify |
| `AGENTS.md` files | The rules for agents and people (see "Doc kinds") |
| `CONTRIBUTING.md` | The pre-commit and pre-push hooks, and the comment rules that `ci/check_comment_slop.py` checks |
| `docs/ARCHITECTURE.md` | How the parts of plasm fit together, for all arches. No performance numbers |
| `docs/OPTIMIZATION_PLAYBOOK.md` | Techniques (`OPT-*`) and dead ends (`DEAD-*`) with stable IDs |
| `docs/SERVING_ARCHITECTURE_RFC.md` | RFC-002: the `serving/` design |
| `docs/SELF_EVOLUTION_RFC.md` | RFC-001: the `PLL` continual compiler |
| `serving/README.md` | The serving components and their interfaces |
| `arch/gfx1151/README.md` | The gfx1151 port: hardware, layout, build |

## Doc kinds

| Kind | Where | File name | Required content |
| --- | --- | --- | --- |
| Root README | `/` | `README.md` | What plasm is, supported hardware, results, layout, build and verify, license |
| Root rules | `/` | `AGENTS.md` | The fixed sections of the root file |
| Contributing | `/` | `CONTRIBUTING.md` | The hooks and the comment rules. Other rules go in `AGENTS.md` |
| Area rules | `arch/`, `arch/<gfx>/`, `serving/`, `toolchain/`, `baremetal/` | `AGENTS.md` | `## Scope`, `## Facts` (arch and area files), `## Rules`, `## Verify` |
| Engine rules | `arch/<gfx>/engines/<engine>/`, one in every engine | `AGENTS.md` | `Status:` line (active, experimental, frozen or retired), `## Purpose`, `## Build` (every flag), `## Run`, `## Verify`, `## Kernels` (ABI table), `## Performance` (table), `## Known limits`, `## Rules` |
| Claude stub | Next to each `AGENTS.md` | `CLAUDE.md` | Only `@AGENTS.md`; the root stub also has `@AGENTS.local.md` |
| Area README | `arch/<gfx>/`, `serving/`, `toolchain/`, `baremetal/` (optional) | `README.md` | Purpose, layout, interfaces, build and verify. No rules: rules go in `AGENTS.md` |
| Architecture | `docs/` | `ARCHITECTURE.md` | One file for all arches. No performance numbers |
| Playbook | `docs/` | `OPTIMIZATION_PLAYBOOK.md` | Each `OPT-*` entry: target arches, mechanism with file paths, why it works, pitfalls. Each `DEAD-*` entry: what was tried, why it failed, what works instead. Every cited path exists |
| RFC | `docs/` | `<TOPIC>_RFC.md` | Header lines `Status:` (Draft, Accepted, Implemented, Rejected or Superseded), `Authors:`, `Created:`, `Updated:`; then summary, motivation, design, alternatives, rollout, open questions |
| Docs map | `docs/` | `README.md` | This file |
| GitHub files | `.github/` | fixed names | PR template, Copilot instruction files with `applyTo:` front matter |
| Skill | `.agents/skills/<name>/` | `SKILL.md` | Front matter `name` (equal to the folder name) and `description` (when to use it) |

An engine has exactly one md file, its `AGENTS.md`. Porting contracts, interface contracts, design notes
and performance tables of an engine are sections of that file.

## Naming

- Fixed upper-case names: `README.md`, `AGENTS.md`, `CLAUDE.md`, `AGENTS.local.md`, `CLAUDE.local.md`,
  `CONTRIBUTING.md`, `LICENSE`, and the `docs/` files above.
- Every other new file or folder: lowercase, words joined by `_`.

## Not allowed

- An md file at a path or of a kind that the table does not list.
- Run logs, performance-pass reports, session hand-offs, TODO lists and "what is left" lists. Put them in
  the PR body or in an issue.
- First-person agent text, or the history of how a change was made.
- Internal host names, private repo names or links, and internal dates. plasm is public.
- `GEMINI.md`, `.cursor/rules`, or any other tool file that copies `AGENTS.md`.
- New media over 1 MB in the tree. Use a release asset or an external link.

## One owner per fact

| Fact | Owner | Other files |
| --- | --- | --- |
| Engine performance numbers | Engine `AGENTS.md`, `## Performance` table: date, commit, hardware (gfx, SKU, partition mode, GPU count), workload, metric, value, command | The root README results table copies a row and links to it |
| Kernel ABI (kernarg, launch, LDS, slot) | Engine `AGENTS.md`, `## Kernels` table | The kernel file has a one-line pointer |
| Engine build flags | Engine `AGENTS.md`, `## Build` | The root README shows only `make -j verify` and `make test-cpu` |
| Arch ISA facts and pitfalls | `arch/<gfx>/AGENTS.md`, `## Facts` | Engine files link to it |
| Techniques and dead ends | `docs/OPTIMIZATION_PLAYBOOK.md` (stable IDs) | Other files cite the ID |
| Supported arches and engines | Root `README.md` | `docs/ARCHITECTURE.md` links to it |
