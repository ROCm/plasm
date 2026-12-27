# gfx1103 (AMD Phoenix / Radeon 780M, RDNA3 APU) port of the Qwen4 `/dev/kfd` engine

This directory runs Plasm's Qwen4-35B-A3B engine (`arch/gfx1201/engines/qwen4`) on RDNA3 APUs:
Radeon 760M / 780M (Ryzen 7040/8040, GC 11.0.3/11.0.4). It is a fork of `arch/gfx1100`
(Navi 31/32/33): gfx1103 shares the gfx11.0 instruction set, so every kernel this directory
builds is re-verified for `gfx1100`, `gfx1101` and `gfx1102` too (word-identical disassembly
under all four targets), and a `gfx1100` engine runs on a gfx1103 node as it is. What differs
is the platform: an APU has no VRAM BAR and no VRAM heap — KFD places every VRAM-flagged BO in
GTT (`adev->apu_prefer_gtt`, `amdgpu_ttm.c:2246-2249`), which is one coherent pool shared with
the CPU, and the part is 12 CUs wide instead of 96.

## Parts

| Path | What it does |
|---|---|
| `runtime/` | Host runtime: raw KFD ioctls and a Direct PM4 compute queue, same ABI as `arch/gfx1201/runtime/kfd.asm`. Selects any `gfx_target_version` in 110000–110099 (110003 = gfx1103); reads `cwsr_size`/`ctl_stack_size` from the node when exported (the in-tree driver is), else derives them with the gfx11.0 formulas. |
| `translate/` | The `gfx1201 -> gfx11.0` kernel translator of `arch/gfx1100`, assembling with `--mcpu=gfx1103` and verifying each packed kernel decodes identically on gfx1100/1101/1102 as well. Rules and LLVM citations: `translate/isa-map.tsv`. |
| `engines/qwen4ctx/` | Native gfx11.0 kernels for QSA long-context attention, chunked prefill and the `iu8`/BF16 WMMA prefill GEMMs (`pf_gemm/`), declared `.amdgcn_target gfx1103`. WMMA (16x16 wave32, incl. `iu8`) is present on gfx1103 per the ROCm Optimization Guide. |
| `tools/` | `build_qwen4.sh` (engine build), `mkblob.py`, `serve/` (OpenAI-style front + systemd unit), `docker/` (the CPU build/test image and a GPU run wrapper). |
| `tests/` | `p1/` (queue and dispatch smoke with a ROCr reference; ROCr validates the ISA, `e_flags = 0x44`), `qwen4ctx/` (kernel GPU tests with planted failures), `p3/` (greedy parity vs llama.cpp), `ctx/` (`gates.sh`: full-context gates). |

## Requirements

- Linux with the amdgpu KFD on an RDNA3 APU (tested: Linux 7.3.4, KFD exposes `cwsr_size`).
  GTT must hold the weights (~21.7 GiB) plus the context store (~48.6 KB per context position)
  on top of what the system uses; `MAX_SEQ` is the sizing knob.
- NASM >= 3.01 (CI and `tools/docker` use 3.02; apt's 2.16 lacks the `-w-reloc-*` warning names and 3.00
  rejects forward `.bss` references in the shared engine), GNU binutils, gcc, python3 + numpy.
- ROCm LLVM >= 20 (`llvm-mc`, `llvm-objdump`, `ld.lld`; tested with AMD LLVM 22.0.0git) in
  `$(LLVM)` (default `/opt/rocm/llvm/bin`).
- Model: `<models>/qwen4-35b-a3b/Qwen4-35B-A3B-UD-Q4_K_M-0000{1,2}-of-00002.gguf`
  (e.g. `unsloth/Qwen4-35B-A3B-GGUF`, `UD-Q4_K_M`).
- Parity tests only: a llama.cpp v1.1.1 build (`LL=<install prefix>`) and its `src/unicode-data.cpp`.

## Build and test in Docker (no ROCm needed on the host)

`tools/docker/Dockerfile` builds `plasm-tools`: Ubuntu 24.04 + `rocm-llvm`, ROCr dev packages
(for `tests/p1/hsa_ref.c`), nasm, binutils, gcc, python3-numpy. Build the image once:

```bash
docker build -t plasm-tools:latest arch/gfx1103/tools/docker
```

Everything below runs inside it; the engine links as a static zero-libc ELF, so its binaries
also run directly on the host. `tools/docker/run.sh` starts a container with `/dev/kfd` and
`/dev/dri` passed through; coordinate with host GPU jobs by wrapping the call in
`flock /tmp/qwen4-gpu.lock` on the host side:

```bash
bash arch/gfx1103/tools/docker/run.sh            # shell at /work/plasm, PLASM_MODEL_DIR=/models
```

```bash
make gfx1103                 # translate the Qwen4 kernels, build QSA blobs, engine link (CPU only)
make verify-gfx1103          # static: assemble+verify every kernel, link the P1 and GPU tests
make test-cpu                # CPU reference checks (all arches; gfx1103 tests included)
```

## Run

```bash
E=arch/gfx1103/build/engine/qwen4/build/qwen4_kfd
$E "Explain in two short sentences what a GPU is."      # CLI build: [--model-dir D] [prompt] [max_new]
bash arch/gfx1103/tests/p1/run.sh                       # P1 smoke (ROCr reference + raw PM4)
bash arch/gfx1103/tests/qwen4ctx/run_halo_tests.sh      # QSA kernel GPU tests
bash arch/gfx1103/tests/ctx/gates.sh all                # full gates (long; llama.cpp reference needed)
```

