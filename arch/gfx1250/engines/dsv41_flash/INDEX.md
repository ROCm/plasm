# Flash index scoring and selection

Each H32 workgroup scores up to six query rows against 64 keys. Selection keeps logical positions in ascending order. The final stage can translate these positions to physical attention rows.

## Build and check

Use this directory. Set NASM to a path if it is absent from PATH. Set CO2PLASM to the integration copy of arch/gfx1250/tools/co2plasm.py when it is outside the tree. Both checks run on a CPU with LLVM's gfx1250 backend, NASM, C/C++ compilers and NumPy. The selection simulator uses Linux ucontext.

```sh
make -f Index.mk index-check select-check
```

| Kernel | Workgroup | Input per workgroup | Kernarg | LDS | Scratch |
|---|---:|---|---:|---:|---:|
| k_dsv41_index_h32 | 32 | 64 keys × 1–6 rows | 16 B | 0 | 0 |
| k_dsv41_select | 256 | up to 8192 scores | 16 B | 8232 B | 0 |

LLVM generates both native gfx1250 descriptors. For H32 the wrapper places code at byte 256, resolving the kernel entry offset. Selection uses co2plasm with byte comparison. Both use wave32 and a one-dimensional grid. Group x selects a record with its high bits and a tile with its low bits. Let shift be ceil(log2(max(1, largest tile count))) and mask be (1 << shift) - 1. The number of groups is record_count << shift. Padded groups exit without accessing the next record. All input records must be live and immutable until completion.

## Scores

Use dsv41_index.h. Each logical page holds 16 tokens. In layers 2, 8 and 14, an index page has eight compressed rows. In layer 20 it has sixteen. Layers 24, 28, 32 and 36 reuse owner 20. A physical group holds eight keys, with 512 data bytes and 32 scale bytes in independent planes. Keep their page refs until every dependent read completes. Initialize any unreadable tail of the last live group to zero data and scales of 127. Duplicate a valid group for unused descriptor slots. All scales must be finite. A 0xff scale is outside this path.

Each record covers keys shared by all its rows. Use a separate record for each query with a different candidate list. Query data shape is [rows,32,64] packed E2M1, low nibble first. UE8M0 scales have shape [rows,32,4] in natural order. Weights are signed FP32 values with the 1/64 factor already applied. Set each row end to floor((absolute_token_position+1)/ratio). Include new live keys in the map before scoring. Set n_blocks to the number of live eight-key groups. For dense requests the blocks pointer is zero. For candidate requests it points to ascending logical block IDs padded to eight. The absolute IDs control the causal mask even for compacted scores.

Align rows to 16 bytes and allocate 64 float scores per tile. If maxima is nonzero, allocate eight more floats per tile in that separate array. H32 writes the maximum after masking each group of eight. A fully hidden group gives negative infinity. Set maxima to zero outside layer 20. All strides in the score record are bytes. There is no write for an empty record.

## Ordered selection

Use dsv41_select.h. Each input row has n live finite scores, aligned to 16 bytes and padded to a multiple of four floats. The selected IDs are ascending. Ties go to lower logical positions. Both signs of zero have the same rank. All output arrays have tiles times k elements, even for a short final tile. Allocate at least one tile for n=0. The ID tail is -1. Use separate input and output arrays for each stage.

1. For a dense row use n = row_end, k = 512, flags = 0 and ids = null. The first stage returns compressed positions. The top-512 for layer 20 uses the actual scores.
2. For layer 20 candidate blocks, use a separate row with scores = maxima, n = ceil(row_end/8), k = 2048, flags = DSV41_SELECT_BLOCKS and ids = null. The first stage pins the newest nonempty block. Only the final stage sets mapped_out and pids. That stage returns both ascending block IDs and the physical groups to feed H32. When the row is empty, skip reindex scoring entirely.
3. For reindexing use k = 512, flags = DSV41_SELECT_LIFT and ids = the candidate block list. The last selected block is always the newest. The live score count is 8*(kept_blocks-1)+1+((row_end-1)&7) for nonempty rows. This formula requires the forced newest block. Each local winner is translated through ids before emission.
4. For every nonfinal stage also write values_out. If tiles = ceil(n/8192) exceeds one, the next stage has (tiles-1)*k + min(k,n-(tiles-1)*8192) live items. Point scores and ids to the previous outputs, reset flags to zero and keep k. Each pass is a distinct dispatch. Enforce device visibility between producers and consumers. No group waits for another group.

Every discarded item already had k better items in its own tile. It cannot enter the global top k. Preserving the input order of the survivors at every level preserves the global tie rule. Each workgroup counts the bytes of a monotone binary32 order key, most significant first. After the fourth byte only entries equal to the threshold need a tie decision. Two exclusive counts per thread determine where its strictly greater items and earliest ties belong.

## Evidence and limits

