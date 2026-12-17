<!-- Title: [arch][area] subject. Example: [gfx1250][muse_spark] Pack FP8 prefill64 scores -->
<!-- Rules: AGENTS.md (root), arch/AGENTS.md and the AGENTS.md of every folder you changed. -->

## Motivation

<!-- The problem and its cause. For a fix, the root cause. Stacked PR: name the base PR. -->

## Changes

<!-- A short list, by file or component. -->

## Verification

<!-- Exact commands and their summary lines. Say what you could not run, and why (BUILD-6). -->

- [ ] `pre-commit run --from-ref origin/main --to-ref HEAD`
- [ ] `make -j verify`
- [ ] `make test-cpu`
- [ ] A fix: the test fails on the base commit and passes on this head (TEST-3)
- [ ] GPU tests (arch, GPU, command):

## Performance

<!-- Required for a performance claim (PERF-1 to PERF-8). Same machine, same session, alternating runs.
     Delete this section if the PR makes no performance claim. -->

| Hardware (gfx, SKU, mode, GPUs) | Workload | Before | After | Change | Runs | Commit |
| --- | --- | --- | --- | --- | --- | --- |

## Docs

- [ ] The owning docs are updated (engine `AGENTS.md`, area `AGENTS.md`, playbook), or this PR changes no documented fact.
