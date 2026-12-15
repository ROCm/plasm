#!/bin/bash
# ci/run_gpu_tests.sh <manifest> - kernel correctness on the GPU through ktest.
#
# Manifest lines (paths from the repo root; "#" starts a comment):
#     <test script> | <build args> | <check args>
# Per line: python3 <script> <build args> (in the script's folder), then ktest on every job file
# (*job*.bin) that build wrote, into the out file the check reads (job -> out: acc_job.bin ->
# acc_out.bin), then python3 <script> <check args>. A test passes only if all three exit 0, each
# within TEST_TIMEOUT seconds; a hung GPU job is killed and its check then fails.
#
# Env: TEST_TIMEOUT (seconds, default 600), KTEST (ktest binary, built by make verify-gfx950),
#      KTEST_VRAM (non-empty: ktest's arena in CPU-visible VRAM instead of system memory),
#      PLASM_KFD_NODE (which GPU, see arch/gfx950/runtime/kfd.asm), CI_LOGS (default ci-logs/).
set -u
MANIFEST=$1
ROOT=$(cd "$(dirname "$0")/.." && pwd)
KTEST=${KTEST:-$ROOT/arch/gfx950/tests/ktest/build/ktest}
TO=${TEST_TIMEOUT:-600}
LOGS=${CI_LOGS:-$ROOT/ci-logs}
mkdir -p "$LOGS"
[ -x "$KTEST" ] || { echo "ktest is not built: $KTEST (run make verify-gfx950)"; exit 2; }

pass=0
failed=()
while IFS='|' read -r script bargs cargs || [ -n "$script" ]; do
  script=$(echo "$script" | xargs)
  case "$script" in "" | \#*) continue ;; esac
  bargs=$(echo "$bargs" | xargs)
  cargs=$(echo "$cargs" | xargs)
  name="$(basename "$script" .py)${bargs:+ $bargs}"
  log="$LOGS/$(echo "$name" | tr ' /' '__').log"
  dir=$(dirname "$ROOT/$script")
  stamp=$(mktemp)
  status=PASS
  # shellcheck disable=SC2086  # the argument fields are word lists
  if ! (cd "$dir" && timeout "$TO" python3 "$ROOT/$script" $bargs) > "$log" 2>&1; then
    status="FAIL (build)"
  else
    jobs=$(find "$ROOT/arch" -name '*job*.bin' -newer "$stamp" | sort)
    [ -n "$jobs" ] || status="FAIL (the build wrote no job)"
    for j in $jobs; do
      job=$(basename "$j")
      out=${job/job/out}
      rm -f "$(dirname "$j")/$out"
      echo "== ktest $j" >> "$log"
      (cd "$(dirname "$j")" && timeout -k 10 "$TO" "$KTEST" "$job" "$out" ${KTEST_VRAM:+vram}) >> "$log" 2>&1 \
        || status="FAIL (ktest ${j#"$ROOT"/})"
    done
    if [ "$status" = PASS ]; then
      # shellcheck disable=SC2086
      (cd "$dir" && timeout "$TO" python3 "$ROOT/$script" $cargs) >> "$log" 2>&1 || status="FAIL (check)"
    fi
  fi
  rm -f "$stamp"
  printf '%-56s %s\n' "$name" "$status"
  if [ "$status" = PASS ]; then pass=$((pass + 1)); else failed+=("$name"); fi
done < "$MANIFEST"

echo "passed $pass, failed ${#failed[@]}"
[ ${#failed[@]} -eq 0 ]
