; ============================================================================
; hotswap/hotswap.inc - live kernel hot-swap: slot table, epochs, backend contract
;
; Pure x86-64 NASM, no libc, no C. The same core (hotswap/hotswap_core.asm) runs
; in the zero-libc Linux /dev/kfd engines and in the bare-metal UEFI image; a
; runtime plugs in through a backend descriptor (HSB_*): six operations plus two
; optional ones.
;
; Data plane (what a dispatch reads; immutable once published)
;   bundle        one immutable code object (hotswap/kbundle.inc) in a cell of its own
;   epoch table   HS_SLOT_CAP launch records (HSE_*), one per kernel slot
;   HSX_ACTIVE    the ONE mutable word: pointer to the current epoch table
;
; Control plane (single thread, never read by a dispatch)
;   registry      per slot: golden image, contract, counters
;   cells         staging arena bookkeeping + the prepared launch record of each image
;
; A swap publishes a complete new epoch table with one atomic 64-bit store, at a
; drained batch boundary. A dispatch loads HSX_ACTIVE once and takes everything
; (code address, RSRC1/2/3, LDS, launch shape) from that table, so it can never
; pair new code with old resources. No queued PM4 or AQL packet is ever edited.
;
; Life cycle
;   hs_init          set up the tables and the two code regions
;   hs_golden        install the reviewed baseline image of a slot      (before hs_seal)
;   hs_seal          make the goldens immutable and publish epoch 1
;   hs_stage         validate + copy a candidate into a fresh cell      (nothing published)
;   hs_commit        drain, invalidate caches, publish                  (the swap)
;   hs_rollback      publish the golden image of one slot again
;   hs_rollback_all  publish the golden table itself: one store, no copy, no wait;
;                    then drain and invalidate the caches
;   hs_release       give a staged or retired cell back
;   hs_enqueue       dispatch a slot through the published epoch
;
; Commit sequence (hs_commit), in order; any failure leaves the published epoch
; untouched:
;   1. flush writes   host writes to code memory are visible to the GPU (HDP)
;   2. drain          every queued dispatch has retired (backend fence)
;   3. invalidate     host-side caches keyed on a code object are dropped
;   4. flush icache   system-scope instruction/L2 invalidate, completed
;   5. build          spare table := published table with the slot's record replaced
;   6. rebind         backend re-records baked streams for the new table (optional)
;   7. publish        sfence; xchg [HSX_ACTIVE], spare
; The image itself was written, flushed to the GPU and read back by hs_stage before.
; ============================================================================

%ifndef PLASM_HOTSWAP_INC
%define PLASM_HOTSWAP_INC

%include "kbundle.inc"

; --- capacities (build parameters) ---------------------------------------------
%ifndef HS_SLOT_CAP
%define HS_SLOT_CAP         256             ; kernel slots per epoch table
%endif
%ifndef HS_CELL_CAP
%define HS_CELL_CAP         256             ; staging cells (resident candidate images)
%endif
%if HS_SLOT_CAP < 128
%error "hotswap.inc: HS_SLOT_CAP must be at least 128 (the engines use up to 86 slots today)"
%endif
%if HS_CELL_CAP < 4
%error "hotswap.inc: HS_CELL_CAP must be at least 4"
%endif