The H32 interpreter reads llvm-objdump output. It checks pointer carries, packed arithmetic, masks, data permutations, output bounds and optional block maxima. Its WMMA lane order follows the local AITER gfx1250 H32 implementation, particularly the paired half-wave reduction in pa_mqa_logits_mxfp4_gfx1250_common.cuh. It models memory completion as immediate. The CPU selection harness runs the same kernel source one workitem at a time with software barriers and lane exchanges. It compares results with NumPy through 1,048,576 inputs. Neither check proves ISA scheduling, hardware ordering, performance or numerical agreement on actual model traces. H32 uses FP32 weights and accumulation. The reference model's intermediate BF16 rounding can change selected positions.

## OPUS handoff

Use dsv41_attention_rows.h to prepare compact prefix and extend pointers in chronological order. Each run covers consecutive query positions of a single request. Supply a slice of the SWA page map that spans every touched page. A 128-token window can touch nine pages when the oldest row is inside a page. A six-row verify group can touch ten. Keep both the committed pages and any provisional pages live.

For each final top-512 task set DSV41_SELECT_PHYSICAL. Add DSV41_SELECT_RATIO2 for layers using two-token compression. Point pids to the full block table for the request and mapped_out to prefix_indices + prefix_ptr[row]. Only valid winners are written, with no padding between rows. Logical ids_out is optional here. An empty or short row can use a one-tile direct task with both scores and values_out null if n <= 512. Reindex tasks combine the PHYSICAL and LIFT flags only if they are also the first level. On subsequent levels IDs are already logical. The separate candidate block root uses mapped_out for padded physical **group** IDs and must leave PHYSICAL off. All physical row IDs and total row counts must fit signed int32. A pointer to row zero is required even for a short or empty non-null pool if the consuming kernel expects it.

The pipeline-check target runs the instruction interpreter on six queries crossing the 512 and 32,768 boundaries. It passes the resulting maxima through block selection and passes the emitted physical groups into the reindex score wave. The selection stages use the CPU simulator. It reports the effect of intermediate BF16 rounding separately from algorithmic correctness. The schedule check tracks VMEM operand reuse through both branches and enforces four intervening vector instructions before WMMA results feed dependent vector math. This is a conservative local check.

## Fused query projection

Use the query-check target with the same CO2PLASM path as select-check. The only kernel argument is the device address of an array of Dsv41IndexQuery. Dispatch 128 groups of 256 lanes per record. Each record represents 1 to 16 query tokens with 32 heads each. Give x and w 16-byte alignment and scales four-byte alignment and angles eight-byte alignment. The dense input order is contiguous per token. The weight order is the dense FP8 pack for 4096 outputs and K=1280. Supply raw UE8M0 scale bytes in logical order, one per 32 input values or 32x32 weight block. Do not pass 0xff. Inputs and intermediates must be finite and in model range.

Use the same full precision rotation table as rotation_table(positions, True) in golden_math.py. No latent permutation is applied. The kernel rounds to BF16 before and after rotating the last 64 columns. It writes packed E2M1 codes and UE8M0 scales in separate planes. Each 2048-byte data row and 128-byte scale row feeds the H32 scorer directly. Supply the independent 32-head weight projection to the scorer as usual.

The CPU check uses the actual C++ kernel with WMMA and DPP emulation. It compares every output byte and guards for 1, 6, 12 and 16 tokens with an independent NumPy dot product, rotation and packing. Dyadic operands keep reduction order out of this test. It checks software E2M1 packing at every finite BF16 input and around all seven midpoints. Device instruction behavior, reduction rounding on model data and throughput are open.

### Co-dispatch with the head weights

The query-weights target builds k_dsv41_index_iqw. Supply one pointer to an array of Dsv41IndexQW, 160 groups of 256 lanes per record. The first 128 groups produce the same output as the standalone query kernel. Groups 128 to 159 read only BF16 hidden and projection weights and produce the independent H32 weight rows. They skip 4-token tiles outside the record. Use a dispatch boundary before H32. Outputs cannot alias inputs.

Each active weight group handles four tokens and four heads, dividing K=5120 over eight waves, five BF16 WMMA steps and four 32-column partitions per step. The partition is an extra low index of both WMMA operands. Keep the 64 diagonal entries of each 16x16 matrix, reduce the waves through LDS, then reduce the four partitions by DPP within one wave. This spends extra arithmetic on unused cross-products to bound the dependent WMMA chain and avoid atomics, global partials and another launch. At M=6 the weight path has 16 active groups. It requests 1.25 MiB of input reads before cache reuse. The actual latency tradeoff needs measurement.

The query-check target tests both kernels. The combined simulation checks BF16 operands, partition mapping, final BF16 rounding and the exact factor of 1/64 for 1, 3, 6, 12, 15 and 16 rows. Invalid record sizes return without touching the data buffers.

### Index cache append

