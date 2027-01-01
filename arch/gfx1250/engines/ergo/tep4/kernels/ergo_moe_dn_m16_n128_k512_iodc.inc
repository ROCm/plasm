; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; ergo_moe_dn_m16_n128_k512_iodc.inc - launch metadata, as ergo_moe_dn_m16_n128_k512_df.inc (gen/gen_moe_iodc.py)
%define ERGO_MOE_DN_M16_N128_K512_IODC_BLOCK_X 128
%define ERGO_MOE_DN_M16_N128_K512_IODC_LDS 87264
%define ERGO_MOE_DN_M16_N128_K512_IODC_KARG_SIZE 96
%define ERGO_MOE_DN_M16_N128_K512_IODC_VGPRS 165
%define ERGO_MOE_DN_M16_N128_K512_IODC_KA_Y 0     ; 8 B global_buffer *bf16
%define ERGO_MOE_DN_M16_N128_K512_IODC_KA_X 8     ; 8 B global_buffer *fp8e4nv
%define ERGO_MOE_DN_M16_N128_K512_IODC_KA_XS 16    ; 8 B global_buffer *u8
%define ERGO_MOE_DN_M16_N128_K512_IODC_KA_W 24    ; 8 B global_buffer *u8
%define ERGO_MOE_DN_M16_N128_K512_IODC_KA_WS 32    ; 8 B global_buffer *u8
%define ERGO_MOE_DN_M16_N128_K512_IODC_KA_TILEE 40    ; 8 B global_buffer *i32
%define ERGO_MOE_DN_M16_N128_K512_IODC_KA_TILETOK 48    ; 8 B global_buffer *i32
%define ERGO_MOE_DN_M16_N128_K512_IODC_KA_META 56    ; 8 B global_buffer *i32
%define ERGO_MOE_DN_M16_N128_K512_IODC_KA_MAX_TILES 64    ; 4 B by_value i32
%define ERGO_MOE_DN_M16_N128_K512_IODC_KA_N_X_ROWS 68    ; 4 B by_value i32
%define ERGO_MOE_DN_M16_N128_K512_IODC_KA_GLOBAL_SCRATCH 72    ; 8 B global_buffer *
%define ERGO_MOE_DN_M16_N128_K512_IODC_KA_PROFILE_SCRATCH 80    ; 8 B global_buffer *
%define ERGO_MOE_DN_M16_N128_K512_IODC_KA_WPHASE 88    ; 8 B global_buffer *u8
