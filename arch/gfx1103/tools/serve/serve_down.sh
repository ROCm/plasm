#!/bin/bash
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

# Stop the plasm serve container (see serve_up.sh). Lemonade reloads its model lazily on
# the next chat request; nothing else is touched.
set -euo pipefail
docker stop -t 60 plasm-serve >/dev/null 2>&1 || true
docker rm -f plasm-serve >/dev/null 2>&1 || true
echo "plasm-serve stopped; lemonade warms back on its next request"