; --- status codes: 0 = ok, negative = refused (nothing was published) ------------
%define HS_OK               0
%define HS_E_ARG            -1              ; bad argument or configuration
%define HS_E_STATE          -2              ; wrong life-cycle state for this call
%define HS_E_SLOT           -3              ; slot out of range, empty, taken, or image built for another slot
%define HS_E_NOSPACE        -4              ; golden region or staging arena is full
%define HS_E_TOOBIG         -5              ; image + guard does not fit a staging cell
%define HS_E_SIZE           -6              ; size fields are inconsistent
%define HS_E_MAGIC          -7              ; not a kernel bundle
%define HS_E_ABI            -8              ; unsupported bundle ABI version
%define HS_E_TARGET         -9              ; built for another GPU target, wave size or queue kind
%define HS_E_FLAGS          -10             ; golden/candidate flags do not fit the call, or reserved bits set
%define HS_E_UNVERIFIED     -11             ; no static-gate receipt (or from another rule set)
%define HS_E_GENERATION     -12             ; generation 0 is the golden and only the golden
%define HS_E_DESC           -13             ; header and kernel descriptor disagree
%define HS_E_RSRC3          -14             ; RSRC3 not valid for the target or not programmable by the backend
%define HS_E_REGS           -15             ; declares more registers than RSRC1 allocates or the target has
%define HS_E_LDS            -16             ; LDS size out of range
%define HS_E_LAUNCH         -17             ; launch record out of range
%define HS_E_CRC            -18             ; image checksum mismatch
%define HS_E_CONTRACT       -19             ; candidate has another kernarg/effect contract than the slot
%define HS_E_PINNED         -20             ; candidate changes RSRC bits that are pinned to the golden
%define HS_E_READBACK       -21             ; image in GPU-visible memory differs from the source
%define HS_E_BADIMAGE       -22             ; not a resident image of this slot
%define HS_E_DRAIN          -23             ; queue did not drain
%define HS_E_ICACHE         -24             ; cache invalidate did not complete
%define HS_E_REBIND         -25             ; backend could not re-record its baked streams
%define HS_E_EMPTY          -26             ; slot has no image
%define HS_E_BUSY           -27             ; image is published
%define HS_E_BACKEND        -28             ; backend operation failed

; --- life-cycle states ------------------------------------------------------------
%define HS_ST_NONE          0
%define HS_ST_INIT          1               ; goldens may be registered
%define HS_ST_LIVE          2               ; sealed: goldens immutable, epochs published

; --- policy bits (HSI_POLICY) -------------------------------------------------------
%define HS_POL_REQUIRE_VERIFIED 0x1         ; refuse images without the static-gate receipt

