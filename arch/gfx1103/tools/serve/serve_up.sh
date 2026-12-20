#!/bin/bash
# Start the plasm serve stack (container) on gfx1103 and wait until the API answers.
# Manual-operation variant of tools/serve/plasm-qwen4-docker.service (nothing is installed).
# Env: SRC, MODELS, LLAMA (a llama.cpp checkout for unicode-data.cpp), IMG, PORT_OUT.
# GPU coordination: the front serializes its own requests on the container-side lock;
# lemonade's model is unloaded first (two 35B loads do not fit) and warms back on its
# first chat request after serve_down.sh.
set -euo pipefail
P=${PLASM_HOME:-$HOME/plasm}
SRC=${SRC:-$P/src}
MODELS=${MODELS:-$P/models}
LLAMA=${LLAMA:-$P/llama-master}
IMG=${IMG:-plasm-tools:latest}
PORT_OUT=${PORT_OUT:-18563}
ENGINE=${ENGINE:-/work/plasm/arch/gfx1103/build/b-pf/qwen4/build/qwen4_kfd}
# container-side paths (the mounts below): MODELS -> /models, SRC -> /work/plasm, LLAMA -> /work/llama
GGUF=/models/qwen4-35b-a3b/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf

curl -sf -m 10 -X POST http://127.0.0.1:13305/api/v1/unload >/dev/null 2>&1 || true
sleep 8
docker rm -f plasm-serve >/dev/null 2>&1 || true
docker run -d --name plasm-serve --restart unless-stopped \
  -p "127.0.0.1:$PORT_OUT:18563" \
  -v "$SRC":/work/plasm -v "$MODELS":/models -v "$LLAMA":/work/llama:ro \
  -e PLASM_MODEL_DIR=/models \
  --device=/dev/kfd --device=/dev/dri --group-add video \
  --security-opt seccomp=unconfined --ulimit memlock=-1:-1 \
  "$IMG" python3 -I /work/plasm/arch/gfx1103/tools/serve/plasm_openai.py \
    --engine "$ENGINE" --gguf "$GGUF" --udata /work/llama/src/unicode-data.cpp \
    --host 0.0.0.0 --port 18563 --model-id qwen4-35b-a3b-plasm >/dev/null
for i in $(seq 1 150); do
  sleep 2
  curl -sf -m 2 "http://127.0.0.1:$PORT_OUT/v1/models" >/dev/null 2>&1 && { echo "plasm-serve up: http://127.0.0.1:$PORT_OUT/v1 (model qwen4-35b-a3b-plasm, ctx 32764)"; exit 0; }
done
echo "plasm-serve did not come up; last logs:" >&2
docker logs --tail 8 plasm-serve >&2 || true
exit 1
