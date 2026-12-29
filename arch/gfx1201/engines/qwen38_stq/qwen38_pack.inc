; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ============================================================================
; arch/gfx1201/engines/qwen38_stq/qwen38_pack.inc
; Pack Index Structs shared between qwen38_safetensors.asm and
; qwen38_weights_load.asm.
; ============================================================================

%ifndef QWEN38_PACK_INC
%define QWEN38_PACK_INC

%include "qwen38_consts.inc"

struc Q38StqRef
    .trellis:           resb Q38TensorRef_size  ; 24 B
    .suh:               resb Q38TensorRef_size  ; 24 B
    .svh:               resb Q38TensorRef_size  ; 24 B
endstruc                                        ; 72 B

struc Q38Q8Ref
    .w:                 resb Q38TensorRef_size  ; 24 B (meta = wcols = K/4)
    .sc:                resb Q38TensorRef_size  ; 24 B (meta = scols = K/gs)
    .bi:                resb Q38TensorRef_size  ; 24 B
endstruc                                        ; 72 B

struc Q38HcRef
    .norm:              resb Q38TensorRef_size  ; 24 B
    .inject:            resb Q38TensorRef_size  ; 24 B
    .down:              resb Q38Q8Ref_size      ; 72 B
    .up:                resb Q38Q8Ref_size      ; 72 B
endstruc                                        ; 192 B

struc Q38PleRef
    .present:           resd 1
    ._pad:              resd 1
    .key_proj:          resb Q38Q8Ref_size
    .val_proj:          resb Q38Q8Ref_size
    .conv_w:            resb Q38TensorRef_size
    .norm_conv:         resb Q38TensorRef_size
    .norm_key:          resb Q38TensorRef_size
    .norm_query:        resb Q38TensorRef_size
    .layer_mult:        resb Q38TensorRef_size
    .head_offs:         resb Q38TensorRef_size
    .head_voc:          resb Q38TensorRef_size
endstruc

struc Q38LayerRef
    .hc_attn:           resb Q38HcRef_size
    .hc_mlp:            resb Q38HcRef_size
    .lin0:              resb Q38StqRef_size
    .lin1:              resb Q38StqRef_size
    .lin2:              resb Q38StqRef_size
    .lin3:              resb Q38StqRef_size
    .lin4:              resb Q38StqRef_size
    .gdn_a:             resb Q38Q8Ref_size
    .gdn_b:             resb Q38Q8Ref_size
    .sh_gate:           resb Q38StqRef_size
    .sh_up:             resb Q38StqRef_size
    .sh_down:           resb Q38StqRef_size
    .p0:                resb Q38TensorRef_size
    .p1:                resb Q38TensorRef_size
    .p2:                resb Q38TensorRef_size
    .p3:                resb Q38TensorRef_size
    .router_w:          resb Q38TensorRef_size
    .sh_gate_w:         resb Q38TensorRef_size
    ; Routed expert groups g0..g3 x {gate=0, up=1, dn=2}
    .exp_grp_cnt:       resd Q38_MAX_EXP_GROUPS
    .exp_grp:           resb (Q38_MAX_EXP_GROUPS * 3 * Q38StqRef_size)
endstruc

struc Q38MtpRef
    .present:           resd 1
    ._pad:              resd 1
    .pre_norm_emb:      resb Q38TensorRef_size
    .pre_norm_hid:      resb Q38TensorRef_size
    .fc_emb:            resb Q38Q8Ref_size
    .fc_hid:            resb Q38Q8Ref_size
    .hc_attn:           resb Q38HcRef_size
    .hc_mlp:            resb Q38HcRef_size
    .mixer:             resb Q38HcRef_size
    .q_proj:            resb Q38Q8Ref_size
    .k_proj:            resb Q38Q8Ref_size
    .v_proj:            resb Q38Q8Ref_size
    .o_proj:            resb Q38Q8Ref_size
    .idx_qk:            resb Q38Q8Ref_size
    .q_norm:            resb Q38TensorRef_size
    .k_norm:            resb Q38TensorRef_size
    .idx_q_norm:        resb Q38TensorRef_size
    .idx_k_norm:        resb Q38TensorRef_size
    .router_w:          resb Q38TensorRef_size
    .sh_gate_w:         resb Q38TensorRef_size
    .sh_gate:           resb Q38Q8Ref_size
    .sh_up:             resb Q38Q8Ref_size
    .sh_down:           resb Q38Q8Ref_size
    .exp_gate:          resb Q38StqRef_size
    .exp_up:            resb Q38StqRef_size
    .exp_down:          resb Q38StqRef_size
endstruc

struc Q38PackIndex
    .n_shards:          resd 1
    .exp_fmt:           resd 1
    .exp_win_flags:     resd 1
    ._pad0:             resd 1
    .max_slot_bytes:    resq 1
    .total_exp_bytes:   resq 1
    .embed:             resb Q38Q8Ref_size
    .final_mixer:       resb Q38HcRef_size
    .lm_head:           resb Q38StqRef_size
    .ple:               resb Q38PleRef_size
    .mtp:               resb Q38MtpRef_size
    .layers:            resb (Q38_N_LAYERS * Q38LayerRef_size)
    .shard_paths:       resb (Q38_MAX_SHARDS * Q38_SHARD_PATH_MAX)
endstruc

%endif