Use index-key with one kernel argument pointing to an array of Dsv41IndexKey. One 256-lane group handles one record of up to eight completed compression groups. Supply ordinary BF16 latent and weight rows aligned to 32 bytes, BF16 normalization weights, and pairs of float32 cosine and sine aligned to eight bytes. The latent comes from the compressor **after** its normalization and **before** its RoPE. The kernel rounds the projected key to BF16, applies RMSNorm with epsilon 1e-20 and rounds again. The last 64 columns rotate at the first position of the compression group. Then all 128 columns use E2M1 with four UE8M0 scales.

Each physical destination is page_id * (16 / ratio) + (origin % 16) / ratio. The caller owns the page pins, excludes incomplete compression groups and ensures all live destinations are distinct across all records. Destination IDs outside [0, capacity) suppress writes. A record with zero rows or more than eight rows performs no work. Do not consume skipped rows. Pending speculative rows need the same acceptance rules as the main latent plane. Wait for both index projections and all required key appends before scoring.

query-check covers discontiguous physical destinations, both compression ratios, one to eight rows, out-of-range skips, a zero row, guarded planes and a projection on nonzero BF16 data. The CPU simulator computes an ordinary reciprocal square root. The emitted kernel uses v_rsq_f32 and may differ near rounding boundaries.

### Guarded launch fixtures

The projection-dry target checks the real descriptors, runs the kernel source on the CPU with simulated WMMA, LDS barriers and shuffles, and compares all output planes against separately calculated scalar results. Query inputs exercise all weight blocks and all row counts 1, 6, 12 and 16. Two key records address 13 distinct rows in a 29-row pool. The register and argument fields are checked separately for the 8-byte projection argument and the 16-byte scorer and selection arguments.

projection-adapter builds a separate executable for the designated device operator. It expects the standalone Q, combined Q and weights, and key binaries in that order, followed by the explicit device flag. The build never runs it. The exact fixtures use unit-length Cartesian rotation pairs, dyadic sums and a power-of-two key RMS. Keep query-check for the additional model-style rotations and dense key projection.

## Host plan and accepted prefixes

Call dsv41_index_size to reserve storage, then dsv41_index_plan on the same ordered runs. The three phases are ratio two (layers 2, 8 and 14), source (20) and reindex (24, 28, 32, 36). Keep one full page map for each request throughout the batch. The caller owns all page pins and must give distinct write targets for provisional appends. The planner validates page ranges. Use 64-byte aligned mapped storage and the same addresses on the host and device for plan metadata. A separate device address is supported for the page map. Keep prefix and candidate arrays in distinct storage. The candidate buffer contains only rows with more than 16384 keys in input order. Reuse it unchanged for every reindex layer of this batch.

1. Call dsv41_compression_plan for an owner phase. Its emit table is in the exact order expected by the index projection. Bind the tables to the E2-4a compressor with dsv41_compression_bind. The caller supplies V, gate, normalization, full RoPE table and output planes.
2. Call dsv41_index_bind. Select the query rotation rows by input position and the key rotation rows by plan.origin, both from the same compressed RoPE table used by the main attention. Dispatch the combined query kernel and the key kernel independently as inputs become ready. Use 256 lanes per group, query_groups and key_groups from the projections. The pointer arguments are stored at &query_arg and &key_arg. A short-only batch still needs the key append.
3. After any projections finish, dispatch H32 at &score with score_groups groups of 32 lanes. Then dispatch select[0..2] in order using &select[i] and select_groups[i]. Omit every zero-group launch. A score row may have no work if all its positions fit the 512-element output. The last selection level still writes the compact physical list. Keep prefix_ptr and the prefix output for all attention consumers of this source.
4. For each ratio-two request retain dsv41_compression_accept(plan, request, committed_rows, &slot) after acceptance. This chooses the partial **slot ID**. It does not change page ownership. Publish only the accepted key count and discard speculative rows beyond it. Keep the old state and pages until all readers have completed. Every residual source has its own V and gate planes. The same slot indices apply to all three ratio-two owners.

A verifying request reserves one slot for each even position that may be the last accepted token, plus any old slot. Four slots suffice for any six-token run. Each slot takes 4096 bytes per owner per rank. With three owners that is 48 KiB per live request per rank. The old slot is never a destination. A prefill run with verify=0 can commit all or none and only saves the final partial. A page-aligned restore has no pending partial. The return value DSV41_NO_TAIL means no partial survives. The host must not recycle a slot into another request while a dispatch still references it.

The default select kernel uses 256 lanes and 8232 bytes of LDS. The optional DSV41_SELECT_WIDE build uses 512 lanes, 16456 bytes of LDS and a 16384-key tile. Link dsv41_index_plan_wide.o with that variant and compile callers with the same flag. Its reindex tree has a single level even when all 2048 candidate blocks are full. Both use the same task layout. A plan made for one tile size cannot run on the other.

Run plan-check and select-wide-check to compare the two plans against direct rankings. The planner test substitutes deterministic tied scores for H32 to isolate selection, address mapping and projection binding. compression-check needs E24A_DIR pointing to the E2-4a ABI and host reference, and tests all prefix cuts plus a two-request partial transfer. These targets only execute CPU code.
