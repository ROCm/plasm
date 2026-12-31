#!/bin/bash
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
set -euo pipefail
ulimit -c 0
cd "$(dirname "$0")"
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1
unset C1_ROT
O=$(realpath "$(mktemp -d)")
trap 'rm -rf -- "$O"' EXIT
if readelf -d build/dry | grep -Ei 'hip|hsa';then exit 1; fi
test -n "${CASES:?set CASES to a directory containing 142000 and 700000}"
ln -s "$(realpath "$CASES")" "$O/cases"
bench=$PWD
mkdir "$O/bins"
for arm in ctl k7a k9 k9a; do printf "\177ELF" >"$O/bins/$arm.hsaco"; done
for o in fwd rev;do
    (cd "$O" && PICK_FILE="$O/0-$o.picks" "$bench/build/dry" --dry "$o" 0 >"$O/0-$o.log")
done
python3 -B analyze.py --dry "$O" >"$O/report"
grep -x 'DRY_OK' "$O/report"
grep 'PICKS k9_vs_ctl irow rows 7680 ordered_diff 7680 sorted_diff 0' "$O/report"
# Change one pool word and one block ID. Preserve the ROW hashes to exercise the raw comparison.
python3 -B - "$O/0-fwd.picks" <<'PY'
import sys,numpy as np
from sorted_compare import dt
m=np.memmap(sys.argv[1],dtype=dt,mode='r+')
assert m[8]['arm']==2 and m[8]['epoch']==2
m[8]['key'][7,5,511]^=np.uint64(1<<32)
m[8]['cand'][3,100]=1234
m.flush()
PY
if python3 -B analyze.py --dry "$O" >"$O/report" 2>&1;then exit 1;fi
grep 'PICK_DIFF k9_vs_ctl irow 142000 36 5 launches 1 ' "$O/report"
grep 'PICK_DIFF k9_vs_ctl icand 142000 20 3 launches 1 ' "$O/report"
grep 'ValueError: output differs' "$O/report"
echo TESTS_OK
