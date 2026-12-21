# Live Kernel Hot-Swap (RFC-001, first deliverable)

Plasm can replace a GPU kernel while the process and the compute queue stay up: no restart, no
re-initialization, no edited command packet. The mechanism is pure assembly (x86-64 NASM on the
host, AMDGPU assembly on the GPU) and is implemented for the Radeon AI PRO R9700 (`gfx1201`) on both
runtimes, Linux `/dev/kfd` and bare-metal UEFI. Its contract is target-agnostic from day one: the
bundle format, the slot tables and the backend interface carry all eight Plasm targets.

This is the registry and swap mechanism of [RFC-001](SELF_EVOLUTION_RFC.md) section 3, plus the
static gate (Gate 1) of section 5. The assemblers, the dry-run, parity and benchmark gates, and the
CPU-kernel swap of the RFC are not part of this deliverable.

> **Verification status.** Everything below is built and tested on a CPU-only machine: unit tests of
> the core, the static tools against `llvm-mc` for all eight targets, and the real host code of both
> runtimes executed against a pessimistic device model. The hardware test is written and builds; it
> has **not yet been run on an R9700**. See [Running on an R9700](#running-on-an-r9700).

## The contract

### Kernel bundle (ABI 1)

A kernel is one immutable, self-describing object. `hotswap/kbundle.inc` is the definition;
`toolchain/verify/kbundle.py` packs, checks and prints bundles.

| Bytes | Content |
|---|---|
| `0x000..0x03F` | The target's 64-byte HSA kernel descriptor, unchanged: LDS size, scratch size, kernarg size, entry offset (always 256), `COMPUTE_PGM_RSRC3`, `RSRC1`, `RSRC2`, kernel code properties |
| `0x040..0x0FF` | Bundle header: magic `PLKB`, ABI, target, wave size, queue kind, flags, generation, slot, contract id, sizes, copies of RSRC1 / RSRC2 (static LDS folded in) / RSRC3, register counts, LDS (static and largest dynamic), scratch, kernarg bytes, launch shape (workgroup size, grid rule), barrier class, guard size, assembler / rule-set / source identities, name, CRC-32C of the whole bundle |
| `0x100..` | Machine code |

Bytes 64..255 are zero padding in today's kernel blobs and every runtime ignores them, so a bundle is
also a valid legacy blob: **the address of a bundle is a kernel descriptor address** for `kfd_enqueue`
(PM4 targets) and for an AQL packet's `kernel_object` (AQL targets). Code, RSRC1, RSRC2, RSRC3, LDS,
workgroup size and generation therefore always travel together and are published by one pointer.

Flags: `GOLDEN` (reviewed baseline of a slot, generation 0), `CANDIDATE` (evolved image, generation
> 0), `VERIFIED` (receipt of the static gate, with the identity of the rule set), `NONCANONICAL`
(goldens only; see [Static gate](#static-gate-gate-1)).

### Targets

One 64-byte row per target (`kb_targets`, emitted by `KB_TARGET_TABLE`; mirrored in `kbundle.py` and
cross-checked against `llvm-mc` output for every target by `test_kbundle.py`):

| Target | Wave | Queue | VGPR granule | RSRC3 | Host flush | `s_endpgm` |
|---|---|---|---|---|---|---|
| `gfx1201` (R9700) | 32 | PM4 | 8 | instruction prefetch, mask `0xFF0` | HDP | `0xBFB00000` |
| `gfx1250` | 32 | AQL | 16 | instruction prefetch, mask `0xFF0` | HDP | `0xBFB00000` |
| `gfx1151` | 32 | PM4 | 8 | instruction prefetch, mask `0x3F0` | none (unified memory) | `0xBFB00000` |
| `gfx1100` | 32 | PM4 | 8 | instruction prefetch, mask `0x3F0` | HDP | `0xBFB00000` |
| `gfx1030` | 32 | PM4 | 8 | must be zero | HDP | `0xBF810000` |
| `gfx950` | 64 | AQL | 8 (SGPR 8) | accumulation offset, mask `0x3F` | HDP | `0xBF810000` |
| `gfx942` | 64 | AQL | 8 (SGPR 8) | accumulation offset, mask `0x3F` | HDP | `0xBF810000` |
| `gfx90a` | 64 | AQL | 8 (SGPR 8) | accumulation offset, mask `0x3F` | HDP | `0xBF810000` |

The row also holds the KFD `gfx_target_version`, register and LDS limits, the RSRC1 register-count
bits, the RSRC2 LDS field, the required kernel code properties and the RSRC3 value a legacy runtime
programs once at init.

### Slots and epochs

`hotswap/hotswap.inc` and `hotswap/hotswap_core.asm`. All state lives in a caller-provided context;
the core has no writable static data, makes no system call and needs no relocation.

- **Launch record** (64 bytes): bundle address, generation, RSRC1/2/3, LDS, workgroup size, grid
  rule, barrier class, wave size, kernarg size, CRC. Everything a dispatch needs.
- **Epoch table**: `HS_SLOT_CAP` launch records. The default is **256 slots**; the build refuses
  fewer than 128 and is tested at 512. The engines use up to 86 slots today.
- **`HSX_ACTIVE`**: the one mutable word of the data plane, a pointer to the published epoch table.
  A dispatch loads it once and takes everything from that table.
- Three tables per context: the **golden table** (written by `hs_seal`, never again) and an A/B
  pair. A commit builds the complete next table in the spare buffer and publishes it.
- The control plane (slot registry, staging-cell records, counters) is separate and is never read by
  a dispatch.

### Life cycle

```
hs_init          set up the tables and the two code regions (golden region, staging arena)
hs_golden        validate and install the reviewed baseline image of a slot
hs_seal          goldens become immutable; epoch 1 is published
hs_stage         validate a candidate, copy it into a fresh staging cell, fill the guard with
                 s_endpgm, flush host writes, read the image back and compare. Publishes nothing.
hs_commit        the swap (below)
hs_rollback      publish the golden image of one slot again (same sequence as a commit)
hs_rollback_all  publish the golden table: one store, no copy, no wait on the GPU;
                 then drain and invalidate the caches
hs_release       give a staged or retired cell back
hs_enqueue       dispatch a slot through the published epoch;  hs_sync  wait for the queue
```

`hs_commit`, in this order; a failure at any step leaves the published epoch untouched:

1. **flush writes**: host writes to code memory are visible to the GPU (HDP flush). The image
   itself was already flushed and read back by `hs_stage`.
2. **drain**: every queued dispatch has retired (backend fence).
3. **invalidate**: host-side caches keyed on a code object are dropped.
4. **flush icache**: system-scope instruction and L2 invalidate, fenced.
5. **build**: spare table := published table with the slot's launch record replaced.
6. **rebind** (optional): a backend that bakes command streams records new ones for the new table.
7. **publish**: `sfence`, then `xchg [HSX_ACTIVE], spare`, one atomic 64-bit store.

A retired image stays resident until it is released, so switching back to it is a pointer-only
commit. Staging cells are handed out next-fit, so an address is reused as late as possible; address
reuse is still safe because of step 4.

`hs_stage` refuses, without side effects on the published epoch: a wrong magic, ABI, target, wave
size or queue kind; inconsistent sizes; a CRC mismatch; a header that disagrees with its descriptor;
an RSRC3 outside the target's mask; more registers than RSRC1 allocates or the target has; LDS or
launch shape out of range; a candidate with generation 0, with the `GOLDEN` or `NONCANONICAL` flag,
without the static-gate receipt (policy `HS_POL_REQUIRE_VERIFIED`), with another contract or kernarg
size than the slot's golden, or with RSRC1/RSRC2 bits that are not register counts or the LDS size
(privilege, debug, float mode, user SGPRs and so on are pinned to the golden).

### Backend

A runtime plugs in with one descriptor (`HSB_*`): identity, capabilities and eight operations, stored
as offsets relative to the descriptor so that the position-independent UEFI image needs no
relocation.

| Operation | Meaning |
|---|---|
| `flush_writes` | host writes to code memory are visible to the GPU (HDP flush where a BAR is involved) |
| `drain` | everything queued has retired |
| `invalidate` | drop host-side caches keyed on a code object |
| `flush_icache` | system-scope instruction/L2 invalidate, completed |
| `rebind` (optional) | re-record baked command streams for a new epoch table |
| `enqueue` | dispatch one launch record |
| `sync` | kick and wait |
| `protect` (optional) | set GPU access rights of a region: read + execute, or read + write |

Capabilities: `RSRC3` (RSRC3 is taken from each image; without it a PM4 backend only accepts images
whose RSRC3 equals the value programmed at init), `HDP`, `CODE_RO`.

**PM4 targets** program `COMPUTE_PGM_LO/HI` and `RSRC1/2/3` from the launch record. **AQL targets**
put the bundle address in `kernel_object`; the command processor reads the same descriptor. Neither
edits a packet that was already queued: `drain` comes first and new packets are written for the new
epoch.

## What the mechanism fixes

| Defect found in the RFC evaluations | Fix | Proved by |
|---|---|---|
| Code address, RSRC1 and RSRC2 updated as three fields; RSRC3 missing | One immutable bundle and one launch record per image; RSRC3 is part of both | core unit test; `rewrite` scenario |
| Registry of 64 slots (DFlash2 uses 84 to 86, bare metal 69 to 70 ids) | 256 slots by default, at least 128 enforced | tests run slots 0, 85 and the last slot; 512-slot build |
| Swap that patches live PM4 packets | Epoch tables published by one `xchg` at a drained boundary; no queued packet is touched | device model compares every queued packet at execution with what was written |
| `kfd_enqueue` kept `(descriptor address, LDS)` across `kfd_sync` and reused stale `COMPUTE_PGM_*` | `kfd_sync` and `kfd_pgm_cache_reset` drop the cache; RSRC3 is written with RSRC1/2 on every program change | `rewrite` scenario (the unfixed runtime runs the new code with the old RSRC1 there) |
| No HDP flush on the gfx1201 Linux runtime | `kfd_hdp_flush` through the KFD MMIO remap page; `hs_stage` flushes and reads back | `control/no-hdp-flush` must fail |
| No instruction-cache invalidate after a code change | `kfd_cache_flush` / `amd_hs_flush_icache`: fenced system-scope `ACQUIRE_MEM` before every publication | `control/no-icache-invalidate` must fail |
| `amdgpu.py` accepted undecodable words (`.long`) on gfx1201, gfx1250 and gfx950 | Fatal on every target; see below | `test_amdgpu_verify.py` |
| Bare metal: code, weights and scratch in one writable mapping | Code regions are mapped without GPU write permission, data without execute permission; rollback is one store | bare-metal model: GPU cannot write code or execute data |

## gfx1201 backends

### Linux `/dev/kfd` (`arch/gfx1201/runtime/kfd_hotswap.asm`)

`kfd_hs_open` allocates the golden region and the staging arena and calls `hs_init`. Code regions are
requested without `KFD_IOC_ALLOC_MEM_FLAGS_WRITABLE`, so the GPU page tables map them read + execute
only; kernels that refuse such an allocation fall back to a writable mapping and report it
(`KHO_CODE_RO = 0`). Placement is system memory (`KHO_GTT`) or CPU-visible VRAM (`KHO_VRAM`, only
with the HDP flush page mapped).

Changes to the runtime itself (`kfd.asm`), which also benefit the existing engines:

- `kfd_enqueue` writes `COMPUTE_PGM_RSRC3` from the descriptor together with `PGM_LO/HI` and
  `RSRC1/2`. Existing kernels keep their value: their descriptors hold `0x10`, which is what the
  runtime used to program once at init.
- `kfd_sync` forgets the cached program state; `kfd_pgm_cache_reset` does the same on request.
- `kfd_cache_flush`: `ACQUIRE_MEM` with system scope (GLI, GL2, GLV, GLK invalidate), fenced.
- `kfd_hdp_flush`: host-data-path flush through the MMIO remap page (`kfd_hdp_ptr`; absent on old
  kernels, where the call is a no-op). The register is written and not read back, as in the Linux
  driver, which dropped that read because it faults on some platforms; `mfence` orders the write.
- On GPUs whose BAR covers all of VRAM, `kfd_init` waits for the render-node VM to be idle (GEM VA
  map/unmap with a sync object) before it hands the VM to KFD. Without this the first queue start
  can stall on such systems.
- With `-DKFD_SIM` every system call goes to `kfd_sim_syscall` (CPU-only tests). A normal build
  contains the plain `syscall` instructions.

### Bare-metal UEFI (`baremetal/drivers/amd_gfx12/amd_hotswap.inc`)

The same core is `%include`d into the flat image. The backend writes fresh PM4 for every dispatch
from the launch record, fences with `RELEASE_MEM`, flushes the HDP after host writes, and implements
`protect` by editing the GPU page-table entries of the compute VM (write bit cleared for the code
regions, execute bit cleared for data), followed by a full TLB invalidate of the VM. Image
`BOOTX64_HOTSWAP.EFI` (`-DHOTSWAP_TEST`) runs the end-to-end test after the M2 bring-up.

## Static gate (Gate 1)

`toolchain/verify/amdgpu.py` (all kernels, all targets):

- A word that `llvm-objdump` cannot decode (`.long`, `.byte`, `<unknown>`) is fatal on every target.
- A stream without `s_endpgm` is fatal on every target.
- A small, named list of encodings that are valid on the hardware but not canonical for the
  assembler (unused VOP3/VOP3P source fields on gfx1201 and gfx1250, a gfx1250 tensor-load fill
  pattern) is canonicalized in a private copy, which must then decode completely; each use is
  reported as `VERIFY NOTE`. All existing kernels pass unchanged.
- `--strict` accepts none of these and requires the stream to end with `s_endpgm`.

`toolchain/verify/kbundle.py check` (hot-swappable bundles) adds: strict decode for candidates; the
last instruction is `s_endpgm`; no instruction from the forbidden list; no write to a trap-handler
register; every branch target is an instruction inside the image; registers within the declared
counts and those within the RSRC1 allocation; LDS instructions only with an LDS allocation and
within it for constant offsets; header, descriptor and target row consistent; CRC. A passing bundle
gets the `VERIFIED` flag and the identity of the rule set, which the loader can require.

Limits, stated plainly: the gate does not prove memory safety of computed addresses and does not
check `s_wait_*` hazards. Containment of a wrong candidate rests on the page permissions above and on
the dry-run gate of the RFC (scratch-only buffers, bounded fence, queue reset), which is future work.
A drain that times out makes `hs_commit` return `HS_E_DRAIN` with nothing published; recovering the
queue is outside this deliverable.

## Adding a target

1. The row in `KB_TARGET_TABLE` and in `kbundle.py` already exists for all eight targets; adjust it
   only if `test_kbundle.py` disagrees with the assembler.
2. Write a backend descriptor: the six mandatory operations (`flush_writes`, `drain`, `invalidate`,
   `flush_icache`, `enqueue`, `sync`) on top of the runtime's allocate, enqueue and sync and the
   target's cache invalidate. AQL runtimes pass the bundle address as `kernel_object`.
3. Allocate the two code regions without GPU write permission where the driver allows it and call
   `hs_init`.
4. Build `hotswap/tests/hs_e2e.inc` with three bundles for the target and a small platform file
   (console, clock, `ht_open`). The test body is shared.

Only the gfx1201 backends exist today. For the other seven targets the bundle format, the validator
and the tools are tested (`test_kbundle.py`, `test_hotswap_core.py`); their backends and hardware
runs are open.

## Building and testing

Tools: NASM 3.0 or newer, `llvm-mc` and `llvm-objdump` with AMDGPU support (`LLVM=/opt/rocm/llvm/bin`
by default), a linker and `readelf` (binutils, or `LD=$(LLVM)/ld.lld READELF=$(LLVM)/llvm-readelf`),
`python3` 3.10 or newer (standard library only).

CPU-only (no GPU needed):

```sh
python3 toolchain/verify/tests/test_amdgpu_verify.py     # verifier, 8 targets
python3 toolchain/verify/tests/test_kbundle.py           # bundle tool against llvm-mc, 8 targets
python3 hotswap/tests/test_hotswap_core.py               # core: life cycle, 44 planted violations
make -C arch/gfx1201/tests/hotswap all verify            # test binary + bundles, static checks
make -C arch/gfx1201/tests/hotswap test                  # Linux runtime against the device model
make -C baremetal hotswap-efi                            # BOOTX64_HOTSWAP.EFI
make -C baremetal test-hotswap                           # bare-metal runtime against the device model
```

`make test-cpu` runs all of them; `make verify` includes the builds and static checks.

The device model (`hotswap/tests/gfx12_model.py`) executes the PM4 stream and interprets the kernels.
It is deliberately pessimistic: an instruction cache that keeps old code until it is invalidated, a
host data path that hides BAR writes until it is flushed, register and LDS allocation taken from the
programmed RSRC1/RSRC2, page permissions, a TLB that keeps translations until a full invalidate, and
a check that no queued packet changed. The suites contain negative controls that must fail in the
expected way: invalidate removed, HDP flush removed, no memory for a code region (a failed run, not
a skipped placement), and a queue that stops answering (the run ends at the first fence timeout).

### Running on an R9700

Linux, on a node with an R9700 and access to `/dev/kfd` and the render node:

```sh
make -C arch/gfx1201/tests/hotswap all verify
./arch/gfx1201/tests/hotswap/build/kfd_hotswap_test          # 200 swaps per placement
./arch/gfx1201/tests/hotswap/build/kfd_hotswap_test 2000     # longer swap loop
./arch/gfx1201/tests/hotswap/build/kfd_hotswap_test 200 rw   # GPU-writable code regions
```

The binary is static, has no libc and embeds its three bundles, so it can also be built elsewhere and
copied to the node. It selects the GPU like the other gfx1201 programs: the first gfx1201 node of the
KFD topology, or the node named by `PLASM_KFD_NODE=<n>` (with `PLASM_RENDER_NODE=<path>` to override
its render node). It runs the whole sequence once with the code in system memory and once in
CPU-visible VRAM, prints one `PASS`/`FAIL` line per check, the swap latencies, and ends with

```
*** HOTSWAP-GFX1201 PASS: live hot-swap gen0 -> gen1 -> gen2 -> golden verified, placements run: N ***
```

Exit status: 0 pass, 1 a check failed, 2 the device could not be opened.

The VRAM placement is skipped with a `SKIP` line only where it cannot exist: on a GPU whose BAR does
not cover VRAM (KFD refuses CPU-visible VRAM there) or on a kernel without the HDP flush page; the
pass line then says `placements run: 1`. Any other failure to set a placement up is a failed run. If
a fence times out, the placement ends at once with an `ABORT` line instead of waiting for the same
timeout in every remaining step.

The three kernels (`arch/gfx1201/tests/hotswap/k_hs_gen*.s`) share one kernarg contract and differ in
everything else:

| Generation | Computation | Workgroup | VGPRs | LDS | RSRC1 / RSRC2 / RSRC3 |
|---|---|---|---|---|---|
| 0 (golden) | `out[i] = 3*i + base` | 256 | 4 | none | `0xE00F0000` / `0x84` / `0x10` |
| 1 | LDS mirror within the workgroup, uses `v40..v47` | 64 | 48 | 256 B + barrier | `0xE00F0005` / `0x8084` / `0x20` |
| 2 | four elements per thread, LDS at offsets 3584..4095 | 128 | 24 | 4096 B + barrier | `0xE00F0002` / `0x40084` / `0x30` |

Generation 1 run with generation 0's RSRC1 would use unallocated registers, and without its LDS
allocation would have no LDS; the reverse mismatches produce wrong launch shapes. A stale cache of
any kind therefore shows up as a wrong output, not as a silent pass.

Bare metal (UEFI, GPU passed through to a VM or booted directly):

```sh
make -C baremetal hotswap-efi
cd baremetal && python3 tests/boot_vfio_amd.py --efi build/BOOTX64_HOTSWAP.EFI shutdown
```

The image prints the same check lines on the console and ends with
`*** HOTSWAP-GFX1201 BARE-METAL PASS: live hot-swap gen0 -> gen1 -> gen2 -> golden verified ***`.