; --- barrier classes of a dispatch (same values as kfd_enqueue's barrier_flag) ---------
%define HS_BAR_NONE         0
%define HS_BAR_AGENT        1
%define HS_BAR_SYSTEM       2
%define HS_BAR_DEFAULT      -1              ; use the class recorded in the image

; --- GPU access rights for HSB_PROTECT ------------------------------------------------
%define HS_PROT_RX          1               ; read + execute (code: golden region, staging arena)
%define HS_PROT_RW          2               ; read + write, no execute (kernargs, outputs, scratch)

; --- launch record: one per slot per epoch table (64 bytes, immutable once published) --
%define HSE_BUNDLE_VA       0x00            ; u64 GPU address of the bundle == its kernel descriptor; 0 = empty
%define HSE_GENERATION      0x08            ; u64
%define HSE_RSRC1           0x10            ; u32
%define HSE_RSRC2           0x14            ; u32 static LDS folded in
%define HSE_RSRC3           0x18            ; u32
%define HSE_LDS_BYTES       0x1C            ; u32 static LDS bytes
%define HSE_WG_SIZE         0x20            ; u32 threads per workgroup
%define HSE_GRID_MUL        0x24            ; u32
%define HSE_GRID_SHR        0x28            ; u32
%define HSE_BARRIER         0x2C            ; u8  default barrier class
%define HSE_WAVE            0x2D            ; u8  wave size
%define HSE_FLAGS           0x2E            ; u16 KB_F_*
%define HSE_KERNARG_BYTES   0x30            ; u32
%define HSE_CRC             0x34            ; u32 image checksum
%define HSE_CELL            0x38            ; u32 staging cell, HS_CELL_GOLDEN for a golden image
%define HSE_LDS_DYN_MAX     0x3C            ; u32
%define HSE_BYTES           64
%define HSE_SHIFT           6
%define HS_CELL_GOLDEN      0xFFFFFFFF

; --- epoch table ----------------------------------------------------------------------
%define HST_EPOCH           0x00            ; u64 id of this snapshot (0 = the golden table)
%define HST_NSLOTS          0x08            ; u32
%define HST_FLAGS           0x0C            ; u32 HST_F_*
%define HST_BAKED           0x10            ; u64 backend cookie for the baked streams of this epoch
%define HST_ENTRIES         0x40            ; HS_SLOT_CAP x HSE_BYTES
%define HST_BYTES           (HST_ENTRIES + HS_SLOT_CAP * HSE_BYTES)
%define HST_F_GOLDEN        0x1

; --- registry entry (control plane, 32 bytes per slot) -----------------------------------
%define HSR_GOLDEN_VA       0x00            ; u64 0 = slot not registered
%define HSR_CONTRACT        0x08            ; u32
%define HSR_ACTIVE_CELL     0x0C            ; u32 published staging cell, HS_CELL_GOLDEN = the golden
%define HSR_COMMITS         0x10            ; u32
%define HSR_ROLLBACKS       0x14            ; u32
%define HSR_STAGES          0x18            ; u32
%define HSR_REJECTS         0x1C            ; u32
%define HSR_BYTES           32
%define HSR_SHIFT           5

; --- staging cell record (control plane, 128 bytes per cell) -----------------------------
%define HSC_STATE           0x00            ; u32 HSC_*
%define HSC_SLOT            0x04            ; u32
%define HSC_SERIAL          0x08            ; u64 stage counter value when the image was written
%define HSC_ENTRY           0x40            ; prepared launch record (HSE_BYTES)
%define HSC_BYTES           128
%define HSC_SHIFT           7
%define HSC_FREE            0
%define HSC_STAGED          1               ; written and verified, never published
%define HSC_ACTIVE          2               ; published in the current epoch
%define HSC_RETIRED         3               ; was published; still resident (pointer-only re-commit)

; --- context (caller-provided, HSX_BYTES, any content: hs_init clears it) -----------------
%define HSX_ACTIVE          0x000           ; u64 -> published epoch table (the atomically swapped word)
%define HSX_STATE           0x040           ; u32 HS_ST_*
%define HSX_NSLOTS          0x044           ; u32
%define HSX_BACKEND         0x048           ; u64 -> backend descriptor (HSB_*)
%define HSX_BCTX            0x050           ; u64 backend context
%define HSX_TARGET          0x058           ; u64 -> kb_targets row
%define HSX_EPOCH_SEQ       0x060           ; u64 id of the published epoch
%define HSX_GOLD_CPU        0x068           ; u64 golden region, CPU mapping
%define HSX_GOLD_GPU        0x070           ; u64 golden region, GPU address
%define HSX_GOLD_BYTES      0x078           ; u64
%define HSX_GOLD_USED       0x080           ; u64
%define HSX_STAGE_CPU       0x088           ; u64 staging arena, CPU mapping
%define HSX_STAGE_GPU       0x090           ; u64 staging arena, GPU address
%define HSX_CELL_BYTES      0x098           ; u64
%define HSX_NCELLS          0x0A0           ; u32
%define HSX_NEXT_CELL       0x0A4           ; u32 next-fit cursor: an address is reused as late as possible
%define HSX_POLICY          0x0A8           ; u32 HS_POL_*
%define HSX_VERIFIER_HASH   0x0B0           ; u64 required rule-set identity, 0 = any
%define HSX_SPARE           0x0B8           ; u64 -> the epoch buffer the next commit builds in
%define HSX_STAT_STAGES     0x0C0           ; u64
%define HSX_STAT_COMMITS    0x0C8           ; u64
%define HSX_STAT_ROLLBACKS  0x0D0           ; u64
%define HSX_STAT_REJECTS    0x0D8           ; u64
%define HSX_LAST_STAGE_TSC  0x0E0           ; u64 TSC ticks spent in the last hs_stage
%define HSX_LAST_SWAP_TSC   0x0E8           ; u64 TSC ticks spent in the last hs_commit / hs_rollback*
%define HSX_REG             0x100
%define HSX_CELLS           (HSX_REG + HS_SLOT_CAP * HSR_BYTES)
%define HSX_TBL_GOLDEN      (HSX_CELLS + HS_CELL_CAP * HSC_BYTES)
%define HSX_TBL_A           (HSX_TBL_GOLDEN + HST_BYTES)
%define HSX_TBL_B           (HSX_TBL_A + HST_BYTES)
%define HSX_BYTES           (HSX_TBL_B + HST_BYTES)

; --- hs_init configuration ------------------------------------------------------------------
%define HSI_BACKEND         0x00            ; u64 -> backend descriptor
%define HSI_BCTX            0x08            ; u64 backend context (first argument of every backend operation)
%define HSI_GOLD_CPU        0x10            ; u64 golden region: CPU mapping, page aligned
%define HSI_GOLD_GPU        0x18            ; u64 golden region: GPU address, page aligned
%define HSI_GOLD_BYTES      0x20            ; u64
%define HSI_STAGE_CPU       0x28            ; u64 staging arena: CPU mapping, page aligned
%define HSI_STAGE_GPU       0x30            ; u64 staging arena: GPU address, page aligned
%define HSI_STAGE_BYTES     0x38            ; u64
%define HSI_CELL_BYTES      0x40            ; u64 bytes per staging cell (image + guard), a multiple of 4096
%define HSI_NSLOTS          0x48            ; u32 1 .. HS_SLOT_CAP
%define HSI_POLICY          0x4C            ; u32 HS_POL_*
%define HSI_VERIFIER_HASH   0x50            ; u64 required rule-set identity, 0 = any
%define HSI_BYTES           0x58

; --- backend descriptor ------------------------------------------------------------------------
; Operation fields hold the address of the routine RELATIVE TO THE DESCRIPTOR (so the table
; needs no relocation in the position-independent UEFI image); 0 = not provided, allowed only
; for the operations marked optional. Every operation takes rdi = backend context, follows the
; SysV x86-64 convention and returns rax = 0 or a negative value where a status is listed.
%define HSB_ID              0x00            ; u32 HSB_ID_*
%define HSB_CAPS            0x04            ; u32 HSB_CAP_*
%define HSB_TARGET_ID       0x08            ; u32 KB_TGT_*
%define HSB_FLUSH_WRITES    0x10            ; ()                       host writes to code memory are visible to the GPU
%define HSB_DRAIN           0x18            ; () -> status             every queued dispatch has retired
%define HSB_INVALIDATE      0x20            ; ()                       drop host-side caches keyed on a code object
%define HSB_FLUSH_ICACHE    0x28            ; () -> status             system-scope instruction/L2 invalidate, completed
%define HSB_REBIND          0x30            ; (rsi=old table, rdx=new table) -> status    optional
%define HSB_ENQUEUE         0x38            ; (rsi=&HSE, rdx=kernarg, ecx=grid_x, r8d=lds_bytes, r9d=barrier) -> status
%define HSB_SYNC            0x40            ; () -> status             kick and wait for everything queued
%define HSB_PROTECT         0x48            ; (rsi=gpu va, rdx=bytes, ecx=HS_PROT_*) -> status    optional
%define HSB_BYTES           0x50

%define HSB_CAP_RSRC3       0x1             ; COMPUTE_PGM_RSRC3 is taken from each image
%define HSB_CAP_HDP         0x2             ; HSB_FLUSH_WRITES flushes a host data path
%define HSB_CAP_CODE_RO     0x4             ; code regions are not GPU-writable

%define HSB_ID_GFX1201_KFD_PM4  0x12010001  ; Linux /dev/kfd, direct PM4 queue
%define HSB_ID_GFX1201_UEFI_PM4 0x12010002  ; bare-metal UEFI, direct MEC queue

; HSB_OP table, routine - emit one operation field of a backend descriptor.
%macro HSB_OP 2
    dq (%2) - (%1)
%endmacro

; HS_ENTRY dst, ctx, slot - dst = launch record of `slot` in the published epoch.
; One load of HSX_ACTIVE; clobbers nothing else. dst must not be the slot register.
%macro HS_ENTRY 3
    mov %1,[%2 + HSX_ACTIVE]
    lea %1,[%1 + HST_ENTRIES]
    shl %3,HSE_SHIFT
    add %1,%3
    shr %3,HSE_SHIFT
%endmacro

%endif ; PLASM_HOTSWAP_INC
