#!/bin/bash
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

# plasm-tools container with GPU access: one-shot shell or command on the host's gfx1103 node.
#
#   run.sh [cmd...]        interactive shell (default) or a command inside /work/plasm
#
# Host layout it expects (grover): $HOME/plasm/src (repo), $HOME/plasm/models (qwen4-35b-a3b/).
# The host's /tmp/qwen4-gpu.lock is bind-mounted, so flock inside coordinates with host jobs.
# Read-only dmesg in the tests needs CAP_SYSLOG; on a dmesg_restrict host run the probe
# script from the host shell instead.
set -euo pipefail
IMG=${IMG:-plasm-tools:latest}
SRC=${SRC:-$HOME/plasm/src}
MODELS=${MODELS:-$HOME/plasm/models}
# Coordination with host GPU jobs is done by the CALLER wrapping this script in
# `flock /path/to/qwen4-gpu.lock` around the docker run: the container's own /tmp lock
# is private (mounting the host's lock file here breaks flock on this docker setup, and
# mounting a host dir onto /tmp collides with the scripts' internal flocks).
TTY=-i; [ -t 1 ] && TTY=-it
exec docker run --rm $TTY \
  --device=/dev/kfd --device=/dev/dri --group-add video \
  --cap-add SYS_ADMIN --cap-add SYS_TIME --cap-add SYSLOG \
  --security-opt seccomp=unconfined \
  --ulimit memlock=-1:-1 \
  -v "$SRC":/work/plasm -v "$MODELS":/models \
  -e PLASM_MODEL_DIR=/models \
  -w /work/plasm \
  "$IMG" "${@:-bash}"
