# serving/: rules

The root `AGENTS.md` also applies.

## Scope

The serving core that engines link. It holds:

- Zero-libc x86-64 NASM core: `http_epoll.asm` (TCP and epoll), `paged_kv.asm` (paged KV allocator),
  `radix_tree.asm` (prefix cache), `scheduler.asm` (continuous batching).
- Shared ABI: `serving_consts.inc` and `scheduler_consts.inc`.
- `plasm_serve.h` and `plasm_serve.c`: an optional C11 HTTP server library. It uses libc; no engine links it today.
- `openai_proxy.py`: the OpenAI-compatible proxy (tokenizer, chat template, streaming) in front of an engine.
- Tests: `test_serving_phase1.c`, `test_scheduler_evict.c`, `test_scheduler_preempt.c`, `test_http_epoll_cpu.py`,
  and `tests/test_openai_proxy_incremental.py` at the root.

Consumers today, all gfx1250: `muse_spark` links the four core objects, and `muse_spark/serving` includes both
`.inc` files. `minimax_m31` assembles `http_epoll.asm` and includes `plasm_serve.h`. The CPU tests in
`arch/gfx1250/tests/muse_spark/` link or parse serving files. No gfx950, gfx1201 or gfx1151 engine links
`serving/`.

## Facts

| Fact | Value | Where |
| --- | --- | --- |
| Zero-libc check | `make -C serving verify-zero-libc` runs `nm -u` on the four core objects. It allows only undefined symbols that start with `kv_`, `radix_`, `sched_` or `plasm_`, and prints `ZERO_LIBC_OK`. | `Makefile` |
| ABI structs | `serving_consts.inc`: `KvPool` (32 B), `RadixNode` (64 B), `RadixHashSlot` (16 B), `RadixTree` (128 B). `scheduler_consts.inc`: `AttnTileDesc` (16 B), `SchedConfig` (64 B), `SchedReq` (128 B), `SchedBatch`, `Scheduler`. Calls follow the x86-64 System V ABI. | `serving_consts.inc`, `scheduler_consts.inc` |
| C copies of the ABI | Hand-written C copies of the layouts and constants: `test_serving_phase1.c` (with `_Static_assert` sizes and offsets), `test_scheduler_evict.c`, `test_scheduler_preempt.c`, `plasm_serve.c`, `arch/gfx1250/tests/muse_spark/test_max_run_cpu.py`. Other muse_spark CPU tests read the `.inc` files directly. | those files |
| Overridable defaults | `KV_PAGE_SIZE` (16), `KV_PAGE_SHIFT` (4), `KV_SWA_WINDOW_DEFAULT` (2048) and `KV_SWA_MAX_PAGES_DEFAULT` accept `-D`. The C tests hard-code 16, 2048 and 129. | `serving_consts.inc`, `test_serving_phase1.c` |
| Geometry flag | `make SPX_TP4=1` adds `-DMS_SPX_TP4`. It raises `SCHED_MAX_BATCH_TOKS` from 2048 to 4096 and `SCHED_MAX_ATTN_TILES` from 512 to 576, and changes budget code in `scheduler.asm`. | `Makefile`, `scheduler_consts.inc` |
| Build outputs | Objects are built in place (`serving/*.o`). They do not depend on `SPX_TP4`, and `muse_spark/serving/Makefile` builds them without passing the flag. | `Makefile` |
| Settings | Serving code reads no environment variables and no files. The engine parses settings and passes them in; for example `muse_main.asm` sets `sched_max_run` from `PLASM_MAX_RUN`. | `scheduler.asm`, `arch/gfx1250/engines/muse_spark/muse_main.asm` |
| NASM versions | `http_epoll.asm` gives the same bytes with NASM 2.16 and 3.01. `test_http_epoll_cpu.py` checks the `ror ax, 8` encoding and an empty `nm -u`. | `test_http_epoll_cpu.py` |
| Proxy | `openai_proxy.py` fronts the engine (default `http://127.0.0.1:18080`). It needs `jinja2`. `orjson` is optional, with a plain `json` fallback. | `openai_proxy.py` |

## Rules

| ID | Rule |
| --- | --- |
| SERVE-1 | Keep the four core objects zero-libc. Never add a prefix to the `verify-zero-libc` allow list to let a new symbol pass. |
| SERVE-2 | Keep serving arch- and model-agnostic: no gfx names, kernel ids, model shapes or engine flags. The `MS_SPX_TP4` blocks in `scheduler.asm` and `scheduler_consts.inc` are the only engine switch today; do not add more. |
| SERVE-3 | A change to a struct, a constant or an exported function updates every C copy and parser (Facts) in the same PR. Then rebuild and test every consumer: `make verify-gfx1250` and the muse_spark CPU tests. |
| SERVE-4 | When you switch `SPX_TP4`, run `make -C serving clean` before you build. Build every object that includes `scheduler_consts.inc` with the same value. |
| SERVE-5 | Read settings in the engine, not in serving. Pass them through the init structs or a serving global. |
| SERVE-6 | Keep x86 code byte-identical between NASM 2.16 and 3.01. Where the two encode an instruction differently, use a form that both encode the same, as `http_epoll.asm` does with `ror ax, 8`. |
| SERVE-7 | Keep the plain `json` fallback of `openai_proxy.py` working. |

## Verify

No GPU needed:

```bash
make -C serving all verify-zero-libc       # what `make verify` runs
make -C serving test                       # what `make test-cpu` runs: the three C tests
python3 -m pytest serving/test_http_epoll_cpu.py tests/test_openai_proxy_incremental.py   # not in make
make verify-gfx1250                        # consumers
python3 -m pytest arch/gfx1250/tests/muse_spark   # consumer CPU tests; the four-GPU tests skip
make -C arch/gfx1250/engines/muse_spark/serving test-preempt
```

`test_http_epoll_cpu.py` skips without `nasm` and `gcc`. The proxy test needs `jinja2`.