Serve build + OpenAI front (`127.0.0.1:18563`). The serve engine goes to its own `b-pf` tree (what
`tools/serve/serve_up.sh` and the docker unit expect); `KBIN` points at the kernels from `make gfx1103`:

```bash
WORK=arch/gfx1103/build/b-pf B=arch/gfx1103/build/b-pf KBIN=$PWD/arch/gfx1103/build/isa/bin \
    SERVE=1 PF=1 PF_C=512 MAX_SEQ=32768 bash arch/gfx1103/tools/build_qwen4.sh
python3 -I arch/gfx1103/tools/serve/plasm_openai.py \
    --engine arch/gfx1103/build/b-pf/qwen4/build/qwen4_kfd \
    --gguf $PLASM_MODEL_DIR/qwen4-35b-a3b/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf \
    --udata /path/to/llama.cpp/src/unicode-data.cpp
```

As a permanent service, `tools/serve/plasm-qwen4-docker.service` runs the whole stack inside
`plasm-tools` and lets systemd own the container (manual `systemctl start`; the unit unloads a
co-resident model on start - two 35B loads on one 61 GiB APU host are the known GTT D-state
trap). `tools/serve/serve_up.sh` + `serve_down.sh` are the no-install wrappers (start with a
readiness wait, stop + lemonade-back); `tools/serve/plasm-qwen4.service` remains the bare-host
variant for non-docker hosts. `serve_up.sh` with `ROUTER_NET=<lemond network>` also joins the
container to lemonade's docker network and refreshes the cloud-provider key, so lemond can
route to it as a registered `backend:cloud` provider (one-time registration:
`POST /v1/install {"backend":"cloud","provider":"plasm","base_url":"http://plasm-serve:18563/v1",
"allow_insecure_http":true}`; the model then serves as `plasm.qwen4-35b-a3b-plasm`).

## Notes

Verified on a Radeon 780M (gfx1103, 12 CU, Linux 7.3.4, AMD LLVM 22.0.0git), 2026-12-20 with nasm 3.00 and
re-run 2026-12-27 on the rebased tree with nasm 3.02 (3.00 rejects forward `.bss` references in the shared
engine; see `tools/docker/Dockerfile`): `make gfx1103`, `make verify-gfx1103`, `make test-cpu` green; serve
rebuilt (`b-pf`) answers OpenAI requests live, `tool_choice=required`/named → 400. Live 2026-12-20 suite:
P1 with the ROCr reference; `test_unit` 6/6; QSA GPU tests; prefill harness and
`pf_gpu` 58/58 with planted failures; end-to-end CLI and serve. Decode is MTP-acceptance
bound, so the sustained rate depends on content: ~29 tok/s on free-form prose, ~41 tok/s on
code-like continuations, ~52 tok/s on short factual answers (256 new tokens, 4K and 16K
prompts, `tests/ctx/timed_serve.py`). Baselines on the same weights: llama.cpp master
`80d05b1` Vulkan 18.4-19.3 tok/s decode, ~326 tok/s pp (its `--spec-type draft-mtp` path
fails compute on this chip+backend, so it ran plain); lemonade's pinned build with the
production flags incl. MTP: 22.9-24.4 tok/s decode, ~286 pp. Plasm wins decode by 25-70%
depending on content; batch prefill stays llama's strength.

The tuning sweep (PF_C 128/256/512, `PF_GEMV=1`, `QSA_LEGACY=1`, 4K/16K corpora) kept every
gfx1100 default: PF_C=512 is best (16K prefill 281 tok/s vs 245-263 at PF_C<=256), QSA beats
the dense-attention path even under 2K (52.2 vs 47.4 tok/s), GEMV prefill is 7x slower.
`MTP_K=1/2` are not options here: the translated kernel set is `qwen4_mtp3`-only and the
engine hangs on the first decode step (`KFD SYNC TIMEOUT`, `0xE022`) with other K.

`p3` parity against both llama.cpp v1.1.1 and master: exact prefixes (2-42 tokens,
one full 7/7), then Plasm takes llama's second choice at near ties - the family's known limit.

- Greedy ids follow the same known limit as the other gfx11 ports: an exact prefix (7–30 tokens
  on the `p3_set` prompts), then Plasm takes llama.cpp's second choice at a near-tie (load-time
  repack differences, see `arch/gfx1151/README.md`).
- Queue start can fail with a CPF permission fault on the write-pointer page (seen on other
  gfx11.0 parts too): the process exits 3 before any dispatch and is restarted (`Restart=on-failure`).
- On this APU the GPU is power- and bandwidth-shared with the CPU: expect memory-bandwidth-bound
  decode near the platform's real GTT/LPDDR bandwidth, not Navi-31 numbers. Hot buffers staying
  in GTT are CPU-snooped; the `#114` VRAM-kernargs placement becomes the same pages.
- `tests/p1/build.sh` assembles the P1 kernels for gfx1103; `hsa_ref` retags a gfx1100-built
  ELF (0x41 -> 0x44) only when fed a foreign blob.
