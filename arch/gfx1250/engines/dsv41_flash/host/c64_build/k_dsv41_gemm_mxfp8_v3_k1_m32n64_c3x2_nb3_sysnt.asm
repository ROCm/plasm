; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; MXFP8 GEMM 32 x 64 with the push epilogue, non-temporal stores.
; LDS 154432 B, kernarg 216 B, code 8256 B.
bits 64

    db 0x40, 0x5b, 0x02, 0x00, 0x00, 0x00, 0x00, 0x00, 0xd8, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x10, 0x04, 0x00, 0x00
    db 0x15, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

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
    dd 0xbf8704a9    ; 00060: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xbf0ac215    ; 00064: s_cmp_lt_u32 s21, -2
    dd 0x981580c1    ; 00068: s_cselect_b32 s21, -1, 0
    dd 0x8c141514    ; 0006c: s_or_b32 s20, s20, s21
    dd 0xbf02813e    ; 00070: s_cmp_gt_i32 s62, 1
    dd 0x981580c1    ; 00074: s_cselect_b32 s21, -1, 0
    dd 0x8116ff30, 0xffffebff    ; 00078: s_add_co_i32 s22, s48, 0xffffebff
    dd 0x8c141415    ; 00080: s_or_b32 s20, s21, s20
    dd 0xbf0aff16, 0xfffff1ff    ; 00084: s_cmp_lt_u32 s22, 0xfffff1ff
    dd 0x981580c1    ; 0008c: s_cselect_b32 s21, -1, 0
    dd 0x8b16ff30, 0x000001ff    ; 00090: s_and_b32 s22, s48, 0x1ff
    dd 0x8b17ff2f, 0x0000007f    ; 00098: s_and_b32 s23, s47, 0x7f
    dd 0x8c141514    ; 000a0: s_or_b32 s20, s20, s21
    dd 0x8c151617    ; 000a4: s_or_b32 s21, s23, s22
    dd 0x981580c1    ; 000a8: s_cselect_b32 s21, -1, 0
    dd 0xb896199c    ; 000ac: s_getreg_b32 s22, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x8c141514    ; 000b0: s_or_b32 s20, s20, s21
    dd 0xbf068016    ; 000b4: s_cmp_eq_u32 s22, 0
    dd 0x981580c1    ; 000b8: s_cselect_b32 s21, -1, 0
    dd 0x9316ff72, 0x0004000c    ; 000bc: s_bfe_u32 s22, ttmp6, 0x4000c
    dd 0xbf8704a9    ; 000c4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xbf078516    ; 000c8: s_cmp_lg_u32 s22, 5
    dd 0x981680c1    ; 000cc: s_cselect_b32 s22, -1, 0
    dd 0x8c151516    ; 000d0: s_or_b32 s21, s22, s21
    dd 0xbf870499    ; 000d4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c141415    ; 000d8: s_or_b32 s20, s21, s20
    dd 0x8b6a147e    ; 000dc: s_and_b32 vcc_lo, exec_lo, s20
    dd 0xbfa407b3    ; 000e0: s_cbranch_vccnz 1971
    dd 0x8114ff2e, 0x0000005f    ; 000e4: s_add_co_i32 s20, s46, 0x5f
    dd 0x7ea80500    ; 000ec: v_readfirstlane_b32 s84, v0
    dd 0x9694ff14, 0xaaaaaaab    ; 000f0: s_mul_hi_u32 s20, s20, 0xaaaaaaab
    dd 0x8519872f    ; 000f8: s_lshr_b32 s25, s47, 7
    dd 0x85148614    ; 000fc: s_lshr_b32 s20, s20, 6
    dd 0xbf0a8232    ; 00100: s_cmp_lt_u32 s50, 2
    dd 0x96141914    ; 00104: s_mul_i32 s20, s20, s25
    dd 0xbfa2001a    ; 00108: s_cbranch_scc1 26
    dd 0xbe956514    ; 0010c: s_cvt_f32_u32 s21, s20
    dd 0x81961480    ; 00110: s_sub_co_i32 s22, 0, s20
    dd 0xbf87029a    ; 00114: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd6840015, 0x02010015    ; 00118: v_s_rcp_f32 s21, s21
    dd 0xa215ff15, 0x4f7ffffe    ; 00120: s_mul_f32 s21, s21, 0x4f7ffffe
    dd 0xbf87059b    ; 00128: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe956715    ; 0012c: s_cvt_u32_f32 s21, s21
    dd 0x96161516    ; 00130: s_mul_i32 s22, s22, s21
    dd 0xbf870499    ; 00134: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96961615    ; 00138: s_mul_hi_u32 s22, s21, s22
    dd 0x81151615    ; 0013c: s_add_co_i32 s21, s21, s22
    dd 0xbf870499    ; 00140: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96951575    ; 00144: s_mul_hi_u32 s21, ttmp9, s21
    dd 0x96161415    ; 00148: s_mul_i32 s22, s21, s20
    dd 0x81178115    ; 0014c: s_add_co_i32 s23, s21, 1
    dd 0x81961675    ; 00150: s_sub_co_i32 s22, ttmp9, s22
    dd 0xbf870009    ; 00154: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81981416    ; 00158: s_sub_co_i32 s24, s22, s20
    dd 0xbf091416    ; 0015c: s_cmp_ge_u32 s22, s20
    dd 0x98151517    ; 00160: s_cselect_b32 s21, s23, s21
    dd 0x98161618    ; 00164: s_cselect_b32 s22, s24, s22
    dd 0x81178115    ; 00168: s_add_co_i32 s23, s21, 1
    dd 0xbf091416    ; 0016c: s_cmp_ge_u32 s22, s20
    dd 0x98421517    ; 00170: s_cselect_b32 s66, s23, s21
    dd 0xbe956519    ; 00174: s_cvt_f32_u32 s21, s25
    dd 0x81961980    ; 00178: s_sub_co_i32 s22, 0, s25
    dd 0x96141442    ; 0017c: s_mul_i32 s20, s66, s20
    dd 0xbec30080    ; 00180: s_mov_b32 s67, 0
    dd 0xd6840015, 0x02010015    ; 00184: v_s_rcp_f32 s21, s21
    dd 0x81941475    ; 0018c: s_sub_co_i32 s20, ttmp9, s20
    dd 0xbe970043    ; 00190: s_mov_b32 s23, s67
    dd 0xbf870595    ; 00194: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa215ff15, 0x4f7ffffe    ; 00198: s_mul_f32 s21, s21, 0x4f7ffffe
    dd 0xbe956715    ; 001a0: s_cvt_u32_f32 s21, s21
    dd 0xbf87049b    ; 001a4: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96161516    ; 001a8: s_mul_i32 s22, s22, s21
    dd 0x96961615    ; 001ac: s_mul_hi_u32 s22, s21, s22
    dd 0xbf870009    ; 001b0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81161615    ; 001b4: s_add_co_i32 s22, s21, s22
    dd 0xbf068080    ; 001b8: s_cmp_eq_u32 0, 0
    dd 0xbe950043    ; 001bc: s_mov_b32 s21, s67
    dd 0xbe804fc1    ; 001c0: s_barrier_signal_isfirst -1
    dd 0xaa961614    ; 001c4: s_mul_u64 s[22:23], s[20:21], s[22:23]
    dd 0xbf94ffff    ; 001c8: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 001cc: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 001d0: s_barrier_signal -3
    dd 0x96151917    ; 001d4: s_mul_i32 s21, s23, s25
    dd 0x85188554    ; 001d8: s_lshr_b32 s24, s84, 5
    dd 0x81951514    ; 001dc: s_sub_co_i32 s21, s20, s21
    dd 0x81168117    ; 001e0: s_add_co_i32 s22, s23, 1
    dd 0x819a1915    ; 001e4: s_sub_co_i32 s26, s21, s25
    dd 0xbf091915    ; 001e8: s_cmp_ge_u32 s21, s25
    dd 0xbf94fffd    ; 001ec: s_barrier_wait 0xfffd
    dd 0x98161716    ; 001f0: s_cselect_b32 s22, s22, s23
    dd 0x9815151a    ; 001f4: s_cselect_b32 s21, s26, s21
    dd 0x81178116    ; 001f8: s_add_co_i32 s23, s22, 1
    dd 0xbf091915    ; 001fc: s_cmp_ge_u32 s21, s25
    dd 0x98151617    ; 00200: s_cselect_b32 s21, s23, s22
    dd 0x8b168f72    ; 00204: s_and_b32 s22, ttmp6, 15
    dd 0x96171915    ; 00208: s_mul_i32 s23, s21, s25
    dd 0x9699ff16, 0xaaaaaaab    ; 0020c: s_mul_hi_u32 s25, s22, 0xaaaaaaab
    dd 0x81941714    ; 00214: s_sub_co_i32 s20, s20, s23
    dd 0x85198119    ; 00218: s_lshr_b32 s25, s25, 1
    dd 0x96158315    ; 0021c: s_mul_i32 s21, s21, 3
    dd 0x96178319    ; 00220: s_mul_i32 s23, s25, 3
    dd 0x84198619    ; 00224: s_lshl_b32 s25, s25, 6
    dd 0x81961716    ; 00228: s_sub_co_i32 s22, s22, s23
    dd 0x84148714    ; 0022c: s_lshl_b32 s20, s20, 7
    dd 0x81151615    ; 00230: s_add_co_i32 s21, s21, s22
    dd 0x81321914    ; 00234: s_add_co_i32 s50, s20, s25
    dd 0x84161689    ; 00238: s_lshl_b32 s22, 9, s22
    dd 0x84228515    ; 0023c: s_lshl_b32 s34, s21, 5
    dd 0x84171787    ; 00240: s_lshl_b32 s23, 7, s23
    dd 0xbf06803f    ; 00244: s_cmp_eq_u32 s63, 0
    dd 0x98193f30    ; 00248: s_cselect_b32 s25, s48, s63
    dd 0x8a95222e    ; 0024c: s_max_u32 s21, s46, s34
    dd 0x85148530    ; 00250: s_lshr_b32 s20, s48, 5
    dd 0x81a12215    ; 00254: s_sub_co_i32 s33, s21, s34
    dd 0xbf068018    ; 00258: s_cmp_eq_u32 s24, 0
    dd 0x984180c1    ; 0025c: s_cselect_b32 s65, -1, 0
    dd 0xbf08222e    ; 00260: s_cmp_gt_u32 s46, s34
    dd 0x985080c1    ; 00264: s_cselect_b32 s80, -1, 0
    dd 0xbf870499    ; 00268: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b155041    ; 0026c: s_and_b32 s21, s65, s80
    dd 0x8b157e15    ; 00270: s_and_b32 s21, s21, exec_lo
    dd 0xbfa1001f    ; 00274: s_cbranch_scc0 31
    dd 0xbea30080    ; 00278: s_mov_b32 s35, 0
    dd 0x851a8519    ; 0027c: s_lshr_b32 s26, s25, 5
    dd 0xbe9b0023    ; 00280: s_mov_b32 s27, s35
    dd 0xaa9e4236    ; 00284: s_mul_u64 s[30:31], s[54:55], s[66:67]
    dd 0xaaaa221a    ; 00288: s_mul_u64 s[42:43], s[26:27], s[34:35]
    dd 0x84459014    ; 0028c: s_lshl_b32 s69, s20, 16
    dd 0xa994262a    ; 00290: s_add_nc_u64 s[20:21], s[42:43], s[38:39]
    dd 0xbe9d00ff, 0x00024600    ; 00294: s_mov_b32 s29, 0x24600
    dd 0xa99e1e14    ; 0029c: s_add_nc_u64 s[30:31], s[20:21], s[30:31]
    dd 0xbe9c0081    ; 002a0: s_mov_b32 s28, 1
    dd 0x8b14ff1f, 0x01ffffff    ; 002a4: s_and_b32 s20, s31, 0x1ffffff
    dd 0x8c44ff16, 0x00200000    ; 002ac: s_or_b32 s68, s22, 0x200000
    dd 0x84469021    ; 002b4: s_lshl_b32 s70, s33, 16
    dd 0xbeca00ff, 0x00010000    ; 002b8: s_mov_b32 s74, 0x10000
    dd 0xbec800a0    ; 002c0: s_mov_b32 s72, 32
    dd 0x8c1fff14, 0x80000000    ; 002c4: s_or_b32 s31, s20, 0x80000000
    dd 0xbec700ff, 0x00a00000    ; 002cc: s_mov_b32 s71, 0xa00000
    dd 0xbec9001a    ; 002d4: s_mov_b32 s73, s26
    dd 0xbecb0023    ; 002d8: s_mov_b32 s75, s35
    dd 0xbf870009    ; 002dc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c000000, 0x7c7c441c    ; 002e0: tensor_load_to_lds s[28:31], s[68:75]
    dd 0x7e000000    ; 002ec: v_nop
    dd 0xbfa00020    ; 002f0: s_branch 32
    dd 0xbf078218    ; 002f4: s_cmp_lg_u32 s24, 2
    dd 0xbec80082    ; 002f8: s_mov_b32 s72, 2
    dd 0xbfa2001d    ; 002fc: s_cbranch_scc1 29
    dd 0xbecb0080    ; 00300: s_mov_b32 s75, 0
    dd 0x854a8532    ; 00304: s_lshr_b32 s74, s50, 5
    dd 0xbe95004b    ; 00308: s_mov_b32 s21, s75
    dd 0xaa9a423a    ; 0030c: s_mul_u64 s[26:27], s[58:59], s[66:67]
    dd 0xaa9e4a14    ; 00310: s_mul_u64 s[30:31], s[20:21], s[74:75]
    dd 0xbe9d00ff, 0x00025a00    ; 00314: s_mov_b32 s29, 0x25a00
    dd 0xa99e2a1e    ; 0031c: s_add_nc_u64 s[30:31], s[30:31], s[42:43]
    dd 0xbe9c0081    ; 00320: s_mov_b32 s28, 1
    dd 0xa99e1a1e    ; 00324: s_add_nc_u64 s[30:31], s[30:31], s[26:27]
    dd 0x8c44ff17, 0x00200000    ; 00328: s_or_b32 s68, s23, 0x200000
    dd 0x8b15ff1f, 0x01ffffff    ; 00330: s_and_b32 s21, s31, 0x1ffffff
    dd 0x84459014    ; 00338: s_lshl_b32 s69, s20, 16
    dd 0xbec700ff, 0x00a00000    ; 0033c: s_mov_b32 s71, 0xa00000
    dd 0xbec600ff, 0x00020000    ; 00344: s_mov_b32 s70, 0x20000
    dd 0xbeca00ff, 0x00010000    ; 0034c: s_mov_b32 s74, 0x10000
    dd 0x8c1fff15, 0x80000000    ; 00354: s_or_b32 s31, s21, 0x80000000
    dd 0xbec90014    ; 0035c: s_mov_b32 s73, s20
    dd 0xbf870009    ; 00360: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c400000, 0x7c7c441c    ; 00364: tensor_load_to_lds s[28:31], s[68:75] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 00370: v_nop
    dd 0x8b188118    ; 00374: s_and_b32 s24, s24, 1
    dd 0xbeab0080    ; 00378: s_mov_b32 s43, 0
    dd 0x84238418    ; 0037c: s_lshl_b32 s35, s24, 4
    dd 0xbe940019    ; 00380: s_mov_b32 s20, s25
    dd 0x8c2a2322    ; 00384: s_or_b32 s42, s34, s35
    dd 0xbe95002b    ; 00388: s_mov_b32 s21, s43
    dd 0x841c8118    ; 0038c: s_lshl_b32 s28, s24, 1
    dd 0x851d8432    ; 00390: s_lshr_b32 s29, s50, 4
    dd 0xaa942a14    ; 00394: s_mul_u64 s[20:21], s[20:21], s[42:43]
    dd 0x8c2a1c1d    ; 00398: s_or_b32 s42, s29, s28
    dd 0x841c8430    ; 0039c: s_lshl_b32 s28, s48, 4
    dd 0xbf0ac054    ; 003a0: s_cmp_lt_u32 s84, 64
    dd 0xbe9d002b    ; 003a4: s_mov_b32 s29, s43
    dd 0x985180c1    ; 003a8: s_cselect_b32 s81, -1, 0
    dd 0xbf0aff54, 0x00000080    ; 003ac: s_cmp_lt_u32 s84, 0x80
    dd 0xaa9a4234    ; 003b4: s_mul_u64 s[26:27], s[52:53], s[66:67]
    dd 0xa9942414    ; 003b8: s_add_nc_u64 s[20:21], s[20:21], s[36:37]
    dd 0xaa9e2a1c    ; 003bc: s_mul_u64 s[30:31], s[28:29], s[42:43]
    dd 0x985280c1    ; 003c0: s_cselect_b32 s82, -1, 0
    dd 0x841d8e18    ; 003c4: s_lshl_b32 s29, s24, 14
    dd 0x8c24ff17, 0x00200000    ; 003c8: s_or_b32 s36, s23, 0x200000
    dd 0xa9be1a14    ; 003d0: s_add_nc_u64 s[62:63], s[20:21], s[26:27]
    dd 0xaa944238    ; 003d4: s_mul_u64 s[20:21], s[56:57], s[66:67]
    dd 0xa99a281e    ; 003d8: s_add_nc_u64 s[26:27], s[30:31], s[40:41]
    dd 0xbf082321    ; 003dc: s_cmp_gt_u32 s33, s35
    dd 0xa9ce141a    ; 003e0: s_add_nc_u64 s[78:79], s[26:27], s[20:21]
    dd 0x985380c1    ; 003e4: s_cselect_b32 s83, -1, 0
    dd 0x81952321    ; 003e8: s_sub_co_i32 s21, s33, s35
    dd 0x9639ff18, 0x00002100    ; 003ec: s_mul_i32 s57, s24, 0x2100
    dd 0x8c14ff16, 0x07b00000    ; 003f4: s_or_b32 s20, s22, 0x7b00000
    dd 0x84169015    ; 003fc: s_lshl_b32 s22, s21, 16
    dd 0xbeaa00ff, 0x00010000    ; 00400: s_mov_b32 s42, 0x10000
    dd 0xbea50484    ; 00408: s_brev_b32 s37, 4
    dd 0xbe9504c0    ; 0040c: s_brev_b32 s21, 64
    dd 0x8c35ff39, 0x00018000    ; 00410: s_or_b32 s53, s57, 0x18000
    dd 0xbe980090    ; 00418: s_mov_b32 s24, 16
    dd 0xbf08bf54    ; 0041c: s_cmp_gt_u32 s84, 63
    dd 0xbea80082    ; 00420: s_mov_b32 s40, 2
    dd 0xbea600ff, 0x00020000    ; 00424: s_mov_b32 s38, 0x20000
    dd 0xbea70025    ; 0042c: s_mov_b32 s39, s37
    dd 0xbea9001c    ; 00430: s_mov_b32 s41, s28
    dd 0xbe970015    ; 00434: s_mov_b32 s23, s21
    dd 0xbe9a002a    ; 00438: s_mov_b32 s26, s42
    dd 0xbe9b002b    ; 0043c: s_mov_b32 s27, s43
    dd 0xbfa2000f    ; 00440: s_cbranch_scc1 15
    dd 0x8b1c7e53    ; 00444: s_and_b32 s28, s83, exec_lo
    dd 0xbfa1001a    ; 00448: s_cbranch_scc0 26
    dd 0x8b1cff3f, 0x01ffffff    ; 0044c: s_and_b32 s28, s63, 0x1ffffff
    dd 0xbeb40081    ; 00454: s_mov_b32 s52, 1
    dd 0x8c37ff1c, 0x80000000    ; 00458: s_or_b32 s55, s28, 0x80000000
    dd 0xbeb6003e    ; 00460: s_mov_b32 s54, s62
    dd 0x7e000000    ; 00464: v_nop
    dd 0xbfcb000a    ; 00468: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1434    ; 0046c: tensor_load_to_lds s[52:55], s[20:27]
    dd 0x7e000000    ; 00478: v_nop
    dd 0xbfa0000d    ; 0047c: s_branch 13
    dd 0x8b1c7e52    ; 00480: s_and_b32 s28, s82, exec_lo
    dd 0xbfa1000b    ; 00484: s_cbranch_scc0 11
    dd 0x8b1eff4f, 0x01ffffff    ; 00488: s_and_b32 s30, s79, 0x1ffffff
    dd 0xbe9c0081    ; 00490: s_mov_b32 s28, 1
    dd 0x8c1fff1e, 0x80000000    ; 00494: s_or_b32 s31, s30, 0x80000000
    dd 0xbe9e004e    ; 0049c: s_mov_b32 s30, s78
    dd 0xbfcb000a    ; 004a0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c241c    ; 004a4: tensor_load_to_lds s[28:31], s[36:43] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 004b0: v_nop
    dd 0x8b6a517e    ; 004b4: s_and_b32 vcc_lo, exec_lo, s81
    dd 0xbfa30013    ; 004b8: s_cbranch_vccz 19
    dd 0xbeb80081    ; 004bc: s_mov_b32 s56, 1
    dd 0x8b1c7e53    ; 004c0: s_and_b32 s28, s83, exec_lo
    dd 0xbfa10021    ; 004c4: s_cbranch_scc0 33
    dd 0xa9baff3e, 0x00000200    ; 004c8: s_add_nc_u64 s[58:59], s[62:63], 0x200
    dd 0x8139ff39, 0x0001c200    ; 004d0: s_add_co_i32 s57, s57, 0x1c200
    dd 0x8b1cff3b, 0x01ffffff    ; 004d8: s_and_b32 s28, s59, 0x1ffffff
    dd 0xbf870009    ; 004e0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c3bff1c, 0x80000000    ; 004e4: s_or_b32 s59, s28, 0x80000000
    dd 0x7e000000    ; 004ec: v_nop
    dd 0xbfcb000a    ; 004f0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1438    ; 004f4: tensor_load_to_lds s[56:59], s[20:27]
    dd 0x7e000000    ; 00500: v_nop
    dd 0xbfa00011    ; 00504: s_branch 17
    dd 0xbeb80081    ; 00508: s_mov_b32 s56, 1
    dd 0x8b1c7e52    ; 0050c: s_and_b32 s28, s82, exec_lo
    dd 0xbfa1000e    ; 00510: s_cbranch_scc0 14
    dd 0xa9baff4e, 0x00002000    ; 00514: s_add_nc_u64 s[58:59], s[78:79], 0x2000
    dd 0x8c39ff1d, 0x00008000    ; 0051c: s_or_b32 s57, s29, 0x8000
    dd 0x8b1cff3b, 0x01ffffff    ; 00524: s_and_b32 s28, s59, 0x1ffffff
    dd 0xbf870009    ; 0052c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c3bff1c, 0x80000000    ; 00530: s_or_b32 s59, s28, 0x80000000
    dd 0xbfcb000a    ; 00538: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c2438    ; 0053c: tensor_load_to_lds s[56:59], s[36:43] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 00548: v_nop
    dd 0xcf212080, 0x0000009f, 0x5640004a    ; 0054c: v_dual_mov_b32 v74, 0 :: v_dual_bitop2_b32 v86, 31, v0 bitop3:0x40
    dd 0x36aa008f    ; 00558: v_and_b32_e32 v85, 15, v0
    dd 0xcf212080, 0x00000090, 0x5440004c    ; 0055c: v_dual_mov_b32 v76, 0 :: v_dual_bitop2_b32 v84, 16, v0 bitop3:0x40
    dd 0xbf8701a3    ; 00568: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x3004ac84    ; 0056c: v_lshlrev_b32_e32 v2, 4, v86
    dd 0xa9baff4e, 0x00004000    ; 00570: s_add_nc_u64 s[58:59], s[78:79], 0x4000
    dd 0xcf212080, 0x00000023, 0x5354554b    ; 00578: v_dual_mov_b32 v75, 0 :: v_dual_bitop2_b32 v83, s35, v85 bitop3:0x54
    dd 0x8b1eff3b, 0x01ffffff    ; 00584: s_and_b32 s30, s59, 0x1ffffff
    dd 0x851c8654    ; 0058c: s_lshr_b32 s28, s84, 6
    dd 0x8c3bff1e, 0x80000000    ; 00590: s_or_b32 s59, s30, 0x80000000
    dd 0xbf870001    ; 00598: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd60b0001, 0x0551ff53, 0x00000210    ; 0059c: v_mad_u32_u24 v1, v83, 0x210, v84
    dd 0xb01e00a0    ; 005a8: s_movk_i32 s30, 0xa0
    dd 0xa9c6ff3e, 0x00000400    ; 005ac: s_add_nc_u64 s[70:71], s[62:63], 0x400
    dd 0xd6560058, 0x04091c1c    ; 005b4: v_lshl_or_b32 v88, s28, 14, v2
    dd 0xd60b0059, 0x03fc3d53, 0x00024600    ; 005bc: v_mad_u32_u24 v89, v83, s30, 0x24600
    dd 0xbe9e00ff, 0x00018000    ; 005c8: s_mov_b32 s30, 0x18000
    dd 0xbf870009    ; 005d0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf212080, 0x0000001e, 0x5754014d    ; 005d4: v_dual_mov_b32 v77, 0 :: v_dual_bitop2_b32 v87, s30, v1 bitop3:0x54
    dd 0xca100080, 0x4e4e0080    ; 005e0: v_dual_mov_b32 v78, 0 :: v_dual_mov_b32 v79, 0
    dd 0xca100080, 0x50500080    ; 005e8: v_dual_mov_b32 v80, 0 :: v_dual_mov_b32 v81, 0
    dd 0xca100080, 0x42420080    ; 005f0: v_dual_mov_b32 v66, 0 :: v_dual_mov_b32 v67, 0
    dd 0xca100080, 0x44440080    ; 005f8: v_dual_mov_b32 v68, 0 :: v_dual_mov_b32 v69, 0
    dd 0xca100080, 0x46460080    ; 00600: v_dual_mov_b32 v70, 0 :: v_dual_mov_b32 v71, 0
    dd 0xca100080, 0x48480080    ; 00608: v_dual_mov_b32 v72, 0 :: v_dual_mov_b32 v73, 0
    dd 0xbfcb0001    ; 00610: s_wait_tensorcnt 0x1
    dd 0x8b1fff47, 0x01ffffff    ; 00614: s_and_b32 s31, s71, 0x1ffffff
    dd 0x9634ff1c, 0x000000a0    ; 0061c: s_mul_i32 s52, s28, 0xa0
    dd 0x85308930    ; 00624: s_lshr_b32 s48, s48, 9
    dd 0x8c47ff1f, 0x80000000    ; 00628: s_or_b32 s71, s31, 0x80000000
    dd 0x8c34ff34, 0x00025a00    ; 00630: s_or_b32 s52, s52, 0x25a00
    dd 0xbec80081    ; 00638: s_mov_b32 s72, 1
    dd 0xbec40081    ; 0063c: s_mov_b32 s68, 1
    dd 0xbec90082    ; 00640: s_mov_b32 s73, 2
    dd 0xbe9f0080    ; 00644: s_mov_b32 s31, 0
    dd 0xbeb60080    ; 00648: s_mov_b32 s54, 0
    dd 0xbeb70080    ; 0064c: s_mov_b32 s55, 0
    dd 0xbe804ec1    ; 00650: s_barrier_signal -1
    dd 0xbfa0000c    ; 00654: s_branch 12
    dd 0xbfcb0000    ; 00658: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 0065c: s_barrier_signal -1
    dd 0xcc350000, 0x02020352, 0xcc330042, 0x050a4502    ; 00660: v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[2:17], v[34:49], v[66:73], v82, v1
    dd 0x811e8137    ; 00670: s_add_co_i32 s30, s55, 1
    dd 0xbec90037    ; 00674: s_mov_b32 s73, s55
    dd 0xbf07831e    ; 00678: s_cmp_lg_u32 s30, 3
    dd 0x9837801e    ; 0067c: s_cselect_b32 s55, s30, 0
    dd 0xbf063036    ; 00680: s_cmp_eq_u32 s54, s48
    dd 0xbfa200fc    ; 00684: s_cbranch_scc1 252
    dd 0x811e8236    ; 00688: s_add_co_i32 s30, s54, 2
    dd 0xbf068036    ; 0068c: s_cmp_eq_u32 s54, 0
    dd 0xbf94ffff    ; 00690: s_barrier_wait 0xffff
    dd 0x984a80c1    ; 00694: s_cselect_b32 s74, -1, 0
    dd 0xbf078036    ; 00698: s_cmp_lg_u32 s54, 0
    dd 0xbfa10004    ; 0069c: s_cbranch_scc0 4
    dd 0x8b397e41    ; 006a0: s_and_b32 s57, s65, exec_lo
    dd 0xbfa1001c    ; 006a4: s_cbranch_scc0 28
    dd 0xbe804ec3    ; 006a8: s_barrier_signal -3
    dd 0xbfa0001a    ; 006ac: s_branch 26
    dd 0xbf09301e    ; 006b0: s_cmp_ge_u32 s30, s48
    dd 0xbfa20018    ; 006b4: s_cbranch_scc1 24
    dd 0x8b39517e    ; 006b8: s_and_b32 s57, exec_lo, s81
    dd 0xbfa1000c    ; 006bc: s_cbranch_scc0 12
    dd 0x8b397e53    ; 006c0: s_and_b32 s57, s83, exec_lo
    dd 0xbfa10014    ; 006c4: s_cbranch_scc0 20
    dd 0x9639ff49, 0x00004200    ; 006c8: s_mul_i32 s57, s73, 0x4200
    dd 0xbf870009    ; 006d0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81453539    ; 006d4: s_add_co_i32 s69, s57, s53
    dd 0xbfcb000a    ; 006d8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1444    ; 006dc: tensor_load_to_lds s[68:71], s[20:27]
    dd 0x7e000000    ; 006e8: v_nop
    dd 0xbfa0000a    ; 006ec: s_branch 10
    dd 0x8b397e52    ; 006f0: s_and_b32 s57, s82, exec_lo
    dd 0xbfa10008    ; 006f4: s_cbranch_scc0 8
    dd 0x84398f49    ; 006f8: s_lshl_b32 s57, s73, 15
    dd 0xbf870009    ; 006fc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c391d39    ; 00700: s_or_b32 s57, s57, s29
    dd 0xbfcb000a    ; 00704: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c2438    ; 00708: tensor_load_to_lds s[56:59], s[36:43] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 00714: v_nop
    dd 0x84458436    ; 00718: s_lshl_b32 s69, s54, 4
    dd 0xd656005a, 0x05611e37    ; 0071c: v_lshl_or_b32 v90, s55, 15, v88
    dd 0x81394534    ; 00724: s_add_co_i32 s57, s52, s69
    dd 0xd635005b, 0x055dfe37, 0x00004200    ; 00728: v_mad_u32 v91, s55, 0x4200, v87
    dd 0xcf210039, 0x00000045, 0x5c005912    ; 00734: v_dual_mov_b32 v18, s57 :: v_dual_add_nc_u32 v92, s69, v89
    dd 0x8b6a4a7e    ; 00740: s_and_b32 vcc_lo, exec_lo, s74
    dd 0xd8d80000, 0x0100005c    ; 00744: ds_load_b32 v1, v92
    dd 0xdbfc0000, 0x2200005a    ; 0074c: ds_load_b128 v[34:37], v90
    dd 0xdbfc0200, 0x2600005a    ; 00754: ds_load_b128 v[38:41], v90 offset:512
    dd 0xdbfc0400, 0x2a00005a    ; 0075c: ds_load_b128 v[42:45], v90 offset:1024
    dd 0xdbfc0600, 0x2e00005a    ; 00764: ds_load_b128 v[46:49], v90 offset:1536
    dd 0xdbfc0000, 0x0200005b    ; 0076c: ds_load_b128 v[2:5], v91
    dd 0xdbfc0020, 0x0600005b    ; 00774: ds_load_b128 v[6:9], v91 offset:32
    dd 0xdbfc0040, 0x0a00005b    ; 0077c: ds_load_b128 v[10:13], v91 offset:64
    dd 0xdbfc0060, 0x0e00005b    ; 00784: ds_load_b128 v[14:17], v91 offset:96
    dd 0xd8d80000, 0x32000012    ; 0078c: ds_load_b32 v50, v18
    dd 0xbfc60000    ; 00794: s_wait_dscnt 0x0
    dd 0xd8d80000, 0x52000012    ; 00798: ds_load_b32 v82, v18
    dd 0xdbfc2600, 0x1e00005a    ; 007a0: ds_load_b128 v[30:33], v90 offset:9728
    dd 0xdbfc2400, 0x1a00005a    ; 007a8: ds_load_b128 v[26:29], v90 offset:9216
    dd 0xdbfc2200, 0x1600005a    ; 007b0: ds_load_b128 v[22:25], v90 offset:8704
    dd 0xdbfc2000, 0x1200005a    ; 007b8: ds_load_b128 v[18:21], v90 offset:8192
    dd 0xbfc60004    ; 007c0: s_wait_dscnt 0x4
    dd 0xcc350000, 0x02020332, 0xcc33004a, 0x052a0522    ; 007c4: v_wmma_scale_f32_16x16x128_f8f6f4 v[74:81], v[34:49], v[2:17], v[74:81], v50, v1
    dd 0xbfa40026    ; 007d4: s_cbranch_vccnz 38
    dd 0xbf94fffd    ; 007d8: s_barrier_wait 0xfffd
    dd 0xbf09301e    ; 007dc: s_cmp_ge_u32 s30, s48
    dd 0xbfa20023    ; 007e0: s_cbranch_scc1 35
    dd 0x8b6a517e    ; 007e4: s_and_b32 vcc_lo, exec_lo, s81
    dd 0xbfa30012    ; 007e8: s_cbranch_vccz 18
    dd 0x8b457e53    ; 007ec: s_and_b32 s69, s83, exec_lo
    dd 0xbfa1001f    ; 007f0: s_cbranch_scc0 31
    dd 0x844a891e    ; 007f4: s_lshl_b32 s74, s30, 9
    dd 0xbecb001f    ; 007f8: s_mov_b32 s75, s31
    dd 0x9645ff49, 0x00004200    ; 007fc: s_mul_i32 s69, s73, 0x4200
    dd 0xa9ca4a3e    ; 00804: s_add_nc_u64 s[74:75], s[62:63], s[74:75]
    dd 0x81493545    ; 00808: s_add_co_i32 s73, s69, s53
    dd 0x8b4bff4b, 0x01ffffff    ; 0080c: s_and_b32 s75, s75, 0x1ffffff
    dd 0xbf870009    ; 00814: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbecb129f    ; 00818: s_bitset1_b32 s75, 31
    dd 0xbfcb000a    ; 0081c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1448    ; 00820: tensor_load_to_lds s[72:75], s[20:27]
    dd 0x7e000000    ; 0082c: v_nop
    dd 0xbfa0000f    ; 00830: s_branch 15
    dd 0x8b457e52    ; 00834: s_and_b32 s69, s82, exec_lo
    dd 0xbfa1000d    ; 00838: s_cbranch_scc0 13
    dd 0x84ca8d1e    ; 0083c: s_lshl_b64 s[74:75], s[30:31], 13
    dd 0x84458f49    ; 00840: s_lshl_b32 s69, s73, 15
    dd 0xa9ca4a4e    ; 00844: s_add_nc_u64 s[74:75], s[78:79], s[74:75]
    dd 0x8c491d45    ; 00848: s_or_b32 s73, s69, s29
    dd 0x8b4bff4b, 0x01ffffff    ; 0084c: s_and_b32 s75, s75, 0x1ffffff
    dd 0xbf870009    ; 00854: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbecb129f    ; 00858: s_bitset1_b32 s75, 31
    dd 0xbfcb000a    ; 0085c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c2448    ; 00860: tensor_load_to_lds s[72:75], s[36:43] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 0086c: v_nop
    dd 0x7ec20239    ; 00870: v_mov_b32_e32 v97, s57
    dd 0xbfc60000    ; 00874: s_wait_dscnt 0x0
    dd 0xcc350000, 0x02020352, 0xcc330042, 0x050a0512    ; 00878: v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[18:33], v[2:17], v[66:73], v82, v1
    dd 0x81368136    ; 00888: s_add_co_i32 s54, s54, 1
    dd 0xd8d80004, 0x5d000061    ; 0088c: ds_load_b32 v93, v97 offset:4
    dd 0xd8d80004, 0x5e00005c    ; 00894: ds_load_b32 v94, v92 offset:4
    dd 0xdbfc0e00, 0x3e00005a    ; 0089c: ds_load_b128 v[62:65], v90 offset:3584
    dd 0xdbfc0c00, 0x3a00005a    ; 008a4: ds_load_b128 v[58:61], v90 offset:3072
    dd 0xdbfc0a00, 0x3600005a    ; 008ac: ds_load_b128 v[54:57], v90 offset:2560
    dd 0xdbfc0800, 0x3200005a    ; 008b4: ds_load_b128 v[50:53], v90 offset:2048
    dd 0xdbfc00e0, 0x2e00005b    ; 008bc: ds_load_b128 v[46:49], v91 offset:224
    dd 0xdbfc00c0, 0x2a00005b    ; 008c4: ds_load_b128 v[42:45], v91 offset:192
    dd 0xdbfc0080, 0x2200005b    ; 008cc: ds_load_b128 v[34:37], v91 offset:128
    dd 0xdbfc00a0, 0x2600005b    ; 008d4: ds_load_b128 v[38:41], v91 offset:160
    dd 0xbf093036    ; 008dc: s_cmp_ge_u32 s54, s48
    dd 0xbfc60009    ; 008e0: s_wait_dscnt 0x9
    dd 0xd8d80004, 0x5f000061    ; 008e4: ds_load_b32 v95, v97 offset:4
    dd 0xdbfc2e00, 0x1e00005a    ; 008ec: ds_load_b128 v[30:33], v90 offset:11776
    dd 0xdbfc2c00, 0x1a00005a    ; 008f4: ds_load_b128 v[26:29], v90 offset:11264
    dd 0xdbfc2a00, 0x1600005a    ; 008fc: ds_load_b128 v[22:25], v90 offset:10752
    dd 0xdbfc2800, 0x1200005a    ; 00904: ds_load_b128 v[18:21], v90 offset:10240
    dd 0xbfc60004    ; 0090c: s_wait_dscnt 0x4
    dd 0xd8d80008, 0x52000061    ; 00910: ds_load_b32 v82, v97 offset:8
    dd 0xd8d80008, 0x6000005c    ; 00918: ds_load_b32 v96, v92 offset:8
    dd 0xcc350000, 0x0202bd5d, 0xcc33004a, 0x052a4532    ; 00920: v_wmma_scale_f32_16x16x128_f8f6f4 v[74:81], v[50:65], v[34:49], v[74:81], v93, v94
    dd 0xdbfc1600, 0x3e00005a    ; 00930: ds_load_b128 v[62:65], v90 offset:5632
    dd 0xdbfc1400, 0x3a00005a    ; 00938: ds_load_b128 v[58:61], v90 offset:5120
    dd 0xdbfc1200, 0x3600005a    ; 00940: ds_load_b128 v[54:57], v90 offset:4608
    dd 0xdbfc1000, 0x3200005a    ; 00948: ds_load_b128 v[50:53], v90 offset:4096
    dd 0xdbfc0160, 0x0e00005b    ; 00950: ds_load_b128 v[14:17], v91 offset:352
    dd 0xdbfc0140, 0x0a00005b    ; 00958: ds_load_b128 v[10:13], v91 offset:320
    dd 0xdbfc0100, 0x0200005b    ; 00960: ds_load_b128 v[2:5], v91 offset:256
    dd 0xdbfc0120, 0x0600005b    ; 00968: ds_load_b128 v[6:9], v91 offset:288
    dd 0xbfc60009    ; 00970: s_wait_dscnt 0x9
    dd 0xd8d80008, 0x5d000061    ; 00974: ds_load_b32 v93, v97 offset:8
    dd 0xcc350000, 0x0202bd5f, 0xcc330042, 0x050a4512    ; 0097c: v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[18:33], v[34:49], v[66:73], v95, v94
    dd 0xdbfc3600, 0x1e00005a    ; 0098c: ds_load_b128 v[30:33], v90 offset:13824
    dd 0xdbfc3400, 0x1a00005a    ; 00994: ds_load_b128 v[26:29], v90 offset:13312
    dd 0xdbfc3200, 0x1600005a    ; 0099c: ds_load_b128 v[22:25], v90 offset:12800
    dd 0xdbfc3000, 0x1200005a    ; 009a4: ds_load_b128 v[18:21], v90 offset:12288
    dd 0xbfc60004    ; 009ac: s_wait_dscnt 0x4
    dd 0xd8d8000c, 0x5e000061    ; 009b0: ds_load_b32 v94, v97 offset:12
    dd 0xd8d8000c, 0x0100005c    ; 009b8: ds_load_b32 v1, v92 offset:12
    dd 0xcc350000, 0x0202c152, 0xcc33004a, 0x052a0532    ; 009c0: v_wmma_scale_f32_16x16x128_f8f6f4 v[74:81], v[50:65], v[2:17], v[74:81], v82, v96
    dd 0xdbfc1e00, 0x3e00005a    ; 009d0: ds_load_b128 v[62:65], v90 offset:7680
    dd 0xdbfc1c00, 0x3a00005a    ; 009d8: ds_load_b128 v[58:61], v90 offset:7168
    dd 0xdbfc1a00, 0x3600005a    ; 009e0: ds_load_b128 v[54:57], v90 offset:6656
    dd 0xdbfc1800, 0x3200005a    ; 009e8: ds_load_b128 v[50:53], v90 offset:6144
    dd 0xdbfc01e0, 0x2e00005b    ; 009f0: ds_load_b128 v[46:49], v91 offset:480
    dd 0xdbfc01c0, 0x2a00005b    ; 009f8: ds_load_b128 v[42:45], v91 offset:448
    dd 0xdbfc0180, 0x2200005b    ; 00a00: ds_load_b128 v[34:37], v91 offset:384
    dd 0xdbfc01a0, 0x2600005b    ; 00a08: ds_load_b128 v[38:41], v91 offset:416
    dd 0xbfc60009    ; 00a10: s_wait_dscnt 0x9
    dd 0xcc350000, 0x0202c15d, 0xcc330042, 0x050a0512    ; 00a14: v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[18:33], v[2:17], v[66:73], v93, v96
    dd 0xdbfc3e00, 0x0e00005a    ; 00a24: ds_load_b128 v[14:17], v90 offset:15872
    dd 0xdbfc3c00, 0x0a00005a    ; 00a2c: ds_load_b128 v[10:13], v90 offset:15360
    dd 0xdbfc3a00, 0x0600005a    ; 00a34: ds_load_b128 v[6:9], v90 offset:14848
    dd 0xdbfc3800, 0x0200005a    ; 00a3c: ds_load_b128 v[2:5], v90 offset:14336
    dd 0xd8d8000c, 0x52000061    ; 00a44: ds_load_b32 v82, v97 offset:12
    dd 0xbfc60000    ; 00a4c: s_wait_dscnt 0x0
    dd 0xbfc60000    ; 00a50: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202035e, 0xcc33004a, 0x052a4532    ; 00a54: v_wmma_scale_f32_16x16x128_f8f6f4 v[74:81], v[50:65], v[34:49], v[74:81], v94, v1
    dd 0xbfa2fefe    ; 00a64: s_cbranch_scc1 65278
    dd 0xbf06301e    ; 00a68: s_cmp_eq_u32 s30, s48
    dd 0xbfa2fefa    ; 00a6c: s_cbranch_scc1 65274
    dd 0xbfcb0001    ; 00a70: s_wait_tensorcnt 0x1
    dd 0xbfa0fef9    ; 00a74: s_branch 65273
    dd 0xbf068080    ; 00a78: s_cmp_eq_u32 0, 0
    dd 0xbfcb0000    ; 00a7c: s_wait_tensorcnt 0x0
    dd 0xbe804fc1    ; 00a80: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 00a84: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 00a88: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 00a8c: s_barrier_signal -3
    dd 0xbf94fffd    ; 00a90: s_barrier_wait 0xfffd
    dd 0xbe804ec1    ; 00a94: s_barrier_signal -1
    dd 0x8b6a507e    ; 00a98: s_and_b32 vcc_lo, exec_lo, s80
    dd 0xbf94ffff    ; 00a9c: s_barrier_wait 0xffff
    dd 0xbfa30543    ; 00aa0: s_cbranch_vccz 1347
    dd 0xbf089f21    ; 00aa4: s_cmp_gt_u32 s33, 31
    dd 0x3202ac84    ; 00aa8: v_lshrrev_b32_e32 v1, 4, v86
    dd 0x981680c1    ; 00aac: s_cselect_b32 s22, -1, 0
    dd 0x8415851c    ; 00ab0: s_lshl_b32 s21, s28, 5
    dd 0xbf078040    ; 00ab4: s_cmp_lg_u32 s64, 0
    dd 0xbfa1022a    ; 00ab8: s_cbranch_scc0 554
    dd 0x8b17c240    ; 00abc: s_and_b32 s23, s64, -2
    dd 0x8c141532    ; 00ac0: s_or_b32 s20, s50, s21
    dd 0xbf078217    ; 00ac4: s_cmp_lg_u32 s23, 2
    dd 0xbfa20274    ; 00ac8: s_cbranch_scc1 628
    dd 0x7e000000    ; 00acc: v_nop
    dd 0x7e000000    ; 00ad0: v_nop
    dd 0x7e000000    ; 00ad4: v_nop
    dd 0x3804a622    ; 00ad8: v_or_b32_e32 v2, s34, v83
    dd 0x9604422f    ; 00adc: s_mul_i32 s4, s47, s66
    dd 0xbf8704a1    ; 00ae0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c98042e    ; 00ae4: v_cmp_gt_u32_e32 vcc_lo, s46, v2
    dd 0x8c066a16    ; 00ae8: s_or_b32 s6, s22, vcc_lo
    dd 0xbe852006    ; 00aec: s_and_saveexec_b32 s5, s6
    dd 0xbfa501ee    ; 00af0: s_cbranch_execz 494
    dd 0x7e243a80    ; 00af4: v_mov_b64_e32 v[18:19], 0
    dd 0xbf068340    ; 00af8: s_cmp_eq_u32 s64, 3
    dd 0x980680c1    ; 00afc: s_cselect_b32 s6, -1, 0
    dd 0xbf078340    ; 00b00: s_cmp_lg_u32 s64, 3
    dd 0xbfa2000a    ; 00b04: s_cbranch_scc1 10
    dd 0x7e060280    ; 00b08: v_mov_b32_e32 v3, 0
    dd 0xbf8700c1    ; 00b0c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xd6520004, 0x01310502    ; 00b10: v_lshl_add_u64 v[4:5], v[2:3], 2, s[76:77]
    dd 0xee05007c, 0x00000002, 0x00000004    ; 00b18: global_load_b32 v2, v[4:5], off
    dd 0xbfc00000    ; 00b24: s_wait_loadcnt 0x0
    dd 0x3e040488    ; 00b28: v_lshlrev_b64_e32 v[2:3], 8, v[2:3]
    dd 0x50240402    ; 00b2c: v_add_nc_u64_e32 v[18:19], s[2:3], v[2:3]
    dd 0xd6100002, 0x0205214a    ; 00b30: v_bfe_u32 v2, v74, 16, 1
    dd 0xd6100003, 0x02052142    ; 00b38: v_bfe_u32 v3, v66, 16, 1
    dd 0xd6100004, 0x0205214b    ; 00b40: v_bfe_u32 v4, v75, 16, 1
    dd 0xd6100005, 0x02052143    ; 00b48: v_bfe_u32 v5, v67, 16, 1
    dd 0xd6100006, 0x0205214c    ; 00b50: v_bfe_u32 v6, v76, 16, 1
    dd 0xd6100007, 0x02052144    ; 00b58: v_bfe_u32 v7, v68, 16, 1
    dd 0xd6550002, 0x03fe054a, 0x00007fff    ; 00b60: v_add3_u32 v2, v74, v2, 0x7fff
    dd 0xd6550003, 0x03fe0742, 0x00007fff    ; 00b6c: v_add3_u32 v3, v66, v3, 0x7fff
    dd 0xd6550004, 0x03fe094b, 0x00007fff    ; 00b78: v_add3_u32 v4, v75, v4, 0x7fff
    dd 0xd6550005, 0x03fe0b43, 0x00007fff    ; 00b84: v_add3_u32 v5, v67, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d4c, 0x00007fff    ; 00b90: v_add3_u32 v6, v76, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f44, 0x00007fff    ; 00b9c: v_add3_u32 v7, v68, v7, 0x7fff
    dd 0x361404ff, 0xffff0000    ; 00ba8: v_and_b32_e32 v10, 0xffff0000, v2
    dd 0x360406ff, 0xffff0000    ; 00bb0: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x361608ff, 0xffff0000    ; 00bb8: v_and_b32_e32 v11, 0xffff0000, v4
    dd 0x36060aff, 0xffff0000    ; 00bc0: v_and_b32_e32 v3, 0xffff0000, v5
    dd 0x36180cff, 0xffff0000    ; 00bc8: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0x36080eff, 0xffff0000    ; 00bd0: v_and_b32_e32 v4, 0xffff0000, v7
    dd 0xd6100005, 0x0205214d    ; 00bd8: v_bfe_u32 v5, v77, 16, 1
    dd 0xd6100006, 0x02052145    ; 00be0: v_bfe_u32 v6, v69, 16, 1
    dd 0xd6100007, 0x0205214e    ; 00be8: v_bfe_u32 v7, v78, 16, 1
    dd 0xd6100008, 0x02052146    ; 00bf0: v_bfe_u32 v8, v70, 16, 1
    dd 0xd6100009, 0x0205214f    ; 00bf8: v_bfe_u32 v9, v79, 16, 1
    dd 0xd6550005, 0x03fe0b4d, 0x00007fff    ; 00c00: v_add3_u32 v5, v77, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d45, 0x00007fff    ; 00c0c: v_add3_u32 v6, v69, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f4e, 0x00007fff    ; 00c18: v_add3_u32 v7, v78, v7, 0x7fff
    dd 0xd6550008, 0x03fe1146, 0x00007fff    ; 00c24: v_add3_u32 v8, v70, v8, 0x7fff
    dd 0xd6550009, 0x03fe134f, 0x00007fff    ; 00c30: v_add3_u32 v9, v79, v9, 0x7fff
    dd 0x361a0aff, 0xffff0000    ; 00c3c: v_and_b32_e32 v13, 0xffff0000, v5
    dd 0x360a0cff, 0xffff0000    ; 00c44: v_and_b32_e32 v5, 0xffff0000, v6
    dd 0x361c0eff, 0xffff0000    ; 00c4c: v_and_b32_e32 v14, 0xffff0000, v7
    dd 0x360c10ff, 0xffff0000    ; 00c54: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0x361e12ff, 0xffff0000    ; 00c5c: v_and_b32_e32 v15, 0xffff0000, v9
    dd 0xd6100007, 0x02052147    ; 00c64: v_bfe_u32 v7, v71, 16, 1
    dd 0xd6100008, 0x02052150    ; 00c6c: v_bfe_u32 v8, v80, 16, 1
    dd 0xd6100009, 0x02052148    ; 00c74: v_bfe_u32 v9, v72, 16, 1
    dd 0xd6100010, 0x02052151    ; 00c7c: v_bfe_u32 v16, v81, 16, 1
    dd 0xd6100011, 0x02052149    ; 00c84: v_bfe_u32 v17, v73, 16, 1
    dd 0xd6550007, 0x03fe0f47, 0x00007fff    ; 00c8c: v_add3_u32 v7, v71, v7, 0x7fff
    dd 0xd6550008, 0x03fe1150, 0x00007fff    ; 00c98: v_add3_u32 v8, v80, v8, 0x7fff
    dd 0xd6550009, 0x03fe1348, 0x00007fff    ; 00ca4: v_add3_u32 v9, v72, v9, 0x7fff
    dd 0xd6550014, 0x03fe2151, 0x00007fff    ; 00cb0: v_add3_u32 v20, v81, v16, 0x7fff
    dd 0xd6550015, 0x03fe2349, 0x00007fff    ; 00cbc: v_add3_u32 v21, v73, v17, 0x7fff
    dd 0x360e0eff, 0xffff0000    ; 00cc8: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x362010ff, 0xffff0000    ; 00cd0: v_and_b32_e32 v16, 0xffff0000, v8
    dd 0x361012ff, 0xffff0000    ; 00cd8: v_and_b32_e32 v8, 0xffff0000, v9
    dd 0x362228ff, 0xffff0000    ; 00ce0: v_and_b32_e32 v17, 0xffff0000, v20
    dd 0x36122aff, 0xffff0000    ; 00ce8: v_and_b32_e32 v9, 0xffff0000, v21
    dd 0x8b027e06    ; 00cf0: s_and_b32 s2, s6, exec_lo
    dd 0xbfa100de    ; 00cf4: s_cbranch_scc0 222
    dd 0x81021404    ; 00cf8: s_add_co_i32 s2, s4, s20
    dd 0xbf870499    ; 00cfc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x9302ff02, 0x00040005    ; 00d00: s_bfe_u32 s2, s2, 0x40005
    dd 0xbf0a8e02    ; 00d08: s_cmp_lt_u32 s2, 14
    dd 0xbfa200d8    ; 00d0c: s_cbranch_scc1 216
    dd 0xca220080, 0x19140282    ; 00d10: v_dual_mov_b32 v25, 0 :: v_dual_lshlrev_b32 v20, 2, v1
    dd 0x84028402    ; 00d18: s_lshl_b32 s2, s2, 4
    dd 0xbf8700a9    ; 00d1c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x8103ff02, 0x7fffff20    ; 00d20: s_add_co_i32 s3, s2, 0x7fffff20
    dd 0x8102ff02, 0x7fffff28    ; 00d28: s_add_co_i32 s2, s2, 0x7fffff28
    dd 0x382a2803    ; 00d30: v_or_b32_e32 v21, s3, v20
    dd 0xbf870091    ; 00d34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452081, 0x00150002, 0x16541418    ; 00d38: v_dual_lshlrev_b32 v24, 1, v21 :: v_dual_bitop2_b32 v22, s2, v20 bitop3:0x54
    dd 0xca2c0118, 0x1414309f    ; 00d44: v_dual_mov_b32 v20, v24 :: v_dual_ashrrev_i32 v21, 31, v24
    dd 0xd6520024, 0x04490518    ; 00d4c: v_lshl_add_u64 v[36:37], v[24:25], 2, v[18:19]
    dd 0xbf870193    ; 00d54: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x30302c81    ; 00d58: v_lshlrev_b32_e32 v24, 1, v22
    dd 0xd6520026, 0x04490514    ; 00d5c: v_lshl_add_u64 v[38:39], v[20:21], 2, v[18:19]
    dd 0xbf870002    ; 00d64: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6520028, 0x04490518    ; 00d68: v_lshl_add_u64 v[40:41], v[24:25], 2, v[18:19]
    dd 0x3432309f    ; 00d70: v_ashrrev_i32_e32 v25, 31, v24
    dd 0xbf850003    ; 00d74: s_clause 0x3
    dd 0xee05007c, 0x0000001f, 0x00000024    ; 00d78: global_load_b32 v31, v[36:37], off
    dd 0xee05c07c, 0x00000014, 0x00000426    ; 00d84: global_load_b128 v[20:23], v[38:39], off offset:4
    dd 0xee05007c, 0x00000023, 0x00000028    ; 00d90: global_load_b32 v35, v[40:41], off
    dd 0xee05807c, 0x0000001c, 0x00001426    ; 00d9c: global_load_b96 v[28:30], v[38:39], off offset:20
    dd 0xd6520012, 0x04490518    ; 00da8: v_lshl_add_u64 v[18:19], v[24:25], 2, v[18:19]
    dd 0xbf850001    ; 00db0: s_clause 0x1
    dd 0xee05c07c, 0x00000018, 0x00000412    ; 00db4: global_load_b128 v[24:27], v[18:19], off offset:4
    dd 0xee05807c, 0x00000020, 0x00001412    ; 00dc0: global_load_b96 v[32:34], v[18:19], off offset:20
    dd 0xbfc00005    ; 00dcc: s_wait_loadcnt 0x5
    dd 0xc8c6151f, 0x2a1e171f    ; 00dd0: v_dual_mul_f32 v42, v31, v10 :: v_dual_mul_f32 v31, v31, v11
    dd 0xbfc00004    ; 00dd8: s_wait_loadcnt 0x4
    dd 0xc8c61714, 0x0b0a1514    ; 00ddc: v_dual_mul_f32 v11, v20, v11 :: v_dual_mul_f32 v10, v20, v10
    dd 0xc8c61915, 0x2b2c1b16    ; 00de4: v_dual_mul_f32 v43, v21, v12 :: v_dual_mul_f32 v44, v22, v13
    dd 0xc8c61916, 0x0c0c1b15    ; 00dec: v_dual_mul_f32 v12, v22, v12 :: v_dual_mul_f32 v13, v21, v13
    dd 0xbfc00002    ; 00df4: s_wait_loadcnt 0x2
    dd 0xc8c61d17, 0x15161f1c    ; 00df8: v_dual_mul_f32 v21, v23, v14 :: v_dual_mul_f32 v22, v28, v15
    dd 0xc8c61d1c, 0x0e0e1f17    ; 00e00: v_dual_mul_f32 v14, v28, v14 :: v_dual_mul_f32 v15, v23, v15
    dd 0xc8c6211d, 0x171c231e    ; 00e08: v_dual_mul_f32 v23, v29, v16 :: v_dual_mul_f32 v28, v30, v17
    dd 0xc8c6211e, 0x1010231d    ; 00e10: v_dual_mul_f32 v16, v30, v16 :: v_dual_mul_f32 v17, v29, v17
    dd 0xc948172a, 0x0b0a151f    ; 00e18: v_dual_sub_f32 v11, v42, v11 :: v_dual_add_f32 v10, v31, v10
    dd 0xc8c60523, 0x14220723    ; 00e20: v_dual_mul_f32 v20, v35, v2 :: v_dual_mul_f32 v35, v35, v3
    dd 0xbfc00001    ; 00e28: s_wait_loadcnt 0x1
    dd 0xc8c60718, 0x03020518    ; 00e2c: v_dual_mul_f32 v3, v24, v3 :: v_dual_mul_f32 v2, v24, v2
    dd 0xc946592b, 0x181c0b1a    ; 00e34: v_dual_sub_f32 v24, v43, v44 :: v_dual_mul_f32 v29, v26, v5
    dd 0xcf10410d, 0x000c010f, 0x0e000e0c    ; 00e3c: v_dual_add_f32 v12, v13, v12 :: v_dual_add_f32 v14, v15, v14
    dd 0xc8c60919, 0x0d04091a    ; 00e48: v_dual_mul_f32 v13, v25, v4 :: v_dual_mul_f32 v4, v26, v4
    dd 0xcf0c3119, 0x0005011b, 0x0f000605    ; 00e50: v_dual_mul_f32 v5, v25, v5 :: v_dual_mul_f32 v15, v27, v6
    dd 0xbfc00000    ; 00e5c: s_wait_loadcnt 0x0
    dd 0xc9462d15, 0x15160f20    ; 00e60: v_dual_sub_f32 v21, v21, v22 :: v_dual_mul_f32 v22, v32, v7
    dd 0xc8c60d20, 0x06060f1b    ; 00e68: v_dual_mul_f32 v6, v32, v6 :: v_dual_mul_f32 v7, v27, v7
    dd 0xcf143117, 0x001c0122, 0x19000917    ; 00e70: v_dual_sub_f32 v23, v23, v28 :: v_dual_mul_f32 v25, v34, v9
    dd 0xc90a2111, 0x10020714    ; 00e7c: v_dual_add_f32 v16, v17, v16 :: v_dual_sub_f32 v3, v20, v3
    dd 0xc8c61121, 0x11081122    ; 00e84: v_dual_mul_f32 v17, v33, v8 :: v_dual_mul_f32 v8, v34, v8
    dd 0xc8c81321, 0x09020523    ; 00e8c: v_dual_mul_f32 v9, v33, v9 :: v_dual_add_f32 v2, v35, v2
    dd 0xd610001a, 0x0205210b    ; 00e94: v_bfe_u32 v26, v11, 16, 1
    dd 0xd610001b, 0x0205210a    ; 00e9c: v_bfe_u32 v27, v10, 16, 1
    dd 0xd6100014, 0x02052118    ; 00ea4: v_bfe_u32 v20, v24, 16, 1
    dd 0xd610001c, 0x0205210c    ; 00eac: v_bfe_u32 v28, v12, 16, 1
    dd 0xc94a3b0d, 0x1d162d0f    ; 00eb4: v_dual_sub_f32 v29, v13, v29 :: v_dual_sub_f32 v22, v15, v22
    dd 0xcf104105, 0x00040107, 0x06000604    ; 00ebc: v_dual_add_f32 v4, v5, v4 :: v_dual_add_f32 v6, v7, v6
    dd 0xd6100005, 0x02052115    ; 00ec8: v_bfe_u32 v5, v21, 16, 1
    dd 0xd610000d, 0x0205210e    ; 00ed0: v_bfe_u32 v13, v14, 16, 1
    dd 0x06101109    ; 00ed8: v_add_f32_e32 v8, v9, v8
    dd 0xd6550009, 0x03fe350b, 0x00007fff    ; 00edc: v_add3_u32 v9, v11, v26, 0x7fff
    dd 0xd655000b, 0x03fe370a, 0x00007fff    ; 00ee8: v_add3_u32 v11, v10, v27, 0x7fff
    dd 0x08223311    ; 00ef4: v_sub_f32_e32 v17, v17, v25
    dd 0xd6100007, 0x02052117    ; 00ef8: v_bfe_u32 v7, v23, 16, 1
    dd 0xd610000f, 0x02052110    ; 00f00: v_bfe_u32 v15, v16, 16, 1
    dd 0xd6100019, 0x02052103    ; 00f08: v_bfe_u32 v25, v3, 16, 1
    dd 0xd610001a, 0x02052102    ; 00f10: v_bfe_u32 v26, v2, 16, 1
    dd 0xd6550014, 0x03fe2918, 0x00007fff    ; 00f18: v_add3_u32 v20, v24, v20, 0x7fff
    dd 0xd6550018, 0x03fe390c, 0x00007fff    ; 00f24: v_add3_u32 v24, v12, v28, 0x7fff
    dd 0xd610001b, 0x0205211d    ; 00f30: v_bfe_u32 v27, v29, 16, 1
    dd 0xd610001c, 0x02052104    ; 00f38: v_bfe_u32 v28, v4, 16, 1
    dd 0xd6550005, 0x03fe0b15, 0x00007fff    ; 00f40: v_add3_u32 v5, v21, v5, 0x7fff
    dd 0xd6550015, 0x03fe1b0e, 0x00007fff    ; 00f4c: v_add3_u32 v21, v14, v13, 0x7fff
    dd 0xd610001e, 0x02052116    ; 00f58: v_bfe_u32 v30, v22, 16, 1
    dd 0xd610001f, 0x02052106    ; 00f60: v_bfe_u32 v31, v6, 16, 1
    dd 0x361412ff, 0xffff0000    ; 00f68: v_and_b32_e32 v10, 0xffff0000, v9
    dd 0xd6100021, 0x02052108    ; 00f70: v_bfe_u32 v33, v8, 16, 1
    dd 0x361616ff, 0xffff0000    ; 00f78: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0xd6100020, 0x02052111    ; 00f80: v_bfe_u32 v32, v17, 16, 1
    dd 0xd6550007, 0x03fe0f17, 0x00007fff    ; 00f88: v_add3_u32 v7, v23, v7, 0x7fff
    dd 0xd6550017, 0x03fe1f10, 0x00007fff    ; 00f94: v_add3_u32 v23, v16, v15, 0x7fff
    dd 0xd6550003, 0x03fe3303, 0x00007fff    ; 00fa0: v_add3_u32 v3, v3, v25, 0x7fff
    dd 0xd6550009, 0x03fe3502, 0x00007fff    ; 00fac: v_add3_u32 v9, v2, v26, 0x7fff
    dd 0x361828ff, 0xffff0000    ; 00fb8: v_and_b32_e32 v12, 0xffff0000, v20
    dd 0x361a30ff, 0xffff0000    ; 00fc0: v_and_b32_e32 v13, 0xffff0000, v24
    dd 0xd6550014, 0x03fe371d, 0x00007fff    ; 00fc8: v_add3_u32 v20, v29, v27, 0x7fff
    dd 0xd6550018, 0x03fe3904, 0x00007fff    ; 00fd4: v_add3_u32 v24, v4, v28, 0x7fff
    dd 0x361e2aff, 0xffff0000    ; 00fe0: v_and_b32_e32 v15, 0xffff0000, v21
    dd 0xd6550015, 0x03fe3d16, 0x00007fff    ; 00fe8: v_add3_u32 v21, v22, v30, 0x7fff
    dd 0xd6550016, 0x03fe3f06, 0x00007fff    ; 00ff4: v_add3_u32 v22, v6, v31, 0x7fff
    dd 0xd6550011, 0x03fe4111, 0x00007fff    ; 01000: v_add3_u32 v17, v17, v32, 0x7fff
    dd 0xd6550019, 0x03fe4308, 0x00007fff    ; 0100c: v_add3_u32 v25, v8, v33, 0x7fff
    dd 0x361c0aff, 0xffff0000    ; 01018: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x36200eff, 0xffff0000    ; 01020: v_and_b32_e32 v16, 0xffff0000, v7
    dd 0x360406ff, 0xffff0000    ; 01028: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x360612ff, 0xffff0000    ; 01030: v_and_b32_e32 v3, 0xffff0000, v9
    dd 0x360828ff, 0xffff0000    ; 01038: v_and_b32_e32 v4, 0xffff0000, v20
    dd 0x360a30ff, 0xffff0000    ; 01040: v_and_b32_e32 v5, 0xffff0000, v24
    dd 0x360c2aff, 0xffff0000    ; 01048: v_and_b32_e32 v6, 0xffff0000, v21
    dd 0x360e2cff, 0xffff0000    ; 01050: v_and_b32_e32 v7, 0xffff0000, v22
    dd 0x361022ff, 0xffff0000    ; 01058: v_and_b32_e32 v8, 0xffff0000, v17
    dd 0x361232ff, 0xffff0000    ; 01060: v_and_b32_e32 v9, 0xffff0000, v25
    dd 0x36222eff, 0xffff0000    ; 01068: v_and_b32_e32 v17, 0xffff0000, v23
    dd 0xd62a0512, 0x0409010a    ; 01070: v_max3_num_f32 v18, |v10|, 0, |v2|
    dd 0x7f2a3880    ; 01078: v_mov_b16_e32 v21.h, 0
    dd 0xbe8200ff, 0xc3e00000    ; 0107c: s_mov_b32 s2, 0xc3e00000
    dd 0x7c940280    ; 01084: v_cmp_eq_u32_e32 vcc_lo, 0, v1
    dd 0x30280283    ; 01088: v_lshlrev_b32_e32 v20, 3, v1
    dd 0xd62a0612, 0x040e1712    ; 0108c: v_max3_num_f32 v18, v18, |v11|, |v3|
    dd 0xd6440016, 0x03fe2b15, 0x07060302    ; 01094: v_perm_b32 v22, v21, v21, 0x7060302
    dd 0xd6440017, 0x03fe2b15, 0x07060302    ; 010a0: v_perm_b32 v23, v21, v21, 0x7060302
    dd 0xbf870123    ; 010ac: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd62a0612, 0x04121912    ; 010b0: v_max3_num_f32 v18, v18, |v12|, |v4|
    dd 0x7e2a3995    ; 010b8: v_mov_b16_e32 v21.l, v21.h
    dd 0xd62a0612, 0x04161b12    ; 010bc: v_max3_num_f32 v18, v18, |v13|, |v5|
    dd 0xbf870091    ; 010c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0612, 0x041a1d12    ; 010c8: v_max3_num_f32 v18, v18, |v14|, |v6|
    dd 0xd62a0612, 0x041e1f12    ; 010d0: v_max3_num_f32 v18, v18, |v15|, |v7|
    dd 0xbf870091    ; 010d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0612, 0x04222112    ; 010dc: v_max3_num_f32 v18, v18, |v16|, |v8|
    dd 0xd62a0612, 0x04262312    ; 010e4: v_max3_num_f32 v18, v18, |v17|, |v9|
    dd 0xbf870091    ; 010ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6730013, 0x02812112    ; 010f0: v_permlane_xor_b32 v19, v18, 16, 32
    dd 0xd62a0012, 0x03fe2712, 0x38d1b717    ; 010f8: v_max3_num_f32 v18, v18, v19, 0x38d1b717
    dd 0x1626a6ff, 0x00000050    ; 01104: v_mul_u32_u24_e32 v19, 0x50, v83
    dd 0xbf870112    ; 0110c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x102424ff, 0x3b124925    ; 01110: v_mul_f32_e32 v18, 0x3b124925, v18
    dd 0xd6550013, 0x04522615    ; 01118: v_add3_u32 v19, s21, v19, v20
    dd 0xd6440014, 0x03fe2b15, 0x07060302    ; 01120: v_perm_b32 v20, v21, v21, 0x7060302
    dd 0xbf870093    ; 0112c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a2424ff, 0x007fffff    ; 01130: v_add_nc_u32_e32 v18, 0x7fffff, v18
    dd 0x363024ff, 0xff800000    ; 01138: v_and_b32_e32 v24, 0xff800000, v18
    dd 0xbf870091    ; 01140: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c3030ff, 0x7f000000    ; 01144: v_sub_nc_u32_e32 v24, 0x7f000000, v24
    dd 0xc8c6310a, 0x0a0a310b    ; 0114c: v_dual_mul_f32 v10, v10, v24 :: v_dual_mul_f32 v11, v11, v24
    dd 0xc8c6310c, 0x0c0c310d    ; 01154: v_dual_mul_f32 v12, v12, v24 :: v_dual_mul_f32 v13, v13, v24
    dd 0xc8c6310e, 0x0e0e310f    ; 0115c: v_dual_mul_f32 v14, v14, v24 :: v_dual_mul_f32 v15, v15, v24
    dd 0xc8c63110, 0x10103111    ; 01164: v_dual_mul_f32 v16, v16, v24 :: v_dual_mul_f32 v17, v17, v24
    dd 0xc8c63102, 0x02023103    ; 0116c: v_dual_mul_f32 v2, v2, v24 :: v_dual_mul_f32 v3, v3, v24
    dd 0xc8c63104, 0x04043105    ; 01174: v_dual_mul_f32 v4, v4, v24 :: v_dual_mul_f32 v5, v5, v24
    dd 0xc8c63106, 0x06063107    ; 0117c: v_dual_mul_f32 v6, v6, v24 :: v_dual_mul_f32 v7, v7, v24
    dd 0xc8c63108, 0x08083109    ; 01184: v_dual_mul_f32 v8, v8, v24 :: v_dual_mul_f32 v9, v9, v24
    dd 0xd631000a, 0x03fc050a, 0x43e00000    ; 0118c: v_med3_num_f32 v10, v10, s2, 0x43e00000
    dd 0xd631000b, 0x03fc050b, 0x43e00000    ; 01198: v_med3_num_f32 v11, v11, s2, 0x43e00000
    dd 0xd631000c, 0x03fc050c, 0x43e00000    ; 011a4: v_med3_num_f32 v12, v12, s2, 0x43e00000
    dd 0xd631000d, 0x03fc050d, 0x43e00000    ; 011b0: v_med3_num_f32 v13, v13, s2, 0x43e00000
    dd 0xd631000e, 0x03fc050e, 0x43e00000    ; 011bc: v_med3_num_f32 v14, v14, s2, 0x43e00000
    dd 0xd631000f, 0x03fc050f, 0x43e00000    ; 011c8: v_med3_num_f32 v15, v15, s2, 0x43e00000
    dd 0xd6310010, 0x03fc0510, 0x43e00000    ; 011d4: v_med3_num_f32 v16, v16, s2, 0x43e00000
    dd 0xd6310011, 0x03fc0511, 0x43e00000    ; 011e0: v_med3_num_f32 v17, v17, s2, 0x43e00000
    dd 0xd6310002, 0x03fc0502, 0x43e00000    ; 011ec: v_med3_num_f32 v2, v2, s2, 0x43e00000
    dd 0xd6310003, 0x03fc0503, 0x43e00000    ; 011f8: v_med3_num_f32 v3, v3, s2, 0x43e00000
    dd 0xd6310004, 0x03fc0504, 0x43e00000    ; 01204: v_med3_num_f32 v4, v4, s2, 0x43e00000
    dd 0xd6310005, 0x03fc0505, 0x43e00000    ; 01210: v_med3_num_f32 v5, v5, s2, 0x43e00000
    dd 0xd6310006, 0x03fc0506, 0x43e00000    ; 0121c: v_med3_num_f32 v6, v6, s2, 0x43e00000
    dd 0xd6310007, 0x03fc0507, 0x43e00000    ; 01228: v_med3_num_f32 v7, v7, s2, 0x43e00000
    dd 0xd6310008, 0x03fc0508, 0x43e00000    ; 01234: v_med3_num_f32 v8, v8, s2, 0x43e00000
    dd 0xd6310009, 0x03fc0509, 0x43e00000    ; 01240: v_med3_num_f32 v9, v9, s2, 0x43e00000
    dd 0xd7690016, 0x0202170a    ; 0124c: v_cvt_pk_fp8_f32 v22.l, v10, v11
    dd 0xd7694016, 0x02021b0c    ; 01254: v_cvt_pk_fp8_f32 v22.h, v12, v13 op_sel:[0,0,1]
    dd 0xd7690017, 0x02021f0e    ; 0125c: v_cvt_pk_fp8_f32 v23.l, v14, v15
    dd 0xd7694017, 0x02022310    ; 01264: v_cvt_pk_fp8_f32 v23.h, v16, v17 op_sel:[0,0,1]
    dd 0xd7690014, 0x02020702    ; 0126c: v_cvt_pk_fp8_f32 v20.l, v2, v3
    dd 0xd7694014, 0x02020b04    ; 01274: v_cvt_pk_fp8_f32 v20.h, v4, v5 op_sel:[0,0,1]
    dd 0xd7690015, 0x02020f06    ; 0127c: v_cvt_pk_fp8_f32 v21.l, v6, v7
    dd 0xd7694015, 0x02021308    ; 01284: v_cvt_pk_fp8_f32 v21.h, v8, v9 op_sel:[0,0,1]
    dd 0xd9380200, 0x00141613    ; 0128c: ds_store_2addr_b64 v19, v[22:23], v[20:21] offset1:2
    dd 0x8b7e6a7e    ; 01294: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0x32022497    ; 01298: v_lshrrev_b32_e32 v1, 23, v18
    dd 0xd6560002, 0x00710353    ; 0129c: v_lshl_or_b32 v2, v83, 1, s28
    dd 0xd8780a00, 0x00000102    ; 012a4: ds_store_b8 v2, v1 offset:2560
    dd 0x8c7e057e    ; 012ac: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbfc60000    ; 012b0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 012b4: s_barrier_signal -1
    dd 0xcf448084, 0x00000080, 0x05000001    ; 012b8: v_dual_lshlrev_b32 v1, 4, v0 :: v_dual_mov_b32 v5, 0
    dd 0x81023204    ; 012c4: s_add_co_i32 s2, s4, s50
    dd 0xbe830080    ; 012c8: s_mov_b32 s3, 0
    dd 0xbf8700b1    ; 012cc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xcf552082, 0x000000b0, 0x04400101    ; 012d0: v_dual_lshrrev_b32 v1, 2, v0 :: v_dual_bitop2_b32 v4, 48, v1 bitop3:0x40
    dd 0xa9840210    ; 012dc: s_add_nc_u64 s[4:5], s[16:17], s[2:3]
    dd 0x85028502    ; 012e0: s_lshr_b32 s2, s2, 5
    dd 0x50040804    ; 012e4: v_add_nc_u64_e32 v[2:3], s[4:5], v[4:5]
    dd 0xa9820212    ; 012e8: s_add_nc_u64 s[2:3], s[18:19], s[2:3]
    dd 0x8b047e16    ; 012ec: s_and_b32 s4, s22, exec_lo
    dd 0xbf94ffff    ; 012f0: s_barrier_wait 0xffff
    dd 0xbfa101d1    ; 012f4: s_cbranch_scc0 465
    dd 0xd60b0004, 0x0411ff01, 0x00000050    ; 012f8: v_mad_u32_u24 v4, v1, 0x50, v4
    dd 0x4a020222    ; 01304: v_add_nc_u32_e32 v1, s34, v1
    dd 0xdbfc0000, 0x04000004    ; 01308: ds_load_b128 v[4:7], v4
    dd 0xd6fa0002, 0x040a0200    ; 01310: v_mad_nc_u64_u32 v[2:3], s0, v1, v[2:3]
    dd 0x8b007e41    ; 01318: s_and_b32 s0, s65, exec_lo
    dd 0xbfc60000    ; 0131c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000002    ; 01320: global_store_b128 v[2:3], v[4:7], off
    dd 0xbfa10320    ; 0132c: s_cbranch_scc0 800
    dd 0xcf450081, 0x00000022, 0x00000001    ; 01330: v_dual_lshlrev_b32 v1, 1, v0 :: v_dual_add_nc_u32 v0, s34, v0
    dd 0xd8f00a00, 0x02000001    ; 0133c: ds_load_u16 v2, v1 offset:2560
    dd 0xd6fa0000, 0x000a0001    ; 01344: v_mad_nc_u64_u32 v[0:1], s1, v0, s[2:3]
    dd 0xbfc60000    ; 0134c: s_wait_dscnt 0x0
    dd 0xee06407c, 0x01000000, 0x00000000    ; 01350: global_store_b16 v[0:1], v2, off
    dd 0xbfb60003    ; 0135c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01360: s_endpgm
    dd 0xbf068033    ; 01364: s_cmp_eq_u32 s51, 0
    dd 0xbfa201d7    ; 01368: s_cbranch_scc1 471
    dd 0x1602aaff, 0x00000090    ; 0136c: v_mul_u32_u24_e32 v1, 0x90, v85
    dd 0xb8230090    ; 01374: s_mulk_i32 s35, 0x90
    dd 0x8400861c    ; 01378: s_lshl_b32 s0, s28, 6
    dd 0xd76d0002, 0x0202974a    ; 0137c: v_cvt_pk_bf16_f32 v2, v74, v75
    dd 0x81002300    ; 01384: s_add_co_i32 s0, s0, s35
    dd 0xd76d0003, 0x02029b4c    ; 01388: v_cvt_pk_bf16_f32 v3, v76, v77
    dd 0xd6550001, 0x05520200    ; 01390: v_add3_u32 v1, s0, v1, v84
    dd 0xd76d0004, 0x02029f4e    ; 01398: v_cvt_pk_bf16_f32 v4, v78, v79
    dd 0xd76d0005, 0x0202a350    ; 013a0: v_cvt_pk_bf16_f32 v5, v80, v81
    dd 0xd76d0006, 0x02028742    ; 013a8: v_cvt_pk_bf16_f32 v6, v66, v67
    dd 0xd76d0007, 0x02028b44    ; 013b0: v_cvt_pk_bf16_f32 v7, v68, v69
    dd 0xd76d0008, 0x02028f46    ; 013b8: v_cvt_pk_bf16_f32 v8, v70, v71
    dd 0xd76d0009, 0x02029348    ; 013c0: v_cvt_pk_bf16_f32 v9, v72, v73
    dd 0xdb7c0000, 0x00000201    ; 013c8: ds_store_b128 v1, v[2:5]
    dd 0xdb7c0020, 0x00000601    ; 013d0: ds_store_b128 v1, v[6:9] offset:32
    dd 0xbfc60000    ; 013d8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 013dc: s_barrier_signal -1
    dd 0x7e000000    ; 013e0: v_nop
    dd 0xcf212080, 0x00000087, 0x01400003    ; 013e4: v_dual_mov_b32 v3, 0 :: v_dual_bitop2_b32 v1, 7, v0 bitop3:0x40
    dd 0xaa80423c    ; 013f0: s_mul_u64 s[0:1], s[60:61], s[66:67]
    dd 0xbeb30080    ; 013f4: s_mov_b32 s51, 0
    dd 0x84808100    ; 013f8: s_lshl_b64 s[0:1], s[0:1], 1
    dd 0xbf8704d1    ; 013fc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf455084, 0x00010083, 0x04000002    ; 01400: v_dual_lshlrev_b32 v2, 4, v1 :: v_dual_lshrrev_b32 v4, 3, v0
    dd 0x84828132    ; 0140c: s_lshl_b64 s[2:3], s[50:51], 1
    dd 0xa980002c    ; 01410: s_add_nc_u64 s[0:1], s[44:45], s[0:1]
    dd 0x8b6a167e    ; 01414: s_and_b32 vcc_lo, exec_lo, s22
    dd 0xa9800200    ; 01418: s_add_nc_u64 s[0:1], s[0:1], s[2:3]
    dd 0x50000400    ; 0141c: v_add_nc_u64_e32 v[0:1], s[0:1], v[2:3]
    dd 0xbf94ffff    ; 01420: s_barrier_wait 0xffff
    dd 0xbfa30205    ; 01424: s_cbranch_vccz 517
    dd 0xd60b0006, 0x0409ff04, 0x00000090    ; 01428: v_mad_u32_u24 v6, v4, 0x90, v2
    dd 0x4a140822    ; 01434: v_add_nc_u32_e32 v10, s34, v4
    dd 0xdbfc0000, 0x02000006    ; 01438: ds_load_b128 v[2:5], v6
    dd 0xdbfc0900, 0x06000006    ; 01440: ds_load_b128 v[6:9], v6 offset:2304
    dd 0x4a181490    ; 01448: v_add_nc_u32_e32 v12, 16, v10
    dd 0xd6fa000a, 0x02021431    ; 0144c: v_mad_nc_u64_u32 v[10:11], s49, v10, 0
    dd 0xbf870112    ; 01454: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6fa000c, 0x02021831    ; 01458: v_mad_nc_u64_u32 v[12:13], s49, v12, 0
    dd 0xd652000a, 0x0401030a    ; 01460: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xbf870002    ; 01468: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6520000, 0x0401030c    ; 0146c: v_lshl_add_u64 v[0:1], v[12:13], 1, v[0:1]
    dd 0xbfc60001    ; 01474: s_wait_dscnt 0x1
    dd 0xee07407c, 0x01000000, 0x0000000a    ; 01478: global_store_b128 v[10:11], v[2:5], off
    dd 0xbfc60000    ; 01484: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000000    ; 01488: global_store_b128 v[0:1], v[6:9], off
    dd 0xbfb60003    ; 01494: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01498: s_endpgm
    dd 0xbf078140    ; 0149c: s_cmp_lg_u32 s64, 1
    dd 0xbfa202c3    ; 014a0: s_cbranch_scc1 707
    dd 0xbf10800c    ; 014a4: s_cmp_eq_u64 s[12:13], 0
    dd 0xbe800180    ; 014a8: s_mov_b64 s[0:1], 0
    dd 0xbfa20004    ; 014ac: s_cbranch_scc1 4
    dd 0xaa80423c    ; 014b0: s_mul_u64 s[0:1], s[60:61], s[66:67]
    dd 0xbf870499    ; 014b4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x84808200    ; 014b8: s_lshl_b64 s[0:1], s[0:1], 2
    dd 0xa980000c    ; 014bc: s_add_nc_u64 s[0:1], s[12:13], s[0:1]
    dd 0x7e000000    ; 014c0: v_nop
    dd 0x7e000000    ; 014c4: v_nop
    dd 0x7e000000    ; 014c8: v_nop
    dd 0x3804a622    ; 014cc: v_or_b32_e32 v2, s34, v83
    dd 0xbf8704a1    ; 014d0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c98042e    ; 014d4: v_cmp_gt_u32_e32 vcc_lo, s46, v2
    dd 0x8c036a16    ; 014d8: s_or_b32 s3, s22, vcc_lo
    dd 0xbe822003    ; 014dc: s_and_saveexec_b32 s2, s3
    dd 0xbfa500fe    ; 014e0: s_cbranch_execz 254
    dd 0xd6fa0002, 0x02020431    ; 014e4: v_mad_nc_u64_u32 v[2:3], s49, v2, 0
    dd 0xbe950080    ; 014ec: s_mov_b32 s21, 0
    dd 0xbf108000    ; 014f0: s_cmp_eq_u64 s[0:1], 0
    dd 0x30020283    ; 014f4: v_lshlrev_b32_e32 v1, 3, v1
    dd 0xbf8704a2    ; 014f8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd6520002, 0x00010502    ; 014fc: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0x980080c1    ; 01504: s_cselect_b32 s0, -1, 0
    dd 0x8b6a007e    ; 01508: s_and_b32 vcc_lo, exec_lo, s0
    dd 0xbf870001    ; 0150c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x04090414    ; 01510: v_lshl_add_u64 v[2:3], s[20:21], 2, v[2:3]
    dd 0xbfa40015    ; 01518: s_cbranch_vccnz 21
    dd 0xca220080, 0x05040282    ; 0151c: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v4, 2, v1
    dd 0xbf870001    ; 01524: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50180902    ; 01528: v_add_nc_u64_e32 v[12:13], v[2:3], v[4:5]
    dd 0xbf850001    ; 0152c: s_clause 0x1
    dd 0xee05c07c, 0x00000004, 0x0000100c    ; 01530: global_load_b128 v[4:7], v[12:13], off offset:16
    dd 0xee05c07c, 0x00000008, 0x0000000c    ; 0153c: global_load_b128 v[8:11], v[12:13], off
    dd 0xbfc00001    ; 01548: s_wait_loadcnt 0x1
    dd 0xcc29404e, 0x1a029d04    ; 0154c: v_pk_add_f32 v[78:79], v[4:5], v[78:79]
    dd 0xcc294050, 0x1a02a106    ; 01554: v_pk_add_f32 v[80:81], v[6:7], v[80:81]
    dd 0xbfc00000    ; 0155c: s_wait_loadcnt 0x0
    dd 0xcc29404c, 0x1a02990a    ; 01560: v_pk_add_f32 v[76:77], v[10:11], v[76:77]
    dd 0xcc29404a, 0x1a029508    ; 01568: v_pk_add_f32 v[74:75], v[8:9], v[74:75]
    dd 0xbf870111    ; 01570: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100004, 0x0205214a    ; 01574: v_bfe_u32 v4, v74, 16, 1
    dd 0xd6100005, 0x0205214b    ; 0157c: v_bfe_u32 v5, v75, 16, 1
    dd 0xbf870004    ; 01584: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100006, 0x0205214c    ; 01588: v_bfe_u32 v6, v76, 16, 1
    dd 0xd6100007, 0x0205214d    ; 01590: v_bfe_u32 v7, v77, 16, 1
    dd 0xd6100008, 0x0205214e    ; 01598: v_bfe_u32 v8, v78, 16, 1
    dd 0xd6550004, 0x03fe094a, 0x00007fff    ; 015a0: v_add3_u32 v4, v74, v4, 0x7fff
    dd 0xd6550005, 0x03fe0b4b, 0x00007fff    ; 015ac: v_add3_u32 v5, v75, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d4c, 0x00007fff    ; 015b8: v_add3_u32 v6, v76, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f4d, 0x00007fff    ; 015c4: v_add3_u32 v7, v77, v7, 0x7fff
    dd 0xd6550008, 0x03fe114e, 0x00007fff    ; 015d0: v_add3_u32 v8, v78, v8, 0x7fff
    dd 0xbe8100ff, 0xffff0000    ; 015dc: s_mov_b32 s1, 0xffff0000
    dd 0xbf8704b9    ; 015e4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00040001, 0x09400504    ; 015e8: v_dual_lshrrev_b32 v4, 16, v4 :: v_dual_bitop2_b32 v9, s1, v5 bitop3:0x40
    dd 0xd610000a, 0x02052150    ; 015f4: v_bfe_u32 v10, v80, 16, 1
    dd 0xbe8100ff, 0xffff0000    ; 015fc: s_mov_b32 s1, 0xffff0000
    dd 0xcf552090, 0x00080001, 0x0b400708    ; 01604: v_dual_lshrrev_b32 v8, 16, v8 :: v_dual_bitop2_b32 v11, s1, v7 bitop3:0x40
    dd 0xbf870003    ; 01610: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7c9a08ff, 0x00008000    ; 01614: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v4
    dd 0x320c0c90    ; 0161c: v_lshrrev_b32_e32 v6, 16, v6
    dd 0xd610000c, 0x02052151    ; 01620: v_bfe_u32 v12, v81, 16, 1
    dd 0xd655000a, 0x03fe1550, 0x00007fff    ; 01628: v_add3_u32 v10, v80, v10, 0x7fff
    dd 0x8401861c    ; 01634: s_lshl_b32 s1, s28, 6
    dd 0x02080880    ; 01638: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 0163c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0x020a1280    ; 01644: v_cndmask_b32_e32 v5, 0, v9, vcc_lo
    dd 0x7c9a0cff, 0x00008000    ; 01648: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x02120c80    ; 01650: v_cndmask_b32_e32 v9, 0, v6, vcc_lo
    dd 0xd6100006, 0x0205214f    ; 01654: v_bfe_u32 v6, v79, 16, 1
    dd 0x7c820eff, 0x8000ffff    ; 0165c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xbf870002    ; 01664: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6550006, 0x03fe0d4f, 0x00007fff    ; 01668: v_add3_u32 v6, v79, v6, 0x7fff
    dd 0x020e1680    ; 01674: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 01678: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xd655000b, 0x03fe1951, 0x00007fff    ; 01680: v_add3_u32 v11, v81, v12, 0x7fff
    dd 0x32141490    ; 0168c: v_lshrrev_b32_e32 v10, 16, v10
    dd 0x36180cff, 0xffff0000    ; 01690: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0xcf252080, 0x6a080109, 0x07540708    ; 01698: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v7, v9, v7 bitop3:0x54
    dd 0x7c820cff, 0x8000ffff    ; 016a4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0xbe8300ff, 0xffff0000    ; 016ac: s_mov_b32 s3, 0xffff0000
    dd 0xbf870483    ; 016b4: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a0c0003, 0x0d400b0c    ; 016b8: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v13, s3, v11 bitop3:0x40
    dd 0x7c9a14ff, 0x00008000    ; 016c4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xbf870222    ; 016cc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf252080, 0x6a0a0108, 0x08540c0a    ; 016d0: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v8, v8, v12 bitop3:0x54
    dd 0x7c8216ff, 0x8000ffff    ; 016dc: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v11
    dd 0x02161a80    ; 016e4: v_cndmask_b32_e32 v11, 0, v13, vcc_lo
    dd 0xd60b000d, 0x0005ff53, 0x00000090    ; 016e8: v_mad_u32_u24 v13, v83, 0x90, s1
    dd 0x380c0b04    ; 016f4: v_or_b32_e32 v6, v4, v5
    dd 0x8b6a007e    ; 016f8: s_and_b32 vcc_lo, exec_lo, s0
    dd 0xbf870002    ; 016fc: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf41210d, 0x0054010a, 0x09540b04    ; 01700: v_dual_add_nc_u32 v4, v13, v84 :: v_dual_bitop2_b32 v9, v10, v11 bitop3:0x54
    dd 0xdb7c0000, 0x00000604    ; 0170c: ds_store_b128 v4, v[6:9]
    dd 0xbfa40015    ; 01714: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 01718: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 01720: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040d02    ; 01724: v_add_nc_u64_e32 v[2:3], v[2:3], v[6:7]
    dd 0xbf850001    ; 01728: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x00005002    ; 0172c: global_load_b128 v[6:9], v[2:3], off offset:80
    dd 0xee05c07c, 0x0000000a, 0x00004002    ; 01738: global_load_b128 v[10:13], v[2:3], off offset:64
    dd 0xbfc00001    ; 01744: s_wait_loadcnt 0x1
    dd 0xcc294046, 0x1a028d06    ; 01748: v_pk_add_f32 v[70:71], v[6:7], v[70:71]
    dd 0xcc294048, 0x1a029108    ; 01750: v_pk_add_f32 v[72:73], v[8:9], v[72:73]
    dd 0xbfc00000    ; 01758: s_wait_loadcnt 0x0
    dd 0xcc294044, 0x1a02890c    ; 0175c: v_pk_add_f32 v[68:69], v[12:13], v[68:69]
    dd 0xcc294042, 0x1a02850a    ; 01764: v_pk_add_f32 v[66:67], v[10:11], v[66:67]
    dd 0xbf870111    ; 0176c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100001, 0x02052142    ; 01770: v_bfe_u32 v1, v66, 16, 1
    dd 0xd6100002, 0x02052143    ; 01778: v_bfe_u32 v2, v67, 16, 1
    dd 0xbf870004    ; 01780: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100003, 0x02052144    ; 01784: v_bfe_u32 v3, v68, 16, 1
    dd 0xd6100005, 0x02052145    ; 0178c: v_bfe_u32 v5, v69, 16, 1
    dd 0xd6100006, 0x02052146    ; 01794: v_bfe_u32 v6, v70, 16, 1
    dd 0xd6550001, 0x03fe0342, 0x00007fff    ; 0179c: v_add3_u32 v1, v66, v1, 0x7fff
    dd 0xd6550002, 0x03fe0543, 0x00007fff    ; 017a8: v_add3_u32 v2, v67, v2, 0x7fff
    dd 0xd6550003, 0x03fe0744, 0x00007fff    ; 017b4: v_add3_u32 v3, v68, v3, 0x7fff
    dd 0xd6550005, 0x03fe0b45, 0x00007fff    ; 017c0: v_add3_u32 v5, v69, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d46, 0x00007fff    ; 017cc: v_add3_u32 v6, v70, v6, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 017d8: s_mov_b32 s0, 0xffff0000
    dd 0xbf870249    ; 017e0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf552090, 0x00010000, 0x07400201    ; 017e4: v_dual_lshrrev_b32 v1, 16, v1 :: v_dual_bitop2_b32 v7, s0, v2 bitop3:0x40
    dd 0xd6100008, 0x02052148    ; 017f0: v_bfe_u32 v8, v72, 16, 1
    dd 0xd610000a, 0x02052149    ; 017f8: v_bfe_u32 v10, v73, 16, 1
    dd 0x36120aff, 0xffff0000    ; 01800: v_and_b32_e32 v9, 0xffff0000, v5
    dd 0x7c9a02ff, 0x00008000    ; 01808: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v1
    dd 0x32060690    ; 01810: v_lshrrev_b32_e32 v3, 16, v3
    dd 0xd6550008, 0x03fe1148, 0x00007fff    ; 01814: v_add3_u32 v8, v72, v8, 0x7fff
    dd 0xca6a0280, 0x01060c90    ; 01820: v_dual_cndmask_b32 v1, 0, v1 :: v_dual_lshrrev_b32 v6, 16, v6
    dd 0x7c8204ff, 0x8000ffff    ; 01828: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v2
    dd 0x02040e80    ; 01830: v_cndmask_b32_e32 v2, 0, v7, vcc_lo
    dd 0x7c9a06ff, 0x00008000    ; 01834: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v3
    dd 0xd6100007, 0x02052147    ; 0183c: v_bfe_u32 v7, v71, 16, 1
    dd 0x02060680    ; 01844: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 01848: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xbf870243    ; 01850: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xd6550007, 0x03fe0f47, 0x00007fff    ; 01854: v_add3_u32 v7, v71, v7, 0x7fff
    dd 0x020a1280    ; 01860: v_cndmask_b32_e32 v5, 0, v9, vcc_lo
    dd 0x7c9a0cff, 0x00008000    ; 01864: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xd6550009, 0x03fe1549, 0x00007fff    ; 0186c: v_add3_u32 v9, v73, v10, 0x7fff
    dd 0x36140eff, 0xffff0000    ; 01878: v_and_b32_e32 v10, 0xffff0000, v7
    dd 0xca6a0c80, 0x0b081090    ; 01880: v_dual_cndmask_b32 v11, 0, v6 :: v_dual_lshrrev_b32 v8, 16, v8
    dd 0x7c820eff, 0x8000ffff    ; 01888: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xbf870214    ; 01890: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x360c12ff, 0xffff0000    ; 01894: v_and_b32_e32 v6, 0xffff0000, v9
    dd 0xcf252080, 0x6a0a0103, 0x0754050a    ; 0189c: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v7, v3, v5 bitop3:0x54
    dd 0xbf870234    ; 018a8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x7c9a10ff, 0x00008000    ; 018ac: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0x02181080    ; 018b4: v_cndmask_b32_e32 v12, 0, v8, vcc_lo
    dd 0x7c8212ff, 0x8000ffff    ; 018b8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x3810150b    ; 018c0: v_or_b32_e32 v8, v11, v10
    dd 0x02120c80    ; 018c4: v_cndmask_b32_e32 v9, 0, v6, vcc_lo
    dd 0x380c0501    ; 018c8: v_or_b32_e32 v6, v1, v2
    dd 0xbf870002    ; 018cc: s_delay_alu instid0(VALU_DEP_2)
    dd 0x3812130c    ; 018d0: v_or_b32_e32 v9, v12, v9
    dd 0xdb7c0020, 0x00000604    ; 018d4: ds_store_b128 v4, v[6:9] offset:32
    dd 0x8c7e027e    ; 018dc: s_or_b32 exec_lo, exec_lo, s2
    dd 0xcf212080, 0x00000087, 0x01400003    ; 018e0: v_dual_mov_b32 v3, 0 :: v_dual_bitop2_b32 v1, 7, v0 bitop3:0x40
    dd 0xbfc60000    ; 018ec: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 018f0: s_barrier_signal -1
    dd 0xbe810080    ; 018f4: s_mov_b32 s1, 0
    dd 0xbf870141    ; 018f8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd6560002, 0x00c90701    ; 018fc: v_lshl_or_b32 v2, v1, 3, s50
    dd 0xbe80000f    ; 01904: s_mov_b32 s0, s15
    dd 0xcf551083, 0x00000084, 0x0000010e    ; 01908: v_dual_lshrrev_b32 v14, 3, v0 :: v_dual_lshlrev_b32 v0, 4, v1
    dd 0x84808100    ; 01914: s_lshl_b64 s[0:1], s[0:1], 1
    dd 0xd6fa0002, 0x0408842f    ; 01918: v_mad_nc_u64_u32 v[2:3], s47, s66, v[2:3]
    dd 0xbf02800e    ; 01920: s_cmp_gt_i32 s14, 0
    dd 0x980d80c1    ; 01924: s_cselect_b32 s13, -1, 0
    dd 0xbf02810e    ; 01928: s_cmp_gt_i32 s14, 1
    dd 0xd60b000f, 0x0401ff0e, 0x00000090    ; 0192c: v_mad_u32_u24 v15, v14, 0x90, v0
    dd 0x980c80c1    ; 01938: s_cselect_b32 s12, -1, 0
    dd 0xbf02820e    ; 0193c: s_cmp_gt_i32 s14, 2
    dd 0xbf870002    ; 01940: s_delay_alu instid0(VALU_DEP_2)
    dd 0x3e040481    ; 01944: v_lshlrev_b64_e32 v[2:3], 1, v[2:3]
    dd 0x980380c1    ; 01948: s_cselect_b32 s3, -1, 0
    dd 0xbf02830e    ; 0194c: s_cmp_gt_i32 s14, 3
    dd 0xbf94ffff    ; 01950: s_barrier_wait 0xffff
    dd 0x980280c1    ; 01954: s_cselect_b32 s2, -1, 0
    dd 0x8b6a167e    ; 01958: s_and_b32 vcc_lo, exec_lo, s22
    dd 0x50140404    ; 0195c: v_add_nc_u64_e32 v[10:11], s[4:5], v[2:3]
    dd 0x50100406    ; 01960: v_add_nc_u64_e32 v[8:9], s[6:7], v[2:3]
    dd 0x500c0408    ; 01964: v_add_nc_u64_e32 v[6:7], s[8:9], v[2:3]
    dd 0x5008040a    ; 01968: v_add_nc_u64_e32 v[4:5], s[10:11], v[2:3]
    dd 0xbfa300da    ; 0196c: s_cbranch_vccz 218
    dd 0x4a1c1c22    ; 01970: v_add_nc_u32_e32 v14, s34, v14
    dd 0xdbfc0000, 0x0000000f    ; 01974: ds_load_b128 v[0:3], v15
    dd 0x8b047e0d    ; 0197c: s_and_b32 s4, s13, exec_lo
    dd 0xd6fa000c, 0x02021c00    ; 01980: v_mad_nc_u64_u32 v[12:13], s0, v14, 0
    dd 0xbf870001    ; 01988: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04361c01    ; 0198c: v_mad_u32 v13, s1, v14, v13
    dd 0xbfa10006    ; 01994: s_cbranch_scc0 6
    dd 0xbf870001    ; 01998: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 0199c: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 019a0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x001c0000, 0x00000010    ; 019a4: global_store_b128 v[16:17], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b047e0c    ; 019b0: s_and_b32 s4, s12, exec_lo
    dd 0xbfa20158    ; 019b4: s_cbranch_scc1 344
    dd 0x8b047e03    ; 019b8: s_and_b32 s4, s3, exec_lo
    dd 0xbfa2015e    ; 019bc: s_cbranch_scc1 350
    dd 0x8b047e02    ; 019c0: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 019c4: s_cbranch_scc0 5
    dd 0x5018090c    ; 019c8: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 019cc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x001c0000, 0x0000000c    ; 019d0: global_store_b128 v[12:13], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x4a1c1c90    ; 019dc: v_add_nc_u32_e32 v14, 16, v14
    dd 0xbfc60000    ; 019e0: s_wait_dscnt 0x0
    dd 0xdbfc0900, 0x0000000f    ; 019e4: ds_load_b128 v[0:3], v15 offset:2304
    dd 0xd6fa000c, 0x02021c00    ; 019ec: v_mad_nc_u64_u32 v[12:13], s0, v14, 0
    dd 0x8b007e0d    ; 019f4: s_and_b32 s0, s13, exec_lo
    dd 0xbf870001    ; 019f8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04361c01    ; 019fc: v_mad_u32 v13, s1, v14, v13
    dd 0xbfa10006    ; 01a04: s_cbranch_scc0 6
    dd 0xbf870001    ; 01a08: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5014150c    ; 01a0c: v_add_nc_u64_e32 v[10:11], v[12:13], v[10:11]
    dd 0xbfc60000    ; 01a10: s_wait_dscnt 0x0
    dd 0xee07407c, 0x001c0000, 0x0000000a    ; 01a14: global_store_b128 v[10:11], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b007e0c    ; 01a20: s_and_b32 s0, s12, exec_lo
    dd 0xbfa2014d    ; 01a24: s_cbranch_scc1 333
    dd 0x8b007e03    ; 01a28: s_and_b32 s0, s3, exec_lo
    dd 0xbfa20153    ; 01a2c: s_cbranch_scc1 339
    dd 0x8b007e02    ; 01a30: s_and_b32 s0, s2, exec_lo
    dd 0xbfa20159    ; 01a34: s_cbranch_scc1 345
    dd 0xbfa0015d    ; 01a38: s_branch 349
    dd 0xbe84007e    ; 01a3c: s_mov_b32 s4, exec_lo
    dd 0x7d980221    ; 01a40: v_cmpx_gt_u32_e32 s33, v1
    dd 0xbfa5000c    ; 01a44: s_cbranch_execz 12
    dd 0xd60b0004, 0x0411ff01, 0x00000050    ; 01a48: v_mad_u32_u24 v4, v1, 0x50, v4
    dd 0x4a020222    ; 01a54: v_add_nc_u32_e32 v1, s34, v1
    dd 0xdbfc0000, 0x04000004    ; 01a58: ds_load_b128 v[4:7], v4
    dd 0xd6fa0002, 0x040a0200    ; 01a60: v_mad_nc_u64_u32 v[2:3], s0, v1, v[2:3]
    dd 0xbfc60000    ; 01a68: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000002    ; 01a6c: global_store_b128 v[2:3], v[4:7], off
    dd 0xbfc50000    ; 01a78: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 01a7c: s_or_b32 exec_lo, exec_lo, s4
    dd 0x8980a021    ; 01a80: s_min_u32 s0, s33, 32
    dd 0xbf870009    ; 01a84: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7c980000    ; 01a88: v_cmp_gt_u32_e32 vcc_lo, s0, v0
    dd 0xbe80206a    ; 01a8c: s_and_saveexec_b32 s0, vcc_lo
    dd 0xbfa50147    ; 01a90: s_cbranch_execz 327
    dd 0xcf452081, 0x00000022, 0x00540001    ; 01a94: v_dual_lshlrev_b32 v1, 1, v0 :: v_dual_bitop2_b32 v0, s34, v0 bitop3:0x54
    dd 0xd8f00a00, 0x02000001    ; 01aa0: ds_load_u16 v2, v1 offset:2560
    dd 0xd6fa0000, 0x000a0001    ; 01aa8: v_mad_nc_u64_u32 v[0:1], s1, v0, s[2:3]
    dd 0xbfc60000    ; 01ab0: s_wait_dscnt 0x0
    dd 0xee06407c, 0x01000000, 0x00000000    ; 01ab4: global_store_b16 v[0:1], v2, off
    dd 0xbfb60003    ; 01ac0: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01ac4: s_endpgm
    dd 0x7e000000    ; 01ac8: v_nop
    dd 0x7e000000    ; 01acc: v_nop
    dd 0x7e000000    ; 01ad0: v_nop
    dd 0x1604aaff, 0x00000110    ; 01ad4: v_mul_u32_u24_e32 v2, 0x110, v85
    dd 0xcf448085, 0x00010080, 0x03000001    ; 01adc: v_dual_lshlrev_b32 v1, 5, v1 :: v_dual_mov_b32 v3, 0
    dd 0xb8230110    ; 01ae8: s_mulk_i32 s35, 0x110
    dd 0xbeb30080    ; 01aec: s_mov_b32 s51, 0
    dd 0x87802315    ; 01af0: s_lshl2_add_u32 s0, s21, s35
    dd 0x84828232    ; 01af4: s_lshl_b64 s[2:3], s[50:51], 2
    dd 0xd6550001, 0x04060400    ; 01af8: v_add3_u32 v1, s0, v2, v1
    dd 0xaa80423c    ; 01b00: s_mul_u64 s[0:1], s[60:61], s[66:67]
    dd 0x8b6a167e    ; 01b04: s_and_b32 vcc_lo, exec_lo, s22
    dd 0xdb7c0000, 0x00004a01    ; 01b08: ds_store_b128 v1, v[74:77]
    dd 0xdb7c0010, 0x00004e01    ; 01b10: ds_store_b128 v1, v[78:81] offset:16
    dd 0xdb7c0040, 0x00004201    ; 01b18: ds_store_b128 v1, v[66:69] offset:64
    dd 0xdb7c0050, 0x00004601    ; 01b20: ds_store_b128 v1, v[70:73] offset:80
    dd 0xbfc60000    ; 01b28: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01b2c: s_barrier_signal -1
    dd 0xcf455084, 0x00000084, 0x04000001    ; 01b30: v_dual_lshlrev_b32 v1, 4, v0 :: v_dual_lshrrev_b32 v4, 4, v0
    dd 0x84808200    ; 01b3c: s_lshl_b64 s[0:1], s[0:1], 2
    dd 0xbf870099    ; 01b40: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa980002c    ; 01b44: s_add_nc_u64 s[0:1], s[44:45], s[0:1]
    dd 0x360402ff, 0x000000f0    ; 01b48: v_and_b32_e32 v2, 0xf0, v1
    dd 0xa9800200    ; 01b50: s_add_nc_u64 s[0:1], s[0:1], s[2:3]
    dd 0xbf870481    ; 01b54: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0x50000400    ; 01b58: v_add_nc_u64_e32 v[0:1], s[0:1], v[2:3]
    dd 0xbf94ffff    ; 01b5c: s_barrier_wait 0xffff
    dd 0xbfa300a0    ; 01b60: s_cbranch_vccz 160
    dd 0xd60b000e, 0x0409ff04, 0x00000110    ; 01b64: v_mad_u32_u24 v14, v4, 0x110, v2
    dd 0x4a240822    ; 01b70: v_add_nc_u32_e32 v18, s34, v4
    dd 0xdbfc0000, 0x0200000e    ; 01b74: ds_load_b128 v[2:5], v14
    dd 0xdbfc0880, 0x0600000e    ; 01b7c: ds_load_b128 v[6:9], v14 offset:2176
    dd 0xdbfc1100, 0x0a00000e    ; 01b84: ds_load_b128 v[10:13], v14 offset:4352
    dd 0xdbfc1980, 0x0e00000e    ; 01b8c: ds_load_b128 v[14:17], v14 offset:6528
    dd 0xcf410088, 0x00120090, 0x16001214    ; 01b94: v_dual_add_nc_u32 v20, 8, v18 :: v_dual_add_nc_u32 v22, 16, v18
    dd 0x4a302498    ; 01ba0: v_add_nc_u32_e32 v24, 24, v18
    dd 0xd6fa0012, 0x02022431    ; 01ba4: v_mad_nc_u64_u32 v[18:19], s49, v18, 0
    dd 0xbf870213    ; 01bac: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6fa0014, 0x02022831    ; 01bb0: v_mad_nc_u64_u32 v[20:21], s49, v20, 0
    dd 0xd6fa0016, 0x02022c31    ; 01bb8: v_mad_nc_u64_u32 v[22:23], s49, v22, 0
    dd 0xbf870214    ; 01bc0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6fa0018, 0x02023031    ; 01bc4: v_mad_nc_u64_u32 v[24:25], s49, v24, 0
    dd 0xd6520012, 0x04010512    ; 01bcc: v_lshl_add_u64 v[18:19], v[18:19], 2, v[0:1]
    dd 0xbf870214    ; 01bd4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6520014, 0x04010514    ; 01bd8: v_lshl_add_u64 v[20:21], v[20:21], 2, v[0:1]
    dd 0xd6520016, 0x04010516    ; 01be0: v_lshl_add_u64 v[22:23], v[22:23], 2, v[0:1]
    dd 0xbf870004    ; 01be8: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6520000, 0x04010518    ; 01bec: v_lshl_add_u64 v[0:1], v[24:25], 2, v[0:1]
    dd 0xbfc60003    ; 01bf4: s_wait_dscnt 0x3
    dd 0xee07407c, 0x01000000, 0x00000012    ; 01bf8: global_store_b128 v[18:19], v[2:5], off
    dd 0xbfc60002    ; 01c04: s_wait_dscnt 0x2
    dd 0xee07407c, 0x03000000, 0x00000014    ; 01c08: global_store_b128 v[20:21], v[6:9], off
    dd 0xbfc60001    ; 01c14: s_wait_dscnt 0x1
    dd 0xee07407c, 0x05000000, 0x00000016    ; 01c18: global_store_b128 v[22:23], v[10:13], off
    dd 0xbfc60000    ; 01c24: s_wait_dscnt 0x0
    dd 0xee07407c, 0x07000000, 0x00000000    ; 01c28: global_store_b128 v[0:1], v[14:17], off
    dd 0xbfb60003    ; 01c34: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01c38: s_endpgm
    dd 0xd60b0002, 0x0409ff04, 0x00000090    ; 01c3c: v_mad_u32_u24 v2, v4, 0x90, v2
    dd 0xbe80007e    ; 01c48: s_mov_b32 s0, exec_lo
    dd 0x7d980821    ; 01c4c: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 01c50: s_cbranch_execz 12
    dd 0xdbfc0000, 0x06000002    ; 01c54: ds_load_b128 v[6:9], v2
    dd 0x4a060822    ; 01c5c: v_add_nc_u32_e32 v3, s34, v4
    dd 0xbf870091    ; 01c60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa000a, 0x02020631    ; 01c64: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401030a    ; 01c6c: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xbfc60000    ; 01c74: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 01c78: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 01c84: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01c88: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060890    ; 01c8c: v_or_b32_e32 v3, 16, v4
    dd 0xbe80007e    ; 01c90: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 01c94: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 01c98: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa500c4    ; 01c9c: s_cbranch_execz 196
    dd 0xdbfc0900, 0x04000002    ; 01ca0: ds_load_b128 v[4:7], v2 offset:2304
    dd 0x4a040622    ; 01ca8: v_add_nc_u32_e32 v2, s34, v3
    dd 0xbf870091    ; 01cac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0002, 0x02020431    ; 01cb0: v_mad_nc_u64_u32 v[2:3], s49, v2, 0
    dd 0xd6520000, 0x04010302    ; 01cb8: v_lshl_add_u64 v[0:1], v[2:3], 1, v[0:1]
    dd 0xbfc60000    ; 01cc0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000000    ; 01cc4: global_store_b128 v[0:1], v[4:7], off
    dd 0xbfb60003    ; 01cd0: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01cd4: s_endpgm
    dd 0xbe84007e    ; 01cd8: s_mov_b32 s4, exec_lo
    dd 0x7d981c21    ; 01cdc: v_cmpx_gt_u32_e32 s33, v14
    dd 0xbfa5001c    ; 01ce0: s_cbranch_execz 28
    dd 0x4a201c22    ; 01ce4: v_add_nc_u32_e32 v16, s34, v14
    dd 0xdbfc0000, 0x0000000f    ; 01ce8: ds_load_b128 v[0:3], v15
    dd 0x8b057e0d    ; 01cf0: s_and_b32 s5, s13, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 01cf4: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 01cfc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 01d00: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 01d08: s_cbranch_scc0 6
    dd 0xbf870001    ; 01d0c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 01d10: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 01d14: s_wait_dscnt 0x0
    dd 0xee07407c, 0x001c0000, 0x00000010    ; 01d18: global_store_b128 v[16:17], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b057e0c    ; 01d24: s_and_b32 s5, s12, exec_lo
    dd 0xbfa200a3    ; 01d28: s_cbranch_scc1 163
    dd 0x8b057e03    ; 01d2c: s_and_b32 s5, s3, exec_lo
    dd 0xbfa200a9    ; 01d30: s_cbranch_scc1 169
    dd 0x8b057e02    ; 01d34: s_and_b32 s5, s2, exec_lo
    dd 0xbfa10005    ; 01d38: s_cbranch_scc0 5
    dd 0x5018090c    ; 01d3c: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 01d40: s_wait_dscnt 0x0
    dd 0xee07407c, 0x001c0000, 0x0000000c    ; 01d44: global_store_b128 v[12:13], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 01d50: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 01d54: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 01d58: s_wait_dscnt 0x0
    dd 0x38001c90    ; 01d5c: v_or_b32_e32 v0, 16, v14
    dd 0xbe84007e    ; 01d60: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 01d64: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 01d68: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa50090    ; 01d6c: s_cbranch_execz 144
    dd 0x4a1c0022    ; 01d70: v_add_nc_u32_e32 v14, s34, v0
    dd 0xdbfc0900, 0x0000000f    ; 01d74: ds_load_b128 v[0:3], v15 offset:2304
    dd 0xd6fa000c, 0x02021c00    ; 01d7c: v_mad_nc_u64_u32 v[12:13], s0, v14, 0
    dd 0x8b007e0d    ; 01d84: s_and_b32 s0, s13, exec_lo
    dd 0xbf870001    ; 01d88: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04361c01    ; 01d8c: v_mad_u32 v13, s1, v14, v13
    dd 0xbfa10006    ; 01d94: s_cbranch_scc0 6
    dd 0xbf870001    ; 01d98: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5014150c    ; 01d9c: v_add_nc_u64_e32 v[10:11], v[12:13], v[10:11]
    dd 0xbfc60000    ; 01da0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x001c0000, 0x0000000a    ; 01da4: global_store_b128 v[10:11], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b007e0c    ; 01db0: s_and_b32 s0, s12, exec_lo
    dd 0xbfa20091    ; 01db4: s_cbranch_scc1 145
    dd 0x8b007e03    ; 01db8: s_and_b32 s0, s3, exec_lo
    dd 0xbfa20097    ; 01dbc: s_cbranch_scc1 151
    dd 0x8b007e02    ; 01dc0: s_and_b32 s0, s2, exec_lo
    dd 0xbfa10005    ; 01dc4: s_cbranch_scc0 5
    dd 0x5008090c    ; 01dc8: v_add_nc_u64_e32 v[4:5], v[12:13], v[4:5]
    dd 0xbfc60000    ; 01dcc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x001c0000, 0x00000004    ; 01dd0: global_store_b128 v[4:5], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 01ddc: s_wait_xcnt 0x0
    dd 0xbfb00000    ; 01de0: s_endpgm
    dd 0xd60b0002, 0x0409ff04, 0x00000110    ; 01de4: v_mad_u32_u24 v2, v4, 0x110, v2
    dd 0xbe80007e    ; 01df0: s_mov_b32 s0, exec_lo
    dd 0x7d980821    ; 01df4: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 01df8: s_cbranch_execz 12
    dd 0xdbfc0000, 0x06000002    ; 01dfc: ds_load_b128 v[6:9], v2
    dd 0x4a060822    ; 01e04: v_add_nc_u32_e32 v3, s34, v4
    dd 0xbf870091    ; 01e08: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa000a, 0x02020631    ; 01e0c: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401050a    ; 01e14: v_lshl_add_u64 v[10:11], v[10:11], 2, v[0:1]
    dd 0xbfc60000    ; 01e1c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 01e20: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 01e2c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01e30: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060888    ; 01e34: v_or_b32_e32 v3, 8, v4
    dd 0xbe80007e    ; 01e38: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 01e3c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 01e40: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000c    ; 01e44: s_cbranch_execz 12
    dd 0xdbfc0880, 0x06000002    ; 01e48: ds_load_b128 v[6:9], v2 offset:2176
    dd 0x4a060622    ; 01e50: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf870091    ; 01e54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa000a, 0x02020631    ; 01e58: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401050a    ; 01e60: v_lshl_add_u64 v[10:11], v[10:11], 2, v[0:1]
    dd 0xbfc60000    ; 01e68: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 01e6c: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 01e78: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01e7c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060890    ; 01e80: v_or_b32_e32 v3, 16, v4
    dd 0xbe80007e    ; 01e84: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 01e88: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 01e8c: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000c    ; 01e90: s_cbranch_execz 12
    dd 0xdbfc1100, 0x06000002    ; 01e94: ds_load_b128 v[6:9], v2 offset:4352
    dd 0x4a060622    ; 01e9c: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf870091    ; 01ea0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa000a, 0x02020631    ; 01ea4: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401050a    ; 01eac: v_lshl_add_u64 v[10:11], v[10:11], 2, v[0:1]
    dd 0xbfc60000    ; 01eb4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 01eb8: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 01ec4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01ec8: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060898    ; 01ecc: v_or_b32_e32 v3, 24, v4
    dd 0xbe80007e    ; 01ed0: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 01ed4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 01ed8: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa50034    ; 01edc: s_cbranch_execz 52
    dd 0xdbfc1980, 0x04000002    ; 01ee0: ds_load_b128 v[4:7], v2 offset:6528
    dd 0x4a040622    ; 01ee8: v_add_nc_u32_e32 v2, s34, v3
    dd 0xbf870091    ; 01eec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0002, 0x02020431    ; 01ef0: v_mad_nc_u64_u32 v[2:3], s49, v2, 0
    dd 0xd6520000, 0x04010502    ; 01ef8: v_lshl_add_u64 v[0:1], v[2:3], 2, v[0:1]
    dd 0xbfc60000    ; 01f00: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000000    ; 01f04: global_store_b128 v[0:1], v[4:7], off
    dd 0xbfb60003    ; 01f10: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01f14: s_endpgm
    dd 0xbf870001    ; 01f18: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 01f1c: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 01f20: s_wait_dscnt 0x0
    dd 0xee07407c, 0x001c0000, 0x00000010    ; 01f24: global_store_b128 v[16:17], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b047e03    ; 01f30: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1fea2    ; 01f34: s_cbranch_scc0 65186
    dd 0xbf870001    ; 01f38: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 01f3c: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 01f40: s_wait_dscnt 0x0
    dd 0xee07407c, 0x001c0000, 0x00000010    ; 01f44: global_store_b128 v[16:17], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b047e02    ; 01f50: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2fe9c    ; 01f54: s_cbranch_scc1 65180
    dd 0xbfa0fea0    ; 01f58: s_branch 65184
    dd 0xbf870001    ; 01f5c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5010110c    ; 01f60: v_add_nc_u64_e32 v[8:9], v[12:13], v[8:9]
    dd 0xbfc60000    ; 01f64: s_wait_dscnt 0x0
    dd 0xee07407c, 0x001c0000, 0x00000008    ; 01f68: global_store_b128 v[8:9], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b007e03    ; 01f74: s_and_b32 s0, s3, exec_lo
    dd 0xbfa1fead    ; 01f78: s_cbranch_scc0 65197
    dd 0xbf870001    ; 01f7c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x500c0d0c    ; 01f80: v_add_nc_u64_e32 v[6:7], v[12:13], v[6:7]
    dd 0xbfc60000    ; 01f84: s_wait_dscnt 0x0
    dd 0xee07407c, 0x001c0000, 0x00000006    ; 01f88: global_store_b128 v[6:7], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b007e02    ; 01f94: s_and_b32 s0, s2, exec_lo
    dd 0xbfa10005    ; 01f98: s_cbranch_scc0 5
    dd 0x5008090c    ; 01f9c: v_add_nc_u64_e32 v[4:5], v[12:13], v[4:5]
    dd 0xbfc60000    ; 01fa0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x001c0000, 0x00000004    ; 01fa4: global_store_b128 v[4:5], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfb60003    ; 01fb0: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01fb4: s_endpgm
    dd 0xbf870001    ; 01fb8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 01fbc: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 01fc0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x001c0000, 0x00000010    ; 01fc4: global_store_b128 v[16:17], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b057e03    ; 01fd0: s_and_b32 s5, s3, exec_lo
    dd 0xbfa1ff57    ; 01fd4: s_cbranch_scc0 65367
    dd 0xbf870001    ; 01fd8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 01fdc: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 01fe0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x001c0000, 0x00000010    ; 01fe4: global_store_b128 v[16:17], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b057e02    ; 01ff0: s_and_b32 s5, s2, exec_lo
    dd 0xbfa2ff51    ; 01ff4: s_cbranch_scc1 65361
    dd 0xbfa0ff55    ; 01ff8: s_branch 65365
    dd 0xbf870001    ; 01ffc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5010110c    ; 02000: v_add_nc_u64_e32 v[8:9], v[12:13], v[8:9]
    dd 0xbfc60000    ; 02004: s_wait_dscnt 0x0
    dd 0xee07407c, 0x001c0000, 0x00000008    ; 02008: global_store_b128 v[8:9], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b007e03    ; 02014: s_and_b32 s0, s3, exec_lo
    dd 0xbfa1ff69    ; 02018: s_cbranch_scc0 65385
    dd 0xbf870001    ; 0201c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x500c0d0c    ; 02020: v_add_nc_u64_e32 v[6:7], v[12:13], v[6:7]
    dd 0xbfc60000    ; 02024: s_wait_dscnt 0x0
    dd 0xee07407c, 0x001c0000, 0x00000006    ; 02028: global_store_b128 v[6:7], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b007e02    ; 02034: s_and_b32 s0, s2, exec_lo
    dd 0xbfa2ff63    ; 02038: s_cbranch_scc1 65379
    dd 0xbfa0ff67    ; 0203c: s_branch 65383
