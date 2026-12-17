# Copilot instructions for plasm

The rules of this repository are in the `AGENTS.md` files: the root `AGENTS.md`, `arch/AGENTS.md`, and the
`AGENTS.md` of each folder that a pull request changes. Read them before you review. These instruction
files add no new rules; they say how to apply the rules in a review.

## Review format

- One finding per comment. Give `file:line`, the problem, the input that triggers it (shape, arch, mode,
  build flag or env var) and the fix.
- Cite the rule ID when a rule applies, for example `TEST-3` or `PERF-2`.
- Severity: `Important` (a named input gives a wrong result, a crash, or a broken rule), `Nit`, or
  `Pre-existing` (not caused by this PR; never a blocker).
- A finding without a trigger is "worth checking", not `Important`.
- Style is not a finding; ruff and shellcheck own it. A new lint suppression is a finding.

## Always check

- The PR title is `[arch][area] subject` (PR-1), and the body fills in every section of the template.
- No AI co-author trailers or "generated with" lines (PR-6).
- A fix has a test that fails on the base commit and passes on the head (TEST-3), and the test can fail (TEST-5).
- A performance claim has before and after numbers from one machine and session, the run count, and an
  engine step or end-to-end number, not only a kernel time (PERF-1 to PERF-5).
- An opt-in flag leaves the default build unchanged, or the PR says why not.
- Fix, then sweep: other sites with the same pattern are fixed or listed (REUSE-3).
- Code that an AI agent wrote: macros, symbols or files that do not exist; arch twins of one kernel that
  differ without a reason; comments that claim what the code does not enforce; numbers with no traceable run.
- The owning doc changes with the behaviour, flag, ABI or number it describes (DOC-1, DOC-2).
