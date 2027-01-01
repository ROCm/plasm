; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; ergo_moe_asm.inc: routed experts on the hand-written A8W4 GEMMs of tep4/asm (ERGO_MOE_ASM=1 or --moe-asm 1; see ../tep4/README.md "Serve MoE chain").
; Included at the end of ergo_batch.asm.
;
; Weights: the loader (safetensors_ergo.asm, ergo_moe_pack.inc mode 3) lays each layer's up and down W and scales into one AID-aware
;   buffer a GPU (tep4/asm/aid_pack.py cs_pack, column split: W region, then the scale region at +1 GiB; 1,140,850,688 B each, no
;   padding): 128-column block nb of every expert is homed on AID (nb >> 1) & 1, no expert permutation. The workgroups of AID a take
;   every tile over the column blocks homed on a (gen_moe_ksp.py CS=1 / gen_moe_pf.py --cs), so the two AIDs get equal work for any
;   routing. ErgoLayer.exp_up_w / exp_dn_w point at the buffers.
; Init (cb_moe_asm_init): per GPU one VRAM block (gathered X, tile counts, phase masks, probe scratch). For every W buffer the IOD
;   kernels measure the home phase of its 32 MiB chunks (drain + probe twice, classify) and swap the block halves of phase-1 chunks
;   (aid_pack packs for phase 0); ErgoLayer.exp_up_s / exp_dn_s then point at the layer's u64 masks (kernarg wphase).
;   Also: axg = 0 (a zero-fill dispatch), axgs = 0x7F, ready flags 0, slot lists -1, GEMM flags 0, epoch 1 (the first layer's is 2).
; Step: B3t quantization as today -> tiles (any router path, plain local ids, ascending) -> B5a gather (k_cb_moe_gather_x_ergo:
;   tile order, pad rows X = 0 / XS = 127, live rows a tile) -> up -> down (live rows only) -> the scatter as today (tile_shift).
;   Tiers: M < ergo_moe_asm_pf_m: ksp, 32-row tiles, 256 persistent workgroups; else the prefill port, 64-row tiles, a workgroup a
;   (tile, 256 columns), tiles past meta[0] exit.
; --moe-asm-qg 1 (default): no B3t; B5a is k_cb_moe_quant_gather_ergo (after the routing: a workgroup a token quantizes its row
;   and stores it into its tile slots; sticky pad rows: the slot list of the dispatch before says which rows to zero, so every
;   row that is not live holds the pad value; it also writes moe_pre_q4 / sc when the layer's shared expert runs in MXFP8 and
;   reads them). ksp tier: ready mode (row-ready flags = the layer epoch), the up enqueued without the barrier bit behind it;
;   each up wave checks the rows of its tile before loading them (gen_moe_ksp.py QG). Prefill tier: with the barrier, no flags.
; --moe-asm-bf 1 (default): the down enqueued without the barrier bit behind the up; it waits for the up's per-tile flags (layer
;   epoch; gen_moe_ksp.py BF / gen_moe_pf.py --bf). Both GEMM pairs write the inter scales (tile_mid_sc) in the XSL layout (the up
;   and the down are its only readers / writers). The ksp down counts live rows from tile_tok_ids (TTC: atcnt may still be in
;   the making when the up is barrier-free). 0 / 0: the separate quantization + gather and barriers, as before (same images).
;   Queue-B steps (cb_shq2_now: the shared expert on the second queue): the persistent barrier-free down would spin behind the up
;   and starve queue B, so the down keeps its barrier and the ksp up is barriered with ready = 0 (the fused kernel still writes
;   its ready flags: consecutive epochs keep the pad-row check of the next step sound). --moe-asm-shq-plain 1 (default): those
;   steps run the plain pairs ergo_asm_moe_{up,dn}_sxp / _pxp (no flags, inter scales in the plain layout, down live rows
;   from atcnt; always an up + down of one kind); 0: the barrier-free images with barriers.
;   Poll timeouts (2^18 polls) store 0xdead0000 | tile (down) / 0xdeb00000 | tile (ksp up) to the error words at
;   axflg + max_tiles * 512 (+ 4) (prefill down: + max_tiles * 256) and go on.
;   Epoch: a u32 a GPU, +1 every MoE layer (same value for the fused kernel, up and down); kept below 2^31 for the fused kernel's
;   zeroed-row flag (epoch | 2^31): at 2^31 - 1 the GEMM flags and the ready flags are zeroed on the GPU behind a barrier and the
;   epoch restarts at 2 (cb_ax_epoch_wrap; the next up / gather is enqueued with the barrier bit).
; Gather ups (cb_gx_now): the up reads the B3t output moe_pre_q4 / sc (token order) itself, row r of tile t = token
;   tile_tok_ids[BM t + r], pad rows from row CB_MAX_M (X = 0, XS = 0x7F, written once here), so no gather / fused kernel runs
;   and B3t runs beside the router as with --moe-asm-qg 0. Up barrier choice: the Gluon up's (the caller's r9d). Downs: the _sx
;   down counts live rows from tile_tok_ids (TTC) already; queue-B plain pairs take _sxpt (TTC) for _sxp (no atcnt).
;   Frozen chain (tep4/README.md "Serve MoE chain"): every ksp step (32-row tiles) on ergo_asm_moe_up_sxg (_sxpg in plain queue-B steps), ergo_moe_gx = 1;
;   steps of M <= ergo_moe_yf_max_m = 64 (below the queue-B steps) take 16-row tiles (the m16 lists of the bucket pass / fused router) on
;   ergo_asm_moe_up_sxf (flag words F[4 (tile 32 + block) + wave] in axflg, the Gluon m16 df down's) + ergo_moe_dn_m16_n128_k512_iodc
;   (the production Gluon m16 df down edited to read this down W, gen/gen_moe_iodc.py; GLOBAL_SCRATCH = axflg, PROFILE_SCRATCH = the
;   epoch; bounded poll, error word at axflg + max_tiles * 512). tile_mid_q4 / sc then hold the Gluon m16 layout (both kernels'), the
;   scatter takes tile_shift 4.
;   A QG up in ready mode needs the fused kernel's epochs of consecutive layers: after a gather-up layer the next QG layer's up is
;   barriered (ready = 0).

%define CB_AX_ROWS              36864                   ; >= max_tiles * BM at CB_MAX_M (64-row: 575 * 64 = 36800; 32-row: 1086 * 32)
%if ((((8 * CB_MAX_M + 64 * 63) >> 6) << 6) > CB_AX_ROWS) || ((((8 * CB_MAX_M + 64 * 31) >> 5) << 5) > CB_AX_ROWS)
    %error "CB_AX_ROWS below the tile rows of CB_MAX_M"
%endif
%if (((8 * CB_MAX_M + 64 * 31) >> 5) > CB_MAX_TILES) || (CB_AX_ROWS * MS_MOE_INTER > 152 * 1024 * 1024) || (CB_AX_ROWS * 4 > 256 * 1024)
    %error "tile_local_e / tile_mid_q4 / tile_tok_ids too small for the --moe-asm tiles"
%endif
%define CB_AX_XG_B              (CB_AX_ROWS * MS_HIDDEN)
%define CB_AX_XGS_B             (CB_AX_ROWS * MS_HIDDEN / 32)
%define CB_AX_TCNT_B            ((CB_MAX_TILES * 4 + 4095) & ~4095)
%define CB_AX_WPH_B             4096                    ; u64 [64][2]
%define CB_AX_LAT_B             (16 * 1024 * 16 * 4)    ; one probe latency buffer: <= 1024 pages of 2 MiB (one u64 mask: 2 GiB)
%define CB_AX_AGREE_B           (MS_N_LAYER * 2 * 256)  ; classify votes, 256 B a W buffer (kept for the log)
%define CB_AX_IOD_B             (2 * CB_AX_LAT_B + 4096 + CB_AX_AGREE_B)
%define CB_AX_RDY_B             (CB_AX_ROWS * 4)        ; u32 row-ready flags of the fused quant + gather kernel
%define CB_AX_LST1_B            (CB_MAX_M * 8 * 4)      ; one slot list: i32 [M, 8]
%define CB_AX_LST_B             (2 * CB_AX_LST1_B)
%define CB_AX_FLG_B             (CB_MAX_TILES * 512 + 4096)  ; up flags: ksp u32 [tiles][32 blocks][4 waves], prefill [tiles][16][4]; error words
%define CB_AX_BYTES             (CB_AX_XG_B + CB_AX_XGS_B + CB_AX_TCNT_B + CB_AX_WPH_B + CB_AX_IOD_B + CB_AX_RDY_B + CB_AX_LST_B + CB_AX_FLG_B)
%if (CB_AX_RDY_B % 4096) || (CB_AX_LST1_B % 4096) || (CB_AX_IOD_B % 4096) || ((CB_AX_XG_B / 16) % 256)
    %error "--moe-asm block regions must stay 4 KiB aligned"
%endif
%define CB_AX_WSR_B             (1 << 30)               ; W region (64 x N x K / 2 B, up and down alike); the WS region follows
%define CB_AX_WBUF_B            (CB_AX_WSR_B + 64 * MS_HIDDEN * MS_MOE_INTER / 32)   ; 1,140,850,688 B
%define CB_AX_NPG               ((CB_AX_WBUF_B + (1 << 21) - 1) >> 21)   ; 2 MiB pages of it (544)
%define CB_IOD_JUNK_B           (512 * 1024 * 1024)     ; drain: reads this much of the KV pool
%define CB_IOD_STRIDE           (4096 * 64)

; the four GEMM images share one kernarg layout (ksp's)
%macro AX_KA_CHECK 2
%if ERGO_ASM_MOE_%1_KA_%2 != ERGO_ASM_MOE_UP_KA_%2
    %error "--moe-asm GEMM kernarg layouts differ"
%endif
%endmacro
%macro AX_KA_CHECKS 1
    AX_KA_CHECK %1, Y
    AX_KA_CHECK %1, X
    AX_KA_CHECK %1, XS
    AX_KA_CHECK %1, W
    AX_KA_CHECK %1, TILEE
    AX_KA_CHECK %1, TILETOK
    AX_KA_CHECK %1, META
    AX_KA_CHECK %1, MAX_TILES
    AX_KA_CHECK %1, N_X_ROWS
    AX_KA_CHECK %1, WPHASE
    AX_KA_CHECK %1, G
%endmacro
    AX_KA_CHECKS UP_SX
    AX_KA_CHECKS DN_SX
    AX_KA_CHECKS UP_PX
    AX_KA_CHECKS DN_PX
    AX_KA_CHECKS UP_SXP
    AX_KA_CHECKS DN_SXP
    AX_KA_CHECKS UP_PXP
    AX_KA_CHECKS DN_PXP
%if (ERGO_ASM_MOE_DN_SX_KA_TILECNT != ERGO_ASM_MOE_DN_KA_TILECNT) || (ERGO_ASM_MOE_DN_PX_KA_TILECNT != ERGO_ASM_MOE_DN_KA_TILECNT)
    %error "--moe-asm down kernarg layouts differ"
%endif
    AX_KA_CHECKS UP_SXG
    AX_KA_CHECKS UP_SXPG
    AX_KA_CHECKS DN_SXPT
    AX_KA_CHECKS UP_SXF
%if (ERGO_ASM_MOE_DN_SXPT_KA_TILECNT != ERGO_ASM_MOE_DN_KA_TILECNT) || (ERGO_ASM_MOE_DN_SXPT_LDS != ERGO_ASM_MOE_DN_SXP_LDS) || (ERGO_ASM_MOE_DN_SXPT_KARG_SIZE > 104)
    %error "--moe-asm: _sxpt is not a drop-in for _sxp"
%endif
%if (ERGO_ASM_MOE_UP_SXPG_KARG_SIZE > 104) || (ERGO_ASM_MOE_UP_SXG_KARG_SIZE > 128) || (ERGO_ASM_MOE_UP_SXF_KARG_SIZE > 128)
    %error "--moe-asm: gather up kernarg layout"
%endif
%if (ERGO_ASM_MOE_UP_SXG_BLOCK_X != 128) || (ERGO_ASM_MOE_UP_SXPG_BLOCK_X != 128) || (ERGO_ASM_MOE_UP_SXF_BLOCK_X != 128) || (ERGO_MOE_DN_M16_N128_K512_IODC_BLOCK_X != 128)
    %error "--moe-asm: gather up / iodc block size"
%endif
%if (ERGO_MOE_DN_M16_N128_K512_IODC_KARG_SIZE > 128) || (ERGO_MOE_DN_M16_N128_K512_IODC_KA_WPHASE != 88) || (ERGO_MOE_DN_M16_N128_K512_IODC_KA_GLOBAL_SCRATCH != 72) || (ERGO_MOE_DN_M16_N128_K512_IODC_KA_PROFILE_SCRATCH != 80)
    %error "--moe-asm: iodc kernarg layout"
%endif
%if (CB_MAX_TILES * 512 + 4 > CB_AX_FLG_B) || ((CB_MAX_M + 1) * MS_HIDDEN > 32 * 1024 * 1024 + 64 * 1024) || ((CB_MAX_M + 1) * (MS_HIDDEN / 32) > 1024 * 1024 + 4 * 1024)
    %error "--moe-asm: m16 flags / the gather ups' pad row do not fit"
%endif
%if (ERGO_ASM_MOE_DN_SXP_KA_TILECNT != ERGO_ASM_MOE_DN_KA_TILECNT) || (ERGO_ASM_MOE_DN_PXP_KA_TILECNT != ERGO_ASM_MOE_DN_KA_TILECNT)
    %error "--moe-asm plain down kernarg layouts differ"
%endif
; plain pairs (queue-B steps): same launch geometry as the barrier-free images, so only the kernel id changes
%macro AX_PLAIN_CHECK 1
%if (ERGO_ASM_MOE_%1P_LDS != ERGO_ASM_MOE_%1_LDS) || (ERGO_ASM_MOE_%1P_BLOCK_X != ERGO_ASM_MOE_%1_BLOCK_X)
    %error "--moe-asm plain image geometry differs"
%endif
%if ERGO_ASM_MOE_%1P_KARG_SIZE > 104
    %error "--moe-asm plain image kernarg reaches the barrier-free fields"
%endif
%endmacro
    AX_PLAIN_CHECK UP_SX
    AX_PLAIN_CHECK DN_SX
    AX_PLAIN_CHECK UP_PX
    AX_PLAIN_CHECK DN_PX
; barrier-free pairs: flags + epoch at the same offsets in all four (+104, +112), ready only in the ksp up (+120)
%macro AX_BF_CHECK 1
%if (ERGO_ASM_MOE_%1_KA_FLAGS != ERGO_ASM_MOE_UP_SX_KA_FLAGS) || (ERGO_ASM_MOE_%1_KA_EPOCH != ERGO_ASM_MOE_UP_SX_KA_EPOCH)
    %error "--moe-asm barrier-free kernarg layouts differ"
%endif
%endmacro
    AX_BF_CHECK DN_SX
    AX_BF_CHECK UP_PX
    AX_BF_CHECK DN_PX
    AX_BF_CHECK UP_SXG
    AX_BF_CHECK UP_SXF
%if (ERGO_ASM_MOE_UP_SX_KA_FLAGS != 104) || (ERGO_ASM_MOE_UP_SX_KA_EPOCH != 112) || (ERGO_ASM_MOE_UP_SX_KA_READY != 120)
    %error "--moe-asm: unexpected barrier-free kernarg offsets"
%endif
%if (ERGO_ASM_MOE_UP_SX_KA_READY < ERGO_ASM_MOE_UP_PX_KARG_SIZE) && (ERGO_ASM_MOE_UP_SX_KA_READY + 8 > ERGO_ASM_MOE_UP_PX_KARG_SIZE)
    %error "--moe-asm: ksp ready kernarg overlaps the prefill up's"
%endif
%define AXU(f)                  ERGO_ASM_MOE_UP_KA_ %+ f
%define AXD(f)                  ERGO_ASM_MOE_DN_KA_ %+ f
%define AXB(f)                  ERGO_ASM_MOE_UP_SX_KA_ %+ f  ; barrier-free fields (all four images, AX_BF_CHECK)
%define AX_UP_KA_B              128                     ; kernarg bytes of the up / down images (128 B lines)
%define AX_DN_KA_B              128
%if (ERGO_ASM_MOE_UP_SX_KARG_SIZE > AX_UP_KA_B) || (ERGO_ASM_MOE_UP_PX_KARG_SIZE > AX_UP_KA_B) || (ERGO_ASM_MOE_DN_SX_KARG_SIZE > AX_DN_KA_B) || (ERGO_ASM_MOE_DN_PX_KARG_SIZE > AX_DN_KA_B)
    %error "--moe-asm GEMM kernargs larger than AX_UP_KA_B / AX_DN_KA_B"
%endif
%if (CB_MAX_TILES + 1) * 512 + 8 > CB_AX_FLG_B
    %error "CB_AX_FLG_B too small for the flags + error words"
%endif
%define AX_QG_KA_B              128                     ; k_cb_moe_quant_gather_ergo kernarg
%define AX_QG_LDS               8192
%define AX_KSP_G                256                     ; persistent workgroups of the ksp images (multiple of 8)

section .data
m_ax_init:      db 'ERGO-CB: --moe-asm: hand-written expert GEMMs (ksp < ',0
m_ax_init2:     db ' rows <= prefill port), probing W chunk phases ...',10,0
m_ax_ph:        db 'ERGO-CB: --moe-asm: GPU ',0
m_ax_ph2:       db ' W buffers, phase-1 chunks: ',0
m_ax_ph3:       db ', min vote agreement (of 16): ',0
m_ax_err:       db 'ERGO-CB: --moe-asm: init failed (image, VRAM or probe)',10,0
m_ax_gx:        db 'ERGO-CB: --moe-asm: gather ups: 16-row tiles (16-row gather up + iodc m16 down) up to ',0
m_ax_gx2:       db ' rows, 32-row gather ups above: ',0
align 4
cb_ax_gxep:     times CB_MAX_GPUS dd 0  ; epoch of the last gather-up layer a GPU

section .text

; cb_moe_asm_prep: once, before the kernels load. With --moe-asm the monokernel, the fused up + down and the barrier-free pairs are
; off: they read the Gluon weight layout, which the loader did not build.
cb_moe_asm_prep:
    cmp     dword [ergo_moe_asm], 0
    jne     .on
    mov     dword [ergo_moe_yf_max_m], 0    ; Gluon chain: no 16-row / gather-up tiers
    mov     dword [ergo_moe_gx], 0
    ret
.on:
    mov     dword [ergo_mono], 0
    mov     dword [ergo_moe_fused], 0
    mov     dword [ergo_moe_df], 0
.ret:
    ret

; cb_moe_asm_init -> eax = 0 or < 0. Behind the per-GPU allocations of ergo_cb_init (KV pool = drain junk), GPUs idle.
cb_moe_asm_init:
    xor     eax, eax
    cmp     dword [ergo_moe_asm], 0
    jne     .go
    ret
.go:
    push    rbx
    push    rbp
    push    r12
    push    r13
    push    r14
    push    r15
    sub     rsp, 24                 ; [rsp] = W buffer index (2 il + down), [rsp+8] = phase-1 chunk count, [rsp+12] = min agreement
    lea     rdi, [m_ax_init]
    call    muse_print_str
    mov     edi, [ergo_moe_asm_pf_m]
    call    muse_print_dec
    lea     rdi, [m_ax_init2]
    call    muse_print_str
    lea     rdi, [m_ax_gx]
    call    muse_print_str
    mov     edi, [ergo_moe_yf_max_m]
    call    muse_print_dec
    lea     rdi, [m_ax_gx2]
    call    muse_print_str
    mov     edi, [ergo_moe_gx]
    call    muse_print_dec
    lea     rdi, [m_cb_nl]
    call    muse_print_str

    mov     ebx, CK_ASM_FIRST       ; 1. images (all required)
.k:
    cmp     ebx, CK_COUNT
    jae     .alloc
    mov     edi, ebx
    call    cb_load_kern_one
    test    eax, eax
    js      .fail
    inc     ebx
    jmp     .k

.alloc:
    xor     ebx, ebx                ; 2. one block a GPU (CPU-visible: the log reads the masks)
.a_lp:
    cmp     ebx, [g_n_gpus]
    jge     .a_sync
    mov     edi, ebx
    mov     rsi, CB_AX_BYTES
    mov     edx, KFD_ALLOC_VRAM_PUBLIC
    call    kfd_mgpu_alloc_vram
    test    rax, rax
    jz      .fail
    mov     r12, rax
    mov     edi, ebx
    call    cb_get_ws
    mov     [rax + CbGpuWs.axg], r12
    add     r12, CB_AX_XG_B
    mov     [rax + CbGpuWs.axgs], r12
    add     r12, CB_AX_XGS_B
    mov     [rax + CbGpuWs.atcnt], r12
    add     r12, CB_AX_TCNT_B
    mov     [rax + CbGpuWs.awph], r12
    add     r12, CB_AX_WPH_B
    mov     [rax + CbGpuWs.aiod], r12
    add     r12, CB_AX_IOD_B
    mov     [rax + CbGpuWs.axrdy], r12
    add     r12, CB_AX_RDY_B
    mov     [rax + CbGpuWs.axlst], r12
    add     r12, CB_AX_LST_B
    mov     [rax + CbGpuWs.axflg], r12
    mov     dword [rax + CbGpuWs.ax_epoch], 1
    mov     dword [rax + CbGpuWs.ax_mprev], 0
    mov     dword [rax + CbGpuWs.ax_lpar], 0
    mov     rbp, rax
    ; the fused quant + gather kernel's invariant (every row that is not live holds the pad value) and its flags, the GEMM flags
    mov     rdi, [rbp + CbGpuWs.axgs]
    mov     eax, 0x7F7F7F7F
    mov     ecx, CB_AX_XGS_B / 4
    rep stosd
    mov     rdi, [rbp + CbGpuWs.axrdy]
    xor     eax, eax
    mov     ecx, CB_AX_RDY_B / 4
    rep stosd
    mov     rdi, [rbp + CbGpuWs.axlst]
    mov     eax, -1
    mov     ecx, CB_AX_LST_B / 4
    rep stosd
    mov     rdi, [rbp + CbGpuWs.axflg]
    xor     eax, eax
    mov     ecx, CB_AX_FLG_B / 4
    rep stosd
    mov     rdi, [rbp + CbGpuWs.moe_pre_q4] ; the gather ups' pad row (row CB_MAX_M, past every B3t output)
    add     rdi, CB_MAX_M * MS_HIDDEN
    mov     ecx, MS_HIDDEN / 4
    rep stosd
    mov     rdi, [rbp + CbGpuWs.moe_pre_sc]
    add     rdi, CB_MAX_M * (MS_HIDDEN / 32)
    mov     eax, 0x7F7F7F7F
    mov     ecx, MS_HIDDEN / 32 / 4
    rep stosd
    mov     edi, ebx                ; axg = 0 on the GPU (k_cb_ergo_zero_b128)
    mov     esi, 16
    call    cb_alloc_ka
    mov     rdx, [rbp + CbGpuWs.axg]
    mov     [rax + 0x00], rdx
    mov     dword [rax + 0x08], CB_AX_XG_B / 16
    mov     dword [rax + 0x0C], 0
    mov     esi, CK_ZERO_B128
    mov     ecx, CB_AX_XG_B / 16
    mov     r8d, 256
    xor     r9d, r9d
    call    cb_ax_enq
    inc     ebx
    jmp     .a_lp

.a_sync:
    call    kfd_mgpu_kick_all
    call    kfd_mgpu_sync_all
    test    rax, rax
    js      .fail
    call    cb_reset_ka

.probe:
    ; 3. for every W buffer (layer il >= 1, up then down), on all GPUs at once: wphase mask + half swap
    mov     dword [rsp], 2
.b_lp:
    cmp     dword [rsp], MS_N_LAYER * 2
    jae     .report
    xor     ebx, ebx
.bg_lp:
    cmp     ebx, [g_n_gpus]
    jge     .b_sync
    mov     edi, ebx
    call    cb_get_ws
    mov     rbp, rax
    mov     edi, ebx
    mov     esi, [rsp]
    shr     esi, 1
    call    ergo_get_layer
    mov     r15, rax                ; ErgoLayer*
    mov     eax, [rsp]
    and     eax, 1
    mov     r13, [r15 + ErgoLayer.exp_up_w]
    test    eax, eax
    jz      .bg_w
    mov     r13, [r15 + ErgoLayer.exp_dn_w]
.bg_w:
    test    r13, r13                ; W base
    jz      .fail
    mov     r14, [rbp + CbGpuWs.awph]
    mov     eax, [rsp]
    lea     r14, [r14 + rax*8]      ; its mask
    mov     ecx, ErgoLayer.exp_up_s
    mov     edx, ErgoLayer.exp_dn_s
    test    eax, 1
    cmovnz  ecx, edx
    mov     [r15 + rcx], r14        ; kernarg wphase of this W
    xor     r12d, r12d              ; line 0, 1: drain, then probe
.ln_lp:
    mov     edi, ebx                ; drain: read 512 MiB of the KV pool (evicts L2 / MALL)
    mov     esi, ERGO_ASM_IOD_DRAIN_KARG_SIZE
    call    cb_alloc_ka
    lea     rdx, [cb_kv_base]
    mov     rdx, [rdx + rbx*8]
    mov     [rax + ERGO_ASM_IOD_DRAIN_KA_JUNK], rdx
    mov     qword [rax + ERGO_ASM_IOD_DRAIN_KA_N], CB_IOD_JUNK_B / 16
    mov     rdx, [rbp + CbGpuWs.aiod]
    add     rdx, 2 * CB_AX_LAT_B + 64
    mov     [rax + ERGO_ASM_IOD_DRAIN_KA_SINK], rdx
    mov     qword [rax + ERGO_ASM_IOD_DRAIN_KA_STRIDE], CB_IOD_STRIDE
    mov     esi, CK_IOD_DRAIN
    mov     ecx, 4096 * ERGO_ASM_IOD_DRAIN_BLOCK_X
    mov     r8d, ERGO_ASM_IOD_DRAIN_BLOCK_X
    mov     r9d, ERGO_ASM_IOD_DRAIN_LDS
    call    cb_ax_enq
    mov     edi, ebx                ; probe: 16 single-lane probers time a cold load a granule
    mov     esi, ERGO_ASM_IOD_PROBE_KARG_SIZE
    call    cb_alloc_ka
    mov     [rax + ERGO_ASM_IOD_PROBE_KA_BASE], r13
    mov     dword [rax + ERGO_ASM_IOD_PROBE_KA_NPAGES], CB_AX_NPG
    mov     [rax + ERGO_ASM_IOD_PROBE_KA_LINE], r12d
    mov     rdx, [rbp + CbGpuWs.aiod]
    mov     ecx, r12d
    imul    ecx, ecx, CB_AX_LAT_B
    add     rdx, rcx
    mov     [rax + ERGO_ASM_IOD_PROBE_KA_LAT], rdx
    mov     rdx, [rbp + CbGpuWs.aiod]
    add     rdx, 2 * CB_AX_LAT_B
    mov     [rax + ERGO_ASM_IOD_PROBE_KA_VX], rdx
    mov     esi, CK_IOD_PROBE
    mov     ecx, 16 * ERGO_ASM_IOD_PROBE_BLOCK_X
    mov     r8d, ERGO_ASM_IOD_PROBE_BLOCK_X
    mov     r9d, ERGO_ASM_IOD_PROBE_LDS
    call    cb_ax_enq
    inc     r12d
    cmp     r12d, 2
    jb      .ln_lp
    mov     edi, ebx                ; classify -> mask, votes
    mov     esi, ERGO_ASM_IOD_CLASSIFY_KARG_SIZE
    call    cb_alloc_ka
    mov     rdx, [rbp + CbGpuWs.aiod]
    mov     [rax + ERGO_ASM_IOD_CLASSIFY_KA_LAT0], rdx
    add     rdx, CB_AX_LAT_B
    mov     [rax + ERGO_ASM_IOD_CLASSIFY_KA_LAT1], rdx
    add     rdx, CB_AX_LAT_B
    mov     [rax + ERGO_ASM_IOD_CLASSIFY_KA_VX], rdx
    mov     dword [rax + ERGO_ASM_IOD_CLASSIFY_KA_NPAGES], CB_AX_NPG
    mov     [rax + ERGO_ASM_IOD_CLASSIFY_KA_MASK], r14
    mov     ecx, [rsp]
    shl     ecx, 8
    lea     rdx, [rdx + rcx + 4096]
    mov     [rax + ERGO_ASM_IOD_CLASSIFY_KA_AGREE], rdx
    mov     esi, CK_IOD_CLASSIFY
    mov     ecx, ERGO_ASM_IOD_CLASSIFY_BLOCK_X
    mov     r8d, ERGO_ASM_IOD_CLASSIFY_BLOCK_X
    mov     r9d, ERGO_ASM_IOD_CLASSIFY_LDS
    call    cb_ax_enq
    mov     edi, ebx                ; swap the halves of the phase-1 chunks
    mov     esi, ERGO_ASM_IOD_SWAP_KARG_SIZE
    call    cb_alloc_ka
    mov     [rax + ERGO_ASM_IOD_SWAP_KA_BASE], r13
    mov     qword [rax + ERGO_ASM_IOD_SWAP_KA_NBYTES], CB_AX_WBUF_B
    mov     [rax + ERGO_ASM_IOD_SWAP_KA_MASK], r14
    mov     qword [rax + ERGO_ASM_IOD_SWAP_KA_STRIDE], CB_IOD_STRIDE
    mov     esi, CK_IOD_SWAP
    mov     ecx, 4096 * ERGO_ASM_IOD_SWAP_BLOCK_X
    mov     r8d, ERGO_ASM_IOD_SWAP_BLOCK_X
    mov     r9d, ERGO_ASM_IOD_SWAP_LDS
    call    cb_ax_enq
    inc     ebx
    jmp     .bg_lp
.b_sync:
    call    kfd_mgpu_kick_all
    call    kfd_mgpu_sync_all
    test    rax, rax
    js      .fail
    call    cb_reset_ka
    inc     dword [rsp]
    jmp     .b_lp

.report:
    xor     ebx, ebx                ; 4. log per GPU: chunks in phase 1, lowest vote agreement
.r_lp:
    cmp     ebx, [g_n_gpus]
    jge     .done
    mov     edi, ebx
    call    cb_get_ws
    mov     rbp, rax
    mov     dword [rsp + 8], 0
    mov     dword [rsp + 12], 16
    mov     r12d, 2
.r_buf:
    cmp     r12d, MS_N_LAYER * 2
    jae     .r_print
    mov     rax, [rbp + CbGpuWs.awph]
    mov     rax, [rax + r12*8]
    mov     rcx, -1                 ; chunks of the buffer: CB_AX_WBUF_B / 32 MiB (= 34)
    shl     rcx, (CB_AX_WBUF_B + (32 << 20) - 1) / (32 << 20)
    not     rcx
    and     rax, rcx
    popcnt  rax, rax
    add     [rsp + 8], eax
    mov     rsi, [rbp + CbGpuWs.aiod]   ; votes: u32 a chunk (agreeing probes of 16)
    add     rsi, 2 * CB_AX_LAT_B + 4096
    mov     eax, r12d
    shl     eax, 8
    add     rsi, rax
    xor     ecx, ecx
.r_ag:
    mov     eax, [rsi + rcx*4]
    cmp     eax, [rsp + 12]
    jae     .r_ag_n
    mov     [rsp + 12], eax
.r_ag_n:
    inc     ecx
    cmp     ecx, (CB_AX_WBUF_B + (32 << 20) - 1) / (32 << 20)
    jb      .r_ag
    inc     r12d
    jmp     .r_buf
.r_print:
    lea     rdi, [m_ax_ph]
    call    muse_print_str
    mov     edi, ebx
    call    muse_print_dec
    lea     rdi, [m_ax_ph2]
    call    muse_print_str
    mov     edi, [rsp + 8]
    call    muse_print_dec
    lea     rdi, [m_ax_ph3]
    call    muse_print_str
    mov     edi, [rsp + 12]
    call    muse_print_dec
    lea     rdi, [m_cb_nl]
    call    muse_print_str
    inc     ebx
    jmp     .r_lp

.done:
    xor     eax, eax
    jmp     .ret
.fail:
    lea     rdi, [m_ax_err]
    call    muse_print_str
    mov     eax, -5
.ret:
    add     rsp, 24
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbp
    pop     rbx
    ret

; cb_ax_epoch_wrap(ebx = g, rbp = CbGpuWs*) -> eax = 1 if it wrapped: behind the layer's epoch increment. At 2^31 - 1 (the
; fused kernel's zeroed-row flag is epoch | 2^31) the GEMM flags and the ready flags are zeroed on the GPU (barrier bit: after
; every reader) and the epoch restarts at 2, the state of cb_moe_asm_init. The caller enqueues its next kernel with the barrier
; bit. Preserves rbx rbp r12-r15.
cb_ax_epoch_wrap:
    xor     eax, eax
    cmp     dword [rbp + CbGpuWs.ax_epoch], 0x7FFFFFFF
    jb      .ret
    push    r12
    mov     dword [rbp + CbGpuWs.ax_epoch], 2
    mov     dword [cb_ax_gxep + rbx*4], 0
    mov     r12, [rbp + CbGpuWs.axflg]
    mov     edx, CB_AX_FLG_B / 16
    call    .zero
    mov     r12, [rbp + CbGpuWs.axrdy]
    mov     edx, CB_AX_RDY_B / 16
    call    .zero
    pop     r12
    mov     eax, 1
.ret:
    ret
.zero:                              ; r12 = buffer, edx = 16 B units (multiple of 256)
    push    rdx
    mov     edi, ebx
    mov     esi, 16
    call    cb_alloc_ka
    pop     rdx
    mov     [rax + 0x00], r12
    mov     [rax + 0x08], edx
    mov     dword [rax + 0x0C], 0
    mov     esi, CK_ZERO_B128
    mov     ecx, edx
    mov     r8d, 256
    xor     r9d, r9d
    jmp     cb_ax_enq
%if (CB_AX_FLG_B / 16) % 256 || (CB_AX_RDY_B / 16) % 256
    %error "--moe-asm: flag regions not a multiple of the zero-fill workgroup"
%endif

; cb_ax_enq(ebx = g, rax = kernarg, esi = kid, ecx = grid threads, r8d = block, r9d = LDS): enqueue with the barrier bit
cb_ax_enq:
    push    r12
    push    r13
    push    r14
    mov     r12, rax
    mov     r13d, ecx
    mov     r14d, r8d
    push    r9
    sub     rsp, 8
    mov     edi, ebx
    call    cb_get_kern
    add     rsp, 8
    pop     r9
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, r13d
    mov     r8d, r14d
    mov     edi, ebx
    call    kfd_mgpu_enqueue
    pop     r14
    pop     r13
    pop     r12
    ret

; cb_ax_plain_kid(esi = CK_ASM_{UP,DN}_{SX,PX}) -> esi: + (CK_ASM_UP_SXP - CK_ASM_UP_SX) in queue-B steps with
; --moe-asm-shq-plain (the plain pair: no flags, barriers). Preserves every other register.
%if (CK_ASM_DN_SXP - CK_ASM_DN_SX != CK_ASM_UP_SXP - CK_ASM_UP_SX) || (CK_ASM_UP_PXP - CK_ASM_UP_PX != CK_ASM_UP_SXP - CK_ASM_UP_SX) || (CK_ASM_DN_PXP - CK_ASM_DN_PX != CK_ASM_UP_SXP - CK_ASM_UP_SX)
    %error "--moe-asm plain kernel ids must follow the barrier-free ones at one distance"
%endif
cb_ax_plain_kid:
    cmp     dword [cb_shq2_now], 0
    je      .ret
    cmp     dword [ergo_moe_asm_shq_plain], 0
    je      .ret
    add     esi, CK_ASM_UP_SXP - CK_ASM_UP_SX
.ret:
    ret

; cb_ax_fill(r12 = kernarg, rbp = CbGpuWs*, r15 = ErgoLayer*, r13d = M, r14d = max_tiles, [rsp+8] (in the caller's frame: see
; callers) unused): the fields common to up and down
%macro AX_FILL_COMMON 0
    mov     qword [r12 + AXU(YS)], 0
    mov     qword [r12 + ERGO_ASM_MOE_UP_KA_WS], 0     ; set by the caller to w + CB_AX_WSR_B
    mov     rdx, [rbp + CbGpuWs.tile_local_e]
    mov     [r12 + AXU(TILEE)], rdx
    mov     rdx, [rbp + CbGpuWs.tile_tok_ids]
    mov     [r12 + AXU(TILETOK)], rdx
    mov     rdx, [rbp + CbGpuWs.meta]
    mov     [r12 + AXU(META)], rdx
    mov     [r12 + AXU(MAX_TILES)], r14d
    mov     [r12 + AXU(N_X_ROWS)], r13d
%endmacro

; cb_disp_moe_asm_up(edi = g, esi = M, edx = max_tiles, rcx = ErgoLayer*, r8d = log2 BM (5 | 6), r9d = 1: gather without the
; barrier bit): new layer epoch; B5a gather (moe_pre_q4 / sc -> axg / axgs in tile order, atcnt; --moe-asm-qg: quantization of
; x_bf16 + gather in one kernel), then the expert up -> tile_mid_q4 / sc
cb_disp_moe_asm_up:
    push    rbx
    push    rbp
    push    r12
    push    r13
    push    r14
    push    r15
    sub     rsp, 8                  ; [rsp] = log2 BM, [rsp+4] = gather without barrier
    mov     ebx, edi
    mov     r13d, esi
    mov     r14d, edx
    mov     r15, rcx
    mov     [rsp], r8d
    mov     [rsp + 4], r9d
    cmp     r8d, 6                  ; prefill port: AID 0 takes ceil(meta[0] / 2) tiles of max_tiles / 2 -> max_tiles even
    jne     ._mt_ok
    inc     r14d
    and     r14d, ~1
._mt_ok:
    call    cb_get_ws
    mov     rbp, rax
    inc     dword [rbp + CbGpuWs.ax_epoch]  ; the layer's epoch (fused kernel's ready flags, up flags, down)
    call    cb_ax_epoch_wrap
    test    eax, eax
    jz      .ep_ok
    mov     dword [rsp + 4], 0      ; wrapped: the next kernel behind the zero fill
.ep_ok:
    cmp     dword [cb_gx_now], 0
    jne     .gx
    cmp     dword [ergo_moe_asm_qg], 0
    jne     .qg

    mov     edi, ebx                ; gather: 8 tile slots a workgroup of 256 (a wave a slot)
    mov     esi, 64
    call    cb_alloc_ka
    mov     r12, rax
    mov     rdx, [rbp + CbGpuWs.moe_pre_q4]
    mov     [r12 + 0x00], rdx
    mov     rdx, [rbp + CbGpuWs.moe_pre_sc]
    mov     [r12 + 0x08], rdx
    mov     rdx, [rbp + CbGpuWs.tile_tok_ids]
    mov     [r12 + 0x10], rdx
    mov     rdx, [rbp + CbGpuWs.meta]
    mov     [r12 + 0x18], rdx
    mov     rdx, [rbp + CbGpuWs.axg]
    mov     [r12 + 0x20], rdx
    mov     rdx, [rbp + CbGpuWs.axgs]
    mov     [r12 + 0x28], rdx
    mov     rdx, [rbp + CbGpuWs.atcnt]
    mov     [r12 + 0x30], rdx
    mov     ecx, [rsp]
    mov     [r12 + 0x38], ecx
    mov     [r12 + 0x3C], r14d
    mov     edi, ebx
    mov     esi, CK_ASM_GATHER
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, [rsp]
    mov     eax, r14d
    shl     eax, cl                 ; max_tiles * BM slots
    shl     eax, 5                  ; / 8 workgroups x 256 threads
    mov     ecx, eax
    xor     r9d, r9d
    jmp     .g_enq

.qg:
    ; k_cb_moe_quant_gather_ergo (sticky pad rows; ksp: ready flags = epoch). Kernarg: see the kernel's header.
    cmp     dword [rsp + 4], 0
    je      .qg_ka
    mov     edi, ebx
    call    cb_ka_align128          ; no acquire fence: the kernarg needs its own 128 B lines
.qg_ka:
    mov     edi, ebx
    mov     esi, AX_QG_KA_B
    call    cb_alloc_ka
    mov     r12, rax
    mov     rdx, [rbp + CbGpuWs.x_bf16]
    mov     [r12 + 0x00], rdx
    mov     rdx, [rbp + CbGpuWs.tok_tile_slot]
    mov     [r12 + 0x08], rdx
    mov     rdx, [rbp + CbGpuWs.tile_tok_ids]
    mov     [r12 + 0x10], rdx
    mov     rdx, [rbp + CbGpuWs.meta]
    mov     [r12 + 0x18], rdx
    mov     rdx, [rbp + CbGpuWs.axg]
    mov     [r12 + 0x20], rdx
    mov     rdx, [rbp + CbGpuWs.axgs]
    mov     [r12 + 0x28], rdx
    mov     rdx, [rbp + CbGpuWs.atcnt]
    mov     [r12 + 0x30], rdx
    mov     eax, [rbp + CbGpuWs.ax_lpar]    ; prev_in = the list the last dispatch wrote, prev_out = the other one
    imul    rax, rax, CB_AX_LST1_B
    mov     rdx, [rbp + CbGpuWs.axlst]
    add     rax, rdx
    mov     [r12 + 0x38], rax
    mov     eax, [rbp + CbGpuWs.ax_lpar]
    xor     eax, 1
    mov     [rbp + CbGpuWs.ax_lpar], eax
    imul    rax, rax, CB_AX_LST1_B
    add     rax, rdx
    mov     [r12 + 0x60], rax
    xor     edx, edx                ; ready flags: ksp tier only (the prefill up keeps its barrier)
    cmp     dword [rsp], 5
    jne     .qg_rdy
    mov     rdx, [rbp + CbGpuWs.axrdy]
.qg_rdy:
    mov     [r12 + 0x40], rdx
    mov     [r12 + 0x48], r13d      ; M
    mov     eax, [rbp + CbGpuWs.ax_mprev]
    mov     [r12 + 0x4C], eax       ; M_prev
    mov     ecx, [rsp]
    mov     [r12 + 0x50], ecx       ; log2 BM
    mov     [r12 + 0x54], r14d      ; max_tiles
    mov     ecx, [rbp + CbGpuWs.ax_epoch]
    mov     [r12 + 0x58], ecx
    mov     dword [r12 + 0x5C], CB_AX_ROWS
    mov     qword [r12 + 0x68], 0   ; mode 0: sticky
    xor     ecx, ecx                ; token-order codes too when the shared expert reads them (cb_disp_sh8 with r9d = 0)
    xor     edx, edx
    cmp     qword [r15 + ErgoLayer.sh8_dn_s], 0
    je      .qg_xq
    mov     rcx, [rbp + CbGpuWs.moe_pre_q4]
    mov     rdx, [rbp + CbGpuWs.moe_pre_sc]
.qg_xq:
    mov     [r12 + 0x70], rcx
    mov     [r12 + 0x78], rdx
    cmp     eax, r13d               ; grid: max(M, M_prev) token workgroups + ceil(max_tiles / 8) tile workgroups
    cmovb   eax, r13d
    mov     [rbp + CbGpuWs.ax_mprev], r13d
    lea     ecx, [r14d + 7]
    shr     ecx, 3
    add     eax, ecx
    shl     eax, 8
    push    rax
    sub     rsp, 8
    mov     edi, ebx
    mov     esi, CK_ASM_QG
    call    cb_get_kern
    add     rsp, 8
    pop     rcx
    mov     rsi, rax
    mov     rdx, r12
    mov     r9d, AX_QG_LDS
.g_enq:
    mov     edi, ebx
    mov     r8d, 256
    cmp     dword [rsp + 4], 0
    jne     .g_nb
    call    kfd_mgpu_enqueue
    jmp     .up
.g_nb:
    call    kfd_mgpu_enqueue_nobar

.up:
    ; ksp + --moe-asm-qg: no barrier bit, the waves wait for their rows' ready flags (the kernarg then needs its own 128 B lines)
    mov     dword [rsp + 4], 0
    cmp     dword [rsp], 5
    jne     .up_ka
    cmp     dword [ergo_moe_asm_qg], 0
    je      .up_ka
    cmp     dword [cb_shq2_now], 0  ; queue-B step: barriered (ready = 0), queue B must not starve
    jne     .up_ka
    mov     eax, [rbp + CbGpuWs.ax_epoch]   ; the layer before ran a gather up: its epoch broke the fused kernel's sequence
    dec     eax
    cmp     eax, [cb_ax_gxep + rbx*4]
    je      .up_ka
    mov     dword [rsp + 4], 1
    mov     edi, ebx
    call    cb_ka_align128
.up_ka:
    mov     edi, ebx
    mov     esi, AX_UP_KA_B
    call    cb_alloc_ka
    mov     r12, rax
    AX_FILL_COMMON
    mov     rdx, [rbp + CbGpuWs.tile_mid_q4]
    mov     [r12 + AXU(Y)], rdx
    mov     rdx, [rbp + CbGpuWs.tile_mid_sc]
    mov     [r12 + AXU(YS)], rdx
    mov     rdx, [rbp + CbGpuWs.axg]
    mov     [r12 + AXU(X)], rdx
    mov     rdx, [rbp + CbGpuWs.axgs]
    mov     [r12 + AXU(XS)], rdx
    mov     rdx, [r15 + ErgoLayer.exp_up_w]
    mov     [r12 + AXU(W)], rdx
    add     rdx, CB_AX_WSR_B
    mov     [r12 + AXU(WS)], rdx
    mov     rdx, [r15 + ErgoLayer.exp_up_s]
    mov     [r12 + AXU(WPHASE)], rdx
    mov     rdx, [rbp + CbGpuWs.axflg]
    mov     [r12 + AXB(FLAGS)], rdx
    mov     ecx, [rbp + CbGpuWs.ax_epoch]
    mov     [r12 + AXB(EPOCH)], ecx
    cmp     dword [rsp], 5
    jne     .up_pf
    xor     edx, edx                ; ready: 0 = no check (the up was enqueued with the barrier bit)
    cmp     dword [rsp + 4], 0
    je      .up_rdy
    mov     rdx, [rbp + CbGpuWs.axrdy]
.up_rdy:
    mov     [r12 + AXB(READY)], rdx
    mov     qword [r12 + AXU(G)], AX_KSP_G
    mov     esi, CK_ASM_UP_SX
    mov     r13d, AX_KSP_G * ERGO_ASM_MOE_UP_SX_BLOCK_X
    mov     r14d, ERGO_ASM_MOE_UP_SX_LDS
    jmp     .up_plain
.up_pf:
    mov     qword [r12 + AXU(G)], 0
    mov     esi, CK_ASM_UP_PX
    imul    r13d, r14d, (MS_MOE_INTER / 256) * ERGO_ASM_MOE_UP_PX_BLOCK_X   ; max_tiles x 16 column tiles
    mov     r14d, ERGO_ASM_MOE_UP_PX_LDS
.up_plain:
    call    cb_ax_plain_kid         ; queue-B step + --moe-asm-shq-plain: the plain image (kernel id + CK_ASM_UP_SXP - CK_ASM_UP_SX)
    jmp     .up_go

.gx:
    ; gather up (16-row tiles / 32-row gather up): reads moe_pre_q4 / sc itself; the Gluon up's barrier choice ([rsp+4] = r9d)
    mov     eax, [rbp + CbGpuWs.ax_epoch]
    mov     [cb_ax_gxep + rbx*4], eax
    cmp     dword [cb_shq2_now], 0  ; queue-B step: barriered, as the other ups
    je      .gx_bar
    mov     dword [rsp + 4], 0
.gx_bar:
    cmp     dword [rsp + 4], 0
    je      .gx_ka
    mov     edi, ebx
    call    cb_ka_align128          ; no acquire fence: the kernarg needs its own 128 B lines
.gx_ka:
    mov     edi, ebx
    mov     esi, AX_UP_KA_B
    call    cb_alloc_ka
    mov     r12, rax
    AX_FILL_COMMON
    mov     dword [r12 + AXU(N_X_ROWS)], CB_MAX_M   ; pad rows: row CB_MAX_M of moe_pre_q4 / sc
    mov     rdx, [rbp + CbGpuWs.tile_mid_q4]
    mov     [r12 + AXU(Y)], rdx
    mov     rdx, [rbp + CbGpuWs.tile_mid_sc]
    mov     [r12 + AXU(YS)], rdx
    mov     rdx, [rbp + CbGpuWs.moe_pre_q4]
    mov     [r12 + AXU(X)], rdx
    mov     rdx, [rbp + CbGpuWs.moe_pre_sc]
    mov     [r12 + AXU(XS)], rdx
    mov     rdx, [r15 + ErgoLayer.exp_up_w]
    mov     [r12 + AXU(W)], rdx
    add     rdx, CB_AX_WSR_B
    mov     [r12 + AXU(WS)], rdx
    mov     rdx, [r15 + ErgoLayer.exp_up_s]
    mov     [r12 + AXU(WPHASE)], rdx
    mov     rdx, [rbp + CbGpuWs.axflg]
    mov     [r12 + AXB(FLAGS)], rdx
    mov     ecx, [rbp + CbGpuWs.ax_epoch]
    mov     [r12 + AXB(EPOCH)], ecx
    mov     qword [r12 + AXU(G)], AX_KSP_G
    mov     r13d, AX_KSP_G * ERGO_ASM_MOE_UP_SX_BLOCK_X
    mov     esi, CK_ASM_UP_SXF
    mov     r14d, ERGO_ASM_MOE_UP_SXF_LDS
    cmp     dword [rsp], 4
    je      .up_go
    mov     esi, CK_ASM_UP_SXG
    mov     r14d, ERGO_ASM_MOE_UP_SXG_LDS
    cmp     dword [cb_shq2_now], 0
    je      .up_go
    cmp     dword [ergo_moe_asm_shq_plain], 0
    je      .up_go
    mov     esi, CK_ASM_UP_SXPG
    mov     r14d, ERGO_ASM_MOE_UP_SXPG_LDS
.up_go:
    mov     edi, ebx
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, r13d
    mov     edi, ebx
    mov     r8d, ERGO_ASM_MOE_UP_SX_BLOCK_X
    mov     r9d, r14d
    cmp     dword [rsp + 4], 0
    jne     .up_nb
    call    kfd_mgpu_enqueue
    jmp     .up_ret
.up_nb:
    call    kfd_mgpu_enqueue_nobar
.up_ret:
    add     rsp, 8
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbp
    pop     rbx
    ret

; cb_disp_moe_asm_dn(edi = g, esi = M, edx = max_tiles, rcx = ErgoLayer*, r8d = log2 BM, r9d = 1: no barrier bit (beside the
; shared all-reduce, as the Gluon down)): tile_mid_q4 / sc -> bf16 tile rows in tile_dn_f32 (live rows only). --moe-asm-bf: never
; the barrier bit (the waves wait for the up's flags of their tile; layer epoch of cb_disp_moe_asm_up)
cb_disp_moe_asm_dn:
    push    rbx
    push    rbp
    push    r12
    push    r13
    push    r14
    push    r15
    sub     rsp, 8
    mov     ebx, edi
    mov     r13d, esi
    mov     r14d, edx
    mov     r15, rcx
    mov     [rsp], r8d
    cmp     dword [ergo_moe_asm_bf], 0
    je      .bar_ok
    cmp     dword [cb_shq2_now], 0  ; queue-B step: keep the barrier (the persistent down would starve queue B)
    jne     .bar_ok
    mov     r9d, 1
.bar_ok:
    mov     [rsp + 4], r9d
    cmp     r8d, 6                  ; prefill port: AID 0 takes ceil(meta[0] / 2) tiles of max_tiles / 2 -> max_tiles even
    jne     ._mt_ok
    inc     r14d
    and     r14d, ~1
._mt_ok:
    call    cb_get_ws
    mov     rbp, rax
    cmp     dword [rsp], 4
    je      .yf
    mov     esi, AX_DN_KA_B
    cmp     dword [rsp + 4], 0
    je      .ka
    mov     edi, ebx
    call    cb_ka_align128          ; no acquire fence: the kernarg needs its own 128 B lines
.ka:
    mov     edi, ebx
    mov     esi, AX_DN_KA_B
    call    cb_alloc_ka
    mov     r12, rax
    AX_FILL_COMMON
    mov     rdx, [rbp + CbGpuWs.tile_dn_f32]
    mov     [r12 + AXD(Y)], rdx
    mov     rdx, [rbp + CbGpuWs.tile_mid_q4]
    mov     [r12 + AXD(X)], rdx
    mov     rdx, [rbp + CbGpuWs.tile_mid_sc]
    mov     [r12 + AXD(XS)], rdx
    mov     rdx, [r15 + ErgoLayer.exp_dn_w]
    mov     [r12 + AXD(W)], rdx
    add     rdx, CB_AX_WSR_B
    mov     [r12 + AXD(WS)], rdx
    mov     rdx, [r15 + ErgoLayer.exp_dn_s]
    mov     [r12 + AXD(WPHASE)], rdx
    mov     rdx, [rbp + CbGpuWs.atcnt]
    mov     [r12 + AXD(TILECNT)], rdx
    mov     rdx, [rbp + CbGpuWs.axflg]
    mov     [r12 + AXB(FLAGS)], rdx
    mov     ecx, [rbp + CbGpuWs.ax_epoch]
    mov     [r12 + AXB(EPOCH)], ecx
    cmp     dword [rsp], 5
    jne     .dn_pf
    mov     qword [r12 + AXD(G)], AX_KSP_G
    mov     esi, CK_ASM_DN_SX
    mov     r13d, AX_KSP_G * ERGO_ASM_MOE_DN_SX_BLOCK_X
    mov     r14d, ERGO_ASM_MOE_DN_SX_LDS
    jmp     .dn_plain
.dn_pf:
    mov     qword [r12 + AXD(G)], 0
    mov     esi, CK_ASM_DN_PX
    imul    r13d, r14d, (MS_HIDDEN / 256) * ERGO_ASM_MOE_DN_PX_BLOCK_X      ; max_tiles x 32 column tiles
    mov     r14d, ERGO_ASM_MOE_DN_PX_LDS
.dn_plain:
    call    cb_ax_plain_kid         ; the down of the same pair as the up (both decide from cb_shq2_now / the flag)
    cmp     esi, CK_ASM_DN_SXP
    jne     .dn_go
    cmp     dword [cb_gx_now], 0
    je      .dn_go
    mov     esi, CK_ASM_DN_SXPT     ; gather-up step: no atcnt, live rows from tile_tok_ids (same LDS / kernargs)
    jmp     .dn_go

.yf:
    ; 16-row tiles: the m16 df down on this down W (ergo_moe_dn_m16_n128_k512_iodc, Gluon kernarg layout + wphase), polls the
    ; 16-row gather up's flag words in axflg
    cmp     dword [rsp + 4], 0
    je      .yf_ka
    mov     edi, ebx
    call    cb_ka_align128
.yf_ka:
    mov     edi, ebx
    mov     esi, AX_DN_KA_B
    call    cb_alloc_ka
    mov     r12, rax
%define AXI(f)                  ERGO_MOE_DN_M16_N128_K512_IODC_KA_ %+ f
    mov     rdx, [rbp + CbGpuWs.tile_dn_f32]
    mov     [r12 + AXI(Y)], rdx
    mov     rdx, [rbp + CbGpuWs.tile_mid_q4]
    mov     [r12 + AXI(X)], rdx
    mov     rdx, [rbp + CbGpuWs.tile_mid_sc]
    mov     [r12 + AXI(XS)], rdx
    mov     rdx, [r15 + ErgoLayer.exp_dn_w]
    mov     [r12 + AXI(W)], rdx
    add     rdx, CB_AX_WSR_B
    mov     [r12 + AXI(WS)], rdx
    mov     rdx, [rbp + CbGpuWs.tile_local_e]
    mov     [r12 + AXI(TILEE)], rdx
    mov     rdx, [rbp + CbGpuWs.tile_tok_ids]
    mov     [r12 + AXI(TILETOK)], rdx
    mov     rdx, [rbp + CbGpuWs.meta]
    mov     [r12 + AXI(META)], rdx
    mov     [r12 + AXI(MAX_TILES)], r14d
    mov     [r12 + AXI(N_X_ROWS)], r13d
    mov     rdx, [rbp + CbGpuWs.axflg]
    mov     [r12 + AXI(GLOBAL_SCRATCH)], rdx
    mov     edx, [rbp + CbGpuWs.ax_epoch]   ; (u64: the upper half 0)
    mov     [r12 + AXI(PROFILE_SCRATCH)], rdx
    mov     rdx, [r15 + ErgoLayer.exp_dn_s]
    mov     [r12 + AXI(WPHASE)], rdx
%undef AXI
    mov     esi, CK_ASM_DN_IODC
    mov     r13d, r14d
    shl     r13d, 6 + 7             ; max_tiles x 64 workgroups x 128
    mov     r14d, ERGO_MOE_DN_M16_N128_K512_IODC_LDS
.dn_go:
    mov     edi, ebx
    call    cb_get_kern
    mov     rsi, rax
    mov     rdx, r12
    mov     ecx, r13d
    mov     edi, ebx
    mov     r8d, ERGO_ASM_MOE_DN_SX_BLOCK_X
    mov     r9d, r14d
    cmp     dword [rsp + 4], 0
    jne     .dn_nb
    call    kfd_mgpu_enqueue
    jmp     .dn_ret
.dn_nb:
    call    kfd_mgpu_enqueue_nobar
.dn_ret:
    add     rsp, 8
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbp
    pop     rbx
    ret
