; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT

; ============================================================================
; mistral5_nano/main.asm — Pure-ASM RDNA4 (gfx1201) TP=1 / TP=2 Engine for
;   Mistral 5 Nano (NemoChonk-Nano-95B-A7B-Preview-EXL3-INT8)
;
; Zero libc, zero ROCm, zero HIP, zero C code. Direct /dev/kfd PM4 multi-GPU.
; Supports:
;   --model <dir>       Path to 6-shard Kusuriya EXL3-INT8 checkpoint
;   --tp 1|2            Tensor/Expert Parallelism (default: auto 2 if >=2 GPUs)
;   --ids-file <path>   Binary u32-LE prompt token IDs
;   --max-new <N>       Number of tokens to generate (default: 64)
;   --no-mtp            Disable MTP-3 speculative decoding (plain B=1 decode)
;   --seq-prefill       Use B=1 token-by-token prefill instead of B=4 chunks
;   --dump-layer <L>    Dump FP32 state after layer L (0..43 streams, 44 final_norm)
;   --dump-out <path>   Output path for --dump-layer (default: m5_dump.bin)
; ============================================================================
bits 64
default rel

%include "kfd_consts.inc"
%include "m5_consts.inc"
%include "weight_stream_consts.inc"

extern kfd_mgpu_init, kfd_mgpu_count, kfd_mgpu_fini, kfd_mgpu_p2p
extern kfd_mgpu_vram_bytes
extern kfd_mgpu_alloc_vram, kfd_mgpu_alloc_vram_p2p, kfd_mgpu_alloc_gtt, kfd_mgpu_alloc_shared
extern kfd_mgpu_upload, kfd_mgpu_download, kfd_mgpu_load_code
extern kfd_mgpu_enqueue, kfd_mgpu_enqueue_nobar, kfd_mgpu_enqueue_sys
extern kfd_mgpu_kick_all, kfd_mgpu_sync, kfd_mgpu_sync_all
extern kfd_print_str, kfd_print_hex64

extern m5_load_model, m5_embed_token, m5_probe_config
extern g_m5_layers, g_m5_globals, g_m5_tp, g_m5_layer_flags, g_m5_cfg
extern g_ws_no_stream, g_ws_vram_gb_opt, g_ws_ram_gb_opt, g_ws_mode_opt, g_ws_odirect_opt
extern g_ws_active, g_ws_pool_a_slots, g_ws_pool_a_va, g_ws_pool_b_va, g_ws_ptr_table
extern g_stq_shard_fds, g_stq_n_shards, g_stq_ws_recs

extern ws_meta_size, ws_init, ws_destroy, ws_preload_host, ws_poll
extern ws_prefetch_batch, ws_prefetch_h2d_only, ws_wait_batch, ws_unpin_batch, ws_get_stats
extern ws_set_rec, ws_set_rec_file
extern ws_kfd_copy_init, ws_kfd_copy_submit, ws_kfd_copy_flush
extern ws_kfd_copy_done, ws_kfd_copy_fini

%ifndef SYS_exit_group
%define SYS_exit_group      231
%endif
%ifndef O_WRONLY
%define O_WRONLY            1
%endif
%ifndef O_CREAT
%define O_CREAT             64
%endif
%ifndef O_TRUNC
%define O_TRUNC             512
%endif
%ifndef MAP_PRIVATE
%define MAP_PRIVATE         2
%endif
%ifndef MAP_ANONYMOUS
%define MAP_ANONYMOUS       0x20
%endif

; Extra activation scratch offsets (sized for Flash-422B D=5632, B<=8)
%define ACT_FINAL_NORM      M5_ALIGN64(ACT_TOTAL_BYTES)
%define ACT_MTP_H_CUR       (ACT_FINAL_NORM + 196608)
%define ACT_MTP_EMB         (ACT_MTP_H_CUR + 196608)
%define ACT_ARENA_BYTES     (((ACT_MTP_EMB + 196608) + 0xFFFFF) & ~0xFFFFF)

; 2-bit head_screen scratch buffers inside unused ACT_LOGITS (4 MiB)
%define ACT_HS_XQ8          (ACT_LOGITS + 0)            ; 16 KiB (4 * 3840 B)
%define ACT_HS_PVAL         (ACT_LOGITS + 16384)        ; 32 KiB (4 * 2048 * 4 B)
%define ACT_HS_PIDX         (ACT_LOGITS + 49152)        ; 32 KiB (4 * 2048 * 4 B)
%define ACT_HS_HOTC         (ACT_LOGITS + 81920)        ; 4 KiB  (4 * 256 * 4 B)
%define ACT_HS_HOTR         (ACT_LOGITS + 86016)        ; 4 KiB  (4 * 256 * 4 B)
; Per-GPU hot chunk budget: TP=2 uses H=32 (4,096 rows/GPU = 8,192 total),
; TP=1 uses H=64 (8,192 rows total), configured at init in g_hs_top_h / g_hs_top_h_log2.
%define M5_HS_CHUNK_BYTES   104448                      ; 24 groups * 4352 B/group

; Per-layer DSA KV + Indexer cache offsets are computed dynamically at init
; from g_max_seq (supports up to M5_MAX_SEQ_LIMIT = 1,064,960 = 1M + 16K).

; Shared coherent GTT layout (8 MiB = 0x800000)
%define GTT_TOTAL_BYTES     0x800000
%define GTT_KA_LIMIT        0x400000            ; 4 MiB = 16,384 x 256B kernarg slots
%define GTT_AR_STATUS       0x500000            ; 4 KiB
%define GTT_ARGMAX_OUT      0x501000            ; 4 KiB (slot*128 + rank*64 + tok*8 -> {f32 val, u32 idx})
%define GTT_DRAFT_TOKS      0x501E00            ; 64 B (u32[4] GPU-written draft_toks[cur, d0, d1, d2])
%define GTT_EMB_STAGE       0x502000            ; 128 KiB (f32[8, 3072] CPU->GPU coherent)
%define GTT_WS_DEC_LOG      0x530000            ; 24 KiB (48 x u32[128] routed expert logs)
%define GTT_WS_PF_HIST      0x540000            ; 80 KiB (40 x u32[512] prefill histograms)
%define GTT_WS_COPY_BIN     0x560000            ; 4 KiB (k_stream_copy executable coherent GTT)

%define MAX_PROMPT_TOKS     M5_MAX_SEQ_LIMIT
%define MAX_GEN_TOKS        32768
%define M5_EOS_ID           2

; ============================================================================
; Embedded RDNA4 (gfx1201) kernel binaries (single 256B-aligned code arena)
; ============================================================================
section .rodata

align 256
k_code_start:
%macro KBIN 2
align 256
%1: incbin %2
%endmacro

KBIN k_exl3_k12,        "build/k_m5_exl3_k12.bin"
KBIN k_exl3_k12_crelu2, "build/k_m5_exl3_k12_crelu2.bin"
KBIN k_moe_w1,          "build/k_m5_moe_w1_k6.bin"
KBIN k_moe_w2,          "build/k_m5_moe_w2_k7.bin"
KBIN k_lmhead,          "build/k_m5_i8w32_lmhead.bin"
KBIN k_lmhead_red,      "build/k_m5_lmhead_reduce_tp.bin"
KBIN k_bf16_gemv,       "build/k_m5_bf16_gemv.bin"
KBIN k_wide_rw,         "build/k_m5_wide_rw.bin"
KBIN k_ar_pair,         "build/k_m5_ar_pair.bin"
KBIN k_ar_wide_write,   "build/k_m5_ar_wide_write.bin"
KBIN k_gdp3_step,       "build/k_m5_gdp3_step.bin"
KBIN k_dsa_kv_idx,      "build/k_m5_dsa_kv_idx.bin"
KBIN k_dsa_score,       "build/k_m5_dsa_score_topk.bin"
KBIN k_dsa_mqa,         "build/k_m5_dsa_mqa.bin"
KBIN k_router_top10,    "build/k_m5_router_top10.bin"
KBIN k_init_wide,       "build/k_m5_init_wide.bin"
KBIN k_splitk_red,      "build/k_m5_splitk_reduce.bin"
KBIN k_rmsnorm,         "build/k_m5_rmsnorm.bin"
KBIN k_gdp_rollback,    "build/k_m5_gdp_rollback.bin"
global k_vram_copy
KBIN k_vram_copy,       "build/k_m5_vram_copy.bin"
KBIN k_build_hs,        "build/k_m5_build_head_screen.bin"
KBIN k_quant_q8,        "build/k_m5_quant_x_q8_1.bin"
KBIN k_hs_screen,       "build/k_m5_head_screen_2bit.bin"
KBIN k_hs_pick,         "build/k_m5_head_pick_toph.bin"
KBIN k_hs_verify,       "build/k_m5_head_verify_i8w32.bin"
KBIN k_argmax_embed,    "build/k_m5_argmax_embed.bin"
KBIN k_zero_vram,       "build/k_m5_zero_vram.bin"
KBIN k_pf_exl3_k12,     "build/k_m5_pf_exl3_k12.bin"
KBIN k_pf_exl3_crelu2,  "build/k_m5_pf_exl3_k12_crelu2.bin"
KBIN k_pf_bf16_gemm,    "build/k_m5_pf_bf16_gemm.bin"
KBIN k_pf_router_sort,  "build/k_m5_pf_router_sort.bin"
KBIN k_pf_moe_w1,       "build/k_m5_pf_moe_w1_k6.bin"
KBIN k_pf_moe_w2,       "build/k_m5_pf_moe_w2_k7.bin"
KBIN k_pf_gdp3_chunk,   "build/k_m5_pf_gdp3_chunk.bin"
KBIN k_pf_dsa_flash,    "build/k_m5_pf_dsa_flash.bin"
KBIN k_pf_embed,        "build/k_m5_pf_embed.bin"
KBIN k_pf_ar_wide_write,"build/k_m5_pf_ar_wide_write.bin"
KBIN k_f6_deq,          "build/k_fast6_g1_dequant_rows.bin"
KBIN k_f6_gemv,         "build/k_fast6_g1_gemv.bin"
KBIN k_f6_qx,           "build/k_fast6_g1_quant_x.bin"
KBIN k_f6_pf,           "build/k_fast6_g1_pf_wmma.bin"
KBIN k_f6_bhs,          "build/k_fast6_g1_build_head_2bit.bin"
KBIN k_f6_hv,           "build/k_fast6_g1_head_verify.bin"
KBIN k_stq_hs,          "build/k_stq_head_screen_2bit.bin"
KBIN k_stq_pick,        "build/k_stq_head_pick_toph.bin"
KBIN k_stq_w1,          "build/k_stq_pair1_m5_w1_crelu2.bin"
KBIN k_stq_w2,          "build/k_stq_pair1_m5_w2.bin"
KBIN k_stq_pf_w1,       "build/k_stq_pair1_m5_pf_w1_crelu2.bin"
KBIN k_stq_pf_w2,       "build/k_stq_pair1_m5_pf_w2.bin"
align 256
times 4096 db 0
k_code_end:
K_CODE_SZ equ (k_code_end - k_code_start)

align 256
k_stream_copy_bin: incbin "build/k_stream_copy.bin"
k_stream_copy_end:
K_STREAM_COPY_SZ equ (k_stream_copy_end - k_stream_copy_bin)

; Default CLI strings and test prompt ("17 * 23 =")
def_model_dir:  db '/home/tea/plasm-work/models/NemoChonk-Nano-95B-A7B-Preview-EXL3-INT8',0
def_dump_out:   db 'm5_dump.bin',0
opt_model:      db '--model',0
opt_tp:         db '--tp',0
opt_ids_file:   db '--ids-file',0
opt_max_new:    db '--max-new',0
opt_no_mtp:     db '--no-mtp',0
opt_seq_pref:   db '--seq-prefill',0
opt_dump_layer: db '--dump-layer',0
opt_dump_out:   db '--dump-out',0
opt_profile:    db '--profile',0
opt_exact_lmh:  db '--exact-lmhead',0
opt_ar_fp16:    db '--ar-fp16',0
opt_serve:      db '--serve',0
opt_temp:       db '--temp',0
opt_top_p:      db '--top-p',0
opt_top_k:      db '--top-k',0
opt_min_p:      db '--min-p',0
opt_seed:       db '--seed',0
opt_pf_chunk:   db '--pf-chunk',0
opt_max_seq:    db '--max-seq',0
opt_no_stream:  db '--no-stream',0
opt_ws_vram_gb: db '--stream-vram-gb',0
opt_ws_ram_gb:  db '--stream-ram-gb',0
opt_ws_mode:    db '--stream-mode',0
opt_ws_odirect: db '--stream-odirect',0
opt_ws_promote: db '--stream-promote',0
opt_no_lm:      db '--no-layer-major',0
s_ws_m_ram:     db 'ram',0
s_ws_m_ssd:     db 'ssd',0
s_ws_m_uni:     db 'unified',0
env_model_pfx:  db 'PLASM_MODEL_DIR=',0
env_maxseq_pfx: db 'PLASM_MAX_SEQ=',0
m_ctx:          db 'C:',0
m_ready:        db 'READY',10,0
c_hex_digits:   db '0123456789abcdef'
m_srv_dec:      db 'Decoded tokens: ',0
m_srv_steps:    db 'MTP steps: ',0
m_srv_ms:       db 'Decode time (ms): ',0

align 8
c_f32_neg18:    dd 0xC1900000               ; -18.0f
c_f32_neg104:   dd -104.0                   ; expf rounds to zero below this point
c_f32_2m24:     dd 0x33800000               ; 2^-24
c_f32_one:      dd 0x3F800000               ; 1.0f
c_f32_log2e:    dd 0x3FB8AA3B               ; 1.44269504f
c_f32_ln2_hi:   dd 0x3F318000               ; 0.693359375f
c_f32_ln2_lo:   dd 0xB95E8083               ; -2.12194440e-4f
c_f32_c2:       dd 0x3F000000               ; 0.5f
c_f32_c3:       dd 0x3E2AAAAB               ; 1/6
c_f32_c4:       dd 0x3D2AAAAB               ; 1/24
c_f32_c5:       dd 0x3C088889               ; 1/120
c_f64_scale53:  dq 0x3CA0000000000000       ; 2^-53
c_shell_gaps:   dd 204525, 90900, 40400, 17956, 7980, 3548, 1577, 701, 301, 132, 57, 23, 10, 4, 1, 0

align 4
def_prompt_ids: dd 1, 2098, 1549, 1032, 2362, 1354
DEF_PROMPT_LEN  equ 6

m_banner:       db '[m5] model=',0
m_tp:           db ' tp=',0
m_mtp:          db ' mtp=',0
m_plen:         db ' prompt_len=',0
m_maxnew:       db ' max_new=',0
m_maxseq:       db ' max_seq=',0
m_nl:           db 10,0
m_sp:           db ' ',0
m_load_ms:      db '[m5] load_ms=',0
m_pref_1:       db '[m5] prefill_tok=',0
m_pref_2:       db ' prefill_ms=',0
m_pref_3:       db ' prefill_tok_s=',0
m_mtp_d0:       db '[m5] mtp_first_draft: d0=',0
m_mtp_d1:       db ' d1=',0
m_mtp_d2:       db ' d2=',0
m_gen_hdr:      db '[m5] generated_ids:',0
m_dec_1:        db '[m5] decode_tok=',0
m_dec_2:        db ' decode_ms=',0
m_dec_3:        db ' decode_tok_s=',0
m_dec_4:        db ' steps=',0
m_dec_5:        db ' drafted=',0
m_dec_6:        db ' accepted=',0
m_dec_7:        db ' accept_pct=',0
m_ws_ban1:      db '[m5] ws: mode=RAM->VRAM pool_a_slots=',0
m_ws_ban1_ssd:  db '[m5] ws: mode=SSD->RAM->VRAM pool_a_slots=',0
m_ws_ban1_uni:  db '[m5] ws: mode=SSD->Unified pool_b_slots=',0
m_ws_ban2:      db ' (',0
m_ws_ban3:      db ' MiB) pool_b_slots=',0
m_ws_ban4:      db ' MiB) promote_thresh=',0
m_ws_ban4_uni:  db ' MiB) odirect=',0
m_ws_dec_hdr:   db '[m5] ws_decode: vram_hits=',0
m_ws_tot_hdr:   db '[m5] ws_total: vram_hits=',0
m_ws_st_m:      db ' vram_misses=',0
m_ws_st_p:      db ' hit_pct=',0
m_ws_st_h:      db ' h2d_prom=',0
m_ws_st_e:      db ' vram_evict=',0
m_ws_pb_dec_h:  db '[m5] ws_pool_b_decode: host_hits=',0
m_ws_pb_tot_h:  db '[m5] ws_pool_b_total: host_hits=',0
m_ws_u_dec_h:   db '[m5] ws_decode: host_hits=',0
m_ws_u_tot_h:   db '[m5] ws_total: host_hits=',0
m_ws_pb_m:      db ' host_misses=',0
m_ws_pb_r:      db ' ssd_reads=',0
m_ws_pb_mb:     db ' ssd_mb=',0
m_ws_pb_e:      db ' host_evict=',0
m_ws_pb_u:      db ' uring=',0
m_dumped:       db '[m5] dumped layer ',0
m_to:           db ' to ',0
m_err_fatal:    db '[m5] FATAL code=0x',0
m_err_ar:       db '[m5] FATAL Lamport AllReduce status=',0
m_prof_hdr:     db '[m5] === PROFILE (us/step, sync_oh_us=',0
m_prof_hdr2:    db ') ===',10,0
m_prof_end:     db ' us (calls=',0
m_prof_end2:    db ')',10,0

%define PROF_N_BUCKETS 22
p_name_0:  db '  00 embed_init     : ',0
p_name_1:  db '  01 moe_pre(g+dn)  : ',0
p_name_2:  db '  02 moe_router     : ',0
p_name_3:  db '  03 moe_w1_k6      : ',0
p_name_4:  db '  04 moe_w2_k7+red  : ',0
p_name_5:  db '  05 gdp_qkvg_db    : ',0
p_name_6:  db '  06 gdp_step       : ',0
p_name_7:  db '  07 gdp_wo         : ',0
p_name_8:  db '  08 dsa_qkv_idxk   : ',0
p_name_9:  db '  09 dsa_attn_mqa   : ',0
p_name_10: db '  10 dsa_wo         : ',0
p_name_11: db '  11 mix_ar_ww      : ',0
p_name_12: db '  12 ffn_rd_w1      : ',0
p_name_13: db '  13 ffn_w2         : ',0
p_name_14: db '  14 moe_ln_up      : ',0
p_name_15: db '  15 ffn_ar_ww      : ',0
p_name_16: db '  16 final_norm     : ',0
p_name_17: db '  17 trunk_lmhead   : ',0
p_name_18: db '  18 mtp_draft_body : ',0
p_name_19: db '  19 mtp_draft_lmh  : ',0
p_name_20: db '  20 gdp_rollback   : ',0
p_name_21: db '  21 mtp_hist       : ',0
align 8
p_names:
    dq p_name_0, p_name_1, p_name_2, p_name_3, p_name_4, p_name_5
    dq p_name_6, p_name_7, p_name_8, p_name_9, p_name_10, p_name_11
    dq p_name_12, p_name_13, p_name_14, p_name_15, p_name_16, p_name_17
    dq p_name_18, p_name_19, p_name_20, p_name_21

; ============================================================================
; BSS State
; ============================================================================
section .bss
alignb 64

; CLI config
g_model_dir:        resq 1
g_ids_file:         resq 1
g_dump_out:         resq 1
g_opt_tp:           resd 1
g_max_new:          resd 1
g_no_mtp:           resd 1
g_seq_prefill:      resd 1
g_dump_layer:       resd 1
g_dump_armed:       resd 1
g_dump_done:        resd 1
g_profile:          resd 1
g_exact_lmhead:     resd 1
g_ar_fp16:          resd 1
g_serve:            resd 1
g_samp_temp:        resd 1          ; f32 temperature (0.0 = greedy)
g_samp_top_p:       resd 1          ; f32 nucleus top_p (1.0 = disabled)
g_samp_top_k:       resd 1          ; u32 top_k (0 = disabled)
g_samp_min_p:       resd 1          ; f32 min_p (0.0 = disabled)
g_samp_active:      resd 1          ; 1 if temp > 0.0f
g_req_no_mtp:       resd 1          ; effective no_mtp for current request (g_no_mtp | g_samp_active)
alignb 8
g_samp_seed:        resq 1          ; u64 PRNG seed
g_rng_state:        resq 1          ; SplitMix64 state
g_srv_hdr:          resd 8          ; binary serve request header (up to 32B)
g_prof_active:      resd 1
g_prof_in_trunk:    resd 1
g_prof_bkt:         resd 1
g_hs_top_h:         resd 1          ; 64 (TP1) or 32 (TP2)
g_hs_top_h_log2:    resd 1          ; 6 (TP1) or 5 (TP2)
g_prof_t0:          resq 1
g_prof_ns:          resq PROF_N_BUCKETS
g_prof_cnt:         resq PROF_N_BUCKETS

; Multi-GPU runtime handles & memory bases
g_tp:               resd 1
g_gdp_h_loc:        resd 1
g_dsa_h_loc:        resd 1
g_gdp_live_stride:  resd 1
g_gdp_snap_stride:  resd 1
g_ka_cursor:        resq 1
g_gtt:              resq 1
g_act_vram:         resq M5_MAX_TP
g_kv_vram:          resq M5_MAX_TP
g_gdp_live:         resq M5_MAX_TP
g_gdp_snap:         resq M5_MAX_TP
g_w2bit_vram:       resq M5_MAX_TP
g_p2p_inbox:        resq M5_MAX_TP
g_pf_scratch:       resq M5_MAX_TP
g_pf_p2p_inbox:     resq M5_MAX_TP
g_idx_scores_vram:  resq M5_MAX_TP
g_kv_off_k_sc:      resq 1
g_kv_off_v_fp8:     resq 1
g_kv_off_v_sc:      resq 1
g_kv_off_ki_fp8:    resq 1
g_kv_off_ki_sc:     resq 1
g_kv_layer_stride:  resq 1
g_kv_total_bytes:   resq 1
g_pf_scratch_bytes: resq 1
g_idx_scores_bytes: resq 1
g_max_seq:          resd 1
g_max_seq_explicit: resd 1
g_serve_max_total:  resd 1
g_pf_chunk:         resd 1
g_call_pf_p2p:      resd 1
g_call_p2p:         resd 1

; Sequence & MTP state
g_trunk_pos:        resd 1
g_mtp_pos:          resd 1
g_prompt_len:       resd 1
g_gen_len:          resd 1
g_first_draft_done: resd 1
g_cur_tok:          resd 1
g_draft_toks:       resd 4          ; [cur_tok, d0, d1, d2]
g_ver_toks:         resd 4          ; [v0, v1, v2, v3]

; Timings & stats
g_t0_ns:            resq 1
g_t_load_ns:        resq 1
g_t_prefill_ns:     resq 1
g_t_decode_ns:      resq 1
g_decode_steps:     resq 1
g_mtp_drafted:      resq 1
g_mtp_accepted:     resq 1

ts0:                resq 2
g_num_buf:          resb 64
alignb 64
g_prompt_ids:       resd MAX_PROMPT_TOKS
g_gen_ids:          resd MAX_GEN_TOKS
g_dump_buf:         resb 3 * M5_MAX_DIM * 4
alignb 64
g_logits_buf:       resd M5_VOCAB
g_cand_val:         resd M5_VOCAB
g_cand_idx:         resd M5_VOCAB
g_cand_prob:        resd M5_VOCAB

; Dynamic Pool A VRAM + Pool B RAM weight streaming state
alignb 64
g_ws:               resb WsEngine_size
alignb 64
g_ws_copy:          resb 128            ; WsKfdCopy_size = 128 B
g_ws_stats_pref:    resb WsStats_size
g_ws_stats_cur:     resb WsStats_size
g_ws_meta_ptr:      resq 1
g_ws_meta_sz:       resq 1
g_ws_inited:        resd 1
g_ws_promote_thresh: resd 1
g_ws_promote_explicit: resd 1
g_ws_mtp_slot:      resd 1
g_ws_pinned_cnt:    resd 1
g_ws_need_gl2_inv:  resd 1
g_no_layer_major:   resd 1
g_lm_pf_active:     resd 1
g_lm_ws_flags:      resd 1
g_ws_lm_pref_cnt:   resd 1
g_ws_lm_pref_moe:   resd 1
g_ws_lm_prev_act:   resd 1
g_ws_gl2_ssd_seen:  resq 1
g_pf_streams_va:    resq 1
g_lm_streams_va:    resq 1
g_lm_streams_bytes: resq 1
g_ws_batch_ids:     resd M5_WS_MAX_RECORDS
g_ws_pinned_ids:    resd 512
g_ws_lm_pref_ids:   resd M5_N_EXPERTS
g_ws_lm_new_ids:    resd M5_N_EXPERTS
g_ws_lm_counts:     resd M5_N_EXPERTS
g_ws_lm_seen:       resb M5_N_EXPERTS
g_ws_lm_next_moe:   resb M5_MAX_TOTAL_LAYERS
g_ws_prev_dec_cnt:  resd M5_MAX_MOE_TOTAL
g_ws_prev_dec_ids:  resd (M5_MAX_MOE_TOTAL * 16)
g_ws_prom_ids:      resd 1024
g_ws_warm_order:    resw (M5_MAX_MOE_TOTAL * M5_N_EXPERTS)
g_ws_bias_tmp:      resd M5_N_EXPERTS

; ============================================================================
; Code
; ============================================================================
section .text
global _start

; ----------------------------------------------------------------------------
; Fatal abort & tiny print/parse utilities
; ----------------------------------------------------------------------------
fatal:
    push rdi
    lea rdi, [m_err_fatal]
    call kfd_print_str
    pop rdi
    call kfd_print_hex64
    lea rdi, [m_nl]
    call kfd_print_str
    mov edi, 1
    mov eax, SYS_exit_group
    syscall

; get_ns() -> rax (CLOCK_MONOTONIC nanoseconds)
get_ns:
    mov edi, CLOCK_MONOTONIC
    lea rsi, [ts0]
    mov eax, SYS_clock_gettime
    syscall
    mov rax, [ts0]
    imul rax, rax, 1000000000
    add rax, [ts0 + 8]
    ret

; print_u64(rdi=val)
print_u64:
    push rbx
    lea rsi, [g_num_buf + 62]
    mov byte [rsi + 1], 0
    mov rax, rdi
    mov rbx, 10
    test rax, rax
    jnz .lp
    mov byte [rsi], '0'
    mov rdi, rsi
    call kfd_print_str
    pop rbx
    ret
.lp:
    xor edx, edx
    div rbx
    add dl, '0'
    mov [rsi], dl
    dec rsi
    test rax, rax
    jnz .lp
    lea rdi, [rsi + 1]
    call kfd_print_str
    pop rbx
    ret

; print_fixed2(rdi=val_x100): prints val_x100 / 100 with 2 decimal digits
print_fixed2:
    push rbx
    mov rax, rdi
    xor edx, edx
    mov rbx, 100
    div rbx
    push rdx
    mov rdi, rax
    call print_u64
    pop rax
    lea rdi, [g_num_buf]
    mov byte [rdi], '.'
    xor edx, edx
    mov rbx, 10
    div rbx
    add al, '0'
    add dl, '0'
    mov [rdi + 1], al
    mov [rdi + 2], dl
    mov byte [rdi + 3], 0
    call kfd_print_str
    pop rbx
    ret

; str_eq(rdi=a, rsi=b) -> eax=1 if equal else 0
str_eq:
.lp:
    mov al, [rdi]
    cmp al, [rsi]
    jne .ne
    test al, al
    jz .eq
    inc rdi
    inc rsi
    jmp .lp
.eq:
    mov eax, 1
    ret
.ne:
    xor eax, eax
    ret

; parse_i64(rdi=str) -> rax
parse_i64:
    xor eax, eax
    xor ecx, ecx
    cmp byte [rdi], '-'
    jne .lp
    mov ecx, 1
    inc rdi
.lp:
    movzx edx, byte [rdi]
    sub edx, '0'
    cmp edx, 9
    ja .done
    imul rax, rax, 10
    add rax, rdx
    inc rdi
    jmp .lp
.done:
    test ecx, ecx
    jz .pos
    neg rax
.pos:
    ret

; parse_f32(rdi=decimal str) -> xmm0 (f32)
parse_f32:
    xorpd xmm0, xmm0
    xorpd xmm1, xmm1
    mov eax, 10
    cvtsi2sd xmm2, eax          ; 10.0
    mov eax, 1
    cvtsi2sd xmm3, eax          ; frac_div = 1.0
    xor ecx, ecx                ; in_frac = 0
.lp:
    movzx edx, byte [rdi]
    test edx, edx
    jz .done
    cmp dl, '.'
    jne .dig
    mov ecx, 1
    inc rdi
    jmp .lp
.dig:
    sub edx, '0'
    cmp edx, 9
    ja .done
    cvtsi2sd xmm4, edx
    test ecx, ecx
    jnz .frac
    mulsd xmm0, xmm2
    addsd xmm0, xmm4
    inc rdi
    jmp .lp
.frac:
    mulsd xmm3, xmm2
    divsd xmm4, xmm3
    addsd xmm0, xmm4
    inc rdi
    jmp .lp
.done:
    cvtsd2ss xmm0, xmm0
    ret

; read_full(rdi=buf, esi=bytes): reads exact bytes from fd 0, else fatal 0xE0000030
read_full:
    push rbx
    push r12
    mov rbx, rdi
    mov r12d, esi
.lp:
    test r12d, r12d
    jz .ok
    xor edi, edi
    mov rsi, rbx
    mov edx, r12d
    mov eax, SYS_read
    syscall
    cmp rax, -4                 ; EINTR
    je .lp
    test rax, rax
    jle .fail
    add rbx, rax
    sub r12d, eax
    jmp .lp
.ok:
    pop r12
    pop rbx
    ret
.fail:
    mov edi, 0xE0000030
    jmp fatal

; read_hdr_or_eof() -> eax=1 with g_srv_hdr[0..1] filled, or 0 on clean EOF
read_hdr_or_eof:
.lp:
    xor edi, edi
    lea rsi, [g_srv_hdr]
    mov edx, 8
    mov eax, SYS_read
    syscall
    cmp rax, -4
    je .lp
    test rax, rax
    jz .eof
    js .fail
    cmp eax, 8
    je .ok
    lea rdi, [g_srv_hdr + rax]
    mov esi, 8
    sub esi, eax
    call read_full
.ok:
    mov eax, 1
    ret
.eof:
    xor eax, eax
    ret
.fail:
    mov edi, 0xE0000030
    jmp fatal

; emit_serve_tok(edi=tok_id) -> eax=1 if EOS hit in serve mode (do not emit), else 0
; Formats "T:<hex16>\n" into a single stack buffer and writes with EINTR/short-write retry.
emit_serve_tok:
    cmp dword [g_serve], 0
    je .not_srv
    cmp edi, M5_EOS_ID
    je .hit_eos
    push rbx
    push r12
    sub rsp, 32
    mov byte [rsp + 0], 'T'
    mov byte [rsp + 1], ':'
    mov r8d, edi                ; zero-extended 64-bit token ID
    lea r9, [c_hex_digits]
    mov ecx, 16
.hex_lp:
    mov rax, r8
    and eax, 15
    mov al, [r9 + rax]
    mov [rsp + rcx + 1], al     ; positions 17 down to 2
    shr r8, 4
    dec ecx
    jnz .hex_lp
    mov byte [rsp + 18], 10     ; '\n'
    mov rbx, rsp                ; buf ptr
    mov r12d, 19                ; remaining bytes
.wr_lp:
    test r12d, r12d
    jz .wr_done
    mov edi, 1
    mov rsi, rbx
    mov edx, r12d
    mov eax, SYS_write
    syscall
    cmp rax, -4                 ; EINTR
    je .wr_lp
    test rax, rax
    jle .wr_err
    add rbx, rax
    sub r12d, eax
    jmp .wr_lp
.wr_err:
    mov edi, 0xE0000034
    jmp fatal
.wr_done:
    add rsp, 32
    pop r12
    pop rbx
.not_srv:
    xor eax, eax
    ret
.hit_eos:
    mov eax, 1
    ret

; fast_expf_sse2(xmm0 = x <= 0.0f) -> xmm0 = expf(x) (< 1 ULP on [-18, 0])
fast_expf_sse2:
    movss xmm1, xmm0
    mulss xmm1, [c_f32_log2e]
    cvtss2si eax, xmm1          ; k = round(x * log2(e))
    cvtsi2ss xmm2, eax          ; kf = (float)k
    movss xmm3, xmm2
    mulss xmm3, [c_f32_ln2_hi]
    subss xmm0, xmm3
    mulss xmm2, [c_f32_ln2_lo]
    subss xmm0, xmm2            ; r = x - k * ln(2) in [-0.35, 0.35]
    ; Horner: 1 + r*(1 + r*(c2 + r*(c3 + r*(c4 + r*c5))))
    movss xmm1, [c_f32_c5]
    mulss xmm1, xmm0
    addss xmm1, [c_f32_c4]
    mulss xmm1, xmm0
    addss xmm1, [c_f32_c3]
    mulss xmm1, xmm0
    addss xmm1, [c_f32_c2]
    mulss xmm1, xmm0
    addss xmm1, [c_f32_one]
    mulss xmm1, xmm0
    addss xmm1, [c_f32_one]
    add eax, 127
    test eax, eax
    jle .subnormal
    shl eax, 23
    movd xmm2, eax
    mulss xmm1, xmm2
    movss xmm0, xmm1
    ret
.subnormal:
    add eax, 24                 ; form 2^(k+24) as a normal float
    shl eax, 23
    movd xmm2, eax
    mulss xmm1, xmm2
    mulss xmm1, [c_f32_2m24]
    movss xmm0, xmm1
    ret

; rng_next_f64() -> xmm0 in [0.0, 1.0) (SplitMix64, deterministic per seed)
rng_next_f64:
    mov rax, [g_rng_state]
    mov rdx, 0x9E3779B97F4A7C15
    add rax, rdx
    mov [g_rng_state], rax
    mov rcx, rax
    shr rcx, 30
    xor rax, rcx
    mov rdx, 0xBF58476D1CE4E5B9
    imul rax, rdx
    mov rcx, rax
    shr rcx, 27
    xor rax, rcx
    mov rdx, 0x94D049BB133111EB
    imul rax, rdx
    mov rcx, rax
    shr rcx, 31
    xor rax, rcx
    shr rax, 11                 ; 53-bit integer
    cvtsi2sd xmm0, rax
    mulsd xmm0, [c_f64_scale53]
    ret

; sample_or_argmax_tok() -> eax = chosen token ID
; Greedy when g_samp_active == 0; exact full-262144-vocab temp/top-k/top-p when g_samp_active != 0
sample_or_argmax_tok:
    cmp dword [g_samp_active], 0
    jne .do_sample
    xor edi, edi
    jmp read_argmax_tok

.do_sample:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 8                  ; keep 16B stack alignment across calls

    ; 1. Download exact full-vocab FP32 logits from GPU0 (+ GPU1 if TP=2) -> g_logits_buf
    xor ebx, ebx
.dl_rk:
    cmp ebx, [g_tp]
    jae .dl_done
    mov edi, ebx
    call get_global_ptr
    mov ecx, [rax + M5GlobalGPU.vocab_loc]
    shl ecx, 2                  ; bytes (524,288 TP2 / 1,048,576 TP1)
    mov eax, [rax + M5GlobalGPU.vocab_offset]
    shl eax, 2
    lea rsi, [g_logits_buf]
    add rsi, rax                ; host_dst
    lea rdx, [g_act_vram]
    mov rdx, [rdx + rbx * 8]
    add rdx, ACT_LOGITS         ; gpu_src
    mov edi, ebx
    call kfd_mgpu_download
    test eax, eax
    js .dl_err
    inc ebx
    jmp .dl_rk
.dl_err:
    mov edi, 0xE0000033
    jmp fatal

.dl_done:
    ; 2. Read global max_logit from GTT_ARGMAX_OUT -> xmm6
    mov rdx, [g_gtt]
    add rdx, GTT_ARGMAX_OUT
    movss xmm6, [rdx]
    cmp dword [g_tp], 1
    je .max_ok
    movss xmm1, [rdx + 64]
    maxss xmm6, xmm1
.max_ok:
    movss xmm7, [c_f32_one]
    divss xmm7, [g_samp_temp]   ; xmm7 = inv_temp
    ; Unrestricted sampling needs every representable weight and no ranking.
    xor ebp, ebp
    movss xmm5, [c_f32_neg104]
    cmp dword [g_samp_top_k], 0
    jne .ranked
    movss xmm0, [g_samp_min_p]
    xorps xmm1, xmm1
    ucomiss xmm0, xmm1
    ja .ranked
    movss xmm0, [g_samp_top_p]
    ucomiss xmm0, xmm1
    jbe .collect
    ucomiss xmm0, [c_f32_one]
    jae .collect
.ranked:
    mov ebp, 1
    movss xmm5, [c_f32_neg18]   ; existing log-weight cutoff for ranked sampling
.collect:
    lea r12, [g_logits_buf]
    lea r13, [g_cand_val]
    lea r14, [g_cand_idx]
    xor ebx, ebx                ; i = 0..M5_VOCAB-1
    xor r15d, r15d              ; n_cand = 0
.filt_lp:
    cmp ebx, M5_VOCAB
    jae .filt_done
    movss xmm0, [r12 + rbx * 4]
    subss xmm0, xmm6
    mulss xmm0, xmm7
    ucomiss xmm0, xmm5
    jb .filt_next
    movss [r13 + r15 * 4], xmm0
    mov [r14 + r15 * 4], ebx
    inc r15d
.filt_next:
    inc ebx
    jmp .filt_lp

.filt_done:
    test r15d, r15d
    jnz .have_cand
    ; Fallback: argmax
    xor edi, edi
    call read_argmax_tok
    jmp .s_ret

.have_cand:
    test ebp, ebp
    jz .topk_ok
    ; 4. Shell sort descending by g_cand_val (Ciura gaps)
    lea rbp, [c_shell_gaps]
.gap_lp:
    mov eax, [rbp]              ; gap
    test eax, eax
    jz .sort_done
    add rbp, 4
    cmp eax, r15d
    jae .gap_lp
    mov ecx, eax                ; i = gap
.sh_i:
    cmp ecx, r15d
    jae .gap_lp
    movss xmm0, [r13 + rcx * 4] ; key_val
    mov edx, [r14 + rcx * 4]    ; key_idx
    mov ebx, ecx                ; j = i
.sh_j:
    cmp ebx, eax
    jb .sh_ins
    mov r8d, ebx
    sub r8d, eax                ; j - gap
    movss xmm1, [r13 + r8 * 4]
    ucomiss xmm1, xmm0
    jae .sh_ins                 ; descending: stop if a[j-gap] >= key
    movss [r13 + rbx * 4], xmm1
    mov r9d, [r14 + r8 * 4]
    mov [r14 + rbx * 4], r9d
    mov ebx, r8d
    jmp .sh_j
.sh_ins:
    movss [r13 + rbx * 4], xmm0
    mov [r14 + rbx * 4], edx
    inc ecx
    jmp .sh_i

.sort_done:
    ; 5. Apply top_k
    mov eax, [g_samp_top_k]
    test eax, eax
    jz .topk_ok
    cmp r15d, eax
    cmova r15d, eax
.topk_ok:
    ; 6. Compute expf(cand_val[j]) -> g_cand_prob[j], sum total_p in xmm8 (f64)
    lea r12, [g_cand_prob]
    xorpd xmm8, xmm8            ; total_p (f64)
    xor ebx, ebx
.exp_lp:
    cmp ebx, r15d
    jae .exp_done
    movss xmm0, [r13 + rbx * 4]
    call fast_expf_sse2
    movss [r12 + rbx * 4], xmm0
    cvtss2sd xmm1, xmm0
    addsd xmm8, xmm1
    inc ebx
    jmp .exp_lp
.exp_done:
    ; 6b. Apply min_p (if 0 < min_p < 1.0): keep prob[j] >= min_p * prob[0] (always keep j=0)
    movss xmm0, [g_samp_min_p]
    xorps xmm1, xmm1
    ucomiss xmm0, xmm1
    jbe .minp_ok
    jp .minp_ok
    ucomiss xmm0, [c_f32_one]
    jae .minp_ok
    mulss xmm0, [r12]           ; thresh_p = min_p * prob[0]
    cvtss2sd xmm8, [r12]        ; new total_p starts with prob[0]
    mov ebx, 1
.minp_lp:
    cmp ebx, r15d
    jae .minp_done
    movss xmm1, [r12 + rbx * 4]
    ucomiss xmm1, xmm0
    jb .minp_done
    cvtss2sd xmm2, xmm1
    addsd xmm8, xmm2
    inc ebx
    jmp .minp_lp
.minp_done:
    mov r15d, ebx               ; n_keep >= 1
.minp_ok:
    ; 7. Apply nucleus top_p (if 0 < top_p < 1.0)
    movss xmm0, [g_samp_top_p]
    xorps xmm1, xmm1
    ucomiss xmm0, xmm1
    jbe .topp_ok
    ucomiss xmm0, [c_f32_one]
    jae .topp_ok
    cvtss2sd xmm2, xmm0
    mulsd xmm2, xmm8            ; cutoff = total_p * top_p
    xorpd xmm9, xmm9            ; cum = 0.0
    xor ebx, ebx
.topp_lp:
    cmp ebx, r15d
    jae .topp_ok
    cvtss2sd xmm1, [r12 + rbx * 4]
    addsd xmm9, xmm1
    inc ebx
    ucomisd xmm9, xmm2
    jb .topp_lp
    mov r15d, ebx               ; n_keep = ebx (>= 1)
    movsd xmm8, xmm9            ; effective total_p = cum
.topp_ok:
    ; 8. Draw u = rng_next_f64() * total_p and pick token
    call rng_next_f64
    mulsd xmm0, xmm8            ; target u in [0, total_p)
    xorpd xmm9, xmm9
    xor ebx, ebx
.pick_lp:
    cmp ebx, r15d
    jae .pick_last
    cvtss2sd xmm1, [r12 + rbx * 4]
    addsd xmm9, xmm1
    ucomisd xmm9, xmm0
    ja .pick_hit
    inc ebx
    jmp .pick_lp
.pick_last:
    mov ebx, r15d
    dec ebx
.pick_hit:
    mov eax, [r14 + rbx * 4]
.s_ret:
    add rsp, 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; reset_request_state(): resets all per-request counters and zeroes GPU GDP-3 live state
reset_request_state:
    push rbx
    mov dword [g_trunk_pos], 0
    mov dword [g_mtp_pos], 0
    mov dword [g_gen_len], 0
    mov dword [g_first_draft_done], 0
    mov dword [g_prof_active], 0
    mov dword [g_prof_in_trunk], 0
    mov qword [g_decode_steps], 0
    mov qword [g_mtp_drafted], 0
    mov qword [g_mtp_accepted], 0
    mov qword [g_t_prefill_ns], 0
    mov qword [g_t_decode_ns], 0

    xor ebx, ebx
.z_rk:
    cmp ebx, [g_tp]
    jae .z_sync
    call ka_alloc
    lea rdx, [g_gdp_live]
    mov rdx, [rdx + rbx * 8]
    mov [rax + 0x00], rdx       ; dst_vram
    mov edx, [g_gdp_live_stride]
    imul edx, [g_m5_cfg + M5Config.n_gdp_layers]
    mov [rax + 0x08], edx       ; n_bytes
    mov dword [rax + 0x0C], 0
    mov qword [rax + 0x10], 0
    mov qword [rax + 0x18], 0
    mov edi, ebx
    lea rsi, [k_zero_vram]
    mov rdx, rax
    mov ecx, (128 * 256)
    mov r8d, 256
    xor r9d, r9d
    call kfd_mgpu_enqueue_sys
    inc ebx
    jmp .z_rk
.z_sync:
    call sync_and_reset_ka
    cmp dword [g_ws_inited], 0
    je .z_done
    mov edx, [g_ws_pinned_cnt]
    test edx, edx
    jz .z_ws_clr
    lea rdi, [g_ws]
    lea rsi, [g_ws_pinned_ids]
    call ws_unpin_batch
    mov dword [g_ws_pinned_cnt], 0
.z_ws_clr:
    mov edx, [g_ws_lm_pref_cnt]
    test edx, edx
    jz .z_ws_log
    lea rdi, [g_ws]
    lea rsi, [g_ws_lm_pref_ids]
    call ws_unpin_batch
    mov dword [g_ws_lm_pref_cnt], 0
    mov dword [g_ws_lm_pref_moe], -1
.z_ws_log:
    mov dword [g_ws_need_gl2_inv], 0
    mov rdx, [g_gtt]
    add rdx, GTT_WS_DEC_LOG
    xor ecx, ecx
.z_dl_lp:
    mov rax, rcx
    shl rax, 9
    mov dword [rdx + rax], 0xFFFFFFFF
    mov dword [rdx + rax + 508], 0
    inc ecx
    cmp ecx, 48
    jb .z_dl_lp
    lea rdi, [g_ws_prev_dec_cnt]
    xor eax, eax
    mov ecx, M5_MAX_MOE_TOTAL
    rep stosd
    sfence
.z_done:
    pop rbx
    ret

; ----------------------------------------------------------------------------
; Runtime helpers: kernarg bump allocator, sync, struct accessors
; ----------------------------------------------------------------------------

; ka_alloc() -> rax = coherent GTT VA of fresh 256B kernarg slot
ka_alloc:
    mov rax, [g_ka_cursor]
    cmp rax, GTT_KA_LIMIT
    jb .ok
    mov edi, 0xE0000001
    jmp fatal
.ok:
    lea rdx, [rax + 256]
    mov [g_ka_cursor], rdx
    add rax, [g_gtt]
    ret

; sync_and_reset_ka(): wait all GPUs, check Lamport status, reset kernarg bump
sync_and_reset_ka:
    call kfd_mgpu_sync_all
    test eax, eax
    js .sync_err
    mov rax, [g_gtt]
    mov eax, [rax + GTT_AR_STATUS]
    test eax, eax
    jz .ok
    push rax
    lea rdi, [m_err_ar]
    call kfd_print_str
    pop rdi
    call print_u64
    lea rdi, [m_nl]
    call kfd_print_str
    mov edi, 9
    mov eax, SYS_exit_group
    syscall
.ok:
    mov qword [g_ka_cursor], 0
    ret
.sync_err:
    mov edi, 0xE0000002
    jmp fatal

; Lightweight profiler helpers (zero-cost when g_prof_active == 0)
; All preserve EVERY GPR
prof_begin_all:
    cmp dword [g_prof_active], 0
    je .ret
    push rax
    push rcx
    push rdx
    push rdi
    push rsi
    push r8
    push r9
    push r10
    push r11
    call kfd_mgpu_sync_all
    test eax, eax
    js .sync_err
    call get_ns
    mov [g_prof_t0], rax
    pop r11
    pop r10
    pop r9
    pop r8
    pop rsi
    pop rdi
    pop rdx
    pop rcx
    pop rax
.ret:
    ret
.sync_err:
    add rsp, 72
    mov edi, 0xE0000002
    jmp fatal

; prof_end_all(): reads bucket index from g_prof_bkt (preserves all GPRs & 16B stack alignment)
prof_end_all:
    cmp dword [g_prof_active], 0
    je .ret
    push rax
    push rcx
    push rdx
    push rdi
    push rsi
    push r8
    push r9
    push r10
    push r11
    call kfd_mgpu_sync_all
    test eax, eax
    js .sync_err
    call get_ns
    mov rdx, rax
    sub rax, [g_prof_t0]
    mov [g_prof_t0], rdx
    mov ecx, [g_prof_bkt]
    lea r8, [g_prof_ns]
    add [r8 + rcx * 8], rax
    lea r8, [g_prof_cnt]
    inc qword [r8 + rcx * 8]
    pop r11
    pop r10
    pop r9
    pop r8
    pop rsi
    pop rdi
    pop rdx
    pop rcx
    pop rax
.ret:
    ret
.sync_err:
    add rsp, 72
    mov edi, 0xE0000002
    jmp fatal

; prof_end_r0(): syncs GPU0 only when g_prof_in_trunk != 0 (reads bucket from g_prof_bkt)
prof_end_r0:
    cmp dword [g_prof_in_trunk], 0
    je .ret
    push rax
    push rcx
    push rdx
    push rdi
    push rsi
    push r8
    push r9
    push r10
    push r11
    xor edi, edi
    call kfd_mgpu_sync
    call get_ns
    mov rdx, rax
    sub rax, [g_prof_t0]
    mov [g_prof_t0], rdx
    mov ecx, [g_prof_bkt]
    lea r8, [g_prof_ns]
    add [r8 + rcx * 8], rax
    lea r8, [g_prof_cnt]
    inc qword [r8 + rcx * 8]
    pop r11
    pop r10
    pop r9
    pop r8
    pop rsi
    pop rdi
    pop rdx
    pop rcx
    pop rax
.ret:
    ret

%macro PROF_BEGIN 0
    cmp dword [g_prof_active], 0
    je %%sk
    call prof_begin_all
%%sk:
%endmacro

%macro PROF_END_ALL 1
    cmp dword [g_prof_active], 0
    je %%sk
    mov dword [g_prof_bkt], %1
    call prof_end_all
%%sk:
%endmacro

%macro PROF_END_R0 2                ; rank_reg32, bucket
    cmp dword [g_prof_in_trunk], 0
    je %%sk
    test %1, %1
    jnz %%sk
    mov dword [g_prof_bkt], %2
    call prof_end_r0
%%sk:
%endmacro

print_profile_table:
    push rbx
    push r12
    push r13
    push r14
    ; Measure 100 empty kfd_mgpu_sync_all calls for sync_oh_us
    call get_ns
    mov r12, rax
    mov ebx, 100
.cal:
    call kfd_mgpu_sync_all
    test eax, eax
    js .sync_err
    dec ebx
    jnz .cal
    call get_ns
    sub rax, r12                ; ns for 100 syncs -> ns/1000 = us*100
    xor edx, edx
    mov rcx, 1000
    div rcx                     ; us * 100 per sync
    mov r13, rax

    lea rdi, [m_prof_hdr]
    call kfd_print_str
    mov rdi, r13
    call print_fixed2
    lea rdi, [m_prof_hdr2]
    call kfd_print_str

    mov r12, [g_decode_steps]
    test r12, r12
    jnz .st_ok
    mov r12, 1
.st_ok:
    xor ebx, ebx
.lp:
    cmp ebx, PROF_N_BUCKETS
    jae .done
    lea rax, [g_prof_cnt]
    mov r14, [rax + rbx * 8]
    test r14, r14
    jz .next
    lea rax, [p_names]
    mov rdi, [rax + rbx * 8]
    call kfd_print_str
    ; print (g_prof_ns[b] / steps) in us with 2 decimals => ns / (steps * 10)
    lea rax, [g_prof_ns]
    mov rax, [rax + rbx * 8]
    xor edx, edx
    mov rcx, r12
    imul rcx, rcx, 10
    div rcx
    mov rdi, rax
    call print_fixed2
    lea rdi, [m_prof_end]
    call kfd_print_str
    mov rax, r14
    xor edx, edx
    div r12
    mov rdi, rax
    call print_u64
    lea rdi, [m_prof_end2]
    call kfd_print_str
.next:
    inc ebx
    jmp .lp
.done:
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.sync_err:
    pop r14
    pop r13
    pop r12
    pop rbx
    mov edi, 0xE0000002
    jmp fatal

; get_layer_ptr(edi=rank, esi=L) -> rax = &g_m5_layers[rank][L]
get_layer_ptr:
    mov eax, edi
    imul rax, rax, M5_MAX_TOTAL_LAYERS
    mov edx, esi
    add rax, rdx
    imul rax, rax, M5LayerGPU_size
    lea rdx, [g_m5_layers]
    add rax, rdx
    ret

; get_global_ptr(edi=rank) -> rax = &g_m5_globals[rank]
get_global_ptr:
    mov eax, edi
    imul rax, rax, M5GlobalGPU_size
    lea rdx, [g_m5_globals]
    add rax, rdx
    ret

; get_kv_base(edi=rank, esi=dsa_idx) -> rax = g_kv_vram[rank] + dsa_idx * g_kv_layer_stride
get_kv_base:
    lea rdx, [g_kv_vram]
    mov rax, [rdx + rdi * 8]
    mov ecx, esi
    imul rcx, [g_kv_layer_stride]
    add rax, rcx
    ret

; ----------------------------------------------------------------------------
; Kernel Enqueue Wrappers (all preserve rbx, rbp, r12-r15)
; ----------------------------------------------------------------------------

; enq_exl3_k12(edi=rank, rsi=&Exl3W, rdx=y_va, rcx=x_va, r8d=n_tok,
;              r9d=(split_k<<8)|flags: bit0=crelu2, bit1=nobar, bit2=tmp_hi)
enq_exl3_k12:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    mov r12d, edi               ; rank
    mov r13, rsi                ; &Exl3W
    mov r14, rdx                ; y_va (final dst)
    mov r15, rcx                ; x_va
    mov ebx, r8d                ; n_tok
    mov ebp, r9d                ; (split_k << 8) | flags

    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    jne .stq_f6_gemv

    call ka_alloc
    mov r8, rax                 ; ka

    mov eax, [r13 + Exl3W.dims]
    mov ecx, eax
    and ecx, 0xFFFF             ; ecx = N_loc
    shr eax, 16                 ; eax = K_loc

    mov r10d, ebp
    shr r10d, 8                 ; r10d = split_k
    cmp r10d, 1
    jbe .single_k

    ; Clamp split_k <= total_kb = K_loc / 128
    mov r11d, eax
    shr r11d, 7                 ; r11d = total_kb
    cmp r10d, r11d
    cmova r10d, r11d
    cmp r10d, 1
    jbe .single_k

    ; Split-K path: write S partials to ACT_SPLITK_TMP [+ 1 MiB if bit2], then reduce
    push rcx                    ; [rsp+8] = N_loc
    push r10                    ; [rsp+0] = S

    lea rdx, [g_act_vram]
    mov r9, [rdx + r12 * 8]
    add r9, ACT_SPLITK_TMP
    test ebp, 4
    jz .tmp_ok
    add r9, 1048576
.tmp_ok:
    mov [r8 + 0x00], r9         ; y_f32 = tmp_va
    mov rdx, [r13 + Exl3W.trellis]
    mov [r8 + 0x08], rdx        ; trellis
    mov [r8 + 0x10], r15        ; x_f32
    mov rdx, [r13 + Exl3W.svh]
    mov [r8 + 0x18], rdx        ; svh
    mov [r8 + 0x20], ecx        ; N
    mov [r8 + 0x24], eax        ; K
    mov edx, ecx
    shl edx, 2
    mov [r8 + 0x28], edx        ; y_stride_bytes = N*4
    mov [r8 + 0x2C], ebx        ; n_tok
    mov dword [r8 + 0x30], 0
    mov dword [r8 + 0x34], 0

    ; kb_per_split = (total_kb + S - 1) / S
    lea eax, [r11d + r10d - 1]
    xor edx, edx
    div r10d
    mov [r8 + 0x38], eax        ; kb_per_split

    ; split_out_stride = n_tok * N * 4
    mov eax, ebx
    imul eax, ecx
    shl eax, 2
    mov [r8 + 0x3C], eax        ; split_out_stride
    mov rdx, [r13 + Exl3W.suh]
    mov [r8 + 0x40], rdx        ; suh
    mov qword [r8 + 0x48], 0

    ; grid_x = (N / 128) * S * 256 = (N * 2) * S
    shl ecx, 1
    imul ecx, r10d
    push r9                     ; save tmp_va
    mov edi, r12d
    lea rsi, [k_exl3_k12]       ; never FUSE_CRELU2 before splitk reduce
    mov rdx, r8
    mov r8d, 256
    mov r9d, 4096
    test ebp, 2
    jnz .sk_nobar
    call kfd_mgpu_enqueue
    jmp .sk_chk
.sk_nobar:
    call kfd_mgpu_enqueue_nobar
.sk_chk:
    test eax, eax
    js .err

    ; Enqueue k_m5_splitk_reduce unless bit 4 (skip_reduce) is set
    test ebp, 16
    jnz .sk_done_only

    call ka_alloc
    pop r9                      ; tmp_va
    pop r10                     ; S
    pop rcx                     ; N_loc
    mov [rax + 0x00], r14       ; out_f32
    mov [rax + 0x08], r9        ; in_f32 = tmp_va
    imul edx, ebx, 1
    imul edx, ecx               ; total_f32 = n_tok * N_loc
    mov [rax + 0x10], edx
    mov [rax + 0x14], r10d      ; S
    mov r11d, edx
    shl r11d, 2
    mov [rax + 0x18], r11d      ; split_stride = total_f32 * 4
    xor r11d, r11d
    mov r8d, 2
    test ebp, 1
    cmovnz r11d, r8d            ; flags = 2 (clamped_relu2) if bit 0 set
    test ebp, 8
    jz .sk_no_add
    or r11d, 4                  ; flags |= 4 (add ACT_SC_IN half/full)
    lea r8, [g_act_vram]
    mov r8, [r8 + r12 * 8]
    add r8, ACT_SC_IN
    mov [rax + 0x20], r8        ; add_ptr = ACT_SC_IN
    lea r8d, [r12d + 1]         ; 1 for rank0, 2 for rank1
    mov r9d, 3
    cmp dword [g_tp], 1
    cmove r8d, r9d              ; 3 for TP=1
    mov [rax + 0x28], r8d       ; add_mode
    mov dword [rax + 0x2C], 0
.sk_no_add:
    mov [rax + 0x1C], r11d

    ; grid_x = ((total_f32 + 255) >> 8) << 6
    lea ecx, [edx + 255]
    shr ecx, 8
    shl ecx, 6
    mov edi, r12d
    lea rsi, [k_splitk_red]
    mov rdx, rax
    mov r8d, 64
    xor r9d, r9d
    call kfd_mgpu_enqueue
    test eax, eax
    js .err
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

.sk_done_only:
    add rsp, 24                 ; pop tmp_va, S, N_loc
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

.single_k:
    mov [r8 + 0x00], r14        ; y_f32
    mov rdx, [r13 + Exl3W.trellis]
    mov [r8 + 0x08], rdx        ; trellis
    mov [r8 + 0x10], r15        ; x_f32
    mov rdx, [r13 + Exl3W.svh]
    mov [r8 + 0x18], rdx        ; svh
    mov [r8 + 0x20], ecx        ; N
    mov [r8 + 0x24], eax        ; K
    mov edx, ecx
    shl edx, 2
    mov [r8 + 0x28], edx        ; y_stride_bytes = N*4
    mov [r8 + 0x2C], ebx        ; n_tok
    mov dword [r8 + 0x30], 0
    mov dword [r8 + 0x34], 0
    mov edx, eax
    shr edx, 7                  ; kb_per_split = K / 128 (split_k = 1)
    mov [r8 + 0x38], edx
    mov dword [r8 + 0x3C], 0    ; split_out_stride = 0
    mov rdx, [r13 + Exl3W.suh]
    mov [r8 + 0x40], rdx        ; suh
    mov qword [r8 + 0x48], 0

    ; grid_x = (N / 128) * 256 = N * 2
    shl ecx, 1                  ; grid_x
    lea rsi, [k_exl3_k12]
    lea rax, [k_exl3_k12_crelu2]
    test ebp, 1
    cmovnz rsi, rax
    mov edi, r12d
    mov rdx, r8
    mov r8d, 256
    mov r9d, 4096
    test ebp, 2
    jnz .do_nobar
    call kfd_mgpu_enqueue
    jmp .chk
.do_nobar:
    call kfd_mgpu_enqueue_nobar
.chk:
    test eax, eax
    js .err
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

.stq_f6_gemv:
    ; FAST6-G1 decode GEMV (8 rows/WG: split_k=1 for N>=768 or nobar; auto pre-rotate x)
    ; ebp flags: bit0=crelu2, bit1=nobar, bit2=tmp_hi, bit3=add_sc_in,
    ;            bit5=X_ALREADY_ROTATED, bit6=ACCUMULATE_Y
    mov eax, [r13 + Exl3W.dims]
    mov ecx, eax
    and ecx, 0xFFFF             ; ecx = N
    shr eax, 16                 ; eax = K
    mov r11d, eax
    shr r11d, 7                 ; r11d = G = K / 128

    ; For 8 rows/WG, N >= 768 already launches >= 96 WGs (> 64 R9700 / 40 Halo CUs).
    ; Keep sk_shift = 0 unless N < 768 and !nobar and split_k requested.
    xor edx, edx                ; sk_shift = 0
    cmp ecx, 768
    jae .f6_sk_ok
    test ebp, 2
    jnz .f6_sk_ok
    mov r10d, ebp
    shr r10d, 8
    cmp r10d, 4
    jb .f6_chk2
    cmp r11d, 4
    jb .f6_chk2
    mov edx, 2
    jmp .f6_sk_ok
.f6_chk2:
    cmp r10d, 2
    jb .f6_sk_ok
    cmp r11d, 2
    jb .f6_sk_ok
    mov edx, 1
.f6_sk_ok:
    ; If caller did not pre-rotate and !nobar, pre-rotate x once -> ACT_X_ROT_0
    test ebp, 32
    jnz .f6_x_ready
    test ebp, 2
    jnz .f6_x_ready
    push rcx                    ; N
    push rax                    ; K
    push rdx                    ; sk_shift
    lea rsi, [g_act_vram]
    mov rsi, [rsi + r12 * 8]
    add rsi, ACT_X_ROT_0
    mov rdx, r15                ; x_f32
    mov r15, rsi                ; use ACT_X_ROT_0 as GEMV x input
    mov r8d, eax                ; K
    mov ecx, ebx                ; B
    mov r9d, [r13 + Exl3W.k2]
    shr r9d, 16                 ; k_offset_g (nobar=0)
    mov edi, r12d
    call enq_stq_rot_x
    or ebp, 32                  ; X_ALREADY_ROTATED = 1
    pop rdx
    pop rax
    pop rcx
.f6_x_ready:
    ; Need splitk_reduce if sk_shift > 0 OR (flags & 8 = add_sc_in)
    push rcx                    ; [rsp+16] = N
    push rax                    ; [rsp+8]  = K
    push rdx                    ; [rsp+0]  = sk_shift

    mov edi, r12d
    call get_global_ptr
    mov r11, [rax + M5GlobalGPU.fd_tables] ; r11 = fd_tables

    call ka_alloc
    mov r8, rax                 ; ka
    mov rdx, [rsp + 0]          ; sk_shift
    mov rax, [rsp + 8]          ; K
    mov rcx, [rsp + 16]         ; N

    ; Destination: r14 directly if sk_shift == 0 && !(ebp & 8), else ACT_SPLITK_TMP [+1MiB if bit2]
    mov r9, r14
    test edx, edx
    jnz .f6_use_tmp
    test ebp, 8
    jz .f6_dst_ok
.f6_use_tmp:
    lea r9, [g_act_vram]
    mov r9, [r9 + r12 * 8]
    add r9, ACT_SPLITK_TMP
    test ebp, 4
    jz .f6_dst_ok
    add r9, 1048576
.f6_dst_ok:
    mov [r8 + 0x00], r9         ; y_f32
    mov r10, [r13 + Exl3W.trellis]
    mov [r8 + 0x08], r10        ; w_i32
    mov r10, [r13 + Exl3W.suh]
    mov [r8 + 0x10], r10        ; sc_f32
    mov [r8 + 0x18], r15        ; x_f32
    mov [r8 + 0x20], r11        ; tables
    mov [r8 + 0x28], ecx        ; N
    mov [r8 + 0x2C], eax        ; K
    mov r10d, [r13 + Exl3W.k2]
    mov r11d, r10d
    and r11d, 0xFFFF
    mov [r8 + 0x30], r11d       ; k_words
    mov [r8 + 0x34], ebx        ; B
    mov [r8 + 0x38], edx        ; sk_shift
    shr r10d, 16
    mov [r8 + 0x3C], r10d       ; k_offset_g
    mov r10d, ecx
    shl r10d, 2
    mov [r8 + 0x40], r10d       ; y_tok_stride = N * 4
    imul r10d, ebx
    mov [r8 + 0x44], r10d       ; y_split_stride = B * N * 4
    mov r10d, eax
    shl r10d, 2
    mov [r8 + 0x48], r10d       ; x_tok_stride = K * 4
    xor r10d, r10d
    test ebp, 32
    jz .f6_fl_norot
    or r10d, 2                  ; X_ALREADY_ROTATED
.f6_fl_norot:
    test edx, edx
    jnz .f6_fl_ok
    test ebp, 8
    jnz .f6_fl_ok
    mov r11d, ebp
    and r11d, 1                 ; direct FUSE_CRELU2
    or r10d, r11d
    test ebp, 64
    jz .f6_fl_ok
    or r10d, 4                  ; direct ACCUMULATE_Y
.f6_fl_ok:
    ; Enable ROWS_PER_WAVE_2 (16 rows/WG, 2 rows/wave sharing x_rot) when
    ; X_ALREADY_ROTATED, sk_shift == 0, B in {1, 4}, and N >= 1024 (>= 64 WGs).
    test r10d, 2
    jz .f6_grid_r1
    test edx, edx
    jnz .f6_grid_r1
    cmp ecx, 1024
    jb .f6_grid_r1
    cmp ebx, 1
    je .f6_use_r2
    cmp ebx, 4
    jne .f6_grid_r1
.f6_use_r2:
    or r10d, 8                  ; flags |= ROWS_PER_WAVE_2
    mov [r8 + 0x4C], r10d
    lea r10d, [ecx + 15]
    shr r10d, 4
    shl r10d, 8                 ; grid_x = ((N + 15) >> 4) * 256
    mov ecx, r10d
    jmp .f6_enq_go
.f6_grid_r1:
    mov [r8 + 0x4C], r10d       ; flags

    ; grid_x = (((N + 7) >> 3) << sk_shift) * 256
    lea r10d, [ecx + 7]
    shr r10d, 3
    mov cl, dl
    shl r10d, cl
    shl r10d, 8
    mov ecx, r10d
.f6_enq_go:

    push r9                     ; save dst_va (tmp_va if reducing)
    mov edi, r12d
    lea rsi, [k_f6_gemv]
    mov rdx, r8
    mov r8d, 256
    mov r9d, 12800
    test ebp, 2
    jnz .f6_nobar
    call kfd_mgpu_enqueue
    jmp .f6_chk
.f6_nobar:
    call kfd_mgpu_enqueue_nobar
.f6_chk:
    test eax, eax
    js .err

    pop r9                      ; tmp_va
    pop rdx                     ; sk_shift
    pop rax                     ; K
    pop rcx                     ; N

    test edx, edx
    jnz .f6_reduce
    test ebp, 8
    jz .f6_done
.f6_reduce:
    push rcx                    ; N
    push rdx                    ; sk_shift
    push r9                     ; tmp_va
    call ka_alloc
    pop r9                      ; tmp_va
    pop rdx                     ; sk_shift
    pop rcx                     ; N

    mov r10d, 1
    xchg ecx, edx               ; cl = sk_shift, edx = N
    shl r10d, cl                ; r10d = S = 1 << sk_shift
    mov ecx, edx                ; ecx = N

    mov [rax + 0x00], r14       ; out_f32
    mov [rax + 0x08], r9        ; in_f32
    imul edx, ebx, 1
    imul edx, ecx               ; total_f32 = B * N
    mov [rax + 0x10], edx
    mov [rax + 0x14], r10d      ; S
    mov r11d, edx
    shl r11d, 2
    mov [rax + 0x18], r11d      ; split_stride
    xor r11d, r11d
    mov r8d, 2
    test ebp, 1
    cmovnz r11d, r8d            ; bit1 = clamped_relu2
    test ebp, 8
    jz .f6_red_noadd
    or r11d, 4                  ; bit2 = add ACT_SC_IN
    lea r8, [g_act_vram]
    mov r8, [r8 + r12 * 8]
    add r8, ACT_SC_IN
    mov [rax + 0x20], r8
    lea r8d, [r12d + 1]
    mov r9d, 3
    cmp dword [g_tp], 1
    cmove r8d, r9d
    mov [rax + 0x28], r8d
    mov r8d, [g_m5_cfg + M5Config.dim]
    mov [rax + 0x2C], r8d
.f6_red_noadd:
    mov [rax + 0x1C], r11d

    lea ecx, [edx + 255]
    shr ecx, 8
    shl ecx, 6
    mov edi, r12d
    lea rsi, [k_splitk_red]
    mov rdx, rax
    mov r8d, 64
    xor r9d, r9d
    call kfd_mgpu_enqueue
    test eax, eax
    js .err
.f6_done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.err:
    mov edi, 0xE0000010
    jmp fatal

; enq_stq_rot_x(edi=rank, rsi=out_va, rdx=x_va, ecx=B, r8d=K, r9d=(nobar<<16)|k_off_g)
; Single-pass sm64_fwht128_v1 rotation via k_fast6_g1_quant_x (flags=4 ROTATE_ONLY_F32).
enq_stq_rot_x:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12d, edi               ; rank
    mov r13, rsi                ; out_va
    mov r14, rdx                ; x_va
    mov ebx, ecx                ; B
    mov r15d, r8d               ; K
    push r9                     ; [rsp] = (nobar<<16)|k_off_g

    mov edi, r12d
    call get_global_ptr
    mov r11, [rax + M5GlobalGPU.fd_tables]
    push r11                    ; [rsp] = fd_tables, [rsp+8] = (nobar<<16)|k_off_g
    call ka_alloc
    pop r11
    pop r9

    mov [rax + 0x00], r13       ; out_f32 (x_q8 slot)
    mov qword [rax + 0x08], 0
    mov [rax + 0x10], r14       ; x_f32
    mov [rax + 0x18], r11       ; fd_tables
    mov [rax + 0x20], ebx       ; M = B
    mov [rax + 0x24], r15d      ; K
    mov edx, r9d
    and edx, 0xFFFF
    mov [rax + 0x28], edx       ; k_offset_g
    mov edx, r15d
    shl edx, 2
    mov [rax + 0x2C], edx       ; x_tok_stride = K * 4
    mov dword [rax + 0x30], 4   ; flags = ROTATE_ONLY_F32
    mov dword [rax + 0x34], 0
    mov qword [rax + 0x38], 0

    mov ecx, ebx
    shl ecx, 8                  ; grid_x = B * 256
    mov edi, r12d
    lea rsi, [k_f6_qx]
    mov rdx, rax
    mov r8d, 256
    mov r10d, r9d
    mov r9d, 64
    test r10d, 0x10000
    jnz .rot_nobar
    call kfd_mgpu_enqueue
    jmp .rot_chk
.rot_nobar:
    call kfd_mgpu_enqueue_nobar
.rot_chk:
    test eax, eax
    js .rot_err
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.rot_err:
    mov edi, 0xE0000011
    jmp fatal

; enq_bf16_gemv(edi=rank, rsi=y_va, rdx=W_va, rcx=x_va, r8d=N, r9d=K,
;               r10d=y_stride, r11d=(flags<<16)|n_tok; flags bit0=acc, bit1=nobar)
enq_bf16_gemv:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12d, edi               ; rank
    mov r13, rsi                ; y
    mov r14, rdx                ; W
    mov r15, rcx                ; x
    mov ebx, r8d                ; N
    push r9                     ; K
    push r10                    ; y_stride
    push r11                    ; (flags<<16)|n_tok

    call ka_alloc
    pop r11
    pop r10
    pop r9

    mov [rax + 0x00], r13       ; y_f32
    mov [rax + 0x08], r14       ; W_bf16
    mov [rax + 0x10], r15       ; x_f32
    mov [rax + 0x18], ebx       ; N
    mov [rax + 0x1C], r9d       ; K
    mov [rax + 0x20], r10d      ; y_stride
    mov edx, r9d
    shl edx, 2
    mov [rax + 0x24], edx       ; x_stride = K*4
    mov edx, r11d
    and edx, 0xFFFF
    mov [rax + 0x28], edx       ; n_tok
    shr r11d, 16
    mov edx, r11d
    and edx, 1
    mov [rax + 0x2C], edx       ; kernel flags (bit 0 only = accumulate_into_out)

    imul ecx, ebx, 96           ; grid_x = N * 96
    mov edi, r12d
    lea rsi, [k_bf16_gemv]
    mov rdx, rax
    mov r8d, 96
    mov r9d, 64
    test r11d, 2
    jnz .do_nobar
    call kfd_mgpu_enqueue
    jmp .chk
.do_nobar:
    call kfd_mgpu_enqueue_nobar
.chk:
    test eax, eax
    js .err
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.err:
    mov edi, 0xE0000011
    jmp fatal

; enq_wide_read(edi=rank, rsi=out_f32, rdx=norm_w, rcx=read_logit, r8d=(nobar<<16)|rows)
enq_wide_read:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12d, edi
    mov r13, rsi
    mov r14, rdx
    mov r15, rcx
    mov ebx, r8d

    call ka_alloc
    lea rdx, [g_act_vram]
    mov rdx, [rdx + r12 * 8]    ; streams at ACT_S_STREAMS = 0
    mov [rax + 0x00], rdx
    mov [rax + 0x08], r13       ; out_f32
    mov qword [rax + 0x10], 0   ; out_bf16 = 0
    mov [rax + 0x18], r14       ; norm_w
    mov [rax + 0x20], r15       ; read_logit
    mov qword [rax + 0x28], 0
    mov dword [rax + 0x30], 0   ; mode = 0 (wideReadNorm)
    mov dword [rax + 0x34], 0
    mov dword [rax + 0x38], 0   ; default eps = 1e-5
    mov edx, [g_m5_cfg + M5Config.dim]
    xor ecx, ecx
    cmp edx, M5_DIM
    cmove edx, ecx
    mov [rax + 0x3C], edx

    mov ecx, ebx
    and ecx, 0xFFFF
    shl ecx, 8                  ; grid_x = rows * 256
    mov edi, r12d
    lea rsi, [k_wide_rw]
    mov rdx, rax
    mov r8d, 256
    mov r9d, 32
    test ebx, 0x10000
    jnz .do_nobar
    call kfd_mgpu_enqueue
    jmp .chk
.do_nobar:
    call kfd_mgpu_enqueue_nobar
.chk:
    test eax, eax
    js .err
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.err:
    mov edi, 0xE0000012
    jmp fatal

; enq_wide_write(edi=rank, rsi=upd_f32, rdx=write_logit, rcx=ret_logit, r8d=rows)
enq_wide_write:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12d, edi
    mov r13, rsi
    mov r14, rdx
    mov r15, rcx
    mov ebx, r8d

    call ka_alloc
    lea rdx, [g_act_vram]
    mov rdx, [rdx + r12 * 8]
    mov [rax + 0x00], rdx       ; streams
    mov [rax + 0x08], r13       ; upd
    mov qword [rax + 0x10], 0
    mov qword [rax + 0x18], 0
    mov [rax + 0x20], r14       ; write_logit
    mov [rax + 0x28], r15       ; ret_logit
    mov dword [rax + 0x30], 1   ; mode = 1 (wideWrite)
    mov dword [rax + 0x34], 1   ; flags = 1 (bf16r(upd) before wideWrite)
    mov dword [rax + 0x38], 0   ; default max_forget = 0.1
    mov edx, [g_m5_cfg + M5Config.dim]
    xor ecx, ecx
    cmp edx, M5_DIM
    cmove edx, ecx
    mov [rax + 0x3C], edx

    mov ecx, ebx
    shl ecx, 8
    mov edi, r12d
    lea rsi, [k_wide_rw]
    mov rdx, rax
    mov r8d, 256
    mov r9d, 32
    call kfd_mgpu_enqueue
    test eax, eax
    js .err
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.err:
    mov edi, 0xE0000013
    jmp fatal

; enq_rmsnorm(edi=rank, rsi=out_f32, rdx=x_in, rcx=norm_w, r8=res_in,
;             r9d=D, r10d=(out_stride<<16)|in_stride, r11d=(flags<<16)|rows)
enq_rmsnorm:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12d, edi               ; rank
    mov r13, rsi                ; out
    mov r14, rdx                ; x_in
    mov r15, rcx                ; norm_w
    mov rbx, r8                 ; res_in
    push r9                     ; D
    push r10                    ; strides
    push r11                    ; flags|rows

    call ka_alloc
    pop r11
    pop r10
    pop r9

    mov [rax + 0x00], r13       ; out_f32
    mov [rax + 0x08], r14       ; x_in
    mov [rax + 0x10], r15       ; norm_w
    mov [rax + 0x18], rbx       ; res_in
    mov [rax + 0x20], r9d       ; D
    mov edx, r10d
    and edx, 0xFFFF
    mov [rax + 0x24], edx       ; in_stride
    shr r10d, 16
    mov [rax + 0x28], r10d      ; out_stride
    mov edx, r11d
    shr edx, 16
    and edx, 0xFF
    mov [rax + 0x2C], edx       ; flags (bits [23:16]; bit 24 = nobar)
    mov dword [rax + 0x30], 0   ; default eps = 1e-5
    mov dword [rax + 0x34], 0   ; res_stride = in_stride
    mov qword [rax + 0x38], 0

    mov ecx, r11d
    and ecx, 0xFFFF
    shl ecx, 8                  ; grid_x = rows * 256
    mov edi, r12d
    lea rsi, [k_rmsnorm]
    mov rdx, rax
    mov r8d, 256
    mov r9d, 32
    test r11d, (1 << 24)
    jnz .do_nobar
    test r11d, (1 << 25)
    jnz .do_sys
    call kfd_mgpu_enqueue
    jmp .chk
.do_nobar:
    call kfd_mgpu_enqueue_nobar
    jmp .chk
.do_sys:
    call kfd_mgpu_enqueue_sys
.chk:
    test eax, eax
    js .err
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.err:
    mov edi, 0xE0000014
    jmp fatal

; enq_ar_wide_write_all(rdi=part_off, rsi=extra_off, edx=H (3072,3840,12288,15360),
;                       ecx=write_logit_field_off, r8d=ret_logit_field_off, r9d=(rows<<16)|L)
enq_ar_wide_write_all:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    mov r12, rdi                ; part_off
    mov r13, rsi                ; extra_off (0 if no tail)
    mov r14d, edx               ; H_total
    mov r15d, ecx               ; write_logit field off
    mov ebp, r8d                ; ret_logit field off
    push r9                     ; [rsp+8] = (rows << 16) | L

    ; Flash (dim != 3072) path: optional k_ar_pair (chunked <= 16384) + k_wide_rw Mode 1
    cmp dword [g_m5_cfg + M5Config.dim], M5_DIM
    jne .flash_ar_ww

    mov r11d, [g_call_p2p]
    inc dword [g_call_p2p]
    push r11                    ; [rsp+0] = call_id (>= 1)

    xor ebx, ebx                ; rank = 0..g_tp-1
.rk_lp:
    cmp ebx, [g_tp]
    jae .rk_done
    call ka_alloc
    mov r8, rax                 ; ka

    lea rax, [g_act_vram]
    mov r9, [rax + rbx * 8]     ; act_base
    mov [r8 + 0x00], r9         ; streams
    lea rax, [r9 + r12]
    mov [r8 + 0x08], rax        ; part
    mov ecx, ebx
    xor ecx, 1                  ; peer = rank ^ 1
    lea rdx, [g_p2p_inbox]
    mov rax, [rdx + rcx * 8]
    mov [r8 + 0x10], rax        ; peer_inbox
    mov rax, [rdx + rbx * 8]
    mov [r8 + 0x18], rax        ; own_inbox
    mov rax, [g_gtt]
    add rax, GTT_AR_STATUS
    mov [r8 + 0x20], rax        ; status
    mov eax, [g_tp]
    mov [r8 + 0x28], eax        ; n
    mov eax, [rsp]              ; call_id
    mov [r8 + 0x2C], eax        ; call
    mov dword [r8 + 0x30], 0    ; default 2s timeout
    mov eax, [rsp + 8]          ; (rows << 16) | (extra_flags << 8) | L
    mov edx, eax
    and eax, 0xFFFF0000
    or eax, 2                   ; flags = (rows << 16) | 2 (bf16r(upd) before wideWrite)
    cmp dword [g_ar_fp16], 0
    je .no_wire_fp16
    or eax, 4                   ; bit 2 = fp16_wire (2x smaller P2P payload, 11-bit mantissa)
.no_wire_fp16:
    shr edx, 8
    and edx, 0xFF               ; edx = extra_flags (bit3=S4, bit4=add_up_proj, bit6=S3, bit7=fused_me_pair)
    mov ecx, edx
    and ecx, 200                ; copy splitk/fused_me bits (128 | 64 | 8) directly
    or eax, ecx
    test edx, 16                ; add_up_proj?
    jz .no_up_flag
    cmp dword [g_tp], 1
    je .up_tp1_flag
    test ebx, ebx
    jnz .up_rk1_flag
    or eax, 16                  ; rank 0: lo 1536
    jmp .no_up_flag
.up_rk1_flag:
    or eax, 32                  ; rank 1: hi 1536
    jmp .no_up_flag
.up_tp1_flag:
    or eax, 48                  ; TP=1: full 3072
.no_up_flag:
    mov [r8 + 0x34], eax

    mov edi, ebx
    mov esi, [rsp + 8]
    and esi, 0xFF               ; L (0..44)
    call get_layer_ptr
    mov rdx, [rax + r15]        ; write_logit
    mov [r8 + 0x38], rdx
    mov rdx, [rax + rbp]        ; ret_logit
    mov [r8 + 0x40], rdx
    xor eax, eax
    test r13, r13
    jz .no_ex
    lea rax, [r9 + r13]         ; extra_out
.no_ex:
    mov [r8 + 0x48], rax

    ; Single-wave grid_x = (H_per_row / 128) * 32 = (H_total / rows) / 4 (768 or 960)
    mov eax, r14d
    mov ecx, [rsp + 8]
    shr ecx, 16
    xor edx, edx
    div ecx
    mov ecx, eax
    shr ecx, 2
    mov edi, ebx
    lea rsi, [k_ar_wide_write]
    mov rdx, r8
    mov r8d, 32
    xor r9d, r9d
    call kfd_mgpu_enqueue
    test eax, eax
    js .err

    inc ebx
    jmp .rk_lp
.rk_done:
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

.flash_ar_ww:
    ; [rsp] = (rows << 16) | L
    mov eax, [rsp]
    shr eax, 16                 ; rows
    imul esi, eax, 1
    imul esi, [g_m5_cfg + M5Config.dim] ; rows * D
    mov rdi, r12
    call enq_ar_pair_all
    test r13, r13
    jz .flash_ww_go
    mov eax, [rsp]
    shr eax, 16
    imul esi, eax, 1
    imul esi, [g_m5_cfg + M5Config.latent_dim] ; rows * L
    mov rdi, r13
    call enq_ar_pair_all
.flash_ww_go:
    xor ebx, ebx
.flash_ww_rk:
    cmp ebx, [g_tp]
    jae .flash_ww_done
    mov edi, ebx
    mov esi, [rsp]
    and esi, 0xFF               ; L
    call get_layer_ptr
    mov r8, rax
    lea rax, [g_act_vram]
    mov rsi, [rax + rbx * 8]
    add rsi, r12                ; upd_f32
    mov rdx, [r8 + r15]         ; write_logit
    mov rcx, [r8 + rbp]         ; ret_logit
    mov r8d, [rsp]
    shr r8d, 16                 ; rows
    mov edi, ebx
    call enq_wide_write
    inc ebx
    jmp .flash_ww_rk
.flash_ww_done:
    add rsp, 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.err:
    mov edi, 0xE0000015
    jmp fatal

; enq_ar_pair_all(rdi=buf_off, esi=H (any multiple of 128, chunked <= 16384))
; Single-wave 4-slot P2P-Push Lamport AllReduce in-place across all ranks
enq_ar_pair_all:
    cmp dword [g_tp], 1
    je .pair_tp1_ret
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    mov r12, rdi                ; buf_off
    mov r14d, esi               ; remaining H

.pair_chunk_lp:
    test r14d, r14d
    jz .pair_all_done
    mov r13d, r14d
    cmp r13d, 16384
    jbe .pair_c_ok
    mov r13d, 16384
.pair_c_ok:
    mov r15d, [g_call_p2p]
    inc dword [g_call_p2p]

    xor ebx, ebx
.rk_lp:
    cmp ebx, [g_tp]
    jae .pair_chunk_next
    call ka_alloc
    mov r8, rax

    lea rax, [g_act_vram]
    mov r9, [rax + rbx * 8]
    add r9, r12
    mov [r8 + 0x00], r9         ; out
    mov [r8 + 0x08], r9         ; part (in-place safe: loaded into regs before publish)
    mov ecx, ebx
    xor ecx, 1                  ; peer = rank ^ 1
    lea rdx, [g_p2p_inbox]
    mov rax, [rdx + rcx * 8]
    mov [r8 + 0x10], rax        ; peer_inbox
    mov rax, [rdx + rbx * 8]
    mov [r8 + 0x18], rax        ; own_inbox
    mov rax, [g_gtt]
    add rax, GTT_AR_STATUS
    mov [r8 + 0x20], rax        ; status
    mov eax, [g_tp]
    mov [r8 + 0x28], eax        ; n
    mov [r8 + 0x2C], r15d       ; call
    mov dword [r8 + 0x30], 0    ; timeout
    xor eax, eax
    cmp dword [g_ar_fp16], 0
    je .pair_f32
    mov eax, 4                  ; bit 2 = fp16_wire
.pair_f32:
    mov [r8 + 0x34], eax        ; flags
    mov [r8 + 0x38], r13d       ; H
    mov dword [r8 + 0x3C], 0

    mov ecx, r13d
    shr ecx, 2                  ; (H / 128) * 32
    mov edi, ebx
    lea rsi, [k_ar_pair]
    mov rdx, r8
    mov r8d, 32
    xor r9d, r9d
    call kfd_mgpu_enqueue
    test eax, eax
    js .err

    inc ebx
    jmp .rk_lp
.pair_chunk_next:
    mov eax, r13d
    shl rax, 2
    add r12, rax
    sub r14d, r13d
    jmp .pair_chunk_lp
.pair_all_done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
.pair_tp1_ret:
    ret
.err:
    mov edi, 0xE0000017
    jmp fatal

; ----------------------------------------------------------------------------
; Per-Rank Sub-Block Enqueue Helpers (MoE Routed, GDP-3, DSA, LM Head)
; ----------------------------------------------------------------------------

; enq_moe_routed_rank(edi=rank, esi=L, edx=B)
; Assumes ACT_SC_IN[B, 3072] is already populated
; Computes gate -> router_top10 -> down_proj -> moe_w1 -> moe_w2 -> splitk_reduce:
;   B == 1 -> writes partial latent[768] to ACT_MIXER_OUT + 12288 (for H=3840 pair AR)
;   B >  1 -> writes partial latent[B, 768] to ACT_LATENT_OUT
enq_moe_routed_rank:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    mov r12d, edi               ; rank
    mov r13d, esi               ; L
    mov r14d, edx               ; B
    call get_layer_ptr
    mov r15, rax                ; &M5LayerGPU
    lea rax, [g_act_vram]
    mov rbx, [rax + r12 * 8]    ; act_base

    ; 1. Router gate_w: [512, D] BF16 @ ACT_SC_IN -> ACT_ROUTER_LOGITS
    mov edi, r12d
    lea rsi, [rbx + ACT_ROUTER_LOGITS]
    mov rdx, [r15 + M5LayerGPU.gate_w]
    lea rcx, [rbx + ACT_SC_IN]
    mov r8d, M5_N_EXPERTS
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov r10d, (M5_N_EXPERTS * 4)
    mov r11d, r14d              ; flags=0, n_tok=B
    call enq_bf16_gemv

    ; 2. down_proj: [L, D] -> ACT_LATENT_IN (FAST6-G1 for STQ, BF16 for EXL3)
    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    jne .mr_down_f6
    mov edi, r12d
    lea rsi, [rbx + ACT_LATENT_IN]
    mov rdx, [r15 + M5LayerGPU.down_proj]
    lea rcx, [rbx + ACT_SC_IN]
    mov r8d, [g_m5_cfg + M5Config.latent_dim]
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov r10d, r8d
    shl r10d, 2
    mov r11d, r14d
    or r11d, (2 << 16)          ; nobar
    call enq_bf16_gemv
    jmp .mr_down_done
.mr_down_f6:
    ; Pre-rotate ACT_SC_IN -> ACT_X_ROT_0 concurrently with gate_w, then run zero-barrier GEMV
    mov edi, r12d
    lea rsi, [rbx + ACT_X_ROT_0]
    lea rdx, [rbx + ACT_SC_IN]
    mov ecx, r14d
    mov r8d, [g_m5_cfg + M5Config.dim]
    mov r9d, 0x10000            ; nobar=1, k_off_g=0 (concurrent with gate_w)
    call enq_stq_rot_x

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.down_proj_f6]
    lea rdx, [rbx + ACT_LATENT_IN]
    lea rcx, [rbx + ACT_X_ROT_0]
    mov r8d, r14d
    mov r9d, 32                 ; bar (waits for rot_x), X_ALREADY_ROTATED=1
    call enq_exl3_k12
.mr_down_done:
    PROF_END_R0 r12d, 1

    ; 3. k_m5_router_top10 (barrier waits for BOTH gate_w and down_proj)
    call ka_alloc
    lea rdx, [rbx + ACT_TOPK_IDS]
    mov [rax + 0x00], rdx
    lea rdx, [rbx + ACT_TOPK_W]
    mov [rax + 0x08], rdx
    lea rdx, [rbx + ACT_ROUTER_LOGITS]
    mov [rax + 0x10], rdx
    mov rdx, [r15 + M5LayerGPU.router_biases]
    mov [rax + 0x18], rdx
    lea rdx, [rbx + ACT_UNIQ_IDS]
    mov [rax + 0x20], rdx
    lea rdx, [rbx + ACT_UNIQ_MASK]
    mov [rax + 0x28], rdx
    lea rdx, [rbx + ACT_UNIQ_SLOTS]
    mov [rax + 0x30], rdx
    mov [rax + 0x38], r14d      ; n_tok
    mov edx, [g_tp]
    mov [rax + 0x3C], edx       ; tp
    mov [rax + 0x40], r12d      ; rank
    mov edx, [g_m5_cfg + M5Config.bias_on_logits]
    mov [rax + 0x44], edx
    xor rdx, rdx
    cmp dword [g_ws_active], 0
    je .mr_nolog
    mov edx, [r15 + M5LayerGPU.moe_idx]
    cmp edx, [g_m5_cfg + M5Config.n_moe_layers]
    jne .mr_slot_ok
    add edx, [g_ws_mtp_slot]
.mr_slot_ok:
    shl rdx, 9                  ; slot * 512
    add rdx, [g_gtt]
    add rdx, GTT_WS_DEC_LOG
.mr_nolog:
    mov [rax + 0x48], rdx

    mov edi, r12d
    lea rsi, [k_router_top10]
    mov rdx, rax
    mov ecx, 256
    mov r8d, 256
    mov r9d, 320
    call kfd_mgpu_enqueue
    PROF_END_R0 r12d, 2

    imul ebp, r14d, M5_TOPK_EXPERTS ; ebp = U_max = B * 10
    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    jne .mr_stq_experts

    ; 4. k_m5_moe_w1_k6 (U_max = B * 10, fused clamped_relu2)
    call ka_alloc
    lea rdx, [rbx + ACT_EXP_MID]
    mov [rax + 0x00], rdx
    mov rdx, [r15 + M5LayerGPU.exp_w1_trellis]
    mov [rax + 0x08], rdx
    mov rdx, [r15 + M5LayerGPU.exp_w1_suh]
    mov [rax + 0x10], rdx
    mov rdx, [r15 + M5LayerGPU.exp_w1_svh]
    mov [rax + 0x18], rdx
    lea rdx, [rbx + ACT_LATENT_IN]
    mov [rax + 0x20], rdx
    lea rdx, [rbx + ACT_UNIQ_IDS]
    mov [rax + 0x28], rdx
    lea rdx, [rbx + ACT_UNIQ_MASK]
    mov [rax + 0x30], rdx
    lea rdx, [rbx + ACT_UNIQ_SLOTS]
    mov [rax + 0x38], rdx
    mov edx, M5_EXP_W1_TR_STRIDE
    mov ecx, M5_STRIDE_PTR_TABLE
    cmp dword [g_ws_active], 0
    cmovne edx, ecx
    mov [rax + 0x40], edx
    mov dword [rax + 0x44], M5_LATENT_DIM
    mov dword [rax + 0x48], (M5_TOPK_EXPERTS * M5_EXPERT_HIDDEN * 4)
    mov dword [rax + 0x4C], 0

    ; grid_x = (U_max * 32) * 256
    mov ecx, ebp
    shl ecx, 13
    mov edi, r12d
    lea rsi, [k_moe_w1]
    mov rdx, rax
    mov r8d, 256
    mov r9d, 4096
    call kfd_mgpu_enqueue
    PROF_END_R0 r12d, 3

    ; 5. k_m5_moe_w2_k7:
    ;    B == 1: split_u=6, split_k_shift=2 (split_k=4 => S=24 splits, 144 WGs — zero 2x expert tail)
    ;    B >  1: split_u=16, split_k_shift=1 (split_k=2 => S=32 splits, 192 WGs)
    call ka_alloc
    lea rdx, [rbx + ACT_SPLITK_TMP]
    mov [rax + 0x00], rdx
    mov rdx, [r15 + M5LayerGPU.exp_w2_trellis]
    mov [rax + 0x08], rdx
    mov rdx, [r15 + M5LayerGPU.exp_w2_suh]
    mov [rax + 0x10], rdx
    mov rdx, [r15 + M5LayerGPU.exp_w2_svh]
    mov [rax + 0x18], rdx
    lea rdx, [rbx + ACT_EXP_MID]
    mov [rax + 0x20], rdx
    lea rdx, [rbx + ACT_TOPK_W]
    mov [rax + 0x28], rdx
    lea rdx, [rbx + ACT_UNIQ_IDS]
    mov [rax + 0x30], rdx
    lea rdx, [rbx + ACT_UNIQ_MASK]
    mov [rax + 0x38], rdx
    lea rdx, [rbx + ACT_UNIQ_SLOTS]
    mov [rax + 0x40], rdx
    mov edx, M5_EXP_W2_TR_STRIDE
    mov ecx, M5_STRIDE_PTR_TABLE
    cmp dword [g_ws_active], 0
    cmovne edx, ecx
    mov [rax + 0x48], edx
    mov [rax + 0x4C], r14d      ; n_tok = B
    mov [rax + 0x54], ebp       ; max_u = B * 10
    imul edx, r14d, (M5_LATENT_DIM * 4)
    mov [rax + 0x58], edx       ; split_out_stride = B * 3072

    cmp r14d, 1
    jne .w2_multi
    mov dword [rax + 0x50], 6   ; split_u = 6
    mov dword [rax + 0x5C], 2   ; split_k_shift = 2 (split_k = 4 => S = 24)
    mov ecx, (144 * 256)
    mov r10d, 24                ; S = 24
    jmp .w2_enq
.w2_multi:
    mov dword [rax + 0x50], 16  ; split_u = 16
    mov dword [rax + 0x5C], 1   ; split_k_shift = 1 (split_k = 2 => S = 32)
    mov ecx, (192 * 256)
    mov r10d, 32                ; S = 32
.w2_enq:
    push r10
    mov edi, r12d
    lea rsi, [k_moe_w2]
    mov rdx, rax
    mov r8d, 256
    mov r9d, 4096
    call kfd_mgpu_enqueue

    ; 6. k_m5_splitk_reduce (S=24 or 32, total_f32=B*768) -> ACT_MIXER_OUT + B*12288 (coalesced Pair AR for ALL B)
    call ka_alloc
    pop r10                     ; S
    imul rdx, r14, (M5_DIM * 4)
    lea rdx, [rbx + ACT_MIXER_OUT + rdx]
    mov [rax + 0x00], rdx
    lea rdx, [rbx + ACT_SPLITK_TMP]
    mov [rax + 0x08], rdx
    imul edx, r14d, M5_LATENT_DIM
    mov [rax + 0x10], edx       ; total_f32 = B * 768
    mov [rax + 0x14], r10d      ; S (24 or 32)
    shl edx, 2
    mov [rax + 0x18], edx       ; split_stride = B * 3072
    mov dword [rax + 0x1C], 0   ; flags = 0 (bf16r done after AR inside latent_norm)

    ; grid_x = ((B*768 + 255) / 256) * 64 = (B * 3) * 64
    imul ecx, r14d, (3 * 64)
    mov edi, r12d
    lea rsi, [k_splitk_red]
    mov rdx, rax
    mov r8d, 64
    xor r9d, r9d
    call kfd_mgpu_enqueue
    PROF_END_R0 r12d, 4

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

.mr_stq_experts:
    ; In SSD streaming modes, stage active experts via zero-drain router poll
    cmp dword [g_ws_active], 0
    je .mr_stq_w1
    cmp dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_RAM_TO_VRAM
    je .mr_stq_w1
    mov edi, [r15 + M5LayerGPU.moe_idx]
    call m5_ws_ensure_layer_experts_poll

.mr_stq_w1:
    mov edi, r12d
    call get_global_ptr
    push rax                    ; [rsp] = &M5GlobalGPU

    ; 4. k_stq_pair1_m5_w1_crelu2
    call ka_alloc
    mov r10, [rsp]
    lea rdx, [rbx + ACT_EXP_MID]
    mov [rax + 0x00], rdx       ; out_f32
    lea rdx, [rbx + ACT_LATENT_IN]
    mov [rax + 0x08], rdx       ; x_f32
    mov rdx, [r15 + M5LayerGPU.exp_desc]
    mov [rax + 0x10], rdx       ; exp_desc
    mov rdx, [r15 + M5LayerGPU.exp_slot_ptrs]
    mov [rax + 0x18], rdx       ; slot_ptrs (0 if resident)
    lea rdx, [rbx + ACT_UNIQ_IDS]
    mov [rax + 0x20], rdx
    lea rdx, [rbx + ACT_UNIQ_MASK]
    mov [rax + 0x28], rdx
    lea rdx, [rbx + ACT_UNIQ_SLOTS]
    mov [rax + 0x30], rdx
    mov rdx, [r10 + M5GlobalGPU.pair1_table]
    mov [rax + 0x38], rdx       ; pair1_table
    mov edx, [g_m5_cfg + M5Config.latent_dim]
    mov [rax + 0x40], edx       ; L
    mov edx, [g_m5_cfg + M5Config.expert_hidden]
    mov [rax + 0x44], edx       ; H_max
    mov dword [rax + 0x48], M5_TOPK_EXPERTS
    mov edx, [g_m5_cfg + M5Config.stq_pair1_flags]
    mov [rax + 0x4C], edx
    mov qword [rax + 0x50], 0
    mov qword [rax + 0x58], 0

    ; grid_x = (U_max * (H_max / 128)) * 256
    mov ecx, [g_m5_cfg + M5Config.expert_hidden]
    shr ecx, 7
    imul ecx, ebp
    shl ecx, 8
    mov edi, r12d
    lea rsi, [k_stq_w1]
    mov rdx, rax
    mov r8d, 256
    mov r9d, 4096
    cmp dword [g_ws_need_gl2_inv], 0
    je .mr_stq_w1_bar
    mov dword [g_ws_need_gl2_inv], 0
    call kfd_mgpu_enqueue_sys
    jmp .mr_stq_w1_sent
.mr_stq_w1_bar:
    call kfd_mgpu_enqueue
.mr_stq_w1_sent:
    PROF_END_R0 r12d, 3

    ; 5. k_stq_pair1_m5_w2 (split_u = 8 for B==1, 16 for B>1)
    call ka_alloc
    pop r10                     ; &M5GlobalGPU
    lea rdx, [rbx + ACT_SPLITK_TMP]
    mov [rax + 0x00], rdx       ; out_f32
    lea rdx, [rbx + ACT_EXP_MID]
    mov [rax + 0x08], rdx       ; exp_in_f32
    lea rdx, [rbx + ACT_TOPK_W]
    mov [rax + 0x10], rdx       ; topk_w
    mov rdx, [r15 + M5LayerGPU.exp_desc]
    mov [rax + 0x18], rdx       ; exp_desc
    mov rdx, [r15 + M5LayerGPU.exp_slot_ptrs]
    mov [rax + 0x20], rdx       ; slot_ptrs
    lea rdx, [rbx + ACT_UNIQ_IDS]
    mov [rax + 0x28], rdx
    lea rdx, [rbx + ACT_UNIQ_MASK]
    mov [rax + 0x30], rdx
    lea rdx, [rbx + ACT_UNIQ_SLOTS]
    mov [rax + 0x38], rdx
    mov rdx, [r10 + M5GlobalGPU.pair1_table]
    mov [rax + 0x40], rdx       ; pair1_table
    mov edx, [g_m5_cfg + M5Config.expert_hidden]
    mov [rax + 0x48], edx       ; H_max
    mov edx, [g_m5_cfg + M5Config.latent_dim]
    mov [rax + 0x4C], edx       ; L
    mov [rax + 0x50], r14d      ; n_tok = B
    mov dword [rax + 0x54], M5_TOPK_EXPERTS
    mov r10d, 8
    mov ecx, 16
    cmp r14d, 1
    cmovne r10d, ecx            ; r10d = split_u
    mov [rax + 0x58], r10d
    mov edx, [g_m5_cfg + M5Config.stq_pair1_flags]
    mov [rax + 0x5C], edx
    mov [rax + 0x60], ebp       ; num_uniq = U_max
    mov dword [rax + 0x64], 0
    mov qword [rax + 0x68], 0

    ; grid_x = (split_u * (L / 128)) * 256
    mov ecx, [g_m5_cfg + M5Config.latent_dim]
    shr ecx, 7
    imul ecx, r10d
    shl ecx, 8
    push r10                    ; save split_u
    mov edi, r12d
    lea rsi, [k_stq_w2]
    mov rdx, rax
    mov r8d, 256
    mov r9d, 4096
    call kfd_mgpu_enqueue

    ; 6. k_splitk_red: ACT_MIXER_OUT + B*3072*4 (Nano) or ACT_LATENT_OUT (Flash)
    call ka_alloc
    pop r10                     ; S = split_u
    cmp dword [g_m5_cfg + M5Config.dim], M5_DIM
    jne .mr_stq_lat_sep
    imul rdx, r14, (M5_DIM * 4)
    lea rdx, [rbx + ACT_MIXER_OUT + rdx]
    jmp .mr_stq_lat_dst
.mr_stq_lat_sep:
    lea rdx, [rbx + ACT_LATENT_OUT]
.mr_stq_lat_dst:
    mov [rax + 0x00], rdx
    lea rdx, [rbx + ACT_SPLITK_TMP]
    mov [rax + 0x08], rdx
    mov edx, [g_m5_cfg + M5Config.latent_dim]
    imul edx, r14d              ; total_f32 = B * L
    mov [rax + 0x10], edx
    mov [rax + 0x14], r10d      ; S
    mov ecx, edx
    shl ecx, 2
    mov [rax + 0x18], ecx       ; split_stride
    mov dword [rax + 0x1C], 0
    lea ecx, [edx + 255]
    shr ecx, 8
    shl ecx, 6
    mov edi, r12d
    lea rsi, [k_splitk_red]
    mov rdx, rax
    mov r8d, 64
    xor r9d, r9d
    call kfd_mgpu_enqueue
    PROF_END_R0 r12d, 4

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; enq_gdp_mixer_rank(edi=rank, esi=L, edx=B, ecx=snap_flag): ACT_NORM_OUT -> ACT_MIXER_OUT
enq_gdp_mixer_rank:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    mov r12d, edi               ; rank
    mov r13d, esi               ; L
    mov r14d, edx               ; B
    mov ebp, ecx                ; snap_flag
    call get_layer_ptr
    mov r15, rax                ; &M5LayerGPU
    lea rax, [g_act_vram]
    mov rbx, [rax + r12 * 8]    ; act_base

    ; 1. EXL3 / FAST6-G1 projections: wq (bar), wk/wv/wo_gate (nobar concurrent)
    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    jne .gdp_proj_stq

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wq]
    lea rdx, [rbx + ACT_GDP_Q]
    lea rcx, [rbx + ACT_NORM_OUT]
    mov r8d, r14d
    xor r9d, r9d
    call enq_exl3_k12

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wk]
    lea rdx, [rbx + ACT_GDP_K]
    lea rcx, [rbx + ACT_NORM_OUT]
    mov r8d, r14d
    mov r9d, 2                  ; nobar
    call enq_exl3_k12

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wv]
    lea rdx, [rbx + ACT_GDP_V]
    lea rcx, [rbx + ACT_NORM_OUT]
    mov r8d, r14d
    mov r9d, 2                  ; nobar
    call enq_exl3_k12

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wo_gate]
    lea rdx, [rbx + ACT_GDP_GATE]
    lea rcx, [rbx + ACT_NORM_OUT]
    mov r8d, r14d
    mov r9d, 2                  ; nobar
    call enq_exl3_k12

    ; 2. w_decay + w_beta (BF16 for EXL3)
    mov eax, [g_gdp_h_loc]      ; H_loc (12 TP2 / 24 TP1)
    cmp r14d, 1
    jne .db_multi
    ; B == 1: single fused GEMV of N = 4 * H_loc -> ACT_GDP_DB
    mov r8d, eax
    shl r8d, 2                  ; N = 4 * H_loc
    mov r10d, r8d
    shl r10d, 2                 ; y_stride
    mov edi, r12d
    lea rsi, [rbx + ACT_GDP_DB]
    mov rdx, [r15 + M5LayerGPU.w_decay_beta]
    lea rcx, [rbx + ACT_NORM_OUT]
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov r11d, ((2 << 16) | 1)   ; nobar
    call enq_bf16_gemv
    jmp .run_gdp3

.db_multi:
    ; B > 1: separate decay [B, H_loc] at +0 and beta [B, 3*H_loc] at +2048
    mov r8d, eax                ; H_loc
    mov r10d, eax
    shl r10d, 2                 ; H_loc * 4
    mov edi, r12d
    lea rsi, [rbx + ACT_GDP_DB]
    mov rdx, [r15 + M5LayerGPU.w_decay_beta]
    lea rcx, [rbx + ACT_NORM_OUT]
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov r11d, r14d
    or r11d, (2 << 16)          ; nobar
    call enq_bf16_gemv

    mov eax, [g_gdp_h_loc]
    imul r8d, eax, 3            ; 3 * H_loc
    mov r10d, r8d
    shl r10d, 2                 ; 3 * H_loc * 4
    mov edx, [g_m5_cfg + M5Config.dim]
    shl edx, 1
    imul rdx, rax               ; byte offset of w_beta inside w_decay_beta
    add rdx, [r15 + M5LayerGPU.w_decay_beta]
    mov edi, r12d
    lea rsi, [rbx + ACT_GDP_DB + 2048]
    lea rcx, [rbx + ACT_NORM_OUT]
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov r11d, r14d
    or r11d, (2 << 16)          ; nobar
    call enq_bf16_gemv
    jmp .run_gdp3

.gdp_proj_stq:
    ; Rotate ACT_NORM_OUT once -> ACT_X_ROT_0, then run all 5/6 FAST6-G1 GEMVs with X_ALREADY_ROTATED=1
    mov edi, r12d
    lea rsi, [rbx + ACT_X_ROT_0]
    lea rdx, [rbx + ACT_NORM_OUT]
    mov ecx, r14d
    mov r8d, [g_m5_cfg + M5Config.dim]
    xor r9d, r9d                ; bar=1, k_off_g=0
    call enq_stq_rot_x

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wq]
    lea rdx, [rbx + ACT_GDP_Q]
    lea rcx, [rbx + ACT_X_ROT_0]
    mov r8d, r14d
    mov r9d, 32                 ; bar, X_ALREADY_ROTATED=1
    call enq_exl3_k12

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wk]
    lea rdx, [rbx + ACT_GDP_K]
    lea rcx, [rbx + ACT_X_ROT_0]
    mov r8d, r14d
    mov r9d, (32 | 2)           ; nobar, X_ALREADY_ROTATED=1
    call enq_exl3_k12

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wv]
    lea rdx, [rbx + ACT_GDP_V]
    lea rcx, [rbx + ACT_X_ROT_0]
    mov r8d, r14d
    mov r9d, (32 | 2)           ; nobar, X_ALREADY_ROTATED=1
    call enq_exl3_k12

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wo_gate]
    lea rdx, [rbx + ACT_GDP_GATE]
    lea rcx, [rbx + ACT_X_ROT_0]
    mov r8d, r14d
    mov r9d, (32 | 2)           ; nobar, X_ALREADY_ROTATED=1
    call enq_exl3_k12

    cmp r14d, 1
    jne .db_stq_multi
    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.w_decay_beta_f6]
    lea rdx, [rbx + ACT_GDP_DB]
    lea rcx, [rbx + ACT_X_ROT_0]
    mov r8d, 1
    mov r9d, (32 | 2)           ; nobar, X_ALREADY_ROTATED=1
    call enq_exl3_k12
    jmp .run_gdp3
.db_stq_multi:
    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.w_decay_f6]
    lea rdx, [rbx + ACT_GDP_DB]
    lea rcx, [rbx + ACT_X_ROT_0]
    mov r8d, r14d
    mov r9d, (32 | 2)           ; nobar, X_ALREADY_ROTATED=1
    call enq_exl3_k12

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.w_beta_f6]
    lea rdx, [rbx + ACT_GDP_DB + 2048]
    lea rcx, [rbx + ACT_X_ROT_0]
    mov r8d, r14d
    mov r9d, (32 | 2)           ; nobar, X_ALREADY_ROTATED=1
    call enq_exl3_k12

.run_gdp3:
    PROF_END_R0 r12d, 5
    ; 3. k_m5_gdp3_step
    call ka_alloc
    mov r8, rax                 ; ka
    lea rax, [rbx + ACT_GDP_Q]
    mov [r8 + 0x00], rax
    lea rax, [rbx + ACT_GDP_K]
    mov [r8 + 0x08], rax
    lea rax, [rbx + ACT_GDP_V]
    mov [r8 + 0x10], rax
    lea rax, [rbx + ACT_GDP_GATE]
    mov [r8 + 0x18], rax
    lea rax, [rbx + ACT_GDP_DB]
    mov [r8 + 0x20], rax        ; decay_logit
    mov ecx, [g_gdp_h_loc]
    shl ecx, 2                  ; H_loc * 4 (B == 1)
    mov edx, 2048               ; +2048 (B > 1)
    cmp r14d, 1
    cmovne ecx, edx
    lea rax, [rbx + ACT_GDP_DB]
    add rax, rcx
    mov [r8 + 0x28], rax        ; beta_logit

    mov rax, [r15 + M5LayerGPU.q_conv1d]
    mov [r8 + 0x30], rax
    mov rax, [r15 + M5LayerGPU.k_conv1d]
    mov [r8 + 0x38], rax
    mov rax, [r15 + M5LayerGPU.v_conv1d]
    mov [r8 + 0x40], rax

    ; Compute live GDP state pointers for gdp_idx
    mov ecx, [r15 + M5LayerGPU.gdp_idx]
    mov edx, [g_gdp_live_stride]
    imul rcx, rdx
    lea rax, [g_gdp_live]
    mov r9, [rax + r12 * 8]
    add r9, rcx                 ; r9 = live[gdp_idx]

    mov eax, [g_gdp_h_loc]
    mov r10, rax
    shl r10, 15                 ; r10 = sz_S = H_loc * 32768
    imul r11, rax, 1536         ; r11 = sz_q = H_loc * 1536

    mov [r8 + 0x60], r9         ; S_mat
    lea rdx, [r9 + r10]
    mov [r8 + 0x48], rdx        ; q_conv_st
    add rdx, r11
    mov [r8 + 0x50], rdx        ; k_conv_st
    imul rcx, rax, 4608         ; sz_k
    add rdx, rcx
    mov [r8 + 0x58], rdx        ; v_conv_st

    mov rax, [r15 + M5LayerGPU.decay_a_log]
    mov [r8 + 0x68], rax
    mov rax, [r15 + M5LayerGPU.decay_dt_bias]
    mov [r8 + 0x70], rax
    mov rax, [r15 + M5LayerGPU.o_norm]
    mov [r8 + 0x78], rax
    lea rax, [rbx + ACT_GDP_Y]
    mov [r8 + 0x80], rax        ; out_f32

    ; Optional snap pointers if snap_flag != 0
    test ebp, ebp
    jz .no_snap
    mov ecx, [r15 + M5LayerGPU.gdp_idx]
    mov edx, [g_gdp_snap_stride]
    imul rcx, rdx
    lea rax, [g_gdp_snap]
    mov r9, [rax + r12 * 8]
    add r9, rcx                 ; r9 = snap[gdp_idx]
    mov [r8 + 0x88], r9         ; snap_S
    mov rdx, r10
    shl rdx, 2                  ; 4 * sz_S
    add r9, rdx
    mov [r8 + 0x90], r9         ; snap_q_conv
    mov rdx, r11
    shl rdx, 2                  ; 4 * sz_q
    add r9, rdx
    mov [r8 + 0x98], r9         ; snap_k_conv
    mov eax, [g_gdp_h_loc]
    imul rdx, rax, (4 * 4608)   ; 4 * sz_k
    add r9, rdx
    mov [r8 + 0xA0], r9         ; snap_v_conv
    jmp .snap_ok
.no_snap:
    mov qword [r8 + 0x88], 0
    mov qword [r8 + 0x90], 0
    mov qword [r8 + 0x98], 0
    mov qword [r8 + 0xA0], 0
.snap_ok:
    mov [r8 + 0xA8], r14d       ; rows = B
    mov eax, [g_gdp_h_loc]
    mov [r8 + 0xAC], eax        ; n_heads = H_loc
    mov edx, [g_m5_cfg + M5Config.gdp_decay_lb]
    mov [r8 + 0xB0], edx        ; decay_lb (0 Nano, -20.0f Flash)
    mov dword [r8 + 0xB4], 0

    shl eax, 7                  ; grid_x = H_loc * 128
    mov ecx, eax
    mov edi, r12d
    lea rsi, [k_gdp3_step]
    mov rdx, r8
    mov r8d, 128
    mov r9d, 3584
    call kfd_mgpu_enqueue
    PROF_END_R0 r12d, 6

    ; 4. wo: [D, H_loc*64] (split_k=3 EXL3 or 2/4 STQ, tmp_hi; skip_reduce only for EXL3 GDP-only & !prof)
    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wo]
    lea rdx, [rbx + ACT_MIXER_OUT]
    lea rcx, [rbx + ACT_GDP_Y]
    mov r8d, r14d
    mov r9d, ((3 << 8) | 4)
    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    jne .gdp_wo_go
    cmp dword [g_prof_in_trunk], 0
    jne .gdp_wo_go
    test dword [r15 + M5LayerGPU.flags], M5_HAS_MOE
    jnz .gdp_wo_go
    or r9d, 16                  ; skip_reduce=1 -> fused directly into k_ar_wide_write
.gdp_wo_go:
    call enq_exl3_k12
    PROF_END_R0 r12d, 7

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; enq_dsa_mixer_rank(edi=rank, esi=L, edx=B, ecx=start_pos): ACT_NORM_OUT -> ACT_MIXER_OUT
enq_dsa_mixer_rank:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    mov r12d, edi               ; rank
    mov r13d, esi               ; L
    mov r14d, edx               ; B
    mov ebp, ecx                ; start_pos
    call get_layer_ptr
    mov r15, rax                ; &M5LayerGPU
    lea rax, [g_act_vram]
    mov rbx, [rax + r12 * 8]    ; act_base

    ; 1. wq (bar), wk/wv/idx_wk (nobar concurrent)
    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    jne .dsa_proj_stq

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wq]
    lea rdx, [rbx + ACT_DSA_Q]
    lea rcx, [rbx + ACT_NORM_OUT]
    mov r8d, r14d
    xor r9d, r9d
    call enq_exl3_k12

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wk]
    lea rdx, [rbx + ACT_DSA_K]
    lea rcx, [rbx + ACT_NORM_OUT]
    mov r8d, r14d
    mov r9d, 2                  ; nobar
    call enq_exl3_k12

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wv]
    lea rdx, [rbx + ACT_DSA_V]
    lea rcx, [rbx + ACT_NORM_OUT]
    mov r8d, r14d
    mov r9d, 2                  ; nobar
    call enq_exl3_k12
    jmp .dsa_idx_wk

.dsa_proj_stq:
    mov edi, r12d
    lea rsi, [rbx + ACT_X_ROT_0]
    lea rdx, [rbx + ACT_NORM_OUT]
    mov ecx, r14d
    mov r8d, [g_m5_cfg + M5Config.dim]
    xor r9d, r9d
    call enq_stq_rot_x

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wq]
    lea rdx, [rbx + ACT_DSA_Q]
    lea rcx, [rbx + ACT_X_ROT_0]
    mov r8d, r14d
    mov r9d, 32                 ; bar, X_ALREADY_ROTATED=1
    call enq_exl3_k12

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wk]
    lea rdx, [rbx + ACT_DSA_K]
    lea rcx, [rbx + ACT_X_ROT_0]
    mov r8d, r14d
    mov r9d, (32 | 2)           ; nobar, X_ALREADY_ROTATED=1
    call enq_exl3_k12

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wv]
    lea rdx, [rbx + ACT_DSA_V]
    lea rcx, [rbx + ACT_X_ROT_0]
    mov r8d, r14d
    mov r9d, (32 | 2)           ; nobar, X_ALREADY_ROTATED=1
    call enq_exl3_k12

.dsa_idx_wk:
    mov edi, r12d
    lea rsi, [rbx + ACT_IDX_K]
    mov rdx, [r15 + M5LayerGPU.idx_wk]
    lea rcx, [rbx + ACT_NORM_OUT]
    mov r8d, M5_IDX_DIM
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov r10d, (M5_IDX_DIM * 4)
    mov r11d, r14d
    or r11d, (2 << 16)          ; nobar
    call enq_bf16_gemv
    PROF_END_R0 r12d, 8

    ; Compute KV cache base for this dsa_idx -> push on stack
    mov edi, r12d
    mov esi, [r15 + M5LayerGPU.dsa_idx]
    call get_kv_base
    push rax                    ; [rsp] = kv_base

    ; need_idx = (start_pos + B > M5_DSA_TOPK) ? 1 : 0
    lea eax, [ebp + r14d]
    xor ecx, ecx
    cmp eax, M5_DSA_TOPK
    seta cl
    push rcx                    ; [rsp] = need_idx, [rsp+8] = kv_base

    ; 2. k_m5_dsa_kv_idx for r = 0..B-1
    xor r10d, r10d              ; r
.kv_lp:
    cmp r10d, r14d
    jae .kv_done
    push r10
    call ka_alloc
    mov r8, rax
    mov r10, [rsp]
    mov r9, [rsp + 16]          ; kv_base

    mov rcx, r10
    shl rcx, 10                 ; r * 1024 (256*4)
    lea rax, [rbx + ACT_DSA_K]
    add rax, rcx
    mov [r8 + 0x00], rax        ; k_in
    lea rax, [rbx + ACT_DSA_V]
    add rax, rcx
    mov [r8 + 0x08], rax        ; v_in
    mov rcx, r10
    shl rcx, 9                  ; r * 512 (128*4)
    lea rax, [rbx + ACT_IDX_K]
    add rax, rcx
    mov [r8 + 0x10], rax        ; k_idx_in
    mov rax, [r15 + M5LayerGPU.idx_k_norm_w]
    mov [r8 + 0x18], rax
    mov rax, [r15 + M5LayerGPU.idx_k_norm_b]
    mov [r8 + 0x20], rax

    cmp qword [rsp + 8], 0      ; need_idx?
    je .kv_no_q
    mov eax, [g_m5_cfg + M5Config.dim]
    shl eax, 2
    imul rcx, r10, 1
    imul rcx, rax
    lea rax, [rbx + ACT_NORM_OUT]
    add rax, rcx
    mov [r8 + 0x28], rax        ; q_in
    mov rax, [r15 + M5LayerGPU.idx_q_norm_w]
    mov [r8 + 0x30], rax
    mov rax, [r15 + M5LayerGPU.idx_q_norm_b]
    mov [r8 + 0x38], rax
    lea rax, [rbx + ACT_IDX_QIN]
    add rax, rcx
    mov [r8 + 0x40], rax        ; q_ln_out
    jmp .kv_q_ok
.kv_no_q:
    mov qword [r8 + 0x28], 0
    mov qword [r8 + 0x30], 0
    mov qword [r8 + 0x38], 0
    mov qword [r8 + 0x40], 0
.kv_q_ok:
    mov [r8 + 0x48], r9
    mov rax, r9
    add rax, [g_kv_off_k_sc]
    mov [r8 + 0x50], rax
    mov rax, r9
    add rax, [g_kv_off_v_fp8]
    mov [r8 + 0x58], rax
    mov rax, r9
    add rax, [g_kv_off_v_sc]
    mov [r8 + 0x60], rax
    mov rax, r9
    add rax, [g_kv_off_ki_fp8]
    mov [r8 + 0x68], rax
    mov rax, r9
    add rax, [g_kv_off_ki_sc]
    mov [r8 + 0x70], rax
    lea eax, [ebp + r10d]
    mov [r8 + 0x78], eax        ; pos = start_pos + r
    mov eax, [g_m5_cfg + M5Config.dim]
    xor ecx, ecx
    cmp eax, M5_DIM
    cmove eax, ecx
    mov [r8 + 0x7C], eax        ; q_dim (0 Nano, 5632 Flash)

    mov edi, r12d
    lea rsi, [k_dsa_kv_idx]
    mov rdx, r8
    mov ecx, 512
    mov r8d, 256
    mov r9d, 64
    cmp qword [rsp], 0
    je .kv_enq_bar
    call kfd_mgpu_enqueue_nobar
    jmp .kv_enq_done
.kv_enq_bar:
    call kfd_mgpu_enqueue
.kv_enq_done:

    pop r10
    inc r10d
    jmp .kv_lp
.kv_done:

    ; 3. If need_idx: run idx_wq_b, idx_weights_proj, and k_dsa_score for rows with seq_len > 2048
    cmp qword [rsp], 0
    je .mqa_start

    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    jne .dsa_idx_f6
    mov edi, r12d
    lea rsi, [rbx + ACT_IDX_Q]
    mov rdx, [r15 + M5LayerGPU.idx_wq_b]
    lea rcx, [rbx + ACT_IDX_QIN]
    mov r8d, [g_m5_cfg + M5Config.idx_heads]
    shl r8d, 7                  ; idx_heads * 128
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov r10d, r8d
    shl r10d, 2
    mov r11d, r14d
    call enq_bf16_gemv
    jmp .dsa_idx_w
.dsa_idx_f6:
    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.idx_wq_b_f6]
    lea rdx, [rbx + ACT_IDX_Q]
    lea rcx, [rbx + ACT_IDX_QIN]
    mov r8d, r14d
    xor r9d, r9d
    call enq_exl3_k12
.dsa_idx_w:
    mov edi, r12d
    lea rsi, [rbx + ACT_IDX_W]
    mov rdx, [r15 + M5LayerGPU.idx_weights_proj]
    lea rcx, [rbx + ACT_NORM_OUT]
    mov r8d, [g_m5_cfg + M5Config.idx_heads]
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov r10d, r8d
    shl r10d, 2
    mov r11d, r14d
    or r11d, (2 << 16)          ; nobar: concurrent with idx_wq_b
    call enq_bf16_gemv

    ; Adaptive Lightning Indexer + Top-2048 (ALL B tokens, shared-K):
    ;   max_seq <= 8192: 2-pass (mode 0 exact FP32 + mode 5 L2-hot single-dispatch top-2048)
    ;   max_seq >  8192: 5-pass (mode 0 BF16-WMMA 16x16x16 + modes 1..4 64-CU parallel top-2048)
    xor r10d, r10d              ; pass mode = 0 (then 5 if <=8192, or 1..4 if >8192)
.dsa_sc_lp:
    cmp r10d, 6
    jae .mqa_start
    push r10
    call ka_alloc
    mov r8, rax
    mov r10, [rsp]
    mov r9, [rsp + 16]          ; kv_base (r10 pushed on top of need_idx & kv_base)
    lea rax, [rbx + ACT_IDX_Q]
    mov [r8 + 0x00], rax
    lea rax, [rbx + ACT_IDX_W]
    mov [r8 + 0x08], rax
    mov rax, r9
    add rax, [g_kv_off_ki_fp8]
    mov [r8 + 0x10], rax
    mov rax, r9
    add rax, [g_kv_off_ki_sc]
    mov [r8 + 0x18], rax
    lea rax, [g_idx_scores_vram]
    mov rax, [rax + r12 * 8]
    mov [r8 + 0x20], rax
    lea rax, [rbx + ACT_IDX_TOPK]
    mov [r8 + 0x28], rax
    mov [r8 + 0x30], ebp        ; start_pos
    mov dword [r8 + 0x34], M5_DSA_TOPK
    mov [r8 + 0x38], r14d       ; B
    mov [r8 + 0x3C], r10d       ; mode = 0..5
    lea rax, [rbx + ACT_SPLITK_TMP]
    mov [r8 + 0x40], rax        ; 2.008 MiB scratch (wg_coarse_hist + wg_fine_hist + meta)
    lea eax, [ebp + r14d]
    shl eax, 2
    add eax, 255
    and eax, ~255
    mov [r8 + 0x48], eax        ; scores_stride_bytes = align256((start_pos + B) * 4)
    mov eax, [g_m5_cfg + M5Config.idx_heads]
    mov [r8 + 0x4C], eax        ; n_idx_heads (4 Nano, 8 Flash)

    cmp r10d, 0
    je .dsa_sc_m0
    cmp r10d, 2
    je .dsa_sc_m2
    cmp r10d, 4
    je .dsa_sc_m4
    ; mode 1, 3, or 5: B * 256, LDS 4672
    mov ecx, r14d
    shl ecx, 8
    mov r9d, 4672
    jmp .dsa_sc_enq
.dsa_sc_m0:
    mov ecx, (64 * 256)
    mov r9d, 16384
    jmp .dsa_sc_enq
.dsa_sc_m2:
    mov ecx, r14d
    shl ecx, 14                 ; B * 64 * 256
    mov r9d, 4224
    jmp .dsa_sc_enq
.dsa_sc_m4:
    mov ecx, r14d
    shl ecx, 14                 ; B * 64 * 256
    mov r9d, 128
.dsa_sc_enq:
    mov edi, r12d
    lea rsi, [k_dsa_score]
    mov rdx, r8
    mov r8d, 256
    call kfd_mgpu_enqueue
    pop r10
    cmp r10d, 0
    jne .dsa_sc_inc
    lea eax, [ebp + r14d]       ; max_seq_len = start_pos + B
    cmp eax, 8192
    ja .dsa_sc_inc
    mov r10d, 5                 ; short context: jump directly to mode 5 (2 passes total)
    jmp .dsa_sc_lp
.dsa_sc_inc:
    cmp r10d, 4
    je .mqa_start               ; long context done after mode 4
    inc r10d
    jmp .dsa_sc_lp

.mqa_start:
    ; 4. k_m5_dsa_mqa for r = 0..B-1 (Split-KV S=8 for B=1, S=2 for B>1 when seq_len >= 512;
    ; keep 1-pass S=1 for STQ when seq_len <= M5_DSA_TOPK to match interleaved path 0-ULP)
    xor r11d, r11d              ; r11d = log2_S (0 = 1-pass)
    lea eax, [ebp + 1]
    cmp eax, 512
    jb .mqa_have_s
    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    je .mqa_use_split
    lea ecx, [ebp + r14d]
    cmp ecx, M5_DSA_TOPK
    jbe .mqa_have_s
.mqa_use_split:
    mov r11d, 1                 ; B > 1: S = 2 (4 * 8 * 2 = 64 WGs)
    cmp r14d, 1
    jne .mqa_have_s
    mov r11d, 3                 ; B == 1: S = 8 (1 * 8 * 8 = 64 WGs)
.mqa_have_s:
    push r11                    ; [rsp] = log2_S, [rsp+8] = need_idx, [rsp+16] = kv_base
    xor r10d, r10d
.mqa_lp:
    cmp r10d, r14d
    jae .mqa_p0_done
    push r10
    call ka_alloc
    mov r8, rax
    mov r10, [rsp]
    mov r11, [rsp + 8]          ; log2_S
    mov r9, [rsp + 24]          ; kv_base

    mov ecx, [g_dsa_h_loc]
    shl ecx, 10                 ; H_dsa * 256 * 4 bytes per token
    imul rdx, r10, 1
    imul rdx, rcx
    lea rax, [rbx + ACT_DSA_Q]
    add rax, rdx
    mov [r8 + 0x00], rax        ; q
    mov [r8 + 0x08], r9
    mov rax, r9
    add rax, [g_kv_off_k_sc]
    mov [r8 + 0x10], rax
    mov rax, r9
    add rax, [g_kv_off_v_fp8]
    mov [r8 + 0x18], rax
    mov rax, r9
    add rax, [g_kv_off_v_sc]
    mov [r8 + 0x20], rax

    lea eax, [ebp + r10d + 1]   ; seq_len
    mov [r8 + 0x38], eax
    mov dword [r8 + 0x3C], M5_DSA_TOPK
    xor rcx, rcx
    cmp eax, M5_DSA_TOPK
    jbe .mqa_dense
    mov rcx, r10
    shl rcx, 13
    add rcx, rbx
    add rcx, ACT_IDX_TOPK
.mqa_dense:
    mov [r8 + 0x28], rcx        ; topk_indices (or 0)
    lea rax, [rbx + ACT_DSA_O]
    add rax, rdx
    mov [r8 + 0x30], rax        ; out

    ; tmp_buf = ACT_SPLITK_TMP + r * (H_dsa << log2_S) * 1088
    mov eax, [g_dsa_h_loc]
    mov cl, r11b
    shl eax, cl
    imul rax, rax, 1088
    imul rax, r10
    add rax, rbx
    add rax, ACT_SPLITK_TMP
    mov [r8 + 0x40], rax        ; tmp_buf
    mov [r8 + 0x48], r11d       ; log2_S
    mov dword [r8 + 0x4C], 0    ; mode = 0

    mov ecx, [g_dsa_h_loc]
    mov eax, r11d
    xchg ecx, eax               ; cl = log2_S, eax = H_dsa
    shl eax, cl
    shl eax, 8                  ; grid_x = (H_dsa << log2_S) * 256
    mov ecx, eax
    mov edi, r12d
    lea rsi, [k_dsa_mqa]
    mov rdx, r8
    mov r8d, 256
    mov r9d, 8256
    cmp qword [rsp], 0
    je .mqa_enq_bar
    call kfd_mgpu_enqueue_nobar
    jmp .mqa_enq_done
.mqa_enq_bar:
    call kfd_mgpu_enqueue
.mqa_enq_done:

    pop r10
    inc r10d
    jmp .mqa_lp
.mqa_p0_done:
    mov r11, [rsp]              ; log2_S
    test r11d, r11d
    jz .mqa_done

    ; Pass 1 (mode=1): merge S splits -> out (n_heads WGs, 0 LDS)
    xor r10d, r10d
.mqa_p1_lp:
    cmp r10d, r14d
    jae .mqa_done
    push r10
    call ka_alloc
    mov r8, rax
    mov r10, [rsp]
    mov r11, [rsp + 8]          ; log2_S

    mov ecx, [g_dsa_h_loc]
    shl ecx, 10
    imul rdx, r10, 1
    imul rdx, rcx
    lea rax, [rbx + ACT_DSA_O]
    add rax, rdx
    mov [r8 + 0x30], rax        ; out

    mov eax, [g_dsa_h_loc]
    mov cl, r11b
    shl eax, cl
    imul rax, rax, 1088
    imul rax, r10
    add rax, rbx
    add rax, ACT_SPLITK_TMP
    mov [r8 + 0x40], rax        ; tmp_buf
    mov [r8 + 0x48], r11d       ; log2_S
    mov dword [r8 + 0x4C], 1    ; mode = 1 (reduce)

    mov ecx, [g_dsa_h_loc]
    shl ecx, 8                  ; grid_x = H_dsa * 256
    mov edi, r12d
    lea rsi, [k_dsa_mqa]
    mov rdx, r8
    mov r8d, 256
    xor r9d, r9d                ; lds = 0
    cmp qword [rsp], 0
    je .mqa_p1_bar
    call kfd_mgpu_enqueue_nobar
    jmp .mqa_p1_nxt
.mqa_p1_bar:
    call kfd_mgpu_enqueue
.mqa_p1_nxt:
    pop r10
    inc r10d
    jmp .mqa_p1_lp
.mqa_done:
    add rsp, 24                 ; pop log2_S, need_idx, kv_base
    PROF_END_R0 r12d, 9

    ; 5. wo: [D, H_dsa*256] (split_k=4, tmp_hi; skip_reduce only for EXL3 DSA-only & !prof)
    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wo]
    lea rdx, [rbx + ACT_MIXER_OUT]
    lea rcx, [rbx + ACT_DSA_O]
    mov r8d, r14d
    mov r9d, ((4 << 8) | 4)
    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    jne .dsa_wo_go
    cmp dword [g_prof_in_trunk], 0
    jne .dsa_wo_go
    test dword [r15 + M5LayerGPU.flags], M5_HAS_MOE
    jnz .dsa_wo_go
    or r9d, 16                  ; skip_reduce=1 -> fused directly into k_ar_wide_write
.dsa_wo_go:
    call enq_exl3_k12
    PROF_END_R0 r12d, 10

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ----------------------------------------------------------------------------
; enq_me_interleaved_rank(edi=rank, esi=L, edx=B, ecx=snap_or_pos, r8d=layer_flags)
; Fully overlapped Phase A (Shortcut MoE) + Phase B (GDP-3 or short-ctx DSA)
; Assumes ACT_SC_IN[B,3072] and ACT_NORM_OUT[B,3072] are ALREADY populated
; Issues 5 GPU drains instead of 11 across Phase A + Phase B
; ----------------------------------------------------------------------------
enq_me_interleaved_rank:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    push r8                     ; [rsp] = layer_flags

    mov r12d, edi               ; rank
    mov r13d, esi               ; L
    mov r14d, edx               ; B
    mov ebp, ecx                ; snap_flag (GDP) or start_pos (DSA)
    call get_layer_ptr
    mov r15, rax                ; &M5LayerGPU
    lea rax, [g_act_vram]
    mov rbx, [rax + r12 * 8]    ; act_base

    ; === WAVE 2: gate_w [BAR] + down_proj + ALL Mixer input projs [ALL NOBAR] ===
    mov edi, r12d
    lea rsi, [rbx + ACT_ROUTER_LOGITS]
    mov rdx, [r15 + M5LayerGPU.gate_w]
    lea rcx, [rbx + ACT_SC_IN]
    mov r8d, M5_N_EXPERTS
    mov r9d, M5_DIM
    mov r10d, (M5_N_EXPERTS * 4)
    mov r11d, r14d              ; flags=0, bar
    call enq_bf16_gemv

    mov edi, r12d
    lea rsi, [rbx + ACT_LATENT_IN]
    mov rdx, [r15 + M5LayerGPU.down_proj]
    lea rcx, [rbx + ACT_SC_IN]
    mov r8d, M5_LATENT_DIM
    mov r9d, M5_DIM
    mov r10d, (M5_LATENT_DIM * 4)
    mov r11d, r14d
    or r11d, (2 << 16)          ; nobar
    call enq_bf16_gemv

    test qword [rsp], M5_HAS_GDP
    jz .w2_dsa

    ; GDP input projections (all nobar concurrent with gate+down)
    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wq]
    lea rdx, [rbx + ACT_GDP_Q]
    lea rcx, [rbx + ACT_NORM_OUT]
    mov r8d, r14d
    mov r9d, 2                  ; nobar
    call enq_exl3_k12

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wk]
    lea rdx, [rbx + ACT_GDP_K]
    lea rcx, [rbx + ACT_NORM_OUT]
    mov r8d, r14d
    mov r9d, 2
    call enq_exl3_k12

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wv]
    lea rdx, [rbx + ACT_GDP_V]
    lea rcx, [rbx + ACT_NORM_OUT]
    mov r8d, r14d
    mov r9d, 2
    call enq_exl3_k12

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wo_gate]
    lea rdx, [rbx + ACT_GDP_GATE]
    lea rcx, [rbx + ACT_NORM_OUT]
    mov r8d, r14d
    mov r9d, 2
    call enq_exl3_k12

    mov eax, [g_gdp_h_loc]
    cmp r14d, 1
    jne .w2_db_multi
    mov r8d, eax
    shl r8d, 2
    mov r10d, r8d
    shl r10d, 2
    mov edi, r12d
    lea rsi, [rbx + ACT_GDP_DB]
    mov rdx, [r15 + M5LayerGPU.w_decay_beta]
    lea rcx, [rbx + ACT_NORM_OUT]
    mov r9d, M5_DIM
    mov r11d, ((2 << 16) | 1)
    call enq_bf16_gemv
    jmp .wave3

.w2_db_multi:
    mov r8d, eax
    mov r10d, eax
    shl r10d, 2
    mov edi, r12d
    lea rsi, [rbx + ACT_GDP_DB]
    mov rdx, [r15 + M5LayerGPU.w_decay_beta]
    lea rcx, [rbx + ACT_NORM_OUT]
    mov r9d, M5_DIM
    mov r11d, r14d
    or r11d, (2 << 16)
    call enq_bf16_gemv

    mov eax, [g_gdp_h_loc]
    imul r8d, eax, 3
    mov r10d, r8d
    shl r10d, 2
    imul rdx, rax, (M5_DIM * 2)
    add rdx, [r15 + M5LayerGPU.w_decay_beta]
    mov edi, r12d
    lea rsi, [rbx + ACT_GDP_DB + 1024]
    lea rcx, [rbx + ACT_NORM_OUT]
    mov r9d, M5_DIM
    mov r11d, r14d
    or r11d, (2 << 16)
    call enq_bf16_gemv
    jmp .wave3

.w2_dsa:
    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wq]
    lea rdx, [rbx + ACT_DSA_Q]
    lea rcx, [rbx + ACT_NORM_OUT]
    mov r8d, r14d
    mov r9d, 2
    call enq_exl3_k12

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wk]
    lea rdx, [rbx + ACT_DSA_K]
    lea rcx, [rbx + ACT_NORM_OUT]
    mov r8d, r14d
    mov r9d, 2
    call enq_exl3_k12

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wv]
    lea rdx, [rbx + ACT_DSA_V]
    lea rcx, [rbx + ACT_NORM_OUT]
    mov r8d, r14d
    mov r9d, 2
    call enq_exl3_k12

    mov edi, r12d
    lea rsi, [rbx + ACT_IDX_K]
    mov rdx, [r15 + M5LayerGPU.idx_wk]
    lea rcx, [rbx + ACT_NORM_OUT]
    mov r8d, M5_IDX_DIM
    mov r9d, M5_DIM
    mov r10d, (M5_IDX_DIM * 4)
    mov r11d, r14d
    or r11d, (2 << 16)
    call enq_bf16_gemv

    ; === WAVE 3: router_top10 [BAR] + gdp3_step OR dsa_kv_idx [NOBAR] ===
.wave3:
    call ka_alloc
    lea rdx, [rbx + ACT_TOPK_IDS]
    mov [rax + 0x00], rdx
    lea rdx, [rbx + ACT_TOPK_W]
    mov [rax + 0x08], rdx
    lea rdx, [rbx + ACT_ROUTER_LOGITS]
    mov [rax + 0x10], rdx
    mov rdx, [r15 + M5LayerGPU.router_biases]
    mov [rax + 0x18], rdx
    lea rdx, [rbx + ACT_UNIQ_IDS]
    mov [rax + 0x20], rdx
    lea rdx, [rbx + ACT_UNIQ_MASK]
    mov [rax + 0x28], rdx
    lea rdx, [rbx + ACT_UNIQ_SLOTS]
    mov [rax + 0x30], rdx
    mov [rax + 0x38], r14d
    mov edx, [g_tp]
    mov [rax + 0x3C], edx
    mov [rax + 0x40], r12d
    mov dword [rax + 0x44], 0
    xor rdx, rdx
    cmp dword [g_ws_active], 0
    je .w3_nolog
    mov edx, [r15 + M5LayerGPU.moe_idx]
    cmp edx, 28
    jne .w3_slot_ok
    add edx, [g_ws_mtp_slot]
.w3_slot_ok:
    shl rdx, 9                  ; slot * 512
    add rdx, [g_gtt]
    add rdx, GTT_WS_DEC_LOG
.w3_nolog:
    mov [rax + 0x48], rdx
    mov edi, r12d
    lea rsi, [k_router_top10]
    mov rdx, rax
    mov ecx, 256
    mov r8d, 256
    mov r9d, 320
    call kfd_mgpu_enqueue

    test qword [rsp], M5_HAS_GDP
    jz .w3_dsa

    ; gdp3_step (nobar: overlaps 100% with router_top10)
    call ka_alloc
    mov r8, rax
    lea rax, [rbx + ACT_GDP_Q]
    mov [r8 + 0x00], rax
    lea rax, [rbx + ACT_GDP_K]
    mov [r8 + 0x08], rax
    lea rax, [rbx + ACT_GDP_V]
    mov [r8 + 0x10], rax
    lea rax, [rbx + ACT_GDP_GATE]
    mov [r8 + 0x18], rax
    lea rax, [rbx + ACT_GDP_DB]
    mov [r8 + 0x20], rax
    mov ecx, [g_gdp_h_loc]
    shl ecx, 2
    mov edx, 1024
    cmp r14d, 1
    cmovne ecx, edx
    lea rax, [rbx + ACT_GDP_DB]
    add rax, rcx
    mov [r8 + 0x28], rax
    mov rax, [r15 + M5LayerGPU.q_conv1d]
    mov [r8 + 0x30], rax
    mov rax, [r15 + M5LayerGPU.k_conv1d]
    mov [r8 + 0x38], rax
    mov rax, [r15 + M5LayerGPU.v_conv1d]
    mov [r8 + 0x40], rax

    mov ecx, [r15 + M5LayerGPU.gdp_idx]
    mov edx, [g_gdp_live_stride]
    imul rcx, rdx
    lea rax, [g_gdp_live]
    mov r9, [rax + r12 * 8]
    add r9, rcx
    mov eax, [g_gdp_h_loc]
    mov r10, rax
    shl r10, 15
    imul r11, rax, 1536
    mov [r8 + 0x60], r9
    lea rdx, [r9 + r10]
    mov [r8 + 0x48], rdx
    add rdx, r11
    mov [r8 + 0x50], rdx
    imul rcx, rax, 4608
    add rdx, rcx
    mov [r8 + 0x58], rdx
    mov rax, [r15 + M5LayerGPU.decay_a_log]
    mov [r8 + 0x68], rax
    mov rax, [r15 + M5LayerGPU.decay_dt_bias]
    mov [r8 + 0x70], rax
    mov rax, [r15 + M5LayerGPU.o_norm]
    mov [r8 + 0x78], rax
    lea rax, [rbx + ACT_GDP_Y]
    mov [r8 + 0x80], rax

    test ebp, ebp
    jz .w3_no_snap
    mov ecx, [r15 + M5LayerGPU.gdp_idx]
    mov edx, [g_gdp_snap_stride]
    imul rcx, rdx
    lea rax, [g_gdp_snap]
    mov r9, [rax + r12 * 8]
    add r9, rcx
    mov [r8 + 0x88], r9
    mov rdx, r10
    shl rdx, 2
    add r9, rdx
    mov [r8 + 0x90], r9
    mov rdx, r11
    shl rdx, 2
    add r9, rdx
    mov [r8 + 0x98], r9
    mov eax, [g_gdp_h_loc]
    imul rdx, rax, (4 * 4608)
    add r9, rdx
    mov [r8 + 0xA0], r9
    jmp .w3_snap_ok
.w3_no_snap:
    mov qword [r8 + 0x88], 0
    mov qword [r8 + 0x90], 0
    mov qword [r8 + 0x98], 0
    mov qword [r8 + 0xA0], 0
.w3_snap_ok:
    mov [r8 + 0xA8], r14d
    mov eax, [g_gdp_h_loc]
    mov [r8 + 0xAC], eax
    shl eax, 7
    mov ecx, eax
    mov edi, r12d
    lea rsi, [k_gdp3_step]
    mov rdx, r8
    mov r8d, 128
    mov r9d, 3584
    call kfd_mgpu_enqueue_nobar
    jmp .wave4

.w3_dsa:
    mov edi, r12d
    mov esi, [r15 + M5LayerGPU.dsa_idx]
    call get_kv_base
    push rax                    ; [rsp] = kv_base, [rsp+8] = layer_flags
    xor r10d, r10d
.w3_kv_lp:
    cmp r10d, r14d
    jae .w3_kv_done
    push r10
    call ka_alloc
    mov r8, rax
    mov r10, [rsp]
    mov r9, [rsp + 8]           ; kv_base
    mov rcx, r10
    shl rcx, 10
    lea rax, [rbx + ACT_DSA_K]
    add rax, rcx
    mov [r8 + 0x00], rax
    lea rax, [rbx + ACT_DSA_V]
    add rax, rcx
    mov [r8 + 0x08], rax
    mov rcx, r10
    shl rcx, 9
    lea rax, [rbx + ACT_IDX_K]
    add rax, rcx
    mov [r8 + 0x10], rax
    mov rax, [r15 + M5LayerGPU.idx_k_norm_w]
    mov [r8 + 0x18], rax
    mov rax, [r15 + M5LayerGPU.idx_k_norm_b]
    mov [r8 + 0x20], rax
    mov qword [r8 + 0x28], 0
    mov qword [r8 + 0x30], 0
    mov qword [r8 + 0x38], 0
    mov qword [r8 + 0x40], 0
    mov [r8 + 0x48], r9
    mov rax, r9
    add rax, [g_kv_off_k_sc]
    mov [r8 + 0x50], rax
    mov rax, r9
    add rax, [g_kv_off_v_fp8]
    mov [r8 + 0x58], rax
    mov rax, r9
    add rax, [g_kv_off_v_sc]
    mov [r8 + 0x60], rax
    mov rax, r9
    add rax, [g_kv_off_ki_fp8]
    mov [r8 + 0x68], rax
    mov rax, r9
    add rax, [g_kv_off_ki_sc]
    mov [r8 + 0x70], rax
    lea eax, [ebp + r10d]
    mov [r8 + 0x78], eax
    mov dword [r8 + 0x7C], 0
    mov edi, r12d
    lea rsi, [k_dsa_kv_idx]
    mov rdx, r8
    mov ecx, 512
    mov r8d, 256
    mov r9d, 64
    call kfd_mgpu_enqueue_nobar
    pop r10
    inc r10d
    jmp .w3_kv_lp
.w3_kv_done:
    ; Pop kv_base into r9? We still need kv_base in Wave 4 for dsa_mqa Keep it on stack? No, re-fetch cleanly in W4
    add rsp, 8

    ; === WAVE 4: moe_w1_k6 [BAR] + gdp_wo (split_k=3, tmp_hi, skip_red) OR dsa_mqa [NOBAR] ===
.wave4:
    imul eax, r14d, M5_TOPK_EXPERTS
    push rax                    ; [rsp] = U_max, [rsp+8] = layer_flags
    call ka_alloc
    lea rdx, [rbx + ACT_EXP_MID]
    mov [rax + 0x00], rdx
    mov rdx, [r15 + M5LayerGPU.exp_w1_trellis]
    mov [rax + 0x08], rdx
    mov rdx, [r15 + M5LayerGPU.exp_w1_suh]
    mov [rax + 0x10], rdx
    mov rdx, [r15 + M5LayerGPU.exp_w1_svh]
    mov [rax + 0x18], rdx
    lea rdx, [rbx + ACT_LATENT_IN]
    mov [rax + 0x20], rdx
    lea rdx, [rbx + ACT_UNIQ_IDS]
    mov [rax + 0x28], rdx
    lea rdx, [rbx + ACT_UNIQ_MASK]
    mov [rax + 0x30], rdx
    lea rdx, [rbx + ACT_UNIQ_SLOTS]
    mov [rax + 0x38], rdx
    mov edx, M5_EXP_W1_TR_STRIDE
    mov ecx, M5_STRIDE_PTR_TABLE
    cmp dword [g_ws_active], 0
    cmovne edx, ecx
    mov [rax + 0x40], edx
    mov dword [rax + 0x44], M5_LATENT_DIM
    mov dword [rax + 0x48], (M5_TOPK_EXPERTS * M5_EXPERT_HIDDEN * 4)
    mov dword [rax + 0x4C], 0
    mov ecx, [rsp]              ; U_max
    shl ecx, 13
    mov edi, r12d
    lea rsi, [k_moe_w1]
    mov rdx, rax
    mov r8d, 256
    mov r9d, 4096
    call kfd_mgpu_enqueue

    test qword [rsp + 8], M5_HAS_GDP
    jz .w4_dsa

    ; gdp_wo -> ACT_SPLITK_TMP + 1MiB (k=3, deferred reduce)
    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wo]
    lea rdx, [rbx + ACT_MIXER_OUT]
    lea rcx, [rbx + ACT_GDP_Y]
    mov r8d, r14d
    mov r9d, ((3 << 8) | 2 | 4 | 16)
    call enq_exl3_k12
    jmp .wave5

.w4_dsa:
    mov edi, r12d
    mov esi, [r15 + M5LayerGPU.dsa_idx]
    call get_kv_base
    push rax                    ; [rsp]=kv_base, [rsp+8]=U_max, [rsp+16]=layer_flags
    xor r10d, r10d
.w4_mqa_lp:
    cmp r10d, r14d
    jae .w4_mqa_done
    push r10
    call ka_alloc
    mov r8, rax
    mov r10, [rsp]
    mov r9, [rsp + 8]           ; kv_base
    mov ecx, [g_dsa_h_loc]
    shl ecx, 10
    imul rdx, r10, 1
    imul rdx, rcx
    lea rax, [rbx + ACT_DSA_Q]
    add rax, rdx
    mov [r8 + 0x00], rax
    mov [r8 + 0x08], r9
    mov rax, r9
    add rax, [g_kv_off_k_sc]
    mov [r8 + 0x10], rax
    mov rax, r9
    add rax, [g_kv_off_v_fp8]
    mov [r8 + 0x18], rax
    mov rax, r9
    add rax, [g_kv_off_v_sc]
    mov [r8 + 0x20], rax
    mov qword [r8 + 0x28], 0    ; dense short-ctx (<= 2048)
    lea rax, [rbx + ACT_DSA_O]
    add rax, rdx
    mov [r8 + 0x30], rax
    lea eax, [ebp + r10d + 1]
    mov [r8 + 0x38], eax
    mov dword [r8 + 0x3C], M5_DSA_TOPK
    mov qword [r8 + 0x40], 0
    mov qword [r8 + 0x48], 0
    mov ecx, [g_dsa_h_loc]
    shl ecx, 8
    mov edi, r12d
    lea rsi, [k_dsa_mqa]
    mov rdx, r8
    mov r8d, 256
    mov r9d, 8256
    call kfd_mgpu_enqueue_nobar
    pop r10
    inc r10d
    jmp .w4_mqa_lp
.w4_mqa_done:
    add rsp, 8

    ; === WAVE 5: moe_w2_k7 [BAR] + gdp_wo_red OR dsa_wo [NOBAR] ===
.wave5:
    call ka_alloc
    lea rdx, [rbx + ACT_SPLITK_TMP]
    mov [rax + 0x00], rdx
    mov rdx, [r15 + M5LayerGPU.exp_w2_trellis]
    mov [rax + 0x08], rdx
    mov rdx, [r15 + M5LayerGPU.exp_w2_suh]
    mov [rax + 0x10], rdx
    mov rdx, [r15 + M5LayerGPU.exp_w2_svh]
    mov [rax + 0x18], rdx
    lea rdx, [rbx + ACT_EXP_MID]
    mov [rax + 0x20], rdx
    lea rdx, [rbx + ACT_TOPK_W]
    mov [rax + 0x28], rdx
    lea rdx, [rbx + ACT_UNIQ_IDS]
    mov [rax + 0x30], rdx
    lea rdx, [rbx + ACT_UNIQ_MASK]
    mov [rax + 0x38], rdx
    lea rdx, [rbx + ACT_UNIQ_SLOTS]
    mov [rax + 0x40], rdx
    mov edx, M5_EXP_W2_TR_STRIDE
    mov ecx, M5_STRIDE_PTR_TABLE
    cmp dword [g_ws_active], 0
    cmovne edx, ecx
    mov [rax + 0x48], edx
    mov [rax + 0x4C], r14d
    mov edx, [rsp]              ; U_max
    mov [rax + 0x54], edx
    imul edx, r14d, (M5_LATENT_DIM * 4)
    mov [rax + 0x58], edx
    cmp r14d, 1
    jne .w5_multi
    mov dword [rax + 0x50], 6
    mov dword [rax + 0x5C], 2
    mov ecx, (144 * 256)
    mov r10d, 24
    jmp .w5_enq
.w5_multi:
    mov dword [rax + 0x50], 16
    mov dword [rax + 0x5C], 1
    mov ecx, (192 * 256)
    mov r10d, 32
.w5_enq:
    mov [rsp], r10              ; reuse [rsp] = S_moe (24 or 32)
    mov edi, r12d
    lea rsi, [k_moe_w2]
    mov rdx, rax
    mov r8d, 256
    mov r9d, 4096
    call kfd_mgpu_enqueue

    test qword [rsp + 8], M5_HAS_GDP
    jz .w5_dsa

    ; If skip_wave6 (0x100), both gdp_wo S=3 and moe_w2 S=24/32 are fused into k_ar_wide_write
    test qword [rsp + 8], 0x100
    jnz .me_done

    ; gdp_wo splitk_reduce (S=3, ACT_SPLITK_TMP+1MiB -> ACT_MIXER_OUT) [NOBAR]
    call ka_alloc
    lea rdx, [rbx + ACT_MIXER_OUT]
    mov [rax + 0x00], rdx
    lea rdx, [rbx + ACT_SPLITK_TMP + 1048576]
    mov [rax + 0x08], rdx
    imul edx, r14d, M5_DIM
    mov [rax + 0x10], edx
    mov dword [rax + 0x14], 3
    mov ecx, edx
    shl ecx, 2
    mov [rax + 0x18], ecx
    mov dword [rax + 0x1C], 0
    lea ecx, [edx + 255]
    shr ecx, 8
    shl ecx, 6
    mov edi, r12d
    lea rsi, [k_splitk_red]
    mov rdx, rax
    mov r8d, 64
    xor r9d, r9d
    call kfd_mgpu_enqueue_nobar
    jmp .wave6

.w5_dsa:
    ; dsa_wo -> ACT_SPLITK_TMP + 1MiB (k=4, deferred reduce)
    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wo]
    lea rdx, [rbx + ACT_MIXER_OUT]
    lea rcx, [rbx + ACT_DSA_O]
    mov r8d, r14d
    mov r9d, ((4 << 8) | 2 | 4 | 16)
    call enq_exl3_k12

    ; If skip_wave6 (0x100), both dsa_wo S=4 and moe_w2 S=24/32 are fused into k_ar_wide_write
    test qword [rsp + 8], 0x100
    jnz .me_done

    ; === WAVE 6: moe_w2_red [BAR] (+ dsa_wo_red [NOBAR] if DSA) ===
.wave6:
    call ka_alloc
    imul rdx, r14, (M5_DIM * 4)
    lea rdx, [rbx + ACT_MIXER_OUT + rdx]
    mov [rax + 0x00], rdx
    lea rdx, [rbx + ACT_SPLITK_TMP]
    mov [rax + 0x08], rdx
    imul edx, r14d, M5_LATENT_DIM
    mov [rax + 0x10], edx
    mov ecx, [rsp]              ; S_moe (24 or 32)
    mov [rax + 0x14], ecx
    shl edx, 2
    mov [rax + 0x18], edx
    mov dword [rax + 0x1C], 0
    imul ecx, r14d, (3 * 64)
    mov edi, r12d
    lea rsi, [k_splitk_red]
    mov rdx, rax
    mov r8d, 64
    xor r9d, r9d
    call kfd_mgpu_enqueue

    test qword [rsp + 8], M5_HAS_GDP
    jnz .me_done

    ; dsa_wo splitk_reduce (S=4, ACT_SPLITK_TMP+1MiB -> ACT_MIXER_OUT) [NOBAR]
    call ka_alloc
    lea rdx, [rbx + ACT_MIXER_OUT]
    mov [rax + 0x00], rdx
    lea rdx, [rbx + ACT_SPLITK_TMP + 1048576]
    mov [rax + 0x08], rdx
    imul edx, r14d, M5_DIM
    mov [rax + 0x10], edx
    mov dword [rax + 0x14], 4
    mov ecx, edx
    shl ecx, 2
    mov [rax + 0x18], ecx
    mov dword [rax + 0x1C], 0
    lea ecx, [edx + 255]
    shr ecx, 8
    shl ecx, 6
    mov edi, r12d
    lea rsi, [k_splitk_red]
    mov rdx, rax
    mov r8d, 64
    xor r9d, r9d
    call kfd_mgpu_enqueue_nobar

.me_done:
    add rsp, 16                 ; pop S_moe, layer_flags
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ----------------------------------------------------------------------------
; enq_stq_me_interleaved_rank(edi=rank, esi=L, edx=B, ecx=snap_or_pos, r8d=layer_flags)
; Fully overlapped Phase A (STQ Shortcut MoE) + Phase B (GDP-3 or short-ctx DSA)
; Assumes Wave 1 wideRead/rmsnorm already populated ACT_SC_IN and ACT_NORM_OUT.
; Works for both Nano (D=3072, L=768) and Flash (D=5120, L=1024).
; Reduces 13 sequential GPU drains per layer down to 6 (GDP) / 7 (DSA).
; ----------------------------------------------------------------------------
enq_stq_me_interleaved_rank:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    push r8                     ; [rsp] = layer_flags

    mov r12d, edi               ; rank
    mov r13d, esi               ; L
    mov r14d, edx               ; B
    mov ebp, ecx                ; snap_flag (GDP) or start_pos (DSA)
    call get_layer_ptr
    mov r15, rax                ; &M5LayerGPU
    lea rax, [g_act_vram]
    mov rbx, [rax + r12 * 8]    ; act_base

    ; === WAVE 2: rot_x(SC->ROT1) [BAR] + rot_x(NORM->ROT0) [NOBAR] + gate_w [NOBAR] ===
    mov edi, r12d
    lea rsi, [rbx + ACT_X_ROT_1]
    lea rdx, [rbx + ACT_SC_IN]
    mov ecx, r14d
    mov r8d, [g_m5_cfg + M5Config.dim]
    xor r9d, r9d                ; bar=1, k_off_g=0
    call enq_stq_rot_x

    mov edi, r12d
    lea rsi, [rbx + ACT_X_ROT_0]
    lea rdx, [rbx + ACT_NORM_OUT]
    mov ecx, r14d
    mov r8d, [g_m5_cfg + M5Config.dim]
    mov r9d, 0x10000            ; nobar=1, k_off_g=0
    call enq_stq_rot_x

    mov edi, r12d
    lea rsi, [rbx + ACT_ROUTER_LOGITS]
    mov rdx, [r15 + M5LayerGPU.gate_w]
    lea rcx, [rbx + ACT_SC_IN]
    mov r8d, M5_N_EXPERTS
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov r10d, (M5_N_EXPERTS * 4)
    mov r11d, r14d
    or r11d, (2 << 16)          ; nobar=1
    call enq_bf16_gemv

    ; === WAVE 3: router_top10 [BAR] + down_proj_f6 + ALL Mixer input projs [ALL NOBAR] ===
    call ka_alloc
    lea rdx, [rbx + ACT_TOPK_IDS]
    mov [rax + 0x00], rdx
    lea rdx, [rbx + ACT_TOPK_W]
    mov [rax + 0x08], rdx
    lea rdx, [rbx + ACT_ROUTER_LOGITS]
    mov [rax + 0x10], rdx
    mov rdx, [r15 + M5LayerGPU.router_biases]
    mov [rax + 0x18], rdx
    lea rdx, [rbx + ACT_UNIQ_IDS]
    mov [rax + 0x20], rdx
    lea rdx, [rbx + ACT_UNIQ_MASK]
    mov [rax + 0x28], rdx
    lea rdx, [rbx + ACT_UNIQ_SLOTS]
    mov [rax + 0x30], rdx
    mov [rax + 0x38], r14d
    mov edx, [g_tp]
    mov [rax + 0x3C], edx
    mov [rax + 0x40], r12d
    mov edx, [g_m5_cfg + M5Config.bias_on_logits]
    mov [rax + 0x44], edx
    xor rdx, rdx
    cmp dword [g_ws_active], 0
    je .sme_w3_nolog
    mov edx, [r15 + M5LayerGPU.moe_idx]
    cmp edx, [g_m5_cfg + M5Config.n_moe_layers]
    jne .sme_w3_slot_ok
    add edx, [g_ws_mtp_slot]
.sme_w3_slot_ok:
    shl rdx, 9
    add rdx, [g_gtt]
    add rdx, GTT_WS_DEC_LOG
.sme_w3_nolog:
    mov [rax + 0x48], rdx
    mov edi, r12d
    lea rsi, [k_router_top10]
    mov rdx, rax
    mov ecx, 256
    mov r8d, 256
    mov r9d, 320
    call kfd_mgpu_enqueue

    ; down_proj_f6(ACT_X_ROT_1 -> ACT_LATENT_IN, X_ROT=1, nobar=1)
    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.down_proj_f6]
    lea rdx, [rbx + ACT_LATENT_IN]
    lea rcx, [rbx + ACT_X_ROT_1]
    mov r8d, r14d
    mov r9d, (32 | 2)
    call enq_exl3_k12

    test qword [rsp], M5_HAS_GDP
    jz .sme_w3_dsa

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wq]
    lea rdx, [rbx + ACT_GDP_Q]
    lea rcx, [rbx + ACT_X_ROT_0]
    mov r8d, r14d
    mov r9d, (32 | 2)
    call enq_exl3_k12

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wk]
    lea rdx, [rbx + ACT_GDP_K]
    lea rcx, [rbx + ACT_X_ROT_0]
    mov r8d, r14d
    mov r9d, (32 | 2)
    call enq_exl3_k12

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wv]
    lea rdx, [rbx + ACT_GDP_V]
    lea rcx, [rbx + ACT_X_ROT_0]
    mov r8d, r14d
    mov r9d, (32 | 2)
    call enq_exl3_k12

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wo_gate]
    lea rdx, [rbx + ACT_GDP_GATE]
    lea rcx, [rbx + ACT_X_ROT_0]
    mov r8d, r14d
    mov r9d, (32 | 2)
    call enq_exl3_k12

    cmp r14d, 1
    jne .sme_w3_db_multi
    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.w_decay_beta_f6]
    lea rdx, [rbx + ACT_GDP_DB]
    lea rcx, [rbx + ACT_X_ROT_0]
    mov r8d, 1
    mov r9d, (32 | 2)
    call enq_exl3_k12
    jmp .sme_wave4
.sme_w3_db_multi:
    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.w_decay_f6]
    lea rdx, [rbx + ACT_GDP_DB]
    lea rcx, [rbx + ACT_X_ROT_0]
    mov r8d, r14d
    mov r9d, (32 | 2)
    call enq_exl3_k12

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.w_beta_f6]
    lea rdx, [rbx + ACT_GDP_DB + 2048]
    lea rcx, [rbx + ACT_X_ROT_0]
    mov r8d, r14d
    mov r9d, (32 | 2)
    call enq_exl3_k12
    jmp .sme_wave4

.sme_w3_dsa:
    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wq]
    lea rdx, [rbx + ACT_DSA_Q]
    lea rcx, [rbx + ACT_X_ROT_0]
    mov r8d, r14d
    mov r9d, (32 | 2)
    call enq_exl3_k12

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wk]
    lea rdx, [rbx + ACT_DSA_K]
    lea rcx, [rbx + ACT_X_ROT_0]
    mov r8d, r14d
    mov r9d, (32 | 2)
    call enq_exl3_k12

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wv]
    lea rdx, [rbx + ACT_DSA_V]
    lea rcx, [rbx + ACT_X_ROT_0]
    mov r8d, r14d
    mov r9d, (32 | 2)
    call enq_exl3_k12

    mov edi, r12d
    lea rsi, [rbx + ACT_IDX_K]
    mov rdx, [r15 + M5LayerGPU.idx_wk]
    lea rcx, [rbx + ACT_NORM_OUT]
    mov r8d, M5_IDX_DIM
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov r10d, (M5_IDX_DIM * 4)
    mov r11d, r14d
    or r11d, (2 << 16)
    call enq_bf16_gemv

    ; === WAVE 4: stq_w1 [BAR] + gdp3_step OR dsa_kv_idx [NOBAR] ===
.sme_wave4:
    ; In SSD streaming modes, poll Wave 3 router completion while projections execute
    cmp dword [g_ws_active], 0
    je .sme_w4_ws_done
    cmp dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_RAM_TO_VRAM
    je .sme_w4_ws_done
    mov edi, [r15 + M5LayerGPU.moe_idx]
    call m5_ws_ensure_layer_experts_poll
.sme_w4_ws_done:
    mov edi, r12d
    call get_global_ptr
    push rax                    ; [rsp+0] = &M5GlobalGPU, [rsp+8] = layer_flags

    call ka_alloc
    mov r10, [rsp]
    lea rdx, [rbx + ACT_EXP_MID]
    mov [rax + 0x00], rdx
    lea rdx, [rbx + ACT_LATENT_IN]
    mov [rax + 0x08], rdx
    mov rdx, [r15 + M5LayerGPU.exp_desc]
    mov [rax + 0x10], rdx
    mov rdx, [r15 + M5LayerGPU.exp_slot_ptrs]
    mov [rax + 0x18], rdx
    lea rdx, [rbx + ACT_UNIQ_IDS]
    mov [rax + 0x20], rdx
    lea rdx, [rbx + ACT_UNIQ_MASK]
    mov [rax + 0x28], rdx
    lea rdx, [rbx + ACT_UNIQ_SLOTS]
    mov [rax + 0x30], rdx
    mov rdx, [r10 + M5GlobalGPU.pair1_table]
    mov [rax + 0x38], rdx
    mov edx, [g_m5_cfg + M5Config.latent_dim]
    mov [rax + 0x40], edx
    mov edx, [g_m5_cfg + M5Config.expert_hidden]
    mov [rax + 0x44], edx
    mov dword [rax + 0x48], M5_TOPK_EXPERTS
    mov edx, [g_m5_cfg + M5Config.stq_pair1_flags]
    mov [rax + 0x4C], edx
    mov qword [rax + 0x50], 0
    mov qword [rax + 0x58], 0

    imul ecx, r14d, M5_TOPK_EXPERTS
    mov edx, [g_m5_cfg + M5Config.expert_hidden]
    shr edx, 7
    imul ecx, edx
    shl ecx, 8
    mov edi, r12d
    lea rsi, [k_stq_w1]
    mov rdx, rax
    mov r8d, 256
    mov r9d, 4096
    cmp dword [g_ws_need_gl2_inv], 0
    je .sme_w4_bar
    mov dword [g_ws_need_gl2_inv], 0
    call kfd_mgpu_enqueue_sys
    jmp .sme_w4_sent
.sme_w4_bar:
    call kfd_mgpu_enqueue
.sme_w4_sent:

    test qword [rsp + 8], M5_HAS_GDP
    jz .sme_w4_dsa

    ; gdp3_step [NOBAR]: overlaps 100% with stq_w1
    call ka_alloc
    mov r8, rax
    lea rax, [rbx + ACT_GDP_Q]
    mov [r8 + 0x00], rax
    lea rax, [rbx + ACT_GDP_K]
    mov [r8 + 0x08], rax
    lea rax, [rbx + ACT_GDP_V]
    mov [r8 + 0x10], rax
    lea rax, [rbx + ACT_GDP_GATE]
    mov [r8 + 0x18], rax
    lea rax, [rbx + ACT_GDP_DB]
    mov [r8 + 0x20], rax
    mov ecx, [g_gdp_h_loc]
    shl ecx, 2
    mov edx, 2048
    cmp r14d, 1
    cmovne ecx, edx
    lea rax, [rbx + ACT_GDP_DB]
    add rax, rcx
    mov [r8 + 0x28], rax
    mov rax, [r15 + M5LayerGPU.q_conv1d]
    mov [r8 + 0x30], rax
    mov rax, [r15 + M5LayerGPU.k_conv1d]
    mov [r8 + 0x38], rax
    mov rax, [r15 + M5LayerGPU.v_conv1d]
    mov [r8 + 0x40], rax

    mov ecx, [r15 + M5LayerGPU.gdp_idx]
    mov edx, [g_gdp_live_stride]
    imul rcx, rdx
    lea rax, [g_gdp_live]
    mov r9, [rax + r12 * 8]
    add r9, rcx
    mov eax, [g_gdp_h_loc]
    mov r10, rax
    shl r10, 15
    imul r11, rax, 1536
    mov [r8 + 0x60], r9
    lea rdx, [r9 + r10]
    mov [r8 + 0x48], rdx
    add rdx, r11
    mov [r8 + 0x50], rdx
    imul rcx, rax, 4608
    add rdx, rcx
    mov [r8 + 0x58], rdx
    mov rax, [r15 + M5LayerGPU.decay_a_log]
    mov [r8 + 0x68], rax
    mov rax, [r15 + M5LayerGPU.decay_dt_bias]
    mov [r8 + 0x70], rax
    mov rax, [r15 + M5LayerGPU.o_norm]
    mov [r8 + 0x78], rax
    lea rax, [rbx + ACT_GDP_Y]
    mov [r8 + 0x80], rax

    test ebp, ebp
    jz .sme_w4_no_snap
    mov ecx, [r15 + M5LayerGPU.gdp_idx]
    mov edx, [g_gdp_snap_stride]
    imul rcx, rdx
    lea rax, [g_gdp_snap]
    mov r9, [rax + r12 * 8]
    add r9, rcx
    mov [r8 + 0x88], r9
    mov rdx, r10
    shl rdx, 2
    add r9, rdx
    mov [r8 + 0x90], r9
    mov rdx, r11
    shl rdx, 2
    add r9, rdx
    mov [r8 + 0x98], r9
    mov eax, [g_gdp_h_loc]
    imul rdx, rax, (4 * 4608)
    add r9, rdx
    mov [r8 + 0xA0], r9
    jmp .sme_w4_snap_ok
.sme_w4_no_snap:
    mov qword [r8 + 0x88], 0
    mov qword [r8 + 0x90], 0
    mov qword [r8 + 0x98], 0
    mov qword [r8 + 0xA0], 0
.sme_w4_snap_ok:
    mov [r8 + 0xA8], r14d
    mov eax, [g_gdp_h_loc]
    mov [r8 + 0xAC], eax
    mov edx, [g_m5_cfg + M5Config.gdp_decay_lb]
    mov [r8 + 0xB0], edx
    mov dword [r8 + 0xB4], 0
    shl eax, 7
    mov ecx, eax
    mov edi, r12d
    lea rsi, [k_gdp3_step]
    mov rdx, r8
    mov r8d, 128
    mov r9d, 3584
    call kfd_mgpu_enqueue_nobar
    jmp .sme_wave5

.sme_w4_dsa:
    mov edi, r12d
    mov esi, [r15 + M5LayerGPU.dsa_idx]
    call get_kv_base
    push rax                    ; [rsp+0]=kv_base, [rsp+8]=global, [rsp+16]=layer_flags
    xor r10d, r10d
.sme_w4_kv_lp:
    cmp r10d, r14d
    jae .sme_w4_kv_done
    push r10
    call ka_alloc
    mov r8, rax
    mov r10, [rsp]
    mov r9, [rsp + 8]
    mov rcx, r10
    shl rcx, 10
    lea rax, [rbx + ACT_DSA_K]
    add rax, rcx
    mov [r8 + 0x00], rax
    lea rax, [rbx + ACT_DSA_V]
    add rax, rcx
    mov [r8 + 0x08], rax
    mov rcx, r10
    shl rcx, 9
    lea rax, [rbx + ACT_IDX_K]
    add rax, rcx
    mov [r8 + 0x10], rax
    mov rax, [r15 + M5LayerGPU.idx_k_norm_w]
    mov [r8 + 0x18], rax
    mov rax, [r15 + M5LayerGPU.idx_k_norm_b]
    mov [r8 + 0x20], rax
    mov qword [r8 + 0x28], 0
    mov qword [r8 + 0x30], 0
    mov qword [r8 + 0x38], 0
    mov qword [r8 + 0x40], 0
    mov [r8 + 0x48], r9
    mov rax, r9
    add rax, [g_kv_off_k_sc]
    mov [r8 + 0x50], rax
    mov rax, r9
    add rax, [g_kv_off_v_fp8]
    mov [r8 + 0x58], rax
    mov rax, r9
    add rax, [g_kv_off_v_sc]
    mov [r8 + 0x60], rax
    mov rax, r9
    add rax, [g_kv_off_ki_fp8]
    mov [r8 + 0x68], rax
    mov rax, r9
    add rax, [g_kv_off_ki_sc]
    mov [r8 + 0x70], rax
    lea eax, [ebp + r10d]
    mov [r8 + 0x78], eax
    mov dword [r8 + 0x7C], 0
    mov edi, r12d
    lea rsi, [k_dsa_kv_idx]
    mov rdx, r8
    mov ecx, 512
    mov r8d, 256
    mov r9d, 64
    call kfd_mgpu_enqueue_nobar
    pop r10
    inc r10d
    jmp .sme_w4_kv_lp
.sme_w4_kv_done:
    add rsp, 8

    ; === WAVE 5: stq_w2 [BAR] + rot_x(GDP_Y) OR dsa_mqa [NOBAR] ===
.sme_wave5:
    call ka_alloc
    pop r10                     ; &M5GlobalGPU ([rsp] = layer_flags)
    lea rdx, [rbx + ACT_SPLITK_TMP]
    mov [rax + 0x00], rdx
    lea rdx, [rbx + ACT_EXP_MID]
    mov [rax + 0x08], rdx
    lea rdx, [rbx + ACT_TOPK_W]
    mov [rax + 0x10], rdx
    mov rdx, [r15 + M5LayerGPU.exp_desc]
    mov [rax + 0x18], rdx
    mov rdx, [r15 + M5LayerGPU.exp_slot_ptrs]
    mov [rax + 0x20], rdx
    lea rdx, [rbx + ACT_UNIQ_IDS]
    mov [rax + 0x28], rdx
    lea rdx, [rbx + ACT_UNIQ_MASK]
    mov [rax + 0x30], rdx
    lea rdx, [rbx + ACT_UNIQ_SLOTS]
    mov [rax + 0x38], rdx
    mov rdx, [r10 + M5GlobalGPU.pair1_table]
    mov [rax + 0x40], rdx
    mov edx, [g_m5_cfg + M5Config.expert_hidden]
    mov [rax + 0x48], edx
    mov edx, [g_m5_cfg + M5Config.latent_dim]
    mov [rax + 0x4C], edx
    mov [rax + 0x50], r14d
    mov dword [rax + 0x54], M5_TOPK_EXPERTS
    mov r10d, 8
    mov ecx, 16
    cmp r14d, 1
    cmovne r10d, ecx
    mov [rax + 0x58], r10d
    mov edx, [g_m5_cfg + M5Config.stq_pair1_flags]
    mov [rax + 0x5C], edx
    imul edx, r14d, M5_TOPK_EXPERTS
    mov [rax + 0x60], edx
    mov dword [rax + 0x64], 0
    mov qword [rax + 0x68], 0

    push r10                    ; [rsp+0] = split_u, [rsp+8] = layer_flags
    mov ecx, [g_m5_cfg + M5Config.latent_dim]
    shr ecx, 7
    imul ecx, r10d
    shl ecx, 8
    mov edi, r12d
    lea rsi, [k_stq_w2]
    mov rdx, rax
    mov r8d, 256
    mov r9d, 4096
    call kfd_mgpu_enqueue

    test qword [rsp + 8], M5_HAS_GDP
    jz .sme_w5_dsa

    ; GDP: pre-rotate ACT_GDP_Y -> ACT_X_ROT_0 [NOBAR] concurrently with stq_w2
    mov edi, r12d
    lea rsi, [rbx + ACT_X_ROT_0]
    lea rdx, [rbx + ACT_GDP_Y]
    mov ecx, r14d
    mov r8d, [r15 + M5LayerGPU.wo + Exl3W.dims]
    shr r8d, 16                 ; K_wo
    mov r9d, [r15 + M5LayerGPU.wo + Exl3W.k2]
    shr r9d, 16
    or r9d, 0x10000             ; nobar=1
    call enq_stq_rot_x
    jmp .sme_wave6

.sme_w5_dsa:
    mov edi, r12d
    mov esi, [r15 + M5LayerGPU.dsa_idx]
    call get_kv_base
    push rax                    ; [rsp+0]=kv_base, [rsp+8]=split_u, [rsp+16]=layer_flags
    xor r10d, r10d
.sme_w5_mqa_lp:
    cmp r10d, r14d
    jae .sme_w5_mqa_done
    push r10
    call ka_alloc
    mov r8, rax
    mov r10, [rsp]
    mov r9, [rsp + 8]
    mov ecx, [g_dsa_h_loc]
    shl ecx, 10
    imul rdx, r10, 1
    imul rdx, rcx
    lea rax, [rbx + ACT_DSA_Q]
    add rax, rdx
    mov [r8 + 0x00], rax
    mov [r8 + 0x08], r9
    mov rax, r9
    add rax, [g_kv_off_k_sc]
    mov [r8 + 0x10], rax
    mov rax, r9
    add rax, [g_kv_off_v_fp8]
    mov [r8 + 0x18], rax
    mov rax, r9
    add rax, [g_kv_off_v_sc]
    mov [r8 + 0x20], rax
    mov qword [r8 + 0x28], 0    ; dense short-ctx (<= 2048)
    lea rax, [rbx + ACT_DSA_O]
    add rax, rdx
    mov [r8 + 0x30], rax
    lea eax, [ebp + r10d + 1]
    mov [r8 + 0x38], eax
    mov dword [r8 + 0x3C], M5_DSA_TOPK
    mov qword [r8 + 0x40], 0
    mov qword [r8 + 0x48], 0
    mov ecx, [g_dsa_h_loc]
    shl ecx, 8
    mov edi, r12d
    lea rsi, [k_dsa_mqa]
    mov rdx, r8
    mov r8d, 256
    mov r9d, 8256
    call kfd_mgpu_enqueue_nobar
    pop r10
    inc r10d
    jmp .sme_w5_mqa_lp
.sme_w5_mqa_done:
    add rsp, 8

    ; === WAVE 6: splitk_red [BAR] + wo(GDP, X_ROT=1) OR rot_x(DSA_O) [NOBAR] ===
.sme_wave6:
    call ka_alloc
    pop r10                     ; S = split_u ([rsp] = layer_flags)
    cmp dword [g_m5_cfg + M5Config.dim], M5_DIM
    jne .sme_w6_lat_sep
    imul rdx, r14, (M5_DIM * 4)
    lea rdx, [rbx + ACT_MIXER_OUT + rdx]
    jmp .sme_w6_lat_dst
.sme_w6_lat_sep:
    lea rdx, [rbx + ACT_LATENT_OUT]
.sme_w6_lat_dst:
    mov [rax + 0x00], rdx
    lea rdx, [rbx + ACT_SPLITK_TMP]
    mov [rax + 0x08], rdx
    mov edx, [g_m5_cfg + M5Config.latent_dim]
    imul edx, r14d
    mov [rax + 0x10], edx
    mov [rax + 0x14], r10d
    mov ecx, edx
    shl ecx, 2
    mov [rax + 0x18], ecx
    mov dword [rax + 0x1C], 0
    lea ecx, [edx + 255]
    shr ecx, 8
    shl ecx, 6
    mov edi, r12d
    lea rsi, [k_splitk_red]
    mov rdx, rax
    mov r8d, 64
    xor r9d, r9d
    call kfd_mgpu_enqueue

    test qword [rsp], M5_HAS_GDP
    jz .sme_w6_dsa

    ; GDP: wo(ACT_X_ROT_0 -> ACT_MIXER_OUT, X_ROT=1, nobar=1) concurrent with splitk_red
    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wo]
    lea rdx, [rbx + ACT_MIXER_OUT]
    lea rcx, [rbx + ACT_X_ROT_0]
    mov r8d, r14d
    mov r9d, (32 | 2)
    call enq_exl3_k12
    jmp .sme_done

.sme_w6_dsa:
    ; DSA: rot_x(ACT_DSA_O -> ACT_X_ROT_0) [NOBAR] then Wave 7 wo [BAR]
    mov edi, r12d
    lea rsi, [rbx + ACT_X_ROT_0]
    lea rdx, [rbx + ACT_DSA_O]
    mov ecx, r14d
    mov r8d, [r15 + M5LayerGPU.wo + Exl3W.dims]
    shr r8d, 16
    mov r9d, [r15 + M5LayerGPU.wo + Exl3W.k2]
    shr r9d, 16
    or r9d, 0x10000             ; nobar=1
    call enq_stq_rot_x

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wo]
    lea rdx, [rbx + ACT_MIXER_OUT]
    lea rcx, [rbx + ACT_X_ROT_0]
    mov r8d, r14d
    mov r9d, 32                 ; bar=1, X_ROT=1
    call enq_exl3_k12

.sme_done:
    add rsp, 8                  ; pop layer_flags
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
; enq_lmhead_all_slot(rdi=x_vram_off, esi=n_tok, edx=slot_id (0..3))
enq_lmhead_all:
    xor edx, edx
enq_lmhead_all_slot:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    mov r12, rdi                ; x_off inside act_vram
    mov r13d, esi               ; n_tok (1..4)
    mov ebp, edx                ; slot_id (0..3)

    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    jne .stq_lmh

    mov eax, [g_exact_lmhead]
    or eax, [g_samp_active]
    jnz .exact_full

    xor ebx, ebx
.hs_rk:
    cmp ebx, [g_tp]
    jae .lmh_done
    mov edi, ebx
    call get_global_ptr
    mov r14, rax                ; &M5GlobalGPU
    lea rax, [g_act_vram]
    mov r15, [rax + rbx * 8]    ; act_base

    mov r10d, [r14 + M5GlobalGPU.vocab_loc]
    shr r10d, 7                 ; n_chunks = vocab_loc / 128 (1024 TP2 / 2048 TP1)
    push r10

    ; 1. k_m5_quant_x_q8_1(ACT_HS_XQ8, x_f32, n_tok)
    call ka_alloc
    lea rdx, [r15 + ACT_HS_XQ8]
    mov [rax + 0x00], rdx
    lea rdx, [r15 + r12]
    mov [rax + 0x08], rdx
    mov [rax + 0x10], r13d
    mov dword [rax + 0x14], 0
    mov qword [rax + 0x18], 0
    imul ecx, r13d, (96 * 32)
    mov edi, ebx
    lea rsi, [k_quant_q8]
    mov rdx, rax
    mov r8d, 32
    xor r9d, r9d
    call kfd_mgpu_enqueue

    ; 2. k_m5_head_screen_2bit(PVAL, PIDX, W_2bit, XQ8, N_loc, n_chunks, n_tok)
    call ka_alloc
    mov r10, [rsp]              ; n_chunks
    lea rdx, [r15 + ACT_HS_PVAL]
    mov [rax + 0x00], rdx
    lea rdx, [r15 + ACT_HS_PIDX]
    mov [rax + 0x08], rdx
    lea rdx, [g_w2bit_vram]
    mov rdx, [rdx + rbx * 8]
    mov [rax + 0x10], rdx
    lea rdx, [r15 + ACT_HS_XQ8]
    mov [rax + 0x18], rdx
    mov edx, [r14 + M5GlobalGPU.vocab_loc]
    mov [rax + 0x20], edx
    mov [rax + 0x24], r10d
    mov [rax + 0x28], r13d
    mov dword [rax + 0x2C], 0
    mov ecx, r10d
    shl ecx, 7                  ; grid_x = n_chunks * 128
    mov edi, ebx
    lea rsi, [k_hs_screen]
    mov rdx, rax
    mov r8d, 128
    mov r9d, 256
    call kfd_mgpu_enqueue

    ; 3. k_m5_head_pick_toph(PVAL, PIDX, HOTC, HOTR, n_chunks, H = g_hs_top_h)
    call ka_alloc
    mov r10, [rsp]              ; n_chunks
    lea rdx, [r15 + ACT_HS_PVAL]
    mov [rax + 0x00], rdx
    lea rdx, [r15 + ACT_HS_PIDX]
    mov [rax + 0x08], rdx
    lea rdx, [r15 + ACT_HS_HOTC]
    mov [rax + 0x10], rdx
    lea rdx, [r15 + ACT_HS_HOTR]
    mov [rax + 0x18], rdx
    mov [rax + 0x20], r10d
    mov edx, [g_hs_top_h]
    mov [rax + 0x24], edx
    mov qword [rax + 0x28], 0
    mov ecx, r13d
    shl ecx, 6                  ; grid_x = n_tok * 64
    mov edi, ebx
    lea rsi, [k_hs_pick]
    mov rdx, rax
    mov r8d, 64
    mov r9d, 8704
    call kfd_mgpu_enqueue

    ; 4. k_m5_head_verify_i8w32(ARGMAX_VAL, ARGMAX_IDX, W_i8, W_scale, x_f32, HOTC, N_loc, H, n_tok, H_log2)
    call ka_alloc
    lea rdx, [r15 + ACT_ARGMAX_VAL]
    mov [rax + 0x00], rdx
    lea rdx, [r15 + ACT_ARGMAX_IDX]
    mov [rax + 0x08], rdx
    mov rdx, [r14 + M5GlobalGPU.output_i8]
    mov [rax + 0x10], rdx
    mov rdx, [r14 + M5GlobalGPU.output_scales]
    mov [rax + 0x18], rdx
    lea rdx, [r15 + r12]
    mov [rax + 0x20], rdx
    lea rdx, [r15 + ACT_HS_HOTC]
    mov [rax + 0x28], rdx
    mov edx, [r14 + M5GlobalGPU.vocab_loc]
    mov [rax + 0x30], edx
    mov edx, [g_hs_top_h]
    mov [rax + 0x34], edx
    mov [rax + 0x38], r13d
    mov edx, [g_hs_top_h_log2]
    mov [rax + 0x3C], edx
    mov ecx, [g_hs_top_h]
    shl ecx, 10                 ; H * 4 * 256
    imul ecx, r13d
    mov edi, ebx
    lea rsi, [k_hs_verify]
    mov rdx, rax
    mov r8d, 256
    mov r9d, 64
    call kfd_mgpu_enqueue

    ; 5. k_m5_lmhead_reduce_tp(H_red = g_hs_top_h * 4) -> coherent GTT_ARGMAX_OUT + slot*128 + rank*64
    call ka_alloc
    mov rdx, [g_gtt]
    add rdx, GTT_ARGMAX_OUT
    mov rcx, rbp
    shl rcx, 7
    add rdx, rcx
    mov rcx, rbx
    shl rcx, 6
    add rdx, rcx
    mov [rax + 0x00], rdx
    lea rdx, [r15 + ACT_ARGMAX_VAL]
    mov [rax + 0x08], rdx
    lea rdx, [r15 + ACT_ARGMAX_IDX]
    mov [rax + 0x10], rdx
    mov edx, [g_hs_top_h]
    shl edx, 2
    mov [rax + 0x18], edx
    mov [rax + 0x1C], r13d
    mov edx, [r14 + M5GlobalGPU.vocab_offset]
    mov [rax + 0x20], edx
    mov dword [rax + 0x24], 0
    mov qword [rax + 0x28], 0
    mov ecx, r13d
    shl ecx, 5
    mov edi, ebx
    lea rsi, [k_lmhead_red]
    mov rdx, rax
    mov r8d, 32
    xor r9d, r9d
    call kfd_mgpu_enqueue

    pop r10
    inc ebx
    jmp .hs_rk

.exact_full:
    xor ebx, ebx
.rk_lp:
    cmp ebx, [g_tp]
    jae .lmh_done
    mov edi, ebx
    call get_global_ptr
    mov r14, rax                ; &M5GlobalGPU
    lea rax, [g_act_vram]
    mov r15, [rax + rbx * 8]    ; act_base

    mov ecx, [r14 + M5GlobalGPU.vocab_loc]
    mov r10d, ecx
    shr r10d, 8                 ; num_wg = vocab_loc / 256 (512 TP2 / 1024 TP1)

    ; 1. k_m5_i8w32_lmhead (write exact full logits to ACT_LOGITS if stochastic sampling active)
    push r10
    call ka_alloc
    pop r10
    xor rdx, rdx
    cmp dword [g_samp_active], 0
    je .ex_no_log
    lea rdx, [r15 + ACT_LOGITS]
.ex_no_log:
    mov [rax + 0x00], rdx
    mov rdx, [r14 + M5GlobalGPU.output_i8]
    mov [rax + 0x08], rdx
    mov rdx, [r14 + M5GlobalGPU.output_scales]
    mov [rax + 0x10], rdx
    lea rdx, [r15 + r12]
    mov [rax + 0x18], rdx       ; x_f32
    lea rdx, [r15 + ACT_ARGMAX_VAL]
    mov [rax + 0x20], rdx
    lea rdx, [r15 + ACT_ARGMAX_IDX]
    mov [rax + 0x28], rdx
    mov edx, [r14 + M5GlobalGPU.vocab_loc]
    mov [rax + 0x30], edx       ; N
    mov [rax + 0x34], r13d      ; n_tok
    mov dword [rax + 0x38], 256 ; rows_per_wg
    mov [rax + 0x3C], r10d      ; num_wg

    mov ecx, r10d
    shl ecx, 8                  ; grid_x = num_wg * 256
    push r10
    mov edi, ebx
    lea rsi, [k_lmhead]
    mov rdx, rax
    mov r8d, 256
    mov r9d, 256
    call kfd_mgpu_enqueue
    pop r10

    ; 2. k_m5_lmhead_reduce_tp -> coherent GTT_ARGMAX_OUT + slot*128 + rank*64
    push r10
    call ka_alloc
    pop r10
    mov rdx, [g_gtt]
    add rdx, GTT_ARGMAX_OUT
    mov rcx, rbp
    shl rcx, 7
    add rdx, rcx
    mov rcx, rbx
    shl rcx, 6                  ; rank * 64
    add rdx, rcx
    mov [rax + 0x00], rdx       ; out_pair
    lea rdx, [r15 + ACT_ARGMAX_VAL]
    mov [rax + 0x08], rdx
    lea rdx, [r15 + ACT_ARGMAX_IDX]
    mov [rax + 0x10], rdx
    mov [rax + 0x18], r10d      ; H = num_wg
    mov [rax + 0x1C], r13d      ; n_tok
    mov edx, [r14 + M5GlobalGPU.vocab_offset]
    mov [rax + 0x20], edx       ; vocab_offset
    mov dword [rax + 0x24], 0
    mov qword [rax + 0x28], 0

    mov ecx, r13d
    shl ecx, 5                  ; grid_x = n_tok * 32
    mov edi, ebx
    lea rsi, [k_lmhead_red]
    mov rdx, rax
    mov r8d, 32
    xor r9d, r9d
    call kfd_mgpu_enqueue

    inc ebx
    jmp .rk_lp
.lmh_done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

.stq_lmh:
    mov eax, [g_exact_lmhead]
    or eax, [g_samp_active]
    jnz .stq_exact_full

    xor ebx, ebx
.stq_hs_rk:
    cmp ebx, [g_tp]
    jae .lmh_done
    mov edi, ebx
    call get_global_ptr
    mov r14, rax                ; &M5GlobalGPU
    lea rax, [g_act_vram]
    mov r15, [rax + rbx * 8]    ; act_base

    mov r10d, [r14 + M5GlobalGPU.vocab_loc]
    shr r10d, 7                 ; n_chunks = vocab_loc / 128
    push r10

    ; 1. k_stq_head_screen_2bit(PVAL, PIDX, W_2bit, x_f32, N_loc, K=dim, n_tok)
    call ka_alloc
    mov r10, [rsp]
    lea rdx, [r15 + ACT_HS_PVAL]
    mov [rax + 0x00], rdx
    lea rdx, [r15 + ACT_HS_PIDX]
    mov [rax + 0x08], rdx
    lea rdx, [g_w2bit_vram]
    mov rdx, [rdx + rbx * 8]
    mov [rax + 0x10], rdx
    lea rdx, [r15 + r12]
    mov [rax + 0x18], rdx
    mov edx, [r14 + M5GlobalGPU.vocab_loc]
    mov [rax + 0x20], edx
    mov edx, [g_m5_cfg + M5Config.dim]
    mov [rax + 0x24], edx
    mov [rax + 0x28], r13d
    mov dword [rax + 0x2C], 0
    mov ecx, r10d
    shl ecx, 7                  ; grid_x = n_chunks * 128
    mov edi, ebx
    lea rsi, [k_stq_hs]
    mov rdx, rax
    mov r8d, 128
    mov r9d, 2048
    call kfd_mgpu_enqueue

    ; 1b. Pre-rotate x -> ACT_X_ROT_0 [NOBAR] concurrently with k_stq_head_screen_2bit
    mov edi, ebx
    lea rsi, [r15 + ACT_X_ROT_0]
    lea rdx, [r15 + r12]
    mov ecx, r13d
    mov r8d, [g_m5_cfg + M5Config.dim]
    mov r9d, 0x10000            ; nobar=1, k_off_g=0
    call enq_stq_rot_x

    ; 2. k_stq_head_pick_toph(mode=0: HOTC, 0, PVAL, PIDX, n_chunks, H, n_tok, 0)
    call ka_alloc
    mov r10, [rsp]
    lea rdx, [r15 + ACT_HS_HOTC]
    mov [rax + 0x00], rdx
    mov qword [rax + 0x08], 0
    lea rdx, [r15 + ACT_HS_PVAL]
    mov [rax + 0x10], rdx
    lea rdx, [r15 + ACT_HS_PIDX]
    mov [rax + 0x18], rdx
    mov [rax + 0x20], r10d      ; in_len = n_chunks
    mov edx, [g_hs_top_h]
    mov [rax + 0x24], edx       ; out_k = H
    mov [rax + 0x28], r13d      ; n_tok
    mov dword [rax + 0x2C], 0   ; mode = 0
    mov ecx, r13d
    shl ecx, 5                  ; grid_x = n_tok * 32
    mov edi, ebx
    lea rsi, [k_stq_pick]
    mov rdx, rax
    mov r8d, 32
    mov r9d, 8192
    call kfd_mgpu_enqueue

    ; 3. k_fast6_g1_head_verify (X_ALREADY_ROTATED via ACT_X_ROT_0)
    call ka_alloc
    lea rdx, [r15 + ACT_ARGMAX_VAL]
    mov [rax + 0x00], rdx
    lea rdx, [r15 + ACT_ARGMAX_IDX]
    mov [rax + 0x08], rdx
    mov rdx, [r14 + M5GlobalGPU.output_i8]
    mov [rax + 0x10], rdx
    mov rdx, [r14 + M5GlobalGPU.output_scales]
    mov [rax + 0x18], rdx
    lea rdx, [r15 + ACT_X_ROT_0]
    mov [rax + 0x20], rdx
    lea rdx, [r15 + ACT_HS_HOTC]
    mov [rax + 0x28], rdx
    mov rdx, [r14 + M5GlobalGPU.fd_tables]
    mov [rax + 0x30], rdx
    mov edx, [r14 + M5GlobalGPU.vocab_loc]
    mov [rax + 0x38], edx
    mov edx, [g_m5_cfg + M5Config.dim]
    mov [rax + 0x3C], edx
    mov edx, [r14 + M5GlobalGPU.out_k_words]
    mov [rax + 0x40], edx
    mov edx, [g_hs_top_h]
    mov [rax + 0x44], edx
    mov [rax + 0x48], r13d
    mov edx, [g_hs_top_h_log2]
    or edx, 0x10000             ; bit 16 = X_ALREADY_ROTATED
    mov [rax + 0x4C], edx
    mov ecx, [g_hs_top_h]
    shl ecx, 10                 ; H * 4 * 256
    imul ecx, r13d
    mov edi, ebx
    lea rsi, [k_f6_hv]
    mov rdx, rax
    mov r8d, 256
    mov r9d, 9280
    call kfd_mgpu_enqueue

    ; 4. k_m5_lmhead_reduce_tp(H_red = g_hs_top_h * 4)
    call ka_alloc
    mov rdx, [g_gtt]
    add rdx, GTT_ARGMAX_OUT
    mov rcx, rbp
    shl rcx, 7
    add rdx, rcx
    mov rcx, rbx
    shl rcx, 6
    add rdx, rcx
    mov [rax + 0x00], rdx
    lea rdx, [r15 + ACT_ARGMAX_VAL]
    mov [rax + 0x08], rdx
    lea rdx, [r15 + ACT_ARGMAX_IDX]
    mov [rax + 0x10], rdx
    mov edx, [g_hs_top_h]
    shl edx, 2
    mov [rax + 0x18], edx
    mov [rax + 0x1C], r13d
    mov edx, [r14 + M5GlobalGPU.vocab_offset]
    mov [rax + 0x20], edx
    mov dword [rax + 0x24], 0
    mov qword [rax + 0x28], 0
    mov ecx, r13d
    shl ecx, 5
    mov edi, ebx
    lea rsi, [k_lmhead_red]
    mov rdx, rax
    mov r8d, 32
    xor r9d, r9d
    call kfd_mgpu_enqueue

    pop r10
    inc ebx
    jmp .stq_hs_rk

.stq_exact_full:
    xor ebx, ebx
.stq_ex_rk:
    cmp ebx, [g_tp]
    jae .lmh_done
    mov edi, ebx
    call get_global_ptr
    mov r14, rax
    lea rax, [g_act_vram]
    mov r15, [rax + rbx * 8]

    ; 1a. Pre-rotate x -> ACT_X_ROT_0 once for full LM head GEMV
    mov edi, ebx
    lea rsi, [r15 + ACT_X_ROT_0]
    lea rdx, [r15 + r12]
    mov ecx, r13d
    mov r8d, [g_m5_cfg + M5Config.dim]
    xor r9d, r9d
    call enq_stq_rot_x

    ; 1b. k_fast6_g1_gemv -> ACT_LOGITS[n_tok, vocab_loc] (X_ROT + R2 when B in {1,4})
    call ka_alloc
    lea rdx, [r15 + ACT_LOGITS]
    mov [rax + 0x00], rdx
    mov rdx, [r14 + M5GlobalGPU.output_i8]
    mov [rax + 0x08], rdx
    mov rdx, [r14 + M5GlobalGPU.output_scales]
    mov [rax + 0x10], rdx
    lea rdx, [r15 + ACT_X_ROT_0]
    mov [rax + 0x18], rdx
    mov rdx, [r14 + M5GlobalGPU.fd_tables]
    mov [rax + 0x20], rdx
    mov edx, [r14 + M5GlobalGPU.vocab_loc]
    mov [rax + 0x28], edx       ; N
    mov ecx, [g_m5_cfg + M5Config.dim]
    mov [rax + 0x2C], ecx       ; K
    mov r8d, [r14 + M5GlobalGPU.out_k_words]
    mov [rax + 0x30], r8d       ; k_words
    mov [rax + 0x34], r13d      ; B
    mov dword [rax + 0x38], 0   ; sk_shift = 0
    mov dword [rax + 0x3C], 0   ; k_offset_g = 0
    mov r8d, edx
    shl r8d, 2
    mov [rax + 0x40], r8d       ; y_tok_stride
    imul r8d, r13d
    mov [rax + 0x44], r8d       ; y_split_stride
    shl ecx, 2
    mov [rax + 0x48], ecx       ; x_tok_stride
    mov r8d, 2                  ; X_ALREADY_ROTATED
    lea ecx, [edx + 7]
    shr ecx, 3
    cmp r13d, 1
    je .stq_ex_r2
    cmp r13d, 4
    jne .stq_ex_go
.stq_ex_r2:
    or r8d, 8                   ; ROWS_PER_WAVE_2
    lea ecx, [edx + 15]
    shr ecx, 4
.stq_ex_go:
    mov [rax + 0x4C], r8d
    shl ecx, 8                  ; grid_x = WGs * 256
    mov edi, ebx
    lea rsi, [k_f6_gemv]
    mov rdx, rax
    mov r8d, 256
    mov r9d, 12800
    call kfd_mgpu_enqueue

    ; 2. k_m5_lmhead_reduce_tp (in_idx=0 implicit 0..vocab_loc-1) -> GTT_ARGMAX_OUT
    call ka_alloc
    mov rdx, [g_gtt]
    add rdx, GTT_ARGMAX_OUT
    mov rcx, rbp
    shl rcx, 7
    add rdx, rcx
    mov rcx, rbx
    shl rcx, 6
    add rdx, rcx
    mov [rax + 0x00], rdx
    lea rdx, [r15 + ACT_LOGITS]
    mov [rax + 0x08], rdx
    mov qword [rax + 0x10], 0   ; implicit idx 0..H-1
    mov edx, [r14 + M5GlobalGPU.vocab_loc]
    mov [rax + 0x18], edx
    mov [rax + 0x1C], r13d
    mov edx, [r14 + M5GlobalGPU.vocab_offset]
    mov [rax + 0x20], edx
    mov dword [rax + 0x24], 0
    mov qword [rax + 0x28], 0
    mov ecx, r13d
    shl ecx, 5
    mov edi, ebx
    lea rsi, [k_lmhead_red]
    mov rdx, rax
    mov r8d, 32
    xor r9d, r9d
    call kfd_mgpu_enqueue

    inc ebx
    jmp .stq_ex_rk

; enq_argmax_embed_all(rdi=dst_off_in_act_or_0, esi=slot_id (0..3), edx=draft_idx (0..3), ecx=flags)
; flags: bit0=read GTT_DRAFT_TOKS[draft_idx] directly, bit1=broadcast into ACT_S_STREAMS[draft_idx]
enq_argmax_embed_all:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    mov r12, rdi                ; dst_off (or 0)
    mov r13d, esi               ; slot_id
    mov r14d, edx               ; draft_idx
    mov r15d, ecx               ; flags

    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    jne .stq_ae

    xor ebx, ebx
.rk_lp:
    cmp ebx, [g_tp]
    jae .ae_done
    mov edi, ebx
    call get_global_ptr
    mov rbp, rax                ; &M5GlobalGPU
    call ka_alloc
    mov r8, rax

    lea rax, [g_act_vram]
    mov r9, [rax + rbx * 8]     ; act_base
    xor rdx, rdx
    test r12, r12
    jz .no_dst
    lea rdx, [r9 + r12]
.no_dst:
    mov [r8 + 0x00], rdx        ; dst_f32
    mov rdx, [rbp + M5GlobalGPU.tok_i8]
    mov [r8 + 0x08], rdx        ; tok_i8
    mov rdx, [rbp + M5GlobalGPU.tok_scales]
    mov [r8 + 0x10], rdx        ; tok_scales
    mov rdx, [g_gtt]
    add rdx, GTT_ARGMAX_OUT
    mov ecx, r13d
    shl ecx, 7                  ; slot_id * 128
    add rdx, rcx
    mov [r8 + 0x18], rdx        ; argmax_slot
    mov rdx, [g_gtt]
    add rdx, GTT_DRAFT_TOKS
    lea rdx, [rdx + r14 * 4]
    mov [r8 + 0x20], rdx        ; draft_toks_gtt
    xor rdx, rdx
    test r15d, 2
    jz .no_str
    imul rcx, r14, (3 * M5_DIM * 4)
    lea rdx, [r9 + rcx]         ; ACT_S_STREAMS + draft_idx * 36864
.no_str:
    mov [r8 + 0x28], rdx        ; streams_row
    mov eax, [g_tp]
    mov [r8 + 0x30], eax        ; tp
    mov [r8 + 0x34], ebx        ; rank
    mov [r8 + 0x38], r15d       ; flags
    mov dword [r8 + 0x3C], 0
    mov rdx, [g_gtt]
    add rdx, GTT_AR_STATUS
    mov [r8 + 0x40], rdx        ; status (GTT_AR_STATUS)
    mov qword [r8 + 0x48], 0    ; timeout=0 (default 200M ticks), reserved2=0

    mov edi, ebx
    lea rsi, [k_argmax_embed]
    mov rdx, r8
    mov ecx, (96 * 32)
    mov r8d, 32
    xor r9d, r9d
    test r15d, 1
    jnz .ae_sys
    call kfd_mgpu_enqueue
    jmp .ae_next
.ae_sys:
    call kfd_mgpu_enqueue_sys
.ae_next:
    inc ebx
    jmp .rk_lp
.ae_done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

.stq_ae:
    xor ebx, ebx
.stq_ae_rk:
    cmp ebx, [g_tp]
    jae .ae_done
    mov edi, ebx
    call get_global_ptr
    mov rbp, rax                ; &M5GlobalGPU
    lea rax, [g_act_vram]
    mov r9, [rax + rbx * 8]     ; act_base

    ; 1. If !(flags & 1): poll GTT_ARGMAX_OUT[slot] and write GTT_DRAFT_TOKS[draft_idx] (SKIP_EMBED=4)
    test r15d, 1
    jnz .stq_ae_deq
    call ka_alloc
    mov r8, rax
    mov qword [r8 + 0x00], 0
    mov qword [r8 + 0x08], 0
    mov qword [r8 + 0x10], 0
    mov rdx, [g_gtt]
    add rdx, GTT_ARGMAX_OUT
    mov ecx, r13d
    shl ecx, 7
    add rdx, rcx
    mov [r8 + 0x18], rdx        ; argmax_slot
    mov rdx, [g_gtt]
    add rdx, GTT_DRAFT_TOKS
    lea rdx, [rdx + r14 * 4]
    mov [r8 + 0x20], rdx        ; draft_toks_gtt
    mov qword [r8 + 0x28], 0
    mov eax, [g_tp]
    mov [r8 + 0x30], eax
    mov [r8 + 0x34], ebx
    mov eax, r15d
    or eax, 4                   ; bit 2 = SKIP_EMBED
    mov [r8 + 0x38], eax
    mov dword [r8 + 0x3C], 0
    mov rdx, [g_gtt]
    add rdx, GTT_AR_STATUS
    mov [r8 + 0x40], rdx
    mov qword [r8 + 0x48], 0
    push r9
    mov edi, ebx
    lea rsi, [k_argmax_embed]
    mov rdx, r8
    mov ecx, 32
    mov r8d, 32
    xor r9d, r9d
    call kfd_mgpu_enqueue
    pop r9

.stq_ae_deq:
    ; 2. k_fast6_g1_dequant_rows(M=1, ids=GTT_DRAFT_TOKS+draft_idx*4) -> act + (r12 ? r12 : ACT_MTP_EMB)
    mov r10, r12
    mov rax, ACT_MTP_EMB
    test r10, r10
    cmovz r10, rax
    add r10, r9                 ; r10 = emb_va
    push r9
    push r10
    call ka_alloc
    mov r8, rax
    pop r10
    pop r9

    mov [r8 + 0x00], r10        ; y_f32
    mov rdx, [rbp + M5GlobalGPU.tok_i8]
    mov [r8 + 0x08], rdx        ; w_i32
    mov rdx, [rbp + M5GlobalGPU.tok_scales]
    mov [r8 + 0x10], rdx        ; sc_f32
    mov rdx, [g_gtt]
    add rdx, GTT_DRAFT_TOKS
    lea rdx, [rdx + r14 * 4]
    mov [r8 + 0x18], rdx        ; ids_u32
    mov rdx, [rbp + M5GlobalGPU.fd_tables]
    mov [r8 + 0x20], rdx        ; tables
    mov dword [r8 + 0x28], 1    ; M = 1
    mov edx, [g_m5_cfg + M5Config.dim]
    mov [r8 + 0x2C], edx        ; K = dim
    mov edx, [rbp + M5GlobalGPU.tok_k_words]
    mov [r8 + 0x30], edx        ; k_words
    mov dword [r8 + 0x34], M5_VOCAB
    mov dword [r8 + 0x38], 0    ; k_offset_g
    mov dword [r8 + 0x3C], 0    ; flags = 0 (inv-rotate)
    push r9
    push r10
    mov edi, ebx
    lea rsi, [k_f6_deq]
    mov rdx, r8
    mov ecx, 256
    mov r8d, 256
    mov r9d, 8704
    call kfd_mgpu_enqueue_sys
    pop r10
    pop r9

    ; 3. If flags & 2: broadcast emb_va -> ACT_S_STREAMS + draft_idx * 3 * D * 4
    test r15d, 2
    jz .stq_ae_next
    push r9
    push r10
    call ka_alloc
    mov r8, rax
    pop r10
    pop r9
    mov ecx, [g_m5_cfg + M5Config.dim]
    imul ecx, ecx, 12           ; 3 * D * 4
    imul rcx, r14
    lea rdx, [r9 + rcx]
    mov [r8 + 0x00], rdx        ; streams
    mov [r8 + 0x08], r10        ; emb
    mov dword [r8 + 0x10], 1    ; rows = 1
    mov edx, [g_m5_cfg + M5Config.dim]
    mov [r8 + 0x14], edx        ; D
    mov qword [r8 + 0x18], 0
    mov edi, ebx
    lea rsi, [k_init_wide]
    mov rdx, r8
    mov ecx, 256
    mov r8d, 256
    xor r9d, r9d
    call kfd_mgpu_enqueue

.stq_ae_next:
    inc ebx
    jmp .stq_ae_rk

; read_argmax_tok(edi=tok_idx) -> eax = global winning token ID
; Reads coherent GTT_ARGMAX_OUT across ranks after sync_and_reset_ka()
read_argmax_tok:
    mov rdx, [g_gtt]
    add rdx, GTT_ARGMAX_OUT
    mov eax, edi
    shl eax, 3                  ; tok_idx * 8
    movss xmm0, [rdx + rax]     ; val0
    mov ecx, [rdx + rax + 4]    ; idx0
    cmp dword [g_tp], 1
    je .ret_c
    movss xmm1, [rdx + rax + 64]    ; val1
    mov r8d, [rdx + rax + 68]       ; idx1
    ucomiss xmm1, xmm0
    jbe .ret_c                  ; tie goes to smaller idx (GPU0 < GPU1)
    mov eax, r8d
    ret
.ret_c:
    mov eax, ecx
    ret

; embed_to_gtt(rdi=tok_ids_ptr, esi=B): CPU Int8W32 embed -> coherent GTT_EMB_STAGE
embed_to_gtt:
    push rbx
    push r12
    push r13
    push r14
    mov r12, rdi
    mov r13d, esi
    mov r14, [g_gtt]
    add r14, GTT_EMB_STAGE
    xor ebx, ebx
.lp:
    cmp ebx, r13d
    jae .done
    mov edi, [r12 + rbx * 4]
    mov rsi, r14
    call m5_embed_token
    add r14, (M5_DIM * 4)
    inc ebx
    jmp .lp
.done:
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; dump_vram_to_file(rdi=gpu0_va, rsi=byte_len)
dump_vram_to_file:
    push r12
    push r13
    mov r12, rdi                ; gpu_src
    mov r13, rsi                ; byte_len
    xor edi, edi
    lea rsi, [g_dump_buf]
    mov rdx, r12
    mov rcx, r13
    call kfd_mgpu_download
    test eax, eax
    js .derr
    mov edi, AT_FDCWD
    mov rsi, [g_dump_out]
    mov edx, (O_WRONLY | O_CREAT | O_TRUNC)
    mov r10d, 0644o
    mov eax, SYS_openat
    syscall
    test rax, rax
    js .derr
    mov r12, rax
    mov edi, r12d
    lea rsi, [g_dump_buf]
    mov rdx, r13
    mov eax, SYS_write
    syscall
    mov edi, r12d
    mov eax, SYS_close
    syscall
    lea rdi, [m_dumped]
    call kfd_print_str
    mov edi, [g_dump_layer]
    call print_u64
    lea rdi, [m_to]
    call kfd_print_str
    mov rdi, [g_dump_out]
    call kfd_print_str
    lea rdi, [m_nl]
    call kfd_print_str
    pop r13
    pop r12
    ret
.derr:
    mov edi, 0xE0000018
    jmp fatal

; enq_stq_embed_all(rdi=tok_ids_ptr, esi=B, rdx=dst_off_in_act, ecx=do_init_wide)
; Stages u32 tok_ids[0..B-1] to GTT_EMB_STAGE and runs FAST6-G1 GPU gather (+ optional init_wide)
enq_stq_embed_all:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    mov r12d, esi               ; B
    mov r13, rdx                ; dst_off_in_act
    mov r14d, ecx               ; do_init_wide

    ; Stage tok_ids[0..B-1] -> GTT_EMB_STAGE
    mov rsi, rdi
    mov rdi, [g_gtt]
    add rdi, GTT_EMB_STAGE
    mov ecx, r12d
    rep movsd
    sfence

    xor ebx, ebx
.se_rk:
    cmp ebx, [g_tp]
    jae .se_done
    mov edi, ebx
    call get_global_ptr
    mov rbp, rax
    lea rax, [g_act_vram]
    mov r15, [rax + rbx * 8]

    call ka_alloc
    lea rdx, [r15 + r13]
    mov [rax + 0x00], rdx       ; y_f32
    mov rdx, [rbp + M5GlobalGPU.tok_i8]
    mov [rax + 0x08], rdx       ; w_i32
    mov rdx, [rbp + M5GlobalGPU.tok_scales]
    mov [rax + 0x10], rdx       ; sc_f32
    mov rdx, [g_gtt]
    add rdx, GTT_EMB_STAGE
    mov [rax + 0x18], rdx       ; ids_u32
    mov rdx, [rbp + M5GlobalGPU.fd_tables]
    mov [rax + 0x20], rdx       ; tables
    mov [rax + 0x28], r12d      ; M = B
    mov edx, [g_m5_cfg + M5Config.dim]
    mov [rax + 0x2C], edx       ; K = dim
    mov edx, [rbp + M5GlobalGPU.tok_k_words]
    mov [rax + 0x30], edx       ; k_words
    mov dword [rax + 0x34], M5_VOCAB
    mov dword [rax + 0x38], 0   ; k_offset_g
    mov dword [rax + 0x3C], 0   ; flags = 0 (inv-rotate)
    mov ecx, r12d
    shl ecx, 8
    mov edi, ebx
    lea rsi, [k_f6_deq]
    mov rdx, rax
    mov r8d, 256
    mov r9d, 8704
    call kfd_mgpu_enqueue_sys

    test r14d, r14d
    jz .se_next
    call ka_alloc
    mov [rax + 0x00], r15       ; streams = ACT_S_STREAMS
    lea rdx, [r15 + r13]
    mov [rax + 0x08], rdx       ; emb
    mov [rax + 0x10], r12d      ; rows = B
    mov edx, [g_m5_cfg + M5Config.dim]
    mov [rax + 0x14], edx       ; D
    mov qword [rax + 0x18], 0
    mov ecx, r12d
    shl ecx, 8
    mov edi, ebx
    lea rsi, [k_init_wide]
    mov rdx, rax
    mov r8d, 256
    xor r9d, r9d
    call kfd_mgpu_enqueue

.se_next:
    inc ebx
    jmp .se_rk
.se_done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ----------------------------------------------------------------------------
; run_trunk_step(rdi=tok_ids_ptr, esi=B (1 or 4), edx=do_lmhead (0=no,1=last,2=all), ecx=snap_flag)
; Runs full trunk + final readout norm (+ optional lm_head), syncs all GPUs,
; advances g_trunk_pos += B.
; ----------------------------------------------------------------------------
run_trunk_step:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    mov r12d, esi
    and r12d, 0xFFFF            ; B (1 or 4)
    mov r13d, edx               ; do_lmhead
    mov r14d, ecx               ; snap_flag

    ; 1. Embed -> ACT_S_STREAMS (skip if esi & 0x10000: GPU pre-embedded)
    PROF_BEGIN
    mov eax, [g_prof_active]
    mov [g_prof_in_trunk], eax
    test esi, 0x10000
    jnz .init_done
    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    je .init_exl3
    mov esi, r12d
    mov rdx, ACT_MTP_EMB
    mov ecx, 1                  ; do_init_wide = 1
    call enq_stq_embed_all
    jmp .init_done
.init_exl3:
    mov esi, r12d
    call embed_to_gtt

    ; 2. k_m5_init_wide on all ranks: GTT_EMB_STAGE -> ACT_S_STREAMS[B, 3, D]
    xor ebx, ebx
.init_rk:
    cmp ebx, [g_tp]
    jae .init_done
    call ka_alloc
    lea rdx, [g_act_vram]
    mov rdx, [rdx + rbx * 8]
    mov [rax + 0x00], rdx       ; streams
    mov rdx, [g_gtt]
    add rdx, GTT_EMB_STAGE
    mov [rax + 0x08], rdx       ; emb (coherent GTT)
    mov [rax + 0x10], r12d      ; rows = B
    mov edx, [g_m5_cfg + M5Config.dim]
    mov [rax + 0x14], edx
    mov qword [rax + 0x18], 0
    mov ecx, r12d
    shl ecx, 8
    mov edi, ebx
    lea rsi, [k_init_wide]
    mov rdx, rax
    mov r8d, 256
    xor r9d, r9d
    call kfd_mgpu_enqueue_sys
    inc ebx
    jmp .init_rk
.init_done:
    PROF_END_ALL 0

    ; 3. Main trunk layer loop (L = 0 .. n_main_layers - 1)
    xor ebp, ebp                ; L = 0
.layer_lp:
    cmp ebp, [g_m5_cfg + M5Config.n_main_layers]
    jae .layers_done

    lea rax, [g_m5_layer_flags]
    movzx r15d, byte [rax + rbp] ; r15d = layer flags

    ; --- Phase A + B: Overlapped Shortcut MoE + Mixer on ME/*E layers ---
    ; (When --profile or long-ctx DSA > 2048, use serial path.)
    test r15d, M5_HAS_MOE
    jz .phase_mixer
    cmp dword [g_prof_in_trunk], 0
    jne .serial_ab
    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    je .chk_exl3_ab
.chk_stq_dsa:
    test r15d, M5_HAS_GDP
    jnz .stq_interleaved_ab
    mov eax, [g_trunk_pos]
    add eax, r12d
    cmp eax, M5_DSA_TOPK
    ja .serial_ab

.stq_interleaved_ab:
    xor ebx, ebx
.stq_me_rk:
    cmp ebx, [g_tp]
    jae .mix_ar
    mov edi, ebx
    mov esi, ebp
    call get_layer_ptr
    mov r8, rax
    lea rax, [g_act_vram]
    mov r9, [rax + rbx * 8]

    ; Wave 1: wideRead(sc) [BAR] + wideRead(attn) [NOBAR]
    push r8
    push r9
    mov edi, ebx
    lea rsi, [r9 + ACT_SC_IN]
    mov rdx, [r8 + M5LayerGPU.sc_pre_norm]
    mov rcx, [r8 + M5LayerGPU.sc_read_logit]
    mov r8d, r12d
    call enq_wide_read
    pop r9
    pop r8

    mov edi, ebx
    lea rsi, [r9 + ACT_NORM_OUT]
    mov rdx, [r8 + M5LayerGPU.attn_norm]
    mov rcx, [r8 + M5LayerGPU.attn_read_logit]
    mov r8d, r12d
    or r8d, 0x10000             ; nobar
    call enq_wide_read

    mov edi, ebx
    mov esi, ebp
    mov edx, r12d
    mov ecx, r14d
    mov eax, [g_trunk_pos]
    test r15d, M5_HAS_GDP
    cmovz ecx, eax
    mov r8d, r15d
    call enq_stq_me_interleaved_rank

    inc ebx
    jmp .stq_me_rk

.chk_exl3_ab:
    test r15d, M5_HAS_GDP
    jnz .interleaved_ab
    ; DSA + MoE: check if start_pos + B <= M5_DSA_TOPK
    mov eax, [g_trunk_pos]
    add eax, r12d
    cmp eax, M5_DSA_TOPK
    ja .serial_ab

.interleaved_ab:
    xor ebx, ebx
.me_rk:
    cmp ebx, [g_tp]
    jae .mix_ar
    mov edi, ebx
    mov esi, ebp
    call get_layer_ptr
    mov r8, rax
    lea rax, [g_act_vram]
    mov r9, [rax + rbx * 8]

    ; Wave 1: wideRead(sc) [BAR] + wideRead(attn) [NOBAR]
    push r8
    push r9
    mov edi, ebx
    lea rsi, [r9 + ACT_SC_IN]
    mov rdx, [r8 + M5LayerGPU.sc_pre_norm]
    mov rcx, [r8 + M5LayerGPU.sc_read_logit]
    mov r8d, r12d
    call enq_wide_read
    pop r9
    pop r8

    mov edi, ebx
    lea rsi, [r9 + ACT_NORM_OUT]
    mov rdx, [r8 + M5LayerGPU.attn_norm]
    mov rcx, [r8 + M5LayerGPU.attn_read_logit]
    mov r8d, r12d
    or r8d, 0x10000             ; nobar
    call enq_wide_read

    ; Waves 2..6: interleaved MoE + GDP/DSA
    mov edi, ebx
    mov esi, ebp
    mov edx, r12d
    mov ecx, r14d               ; snap_flag (GDP)
    mov eax, [g_trunk_pos]      ; start_pos (DSA)
    test r15d, M5_HAS_GDP
    cmovz ecx, eax
    mov r8d, r15d
    or r8d, 0x100               ; skip_wave6=1: fuse wo S=3/4 + moe_w2 S=24/32 into k_ar_wide_write
    call enq_me_interleaved_rank

    inc ebx
    jmp .me_rk

.serial_ab:
    xor ebx, ebx
.sc_rk:
    cmp ebx, [g_tp]
    jae .phase_mixer
    mov edi, ebx
    mov esi, ebp
    call get_layer_ptr
    mov r8, rax
    lea rax, [g_act_vram]
    mov r9, [rax + rbx * 8]

    mov edi, ebx
    lea rsi, [r9 + ACT_SC_IN]
    mov rdx, [r8 + M5LayerGPU.sc_pre_norm]
    mov rcx, [r8 + M5LayerGPU.sc_read_logit]
    mov r8d, r12d
    call enq_wide_read

    mov edi, ebx
    mov esi, ebp
    mov edx, r12d
    call enq_moe_routed_rank

    inc ebx
    jmp .sc_rk

    ; --- Phase B: Mixer (GDP-3 or DSA) ---
.phase_mixer:
    test r15d, (M5_HAS_GDP | M5_HAS_DSA)
    jz .phase_ffn

    xor ebx, ebx
.mix_rk:
    cmp ebx, [g_tp]
    jae .mix_ar
    mov edi, ebx
    mov esi, ebp
    call get_layer_ptr
    mov r8, rax
    lea rax, [g_act_vram]
    mov r9, [rax + rbx * 8]

    mov edi, ebx
    lea rsi, [r9 + ACT_NORM_OUT]
    mov rdx, [r8 + M5LayerGPU.attn_norm]
    mov rcx, [r8 + M5LayerGPU.attn_read_logit]
    mov r8d, r12d
    call enq_wide_read

    test r15d, M5_HAS_GDP
    jz .mix_dsa
    mov edi, ebx
    mov esi, ebp
    mov edx, r12d
    mov ecx, r14d               ; snap_flag
    call enq_gdp_mixer_rank
    jmp .mix_rk_next
.mix_dsa:
    mov edi, ebx
    mov esi, ebp
    mov edx, r12d
    mov ecx, [g_trunk_pos]
    call enq_dsa_mixer_rank
.mix_rk_next:
    inc ebx
    jmp .mix_rk

    ; --- Phase B2: Fused Mixer (+ MoE Latent + ALL split-K reduces) AllReduce & wideWrite ---
.mix_ar:
    PROF_BEGIN
    mov edx, [g_m5_cfg + M5Config.dim]
    mov eax, edx
    add eax, [g_m5_cfg + M5Config.latent_dim]
    xor esi, esi
    mov r10d, ACT_LATENT_OUT
    test r15d, M5_HAS_MOE
    cmovnz edx, eax
    cmovnz esi, r10d
    imul edx, r12d              ; H = B * D or B * (D + L)
    mov edi, ACT_MIXER_OUT
    mov r9d, r12d
    shl r9d, 16
    or r9d, ebp                 ; (B << 16) | L
    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    jne .mix_ar_go
    cmp dword [g_prof_in_trunk], 0
    jne .mix_ar_go
    test r15d, M5_HAS_MOE
    jnz .mix_ar_me
    ; Mixer-only (GDP-only S=3 or DSA-only S=4): fuse splitk_reduce into k_ar_wide_write
    mov edi, (ACT_SPLITK_TMP + 1048576)
    mov eax, (64 << 8)          ; S=3 (GDP)
    mov ecx, (8 << 8)           ; S=4 (DSA)
    test r15d, M5_HAS_GDP
    cmovz eax, ecx
    or r9d, eax
    jmp .mix_ar_go
.mix_ar_me:
    ; ME / *E layer: check if .interleaved_ab ran (GDP, or DSA with start_pos+B <= 2048)
    test r15d, M5_HAS_GDP
    jnz .mix_ar_me_gdp
    mov eax, [g_trunk_pos]
    add eax, r12d
    cmp eax, M5_DSA_TOPK
    ja .mix_ar_go               ; long-ctx serial_ab already reduced into ACT_MIXER_OUT
    mov edi, ACT_SPLITK_TMP
    or r9d, ((128 | 8) << 8)    ; fused_me_pair + dsa_wo S=4 + moe_w2 S=24/32
    jmp .mix_ar_go
.mix_ar_me_gdp:
    mov edi, ACT_SPLITK_TMP
    or r9d, ((128 | 64) << 8)   ; fused_me_pair + gdp_wo S=3 + moe_w2 S=24/32
.mix_ar_go:
    mov ecx, M5LayerGPU.attn_write_logit
    mov r8d, M5LayerGPU.attn_ret_logit
    call enq_ar_wide_write_all
    PROF_END_ALL 11

    ; --- Phase C: FFN (Overlapped MoE Shared+LatentNorm+UpProj OR Dense FFN) ---
.phase_ffn:
    test r15d, (M5_HAS_MOE | M5_HAS_DENSE)
    jz .layer_kick

    xor ebx, ebx
.ffn_rk:
    cmp ebx, [g_tp]
    jae .ffn_ar
    mov edi, ebx
    mov esi, ebp
    call get_layer_ptr
    mov r8, rax
    lea rax, [g_act_vram]
    mov r9, [rax + rbx * 8]

    test r15d, M5_HAS_MOE
    jz .ffn_dense
    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    jne .ffn_stq_moe
    cmp dword [g_prof_in_trunk], 0
    jne .ffn_dense              ; fall back to serial path during --profile

    ; === Overlapped MoE Phase C: ===
    ; C1: wideRead(ffn -> ACT_NORM_OUT) [BAR] + latent_norm(ACT_LATENT_OUT -> ACT_LATENT_IN) [NOBAR]
    push r8
    push r9
    mov edi, ebx
    lea rsi, [r9 + ACT_NORM_OUT]
    mov rdx, [r8 + M5LayerGPU.ffn_norm]
    mov rcx, [r8 + M5LayerGPU.ffn_read_logit]
    mov r8d, r12d
    call enq_wide_read
    pop r9
    pop r8

    push r8
    push r9
    mov edi, ebx
    lea rsi, [r9 + ACT_LATENT_IN]
    lea rdx, [r9 + ACT_LATENT_OUT]
    mov rcx, [r8 + M5LayerGPU.latent_norm]
    xor r8d, r8d
    mov r9d, M5_LATENT_DIM
    mov r10d, ((3072 << 16) | 3072)
    mov r11d, r12d
    or r11d, ((1 << 24) | (3 << 16)) ; nobar + flags=3
    call enq_rmsnorm
    pop r9
    pop r8

    ; C2: shared_w1 (split_k=6, skip_reduce=1 -> ACT_SPLITK_TMP) [BAR] + up_proj(-> ACT_SC_IN) [NOBAR]
    push r8
    push r9
    mov edi, ebx
    lea rsi, [r8 + M5LayerGPU.ffn_w1]
    lea rdx, [r9 + ACT_FFN_MID]
    lea rcx, [r9 + ACT_NORM_OUT]
    mov r8d, r12d
    mov r9d, ((6 << 8) | 16)    ; split_k=6, skip_reduce=1
    call enq_exl3_k12
    pop r9
    pop r8

    push r8
    push r9
    mov eax, M5_DIM
    cmp dword [g_tp], 1
    je .ov_up_ok
    shr eax, 1                  ; 1536 on TP2
.ov_up_ok:
    mov rdx, [r8 + M5LayerGPU.up_proj]
    mov r8d, eax                ; N_up
    mov r10d, eax
    shl r10d, 2                 ; y_stride = N_up * 4 (contiguous [B, N_up] in ACT_SC_IN)
    mov edi, ebx
    lea rsi, [r9 + ACT_SC_IN]
    lea rcx, [r9 + ACT_LATENT_IN]
    mov r9d, M5_LATENT_DIM
    mov r11d, r12d
    or r11d, (2 << 16)          ; flags=0 (overwrite), nobar=1
    call enq_bf16_gemv
    pop r9
    pop r8

    ; C3: shared_w1 splitk_reduce (S=6, flags=2 clamped_relu2 -> ACT_FFN_MID) [BAR waits for w1+up_proj]
    push r8
    push r9
    call ka_alloc
    mov r9, [rsp]
    mov r8, [rsp + 8]
    lea rdx, [r9 + ACT_FFN_MID]
    mov [rax + 0x00], rdx
    lea rdx, [r9 + ACT_SPLITK_TMP]
    mov [rax + 0x08], rdx
    mov edx, [r8 + M5LayerGPU.ffn_w1 + Exl3W.dims]
    and edx, 0xFFFF             ; N_loc (2048 TP2 / 4096 TP1)
    imul edx, r12d              ; total_f32 = B * N_loc
    mov [rax + 0x10], edx
    mov dword [rax + 0x14], 6   ; S = 6
    mov ecx, edx
    shl ecx, 2
    mov [rax + 0x18], ecx       ; split_stride
    mov dword [rax + 0x1C], 2   ; flags = 2 (clamped_relu2)
    lea ecx, [edx + 255]
    shr ecx, 8
    shl ecx, 6
    mov edi, ebx
    lea rsi, [k_splitk_red]
    mov rdx, rax
    mov r8d, 64
    xor r9d, r9d
    call kfd_mgpu_enqueue
    pop r9
    pop r8

    ; C4: shared_w2 (split_k=4, skip_reduce=1 -> fused splitk+up_proj inside k_ar_wide_write)
    mov edi, ebx
    lea rsi, [r8 + M5LayerGPU.ffn_w2]
    lea rdx, [r9 + ACT_FFN_OUT]
    lea rcx, [r9 + ACT_FFN_MID]
    mov r8d, r12d
    mov r9d, ((4 << 8) | 16)    ; split_k=4, skip_reduce=1
    call enq_exl3_k12
    jmp .ffn_rk_next

.ffn_stq_moe:
    ; STQ MoE Phase C: overlapped wideRead+latent_norm -> rot_x+rot_x -> ffn_w1+up_proj -> ffn_w2(acc)
    push r8
    push r9
    mov edi, ebx
    lea rsi, [r9 + ACT_NORM_OUT]
    mov rdx, [r8 + M5LayerGPU.ffn_norm]
    mov rcx, [r8 + M5LayerGPU.ffn_read_logit]
    mov r8d, r12d
    call enq_wide_read
    pop r9
    pop r8

    push r8
    push r9
    mov edi, ebx
    lea rsi, [r9 + ACT_LATENT_IN]
    lea rdx, [r9 + ACT_LATENT_OUT]
    mov rcx, [r8 + M5LayerGPU.latent_norm]
    xor r8d, r8d
    mov r9d, [g_m5_cfg + M5Config.latent_dim]
    mov eax, r9d
    shl eax, 2
    mov r10d, eax
    shl r10d, 16
    or r10d, eax
    mov r11d, r12d
    or r11d, ((1 << 24) | (3 << 16))
    call enq_rmsnorm
    pop r9
    pop r8

    ; Pre-rotate ACT_NORM_OUT -> ACT_X_ROT_0 [BAR] and ACT_LATENT_IN -> ACT_X_ROT_1 [NOBAR]
    push r8
    push r9
    mov edi, ebx
    lea rsi, [r9 + ACT_X_ROT_0]
    lea rdx, [r9 + ACT_NORM_OUT]
    mov ecx, r12d
    mov r8d, [g_m5_cfg + M5Config.dim]
    xor r9d, r9d
    call enq_stq_rot_x
    pop r9
    pop r8

    push r8
    push r9
    mov edi, ebx
    lea rsi, [r9 + ACT_X_ROT_1]
    lea rdx, [r9 + ACT_LATENT_IN]
    mov ecx, r12d
    mov r8d, [g_m5_cfg + M5Config.latent_dim]
    mov r9d, 0x10000            ; nobar=1
    call enq_stq_rot_x
    pop r9
    pop r8

    ; ffn_w1 (crelu2=1, X_ROT=1) [BAR] + up_proj_f6 (X_ROT=1) [NOBAR]
    push r8
    push r9
    mov edi, ebx
    lea rsi, [r8 + M5LayerGPU.ffn_w1]
    lea rdx, [r9 + ACT_FFN_MID]
    lea rcx, [r9 + ACT_X_ROT_0]
    mov r8d, r12d
    mov r9d, (32 | 1)           ; split_k=1, crelu2=1, X_ROT=1
    call enq_exl3_k12
    pop r9
    pop r8
    PROF_END_R0 ebx, 12

    ; On TP=1, up_proj_f6 writes directly to ACT_FFN_OUT and ffn_w2 accumulates in-place (no splitk_red)
    cmp dword [g_tp], 1
    jne .ffn_stq_moe_tp2

    push r8
    push r9
    mov edi, ebx
    lea rsi, [r8 + M5LayerGPU.up_proj_f6]
    lea rdx, [r9 + ACT_FFN_OUT]
    lea rcx, [r9 + ACT_X_ROT_1]
    mov r8d, r12d
    mov r9d, (32 | 2)           ; nobar (concurrent with ffn_w1), X_ROT=1
    call enq_exl3_k12
    pop r9
    pop r8
    PROF_END_R0 ebx, 14

    mov edi, ebx
    lea rsi, [r8 + M5LayerGPU.ffn_w2]
    lea rdx, [r9 + ACT_FFN_OUT]
    lea rcx, [r9 + ACT_FFN_MID]
    mov r8d, r12d
    mov r9d, 64                 ; ACCUMULATE_Y=1 (auto-rotates ACT_FFN_MID, adds onto ACT_FFN_OUT)
    call enq_exl3_k12
    PROF_END_R0 ebx, 13
    jmp .ffn_rk_next

.ffn_stq_moe_tp2:
    push r8
    push r9
    mov edi, ebx
    lea rsi, [r8 + M5LayerGPU.up_proj_f6]
    lea rdx, [r9 + ACT_SC_IN]
    lea rcx, [r9 + ACT_X_ROT_1]
    mov r8d, r12d
    mov r9d, (32 | 2)           ; nobar, X_ROT=1
    call enq_exl3_k12
    pop r9
    pop r8
    PROF_END_R0 ebx, 14

    mov edi, ebx
    lea rsi, [r8 + M5LayerGPU.ffn_w2]
    lea rdx, [r9 + ACT_FFN_OUT]
    lea rcx, [r9 + ACT_FFN_MID]
    mov r8d, r12d
    mov r9d, 8                  ; add_sc_in=1 -> ACT_FFN_OUT
    call enq_exl3_k12
    PROF_END_R0 ebx, 13
    jmp .ffn_rk_next

.ffn_dense:
    ; wideReadNorm(ffn_read, ffn_norm) -> ACT_NORM_OUT
    push r8
    push r9
    mov edi, ebx
    lea rsi, [r9 + ACT_NORM_OUT]
    mov rdx, [r8 + M5LayerGPU.ffn_norm]
    mov rcx, [r8 + M5LayerGPU.ffn_read_logit]
    mov r8d, r12d
    call enq_wide_read
    pop r9
    pop r8

    ; ffn_w1 (split_k=6 for MoE shared [96 WGs], split_k=2 for Dense [96 WGs], crelu2=1) -> ACT_FFN_MID
    push r8
    push r9
    mov edi, ebx
    lea rsi, [r8 + M5LayerGPU.ffn_w1]
    lea rdx, [r9 + ACT_FFN_MID]
    lea rcx, [r9 + ACT_NORM_OUT]
    mov r8d, r12d
    mov r9d, ((2 << 8) | 1)
    mov eax, ((6 << 8) | 1)
    test r15d, M5_HAS_MOE
    cmovnz r9d, eax
    call enq_exl3_k12
    pop r9
    pop r8
    PROF_END_R0 ebx, 12

    ; ffn_w2 (split_k=4 => 96 WGs; skip_reduce=1 if EXL3 & !prof -> fused into k_ar_wide_write)
    push r8
    push r9
    mov edi, ebx
    lea rsi, [r8 + M5LayerGPU.ffn_w2]
    lea rdx, [r9 + ACT_FFN_OUT]
    lea rcx, [r9 + ACT_FFN_MID]
    mov r8d, r12d
    mov r9d, (4 << 8)
    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    jne .dw2_go
    cmp dword [g_prof_in_trunk], 0
    jne .dw2_go
    or r9d, 16
.dw2_go:
    call enq_exl3_k12
    pop r9
    pop r8
    PROF_END_R0 ebx, 13

    ; If MoE: latent_norm(ACT_LATENT_OUT -> ACT_LATENT_IN) + up_proj(flags=1 -> ACT_FFN_OUT + rank*half)
    test r15d, M5_HAS_MOE
    jz .ffn_rk_next

    push r8
    push r9
    mov edi, ebx
    lea rsi, [r9 + ACT_LATENT_IN]
    lea rdx, [r9 + ACT_LATENT_OUT]
    mov rcx, [r8 + M5LayerGPU.latent_norm]
    xor r8d, r8d                ; res_in = 0
    mov r9d, M5_LATENT_DIM      ; D = 768
    mov r10d, ((3072 << 16) | 3072)
    mov r11d, r12d
    or r11d, (3 << 16)          ; flags = 3 (bf16r(in) + bf16r(out))
    call enq_rmsnorm
    pop r9
    pop r8

    ; up_proj: N_up = 3072 / tp, y_ptr = ACT_FFN_OUT + rank * N_up * 4, flags = 1 (accumulate)
    mov eax, M5_DIM
    cmp dword [g_tp], 1
    je .up_n_ok
    shr eax, 1                  ; 1536 on TP2
.up_n_ok:
    mov rdx, [r8 + M5LayerGPU.up_proj]
    mov r8d, eax                ; N_up
    imul eax, ebx               ; rank * N_up
    shl eax, 2                  ; byte offset in ACT_FFN_OUT
    lea rsi, [r9 + ACT_FFN_OUT]
    add rsi, rax
    lea rcx, [r9 + ACT_LATENT_IN]
    mov edi, ebx
    mov r9d, M5_LATENT_DIM      ; K = 768
    mov r10d, (M5_DIM * 4)      ; y_stride = 12288
    mov r11d, r12d
    or r11d, (1 << 16)          ; flags = 1 (accumulate_into_out)
    call enq_bf16_gemv
    PROF_END_R0 ebx, 14

.ffn_rk_next:
    inc ebx
    jmp .ffn_rk

    ; --- Phase C2: Fused FFN (+ splitk_S4 + up_proj) AllReduce & wideWrite for ALL B ---
.ffn_ar:
    PROF_BEGIN
    mov edi, ACT_FFN_OUT
    xor esi, esi
    mov edx, [g_m5_cfg + M5Config.dim]
    imul edx, r12d              ; H = B * D
    mov r9d, r12d
    shl r9d, 16
    or r9d, ebp                 ; (B << 16) | L
    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    jne .ffn_ar_go
    cmp dword [g_prof_in_trunk], 0
    jne .ffn_ar_go
    mov edi, ACT_SPLITK_TMP
    or r9d, (8 << 8)            ; fused splitk_S=4
    test r15d, M5_HAS_MOE
    jz .ffn_ar_go
    mov esi, ACT_SC_IN
    or r9d, (16 << 8)           ; fused + up_proj
.ffn_ar_go:
    mov ecx, M5LayerGPU.ffn_write_logit
    mov r8d, M5LayerGPU.ffn_ret_logit
    call enq_ar_wide_write_all
    PROF_END_ALL 15

.layer_kick:
    call kfd_mgpu_kick_all

    ; Optional --dump-layer L (0..n_main_layers-1) when armed on final prefill chunk
    cmp dword [g_dump_armed], 0
    je .next_layer
    cmp dword [g_dump_done], 0
    jne .next_layer
    cmp ebp, [g_dump_layer]
    jne .next_layer
    call sync_and_reset_ka
    mov rdi, [g_act_vram]
    mov ecx, [g_m5_cfg + M5Config.dim]
    imul ecx, ecx, 12           ; 3 * D * 4
    mov eax, r12d
    dec eax
    imul rax, rcx
    add rdi, rax
    mov rsi, rcx
    call dump_vram_to_file
    mov dword [g_dump_done], 1

.next_layer:
    inc ebp
    jmp .layer_lp

.layers_done:
    mov dword [g_prof_in_trunk], 0
    PROF_BEGIN
    ; 4. Final readout wideReadNorm -> ACT_FINAL_NORM[B, D]
    xor ebx, ebx
.fn_rk:
    cmp ebx, [g_tp]
    jae .fn_done
    mov edi, ebx
    call get_global_ptr
    mov r8, rax
    lea rax, [g_act_vram]
    mov r9, [rax + rbx * 8]
    mov edi, ebx
    lea rsi, [r9 + ACT_FINAL_NORM]
    mov rdx, [r8 + M5GlobalGPU.final_norm]
    mov rcx, [r8 + M5GlobalGPU.wide_readout_logit]
    mov r8d, r12d
    call enq_wide_read
    inc ebx
    jmp .fn_rk
.fn_done:
    PROF_END_ALL 16

    ; Optional --dump-layer n_main_layers (final_norm)
    cmp dword [g_dump_armed], 0
    je .chk_lmhead
    cmp dword [g_dump_done], 0
    jne .chk_lmhead
    mov eax, [g_m5_cfg + M5Config.n_main_layers]
    cmp eax, [g_dump_layer]
    jne .chk_lmhead
    call sync_and_reset_ka
    mov rdi, [g_act_vram]
    add rdi, ACT_FINAL_NORM
    mov ecx, [g_m5_cfg + M5Config.dim]
    shl ecx, 2
    mov eax, r12d
    dec eax
    imul rax, rcx
    add rdi, rax
    mov rsi, rcx
    call dump_vram_to_file
    mov dword [g_dump_done], 1

.chk_lmhead:
    ; 5. Optional LM Head + Argmax
    test r13d, r13d
    jz .finish
    cmp r13d, 2
    je .lmh_all
    ; do_lmhead == 1: last token only (B - 1)
    mov ecx, [g_m5_cfg + M5Config.dim]
    shl ecx, 2
    mov eax, r12d
    dec eax
    imul rax, rcx
    lea rdi, [rax + ACT_FINAL_NORM]
    mov esi, 1
    call enq_lmhead_all
    jmp .finish
.lmh_all:
    ; do_lmhead == 2: all B tokens
    mov rdi, ACT_FINAL_NORM
    mov esi, r12d
    call enq_lmhead_all

.finish:
    test r13d, r13d
    jz .no_lmh_prof
    PROF_END_ALL 17
.no_lmh_prof:
    call sync_and_reset_ka
    add [g_trunk_pos], r12d
    cmp dword [g_ws_active], 0
    je .tr_no_ws
    call m5_ws_step_decode
.tr_no_ws:

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ----------------------------------------------------------------------------
; run_mtp_prefill_history(rdi=h_off_in_act, rsi=next_tok_ids_ptr, edx=n (1..4))
; Populates MTP KV + Indexer cache (dsa_idx=8) for n positions starting at g_mtp_pos.
; Does NOT touch ACT_FINAL_NORM
; ----------------------------------------------------------------------------
run_mtp_prefill_history:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    mov r12, rdi                ; h_off inside act_vram
    mov r13, rsi                ; next_tok_ids_ptr
    mov r14d, edx
    and r14d, 0xFFFF            ; n (1..4)
    and edx, 0x10000
    push rdx                    ; [rsp_top] = async_nosync flag

    ; 1. Embed next_tok_ids[0..n-1] -> ACT_MTP_EMB (STQ) or GTT_EMB_STAGE (EXL3)
    PROF_BEGIN
    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    je .mh_emb_exl3
    mov rdi, r13
    mov esi, r14d
    mov rdx, ACT_MTP_EMB
    xor ecx, ecx                ; do_init_wide = 0
    call enq_stq_embed_all
    jmp .mh_emb_done
.mh_emb_exl3:
    mov rdi, r13
    mov esi, r14d
    call embed_to_gtt
.mh_emb_done:

    ; 2. Per rank: mtp_norm_e, mtp_norm_h, mtp_linear, attn_norm, wk, wv, idx_wk, kv_idx
    xor ebx, ebx
.rk_lp:
    cmp ebx, [g_tp]
    jae .rk_done
    mov edi, ebx
    call get_global_ptr
    mov rbp, rax                ; &M5GlobalGPU
    mov edi, ebx
    mov esi, [g_m5_cfg + M5Config.mtp_layer_idx]
    call get_layer_ptr
    mov r15, rax                ; &M5LayerGPU[mtp]
    lea rax, [g_act_vram]
    mov r8, [rax + rbx * 8]     ; act_base
    push r8

    ; mtp_norm_e(emb -> ACT_MTP_CONCAT + 0, out_stride=2*D*4, in_stride=D*4, flags=3)
    mov edi, ebx
    lea rsi, [r8 + ACT_MTP_CONCAT]
    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    jne .mh_e_vram
    mov rdx, [g_gtt]
    add rdx, GTT_EMB_STAGE
    mov r11d, r14d
    or r11d, ((1 << 25) | (3 << 16))
    jmp .mh_e_go
.mh_e_vram:
    lea rdx, [r8 + ACT_MTP_EMB]
    mov r11d, r14d
    or r11d, (3 << 16)
.mh_e_go:
    mov rcx, [rbp + M5GlobalGPU.mtp_norm_e]
    xor r8d, r8d
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov eax, r9d
    shl eax, 2                  ; D * 4
    mov r10d, eax
    shl r10d, 17                ; (2*D*4) << 16
    or r10d, eax                ; | (D*4)
    call enq_rmsnorm

    ; mtp_norm_h(act + h_off -> ACT_MTP_CONCAT + D*4, out_stride=2*D*4, flags=1)
    mov r8, [rsp]
    mov edi, ebx
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov eax, r9d
    shl eax, 2                  ; D * 4
    lea rsi, [r8 + ACT_MTP_CONCAT]
    add rsi, rax
    lea rdx, [r8 + r12]
    mov rcx, [rbp + M5GlobalGPU.mtp_norm_h]
    xor r8d, r8d
    mov r10d, eax
    shl r10d, 17
    or r10d, eax
    mov r11d, r14d
    or r11d, (1 << 16)
    call enq_rmsnorm

    ; mtp_linear: [D, 2*D] (split_k=4) -> ACT_MTP_H
    mov r8, [rsp]
    mov edi, ebx
    lea rsi, [rbp + M5GlobalGPU.mtp_linear]
    lea rdx, [r8 + ACT_MTP_H]
    lea rcx, [r8 + ACT_MTP_CONCAT]
    mov r8d, r14d
    mov r9d, (4 << 8)
    call enq_exl3_k12

    ; attention_norm(ACT_MTP_H -> ACT_NORM_OUT, flags=3)
    mov r8, [rsp]
    mov edi, ebx
    lea rsi, [r8 + ACT_NORM_OUT]
    lea rdx, [r8 + ACT_MTP_H]
    mov rcx, [r15 + M5LayerGPU.attn_norm]
    xor r8d, r8d
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov eax, r9d
    shl eax, 2
    mov r10d, eax
    shl r10d, 16
    or r10d, eax
    mov r11d, r14d
    or r11d, (3 << 16)
    call enq_rmsnorm

    ; wk, wv, idx_wk
    mov r8, [rsp]
    mov edi, ebx
    lea rsi, [r15 + M5LayerGPU.wk]
    lea rdx, [r8 + ACT_DSA_K]
    lea rcx, [r8 + ACT_NORM_OUT]
    mov r8d, r14d
    xor r9d, r9d
    call enq_exl3_k12

    mov r8, [rsp]
    mov edi, ebx
    lea rsi, [r15 + M5LayerGPU.wv]
    lea rdx, [r8 + ACT_DSA_V]
    lea rcx, [r8 + ACT_NORM_OUT]
    mov r8d, r14d
    xor r9d, r9d
    call enq_exl3_k12

    mov r8, [rsp]
    mov edi, ebx
    lea rsi, [r8 + ACT_IDX_K]
    mov rdx, [r15 + M5LayerGPU.idx_wk]
    lea rcx, [r8 + ACT_NORM_OUT]
    mov r8d, M5_IDX_DIM
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov r10d, (M5_IDX_DIM * 4)
    mov r11d, r14d
    call enq_bf16_gemv

    ; kv_idx cache write for r = 0..n-1 (q_in = 0)
    mov edi, ebx
    mov esi, [r15 + M5LayerGPU.dsa_idx] ; 8
    call get_kv_base
    push rax                    ; [rsp]=kv_base, [rsp+8]=act_base

    xor r10d, r10d
.mkv_lp:
    cmp r10d, r14d
    jae .mkv_done
    push r10
    call ka_alloc
    mov r8, rax
    mov r10, [rsp]
    mov r9, [rsp + 8]           ; kv_base
    mov r11, [rsp + 16]         ; act_base

    mov rcx, r10
    shl rcx, 10
    lea rax, [r11 + ACT_DSA_K]
    add rax, rcx
    mov [r8 + 0x00], rax
    lea rax, [r11 + ACT_DSA_V]
    add rax, rcx
    mov [r8 + 0x08], rax
    mov rcx, r10
    shl rcx, 9
    lea rax, [r11 + ACT_IDX_K]
    add rax, rcx
    mov [r8 + 0x10], rax
    mov rax, [r15 + M5LayerGPU.idx_k_norm_w]
    mov [r8 + 0x18], rax
    mov rax, [r15 + M5LayerGPU.idx_k_norm_b]
    mov [r8 + 0x20], rax
    mov qword [r8 + 0x28], 0    ; q_in = 0
    mov qword [r8 + 0x30], 0
    mov qword [r8 + 0x38], 0
    mov qword [r8 + 0x40], 0
    mov [r8 + 0x48], r9
    mov rax, r9
    add rax, [g_kv_off_k_sc]
    mov [r8 + 0x50], rax
    mov rax, r9
    add rax, [g_kv_off_v_fp8]
    mov [r8 + 0x58], rax
    mov rax, r9
    add rax, [g_kv_off_v_sc]
    mov [r8 + 0x60], rax
    mov rax, r9
    add rax, [g_kv_off_ki_fp8]
    mov [r8 + 0x68], rax
    mov rax, r9
    add rax, [g_kv_off_ki_sc]
    mov [r8 + 0x70], rax
    mov eax, [g_mtp_pos]
    add eax, r10d
    mov [r8 + 0x78], eax
    mov dword [r8 + 0x7C], 0

    mov edi, ebx
    lea rsi, [k_dsa_kv_idx]
    mov rdx, r8
    mov ecx, 512
    mov r8d, 256
    mov r9d, 64
    call kfd_mgpu_enqueue

    pop r10
    inc r10d
    jmp .mkv_lp
.mkv_done:
    add rsp, 16                 ; pop kv_base, act_base
    inc ebx
    jmp .rk_lp

.rk_done:
    PROF_END_ALL 21
    pop rdx
    test edx, edx
    jnz .mh_nosync
    call sync_and_reset_ka
.mh_nosync:
    add [g_mtp_pos], r14d

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ============================================================================
; Wide-M WMMA Chunked Prefill Helpers & Driver (M = 16..M5_PF_MAX_M)
; ============================================================================

; enq_pf_exl3_k12(edi=rank, rsi=&Exl3W, rdx=y_va, rcx=x_va, r8d=M, r9d=crelu2_flag)
; Automatically selects mode=0 (BM=64) for M<=256 or N<512, and mode=1+2 (BM=128) for M>256 & N>=512
enq_pf_exl3_k12:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    mov r12d, edi               ; rank
    mov r13, rsi                ; &Exl3W
    mov r14, rdx                ; y_va
    mov r15, rcx                ; x_va
    mov ebx, r8d                ; M
    mov ebp, r9d                ; crelu2_flag

    mov eax, [r13 + Exl3W.dims]
    mov r10d, eax
    and r10d, 0xFFFF            ; r10d = N
    mov r11d, eax
    shr r11d, 16                ; r11d = K

    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    jne .pf_stq_f6

    cmp ebx, 256
    jbe .pf_k12_m0
    cmp r10d, 512
    jb .pf_k12_m0

    ; --- Mode 1 (pre-quantize x -> PF_EXL3_QX / PF_EXL3_AMAX) + Mode 2 (BM=128 GEMM) ---
    push r10                    ; [rsp+8] = N
    push r11                    ; [rsp+0] = K

    call ka_alloc
    mov r8, rax
    mov r11, [rsp]              ; K
    mov r10, [rsp + 8]          ; N
    lea rdx, [g_pf_scratch]
    mov r9, [rdx + r12 * 8]     ; pf_base

    lea rdx, [r9 + PF_EXL3_QX]
    mov [r8 + 0x00], rdx        ; qx_i8_out
    mov qword [r8 + 0x08], 0
    mov [r8 + 0x10], r15        ; x_f32
    lea rdx, [r9 + PF_EXL3_AMAX]
    mov [r8 + 0x18], rdx        ; x_amax_out
    mov rdx, [r13 + Exl3W.suh]
    mov [r8 + 0x20], rdx        ; suh_fp16
    mov [r8 + 0x28], ebx        ; M
    mov [r8 + 0x2C], r10d       ; N
    mov [r8 + 0x30], r11d       ; K
    mov eax, r10d
    shl eax, 2
    mov [r8 + 0x34], eax        ; y_stride
    mov eax, r11d
    shl eax, 2
    mov [r8 + 0x38], eax        ; x_stride
    mov dword [r8 + 0x3C], 1    ; mode = 1

    ; grid_x = ((M+63)>>6) * (K>>7) * 256
    lea ecx, [ebx + 63]
    shr ecx, 6
    mov eax, r11d
    shr eax, 7
    imul ecx, eax
    shl ecx, 8
    mov edi, r12d
    lea rsi, [k_pf_exl3_k12]
    mov rdx, r8
    mov r8d, 256
    xor r9d, r9d                ; lds = 0
    call kfd_mgpu_enqueue
    test eax, eax
    js .pf_k12_err

    ; Mode 2: BM=128 pre-quantized GEMM
    call ka_alloc
    mov r8, rax
    pop r11                     ; K
    pop r10                     ; N
    lea rdx, [g_pf_scratch]
    mov r9, [rdx + r12 * 8]

    mov [r8 + 0x00], r14        ; y_f32
    mov rdx, [r13 + Exl3W.trellis]
    mov [r8 + 0x08], rdx        ; trellis
    lea rdx, [r9 + PF_EXL3_QX]
    mov [r8 + 0x10], rdx        ; qx_i8
    mov rdx, [r13 + Exl3W.svh]
    mov [r8 + 0x18], rdx        ; svh_fp16
    lea rdx, [r9 + PF_EXL3_AMAX]
    mov [r8 + 0x20], rdx        ; x_amax
    mov [r8 + 0x28], ebx        ; M
    mov [r8 + 0x2C], r10d       ; N
    mov [r8 + 0x30], r11d       ; K
    mov eax, r10d
    shl eax, 2
    mov [r8 + 0x34], eax
    mov eax, r11d
    shl eax, 2
    mov [r8 + 0x38], eax
    mov dword [r8 + 0x3C], 2    ; mode = 2

    ; grid_x = ((M+127)>>7) * (N>>7) * 256
    lea ecx, [ebx + 127]
    shr ecx, 7
    mov eax, r10d
    shr eax, 7
    imul ecx, eax
    shl ecx, 8
    lea rsi, [k_pf_exl3_k12]
    lea rax, [k_pf_exl3_crelu2]
    test ebp, 1
    cmovnz rsi, rax
    mov edi, r12d
    mov rdx, r8
    mov r8d, 256
    mov r9d, 16384
    call kfd_mgpu_enqueue
    test eax, eax
    js .pf_k12_err
    jmp .pf_k12_ret

.pf_k12_m0:
    push r10
    push r11
    call ka_alloc
    mov r8, rax
    pop r11                     ; K
    pop r10                     ; N

    mov [r8 + 0x00], r14        ; y_f32
    mov rdx, [r13 + Exl3W.trellis]
    mov [r8 + 0x08], rdx
    mov [r8 + 0x10], r15        ; x_f32
    mov rdx, [r13 + Exl3W.svh]
    mov [r8 + 0x18], rdx
    mov rdx, [r13 + Exl3W.suh]
    mov [r8 + 0x20], rdx
    mov [r8 + 0x28], ebx        ; M
    mov [r8 + 0x2C], r10d       ; N
    mov [r8 + 0x30], r11d       ; K
    mov eax, r10d
    shl eax, 2
    mov [r8 + 0x34], eax
    mov eax, r11d
    shl eax, 2
    mov [r8 + 0x38], eax
    mov dword [r8 + 0x3C], 0    ; mode = 0

    ; grid_x = ((M+63)>>6) * (N>>7) * 256
    lea ecx, [ebx + 63]
    shr ecx, 6
    mov eax, r10d
    shr eax, 7
    imul ecx, eax
    shl ecx, 8
    lea rsi, [k_pf_exl3_k12]
    lea rax, [k_pf_exl3_crelu2]
    test ebp, 1
    cmovnz rsi, rax
    mov edi, r12d
    mov rdx, r8
    mov r8d, 256
    mov r9d, 8448
    call kfd_mgpu_enqueue
    test eax, eax
    js .pf_k12_err

.pf_k12_ret:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

.pf_stq_f6:
    ; FAST6-G1 Wide-M INT8 WMMA prefill: optional k_fast6_g1_quant_x + BM=64 k_fast6_g1_pf_wmma
    ; ebp flags: bit0 = FUSE_CRELU2, bit1 = SKIP_QUANT_X (reuse PF_EXL3_QX / PF_EXL3_AMAX)
    push r10                    ; [rsp+8] = N
    push r11                    ; [rsp+0] = K
    mov edi, r12d
    call get_global_ptr
    push rax                    ; [rsp+0]=global, [rsp+8]=K, [rsp+16]=N

    test ebp, 2
    jnz .pf_stq_skip_qx

    ; 1. k_fast6_g1_quant_x(PF_EXL3_QX, PF_EXL3_AMAX, x_f32, tables, M, K, k_off_g, K*4, 0)
    call ka_alloc
    mov r8, rax
    mov r10, [rsp + 0]          ; global
    mov r11, [rsp + 8]          ; K
    lea rdx, [g_pf_scratch]
    mov r9, [rdx + r12 * 8]     ; pf_base
    lea rdx, [r9 + PF_EXL3_QX]
    mov [r8 + 0x00], rdx        ; x_q8
    lea rdx, [r9 + PF_EXL3_AMAX]
    mov [r8 + 0x08], rdx        ; x_sc
    mov [r8 + 0x10], r15        ; x_f32
    mov rdx, [r10 + M5GlobalGPU.fd_tables]
    mov [r8 + 0x18], rdx        ; tables
    mov [r8 + 0x20], ebx        ; M
    mov [r8 + 0x24], r11d       ; K
    mov eax, [r13 + Exl3W.k2]
    shr eax, 16
    mov [r8 + 0x28], eax        ; k_offset_g
    mov eax, r11d
    shl eax, 2
    mov [r8 + 0x2C], eax        ; x_tok_stride
    mov dword [r8 + 0x30], 0    ; flags = 0
    mov dword [r8 + 0x34], 0
    mov qword [r8 + 0x38], 0

    mov ecx, ebx
    shl ecx, 8                  ; grid_x = M * 256
    mov edi, r12d
    lea rsi, [k_f6_qx]
    mov rdx, r8
    mov r8d, 256
    mov r9d, 64
    call kfd_mgpu_enqueue
    test eax, eax
    js .pf_k12_err

.pf_stq_skip_qx:
    ; 2. k_fast6_g1_pf_wmma(BM128_BN64 for M>64 else BM64_BN128, lds=29184)
    call ka_alloc
    mov r8, rax
    pop r9                      ; global
    pop r11                     ; K
    pop r10                     ; N
    lea rdx, [g_pf_scratch]
    mov rcx, [rdx + r12 * 8]    ; pf_base

    mov [r8 + 0x00], r14        ; y_f32
    mov rdx, [r13 + Exl3W.trellis]
    mov [r8 + 0x08], rdx        ; w_i32
    mov rdx, [r13 + Exl3W.suh]
    mov [r8 + 0x10], rdx        ; w_sc
    lea rdx, [rcx + PF_EXL3_QX]
    mov [r8 + 0x18], rdx        ; x_q8
    lea rdx, [rcx + PF_EXL3_AMAX]
    mov [r8 + 0x20], rdx        ; x_sc
    mov rdx, [r9 + M5GlobalGPU.fd_tables]
    mov [r8 + 0x28], rdx        ; tables
    mov [r8 + 0x30], ebx        ; M
    mov [r8 + 0x34], r10d       ; N
    mov [r8 + 0x38], r11d       ; K
    mov eax, [r13 + Exl3W.k2]
    and eax, 0xFFFF
    mov edx, ebp
    and edx, 1
    shl edx, 16
    or eax, edx
    cmp ebx, 64
    jbe .pf_f6_m64
    or eax, (1 << 18)           ; BM128_BN64_MODE = 1
    mov [r8 + 0x3C], eax
    lea ecx, [ebx + 127]
    shr ecx, 7
    lea eax, [r10d + 63]
    shr eax, 6
    jmp .pf_f6_grid
.pf_f6_m64:
    or eax, (1 << 17)           ; BM64_BN128_MODE = 1
    mov [r8 + 0x3C], eax
    lea ecx, [ebx + 63]
    shr ecx, 6
    lea eax, [r10d + 127]
    shr eax, 7
.pf_f6_grid:
    imul ecx, eax
    shl ecx, 8
    mov edi, r12d
    lea rsi, [k_f6_pf]
    mov rdx, r8
    mov r8d, 256
    mov r9d, 29184
    test ebp, 2
    jnz .pf_f6_nobar
    call kfd_mgpu_enqueue
    jmp .pf_f6_chk
.pf_f6_nobar:
    call kfd_mgpu_enqueue_nobar
.pf_f6_chk:
    test eax, eax
    js .pf_k12_err
    jmp .pf_k12_ret
.pf_k12_err:
    mov edi, 0xE0000040
    jmp fatal

; enq_pf_bf16_gemm(edi=rank, rsi=y_va, rdx=W_va, rcx=x_va, r8d=N, r9d=K,
;                  r10d=y_stride, r11d=(flags<<16)|M; flags bit0=acc, bit1=nobar)
enq_pf_bf16_gemm:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12d, edi
    mov r13, rsi
    mov r14, rdx
    mov r15, rcx
    mov ebx, r8d                ; N
    push r9                     ; K
    push r10                    ; y_stride
    push r11                    ; (flags<<16)|M

    call ka_alloc
    pop r11
    pop r10
    pop r9

    mov [rax + 0x00], r13       ; y_f32
    mov [rax + 0x08], r14       ; W_bf16
    mov [rax + 0x10], r15       ; x_f32
    mov [rax + 0x18], ebx       ; N
    mov [rax + 0x1C], r9d       ; K
    mov [rax + 0x20], r10d      ; y_stride
    mov edx, r9d
    shl edx, 2
    mov [rax + 0x24], edx       ; x_stride
    mov edx, r11d
    and edx, 0xFFFF
    mov [rax + 0x28], edx       ; M
    shr r11d, 16
    mov ecx, r11d
    and ecx, 1
    mov [rax + 0x2C], ecx       ; flags (bit0=acc)

    ; grid_x = ((M+63)>>6) * ((N+127)>>7) * 256
    lea ecx, [edx + 63]
    shr ecx, 6
    lea edx, [ebx + 127]
    shr edx, 7
    imul ecx, edx
    shl ecx, 8
    mov edi, r12d
    lea rsi, [k_pf_bf16_gemm]
    mov rdx, rax
    mov r8d, 256
    mov r9d, 15360
    test r11d, 2
    jnz .pf_bg_nobar
    call kfd_mgpu_enqueue
    jmp .pf_bg_chk
.pf_bg_nobar:
    call kfd_mgpu_enqueue_nobar
.pf_bg_chk:
    test eax, eax
    js .pf_bg_err
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.pf_bg_err:
    mov edi, 0xE0000041
    jmp fatal

; enq_pf_wide_read(edi=rank, rsi=out_f32, rdx=norm_w, rcx=read_logit, r8d=M)
enq_pf_wide_read:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12d, edi
    mov r13, rsi
    mov r14, rdx
    mov r15, rcx
    mov ebx, r8d

    call ka_alloc
    mov rdx, [g_pf_streams_va]
    test rdx, rdx
    jnz .pf_wr_st_ok
    lea rdx, [g_pf_scratch]
    mov rdx, [rdx + r12 * 8]    ; PF_STREAMS = 0
.pf_wr_st_ok:
    mov [rax + 0x00], rdx
    mov [rax + 0x08], r13       ; out_f32
    mov qword [rax + 0x10], 0
    mov [rax + 0x18], r14       ; norm_w
    mov [rax + 0x20], r15       ; read_logit
    mov qword [rax + 0x28], 0
    mov dword [rax + 0x30], 0   ; mode = 0 (wideReadNorm)
    mov dword [rax + 0x34], 0
    mov dword [rax + 0x38], 0
    mov edx, [g_m5_cfg + M5Config.dim]
    xor ecx, ecx
    cmp edx, M5_DIM
    cmove edx, ecx
    mov [rax + 0x3C], edx

    mov ecx, ebx
    shl ecx, 8                  ; grid_x = M * 256
    mov edi, r12d
    lea rsi, [k_wide_rw]
    mov rdx, rax
    mov r8d, 256
    mov r9d, 32
    call kfd_mgpu_enqueue
    test eax, eax
    js .pf_wr_err
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.pf_wr_err:
    mov edi, 0xE0000042
    jmp fatal

; enq_pf_wide_write(edi=rank, rsi=upd_f32, rdx=write_logit, rcx=ret_logit, r8d=M)
enq_pf_wide_write:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12d, edi
    mov r13, rsi
    mov r14, rdx
    mov r15, rcx
    mov ebx, r8d

    call ka_alloc
    mov rdx, [g_pf_streams_va]
    test rdx, rdx
    jnz .pf_ww_st_ok
    lea rdx, [g_pf_scratch]
    mov rdx, [rdx + r12 * 8]    ; PF_STREAMS = 0
.pf_ww_st_ok:
    mov [rax + 0x00], rdx
    mov [rax + 0x08], r13       ; upd
    mov qword [rax + 0x10], 0
    mov qword [rax + 0x18], 0
    mov [rax + 0x20], r14       ; write_logit
    mov [rax + 0x28], r15       ; ret_logit
    mov dword [rax + 0x30], 1   ; mode = 1 (wideWrite)
    mov dword [rax + 0x34], 1   ; flags = 1 (bf16r(upd))
    mov dword [rax + 0x38], 0
    mov edx, [g_m5_cfg + M5Config.dim]
    xor ecx, ecx
    cmp edx, M5_DIM
    cmove edx, ecx
    mov [rax + 0x3C], edx

    mov ecx, ebx
    shl ecx, 8
    mov edi, r12d
    lea rsi, [k_wide_rw]
    mov rdx, rax
    mov r8d, 256
    mov r9d, 32
    call kfd_mgpu_enqueue
    test eax, eax
    js .pf_ww_err
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.pf_ww_err:
    mov edi, 0xE0000042
    jmp fatal

; enq_pf_ar_pair_all(rdi=pf_off, esi=H_floats): chunked P2P AR over g_pf_scratch (TP=2 only)
enq_pf_ar_pair_all:
    cmp dword [g_tp], 1
    je .pf_ap_ret
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    mov r12, rdi
    mov r14d, esi
.pf_ap_lp:
    test r14d, r14d
    jz .pf_ap_done
    mov r13d, r14d
    cmp r13d, 16384
    jbe .pf_ap_ok
    mov r13d, 16384
.pf_ap_ok:
    mov r15d, [g_call_p2p]
    inc dword [g_call_p2p]
    xor ebx, ebx
.pf_ap_rk:
    cmp ebx, [g_tp]
    jae .pf_ap_nxt
    call ka_alloc
    mov r8, rax
    lea rax, [g_pf_scratch]
    mov r9, [rax + rbx * 8]
    add r9, r12
    mov [r8 + 0x00], r9
    mov [r8 + 0x08], r9
    mov ecx, ebx
    xor ecx, 1
    lea rdx, [g_p2p_inbox]
    mov rax, [rdx + rcx * 8]
    mov [r8 + 0x10], rax
    mov rax, [rdx + rbx * 8]
    mov [r8 + 0x18], rax
    mov rax, [g_gtt]
    add rax, GTT_AR_STATUS
    mov [r8 + 0x20], rax
    mov eax, [g_tp]
    mov [r8 + 0x28], eax
    mov [r8 + 0x2C], r15d
    mov dword [r8 + 0x30], 0
    xor eax, eax
    cmp dword [g_ar_fp16], 0
    je .pf_ap_f32
    mov eax, 4
.pf_ap_f32:
    mov [r8 + 0x34], eax
    mov [r8 + 0x38], r13d
    mov dword [r8 + 0x3C], 0
    mov ecx, r13d
    shr ecx, 2
    mov edi, ebx
    lea rsi, [k_ar_pair]
    mov rdx, r8
    mov r8d, 32
    xor r9d, r9d
    call kfd_mgpu_enqueue
    test eax, eax
    js .pf_ap_err
    inc ebx
    jmp .pf_ap_rk
.pf_ap_nxt:
    mov eax, r13d
    shl rax, 2
    add r12, rax
    sub r14d, r13d
    jmp .pf_ap_lp
.pf_ap_done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
.pf_ap_ret:
    ret
.pf_ap_err:
    mov edi, 0xE0000043
    jmp fatal

; enq_pf_ar_wide_write_all(rdi=part_off, rsi=streams_or_out_off, edx=M,
;                          ecx=write_logit_field_off, r8d=ret_logit_field_off, r9d=(flags<<16)|L)
; flags: 2 = Mode 0 (H=3072 AR + bf16r + wideWrite), 1 = Mode 1 (H=768 pure AR)
enq_pf_ar_wide_write_all:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    mov r12, rdi                ; part_off
    mov r13, rsi                ; streams_or_out_off
    mov r14d, edx               ; M
    mov r15d, ecx               ; write_logit field off
    mov ebp, r8d                ; ret_logit field off
    push r9                     ; [rsp+8] = (flags << 16) | L

    ; Flash (dim != 3072) general path: chunked k_ar_pair (+ enq_pf_wide_write for Mode 0)
    cmp dword [g_m5_cfg + M5Config.dim], M5_DIM
    jne .pf_ar_flash

    ; Fast skip for TP=1 Mode 1 in-place
    mov eax, r9d
    shr eax, 16
    test eax, 1
    jz .pf_ar_go
    cmp dword [g_tp], 1
    jne .pf_ar_go
    cmp r12, r13
    jne .pf_ar_go
    add rsp, 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

.pf_ar_go:
    mov r11d, [g_call_pf_p2p]
    inc dword [g_call_pf_p2p]
    push r11                    ; [rsp+0] = call_id

    xor ebx, ebx
.pf_ar_rk:
    cmp ebx, [g_tp]
    jae .pf_ar_done
    call ka_alloc
    mov r8, rax

    lea rax, [g_pf_scratch]
    mov r9, [rax + rbx * 8]
    lea rax, [r9 + r13]
    test r13, r13
    jnz .pf_ar_st_ok
    mov rcx, [g_pf_streams_va]
    test rcx, rcx
    cmovnz rax, rcx
.pf_ar_st_ok:
    mov [r8 + 0x00], rax        ; streams_or_out
    lea rax, [r9 + r12]
    mov [r8 + 0x08], rax        ; part
    mov ecx, ebx
    xor ecx, 1
    lea rdx, [g_pf_p2p_inbox]
    mov rax, [rdx + rcx * 8]
    mov [r8 + 0x10], rax        ; peer_inbox
    mov rax, [rdx + rbx * 8]
    mov [r8 + 0x18], rax        ; own_inbox
    mov rax, [g_gtt]
    add rax, GTT_AR_STATUS
    mov [r8 + 0x20], rax        ; status
    mov eax, [g_tp]
    mov [r8 + 0x28], eax        ; n
    mov eax, [rsp]
    mov [r8 + 0x2C], eax        ; call
    mov dword [r8 + 0x30], 0    ; timeout (2s)
    mov eax, [rsp + 8]
    shr eax, 16
    mov [r8 + 0x34], eax        ; flags
    test eax, 1
    jnz .pf_ar_no_logits
    mov edi, ebx
    mov esi, [rsp + 8]
    and esi, 0xFF               ; L
    call get_layer_ptr
    mov rdx, [rax + r15]
    mov [r8 + 0x38], rdx        ; write_logit
    mov rdx, [rax + rbp]
    mov [r8 + 0x40], rdx        ; ret_logit
    jmp .pf_ar_m
.pf_ar_no_logits:
    mov qword [r8 + 0x38], 0
    mov qword [r8 + 0x40], 0
.pf_ar_m:
    mov [r8 + 0x48], r14d       ; M
    mov dword [r8 + 0x4C], 0

    mov edi, ebx
    lea rsi, [k_pf_ar_wide_write]
    mov rdx, r8
    mov ecx, (64 * 256)
    mov r8d, 256
    mov r9d, 2048
    call kfd_mgpu_enqueue
    test eax, eax
    js .pf_ar_err

    inc ebx
    jmp .pf_ar_rk
.pf_ar_done:
    add rsp, 16
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

.pf_ar_flash:
    mov eax, [rsp]
    shr eax, 16
    test eax, 1
    jz .pf_ar_fl_m0
    ; Mode 1: pure AllReduce on PF_LATENT_OUT[M, L]
    mov esi, [g_m5_cfg + M5Config.latent_dim]
    imul esi, r14d
    mov rdi, r12
    call enq_pf_ar_pair_all
    add rsp, 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.pf_ar_fl_m0:
    mov esi, [g_m5_cfg + M5Config.dim]
    imul esi, r14d
    mov rdi, r12
    call enq_pf_ar_pair_all
    xor ebx, ebx
.pf_ar_fl_ww:
    cmp ebx, [g_tp]
    jae .pf_ar_fl_done
    mov edi, ebx
    mov esi, [rsp]
    and esi, 0xFF
    call get_layer_ptr
    mov r8, rax
    lea rax, [g_pf_scratch]
    mov rsi, [rax + rbx * 8]
    add rsi, r12
    mov rdx, [r8 + r15]
    mov rcx, [r8 + rbp]
    mov r8d, r14d
    mov edi, ebx
    call enq_pf_wide_write
    inc ebx
    jmp .pf_ar_fl_ww
.pf_ar_fl_done:
    add rsp, 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.pf_ar_err:
    mov edi, 0xE0000043
    jmp fatal

; enq_pf_moe_routed_rank(edi=rank, esi=L, edx=M)
; Assumes PF_SC_IN[M, 3072] is populated. Writes partial routed MoE to PF_LATENT_OUT[M, 768].
enq_pf_moe_routed_rank:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    mov r12d, edi               ; rank
    mov r13d, esi               ; L
    mov r14d, edx               ; M
    call get_layer_ptr
    mov r15, rax                ; &M5LayerGPU
    lea rax, [g_pf_scratch]
    mov rbx, [rax + r12 * 8]    ; pf_base

    ; 1. gate_w [512, D] -> PF_ROUTER_LOGITS (bar)
    mov edi, r12d
    lea rsi, [rbx + PF_ROUTER_LOGITS]
    mov rdx, [r15 + M5LayerGPU.gate_w]
    lea rcx, [rbx + PF_SC_IN]
    mov r8d, M5_N_EXPERTS
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov r10d, (M5_N_EXPERTS * 4)
    mov r11d, r14d
    call enq_pf_bf16_gemm

    ; 2. down_proj [L, D] -> PF_LATENT_IN (FAST6-G1 for STQ, BF16 for EXL3)
    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    jne .pf_mr_down_f6
    mov edi, r12d
    lea rsi, [rbx + PF_LATENT_IN]
    mov rdx, [r15 + M5LayerGPU.down_proj]
    lea rcx, [rbx + PF_SC_IN]
    mov r8d, [g_m5_cfg + M5Config.latent_dim]
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov r10d, r8d
    shl r10d, 2
    mov r11d, r14d
    or r11d, (2 << 16)
    call enq_pf_bf16_gemm
    jmp .pf_mr_down_ok
.pf_mr_down_f6:
    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.down_proj_f6]
    lea rdx, [rbx + PF_LATENT_IN]
    lea rcx, [rbx + PF_SC_IN]
    mov r8d, r14d
    xor r9d, r9d
    call enq_pf_exl3_k12
.pf_mr_down_ok:

    ; 3. k_m5_pf_router_sort Mode 1 (parallel Top-10; Mode 3 overwrites PF_LATENT_OUT so skip zeroing)
    call ka_alloc
    lea rdx, [rbx + PF_TOPK_IDS]
    mov [rax + 0x00], rdx
    lea rdx, [rbx + PF_TOPK_W]
    mov [rax + 0x08], rdx
    lea rdx, [rbx + PF_ROUTER_LOGITS]
    mov [rax + 0x10], rdx
    mov rdx, [r15 + M5LayerGPU.router_biases]
    mov [rax + 0x18], rdx
    lea rdx, [rbx + PF_SORTED_TOK]
    mov [rax + 0x20], rdx
    lea rdx, [rbx + PF_SORTED_W]
    mov [rax + 0x28], rdx
    lea rdx, [rbx + PF_TILE_EXP]
    mov [rax + 0x30], rdx
    lea rdx, [rbx + PF_TILE_OFF]
    mov [rax + 0x38], rdx
    lea rdx, [rbx + PF_TILE_CNT]
    mov [rax + 0x40], rdx
    lea rdx, [rbx + PF_META]
    mov [rax + 0x48], rdx
    mov qword [rax + 0x50], 0   ; moe_out_zero = 0 (Mode 3 overwrites PF_LATENT_OUT)
    mov [rax + 0x58], r14d      ; M
    mov edx, r12d
    shl edx, 16
    or edx, [g_tp]
    or edx, (1 << 24)           ; mode 1
    mov ecx, [g_m5_cfg + M5Config.bias_on_logits]
    shl ecx, 28
    or edx, ecx
    mov [rax + 0x5C], edx
    mov qword [rax + 0x60], 0
    mov qword [rax + 0x68], 0

    lea ecx, [r14d + 7]
    shr ecx, 3
    shl ecx, 8                  ; ((M+7)/8) * 256
    mov edi, r12d
    lea rsi, [k_pf_router_sort]
    mov rdx, rax
    mov r8d, 256
    mov r9d, 6656
    call kfd_mgpu_enqueue

    ; 4. k_m5_pf_router_sort Mode 2 (1-WG histogram + scan + tiles + deterministic scatter + sorted_slot)
    call ka_alloc
    lea rdx, [rbx + PF_TOPK_IDS]
    mov [rax + 0x00], rdx
    lea rdx, [rbx + PF_TOPK_W]
    mov [rax + 0x08], rdx
    lea rdx, [rbx + PF_ROUTER_LOGITS]
    mov [rax + 0x10], rdx
    mov rdx, [r15 + M5LayerGPU.router_biases]
    mov [rax + 0x18], rdx
    lea rdx, [rbx + PF_SORTED_TOK]
    mov [rax + 0x20], rdx
    lea rdx, [rbx + PF_SORTED_W]
    mov [rax + 0x28], rdx
    lea rdx, [rbx + PF_TILE_EXP]
    mov [rax + 0x30], rdx
    lea rdx, [rbx + PF_TILE_OFF]
    mov [rax + 0x38], rdx
    lea rdx, [rbx + PF_TILE_CNT]
    mov [rax + 0x40], rdx
    lea rdx, [rbx + PF_META]
    mov [rax + 0x48], rdx
    mov qword [rax + 0x50], 0
    mov [rax + 0x58], r14d
    mov edx, r12d
    shl edx, 16
    or edx, [g_tp]
    or edx, (2 << 24)           ; mode 2
    mov ecx, [g_m5_cfg + M5Config.bias_on_logits]
    shl ecx, 28
    or edx, ecx
    mov [rax + 0x5C], edx
    lea rdx, [rbx + PF_SORTED_SLOT]
    mov [rax + 0x60], rdx
    xor rdx, rdx
    cmp dword [g_ws_active], 0
    je .pf_nohist
    mov edx, [r15 + M5LayerGPU.moe_idx]
    shl rdx, 11                 ; moe_idx * 512 * 4 = moe_idx * 2048
    add rdx, [g_gtt]
    add rdx, GTT_WS_PF_HIST
.pf_nohist:
    mov [rax + 0x68], rdx

    mov edi, r12d
    lea rsi, [k_pf_router_sort]
    mov rdx, rax
    mov ecx, 256
    mov r8d, 256
    mov r9d, 6656
    call kfd_mgpu_enqueue

    ; Compute max_tiles = min(M*10, n_loc + (M*10)/32) -> ebp
    imul eax, r14d, M5_TOPK_EXPERTS
    mov ecx, eax
    shr ecx, 5
    mov edx, 256
    cmp dword [g_tp], 1
    jne .pf_mt_ok
    mov edx, 512
.pf_mt_ok:
    add ecx, edx
    cmp eax, ecx
    cmova eax, ecx
    mov ebp, eax                ; ebp = max_tiles

    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    jne .pf_stq_experts

    ; 5. k_m5_pf_moe_w1_k6 Mode Q (pre-quantize z_in * w1_suh -> PF_Z_Q8)
    call ka_alloc
    lea rdx, [rbx + PF_Z_Q8]
    mov [rax + 0x00], rdx
    mov qword [rax + 0x08], 0
    mov rdx, [r15 + M5LayerGPU.exp_w1_suh]
    mov [rax + 0x10], rdx
    mov qword [rax + 0x18], 0
    lea rdx, [rbx + PF_LATENT_IN]
    mov [rax + 0x20], rdx
    lea rdx, [rbx + PF_SORTED_TOK]
    mov [rax + 0x28], rdx
    lea rdx, [rbx + PF_TILE_EXP]
    mov [rax + 0x30], rdx
    lea rdx, [rbx + PF_TILE_OFF]
    mov [rax + 0x38], rdx
    lea rdx, [rbx + PF_TILE_CNT]
    mov [rax + 0x40], rdx
    lea rdx, [rbx + PF_META]
    mov [rax + 0x48], rdx
    mov dword [rax + 0x50], 0   ; stride_trellis = 0 -> Mode Q
    mov dword [rax + 0x54], M5_LATENT_DIM
    mov qword [rax + 0x58], 0

    imul ecx, ebp, (6 * 256)
    mov edi, r12d
    lea rsi, [k_pf_moe_w1]
    mov rdx, rax
    mov r8d, 256
    xor r9d, r9d
    call kfd_mgpu_enqueue

    ; 6. k_m5_pf_moe_w1_k6 GEMM (PF_Z_Q8 -> fused w2_suh+FWHT128 -> PF_EXP_MID_Q8)
    call ka_alloc
    lea rdx, [rbx + PF_EXP_MID_Q8]
    mov [rax + 0x00], rdx
    mov rdx, [r15 + M5LayerGPU.exp_w1_trellis]
    mov [rax + 0x08], rdx
    mov qword [rax + 0x10], 0   ; w1_suh = 0 -> read pre-quantized z_q8
    mov rdx, [r15 + M5LayerGPU.exp_w1_svh]
    mov [rax + 0x18], rdx
    lea rdx, [rbx + PF_Z_Q8]
    mov [rax + 0x20], rdx
    lea rdx, [rbx + PF_SORTED_TOK]
    mov [rax + 0x28], rdx
    lea rdx, [rbx + PF_TILE_EXP]
    mov [rax + 0x30], rdx
    lea rdx, [rbx + PF_TILE_OFF]
    mov [rax + 0x38], rdx
    lea rdx, [rbx + PF_TILE_CNT]
    mov [rax + 0x40], rdx
    lea rdx, [rbx + PF_META]
    mov [rax + 0x48], rdx
    mov edx, M5_EXP_W1_TR_STRIDE
    mov ecx, M5_STRIDE_PTR_TABLE
    cmp dword [g_ws_active], 0
    cmovne edx, ecx
    mov [rax + 0x50], edx
    mov dword [rax + 0x54], M5_LATENT_DIM
    mov rdx, [r15 + M5LayerGPU.exp_w2_suh]
    mov [rax + 0x58], rdx       ; fused w2_suh + FWHT128 -> exp_mid_q8

    mov ecx, ebp
    shl ecx, 13                 ; max_tiles * 32 * 256
    mov edi, r12d
    lea rsi, [k_pf_moe_w1]
    mov rdx, rax
    mov r8d, 256
    mov r9d, 8192
    call kfd_mgpu_enqueue

    ; 7. k_m5_pf_moe_w2_k7 (flags=1 zero-FWHT exp_mid_q8 -> deterministic PF_MOE_PARTIAL[tok,slot,768])
    call ka_alloc
    lea rdx, [rbx + PF_MOE_PARTIAL]
    mov [rax + 0x00], rdx
    mov rdx, [r15 + M5LayerGPU.exp_w2_trellis]
    mov [rax + 0x08], rdx
    mov qword [rax + 0x10], 0   ; w2_suh = 0 (fused into exp_mid_q8)
    mov rdx, [r15 + M5LayerGPU.exp_w2_svh]
    mov [rax + 0x18], rdx
    lea rdx, [rbx + PF_EXP_MID_Q8]
    mov [rax + 0x20], rdx
    lea rdx, [rbx + PF_SORTED_TOK]
    mov [rax + 0x28], rdx
    lea rdx, [rbx + PF_SORTED_W]
    mov [rax + 0x30], rdx
    lea rdx, [rbx + PF_TILE_EXP]
    mov [rax + 0x38], rdx
    lea rdx, [rbx + PF_TILE_OFF]
    mov [rax + 0x40], rdx
    lea rdx, [rbx + PF_TILE_CNT]
    mov [rax + 0x48], rdx
    lea rdx, [rbx + PF_META]
    mov [rax + 0x50], rdx
    mov edx, M5_EXP_W2_TR_STRIDE
    mov ecx, M5_STRIDE_PTR_TABLE
    cmp dword [g_ws_active], 0
    cmovne edx, ecx
    mov [rax + 0x58], edx
    mov dword [rax + 0x5C], 1   ; flags = 1 (exp_mid_q8)
    lea rdx, [rbx + PF_SORTED_SLOT]
    mov [rax + 0x60], rdx
    mov qword [rax + 0x68], 0

    imul ecx, ebp, (6 * 256)
    mov edi, r12d
    lea rsi, [k_pf_moe_w2]
    mov rdx, rax
    mov r8d, 256
    mov r9d, 8192
    call kfd_mgpu_enqueue

    ; 8. k_m5_pf_router_sort Mode 3 (deterministic slot=0..9 reduction -> PF_LATENT_OUT[M, L])
.pf_moe_mode3:
    call ka_alloc
    lea rdx, [rbx + PF_TOPK_IDS]
    mov [rax + 0x00], rdx
    mov qword [rax + 0x08], 0
    mov qword [rax + 0x10], 0
    mov qword [rax + 0x18], 0
    mov qword [rax + 0x20], 0
    mov qword [rax + 0x28], 0
    mov qword [rax + 0x30], 0
    mov qword [rax + 0x38], 0
    mov qword [rax + 0x40], 0
    mov qword [rax + 0x48], 0
    lea rdx, [rbx + PF_LATENT_OUT]
    mov [rax + 0x50], rdx
    mov [rax + 0x58], r14d
    mov edx, r12d
    shl edx, 16
    or edx, [g_tp]
    or edx, (3 << 24)           ; mode 3
    mov [rax + 0x5C], edx
    lea rdx, [rbx + PF_MOE_PARTIAL]
    mov [rax + 0x60], rdx
    mov edx, [g_m5_cfg + M5Config.latent_dim]
    mov [rax + 0x68], rdx

    mov ecx, r14d
    shl ecx, 8                  ; grid_x = M * 256
    mov edi, r12d
    lea rsi, [k_pf_router_sort]
    mov rdx, rax
    mov r8d, 256
    xor r9d, r9d
    call kfd_mgpu_enqueue

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

.pf_stq_experts:
    ; Stage active experts for Layer-Major or chunk-major streaming modes
    cmp dword [g_ws_active], 0
    je .pf_stq_w1
    cmp dword [g_lm_pf_active], 0
    je .pf_stq_cm_ws
    mov edi, [r15 + M5LayerGPU.moe_idx]
    call m5_ws_lm_stage_chunk
    jmp .pf_stq_w1
.pf_stq_cm_ws:
    cmp dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_RAM_TO_VRAM
    je .pf_stq_w1
    mov edi, [r15 + M5LayerGPU.moe_idx]
    mov esi, 1                  ; prefill
    call m5_ws_ensure_layer_experts

.pf_stq_w1:
    mov edi, r12d
    call get_global_ptr
    push rax                    ; [rsp] = &M5GlobalGPU

    ; 5. k_stq_pair1_m5_pf_w1_crelu2 -> PF_EXP_MID_Q8
    call ka_alloc
    mov r10, [rsp]
    lea rdx, [rbx + PF_EXP_MID_Q8]
    mov [rax + 0x00], rdx
    lea rdx, [rbx + PF_LATENT_IN]
    mov [rax + 0x08], rdx
    mov rdx, [r15 + M5LayerGPU.exp_desc]
    mov [rax + 0x10], rdx
    mov rdx, [r15 + M5LayerGPU.exp_slot_ptrs]
    mov [rax + 0x18], rdx
    lea rdx, [rbx + PF_SORTED_TOK]
    mov [rax + 0x20], rdx
    lea rdx, [rbx + PF_TILE_EXP]
    mov [rax + 0x28], rdx
    lea rdx, [rbx + PF_TILE_OFF]
    mov [rax + 0x30], rdx
    lea rdx, [rbx + PF_TILE_CNT]
    mov [rax + 0x38], rdx
    lea rdx, [rbx + PF_META]
    mov [rax + 0x40], rdx
    mov rdx, [r10 + M5GlobalGPU.pair1_table]
    mov [rax + 0x48], rdx
    mov edx, [g_m5_cfg + M5Config.latent_dim]
    mov [rax + 0x50], edx
    mov edx, [g_m5_cfg + M5Config.expert_hidden]
    mov [rax + 0x54], edx
    mov edx, [g_m5_cfg + M5Config.stq_pair1_flags]
    mov [rax + 0x58], edx
    mov dword [rax + 0x5C], 0
    mov qword [rax + 0x60], 0
    mov qword [rax + 0x68], 0

    mov ecx, [g_m5_cfg + M5Config.expert_hidden]
    shr ecx, 7
    imul ecx, ebp
    shl ecx, 8
    mov edi, r12d
    lea rsi, [k_stq_pf_w1]
    mov rdx, rax
    mov r8d, 256
    mov r9d, 12288
    cmp dword [g_ws_need_gl2_inv], 0
    je .pf_stq_w1_bar
    mov dword [g_ws_need_gl2_inv], 0
    call kfd_mgpu_enqueue_sys
    jmp .pf_stq_w1_sent
.pf_stq_w1_bar:
    call kfd_mgpu_enqueue
.pf_stq_w1_sent:

    ; 6. k_stq_pair1_m5_pf_w2 -> PF_MOE_PARTIAL
    call ka_alloc
    pop r10                     ; &M5GlobalGPU
    lea rdx, [rbx + PF_MOE_PARTIAL]
    mov [rax + 0x00], rdx
    lea rdx, [rbx + PF_EXP_MID_Q8]
    mov [rax + 0x08], rdx
    mov rdx, [r15 + M5LayerGPU.exp_desc]
    mov [rax + 0x10], rdx
    mov rdx, [r15 + M5LayerGPU.exp_slot_ptrs]
    mov [rax + 0x18], rdx
    lea rdx, [rbx + PF_SORTED_TOK]
    mov [rax + 0x20], rdx
    lea rdx, [rbx + PF_SORTED_W]
    mov [rax + 0x28], rdx
    lea rdx, [rbx + PF_SORTED_SLOT]
    mov [rax + 0x30], rdx
    lea rdx, [rbx + PF_TILE_EXP]
    mov [rax + 0x38], rdx
    lea rdx, [rbx + PF_TILE_OFF]
    mov [rax + 0x40], rdx
    lea rdx, [rbx + PF_TILE_CNT]
    mov [rax + 0x48], rdx
    lea rdx, [rbx + PF_META]
    mov [rax + 0x50], rdx
    mov rdx, [r10 + M5GlobalGPU.pair1_table]
    mov [rax + 0x58], rdx
    mov edx, [g_m5_cfg + M5Config.expert_hidden]
    mov [rax + 0x60], edx
    mov edx, [g_m5_cfg + M5Config.latent_dim]
    mov [rax + 0x64], edx
    mov dword [rax + 0x68], M5_TOPK_EXPERTS
    mov edx, [g_m5_cfg + M5Config.stq_pair1_flags]
    mov [rax + 0x6C], edx
    mov qword [rax + 0x70], 0
    mov qword [rax + 0x78], 0

    mov ecx, [g_m5_cfg + M5Config.latent_dim]
    shr ecx, 7
    imul ecx, ebp
    shl ecx, 8
    mov edi, r12d
    lea rsi, [k_stq_pf_w2]
    mov rdx, rax
    mov r8d, 256
    mov r9d, 12288
    call kfd_mgpu_enqueue
    jmp .pf_moe_mode3

; enq_pf_gdp_mixer_rank(edi=rank, esi=L, edx=M): PF_NORM_OUT -> PF_MIXER_OUT
enq_pf_gdp_mixer_rank:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    mov r12d, edi               ; rank
    mov r13d, esi               ; L
    mov r14d, edx               ; M
    call get_layer_ptr
    mov r15, rax                ; &M5LayerGPU
    lea rax, [g_pf_scratch]
    mov rbx, [rax + r12 * 8]    ; pf_base

    ; 1. EXL3 / FAST6-G1 projections: wq (quant_x once), wk/wv/wo_gate (reuse PF_EXL3_QX for STQ)
    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wq]
    lea rdx, [rbx + PF_GDP_Q]
    lea rcx, [rbx + PF_NORM_OUT]
    mov r8d, r14d
    xor r9d, r9d
    call enq_pf_exl3_k12

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wk]
    lea rdx, [rbx + PF_GDP_K]
    lea rcx, [rbx + PF_NORM_OUT]
    mov r8d, r14d
    mov r9d, 2                  ; SKIP_QUANT_X + nobar for STQ (ignored by EXL3)
    call enq_pf_exl3_k12

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wv]
    lea rdx, [rbx + PF_GDP_V]
    lea rcx, [rbx + PF_NORM_OUT]
    mov r8d, r14d
    mov r9d, 2
    call enq_pf_exl3_k12

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wo_gate]
    lea rdx, [rbx + PF_GDP_GATE]
    lea rcx, [rbx + PF_NORM_OUT]
    mov r8d, r14d
    mov r9d, 2
    call enq_pf_exl3_k12

    ; 2. w_decay [H_loc, D] & w_beta [3*H_loc, D] (FAST6-G1 for STQ, BF16 for EXL3)
    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    jne .pf_gdp_db_stq
    mov eax, [g_gdp_h_loc]
    mov r8d, eax
    mov r10d, eax
    shl r10d, 2
    mov edi, r12d
    lea rsi, [rbx + PF_GDP_DECAY]
    mov rdx, [r15 + M5LayerGPU.w_decay_beta]
    lea rcx, [rbx + PF_NORM_OUT]
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov r11d, r14d
    call enq_pf_bf16_gemm

    mov eax, [g_gdp_h_loc]
    imul r8d, eax, 3
    mov r10d, r8d
    shl r10d, 2
    mov edx, [g_m5_cfg + M5Config.dim]
    shl edx, 1
    imul rdx, rax
    add rdx, [r15 + M5LayerGPU.w_decay_beta]
    mov edi, r12d
    lea rsi, [rbx + PF_GDP_BETA]
    lea rcx, [rbx + PF_NORM_OUT]
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov r11d, r14d
    or r11d, (2 << 16)          ; nobar
    call enq_pf_bf16_gemm
    jmp .pf_gdp_db_ok
.pf_gdp_db_stq:
    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.w_decay_f6]
    lea rdx, [rbx + PF_GDP_DECAY]
    lea rcx, [rbx + PF_NORM_OUT]
    mov r8d, r14d
    mov r9d, 2                  ; SKIP_QUANT_X + nobar
    call enq_pf_exl3_k12

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.w_beta_f6]
    lea rdx, [rbx + PF_GDP_BETA]
    lea rcx, [rbx + PF_NORM_OUT]
    mov r8d, r14d
    mov r9d, 2                  ; SKIP_QUANT_X + nobar
    call enq_pf_exl3_k12
.pf_gdp_db_ok:

    ; 3. k_m5_pf_gdp3_chunk: Mode 1 (WY_PREP) -> Mode 2 (WY_SCAN)
    ; Helper lambda: build identical 160B kernarg with mode=1, then mode=2
    mov ebp, 1                  ; mode = 1
.pf_gdp_mode_lp:
    call ka_alloc
    mov r8, rax
    lea rax, [rbx + PF_GDP_Q]
    mov [r8 + 0x00], rax
    lea rax, [rbx + PF_GDP_K]
    mov [r8 + 0x08], rax
    lea rax, [rbx + PF_GDP_V]
    mov [r8 + 0x10], rax
    lea rax, [rbx + PF_GDP_GATE]
    mov [r8 + 0x18], rax
    lea rax, [rbx + PF_GDP_DECAY]
    mov [r8 + 0x20], rax
    lea rax, [rbx + PF_GDP_BETA]
    mov [r8 + 0x28], rax
    mov rax, [r15 + M5LayerGPU.q_conv1d]
    mov [r8 + 0x30], rax
    mov rax, [r15 + M5LayerGPU.k_conv1d]
    mov [r8 + 0x38], rax
    mov rax, [r15 + M5LayerGPU.v_conv1d]
    mov [r8 + 0x40], rax

    mov ecx, [r15 + M5LayerGPU.gdp_idx]
    mov edx, [g_gdp_live_stride]
    imul rcx, rdx
    lea rax, [g_gdp_live]
    mov r9, [rax + r12 * 8]
    add r9, rcx
    mov eax, [g_gdp_h_loc]
    mov r10, rax
    shl r10, 15                 ; H_loc * 32768
    imul r11, rax, 1536         ; H_loc * 1536
    mov [r8 + 0x60], r9         ; S_mat
    lea rdx, [r9 + r10]
    mov [r8 + 0x48], rdx        ; q_conv_st
    add rdx, r11
    mov [r8 + 0x50], rdx        ; k_conv_st
    imul rcx, rax, 4608
    add rdx, rcx
    mov [r8 + 0x58], rdx        ; v_conv_st

    mov rax, [r15 + M5LayerGPU.decay_a_log]
    mov [r8 + 0x68], rax
    mov rax, [r15 + M5LayerGPU.decay_dt_bias]
    mov [r8 + 0x70], rax
    mov rax, [r15 + M5LayerGPU.o_norm]
    mov [r8 + 0x78], rax
    lea rax, [rbx + PF_GDP_Y]
    mov [r8 + 0x80], rax
    mov [r8 + 0x88], r14d       ; rows = M
    mov eax, [g_gdp_h_loc]
    mov [r8 + 0x8C], eax        ; n_heads
    lea rdx, [rbx + PF_GDP_WY_WS]
    mov [r8 + 0x90], rdx        ; wy_ws
    mov [r8 + 0x98], ebp        ; mode (1 or 2)
    mov edx, [g_m5_cfg + M5Config.gdp_decay_lb]
    mov [r8 + 0x9C], edx        ; decay_lb (0 Nano, -20.0f Flash)

    ; grid_x: mode 1 = H_loc * ((M+15)/16) * 256; mode 2 = H_loc * 256
    mov ecx, eax                ; H_loc
    cmp ebp, 1
    jne .pf_gdp_gx_ok
    lea edx, [r14d + 15]
    shr edx, 4                  ; n_chunks
    imul ecx, edx
.pf_gdp_gx_ok:
    shl ecx, 8                  ; * 256
    mov edi, r12d
    lea rsi, [k_pf_gdp3_chunk]
    mov rdx, r8
    mov r8d, 256
    mov r9d, 40960
    call kfd_mgpu_enqueue

    inc ebp
    cmp ebp, 2
    jbe .pf_gdp_mode_lp

    ; 4. wo: [3072, H_loc*64] EXL3 -> PF_MIXER_OUT
    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wo]
    lea rdx, [rbx + PF_MIXER_OUT]
    lea rcx, [rbx + PF_GDP_Y]
    mov r8d, r14d
    xor r9d, r9d
    call enq_pf_exl3_k12

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; enq_pf_dsa_mixer_rank(edi=rank, esi=L, edx=M, ecx=pos_start): PF_NORM_OUT -> PF_MIXER_OUT
enq_pf_dsa_mixer_rank:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    mov r12d, edi               ; rank
    mov r13d, esi               ; L
    mov r14d, edx               ; M
    mov ebp, ecx                ; pos_start
    call get_layer_ptr
    mov r15, rax                ; &M5LayerGPU
    lea rax, [g_pf_scratch]
    mov rbx, [rax + r12 * 8]    ; pf_base

    ; 1. wq (quant_x once), wk/wv (reuse PF_EXL3_QX + nobar for STQ) + idx_wk (BF16 nobar)
    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wq]
    lea rdx, [rbx + PF_DSA_Q]
    lea rcx, [rbx + PF_NORM_OUT]
    mov r8d, r14d
    xor r9d, r9d
    call enq_pf_exl3_k12

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wk]
    lea rdx, [rbx + PF_DSA_K]
    lea rcx, [rbx + PF_NORM_OUT]
    mov r8d, r14d
    mov r9d, 2
    call enq_pf_exl3_k12

    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wv]
    lea rdx, [rbx + PF_DSA_V]
    lea rcx, [rbx + PF_NORM_OUT]
    mov r8d, r14d
    mov r9d, 2
    call enq_pf_exl3_k12

    mov edi, r12d
    lea rsi, [rbx + PF_IDX_K]
    mov rdx, [r15 + M5LayerGPU.idx_wk]
    lea rcx, [rbx + PF_NORM_OUT]
    mov r8d, M5_IDX_DIM
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov r10d, (M5_IDX_DIM * 4)
    mov r11d, r14d
    or r11d, (2 << 16)          ; nobar
    call enq_pf_bf16_gemm

    ; KV base -> [rsp+8], need_idx -> [rsp+0]
    mov edi, r12d
    mov esi, [r15 + M5LayerGPU.dsa_idx]
    call get_kv_base
    push rax                    ; [rsp+8] = kv_base
    lea eax, [ebp + r14d]
    xor ecx, ecx
    cmp eax, M5_DSA_TOPK
    seta cl
    push rcx                    ; [rsp+0] = need_idx

    ; 2. k_m5_pf_dsa_flash Mode 0 (FP8 KV/Idx write + optional q_ln)
    call ka_alloc
    mov r8, rax
    mov r9, [rsp + 8]           ; kv_base
    lea rax, [rbx + PF_DSA_K]
    mov [r8 + 0x00], rax
    lea rax, [rbx + PF_DSA_V]
    mov [r8 + 0x08], rax
    lea rax, [rbx + PF_IDX_K]
    mov [r8 + 0x10], rax
    mov rax, [r15 + M5LayerGPU.idx_k_norm_w]
    mov [r8 + 0x18], rax
    mov rax, [r15 + M5LayerGPU.idx_k_norm_b]
    mov [r8 + 0x20], rax
    cmp qword [rsp], 0
    je .pf_dsa_m0_noq
    lea rax, [rbx + PF_NORM_OUT]
    mov [r8 + 0x28], rax
    mov rax, [r15 + M5LayerGPU.idx_q_norm_w]
    mov [r8 + 0x30], rax
    mov rax, [r15 + M5LayerGPU.idx_q_norm_b]
    mov [r8 + 0x38], rax
    lea rax, [rbx + PF_IDX_QIN]
    mov [r8 + 0x40], rax
    jmp .pf_dsa_m0_qok
.pf_dsa_m0_noq:
    mov qword [r8 + 0x28], 0
    mov qword [r8 + 0x30], 0
    mov qword [r8 + 0x38], 0
    mov qword [r8 + 0x40], 0
.pf_dsa_m0_qok:
    mov [r8 + 0x48], r9
    mov rax, r9
    add rax, [g_kv_off_k_sc]
    mov [r8 + 0x50], rax
    mov rax, r9
    add rax, [g_kv_off_v_fp8]
    mov [r8 + 0x58], rax
    mov rax, r9
    add rax, [g_kv_off_v_sc]
    mov [r8 + 0x60], rax
    mov rax, r9
    add rax, [g_kv_off_ki_fp8]
    mov [r8 + 0x68], rax
    mov rax, r9
    add rax, [g_kv_off_ki_sc]
    mov [r8 + 0x70], rax
    mov [r8 + 0x78], ebp        ; pos_start
    mov eax, [g_m5_cfg + M5Config.dim]
    xor ecx, ecx
    cmp eax, M5_DIM
    cmove eax, ecx
    shl eax, 16
    mov [r8 + 0x7C], eax        ; mode = 0 | (q_dim << 16)

    mov ecx, r14d
    shl ecx, 9                  ; 2 * M * 256
    mov edi, r12d
    lea rsi, [k_pf_dsa_flash]
    mov rdx, r8
    mov r8d, 256
    mov r9d, 64
    call kfd_mgpu_enqueue

    ; 3. If need_idx: idx_wq_b + idx_weights_proj + Mode 1 tiled in M5_PF_IDX_TILE (64) strips
    cmp qword [rsp], 0
    je .pf_dsa_m2

    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    jne .pf_dsa_iwq_f6
    mov edi, r12d
    lea rsi, [rbx + PF_IDX_Q]
    mov rdx, [r15 + M5LayerGPU.idx_wq_b]
    lea rcx, [rbx + PF_IDX_QIN]
    mov r8d, [g_m5_cfg + M5Config.idx_heads]
    shl r8d, 7
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov r10d, r8d
    shl r10d, 2
    mov r11d, r14d
    call enq_pf_bf16_gemm
    jmp .pf_dsa_iw_go
.pf_dsa_iwq_f6:
    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.idx_wq_b_f6]
    lea rdx, [rbx + PF_IDX_Q]
    lea rcx, [rbx + PF_IDX_QIN]
    mov r8d, r14d
    xor r9d, r9d
    call enq_pf_exl3_k12
.pf_dsa_iw_go:
    mov edi, r12d
    lea rsi, [rbx + PF_IDX_W]
    mov rdx, [r15 + M5LayerGPU.idx_weights_proj]
    lea rcx, [rbx + PF_NORM_OUT]
    mov r8d, [g_m5_cfg + M5Config.idx_heads]
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov r10d, r8d
    shl r10d, 2
    mov r11d, r14d
    or r11d, (2 << 16)          ; nobar
    call enq_pf_bf16_gemm

    ; Tiled Mode 3 (4-head WMMA) + Mode 1 (Radix Top-2048); 8-head Flash uses Mode 1 flags=21 directly
    push r13
    xor r13d, r13d              ; t0 = 0
.pf_dsa_m1_lp:
    cmp r13d, r14d
    jae .pf_dsa_m1_done
    mov ecx, r14d
    sub ecx, r13d
    cmp ecx, M5_PF_IDX_TILE
    jbe .pf_dsa_m1_tok
    mov ecx, M5_PF_IDX_TILE
.pf_dsa_m1_tok:
    lea eax, [ebp + r13d]
    add eax, ecx                ; max causal_len in this tile
    cmp eax, M5_DSA_TOPK
    jbe .pf_dsa_m1_next

    push rcx                    ; [rsp]=tile_m, [rsp+8]=saved r13, [rsp+16]=need_idx, [rsp+24]=kv_base

    cmp dword [g_m5_cfg + M5Config.idx_heads], 4
    jne .pf_dsa_m1_step3b

    ; --- Step 3A: Mode 3 Tiled BF16 WMMA Indexer Scoring -> PF_IDX_SCORES ---
    call ka_alloc
    mov r8, rax
    mov rcx, [rsp]              ; tile_m (1..64)
    mov r9, [rsp + 24]          ; kv_base

    mov rax, r13
    shl rax, 11                 ; t0 * (M5_IDX_Q_DIM * 4)
    lea rdx, [rbx + PF_IDX_Q]
    add rdx, rax
    mov [r8 + 0x00], rdx
    mov rax, r13
    shl rax, 4                  ; t0 * (M5_IDX_HEADS * 4)
    lea rdx, [rbx + PF_IDX_W]
    add rdx, rax
    mov [r8 + 0x08], rdx
    mov rax, r9
    add rax, [g_kv_off_ki_fp8]
    mov [r8 + 0x10], rax
    mov rax, r9
    add rax, [g_kv_off_ki_sc]
    mov [r8 + 0x18], rax
    lea rax, [rbx + PF_IDX_SCORES]
    mov [r8 + 0x20], rax
    mov qword [r8 + 0x28], 0
    mov [r8 + 0x30], ecx        ; tile_m
    lea eax, [ebp + r13d]       ; pos_tile
    mov [r8 + 0x78], eax
    add eax, ecx                ; eax = max_causal = pos_tile + tile_m
    mov r10d, eax               ; save max_causal in r10d
    shl eax, 2
    add eax, 255
    and eax, ~255
    mov [r8 + 0x34], eax        ; scores_stride_bytes
    ; n_mt = (tile_m > 32) ? 2 : 1; p_chunk_size = (max_causal > 131072) ? 1024 : 512
    mov edx, 1
    mov eax, 2
    cmp ecx, 32
    cmova edx, eax
    mov [r8 + 0x38], edx        ; n_mt (1 or 2)
    mov eax, 512
    mov r11d, 1024
    cmp r10d, 131072
    cmova eax, r11d
    mov [r8 + 0x3C], eax        ; p_chunk_size (512 or 1024)
    mov dword [r8 + 0x7C], 3    ; mode = 3 (WMMA Indexer Scoring)

    ; n_p_chunks = (max_causal + p_chunk_size - 1) / p_chunk_size
    lea ecx, [r10d + eax - 1]
    cmp eax, 1024
    je .pf_m3_sh10
    shr ecx, 9
    jmp .pf_m3_grid
.pf_m3_sh10:
    shr ecx, 10
.pf_m3_grid:
    imul ecx, edx               ; n_p_chunks * n_mt
    shl ecx, 8                  ; * 256 threads
    mov edi, r12d
    lea rsi, [k_pf_dsa_flash]
    mov rdx, r8
    mov r8d, 256
    mov r9d, 9216
    call kfd_mgpu_enqueue

    ; --- Step 3B: Mode 1 (flags = 13 for 4-head pre-scored, or 21 for 8-head direct) ---
.pf_dsa_m1_step3b:
    call ka_alloc
    mov r8, rax
    mov rcx, [rsp]              ; tile_m
    mov r9, [rsp + 24]          ; kv_base

    mov edx, [g_m5_cfg + M5Config.idx_heads]
    shl edx, 9                  ; idx_heads * 128 * 4
    imul rax, r13, 1
    imul rax, rdx
    lea rdx, [rbx + PF_IDX_Q]
    add rdx, rax
    mov [r8 + 0x00], rdx
    mov edx, [g_m5_cfg + M5Config.idx_heads]
    shl edx, 2                  ; idx_heads * 4
    imul rax, r13, 1
    imul rax, rdx
    lea rdx, [rbx + PF_IDX_W]
    add rdx, rax
    mov [r8 + 0x08], rdx
    mov rax, r9
    add rax, [g_kv_off_ki_fp8]
    mov [r8 + 0x10], rax
    mov rax, r9
    add rax, [g_kv_off_ki_sc]
    mov [r8 + 0x18], rax
    lea rax, [rbx + PF_IDX_SCORES]
    mov [r8 + 0x20], rax
    mov rax, r13
    shl rax, 13                 ; t0 * (M5_DSA_TOPK * 4)
    lea rdx, [rbx + PF_IDX_TOPK]
    add rdx, rax
    mov [r8 + 0x28], rdx
    mov dword [r8 + 0x30], M5_DSA_TOPK
    lea eax, [ebp + r13d]       ; pos_tile
    mov [r8 + 0x78], eax
    add eax, ecx                ; pos_tile + tile_m
    shl eax, 2
    add eax, 255
    and eax, ~255
    mov [r8 + 0x34], eax        ; scores_stride_bytes
    mov eax, 13                 ; mode=1 | skip_dense | pre-scored
    mov edx, 21                 ; mode=1 | skip_dense | idx8 (16)
    cmp dword [g_m5_cfg + M5Config.idx_heads], 4
    cmovne eax, edx
    mov [r8 + 0x7C], eax

    shl ecx, 8                  ; tile_m * 256
    mov edi, r12d
    lea rsi, [k_pf_dsa_flash]
    mov rdx, r8
    mov r8d, 256
    mov r9d, 6400
    call kfd_mgpu_enqueue
    pop rcx
.pf_dsa_m1_next:
    add r13d, M5_PF_IDX_TILE
    jmp .pf_dsa_m1_lp
.pf_dsa_m1_done:
    pop r13

.pf_dsa_m2:
    ; 4. k_m5_pf_dsa_flash Mode 2 (Flash-MQA: mode_flags=6 2-tok packed TP2 dense, else mode_flags=2)
    call ka_alloc
    mov r8, rax
    mov r9, [rsp + 8]           ; kv_base
    lea rax, [rbx + PF_DSA_Q]
    mov [r8 + 0x00], rax
    mov [r8 + 0x08], r9
    mov rax, r9
    add rax, [g_kv_off_k_sc]
    mov [r8 + 0x10], rax
    mov rax, r9
    add rax, [g_kv_off_v_fp8]
    mov [r8 + 0x18], rax
    mov rax, r9
    add rax, [g_kv_off_v_sc]
    mov [r8 + 0x20], rax
    xor rax, rax
    cmp qword [rsp], 0
    je .pf_dsa_m2_tk
    lea rax, [rbx + PF_IDX_TOPK]
.pf_dsa_m2_tk:
    mov [r8 + 0x28], rax
    lea rax, [rbx + PF_DSA_O]
    mov [r8 + 0x30], rax
    mov eax, [g_dsa_h_loc]
    mov [r8 + 0x38], eax        ; n_heads
    mov dword [r8 + 0x3C], M5_DSA_TOPK
    mov [r8 + 0x74], r14d       ; M
    mov [r8 + 0x78], ebp        ; pos_start

    ; Mode 2: mode_flags=10 (split32) if n_heads==32, mode_flags=6 if !need_idx && n_heads==8, else 2
    cmp eax, 32
    je .pf_dsa_m2_s32
    cmp qword [rsp], 0
    jne .pf_dsa_m2_1tok
    cmp eax, 8
    jne .pf_dsa_m2_1tok
    mov dword [r8 + 0x7C], 6
    lea ecx, [r14d + 1]
    shr ecx, 1
    shl ecx, 8                  ; ((M+1)/2) * 256
    jmp .pf_dsa_m2_enq
.pf_dsa_m2_s32:
    mov dword [r8 + 0x7C], 10   ; mode=2 | bit3(split32)
    mov ecx, r14d
    shl ecx, 9                  ; 2 * M * 256
    jmp .pf_dsa_m2_enq
.pf_dsa_m2_1tok:
    mov dword [r8 + 0x7C], 2
    mov ecx, r14d
    shl ecx, 8                  ; M * 256
.pf_dsa_m2_enq:
    mov edi, r12d
    lea rsi, [k_pf_dsa_flash]
    mov rdx, r8
    mov r8d, 256
    mov r9d, 9216
    call kfd_mgpu_enqueue
    add rsp, 16                 ; pop need_idx, kv_base

    ; 5. wo: [3072, H_dsa*256] EXL3 -> PF_MIXER_OUT
    mov edi, r12d
    lea rsi, [r15 + M5LayerGPU.wo]
    lea rdx, [rbx + PF_MIXER_OUT]
    lea rcx, [rbx + PF_DSA_O]
    mov r8d, r14d
    xor r9d, r9d
    call enq_pf_exl3_k12

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; enq_pf_mtp_history(rdi=next_tok_ids_ptr, esi=M)
; Populates MTP (L44, dsa_idx=8) KV/Indexer cache for M positions starting at g_mtp_pos.
; Reads trunk streams from PF_STREAMS[M, 3, 3072]. Does NOT sync (caller syncs).
enq_pf_mtp_history:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    mov r12, rdi                ; next_tok_ids_ptr
    mov r13d, esi               ; M

    ; Copy next_tok_ids[0..M-1] -> GTT_EMB_STAGE + 8192 (disjoint from trunk ids at +0)
    mov rsi, r12
    mov rdi, [g_gtt]
    add rdi, (GTT_EMB_STAGE + 8192)
    mov ecx, r13d
    rep movsd
    sfence

    xor ebx, ebx
.pf_mh_rk:
    cmp ebx, [g_tp]
    jae .pf_mh_done
    mov edi, ebx
    call get_global_ptr
    mov rbp, rax                ; &M5GlobalGPU
    mov edi, ebx
    mov esi, [g_m5_cfg + M5Config.mtp_layer_idx]
    call get_layer_ptr
    mov r15, rax                ; &M5LayerGPU[mtp]
    lea rax, [g_pf_scratch]
    mov r14, [rax + rbx * 8]    ; pf_base

    ; 1. Final readout wideReadNorm(PF_STREAMS -> PF_MIXER_OUT)
    mov edi, ebx
    lea rsi, [r14 + PF_MIXER_OUT]
    mov rdx, [rbp + M5GlobalGPU.final_norm]
    mov rcx, [rbp + M5GlobalGPU.wide_readout_logit]
    mov r8d, r13d
    call enq_pf_wide_read

    ; 2. Embed next_tok_ids -> PF_MTP_EMB (k_f6_deq for STQ, k_pf_embed for EXL3)
    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    jne .pf_mh_emb_stq
    call ka_alloc
    mov qword [rax + 0x00], 0   ; streams = 0
    lea rdx, [r14 + PF_MTP_EMB]
    mov [rax + 0x08], rdx       ; out_f32
    mov rdx, [rbp + M5GlobalGPU.tok_i8]
    mov [rax + 0x10], rdx
    mov rdx, [rbp + M5GlobalGPU.tok_scales]
    mov [rax + 0x18], rdx
    mov rdx, [g_gtt]
    add rdx, (GTT_EMB_STAGE + 8192)
    mov [rax + 0x20], rdx
    mov [rax + 0x28], r13d      ; M
    mov edx, [g_m5_cfg + M5Config.dim]
    shl edx, 2
    mov [rax + 0x2C], edx
    mov ecx, r13d
    shl ecx, 8
    mov edi, ebx
    lea rsi, [k_pf_embed]
    mov rdx, rax
    mov r8d, 256
    xor r9d, r9d
    call kfd_mgpu_enqueue_sys
    jmp .pf_mh_emb_ok
.pf_mh_emb_stq:
    call ka_alloc
    lea rdx, [r14 + PF_MTP_EMB]
    mov [rax + 0x00], rdx       ; y_f32
    mov rdx, [rbp + M5GlobalGPU.tok_i8]
    mov [rax + 0x08], rdx
    mov rdx, [rbp + M5GlobalGPU.tok_scales]
    mov [rax + 0x10], rdx
    mov rdx, [g_gtt]
    add rdx, (GTT_EMB_STAGE + 8192)
    mov [rax + 0x18], rdx
    mov rdx, [rbp + M5GlobalGPU.fd_tables]
    mov [rax + 0x20], rdx
    mov [rax + 0x28], r13d      ; M
    mov edx, [g_m5_cfg + M5Config.dim]
    mov [rax + 0x2C], edx
    mov edx, [rbp + M5GlobalGPU.tok_k_words]
    mov [rax + 0x30], edx
    mov dword [rax + 0x34], M5_VOCAB
    mov dword [rax + 0x38], 0
    mov dword [rax + 0x3C], 0
    mov ecx, r13d
    shl ecx, 8
    mov edi, ebx
    lea rsi, [k_f6_deq]
    mov rdx, rax
    mov r8d, 256
    mov r9d, 8704
    call kfd_mgpu_enqueue_sys
.pf_mh_emb_ok:

    ; 3. mtp_norm_e(PF_MTP_EMB -> PF_MTP_CONCAT+0) & mtp_norm_h(PF_MIXER_OUT -> PF_MTP_CONCAT+D*4)
    mov edi, ebx
    lea rsi, [r14 + PF_MTP_CONCAT]
    lea rdx, [r14 + PF_MTP_EMB]
    mov rcx, [rbp + M5GlobalGPU.mtp_norm_e]
    xor r8d, r8d
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov eax, r9d
    shl eax, 2
    mov r10d, eax
    shl r10d, 17
    or r10d, eax
    mov r11d, r13d
    or r11d, (3 << 16)
    call enq_rmsnorm

    mov edi, ebx
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov eax, r9d
    shl eax, 2
    lea rsi, [r14 + PF_MTP_CONCAT]
    add rsi, rax
    lea rdx, [r14 + PF_MIXER_OUT]
    mov rcx, [rbp + M5GlobalGPU.mtp_norm_h]
    xor r8d, r8d
    mov r10d, eax
    shl r10d, 17
    or r10d, eax
    mov r11d, r13d
    or r11d, ((1 << 24) | (1 << 16)) ; nobar + flags=1
    call enq_rmsnorm

    ; 4. mtp_linear [D, 2*D] -> PF_MTP_H
    mov edi, ebx
    lea rsi, [rbp + M5GlobalGPU.mtp_linear]
    lea rdx, [r14 + PF_MTP_H]
    lea rcx, [r14 + PF_MTP_CONCAT]
    mov r8d, r13d
    xor r9d, r9d
    call enq_pf_exl3_k12

    ; 5. MTP.attn_norm(PF_MTP_H -> PF_NORM_OUT)
    mov edi, ebx
    lea rsi, [r14 + PF_NORM_OUT]
    lea rdx, [r14 + PF_MTP_H]
    mov rcx, [r15 + M5LayerGPU.attn_norm]
    xor r8d, r8d
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov eax, r9d
    shl eax, 2
    mov r10d, eax
    shl r10d, 16
    or r10d, eax
    mov r11d, r13d
    or r11d, (3 << 16)
    call enq_rmsnorm

    ; 6. MTP.wk -> PF_MTP_K, MTP.wv -> PF_MTP_V, MTP.idx_wk -> PF_MTP_KI
    mov edi, ebx
    lea rsi, [r15 + M5LayerGPU.wk]
    lea rdx, [r14 + PF_MTP_K]
    lea rcx, [r14 + PF_NORM_OUT]
    mov r8d, r13d
    xor r9d, r9d
    call enq_pf_exl3_k12

    mov edi, ebx
    lea rsi, [r15 + M5LayerGPU.wv]
    lea rdx, [r14 + PF_MTP_V]
    lea rcx, [r14 + PF_NORM_OUT]
    mov r8d, r13d
    xor r9d, r9d
    call enq_pf_exl3_k12

    mov edi, ebx
    lea rsi, [r14 + PF_MTP_KI]
    mov rdx, [r15 + M5LayerGPU.idx_wk]
    lea rcx, [r14 + PF_NORM_OUT]
    mov r8d, M5_IDX_DIM
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov r10d, (M5_IDX_DIM * 4)
    mov r11d, r13d
    call enq_pf_bf16_gemm

    ; 7. k_m5_pf_dsa_flash Mode 0 -> L44 KV/Idx cache (dsa_idx=8, pos_start=g_mtp_pos, q_in=0)
    mov edi, ebx
    mov esi, [r15 + M5LayerGPU.dsa_idx]
    call get_kv_base
    push rax
    call ka_alloc
    mov r8, rax
    pop r9                      ; kv_base

    lea rax, [r14 + PF_MTP_K]
    mov [r8 + 0x00], rax
    lea rax, [r14 + PF_MTP_V]
    mov [r8 + 0x08], rax
    lea rax, [r14 + PF_MTP_KI]
    mov [r8 + 0x10], rax
    mov rax, [r15 + M5LayerGPU.idx_k_norm_w]
    mov [r8 + 0x18], rax
    mov rax, [r15 + M5LayerGPU.idx_k_norm_b]
    mov [r8 + 0x20], rax
    mov qword [r8 + 0x28], 0
    mov qword [r8 + 0x30], 0
    mov qword [r8 + 0x38], 0
    mov qword [r8 + 0x40], 0
    mov [r8 + 0x48], r9
    mov rax, r9
    add rax, [g_kv_off_k_sc]
    mov [r8 + 0x50], rax
    mov rax, r9
    add rax, [g_kv_off_v_fp8]
    mov [r8 + 0x58], rax
    mov rax, r9
    add rax, [g_kv_off_v_sc]
    mov [r8 + 0x60], rax
    mov rax, r9
    add rax, [g_kv_off_ki_fp8]
    mov [r8 + 0x68], rax
    mov rax, r9
    add rax, [g_kv_off_ki_sc]
    mov [r8 + 0x70], rax
    mov eax, [g_mtp_pos]
    mov [r8 + 0x78], eax
    mov dword [r8 + 0x7C], 0

    mov ecx, r13d
    shl ecx, 9                  ; 2 * M * 256
    mov edi, ebx
    lea rsi, [k_pf_dsa_flash]
    mov rdx, r8
    mov r8d, 256
    mov r9d, 64
    call kfd_mgpu_enqueue

    inc ebx
    jmp .pf_mh_rk
.pf_mh_done:
    add [g_mtp_pos], r13d

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ----------------------------------------------------------------------------
; run_prefill_chunk(rdi=tok_ids_ptr, esi=M)
; Runs full 44-layer trunk (+ MTP prefill history if enabled) on M tokens
; using v5 Wide-M WMMA prefill kernels, syncs all GPUs, advances g_trunk_pos += M.
; ----------------------------------------------------------------------------
run_prefill_chunk:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    mov r13, rdi                ; tok_ids_ptr (caller guarantees tok_ids_ptr[M] exists for MTP)
    mov r12d, esi               ; M (16..M5_PF_MAX_M)

    ; 1. Stage M token IDs -> GTT_EMB_STAGE + 0 and GPU-embed into PF_STREAMS[M, 3, 3072]
    PROF_BEGIN
    mov rsi, r13
    mov rdi, [g_gtt]
    add rdi, GTT_EMB_STAGE
    mov ecx, r12d
    rep movsd
    sfence

    xor ebx, ebx
.pf_emb_rk:
    cmp ebx, [g_tp]
    jae .pf_emb_done
    mov edi, ebx
    call get_global_ptr
    mov r14, rax
    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    jne .pf_emb_stq
    call ka_alloc
    lea rdx, [g_pf_scratch]
    mov rdx, [rdx + rbx * 8]    ; PF_STREAMS = 0
    mov [rax + 0x00], rdx       ; streams
    mov qword [rax + 0x08], 0   ; out_f32 = 0
    mov rdx, [r14 + M5GlobalGPU.tok_i8]
    mov [rax + 0x10], rdx
    mov rdx, [r14 + M5GlobalGPU.tok_scales]
    mov [rax + 0x18], rdx
    mov rdx, [g_gtt]
    add rdx, GTT_EMB_STAGE
    mov [rax + 0x20], rdx       ; tok_ids
    mov [rax + 0x28], r12d      ; M
    mov dword [rax + 0x2C], 0
    mov ecx, r12d
    shl ecx, 8                  ; M * 256
    mov edi, ebx
    lea rsi, [k_pf_embed]
    mov rdx, rax
    mov r8d, 256
    xor r9d, r9d
    call kfd_mgpu_enqueue_sys
    jmp .pf_emb_next
.pf_emb_stq:
    call ka_alloc
    lea rdx, [g_pf_scratch]
    mov r9, [rdx + rbx * 8]
    lea rdx, [r9 + PF_MTP_EMB]
    mov [rax + 0x00], rdx       ; y_f32 = PF_MTP_EMB
    mov rdx, [r14 + M5GlobalGPU.tok_i8]
    mov [rax + 0x08], rdx
    mov rdx, [r14 + M5GlobalGPU.tok_scales]
    mov [rax + 0x10], rdx
    mov rdx, [g_gtt]
    add rdx, GTT_EMB_STAGE
    mov [rax + 0x18], rdx
    mov rdx, [r14 + M5GlobalGPU.fd_tables]
    mov [rax + 0x20], rdx
    mov [rax + 0x28], r12d      ; M
    mov edx, [g_m5_cfg + M5Config.dim]
    mov [rax + 0x2C], edx
    mov edx, [r14 + M5GlobalGPU.tok_k_words]
    mov [rax + 0x30], edx
    mov dword [rax + 0x34], M5_VOCAB
    mov dword [rax + 0x38], 0
    mov dword [rax + 0x3C], 0
    mov ecx, r12d
    shl ecx, 8
    mov edi, ebx
    lea rsi, [k_f6_deq]
    mov rdx, rax
    mov r8d, 256
    mov r9d, 8704
    call kfd_mgpu_enqueue_sys

    call ka_alloc
    lea rdx, [g_pf_scratch]
    mov r9, [rdx + rbx * 8]
    mov [rax + 0x00], r9        ; streams = PF_STREAMS
    lea rdx, [r9 + PF_MTP_EMB]
    mov [rax + 0x08], rdx       ; emb = PF_MTP_EMB
    mov [rax + 0x10], r12d      ; rows = M
    mov edx, [g_m5_cfg + M5Config.dim]
    mov [rax + 0x14], edx       ; D
    mov qword [rax + 0x18], 0
    mov ecx, r12d
    shl ecx, 8
    mov edi, ebx
    lea rsi, [k_init_wide]
    mov rdx, rax
    mov r8d, 256
    xor r9d, r9d
    call kfd_mgpu_enqueue
.pf_emb_next:
    inc ebx
    jmp .pf_emb_rk
.pf_emb_done:
    PROF_END_ALL 0

    ; 2. Main trunk layer loop (L = 0 .. n_main_layers - 1)
    xor ebp, ebp                ; L = 0
.pf_layer_lp:
    cmp ebp, [g_m5_cfg + M5Config.n_main_layers]
    jae .pf_layers_done

    lea rax, [g_m5_layer_flags]
    movzx r15d, byte [rax + rbp]

    ; --- Phase A: Shortcut MoE (if M5_HAS_MOE) ---
    test r15d, M5_HAS_MOE
    jz .pf_phase_b

    xor ebx, ebx
.pf_pa_rk:
    cmp ebx, [g_tp]
    jae .pf_pa_ar
    mov edi, ebx
    mov esi, ebp
    call get_layer_ptr
    mov r8, rax
    lea rax, [g_pf_scratch]
    mov r9, [rax + rbx * 8]

    mov edi, ebx
    lea rsi, [r9 + PF_SC_IN]
    mov rdx, [r8 + M5LayerGPU.sc_pre_norm]
    mov rcx, [r8 + M5LayerGPU.sc_read_logit]
    mov r8d, r12d
    call enq_pf_wide_read

    mov edi, ebx
    mov esi, ebp
    mov edx, r12d
    call enq_pf_moe_routed_rank

    inc ebx
    jmp .pf_pa_rk

.pf_pa_ar:
    PROF_END_ALL 3
    ; AllReduce PF_LATENT_OUT[M, 768] in-place (Mode 1, flags=1)
    mov rdi, PF_LATENT_OUT
    mov rsi, PF_LATENT_OUT
    mov edx, r12d
    xor ecx, ecx
    xor r8d, r8d
    mov r9d, ((1 << 16) | 0)
    or r9d, ebp
    call enq_pf_ar_wide_write_all
    call kfd_mgpu_kick_all
    PROF_END_ALL 4

    ; --- Phase B: Mixer (GDP-3 or DSA) ---
.pf_phase_b:
    test r15d, (M5_HAS_GDP | M5_HAS_DSA)
    jz .pf_phase_c

    xor ebx, ebx
.pf_pb_rk:
    cmp ebx, [g_tp]
    jae .pf_pb_ar
    mov edi, ebx
    mov esi, ebp
    call get_layer_ptr
    mov r8, rax
    lea rax, [g_pf_scratch]
    mov r9, [rax + rbx * 8]

    mov edi, ebx
    lea rsi, [r9 + PF_NORM_OUT]
    mov rdx, [r8 + M5LayerGPU.attn_norm]
    mov rcx, [r8 + M5LayerGPU.attn_read_logit]
    mov r8d, r12d
    call enq_pf_wide_read

    test r15d, M5_HAS_GDP
    jz .pf_pb_dsa
    mov edi, ebx
    mov esi, ebp
    mov edx, r12d
    call enq_pf_gdp_mixer_rank
    jmp .pf_pb_next
.pf_pb_dsa:
    mov edi, ebx
    mov esi, ebp
    mov edx, r12d
    mov ecx, [g_trunk_pos]
    call enq_pf_dsa_mixer_rank
.pf_pb_next:
    inc ebx
    jmp .pf_pb_rk

.pf_pb_ar:
    test r15d, M5_HAS_GDP
    jz .pf_pb_prof_dsa
    PROF_END_ALL 6
    jmp .pf_pb_ar_go
.pf_pb_prof_dsa:
    PROF_END_ALL 9
.pf_pb_ar_go:
    ; AllReduce PF_MIXER_OUT[M, 3072] + bf16r + wideWrite -> PF_STREAMS (Mode 0, flags=2)
    mov rdi, PF_MIXER_OUT
    mov rsi, PF_STREAMS
    mov edx, r12d
    mov ecx, M5LayerGPU.attn_write_logit
    mov r8d, M5LayerGPU.attn_ret_logit
    mov r9d, (2 << 16)
    or r9d, ebp
    call enq_pf_ar_wide_write_all
    call kfd_mgpu_kick_all
    PROF_END_ALL 11

    ; --- Phase C: FFN (Shared Expert + MoE up_proj, OR Dense FFN) ---
.pf_phase_c:
    test r15d, (M5_HAS_MOE | M5_HAS_DENSE)
    jz .pf_layer_next

    xor ebx, ebx
.pf_pc_rk:
    cmp ebx, [g_tp]
    jae .pf_pc_ar
    mov edi, ebx
    mov esi, ebp
    call get_layer_ptr
    mov r14, rax                ; &M5LayerGPU
    lea rax, [g_pf_scratch]
    mov r9, [rax + rbx * 8]
    push r9

    ; wideReadNorm(ffn -> PF_NORM_OUT)
    mov edi, ebx
    lea rsi, [r9 + PF_NORM_OUT]
    mov rdx, [r14 + M5LayerGPU.ffn_norm]
    mov rcx, [r14 + M5LayerGPU.ffn_read_logit]
    mov r8d, r12d
    call enq_pf_wide_read

    ; ffn_w1 (crelu2=1) -> PF_FFN_MID
    mov r9, [rsp]
    mov edi, ebx
    lea rsi, [r14 + M5LayerGPU.ffn_w1]
    lea rdx, [r9 + PF_FFN_MID]
    lea rcx, [r9 + PF_NORM_OUT]
    mov r8d, r12d
    mov r9d, 1
    call enq_pf_exl3_k12

    ; ffn_w2 (crelu2=0) -> PF_MIXER_OUT (reused as FFN_OUT)
    mov r9, [rsp]
    mov edi, ebx
    lea rsi, [r14 + M5LayerGPU.ffn_w2]
    lea rdx, [r9 + PF_MIXER_OUT]
    lea rcx, [r9 + PF_FFN_MID]
    mov r8d, r12d
    xor r9d, r9d
    call enq_pf_exl3_k12

    ; If MoE: latent_norm(PF_LATENT_OUT -> PF_C_LATENT_IN) + up_proj(acc=1 -> PF_MIXER_OUT + rank*N_up*4)
    test r15d, M5_HAS_MOE
    jz .pf_pc_rk_pop

    mov r9, [rsp]
    mov edi, ebx
    lea rsi, [r9 + PF_C_LATENT_IN]
    lea rdx, [r9 + PF_LATENT_OUT]
    mov rcx, [r14 + M5LayerGPU.latent_norm]
    xor r8d, r8d
    mov r9d, [g_m5_cfg + M5Config.latent_dim]
    mov eax, r9d
    shl eax, 2
    mov r10d, eax
    shl r10d, 16
    or r10d, eax
    mov r11d, r12d
    or r11d, (3 << 16)          ; bf16r(in) + bf16r(out)
    call enq_rmsnorm

    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    jne .pf_up_stq

    mov r9, [rsp]
    mov eax, [g_m5_cfg + M5Config.dim]
    cmp dword [g_tp], 1
    je .pf_up_n_ok
    shr eax, 1                  ; D/2 on TP2
.pf_up_n_ok:
    mov r8d, eax                ; N_up
    imul eax, ebx               ; rank * N_up
    shl eax, 2                  ; byte offset in PF_MIXER_OUT
    lea rsi, [r9 + PF_MIXER_OUT]
    add rsi, rax
    mov rdx, [r14 + M5LayerGPU.up_proj]
    lea rcx, [r9 + PF_C_LATENT_IN]
    mov edi, ebx
    mov r9d, [g_m5_cfg + M5Config.latent_dim]
    mov r10d, [g_m5_cfg + M5Config.dim]
    shl r10d, 2
    mov r11d, r12d
    or r11d, (1 << 16)          ; flags = 1 (accumulate)
    call enq_pf_bf16_gemm
    jmp .pf_pc_rk_pop

.pf_up_stq:
    mov r9, [rsp]
    mov edi, ebx
    lea rsi, [r14 + M5LayerGPU.up_proj_f6]
    lea rdx, [r9 + PF_C_UP_OUT]
    lea rcx, [r9 + PF_C_LATENT_IN]
    mov r8d, r12d
    xor r9d, r9d
    call enq_pf_exl3_k12

    ; Add PF_C_UP_OUT[M, D/tp] into PF_MIXER_OUT[M, D] via k_splitk_red (S=1, flags=4)
    call ka_alloc
    mov r9, [rsp]
    lea rdx, [r9 + PF_MIXER_OUT]
    mov [rax + 0x00], rdx
    mov [rax + 0x08], rdx
    mov edx, [g_m5_cfg + M5Config.dim]
    imul edx, r12d              ; total_f32 = M * D
    mov [rax + 0x10], edx
    mov dword [rax + 0x14], 1   ; S = 1
    mov ecx, edx
    shl ecx, 2
    mov [rax + 0x18], ecx       ; split_stride
    mov dword [rax + 0x1C], 4   ; flags = 4 (add_half/full)
    lea r8, [r9 + PF_C_UP_OUT]
    mov [rax + 0x20], r8
    lea r8d, [ebx + 1]
    mov r10d, 3
    cmp dword [g_tp], 1
    cmove r8d, r10d
    mov [rax + 0x28], r8d
    mov r8d, [g_m5_cfg + M5Config.dim]
    mov [rax + 0x2C], r8d
    lea ecx, [edx + 255]
    shr ecx, 8
    shl ecx, 6
    mov edi, ebx
    lea rsi, [k_splitk_red]
    mov rdx, rax
    mov r8d, 64
    xor r9d, r9d
    call kfd_mgpu_enqueue

.pf_pc_rk_pop:
    pop r9
    inc ebx
    jmp .pf_pc_rk

.pf_pc_ar:
    PROF_END_ALL 13
    mov rdi, PF_MIXER_OUT
    mov rsi, PF_STREAMS
    mov edx, r12d
    mov ecx, M5LayerGPU.ffn_write_logit
    mov r8d, M5LayerGPU.ffn_ret_logit
    mov r9d, (2 << 16)
    or r9d, ebp
    call enq_pf_ar_wide_write_all
    call kfd_mgpu_kick_all
    PROF_END_ALL 15

.pf_layer_next:
    inc ebp
    jmp .pf_layer_lp

.pf_layers_done:
    ; 3. If MTP enabled, populate L44 KV/Indexer cache for positions g_mtp_pos..g_mtp_pos+M-1
    cmp dword [g_req_no_mtp], 0
    jne .pf_sync
    lea rdi, [r13 + 4]          ; next_tok_ids = tok_ids[1..M]
    mov esi, r12d
    call enq_pf_mtp_history
    PROF_END_ALL 21

.pf_sync:
    call sync_and_reset_ka
    add [g_trunk_pos], r12d
    cmp dword [g_ws_active], 0
    je .pf_no_ws
    mov edi, r12d
    call m5_ws_step_prefill
.pf_no_ws:

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; ----------------------------------------------------------------------------
; run_prefill_layer_major(rdi=tok_ids_ptr, esi=L_pf)
; Layer-Major streaming prefill for TP=1 STQ when L_pf > g_pf_chunk:
; processes all chunks of Layer L before advancing to Layer L+1 so each MoE
; layer's routed experts stream once across the entire prompt. Preserves exact
; sequential GDP-3 state, DSA KV/indexer order, and MTP prefill history.
; ----------------------------------------------------------------------------
run_prefill_layer_major:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 56
    ; Stack locals (6 pushes=48B + 56B + 8B ret = 112B = 16B aligned):
    ;   [rsp+0]  = tok_ids_ptr
    ;   [rsp+8]  = L_pf (u32)
    ;   [rsp+12] = row_stride = 3 * D * 4 (u32)
    ;   [rsp+16] = pos0 (u32)
    ;   [rsp+20] = M (u32)
    ;   [rsp+24] = next_moe (i32)
    ;   [rsp+28] = pref_cursor (u32)
    ;   [rsp+32] = cur_moe_idx (i32)
    ;   [rsp+36] = saved_trunk_pos (u32)
    ;   [rsp+40] = first_moe_idx (i32)
    ;   [rsp+44] = dense_pref_cursor (u32)
    mov [rsp + 0], rdi
    mov [rsp + 8], esi
    mov eax, [g_m5_cfg + M5Config.dim]
    imul eax, eax, 12           ; 3 * D * 4
    mov [rsp + 12], eax
    mov ecx, [g_trunk_pos]
    mov [rsp + 36], ecx

    ; Lazy-allocate g_lm_streams_va >= align2M(L_pf * 3 * D * 4)
    mov edx, esi
    imul r14, rdx, 1
    imul r14, rax               ; L_pf * row_stride
    add r14, 0x1FFFFF
    and r14, ~0x1FFFFF
    cmp r14, [g_lm_streams_bytes]
    jbe .lm_buf_ok
    xor edi, edi
    call kfd_mgpu_vram_bytes
    test rax, rax
    jz .lm_alloc_gtt
    cmp r14, (256 << 20)
    ja .lm_alloc_gtt
    xor edi, edi
    mov rsi, r14
    call kfd_mgpu_alloc_vram
    test rax, rax
    jnz .lm_alloc_done
.lm_alloc_gtt:
    xor edi, edi
    mov rsi, r14
    call kfd_mgpu_alloc_gtt
    test rax, rax
    jnz .lm_alloc_done
    mov edi, 0xE0000046
    jmp fatal
.lm_alloc_done:
    mov [g_lm_streams_va], rax
    mov [g_lm_streams_bytes], r14
.lm_buf_ok:

    ; Precompute g_ws_lm_next_moe[0..n_main_layers-1] and first_moe_idx
    mov ecx, [g_m5_cfg + M5Config.n_main_layers]
    dec ecx
    mov r12d, -1                ; running next_moe
.lm_nm_lp:
    test ecx, ecx
    js .lm_nm_done
    lea rax, [g_ws_lm_next_moe]
    mov [rax + rcx], r12b
    lea rax, [g_m5_layer_flags]
    test byte [rax + rcx], M5_HAS_MOE
    jz .lm_nm_prev
    push rcx
    xor edi, edi
    mov esi, ecx
    call get_layer_ptr
    pop rcx
    mov r12d, [rax + M5LayerGPU.moe_idx]
.lm_nm_prev:
    dec ecx
    jmp .lm_nm_lp
.lm_nm_done:
    mov [rsp + 40], r12d        ; first_moe_idx
    mov dword [rsp + 44], 0     ; dense_pref_cursor = 0
    mov dword [g_ws_lm_pref_cnt], 0
    mov dword [g_ws_lm_pref_moe], -1
    mov dword [g_ws_lm_prev_act], 0
    mov dword [g_lm_pf_active], 1

    ; --- Step 0: Embed all chunks into g_lm_streams_va[0..L_pf-1] ---
    xor r12d, r12d              ; pos0 = 0
.lm_emb_lp:
    mov r13d, [rsp + 8]         ; L_pf
    sub r13d, r12d
    jbe .lm_emb_done
    mov eax, [g_pf_chunk]
    cmp r13d, eax
    cmova r13d, eax             ; M = min(g_pf_chunk, L_pf - pos0)

    mov rsi, [rsp + 0]
    lea rsi, [rsi + r12 * 4]
    mov rdi, [g_gtt]
    add rdi, GTT_EMB_STAGE
    mov ecx, r13d
    rep movsd
    sfence

    xor edi, edi
    call get_global_ptr
    mov r14, rax
    mov r15, [g_pf_scratch]
    call ka_alloc
    lea rdx, [r15 + PF_MTP_EMB]
    mov [rax + 0x00], rdx
    mov rdx, [r14 + M5GlobalGPU.tok_i8]
    mov [rax + 0x08], rdx
    mov rdx, [r14 + M5GlobalGPU.tok_scales]
    mov [rax + 0x10], rdx
    mov rdx, [g_gtt]
    add rdx, GTT_EMB_STAGE
    mov [rax + 0x18], rdx
    mov rdx, [r14 + M5GlobalGPU.fd_tables]
    mov [rax + 0x20], rdx
    mov [rax + 0x28], r13d
    mov edx, [g_m5_cfg + M5Config.dim]
    mov [rax + 0x2C], edx
    mov edx, [r14 + M5GlobalGPU.tok_k_words]
    mov [rax + 0x30], edx
    mov dword [rax + 0x34], M5_VOCAB
    mov dword [rax + 0x38], 0
    mov dword [rax + 0x3C], 0
    mov ecx, r13d
    shl ecx, 8
    xor edi, edi
    lea rsi, [k_f6_deq]
    mov rdx, rax
    mov r8d, 256
    mov r9d, 8704
    call kfd_mgpu_enqueue_sys

    call ka_alloc
    mov edx, [rsp + 12]         ; row_stride
    imul rcx, r12, 1
    imul rcx, rdx
    add rcx, [g_lm_streams_va]
    mov [rax + 0x00], rcx       ; streams = g_lm_streams_va[pos0]
    lea rdx, [r15 + PF_MTP_EMB]
    mov [rax + 0x08], rdx
    mov [rax + 0x10], r13d
    mov edx, [g_m5_cfg + M5Config.dim]
    mov [rax + 0x14], edx
    mov qword [rax + 0x18], 0
    mov ecx, r13d
    shl ecx, 8
    xor edi, edi
    lea rsi, [k_init_wide]
    mov rdx, rax
    mov r8d, 256
    xor r9d, r9d
    call kfd_mgpu_enqueue

    call sync_and_reset_ka
    add r12d, r13d
    jmp .lm_emb_lp
.lm_emb_done:

    ; --- Step 1: Layer-Major Trunk Loop (L = 0 .. n_main_layers - 1) ---
    xor ebp, ebp                ; L = 0
.lm_layer_lp:
    cmp ebp, [g_m5_cfg + M5Config.n_main_layers]
    jae .lm_layers_done

    lea rax, [g_m5_layer_flags]
    movzx r15d, byte [rax + rbp]
    lea rax, [g_ws_lm_next_moe]
    movsx eax, byte [rax + rbp]
    mov [rsp + 24], eax         ; next_moe
    mov dword [rsp + 28], 0     ; pref_cursor = 0
    mov dword [rsp + 32], -1    ; cur_moe_idx = -1

    test r15d, M5_HAS_MOE
    jz .lm_layer_chunks

    ; Setup per-layer MoE pinning & adopt any async-prefetched records for this layer
    xor edi, edi
    mov esi, ebp
    call get_layer_ptr
    mov r14d, [rax + M5LayerGPU.moe_idx]
    mov [rsp + 32], r14d

    ; Select ws flags: FORCE_VRAM on discrete when Pool A holds >= 512 slots
    mov eax, WS_FLAG_ALLOW_DIRECT_GTT
    cmp dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_SSD_TO_UNIFIED
    je .lm_wf_ok
    mov edx, WS_FLAG_FORCE_VRAM
    mov ecx, (WS_FLAG_ALLOW_DIRECT_GTT | WS_FLAG_NO_PROMOTE)
    cmp dword [g_ws_pool_a_slots], M5_N_EXPERTS
    cmovae eax, edx
    cmovb eax, ecx
.lm_wf_ok:
    mov [g_lm_ws_flags], eax

    lea rdi, [g_ws_lm_seen]
    xor eax, eax
    mov ecx, (M5_N_EXPERTS / 8)
    rep stosq
    lea rdi, [g_ws_lm_counts]
    mov ecx, (M5_N_EXPERTS / 2)
    rep stosq
    mov dword [g_ws_pinned_cnt], 0

    ; Adopt prefetched records if g_ws_lm_pref_moe == cur_moe_idx
    cmp [g_ws_lm_pref_moe], r14d
    jne .lm_layer_chunks
    mov ebx, [g_ws_lm_pref_cnt]
    test ebx, ebx
    jz .lm_layer_chunks

    mov ecx, r14d
    shl ecx, 9                  ; base_rec = cur_moe_idx * 512
    xor edx, edx
    lea r8, [g_ws_lm_pref_ids]
    lea r9, [g_ws_pinned_ids]
    lea r10, [g_ws_lm_seen]
.lm_ad_lp:
    cmp edx, ebx
    jae .lm_ad_wait
    mov eax, [r8 + rdx * 4]
    mov [r9 + rdx * 4], eax
    sub eax, ecx
    cmp eax, M5_N_EXPERTS
    jae .lm_ad_nx
    mov byte [r10 + rax], 1
.lm_ad_nx:
    inc edx
    jmp .lm_ad_lp
.lm_ad_wait:
    mov [g_ws_pinned_cnt], ebx
    mov dword [g_ws_lm_pref_cnt], 0
    mov dword [g_ws_lm_pref_moe], -1
    lea rdi, [g_ws]
    lea rsi, [g_ws_pinned_ids]
    mov edx, ebx
    mov ecx, [g_lm_ws_flags]
    xor r8d, r8d
    call ws_wait_batch
    test eax, eax
    js .lm_ws_err
    mov rax, [g_ws + WsEngine.stats + WsStats.ssd_reads]
    cmp rax, [g_ws_gl2_ssd_seen]
    je .lm_ad_sf
    mov [g_ws_gl2_ssd_seen], rax
    mov dword [g_ws_need_gl2_inv], 1
.lm_ad_sf:
    sfence

.lm_layer_chunks:
    mov dword [rsp + 16], 0     ; pos0 = 0
.lm_chunk_lp:
    mov r13d, [rsp + 16]        ; pos0
    mov r12d, [rsp + 8]         ; L_pf
    sub r12d, r13d
    jbe .lm_layer_end
    mov eax, [g_pf_chunk]
    cmp r12d, eax
    cmova r12d, eax             ; M = min(g_pf_chunk, L_pf - pos0)
    mov [rsp + 20], r12d

    ; Point PF_STREAMS to g_lm_streams_va + pos0 * (3 * D * 4)
    mov eax, [rsp + 12]
    imul rax, r13
    add rax, [g_lm_streams_va]
    mov [g_pf_streams_va], rax

    ; --- Phase A: Shortcut MoE ---
    test r15d, M5_HAS_MOE
    jz .lm_phase_b

    xor edi, edi
    mov esi, ebp
    call get_layer_ptr
    mov r8, rax
    mov r9, [g_pf_scratch]
    xor edi, edi
    lea rsi, [r9 + PF_SC_IN]
    mov rdx, [r8 + M5LayerGPU.sc_pre_norm]
    mov rcx, [r8 + M5LayerGPU.sc_read_logit]
    mov r8d, r12d
    call enq_pf_wide_read

    xor edi, edi
    mov esi, ebp
    mov edx, r12d
    call enq_pf_moe_routed_rank

    mov rdi, PF_LATENT_OUT
    mov rsi, PF_LATENT_OUT
    mov edx, r12d
    xor ecx, ecx
    xor r8d, r8d
    mov r9d, (1 << 16)
    or r9d, ebp
    call enq_pf_ar_wide_write_all
    call kfd_mgpu_kick_all

    ; Async-prefetch one 128-expert slice (256 SQEs) of next_moe when prior layer was dense (>=384/512)
    cmp dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_RAM_TO_VRAM
    je .lm_phase_b
    cmp dword [rsp + 8], 512
    jb .lm_phase_b
    cmp dword [g_ws_lm_prev_act], 384
    jb .lm_phase_b
    cmp dword [g_m5_cfg + M5Config.ws_n_host_slots], (2 * M5_N_EXPERTS)
    jb .lm_phase_b
    mov eax, [rsp + 24]         ; next_moe
    test eax, eax
    js .lm_phase_b
    mov ebx, [rsp + 28]         ; pref_cursor
    cmp ebx, M5_N_EXPERTS
    jae .lm_phase_b
    test ebx, ebx
    jz .lm_pf_sl_go
    lea rdi, [g_ws]
    call ws_poll
.lm_pf_sl_go:
    mov eax, [rsp + 24]
    shl eax, 9                  ; next_moe * 512
    add eax, ebx                ; first rec_id in slice
    lea r8, [g_ws_lm_pref_ids]
    xor ecx, ecx
.lm_pf_fill:
    lea edx, [ebx + ecx]
    lea r9d, [eax + ecx]
    mov [r8 + rdx * 4], r9d
    inc ecx
    cmp ecx, 128
    jb .lm_pf_fill
    lea rdi, [g_ws]
    lea rsi, [r8 + rbx * 4]
    mov edx, 128
    mov ecx, WS_FLAG_NO_PROMOTE
    call ws_prefetch_batch
    test eax, eax
    js .lm_ws_err
    add ebx, 128
    mov [rsp + 28], ebx
    mov [g_ws_lm_pref_cnt], ebx
    mov eax, [rsp + 24]
    mov [g_ws_lm_pref_moe], eax

    ; --- Phase B: Mixer (GDP-3 or DSA) ---
.lm_phase_b:
    test r15d, (M5_HAS_GDP | M5_HAS_DSA)
    jz .lm_phase_c

    xor edi, edi
    mov esi, ebp
    call get_layer_ptr
    mov r8, rax
    mov r9, [g_pf_scratch]
    xor edi, edi
    lea rsi, [r9 + PF_NORM_OUT]
    mov rdx, [r8 + M5LayerGPU.attn_norm]
    mov rcx, [r8 + M5LayerGPU.attn_read_logit]
    mov r8d, r12d
    call enq_pf_wide_read

    test r15d, M5_HAS_GDP
    jz .lm_pb_dsa
    xor edi, edi
    mov esi, ebp
    mov edx, r12d
    call enq_pf_gdp_mixer_rank
    jmp .lm_pb_ar
.lm_pb_dsa:
    xor edi, edi
    mov esi, ebp
    mov edx, r12d
    mov ecx, [rsp + 36]
    add ecx, [rsp + 16]         ; g_trunk_pos + pos0
    call enq_pf_dsa_mixer_rank
.lm_pb_ar:
    mov rdi, PF_MIXER_OUT
    mov rsi, PF_STREAMS
    mov edx, r12d
    mov ecx, M5LayerGPU.attn_write_logit
    mov r8d, M5LayerGPU.attn_ret_logit
    mov r9d, (2 << 16)
    or r9d, ebp
    call enq_pf_ar_wide_write_all
    call kfd_mgpu_kick_all

    ; --- Phase C: FFN (Shared + up_proj, OR Dense FFN) ---
.lm_phase_c:
    test r15d, (M5_HAS_MOE | M5_HAS_DENSE)
    jz .lm_chunk_next

    xor edi, edi
    mov esi, ebp
    call get_layer_ptr
    mov r14, rax
    mov r9, [g_pf_scratch]

    xor edi, edi
    lea rsi, [r9 + PF_NORM_OUT]
    mov rdx, [r14 + M5LayerGPU.ffn_norm]
    mov rcx, [r14 + M5LayerGPU.ffn_read_logit]
    mov r8d, r12d
    call enq_pf_wide_read

    mov r9, [g_pf_scratch]
    xor edi, edi
    lea rsi, [r14 + M5LayerGPU.ffn_w1]
    lea rdx, [r9 + PF_FFN_MID]
    lea rcx, [r9 + PF_NORM_OUT]
    mov r8d, r12d
    mov r9d, 1
    call enq_pf_exl3_k12

    mov r9, [g_pf_scratch]
    xor edi, edi
    lea rsi, [r14 + M5LayerGPU.ffn_w2]
    lea rdx, [r9 + PF_MIXER_OUT]
    lea rcx, [r9 + PF_FFN_MID]
    mov r8d, r12d
    xor r9d, r9d
    call enq_pf_exl3_k12

    test r15d, M5_HAS_MOE
    jz .lm_pc_ar

    mov r9, [g_pf_scratch]
    xor edi, edi
    lea rsi, [r9 + PF_C_LATENT_IN]
    lea rdx, [r9 + PF_LATENT_OUT]
    mov rcx, [r14 + M5LayerGPU.latent_norm]
    xor r8d, r8d
    mov r9d, [g_m5_cfg + M5Config.latent_dim]
    mov eax, r9d
    shl eax, 2
    mov r10d, eax
    shl r10d, 16
    or r10d, eax
    mov r11d, r12d
    or r11d, (3 << 16)
    call enq_rmsnorm

    mov r9, [g_pf_scratch]
    xor edi, edi
    lea rsi, [r14 + M5LayerGPU.up_proj_f6]
    lea rdx, [r9 + PF_C_UP_OUT]
    lea rcx, [r9 + PF_C_LATENT_IN]
    mov r8d, r12d
    xor r9d, r9d
    call enq_pf_exl3_k12

    call ka_alloc
    mov r9, [g_pf_scratch]
    lea rdx, [r9 + PF_MIXER_OUT]
    mov [rax + 0x00], rdx
    mov [rax + 0x08], rdx
    mov edx, [g_m5_cfg + M5Config.dim]
    imul edx, r12d
    mov [rax + 0x10], edx
    mov dword [rax + 0x14], 1
    mov ecx, edx
    shl ecx, 2
    mov [rax + 0x18], ecx
    mov dword [rax + 0x1C], 4
    lea r8, [r9 + PF_C_UP_OUT]
    mov [rax + 0x20], r8
    mov dword [rax + 0x28], 3
    mov r8d, [g_m5_cfg + M5Config.dim]
    mov [rax + 0x2C], r8d
    lea ecx, [edx + 255]
    shr ecx, 8
    shl ecx, 6
    xor edi, edi
    lea rsi, [k_splitk_red]
    mov rdx, rax
    mov r8d, 64
    xor r9d, r9d
    call kfd_mgpu_enqueue

.lm_pc_ar:
    mov rdi, PF_MIXER_OUT
    mov rsi, PF_STREAMS
    mov edx, r12d
    mov ecx, M5LayerGPU.ffn_write_logit
    mov r8d, M5LayerGPU.ffn_ret_logit
    mov r9d, (2 << 16)
    or r9d, ebp
    call enq_pf_ar_wide_write_all
    call kfd_mgpu_kick_all

    ; During initial dense layers on >=2K prompts, overlap prefetch of first_moe_idx
    test r15d, M5_HAS_MOE
    jnz .lm_chunk_next
    cmp dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_RAM_TO_VRAM
    je .lm_chunk_next
    cmp dword [rsp + 8], 2048
    jb .lm_chunk_next
    cmp dword [g_m5_cfg + M5Config.ws_n_host_slots], (2 * M5_N_EXPERTS)
    jb .lm_chunk_next
    mov eax, [rsp + 40]         ; first_moe_idx
    test eax, eax
    js .lm_chunk_next
    mov ebx, [rsp + 44]         ; dense_pref_cursor
    cmp ebx, M5_N_EXPERTS
    jae .lm_chunk_next
    test ebx, ebx
    jz .lm_dpf_go
    lea rdi, [g_ws]
    call ws_poll
.lm_dpf_go:
    mov eax, [rsp + 40]
    shl eax, 9
    add eax, ebx
    lea r8, [g_ws_lm_pref_ids]
    xor ecx, ecx
.lm_dpf_fill:
    lea edx, [ebx + ecx]
    lea r9d, [eax + ecx]
    mov [r8 + rdx * 4], r9d
    inc ecx
    cmp ecx, 128
    jb .lm_dpf_fill
    lea rdi, [g_ws]
    lea rsi, [r8 + rbx * 4]
    mov edx, 128
    mov ecx, WS_FLAG_NO_PROMOTE
    call ws_prefetch_batch
    test eax, eax
    js .lm_ws_err
    add ebx, 128
    mov [rsp + 44], ebx
    mov [g_ws_lm_pref_cnt], ebx
    mov eax, [rsp + 40]
    mov [g_ws_lm_pref_moe], eax

.lm_chunk_next:
    ; Guard kernarg ring on very long prompts (>16K)
    cmp qword [g_ka_cursor], (GTT_KA_LIMIT - 0x40000)
    jb .lm_ka_ok
    call sync_and_reset_ka
.lm_ka_ok:
    mov eax, [rsp + 20]
    add [rsp + 16], eax
    jmp .lm_chunk_lp

.lm_layer_end:
    ; If a 2-3 chunk prompt finished Layer L with 1 slice left for next_moe, kick it before sync
    test r15d, M5_HAS_MOE
    jz .lm_le_sync
    cmp dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_RAM_TO_VRAM
    je .lm_le_sync
    cmp dword [rsp + 8], 512
    jb .lm_le_sync
    cmp dword [g_ws_lm_prev_act], 384
    jb .lm_le_sync
    cmp dword [g_m5_cfg + M5Config.ws_n_host_slots], (2 * M5_N_EXPERTS)
    jb .lm_le_sync
    mov eax, [rsp + 24]
    test eax, eax
    js .lm_le_sync
    mov ebx, [rsp + 28]
    cmp ebx, M5_N_EXPERTS
    jae .lm_le_sync
    test ebx, ebx
    jz .lm_le_pf_go
    lea rdi, [g_ws]
    call ws_poll
.lm_le_pf_go:
    mov eax, [rsp + 24]
    shl eax, 9
    add eax, ebx
    lea r8, [g_ws_lm_pref_ids]
    xor ecx, ecx
.lm_le_pf_fill:
    lea edx, [ebx + ecx]
    lea r9d, [eax + ecx]
    mov [r8 + rdx * 4], r9d
    inc ecx
    cmp ecx, 128
    jb .lm_le_pf_fill
    lea rdi, [g_ws]
    lea rsi, [r8 + rbx * 4]
    mov edx, 128
    mov ecx, WS_FLAG_NO_PROMOTE
    call ws_prefetch_batch
    test eax, eax
    js .lm_ws_err
    add ebx, 128
    mov [rsp + 28], ebx
    mov [g_ws_lm_pref_cnt], ebx
    mov eax, [rsp + 24]
    mov [g_ws_lm_pref_moe], eax

.lm_le_sync:
    call sync_and_reset_ka

    ; Unpin Layer L's MoE experts now that all chunks of Layer L finished on GPU
    mov edx, [g_ws_pinned_cnt]
    test r15d, M5_HAS_MOE
    jz .lm_le_unp
    mov [g_ws_lm_prev_act], edx
.lm_le_unp:
    test edx, edx
    jz .lm_le_clr_h
    lea rdi, [g_ws]
    lea rsi, [g_ws_pinned_ids]
    call ws_unpin_batch
    mov dword [g_ws_pinned_cnt], 0
.lm_le_clr_h:
    mov eax, [rsp + 32]         ; cur_moe_idx
    test eax, eax
    js .lm_next_layer
    ; Fold any residual GTT_WS_PF_HIST counts (chunks that skipped sync at 512/512) and zero hist
    mov r8, rax
    shl r8, 11                  ; cur_moe_idx * 2048
    add r8, [g_gtt]
    add r8, GTT_WS_PF_HIST
    lea r9, [g_ws_lm_counts]
    xor ecx, ecx
.lm_fold_h:
    mov edx, [r8 + rcx * 4]
    test edx, edx
    jz .lm_fh_nx
    add [r9 + rcx * 4], edx
    mov dword [r8 + rcx * 4], 0
.lm_fh_nx:
    inc ecx
    cmp ecx, M5_N_EXPERTS
    jb .lm_fold_h
    sfence
    ; Promote top per-layer hot hub experts into SLRU protected segment (0 SSD I/O)
    mov edi, [rsp + 32]
    call m5_ws_lm_touch_hubs

.lm_next_layer:
    inc ebp
    jmp .lm_layer_lp

.lm_layers_done:
    ; --- Step 2: MTP Prefill History across all chunks (if MTP enabled) ---
    cmp dword [g_req_no_mtp], 0
    jne .lm_cleanup
    xor r12d, r12d              ; pos0 = 0
.lm_mtp_lp:
    mov r13d, [rsp + 8]
    sub r13d, r12d
    jbe .lm_cleanup
    mov eax, [g_pf_chunk]
    cmp r13d, eax
    cmova r13d, eax
    mov eax, [rsp + 12]
    imul rax, r12
    add rax, [g_lm_streams_va]
    mov [g_pf_streams_va], rax
    mov rdi, [rsp + 0]
    lea rdi, [rdi + r12 * 4 + 4] ; next_tok_ids = tok_ids[pos0+1 .. pos0+M]
    mov esi, r13d
    call enq_pf_mtp_history
    call sync_and_reset_ka
    add r12d, r13d
    jmp .lm_mtp_lp

.lm_cleanup:
    mov qword [g_pf_streams_va], 0
    mov dword [g_lm_pf_active], 0
    mov eax, [rsp + 8]
    add [g_trunk_pos], eax
    mov edx, [g_ws_lm_pref_cnt]
    test edx, edx
    jz .lm_ret
    lea rdi, [g_ws]
    lea rsi, [g_ws_lm_pref_ids]
    call ws_unpin_batch
    mov dword [g_ws_lm_pref_cnt], 0
    mov dword [g_ws_lm_pref_moe], -1
.lm_ret:
    add rsp, 56
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.lm_ws_err:
    mov edi, 0xE0000045
    jmp fatal

; ----------------------------------------------------------------------------
; run_mtp_draft_step_nosync(rdi=h_off_in_act, esi=slot_id (1..3))
; Zero-host-sync GPU MTP draft: reads ACT_MTP_EMB, writes GTT_ARGMAX_OUT[slot],
; resolves global argmax on GPU -> GTT_DRAFT_TOKS[slot], embeds -> ACT_MTP_EMB
; (if slot<3) + ACT_S_STREAMS[slot] Zero host syncs
; ----------------------------------------------------------------------------
run_mtp_draft_step_nosync:
    or esi, 0x80000000
; ----------------------------------------------------------------------------
; run_mtp_draft_step(rdi=h_off_in_act, esi=next_tok_id) -> eax = draft_tok_id
; Runs 1-token MTP layer (L44: *E, no wide-residual) + lm_head, writes h_out to
; ACT_MTP_H_CUR, increments g_mtp_pos += 1, returns greedy draft token ID.
; ----------------------------------------------------------------------------
run_mtp_draft_step:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    mov r12, rdi                ; h_off inside act_vram
    mov r13d, esi               ; next_tok_id (or 0x80000000 | slot_id for nosync)
    xor eax, eax
    test r13d, r13d
    jns .mtp_ws_sl_ok
    mov eax, r13d
    and eax, 3
    dec eax
.mtp_ws_sl_ok:
    mov [g_ws_mtp_slot], eax

    ; Embed single token -> ACT_MTP_EMB (STQ) or GTT_EMB_STAGE (EXL3) in synced mode
    PROF_BEGIN
    test r13d, r13d
    js .p1_start
    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    je .p1_emb_exl3
    push r13
    mov rdi, rsp
    mov esi, 1
    mov rdx, ACT_MTP_EMB
    xor ecx, ecx
    call enq_stq_embed_all
    pop r13
    jmp .p1_start
.p1_emb_exl3:
    mov edi, r13d
    mov rsi, [g_gtt]
    add rsi, GTT_EMB_STAGE
    call m5_embed_token

    ; --- Phase 1: norm_e/norm_h -> mtp_linear -> (optional shortcut MoE) + DSA mixer ---
.p1_start:
    xor ebx, ebx
.p1_rk:
    cmp ebx, [g_tp]
    jae .p1_ar
    mov edi, ebx
    call get_global_ptr
    mov rbp, rax
    mov edi, ebx
    mov esi, [g_m5_cfg + M5Config.mtp_layer_idx]
    call get_layer_ptr
    mov r15, rax
    lea rax, [g_act_vram]
    mov r14, [rax + rbx * 8]    ; act_base

    ; mtp_norm_e(ACT_MTP_EMB if nosync or STQ else GTT_EMB_STAGE -> ACT_MTP_CONCAT + 0)
    mov edi, ebx
    lea rsi, [r14 + ACT_MTP_CONCAT]
    test r13d, r13d
    js .p1_emb_vram
    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    jne .p1_emb_vram
    mov rdx, [g_gtt]
    add rdx, GTT_EMB_STAGE
    jmp .p1_emb_go
.p1_emb_vram:
    lea rdx, [r14 + ACT_MTP_EMB]
.p1_emb_go:
    mov rcx, [rbp + M5GlobalGPU.mtp_norm_e]
    xor r8d, r8d
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov eax, r9d
    shl eax, 2
    mov r10d, eax
    shl r10d, 17
    or r10d, eax
    mov r11d, ((3 << 16) | 1)
    call enq_rmsnorm

    ; mtp_norm_h(act + h_off -> ACT_MTP_CONCAT + D*4) [NOBAR]
    mov edi, ebx
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov eax, r9d
    shl eax, 2
    lea rsi, [r14 + ACT_MTP_CONCAT]
    add rsi, rax
    lea rdx, [r14 + r12]
    mov rcx, [rbp + M5GlobalGPU.mtp_norm_h]
    xor r8d, r8d
    mov r10d, eax
    shl r10d, 17
    or r10d, eax
    mov r11d, ((1 << 24) | (1 << 16) | 1) ; nobar + flags=1
    call enq_rmsnorm

    ; mtp_linear (split_k=4) -> ACT_MTP_H
    mov edi, ebx
    lea rsi, [rbp + M5GlobalGPU.mtp_linear]
    lea rdx, [r14 + ACT_MTP_H]
    lea rcx, [r14 + ACT_MTP_CONCAT]
    mov r8d, 1
    mov r9d, (4 << 8)
    call enq_exl3_k12

    ; Flash (mtp_shortcut_moe == 0): run attention_norm + DSA only in Phase 1
    cmp dword [g_m5_cfg + M5Config.mtp_shortcut_moe], 0
    je .p1_flash_dsa_only

    ; shortcut_moe_pre_norm [BAR] + attention_norm [NOBAR]
    mov edi, ebx
    lea rsi, [r14 + ACT_SC_IN]
    lea rdx, [r14 + ACT_MTP_H]
    mov rcx, [r15 + M5LayerGPU.sc_pre_norm]
    xor r8d, r8d
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov eax, r9d
    shl eax, 2
    mov r10d, eax
    shl r10d, 16
    or r10d, eax
    mov r11d, ((3 << 16) | 1)
    call enq_rmsnorm

    mov edi, ebx
    lea rsi, [r14 + ACT_NORM_OUT]
    lea rdx, [r14 + ACT_MTP_H]
    mov rcx, [r15 + M5LayerGPU.attn_norm]
    xor r8d, r8d
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov eax, r9d
    shl eax, 2
    mov r10d, eax
    shl r10d, 16
    or r10d, eax
    mov r11d, ((1 << 24) | (3 << 16) | 1) ; nobar + flags=3
    call enq_rmsnorm

    ; Interleaved MoE + DSA when mtp_pos + 1 <= M5_DSA_TOPK (both EXL3 and STQ)
    mov eax, [g_mtp_pos]
    inc eax
    cmp eax, M5_DSA_TOPK
    ja .mtp_serial_ab
    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    je .mtp_exl3_interleaved
.mtp_stq_interleaved:
    mov edi, ebx
    mov esi, [g_m5_cfg + M5Config.mtp_layer_idx]
    mov edx, 1
    mov ecx, [g_mtp_pos]
    mov r8d, (M5_HAS_DSA | M5_HAS_MOE)
    call enq_stq_me_interleaved_rank
    jmp .p1_rk_next
.mtp_exl3_interleaved:
    mov edi, ebx
    mov esi, [g_m5_cfg + M5Config.mtp_layer_idx]
    mov edx, 1
    mov ecx, [g_mtp_pos]
    mov r8d, (M5_HAS_DSA | M5_HAS_MOE)
    call enq_me_interleaved_rank
    jmp .p1_rk_next
.mtp_serial_ab:
    mov edi, ebx
    mov esi, [g_m5_cfg + M5Config.mtp_layer_idx]
    mov edx, 1
    call enq_moe_routed_rank
    mov edi, ebx
    mov esi, [g_m5_cfg + M5Config.mtp_layer_idx]
    mov edx, 1
    mov ecx, [g_mtp_pos]
    call enq_dsa_mixer_rank
    jmp .p1_rk_next

.p1_flash_dsa_only:
    mov edi, ebx
    lea rsi, [r14 + ACT_NORM_OUT]
    lea rdx, [r14 + ACT_MTP_H]
    mov rcx, [r15 + M5LayerGPU.attn_norm]
    xor r8d, r8d
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov eax, r9d
    shl eax, 2
    mov r10d, eax
    shl r10d, 16
    or r10d, eax
    mov r11d, ((3 << 16) | 1)
    call enq_rmsnorm

    mov edi, ebx
    mov esi, [g_m5_cfg + M5Config.mtp_layer_idx]
    mov edx, 1
    mov ecx, [g_mtp_pos]
    call enq_dsa_mixer_rank
.p1_rk_next:
    inc ebx
    jmp .p1_rk

.p1_ar:
    ; Flash (mtp_shortcut_moe == 0): AR DSA output only (H=D)
    cmp dword [g_m5_cfg + M5Config.mtp_shortcut_moe], 0
    je .p1_ar_flash
    cmp dword [g_m5_cfg + M5Config.dim], M5_DIM
    jne .p1_ar_sep
    mov edi, ACT_MIXER_OUT
    mov esi, (M5_DIM + M5_LATENT_DIM)
    call enq_ar_pair_all
    jmp .p1_ar_kick
.p1_ar_sep:
    mov edi, ACT_MIXER_OUT
    mov esi, [g_m5_cfg + M5Config.dim]
    call enq_ar_pair_all
    mov edi, ACT_LATENT_OUT
    mov esi, [g_m5_cfg + M5Config.latent_dim]
    call enq_ar_pair_all
    jmp .p1_ar_kick
.p1_ar_flash:
    mov edi, ACT_MIXER_OUT
    mov esi, [g_m5_cfg + M5Config.dim]
    call enq_ar_pair_all
.p1_ar_kick:
    call kfd_mgpu_kick_all

    ; --- Phase 2: Sequential MoE (Flash mtp_shortcut_moe==0) OR Shortcut MoE (Nano) ---
    cmp dword [g_m5_cfg + M5Config.mtp_shortcut_moe], 0
    jne .p2_shortcut_start

    ; Flash sequential MTP MoE: ffn_norm -> ACT_SC_IN, routed MoE -> ACT_LATENT_OUT, AR(L)
    xor ebx, ebx
.p2f_pre_rk:
    cmp ebx, [g_tp]
    jae .p2f_pre_ar
    mov edi, ebx
    mov esi, [g_m5_cfg + M5Config.mtp_layer_idx]
    call get_layer_ptr
    mov r15, rax
    lea rax, [g_act_vram]
    mov r14, [rax + rbx * 8]

    mov edi, ebx
    lea rsi, [r14 + ACT_SC_IN]
    lea rdx, [r14 + ACT_MTP_H]
    mov rcx, [r15 + M5LayerGPU.ffn_norm]
    lea r8, [r14 + ACT_MIXER_OUT]
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov eax, r9d
    shl eax, 2
    mov r10d, eax
    shl r10d, 16
    or r10d, eax
    mov r11d, ((5 << 16) | 1)
    call enq_rmsnorm

    mov edi, ebx
    mov esi, [g_m5_cfg + M5Config.mtp_layer_idx]
    mov edx, 1
    call enq_moe_routed_rank
    inc ebx
    jmp .p2f_pre_rk
.p2f_pre_ar:
    mov edi, ACT_LATENT_OUT
    mov esi, [g_m5_cfg + M5Config.latent_dim]
    call enq_ar_pair_all
    call kfd_mgpu_kick_all

    xor ebx, ebx
.p2f_post_rk:
    cmp ebx, [g_tp]
    jae .p2_ar
    mov edi, ebx
    mov esi, [g_m5_cfg + M5Config.mtp_layer_idx]
    call get_layer_ptr
    mov r15, rax
    lea rax, [g_act_vram]
    mov r14, [rax + rbx * 8]

    ; Wave 1: latent_norm [BAR] + rot_x(ACT_SC_IN -> ACT_X_ROT_0) [NOBAR]
    mov edi, ebx
    lea rsi, [r14 + ACT_LATENT_IN]
    lea rdx, [r14 + ACT_LATENT_OUT]
    mov rcx, [r15 + M5LayerGPU.latent_norm]
    xor r8d, r8d
    mov r9d, [g_m5_cfg + M5Config.latent_dim]
    mov eax, r9d
    shl eax, 2
    mov r10d, eax
    shl r10d, 16
    or r10d, eax
    mov r11d, ((3 << 16) | 1)
    call enq_rmsnorm

    mov edi, ebx
    lea rsi, [r14 + ACT_X_ROT_0]
    lea rdx, [r14 + ACT_SC_IN]
    mov ecx, 1
    mov r8d, [g_m5_cfg + M5Config.dim]
    mov r9d, 0x10000            ; nobar
    call enq_stq_rot_x

    ; Wave 2: rot_x(ACT_LATENT_IN -> ACT_X_ROT_1) [BAR] + ffn_w1(X_ROT=1) [NOBAR]
    mov edi, ebx
    lea rsi, [r14 + ACT_X_ROT_1]
    lea rdx, [r14 + ACT_LATENT_IN]
    mov ecx, 1
    mov r8d, [g_m5_cfg + M5Config.latent_dim]
    xor r9d, r9d
    call enq_stq_rot_x

    mov edi, ebx
    lea rsi, [r15 + M5LayerGPU.ffn_w1]
    lea rdx, [r14 + ACT_FFN_MID]
    lea rcx, [r14 + ACT_X_ROT_0]
    mov r8d, 1
    mov r9d, (32 | 2 | 1)       ; nobar, crelu2=1, X_ROT=1
    call enq_exl3_k12

    cmp dword [g_tp], 1
    jne .p2f_post_tp2

    ; Wave 3 (TP=1): up_proj_f6 -> ACT_FFN_OUT [BAR] + rot_x(ACT_FFN_MID -> ACT_X_ROT_0) [NOBAR]
    mov edi, ebx
    lea rsi, [r15 + M5LayerGPU.up_proj_f6]
    lea rdx, [r14 + ACT_FFN_OUT]
    lea rcx, [r14 + ACT_X_ROT_1]
    mov r8d, 1
    mov r9d, 32                 ; bar, X_ROT=1
    call enq_exl3_k12

    mov edi, ebx
    lea rsi, [r14 + ACT_X_ROT_0]
    lea rdx, [r14 + ACT_FFN_MID]
    mov ecx, 1
    mov r8d, [r15 + M5LayerGPU.ffn_w2 + Exl3W.dims]
    shr r8d, 16
    mov r9d, [r15 + M5LayerGPU.ffn_w2 + Exl3W.k2]
    shr r9d, 16
    or r9d, 0x10000             ; nobar
    call enq_stq_rot_x

    ; Wave 4 (TP=1): ffn_w2(X_ROT=1, ACCUMULATE_Y=1) -> ACT_FFN_OUT
    mov edi, ebx
    lea rsi, [r15 + M5LayerGPU.ffn_w2]
    lea rdx, [r14 + ACT_FFN_OUT]
    lea rcx, [r14 + ACT_X_ROT_0]
    mov r8d, 1
    mov r9d, (32 | 64)          ; bar, X_ROT=1, ACCUMULATE_Y=1
    call enq_exl3_k12
    inc ebx
    jmp .p2f_post_rk

.p2f_post_tp2:
    mov edi, ebx
    lea rsi, [r15 + M5LayerGPU.up_proj_f6]
    lea rdx, [r14 + ACT_SC_IN]
    lea rcx, [r14 + ACT_X_ROT_1]
    mov r8d, 1
    mov r9d, 32                 ; bar, X_ROT=1
    call enq_exl3_k12

    mov edi, ebx
    lea rsi, [r15 + M5LayerGPU.ffn_w2]
    lea rdx, [r14 + ACT_FFN_OUT]
    lea rcx, [r14 + ACT_FFN_MID]
    mov r8d, 1
    mov r9d, 8                  ; add_sc_in=1
    call enq_exl3_k12
    inc ebx
    jmp .p2f_post_rk

.p2_shortcut_start:
    xor ebx, ebx
.p2_rk:
    cmp ebx, [g_tp]
    jae .p2_ar
    mov edi, ebx
    mov esi, [g_m5_cfg + M5Config.mtp_layer_idx]
    call get_layer_ptr
    mov r15, rax
    lea rax, [g_act_vram]
    mov r14, [rax + rbx * 8]

    ; ACT_MTP_H = bf16r(ACT_MTP_H + ACT_MIXER_OUT), ACT_NORM_OUT = rms_norm(ACT_MTP_H, ffn_norm) [BAR]
    mov edi, ebx
    lea rsi, [r14 + ACT_NORM_OUT]
    lea rdx, [r14 + ACT_MTP_H]
    mov rcx, [r15 + M5LayerGPU.ffn_norm]
    lea r8, [r14 + ACT_MIXER_OUT]
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov eax, r9d
    shl eax, 2
    mov r10d, eax
    shl r10d, 16
    or r10d, eax
    mov r11d, ((5 << 16) | 1)
    call enq_rmsnorm

    ; latent_norm(ACT_MIXER_OUT + D*4 -> ACT_LATENT_IN, flags=3) [NOBAR]
    mov edi, ebx
    lea rsi, [r14 + ACT_LATENT_IN]
    lea rdx, [r14 + ACT_MIXER_OUT + M5_DIM * 4]
    mov rcx, [r15 + M5LayerGPU.latent_norm]
    xor r8d, r8d
    mov r9d, [g_m5_cfg + M5Config.latent_dim]
    mov eax, r9d
    shl eax, 2
    mov r10d, eax
    shl r10d, 16
    or r10d, eax
    mov r11d, ((1 << 24) | (3 << 16) | 1) ; nobar
    call enq_rmsnorm

    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    jne .p2_stq_body

    ; EXL3 overlapped shared_w1(skip_red) + up_proj -> shared_w1_red -> shared_w2(add_sc_in)
    mov edi, ebx
    lea rsi, [r15 + M5LayerGPU.ffn_w1]
    lea rdx, [r14 + ACT_FFN_MID]
    lea rcx, [r14 + ACT_NORM_OUT]
    mov r8d, 1
    mov r9d, ((6 << 8) | 16)
    call enq_exl3_k12

    mov r8d, M5_DIM
    cmp dword [g_tp], 1
    je .mup_ok
    shr r8d, 1
.mup_ok:
    mov r10d, r8d
    shl r10d, 2                 ; N_up * 4
    mov edi, ebx
    lea rsi, [r14 + ACT_SC_IN]
    mov rdx, [r15 + M5LayerGPU.up_proj]
    lea rcx, [r14 + ACT_LATENT_IN]
    mov r9d, M5_LATENT_DIM
    mov r11d, ((2 << 16) | 1)   ; flags=0, nobar=1
    call enq_bf16_gemv

    ; shared_w1 splitk_reduce (S=6, crelu2=1) -> ACT_FFN_MID [BAR waits for w1 + up_proj]
    call ka_alloc
    lea rdx, [r14 + ACT_FFN_MID]
    mov [rax + 0x00], rdx
    lea rdx, [r14 + ACT_SPLITK_TMP]
    mov [rax + 0x08], rdx
    mov edx, [r15 + M5LayerGPU.ffn_w1 + Exl3W.dims]
    and edx, 0xFFFF
    mov [rax + 0x10], edx
    mov dword [rax + 0x14], 6
    mov ecx, edx
    shl ecx, 2
    mov [rax + 0x18], ecx
    mov dword [rax + 0x1C], 2
    lea ecx, [edx + 255]
    shr ecx, 8
    shl ecx, 6
    mov edi, ebx
    lea rsi, [k_splitk_red]
    mov rdx, rax
    mov r8d, 64
    xor r9d, r9d
    call kfd_mgpu_enqueue

    ; shared_w2 (split_k=4, add_sc_in=1 -> ACT_FFN_OUT with fused + up_proj)
    mov edi, ebx
    lea rsi, [r15 + M5LayerGPU.ffn_w2]
    lea rdx, [r14 + ACT_FFN_OUT]
    lea rcx, [r14 + ACT_FFN_MID]
    mov r8d, 1
    mov r9d, ((4 << 8) | 8)
    call enq_exl3_k12
    jmp .p2_rk_next

.p2_stq_body:
    mov edi, ebx
    lea rsi, [r14 + ACT_X_ROT_0]
    lea rdx, [r14 + ACT_NORM_OUT]
    mov ecx, 1
    mov r8d, [g_m5_cfg + M5Config.dim]
    xor r9d, r9d
    call enq_stq_rot_x

    mov edi, ebx
    lea rsi, [r14 + ACT_X_ROT_1]
    lea rdx, [r14 + ACT_LATENT_IN]
    mov ecx, 1
    mov r8d, [g_m5_cfg + M5Config.latent_dim]
    mov r9d, 0x10000            ; nobar
    call enq_stq_rot_x

    mov edi, ebx
    lea rsi, [r15 + M5LayerGPU.ffn_w1]
    lea rdx, [r14 + ACT_FFN_MID]
    lea rcx, [r14 + ACT_X_ROT_0]
    mov r8d, 1
    mov r9d, (32 | 1)           ; crelu2=1, X_ROT=1
    call enq_exl3_k12

    cmp dword [g_tp], 1
    jne .p2_stq_tp2

    mov edi, ebx
    lea rsi, [r15 + M5LayerGPU.up_proj_f6]
    lea rdx, [r14 + ACT_FFN_OUT]
    lea rcx, [r14 + ACT_X_ROT_1]
    mov r8d, 1
    mov r9d, (32 | 2)           ; nobar, X_ROT=1
    call enq_exl3_k12

    mov edi, ebx
    lea rsi, [r15 + M5LayerGPU.ffn_w2]
    lea rdx, [r14 + ACT_FFN_OUT]
    lea rcx, [r14 + ACT_FFN_MID]
    mov r8d, 1
    mov r9d, 64                 ; ACCUMULATE_Y=1
    call enq_exl3_k12
    jmp .p2_rk_next

.p2_stq_tp2:
    mov edi, ebx
    lea rsi, [r15 + M5LayerGPU.up_proj_f6]
    lea rdx, [r14 + ACT_SC_IN]
    lea rcx, [r14 + ACT_X_ROT_1]
    mov r8d, 1
    mov r9d, (32 | 2)
    call enq_exl3_k12

    mov edi, ebx
    lea rsi, [r15 + M5LayerGPU.ffn_w2]
    lea rdx, [r14 + ACT_FFN_OUT]
    lea rcx, [r14 + ACT_FFN_MID]
    mov r8d, 1
    mov r9d, 8                  ; add_sc_in=1
    call enq_exl3_k12

.p2_rk_next:
    inc ebx
    jmp .p2_rk

.p2_ar:
    ; Single FFN AR H=D on ACT_FFN_OUT
    mov edi, ACT_FFN_OUT
    mov esi, [g_m5_cfg + M5Config.dim]
    call enq_ar_pair_all
    call kfd_mgpu_kick_all

    ; --- Phase 3: Fused residual add + mtp_norm -> ACT_MTP_H_CUR ---
    xor ebx, ebx
.p3_rk:
    cmp ebx, [g_tp]
    jae .p3_lmh
    mov edi, ebx
    call get_global_ptr
    mov rbp, rax
    lea rax, [g_act_vram]
    mov r14, [rax + rbx * 8]

    mov edi, ebx
    lea rsi, [r14 + ACT_MTP_H_CUR]
    lea rdx, [r14 + ACT_MTP_H]
    mov rcx, [rbp + M5GlobalGPU.mtp_norm]
    lea r8, [r14 + ACT_FFN_OUT]
    mov r9d, [g_m5_cfg + M5Config.dim]
    mov eax, r9d
    shl eax, 2
    mov r10d, eax
    shl r10d, 16
    or r10d, eax
    mov r11d, ((5 << 16) | 1)
    call enq_rmsnorm
    inc ebx
    jmp .p3_rk

.p3_lmh:
    PROF_END_ALL 18
    test r13d, r13d
    js .p3_nosync
    mov rdi, ACT_MTP_H_CUR
    mov esi, 1
    call enq_lmhead_all
    PROF_END_ALL 19
    call sync_and_reset_ka
    inc dword [g_mtp_pos]

    xor edi, edi
    call read_argmax_tok
    jmp .p3_ret

.p3_nosync:
    mov edx, r13d
    and edx, 3                  ; slot_id = 1..3
    mov rdi, ACT_MTP_H_CUR
    mov esi, 1
    call enq_lmhead_all_slot
    call kfd_mgpu_kick_all

    mov esi, r13d
    and esi, 3                  ; slot_id = 1..3
    mov edx, esi                ; draft_idx = slot_id (1, 2, 3)
    xor edi, edi                ; dst = 0 for slot 3 (d2)
    cmp esi, 3
    je .p3_ae_go
    mov edi, ACT_MTP_EMB        ; dst = ACT_MTP_EMB for slot 1, 2
.p3_ae_go:
    mov ecx, 2                  ; mode=0 (poll argmax_slot), bit1=write ACT_S_STREAMS[slot]
    call enq_argmax_embed_all
    call kfd_mgpu_kick_all
    inc dword [g_mtp_pos]
    xor eax, eax

.p3_ret:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; run_gdp_rollback_all(edi=snap_row (0..2) | optional 0x10000 nosync)
run_gdp_rollback_all:
    push rbx
    push r12
    push r13
    mov r12d, edi
    and r12d, 0xFFFF
    mov r13d, edi
    and r13d, 0x10000
    PROF_BEGIN
    xor ebx, ebx
.rk_lp:
    cmp ebx, [g_tp]
    jae .rb_done
    call ka_alloc
    lea rdx, [g_gdp_live]
    mov rdx, [rdx + rbx * 8]
    mov [rax + 0x00], rdx
    lea rdx, [g_gdp_snap]
    mov rdx, [rdx + rbx * 8]
    mov [rax + 0x08], rdx
    mov edx, [g_gdp_h_loc]
    mov [rax + 0x10], edx
    mov [rax + 0x14], r12d
    mov edx, [g_gdp_live_stride]
    mov [rax + 0x18], edx
    mov edx, [g_gdp_snap_stride]
    mov [rax + 0x1C], edx

    mov edi, ebx
    lea rsi, [k_gdp_rollback]
    mov rdx, rax
    mov ecx, [g_m5_cfg + M5Config.n_gdp_layers]
    shl ecx, 10                 ; n_gdp_layers * 4 * 256
    mov r8d, 256
    xor r9d, r9d
    call kfd_mgpu_enqueue
    inc ebx
    jmp .rk_lp
.rb_done:
    PROF_END_ALL 20
    test r13d, r13d
    jnz .rb_nosync
    call sync_and_reset_ka
.rb_nosync:
    pop r13
    pop r12
    pop rbx
    ret

; ============================================================================
; Dynamic Pool A VRAM + Pool B RAM Weight Streaming Integration
;   Uses hardened serving/weight_stream.asm + serving/ws_kfd_copy.asm (Queue #2).
;   Zero-sync GPU compute: ptr_table[14848] always holds valid VRAM or Pool B VA;
;   Queue #2 H2D promotions overlap asynchronously with Queue #1 compute steps,
;   and all evictions / ptr_table updates execute strictly while Queue #1 is idle.
; ============================================================================

; m5_ws_init(): initializes Queue #2, weight_stream Pool A/B, pre-warms Pool A.
m5_ws_init:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 232                ; [rsp+0..143]=WsConfig (144B), [rsp+144..207]=WsRecDesc (64B), 16B aligned

    cmp dword [g_ws_active], 0
    je .wsi_done

    ; Skip Queue #2 copy engine in WS_MODE_SSD_TO_UNIFIED (Pool A bypassed on APU)
    cmp dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_SSD_TO_UNIFIED
    je .wsi_q2_ok

    ; Copy k_stream_copy.bin into coherent executable GTT (CPU + GPU readable)
    mov rdi, [g_gtt]
    add rdi, GTT_WS_COPY_BIN
    lea rsi, [k_stream_copy_bin]
    mov rcx, K_STREAM_COPY_SZ
    rep movsb
    sfence

    ; Use two workgroups per copy job to leave CUs available for inference.
    lea rdi, [g_ws_copy]
    mov rsi, [g_gtt]
    add rsi, GTT_WS_COPY_BIN
    mov edx, 1
    call ws_kfd_copy_init
    test eax, eax
    jns .wsi_q2_ok
    mov edi, eax
    and edi, 0xFFFF
    or edi, 0xE0400000
    jmp fatal
.wsi_q2_ok:

    ; Allocate zeroed metadata arena for weight_stream
    mov edi, [g_m5_cfg + M5Config.ws_n_records]
    mov esi, [g_m5_cfg + M5Config.ws_n_host_slots]
    mov edx, [g_ws_pool_a_slots]
    call ws_meta_size
    add rax, 4095
    and rax, -4096
    mov [g_ws_meta_sz], rax
    mov rsi, rax
    xor edi, edi
    mov edx, (PROT_READ | PROT_WRITE)
    mov r10d, (MAP_PRIVATE | MAP_ANONYMOUS)
    mov r8, -1
    xor r9d, r9d
    mov eax, SYS_mmap
    syscall
    test rax, rax
    jns .wsi_meta_ok
    mov edi, 0xE0000041
    jmp fatal
.wsi_meta_ok:
    mov [g_ws_meta_ptr], rax

    ; Populate WsConfig on stack
    mov rdi, rsp
    xor eax, eax
    mov ecx, (WsConfig_size / 8)
    rep stosq
    mov eax, [g_m5_cfg + M5Config.ws_mode]
    mov [rsp + WsConfig.mode], eax
    mov eax, [g_m5_cfg + M5Config.ws_n_records]
    mov [rsp + WsConfig.n_records], eax
    ; Default to LFU-2 admission in strict 2-hop SSD mode unless --stream-promote was explicit
    cmp dword [g_ws_promote_explicit], 0
    jne .wsi_pt_ok
    cmp dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_SSD_TO_RAM_TO_VRAM
    jne .wsi_pt_ok
    mov dword [g_ws_promote_thresh], 2
.wsi_pt_ok:
    mov eax, [g_ws_promote_thresh]
    mov [rsp + WsConfig.promote_thresh], eax
    mov dword [rsp + WsConfig.ssd_fd], -1
    mov eax, [g_m5_cfg + M5Config.ws_slot_bytes]
    mov [rsp + WsConfig.slot_bytes], rax
    xor rax, rax
    cmp dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_RAM_TO_VRAM
    je .wsi_cpu_ok
    mov rax, [g_ws_pool_b_va]
.wsi_cpu_ok:
    mov [rsp + WsConfig.host_arena_cpu], rax
    mov rax, [g_ws_pool_b_va]
    mov [rsp + WsConfig.host_arena_gpu], rax
    mov eax, [g_m5_cfg + M5Config.ws_n_host_slots]
    mov [rsp + WsConfig.n_host_slots], eax
    mov eax, [g_ws_pool_a_slots]
    mov [rsp + WsConfig.n_vram_slots], eax
    mov rax, [g_ws_pool_a_va]
    mov [rsp + WsConfig.vram_arena_gpu], rax
    mov rax, [g_ws_meta_ptr]
    mov [rsp + WsConfig.meta_mem], rax
    mov rax, [g_ws_meta_sz]
    mov [rsp + WsConfig.meta_bytes], rax
    mov rax, [g_ws_ptr_table]
    mov [rsp + WsConfig.ptr_table_gpu], rax
    cmp dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_SSD_TO_UNIFIED
    je .wsi_no_copy
    lea rax, [g_ws_copy]
    mov [rsp + WsConfig.copy_ctx], rax
    lea rax, [ws_kfd_copy_submit]
    mov [rsp + WsConfig.copy_submit], rax
    lea rax, [ws_kfd_copy_done]
    mov [rsp + WsConfig.copy_done], rax
    lea rax, [ws_kfd_copy_flush]
    mov [rsp + WsConfig.copy_flush], rax
.wsi_no_copy:
    mov eax, [g_m5_cfg + M5Config.ws_cfg_flags]
    mov [rsp + WsConfig.cfg_flags], eax
    cmp dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_RAM_TO_VRAM
    je .wsi_no_ssd
    mov dword [rsp + WsConfig.use_uring], 1
    mov eax, [g_stq_n_shards]
    mov [rsp + WsConfig.num_files], eax
    lea rax, [g_stq_shard_fds]
    mov [rsp + WsConfig.file_fds], rax
.wsi_no_ssd:

    lea rdi, [g_ws]
    mov rsi, rsp
    call ws_init
    test eax, eax
    jns .wsi_inited
    mov edi, 0xE0000042
    jmp fatal
.wsi_inited:
    mov dword [g_ws_inited], 1
    mov dword [g_ws_pinned_cnt], 0
    mov dword [g_ws_need_gl2_inv], 0

    ; Register records: SSD descriptors (SSD modes) OR Pool B permanent preload (RAM->VRAM)
    cmp dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_RAM_TO_VRAM
    jne .wsi_reg_ssd

    xor ebx, ebx
.wsi_pl_lp:
    cmp ebx, [g_m5_cfg + M5Config.ws_n_records]
    jae .wsi_pl_done
    lea rdi, [g_ws]
    mov esi, ebx
    mov edx, ebx
    call ws_preload_host
    inc ebx
    jmp .wsi_pl_lp

.wsi_reg_ssd:
    xor ebx, ebx
    lea r12, [g_stq_ws_recs]
.wsi_ssd_lp:
    cmp ebx, [g_m5_cfg + M5Config.ws_n_records]
    jae .wsi_warm_done
    mov rax, rbx
    shl rax, 5                  ; r * 32 (StqWsRec)
    lea r13, [r12 + rax]
    ; Build 64B WsRecDesc at [rsp+144]
    lea rdi, [rsp + 144]
    xor eax, eax
    mov ecx, 8
    rep stosq
    mov rax, [r13 + 0x00]       ; w1_off
    mov [rsp + 144 + WsRecDesc.seg_off + 0], rax
    mov rax, [r13 + 0x08]       ; w2_off
    mov [rsp + 144 + WsRecDesc.seg_off + 8], rax
    mov eax, [r13 + 0x10]       ; w1_len
    mov [rsp + 144 + WsRecDesc.seg_len + 0], eax
    mov eax, [r13 + 0x14]       ; w2_len
    mov [rsp + 144 + WsRecDesc.seg_len + 4], eax
    mov dword [rsp + 144 + WsRecDesc.seg_dst_off + 0], 0
    mov eax, [r13 + 0x18]       ; w2_slot_off
    mov [rsp + 144 + WsRecDesc.seg_dst_off + 4], eax
    lea rdi, [g_ws]
    mov esi, ebx
    lea rdx, [rsp + 144]
    call ws_set_rec
    test eax, eax
    js .wsi_warm_err
    lea rdi, [g_ws]
    mov esi, ebx
    mov edx, [r13 + 0x1C]       ; shard_idx
    call ws_set_rec_file
    test eax, eax
    js .wsi_warm_err
    inc ebx
    jmp .wsi_ssd_lp

.wsi_pl_done:

    ; Build per-layer pre-warm expert order sorted by model-intrinsic router_biases
    xor r12d, r12d                ; L = 0 .. n_main_layers-1
.wsi_ord_l:
    cmp r12d, [g_m5_cfg + M5Config.n_main_layers]
    jae .wsi_ord_done
    lea rax, [g_m5_layer_flags]
    test byte [rax + r12], M5_HAS_MOE
    jz .wsi_ord_l_nx
    xor edi, edi
    mov esi, r12d
    call get_layer_ptr
    mov r13, rax                  ; M5LayerGPU*
    mov r14d, [r13 + M5LayerGPU.moe_idx]
    cmp r14d, [g_m5_cfg + M5Config.n_moe_layers]
    jae .wsi_ord_l_nx
    ; Init order[moe_idx, 0..511] = 0..511
    mov rax, r14
    shl rax, 10                   ; moe_idx * 512 * 2
    lea r15, [g_ws_warm_order]
    add r15, rax
    xor ecx, ecx
.wsi_oi:
    mov [r15 + rcx * 2], cx
    inc ecx
    cmp ecx, M5_N_EXPERTS
    jb .wsi_oi
    ; Layers without router biases keep expert ID order.
    mov rdx, [r13 + M5LayerGPU.router_biases]
    test rdx, rdx
    jz .wsi_ord_l_nx
    xor edi, edi
    lea rsi, [g_ws_bias_tmp]
    mov ecx, (M5_N_EXPERTS * 4)
    call kfd_mgpu_download
    test eax, eax
    js .wsi_warm_err

    ; Insertion sort order[0..511] by bias descending (highest router_bias first)
    lea rbx, [g_ws_bias_tmp]
    mov ecx, 1
.wsi_sort_i:
    cmp ecx, M5_N_EXPERTS
    jae .wsi_ord_l_nx
    movzx edx, word [r15 + rcx * 2]
    movss xmm0, [rbx + rdx * 4]
    lea r9, [rcx - 1]
.wsi_sort_j:
    movzx r8d, word [r15 + r9 * 2]
    movss xmm1, [rbx + r8 * 4]
    ucomiss xmm1, xmm0
    jae .wsi_sort_ins             ; xmm1 >= xmm0 -> done
    mov [r15 + r9 * 2 + 2], r8w
    dec r9
    jns .wsi_sort_j
.wsi_sort_ins:
    mov [r15 + r9 * 2 + 2], dx
    inc ecx
    jmp .wsi_sort_i
.wsi_ord_l_nx:
    inc r12d
    jmp .wsi_ord_l
.wsi_ord_done:

    ; Pre-warm Pool A evenly round-robin across the 28 main trunk MoE layers (batches of 64).
    ; Skip L44 MTP (moe_idx=28) during init so all +348 VRAM slots (+889 MiB) serve prefill
    ; immediately; decode promotes L44 MTP hot experts automatically within 1-2 steps.
    mov r12d, [g_ws_pool_a_slots] ; target fill count
    xor r13d, r13d                ; filled so far
    xor r14d, r14d                ; rank k = 0..511
    xor r15d, r15d                ; batch_cnt = 0
.wsi_warm_e:
    cmp r13d, r12d
    jae .wsi_warm_flush_tail
    cmp r14d, M5_N_EXPERTS
    jae .wsi_warm_flush_tail
    xor ebx, ebx                  ; moe_idx = 0 .. n_moe_layers-1
.wsi_warm_m:
    cmp ebx, [g_m5_cfg + M5Config.n_moe_layers]
    jae .wsi_warm_e_next
    cmp r13d, r12d
    jae .wsi_warm_flush_tail
    mov eax, ebx
    shl eax, 9                    ; moe_idx * 512
    lea rcx, [g_ws_warm_order]
    lea rdx, [rax + r14]          ; moe_idx * 512 + rank
    movzx edx, word [rcx + rdx * 2]
    add eax, edx                  ; rec_id = moe_idx * 512 + order[moe_idx, rank]
    lea rdx, [g_ws_batch_ids]
    mov [rdx + r15 * 4], eax
    inc r15d
    inc r13d
    cmp r15d, 64
    jb .wsi_warm_m_next
    lea rdi, [g_ws]
    lea rsi, [g_ws_batch_ids]
    mov edx, r15d
    mov ecx, WS_FLAG_FORCE_VRAM
    call ws_prefetch_batch
    test eax, eax
    js .wsi_warm_err
    lea rdi, [g_ws]
    lea rsi, [g_ws_batch_ids]
    mov edx, r15d
    mov ecx, WS_FLAG_FORCE_VRAM
    xor r8d, r8d
    call ws_wait_batch
    test eax, eax
    js .wsi_warm_err
    lea rdi, [g_ws]
    lea rsi, [g_ws_batch_ids]
    mov edx, r15d
    call ws_unpin_batch
    xor r15d, r15d
.wsi_warm_m_next:
    inc ebx
    jmp .wsi_warm_m
.wsi_warm_e_next:
    inc r14d
    jmp .wsi_warm_e

.wsi_warm_flush_tail:
    test r15d, r15d
    jz .wsi_warm_done
    lea rdi, [g_ws]
    lea rsi, [g_ws_batch_ids]
    mov edx, r15d
    mov ecx, WS_FLAG_FORCE_VRAM
    call ws_prefetch_batch
    test eax, eax
    js .wsi_warm_err
    lea rdi, [g_ws]
    lea rsi, [g_ws_batch_ids]
    mov edx, r15d
    mov ecx, WS_FLAG_FORCE_VRAM
    xor r8d, r8d
    call ws_wait_batch
    test eax, eax
    js .wsi_warm_err
    lea rdi, [g_ws]
    lea rsi, [g_ws_batch_ids]
    mov edx, r15d
    call ws_unpin_batch
    jmp .wsi_warm_done
.wsi_warm_err:
    mov edi, 0xE0000043
    jmp fatal
.wsi_warm_done:
    ; Reset stats & hits after initial pre-warm so telemetry reflects inference only
    mov r12, [g_ws + WsEngine.stats + WsStats.uring_active]
    lea rdi, [g_ws + WsEngine.stats]
    xor eax, eax
    mov ecx, (WsStats_size / 8)
    rep stosq
    mov [g_ws + WsEngine.stats + WsStats.uring_active], r12
    mov rdx, [g_ws + WsEngine.recs]
    xor ecx, ecx
.wsi_zh_lp:
    cmp ecx, [g_m5_cfg + M5Config.ws_n_records]
    jae .wsi_zh_done
    mov rax, rcx
    shl rax, 5
    mov dword [rdx + rax + WsRecState.hits], 0
    inc ecx
    jmp .wsi_zh_lp
.wsi_zh_done:

    ; Init GTT_WS_DEC_LOG sentinels and zero GTT_WS_PF_HIST
    mov qword [g_ws_gl2_ssd_seen], 0
    mov dword [g_ws_lm_pref_cnt], 0
    mov dword [g_ws_lm_pref_moe], -1
    lea rdi, [g_ws_prev_dec_cnt]
    xor eax, eax
    mov ecx, M5_MAX_MOE_TOTAL
    rep stosd
    mov rdx, [g_gtt]
    add rdx, GTT_WS_DEC_LOG
    xor ecx, ecx
.wsi_zl:
    mov rax, rcx
    shl rax, 9
    mov dword [rdx + rax], 0xFFFFFFFF
    mov dword [rdx + rax + 508], 0
    inc ecx
    cmp ecx, 48
    jb .wsi_zl
    mov rdi, [g_gtt]
    add rdi, GTT_WS_PF_HIST
    xor eax, eax
    mov ecx, [g_m5_cfg + M5Config.ws_n_records]
    shr ecx, 1
    rep stosq
    sfence

    ; Print streaming banner
    cmp dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_SSD_TO_UNIFIED
    je .wsi_ban_uni
    lea rdi, [m_ws_ban1]
    lea rax, [m_ws_ban1_ssd]
    cmp dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_SSD_TO_RAM_TO_VRAM
    cmove rdi, rax
    call kfd_print_str
    mov edi, [g_ws_pool_a_slots]
    call print_u64
    lea rdi, [m_ws_ban2]
    call kfd_print_str
    mov eax, [g_ws_pool_a_slots]
    mov edx, [g_m5_cfg + M5Config.ws_slot_bytes]
    imul rax, rdx
    shr rax, 20                 ; MiB
    mov rdi, rax
    call print_u64
    lea rdi, [m_ws_ban3]
    call kfd_print_str
    mov edi, [g_m5_cfg + M5Config.ws_n_host_slots]
    call print_u64
    lea rdi, [m_ws_ban2]
    call kfd_print_str
    mov eax, [g_m5_cfg + M5Config.ws_n_host_slots]
    mov edx, [g_m5_cfg + M5Config.ws_slot_bytes]
    imul rax, rdx
    shr rax, 20                 ; MiB
    mov rdi, rax
    call print_u64
    lea rdi, [m_ws_ban4]
    call kfd_print_str
    mov edi, [g_ws + WsEngine.promote_thresh]
    call print_u64
    lea rdi, [m_nl]
    call kfd_print_str
    jmp .wsi_done

.wsi_ban_uni:
    lea rdi, [m_ws_ban1_uni]
    call kfd_print_str
    mov edi, [g_m5_cfg + M5Config.ws_n_host_slots]
    call print_u64
    lea rdi, [m_ws_ban2]
    call kfd_print_str
    mov eax, [g_m5_cfg + M5Config.ws_n_host_slots]
    mov edx, [g_m5_cfg + M5Config.ws_slot_bytes]
    imul rax, rdx
    shr rax, 20                 ; MiB
    mov rdi, rax
    call print_u64
    lea rdi, [m_ws_ban4_uni]
    call kfd_print_str
    mov edi, [g_ws + WsEngine.odirect]
    call print_u64
    lea rdi, [m_nl]
    call kfd_print_str

.wsi_done:
    add rsp, 232
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; m5_ws_ensure_layer_experts(edi=moe_idx, esi=is_prefill)
; Strict 2-hop SSD -> Pool B -> Pool A barrier for WS_MODE_SSD_TO_RAM_TO_VRAM.
; Syncs GPU router writes, unpins prior layer, stages & pins active experts.
m5_ws_ensure_layer_experts:
    push rbx
    push r12
    push r13
    push r14
    push r15

    mov r12d, edi               ; moe_idx
    mov r13d, esi               ; is_prefill

    call kfd_mgpu_sync_all
    test eax, eax
    js .wse_sync_err
    lfence

    ; Unpin prior layer's records now that GPU compute on them finished
    mov edx, [g_ws_pinned_cnt]
    test edx, edx
    jz .wse_collect
    lea rdi, [g_ws]
    lea rsi, [g_ws_pinned_ids]
    call ws_unpin_batch
    mov dword [g_ws_pinned_cnt], 0

.wse_collect:
    lea r14, [g_ws_pinned_ids]
    xor r15d, r15d              ; cnt = 0
    mov ebx, r12d
    shl ebx, 9                  ; base_rec = moe_idx * 512

    test r13d, r13d
    jnz .wse_pf

    ; Decode: read GTT_WS_DEC_LOG slot
    mov eax, r12d
    cmp eax, [g_m5_cfg + M5Config.n_moe_layers]
    jne .wse_dslot_ok
    add eax, [g_ws_mtp_slot]
.wse_dslot_ok:
    shl rax, 9
    add rax, [g_gtt]
    add rax, GTT_WS_DEC_LOG
    xor ecx, ecx
.wse_dlp:
    cmp ecx, 128
    jae .wse_dclr
    mov edx, [rax + rcx * 4]
    cmp edx, M5_N_EXPERTS
    jae .wse_dclr
    add edx, ebx
    mov [r14 + r15 * 4], edx
    inc r15d
    inc ecx
    jmp .wse_dlp
.wse_dclr:
    mov dword [rax], 0xFFFFFFFF
    jmp .wse_stage

.wse_pf:
    ; Prefill: scan GTT_WS_PF_HIST[moe_idx * 512 .. +511]
    mov rax, r12
    shl rax, 11
    add rax, [g_gtt]
    add rax, GTT_WS_PF_HIST
    xor ecx, ecx
.wse_plp:
    cmp ecx, M5_N_EXPERTS
    jae .wse_stage
    mov edx, [rax + rcx * 4]
    test edx, edx
    jz .wse_pnxt
    mov dword [rax + rcx * 4], 0
    lea edx, [ebx + ecx]
    mov [r14 + r15 * 4], edx
    inc r15d
.wse_pnxt:
    inc ecx
    jmp .wse_plp

.wse_stage:
    test r15d, r15d
    jz .wse_ret
    lea rdi, [g_ws]
    mov rsi, r14
    mov edx, r15d
    mov ecx, WS_FLAG_ALLOW_DIRECT_GTT
    call ws_prefetch_batch
    test eax, eax
    js .wse_err
    lea rdi, [g_ws]
    mov rsi, r14
    mov edx, r15d
    mov ecx, WS_FLAG_ALLOW_DIRECT_GTT
    xor r8d, r8d
    call ws_wait_batch
    test eax, eax
    js .wse_err
    mov [g_ws_pinned_cnt], r15d
    ; Flag GL2 invalidation before next MoE kernel when SSD filled Pool B MTYPE_NC slots
    mov rax, [g_ws + WsEngine.stats + WsStats.ssd_reads]
    cmp rax, [g_ws_gl2_ssd_seen]
    je .wse_no_inv
    mov [g_ws_gl2_ssd_seen], rax
    mov dword [g_ws_need_gl2_inv], 1
.wse_no_inv:
    sfence
.wse_ret:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.wse_sync_err:
    mov edi, 0xE0000044
    jmp fatal
.wse_err:
    mov edi, 0xE0000045
    jmp fatal

; m5_ws_ensure_layer_experts_poll(edi=moe_idx)
; Zero-drain decode staging: kicks Queue #1 and polls GTT_WS_DEC_LOG[slot][127]
; completion tag while Wave 3 dense projections continue executing on GPU.
m5_ws_ensure_layer_experts_poll:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 8                  ; 16-byte stack alignment

    mov r12d, edi               ; moe_idx
    mov eax, r12d
    cmp eax, [g_m5_cfg + M5Config.n_moe_layers]
    jne .wsp_sl_ok
    add eax, [g_ws_mtp_slot]
.wsp_sl_ok:
    shl rax, 9
    add rax, [g_gtt]
    add rax, GTT_WS_DEC_LOG
    mov r13, rax                ; r13 = log_ptr

    call kfd_mgpu_kick_all

    ; Spin-poll log_ptr[127] for lane-0 completion tag (0x7FFF0000 | u_cnt)
    ; (Matches exact 0x7FFF prefix so bank-3 0xFFFFFFFF write never wakes early.)
    lfence
    mov eax, [r13 + 508]
    and eax, 0xFFFF0000
    cmp eax, 0x7FFF0000
    je .wsp_tag_hit
    call get_ns
    mov rbx, 15000000000
    add rbx, rax
    xor ebp, ebp
.wsp_poll_lp:
    lfence
    mov eax, [r13 + 508]
    and eax, 0xFFFF0000
    cmp eax, 0x7FFF0000
    je .wsp_tag_hit
    pause
    inc ebp
    test ebp, 4095
    jnz .wsp_poll_lp
    call get_ns
    cmp rax, rbx
    jb .wsp_poll_lp
    mov edi, 0xE0000044
    jmp fatal

.wsp_tag_hit:
    lfence
    ; Unpin prior layer's experts (Wave 3 barrier guarantees prior layer retired)
    mov edx, [g_ws_pinned_cnt]
    test edx, edx
    jz .wsp_collect
    lea rdi, [g_ws]
    lea rsi, [g_ws_pinned_ids]
    call ws_unpin_batch
    mov dword [g_ws_pinned_cnt], 0

.wsp_collect:
    lea r14, [g_ws_pinned_ids]
    xor r15d, r15d              ; cnt = 0
    mov ebx, r12d
    shl ebx, 9                  ; base_rec = moe_idx * 512
    xor ecx, ecx
.wsp_dlp:
    cmp ecx, 127
    jae .wsp_dclr
    mov edx, [r13 + rcx * 4]
    cmp edx, M5_N_EXPERTS
    jae .wsp_dclr
    add edx, ebx
    mov [r14 + r15 * 4], edx
    inc r15d
    inc ecx
    jmp .wsp_dlp
.wsp_dclr:
    mov dword [r13], 0xFFFFFFFF
    mov dword [r13 + 508], 0

    ; Record up to 16 active rec_ids for next-step L+1 H2D lookahead
    cmp r12d, M5_MAX_MOE_TOTAL
    jae .wsp_stage
    mov eax, r15d
    cmp eax, 16
    jbe .wsp_sv_cnt
    mov eax, 16
.wsp_sv_cnt:
    lea r8, [g_ws_prev_dec_cnt]
    mov [r8 + r12 * 4], eax
    mov r9, r12
    shl r9, 6                   ; moe_idx * 16 * 4
    lea r8, [g_ws_prev_dec_ids]
    add r8, r9
    xor ecx, ecx
.wsp_sv_lp:
    cmp ecx, eax
    jae .wsp_stage
    mov edx, [r14 + rcx * 4]
    mov [r8 + rcx * 4], edx
    inc ecx
    jmp .wsp_sv_lp

.wsp_stage:
    test r15d, r15d
    jz .wsp_ret
    lea rdi, [g_ws]
    mov rsi, r14
    mov edx, r15d
    mov ecx, WS_FLAG_ALLOW_DIRECT_GTT
    call ws_prefetch_batch
    test eax, eax
    js .wsp_err
    lea rdi, [g_ws]
    mov rsi, r14
    mov edx, r15d
    mov ecx, WS_FLAG_ALLOW_DIRECT_GTT
    xor r8d, r8d
    call ws_wait_batch
    test eax, eax
    js .wsp_err
    mov [g_ws_pinned_cnt], r15d

    mov rax, [g_ws + WsEngine.stats + WsStats.ssd_reads]
    cmp rax, [g_ws_gl2_ssd_seen]
    je .wsp_lookahead
    mov [g_ws_gl2_ssd_seen], rax
    mov dword [g_ws_need_gl2_inv], 1

.wsp_lookahead:
    ; Discrete 2-hop: speculatively H2D-promote warm Pool B experts of next MoE layer
    cmp dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_SSD_TO_RAM_TO_VRAM
    jne .wsp_sf
    lea eax, [r12d + 1]
    cmp eax, [g_m5_cfg + M5Config.n_moe_layers]
    jae .wsp_sf
    lea r8, [g_ws_prev_dec_cnt]
    mov edx, [r8 + rax * 4]
    test edx, edx
    jz .wsp_sf
    shl rax, 6
    lea rsi, [g_ws_prev_dec_ids]
    add rsi, rax
    lea rdi, [g_ws]
    call ws_prefetch_h2d_only

.wsp_sf:
    sfence
.wsp_ret:
    add rsp, 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
.wsp_err:
    mov edi, 0xE0000045
    jmp fatal

; m5_ws_lm_stage_chunk(edi=moe_idx)
; Layer-Major prefill incremental staging: stages and pins only experts not yet
; pinned for the current layer; skips GPU sync once all 512 experts are resident.
m5_ws_lm_stage_chunk:
    push rbx
    push r12
    push r13
    push r14
    push r15

    ; Fast path: all 512 experts of this layer already pinned & resident
    cmp dword [g_ws_pinned_cnt], M5_N_EXPERTS
    jae .lms_ret

    mov r12d, edi               ; moe_idx
    call sync_and_reset_ka
    lfence

    mov r13, r12
    shl r13, 11                 ; moe_idx * 2048
    add r13, [g_gtt]
    add r13, GTT_WS_PF_HIST
    lea r14, [g_ws_lm_new_ids]
    xor r15d, r15d              ; new_cnt = 0
    mov ebx, r12d
    shl ebx, 9                  ; base_rec = moe_idx * 512
    lea r8, [g_ws_lm_seen]
    lea r9, [g_ws_pinned_ids]
    mov r10d, [g_ws_pinned_cnt]
    lea r11, [g_ws_lm_counts]
    xor ecx, ecx
.lms_scan:
    cmp ecx, M5_N_EXPERTS
    jae .lms_stage
    mov edx, [r13 + rcx * 4]
    test edx, edx
    jz .lms_nxt
    add [r11 + rcx * 4], edx
    mov dword [r13 + rcx * 4], 0
    cmp byte [r8 + rcx], 0
    jne .lms_nxt
    mov byte [r8 + rcx], 1
    lea eax, [ebx + ecx]
    mov [r14 + r15 * 4], eax
    inc r15d
    mov [r9 + r10 * 4], eax
    inc r10d
.lms_nxt:
    inc ecx
    jmp .lms_scan

.lms_stage:
    mov [g_ws_pinned_cnt], r10d
    test r15d, r15d
    jz .lms_ret
    lea rdi, [g_ws]
    mov rsi, r14
    mov edx, r15d
    mov ecx, [g_lm_ws_flags]
    call ws_prefetch_batch
    test eax, eax
    js .lms_err
    lea rdi, [g_ws]
    mov rsi, r14
    mov edx, r15d
    mov ecx, [g_lm_ws_flags]
    xor r8d, r8d
    call ws_wait_batch
    test eax, eax
    js .lms_err
    mov rax, [g_ws + WsEngine.stats + WsStats.ssd_reads]
    cmp rax, [g_ws_gl2_ssd_seen]
    je .lms_sf
    mov [g_ws_gl2_ssd_seen], rax
    mov dword [g_ws_need_gl2_inv], 1
.lms_sf:
    sfence
.lms_ret:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.lms_err:
    mov edi, 0xE0000045
    jmp fatal

; m5_ws_lm_touch_hubs(edi=moe_idx)
; Promotes Layer L's top per-layer hot hub experts (count >= 2) into the SLRU
; protected segment (75% pool budget / n_moe_layers) with zero SSD/H2D traffic
; so all layers retain hot hub experts across prefill into decode.
m5_ws_lm_touch_hubs:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 256                ; hist[64] u32 (5 pushes=40B + 256B + 8B ret = 304B = 16B aligned)

    mov r12d, edi               ; moe_idx
    ; Budget = (active_pool_slots * 3 / 4) / n_moe_layers (Pool A if FORCE_VRAM, else Pool B)
    mov eax, [g_m5_cfg + M5Config.ws_n_host_slots]
    cmp dword [g_lm_ws_flags], WS_FLAG_FORCE_VRAM
    jne .lmh_pool_ok
    mov eax, [g_ws_pool_a_slots]
.lmh_pool_ok:
    lea eax, [eax + eax * 2]
    shr eax, 2                  ; 75% protected cap
    xor edx, edx
    mov ecx, [g_m5_cfg + M5Config.n_moe_layers]
    test ecx, ecx
    jz .lmh_ret
    div ecx                     ; eax = per_layer_prot
    cmp eax, 256
    jbe .lmh_cap_ok
    mov eax, 256
.lmh_cap_ok:
    test eax, eax
    jz .lmh_ret
    mov r13d, eax               ; budget

    ; Zero hist[0..63]
    mov rdi, rsp
    xor eax, eax
    mov ecx, 32
    rep stosq

    ; Build 64-bin activation histogram over experts resident in current layer
    lea r8, [g_ws_lm_counts]
    lea r9, [g_ws_lm_seen]
    xor ecx, ecx
.lmh_hb:
    cmp ecx, M5_N_EXPERTS
    jae .lmh_thresh
    cmp byte [r9 + rcx], 0
    je .lmh_hb_nx
    mov eax, [r8 + rcx * 4]
    cmp eax, 2
    jb .lmh_hb_nx
    cmp eax, 63
    jbe .lmh_hb_bin
    mov eax, 63
.lmh_hb_bin:
    inc dword [rsp + rax * 4]
.lmh_hb_nx:
    inc ecx
    jmp .lmh_hb

.lmh_thresh:
    ; Walk bins 63 down to 2 to pick cutoff threshold where cum_cnt <= budget
    xor r14d, r14d              ; cum = 0
    mov ebx, 63                 ; thresh = 63..2
.lmh_th_lp:
    cmp ebx, 2
    jb .lmh_th_done
    mov eax, [rsp + rbx * 4]
    add r14d, eax
    cmp r14d, r13d
    jae .lmh_th_done
    dec ebx
    jmp .lmh_th_lp
.lmh_th_done:
    cmp ebx, 2
    jae .lmh_collect
    mov ebx, 2

.lmh_collect:
    ; Collect up to r13d experts with count >= ebx into g_ws_lm_new_ids
    lea r14, [g_ws_lm_new_ids]
    xor r15d, r15d              ; n_hub = 0
    mov r10d, r12d
    shl r10d, 9                 ; base_rec = moe_idx * 512
    xor ecx, ecx
.lmh_col_lp:
    cmp ecx, M5_N_EXPERTS
    jae .lmh_touch
    cmp r15d, r13d
    jae .lmh_touch
    cmp byte [r9 + rcx], 0
    je .lmh_col_nx
    mov eax, [r8 + rcx * 4]
    cmp eax, ebx
    jb .lmh_col_nx
    lea edx, [r10d + ecx]
    mov [r14 + r15 * 4], edx
    inc r15d
.lmh_col_nx:
    inc ecx
    jmp .lmh_col_lp

.lmh_touch:
    test r15d, r15d
    jz .lmh_ret
    ; Touch SLRU protected segment with zero SSD/H2D I/O (all records are already READY)
    lea rdi, [g_ws]
    mov rsi, r14
    mov edx, r15d
    mov ecx, (WS_FLAG_ALLOW_DIRECT_GTT | WS_FLAG_NO_PROMOTE)
    call ws_prefetch_batch
    test eax, eax
    js .lmh_ret
    lea rdi, [g_ws]
    mov rsi, r14
    mov edx, r15d
    call ws_unpin_batch

.lmh_ret:
    add rsp, 256
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; m5_ws_step_decode(): called while Queue #1 is IDLE right after sync_and_reset_ka.
; Reads GTT_WS_DEC_LOG, retires prior Queue #2 H2D promotions, touches LRU/SLRU,
; and launches async Queue #2 H2D promotions for hot Pool B misses.
m5_ws_step_decode:
    push rbx
    push r12
    push r13
    push r14
    push r15

    cmp dword [g_ws_inited], 0
    je .wsd_ret
    lfence

    ; Unpin any pinned SSD-mode layer records now that Queue #1 is idle
    mov edx, [g_ws_pinned_cnt]
    test edx, edx
    jz .wsd_chk_uni
    lea rdi, [g_ws]
    lea rsi, [g_ws_pinned_ids]
    call ws_unpin_batch
    mov dword [g_ws_pinned_cnt], 0
.wsd_chk_uni:
    cmp dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_SSD_TO_UNIFIED
    je .wsd_ret

.wsd_scan:
    mov r12, [g_gtt]
    add r12, GTT_WS_DEC_LOG
    lea r13, [g_ws_batch_ids]
    xor r14d, r14d              ; cnt = 0
    xor ebx, ebx                ; slot = 0 .. n_moe_layers+2
.wsd_slot:
    mov eax, [g_m5_cfg + M5Config.n_moe_layers]
    add eax, 3
    cmp ebx, eax
    jae .wsd_submit
    mov rax, rbx
    shl rax, 9                  ; slot * 512
    lea r15, [r12 + rax]
    mov eax, [r15]
    cmp eax, M5_N_EXPERTS
    jae .wsd_next_slot          ; empty slot (0xFFFFFFFF)
    mov ecx, ebx
    mov edx, [g_m5_cfg + M5Config.n_moe_layers]
    cmp ecx, edx
    jbe .wsd_m_ok
    mov ecx, edx                ; MTP draft slots -> moe_idx = n_moe_layers
.wsd_m_ok:
    shl ecx, 9                  ; moe_idx * 512
    xor edx, edx                ; j = 0..127
.wsd_j:
    cmp edx, 128
    jae .wsd_clr
    mov eax, [r15 + rdx * 4]
    cmp eax, M5_N_EXPERTS
    jae .wsd_clr
    add eax, ecx                ; rec_id = moe_idx * 512 + e
    mov [r13 + r14 * 4], eax
    inc r14d
    inc edx
    jmp .wsd_j
.wsd_clr:
    mov dword [r15], 0xFFFFFFFF
.wsd_next_slot:
    inc ebx
    jmp .wsd_slot

.wsd_submit:
    test r14d, r14d
    jz .wsd_poll_only
    lea rdi, [g_ws]
    mov rsi, r13
    mov edx, r14d
    mov ecx, WS_FLAG_ALLOW_DIRECT_GTT
    call ws_prefetch_batch
    lea rdi, [g_ws]
    mov rsi, r13
    mov edx, r14d
    call ws_unpin_batch
    sfence
    jmp .wsd_ret

.wsd_poll_only:
    lea rdi, [g_ws]
    call ws_poll
    sfence

.wsd_ret:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; m5_ws_step_prefill(edi=M): called while Queue #1 is IDLE after each prefill chunk.
; Touches Pool A MRU for hot experts (count >= max(2, M>>7)) and promotes up to
; 32 hottest Pool B hub misses per layer asynchronously on Queue #2 (cap 896).
m5_ws_step_prefill:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 264                ; [rsp+0..127]=best_c[32], [rsp+128..255]=best_id[32] (16B aligned)

    cmp dword [g_ws_inited], 0
    je .wsp_ret
    lfence

    mov r12d, edi
    shr r12d, 7                 ; hot_thresh = max(2, M / 128)
    cmp r12d, 2
    jae .wsp_th_ok
    mov r12d, 2
.wsp_th_ok:
    mov edx, [g_ws_pinned_cnt]
    test edx, edx
    jz .wsp_chk_uni
    lea rdi, [g_ws]
    lea rsi, [g_ws_pinned_ids]
    call ws_unpin_batch
    mov dword [g_ws_pinned_cnt], 0
.wsp_chk_uni:
    cmp dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_SSD_TO_UNIFIED
    je .wsp_ret
.wsp_go:

    lea rdi, [g_ws]
    call ws_poll

    mov r13, [g_gtt]
    add r13, GTT_WS_PF_HIST
    xor r14d, r14d              ; vram_cnt = 0
    xor r15d, r15d              ; prom_cnt = 0
    xor ebx, ebx                ; moe_idx = 0 .. n_moe_total-1
.wsp_moe:
    cmp ebx, [g_m5_cfg + M5Config.n_moe_total]
    jae .wsp_apply

    ; Clear top-32 hottest Pool B misses for this layer
    mov rdi, rsp
    xor eax, eax
    mov ecx, 16
    rep stosq
    mov rax, 0xFFFFFFFFFFFFFFFF
    mov ecx, 16
    rep stosq

    mov ebp, ebx
    shl ebp, 9                  ; base_rec = moe_idx * 512
    xor ecx, ecx                ; e = 0..511
.wsp_e:
    cmp ecx, M5_N_EXPERTS
    jae .wsp_moe_collect
    lea eax, [ebp + ecx]        ; rec_id
    mov edx, [r13 + rax * 4]    ; count
    mov dword [r13 + rax * 4], 0
    cmp edx, r12d
    jb .wsp_e_next

    mov r8, [g_ws + WsEngine.recs]
    mov r9, rax
    shl r9, 5
    cmp dword [r8 + r9 + WsRecState.vram_slot], WS_NONE
    je .wsp_miss
    ; Hot Pool A hit: record for MRU touch (no promotion)
    lea r10, [g_ws_batch_ids]
    mov [r10 + r14 * 4], eax
    inc r14d
    jmp .wsp_e_next

.wsp_miss:
    ; Keep top-32 highest-count Pool B misses for this layer
    mov r8d, [rsp + 0]
    xor r9d, r9d                ; min_idx = 0
    mov r10d, 1
.wsp_fmin:
    mov r11d, [rsp + r10 * 4]
    cmp r11d, r8d
    jae .wsp_fmin_nx
    mov r8d, r11d
    mov r9d, r10d
.wsp_fmin_nx:
    inc r10d
    cmp r10d, 32
    jb .wsp_fmin
    cmp edx, r8d
    jbe .wsp_e_next
    mov [rsp + r9 * 4], edx
    mov [rsp + 128 + r9 * 4], eax

.wsp_e_next:
    inc ecx
    jmp .wsp_e

.wsp_moe_collect:
    ; Append up to 32 hottest misses of this layer to g_ws_prom_ids (cap 896)
    xor ecx, ecx
.wsp_mc_lp:
    cmp ecx, 32
    jae .wsp_moe_next
    mov eax, [rsp + 128 + rcx * 4]
    cmp eax, [g_m5_cfg + M5Config.ws_n_records]
    jae .wsp_mc_nx
    cmp r15d, 896
    jae .wsp_mc_nx
    ; Ensure prefill hub expert meets promote_thresh on this batch
    mov r8, [g_ws + WsEngine.recs]
    mov r9, rax
    shl r9, 5
    mov edx, [g_ws + WsEngine.promote_thresh]
    test edx, edx
    jz .wsp_mc_add
    dec edx
    cmp [r8 + r9 + WsRecState.hits], edx
    jae .wsp_mc_add
    mov [r8 + r9 + WsRecState.hits], edx
.wsp_mc_add:
    lea r10, [g_ws_prom_ids]
    mov [r10 + r15 * 4], eax
    inc r15d
.wsp_mc_nx:
    inc ecx
    jmp .wsp_mc_lp

.wsp_moe_next:
    inc ebx
    jmp .wsp_moe

.wsp_apply:
    test r14d, r14d
    jz .wsp_do_prom
    lea rdi, [g_ws]
    lea rsi, [g_ws_batch_ids]
    mov edx, r14d
    mov ecx, (WS_FLAG_NO_PROMOTE | WS_FLAG_ALLOW_DIRECT_GTT)
    call ws_prefetch_batch
    lea rdi, [g_ws]
    lea rsi, [g_ws_batch_ids]
    mov edx, r14d
    call ws_unpin_batch
.wsp_do_prom:
    test r15d, r15d
    jz .wsp_sfence
    lea rdi, [g_ws]
    lea rsi, [g_ws_prom_ids]
    mov edx, r15d
    mov ecx, WS_FLAG_ALLOW_DIRECT_GTT
    call ws_prefetch_batch
    lea rdi, [g_ws]
    lea rsi, [g_ws_prom_ids]
    mov edx, r15d
    call ws_unpin_batch
.wsp_sfence:
    sfence

.wsp_ret:
    add rsp, 264
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; m5_ws_print_row(rdi=hdr_str, rsi=hits, rdx=misses, rcx=h2d, r8=evict)
m5_ws_print_row:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov rbx, rsi                ; hits
    mov r12, rdx                ; misses
    mov r13, rcx                ; h2d
    mov r14, r8                 ; evict
    call kfd_print_str
    mov rdi, rbx
    call print_u64
    lea rdi, [m_ws_st_m]
    call kfd_print_str
    mov rdi, r12
    call print_u64
    lea rdi, [m_ws_st_p]
    call kfd_print_str
    lea rcx, [rbx + r12]
    test rcx, rcx
    jz .wsr_z
    mov rax, rbx
    imul rax, rax, 10000
    xor edx, edx
    div rcx
    mov rdi, rax
    call print_fixed2
    jmp .wsr_h2d
.wsr_z:
    xor edi, edi
    call print_fixed2
.wsr_h2d:
    lea rdi, [m_ws_st_h]
    call kfd_print_str
    mov rdi, r13
    call print_u64
    lea rdi, [m_ws_st_e]
    call kfd_print_str
    mov rdi, r14
    call print_u64
    lea rdi, [m_nl]
    call kfd_print_str
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

; m5_ws_print_pb_row(rdi=hdr, rsi=host_hits, rdx=host_misses, rcx=ssd_reads, r8=ssd_bytes, r9=host_evict)
m5_ws_print_pb_row:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 8                  ; 16-byte stack alignment
    mov rbx, rsi                ; host_hits
    mov r12, rdx                ; host_misses
    mov r13, rcx                ; ssd_reads
    mov r14, r8                 ; ssd_bytes
    mov r15, r9                 ; host_evict
    call kfd_print_str
    mov rdi, rbx
    call print_u64
    lea rdi, [m_ws_pb_m]
    call kfd_print_str
    mov rdi, r12
    call print_u64
    lea rdi, [m_ws_st_p]
    call kfd_print_str
    lea rcx, [rbx + r12]
    test rcx, rcx
    jz .wspb_z
    mov rax, rbx
    imul rax, rax, 10000
    xor edx, edx
    div rcx
    mov rdi, rax
    call print_fixed2
    jmp .wspb_rd
.wspb_z:
    xor edi, edi
    call print_fixed2
.wspb_rd:
    lea rdi, [m_ws_pb_r]
    call kfd_print_str
    mov rdi, r13
    call print_u64
    lea rdi, [m_ws_pb_mb]
    call kfd_print_str
    mov rdi, r14
    shr rdi, 20
    call print_u64
    lea rdi, [m_ws_pb_e]
    call kfd_print_str
    mov rdi, r15
    call print_u64
    lea rdi, [m_ws_pb_u]
    call kfd_print_str
    mov rdi, [g_ws_stats_cur + WsStats.uring_active]
    call print_u64
    lea rdi, [m_nl]
    call kfd_print_str
    add rsp, 8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; m5_ws_print_stats(): prints decode-window and total Pool A/B streaming stats.
m5_ws_print_stats:
    push rbx
    cmp dword [g_ws_inited], 0
    je .wsps_done
    lea rdi, [g_ws]
    lea rsi, [g_ws_stats_cur]
    call ws_get_stats

    cmp dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_SSD_TO_UNIFIED
    je .wsps_uni

    ; Pool A decode-only delta
    lea rdi, [m_ws_dec_hdr]
    mov rsi, [g_ws_stats_cur + WsStats.vram_hits]
    sub rsi, [g_ws_stats_pref + WsStats.vram_hits]
    mov rdx, [g_ws_stats_cur + WsStats.vram_misses]
    sub rdx, [g_ws_stats_pref + WsStats.vram_misses]
    mov rcx, [g_ws_stats_cur + WsStats.h2d_copies]
    sub rcx, [g_ws_stats_pref + WsStats.h2d_copies]
    mov r8,  [g_ws_stats_cur + WsStats.vram_evictions]
    sub r8,  [g_ws_stats_pref + WsStats.vram_evictions]
    call m5_ws_print_row

    ; Pool A total
    lea rdi, [m_ws_tot_hdr]
    mov rsi, [g_ws_stats_cur + WsStats.vram_hits]
    mov rdx, [g_ws_stats_cur + WsStats.vram_misses]
    mov rcx, [g_ws_stats_cur + WsStats.h2d_copies]
    mov r8,  [g_ws_stats_cur + WsStats.vram_evictions]
    call m5_ws_print_row

    ; In 2-hop SSD mode, also print Pool B (RAM + SSD) decode and total stats
    cmp dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_SSD_TO_RAM_TO_VRAM
    jne .wsps_done

    lea rdi, [m_ws_pb_dec_h]
    mov rsi, [g_ws_stats_cur + WsStats.host_hits]
    sub rsi, [g_ws_stats_pref + WsStats.host_hits]
    mov rdx, [g_ws_stats_cur + WsStats.host_misses]
    sub rdx, [g_ws_stats_pref + WsStats.host_misses]
    mov rcx, [g_ws_stats_cur + WsStats.ssd_reads]
    sub rcx, [g_ws_stats_pref + WsStats.ssd_reads]
    mov r8,  [g_ws_stats_cur + WsStats.ssd_bytes]
    sub r8,  [g_ws_stats_pref + WsStats.ssd_bytes]
    mov r9,  [g_ws_stats_cur + WsStats.host_evictions]
    sub r9,  [g_ws_stats_pref + WsStats.host_evictions]
    call m5_ws_print_pb_row

    lea rdi, [m_ws_pb_tot_h]
    mov rsi, [g_ws_stats_cur + WsStats.host_hits]
    mov rdx, [g_ws_stats_cur + WsStats.host_misses]
    mov rcx, [g_ws_stats_cur + WsStats.ssd_reads]
    mov r8,  [g_ws_stats_cur + WsStats.ssd_bytes]
    mov r9,  [g_ws_stats_cur + WsStats.host_evictions]
    call m5_ws_print_pb_row
    jmp .wsps_done

.wsps_uni:
    ; Unified RAM Pool B decode-only delta
    lea rdi, [m_ws_u_dec_h]
    mov rsi, [g_ws_stats_cur + WsStats.host_hits]
    sub rsi, [g_ws_stats_pref + WsStats.host_hits]
    mov rdx, [g_ws_stats_cur + WsStats.host_misses]
    sub rdx, [g_ws_stats_pref + WsStats.host_misses]
    mov rcx, [g_ws_stats_cur + WsStats.ssd_reads]
    sub rcx, [g_ws_stats_pref + WsStats.ssd_reads]
    mov r8,  [g_ws_stats_cur + WsStats.ssd_bytes]
    sub r8,  [g_ws_stats_pref + WsStats.ssd_bytes]
    mov r9,  [g_ws_stats_cur + WsStats.host_evictions]
    sub r9,  [g_ws_stats_pref + WsStats.host_evictions]
    call m5_ws_print_pb_row

    ; Unified RAM Pool B total
    lea rdi, [m_ws_u_tot_h]
    mov rsi, [g_ws_stats_cur + WsStats.host_hits]
    mov rdx, [g_ws_stats_cur + WsStats.host_misses]
    mov rcx, [g_ws_stats_cur + WsStats.ssd_reads]
    mov r8,  [g_ws_stats_cur + WsStats.ssd_bytes]
    mov r9,  [g_ws_stats_cur + WsStats.host_evictions]
    call m5_ws_print_pb_row
.wsps_done:
    pop rbx
    ret

; m5_ws_fini(): drain Queue #2 (if active) and tear down weight_stream BEFORE kfd_mgpu_fini.
m5_ws_fini:
    push rbx
    cmp dword [g_ws_inited], 0
    je .wsf_done
    cmp dword [g_m5_cfg + M5Config.ws_mode], WS_MODE_SSD_TO_UNIFIED
    je .wsf_no_copy
    lea rdi, [g_ws_copy]
    call ws_kfd_copy_fini
.wsf_no_copy:
    lea rdi, [g_ws]
    call ws_destroy
    mov rdi, [g_ws_meta_ptr]
    test rdi, rdi
    jz .wsf_clr
    mov rsi, [g_ws_meta_sz]
    mov eax, SYS_munmap
    syscall
    mov qword [g_ws_meta_ptr], 0
.wsf_clr:
    mov dword [g_ws_inited], 0
.wsf_done:
    pop rbx
    ret

; ----------------------------------------------------------------------------
; Entry Point: CLI parse, GPU/VRAM/GTT init, model load, prefill, decode
; ----------------------------------------------------------------------------
_start:
    ; Set defaults
    lea rax, [def_model_dir]
    mov [g_model_dir], rax
    lea rax, [def_dump_out]
    mov [g_dump_out], rax
    mov qword [g_ids_file], 0
    mov dword [g_opt_tp], 0
    mov dword [g_max_new], 64
    mov dword [g_no_mtp], 0
    mov dword [g_seq_prefill], 0
    mov dword [g_dump_layer], -1
    mov dword [g_samp_temp], 0
    mov eax, 0x3F800000         ; 1.0f
    mov [g_samp_top_p], eax
    mov dword [g_samp_top_k], 0
    mov dword [g_samp_min_p], 0
    mov qword [g_samp_seed], 42
    mov dword [g_samp_active], 0
    mov dword [g_pf_chunk], M5_PF_MAX_M
    mov dword [g_max_seq], M5_MAX_SEQ
    mov dword [g_max_seq_explicit], 0
    mov dword [g_ws_no_stream], 0
    mov dword [g_ws_vram_gb_opt], 0
    mov dword [g_ws_ram_gb_opt], 0
    mov dword [g_ws_mode_opt], 0
    mov dword [g_ws_odirect_opt], 0
    mov dword [g_ws_promote_thresh], 1
    mov dword [g_ws_promote_explicit], 0
    mov dword [g_ws_inited], 0
    mov dword [g_ws_mtp_slot], 0
    mov dword [g_ws_need_gl2_inv], 0
    mov dword [g_no_layer_major], 0
    mov dword [g_lm_pf_active], 0
    mov dword [g_ws_lm_pref_cnt], 0
    mov dword [g_ws_lm_pref_moe], -1
    mov qword [g_ws_gl2_ssd_seen], 0
    mov qword [g_pf_streams_va], 0
    mov qword [g_lm_streams_va], 0
    mov qword [g_lm_streams_bytes], 0
%ifdef SERVE_STDIN
    mov dword [g_serve], 1
%else
    mov dword [g_serve], 0
%endif

    ; Parse argc/argv from initial stack: [rsp]=argc, [rsp+8]=argv[0], ...
    mov r12, [rsp]              ; argc
    lea r13, [rsp + 8]          ; argv
    ; Scan envp ([rsp + (argc+2)*8]) for PLASM_MODEL_DIR= and PLASM_MAX_SEQ= overrides
    lea r15, [r13 + r12 * 8 + 8]
.env_lp:
    mov rbx, [r15]
    test rbx, rbx
    jz .env_done
    lea rsi, [env_model_pfx]
    mov rdi, rbx
.env_cmp:
    mov al, [rsi]
    test al, al
    jz .env_hit_model
    cmp al, [rdi]
    jne .env_chk_maxseq
    inc rsi
    inc rdi
    jmp .env_cmp
.env_hit_model:
    cmp byte [rdi], 0
    je .env_next
    mov [g_model_dir], rdi
    jmp .env_next
.env_chk_maxseq:
    lea rsi, [env_maxseq_pfx]
    mov rdi, rbx
.env_ms_cmp:
    mov al, [rsi]
    test al, al
    jz .env_hit_maxseq
    cmp al, [rdi]
    jne .env_next
    inc rsi
    inc rdi
    jmp .env_ms_cmp
.env_hit_maxseq:
    movzx eax, byte [rdi]
    sub eax, '0'
    cmp eax, 9
    ja .env_next
    call parse_i64
    cmp rax, 4096
    jge .env_ms_lo_ok
    mov rax, 4096
.env_ms_lo_ok:
    cmp rax, M5_MAX_SEQ_LIMIT
    jle .env_ms_hi_ok
    mov rax, M5_MAX_SEQ_LIMIT
.env_ms_hi_ok:
    add eax, 255
    and eax, ~255
    cmp eax, M5_MAX_SEQ_LIMIT
    jbe .env_ms_store
    mov eax, M5_MAX_SEQ_LIMIT
.env_ms_store:
    mov [g_max_seq], eax
    mov dword [g_max_seq_explicit], 1
.env_next:
    add r15, 8
    jmp .env_lp
.env_done:

    mov r14, 1                  ; i = 1
.arg_lp:
    cmp r14, r12
    jae .args_done
    mov rbx, [r13 + r14 * 8]

    mov rdi, rbx
    lea rsi, [opt_model]
    call str_eq
    test eax, eax
    jz .chk_tp
    inc r14
    cmp r14, r12
    jae .args_done
    mov rax, [r13 + r14 * 8]
    mov [g_model_dir], rax
    jmp .arg_next

.chk_tp:
    mov rdi, rbx
    lea rsi, [opt_tp]
    call str_eq
    test eax, eax
    jz .chk_ids
    inc r14
    cmp r14, r12
    jae .args_done
    mov rdi, [r13 + r14 * 8]
    call parse_i64
    mov [g_opt_tp], eax
    jmp .arg_next

.chk_ids:
    mov rdi, rbx
    lea rsi, [opt_ids_file]
    call str_eq
    test eax, eax
    jz .chk_maxnew
    inc r14
    cmp r14, r12
    jae .args_done
    mov rax, [r13 + r14 * 8]
    mov [g_ids_file], rax
    jmp .arg_next

.chk_maxnew:
    mov rdi, rbx
    lea rsi, [opt_max_new]
    call str_eq
    test eax, eax
    jz .chk_nomtp
    inc r14
    cmp r14, r12
    jae .args_done
    mov rdi, [r13 + r14 * 8]
    call parse_i64
    mov [g_max_new], eax
    jmp .arg_next

.chk_nomtp:
    mov rdi, rbx
    lea rsi, [opt_no_mtp]
    call str_eq
    test eax, eax
    jz .chk_seqp
    mov dword [g_no_mtp], 1
    jmp .arg_next

.chk_seqp:
    mov rdi, rbx
    lea rsi, [opt_seq_pref]
    call str_eq
    test eax, eax
    jz .chk_dl
    mov dword [g_seq_prefill], 1
    jmp .arg_next

.chk_dl:
    mov rdi, rbx
    lea rsi, [opt_dump_layer]
    call str_eq
    test eax, eax
    jz .chk_do
    inc r14
    cmp r14, r12
    jae .args_done
    mov rdi, [r13 + r14 * 8]
    call parse_i64
    mov [g_dump_layer], eax
    jmp .arg_next

.chk_do:
    mov rdi, rbx
    lea rsi, [opt_dump_out]
    call str_eq
    test eax, eax
    jz .chk_prof
    inc r14
    cmp r14, r12
    jae .args_done
    mov rax, [r13 + r14 * 8]
    mov [g_dump_out], rax
    jmp .arg_next

.chk_prof:
    mov rdi, rbx
    lea rsi, [opt_profile]
    call str_eq
    test eax, eax
    jz .chk_exlmh
    mov dword [g_profile], 1
    jmp .arg_next

.chk_exlmh:
    mov rdi, rbx
    lea rsi, [opt_exact_lmh]
    call str_eq
    test eax, eax
    jz .chk_arfp16
    mov dword [g_exact_lmhead], 1
    jmp .arg_next

.chk_arfp16:
    mov rdi, rbx
    lea rsi, [opt_ar_fp16]
    call str_eq
    test eax, eax
    jz .chk_serve
    mov dword [g_ar_fp16], 1
    jmp .arg_next

.chk_serve:
    mov rdi, rbx
    lea rsi, [opt_serve]
    call str_eq
    test eax, eax
    jz .chk_temp
    mov dword [g_serve], 1
    jmp .arg_next

.chk_temp:
    mov rdi, rbx
    lea rsi, [opt_temp]
    call str_eq
    test eax, eax
    jz .chk_topp
    inc r14
    cmp r14, r12
    jae .args_done
    mov rdi, [r13 + r14 * 8]
    call parse_f32
    movss [g_samp_temp], xmm0
    jmp .arg_next

.chk_topp:
    mov rdi, rbx
    lea rsi, [opt_top_p]
    call str_eq
    test eax, eax
    jz .chk_topk
    inc r14
    cmp r14, r12
    jae .args_done
    mov rdi, [r13 + r14 * 8]
    call parse_f32
    movss [g_samp_top_p], xmm0
    jmp .arg_next

.chk_topk:
    mov rdi, rbx
    lea rsi, [opt_top_k]
    call str_eq
    test eax, eax
    jz .chk_minp
    inc r14
    cmp r14, r12
    jae .args_done
    mov rdi, [r13 + r14 * 8]
    call parse_i64
    mov [g_samp_top_k], eax
    jmp .arg_next

.chk_minp:
    mov rdi, rbx
    lea rsi, [opt_min_p]
    call str_eq
    test eax, eax
    jz .chk_seed
    inc r14
    cmp r14, r12
    jae .args_done
    mov rdi, [r13 + r14 * 8]
    call parse_f32
    movss [g_samp_min_p], xmm0
    jmp .arg_next

.chk_seed:
    mov rdi, rbx
    lea rsi, [opt_seed]
    call str_eq
    test eax, eax
    jz .chk_pfchunk
    inc r14
    cmp r14, r12
    jae .args_done
    mov rdi, [r13 + r14 * 8]
    call parse_i64
    mov [g_samp_seed], rax
    jmp .arg_next

.chk_pfchunk:
    mov rdi, rbx
    lea rsi, [opt_pf_chunk]
    call str_eq
    test eax, eax
    jz .chk_maxseq
    inc r14
    cmp r14, r12
    jae .args_done
    mov rdi, [r13 + r14 * 8]
    call parse_i64
    cmp eax, 16
    jge .pfc_lo_ok
    mov eax, 16
.pfc_lo_ok:
    cmp eax, M5_PF_MAX_M
    jle .pfc_hi_ok
    mov eax, M5_PF_MAX_M
.pfc_hi_ok:
    mov [g_pf_chunk], eax
    jmp .arg_next

.chk_maxseq:
    mov rdi, rbx
    lea rsi, [opt_max_seq]
    call str_eq
    test eax, eax
    jz .chk_nostream
    inc r14
    cmp r14, r12
    jae .args_done
    mov rdi, [r13 + r14 * 8]
    call parse_i64
    cmp rax, 4096
    jge .ms_lo_ok
    mov rax, 4096
.ms_lo_ok:
    cmp rax, M5_MAX_SEQ_LIMIT
    jle .ms_hi_ok
    mov rax, M5_MAX_SEQ_LIMIT
.ms_hi_ok:
    add eax, 255
    and eax, ~255
    cmp eax, M5_MAX_SEQ_LIMIT
    jbe .ms_store
    mov eax, M5_MAX_SEQ_LIMIT
.ms_store:
    mov [g_max_seq], eax
    mov dword [g_max_seq_explicit], 1
    jmp .arg_next

.chk_nostream:
    mov rdi, rbx
    lea rsi, [opt_no_stream]
    call str_eq
    test eax, eax
    jz .chk_wsvram
    mov dword [g_ws_no_stream], 1
    jmp .arg_next

.chk_wsvram:
    mov rdi, rbx
    lea rsi, [opt_ws_vram_gb]
    call str_eq
    test eax, eax
    jz .chk_wsram
    inc r14
    cmp r14, r12
    jae .args_done
    mov rdi, [r13 + r14 * 8]
    call parse_i64
    cmp rax, 1
    jge .wsv_lo_ok
    mov eax, 1
.wsv_lo_ok:
    cmp rax, 1024
    jle .wsv_hi_ok
    mov eax, 1024
.wsv_hi_ok:
    mov [g_ws_vram_gb_opt], eax
    jmp .arg_next

.chk_wsram:
    mov rdi, rbx
    lea rsi, [opt_ws_ram_gb]
    call str_eq
    test eax, eax
    jz .chk_wsmode
    inc r14
    cmp r14, r12
    jae .args_done
    mov rdi, [r13 + r14 * 8]
    call parse_i64
    cmp rax, 1
    jge .wsr_lo_ok
    mov eax, 1
.wsr_lo_ok:
    cmp rax, 1024
    jle .wsr_hi_ok
    mov eax, 1024
.wsr_hi_ok:
    mov [g_ws_ram_gb_opt], eax
    jmp .arg_next

.chk_wsmode:
    mov rdi, rbx
    lea rsi, [opt_ws_mode]
    call str_eq
    test eax, eax
    jz .chk_wsodir
    inc r14
    cmp r14, r12
    jae .args_done
    mov rbx, [r13 + r14 * 8]
    mov rdi, rbx
    lea rsi, [s_ws_m_ram]
    call str_eq
    test eax, eax
    jz .wsm_chk_ssd
    mov dword [g_ws_mode_opt], WS_MODE_RAM_TO_VRAM
    jmp .arg_next
.wsm_chk_ssd:
    mov rdi, rbx
    lea rsi, [s_ws_m_ssd]
    call str_eq
    test eax, eax
    jz .wsm_chk_uni
    mov dword [g_ws_mode_opt], WS_MODE_SSD_TO_RAM_TO_VRAM
    jmp .arg_next
.wsm_chk_uni:
    mov rdi, rbx
    lea rsi, [s_ws_m_uni]
    call str_eq
    test eax, eax
    jz .arg_next
    mov dword [g_ws_mode_opt], WS_MODE_SSD_TO_UNIFIED
    jmp .arg_next

.chk_wsodir:
    mov rdi, rbx
    lea rsi, [opt_ws_odirect]
    call str_eq
    test eax, eax
    jz .chk_wsprom
    mov dword [g_ws_odirect_opt], 1
    jmp .arg_next

.chk_wsprom:
    mov rdi, rbx
    lea rsi, [opt_ws_promote]
    call str_eq
    test eax, eax
    jz .chk_nolm
    inc r14
    cmp r14, r12
    jae .args_done
    mov rdi, [r13 + r14 * 8]
    call parse_i64
    cmp rax, 1
    jge .wsp_lo_ok
    mov eax, 1
.wsp_lo_ok:
    cmp rax, 1000000
    jle .wsp_hi_ok
    mov eax, 1000000
.wsp_hi_ok:
    mov [g_ws_promote_thresh], eax
    mov dword [g_ws_promote_explicit], 1
    jmp .arg_next

.chk_nolm:
    mov rdi, rbx
    lea rsi, [opt_no_lm]
    call str_eq
    test eax, eax
    jz .arg_next
    mov dword [g_no_layer_major], 1

.arg_next:
    inc r14
    jmp .arg_lp
.args_done:
    ; Probe params.json into g_m5_cfg (detects STQ vs EXL3, Nano vs Flash)
    mov rdi, [g_model_dir]
    call m5_probe_config
    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    je .cfg_pf_ok
    mov eax, 512
    mov edx, 384
    cmp dword [g_m5_cfg + M5Config.dim], M5_DIM
    cmova eax, edx
    cmp [g_pf_chunk], eax
    jbe .cfg_pf_ok
    mov [g_pf_chunk], eax
.cfg_pf_ok:
    ; Initialize CLI sampling state (if temp > 0.0f)
    xorps xmm0, xmm0
    movss xmm1, [g_samp_temp]
    ucomiss xmm1, xmm0
    jbe .cli_greedy
    jp .cli_greedy
    mov dword [g_samp_active], 1
    mov rax, [g_samp_seed]
    mov [g_rng_state], rax
.cli_greedy:
    mov eax, [g_no_mtp]
    or eax, [g_samp_active]
    mov [g_req_no_mtp], eax

    ; Skip CLI prompt file load in persistent --serve mode
    cmp dword [g_serve], 0
    jne .ids_ok

    ; Load prompt token IDs (binary u32-LE file or default)
    mov rsi, [g_ids_file]
    test rsi, rsi
    jz .use_def_ids
    mov edi, AT_FDCWD
    mov edx, O_RDONLY
    xor r10d, r10d
    mov eax, SYS_openat
    syscall
    test rax, rax
    js .ids_err
    mov r12, rax
    lea r14, [g_prompt_ids]
    xor r15d, r15d              ; total bytes read
.ids_rd_lp:
    mov edx, (MAX_PROMPT_TOKS * 4)
    sub edx, r15d
    jle .ids_rd_chk_eof
    mov edi, r12d
    lea rsi, [r14 + r15]
    mov eax, SYS_read
    syscall
    cmp rax, -4                 ; EINTR
    je .ids_rd_lp
    test rax, rax
    js .ids_err
    jz .ids_rd_done
    add r15d, eax
    jmp .ids_rd_lp
.ids_rd_chk_eof:
    ; Verify file does not exceed MAX_PROMPT_TOKS * 4 bytes
    mov edi, r12d
    lea rsi, [g_num_buf]
    mov edx, 1
    mov eax, SYS_read
    syscall
    cmp rax, -4
    je .ids_rd_chk_eof
    test rax, rax
    jnz .ids_err
.ids_rd_done:
    test r15d, r15d
    jz .ids_err
    test r15d, 3
    jnz .ids_err
    shr r15d, 2
    mov [g_prompt_len], r15d
    mov edi, r12d
    mov eax, SYS_close
    syscall
    ; Validate every CLI token ID < M5_VOCAB (matches SERVE_STDIN)
    xor ecx, ecx
.cli_chk_ids:
    cmp ecx, r15d
    jae .cli_val_bounds
    cmp dword [r14 + rcx * 4], M5_VOCAB
    jae .cli_bad_id
    inc ecx
    jmp .cli_chk_ids
.cli_bad_id:
    mov edi, 0xE0000032
    jmp fatal
.ids_err:
    mov edi, 0xE0000020
    jmp fatal
.use_def_ids:
    lea rsi, [def_prompt_ids]
    lea rdi, [g_prompt_ids]
    mov ecx, DEF_PROMPT_LEN
    rep movsd
    mov dword [g_prompt_len], DEF_PROMPT_LEN
.cli_val_bounds:
    ; Enforce CLI bounds: 0 <= max_new <= MAX_GEN_TOKS and prompt_len + max_new + 8 <= M5_MAX_SEQ_LIMIT
    mov eax, [g_max_new]
    test eax, eax
    js .cli_bad_bounds
    cmp eax, MAX_GEN_TOKS
    ja .cli_bad_bounds
    mov edx, [g_prompt_len]
    test edx, edx
    jz .cli_bad_bounds
    cmp edx, M5_MAX_SEQ_LIMIT
    ja .cli_bad_bounds
    mov ecx, edx
    add rcx, rax
    lea r8, [rcx + 8]
    cmp r8, M5_MAX_SEQ_LIMIT
    ja .cli_bad_bounds
    mov eax, [g_max_seq]
    sub eax, 8
    cmp rcx, rax
    jbe .ids_ok
    ; Auto-expand g_max_seq if user didn't explicitly cap --max-seq
    cmp dword [g_max_seq_explicit], 0
    jne .cli_bad_bounds
    lea rax, [r8 + 255]
    and rax, ~255
    cmp rax, M5_MAX_SEQ_LIMIT
    jbe .auto_ms_ok
    mov eax, M5_MAX_SEQ_LIMIT
.auto_ms_ok:
    mov [g_max_seq], eax
    jmp .ids_ok
.cli_bad_bounds:
    mov edi, 0xE0000027
    jmp fatal
.ids_ok:
    ; Compute dynamic KV cache layout and scratch sizes from g_max_seq
    mov eax, [g_max_seq]
    lea edx, [eax - 8]
    mov [g_serve_max_total], edx
    mov rcx, rax                ; rcx = S (u64)
    mov r8, rcx
    shl r8, 8                   ; k_fp8_sz = S * 256
    mov r9, rcx
    shl r9, 2                   ; sc_sz = S * 4
    mov [g_kv_off_k_sc], r8
    add r8, r9
    mov [g_kv_off_v_fp8], r8
    mov r10, rcx
    shl r10, 8                  ; v_fp8_sz = S * 256
    add r8, r10
    mov [g_kv_off_v_sc], r8
    add r8, r9
    mov [g_kv_off_ki_fp8], r8
    mov r10, rcx
    shl r10, 7                  ; ki_fp8_sz = S * 128
    add r8, r10
    mov [g_kv_off_ki_sc], r8
    add r8, r9
    add r8, 4095
    and r8, ~4095               ; layer_stride (4 KiB aligned)
    mov [g_kv_layer_stride], r8
    mov eax, [g_m5_cfg + M5Config.n_dsa_total]
    imul r8, rax
    mov [g_kv_total_bytes], r8

    ; Decode indexer scores buffer: 4 * S * 4 bytes (4 KiB aligned)
    mov r8, rcx
    shl r8, 4
    add r8, 4095
    and r8, ~4095
    mov [g_idx_scores_bytes], r8

    ; Prefill scratch size: max(PF_SCRATCH_END_A, PF_IDX_SCORES + M5_PF_IDX_TILE * S * 4), 1 MiB aligned
    imul r8, rcx, (M5_PF_IDX_TILE * 4)
    add r8, PF_IDX_SCORES
    mov r9, PF_SCRATCH_END_A
    cmp r8, r9
    cmovb r8, r9
    add r8, 0xFFFFF
    and r8, ~0xFFFFF
    mov [g_pf_scratch_bytes], r8

    ; Initialize multi-GPU KFD driver
    mov edi, [g_opt_tp]
    test edi, edi
    jnz .init_exact
    mov edi, KFD_MGPU_ALL_VISIBLE
.init_exact:
    call kfd_mgpu_init
    test eax, eax
    jns .kfd_ok
    mov edi, 0xE0000021
    jmp fatal
.kfd_ok:
    call kfd_mgpu_count
    mov edx, [g_opt_tp]
    test edx, edx
    jnz .tp_set
    mov edx, 2
    cmp eax, 2
    cmovl edx, eax
.tp_set:
    cmp edx, 1
    je .tp_valid
    cmp edx, 2
    je .tp_valid
    mov edi, 0xE0000022
    jmp fatal
.tp_valid:
    mov [g_tp], edx

    ; Derived TP constants (TP=1 verifies H=64 = 8,192 rows; TP=2 verifies H=32/GPU = 8,192 total)
    mov eax, [g_m5_cfg + M5Config.gdp_heads]
    mov ecx, [g_m5_cfg + M5Config.dsa_q_heads]
    mov r10d, 64
    mov r11d, 6
    cmp edx, 1
    je .tp_consts_ok
    shr eax, 1
    shr ecx, 1
    mov r10d, 32
    mov r11d, 5
.tp_consts_ok:
    mov [g_gdp_h_loc], eax
    mov [g_dsa_h_loc], ecx
    ; live_stride = align64K(H_loc * (32768 + 1536 + 4608 + 2304)) = align64K(H_loc * 41216)
    imul r8d, eax, 41216
    add r8d, 65535
    and r8d, ~65535
    mov r9d, r8d
    shl r9d, 2
    mov [g_gdp_live_stride], r8d
    mov [g_gdp_snap_stride], r9d
    mov [g_hs_top_h], r10d
    mov [g_hs_top_h_log2], r11d

    ; Print banner
    lea rdi, [m_banner]
    call kfd_print_str
    mov rdi, [g_model_dir]
    call kfd_print_str
    lea rdi, [m_tp]
    call kfd_print_str
    mov edi, [g_tp]
    call print_u64
    lea rdi, [m_mtp]
    call kfd_print_str
    mov edi, 1
    sub edi, [g_no_mtp]
    call print_u64
    lea rdi, [m_plen]
    call kfd_print_str
    mov edi, [g_prompt_len]
    call print_u64
    lea rdi, [m_maxnew]
    call kfd_print_str
    mov edi, [g_max_new]
    call print_u64
    lea rdi, [m_maxseq]
    call kfd_print_str
    mov edi, [g_max_seq]
    call print_u64
    lea rdi, [m_nl]
    call kfd_print_str

    ; Upload all compiled GPU kernels to executable VRAM on all GPUs
    lea rdi, [k_code_start]
    mov rsi, K_CODE_SZ
    call kfd_mgpu_load_code
    test eax, eax
    jns .code_ok
    mov edi, 0xE0000023
    jmp fatal
.code_ok:

    ; Allocate coherent GTT (8 MiB) & zero ar_status (4 KiB)
    mov rdi, GTT_TOTAL_BYTES
    call kfd_mgpu_alloc_shared
    test rax, rax
    jnz .gtt_ok
    mov edi, 0xE0000024
    jmp fatal
.gtt_ok:
    mov [g_gtt], rax
    ; Init ar_status (4 KiB) to 0
    lea rdi, [rax + GTT_AR_STATUS]
    xor eax, eax
    mov ecx, (4096 / 4)
    rep stosd

    ; Allocate ALL runtime/KV/scratch/head_screen/P2P buffers in VRAM BEFORE
    ; loading model weights so single-GPU GTT overflow (e.g., 1x R9700 32 GiB)
    ; keeps 100% of KV cache, scratch, head_screen, and non-expert weights in VRAM.
    xor edi, edi
    mov rsi, (96 << 20)
    mov edx, (PROT_READ | PROT_WRITE)
    mov r10d, (MAP_PRIVATE | MAP_ANONYMOUS)
    mov r8, -1
    xor r9d, r9d
    mov eax, SYS_mmap
    syscall
    test rax, rax
    js .zerr
    mov r13, rax                ; zero_buf (96 MiB anonymous zero pages)

    xor ebx, ebx
.alloc_rk:
    cmp ebx, [g_tp]
    jae .alloc_done

    mov edi, ebx
    mov rsi, ACT_ARENA_BYTES
    call kfd_mgpu_alloc_vram
    test rax, rax
    jz .aerr
    lea rdx, [g_act_vram]
    mov [rdx + rbx * 8], rax

    mov edi, ebx
    mov rsi, [g_idx_scores_bytes]
    call kfd_mgpu_alloc_vram
    test rax, rax
    jz .aerr
    lea rdx, [g_idx_scores_vram]
    mov [rdx + rbx * 8], rax

    mov edi, ebx
    mov rsi, [g_kv_total_bytes]
    call kfd_mgpu_alloc_vram
    test rax, rax
    jz .aerr
    lea rdx, [g_kv_vram]
    mov [rdx + rbx * 8], rax

    mov edi, ebx
    mov rsi, [g_pf_scratch_bytes]
    call kfd_mgpu_alloc_vram
    test rax, rax
    jz .aerr
    lea rdx, [g_pf_scratch]
    mov [rdx + rbx * 8], rax

    mov edi, ebx
    mov esi, [g_gdp_live_stride]
    mov eax, [g_m5_cfg + M5Config.n_gdp_layers]
    imul rsi, rax
    push rsi
    call kfd_mgpu_alloc_vram
    pop rcx
    test rax, rax
    jz .aerr
    lea rdx, [g_gdp_live]
    mov [rdx + rbx * 8], rax
    ; Zero live GDP state
    mov edi, ebx
    mov rsi, rax
    mov rdx, r13
    call kfd_mgpu_upload

    mov edi, ebx
    mov esi, [g_gdp_snap_stride]
    mov eax, [g_m5_cfg + M5Config.n_gdp_layers]
    imul rsi, rax
    call kfd_mgpu_alloc_vram
    test rax, rax
    jz .aerr
    lea rdx, [g_gdp_snap]
    mov [rdx + rbx * 8], rax

    ; Pre-allocate 2-bit Lloyd-Max head_screen shadow (n_chunks * (D/128) * 4352)
    mov eax, M5_VOCAB
    cmp dword [g_tp], 1
    je .hs_v_ok
    shr eax, 1
.hs_v_ok:
    shr eax, 7                  ; n_chunks = vocab_loc / 128
    mov ecx, [g_m5_cfg + M5Config.dim]
    shr ecx, 7                  ; G = dim / 128
    imul ecx, ecx, 4352
    imul rsi, rax, 1
    imul rsi, rcx
    mov edi, ebx
    call kfd_mgpu_alloc_vram
    test rax, rax
    jz .aerr
    lea rdx, [g_w2bit_vram]
    mov [rdx + rbx * 8], rax

    inc ebx
    jmp .alloc_rk
.aerr:
    mov edi, 0xE0000025
    jmp fatal
.zerr:
    mov edi, 0xE0000026
    jmp fatal
.alloc_done:

    ; Fill first 256 KiB of r13 with Lamport sentinel (0x80000000 for FP32, 0x80008000 for FP16)
    mov rdi, r13
    mov eax, 0x80000000
    mov edx, 0x80008000
    cmp dword [g_ar_fp16], 0
    cmovne eax, edx
    mov ecx, (262144 / 4)
    rep stosd

    ; Allocate P2P-Push Lamport inboxes (256 KiB/GPU = 4 slots * 64 KiB) if bidirectional P2P, else GTT fallback
    mov dword [g_call_p2p], 0
    cmp dword [g_tp], 2
    jne .p2p_gtt_fb
    xor edi, edi
    mov esi, 1
    call kfd_mgpu_p2p
    test eax, eax
    jz .p2p_gtt_fb
    mov edi, 1
    xor esi, esi
    call kfd_mgpu_p2p
    test eax, eax
    jz .p2p_gtt_fb
    xor edi, edi
    mov rsi, 262144
    call kfd_mgpu_alloc_vram_p2p
    test rax, rax
    jz .p2p_gtt_fb
    mov [g_p2p_inbox + 0], rax
    xor edi, edi
    mov rsi, rax
    mov rdx, r13
    mov rcx, 262144
    call kfd_mgpu_upload
    mov edi, 1
    mov rsi, 262144
    call kfd_mgpu_alloc_vram_p2p
    test rax, rax
    jz .p2p_gtt_fb
    mov [g_p2p_inbox + 8], rax
    mov edi, 1
    mov rsi, rax
    mov rdx, r13
    mov rcx, 262144
    call kfd_mgpu_upload
    jmp .p2p_ready
.p2p_gtt_fb:
    mov rax, [g_gtt]
    lea rdx, [rax + 0x600000]
    mov [g_p2p_inbox + 0], rdx
    lea rdx, [rax + 0x640000]
    mov [g_p2p_inbox + 8], rdx
    lea rdi, [rax + 0x600000]
    mov eax, 0x80000000
    mov edx, 0x80008000
    cmp dword [g_ar_fp16], 0
    cmovne eax, edx
    mov ecx, (524288 / 4)
    rep stosd
.p2p_ready:
    ; Allocate 24.02 MiB/GPU Prefill Bulk BF16 P2P-Push inboxes (init to 0: monotonic call+1 flags)
    mov dword [g_call_pf_p2p], 0
    mov rdi, r13
    xor eax, eax
    mov ecx, (PF_P2P_INBOX_BYTES / 4)
    rep stosd

    cmp dword [g_tp], 2
    jne .pf_p2p_gtt_fb
    xor edi, edi
    mov esi, 1
    call kfd_mgpu_p2p
    test eax, eax
    jz .pf_p2p_gtt_fb
    mov edi, 1
    xor esi, esi
    call kfd_mgpu_p2p
    test eax, eax
    jz .pf_p2p_gtt_fb
    xor edi, edi
    mov rsi, PF_P2P_INBOX_BYTES
    call kfd_mgpu_alloc_vram_p2p
    test rax, rax
    jz .pf_p2p_gtt_fb
    mov [g_pf_p2p_inbox + 0], rax
    xor edi, edi
    mov rsi, rax
    mov rdx, r13
    mov rcx, PF_P2P_INBOX_BYTES
    call kfd_mgpu_upload
    mov edi, 1
    mov rsi, PF_P2P_INBOX_BYTES
    call kfd_mgpu_alloc_vram_p2p
    test rax, rax
    jz .pf_p2p_gtt_fb
    mov [g_pf_p2p_inbox + 8], rax
    mov edi, 1
    mov rsi, rax
    mov rdx, r13
    mov rcx, PF_P2P_INBOX_BYTES
    call kfd_mgpu_upload
    jmp .pf_p2p_ready
.pf_p2p_gtt_fb:
    cmp dword [g_tp], 2
    jne .pf_p2p_ready           ; TP=1 never accesses g_pf_p2p_inbox
    mov rdi, (2 * PF_P2P_INBOX_BYTES)
    call kfd_mgpu_alloc_shared
    test rax, rax
    jz .aerr
    mov [g_pf_p2p_inbox + 0], rax
    lea rdx, [rax + PF_P2P_INBOX_BYTES]
    mov [g_pf_p2p_inbox + 8], rdx
    mov rdi, rax
    xor eax, eax
    mov ecx, ((2 * PF_P2P_INBOX_BYTES) / 4)
    rep stosd
.pf_p2p_ready:
    mov rdi, r13
    mov rsi, (96 << 20)
    mov eax, SYS_munmap
    syscall

    ; Compute per-rank VRAM weight budget (0 on unified APU = unlimited; on discrete GPU
    ; reserves runtime VRAM + 768 MiB driver/headroom so overflow MoE layers use GTT cleanly)
    xor edi, edi
    call kfd_mgpu_vram_bytes
    xor rdx, rdx                ; default budget = 0 (unlimited)
    test rax, rax
    jz .have_bgt
    mov rcx, K_CODE_SZ
    add rcx, ACT_ARENA_BYTES
    add rcx, [g_idx_scores_bytes]
    add rcx, [g_kv_total_bytes]
    add rcx, [g_pf_scratch_bytes]
    mov r8d, [g_gdp_live_stride]
    add r8d, [g_gdp_snap_stride]
    mov r9d, [g_m5_cfg + M5Config.n_gdp_layers]
    imul r8, r9
    add rcx, r8
    mov r8d, M5_VOCAB
    cmp dword [g_tp], 1
    je .bgt_hs_ok
    shr r8d, 1
.bgt_hs_ok:
    shr r8d, 7
    mov r9d, [g_m5_cfg + M5Config.dim]
    shr r9d, 7
    imul r9d, r9d, 4352
    imul r8, r9
    add rcx, r8
    add rcx, (262144 + PF_P2P_INBOX_BYTES + (768 << 20))
    mov rdx, (4864 << 20)       ; floor: keep trunk in VRAM, spill MoE to GTT
    cmp rax, rcx
    jbe .have_bgt
    sub rax, rcx
    cmp rax, rdx
    cmova rdx, rax
.have_bgt:
    push rdx                    ; save weight_vram_budget

    ; Load 6-shard safetensors weights to VRAM (with automatic GTT overflow on 1x 32 GiB GPU)
    call get_ns
    mov [g_t0_ns], rax
    mov rdi, [g_model_dir]
    mov esi, [g_tp]
    pop rdx
    call m5_load_model
    call get_ns
    sub rax, [g_t0_ns]
    mov [g_t_load_ns], rax
    lea rdi, [m_load_ms]
    call kfd_print_str
    mov rax, [g_t_load_ns]
    xor edx, edx
    mov rcx, 1000000
    div rcx
    mov rdi, rax
    call print_u64
    lea rdi, [m_nl]
    call kfd_print_str

    ; Initialize Pool A VRAM + Pool B RAM dynamic streaming engine (when active)
    call m5_ws_init

    ; Build 2-bit Lloyd-Max head_screen shadow from loaded output weights
    xor ebx, ebx
.hs_build_rk:
    cmp ebx, [g_tp]
    jae .hs_build_done
    mov edi, ebx
    call get_global_ptr
    mov r14, rax
    mov eax, [r14 + M5GlobalGPU.vocab_loc]
    shr eax, 7                  ; n_chunks = vocab_loc / 128
    push rax
    call ka_alloc
    pop r10                     ; n_chunks
    lea rdx, [g_w2bit_vram]
    mov r9, [rdx + rbx * 8]
    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    jne .hs_build_stq
    mov [rax + 0x00], r9
    mov rdx, [r14 + M5GlobalGPU.output_i8]
    mov [rax + 0x08], rdx
    mov rdx, [r14 + M5GlobalGPU.output_scales]
    mov [rax + 0x10], rdx
    mov edx, [r14 + M5GlobalGPU.vocab_loc]
    mov [rax + 0x18], edx
    mov [rax + 0x1C], r10d
    mov ecx, r10d
    shl ecx, 8                  ; grid_x = n_chunks * 256
    mov edi, ebx
    lea rsi, [k_build_hs]
    mov rdx, rax
    mov r8d, 256
    xor r9d, r9d
    call kfd_mgpu_enqueue_sys
    jmp .hs_build_next
.hs_build_stq:
    mov [rax + 0x00], r9        ; W_2bit
    mov rdx, [r14 + M5GlobalGPU.output_i8]
    mov [rax + 0x08], rdx       ; w_i32
    mov rdx, [r14 + M5GlobalGPU.output_scales]
    mov [rax + 0x10], rdx       ; sc_f32
    mov rdx, [r14 + M5GlobalGPU.fd_tables]
    mov [rax + 0x18], rdx       ; tables
    mov edx, [r14 + M5GlobalGPU.vocab_loc]
    mov [rax + 0x20], edx       ; N_loc
    mov edx, [g_m5_cfg + M5Config.dim]
    mov [rax + 0x24], edx       ; K
    mov edx, [r14 + M5GlobalGPU.out_k_words]
    mov [rax + 0x28], edx       ; k_words
    mov [rax + 0x2C], r10d      ; n_chunks
    mov dword [rax + 0x30], 0   ; k_offset_g
    mov dword [rax + 0x34], 0
    mov qword [rax + 0x38], 0
    mov ecx, r10d
    shl ecx, 8
    mov edi, ebx
    lea rsi, [k_f6_bhs]
    mov rdx, rax
    mov r8d, 256
    mov r9d, 8704
    call kfd_mgpu_enqueue_sys
.hs_build_next:
    inc ebx
    jmp .hs_build_rk
.hs_build_done:
    call sync_and_reset_ka

    ; ========================================================================
    ; PERSISTENT SERVE MODE (--serve / -DSERVE_STDIN):
    ;   Prints "C:<hex16>\n" once, then loops: "READY\n" -> read binary req ->
    ;   stream "T:<hex16>\n" per token -> print stats -> next request; EOF=exit 0.
    ;   Supports standard plasm_openai.py greedy (n_prompt, max_new, ids[]) AND
    ;   extended cmd=3 seeded stochastic sampling ({0xFFFFFFFF, 3, n, max, T, p, k, seed}, ids[]).
    ; ========================================================================
    cmp dword [g_serve], 0
    je .run_request

    lea rdi, [m_ctx]
    call kfd_print_str
    mov edi, [g_serve_max_total]
    call kfd_print_hex64
    lea rdi, [m_nl]
    call kfd_print_str

.srv_next:
    lea rdi, [m_ready]
    call kfd_print_str
    call read_hdr_or_eof
    test eax, eax
    jz .clean_exit

    ; Check standard vs extended command header
    mov eax, [g_srv_hdr + 0]
    cmp eax, 0xFFFFFFFF
    je .srv_ext_cmd

    ; Standard plasm_openai.py greedy request: {u32 n_prompt, u32 max_new}
    mov [g_prompt_len], eax
    mov eax, [g_srv_hdr + 4]
    mov [g_max_new], eax
    mov dword [g_samp_temp], 0
    mov eax, 0x3F800000
    mov [g_samp_top_p], eax
    mov dword [g_samp_top_k], 0
    mov dword [g_samp_min_p], 0
    mov dword [g_samp_active], 0
    jmp .srv_val_hdr

.srv_ext_cmd:
    mov eax, [g_srv_hdr + 4]    ; cmd
    cmp eax, 1
    je .srv_cmd1
    cmp eax, 3
    je .srv_cmd3
    mov edi, 0xE0000031
    jmp fatal
.srv_cmd1:
    lea rdi, [g_srv_hdr]
    mov esi, 8
    call read_full
    mov eax, [g_srv_hdr + 0]
    mov [g_prompt_len], eax
    mov eax, [g_srv_hdr + 4]
    mov [g_max_new], eax
    mov dword [g_samp_temp], 0
    mov dword [g_samp_min_p], 0
    mov dword [g_samp_active], 0
    jmp .srv_val_hdr
.srv_cmd3:
    ; cmd=3: {u32 n_prompt, u32 max_new, f32 temp, f32 top_p, u32 top_k, f32 min_p, u64 seed} (32B)
    lea rdi, [g_srv_hdr]
    mov esi, 32
    call read_full
    mov eax, [g_srv_hdr + 0]
    mov [g_prompt_len], eax
    mov eax, [g_srv_hdr + 4]
    mov [g_max_new], eax
    ; Validate temp is finite and >= 0
    mov eax, [g_srv_hdr + 8]
    mov edx, eax
    and edx, 0x7FFFFFFF
    cmp edx, 0x7F800000
    jae .srv_bad_req
    test edx, edx
    jz .srv_t_ok
    test eax, 0x80000000
    jnz .srv_bad_req
.srv_t_ok:
    mov [g_samp_temp], eax
    ; Validate top_p is finite
    mov eax, [g_srv_hdr + 12]
    mov edx, eax
    and edx, 0x7FFFFFFF
    cmp edx, 0x7F800000
    jae .srv_bad_req
    mov [g_samp_top_p], eax
    mov eax, [g_srv_hdr + 16]
    mov [g_samp_top_k], eax
    ; Validate min_p is finite and in [0, 1)
    mov eax, [g_srv_hdr + 20]
    mov edx, eax
    and edx, 0x7FFFFFFF
    cmp edx, 0x7F800000
    jae .srv_bad_req
    test edx, edx
    jz .srv_mp_ok
    test eax, 0x80000000
    jnz .srv_bad_req
    cmp edx, 0x3F800000         ; reject min_p >= 1.0f
    jae .srv_bad_req
.srv_mp_ok:
    mov [g_samp_min_p], eax
    mov rax, [g_srv_hdr + 24]
    mov [g_samp_seed], rax
    mov [g_rng_state], rax
    mov dword [g_samp_active], 0
    xorps xmm0, xmm0
    movss xmm1, [g_samp_temp]
    ucomiss xmm1, xmm0
    jbe .srv_val_hdr
    jp .srv_bad_req
    mov dword [g_samp_active], 1

.srv_val_hdr:
    mov eax, [g_no_mtp]
    or eax, [g_samp_active]
    mov [g_req_no_mtp], eax

    mov r13d, [g_prompt_len]
    mov eax, [g_max_new]
    test r13d, r13d
    jz .srv_bad_req
    test eax, eax
    jz .srv_bad_req
    cmp r13d, [g_serve_max_total]
    jae .srv_bad_req
    mov ecx, [g_serve_max_total]
    sub ecx, r13d
    cmp eax, ecx
    ja .srv_bad_req

    lea rdi, [g_prompt_ids]
    mov esi, r13d
    shl esi, 2
    call read_full

    xor ecx, ecx
.srv_chk_ids:
    cmp ecx, r13d
    jae .srv_ids_ok
    lea rax, [g_prompt_ids]
    cmp dword [rax + rcx * 4], M5_VOCAB
    jae .srv_bad_id
    inc ecx
    jmp .srv_chk_ids
.srv_bad_req:
    mov edi, 0xE0000031
    jmp fatal
.srv_bad_id:
    mov edi, 0xE0000032
    jmp fatal

.srv_ids_ok:
    call reset_request_state

.run_request:
    ; ========================================================================
    ; PREFILL (v5 Wide-M WMMA chunks for L_pf >= 16, then B=4/B=1 tail + lm_head;
    ;          or pure B=1 if --seq-prefill)
    ; ========================================================================
    call get_ns
    mov [g_t0_ns], rax

    xor r12d, r12d              ; i = 0
    mov r13d, [g_prompt_len]    ; L

    ; Wide-M WMMA Chunked Prefill over prompt tokens [0 .. L-2]
    cmp dword [g_seq_prefill], 0
    jne .pref_lp
    ; Enable prefill profiling only when --profile AND --max-new 1
    cmp dword [g_profile], 0
    je .pf_noprof
    cmp dword [g_max_new], 1
    jne .pf_noprof
    mov dword [g_prof_active], 1
.pf_noprof:
    mov r14d, r13d
    dec r14d                    ; L_pf = L - 1 (leave at least 1 token for decode tail + lm_head)
    ; Layer-Major streaming prefill when streaming is active and prompt spans > 1 chunk
    cmp dword [g_ws_active], 0
    je .pf_chunk_lp
    cmp dword [g_m5_cfg + M5Config.is_stq], 0
    je .pf_chunk_lp
    cmp dword [g_no_layer_major], 0
    jne .pf_chunk_lp
    cmp r14d, [g_pf_chunk]
    jbe .pf_chunk_lp
    lea rdi, [g_prompt_ids]
    mov esi, r14d
    call run_prefill_layer_major
    mov r12d, r14d
    jmp .pref_lp
.pf_chunk_lp:
    mov eax, r14d
    sub eax, r12d               ; rem_pf = L_pf - i
    cmp eax, 16
    jl .pref_lp
    mov ebx, [g_pf_chunk]
    cmp eax, ebx
    cmovb ebx, eax              ; M = min(g_pf_chunk, rem_pf)
    lea rdi, [g_prompt_ids]
    lea rdi, [rdi + r12 * 4]
    mov esi, ebx
    call run_prefill_chunk
    add r12d, ebx
    jmp .pf_chunk_lp

.pref_lp:
    cmp r12d, r13d
    jae .pref_done

    mov r14d, r13d
    sub r14d, r12d              ; rem = L - i
    mov ebx, 1
    cmp dword [g_seq_prefill], 0
    jne .pref_b_ok
    cmp r14d, 4
    jb .pref_b_ok
    mov ebx, 4                  ; chunk B = 4
.pref_b_ok:
    ; Is this the last prefill chunk? (i + B == L)
    lea eax, [r12d + ebx]
    xor edx, edx                ; do_lmhead = 0
    cmp eax, r13d
    jne .not_last_chunk
    mov edx, 1                  ; compute lm_head on last token
    cmp dword [g_dump_layer], 0
    jl .not_last_chunk
    mov dword [g_dump_armed], 1
.not_last_chunk:
    lea rdi, [g_prompt_ids]
    lea rdi, [rdi + r12 * 4]
    mov esi, ebx                ; B
    xor ecx, ecx                ; snap_flag = 0
    call run_trunk_step

    ; If MTP enabled for this request, populate MTP KV/indexer history
    cmp dword [g_req_no_mtp], 0
    jne .pref_next
    ; Number of history entries in this chunk: min(B, L - 1 - i)
    mov eax, r13d
    dec eax
    sub eax, r12d               ; L - 1 - i
    jle .pref_next
    cmp eax, ebx
    cmova eax, ebx              ; n_hist = min(B, L - 1 - i)
    mov rdi, ACT_FINAL_NORM
    lea rsi, [g_prompt_ids]
    lea rsi, [rsi + r12 * 4 + 4] ; P[i + 1 .. i + n_hist]
    mov edx, eax
    call run_mtp_prefill_history

.pref_next:
    add r12d, ebx
    jmp .pref_lp

.pref_done:
    ; Handle CLI --max-new 0 cleanly without emitting an extra token
    cmp dword [g_max_new], 0
    jg .pref_take_tok
    mov dword [g_gen_len], 0
    jmp .pref_time_done
.pref_take_tok:
    ; Record (and stream if --serve) first generated token from last prefill token
    call sample_or_argmax_tok
    push rax
    mov edi, eax
    call emit_serve_tok
    mov edx, eax                ; 1 if EOS hit in serve mode
    pop rax
    test edx, edx
    jz .pref_tok_ok
    mov dword [g_gen_len], 0
    call get_ns
    sub rax, [g_t0_ns]
    mov [g_t_prefill_ns], rax
    jmp .all_done
.pref_tok_ok:
    mov [g_cur_tok], eax
    cmp dword [g_serve], 0
    jne .pref_no_save
    mov [g_gen_ids], eax
.pref_no_save:
    mov dword [g_gen_len], 1

.pref_time_done:
    call get_ns
    sub rax, [g_t0_ns]
    mov [g_t_prefill_ns], rax

    ; Print prefill metrics (skip verbose log in serve mode to keep pipe clean)
    cmp dword [g_serve], 0
    jne .skip_pref_log
    lea rdi, [m_pref_1]
    call kfd_print_str
    mov edi, [g_prompt_len]
    call print_u64
    lea rdi, [m_pref_2]
    call kfd_print_str
    mov rax, [g_t_prefill_ns]
    xor edx, edx
    mov rcx, 10000
    div rcx                     ; ms * 100
    mov rdi, rax
    call print_fixed2
    lea rdi, [m_pref_3]
    call kfd_print_str
    mov eax, [g_prompt_len]
    mov rcx, 100000000000       ; 1e11 => tok/s * 100
    mul rcx
    mov rcx, [g_t_prefill_ns]
    test rcx, rcx
    jnz .pdiv
    mov rcx, 1
.pdiv:
    div rcx
    mov rdi, rax
    call print_fixed2
    lea rdi, [m_nl]
    call kfd_print_str
.skip_pref_log:
    ; Snapshot weight_stream stats after prefill so decode-window hit rate is exact
    cmp dword [g_ws_inited], 0
    je .ws_snap_skip
    lea rdi, [g_ws]
    lea rsi, [g_ws_stats_pref]
    call ws_get_stats
.ws_snap_skip:

    ; ========================================================================
    ; DECODE LOOP (Plain B=1 if --no-mtp or sampling, else MTP-3 Draft + B=4 Verify)
    ; ========================================================================
    mov dword [g_dump_armed], 0
    mov eax, [g_max_new]
    cmp eax, 1
    jle .all_done

    call get_ns
    mov [g_t0_ns], rax
    mov eax, [g_profile]
    mov [g_prof_active], eax

    cmp dword [g_req_no_mtp], 0
    jne .decode_plain

    ; --- Prepare initial h_cur offset inside ACT_FINAL_NORM for first MTP draft ---
    ; Last prefill chunk had size ebx (1 or 4), so final_norm of last prompt token is at (ebx-1)*D*4
    mov eax, ebx
    dec eax
    mov ecx, [g_m5_cfg + M5Config.dim]
    shl ecx, 2
    imul r15, rax, 1
    imul r15, rcx
    add r15, ACT_FINAL_NORM     ; r15 = h_off of cur_tok's trunk final_norm

.decode_mtp:
    mov eax, [g_gen_len]
    cmp eax, [g_max_new]
    jae .decode_done

    ; Save mtp_pos before drafting
    mov r12d, [g_mtp_pos]       ; mtp_pos_saved

    cmp dword [g_profile], 0
    jne .mtp_prof_path

    ; --- zero-HOST-SYNC GPU MTP CHAIN: cur_tok -> d0 -> d1 -> d2 -> B=4 trunk (1 sync/step) ---
    mov rdx, [g_gtt]
    mov eax, 0xFFFFFFFF
    mov [rdx + GTT_ARGMAX_OUT + 128 + 4], eax
    mov [rdx + GTT_ARGMAX_OUT + 128 + 68], eax
    mov [rdx + GTT_ARGMAX_OUT + 256 + 4], eax
    mov [rdx + GTT_ARGMAX_OUT + 256 + 68], eax
    mov [rdx + GTT_ARGMAX_OUT + 384 + 4], eax
    mov [rdx + GTT_ARGMAX_OUT + 384 + 68], eax
    mov eax, [g_cur_tok]
    mov [rdx + GTT_DRAFT_TOKS + 0], eax
    sfence

    ; Embed cur_tok on GPU -> ACT_MTP_EMB & ACT_S_STREAMS[0]
    mov edi, ACT_MTP_EMB
    xor esi, esi
    xor edx, edx
    mov ecx, 3                  ; direct from GTT_DRAFT_TOKS[0] + write ACT_S_STREAMS[0]
    call enq_argmax_embed_all
    call kfd_mgpu_kick_all

    ; d0 (slot 1), d1 (slot 2), d2 (slot 3) — back-to-back on GPU, zero host syncs
    mov rdi, r15
    mov esi, 1
    call run_mtp_draft_step_nosync

    mov rdi, ACT_MTP_H_CUR
    mov esi, 2
    call run_mtp_draft_step_nosync

    mov rdi, ACT_MTP_H_CUR
    mov esi, 3
    call run_mtp_draft_step_nosync

    ; Save trunk_pos before B=4 verify
    mov r13d, [g_trunk_pos]

    ; Trunk Verify B=4 using GPU-filled ACT_S_STREAMS[0..3] (1 single sync_and_reset_ka)
    xor edi, edi
    mov esi, 0x10004            ; B=4, skip CPU embed & init_wide
    mov edx, 2                  ; do_lmhead = all 4 tokens -> slot 0
    mov ecx, 1                  ; snap_flag = 1
    call run_trunk_step

    ; Copy GPU-written GTT_DRAFT_TOKS[0..3] -> g_draft_toks[0..3]
    mov rdx, [g_gtt]
    mov eax, [rdx + GTT_DRAFT_TOKS + 0]
    mov [g_draft_toks + 0], eax
    mov eax, [rdx + GTT_DRAFT_TOKS + 4]
    mov [g_draft_toks + 4], eax
    mov eax, [rdx + GTT_DRAFT_TOKS + 8]
    mov [g_draft_toks + 8], eax
    mov eax, [rdx + GTT_DRAFT_TOKS + 12]
    mov [g_draft_toks + 12], eax
    jmp .chk_p_draft

.mtp_prof_path:
    ; Draft 3 tokens: d0, d1, d2 (synced path for --profile)
    mov eax, [g_cur_tok]
    mov [g_draft_toks + 0], eax

    ; d0: h = r15 (trunk final_norm of cur_tok), tok = cur_tok
    mov rdi, r15
    mov esi, [g_cur_tok]
    call run_mtp_draft_step
    mov [g_draft_toks + 4], eax ; d0

    ; d1: h = ACT_MTP_H_CUR, tok = d0
    mov rdi, ACT_MTP_H_CUR
    mov esi, eax
    call run_mtp_draft_step
    mov [g_draft_toks + 8], eax ; d1

    ; d2: h = ACT_MTP_H_CUR, tok = d1
    mov rdi, ACT_MTP_H_CUR
    mov esi, eax
    call run_mtp_draft_step
    mov [g_draft_toks + 12], eax ; d2

    ; Save trunk_pos before B=4 verify
    mov r13d, [g_trunk_pos]

    ; Trunk Verify B=4 on [cur_tok, d0, d1, d2] with snap_flag=1 and do_lmhead=2 (all 4 tokens)
    lea rdi, [g_draft_toks]
    mov esi, 4
    mov edx, 2
    mov ecx, 1                  ; snap_flag = 1
    call run_trunk_step

.chk_p_draft:
    ; Print first MTP draft once for oracle verification (CLI mode only)
    cmp dword [g_serve], 0
    jne .skip_p_draft
    cmp dword [g_first_draft_done], 0
    jne .skip_p_draft
    mov dword [g_first_draft_done], 1
    lea rdi, [m_mtp_d0]
    call kfd_print_str
    mov edi, [g_draft_toks + 4]
    call print_u64
    lea rdi, [m_mtp_d1]
    call kfd_print_str
    mov edi, [g_draft_toks + 8]
    call print_u64
    lea rdi, [m_mtp_d2]
    call kfd_print_str
    mov edi, [g_draft_toks + 12]
    call print_u64
    lea rdi, [m_nl]
    call kfd_print_str
.skip_p_draft:

    ; Read all 4 verified argmax tokens v0..v3
    xor ebx, ebx
.rd_v:
    mov edi, ebx
    call read_argmax_tok
    lea rdx, [g_ver_toks]
    mov [rdx + rbx * 4], eax
    inc ebx
    cmp ebx, 4
    jb .rd_v

    ; Count accepted drafts n_acc in 0..3: match d[i] == v[i]
    xor r14d, r14d              ; n_acc = 0
.cmp_lp:
    cmp r14d, 3
    jae .cmp_done
    lea rdx, [g_draft_toks + 4]
    mov eax, [rdx + r14 * 4]    ; d[i]
    lea rdx, [g_ver_toks]
    cmp eax, [rdx + r14 * 4]    ; v[i]
    jne .cmp_done
    inc r14d
    jmp .cmp_lp
.cmp_done:
    ; Update stats
    inc qword [g_decode_steps]
    add qword [g_mtp_drafted], 3
    add [g_mtp_accepted], r14

    ; Emit accepted drafts d[0..n_acc-1] + correction/bonus token v[n_acc]
    xor ebx, ebx
.emit_lp:
    cmp ebx, r14d
    ja .emit_done
    mov ecx, [g_gen_len]
    cmp ecx, [g_max_new]
    jae .emit_done
    lea rdx, [g_ver_toks]
    mov eax, [rdx + rbx * 4]    ; note: for ebx < n_acc, v[ebx] == d[ebx]
    push rax
    push rcx
    mov edi, eax
    call emit_serve_tok
    mov edx, eax
    pop rcx
    pop rax
    test edx, edx
    jnz .decode_done            ; EOS hit in serve mode -> stop immediately
    cmp dword [g_serve], 0
    jne .emit_no_save
    cmp ecx, MAX_GEN_TOKS
    jae .emit_no_save
    lea rdx, [g_gen_ids]
    mov [rdx + rcx * 4], eax
.emit_no_save:
    inc ecx
    mov [g_gen_len], ecx
    inc ebx
    jmp .emit_lp
.emit_done:

    ; New cur_tok = v[n_acc], new h_off = ACT_FINAL_NORM + n_acc * D * 4
    lea rdx, [g_ver_toks]
    mov eax, [rdx + r14 * 4]
    mov [g_cur_tok], eax
    mov ecx, [g_m5_cfg + M5Config.dim]
    shl ecx, 2
    imul r15, r14, 1
    imul r15, rcx
    add r15, ACT_FINAL_NORM

    ; Rewind trunk_pos = old_trunk_pos + n_acc + 1
    lea eax, [r13d + r14d + 1]
    mov [g_trunk_pos], eax

    ; Exit cleanly without redundant rollback/mtp_hist if we already hit max_new
    mov eax, [g_gen_len]
    cmp eax, [g_max_new]
    jae .decode_done

    ; Rollback GDP-3 state if n_acc < 3 (async nosync when !g_profile)
    cmp r14d, 3
    je .no_rb
    mov edi, r14d
    cmp dword [g_profile], 0
    jne .rb_sync
    or edi, 0x10000
.rb_sync:
    call run_gdp_rollback_all
.no_rb:

    ; Update MTP KV cache: slot mtp_pos_saved already holds exact (old h_cur, old cur_tok)
    ; Rewind g_mtp_pos = mtp_pos_saved + 1; if n_acc > 0, fill (final_norm[0..n_acc-1], d[0..n_acc-1])
    lea eax, [r12d + 1]
    mov [g_mtp_pos], eax
    test r14d, r14d
    jz .decode_mtp
    mov rdi, ACT_FINAL_NORM
    lea rsi, [g_draft_toks + 4] ; d0..d_{n_acc-1}
    mov edx, r14d
    cmp dword [g_profile], 0
    jne .mh_sync
    or edx, 0x10000
.mh_sync:
    call run_mtp_prefill_history
    jmp .decode_mtp

    ; --- Plain B=1 Decode (--no-mtp or stochastic card sampling) ---
.decode_plain:
    mov eax, [g_gen_len]
    cmp eax, [g_max_new]
    jae .decode_done

    lea rdi, [g_cur_tok]
    mov esi, 1                  ; B = 1
    mov edx, 1                  ; do_lmhead = 1
    xor ecx, ecx                ; snap_flag = 0
    call run_trunk_step

    call sample_or_argmax_tok
    push rax
    mov edi, eax
    call emit_serve_tok
    mov edx, eax
    pop rax
    test edx, edx
    jnz .decode_done            ; EOS hit in serve mode -> stop immediately
    mov [g_cur_tok], eax
    mov ecx, [g_gen_len]
    cmp dword [g_serve], 0
    jne .plain_no_save
    cmp ecx, MAX_GEN_TOKS
    jae .plain_no_save
    lea rdx, [g_gen_ids]
    mov [rdx + rcx * 4], eax
.plain_no_save:
    inc ecx
    mov [g_gen_len], ecx
    inc qword [g_decode_steps]
    jmp .decode_plain

.decode_done:
    call get_ns
    sub rax, [g_t0_ns]
    mov [g_t_decode_ns], rax

.all_done:
    ; Persistent serve mode: emit stats lines expected by plasm_openai.py and loop back to READY
    cmp dword [g_serve], 0
    je .cli_summary

    lea rdi, [m_srv_dec]
    call kfd_print_str
    mov eax, [g_gen_len]
    sub eax, 1
    xor ecx, ecx
    cmp eax, 0
    cmovl eax, ecx
    mov edi, eax
    call print_u64
    lea rdi, [m_nl]
    call kfd_print_str

    lea rdi, [m_srv_steps]
    call kfd_print_str
    xor rdi, rdi
    cmp dword [g_req_no_mtp], 0
    jne .srv_st0
    mov rdi, [g_decode_steps]
.srv_st0:
    call print_u64
    lea rdi, [m_nl]
    call kfd_print_str

    lea rdi, [m_srv_ms]
    call kfd_print_str
    mov rax, [g_t_decode_ns]
    xor edx, edx
    mov rcx, 1000000
    div rcx
    mov rdi, rax
    call print_u64
    lea rdi, [m_nl]
    call kfd_print_str
    jmp .srv_next

.cli_summary:
    ; Print generated_ids
    lea rdi, [m_gen_hdr]
    call kfd_print_str
    xor ebx, ebx
    mov r12d, [g_gen_len]
.pg_lp:
    cmp ebx, r12d
    jae .pg_done
    lea rdi, [m_sp]
    call kfd_print_str
    lea rax, [g_gen_ids]
    mov edi, [rax + rbx * 4]
    call print_u64
    inc ebx
    jmp .pg_lp
.pg_done:
    lea rdi, [m_nl]
    call kfd_print_str

    ; Print decode metrics (generated tokens after first prefill token = gen_len - 1)
    mov eax, [g_gen_len]
    dec eax
    test eax, eax
    jg .print_dec_stats
    cmp dword [g_profile], 0
    je .clean_exit
    call print_profile_table
    jmp .clean_exit
.print_dec_stats:
    mov r12d, eax               ; decode_tok = gen_len - 1

    lea rdi, [m_dec_1]
    call kfd_print_str
    mov edi, r12d
    call print_u64
    lea rdi, [m_dec_2]
    call kfd_print_str
    mov rax, [g_t_decode_ns]
    xor edx, edx
    mov rcx, 10000
    div rcx
    mov rdi, rax
    call print_fixed2

    lea rdi, [m_dec_3]
    call kfd_print_str
    mov eax, r12d
    mov rcx, 100000000000       ; 1e11 -> tok/s * 100
    mul rcx
    mov rcx, [g_t_decode_ns]
    test rcx, rcx
    jnz .ddiv
    mov rcx, 1
.ddiv:
    div rcx
    mov rdi, rax
    call print_fixed2

    lea rdi, [m_dec_4]
    call kfd_print_str
    mov rdi, [g_decode_steps]
    call print_u64

    cmp dword [g_req_no_mtp], 0
    jne .dec_nl
    lea rdi, [m_dec_5]
    call kfd_print_str
    mov rdi, [g_mtp_drafted]
    call print_u64
    lea rdi, [m_dec_6]
    call kfd_print_str
    mov rdi, [g_mtp_accepted]
    call print_u64
    lea rdi, [m_dec_7]
    call kfd_print_str
    mov rax, [g_mtp_accepted]
    imul rax, rax, 10000        ; percent * 100
    xor edx, edx
    mov rcx, [g_mtp_drafted]
    test rcx, rcx
    jnz .adiv
    mov rcx, 1
.adiv:
    div rcx
    mov rdi, rax
    call print_fixed2
.dec_nl:
    lea rdi, [m_nl]
    call kfd_print_str
    call m5_ws_print_stats
    cmp dword [g_profile], 0
    je .clean_exit
    call print_profile_table

.clean_exit:
    call m5_ws_fini
    call kfd_mgpu_fini
    xor edi, edi
    mov eax, SYS_exit_group
    syscall
