; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; MXFP8 GEMM, 32x64 tile, K step 512, 3x2 workgroup cluster, 5 LDS buffers, filled by tensor_load_to_lds.
; Weights and row counts: C64_GEMM in host/plan/dsv41_step_plan.c.
; LDS 253760 B, kernarg 216 B, code 8172 B.
bits 64

    db 0x40, 0xdf, 0x03, 0x00, 0x00, 0x00, 0x00, 0x00, 0xd8, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x04, 0x00, 0x00
    db 0x20, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

; ---- code ----
    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xbf850003    ; 0001c: s_clause 0x3
    dd 0xf4108900, 0xf8000000    ; 00020: s_load_b512 s[36:51], s[0:1], 0x0 nv
    dd 0xf4108d00, 0xf8000040    ; 00028: s_load_b512 s[52:67], s[0:1], 0x40 nv
    dd 0xf4108100, 0xf8000080    ; 00030: s_load_b512 s[4:19], s[0:1], 0x80 nv
    dd 0xf4103300, 0xf80000d0    ; 00038: s_load_b64 s[76:77], s[0:1], 0xd0 nv
    dd 0xbfc50000    ; 00040: s_wait_xcnt 0x0
    dd 0xf4104000, 0xf80000c0    ; 00044: s_load_b128 s[0:3], s[0:1], 0xc0 nv
    dd 0xbfc70000    ; 0004c: s_wait_kmcnt 0x0
    dd 0xbf04812e    ; 00050: s_cmp_lt_i32 s46, 1
    dd 0xbec20080    ; 00054: s_mov_b32 s66, 0
    dd 0x981480c1    ; 00058: s_cselect_b32 s20, -1, 0
    dd 0x8115c332    ; 0005c: s_add_co_i32 s21, s50, -3
    dd 0xbf0ac215    ; 00060: s_cmp_lt_u32 s21, -2
    dd 0x981580c1    ; 00064: s_cselect_b32 s21, -1, 0
    dd 0x8c141514    ; 00068: s_or_b32 s20, s20, s21
    dd 0xbf02813e    ; 0006c: s_cmp_gt_i32 s62, 1
    dd 0x981580c1    ; 00070: s_cselect_b32 s21, -1, 0
    dd 0x8116ff30, 0xffffebff    ; 00074: s_add_co_i32 s22, s48, 0xffffebff
    dd 0x8c141415    ; 0007c: s_or_b32 s20, s21, s20
    dd 0xbf0aff16, 0xfffff5ff    ; 00080: s_cmp_lt_u32 s22, 0xfffff5ff
    dd 0x981580c1    ; 00088: s_cselect_b32 s21, -1, 0
    dd 0x8b16ff30, 0x000001ff    ; 0008c: s_and_b32 s22, s48, 0x1ff
    dd 0x8b17ff2f, 0x0000007f    ; 00094: s_and_b32 s23, s47, 0x7f
    dd 0x8c141514    ; 0009c: s_or_b32 s20, s20, s21
    dd 0x8c151617    ; 000a0: s_or_b32 s21, s23, s22
    dd 0x981580c1    ; 000a4: s_cselect_b32 s21, -1, 0
    dd 0xb896199c    ; 000a8: s_getreg_b32 s22, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x8c141514    ; 000ac: s_or_b32 s20, s20, s21
    dd 0xbf068016    ; 000b0: s_cmp_eq_u32 s22, 0
    dd 0x981580c1    ; 000b4: s_cselect_b32 s21, -1, 0
    dd 0x9316ff72, 0x0004000c    ; 000b8: s_bfe_u32 s22, ttmp6, 0x4000c
    dd 0xbf078516    ; 000c0: s_cmp_lg_u32 s22, 5
    dd 0x981680c1    ; 000c4: s_cselect_b32 s22, -1, 0
    dd 0x8c151516    ; 000c8: s_or_b32 s21, s22, s21
    dd 0x8c141415    ; 000cc: s_or_b32 s20, s21, s20
    dd 0x8b6a147e    ; 000d0: s_and_b32 vcc_lo, exec_lo, s20
    dd 0xbfa407a5    ; 000d4: s_cbranch_vccnz 1957
    dd 0x8114ff2e, 0x0000005f    ; 000d8: s_add_co_i32 s20, s46, 0x5f
    dd 0x7ea80500    ; 000e0: v_readfirstlane_b32 s84, v0
    dd 0x9694ff14, 0xaaaaaaab    ; 000e4: s_mul_hi_u32 s20, s20, 0xaaaaaaab
    dd 0x8519872f    ; 000ec: s_lshr_b32 s25, s47, 7
    dd 0x85148614    ; 000f0: s_lshr_b32 s20, s20, 6
    dd 0xbf0a8232    ; 000f4: s_cmp_lt_u32 s50, 2
    dd 0x96141914    ; 000f8: s_mul_i32 s20, s20, s25
    dd 0xbfa20015    ; 000fc: s_cbranch_scc1 21
    dd 0xbe956514    ; 00100: s_cvt_f32_u32 s21, s20
    dd 0x81961480    ; 00104: s_sub_co_i32 s22, 0, s20
    dd 0xd6840015, 0x02010015    ; 00108: v_s_rcp_f32 s21, s21
    dd 0xa215ff15, 0x4f7ffffe    ; 00110: s_mul_f32 s21, s21, 0x4f7ffffe
    dd 0xbe956715    ; 00118: s_cvt_u32_f32 s21, s21
    dd 0x96161516    ; 0011c: s_mul_i32 s22, s22, s21
    dd 0x96961615    ; 00120: s_mul_hi_u32 s22, s21, s22
    dd 0x81151615    ; 00124: s_add_co_i32 s21, s21, s22
    dd 0x96951575    ; 00128: s_mul_hi_u32 s21, ttmp9, s21
    dd 0x96161415    ; 0012c: s_mul_i32 s22, s21, s20
    dd 0x81178115    ; 00130: s_add_co_i32 s23, s21, 1
    dd 0x81961675    ; 00134: s_sub_co_i32 s22, ttmp9, s22
    dd 0x81981416    ; 00138: s_sub_co_i32 s24, s22, s20
    dd 0xbf091416    ; 0013c: s_cmp_ge_u32 s22, s20
    dd 0x98151517    ; 00140: s_cselect_b32 s21, s23, s21
    dd 0x98161618    ; 00144: s_cselect_b32 s22, s24, s22
    dd 0x81178115    ; 00148: s_add_co_i32 s23, s21, 1
    dd 0xbf091416    ; 0014c: s_cmp_ge_u32 s22, s20
    dd 0x98421517    ; 00150: s_cselect_b32 s66, s23, s21
    dd 0xbe956519    ; 00154: s_cvt_f32_u32 s21, s25
    dd 0x81961980    ; 00158: s_sub_co_i32 s22, 0, s25
    dd 0x96141442    ; 0015c: s_mul_i32 s20, s66, s20
    dd 0xbec30080    ; 00160: s_mov_b32 s67, 0
    dd 0xd6840015, 0x02010015    ; 00164: v_s_rcp_f32 s21, s21
    dd 0x81941475    ; 0016c: s_sub_co_i32 s20, ttmp9, s20
    dd 0xbe970043    ; 00170: s_mov_b32 s23, s67
    dd 0xa215ff15, 0x4f7ffffe    ; 00174: s_mul_f32 s21, s21, 0x4f7ffffe
    dd 0xbe956715    ; 0017c: s_cvt_u32_f32 s21, s21
    dd 0x96161516    ; 00180: s_mul_i32 s22, s22, s21
    dd 0x96961615    ; 00184: s_mul_hi_u32 s22, s21, s22
    dd 0x81161615    ; 00188: s_add_co_i32 s22, s21, s22
    dd 0xbf068080    ; 0018c: s_cmp_eq_u32 0, 0
    dd 0xbe950043    ; 00190: s_mov_b32 s21, s67
    dd 0xbe804fc1    ; 00194: s_barrier_signal_isfirst -1
    dd 0xaa961614    ; 00198: s_mul_u64 s[22:23], s[20:21], s[22:23]
    dd 0xbf94ffff    ; 0019c: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 001a0: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 001a4: s_barrier_signal -3
    dd 0x96151917    ; 001a8: s_mul_i32 s21, s23, s25
    dd 0x85188554    ; 001ac: s_lshr_b32 s24, s84, 5
    dd 0x81951514    ; 001b0: s_sub_co_i32 s21, s20, s21
    dd 0x81168117    ; 001b4: s_add_co_i32 s22, s23, 1
    dd 0x819a1915    ; 001b8: s_sub_co_i32 s26, s21, s25
    dd 0xbf091915    ; 001bc: s_cmp_ge_u32 s21, s25
    dd 0xbf94fffd    ; 001c0: s_barrier_wait 0xfffd
    dd 0x98161716    ; 001c4: s_cselect_b32 s22, s22, s23
    dd 0x9815151a    ; 001c8: s_cselect_b32 s21, s26, s21
    dd 0x81178116    ; 001cc: s_add_co_i32 s23, s22, 1
    dd 0xbf091915    ; 001d0: s_cmp_ge_u32 s21, s25
    dd 0x98151617    ; 001d4: s_cselect_b32 s21, s23, s22
    dd 0x8b168f72    ; 001d8: s_and_b32 s22, ttmp6, 15
    dd 0x96171915    ; 001dc: s_mul_i32 s23, s21, s25
    dd 0x9699ff16, 0xaaaaaaab    ; 001e0: s_mul_hi_u32 s25, s22, 0xaaaaaaab
    dd 0x81941714    ; 001e8: s_sub_co_i32 s20, s20, s23
    dd 0x85198119    ; 001ec: s_lshr_b32 s25, s25, 1
    dd 0x96158315    ; 001f0: s_mul_i32 s21, s21, 3
    dd 0x96178319    ; 001f4: s_mul_i32 s23, s25, 3
    dd 0x84198619    ; 001f8: s_lshl_b32 s25, s25, 6
    dd 0x81961716    ; 001fc: s_sub_co_i32 s22, s22, s23
    dd 0x84148714    ; 00200: s_lshl_b32 s20, s20, 7
    dd 0x81151615    ; 00204: s_add_co_i32 s21, s21, s22
    dd 0x81321914    ; 00208: s_add_co_i32 s50, s20, s25
    dd 0x84161689    ; 0020c: s_lshl_b32 s22, 9, s22
    dd 0x84228515    ; 00210: s_lshl_b32 s34, s21, 5
    dd 0x84171787    ; 00214: s_lshl_b32 s23, 7, s23
    dd 0xbf06803f    ; 00218: s_cmp_eq_u32 s63, 0
    dd 0x98193f30    ; 0021c: s_cselect_b32 s25, s48, s63
    dd 0x8a95222e    ; 00220: s_max_u32 s21, s46, s34
    dd 0x85148530    ; 00224: s_lshr_b32 s20, s48, 5
    dd 0x81a12215    ; 00228: s_sub_co_i32 s33, s21, s34
    dd 0xbf068018    ; 0022c: s_cmp_eq_u32 s24, 0
    dd 0x984180c1    ; 00230: s_cselect_b32 s65, -1, 0
    dd 0xbf08222e    ; 00234: s_cmp_gt_u32 s46, s34
    dd 0x985080c1    ; 00238: s_cselect_b32 s80, -1, 0
    dd 0x8b155041    ; 0023c: s_and_b32 s21, s65, s80
    dd 0x8b157e15    ; 00240: s_and_b32 s21, s21, exec_lo
    dd 0xbfa1001e    ; 00244: s_cbranch_scc0 30
    dd 0xbea30080    ; 00248: s_mov_b32 s35, 0
    dd 0x851a8519    ; 0024c: s_lshr_b32 s26, s25, 5
    dd 0xbe9b0023    ; 00250: s_mov_b32 s27, s35
    dd 0xaa9e4236    ; 00254: s_mul_u64 s[30:31], s[54:55], s[66:67]
    dd 0xaaaa221a    ; 00258: s_mul_u64 s[42:43], s[26:27], s[34:35]
    dd 0x84459014    ; 0025c: s_lshl_b32 s69, s20, 16
    dd 0xa994262a    ; 00260: s_add_nc_u64 s[20:21], s[42:43], s[38:39]
    dd 0xbe9d00ff, 0x0003ca00    ; 00264: s_mov_b32 s29, 0x3ca00
    dd 0xa99e1e14    ; 0026c: s_add_nc_u64 s[30:31], s[20:21], s[30:31]
    dd 0xbe9c0081    ; 00270: s_mov_b32 s28, 1
    dd 0x8b14ff1f, 0x01ffffff    ; 00274: s_and_b32 s20, s31, 0x1ffffff
    dd 0x8c44ff16, 0x00200000    ; 0027c: s_or_b32 s68, s22, 0x200000
    dd 0x84469021    ; 00284: s_lshl_b32 s70, s33, 16
    dd 0xbeca00ff, 0x00010000    ; 00288: s_mov_b32 s74, 0x10000
    dd 0xbec800a0    ; 00290: s_mov_b32 s72, 32
    dd 0x8c1fff14, 0x80000000    ; 00294: s_or_b32 s31, s20, 0x80000000
    dd 0xbec700ff, 0x00a00000    ; 0029c: s_mov_b32 s71, 0xa00000
    dd 0xbec9001a    ; 002a4: s_mov_b32 s73, s26
    dd 0xbecb0023    ; 002a8: s_mov_b32 s75, s35
    dd 0xd0710001, 0x7c000000, 0x7c7c441c    ; 002ac: tensor_load_to_lds s[28:31], s[68:75]
    dd 0x7e000000    ; 002b8: v_nop
    dd 0xbfa0001f    ; 002bc: s_branch 31
    dd 0xbf078218    ; 002c0: s_cmp_lg_u32 s24, 2
    dd 0xbec80082    ; 002c4: s_mov_b32 s72, 2
    dd 0xbfa2001c    ; 002c8: s_cbranch_scc1 28
    dd 0xbecb0080    ; 002cc: s_mov_b32 s75, 0
    dd 0x854a8532    ; 002d0: s_lshr_b32 s74, s50, 5
    dd 0xbe95004b    ; 002d4: s_mov_b32 s21, s75
    dd 0xaa9a423a    ; 002d8: s_mul_u64 s[26:27], s[58:59], s[66:67]
    dd 0xaa9e4a14    ; 002dc: s_mul_u64 s[30:31], s[20:21], s[74:75]
    dd 0xbe9d00ff, 0x0003de00    ; 002e0: s_mov_b32 s29, 0x3de00
    dd 0xa99e2a1e    ; 002e8: s_add_nc_u64 s[30:31], s[30:31], s[42:43]
    dd 0xbe9c0081    ; 002ec: s_mov_b32 s28, 1
    dd 0xa99e1a1e    ; 002f0: s_add_nc_u64 s[30:31], s[30:31], s[26:27]
    dd 0x8c44ff17, 0x00200000    ; 002f4: s_or_b32 s68, s23, 0x200000
    dd 0x8b15ff1f, 0x01ffffff    ; 002fc: s_and_b32 s21, s31, 0x1ffffff
    dd 0x84459014    ; 00304: s_lshl_b32 s69, s20, 16
    dd 0xbec700ff, 0x00a00000    ; 00308: s_mov_b32 s71, 0xa00000
    dd 0xbec600ff, 0x00020000    ; 00310: s_mov_b32 s70, 0x20000
    dd 0xbeca00ff, 0x00010000    ; 00318: s_mov_b32 s74, 0x10000
    dd 0x8c1fff15, 0x80000000    ; 00320: s_or_b32 s31, s21, 0x80000000
    dd 0xbec90014    ; 00328: s_mov_b32 s73, s20
    dd 0xd0710001, 0x7c400000, 0x7c7c441c    ; 0032c: tensor_load_to_lds s[28:31], s[68:75] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 00338: v_nop
    dd 0x8b448118    ; 0033c: s_and_b32 s68, s24, 1
    dd 0xbeab0080    ; 00340: s_mov_b32 s43, 0
    dd 0x84238444    ; 00344: s_lshl_b32 s35, s68, 4
    dd 0xbe940019    ; 00348: s_mov_b32 s20, s25
    dd 0x8c2a2322    ; 0034c: s_or_b32 s42, s34, s35
    dd 0xbe95002b    ; 00350: s_mov_b32 s21, s43
    dd 0x84188144    ; 00354: s_lshl_b32 s24, s68, 1
    dd 0x851c8432    ; 00358: s_lshr_b32 s28, s50, 4
    dd 0xaa942a14    ; 0035c: s_mul_u64 s[20:21], s[20:21], s[42:43]
    dd 0x8c2a181c    ; 00360: s_or_b32 s42, s28, s24
    dd 0x841c8430    ; 00364: s_lshl_b32 s28, s48, 4
    dd 0xbf0ac054    ; 00368: s_cmp_lt_u32 s84, 64
    dd 0xbe9d002b    ; 0036c: s_mov_b32 s29, s43
    dd 0x985180c1    ; 00370: s_cselect_b32 s81, -1, 0
    dd 0xbf0aff54, 0x00000080    ; 00374: s_cmp_lt_u32 s84, 0x80
    dd 0xaa9a4234    ; 0037c: s_mul_u64 s[26:27], s[52:53], s[66:67]
    dd 0xa9942414    ; 00380: s_add_nc_u64 s[20:21], s[20:21], s[36:37]
    dd 0xaa9e2a1c    ; 00384: s_mul_u64 s[30:31], s[28:29], s[42:43]
    dd 0x985280c1    ; 00388: s_cselect_b32 s82, -1, 0
    dd 0x841d8e44    ; 0038c: s_lshl_b32 s29, s68, 14
    dd 0x8c24ff17, 0x00200000    ; 00390: s_or_b32 s36, s23, 0x200000
    dd 0xa9be1a14    ; 00398: s_add_nc_u64 s[62:63], s[20:21], s[26:27]
    dd 0xaa944238    ; 0039c: s_mul_u64 s[20:21], s[56:57], s[66:67]
    dd 0xa99a281e    ; 003a0: s_add_nc_u64 s[26:27], s[30:31], s[40:41]
    dd 0xbf082321    ; 003a4: s_cmp_gt_u32 s33, s35
    dd 0xa9ce141a    ; 003a8: s_add_nc_u64 s[78:79], s[26:27], s[20:21]
    dd 0x985380c1    ; 003ac: s_cselect_b32 s83, -1, 0
    dd 0x81952321    ; 003b0: s_sub_co_i32 s21, s33, s35
    dd 0xb8442100    ; 003b4: s_mulk_i32 s68, 0x2100
    dd 0x8c14ff16, 0x07b00000    ; 003b8: s_or_b32 s20, s22, 0x7b00000
    dd 0x84169015    ; 003c0: s_lshl_b32 s22, s21, 16
    dd 0xbeaa00ff, 0x00010000    ; 003c4: s_mov_b32 s42, 0x10000
    dd 0xbea50484    ; 003cc: s_brev_b32 s37, 4
    dd 0xbe9504c0    ; 003d0: s_brev_b32 s21, 64
    dd 0x8c35ff44, 0x00028000    ; 003d4: s_or_b32 s53, s68, 0x28000
    dd 0xbe980090    ; 003dc: s_mov_b32 s24, 16
    dd 0xbf08bf54    ; 003e0: s_cmp_gt_u32 s84, 63
    dd 0xbea80082    ; 003e4: s_mov_b32 s40, 2
    dd 0xbea600ff, 0x00020000    ; 003e8: s_mov_b32 s38, 0x20000
    dd 0xbea70025    ; 003f0: s_mov_b32 s39, s37
    dd 0xbea9001c    ; 003f4: s_mov_b32 s41, s28
    dd 0xbe970015    ; 003f8: s_mov_b32 s23, s21
    dd 0xbe9a002a    ; 003fc: s_mov_b32 s26, s42
    dd 0xbe9b002b    ; 00400: s_mov_b32 s27, s43
    dd 0xbfa2000f    ; 00404: s_cbranch_scc1 15
    dd 0x8b1c7e53    ; 00408: s_and_b32 s28, s83, exec_lo
    dd 0xbfa1001a    ; 0040c: s_cbranch_scc0 26
    dd 0x8b1cff3f, 0x01ffffff    ; 00410: s_and_b32 s28, s63, 0x1ffffff
    dd 0xbeb40081    ; 00418: s_mov_b32 s52, 1
    dd 0x8c37ff1c, 0x80000000    ; 0041c: s_or_b32 s55, s28, 0x80000000
    dd 0xbeb6003e    ; 00424: s_mov_b32 s54, s62
    dd 0x7e000000    ; 00428: v_nop
    dd 0xbfcb000a    ; 0042c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1434    ; 00430: tensor_load_to_lds s[52:55], s[20:27]
    dd 0x7e000000    ; 0043c: v_nop
    dd 0xbfa0000d    ; 00440: s_branch 13
    dd 0x8b1c7e52    ; 00444: s_and_b32 s28, s82, exec_lo
    dd 0xbfa1000b    ; 00448: s_cbranch_scc0 11
    dd 0x8b1eff4f, 0x01ffffff    ; 0044c: s_and_b32 s30, s79, 0x1ffffff
    dd 0xbe9c0081    ; 00454: s_mov_b32 s28, 1
    dd 0x8c1fff1e, 0x80000000    ; 00458: s_or_b32 s31, s30, 0x80000000
    dd 0xbe9e004e    ; 00460: s_mov_b32 s30, s78
    dd 0xbfcb000a    ; 00464: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c241c    ; 00468: tensor_load_to_lds s[28:31], s[36:43] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 00474: v_nop
    dd 0x8b6a517e    ; 00478: s_and_b32 vcc_lo, exec_lo, s81
    dd 0xbfa30012    ; 0047c: s_cbranch_vccz 18
    dd 0xbeb80081    ; 00480: s_mov_b32 s56, 1
    dd 0x8b1c7e53    ; 00484: s_and_b32 s28, s83, exec_lo
    dd 0xbfa1001f    ; 00488: s_cbranch_scc0 31
    dd 0xa9baff3e, 0x00000200    ; 0048c: s_add_nc_u64 s[58:59], s[62:63], 0x200
    dd 0x8139ff44, 0x0002c200    ; 00494: s_add_co_i32 s57, s68, 0x2c200
    dd 0x8b1cff3b, 0x01ffffff    ; 0049c: s_and_b32 s28, s59, 0x1ffffff
    dd 0x8c3bff1c, 0x80000000    ; 004a4: s_or_b32 s59, s28, 0x80000000
    dd 0x7e000000    ; 004ac: v_nop
    dd 0xbfcb000a    ; 004b0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1438    ; 004b4: tensor_load_to_lds s[56:59], s[20:27]
    dd 0x7e000000    ; 004c0: v_nop
    dd 0xbfa00010    ; 004c4: s_branch 16
    dd 0xbeb80081    ; 004c8: s_mov_b32 s56, 1
    dd 0x8b1c7e52    ; 004cc: s_and_b32 s28, s82, exec_lo
    dd 0xbfa1000d    ; 004d0: s_cbranch_scc0 13
    dd 0xa9baff4e, 0x00002000    ; 004d4: s_add_nc_u64 s[58:59], s[78:79], 0x2000
    dd 0x8c39ff1d, 0x00008000    ; 004dc: s_or_b32 s57, s29, 0x8000
    dd 0x8b1cff3b, 0x01ffffff    ; 004e4: s_and_b32 s28, s59, 0x1ffffff
    dd 0x8c3bff1c, 0x80000000    ; 004ec: s_or_b32 s59, s28, 0x80000000
    dd 0xbfcb000a    ; 004f4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c2438    ; 004f8: tensor_load_to_lds s[56:59], s[36:43] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 00504: v_nop
    dd 0x8b6a517e    ; 00508: s_and_b32 vcc_lo, exec_lo, s81
    dd 0xbfa30011    ; 0050c: s_cbranch_vccz 17
    dd 0x8b1c7e53    ; 00510: s_and_b32 s28, s83, exec_lo
    dd 0xbfa1001e    ; 00514: s_cbranch_scc0 30
    dd 0xa9baff3e, 0x00000400    ; 00518: s_add_nc_u64 s[58:59], s[62:63], 0x400
    dd 0x8139ff44, 0x00030400    ; 00520: s_add_co_i32 s57, s68, 0x30400
    dd 0x8b1cff3b, 0x01ffffff    ; 00528: s_and_b32 s28, s59, 0x1ffffff
    dd 0x8c3bff1c, 0x80000000    ; 00530: s_or_b32 s59, s28, 0x80000000
    dd 0x7e000000    ; 00538: v_nop
    dd 0xbfcb000a    ; 0053c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1438    ; 00540: tensor_load_to_lds s[56:59], s[20:27]
    dd 0x7e000000    ; 0054c: v_nop
    dd 0xbfa0000f    ; 00550: s_branch 15
    dd 0x8b1c7e52    ; 00554: s_and_b32 s28, s82, exec_lo
    dd 0xbfa1000d    ; 00558: s_cbranch_scc0 13
    dd 0xa9baff4e, 0x00004000    ; 0055c: s_add_nc_u64 s[58:59], s[78:79], 0x4000
    dd 0x8c39ff1d, 0x00010000    ; 00564: s_or_b32 s57, s29, 0x10000
    dd 0x8b1cff3b, 0x01ffffff    ; 0056c: s_and_b32 s28, s59, 0x1ffffff
    dd 0x8c3bff1c, 0x80000000    ; 00574: s_or_b32 s59, s28, 0x80000000
    dd 0xbfcb000a    ; 0057c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c2438    ; 00580: tensor_load_to_lds s[56:59], s[36:43] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 0058c: v_nop
    dd 0x8b6a517e    ; 00590: s_and_b32 vcc_lo, exec_lo, s81
    dd 0xbfa30011    ; 00594: s_cbranch_vccz 17
    dd 0x8b1c7e53    ; 00598: s_and_b32 s28, s83, exec_lo
    dd 0xbfa1001e    ; 0059c: s_cbranch_scc0 30
    dd 0xa9baff3e, 0x00000600    ; 005a0: s_add_nc_u64 s[58:59], s[62:63], 0x600
    dd 0x8139ff44, 0x00034600    ; 005a8: s_add_co_i32 s57, s68, 0x34600
    dd 0x8b1cff3b, 0x01ffffff    ; 005b0: s_and_b32 s28, s59, 0x1ffffff
    dd 0x8c3bff1c, 0x80000000    ; 005b8: s_or_b32 s59, s28, 0x80000000
    dd 0x7e000000    ; 005c0: v_nop
    dd 0xbfcb000a    ; 005c4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1438    ; 005c8: tensor_load_to_lds s[56:59], s[20:27]
    dd 0x7e000000    ; 005d4: v_nop
    dd 0xbfa0000f    ; 005d8: s_branch 15
    dd 0x8b1c7e52    ; 005dc: s_and_b32 s28, s82, exec_lo
    dd 0xbfa1000d    ; 005e0: s_cbranch_scc0 13
    dd 0xa9baff4e, 0x00006000    ; 005e4: s_add_nc_u64 s[58:59], s[78:79], 0x6000
    dd 0x8c39ff1d, 0x00018000    ; 005ec: s_or_b32 s57, s29, 0x18000
    dd 0x8b1cff3b, 0x01ffffff    ; 005f4: s_and_b32 s28, s59, 0x1ffffff
    dd 0x8c3bff1c, 0x80000000    ; 005fc: s_or_b32 s59, s28, 0x80000000
    dd 0xbfcb000a    ; 00604: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c2438    ; 00608: tensor_load_to_lds s[56:59], s[36:43] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 00614: v_nop
    dd 0xcf212080, 0x0000009f, 0x5640004a    ; 00618: v_dual_mov_b32 v74, 0 :: v_dual_bitop2_b32 v86, 31, v0 bitop3:0x40
    dd 0x36aa008f    ; 00624: v_and_b32_e32 v85, 15, v0
    dd 0xcf212080, 0x00000090, 0x5440004c    ; 00628: v_dual_mov_b32 v76, 0 :: v_dual_bitop2_b32 v84, 16, v0 bitop3:0x40
    dd 0x3004ac84    ; 00634: v_lshlrev_b32_e32 v2, 4, v86
    dd 0xa9baff4e, 0x00008000    ; 00638: s_add_nc_u64 s[58:59], s[78:79], 0x8000
    dd 0xcf212080, 0x00000023, 0x5354554b    ; 00640: v_dual_mov_b32 v75, 0 :: v_dual_bitop2_b32 v83, s35, v85 bitop3:0x54
    dd 0x8b1eff3b, 0x01ffffff    ; 0064c: s_and_b32 s30, s59, 0x1ffffff
    dd 0x851c8654    ; 00654: s_lshr_b32 s28, s84, 6
    dd 0x8c3bff1e, 0x80000000    ; 00658: s_or_b32 s59, s30, 0x80000000
    dd 0xd60b0001, 0x0551ff53, 0x00000210    ; 00660: v_mad_u32_u24 v1, v83, 0x210, v84
    dd 0xb01e00a0    ; 0066c: s_movk_i32 s30, 0xa0
    dd 0xa9c6ff3e, 0x00000800    ; 00670: s_add_nc_u64 s[70:71], s[62:63], 0x800
    dd 0xd6560058, 0x04091c1c    ; 00678: v_lshl_or_b32 v88, s28, 14, v2
    dd 0xd60b0059, 0x03fc3d53, 0x0003ca00    ; 00680: v_mad_u32_u24 v89, v83, s30, 0x3ca00
    dd 0xbe9e00ff, 0x00028000    ; 0068c: s_mov_b32 s30, 0x28000
    dd 0xcf212080, 0x0000001e, 0x5754014d    ; 00694: v_dual_mov_b32 v77, 0 :: v_dual_bitop2_b32 v87, s30, v1 bitop3:0x54
    dd 0xca100080, 0x4e4e0080    ; 006a0: v_dual_mov_b32 v78, 0 :: v_dual_mov_b32 v79, 0
    dd 0xca100080, 0x50500080    ; 006a8: v_dual_mov_b32 v80, 0 :: v_dual_mov_b32 v81, 0
    dd 0xca100080, 0x42420080    ; 006b0: v_dual_mov_b32 v66, 0 :: v_dual_mov_b32 v67, 0
    dd 0xca100080, 0x44440080    ; 006b8: v_dual_mov_b32 v68, 0 :: v_dual_mov_b32 v69, 0
    dd 0xca100080, 0x46460080    ; 006c0: v_dual_mov_b32 v70, 0 :: v_dual_mov_b32 v71, 0
    dd 0xca100080, 0x48480080    ; 006c8: v_dual_mov_b32 v72, 0 :: v_dual_mov_b32 v73, 0
    dd 0x85308930    ; 006d0: s_lshr_b32 s48, s48, 9
    dd 0xbfcb0003    ; 006d4: s_wait_tensorcnt 0x3
    dd 0x8b1fff47, 0x01ffffff    ; 006d8: s_and_b32 s31, s71, 0x1ffffff
    dd 0x9634ff1c, 0x000000a0    ; 006e0: s_mul_i32 s52, s28, 0xa0
    dd 0x8c47ff1f, 0x80000000    ; 006e8: s_or_b32 s71, s31, 0x80000000
    dd 0xbec90084    ; 006f0: s_mov_b32 s73, 4
    dd 0x8c34ff34, 0x0003de00    ; 006f4: s_or_b32 s52, s52, 0x3de00
    dd 0x8136c130    ; 006fc: s_add_co_i32 s54, s48, -1
    dd 0xbec80081    ; 00700: s_mov_b32 s72, 1
    dd 0xbec40081    ; 00704: s_mov_b32 s68, 1
    dd 0xbe9f0080    ; 00708: s_mov_b32 s31, 0
    dd 0xbeb70080    ; 0070c: s_mov_b32 s55, 0
    dd 0xbed40080    ; 00710: s_mov_b32 s84, 0
    dd 0xbe804ec1    ; 00714: s_barrier_signal -1
    dd 0xbfa0000c    ; 00718: s_branch 12
    dd 0xbfcb0003    ; 0071c: s_wait_tensorcnt 0x3
    dd 0xbe804ec1    ; 00720: s_barrier_signal -1
    dd 0xcc350000, 0x02020352, 0xcc330042, 0x050a4502    ; 00724: v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[2:17], v[34:49], v[66:73], v82, v1
    dd 0x811e8154    ; 00734: s_add_co_i32 s30, s84, 1
    dd 0xbec90054    ; 00738: s_mov_b32 s73, s84
    dd 0xbf07851e    ; 0073c: s_cmp_lg_u32 s30, 5
    dd 0x9854801e    ; 00740: s_cselect_b32 s84, s30, 0
    dd 0xbf063037    ; 00744: s_cmp_eq_u32 s55, s48
    dd 0xbfa20101    ; 00748: s_cbranch_scc1 257
    dd 0x811e8437    ; 0074c: s_add_co_i32 s30, s55, 4
    dd 0xbf068037    ; 00750: s_cmp_eq_u32 s55, 0
    dd 0xbf94ffff    ; 00754: s_barrier_wait 0xffff
    dd 0x984a80c1    ; 00758: s_cselect_b32 s74, -1, 0
    dd 0xbf078037    ; 0075c: s_cmp_lg_u32 s55, 0
    dd 0xbfa10004    ; 00760: s_cbranch_scc0 4
    dd 0x8b397e41    ; 00764: s_and_b32 s57, s65, exec_lo
    dd 0xbfa1001a    ; 00768: s_cbranch_scc0 26
    dd 0xbe804ec3    ; 0076c: s_barrier_signal -3
    dd 0xbfa00018    ; 00770: s_branch 24
    dd 0xbf09301e    ; 00774: s_cmp_ge_u32 s30, s48
    dd 0xbfa20016    ; 00778: s_cbranch_scc1 22
    dd 0x8b39517e    ; 0077c: s_and_b32 s57, exec_lo, s81
    dd 0xbfa1000b    ; 00780: s_cbranch_scc0 11
    dd 0x8b397e53    ; 00784: s_and_b32 s57, s83, exec_lo
    dd 0xbfa10012    ; 00788: s_cbranch_scc0 18
    dd 0x9639ff49, 0x00004200    ; 0078c: s_mul_i32 s57, s73, 0x4200
    dd 0x81453539    ; 00794: s_add_co_i32 s69, s57, s53
    dd 0xbfcb000a    ; 00798: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1444    ; 0079c: tensor_load_to_lds s[68:71], s[20:27]
    dd 0x7e000000    ; 007a8: v_nop
    dd 0xbfa00009    ; 007ac: s_branch 9
    dd 0x8b397e52    ; 007b0: s_and_b32 s57, s82, exec_lo
    dd 0xbfa10007    ; 007b4: s_cbranch_scc0 7
    dd 0x84398f49    ; 007b8: s_lshl_b32 s57, s73, 15
    dd 0x8c391d39    ; 007bc: s_or_b32 s57, s57, s29
    dd 0xbfcb000a    ; 007c0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c2438    ; 007c4: tensor_load_to_lds s[56:59], s[36:43] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 007d0: v_nop
    dd 0x84458437    ; 007d4: s_lshl_b32 s69, s55, 4
    dd 0xd656005a, 0x05611e54    ; 007d8: v_lshl_or_b32 v90, s84, 15, v88
    dd 0x81394534    ; 007e0: s_add_co_i32 s57, s52, s69
    dd 0xd635005b, 0x055dfe54, 0x00004200    ; 007e4: v_mad_u32 v91, s84, 0x4200, v87
    dd 0xcf210039, 0x00000045, 0x5c005912    ; 007f0: v_dual_mov_b32 v18, s57 :: v_dual_add_nc_u32 v92, s69, v89
    dd 0x8b6a4a7e    ; 007fc: s_and_b32 vcc_lo, exec_lo, s74
    dd 0xd8d80000, 0x0100005c    ; 00800: ds_load_b32 v1, v92
    dd 0xdbfc0000, 0x2200005a    ; 00808: ds_load_b128 v[34:37], v90
    dd 0xdbfc0200, 0x2600005a    ; 00810: ds_load_b128 v[38:41], v90 offset:512
    dd 0xdbfc0400, 0x2a00005a    ; 00818: ds_load_b128 v[42:45], v90 offset:1024
    dd 0xdbfc0600, 0x2e00005a    ; 00820: ds_load_b128 v[46:49], v90 offset:1536
    dd 0xdbfc0000, 0x0200005b    ; 00828: ds_load_b128 v[2:5], v91
    dd 0xdbfc0020, 0x0600005b    ; 00830: ds_load_b128 v[6:9], v91 offset:32
    dd 0xdbfc0040, 0x0a00005b    ; 00838: ds_load_b128 v[10:13], v91 offset:64
    dd 0xdbfc0060, 0x0e00005b    ; 00840: ds_load_b128 v[14:17], v91 offset:96
    dd 0xd8d80000, 0x32000012    ; 00848: ds_load_b32 v50, v18
    dd 0xbfc60000    ; 00850: s_wait_dscnt 0x0
    dd 0xd8d80000, 0x52000012    ; 00854: ds_load_b32 v82, v18
    dd 0xdbfc2600, 0x1e00005a    ; 0085c: ds_load_b128 v[30:33], v90 offset:9728
    dd 0xdbfc2400, 0x1a00005a    ; 00864: ds_load_b128 v[26:29], v90 offset:9216
    dd 0xdbfc2200, 0x1600005a    ; 0086c: ds_load_b128 v[22:25], v90 offset:8704
    dd 0xdbfc2000, 0x1200005a    ; 00874: ds_load_b128 v[18:21], v90 offset:8192
    dd 0xbfc60004    ; 0087c: s_wait_dscnt 0x4
    dd 0xcc350000, 0x02020332, 0xcc33004a, 0x052a0522    ; 00880: v_wmma_scale_f32_16x16x128_f8f6f4 v[74:81], v[34:49], v[2:17], v[74:81], v50, v1
    dd 0xbfa40023    ; 00890: s_cbranch_vccnz 35
    dd 0xbf94fffd    ; 00894: s_barrier_wait 0xfffd
    dd 0xbf09301e    ; 00898: s_cmp_ge_u32 s30, s48
    dd 0xbfa20020    ; 0089c: s_cbranch_scc1 32
    dd 0x8b6a517e    ; 008a0: s_and_b32 vcc_lo, exec_lo, s81
    dd 0xbfa30010    ; 008a4: s_cbranch_vccz 16
    dd 0x8b457e53    ; 008a8: s_and_b32 s69, s83, exec_lo
    dd 0xbfa1001c    ; 008ac: s_cbranch_scc0 28
    dd 0x84ca891e    ; 008b0: s_lshl_b64 s[74:75], s[30:31], 9
    dd 0x9645ff49, 0x00004200    ; 008b4: s_mul_i32 s69, s73, 0x4200
    dd 0xa9ca4a3e    ; 008bc: s_add_nc_u64 s[74:75], s[62:63], s[74:75]
    dd 0x81493545    ; 008c0: s_add_co_i32 s73, s69, s53
    dd 0x8b4bff4b, 0x01ffffff    ; 008c4: s_and_b32 s75, s75, 0x1ffffff
    dd 0xbecb129f    ; 008cc: s_bitset1_b32 s75, 31
    dd 0xbfcb000a    ; 008d0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1448    ; 008d4: tensor_load_to_lds s[72:75], s[20:27]
    dd 0x7e000000    ; 008e0: v_nop
    dd 0xbfa0000e    ; 008e4: s_branch 14
    dd 0x8b457e52    ; 008e8: s_and_b32 s69, s82, exec_lo
    dd 0xbfa1000c    ; 008ec: s_cbranch_scc0 12
    dd 0x84ca8d1e    ; 008f0: s_lshl_b64 s[74:75], s[30:31], 13
    dd 0x84458f49    ; 008f4: s_lshl_b32 s69, s73, 15
    dd 0xa9ca4a4e    ; 008f8: s_add_nc_u64 s[74:75], s[78:79], s[74:75]
    dd 0x8c491d45    ; 008fc: s_or_b32 s73, s69, s29
    dd 0x8b4bff4b, 0x01ffffff    ; 00900: s_and_b32 s75, s75, 0x1ffffff
    dd 0xbecb129f    ; 00908: s_bitset1_b32 s75, 31
    dd 0xbfcb000a    ; 0090c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c2448    ; 00910: tensor_load_to_lds s[72:75], s[36:43] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 0091c: v_nop
    dd 0x7ec20239    ; 00920: v_mov_b32_e32 v97, s57
    dd 0xbfc60000    ; 00924: s_wait_dscnt 0x0
    dd 0xcc350000, 0x02020352, 0xcc330042, 0x050a0512    ; 00928: v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[18:33], v[2:17], v[66:73], v82, v1
    dd 0x81378137    ; 00938: s_add_co_i32 s55, s55, 1
    dd 0xd8d80004, 0x5d000061    ; 0093c: ds_load_b32 v93, v97 offset:4
    dd 0xd8d80004, 0x5e00005c    ; 00944: ds_load_b32 v94, v92 offset:4
    dd 0xdbfc0e00, 0x3e00005a    ; 0094c: ds_load_b128 v[62:65], v90 offset:3584
    dd 0xdbfc0c00, 0x3a00005a    ; 00954: ds_load_b128 v[58:61], v90 offset:3072
    dd 0xdbfc0a00, 0x3600005a    ; 0095c: ds_load_b128 v[54:57], v90 offset:2560
    dd 0xdbfc0800, 0x3200005a    ; 00964: ds_load_b128 v[50:53], v90 offset:2048
    dd 0xdbfc00e0, 0x2e00005b    ; 0096c: ds_load_b128 v[46:49], v91 offset:224
    dd 0xdbfc00c0, 0x2a00005b    ; 00974: ds_load_b128 v[42:45], v91 offset:192
    dd 0xdbfc0080, 0x2200005b    ; 0097c: ds_load_b128 v[34:37], v91 offset:128
    dd 0xdbfc00a0, 0x2600005b    ; 00984: ds_load_b128 v[38:41], v91 offset:160
    dd 0xbf093037    ; 0098c: s_cmp_ge_u32 s55, s48
    dd 0xbfc60009    ; 00990: s_wait_dscnt 0x9
    dd 0xd8d80004, 0x5f000061    ; 00994: ds_load_b32 v95, v97 offset:4
    dd 0xdbfc2e00, 0x1e00005a    ; 0099c: ds_load_b128 v[30:33], v90 offset:11776
    dd 0xdbfc2c00, 0x1a00005a    ; 009a4: ds_load_b128 v[26:29], v90 offset:11264
    dd 0xdbfc2a00, 0x1600005a    ; 009ac: ds_load_b128 v[22:25], v90 offset:10752
    dd 0xdbfc2800, 0x1200005a    ; 009b4: ds_load_b128 v[18:21], v90 offset:10240
    dd 0xbfc60004    ; 009bc: s_wait_dscnt 0x4
    dd 0xd8d80008, 0x52000061    ; 009c0: ds_load_b32 v82, v97 offset:8
    dd 0xd8d80008, 0x6000005c    ; 009c8: ds_load_b32 v96, v92 offset:8
    dd 0xcc350000, 0x0202bd5d, 0xcc33004a, 0x052a4532    ; 009d0: v_wmma_scale_f32_16x16x128_f8f6f4 v[74:81], v[50:65], v[34:49], v[74:81], v93, v94
    dd 0xdbfc1600, 0x3e00005a    ; 009e0: ds_load_b128 v[62:65], v90 offset:5632
    dd 0xdbfc1400, 0x3a00005a    ; 009e8: ds_load_b128 v[58:61], v90 offset:5120
    dd 0xdbfc1200, 0x3600005a    ; 009f0: ds_load_b128 v[54:57], v90 offset:4608
    dd 0xdbfc1000, 0x3200005a    ; 009f8: ds_load_b128 v[50:53], v90 offset:4096
    dd 0xdbfc0160, 0x0e00005b    ; 00a00: ds_load_b128 v[14:17], v91 offset:352
    dd 0xdbfc0140, 0x0a00005b    ; 00a08: ds_load_b128 v[10:13], v91 offset:320
    dd 0xdbfc0100, 0x0200005b    ; 00a10: ds_load_b128 v[2:5], v91 offset:256
    dd 0xdbfc0120, 0x0600005b    ; 00a18: ds_load_b128 v[6:9], v91 offset:288
    dd 0xbfc60009    ; 00a20: s_wait_dscnt 0x9
    dd 0xd8d80008, 0x5d000061    ; 00a24: ds_load_b32 v93, v97 offset:8
    dd 0xcc350000, 0x0202bd5f, 0xcc330042, 0x050a4512    ; 00a2c: v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[18:33], v[34:49], v[66:73], v95, v94
    dd 0xdbfc3600, 0x1e00005a    ; 00a3c: ds_load_b128 v[30:33], v90 offset:13824
    dd 0xdbfc3400, 0x1a00005a    ; 00a44: ds_load_b128 v[26:29], v90 offset:13312
    dd 0xdbfc3200, 0x1600005a    ; 00a4c: ds_load_b128 v[22:25], v90 offset:12800
    dd 0xdbfc3000, 0x1200005a    ; 00a54: ds_load_b128 v[18:21], v90 offset:12288
    dd 0xbfc60004    ; 00a5c: s_wait_dscnt 0x4
    dd 0xd8d8000c, 0x5e000061    ; 00a60: ds_load_b32 v94, v97 offset:12
    dd 0xd8d8000c, 0x0100005c    ; 00a68: ds_load_b32 v1, v92 offset:12
    dd 0xcc350000, 0x0202c152, 0xcc33004a, 0x052a0532    ; 00a70: v_wmma_scale_f32_16x16x128_f8f6f4 v[74:81], v[50:65], v[2:17], v[74:81], v82, v96
    dd 0xdbfc1e00, 0x3e00005a    ; 00a80: ds_load_b128 v[62:65], v90 offset:7680
    dd 0xdbfc1c00, 0x3a00005a    ; 00a88: ds_load_b128 v[58:61], v90 offset:7168
    dd 0xdbfc1a00, 0x3600005a    ; 00a90: ds_load_b128 v[54:57], v90 offset:6656
    dd 0xdbfc1800, 0x3200005a    ; 00a98: ds_load_b128 v[50:53], v90 offset:6144
    dd 0xdbfc01e0, 0x2e00005b    ; 00aa0: ds_load_b128 v[46:49], v91 offset:480
    dd 0xdbfc01c0, 0x2a00005b    ; 00aa8: ds_load_b128 v[42:45], v91 offset:448
    dd 0xdbfc0180, 0x2200005b    ; 00ab0: ds_load_b128 v[34:37], v91 offset:384
    dd 0xdbfc01a0, 0x2600005b    ; 00ab8: ds_load_b128 v[38:41], v91 offset:416
    dd 0xbfc60009    ; 00ac0: s_wait_dscnt 0x9
    dd 0xcc350000, 0x0202c15d, 0xcc330042, 0x050a0512    ; 00ac4: v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[18:33], v[2:17], v[66:73], v93, v96
    dd 0xdbfc3e00, 0x0e00005a    ; 00ad4: ds_load_b128 v[14:17], v90 offset:15872
    dd 0xdbfc3c00, 0x0a00005a    ; 00adc: ds_load_b128 v[10:13], v90 offset:15360
    dd 0xdbfc3a00, 0x0600005a    ; 00ae4: ds_load_b128 v[6:9], v90 offset:14848
    dd 0xdbfc3800, 0x0200005a    ; 00aec: ds_load_b128 v[2:5], v90 offset:14336
    dd 0xd8d8000c, 0x52000061    ; 00af4: ds_load_b32 v82, v97 offset:12
    dd 0xbfc60000    ; 00afc: s_wait_dscnt 0x0
    dd 0xbfc60000    ; 00b00: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202035e, 0xcc33004a, 0x052a4532    ; 00b04: v_wmma_scale_f32_16x16x128_f8f6f4 v[74:81], v[50:65], v[34:49], v[74:81], v94, v1
    dd 0xbfa2ff03    ; 00b14: s_cbranch_scc1 65283
    dd 0x899e361e    ; 00b18: s_min_u32 s30, s30, s54
    dd 0x819e371e    ; 00b1c: s_sub_co_i32 s30, s30, s55
    dd 0xbf08821e    ; 00b20: s_cmp_gt_u32 s30, 2
    dd 0xbfa2fefd    ; 00b24: s_cbranch_scc1 65277
    dd 0xbf02811e    ; 00b28: s_cmp_gt_i32 s30, 1
    dd 0xbfa20004    ; 00b2c: s_cbranch_scc1 4
    dd 0xbf07811e    ; 00b30: s_cmp_lg_u32 s30, 1
    dd 0xbfa20004    ; 00b34: s_cbranch_scc1 4
    dd 0xbfcb0001    ; 00b38: s_wait_tensorcnt 0x1
    dd 0xbfa0fef8    ; 00b3c: s_branch 65272
    dd 0xbfcb0002    ; 00b40: s_wait_tensorcnt 0x2
    dd 0xbfa0fef6    ; 00b44: s_branch 65270
    dd 0xbfcb0000    ; 00b48: s_wait_tensorcnt 0x0
    dd 0xbfa0fef4    ; 00b4c: s_branch 65268
    dd 0xbf068080    ; 00b50: s_cmp_eq_u32 0, 0
    dd 0xbfcb0000    ; 00b54: s_wait_tensorcnt 0x0
    dd 0xbe804fc1    ; 00b58: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 00b5c: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 00b60: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 00b64: s_barrier_signal -3
    dd 0xbf94fffd    ; 00b68: s_barrier_wait 0xfffd
    dd 0xbe804ec1    ; 00b6c: s_barrier_signal -1
    dd 0x8b6a507e    ; 00b70: s_and_b32 vcc_lo, exec_lo, s80
    dd 0xbf94ffff    ; 00b74: s_barrier_wait 0xffff
    dd 0xbfa304fc    ; 00b78: s_cbranch_vccz 1276
    dd 0xbf089f21    ; 00b7c: s_cmp_gt_u32 s33, 31
    dd 0x3202ac84    ; 00b80: v_lshrrev_b32_e32 v1, 4, v86
    dd 0x981680c1    ; 00b84: s_cselect_b32 s22, -1, 0
    dd 0x8415851c    ; 00b88: s_lshl_b32 s21, s28, 5
    dd 0xbf078040    ; 00b8c: s_cmp_lg_u32 s64, 0
    dd 0xbfa1021b    ; 00b90: s_cbranch_scc0 539
    dd 0x8b17c240    ; 00b94: s_and_b32 s23, s64, -2
    dd 0x8c141532    ; 00b98: s_or_b32 s20, s50, s21
    dd 0xbf078217    ; 00b9c: s_cmp_lg_u32 s23, 2
    dd 0xbfa20262    ; 00ba0: s_cbranch_scc1 610
    dd 0x7e000000    ; 00ba4: v_nop
    dd 0x7e000000    ; 00ba8: v_nop
    dd 0x7e000000    ; 00bac: v_nop
    dd 0x3804a622    ; 00bb0: v_or_b32_e32 v2, s34, v83
    dd 0x9604422f    ; 00bb4: s_mul_i32 s4, s47, s66
    dd 0x7c98042e    ; 00bb8: v_cmp_gt_u32_e32 vcc_lo, s46, v2
    dd 0x8c066a16    ; 00bbc: s_or_b32 s6, s22, vcc_lo
    dd 0xbe852006    ; 00bc0: s_and_saveexec_b32 s5, s6
    dd 0xbfa501e1    ; 00bc4: s_cbranch_execz 481
    dd 0x7e243a80    ; 00bc8: v_mov_b64_e32 v[18:19], 0
    dd 0xbf068340    ; 00bcc: s_cmp_eq_u32 s64, 3
    dd 0x980680c1    ; 00bd0: s_cselect_b32 s6, -1, 0
    dd 0xbf078340    ; 00bd4: s_cmp_lg_u32 s64, 3
    dd 0xbfa20009    ; 00bd8: s_cbranch_scc1 9
    dd 0x7e060280    ; 00bdc: v_mov_b32_e32 v3, 0
    dd 0xd6520004, 0x01310502    ; 00be0: v_lshl_add_u64 v[4:5], v[2:3], 2, s[76:77]
    dd 0xee05007c, 0x00000002, 0x00000004    ; 00be8: global_load_b32 v2, v[4:5], off
    dd 0xbfc00000    ; 00bf4: s_wait_loadcnt 0x0
    dd 0x3e040488    ; 00bf8: v_lshlrev_b64_e32 v[2:3], 8, v[2:3]
    dd 0x50240402    ; 00bfc: v_add_nc_u64_e32 v[18:19], s[2:3], v[2:3]
    dd 0xd6100002, 0x0205214a    ; 00c00: v_bfe_u32 v2, v74, 16, 1
    dd 0xd6100003, 0x02052142    ; 00c08: v_bfe_u32 v3, v66, 16, 1
    dd 0xd6100004, 0x0205214b    ; 00c10: v_bfe_u32 v4, v75, 16, 1
    dd 0xd6100005, 0x02052143    ; 00c18: v_bfe_u32 v5, v67, 16, 1
    dd 0xd6100006, 0x0205214c    ; 00c20: v_bfe_u32 v6, v76, 16, 1
    dd 0xd6100007, 0x02052144    ; 00c28: v_bfe_u32 v7, v68, 16, 1
    dd 0xd6550002, 0x03fe054a, 0x00007fff    ; 00c30: v_add3_u32 v2, v74, v2, 0x7fff
    dd 0xd6550003, 0x03fe0742, 0x00007fff    ; 00c3c: v_add3_u32 v3, v66, v3, 0x7fff
    dd 0xd6550004, 0x03fe094b, 0x00007fff    ; 00c48: v_add3_u32 v4, v75, v4, 0x7fff
    dd 0xd6550005, 0x03fe0b43, 0x00007fff    ; 00c54: v_add3_u32 v5, v67, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d4c, 0x00007fff    ; 00c60: v_add3_u32 v6, v76, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f44, 0x00007fff    ; 00c6c: v_add3_u32 v7, v68, v7, 0x7fff
    dd 0x361404ff, 0xffff0000    ; 00c78: v_and_b32_e32 v10, 0xffff0000, v2
    dd 0x360406ff, 0xffff0000    ; 00c80: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x361608ff, 0xffff0000    ; 00c88: v_and_b32_e32 v11, 0xffff0000, v4
    dd 0x36060aff, 0xffff0000    ; 00c90: v_and_b32_e32 v3, 0xffff0000, v5
    dd 0x36180cff, 0xffff0000    ; 00c98: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0x36080eff, 0xffff0000    ; 00ca0: v_and_b32_e32 v4, 0xffff0000, v7
    dd 0xd6100005, 0x0205214d    ; 00ca8: v_bfe_u32 v5, v77, 16, 1
    dd 0xd6100006, 0x02052145    ; 00cb0: v_bfe_u32 v6, v69, 16, 1
    dd 0xd6100007, 0x0205214e    ; 00cb8: v_bfe_u32 v7, v78, 16, 1
    dd 0xd6100008, 0x02052146    ; 00cc0: v_bfe_u32 v8, v70, 16, 1
    dd 0xd6100009, 0x0205214f    ; 00cc8: v_bfe_u32 v9, v79, 16, 1
    dd 0xd6550005, 0x03fe0b4d, 0x00007fff    ; 00cd0: v_add3_u32 v5, v77, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d45, 0x00007fff    ; 00cdc: v_add3_u32 v6, v69, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f4e, 0x00007fff    ; 00ce8: v_add3_u32 v7, v78, v7, 0x7fff
    dd 0xd6550008, 0x03fe1146, 0x00007fff    ; 00cf4: v_add3_u32 v8, v70, v8, 0x7fff
    dd 0xd6550009, 0x03fe134f, 0x00007fff    ; 00d00: v_add3_u32 v9, v79, v9, 0x7fff
    dd 0x361a0aff, 0xffff0000    ; 00d0c: v_and_b32_e32 v13, 0xffff0000, v5
    dd 0x360a0cff, 0xffff0000    ; 00d14: v_and_b32_e32 v5, 0xffff0000, v6
    dd 0x361c0eff, 0xffff0000    ; 00d1c: v_and_b32_e32 v14, 0xffff0000, v7
    dd 0x360c10ff, 0xffff0000    ; 00d24: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0x361e12ff, 0xffff0000    ; 00d2c: v_and_b32_e32 v15, 0xffff0000, v9
    dd 0xd6100007, 0x02052147    ; 00d34: v_bfe_u32 v7, v71, 16, 1
    dd 0xd6100008, 0x02052150    ; 00d3c: v_bfe_u32 v8, v80, 16, 1
    dd 0xd6100009, 0x02052148    ; 00d44: v_bfe_u32 v9, v72, 16, 1
    dd 0xd6100010, 0x02052151    ; 00d4c: v_bfe_u32 v16, v81, 16, 1
    dd 0xd6100011, 0x02052149    ; 00d54: v_bfe_u32 v17, v73, 16, 1
    dd 0xd6550007, 0x03fe0f47, 0x00007fff    ; 00d5c: v_add3_u32 v7, v71, v7, 0x7fff
    dd 0xd6550008, 0x03fe1150, 0x00007fff    ; 00d68: v_add3_u32 v8, v80, v8, 0x7fff
    dd 0xd6550009, 0x03fe1348, 0x00007fff    ; 00d74: v_add3_u32 v9, v72, v9, 0x7fff
    dd 0xd6550014, 0x03fe2151, 0x00007fff    ; 00d80: v_add3_u32 v20, v81, v16, 0x7fff
    dd 0xd6550015, 0x03fe2349, 0x00007fff    ; 00d8c: v_add3_u32 v21, v73, v17, 0x7fff
    dd 0x360e0eff, 0xffff0000    ; 00d98: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x362010ff, 0xffff0000    ; 00da0: v_and_b32_e32 v16, 0xffff0000, v8
    dd 0x361012ff, 0xffff0000    ; 00da8: v_and_b32_e32 v8, 0xffff0000, v9
    dd 0x362228ff, 0xffff0000    ; 00db0: v_and_b32_e32 v17, 0xffff0000, v20
    dd 0x36122aff, 0xffff0000    ; 00db8: v_and_b32_e32 v9, 0xffff0000, v21
    dd 0x8b027e06    ; 00dc0: s_and_b32 s2, s6, exec_lo
    dd 0xbfa100d9    ; 00dc4: s_cbranch_scc0 217
    dd 0x81021404    ; 00dc8: s_add_co_i32 s2, s4, s20
    dd 0x9302ff02, 0x00040005    ; 00dcc: s_bfe_u32 s2, s2, 0x40005
    dd 0xbf0a8e02    ; 00dd4: s_cmp_lt_u32 s2, 14
    dd 0xbfa200d4    ; 00dd8: s_cbranch_scc1 212
    dd 0xca220080, 0x19140282    ; 00ddc: v_dual_mov_b32 v25, 0 :: v_dual_lshlrev_b32 v20, 2, v1
    dd 0x84028402    ; 00de4: s_lshl_b32 s2, s2, 4
    dd 0x8103ff02, 0x7fffff20    ; 00de8: s_add_co_i32 s3, s2, 0x7fffff20
    dd 0x8102ff02, 0x7fffff28    ; 00df0: s_add_co_i32 s2, s2, 0x7fffff28
    dd 0x382a2803    ; 00df8: v_or_b32_e32 v21, s3, v20
    dd 0xcf452081, 0x00150002, 0x16541418    ; 00dfc: v_dual_lshlrev_b32 v24, 1, v21 :: v_dual_bitop2_b32 v22, s2, v20 bitop3:0x54
    dd 0xca2c0118, 0x1414309f    ; 00e08: v_dual_mov_b32 v20, v24 :: v_dual_ashrrev_i32 v21, 31, v24
    dd 0xd6520024, 0x04490518    ; 00e10: v_lshl_add_u64 v[36:37], v[24:25], 2, v[18:19]
    dd 0x30302c81    ; 00e18: v_lshlrev_b32_e32 v24, 1, v22
    dd 0xd6520026, 0x04490514    ; 00e1c: v_lshl_add_u64 v[38:39], v[20:21], 2, v[18:19]
    dd 0xd6520028, 0x04490518    ; 00e24: v_lshl_add_u64 v[40:41], v[24:25], 2, v[18:19]
    dd 0x3432309f    ; 00e2c: v_ashrrev_i32_e32 v25, 31, v24
    dd 0xbf850003    ; 00e30: s_clause 0x3
    dd 0xee05007c, 0x0000001f, 0x00000024    ; 00e34: global_load_b32 v31, v[36:37], off
    dd 0xee05c07c, 0x00000014, 0x00000426    ; 00e40: global_load_b128 v[20:23], v[38:39], off offset:4
    dd 0xee05007c, 0x00000023, 0x00000028    ; 00e4c: global_load_b32 v35, v[40:41], off
    dd 0xee05807c, 0x0000001c, 0x00001426    ; 00e58: global_load_b96 v[28:30], v[38:39], off offset:20
    dd 0xd6520012, 0x04490518    ; 00e64: v_lshl_add_u64 v[18:19], v[24:25], 2, v[18:19]
    dd 0xbf850001    ; 00e6c: s_clause 0x1
    dd 0xee05c07c, 0x00000018, 0x00000412    ; 00e70: global_load_b128 v[24:27], v[18:19], off offset:4
    dd 0xee05807c, 0x00000020, 0x00001412    ; 00e7c: global_load_b96 v[32:34], v[18:19], off offset:20
    dd 0xbfc00005    ; 00e88: s_wait_loadcnt 0x5
    dd 0xc8c6151f, 0x2a1e171f    ; 00e8c: v_dual_mul_f32 v42, v31, v10 :: v_dual_mul_f32 v31, v31, v11
    dd 0xbfc00004    ; 00e94: s_wait_loadcnt 0x4
    dd 0xc8c61714, 0x0b0a1514    ; 00e98: v_dual_mul_f32 v11, v20, v11 :: v_dual_mul_f32 v10, v20, v10
    dd 0xc8c61915, 0x2b2c1b16    ; 00ea0: v_dual_mul_f32 v43, v21, v12 :: v_dual_mul_f32 v44, v22, v13
    dd 0xc8c61916, 0x0c0c1b15    ; 00ea8: v_dual_mul_f32 v12, v22, v12 :: v_dual_mul_f32 v13, v21, v13
    dd 0xbfc00002    ; 00eb0: s_wait_loadcnt 0x2
    dd 0xc8c61d17, 0x15161f1c    ; 00eb4: v_dual_mul_f32 v21, v23, v14 :: v_dual_mul_f32 v22, v28, v15
    dd 0xc8c61d1c, 0x0e0e1f17    ; 00ebc: v_dual_mul_f32 v14, v28, v14 :: v_dual_mul_f32 v15, v23, v15
    dd 0xc8c6211d, 0x171c231e    ; 00ec4: v_dual_mul_f32 v23, v29, v16 :: v_dual_mul_f32 v28, v30, v17
    dd 0xc8c6211e, 0x1010231d    ; 00ecc: v_dual_mul_f32 v16, v30, v16 :: v_dual_mul_f32 v17, v29, v17
    dd 0xc948172a, 0x0b0a151f    ; 00ed4: v_dual_sub_f32 v11, v42, v11 :: v_dual_add_f32 v10, v31, v10
    dd 0xc8c60523, 0x14220723    ; 00edc: v_dual_mul_f32 v20, v35, v2 :: v_dual_mul_f32 v35, v35, v3
    dd 0xbfc00001    ; 00ee4: s_wait_loadcnt 0x1
    dd 0xc8c60718, 0x03020518    ; 00ee8: v_dual_mul_f32 v3, v24, v3 :: v_dual_mul_f32 v2, v24, v2
    dd 0xc946592b, 0x181c0b1a    ; 00ef0: v_dual_sub_f32 v24, v43, v44 :: v_dual_mul_f32 v29, v26, v5
    dd 0xcf10410d, 0x000c010f, 0x0e000e0c    ; 00ef8: v_dual_add_f32 v12, v13, v12 :: v_dual_add_f32 v14, v15, v14
    dd 0xc8c60919, 0x0d04091a    ; 00f04: v_dual_mul_f32 v13, v25, v4 :: v_dual_mul_f32 v4, v26, v4
    dd 0xcf0c3119, 0x0005011b, 0x0f000605    ; 00f0c: v_dual_mul_f32 v5, v25, v5 :: v_dual_mul_f32 v15, v27, v6
    dd 0xbfc00000    ; 00f18: s_wait_loadcnt 0x0
    dd 0xc9462d15, 0x15160f20    ; 00f1c: v_dual_sub_f32 v21, v21, v22 :: v_dual_mul_f32 v22, v32, v7
    dd 0xc8c60d20, 0x06060f1b    ; 00f24: v_dual_mul_f32 v6, v32, v6 :: v_dual_mul_f32 v7, v27, v7
    dd 0xcf143117, 0x001c0122, 0x19000917    ; 00f2c: v_dual_sub_f32 v23, v23, v28 :: v_dual_mul_f32 v25, v34, v9
    dd 0xc90a2111, 0x10020714    ; 00f38: v_dual_add_f32 v16, v17, v16 :: v_dual_sub_f32 v3, v20, v3
    dd 0xc8c61121, 0x11081122    ; 00f40: v_dual_mul_f32 v17, v33, v8 :: v_dual_mul_f32 v8, v34, v8
    dd 0xc8c81321, 0x09020523    ; 00f48: v_dual_mul_f32 v9, v33, v9 :: v_dual_add_f32 v2, v35, v2
    dd 0xd610001a, 0x0205210b    ; 00f50: v_bfe_u32 v26, v11, 16, 1
    dd 0xd610001b, 0x0205210a    ; 00f58: v_bfe_u32 v27, v10, 16, 1
    dd 0xd6100014, 0x02052118    ; 00f60: v_bfe_u32 v20, v24, 16, 1
    dd 0xd610001c, 0x0205210c    ; 00f68: v_bfe_u32 v28, v12, 16, 1
    dd 0xc94a3b0d, 0x1d162d0f    ; 00f70: v_dual_sub_f32 v29, v13, v29 :: v_dual_sub_f32 v22, v15, v22
    dd 0xcf104105, 0x00040107, 0x06000604    ; 00f78: v_dual_add_f32 v4, v5, v4 :: v_dual_add_f32 v6, v7, v6
    dd 0xd6100005, 0x02052115    ; 00f84: v_bfe_u32 v5, v21, 16, 1
    dd 0xd610000d, 0x0205210e    ; 00f8c: v_bfe_u32 v13, v14, 16, 1
    dd 0x06101109    ; 00f94: v_add_f32_e32 v8, v9, v8
    dd 0xd6550009, 0x03fe350b, 0x00007fff    ; 00f98: v_add3_u32 v9, v11, v26, 0x7fff
    dd 0xd655000b, 0x03fe370a, 0x00007fff    ; 00fa4: v_add3_u32 v11, v10, v27, 0x7fff
    dd 0x08223311    ; 00fb0: v_sub_f32_e32 v17, v17, v25
    dd 0xd6100007, 0x02052117    ; 00fb4: v_bfe_u32 v7, v23, 16, 1
    dd 0xd610000f, 0x02052110    ; 00fbc: v_bfe_u32 v15, v16, 16, 1
    dd 0xd6100019, 0x02052103    ; 00fc4: v_bfe_u32 v25, v3, 16, 1
    dd 0xd610001a, 0x02052102    ; 00fcc: v_bfe_u32 v26, v2, 16, 1
    dd 0xd6550014, 0x03fe2918, 0x00007fff    ; 00fd4: v_add3_u32 v20, v24, v20, 0x7fff
    dd 0xd6550018, 0x03fe390c, 0x00007fff    ; 00fe0: v_add3_u32 v24, v12, v28, 0x7fff
    dd 0xd610001b, 0x0205211d    ; 00fec: v_bfe_u32 v27, v29, 16, 1
    dd 0xd610001c, 0x02052104    ; 00ff4: v_bfe_u32 v28, v4, 16, 1
    dd 0xd6550005, 0x03fe0b15, 0x00007fff    ; 00ffc: v_add3_u32 v5, v21, v5, 0x7fff
    dd 0xd6550015, 0x03fe1b0e, 0x00007fff    ; 01008: v_add3_u32 v21, v14, v13, 0x7fff
    dd 0xd610001e, 0x02052116    ; 01014: v_bfe_u32 v30, v22, 16, 1
    dd 0xd610001f, 0x02052106    ; 0101c: v_bfe_u32 v31, v6, 16, 1
    dd 0x361412ff, 0xffff0000    ; 01024: v_and_b32_e32 v10, 0xffff0000, v9
    dd 0xd6100021, 0x02052108    ; 0102c: v_bfe_u32 v33, v8, 16, 1
    dd 0x361616ff, 0xffff0000    ; 01034: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0xd6100020, 0x02052111    ; 0103c: v_bfe_u32 v32, v17, 16, 1
    dd 0xd6550007, 0x03fe0f17, 0x00007fff    ; 01044: v_add3_u32 v7, v23, v7, 0x7fff
    dd 0xd6550017, 0x03fe1f10, 0x00007fff    ; 01050: v_add3_u32 v23, v16, v15, 0x7fff
    dd 0xd6550003, 0x03fe3303, 0x00007fff    ; 0105c: v_add3_u32 v3, v3, v25, 0x7fff
    dd 0xd6550009, 0x03fe3502, 0x00007fff    ; 01068: v_add3_u32 v9, v2, v26, 0x7fff
    dd 0x361828ff, 0xffff0000    ; 01074: v_and_b32_e32 v12, 0xffff0000, v20
    dd 0x361a30ff, 0xffff0000    ; 0107c: v_and_b32_e32 v13, 0xffff0000, v24
    dd 0xd6550014, 0x03fe371d, 0x00007fff    ; 01084: v_add3_u32 v20, v29, v27, 0x7fff
    dd 0xd6550018, 0x03fe3904, 0x00007fff    ; 01090: v_add3_u32 v24, v4, v28, 0x7fff
    dd 0x361e2aff, 0xffff0000    ; 0109c: v_and_b32_e32 v15, 0xffff0000, v21
    dd 0xd6550015, 0x03fe3d16, 0x00007fff    ; 010a4: v_add3_u32 v21, v22, v30, 0x7fff
    dd 0xd6550016, 0x03fe3f06, 0x00007fff    ; 010b0: v_add3_u32 v22, v6, v31, 0x7fff
    dd 0xd6550011, 0x03fe4111, 0x00007fff    ; 010bc: v_add3_u32 v17, v17, v32, 0x7fff
    dd 0xd6550019, 0x03fe4308, 0x00007fff    ; 010c8: v_add3_u32 v25, v8, v33, 0x7fff
    dd 0x361c0aff, 0xffff0000    ; 010d4: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x36200eff, 0xffff0000    ; 010dc: v_and_b32_e32 v16, 0xffff0000, v7
    dd 0x360406ff, 0xffff0000    ; 010e4: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x360612ff, 0xffff0000    ; 010ec: v_and_b32_e32 v3, 0xffff0000, v9
    dd 0x360828ff, 0xffff0000    ; 010f4: v_and_b32_e32 v4, 0xffff0000, v20
    dd 0x360a30ff, 0xffff0000    ; 010fc: v_and_b32_e32 v5, 0xffff0000, v24
    dd 0x360c2aff, 0xffff0000    ; 01104: v_and_b32_e32 v6, 0xffff0000, v21
    dd 0x360e2cff, 0xffff0000    ; 0110c: v_and_b32_e32 v7, 0xffff0000, v22
    dd 0x361022ff, 0xffff0000    ; 01114: v_and_b32_e32 v8, 0xffff0000, v17
    dd 0x361232ff, 0xffff0000    ; 0111c: v_and_b32_e32 v9, 0xffff0000, v25
    dd 0x36222eff, 0xffff0000    ; 01124: v_and_b32_e32 v17, 0xffff0000, v23
    dd 0xd62a0512, 0x0409010a    ; 0112c: v_max3_num_f32 v18, |v10|, 0, |v2|
    dd 0x7f2a3880    ; 01134: v_mov_b16_e32 v21.h, 0
    dd 0xbe8200ff, 0xc3e00000    ; 01138: s_mov_b32 s2, 0xc3e00000
    dd 0x7c940280    ; 01140: v_cmp_eq_u32_e32 vcc_lo, 0, v1
    dd 0x30280283    ; 01144: v_lshlrev_b32_e32 v20, 3, v1
    dd 0xd62a0612, 0x040e1712    ; 01148: v_max3_num_f32 v18, v18, |v11|, |v3|
    dd 0xd6440016, 0x03fe2b15, 0x07060302    ; 01150: v_perm_b32 v22, v21, v21, 0x7060302
    dd 0xd6440017, 0x03fe2b15, 0x07060302    ; 0115c: v_perm_b32 v23, v21, v21, 0x7060302
    dd 0xd62a0612, 0x04121912    ; 01168: v_max3_num_f32 v18, v18, |v12|, |v4|
    dd 0x7e2a3995    ; 01170: v_mov_b16_e32 v21.l, v21.h
    dd 0xd62a0612, 0x04161b12    ; 01174: v_max3_num_f32 v18, v18, |v13|, |v5|
    dd 0xd62a0612, 0x041a1d12    ; 0117c: v_max3_num_f32 v18, v18, |v14|, |v6|
    dd 0xd62a0612, 0x041e1f12    ; 01184: v_max3_num_f32 v18, v18, |v15|, |v7|
    dd 0xd62a0612, 0x04222112    ; 0118c: v_max3_num_f32 v18, v18, |v16|, |v8|
    dd 0xd62a0612, 0x04262312    ; 01194: v_max3_num_f32 v18, v18, |v17|, |v9|
    dd 0xd6730013, 0x02812112    ; 0119c: v_permlane_xor_b32 v19, v18, 16, 32
    dd 0xd62a0012, 0x03fe2712, 0x38d1b717    ; 011a4: v_max3_num_f32 v18, v18, v19, 0x38d1b717
    dd 0x1626a6ff, 0x00000050    ; 011b0: v_mul_u32_u24_e32 v19, 0x50, v83
    dd 0x102424ff, 0x3b124925    ; 011b8: v_mul_f32_e32 v18, 0x3b124925, v18
    dd 0xd6550013, 0x04522615    ; 011c0: v_add3_u32 v19, s21, v19, v20
    dd 0xd6440014, 0x03fe2b15, 0x07060302    ; 011c8: v_perm_b32 v20, v21, v21, 0x7060302
    dd 0x4a2424ff, 0x007fffff    ; 011d4: v_add_nc_u32_e32 v18, 0x7fffff, v18
    dd 0x363024ff, 0xff800000    ; 011dc: v_and_b32_e32 v24, 0xff800000, v18
    dd 0x4c3030ff, 0x7f000000    ; 011e4: v_sub_nc_u32_e32 v24, 0x7f000000, v24
    dd 0xc8c6310a, 0x0a0a310b    ; 011ec: v_dual_mul_f32 v10, v10, v24 :: v_dual_mul_f32 v11, v11, v24
    dd 0xc8c6310c, 0x0c0c310d    ; 011f4: v_dual_mul_f32 v12, v12, v24 :: v_dual_mul_f32 v13, v13, v24
    dd 0xc8c6310e, 0x0e0e310f    ; 011fc: v_dual_mul_f32 v14, v14, v24 :: v_dual_mul_f32 v15, v15, v24
    dd 0xc8c63110, 0x10103111    ; 01204: v_dual_mul_f32 v16, v16, v24 :: v_dual_mul_f32 v17, v17, v24
    dd 0xc8c63102, 0x02023103    ; 0120c: v_dual_mul_f32 v2, v2, v24 :: v_dual_mul_f32 v3, v3, v24
    dd 0xc8c63104, 0x04043105    ; 01214: v_dual_mul_f32 v4, v4, v24 :: v_dual_mul_f32 v5, v5, v24
    dd 0xc8c63106, 0x06063107    ; 0121c: v_dual_mul_f32 v6, v6, v24 :: v_dual_mul_f32 v7, v7, v24
    dd 0xc8c63108, 0x08083109    ; 01224: v_dual_mul_f32 v8, v8, v24 :: v_dual_mul_f32 v9, v9, v24
    dd 0xd631000a, 0x03fc050a, 0x43e00000    ; 0122c: v_med3_num_f32 v10, v10, s2, 0x43e00000
    dd 0xd631000b, 0x03fc050b, 0x43e00000    ; 01238: v_med3_num_f32 v11, v11, s2, 0x43e00000
    dd 0xd631000c, 0x03fc050c, 0x43e00000    ; 01244: v_med3_num_f32 v12, v12, s2, 0x43e00000
    dd 0xd631000d, 0x03fc050d, 0x43e00000    ; 01250: v_med3_num_f32 v13, v13, s2, 0x43e00000
    dd 0xd631000e, 0x03fc050e, 0x43e00000    ; 0125c: v_med3_num_f32 v14, v14, s2, 0x43e00000
    dd 0xd631000f, 0x03fc050f, 0x43e00000    ; 01268: v_med3_num_f32 v15, v15, s2, 0x43e00000
    dd 0xd6310010, 0x03fc0510, 0x43e00000    ; 01274: v_med3_num_f32 v16, v16, s2, 0x43e00000
    dd 0xd6310011, 0x03fc0511, 0x43e00000    ; 01280: v_med3_num_f32 v17, v17, s2, 0x43e00000
    dd 0xd6310002, 0x03fc0502, 0x43e00000    ; 0128c: v_med3_num_f32 v2, v2, s2, 0x43e00000
    dd 0xd6310003, 0x03fc0503, 0x43e00000    ; 01298: v_med3_num_f32 v3, v3, s2, 0x43e00000
    dd 0xd6310004, 0x03fc0504, 0x43e00000    ; 012a4: v_med3_num_f32 v4, v4, s2, 0x43e00000
    dd 0xd6310005, 0x03fc0505, 0x43e00000    ; 012b0: v_med3_num_f32 v5, v5, s2, 0x43e00000
    dd 0xd6310006, 0x03fc0506, 0x43e00000    ; 012bc: v_med3_num_f32 v6, v6, s2, 0x43e00000
    dd 0xd6310007, 0x03fc0507, 0x43e00000    ; 012c8: v_med3_num_f32 v7, v7, s2, 0x43e00000
    dd 0xd6310008, 0x03fc0508, 0x43e00000    ; 012d4: v_med3_num_f32 v8, v8, s2, 0x43e00000
    dd 0xd6310009, 0x03fc0509, 0x43e00000    ; 012e0: v_med3_num_f32 v9, v9, s2, 0x43e00000
    dd 0xd7690016, 0x0202170a    ; 012ec: v_cvt_pk_fp8_f32 v22.l, v10, v11
    dd 0xd7694016, 0x02021b0c    ; 012f4: v_cvt_pk_fp8_f32 v22.h, v12, v13 op_sel:[0,0,1]
    dd 0xd7690017, 0x02021f0e    ; 012fc: v_cvt_pk_fp8_f32 v23.l, v14, v15
    dd 0xd7694017, 0x02022310    ; 01304: v_cvt_pk_fp8_f32 v23.h, v16, v17 op_sel:[0,0,1]
    dd 0xd7690014, 0x02020702    ; 0130c: v_cvt_pk_fp8_f32 v20.l, v2, v3
    dd 0xd7694014, 0x02020b04    ; 01314: v_cvt_pk_fp8_f32 v20.h, v4, v5 op_sel:[0,0,1]
    dd 0xd7690015, 0x02020f06    ; 0131c: v_cvt_pk_fp8_f32 v21.l, v6, v7
    dd 0xd7694015, 0x02021308    ; 01324: v_cvt_pk_fp8_f32 v21.h, v8, v9 op_sel:[0,0,1]
    dd 0xd9380200, 0x00141613    ; 0132c: ds_store_2addr_b64 v19, v[22:23], v[20:21] offset1:2
    dd 0x8b7e6a7e    ; 01334: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0x32022497    ; 01338: v_lshrrev_b32_e32 v1, 23, v18
    dd 0xd6560002, 0x00710353    ; 0133c: v_lshl_or_b32 v2, v83, 1, s28
    dd 0xd8780a00, 0x00000102    ; 01344: ds_store_b8 v2, v1 offset:2560
    dd 0x8c7e057e    ; 0134c: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbfc60000    ; 01350: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01354: s_barrier_signal -1
    dd 0xcf448084, 0x00000080, 0x05000001    ; 01358: v_dual_lshlrev_b32 v1, 4, v0 :: v_dual_mov_b32 v5, 0
    dd 0x81023204    ; 01364: s_add_co_i32 s2, s4, s50
    dd 0xbe830080    ; 01368: s_mov_b32 s3, 0
    dd 0xcf552082, 0x000000b0, 0x04400101    ; 0136c: v_dual_lshrrev_b32 v1, 2, v0 :: v_dual_bitop2_b32 v4, 48, v1 bitop3:0x40
    dd 0xa9840210    ; 01378: s_add_nc_u64 s[4:5], s[16:17], s[2:3]
    dd 0x85028502    ; 0137c: s_lshr_b32 s2, s2, 5
    dd 0x50040804    ; 01380: v_add_nc_u64_e32 v[2:3], s[4:5], v[4:5]
    dd 0xa9820212    ; 01384: s_add_nc_u64 s[2:3], s[18:19], s[2:3]
    dd 0x8b047e16    ; 01388: s_and_b32 s4, s22, exec_lo
    dd 0xbf94ffff    ; 0138c: s_barrier_wait 0xffff
    dd 0xbfa101b3    ; 01390: s_cbranch_scc0 435
    dd 0xd60b0004, 0x0411ff01, 0x00000050    ; 01394: v_mad_u32_u24 v4, v1, 0x50, v4
    dd 0x4a020222    ; 013a0: v_add_nc_u32_e32 v1, s34, v1
    dd 0xdbfc0000, 0x04000004    ; 013a4: ds_load_b128 v[4:7], v4
    dd 0xd6fa0002, 0x040a0200    ; 013ac: v_mad_nc_u64_u32 v[2:3], s0, v1, v[2:3]
    dd 0x8b007e41    ; 013b4: s_and_b32 s0, s65, exec_lo
    dd 0xbfc60000    ; 013b8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000002    ; 013bc: global_store_b128 v[2:3], v[4:7], off
    dd 0xbfa102e8    ; 013c8: s_cbranch_scc0 744
    dd 0xcf450081, 0x00000022, 0x00000001    ; 013cc: v_dual_lshlrev_b32 v1, 1, v0 :: v_dual_add_nc_u32 v0, s34, v0
    dd 0xd8f00a00, 0x02000001    ; 013d8: ds_load_u16 v2, v1 offset:2560
    dd 0xd6fa0000, 0x000a0001    ; 013e0: v_mad_nc_u64_u32 v[0:1], s1, v0, s[2:3]
    dd 0xbfc60000    ; 013e8: s_wait_dscnt 0x0
    dd 0xee06407c, 0x01000000, 0x00000000    ; 013ec: global_store_b16 v[0:1], v2, off
    dd 0xbfb60003    ; 013f8: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 013fc: s_endpgm
    dd 0xbf068033    ; 01400: s_cmp_eq_u32 s51, 0
    dd 0xbfa201b8    ; 01404: s_cbranch_scc1 440
    dd 0x1602aaff, 0x00000090    ; 01408: v_mul_u32_u24_e32 v1, 0x90, v85
    dd 0xb8230090    ; 01410: s_mulk_i32 s35, 0x90
    dd 0x8400861c    ; 01414: s_lshl_b32 s0, s28, 6
    dd 0xd76d0002, 0x0202974a    ; 01418: v_cvt_pk_bf16_f32 v2, v74, v75
    dd 0x81002300    ; 01420: s_add_co_i32 s0, s0, s35
    dd 0xd76d0003, 0x02029b4c    ; 01424: v_cvt_pk_bf16_f32 v3, v76, v77
    dd 0xd6550001, 0x05520200    ; 0142c: v_add3_u32 v1, s0, v1, v84
    dd 0xd76d0004, 0x02029f4e    ; 01434: v_cvt_pk_bf16_f32 v4, v78, v79
    dd 0xd76d0005, 0x0202a350    ; 0143c: v_cvt_pk_bf16_f32 v5, v80, v81
    dd 0xd76d0006, 0x02028742    ; 01444: v_cvt_pk_bf16_f32 v6, v66, v67
    dd 0xd76d0007, 0x02028b44    ; 0144c: v_cvt_pk_bf16_f32 v7, v68, v69
    dd 0xd76d0008, 0x02028f46    ; 01454: v_cvt_pk_bf16_f32 v8, v70, v71
    dd 0xd76d0009, 0x02029348    ; 0145c: v_cvt_pk_bf16_f32 v9, v72, v73
    dd 0xdb7c0000, 0x00000201    ; 01464: ds_store_b128 v1, v[2:5]
    dd 0xdb7c0020, 0x00000601    ; 0146c: ds_store_b128 v1, v[6:9] offset:32
    dd 0xbfc60000    ; 01474: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01478: s_barrier_signal -1
    dd 0x7e000000    ; 0147c: v_nop
    dd 0xcf212080, 0x00000087, 0x01400003    ; 01480: v_dual_mov_b32 v3, 0 :: v_dual_bitop2_b32 v1, 7, v0 bitop3:0x40
    dd 0xaa80423c    ; 0148c: s_mul_u64 s[0:1], s[60:61], s[66:67]
    dd 0xbeb30080    ; 01490: s_mov_b32 s51, 0
    dd 0x84808100    ; 01494: s_lshl_b64 s[0:1], s[0:1], 1
    dd 0xcf455084, 0x00010083, 0x04000002    ; 01498: v_dual_lshlrev_b32 v2, 4, v1 :: v_dual_lshrrev_b32 v4, 3, v0
    dd 0x84828132    ; 014a4: s_lshl_b64 s[2:3], s[50:51], 1
    dd 0xa980002c    ; 014a8: s_add_nc_u64 s[0:1], s[44:45], s[0:1]
    dd 0x8b6a167e    ; 014ac: s_and_b32 vcc_lo, exec_lo, s22
    dd 0xa9800200    ; 014b0: s_add_nc_u64 s[0:1], s[0:1], s[2:3]
    dd 0x50000400    ; 014b4: v_add_nc_u64_e32 v[0:1], s[0:1], v[2:3]
    dd 0xbf94ffff    ; 014b8: s_barrier_wait 0xffff
    dd 0xbfa301e1    ; 014bc: s_cbranch_vccz 481
    dd 0xd60b0006, 0x0409ff04, 0x00000090    ; 014c0: v_mad_u32_u24 v6, v4, 0x90, v2
    dd 0x4a140822    ; 014cc: v_add_nc_u32_e32 v10, s34, v4
    dd 0xdbfc0000, 0x02000006    ; 014d0: ds_load_b128 v[2:5], v6
    dd 0xdbfc0900, 0x06000006    ; 014d8: ds_load_b128 v[6:9], v6 offset:2304
    dd 0x4a181490    ; 014e0: v_add_nc_u32_e32 v12, 16, v10
    dd 0xd6fa000a, 0x02021431    ; 014e4: v_mad_nc_u64_u32 v[10:11], s49, v10, 0
    dd 0xd6fa000c, 0x02021831    ; 014ec: v_mad_nc_u64_u32 v[12:13], s49, v12, 0
    dd 0xd652000a, 0x0401030a    ; 014f4: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xd6520000, 0x0401030c    ; 014fc: v_lshl_add_u64 v[0:1], v[12:13], 1, v[0:1]
    dd 0xbfc60001    ; 01504: s_wait_dscnt 0x1
    dd 0xee07407c, 0x01000000, 0x0000000a    ; 01508: global_store_b128 v[10:11], v[2:5], off
    dd 0xbfc60000    ; 01514: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000000    ; 01518: global_store_b128 v[0:1], v[6:9], off
    dd 0xbfb60003    ; 01524: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01528: s_endpgm
    dd 0xbf078140    ; 0152c: s_cmp_lg_u32 s64, 1
    dd 0xbfa2028e    ; 01530: s_cbranch_scc1 654
    dd 0xbf10800c    ; 01534: s_cmp_eq_u64 s[12:13], 0
    dd 0xbe800180    ; 01538: s_mov_b64 s[0:1], 0
    dd 0xbfa20003    ; 0153c: s_cbranch_scc1 3
    dd 0xaa80423c    ; 01540: s_mul_u64 s[0:1], s[60:61], s[66:67]
    dd 0x84808200    ; 01544: s_lshl_b64 s[0:1], s[0:1], 2
    dd 0xa980000c    ; 01548: s_add_nc_u64 s[0:1], s[12:13], s[0:1]
    dd 0x7e000000    ; 0154c: v_nop
    dd 0x7e000000    ; 01550: v_nop
    dd 0x7e000000    ; 01554: v_nop
    dd 0x3804a622    ; 01558: v_or_b32_e32 v2, s34, v83
    dd 0x7c98042e    ; 0155c: v_cmp_gt_u32_e32 vcc_lo, s46, v2
    dd 0x8c036a16    ; 01560: s_or_b32 s3, s22, vcc_lo
    dd 0xbe822003    ; 01564: s_and_saveexec_b32 s2, s3
    dd 0xbfa500eb    ; 01568: s_cbranch_execz 235
    dd 0xd6fa0002, 0x02020431    ; 0156c: v_mad_nc_u64_u32 v[2:3], s49, v2, 0
    dd 0xbe950080    ; 01574: s_mov_b32 s21, 0
    dd 0xbf108000    ; 01578: s_cmp_eq_u64 s[0:1], 0
    dd 0x30020283    ; 0157c: v_lshlrev_b32_e32 v1, 3, v1
    dd 0xd6520002, 0x00010502    ; 01580: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0x980080c1    ; 01588: s_cselect_b32 s0, -1, 0
    dd 0x8b6a007e    ; 0158c: s_and_b32 vcc_lo, exec_lo, s0
    dd 0xd6520002, 0x04090414    ; 01590: v_lshl_add_u64 v[2:3], s[20:21], 2, v[2:3]
    dd 0xbfa40014    ; 01598: s_cbranch_vccnz 20
    dd 0xca220080, 0x05040282    ; 0159c: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v4, 2, v1
    dd 0x50180902    ; 015a4: v_add_nc_u64_e32 v[12:13], v[2:3], v[4:5]
    dd 0xbf850001    ; 015a8: s_clause 0x1
    dd 0xee05c07c, 0x00000004, 0x0000100c    ; 015ac: global_load_b128 v[4:7], v[12:13], off offset:16
    dd 0xee05c07c, 0x00000008, 0x0000000c    ; 015b8: global_load_b128 v[8:11], v[12:13], off
    dd 0xbfc00001    ; 015c4: s_wait_loadcnt 0x1
    dd 0xcc29404e, 0x1a029d04    ; 015c8: v_pk_add_f32 v[78:79], v[4:5], v[78:79]
    dd 0xcc294050, 0x1a02a106    ; 015d0: v_pk_add_f32 v[80:81], v[6:7], v[80:81]
    dd 0xbfc00000    ; 015d8: s_wait_loadcnt 0x0
    dd 0xcc29404c, 0x1a02990a    ; 015dc: v_pk_add_f32 v[76:77], v[10:11], v[76:77]
    dd 0xcc29404a, 0x1a029508    ; 015e4: v_pk_add_f32 v[74:75], v[8:9], v[74:75]
    dd 0xd6100004, 0x0205214a    ; 015ec: v_bfe_u32 v4, v74, 16, 1
    dd 0xd6100005, 0x0205214b    ; 015f4: v_bfe_u32 v5, v75, 16, 1
    dd 0xd6100006, 0x0205214c    ; 015fc: v_bfe_u32 v6, v76, 16, 1
    dd 0xd6100007, 0x0205214d    ; 01604: v_bfe_u32 v7, v77, 16, 1
    dd 0xd6100008, 0x0205214e    ; 0160c: v_bfe_u32 v8, v78, 16, 1
    dd 0xd6550004, 0x03fe094a, 0x00007fff    ; 01614: v_add3_u32 v4, v74, v4, 0x7fff
    dd 0xd6550005, 0x03fe0b4b, 0x00007fff    ; 01620: v_add3_u32 v5, v75, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d4c, 0x00007fff    ; 0162c: v_add3_u32 v6, v76, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f4d, 0x00007fff    ; 01638: v_add3_u32 v7, v77, v7, 0x7fff
    dd 0xd6550008, 0x03fe114e, 0x00007fff    ; 01644: v_add3_u32 v8, v78, v8, 0x7fff
    dd 0xbe8100ff, 0xffff0000    ; 01650: s_mov_b32 s1, 0xffff0000
    dd 0xcf552090, 0x00040001, 0x09400504    ; 01658: v_dual_lshrrev_b32 v4, 16, v4 :: v_dual_bitop2_b32 v9, s1, v5 bitop3:0x40
    dd 0xd610000a, 0x02052150    ; 01664: v_bfe_u32 v10, v80, 16, 1
    dd 0xbe8100ff, 0xffff0000    ; 0166c: s_mov_b32 s1, 0xffff0000
    dd 0xcf552090, 0x00080001, 0x0b400708    ; 01674: v_dual_lshrrev_b32 v8, 16, v8 :: v_dual_bitop2_b32 v11, s1, v7 bitop3:0x40
    dd 0x7c9a08ff, 0x00008000    ; 01680: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v4
    dd 0x320c0c90    ; 01688: v_lshrrev_b32_e32 v6, 16, v6
    dd 0xd610000c, 0x02052151    ; 0168c: v_bfe_u32 v12, v81, 16, 1
    dd 0xd655000a, 0x03fe1550, 0x00007fff    ; 01694: v_add3_u32 v10, v80, v10, 0x7fff
    dd 0x8401861c    ; 016a0: s_lshl_b32 s1, s28, 6
    dd 0x02080880    ; 016a4: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 016a8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0x020a1280    ; 016b0: v_cndmask_b32_e32 v5, 0, v9, vcc_lo
    dd 0x7c9a0cff, 0x00008000    ; 016b4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x02120c80    ; 016bc: v_cndmask_b32_e32 v9, 0, v6, vcc_lo
    dd 0xd6100006, 0x0205214f    ; 016c0: v_bfe_u32 v6, v79, 16, 1
    dd 0x7c820eff, 0x8000ffff    ; 016c8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xd6550006, 0x03fe0d4f, 0x00007fff    ; 016d0: v_add3_u32 v6, v79, v6, 0x7fff
    dd 0x020e1680    ; 016dc: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 016e0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xd655000b, 0x03fe1951, 0x00007fff    ; 016e8: v_add3_u32 v11, v81, v12, 0x7fff
    dd 0x32141490    ; 016f4: v_lshrrev_b32_e32 v10, 16, v10
    dd 0x36180cff, 0xffff0000    ; 016f8: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0xcf252080, 0x6a080109, 0x07540708    ; 01700: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v7, v9, v7 bitop3:0x54
    dd 0x7c820cff, 0x8000ffff    ; 0170c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0xbe8300ff, 0xffff0000    ; 01714: s_mov_b32 s3, 0xffff0000
    dd 0xcf252080, 0x6a0c0003, 0x0d400b0c    ; 0171c: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v13, s3, v11 bitop3:0x40
    dd 0x7c9a14ff, 0x00008000    ; 01728: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xcf252080, 0x6a0a0108, 0x08540c0a    ; 01730: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v8, v8, v12 bitop3:0x54
    dd 0x7c8216ff, 0x8000ffff    ; 0173c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v11
    dd 0x02161a80    ; 01744: v_cndmask_b32_e32 v11, 0, v13, vcc_lo
    dd 0xd60b000d, 0x0005ff53, 0x00000090    ; 01748: v_mad_u32_u24 v13, v83, 0x90, s1
    dd 0x380c0b04    ; 01754: v_or_b32_e32 v6, v4, v5
    dd 0x8b6a007e    ; 01758: s_and_b32 vcc_lo, exec_lo, s0
    dd 0xcf41210d, 0x0054010a, 0x09540b04    ; 0175c: v_dual_add_nc_u32 v4, v13, v84 :: v_dual_bitop2_b32 v9, v10, v11 bitop3:0x54
    dd 0xdb7c0000, 0x00000604    ; 01768: ds_store_b128 v4, v[6:9]
    dd 0xbfa40014    ; 01770: s_cbranch_vccnz 20
    dd 0xca220080, 0x07060282    ; 01774: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0x50040d02    ; 0177c: v_add_nc_u64_e32 v[2:3], v[2:3], v[6:7]
    dd 0xbf850001    ; 01780: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x00005002    ; 01784: global_load_b128 v[6:9], v[2:3], off offset:80
    dd 0xee05c07c, 0x0000000a, 0x00004002    ; 01790: global_load_b128 v[10:13], v[2:3], off offset:64
    dd 0xbfc00001    ; 0179c: s_wait_loadcnt 0x1
    dd 0xcc294046, 0x1a028d06    ; 017a0: v_pk_add_f32 v[70:71], v[6:7], v[70:71]
    dd 0xcc294048, 0x1a029108    ; 017a8: v_pk_add_f32 v[72:73], v[8:9], v[72:73]
    dd 0xbfc00000    ; 017b0: s_wait_loadcnt 0x0
    dd 0xcc294044, 0x1a02890c    ; 017b4: v_pk_add_f32 v[68:69], v[12:13], v[68:69]
    dd 0xcc294042, 0x1a02850a    ; 017bc: v_pk_add_f32 v[66:67], v[10:11], v[66:67]
    dd 0xd6100001, 0x02052142    ; 017c4: v_bfe_u32 v1, v66, 16, 1
    dd 0xd6100002, 0x02052143    ; 017cc: v_bfe_u32 v2, v67, 16, 1
    dd 0xd6100003, 0x02052144    ; 017d4: v_bfe_u32 v3, v68, 16, 1
    dd 0xd6100005, 0x02052145    ; 017dc: v_bfe_u32 v5, v69, 16, 1
    dd 0xd6100006, 0x02052146    ; 017e4: v_bfe_u32 v6, v70, 16, 1
    dd 0xd6550001, 0x03fe0342, 0x00007fff    ; 017ec: v_add3_u32 v1, v66, v1, 0x7fff
    dd 0xd6550002, 0x03fe0543, 0x00007fff    ; 017f8: v_add3_u32 v2, v67, v2, 0x7fff
    dd 0xd6550003, 0x03fe0744, 0x00007fff    ; 01804: v_add3_u32 v3, v68, v3, 0x7fff
    dd 0xd6550005, 0x03fe0b45, 0x00007fff    ; 01810: v_add3_u32 v5, v69, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d46, 0x00007fff    ; 0181c: v_add3_u32 v6, v70, v6, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 01828: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00010000, 0x07400201    ; 01830: v_dual_lshrrev_b32 v1, 16, v1 :: v_dual_bitop2_b32 v7, s0, v2 bitop3:0x40
    dd 0xd6100008, 0x02052148    ; 0183c: v_bfe_u32 v8, v72, 16, 1
    dd 0xd610000a, 0x02052149    ; 01844: v_bfe_u32 v10, v73, 16, 1
    dd 0x36120aff, 0xffff0000    ; 0184c: v_and_b32_e32 v9, 0xffff0000, v5
    dd 0x7c9a02ff, 0x00008000    ; 01854: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v1
    dd 0x32060690    ; 0185c: v_lshrrev_b32_e32 v3, 16, v3
    dd 0xd6550008, 0x03fe1148, 0x00007fff    ; 01860: v_add3_u32 v8, v72, v8, 0x7fff
    dd 0xca6a0280, 0x01060c90    ; 0186c: v_dual_cndmask_b32 v1, 0, v1 :: v_dual_lshrrev_b32 v6, 16, v6
    dd 0x7c8204ff, 0x8000ffff    ; 01874: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v2
    dd 0x02040e80    ; 0187c: v_cndmask_b32_e32 v2, 0, v7, vcc_lo
    dd 0x7c9a06ff, 0x00008000    ; 01880: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v3
    dd 0xd6100007, 0x02052147    ; 01888: v_bfe_u32 v7, v71, 16, 1
    dd 0x02060680    ; 01890: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 01894: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xd6550007, 0x03fe0f47, 0x00007fff    ; 0189c: v_add3_u32 v7, v71, v7, 0x7fff
    dd 0x020a1280    ; 018a8: v_cndmask_b32_e32 v5, 0, v9, vcc_lo
    dd 0x7c9a0cff, 0x00008000    ; 018ac: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xd6550009, 0x03fe1549, 0x00007fff    ; 018b4: v_add3_u32 v9, v73, v10, 0x7fff
    dd 0x36140eff, 0xffff0000    ; 018c0: v_and_b32_e32 v10, 0xffff0000, v7
    dd 0xca6a0c80, 0x0b081090    ; 018c8: v_dual_cndmask_b32 v11, 0, v6 :: v_dual_lshrrev_b32 v8, 16, v8
    dd 0x7c820eff, 0x8000ffff    ; 018d0: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x360c12ff, 0xffff0000    ; 018d8: v_and_b32_e32 v6, 0xffff0000, v9
    dd 0xcf252080, 0x6a0a0103, 0x0754050a    ; 018e0: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v7, v3, v5 bitop3:0x54
    dd 0x7c9a10ff, 0x00008000    ; 018ec: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0x02181080    ; 018f4: v_cndmask_b32_e32 v12, 0, v8, vcc_lo
    dd 0x7c8212ff, 0x8000ffff    ; 018f8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x3810150b    ; 01900: v_or_b32_e32 v8, v11, v10
    dd 0x02120c80    ; 01904: v_cndmask_b32_e32 v9, 0, v6, vcc_lo
    dd 0x380c0501    ; 01908: v_or_b32_e32 v6, v1, v2
    dd 0x3812130c    ; 0190c: v_or_b32_e32 v9, v12, v9
    dd 0xdb7c0020, 0x00000604    ; 01910: ds_store_b128 v4, v[6:9] offset:32
    dd 0x8c7e027e    ; 01918: s_or_b32 exec_lo, exec_lo, s2
    dd 0xcf212080, 0x00000087, 0x01400003    ; 0191c: v_dual_mov_b32 v3, 0 :: v_dual_bitop2_b32 v1, 7, v0 bitop3:0x40
    dd 0xbfc60000    ; 01928: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0192c: s_barrier_signal -1
    dd 0xbe810080    ; 01930: s_mov_b32 s1, 0
    dd 0xd6560002, 0x00c90701    ; 01934: v_lshl_or_b32 v2, v1, 3, s50
    dd 0xbe80000f    ; 0193c: s_mov_b32 s0, s15
    dd 0xcf551083, 0x00000084, 0x0000010e    ; 01940: v_dual_lshrrev_b32 v14, 3, v0 :: v_dual_lshlrev_b32 v0, 4, v1
    dd 0x84808100    ; 0194c: s_lshl_b64 s[0:1], s[0:1], 1
    dd 0xd6fa0002, 0x0408842f    ; 01950: v_mad_nc_u64_u32 v[2:3], s47, s66, v[2:3]
    dd 0xbf02800e    ; 01958: s_cmp_gt_i32 s14, 0
    dd 0x980d80c1    ; 0195c: s_cselect_b32 s13, -1, 0
    dd 0xbf02810e    ; 01960: s_cmp_gt_i32 s14, 1
    dd 0xd60b000f, 0x0401ff0e, 0x00000090    ; 01964: v_mad_u32_u24 v15, v14, 0x90, v0
    dd 0x980c80c1    ; 01970: s_cselect_b32 s12, -1, 0
    dd 0xbf02820e    ; 01974: s_cmp_gt_i32 s14, 2
    dd 0x3e040481    ; 01978: v_lshlrev_b64_e32 v[2:3], 1, v[2:3]
    dd 0x980380c1    ; 0197c: s_cselect_b32 s3, -1, 0
    dd 0xbf02830e    ; 01980: s_cmp_gt_i32 s14, 3
    dd 0xbf94ffff    ; 01984: s_barrier_wait 0xffff
    dd 0x980280c1    ; 01988: s_cselect_b32 s2, -1, 0
    dd 0x8b6a167e    ; 0198c: s_and_b32 vcc_lo, exec_lo, s22
    dd 0x50140404    ; 01990: v_add_nc_u64_e32 v[10:11], s[4:5], v[2:3]
    dd 0x50100406    ; 01994: v_add_nc_u64_e32 v[8:9], s[6:7], v[2:3]
    dd 0x500c0408    ; 01998: v_add_nc_u64_e32 v[6:7], s[8:9], v[2:3]
    dd 0x5008040a    ; 0199c: v_add_nc_u64_e32 v[4:5], s[10:11], v[2:3]
    dd 0xbfa300cc    ; 019a0: s_cbranch_vccz 204
    dd 0x4a1c1c22    ; 019a4: v_add_nc_u32_e32 v14, s34, v14
    dd 0xdbfc0000, 0x0000000f    ; 019a8: ds_load_b128 v[0:3], v15
    dd 0x8b047e0d    ; 019b0: s_and_b32 s4, s13, exec_lo
    dd 0xd6fa000c, 0x02021c00    ; 019b4: v_mad_nc_u64_u32 v[12:13], s0, v14, 0
    dd 0xd635000d, 0x04361c01    ; 019bc: v_mad_u32 v13, s1, v14, v13
    dd 0xbfa10005    ; 019c4: s_cbranch_scc0 5
    dd 0x5020150c    ; 019c8: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 019cc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 019d0: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e0c    ; 019dc: s_and_b32 s4, s12, exec_lo
    dd 0xbfa20140    ; 019e0: s_cbranch_scc1 320
    dd 0x8b047e03    ; 019e4: s_and_b32 s4, s3, exec_lo
    dd 0xbfa20145    ; 019e8: s_cbranch_scc1 325
    dd 0x8b047e02    ; 019ec: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 019f0: s_cbranch_scc0 5
    dd 0x5018090c    ; 019f4: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 019f8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 019fc: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0x4a1c1c90    ; 01a08: v_add_nc_u32_e32 v14, 16, v14
    dd 0xbfc60000    ; 01a0c: s_wait_dscnt 0x0
    dd 0xdbfc0900, 0x0000000f    ; 01a10: ds_load_b128 v[0:3], v15 offset:2304
    dd 0xd6fa000c, 0x02021c00    ; 01a18: v_mad_nc_u64_u32 v[12:13], s0, v14, 0
    dd 0x8b007e0d    ; 01a20: s_and_b32 s0, s13, exec_lo
    dd 0xd635000d, 0x04361c01    ; 01a24: v_mad_u32 v13, s1, v14, v13
    dd 0xbfa10005    ; 01a2c: s_cbranch_scc0 5
    dd 0x5014150c    ; 01a30: v_add_nc_u64_e32 v[10:11], v[12:13], v[10:11]
    dd 0xbfc60000    ; 01a34: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000a    ; 01a38: global_store_b128 v[10:11], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e0c    ; 01a44: s_and_b32 s0, s12, exec_lo
    dd 0xbfa20135    ; 01a48: s_cbranch_scc1 309
    dd 0x8b007e03    ; 01a4c: s_and_b32 s0, s3, exec_lo
    dd 0xbfa2013a    ; 01a50: s_cbranch_scc1 314
    dd 0x8b007e02    ; 01a54: s_and_b32 s0, s2, exec_lo
    dd 0xbfa2013f    ; 01a58: s_cbranch_scc1 319
    dd 0xbfa00143    ; 01a5c: s_branch 323
    dd 0xbe84007e    ; 01a60: s_mov_b32 s4, exec_lo
    dd 0x7d980221    ; 01a64: v_cmpx_gt_u32_e32 s33, v1
    dd 0xbfa5000c    ; 01a68: s_cbranch_execz 12
    dd 0xd60b0004, 0x0411ff01, 0x00000050    ; 01a6c: v_mad_u32_u24 v4, v1, 0x50, v4
    dd 0x4a020222    ; 01a78: v_add_nc_u32_e32 v1, s34, v1
    dd 0xdbfc0000, 0x04000004    ; 01a7c: ds_load_b128 v[4:7], v4
    dd 0xd6fa0002, 0x040a0200    ; 01a84: v_mad_nc_u64_u32 v[2:3], s0, v1, v[2:3]
    dd 0xbfc60000    ; 01a8c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000002    ; 01a90: global_store_b128 v[2:3], v[4:7], off
    dd 0xbfc50000    ; 01a9c: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 01aa0: s_or_b32 exec_lo, exec_lo, s4
    dd 0x8980a021    ; 01aa4: s_min_u32 s0, s33, 32
    dd 0x7c980000    ; 01aa8: v_cmp_gt_u32_e32 vcc_lo, s0, v0
    dd 0xbe80206a    ; 01aac: s_and_saveexec_b32 s0, vcc_lo
    dd 0xbfa5012e    ; 01ab0: s_cbranch_execz 302
    dd 0xcf452081, 0x00000022, 0x00540001    ; 01ab4: v_dual_lshlrev_b32 v1, 1, v0 :: v_dual_bitop2_b32 v0, s34, v0 bitop3:0x54
    dd 0xd8f00a00, 0x02000001    ; 01ac0: ds_load_u16 v2, v1 offset:2560
    dd 0xd6fa0000, 0x000a0001    ; 01ac8: v_mad_nc_u64_u32 v[0:1], s1, v0, s[2:3]
    dd 0xbfc60000    ; 01ad0: s_wait_dscnt 0x0
    dd 0xee06407c, 0x01000000, 0x00000000    ; 01ad4: global_store_b16 v[0:1], v2, off
    dd 0xbfb60003    ; 01ae0: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01ae4: s_endpgm
    dd 0x7e000000    ; 01ae8: v_nop
    dd 0x7e000000    ; 01aec: v_nop
    dd 0x7e000000    ; 01af0: v_nop
    dd 0x1604aaff, 0x00000110    ; 01af4: v_mul_u32_u24_e32 v2, 0x110, v85
    dd 0xcf448085, 0x00010080, 0x03000001    ; 01afc: v_dual_lshlrev_b32 v1, 5, v1 :: v_dual_mov_b32 v3, 0
    dd 0xb8230110    ; 01b08: s_mulk_i32 s35, 0x110
    dd 0xbeb30080    ; 01b0c: s_mov_b32 s51, 0
    dd 0x87802315    ; 01b10: s_lshl2_add_u32 s0, s21, s35
    dd 0x84828232    ; 01b14: s_lshl_b64 s[2:3], s[50:51], 2
    dd 0xd6550001, 0x04060400    ; 01b18: v_add3_u32 v1, s0, v2, v1
    dd 0xaa80423c    ; 01b20: s_mul_u64 s[0:1], s[60:61], s[66:67]
    dd 0x8b6a167e    ; 01b24: s_and_b32 vcc_lo, exec_lo, s22
    dd 0xdb7c0000, 0x00004a01    ; 01b28: ds_store_b128 v1, v[74:77]
    dd 0xdb7c0010, 0x00004e01    ; 01b30: ds_store_b128 v1, v[78:81] offset:16
    dd 0xdb7c0040, 0x00004201    ; 01b38: ds_store_b128 v1, v[66:69] offset:64
    dd 0xdb7c0050, 0x00004601    ; 01b40: ds_store_b128 v1, v[70:73] offset:80
    dd 0xbfc60000    ; 01b48: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01b4c: s_barrier_signal -1
    dd 0xcf455084, 0x00000084, 0x04000001    ; 01b50: v_dual_lshlrev_b32 v1, 4, v0 :: v_dual_lshrrev_b32 v4, 4, v0
    dd 0x84808200    ; 01b5c: s_lshl_b64 s[0:1], s[0:1], 2
    dd 0xa980002c    ; 01b60: s_add_nc_u64 s[0:1], s[44:45], s[0:1]
    dd 0x360402ff, 0x000000f0    ; 01b64: v_and_b32_e32 v2, 0xf0, v1
    dd 0xa9800200    ; 01b6c: s_add_nc_u64 s[0:1], s[0:1], s[2:3]
    dd 0x50000400    ; 01b70: v_add_nc_u64_e32 v[0:1], s[0:1], v[2:3]
    dd 0xbf94ffff    ; 01b74: s_barrier_wait 0xffff
    dd 0xbfa30094    ; 01b78: s_cbranch_vccz 148
    dd 0xd60b000e, 0x0409ff04, 0x00000110    ; 01b7c: v_mad_u32_u24 v14, v4, 0x110, v2
    dd 0x4a240822    ; 01b88: v_add_nc_u32_e32 v18, s34, v4
    dd 0xdbfc0000, 0x0200000e    ; 01b8c: ds_load_b128 v[2:5], v14
    dd 0xdbfc0880, 0x0600000e    ; 01b94: ds_load_b128 v[6:9], v14 offset:2176
    dd 0xdbfc1100, 0x0a00000e    ; 01b9c: ds_load_b128 v[10:13], v14 offset:4352
    dd 0xdbfc1980, 0x0e00000e    ; 01ba4: ds_load_b128 v[14:17], v14 offset:6528
    dd 0xcf410088, 0x00120090, 0x16001214    ; 01bac: v_dual_add_nc_u32 v20, 8, v18 :: v_dual_add_nc_u32 v22, 16, v18
    dd 0x4a302498    ; 01bb8: v_add_nc_u32_e32 v24, 24, v18
    dd 0xd6fa0012, 0x02022431    ; 01bbc: v_mad_nc_u64_u32 v[18:19], s49, v18, 0
    dd 0xd6fa0014, 0x02022831    ; 01bc4: v_mad_nc_u64_u32 v[20:21], s49, v20, 0
    dd 0xd6fa0016, 0x02022c31    ; 01bcc: v_mad_nc_u64_u32 v[22:23], s49, v22, 0
    dd 0xd6fa0018, 0x02023031    ; 01bd4: v_mad_nc_u64_u32 v[24:25], s49, v24, 0
    dd 0xd6520012, 0x04010512    ; 01bdc: v_lshl_add_u64 v[18:19], v[18:19], 2, v[0:1]
    dd 0xd6520014, 0x04010514    ; 01be4: v_lshl_add_u64 v[20:21], v[20:21], 2, v[0:1]
    dd 0xd6520016, 0x04010516    ; 01bec: v_lshl_add_u64 v[22:23], v[22:23], 2, v[0:1]
    dd 0xd6520000, 0x04010518    ; 01bf4: v_lshl_add_u64 v[0:1], v[24:25], 2, v[0:1]
    dd 0xbfc60003    ; 01bfc: s_wait_dscnt 0x3
    dd 0xee07407c, 0x01000000, 0x00000012    ; 01c00: global_store_b128 v[18:19], v[2:5], off
    dd 0xbfc60002    ; 01c0c: s_wait_dscnt 0x2
    dd 0xee07407c, 0x03000000, 0x00000014    ; 01c10: global_store_b128 v[20:21], v[6:9], off
    dd 0xbfc60001    ; 01c1c: s_wait_dscnt 0x1
    dd 0xee07407c, 0x05000000, 0x00000016    ; 01c20: global_store_b128 v[22:23], v[10:13], off
    dd 0xbfc60000    ; 01c2c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x07000000, 0x00000000    ; 01c30: global_store_b128 v[0:1], v[14:17], off
    dd 0xbfb60003    ; 01c3c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01c40: s_endpgm
    dd 0xd60b0002, 0x0409ff04, 0x00000090    ; 01c44: v_mad_u32_u24 v2, v4, 0x90, v2
    dd 0xbe80007e    ; 01c50: s_mov_b32 s0, exec_lo
    dd 0x7d980821    ; 01c54: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000b    ; 01c58: s_cbranch_execz 11
    dd 0xdbfc0000, 0x06000002    ; 01c5c: ds_load_b128 v[6:9], v2
    dd 0x4a060822    ; 01c64: v_add_nc_u32_e32 v3, s34, v4
    dd 0xd6fa000a, 0x02020631    ; 01c68: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401030a    ; 01c70: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xbfc60000    ; 01c78: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 01c7c: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 01c88: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01c8c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060890    ; 01c90: v_or_b32_e32 v3, 16, v4
    dd 0xbe80007e    ; 01c94: s_mov_b32 s0, exec_lo
    dd 0x7d980621    ; 01c98: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa500b3    ; 01c9c: s_cbranch_execz 179
    dd 0xdbfc0900, 0x04000002    ; 01ca0: ds_load_b128 v[4:7], v2 offset:2304
    dd 0x4a040622    ; 01ca8: v_add_nc_u32_e32 v2, s34, v3
    dd 0xd6fa0002, 0x02020431    ; 01cac: v_mad_nc_u64_u32 v[2:3], s49, v2, 0
    dd 0xd6520000, 0x04010302    ; 01cb4: v_lshl_add_u64 v[0:1], v[2:3], 1, v[0:1]
    dd 0xbfc60000    ; 01cbc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000000    ; 01cc0: global_store_b128 v[0:1], v[4:7], off
    dd 0xbfb60003    ; 01ccc: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01cd0: s_endpgm
    dd 0xbe84007e    ; 01cd4: s_mov_b32 s4, exec_lo
    dd 0x7d981c21    ; 01cd8: v_cmpx_gt_u32_e32 s33, v14
    dd 0xbfa5001a    ; 01cdc: s_cbranch_execz 26
    dd 0x4a201c22    ; 01ce0: v_add_nc_u32_e32 v16, s34, v14
    dd 0xdbfc0000, 0x0000000f    ; 01ce4: ds_load_b128 v[0:3], v15
    dd 0x8b057e0d    ; 01cec: s_and_b32 s5, s13, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 01cf0: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xd635000d, 0x04362001    ; 01cf8: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10005    ; 01d00: s_cbranch_scc0 5
    dd 0x5020150c    ; 01d04: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 01d08: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 01d0c: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e0c    ; 01d18: s_and_b32 s5, s12, exec_lo
    dd 0xbfa20095    ; 01d1c: s_cbranch_scc1 149
    dd 0x8b057e03    ; 01d20: s_and_b32 s5, s3, exec_lo
    dd 0xbfa2009a    ; 01d24: s_cbranch_scc1 154
    dd 0x8b057e02    ; 01d28: s_and_b32 s5, s2, exec_lo
    dd 0xbfa10005    ; 01d2c: s_cbranch_scc0 5
    dd 0x5018090c    ; 01d30: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 01d34: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 01d38: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 01d44: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 01d48: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 01d4c: s_wait_dscnt 0x0
    dd 0x38001c90    ; 01d50: v_or_b32_e32 v0, 16, v14
    dd 0xbe84007e    ; 01d54: s_mov_b32 s4, exec_lo
    dd 0x7d980021    ; 01d58: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa50083    ; 01d5c: s_cbranch_execz 131
    dd 0x4a1c0022    ; 01d60: v_add_nc_u32_e32 v14, s34, v0
    dd 0xdbfc0900, 0x0000000f    ; 01d64: ds_load_b128 v[0:3], v15 offset:2304
    dd 0xd6fa000c, 0x02021c00    ; 01d6c: v_mad_nc_u64_u32 v[12:13], s0, v14, 0
    dd 0x8b007e0d    ; 01d74: s_and_b32 s0, s13, exec_lo
    dd 0xd635000d, 0x04361c01    ; 01d78: v_mad_u32 v13, s1, v14, v13
    dd 0xbfa10005    ; 01d80: s_cbranch_scc0 5
    dd 0x5014150c    ; 01d84: v_add_nc_u64_e32 v[10:11], v[12:13], v[10:11]
    dd 0xbfc60000    ; 01d88: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000a    ; 01d8c: global_store_b128 v[10:11], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e0c    ; 01d98: s_and_b32 s0, s12, exec_lo
    dd 0xbfa20084    ; 01d9c: s_cbranch_scc1 132
    dd 0x8b007e03    ; 01da0: s_and_b32 s0, s3, exec_lo
    dd 0xbfa20089    ; 01da4: s_cbranch_scc1 137
    dd 0x8b007e02    ; 01da8: s_and_b32 s0, s2, exec_lo
    dd 0xbfa10005    ; 01dac: s_cbranch_scc0 5
    dd 0x5008090c    ; 01db0: v_add_nc_u64_e32 v[4:5], v[12:13], v[4:5]
    dd 0xbfc60000    ; 01db4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000004    ; 01db8: global_store_b128 v[4:5], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 01dc4: s_wait_xcnt 0x0
    dd 0xbfb00000    ; 01dc8: s_endpgm
    dd 0xd60b0002, 0x0409ff04, 0x00000110    ; 01dcc: v_mad_u32_u24 v2, v4, 0x110, v2
    dd 0xbe80007e    ; 01dd8: s_mov_b32 s0, exec_lo
    dd 0x7d980821    ; 01ddc: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000b    ; 01de0: s_cbranch_execz 11
    dd 0xdbfc0000, 0x06000002    ; 01de4: ds_load_b128 v[6:9], v2
    dd 0x4a060822    ; 01dec: v_add_nc_u32_e32 v3, s34, v4
    dd 0xd6fa000a, 0x02020631    ; 01df0: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401050a    ; 01df8: v_lshl_add_u64 v[10:11], v[10:11], 2, v[0:1]
    dd 0xbfc60000    ; 01e00: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 01e04: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 01e10: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01e14: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060888    ; 01e18: v_or_b32_e32 v3, 8, v4
    dd 0xbe80007e    ; 01e1c: s_mov_b32 s0, exec_lo
    dd 0x7d980621    ; 01e20: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000b    ; 01e24: s_cbranch_execz 11
    dd 0xdbfc0880, 0x06000002    ; 01e28: ds_load_b128 v[6:9], v2 offset:2176
    dd 0x4a060622    ; 01e30: v_add_nc_u32_e32 v3, s34, v3
    dd 0xd6fa000a, 0x02020631    ; 01e34: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401050a    ; 01e3c: v_lshl_add_u64 v[10:11], v[10:11], 2, v[0:1]
    dd 0xbfc60000    ; 01e44: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 01e48: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 01e54: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01e58: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060890    ; 01e5c: v_or_b32_e32 v3, 16, v4
    dd 0xbe80007e    ; 01e60: s_mov_b32 s0, exec_lo
    dd 0x7d980621    ; 01e64: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000b    ; 01e68: s_cbranch_execz 11
    dd 0xdbfc1100, 0x06000002    ; 01e6c: ds_load_b128 v[6:9], v2 offset:4352
    dd 0x4a060622    ; 01e74: v_add_nc_u32_e32 v3, s34, v3
    dd 0xd6fa000a, 0x02020631    ; 01e78: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401050a    ; 01e80: v_lshl_add_u64 v[10:11], v[10:11], 2, v[0:1]
    dd 0xbfc60000    ; 01e88: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 01e8c: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 01e98: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01e9c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060898    ; 01ea0: v_or_b32_e32 v3, 24, v4
    dd 0xbe80007e    ; 01ea4: s_mov_b32 s0, exec_lo
    dd 0x7d980621    ; 01ea8: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5002f    ; 01eac: s_cbranch_execz 47
    dd 0xdbfc1980, 0x04000002    ; 01eb0: ds_load_b128 v[4:7], v2 offset:6528
    dd 0x4a040622    ; 01eb8: v_add_nc_u32_e32 v2, s34, v3
    dd 0xd6fa0002, 0x02020431    ; 01ebc: v_mad_nc_u64_u32 v[2:3], s49, v2, 0
    dd 0xd6520000, 0x04010502    ; 01ec4: v_lshl_add_u64 v[0:1], v[2:3], 2, v[0:1]
    dd 0xbfc60000    ; 01ecc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000000    ; 01ed0: global_store_b128 v[0:1], v[4:7], off
    dd 0xbfb60003    ; 01edc: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01ee0: s_endpgm
    dd 0x5020110c    ; 01ee4: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 01ee8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 01eec: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 01ef8: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1febb    ; 01efc: s_cbranch_scc0 65211
    dd 0x50200d0c    ; 01f00: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 01f04: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 01f08: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 01f14: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2feb6    ; 01f18: s_cbranch_scc1 65206
    dd 0xbfa0feba    ; 01f1c: s_branch 65210
    dd 0x5010110c    ; 01f20: v_add_nc_u64_e32 v[8:9], v[12:13], v[8:9]
    dd 0xbfc60000    ; 01f24: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000008    ; 01f28: global_store_b128 v[8:9], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e03    ; 01f34: s_and_b32 s0, s3, exec_lo
    dd 0xbfa1fec6    ; 01f38: s_cbranch_scc0 65222
    dd 0x500c0d0c    ; 01f3c: v_add_nc_u64_e32 v[6:7], v[12:13], v[6:7]
    dd 0xbfc60000    ; 01f40: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000006    ; 01f44: global_store_b128 v[6:7], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e02    ; 01f50: s_and_b32 s0, s2, exec_lo
    dd 0xbfa10005    ; 01f54: s_cbranch_scc0 5
    dd 0x5008090c    ; 01f58: v_add_nc_u64_e32 v[4:5], v[12:13], v[4:5]
    dd 0xbfc60000    ; 01f5c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000004    ; 01f60: global_store_b128 v[4:5], v[0:3], off scope:SCOPE_SYS
    dd 0xbfb60003    ; 01f6c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01f70: s_endpgm
    dd 0x5020110c    ; 01f74: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 01f78: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 01f7c: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e03    ; 01f88: s_and_b32 s5, s3, exec_lo
    dd 0xbfa1ff66    ; 01f8c: s_cbranch_scc0 65382
    dd 0x50200d0c    ; 01f90: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 01f94: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 01f98: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e02    ; 01fa4: s_and_b32 s5, s2, exec_lo
    dd 0xbfa2ff61    ; 01fa8: s_cbranch_scc1 65377
    dd 0xbfa0ff65    ; 01fac: s_branch 65381
    dd 0x5010110c    ; 01fb0: v_add_nc_u64_e32 v[8:9], v[12:13], v[8:9]
    dd 0xbfc60000    ; 01fb4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000008    ; 01fb8: global_store_b128 v[8:9], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e03    ; 01fc4: s_and_b32 s0, s3, exec_lo
    dd 0xbfa1ff77    ; 01fc8: s_cbranch_scc0 65399
    dd 0x500c0d0c    ; 01fcc: v_add_nc_u64_e32 v[6:7], v[12:13], v[6:7]
    dd 0xbfc60000    ; 01fd0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000006    ; 01fd4: global_store_b128 v[6:7], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e02    ; 01fe0: s_and_b32 s0, s2, exec_lo
    dd 0xbfa2ff72    ; 01fe4: s_cbranch_scc1 65394
    dd 0xbfa0ff76    ; 01fe8: s_branch 65398
