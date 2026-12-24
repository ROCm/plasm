; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; MXFP8 GEMM, 32x128 tile, K step 512, 3 LDS buffers, filled by tensor_load_to_lds.
; Weights and row counts: C64_GEMM in host/plan/dsv41_step_plan.c.
; LDS 265728 B, kernarg 216 B, code 12672 B.
bits 64

    db 0x00, 0x0e, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0xd8, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x30, 0x06, 0x00, 0x00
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
    dd 0x981480c1    ; 00054: s_cselect_b32 s20, -1, 0
    dd 0x8115c332    ; 00058: s_add_co_i32 s21, s50, -3
    dd 0xbf0ac215    ; 0005c: s_cmp_lt_u32 s21, -2
    dd 0x981580c1    ; 00060: s_cselect_b32 s21, -1, 0
    dd 0x8c141514    ; 00064: s_or_b32 s20, s20, s21
    dd 0xbf02813e    ; 00068: s_cmp_gt_i32 s62, 1
    dd 0xbebe0080    ; 0006c: s_mov_b32 s62, 0
    dd 0x981580c1    ; 00070: s_cselect_b32 s21, -1, 0
    dd 0x8116ff30, 0xffffbfff    ; 00074: s_add_co_i32 s22, s48, 0xffffbfff
    dd 0x8c141415    ; 0007c: s_or_b32 s20, s21, s20
    dd 0xbf0aff16, 0xffffc5ff    ; 00080: s_cmp_lt_u32 s22, 0xffffc5ff
    dd 0x981580c1    ; 00088: s_cselect_b32 s21, -1, 0
    dd 0x8b16ff30, 0x000001ff    ; 0008c: s_and_b32 s22, s48, 0x1ff
    dd 0x8b17ff2f, 0x0000007f    ; 00094: s_and_b32 s23, s47, 0x7f
    dd 0x8c141514    ; 0009c: s_or_b32 s20, s20, s21
    dd 0x8c151617    ; 000a0: s_or_b32 s21, s23, s22
    dd 0x981580c1    ; 000a4: s_cselect_b32 s21, -1, 0
    dd 0x8c141514    ; 000a8: s_or_b32 s20, s20, s21
    dd 0x8b6a147e    ; 000ac: s_and_b32 vcc_lo, exec_lo, s20
    dd 0xbfa40bf5    ; 000b0: s_cbranch_vccnz 3061
    dd 0x9315ff72, 0x0004000c    ; 000b4: s_bfe_u32 s21, ttmp6, 0x4000c
    dd 0x81149f2e    ; 000bc: s_add_co_i32 s20, s46, 31
    dd 0x81158115    ; 000c0: s_add_co_i32 s21, s21, 1
    dd 0x8b178f72    ; 000c4: s_and_b32 s23, ttmp6, 15
    dd 0x96151575    ; 000c8: s_mul_i32 s21, ttmp9, s21
    dd 0xb898199c    ; 000cc: s_getreg_b32 s24, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x85168514    ; 000d0: s_lshr_b32 s22, s20, 5
    dd 0x8514872f    ; 000d4: s_lshr_b32 s20, s47, 7
    dd 0x81171517    ; 000d8: s_add_co_i32 s23, s23, s21
    dd 0x7e860500    ; 000dc: v_readfirstlane_b32 s67, v0
    dd 0xbf068018    ; 000e0: s_cmp_eq_u32 s24, 0
    dd 0x96161614    ; 000e4: s_mul_i32 s22, s20, s22
    dd 0x98151775    ; 000e8: s_cselect_b32 s21, ttmp9, s23
    dd 0xbf0a8232    ; 000ec: s_cmp_lt_u32 s50, 2
    dd 0xbfa20015    ; 000f0: s_cbranch_scc1 21
    dd 0xbe976516    ; 000f4: s_cvt_f32_u32 s23, s22
    dd 0x81981680    ; 000f8: s_sub_co_i32 s24, 0, s22
    dd 0xd6840017, 0x02010017    ; 000fc: v_s_rcp_f32 s23, s23
    dd 0xa217ff17, 0x4f7ffffe    ; 00104: s_mul_f32 s23, s23, 0x4f7ffffe
    dd 0xbe976717    ; 0010c: s_cvt_u32_f32 s23, s23
    dd 0x96181718    ; 00110: s_mul_i32 s24, s24, s23
    dd 0x96981817    ; 00114: s_mul_hi_u32 s24, s23, s24
    dd 0x81171817    ; 00118: s_add_co_i32 s23, s23, s24
    dd 0x96971715    ; 0011c: s_mul_hi_u32 s23, s21, s23
    dd 0x96181617    ; 00120: s_mul_i32 s24, s23, s22
    dd 0x81198117    ; 00124: s_add_co_i32 s25, s23, 1
    dd 0x81981815    ; 00128: s_sub_co_i32 s24, s21, s24
    dd 0x819a1618    ; 0012c: s_sub_co_i32 s26, s24, s22
    dd 0xbf091618    ; 00130: s_cmp_ge_u32 s24, s22
    dd 0x98171719    ; 00134: s_cselect_b32 s23, s25, s23
    dd 0x9818181a    ; 00138: s_cselect_b32 s24, s26, s24
    dd 0x81198117    ; 0013c: s_add_co_i32 s25, s23, 1
    dd 0xbf091618    ; 00140: s_cmp_ge_u32 s24, s22
    dd 0x983e1719    ; 00144: s_cselect_b32 s62, s25, s23
    dd 0xbe976514    ; 00148: s_cvt_f32_u32 s23, s20
    dd 0x81981480    ; 0014c: s_sub_co_i32 s24, 0, s20
    dd 0x9616163e    ; 00150: s_mul_i32 s22, s62, s22
    dd 0x81951615    ; 00154: s_sub_co_i32 s21, s21, s22
    dd 0xd6840017, 0x02010017    ; 00158: v_s_rcp_f32 s23, s23
    dd 0xa217ff17, 0x4f7ffffe    ; 00160: s_mul_f32 s23, s23, 0x4f7ffffe
    dd 0xbe976717    ; 00168: s_cvt_u32_f32 s23, s23
    dd 0x96181718    ; 0016c: s_mul_i32 s24, s24, s23
    dd 0x96981817    ; 00170: s_mul_hi_u32 s24, s23, s24
    dd 0x81171817    ; 00174: s_add_co_i32 s23, s23, s24
    dd 0x85188543    ; 00178: s_lshr_b32 s24, s67, 5
    dd 0x96961715    ; 0017c: s_mul_hi_u32 s22, s21, s23
    dd 0x96171416    ; 00180: s_mul_i32 s23, s22, s20
    dd 0x81198116    ; 00184: s_add_co_i32 s25, s22, 1
    dd 0x81971715    ; 00188: s_sub_co_i32 s23, s21, s23
    dd 0x819a1417    ; 0018c: s_sub_co_i32 s26, s23, s20
    dd 0xbf091417    ; 00190: s_cmp_ge_u32 s23, s20
    dd 0x98161619    ; 00194: s_cselect_b32 s22, s25, s22
    dd 0x9817171a    ; 00198: s_cselect_b32 s23, s26, s23
    dd 0x81198116    ; 0019c: s_add_co_i32 s25, s22, 1
    dd 0xbf091417    ; 001a0: s_cmp_ge_u32 s23, s20
    dd 0x98161619    ; 001a4: s_cselect_b32 s22, s25, s22
    dd 0x96141416    ; 001a8: s_mul_i32 s20, s22, s20
    dd 0x84228516    ; 001ac: s_lshl_b32 s34, s22, 5
    dd 0x81941415    ; 001b0: s_sub_co_i32 s20, s21, s20
    dd 0x84328714    ; 001b4: s_lshl_b32 s50, s20, 7
    dd 0xbf06803f    ; 001b8: s_cmp_eq_u32 s63, 0
    dd 0x98193f30    ; 001bc: s_cselect_b32 s25, s48, s63
    dd 0x8a94222e    ; 001c0: s_max_u32 s20, s46, s34
    dd 0x85498530    ; 001c4: s_lshr_b32 s73, s48, 5
    dd 0x81a12214    ; 001c8: s_sub_co_i32 s33, s20, s34
    dd 0xbf068018    ; 001cc: s_cmp_eq_u32 s24, 0
    dd 0xbebf0080    ; 001d0: s_mov_b32 s63, 0
    dd 0x984180c1    ; 001d4: s_cselect_b32 s65, -1, 0
    dd 0xbf08222e    ; 001d8: s_cmp_gt_u32 s46, s34
    dd 0xbe940081    ; 001dc: s_mov_b32 s20, 1
    dd 0x984280c1    ; 001e0: s_cselect_b32 s66, -1, 0
    dd 0x8b154241    ; 001e4: s_and_b32 s21, s65, s66
    dd 0x8b157e15    ; 001e8: s_and_b32 s21, s21, exec_lo
    dd 0xbfa1001c    ; 001ec: s_cbranch_scc0 28
    dd 0xbea3003f    ; 001f0: s_mov_b32 s35, s63
    dd 0x851a8519    ; 001f4: s_lshr_b32 s26, s25, 5
    dd 0xbe9b003f    ; 001f8: s_mov_b32 s27, s63
    dd 0xaa9c3e36    ; 001fc: s_mul_u64 s[28:29], s[54:55], s[62:63]
    dd 0xaa96221a    ; 00200: s_mul_u64 s[22:23], s[26:27], s[34:35]
    dd 0xbe9500ff, 0x0003c600    ; 00204: s_mov_b32 s21, 0x3c600
    dd 0xa9962616    ; 0020c: s_add_nc_u64 s[22:23], s[22:23], s[38:39]
    dd 0x84459049    ; 00210: s_lshl_b32 s69, s73, 16
    dd 0xa9961c16    ; 00214: s_add_nc_u64 s[22:23], s[22:23], s[28:29]
    dd 0x84469021    ; 00218: s_lshl_b32 s70, s33, 16
    dd 0x8b17ff17, 0x01ffffff    ; 0021c: s_and_b32 s23, s23, 0x1ffffff
    dd 0xbeca00ff, 0x00010000    ; 00224: s_mov_b32 s74, 0x10000
    dd 0xbec800a0    ; 0022c: s_mov_b32 s72, 32
    dd 0xbe97129f    ; 00230: s_bitset1_b32 s23, 31
    dd 0xbec704c0    ; 00234: s_brev_b32 s71, 64
    dd 0xbec400ff, 0x00200000    ; 00238: s_mov_b32 s68, 0x200000
    dd 0xbec9001a    ; 00240: s_mov_b32 s73, s26
    dd 0xbecb003f    ; 00244: s_mov_b32 s75, s63
    dd 0x7e000000    ; 00248: v_nop
    dd 0xd0710001, 0x7c000000, 0x7c7c4414    ; 0024c: tensor_load_to_lds s[20:23], s[68:75]
    dd 0x7e000000    ; 00258: v_nop
    dd 0xbfa00020    ; 0025c: s_branch 32
    dd 0xbf078218    ; 00260: s_cmp_lg_u32 s24, 2
    dd 0xbfa2001e    ; 00264: s_cbranch_scc1 30
    dd 0xbecb0080    ; 00268: s_mov_b32 s75, 0
    dd 0x85148532    ; 0026c: s_lshr_b32 s20, s50, 5
    dd 0xbe95004b    ; 00270: s_mov_b32 s21, s75
    dd 0xbe960049    ; 00274: s_mov_b32 s22, s73
    dd 0xbe97004b    ; 00278: s_mov_b32 s23, s75
    dd 0x84459049    ; 0027c: s_lshl_b32 s69, s73, 16
    dd 0xaa941614    ; 00280: s_mul_u64 s[20:21], s[20:21], s[22:23]
    dd 0xaa963e3a    ; 00284: s_mul_u64 s[22:23], s[58:59], s[62:63]
    dd 0xbeca00ff, 0x00010000    ; 00288: s_mov_b32 s74, 0x10000
    dd 0xa9941416    ; 00290: s_add_nc_u64 s[20:21], s[22:23], s[20:21]
    dd 0xbec80084    ; 00294: s_mov_b32 s72, 4
    dd 0xa9962a14    ; 00298: s_add_nc_u64 s[22:23], s[20:21], s[42:43]
    dd 0xbec704c0    ; 0029c: s_brev_b32 s71, 64
    dd 0x8b14ff17, 0x01ffffff    ; 002a0: s_and_b32 s20, s23, 0x1ffffff
    dd 0xbec600ff, 0x00040000    ; 002a8: s_mov_b32 s70, 0x40000
    dd 0xbec400ff, 0x00200000    ; 002b0: s_mov_b32 s68, 0x200000
    dd 0x8c17ff14, 0x80000000    ; 002b8: s_or_b32 s23, s20, 0x80000000
    dd 0xbe9500ff, 0x00040600    ; 002c0: s_mov_b32 s21, 0x40600
    dd 0xbe940081    ; 002c8: s_mov_b32 s20, 1
    dd 0x7e000000    ; 002cc: v_nop
    dd 0xd0710001, 0x7c400000, 0x7c7c4414    ; 002d0: tensor_load_to_lds s[20:23], s[68:75] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 002dc: v_nop
    dd 0x8b188118    ; 002e0: s_and_b32 s24, s24, 1
    dd 0xbe9b0080    ; 002e4: s_mov_b32 s27, 0
    dd 0x84238418    ; 002e8: s_lshl_b32 s35, s24, 4
    dd 0xbe940019    ; 002ec: s_mov_b32 s20, s25
    dd 0x8c1a2322    ; 002f0: s_or_b32 s26, s34, s35
    dd 0xbe95001b    ; 002f4: s_mov_b32 s21, s27
    dd 0x841c8218    ; 002f8: s_lshl_b32 s28, s24, 2
    dd 0xaa941a14    ; 002fc: s_mul_u64 s[20:21], s[20:21], s[26:27]
    dd 0x851a8432    ; 00300: s_lshr_b32 s26, s50, 4
    dd 0x84498430    ; 00304: s_lshl_b32 s73, s48, 4
    dd 0x8c1a1c1a    ; 00308: s_or_b32 s26, s26, s28
    dd 0xaa963e34    ; 0030c: s_mul_u64 s[22:23], s[52:53], s[62:63]
    dd 0xbe9c0049    ; 00310: s_mov_b32 s28, s73
    dd 0xbe9d001b    ; 00314: s_mov_b32 s29, s27
    dd 0xa9942414    ; 00318: s_add_nc_u64 s[20:21], s[20:21], s[36:37]
    dd 0xbf0ac043    ; 0031c: s_cmp_lt_u32 s67, 64
    dd 0xaa9c1c1a    ; 00320: s_mul_u64 s[28:29], s[26:27], s[28:29]
    dd 0xa9b41614    ; 00324: s_add_nc_u64 s[52:53], s[20:21], s[22:23]
    dd 0xaa943e38    ; 00328: s_mul_u64 s[20:21], s[56:57], s[62:63]
    dd 0x983880c1    ; 0032c: s_cselect_b32 s56, -1, 0
    dd 0xbf0aff43, 0x00000080    ; 00330: s_cmp_lt_u32 s67, 0x80
    dd 0xa996281c    ; 00338: s_add_nc_u64 s[22:23], s[28:29], s[40:41]
    dd 0x983980c1    ; 0033c: s_cselect_b32 s57, -1, 0
    dd 0x841d8f18    ; 00340: s_lshl_b32 s29, s24, 15
    dd 0xbf082321    ; 00344: s_cmp_gt_u32 s33, s35
    dd 0xa9b61416    ; 00348: s_add_nc_u64 s[54:55], s[22:23], s[20:21]
    dd 0x9629ff18, 0x00002100    ; 0034c: s_mul_i32 s41, s24, 0x2100
    dd 0x983a80c1    ; 00354: s_cselect_b32 s58, -1, 0
    dd 0x81942321    ; 00358: s_sub_co_i32 s20, s33, s35
    dd 0xbe9504c0    ; 0035c: s_brev_b32 s21, 64
    dd 0x8c25ff29, 0x00030000    ; 00360: s_or_b32 s37, s41, 0x30000
    dd 0x84169014    ; 00368: s_lshl_b32 s22, s20, 16
    dd 0xbe980090    ; 0036c: s_mov_b32 s24, 16
    dd 0xbf08bf43    ; 00370: s_cmp_gt_u32 s67, 63
    dd 0xbe9a00ff, 0x00010000    ; 00374: s_mov_b32 s26, 0x10000
    dd 0xbe9400ff, 0x07b00000    ; 0037c: s_mov_b32 s20, 0x7b00000
    dd 0xbe970015    ; 00384: s_mov_b32 s23, s21
    dd 0xbfa2000f    ; 00388: s_cbranch_scc1 15
    dd 0x8b1c7e3a    ; 0038c: s_and_b32 s28, s58, exec_lo
    dd 0xbfa10024    ; 00390: s_cbranch_scc0 36
    dd 0x8b1cff35, 0x01ffffff    ; 00394: s_and_b32 s28, s53, 0x1ffffff
    dd 0xbea40081    ; 0039c: s_mov_b32 s36, 1
    dd 0x8c27ff1c, 0x80000000    ; 003a0: s_or_b32 s39, s28, 0x80000000
    dd 0xbea60034    ; 003a8: s_mov_b32 s38, s52
    dd 0x7e000000    ; 003ac: v_nop
    dd 0xbfcb000a    ; 003b0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1424    ; 003b4: tensor_load_to_lds s[36:39], s[20:27]
    dd 0x7e000000    ; 003c0: v_nop
    dd 0xbfa00017    ; 003c4: s_branch 23
    dd 0x8b1c7e39    ; 003c8: s_and_b32 s28, s57, exec_lo
    dd 0xbfa10015    ; 003cc: s_cbranch_scc0 21
    dd 0x8b1eff37, 0x01ffffff    ; 003d0: s_and_b32 s30, s55, 0x1ffffff
    dd 0xbec50484    ; 003d8: s_brev_b32 s69, 4
    dd 0xbe9c0081    ; 003dc: s_mov_b32 s28, 1
    dd 0x8c1fff1e, 0x80000000    ; 003e0: s_or_b32 s31, s30, 0x80000000
    dd 0xbe9e0036    ; 003e8: s_mov_b32 s30, s54
    dd 0xbecb0080    ; 003ec: s_mov_b32 s75, 0
    dd 0xbeca00ff, 0x00010000    ; 003f0: s_mov_b32 s74, 0x10000
    dd 0xbec80084    ; 003f8: s_mov_b32 s72, 4
    dd 0xbec600ff, 0x00040000    ; 003fc: s_mov_b32 s70, 0x40000
    dd 0xbec400ff, 0x00200000    ; 00404: s_mov_b32 s68, 0x200000
    dd 0xbec70045    ; 0040c: s_mov_b32 s71, s69
    dd 0xbfcb000a    ; 00410: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c441c    ; 00414: tensor_load_to_lds s[28:31], s[68:75] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 00420: v_nop
    dd 0x8b6a387e    ; 00424: s_and_b32 vcc_lo, exec_lo, s56
    dd 0xbfa30012    ; 00428: s_cbranch_vccz 18
    dd 0xbea80081    ; 0042c: s_mov_b32 s40, 1
    dd 0x8b1c7e3a    ; 00430: s_and_b32 s28, s58, exec_lo
    dd 0xbfa10029    ; 00434: s_cbranch_scc0 41
    dd 0xa9aaff34, 0x00000200    ; 00438: s_add_nc_u64 s[42:43], s[52:53], 0x200
    dd 0x8129ff29, 0x00034200    ; 00440: s_add_co_i32 s41, s41, 0x34200
    dd 0x8b1cff2b, 0x01ffffff    ; 00448: s_and_b32 s28, s43, 0x1ffffff
    dd 0x8c2bff1c, 0x80000000    ; 00450: s_or_b32 s43, s28, 0x80000000
    dd 0x7e000000    ; 00458: v_nop
    dd 0xbfcb000a    ; 0045c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1428    ; 00460: tensor_load_to_lds s[40:43], s[20:27]
    dd 0x7e000000    ; 0046c: v_nop
    dd 0xbfa0001a    ; 00470: s_branch 26
    dd 0xbea80081    ; 00474: s_mov_b32 s40, 1
    dd 0x8b1c7e39    ; 00478: s_and_b32 s28, s57, exec_lo
    dd 0xbfa10017    ; 0047c: s_cbranch_scc0 23
    dd 0xa9aaff36, 0x00002000    ; 00480: s_add_nc_u64 s[42:43], s[54:55], 0x2000
    dd 0xbec50484    ; 00488: s_brev_b32 s69, 4
    dd 0x8b1cff2b, 0x01ffffff    ; 0048c: s_and_b32 s28, s43, 0x1ffffff
    dd 0xbeca00ff, 0x00010000    ; 00494: s_mov_b32 s74, 0x10000
    dd 0x8c29ff1d, 0x00010000    ; 0049c: s_or_b32 s41, s29, 0x10000
    dd 0x8c2bff1c, 0x80000000    ; 004a4: s_or_b32 s43, s28, 0x80000000
    dd 0xbecb0080    ; 004ac: s_mov_b32 s75, 0
    dd 0xbec80084    ; 004b0: s_mov_b32 s72, 4
    dd 0xbec600ff, 0x00040000    ; 004b4: s_mov_b32 s70, 0x40000
    dd 0xbec400ff, 0x00200000    ; 004bc: s_mov_b32 s68, 0x200000
    dd 0xbec70045    ; 004c4: s_mov_b32 s71, s69
    dd 0xbfcb000a    ; 004c8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c4428    ; 004cc: tensor_load_to_lds s[40:43], s[68:75] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 004d8: v_nop
    dd 0xcf212080, 0x0000009f, 0x6740005a    ; 004dc: v_dual_mov_b32 v90, 0 :: v_dual_bitop2_b32 v103, 31, v0 bitop3:0x40
    dd 0x36c6008f    ; 004e8: v_and_b32_e32 v99, 15, v0
    dd 0xcf212080, 0x00000090, 0x6640005b    ; 004ec: v_dual_mov_b32 v91, 0 :: v_dual_bitop2_b32 v102, 16, v0 bitop3:0x40
    dd 0xcf448084, 0x00670080, 0x5c000064    ; 004f8: v_dual_lshlrev_b32 v100, 4, v103 :: v_dual_mov_b32 v92, 0
    dd 0x38cac623    ; 00504: v_or_b32_e32 v101, s35, v99
    dd 0x851c8643    ; 00508: s_lshr_b32 s28, s67, 6
    dd 0xca100080, 0x5e5e0080    ; 0050c: v_dual_mov_b32 v94, 0 :: v_dual_mov_b32 v95, 0
    dd 0xd6560068, 0x05911e1c    ; 00514: v_lshl_or_b32 v104, s28, 15, v100
    dd 0xd60b0001, 0x0599ff65, 0x00000210    ; 0051c: v_mad_u32_u24 v1, v101, 0x210, v102
    dd 0xd6460069, 0x03fd1365, 0x0003c600    ; 00528: v_lshl_add_u32 v105, v101, 9, 0x3c600
    dd 0xca100080, 0x60600080    ; 00534: v_dual_mov_b32 v96, 0 :: v_dual_mov_b32 v97, 0
    dd 0xbe9e00ff, 0x00030000    ; 0053c: s_mov_b32 s30, 0x30000
    dd 0xcf212080, 0x0000001e, 0x6a54015d    ; 00544: v_dual_mov_b32 v93, 0 :: v_dual_bitop2_b32 v106, s30, v1 bitop3:0x54
    dd 0xca100080, 0x52520080    ; 00550: v_dual_mov_b32 v82, 0 :: v_dual_mov_b32 v83, 0
    dd 0xca100080, 0x54540080    ; 00558: v_dual_mov_b32 v84, 0 :: v_dual_mov_b32 v85, 0
    dd 0xca100080, 0x56560080    ; 00560: v_dual_mov_b32 v86, 0 :: v_dual_mov_b32 v87, 0
    dd 0xca100080, 0x58580080    ; 00568: v_dual_mov_b32 v88, 0 :: v_dual_mov_b32 v89, 0
    dd 0xca100080, 0x4a4a0080    ; 00570: v_dual_mov_b32 v74, 0 :: v_dual_mov_b32 v75, 0
    dd 0xca100080, 0x4c4c0080    ; 00578: v_dual_mov_b32 v76, 0 :: v_dual_mov_b32 v77, 0
    dd 0xca100080, 0x4e4e0080    ; 00580: v_dual_mov_b32 v78, 0 :: v_dual_mov_b32 v79, 0
    dd 0xca100080, 0x50500080    ; 00588: v_dual_mov_b32 v80, 0 :: v_dual_mov_b32 v81, 0
    dd 0xca100080, 0x42420080    ; 00590: v_dual_mov_b32 v66, 0 :: v_dual_mov_b32 v67, 0
    dd 0xca100080, 0x44440080    ; 00598: v_dual_mov_b32 v68, 0 :: v_dual_mov_b32 v69, 0
    dd 0xca100080, 0x46460080    ; 005a0: v_dual_mov_b32 v70, 0 :: v_dual_mov_b32 v71, 0
    dd 0xca100080, 0x48480080    ; 005a8: v_dual_mov_b32 v72, 0 :: v_dual_mov_b32 v73, 0
    dd 0x85248930    ; 005b0: s_lshr_b32 s36, s48, 9
    dd 0xbfcb0001    ; 005b4: s_wait_tensorcnt 0x1
    dd 0x84308a1c    ; 005b8: s_lshl_b32 s48, s28, 10
    dd 0xbec80084    ; 005bc: s_mov_b32 s72, 4
    dd 0x8130ff30, 0x00040600    ; 005c0: s_add_co_i32 s48, s48, 0x40600
    dd 0xbea90082    ; 005c8: s_mov_b32 s41, 2
    dd 0xbe9f0080    ; 005cc: s_mov_b32 s31, 0
    dd 0xbeca00ff, 0x00010000    ; 005d0: s_mov_b32 s74, 0x10000
    dd 0xbec600ff, 0x00040000    ; 005d8: s_mov_b32 s70, 0x40000
    dd 0xbec50484    ; 005e0: s_brev_b32 s69, 4
    dd 0xbec400ff, 0x00200000    ; 005e4: s_mov_b32 s68, 0x200000
    dd 0xbebb0080    ; 005ec: s_mov_b32 s59, 0
    dd 0xbec30080    ; 005f0: s_mov_b32 s67, 0
    dd 0xbe804ec1    ; 005f4: s_barrier_signal -1
    dd 0xbfa0000c    ; 005f8: s_branch 12
    dd 0xbfcb0000    ; 005fc: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 00600: s_barrier_signal -1
    dd 0xcc350000, 0x02020362, 0xcc330042, 0x050a0522    ; 00604: v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[34:49], v[2:17], v[66:73], v98, v1
    dd 0x811e8143    ; 00614: s_add_co_i32 s30, s67, 1
    dd 0xbea90043    ; 00618: s_mov_b32 s41, s67
    dd 0xbf07831e    ; 0061c: s_cmp_lg_u32 s30, 3
    dd 0x9843801e    ; 00620: s_cselect_b32 s67, s30, 0
    dd 0xbf06243b    ; 00624: s_cmp_eq_u32 s59, s36
    dd 0xbfa2014e    ; 00628: s_cbranch_scc1 334
    dd 0x8126823b    ; 0062c: s_add_co_i32 s38, s59, 2
    dd 0xbf94ffff    ; 00630: s_barrier_wait 0xffff
    dd 0xbf092426    ; 00634: s_cmp_ge_u32 s38, s36
    dd 0xbfa20025    ; 00638: s_cbranch_scc1 37
    dd 0x8b1e387e    ; 0063c: s_and_b32 s30, exec_lo, s56
    dd 0xbfa10011    ; 00640: s_cbranch_scc0 17
    dd 0x8b1e7e3a    ; 00644: s_and_b32 s30, s58, exec_lo
    dd 0xbfa10021    ; 00648: s_cbranch_scc0 33
    dd 0x841e8926    ; 0064c: s_lshl_b32 s30, s38, 9
    dd 0xa9aa1e34    ; 00650: s_add_nc_u64 s[42:43], s[52:53], s[30:31]
    dd 0x961eff29, 0x00004200    ; 00654: s_mul_i32 s30, s41, 0x4200
    dd 0x8b27ff2b, 0x01ffffff    ; 0065c: s_and_b32 s39, s43, 0x1ffffff
    dd 0x8129251e    ; 00664: s_add_co_i32 s41, s30, s37
    dd 0x8c2bff27, 0x80000000    ; 00668: s_or_b32 s43, s39, 0x80000000
    dd 0xbfcb000a    ; 00670: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1428    ; 00674: tensor_load_to_lds s[40:43], s[20:27]
    dd 0x7e000000    ; 00680: v_nop
    dd 0xbfa00012    ; 00684: s_branch 18
    dd 0x8b1e7e39    ; 00688: s_and_b32 s30, s57, exec_lo
    dd 0xbfa10010    ; 0068c: s_cbranch_scc0 16
    dd 0xbea7001f    ; 00690: s_mov_b32 s39, s31
    dd 0x841e9029    ; 00694: s_lshl_b32 s30, s41, 16
    dd 0x84aa8d26    ; 00698: s_lshl_b64 s[42:43], s[38:39], 13
    dd 0xbec70045    ; 0069c: s_mov_b32 s71, s69
    dd 0xa9aa2a36    ; 006a0: s_add_nc_u64 s[42:43], s[54:55], s[42:43]
    dd 0x8c291d1e    ; 006a4: s_or_b32 s41, s30, s29
    dd 0x8b27ff2b, 0x01ffffff    ; 006a8: s_and_b32 s39, s43, 0x1ffffff
    dd 0xbecb001f    ; 006b0: s_mov_b32 s75, s31
    dd 0x8c2bff27, 0x80000000    ; 006b4: s_or_b32 s43, s39, 0x80000000
    dd 0xbfcb000a    ; 006bc: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c4428    ; 006c0: tensor_load_to_lds s[40:43], s[68:75] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 006cc: v_nop
    dd 0x841e843b    ; 006d0: s_lshl_b32 s30, s59, 4
    dd 0xd6560070, 0x05a12043    ; 006d4: v_lshl_or_b32 v112, s67, 16, v104
    dd 0x81271e30    ; 006dc: s_add_co_i32 s39, s48, s30
    dd 0xd6350071, 0x05a9fe43, 0x00004200    ; 006e0: v_mad_u32 v113, s67, 0x4200, v106
    dd 0xca200027, 0x6f6ed21e    ; 006ec: v_dual_mov_b32 v111, s39 :: v_dual_add_nc_u32 v110, s30, v105
    dd 0x813b813b    ; 006f4: s_add_co_i32 s59, s59, 1
    dd 0xd8d80000, 0x6200006e    ; 006f8: ds_load_b32 v98, v110
    dd 0xdbfc0000, 0x02000070    ; 00700: ds_load_b128 v[2:5], v112
    dd 0xdbfc0200, 0x06000070    ; 00708: ds_load_b128 v[6:9], v112 offset:512
    dd 0xdbfc0400, 0x0a000070    ; 00710: ds_load_b128 v[10:13], v112 offset:1024
    dd 0xdbfc0600, 0x0e000070    ; 00718: ds_load_b128 v[14:17], v112 offset:1536
    dd 0xdbfc0000, 0x12000071    ; 00720: ds_load_b128 v[18:21], v113
    dd 0xdbfc0020, 0x16000071    ; 00728: ds_load_b128 v[22:25], v113 offset:32
    dd 0xdbfc0040, 0x1a000071    ; 00730: ds_load_b128 v[26:29], v113 offset:64
    dd 0xdbfc0060, 0x1e000071    ; 00738: ds_load_b128 v[30:33], v113 offset:96
    dd 0xd8d80000, 0x0100006f    ; 00740: ds_load_b32 v1, v111
    dd 0xbfc60000    ; 00748: s_wait_dscnt 0x0
    dd 0xd8d80000, 0x6b00006f    ; 0074c: ds_load_b32 v107, v111
    dd 0xdbfc2600, 0x2e000070    ; 00754: ds_load_b128 v[46:49], v112 offset:9728
    dd 0xdbfc2400, 0x2a000070    ; 0075c: ds_load_b128 v[42:45], v112 offset:9216
    dd 0xdbfc2200, 0x26000070    ; 00764: ds_load_b128 v[38:41], v112 offset:8704
    dd 0xdbfc2000, 0x22000070    ; 0076c: ds_load_b128 v[34:37], v112 offset:8192
    dd 0xbf09243b    ; 00774: s_cmp_ge_u32 s59, s36
    dd 0xbfc60004    ; 00778: s_wait_dscnt 0x4
    dd 0xd8d80200, 0x6c00006f    ; 0077c: ds_load_b32 v108, v111 offset:512
    dd 0xcc350000, 0x0202c501, 0xcc33005a, 0x056a2502    ; 00784: v_wmma_scale_f32_16x16x128_f8f6f4 v[90:97], v[2:17], v[18:33], v[90:97], v1, v98
    dd 0xdbfc4600, 0x3e000070    ; 00794: ds_load_b128 v[62:65], v112 offset:17920
    dd 0xdbfc4400, 0x3a000070    ; 0079c: ds_load_b128 v[58:61], v112 offset:17408
    dd 0xdbfc4200, 0x36000070    ; 007a4: ds_load_b128 v[54:57], v112 offset:16896
    dd 0xdbfc4000, 0x32000070    ; 007ac: ds_load_b128 v[50:53], v112 offset:16384
    dd 0xbfc60004    ; 007b4: s_wait_dscnt 0x4
    dd 0xd8d80200, 0x0100006f    ; 007b8: ds_load_b32 v1, v111 offset:512
    dd 0xcc350000, 0x0202c56b, 0xcc330052, 0x054a2522    ; 007c0: v_wmma_scale_f32_16x16x128_f8f6f4 v[82:89], v[34:49], v[18:33], v[82:89], v107, v98
    dd 0xdbfc6600, 0x2e000070    ; 007d0: ds_load_b128 v[46:49], v112 offset:26112
    dd 0xdbfc6400, 0x2a000070    ; 007d8: ds_load_b128 v[42:45], v112 offset:25600
    dd 0xdbfc6200, 0x26000070    ; 007e0: ds_load_b128 v[38:41], v112 offset:25088
    dd 0xdbfc6000, 0x22000070    ; 007e8: ds_load_b128 v[34:37], v112 offset:24576
    dd 0xbfc60004    ; 007f0: s_wait_dscnt 0x4
    dd 0xd8d80004, 0x6b00006f    ; 007f4: ds_load_b32 v107, v111 offset:4
    dd 0xd8d80004, 0x6d00006e    ; 007fc: ds_load_b32 v109, v110 offset:4
    dd 0xcc350000, 0x0202c56c, 0xcc33004a, 0x052a2532    ; 00804: v_wmma_scale_f32_16x16x128_f8f6f4 v[74:81], v[50:65], v[18:33], v[74:81], v108, v98
    dd 0xdbfc0e00, 0x3e000070    ; 00814: ds_load_b128 v[62:65], v112 offset:3584
    dd 0xdbfc0c00, 0x3a000070    ; 0081c: ds_load_b128 v[58:61], v112 offset:3072
    dd 0xdbfc0a00, 0x36000070    ; 00824: ds_load_b128 v[54:57], v112 offset:2560
    dd 0xdbfc0800, 0x32000070    ; 0082c: ds_load_b128 v[50:53], v112 offset:2048
    dd 0xdbfc00e0, 0x0e000071    ; 00834: ds_load_b128 v[14:17], v113 offset:224
    dd 0xdbfc00c0, 0x0a000071    ; 0083c: ds_load_b128 v[10:13], v113 offset:192
    dd 0xdbfc0080, 0x02000071    ; 00844: ds_load_b128 v[2:5], v113 offset:128
    dd 0xdbfc00a0, 0x06000071    ; 0084c: ds_load_b128 v[6:9], v113 offset:160
    dd 0xbfc60009    ; 00854: s_wait_dscnt 0x9
    dd 0xcc350000, 0x0202c501, 0xcc330042, 0x050a2522    ; 00858: v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[34:49], v[18:33], v[66:73], v1, v98
    dd 0xdbfc2e00, 0x2e000070    ; 00868: ds_load_b128 v[46:49], v112 offset:11776
    dd 0xdbfc2c00, 0x2a000070    ; 00870: ds_load_b128 v[42:45], v112 offset:11264
    dd 0xdbfc2a00, 0x26000070    ; 00878: ds_load_b128 v[38:41], v112 offset:10752
    dd 0xdbfc2800, 0x22000070    ; 00880: ds_load_b128 v[34:37], v112 offset:10240
    dd 0xd8d80004, 0x6c00006f    ; 00888: ds_load_b32 v108, v111 offset:4
    dd 0xbfc60000    ; 00890: s_wait_dscnt 0x0
    dd 0xd8d80204, 0x0100006f    ; 00894: ds_load_b32 v1, v111 offset:516
    dd 0xdbfc4e00, 0x1e000070    ; 0089c: ds_load_b128 v[30:33], v112 offset:19968
    dd 0xdbfc4c00, 0x1a000070    ; 008a4: ds_load_b128 v[26:29], v112 offset:19456
    dd 0xdbfc4a00, 0x16000070    ; 008ac: ds_load_b128 v[22:25], v112 offset:18944
    dd 0xdbfc4800, 0x12000070    ; 008b4: ds_load_b128 v[18:21], v112 offset:18432
    dd 0xbfc60004    ; 008bc: s_wait_dscnt 0x4
    dd 0xd8d80204, 0x6200006f    ; 008c0: ds_load_b32 v98, v111 offset:516
    dd 0xcc350000, 0x0202db6b, 0xcc33005a, 0x056a0532    ; 008c8: v_wmma_scale_f32_16x16x128_f8f6f4 v[90:97], v[50:65], v[2:17], v[90:97], v107, v109
    dd 0xcc350000, 0x0202db6c, 0xcc330052, 0x054a0522    ; 008d8: v_wmma_scale_f32_16x16x128_f8f6f4 v[82:89], v[34:49], v[2:17], v[82:89], v108, v109
    dd 0xdbfc6e00, 0x2e000070    ; 008e8: ds_load_b128 v[46:49], v112 offset:28160
    dd 0xdbfc6c00, 0x2a000070    ; 008f0: ds_load_b128 v[42:45], v112 offset:27648
    dd 0xdbfc6a00, 0x26000070    ; 008f8: ds_load_b128 v[38:41], v112 offset:27136
    dd 0xdbfc6800, 0x22000070    ; 00900: ds_load_b128 v[34:37], v112 offset:26624
    dd 0xbfc60004    ; 00908: s_wait_dscnt 0x4
    dd 0xd8d80008, 0x6b00006f    ; 0090c: ds_load_b32 v107, v111 offset:8
    dd 0xd8d80008, 0x6c00006e    ; 00914: ds_load_b32 v108, v110 offset:8
    dd 0xcc350000, 0x0202db01, 0xcc33004a, 0x052a0512    ; 0091c: v_wmma_scale_f32_16x16x128_f8f6f4 v[74:81], v[18:33], v[2:17], v[74:81], v1, v109
    dd 0xdbfc1600, 0x3e000070    ; 0092c: ds_load_b128 v[62:65], v112 offset:5632
    dd 0xdbfc1400, 0x3a000070    ; 00934: ds_load_b128 v[58:61], v112 offset:5120
    dd 0xdbfc1200, 0x36000070    ; 0093c: ds_load_b128 v[54:57], v112 offset:4608
    dd 0xdbfc1000, 0x32000070    ; 00944: ds_load_b128 v[50:53], v112 offset:4096
    dd 0xdbfc0160, 0x1e000071    ; 0094c: ds_load_b128 v[30:33], v113 offset:352
    dd 0xdbfc0140, 0x1a000071    ; 00954: ds_load_b128 v[26:29], v113 offset:320
    dd 0xdbfc0100, 0x12000071    ; 0095c: ds_load_b128 v[18:21], v113 offset:256
    dd 0xdbfc0120, 0x16000071    ; 00964: ds_load_b128 v[22:25], v113 offset:288
    dd 0xbfc60009    ; 0096c: s_wait_dscnt 0x9
    dd 0xd8d80008, 0x0100006f    ; 00970: ds_load_b32 v1, v111 offset:8
    dd 0xcc350000, 0x0202db62, 0xcc330042, 0x050a0522    ; 00978: v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[34:49], v[2:17], v[66:73], v98, v109
    dd 0xdbfc3600, 0x2e000070    ; 00988: ds_load_b128 v[46:49], v112 offset:13824
    dd 0xdbfc3400, 0x2a000070    ; 00990: ds_load_b128 v[42:45], v112 offset:13312
    dd 0xdbfc3200, 0x26000070    ; 00998: ds_load_b128 v[38:41], v112 offset:12800
    dd 0xdbfc3000, 0x22000070    ; 009a0: ds_load_b128 v[34:37], v112 offset:12288
    dd 0xbfc60004    ; 009a8: s_wait_dscnt 0x4
    dd 0xdbfc5600, 0x0e000070    ; 009ac: ds_load_b128 v[14:17], v112 offset:22016
    dd 0xdbfc5400, 0x0a000070    ; 009b4: ds_load_b128 v[10:13], v112 offset:21504
    dd 0xdbfc5200, 0x06000070    ; 009bc: ds_load_b128 v[6:9], v112 offset:20992
    dd 0xdbfc5000, 0x02000070    ; 009c4: ds_load_b128 v[2:5], v112 offset:20480
    dd 0xd8d80208, 0x6200006f    ; 009cc: ds_load_b32 v98, v111 offset:520
    dd 0xbfc60000    ; 009d4: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202d96b, 0xcc33005a, 0x056a2532    ; 009d8: v_wmma_scale_f32_16x16x128_f8f6f4 v[90:97], v[50:65], v[18:33], v[90:97], v107, v108
    dd 0xd8d80208, 0x6b00006f    ; 009e8: ds_load_b32 v107, v111 offset:520
    dd 0xcc350000, 0x0202d901, 0xcc330052, 0x054a2522    ; 009f0: v_wmma_scale_f32_16x16x128_f8f6f4 v[82:89], v[34:49], v[18:33], v[82:89], v1, v108
    dd 0xdbfc7600, 0x2e000070    ; 00a00: ds_load_b128 v[46:49], v112 offset:30208
    dd 0xdbfc7400, 0x2a000070    ; 00a08: ds_load_b128 v[42:45], v112 offset:29696
    dd 0xdbfc7200, 0x26000070    ; 00a10: ds_load_b128 v[38:41], v112 offset:29184
    dd 0xdbfc7000, 0x22000070    ; 00a18: ds_load_b128 v[34:37], v112 offset:28672
    dd 0xbfc60004    ; 00a20: s_wait_dscnt 0x4
    dd 0xd8d8000c, 0x6d00006f    ; 00a24: ds_load_b32 v109, v111 offset:12
    dd 0xd8d8000c, 0x0100006e    ; 00a2c: ds_load_b32 v1, v110 offset:12
    dd 0xcc350000, 0x0202d962, 0xcc33004a, 0x052a2502    ; 00a34: v_wmma_scale_f32_16x16x128_f8f6f4 v[74:81], v[2:17], v[18:33], v[74:81], v98, v108
    dd 0xdbfc1e00, 0x3e000070    ; 00a44: ds_load_b128 v[62:65], v112 offset:7680
    dd 0xdbfc1c00, 0x3a000070    ; 00a4c: ds_load_b128 v[58:61], v112 offset:7168
    dd 0xdbfc1a00, 0x36000070    ; 00a54: ds_load_b128 v[54:57], v112 offset:6656
    dd 0xdbfc1800, 0x32000070    ; 00a5c: ds_load_b128 v[50:53], v112 offset:6144
    dd 0xdbfc01e0, 0x0e000071    ; 00a64: ds_load_b128 v[14:17], v113 offset:480
    dd 0xdbfc01c0, 0x0a000071    ; 00a6c: ds_load_b128 v[10:13], v113 offset:448
    dd 0xdbfc0180, 0x02000071    ; 00a74: ds_load_b128 v[2:5], v113 offset:384
    dd 0xdbfc01a0, 0x06000071    ; 00a7c: ds_load_b128 v[6:9], v113 offset:416
    dd 0xbfc60009    ; 00a84: s_wait_dscnt 0x9
    dd 0xd8d8000c, 0x6e00006f    ; 00a88: ds_load_b32 v110, v111 offset:12
    dd 0xcc350000, 0x0202d96b, 0xcc330042, 0x050a2522    ; 00a90: v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[34:49], v[18:33], v[66:73], v107, v108
    dd 0xdbfc3e00, 0x1e000070    ; 00aa0: ds_load_b128 v[30:33], v112 offset:15872
    dd 0xdbfc3c00, 0x1a000070    ; 00aa8: ds_load_b128 v[26:29], v112 offset:15360
    dd 0xdbfc3a00, 0x16000070    ; 00ab0: ds_load_b128 v[22:25], v112 offset:14848
    dd 0xdbfc3800, 0x12000070    ; 00ab8: ds_load_b128 v[18:21], v112 offset:14336
    dd 0xbfc60004    ; 00ac0: s_wait_dscnt 0x4
    dd 0xd8d8020c, 0x6b00006f    ; 00ac4: ds_load_b32 v107, v111 offset:524
    dd 0xcc350000, 0x0202036d, 0xcc33005a, 0x056a0532    ; 00acc: v_wmma_scale_f32_16x16x128_f8f6f4 v[90:97], v[50:65], v[2:17], v[90:97], v109, v1
    dd 0xdbfc5e00, 0x3e000070    ; 00adc: ds_load_b128 v[62:65], v112 offset:24064
    dd 0xdbfc5c00, 0x3a000070    ; 00ae4: ds_load_b128 v[58:61], v112 offset:23552
    dd 0xdbfc5a00, 0x36000070    ; 00aec: ds_load_b128 v[54:57], v112 offset:23040
    dd 0xdbfc5800, 0x32000070    ; 00af4: ds_load_b128 v[50:53], v112 offset:22528
    dd 0xbfc60004    ; 00afc: s_wait_dscnt 0x4
    dd 0xdbfc7e00, 0x2e000070    ; 00b00: ds_load_b128 v[46:49], v112 offset:32256
    dd 0xdbfc7c00, 0x2a000070    ; 00b08: ds_load_b128 v[42:45], v112 offset:31744
    dd 0xdbfc7a00, 0x26000070    ; 00b10: ds_load_b128 v[38:41], v112 offset:31232
    dd 0xdbfc7800, 0x22000070    ; 00b18: ds_load_b128 v[34:37], v112 offset:30720
    dd 0xd8d8020c, 0x6200006f    ; 00b20: ds_load_b32 v98, v111 offset:524
    dd 0xbfc60000    ; 00b28: s_wait_dscnt 0x0
    dd 0xbfc60000    ; 00b2c: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202036e, 0xcc330052, 0x054a0512    ; 00b30: v_wmma_scale_f32_16x16x128_f8f6f4 v[82:89], v[18:33], v[2:17], v[82:89], v110, v1
    dd 0xcc350000, 0x0202036b, 0xcc33004a, 0x052a0532    ; 00b40: v_wmma_scale_f32_16x16x128_f8f6f4 v[74:81], v[50:65], v[2:17], v[74:81], v107, v1
    dd 0xbfa2feac    ; 00b50: s_cbranch_scc1 65196
    dd 0xbf062426    ; 00b54: s_cmp_eq_u32 s38, s36
    dd 0xbfa2fea8    ; 00b58: s_cbranch_scc1 65192
    dd 0xbfcb0001    ; 00b5c: s_wait_tensorcnt 0x1
    dd 0xbfa0fea7    ; 00b60: s_branch 65191
    dd 0xbfcb0000    ; 00b64: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 00b68: s_barrier_signal -1
    dd 0x8b6a427e    ; 00b6c: s_and_b32 vcc_lo, exec_lo, s66
    dd 0xbf94ffff    ; 00b70: s_barrier_wait 0xffff
    dd 0xbfa30944    ; 00b74: s_cbranch_vccz 2372
    dd 0xbf089f21    ; 00b78: s_cmp_gt_u32 s33, 31
    dd 0x7e000000    ; 00b7c: v_nop
    dd 0x7e000000    ; 00b80: v_nop
    dd 0x7e000000    ; 00b84: v_nop
    dd 0x7e000000    ; 00b88: v_nop
    dd 0x320cce84    ; 00b8c: v_lshrrev_b32_e32 v6, 4, v103
    dd 0x981680c1    ; 00b90: s_cselect_b32 s22, -1, 0
    dd 0x8415861c    ; 00b94: s_lshl_b32 s21, s28, 6
    dd 0xbf078040    ; 00b98: s_cmp_lg_u32 s64, 0
    dd 0xbfa1041f    ; 00b9c: s_cbranch_scc0 1055
    dd 0x8b17c240    ; 00ba0: s_and_b32 s23, s64, -2
    dd 0x8c141532    ; 00ba4: s_or_b32 s20, s50, s21
    dd 0xbf078217    ; 00ba8: s_cmp_lg_u32 s23, 2
    dd 0xbfa2048d    ; 00bac: s_cbranch_scc1 1165
    dd 0x3808ca22    ; 00bb0: v_or_b32_e32 v4, s34, v101
    dd 0x96043e2f    ; 00bb4: s_mul_i32 s4, s47, s62
    dd 0x7c98082e    ; 00bb8: v_cmp_gt_u32_e32 vcc_lo, s46, v4
    dd 0x8c066a16    ; 00bbc: s_or_b32 s6, s22, vcc_lo
    dd 0xbe852006    ; 00bc0: s_and_saveexec_b32 s5, s6
    dd 0xbfa503df    ; 00bc4: s_cbranch_execz 991
    dd 0x7e043a80    ; 00bc8: v_mov_b64_e32 v[2:3], 0
    dd 0xbf068340    ; 00bcc: s_cmp_eq_u32 s64, 3
    dd 0x980680c1    ; 00bd0: s_cselect_b32 s6, -1, 0
    dd 0xbf078340    ; 00bd4: s_cmp_lg_u32 s64, 3
    dd 0xbfa20009    ; 00bd8: s_cbranch_scc1 9
    dd 0x7e0a0280    ; 00bdc: v_mov_b32_e32 v5, 0
    dd 0xd6520002, 0x01310504    ; 00be0: v_lshl_add_u64 v[2:3], v[4:5], 2, s[76:77]
    dd 0xee05007c, 0x00000004, 0x00000002    ; 00be8: global_load_b32 v4, v[2:3], off
    dd 0xbfc00000    ; 00bf4: s_wait_loadcnt 0x0
    dd 0x3e040888    ; 00bf8: v_lshlrev_b64_e32 v[2:3], 8, v[4:5]
    dd 0x50040402    ; 00bfc: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xd6100004, 0x0205215a    ; 00c00: v_bfe_u32 v4, v90, 16, 1
    dd 0xd6100005, 0x02052152    ; 00c08: v_bfe_u32 v5, v82, 16, 1
    dd 0xd6100007, 0x0205215b    ; 00c10: v_bfe_u32 v7, v91, 16, 1
    dd 0xd6100008, 0x02052153    ; 00c18: v_bfe_u32 v8, v83, 16, 1
    dd 0xd610000a, 0x02052154    ; 00c20: v_bfe_u32 v10, v84, 16, 1
    dd 0xd6550004, 0x03fe095a, 0x00007fff    ; 00c28: v_add3_u32 v4, v90, v4, 0x7fff
    dd 0xd6100009, 0x0205215c    ; 00c34: v_bfe_u32 v9, v92, 16, 1
    dd 0xd6550005, 0x03fe0b52, 0x00007fff    ; 00c3c: v_add3_u32 v5, v82, v5, 0x7fff
    dd 0xd6550007, 0x03fe0f5b, 0x00007fff    ; 00c48: v_add3_u32 v7, v91, v7, 0x7fff
    dd 0xd655000b, 0x03fe1554, 0x00007fff    ; 00c54: v_add3_u32 v11, v84, v10, 0x7fff
    dd 0x362208ff, 0xffff0000    ; 00c60: v_and_b32_e32 v17, 0xffff0000, v4
    dd 0xd6550004, 0x03fe1153, 0x00007fff    ; 00c68: v_add3_u32 v4, v83, v8, 0x7fff
    dd 0xd6550008, 0x03fe135c, 0x00007fff    ; 00c74: v_add3_u32 v8, v92, v9, 0x7fff
    dd 0x36140aff, 0xffff0000    ; 00c80: v_and_b32_e32 v10, 0xffff0000, v5
    dd 0x36120eff, 0xffff0000    ; 00c88: v_and_b32_e32 v9, 0xffff0000, v7
    dd 0x360e16ff, 0xffff0000    ; 00c90: v_and_b32_e32 v7, 0xffff0000, v11
    dd 0x360a08ff, 0xffff0000    ; 00c98: v_and_b32_e32 v5, 0xffff0000, v4
    dd 0xd6100004, 0x0205215d    ; 00ca0: v_bfe_u32 v4, v93, 16, 1
    dd 0xd610000b, 0x0205215e    ; 00ca8: v_bfe_u32 v11, v94, 16, 1
    dd 0xd610000d, 0x0205215f    ; 00cb0: v_bfe_u32 v13, v95, 16, 1
    dd 0x362410ff, 0xffff0000    ; 00cb8: v_and_b32_e32 v18, 0xffff0000, v8
    dd 0xd6100008, 0x02052155    ; 00cc0: v_bfe_u32 v8, v85, 16, 1
    dd 0xd6550004, 0x03fe095d, 0x00007fff    ; 00cc8: v_add3_u32 v4, v93, v4, 0x7fff
    dd 0xd655000b, 0x03fe175e, 0x00007fff    ; 00cd4: v_add3_u32 v11, v94, v11, 0x7fff
    dd 0xd655000d, 0x03fe1b5f, 0x00007fff    ; 00ce0: v_add3_u32 v13, v95, v13, 0x7fff
    dd 0xd610000c, 0x02052156    ; 00cec: v_bfe_u32 v12, v86, 16, 1
    dd 0xd6100010, 0x02052161    ; 00cf4: v_bfe_u32 v16, v97, 16, 1
    dd 0x361c08ff, 0xffff0000    ; 00cfc: v_and_b32_e32 v14, 0xffff0000, v4
    dd 0x362816ff, 0xffff0000    ; 00d04: v_and_b32_e32 v20, 0xffff0000, v11
    dd 0x361e1aff, 0xffff0000    ; 00d0c: v_and_b32_e32 v15, 0xffff0000, v13
    dd 0xd6100004, 0x02052157    ; 00d14: v_bfe_u32 v4, v87, 16, 1
    dd 0xd610000b, 0x02052160    ; 00d1c: v_bfe_u32 v11, v96, 16, 1
    dd 0xd610000d, 0x02052158    ; 00d24: v_bfe_u32 v13, v88, 16, 1
    dd 0xd6100013, 0x02052159    ; 00d2c: v_bfe_u32 v19, v89, 16, 1
    dd 0xd6550008, 0x03fe1155, 0x00007fff    ; 00d34: v_add3_u32 v8, v85, v8, 0x7fff
    dd 0xd655000c, 0x03fe1956, 0x00007fff    ; 00d40: v_add3_u32 v12, v86, v12, 0x7fff
    dd 0xd6550004, 0x03fe0957, 0x00007fff    ; 00d4c: v_add3_u32 v4, v87, v4, 0x7fff
    dd 0xd655000b, 0x03fe1760, 0x00007fff    ; 00d58: v_add3_u32 v11, v96, v11, 0x7fff
    dd 0xd6550016, 0x03fe1b58, 0x00007fff    ; 00d64: v_add3_u32 v22, v88, v13, 0x7fff
    dd 0xd6550017, 0x03fe2161, 0x00007fff    ; 00d70: v_add3_u32 v23, v97, v16, 0x7fff
    dd 0xd6550018, 0x03fe2759, 0x00007fff    ; 00d7c: v_add3_u32 v24, v89, v19, 0x7fff
    dd 0xd6560001, 0x03fd0506, 0x7fffff20    ; 00d88: v_lshl_or_b32 v1, v6, 2, 0x7fffff20
    dd 0x361010ff, 0xffff0000    ; 00d94: v_and_b32_e32 v8, 0xffff0000, v8
    dd 0x361818ff, 0xffff0000    ; 00d9c: v_and_b32_e32 v12, 0xffff0000, v12
    dd 0x361a08ff, 0xffff0000    ; 00da4: v_and_b32_e32 v13, 0xffff0000, v4
    dd 0x362a16ff, 0xffff0000    ; 00dac: v_and_b32_e32 v21, 0xffff0000, v11
    dd 0x36202cff, 0xffff0000    ; 00db4: v_and_b32_e32 v16, 0xffff0000, v22
    dd 0x36262eff, 0xffff0000    ; 00dbc: v_and_b32_e32 v19, 0xffff0000, v23
    dd 0x361630ff, 0xffff0000    ; 00dc4: v_and_b32_e32 v11, 0xffff0000, v24
    dd 0x81021404    ; 00dcc: s_add_co_i32 s2, s4, s20
    dd 0x8b037e06    ; 00dd0: s_and_b32 s3, s6, exec_lo
    dd 0xbfa100ec    ; 00dd4: s_cbranch_scc0 236
    dd 0x9303ff02, 0x00040005    ; 00dd8: s_bfe_u32 s3, s2, 0x40005
    dd 0xbf0a8e03    ; 00de0: s_cmp_lt_u32 s3, 14
    dd 0xbfa200e8    ; 00de4: s_cbranch_scc1 232
    dd 0x84038403    ; 00de8: s_lshl_b32 s3, s3, 4
    dd 0xd647001a, 0x02060203    ; 00dec: v_add_lshl_u32 v26, s3, v1, 1
    dd 0xcf216080, 0x0000009f, 0x17001a1b    ; 00df4: v_dual_mov_b32 v27, 0 :: v_dual_ashrrev_i32 v23, 31, v26
    dd 0x7e2c031a    ; 00e00: v_mov_b32_e32 v22, v26
    dd 0xd652001c, 0x0409051a    ; 00e04: v_lshl_add_u64 v[28:29], v[26:27], 2, v[2:3]
    dd 0x4a343490    ; 00e0c: v_add_nc_u32_e32 v26, 16, v26
    dd 0xd652001e, 0x04090516    ; 00e10: v_lshl_add_u64 v[30:31], v[22:23], 2, v[2:3]
    dd 0xd6520020, 0x0409051a    ; 00e18: v_lshl_add_u64 v[32:33], v[26:27], 2, v[2:3]
    dd 0xbf850002    ; 00e20: s_clause 0x2
    dd 0xee05007c, 0x00000004, 0x0000001c    ; 00e24: global_load_b32 v4, v[28:29], off
    dd 0xee05c07c, 0x00000016, 0x0000041e    ; 00e30: global_load_b128 v[22:25], v[30:31], off offset:4
    dd 0xee05007c, 0x00000025, 0x00000020    ; 00e3c: global_load_b32 v37, v[32:33], off
    dd 0x3436349f    ; 00e48: v_ashrrev_i32_e32 v27, 31, v26
    dd 0xee05807c, 0x0000001e, 0x0000141e    ; 00e4c: global_load_b96 v[30:32], v[30:31], off offset:20
    dd 0xbfc00003    ; 00e58: s_wait_loadcnt 0x3
    dd 0x10502304    ; 00e5c: v_mul_f32_e32 v40, v4, v17
    dd 0xd6520026, 0x0409051a    ; 00e60: v_lshl_add_u64 v[38:39], v[26:27], 2, v[2:3]
    dd 0xbfc00002    ; 00e68: s_wait_loadcnt 0x2
    dd 0xc8c61304, 0x04081316    ; 00e6c: v_dual_mul_f32 v4, v4, v9 :: v_dual_mul_f32 v9, v22, v9
    dd 0xbf850001    ; 00e74: s_clause 0x1
    dd 0xee05c07c, 0x0000001a, 0x00000426    ; 00e78: global_load_b128 v[26:29], v[38:39], off offset:4
    dd 0xee05807c, 0x00000022, 0x00001426    ; 00e84: global_load_b96 v[34:36], v[38:39], off offset:20
    dd 0xbfc00003    ; 00e90: s_wait_loadcnt 0x3
    dd 0xc8c62316, 0x11161525    ; 00e94: v_dual_mul_f32 v17, v22, v17 :: v_dual_mul_f32 v22, v37, v10
    dd 0xcf0c3125, 0x00050117, 0x29001225    ; 00e9c: v_dual_mul_f32 v37, v37, v5 :: v_dual_mul_f32 v41, v23, v18
    dd 0xcf0c3118, 0x000e0117, 0x0e000e2a    ; 00ea8: v_dual_mul_f32 v42, v24, v14 :: v_dual_mul_f32 v14, v23, v14
    dd 0xc8c62518, 0x12162919    ; 00eb4: v_dual_mul_f32 v18, v24, v18 :: v_dual_mul_f32 v23, v25, v20
    dd 0xbfc00002    ; 00ebc: s_wait_loadcnt 0x2
    dd 0xcf0c311e, 0x000f011e, 0x14001418    ; 00ec0: v_dual_mul_f32 v24, v30, v15 :: v_dual_mul_f32 v20, v30, v20
    dd 0xcf0c3119, 0x000f011f, 0x1900150f    ; 00ecc: v_dual_mul_f32 v15, v25, v15 :: v_dual_mul_f32 v25, v31, v21
    dd 0xcf0c3120, 0x00130120, 0x1500152b    ; 00ed8: v_dual_mul_f32 v43, v32, v19 :: v_dual_mul_f32 v21, v32, v21
    dd 0xcf0c511f, 0x00130128, 0x09000913    ; 00ee4: v_dual_mul_f32 v19, v31, v19 :: v_dual_sub_f32 v9, v40, v9
    dd 0xcf104104, 0x0011010e, 0x0e001204    ; 00ef0: v_dual_add_f32 v4, v4, v17 :: v_dual_add_f32 v14, v14, v18
    dd 0x082e3117    ; 00efc: v_sub_f32_e32 v23, v23, v24
    dd 0xcf10510f, 0x00140119, 0x19002b0f    ; 00f00: v_dual_add_f32 v15, v15, v20 :: v_dual_sub_f32 v25, v25, v43
    dd 0xcf105113, 0x00150129, 0x11002a13    ; 00f0c: v_dual_add_f32 v19, v19, v21 :: v_dual_sub_f32 v17, v41, v42
    dd 0xbfc00001    ; 00f18: s_wait_loadcnt 0x1
    dd 0xc8c60b1a, 0x050a151a    ; 00f1c: v_dual_mul_f32 v5, v26, v5 :: v_dual_mul_f32 v10, v26, v10
    dd 0xcf0c311b, 0x0007011c, 0x1a000812    ; 00f24: v_dual_mul_f32 v18, v27, v7 :: v_dual_mul_f32 v26, v28, v8
    dd 0xc8c60f1c, 0x0708111b    ; 00f30: v_dual_mul_f32 v7, v28, v7 :: v_dual_mul_f32 v8, v27, v8
    dd 0xbfc00000    ; 00f38: s_wait_loadcnt 0x0
    dd 0xcf0c3122, 0x000d011d, 0x14000c18    ; 00f3c: v_dual_mul_f32 v24, v34, v13 :: v_dual_mul_f32 v20, v29, v12
    dd 0x10181922    ; 00f48: v_mul_f32_e32 v12, v34, v12
    dd 0xc8c62123, 0x15102124    ; 00f4c: v_dual_mul_f32 v21, v35, v16 :: v_dual_mul_f32 v16, v36, v16
    dd 0xcf0c3124, 0x000b011d, 0x0d000d1b    ; 00f54: v_dual_mul_f32 v27, v36, v11 :: v_dual_mul_f32 v13, v29, v13
    dd 0xcf0c5123, 0x000b0116, 0x0500050b    ; 00f60: v_dual_mul_f32 v11, v35, v11 :: v_dual_sub_f32 v5, v22, v5
    dd 0xd6100022, 0x02052109    ; 00f6c: v_bfe_u32 v34, v9, 16, 1
    dd 0xd6100023, 0x02052104    ; 00f74: v_bfe_u32 v35, v4, 16, 1
    dd 0xc9081525, 0x0a060f08    ; 00f7c: v_dual_add_f32 v10, v37, v10 :: v_dual_add_f32 v7, v8, v7
    dd 0xd6100016, 0x02052111    ; 00f84: v_bfe_u32 v22, v17, 16, 1
    dd 0xcf145112, 0x001a0114, 0x14001812    ; 00f8c: v_dual_sub_f32 v18, v18, v26 :: v_dual_sub_f32 v20, v20, v24
    dd 0xd6100008, 0x02052117    ; 00f98: v_bfe_u32 v8, v23, 16, 1
    dd 0xd6100018, 0x02052113    ; 00fa0: v_bfe_u32 v24, v19, 16, 1
    dd 0xcf144115, 0x001b010b, 0x0b001015    ; 00fa8: v_dual_sub_f32 v21, v21, v27 :: v_dual_add_f32 v11, v11, v16
    dd 0xd610001a, 0x0205210f    ; 00fb4: v_bfe_u32 v26, v15, 16, 1
    dd 0xd6550009, 0x03fe4509, 0x00007fff    ; 00fbc: v_add3_u32 v9, v9, v34, 0x7fff
    dd 0x0618190d    ; 00fc8: v_add_f32_e32 v12, v13, v12
    dd 0xd610000d, 0x02052119    ; 00fcc: v_bfe_u32 v13, v25, 16, 1
    dd 0xd6550004, 0x03fe4704, 0x00007fff    ; 00fd4: v_add3_u32 v4, v4, v35, 0x7fff
    dd 0xd6100010, 0x02052105    ; 00fe0: v_bfe_u32 v16, v5, 16, 1
    dd 0xd610001b, 0x0205210a    ; 00fe8: v_bfe_u32 v27, v10, 16, 1
    dd 0xd6550011, 0x03fe2d11, 0x00007fff    ; 00ff0: v_add3_u32 v17, v17, v22, 0x7fff
    dd 0xd6100016, 0x02052112    ; 00ffc: v_bfe_u32 v22, v18, 16, 1
    dd 0xd6550008, 0x03fe1117, 0x00007fff    ; 01004: v_add3_u32 v8, v23, v8, 0x7fff
    dd 0xd6100017, 0x02052114    ; 01010: v_bfe_u32 v23, v20, 16, 1
    dd 0xd6550013, 0x03fe3113, 0x00007fff    ; 01018: v_add3_u32 v19, v19, v24, 0x7fff
    dd 0xd6100018, 0x02052115    ; 01024: v_bfe_u32 v24, v21, 16, 1
    dd 0xd6100024, 0x0205210e    ; 0102c: v_bfe_u32 v36, v14, 16, 1
    dd 0xd6100022, 0x02052107    ; 01034: v_bfe_u32 v34, v7, 16, 1
    dd 0xd655000f, 0x03fe350f, 0x00007fff    ; 0103c: v_add3_u32 v15, v15, v26, 0x7fff
    dd 0xd655000d, 0x03fe1b19, 0x00007fff    ; 01048: v_add3_u32 v13, v25, v13, 0x7fff
    dd 0xd6100019, 0x0205210b    ; 01054: v_bfe_u32 v25, v11, 16, 1
    dd 0x364612ff, 0xffff0000    ; 0105c: v_and_b32_e32 v35, 0xffff0000, v9
    dd 0xd610001a, 0x0205210c    ; 01064: v_bfe_u32 v26, v12, 16, 1
    dd 0x361208ff, 0xffff0000    ; 0106c: v_and_b32_e32 v9, 0xffff0000, v4
    dd 0xd6550004, 0x03fe2105, 0x00007fff    ; 01074: v_add3_u32 v4, v5, v16, 0x7fff
    dd 0xd6550005, 0x03fe370a, 0x00007fff    ; 01080: v_add3_u32 v5, v10, v27, 0x7fff
    dd 0xd6550010, 0x03fe2d12, 0x00007fff    ; 0108c: v_add3_u32 v16, v18, v22, 0x7fff
    dd 0x362c10ff, 0xffff0000    ; 01098: v_and_b32_e32 v22, 0xffff0000, v8
    dd 0x361422ff, 0xffff0000    ; 010a0: v_and_b32_e32 v10, 0xffff0000, v17
    dd 0xd6550011, 0x03fe2f14, 0x00007fff    ; 010a8: v_add3_u32 v17, v20, v23, 0x7fff
    dd 0xd6550012, 0x03fe3115, 0x00007fff    ; 010b4: v_add3_u32 v18, v21, v24, 0x7fff
    dd 0xd655000e, 0x03fe490e, 0x00007fff    ; 010c0: v_add3_u32 v14, v14, v36, 0x7fff
    dd 0xd6550007, 0x03fe4507, 0x00007fff    ; 010cc: v_add3_u32 v7, v7, v34, 0x7fff
    dd 0xd655000c, 0x03fe350c, 0x00007fff    ; 010d8: v_add3_u32 v12, v12, v26, 0x7fff
    dd 0xd655000b, 0x03fe330b, 0x00007fff    ; 010e4: v_add3_u32 v11, v11, v25, 0x7fff
    dd 0x362020ff, 0xffff0000    ; 010f0: v_and_b32_e32 v16, 0xffff0000, v16
    dd 0x362e1aff, 0xffff0000    ; 010f8: v_and_b32_e32 v23, 0xffff0000, v13
    dd 0x363022ff, 0xffff0000    ; 01100: v_and_b32_e32 v24, 0xffff0000, v17
    dd 0x363224ff, 0xffff0000    ; 01108: v_and_b32_e32 v25, 0xffff0000, v18
    dd 0x360808ff, 0xffff0000    ; 01110: v_and_b32_e32 v4, 0xffff0000, v4
    dd 0x362626ff, 0xffff0000    ; 01118: v_and_b32_e32 v19, 0xffff0000, v19
    dd 0x360a0aff, 0xffff0000    ; 01120: v_and_b32_e32 v5, 0xffff0000, v5
    dd 0x36100eff, 0xffff0000    ; 01128: v_and_b32_e32 v8, 0xffff0000, v7
    dd 0x361a18ff, 0xffff0000    ; 01130: v_and_b32_e32 v13, 0xffff0000, v12
    dd 0x361616ff, 0xffff0000    ; 01138: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0xcf208123, 0x00000110, 0x07000011    ; 01140: v_dual_mov_b32 v17, v35 :: v_dual_mov_b32 v7, v16
    dd 0xca100117, 0x15140116    ; 0114c: v_dual_mov_b32 v21, v23 :: v_dual_mov_b32 v20, v22
    dd 0xbe8300ff, 0xffff0000    ; 01154: s_mov_b32 s3, 0xffff0000
    dd 0xcf21210a, 0x00000003, 0x0e400e12    ; 0115c: v_dual_mov_b32 v18, v10 :: v_dual_bitop2_b32 v14, s3, v14 bitop3:0x40
    dd 0xcf208118, 0x00000119, 0x1000000c    ; 01168: v_dual_mov_b32 v12, v24 :: v_dual_mov_b32 v16, v25
    dd 0xbe8300ff, 0xffff0000    ; 01174: s_mov_b32 s3, 0xffff0000
    dd 0xcf212104, 0x00000003, 0x0f400f0a    ; 0117c: v_dual_mov_b32 v10, v4 :: v_dual_bitop2_b32 v15, s3, v15 bitop3:0x40
    dd 0xd62a0504, 0x04290111    ; 01188: v_max3_num_f32 v4, |v17|, 0, |v10|
    dd 0xd60b0017, 0x0055ff65, 0x00000090    ; 01190: v_mad_u32_u24 v23, v101, 0x90, s21
    dd 0x7c940c80    ; 0119c: v_cmp_eq_u32_e32 vcc_lo, 0, v6
    dd 0x8403811c    ; 011a0: s_lshl_b32 s3, s28, 1
    dd 0x7f323880    ; 011a4: v_mov_b16_e32 v25.h, 0
    dd 0xd62a0604, 0x04161304    ; 011a8: v_max3_num_f32 v4, v4, |v9|, |v5|
    dd 0xbe8700ff, 0xc3e00000    ; 011b0: s_mov_b32 s7, 0xc3e00000
    dd 0x3038ca82    ; 011b8: v_lshlrev_b32_e32 v28, 2, v101
    dd 0xd62a0604, 0x041e2504    ; 011bc: v_max3_num_f32 v4, v4, |v18|, |v7|
    dd 0xd644001a, 0x03fe3319, 0x07060302    ; 011c4: v_perm_b32 v26, v25, v25, 0x7060302
    dd 0xd644001b, 0x03fe3319, 0x07060302    ; 011d0: v_perm_b32 v27, v25, v25, 0x7060302
    dd 0xd62a0604, 0x04221d04    ; 011dc: v_max3_num_f32 v4, v4, |v14|, |v8|
    dd 0xd6440018, 0x03fe3319, 0x07060302    ; 011e4: v_perm_b32 v24, v25, v25, 0x7060302
    dd 0x7e323999    ; 011f0: v_mov_b16_e32 v25.l, v25.h
    dd 0xd62a0604, 0x04322904    ; 011f4: v_max3_num_f32 v4, v4, |v20|, |v12|
    dd 0xd62a0604, 0x04361f04    ; 011fc: v_max3_num_f32 v4, v4, |v15|, |v13|
    dd 0xd62a0604, 0x04422b04    ; 01204: v_max3_num_f32 v4, v4, |v21|, |v16|
    dd 0xd62a0604, 0x042e2704    ; 0120c: v_max3_num_f32 v4, v4, |v19|, |v11|
    dd 0xd6730016, 0x02812104    ; 01214: v_permlane_xor_b32 v22, v4, 16, 32
    dd 0xd62a0004, 0x03fe2d04, 0x38d1b717    ; 0121c: v_max3_num_f32 v4, v4, v22, 0x38d1b717
    dd 0x100808ff, 0x3b124925    ; 01228: v_mul_f32_e32 v4, 0x3b124925, v4
    dd 0xbe8800ff, 0x007fffff    ; 01230: s_mov_b32 s8, 0x7fffff
    dd 0xcf411008, 0x00040083, 0x04000616    ; 01238: v_dual_add_nc_u32 v22, s8, v4 :: v_dual_lshlrev_b32 v4, 3, v6
    dd 0xbe8800ff, 0xff800000    ; 01244: s_mov_b32 s8, 0xff800000
    dd 0xcf412117, 0x00040008, 0x06401604    ; 0124c: v_dual_add_nc_u32 v4, v23, v4 :: v_dual_bitop2_b32 v6, s8, v22 bitop3:0x40
    dd 0x4c0c0cff, 0x7f000000    ; 01258: v_sub_nc_u32_e32 v6, 0x7f000000, v6
    dd 0xc8c60d0a, 0x0a040d05    ; 01260: v_dual_mul_f32 v10, v10, v6 :: v_dual_mul_f32 v5, v5, v6
    dd 0xd631000a, 0x03fc0f0a, 0x43e00000    ; 01268: v_med3_num_f32 v10, v10, s7, 0x43e00000
    dd 0xd6310005, 0x03fc0f05, 0x43e00000    ; 01274: v_med3_num_f32 v5, v5, s7, 0x43e00000
    dd 0xd7690018, 0x02020b0a    ; 01280: v_cvt_pk_fp8_f32 v24.l, v10, v5
    dd 0xcf403003, 0x001c0111, 0x11000605    ; 01288: v_dual_add_nc_u32 v5, s3, v28 :: v_dual_mul_f32 v17, v17, v6
    dd 0xc8c60d12, 0x12080d09    ; 01294: v_dual_mul_f32 v18, v18, v6 :: v_dual_mul_f32 v9, v9, v6
    dd 0xcf0c310e, 0x00060114, 0x1400060e    ; 0129c: v_dual_mul_f32 v14, v14, v6 :: v_dual_mul_f32 v20, v20, v6
    dd 0xcf0c310f, 0x00060115, 0x1500060f    ; 012a8: v_dual_mul_f32 v15, v15, v6 :: v_dual_mul_f32 v21, v21, v6
    dd 0x10260d13    ; 012b4: v_mul_f32_e32 v19, v19, v6
    dd 0xc8c60d07, 0x07080d08    ; 012b8: v_dual_mul_f32 v7, v7, v6 :: v_dual_mul_f32 v8, v8, v6
    dd 0xc8c60d0c, 0x0c0c0d0d    ; 012c0: v_dual_mul_f32 v12, v12, v6 :: v_dual_mul_f32 v13, v13, v6
    dd 0xcf0c3110, 0x0006010b, 0x06000610    ; 012c8: v_dual_mul_f32 v16, v16, v6 :: v_dual_mul_f32 v6, v11, v6
    dd 0xd631000b, 0x03fc0f11, 0x43e00000    ; 012d4: v_med3_num_f32 v11, v17, s7, 0x43e00000
    dd 0xd6310009, 0x03fc0f09, 0x43e00000    ; 012e0: v_med3_num_f32 v9, v9, s7, 0x43e00000
    dd 0xd6310011, 0x03fc0f12, 0x43e00000    ; 012ec: v_med3_num_f32 v17, v18, s7, 0x43e00000
    dd 0xd631000e, 0x03fc0f0e, 0x43e00000    ; 012f8: v_med3_num_f32 v14, v14, s7, 0x43e00000
    dd 0xd6310012, 0x03fc0f14, 0x43e00000    ; 01304: v_med3_num_f32 v18, v20, s7, 0x43e00000
    dd 0xd631000f, 0x03fc0f0f, 0x43e00000    ; 01310: v_med3_num_f32 v15, v15, s7, 0x43e00000
    dd 0xd6310014, 0x03fc0f15, 0x43e00000    ; 0131c: v_med3_num_f32 v20, v21, s7, 0x43e00000
    dd 0xd6310013, 0x03fc0f13, 0x43e00000    ; 01328: v_med3_num_f32 v19, v19, s7, 0x43e00000
    dd 0xd6310007, 0x03fc0f07, 0x43e00000    ; 01334: v_med3_num_f32 v7, v7, s7, 0x43e00000
    dd 0xd6310008, 0x03fc0f08, 0x43e00000    ; 01340: v_med3_num_f32 v8, v8, s7, 0x43e00000
    dd 0xd631000c, 0x03fc0f0c, 0x43e00000    ; 0134c: v_med3_num_f32 v12, v12, s7, 0x43e00000
    dd 0xd631000d, 0x03fc0f0d, 0x43e00000    ; 01358: v_med3_num_f32 v13, v13, s7, 0x43e00000
    dd 0xd6310010, 0x03fc0f10, 0x43e00000    ; 01364: v_med3_num_f32 v16, v16, s7, 0x43e00000
    dd 0xd6310006, 0x03fc0f06, 0x43e00000    ; 01370: v_med3_num_f32 v6, v6, s7, 0x43e00000
    dd 0xd769001a, 0x0202130b    ; 0137c: v_cvt_pk_fp8_f32 v26.l, v11, v9
    dd 0xd769401a, 0x02021d11    ; 01384: v_cvt_pk_fp8_f32 v26.h, v17, v14 op_sel:[0,0,1]
    dd 0xd769001b, 0x02021f12    ; 0138c: v_cvt_pk_fp8_f32 v27.l, v18, v15
    dd 0xd769401b, 0x02022714    ; 01394: v_cvt_pk_fp8_f32 v27.h, v20, v19 op_sel:[0,0,1]
    dd 0xd7694018, 0x02021107    ; 0139c: v_cvt_pk_fp8_f32 v24.h, v7, v8 op_sel:[0,0,1]
    dd 0xd7690019, 0x02021b0c    ; 013a4: v_cvt_pk_fp8_f32 v25.l, v12, v13
    dd 0xd7694019, 0x02020d10    ; 013ac: v_cvt_pk_fp8_f32 v25.h, v16, v6 op_sel:[0,0,1]
    dd 0xd9380200, 0x00181a04    ; 013b4: ds_store_2addr_b64 v4, v[26:27], v[24:25] offset1:2
    dd 0xbe83206a    ; 013bc: s_and_saveexec_b32 s3, vcc_lo
    dd 0x320c2c97    ; 013c0: v_lshrrev_b32_e32 v6, 23, v22
    dd 0xd8781200, 0x00000605    ; 013c4: ds_store_b8 v5, v6 offset:4608
    dd 0x8c7e037e    ; 013cc: s_or_b32 exec_lo, exec_lo, s3
    dd 0xd6100006, 0x0205214a    ; 013d0: v_bfe_u32 v6, v74, 16, 1
    dd 0xd6100007, 0x02052142    ; 013d8: v_bfe_u32 v7, v66, 16, 1
    dd 0xd6100008, 0x0205214b    ; 013e0: v_bfe_u32 v8, v75, 16, 1
    dd 0xd6100009, 0x02052143    ; 013e8: v_bfe_u32 v9, v67, 16, 1
    dd 0xd610000a, 0x0205214c    ; 013f0: v_bfe_u32 v10, v76, 16, 1
    dd 0xd610000b, 0x02052144    ; 013f8: v_bfe_u32 v11, v68, 16, 1
    dd 0xd6550006, 0x03fe0d4a, 0x00007fff    ; 01400: v_add3_u32 v6, v74, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f42, 0x00007fff    ; 0140c: v_add3_u32 v7, v66, v7, 0x7fff
    dd 0xd6550008, 0x03fe114b, 0x00007fff    ; 01418: v_add3_u32 v8, v75, v8, 0x7fff
    dd 0xd655000c, 0x03fe1343, 0x00007fff    ; 01424: v_add3_u32 v12, v67, v9, 0x7fff
    dd 0xd655000d, 0x03fe154c, 0x00007fff    ; 01430: v_add3_u32 v13, v76, v10, 0x7fff
    dd 0xd655000b, 0x03fe1744, 0x00007fff    ; 0143c: v_add3_u32 v11, v68, v11, 0x7fff
    dd 0x36220cff, 0xffff0000    ; 01448: v_and_b32_e32 v17, 0xffff0000, v6
    dd 0x36140eff, 0xffff0000    ; 01450: v_and_b32_e32 v10, 0xffff0000, v7
    dd 0x361210ff, 0xffff0000    ; 01458: v_and_b32_e32 v9, 0xffff0000, v8
    dd 0x360c18ff, 0xffff0000    ; 01460: v_and_b32_e32 v6, 0xffff0000, v12
    dd 0x36241aff, 0xffff0000    ; 01468: v_and_b32_e32 v18, 0xffff0000, v13
    dd 0x360e16ff, 0xffff0000    ; 01470: v_and_b32_e32 v7, 0xffff0000, v11
    dd 0xd6100008, 0x0205214d    ; 01478: v_bfe_u32 v8, v77, 16, 1
    dd 0xd610000b, 0x02052145    ; 01480: v_bfe_u32 v11, v69, 16, 1
    dd 0xd610000c, 0x0205214e    ; 01488: v_bfe_u32 v12, v78, 16, 1
    dd 0xd610000d, 0x02052146    ; 01490: v_bfe_u32 v13, v70, 16, 1
    dd 0xd610000e, 0x0205214f    ; 01498: v_bfe_u32 v14, v79, 16, 1
    dd 0xd6550008, 0x03fe114d, 0x00007fff    ; 014a0: v_add3_u32 v8, v77, v8, 0x7fff
    dd 0xd655000b, 0x03fe1745, 0x00007fff    ; 014ac: v_add3_u32 v11, v69, v11, 0x7fff
    dd 0xd655000c, 0x03fe194e, 0x00007fff    ; 014b8: v_add3_u32 v12, v78, v12, 0x7fff
    dd 0xd655000d, 0x03fe1b46, 0x00007fff    ; 014c4: v_add3_u32 v13, v70, v13, 0x7fff
    dd 0xd655000f, 0x03fe1d4f, 0x00007fff    ; 014d0: v_add3_u32 v15, v79, v14, 0x7fff
    dd 0x361c10ff, 0xffff0000    ; 014dc: v_and_b32_e32 v14, 0xffff0000, v8
    dd 0x361016ff, 0xffff0000    ; 014e4: v_and_b32_e32 v8, 0xffff0000, v11
    dd 0x362818ff, 0xffff0000    ; 014ec: v_and_b32_e32 v20, 0xffff0000, v12
    dd 0x36181aff, 0xffff0000    ; 014f4: v_and_b32_e32 v12, 0xffff0000, v13
    dd 0xd610000b, 0x02052147    ; 014fc: v_bfe_u32 v11, v71, 16, 1
    dd 0xd610000d, 0x02052150    ; 01504: v_bfe_u32 v13, v80, 16, 1
    dd 0xd6100010, 0x02052148    ; 0150c: v_bfe_u32 v16, v72, 16, 1
    dd 0xd6100013, 0x02052151    ; 01514: v_bfe_u32 v19, v81, 16, 1
    dd 0xd6100015, 0x02052149    ; 0151c: v_bfe_u32 v21, v73, 16, 1
    dd 0xd655000b, 0x03fe1747, 0x00007fff    ; 01524: v_add3_u32 v11, v71, v11, 0x7fff
    dd 0xd6550016, 0x03fe1b50, 0x00007fff    ; 01530: v_add3_u32 v22, v80, v13, 0x7fff
    dd 0xd6550010, 0x03fe2148, 0x00007fff    ; 0153c: v_add3_u32 v16, v72, v16, 0x7fff
    dd 0xd6550013, 0x03fe2751, 0x00007fff    ; 01548: v_add3_u32 v19, v81, v19, 0x7fff
    dd 0xd6550017, 0x03fe2b49, 0x00007fff    ; 01554: v_add3_u32 v23, v73, v21, 0x7fff
    dd 0x361e1eff, 0xffff0000    ; 01560: v_and_b32_e32 v15, 0xffff0000, v15
    dd 0x361a16ff, 0xffff0000    ; 01568: v_and_b32_e32 v13, 0xffff0000, v11
    dd 0x362a2cff, 0xffff0000    ; 01570: v_and_b32_e32 v21, 0xffff0000, v22
    dd 0x362020ff, 0xffff0000    ; 01578: v_and_b32_e32 v16, 0xffff0000, v16
    dd 0x362626ff, 0xffff0000    ; 01580: v_and_b32_e32 v19, 0xffff0000, v19
    dd 0x36162eff, 0xffff0000    ; 01588: v_and_b32_e32 v11, 0xffff0000, v23
    dd 0x8b037e06    ; 01590: s_and_b32 s3, s6, exec_lo
    dd 0xbfa100e9    ; 01594: s_cbranch_scc0 233
    dd 0x8102a002    ; 01598: s_add_co_i32 s2, s2, 32
    dd 0x9302ff02, 0x00040005    ; 0159c: s_bfe_u32 s2, s2, 0x40005
    dd 0xbf0a8e02    ; 015a4: s_cmp_lt_u32 s2, 14
    dd 0xbfa200e4    ; 015a8: s_cbranch_scc1 228
    dd 0x84028402    ; 015ac: s_lshl_b32 s2, s2, 4
    dd 0xd647001a, 0x02060202    ; 015b0: v_add_lshl_u32 v26, s2, v1, 1
    dd 0xcf216080, 0x0000009f, 0x17001a1b    ; 015b8: v_dual_mov_b32 v27, 0 :: v_dual_ashrrev_i32 v23, 31, v26
    dd 0x7e2c031a    ; 015c4: v_mov_b32_e32 v22, v26
    dd 0xd652001c, 0x0409051a    ; 015c8: v_lshl_add_u64 v[28:29], v[26:27], 2, v[2:3]
    dd 0x4a343490    ; 015d0: v_add_nc_u32_e32 v26, 16, v26
    dd 0xd652001e, 0x04090516    ; 015d4: v_lshl_add_u64 v[30:31], v[22:23], 2, v[2:3]
    dd 0xd6520020, 0x0409051a    ; 015dc: v_lshl_add_u64 v[32:33], v[26:27], 2, v[2:3]
    dd 0xbf850002    ; 015e4: s_clause 0x2
    dd 0xee05007c, 0x00000001, 0x0000001c    ; 015e8: global_load_b32 v1, v[28:29], off
    dd 0xee05c07c, 0x00000016, 0x0000041e    ; 015f4: global_load_b128 v[22:25], v[30:31], off offset:4
    dd 0xee05007c, 0x00000025, 0x00000020    ; 01600: global_load_b32 v37, v[32:33], off
    dd 0x3436349f    ; 0160c: v_ashrrev_i32_e32 v27, 31, v26
    dd 0xee05807c, 0x0000001e, 0x0000141e    ; 01610: global_load_b96 v[30:32], v[30:31], off offset:20
    dd 0xbfc00003    ; 0161c: s_wait_loadcnt 0x3
    dd 0x104c2301    ; 01620: v_mul_f32_e32 v38, v1, v17
    dd 0xd6520002, 0x0409051a    ; 01624: v_lshl_add_u64 v[2:3], v[26:27], 2, v[2:3]
    dd 0xbfc00002    ; 0162c: s_wait_loadcnt 0x2
    dd 0xcf0c3101, 0x00090116, 0x09000901    ; 01630: v_dual_mul_f32 v1, v1, v9 :: v_dual_mul_f32 v9, v22, v9
    dd 0xbf850001    ; 0163c: s_clause 0x1
    dd 0xee05c07c, 0x0000001a, 0x00000402    ; 01640: global_load_b128 v[26:29], v[2:3], off offset:4
    dd 0xee05807c, 0x00000022, 0x00001402    ; 0164c: global_load_b96 v[34:36], v[2:3], off offset:20
    dd 0xbfc00003    ; 01658: s_wait_loadcnt 0x3
    dd 0xc8c62316, 0x11161525    ; 0165c: v_dual_mul_f32 v17, v22, v17 :: v_dual_mul_f32 v22, v37, v10
    dd 0x104a0d25    ; 01664: v_mul_f32_e32 v37, v37, v6
    dd 0xc8c62517, 0x27122518    ; 01668: v_dual_mul_f32 v39, v23, v18 :: v_dual_mul_f32 v18, v24, v18
    dd 0xcf0c3118, 0x000e0117, 0x0e000e28    ; 01670: v_dual_mul_f32 v40, v24, v14 :: v_dual_mul_f32 v14, v23, v14
    dd 0xbfc00002    ; 0167c: s_wait_loadcnt 0x2
    dd 0xc8c62919, 0x1714291e    ; 01680: v_dual_mul_f32 v23, v25, v20 :: v_dual_mul_f32 v20, v30, v20
    dd 0xc8c61f1e, 0x180e1f19    ; 01688: v_dual_mul_f32 v24, v30, v15 :: v_dual_mul_f32 v15, v25, v15
    dd 0xcf0c311f, 0x00150120, 0x29001319    ; 01690: v_dual_mul_f32 v25, v31, v21 :: v_dual_mul_f32 v41, v32, v19
    dd 0xcf0c3120, 0x0015011f, 0x13001315    ; 0169c: v_dual_mul_f32 v21, v32, v21 :: v_dual_mul_f32 v19, v31, v19
    dd 0x08121326    ; 016a8: v_sub_f32_e32 v9, v38, v9
    dd 0xc9082301, 0x010e250e    ; 016ac: v_dual_add_f32 v1, v1, v17 :: v_dual_add_f32 v14, v14, v18
    dd 0x082e3117    ; 016b4: v_sub_f32_e32 v23, v23, v24
    dd 0xcf10510f, 0x00140119, 0x1900290f    ; 016b8: v_dual_add_f32 v15, v15, v20 :: v_dual_sub_f32 v25, v25, v41
    dd 0x06262b13    ; 016c4: v_add_f32_e32 v19, v19, v21
    dd 0xbfc00001    ; 016c8: s_wait_loadcnt 0x1
    dd 0xc9465127, 0x110a151a    ; 016cc: v_dual_sub_f32 v17, v39, v40 :: v_dual_mul_f32 v10, v26, v10
    dd 0xcf0c311a, 0x0006011b, 0x12000706    ; 016d4: v_dual_mul_f32 v6, v26, v6 :: v_dual_mul_f32 v18, v27, v7
    dd 0xc8c6111c, 0x1a060f1c    ; 016e0: v_dual_mul_f32 v26, v28, v8 :: v_dual_mul_f32 v7, v28, v7
    dd 0xbfc00000    ; 016e8: s_wait_loadcnt 0x0
    dd 0xcf0c311b, 0x00080122, 0x18000d08    ; 016ec: v_dual_mul_f32 v8, v27, v8 :: v_dual_mul_f32 v24, v34, v13
    dd 0xcf0c311d, 0x000c0122, 0x0c000c14    ; 016f8: v_dual_mul_f32 v20, v29, v12 :: v_dual_mul_f32 v12, v34, v12
    dd 0xc8c62123, 0x15102124    ; 01704: v_dual_mul_f32 v21, v35, v16 :: v_dual_mul_f32 v16, v36, v16
    dd 0xcf0c3124, 0x000b011d, 0x0d000d1b    ; 0170c: v_dual_mul_f32 v27, v36, v11 :: v_dual_mul_f32 v13, v29, v13
    dd 0xc8ca1723, 0x0b060d16    ; 01718: v_dual_mul_f32 v11, v35, v11 :: v_dual_sub_f32 v6, v22, v6
    dd 0xd6100022, 0x02052109    ; 01720: v_bfe_u32 v34, v9, 16, 1
    dd 0xd6100023, 0x02052101    ; 01728: v_bfe_u32 v35, v1, 16, 1
    dd 0xc9081525, 0x0a060f08    ; 01730: v_dual_add_f32 v10, v37, v10 :: v_dual_add_f32 v7, v8, v7
    dd 0xd6100016, 0x02052111    ; 01738: v_bfe_u32 v22, v17, 16, 1
    dd 0xcf145112, 0x001a0114, 0x14001812    ; 01740: v_dual_sub_f32 v18, v18, v26 :: v_dual_sub_f32 v20, v20, v24
    dd 0xd6100008, 0x02052117    ; 0174c: v_bfe_u32 v8, v23, 16, 1
    dd 0xd6100018, 0x02052113    ; 01754: v_bfe_u32 v24, v19, 16, 1
    dd 0xcf144115, 0x001b010b, 0x0b001015    ; 0175c: v_dual_sub_f32 v21, v21, v27 :: v_dual_add_f32 v11, v11, v16
    dd 0xd610001a, 0x0205210f    ; 01768: v_bfe_u32 v26, v15, 16, 1
    dd 0xd6550009, 0x03fe4509, 0x00007fff    ; 01770: v_add3_u32 v9, v9, v34, 0x7fff
    dd 0x0618190d    ; 0177c: v_add_f32_e32 v12, v13, v12
    dd 0xd610000d, 0x02052119    ; 01780: v_bfe_u32 v13, v25, 16, 1
    dd 0xd6550001, 0x03fe4701, 0x00007fff    ; 01788: v_add3_u32 v1, v1, v35, 0x7fff
    dd 0xd6100010, 0x02052106    ; 01794: v_bfe_u32 v16, v6, 16, 1
    dd 0xd610001b, 0x0205210a    ; 0179c: v_bfe_u32 v27, v10, 16, 1
    dd 0xd6550011, 0x03fe2d11, 0x00007fff    ; 017a4: v_add3_u32 v17, v17, v22, 0x7fff
    dd 0xd6100016, 0x02052112    ; 017b0: v_bfe_u32 v22, v18, 16, 1
    dd 0xd6550008, 0x03fe1117, 0x00007fff    ; 017b8: v_add3_u32 v8, v23, v8, 0x7fff
    dd 0xd6100017, 0x02052114    ; 017c4: v_bfe_u32 v23, v20, 16, 1
    dd 0xd6550013, 0x03fe3113, 0x00007fff    ; 017cc: v_add3_u32 v19, v19, v24, 0x7fff
    dd 0xd6100018, 0x02052115    ; 017d8: v_bfe_u32 v24, v21, 16, 1
    dd 0xd6100024, 0x0205210e    ; 017e0: v_bfe_u32 v36, v14, 16, 1
    dd 0xd6100022, 0x02052107    ; 017e8: v_bfe_u32 v34, v7, 16, 1
    dd 0xd655000f, 0x03fe350f, 0x00007fff    ; 017f0: v_add3_u32 v15, v15, v26, 0x7fff
    dd 0xd655000d, 0x03fe1b19, 0x00007fff    ; 017fc: v_add3_u32 v13, v25, v13, 0x7fff
    dd 0xd6100019, 0x0205210b    ; 01808: v_bfe_u32 v25, v11, 16, 1
    dd 0x364612ff, 0xffff0000    ; 01810: v_and_b32_e32 v35, 0xffff0000, v9
    dd 0xd610001a, 0x0205210c    ; 01818: v_bfe_u32 v26, v12, 16, 1
    dd 0x361202ff, 0xffff0000    ; 01820: v_and_b32_e32 v9, 0xffff0000, v1
    dd 0xd6550001, 0x03fe2106, 0x00007fff    ; 01828: v_add3_u32 v1, v6, v16, 0x7fff
    dd 0xd6550006, 0x03fe370a, 0x00007fff    ; 01834: v_add3_u32 v6, v10, v27, 0x7fff
    dd 0xd6550010, 0x03fe2d12, 0x00007fff    ; 01840: v_add3_u32 v16, v18, v22, 0x7fff
    dd 0x362c10ff, 0xffff0000    ; 0184c: v_and_b32_e32 v22, 0xffff0000, v8
    dd 0x361422ff, 0xffff0000    ; 01854: v_and_b32_e32 v10, 0xffff0000, v17
    dd 0xd6550011, 0x03fe2f14, 0x00007fff    ; 0185c: v_add3_u32 v17, v20, v23, 0x7fff
    dd 0xd6550012, 0x03fe3115, 0x00007fff    ; 01868: v_add3_u32 v18, v21, v24, 0x7fff
    dd 0xd655000e, 0x03fe490e, 0x00007fff    ; 01874: v_add3_u32 v14, v14, v36, 0x7fff
    dd 0xd6550007, 0x03fe4507, 0x00007fff    ; 01880: v_add3_u32 v7, v7, v34, 0x7fff
    dd 0xd655000c, 0x03fe350c, 0x00007fff    ; 0188c: v_add3_u32 v12, v12, v26, 0x7fff
    dd 0xd655000b, 0x03fe330b, 0x00007fff    ; 01898: v_add3_u32 v11, v11, v25, 0x7fff
    dd 0x362020ff, 0xffff0000    ; 018a4: v_and_b32_e32 v16, 0xffff0000, v16
    dd 0x362e1aff, 0xffff0000    ; 018ac: v_and_b32_e32 v23, 0xffff0000, v13
    dd 0x363022ff, 0xffff0000    ; 018b4: v_and_b32_e32 v24, 0xffff0000, v17
    dd 0x363224ff, 0xffff0000    ; 018bc: v_and_b32_e32 v25, 0xffff0000, v18
    dd 0x360202ff, 0xffff0000    ; 018c4: v_and_b32_e32 v1, 0xffff0000, v1
    dd 0x362626ff, 0xffff0000    ; 018cc: v_and_b32_e32 v19, 0xffff0000, v19
    dd 0x360c0cff, 0xffff0000    ; 018d4: v_and_b32_e32 v6, 0xffff0000, v6
    dd 0x36100eff, 0xffff0000    ; 018dc: v_and_b32_e32 v8, 0xffff0000, v7
    dd 0x361a18ff, 0xffff0000    ; 018e4: v_and_b32_e32 v13, 0xffff0000, v12
    dd 0x361616ff, 0xffff0000    ; 018ec: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0xcf208123, 0x00000110, 0x07000011    ; 018f4: v_dual_mov_b32 v17, v35 :: v_dual_mov_b32 v7, v16
    dd 0xca100117, 0x15140116    ; 01900: v_dual_mov_b32 v21, v23 :: v_dual_mov_b32 v20, v22
    dd 0xbe8200ff, 0xffff0000    ; 01908: s_mov_b32 s2, 0xffff0000
    dd 0xcf21210a, 0x00000002, 0x0e400e12    ; 01910: v_dual_mov_b32 v18, v10 :: v_dual_bitop2_b32 v14, s2, v14 bitop3:0x40
    dd 0xcf208118, 0x00000119, 0x1000000c    ; 0191c: v_dual_mov_b32 v12, v24 :: v_dual_mov_b32 v16, v25
    dd 0xbe8200ff, 0xffff0000    ; 01928: s_mov_b32 s2, 0xffff0000
    dd 0xcf212101, 0x00000002, 0x0f400f0a    ; 01930: v_dual_mov_b32 v10, v1 :: v_dual_bitop2_b32 v15, s2, v15 bitop3:0x40
    dd 0xd62a0501, 0x04290111    ; 0193c: v_max3_num_f32 v1, |v17|, 0, |v10|
    dd 0x7f063880    ; 01944: v_mov_b16_e32 v3.h, 0
    dd 0xbe8200ff, 0xc3e00000    ; 01948: s_mov_b32 s2, 0xc3e00000
    dd 0xd62a0601, 0x041a1301    ; 01950: v_max3_num_f32 v1, v1, |v9|, |v6|
    dd 0xd6440016, 0x03fe0703, 0x07060302    ; 01958: v_perm_b32 v22, v3, v3, 0x7060302
    dd 0xd6440017, 0x03fe0703, 0x07060302    ; 01964: v_perm_b32 v23, v3, v3, 0x7060302
    dd 0xd62a0601, 0x041e2501    ; 01970: v_max3_num_f32 v1, v1, |v18|, |v7|
    dd 0x7e063983    ; 01978: v_mov_b16_e32 v3.l, v3.h
    dd 0xd62a0601, 0x04221d01    ; 0197c: v_max3_num_f32 v1, v1, |v14|, |v8|
    dd 0xd62a0601, 0x04322901    ; 01984: v_max3_num_f32 v1, v1, |v20|, |v12|
    dd 0xd62a0601, 0x04361f01    ; 0198c: v_max3_num_f32 v1, v1, |v15|, |v13|
    dd 0xd62a0601, 0x04422b01    ; 01994: v_max3_num_f32 v1, v1, |v21|, |v16|
    dd 0xd62a0601, 0x042e2701    ; 0199c: v_max3_num_f32 v1, v1, |v19|, |v11|
    dd 0xd6730002, 0x02812101    ; 019a4: v_permlane_xor_b32 v2, v1, 16, 32
    dd 0xd62a0001, 0x03fe0501, 0x38d1b717    ; 019ac: v_max3_num_f32 v1, v1, v2, 0x38d1b717
    dd 0x100202ff, 0x3b124925    ; 019b8: v_mul_f32_e32 v1, 0x3b124925, v1
    dd 0x4a0202ff, 0x007fffff    ; 019c0: v_add_nc_u32_e32 v1, 0x7fffff, v1
    dd 0x360402ff, 0xff800000    ; 019c8: v_and_b32_e32 v2, 0xff800000, v1
    dd 0x4c3004ff, 0x7f000000    ; 019d0: v_sub_nc_u32_e32 v24, 0x7f000000, v2
    dd 0xd6440002, 0x03fe0703, 0x07060302    ; 019d8: v_perm_b32 v2, v3, v3, 0x7060302
    dd 0x10223111    ; 019e4: v_mul_f32_e32 v17, v17, v24
    dd 0xc8c63109, 0x09123112    ; 019e8: v_dual_mul_f32 v9, v9, v24 :: v_dual_mul_f32 v18, v18, v24
    dd 0xcf0c310e, 0x00180114, 0x1400180e    ; 019f0: v_dual_mul_f32 v14, v14, v24 :: v_dual_mul_f32 v20, v20, v24
    dd 0xcf0c310f, 0x00180115, 0x1500180f    ; 019fc: v_dual_mul_f32 v15, v15, v24 :: v_dual_mul_f32 v21, v21, v24
    dd 0xc8c63113, 0x130a310a    ; 01a08: v_dual_mul_f32 v19, v19, v24 :: v_dual_mul_f32 v10, v10, v24
    dd 0xc8c63106, 0x06063107    ; 01a10: v_dual_mul_f32 v6, v6, v24 :: v_dual_mul_f32 v7, v7, v24
    dd 0xc8c63108, 0x080c310d    ; 01a18: v_dual_mul_f32 v8, v8, v24 :: v_dual_mul_f32 v13, v13, v24
    dd 0xc8c6310c, 0x0c0a310b    ; 01a20: v_dual_mul_f32 v12, v12, v24 :: v_dual_mul_f32 v11, v11, v24
    dd 0x10203110    ; 01a28: v_mul_f32_e32 v16, v16, v24
    dd 0xd6310011, 0x03fc0511, 0x43e00000    ; 01a2c: v_med3_num_f32 v17, v17, s2, 0x43e00000
    dd 0xd6310009, 0x03fc0509, 0x43e00000    ; 01a38: v_med3_num_f32 v9, v9, s2, 0x43e00000
    dd 0xd6310012, 0x03fc0512, 0x43e00000    ; 01a44: v_med3_num_f32 v18, v18, s2, 0x43e00000
    dd 0xd631000e, 0x03fc050e, 0x43e00000    ; 01a50: v_med3_num_f32 v14, v14, s2, 0x43e00000
    dd 0xd6310014, 0x03fc0514, 0x43e00000    ; 01a5c: v_med3_num_f32 v20, v20, s2, 0x43e00000
    dd 0xd631000f, 0x03fc050f, 0x43e00000    ; 01a68: v_med3_num_f32 v15, v15, s2, 0x43e00000
    dd 0xd6310015, 0x03fc0515, 0x43e00000    ; 01a74: v_med3_num_f32 v21, v21, s2, 0x43e00000
    dd 0xd6310013, 0x03fc0513, 0x43e00000    ; 01a80: v_med3_num_f32 v19, v19, s2, 0x43e00000
    dd 0xd631000a, 0x03fc050a, 0x43e00000    ; 01a8c: v_med3_num_f32 v10, v10, s2, 0x43e00000
    dd 0xd6310006, 0x03fc0506, 0x43e00000    ; 01a98: v_med3_num_f32 v6, v6, s2, 0x43e00000
    dd 0xd6310007, 0x03fc0507, 0x43e00000    ; 01aa4: v_med3_num_f32 v7, v7, s2, 0x43e00000
    dd 0xd6310008, 0x03fc0508, 0x43e00000    ; 01ab0: v_med3_num_f32 v8, v8, s2, 0x43e00000
    dd 0xd631000c, 0x03fc050c, 0x43e00000    ; 01abc: v_med3_num_f32 v12, v12, s2, 0x43e00000
    dd 0xd631000d, 0x03fc050d, 0x43e00000    ; 01ac8: v_med3_num_f32 v13, v13, s2, 0x43e00000
    dd 0xd6310010, 0x03fc0510, 0x43e00000    ; 01ad4: v_med3_num_f32 v16, v16, s2, 0x43e00000
    dd 0xd631000b, 0x03fc050b, 0x43e00000    ; 01ae0: v_med3_num_f32 v11, v11, s2, 0x43e00000
    dd 0xd7690016, 0x02021311    ; 01aec: v_cvt_pk_fp8_f32 v22.l, v17, v9
    dd 0xd7694016, 0x02021d12    ; 01af4: v_cvt_pk_fp8_f32 v22.h, v18, v14 op_sel:[0,0,1]
    dd 0xd7690017, 0x02021f14    ; 01afc: v_cvt_pk_fp8_f32 v23.l, v20, v15
    dd 0xd7694017, 0x02022715    ; 01b04: v_cvt_pk_fp8_f32 v23.h, v21, v19 op_sel:[0,0,1]
    dd 0xd7690002, 0x02020d0a    ; 01b0c: v_cvt_pk_fp8_f32 v2.l, v10, v6
    dd 0xd7694002, 0x02021107    ; 01b14: v_cvt_pk_fp8_f32 v2.h, v7, v8 op_sel:[0,0,1]
    dd 0xd7690003, 0x02021b0c    ; 01b1c: v_cvt_pk_fp8_f32 v3.l, v12, v13
    dd 0xd7694003, 0x02021710    ; 01b24: v_cvt_pk_fp8_f32 v3.h, v16, v11 op_sel:[0,0,1]
    dd 0xd9380604, 0x00021604    ; 01b2c: ds_store_2addr_b64 v4, v[22:23], v[2:3] offset0:4 offset1:6
    dd 0x8b7e6a7e    ; 01b34: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0x32020297    ; 01b38: v_lshrrev_b32_e32 v1, 23, v1
    dd 0xd8781201, 0x00000105    ; 01b3c: ds_store_b8 v5, v1 offset:4609
    dd 0x8c7e057e    ; 01b44: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbfc60000    ; 01b48: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01b4c: s_barrier_signal -1
    dd 0xcf455084, 0x00000083, 0x01000002    ; 01b50: v_dual_lshlrev_b32 v2, 4, v0 :: v_dual_lshrrev_b32 v1, 3, v0
    dd 0x7e0a0280    ; 01b5c: v_mov_b32_e32 v5, 0
    dd 0x81023204    ; 01b60: s_add_co_i32 s2, s4, s50
    dd 0xbe830080    ; 01b64: s_mov_b32 s3, 0
    dd 0x360804ff, 0x00000070    ; 01b68: v_and_b32_e32 v4, 0x70, v2
    dd 0xa9840210    ; 01b70: s_add_nc_u64 s[4:5], s[16:17], s[2:3]
    dd 0x85028502    ; 01b74: s_lshr_b32 s2, s2, 5
    dd 0x8b6a167e    ; 01b78: s_and_b32 vcc_lo, exec_lo, s22
    dd 0xa9820212    ; 01b7c: s_add_nc_u64 s[2:3], s[18:19], s[2:3]
    dd 0x50040804    ; 01b80: v_add_nc_u64_e32 v[2:3], s[4:5], v[4:5]
    dd 0xbf94ffff    ; 01b84: s_barrier_wait 0xffff
    dd 0xbfa302f8    ; 01b88: s_cbranch_vccz 760
    dd 0xd60b0008, 0x0411ff01, 0x00000090    ; 01b8c: v_mad_u32_u24 v8, v1, 0x90, v4
    dd 0x4a020222    ; 01b98: v_add_nc_u32_e32 v1, s34, v1
    dd 0xdbfc0000, 0x04000008    ; 01b9c: ds_load_b128 v[4:7], v8
    dd 0xdbfc0900, 0x08000008    ; 01ba4: ds_load_b128 v[8:11], v8 offset:2304
    dd 0x4a1c0290    ; 01bac: v_add_nc_u32_e32 v14, 16, v1
    dd 0xd6fa000c, 0x040a0200    ; 01bb0: v_mad_nc_u64_u32 v[12:13], s0, v1, v[2:3]
    dd 0xd6fa0002, 0x040a1c00    ; 01bb8: v_mad_nc_u64_u32 v[2:3], s0, v14, v[2:3]
    dd 0x8b007e41    ; 01bc0: s_and_b32 s0, s65, exec_lo
    dd 0xbfc60001    ; 01bc4: s_wait_dscnt 0x1
    dd 0xee07407c, 0x02000000, 0x0000000c    ; 01bc8: global_store_b128 v[12:13], v[4:7], off
    dd 0xbfc60000    ; 01bd4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x00000002    ; 01bd8: global_store_b128 v[2:3], v[8:11], off
    dd 0xbfa10528    ; 01be4: s_cbranch_scc0 1320
    dd 0xcf450082, 0x00000022, 0x00000001    ; 01be8: v_dual_lshlrev_b32 v1, 2, v0 :: v_dual_add_nc_u32 v0, s34, v0
    dd 0xd8d81200, 0x02000001    ; 01bf4: ds_load_b32 v2, v1 offset:4608
    dd 0xd6fa0000, 0x000a0001    ; 01bfc: v_mad_nc_u64_u32 v[0:1], s1, v0, s[2:3]
    dd 0xbfc60000    ; 01c04: s_wait_dscnt 0x0
    dd 0xee06807c, 0x01000000, 0x00000000    ; 01c08: global_store_b32 v[0:1], v2, off
    dd 0xbfb60003    ; 01c14: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01c18: s_endpgm
    dd 0xbf068033    ; 01c1c: s_cmp_eq_u32 s51, 0
    dd 0xbfa20303    ; 01c20: s_cbranch_scc1 771
    dd 0x1602c6ff, 0x00000110    ; 01c24: v_mul_u32_u24_e32 v1, 0x110, v99
    dd 0xb8230110    ; 01c2c: s_mulk_i32 s35, 0x110
    dd 0x8400871c    ; 01c30: s_lshl_b32 s0, s28, 7
    dd 0xd76d0002, 0x0202b75a    ; 01c34: v_cvt_pk_bf16_f32 v2, v90, v91
    dd 0x81002300    ; 01c3c: s_add_co_i32 s0, s0, s35
    dd 0xd76d0003, 0x0202bb5c    ; 01c40: v_cvt_pk_bf16_f32 v3, v92, v93
    dd 0xd6550001, 0x059a0200    ; 01c48: v_add3_u32 v1, s0, v1, v102
    dd 0xd76d0004, 0x0202bf5e    ; 01c50: v_cvt_pk_bf16_f32 v4, v94, v95
    dd 0xd76d0005, 0x0202c360    ; 01c58: v_cvt_pk_bf16_f32 v5, v96, v97
    dd 0xd76d0006, 0x0202a752    ; 01c60: v_cvt_pk_bf16_f32 v6, v82, v83
    dd 0xd76d0007, 0x0202ab54    ; 01c68: v_cvt_pk_bf16_f32 v7, v84, v85
    dd 0xd76d0008, 0x0202af56    ; 01c70: v_cvt_pk_bf16_f32 v8, v86, v87
    dd 0xd76d0009, 0x0202b358    ; 01c78: v_cvt_pk_bf16_f32 v9, v88, v89
    dd 0xdb7c0000, 0x00000201    ; 01c80: ds_store_b128 v1, v[2:5]
    dd 0xdb7c0020, 0x00000601    ; 01c88: ds_store_b128 v1, v[6:9] offset:32
    dd 0xd76d0002, 0x0202974a    ; 01c90: v_cvt_pk_bf16_f32 v2, v74, v75
    dd 0xd76d0003, 0x02029b4c    ; 01c98: v_cvt_pk_bf16_f32 v3, v76, v77
    dd 0xd76d0004, 0x02029f4e    ; 01ca0: v_cvt_pk_bf16_f32 v4, v78, v79
    dd 0xd76d0005, 0x0202a350    ; 01ca8: v_cvt_pk_bf16_f32 v5, v80, v81
    dd 0xd76d0006, 0x02028742    ; 01cb0: v_cvt_pk_bf16_f32 v6, v66, v67
    dd 0xd76d0007, 0x02028b44    ; 01cb8: v_cvt_pk_bf16_f32 v7, v68, v69
    dd 0xd76d0008, 0x02028f46    ; 01cc0: v_cvt_pk_bf16_f32 v8, v70, v71
    dd 0xd76d0009, 0x02029348    ; 01cc8: v_cvt_pk_bf16_f32 v9, v72, v73
    dd 0xdb7c0040, 0x00000201    ; 01cd0: ds_store_b128 v1, v[2:5] offset:64
    dd 0xdb7c0060, 0x00000601    ; 01cd8: ds_store_b128 v1, v[6:9] offset:96
    dd 0xbfc60000    ; 01ce0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01ce4: s_barrier_signal -1
    dd 0xaa803e3c    ; 01ce8: s_mul_u64 s[0:1], s[60:61], s[62:63]
    dd 0xbeb30080    ; 01cec: s_mov_b32 s51, 0
    dd 0x84808100    ; 01cf0: s_lshl_b64 s[0:1], s[0:1], 1
    dd 0xca220080, 0x0302c684    ; 01cf4: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 4, v99
    dd 0xa980002c    ; 01cfc: s_add_nc_u64 s[0:1], s[44:45], s[0:1]
    dd 0x84828132    ; 01d00: s_lshl_b64 s[2:3], s[50:51], 1
    dd 0x32080084    ; 01d04: v_lshrrev_b32_e32 v4, 4, v0
    dd 0xa9800200    ; 01d08: s_add_nc_u64 s[0:1], s[0:1], s[2:3]
    dd 0x8b6a167e    ; 01d0c: s_and_b32 vcc_lo, exec_lo, s22
    dd 0x50000400    ; 01d10: v_add_nc_u64_e32 v[0:1], s[0:1], v[2:3]
    dd 0xbf94ffff    ; 01d14: s_barrier_wait 0xffff
    dd 0xbfa3034d    ; 01d18: s_cbranch_vccz 845
    dd 0xd60b000e, 0x0409ff04, 0x00000110    ; 01d1c: v_mad_u32_u24 v14, v4, 0x110, v2
    dd 0x4a240822    ; 01d28: v_add_nc_u32_e32 v18, s34, v4
    dd 0xdbfc0000, 0x0200000e    ; 01d2c: ds_load_b128 v[2:5], v14
    dd 0xdbfc0880, 0x0600000e    ; 01d34: ds_load_b128 v[6:9], v14 offset:2176
    dd 0xdbfc1100, 0x0a00000e    ; 01d3c: ds_load_b128 v[10:13], v14 offset:4352
    dd 0xdbfc1980, 0x0e00000e    ; 01d44: ds_load_b128 v[14:17], v14 offset:6528
    dd 0xcf410088, 0x00120090, 0x16001214    ; 01d4c: v_dual_add_nc_u32 v20, 8, v18 :: v_dual_add_nc_u32 v22, 16, v18
    dd 0x4a302498    ; 01d58: v_add_nc_u32_e32 v24, 24, v18
    dd 0xd6fa0012, 0x02022431    ; 01d5c: v_mad_nc_u64_u32 v[18:19], s49, v18, 0
    dd 0xd6fa0014, 0x02022831    ; 01d64: v_mad_nc_u64_u32 v[20:21], s49, v20, 0
    dd 0xd6fa0016, 0x02022c31    ; 01d6c: v_mad_nc_u64_u32 v[22:23], s49, v22, 0
    dd 0xd6fa0018, 0x02023031    ; 01d74: v_mad_nc_u64_u32 v[24:25], s49, v24, 0
    dd 0xd6520012, 0x04010312    ; 01d7c: v_lshl_add_u64 v[18:19], v[18:19], 1, v[0:1]
    dd 0xd6520014, 0x04010314    ; 01d84: v_lshl_add_u64 v[20:21], v[20:21], 1, v[0:1]
    dd 0xd6520016, 0x04010316    ; 01d8c: v_lshl_add_u64 v[22:23], v[22:23], 1, v[0:1]
    dd 0xd6520000, 0x04010318    ; 01d94: v_lshl_add_u64 v[0:1], v[24:25], 1, v[0:1]
    dd 0xbfc60003    ; 01d9c: s_wait_dscnt 0x3
    dd 0xee07407c, 0x01000000, 0x00000012    ; 01da0: global_store_b128 v[18:19], v[2:5], off
    dd 0xbfc60002    ; 01dac: s_wait_dscnt 0x2
    dd 0xee07407c, 0x03000000, 0x00000014    ; 01db0: global_store_b128 v[20:21], v[6:9], off
    dd 0xbfc60001    ; 01dbc: s_wait_dscnt 0x1
    dd 0xee07407c, 0x05000000, 0x00000016    ; 01dc0: global_store_b128 v[22:23], v[10:13], off
    dd 0xbfc60000    ; 01dcc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x07000000, 0x00000000    ; 01dd0: global_store_b128 v[0:1], v[14:17], off
    dd 0xbfb60003    ; 01ddc: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01de0: s_endpgm
    dd 0xbf078140    ; 01de4: s_cmp_lg_u32 s64, 1
    dd 0xbfa204a7    ; 01de8: s_cbranch_scc1 1191
    dd 0xbf10800c    ; 01dec: s_cmp_eq_u64 s[12:13], 0
    dd 0xbe800180    ; 01df0: s_mov_b64 s[0:1], 0
    dd 0xbfa20003    ; 01df4: s_cbranch_scc1 3
    dd 0xaa803e3c    ; 01df8: s_mul_u64 s[0:1], s[60:61], s[62:63]
    dd 0x84808200    ; 01dfc: s_lshl_b64 s[0:1], s[0:1], 2
    dd 0xa980000c    ; 01e00: s_add_nc_u64 s[0:1], s[12:13], s[0:1]
    dd 0x3802ca22    ; 01e04: v_or_b32_e32 v1, s34, v101
    dd 0x7c98022e    ; 01e08: v_cmp_gt_u32_e32 vcc_lo, s46, v1
    dd 0x8c036a16    ; 01e0c: s_or_b32 s3, s22, vcc_lo
    dd 0xbe822003    ; 01e10: s_and_saveexec_b32 s2, s3
    dd 0xbfa501d1    ; 01e14: s_cbranch_execz 465
    dd 0xd6fa0002, 0x02020231    ; 01e18: v_mad_nc_u64_u32 v[2:3], s49, v1, 0
    dd 0xbe950080    ; 01e20: s_mov_b32 s21, 0
    dd 0xbf108000    ; 01e24: s_cmp_eq_u64 s[0:1], 0
    dd 0x30020c83    ; 01e28: v_lshlrev_b32_e32 v1, 3, v6
    dd 0xd6520002, 0x00010502    ; 01e2c: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0x980080c1    ; 01e34: s_cselect_b32 s0, -1, 0
    dd 0x8b6a007e    ; 01e38: s_and_b32 vcc_lo, exec_lo, s0
    dd 0xd6520002, 0x04090414    ; 01e3c: v_lshl_add_u64 v[2:3], s[20:21], 2, v[2:3]
    dd 0xbfa40014    ; 01e44: s_cbranch_vccnz 20
    dd 0xca220080, 0x05040282    ; 01e48: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v4, 2, v1
    dd 0x50180902    ; 01e50: v_add_nc_u64_e32 v[12:13], v[2:3], v[4:5]
    dd 0xbf850001    ; 01e54: s_clause 0x1
    dd 0xee05c07c, 0x00000004, 0x0000100c    ; 01e58: global_load_b128 v[4:7], v[12:13], off offset:16
    dd 0xee05c07c, 0x00000008, 0x0000000c    ; 01e64: global_load_b128 v[8:11], v[12:13], off
    dd 0xbfc00001    ; 01e70: s_wait_loadcnt 0x1
    dd 0xcc29405e, 0x1a02bd04    ; 01e74: v_pk_add_f32 v[94:95], v[4:5], v[94:95]
    dd 0xcc294060, 0x1a02c106    ; 01e7c: v_pk_add_f32 v[96:97], v[6:7], v[96:97]
    dd 0xbfc00000    ; 01e84: s_wait_loadcnt 0x0
    dd 0xcc29405c, 0x1a02b90a    ; 01e88: v_pk_add_f32 v[92:93], v[10:11], v[92:93]
    dd 0xcc29405a, 0x1a02b508    ; 01e90: v_pk_add_f32 v[90:91], v[8:9], v[90:91]
    dd 0xd6100004, 0x0205215a    ; 01e98: v_bfe_u32 v4, v90, 16, 1
    dd 0xd6100005, 0x0205215b    ; 01ea0: v_bfe_u32 v5, v91, 16, 1
    dd 0xd6100006, 0x0205215c    ; 01ea8: v_bfe_u32 v6, v92, 16, 1
    dd 0xd6100007, 0x0205215d    ; 01eb0: v_bfe_u32 v7, v93, 16, 1
    dd 0xd6100008, 0x0205215e    ; 01eb8: v_bfe_u32 v8, v94, 16, 1
    dd 0xd6550004, 0x03fe095a, 0x00007fff    ; 01ec0: v_add3_u32 v4, v90, v4, 0x7fff
    dd 0xd6550005, 0x03fe0b5b, 0x00007fff    ; 01ecc: v_add3_u32 v5, v91, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d5c, 0x00007fff    ; 01ed8: v_add3_u32 v6, v92, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f5d, 0x00007fff    ; 01ee4: v_add3_u32 v7, v93, v7, 0x7fff
    dd 0xd6550008, 0x03fe115e, 0x00007fff    ; 01ef0: v_add3_u32 v8, v94, v8, 0x7fff
    dd 0xbe8100ff, 0xffff0000    ; 01efc: s_mov_b32 s1, 0xffff0000
    dd 0xcf552090, 0x00040001, 0x09400504    ; 01f04: v_dual_lshrrev_b32 v4, 16, v4 :: v_dual_bitop2_b32 v9, s1, v5 bitop3:0x40
    dd 0xd610000a, 0x02052160    ; 01f10: v_bfe_u32 v10, v96, 16, 1
    dd 0xbe8100ff, 0xffff0000    ; 01f18: s_mov_b32 s1, 0xffff0000
    dd 0xcf552090, 0x00080001, 0x0b400708    ; 01f20: v_dual_lshrrev_b32 v8, 16, v8 :: v_dual_bitop2_b32 v11, s1, v7 bitop3:0x40
    dd 0x7c9a08ff, 0x00008000    ; 01f2c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v4
    dd 0x320c0c90    ; 01f34: v_lshrrev_b32_e32 v6, 16, v6
    dd 0xd610000c, 0x02052161    ; 01f38: v_bfe_u32 v12, v97, 16, 1
    dd 0xd655000a, 0x03fe1560, 0x00007fff    ; 01f40: v_add3_u32 v10, v96, v10, 0x7fff
    dd 0x8401871c    ; 01f4c: s_lshl_b32 s1, s28, 7
    dd 0x02080880    ; 01f50: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 01f54: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0x020a1280    ; 01f5c: v_cndmask_b32_e32 v5, 0, v9, vcc_lo
    dd 0x7c9a0cff, 0x00008000    ; 01f60: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x02120c80    ; 01f68: v_cndmask_b32_e32 v9, 0, v6, vcc_lo
    dd 0xd6100006, 0x0205215f    ; 01f6c: v_bfe_u32 v6, v95, 16, 1
    dd 0x7c820eff, 0x8000ffff    ; 01f74: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xd6550006, 0x03fe0d5f, 0x00007fff    ; 01f7c: v_add3_u32 v6, v95, v6, 0x7fff
    dd 0x020e1680    ; 01f88: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 01f8c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xd655000b, 0x03fe1961, 0x00007fff    ; 01f94: v_add3_u32 v11, v97, v12, 0x7fff
    dd 0x32141490    ; 01fa0: v_lshrrev_b32_e32 v10, 16, v10
    dd 0x36180cff, 0xffff0000    ; 01fa4: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0xcf252080, 0x6a080109, 0x07540708    ; 01fac: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v7, v9, v7 bitop3:0x54
    dd 0x7c820cff, 0x8000ffff    ; 01fb8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0xbe8300ff, 0xffff0000    ; 01fc0: s_mov_b32 s3, 0xffff0000
    dd 0xcf252080, 0x6a0c0003, 0x0d400b0c    ; 01fc8: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v13, s3, v11 bitop3:0x40
    dd 0x7c9a14ff, 0x00008000    ; 01fd4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xcf252080, 0x6a0a0108, 0x08540c0a    ; 01fdc: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v8, v8, v12 bitop3:0x54
    dd 0x7c8216ff, 0x8000ffff    ; 01fe8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v11
    dd 0x02161a80    ; 01ff0: v_cndmask_b32_e32 v11, 0, v13, vcc_lo
    dd 0xd60b000d, 0x0005ff65, 0x00000110    ; 01ff4: v_mad_u32_u24 v13, v101, 0x110, s1
    dd 0x380c0b04    ; 02000: v_or_b32_e32 v6, v4, v5
    dd 0x8b6a007e    ; 02004: s_and_b32 vcc_lo, exec_lo, s0
    dd 0xcf41210d, 0x0066010a, 0x09540b04    ; 02008: v_dual_add_nc_u32 v4, v13, v102 :: v_dual_bitop2_b32 v9, v10, v11 bitop3:0x54
    dd 0xdb7c0000, 0x00000604    ; 02014: ds_store_b128 v4, v[6:9]
    dd 0xbfa40014    ; 0201c: s_cbranch_vccnz 20
    dd 0xca220080, 0x07060282    ; 02020: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0x501c0d02    ; 02028: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 0202c: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000500e    ; 02030: global_load_b128 v[6:9], v[14:15], off offset:80
    dd 0xee05c07c, 0x0000000a, 0x0000400e    ; 0203c: global_load_b128 v[10:13], v[14:15], off offset:64
    dd 0xbfc00001    ; 02048: s_wait_loadcnt 0x1
    dd 0xcc294056, 0x1a02ad06    ; 0204c: v_pk_add_f32 v[86:87], v[6:7], v[86:87]
    dd 0xcc294058, 0x1a02b108    ; 02054: v_pk_add_f32 v[88:89], v[8:9], v[88:89]
    dd 0xbfc00000    ; 0205c: s_wait_loadcnt 0x0
    dd 0xcc294054, 0x1a02a90c    ; 02060: v_pk_add_f32 v[84:85], v[12:13], v[84:85]
    dd 0xcc294052, 0x1a02a50a    ; 02068: v_pk_add_f32 v[82:83], v[10:11], v[82:83]
    dd 0xd6100005, 0x02052152    ; 02070: v_bfe_u32 v5, v82, 16, 1
    dd 0xd6100006, 0x02052153    ; 02078: v_bfe_u32 v6, v83, 16, 1
    dd 0xd6100007, 0x02052154    ; 02080: v_bfe_u32 v7, v84, 16, 1
    dd 0xd6100008, 0x02052155    ; 02088: v_bfe_u32 v8, v85, 16, 1
    dd 0xd6100009, 0x02052156    ; 02090: v_bfe_u32 v9, v86, 16, 1
    dd 0xd6550005, 0x03fe0b52, 0x00007fff    ; 02098: v_add3_u32 v5, v82, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d53, 0x00007fff    ; 020a4: v_add3_u32 v6, v83, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f54, 0x00007fff    ; 020b0: v_add3_u32 v7, v84, v7, 0x7fff
    dd 0xd6550008, 0x03fe1155, 0x00007fff    ; 020bc: v_add3_u32 v8, v85, v8, 0x7fff
    dd 0xd6550009, 0x03fe1356, 0x00007fff    ; 020c8: v_add3_u32 v9, v86, v9, 0x7fff
    dd 0xbe8100ff, 0xffff0000    ; 020d4: s_mov_b32 s1, 0xffff0000
    dd 0xcf552090, 0x00050001, 0x0a400605    ; 020dc: v_dual_lshrrev_b32 v5, 16, v5 :: v_dual_bitop2_b32 v10, s1, v6 bitop3:0x40
    dd 0xd610000b, 0x02052158    ; 020e8: v_bfe_u32 v11, v88, 16, 1
    dd 0xbe8100ff, 0xffff0000    ; 020f0: s_mov_b32 s1, 0xffff0000
    dd 0xcf552090, 0x00090001, 0x0c400809    ; 020f8: v_dual_lshrrev_b32 v9, 16, v9 :: v_dual_bitop2_b32 v12, s1, v8 bitop3:0x40
    dd 0x7c9a0aff, 0x00008000    ; 02104: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0x320e0e90    ; 0210c: v_lshrrev_b32_e32 v7, 16, v7
    dd 0xd610000d, 0x02052159    ; 02110: v_bfe_u32 v13, v89, 16, 1
    dd 0xd655000b, 0x03fe1758, 0x00007fff    ; 02118: v_add3_u32 v11, v88, v11, 0x7fff
    dd 0x020a0a80    ; 02124: v_cndmask_b32_e32 v5, 0, v5, vcc_lo
    dd 0x7c820cff, 0x8000ffff    ; 02128: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0x020c1480    ; 02130: v_cndmask_b32_e32 v6, 0, v10, vcc_lo
    dd 0x7c9a0eff, 0x00008000    ; 02134: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v7
    dd 0xd610000a, 0x02052157    ; 0213c: v_bfe_u32 v10, v87, 16, 1
    dd 0x020e0e80    ; 02144: v_cndmask_b32_e32 v7, 0, v7, vcc_lo
    dd 0x7c8210ff, 0x8000ffff    ; 02148: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v8
    dd 0xd655000a, 0x03fe1557, 0x00007fff    ; 02150: v_add3_u32 v10, v87, v10, 0x7fff
    dd 0xcf252080, 0x6a0c0105, 0x06540608    ; 0215c: v_dual_cndmask_b32 v8, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v5, v6 bitop3:0x54
    dd 0x7c9a12ff, 0x00008000    ; 02168: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v9
    dd 0xd655000c, 0x03fe1b59, 0x00007fff    ; 02170: v_add3_u32 v12, v89, v13, 0x7fff
    dd 0xbe8100ff, 0xffff0000    ; 0217c: s_mov_b32 s1, 0xffff0000
    dd 0xcf552090, 0x000b0001, 0x0d400a0b    ; 02184: v_dual_lshrrev_b32 v11, 16, v11 :: v_dual_bitop2_b32 v13, s1, v10 bitop3:0x40
    dd 0xcf252080, 0x6a090107, 0x07540809    ; 02190: v_dual_cndmask_b32 v9, 0, v9, vcc_lo :: v_dual_bitop2_b32 v7, v7, v8 bitop3:0x54
    dd 0x7c8214ff, 0x8000ffff    ; 0219c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v10
    dd 0xbe8100ff, 0xffff0000    ; 021a4: s_mov_b32 s1, 0xffff0000
    dd 0xcf252080, 0x6a0d0001, 0x0e400c0a    ; 021ac: v_dual_cndmask_b32 v10, 0, v13, vcc_lo :: v_dual_bitop2_b32 v14, s1, v12 bitop3:0x40
    dd 0x7c9a16ff, 0x00008000    ; 021b8: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v11
    dd 0xcf252080, 0x6a0b0109, 0x08540a0b    ; 021c0: v_dual_cndmask_b32 v11, 0, v11, vcc_lo :: v_dual_bitop2_b32 v8, v9, v10 bitop3:0x54
    dd 0x7c8218ff, 0x8000ffff    ; 021cc: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v12
    dd 0x02181c80    ; 021d4: v_cndmask_b32_e32 v12, 0, v14, vcc_lo
    dd 0x8b6a007e    ; 021d8: s_and_b32 vcc_lo, exec_lo, s0
    dd 0x3812190b    ; 021dc: v_or_b32_e32 v9, v11, v12
    dd 0xdb7c0020, 0x00000604    ; 021e0: ds_store_b128 v4, v[6:9] offset:32
    dd 0xbfa40014    ; 021e8: s_cbranch_vccnz 20
    dd 0xca220080, 0x07060282    ; 021ec: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0x501c0d02    ; 021f4: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 021f8: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000900e    ; 021fc: global_load_b128 v[6:9], v[14:15], off offset:144
    dd 0xee05c07c, 0x0000000a, 0x0000800e    ; 02208: global_load_b128 v[10:13], v[14:15], off offset:128
    dd 0xbfc00001    ; 02214: s_wait_loadcnt 0x1
    dd 0xcc29404e, 0x1a029d06    ; 02218: v_pk_add_f32 v[78:79], v[6:7], v[78:79]
    dd 0xcc294050, 0x1a02a108    ; 02220: v_pk_add_f32 v[80:81], v[8:9], v[80:81]
    dd 0xbfc00000    ; 02228: s_wait_loadcnt 0x0
    dd 0xcc29404c, 0x1a02990c    ; 0222c: v_pk_add_f32 v[76:77], v[12:13], v[76:77]
    dd 0xcc29404a, 0x1a02950a    ; 02234: v_pk_add_f32 v[74:75], v[10:11], v[74:75]
    dd 0xd6100005, 0x0205214a    ; 0223c: v_bfe_u32 v5, v74, 16, 1
    dd 0xd6100006, 0x0205214b    ; 02244: v_bfe_u32 v6, v75, 16, 1
    dd 0xd6100007, 0x0205214c    ; 0224c: v_bfe_u32 v7, v76, 16, 1
    dd 0xd6100008, 0x0205214d    ; 02254: v_bfe_u32 v8, v77, 16, 1
    dd 0xd6100009, 0x0205214e    ; 0225c: v_bfe_u32 v9, v78, 16, 1
    dd 0xd6550005, 0x03fe0b4a, 0x00007fff    ; 02264: v_add3_u32 v5, v74, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d4b, 0x00007fff    ; 02270: v_add3_u32 v6, v75, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f4c, 0x00007fff    ; 0227c: v_add3_u32 v7, v76, v7, 0x7fff
    dd 0xd6550008, 0x03fe114d, 0x00007fff    ; 02288: v_add3_u32 v8, v77, v8, 0x7fff
    dd 0xd6550009, 0x03fe134e, 0x00007fff    ; 02294: v_add3_u32 v9, v78, v9, 0x7fff
    dd 0xbe8100ff, 0xffff0000    ; 022a0: s_mov_b32 s1, 0xffff0000
    dd 0xcf552090, 0x00050001, 0x0a400605    ; 022a8: v_dual_lshrrev_b32 v5, 16, v5 :: v_dual_bitop2_b32 v10, s1, v6 bitop3:0x40
    dd 0xd610000b, 0x02052150    ; 022b4: v_bfe_u32 v11, v80, 16, 1
    dd 0xbe8100ff, 0xffff0000    ; 022bc: s_mov_b32 s1, 0xffff0000
    dd 0xcf552090, 0x00090001, 0x0c400809    ; 022c4: v_dual_lshrrev_b32 v9, 16, v9 :: v_dual_bitop2_b32 v12, s1, v8 bitop3:0x40
    dd 0x7c9a0aff, 0x00008000    ; 022d0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0x320e0e90    ; 022d8: v_lshrrev_b32_e32 v7, 16, v7
    dd 0xd610000d, 0x02052151    ; 022dc: v_bfe_u32 v13, v81, 16, 1
    dd 0xd655000b, 0x03fe1750, 0x00007fff    ; 022e4: v_add3_u32 v11, v80, v11, 0x7fff
    dd 0x020a0a80    ; 022f0: v_cndmask_b32_e32 v5, 0, v5, vcc_lo
    dd 0x7c820cff, 0x8000ffff    ; 022f4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0x020c1480    ; 022fc: v_cndmask_b32_e32 v6, 0, v10, vcc_lo
    dd 0x7c9a0eff, 0x00008000    ; 02300: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v7
    dd 0xd610000a, 0x0205214f    ; 02308: v_bfe_u32 v10, v79, 16, 1
    dd 0x020e0e80    ; 02310: v_cndmask_b32_e32 v7, 0, v7, vcc_lo
    dd 0x7c8210ff, 0x8000ffff    ; 02314: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v8
    dd 0xd655000a, 0x03fe154f, 0x00007fff    ; 0231c: v_add3_u32 v10, v79, v10, 0x7fff
    dd 0xcf252080, 0x6a0c0105, 0x06540608    ; 02328: v_dual_cndmask_b32 v8, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v5, v6 bitop3:0x54
    dd 0x7c9a12ff, 0x00008000    ; 02334: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v9
    dd 0xd655000c, 0x03fe1b51, 0x00007fff    ; 0233c: v_add3_u32 v12, v81, v13, 0x7fff
    dd 0xbe8100ff, 0xffff0000    ; 02348: s_mov_b32 s1, 0xffff0000
    dd 0xcf552090, 0x000b0001, 0x0d400a0b    ; 02350: v_dual_lshrrev_b32 v11, 16, v11 :: v_dual_bitop2_b32 v13, s1, v10 bitop3:0x40
    dd 0xcf252080, 0x6a090107, 0x07540809    ; 0235c: v_dual_cndmask_b32 v9, 0, v9, vcc_lo :: v_dual_bitop2_b32 v7, v7, v8 bitop3:0x54
    dd 0x7c8214ff, 0x8000ffff    ; 02368: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v10
    dd 0xbe8100ff, 0xffff0000    ; 02370: s_mov_b32 s1, 0xffff0000
    dd 0xcf252080, 0x6a0d0001, 0x0e400c0a    ; 02378: v_dual_cndmask_b32 v10, 0, v13, vcc_lo :: v_dual_bitop2_b32 v14, s1, v12 bitop3:0x40
    dd 0x7c9a16ff, 0x00008000    ; 02384: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v11
    dd 0xcf252080, 0x6a0b0109, 0x08540a0b    ; 0238c: v_dual_cndmask_b32 v11, 0, v11, vcc_lo :: v_dual_bitop2_b32 v8, v9, v10 bitop3:0x54
    dd 0x7c8218ff, 0x8000ffff    ; 02398: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v12
    dd 0x02181c80    ; 023a0: v_cndmask_b32_e32 v12, 0, v14, vcc_lo
    dd 0x8b6a007e    ; 023a4: s_and_b32 vcc_lo, exec_lo, s0
    dd 0x3812190b    ; 023a8: v_or_b32_e32 v9, v11, v12
    dd 0xdb7c0040, 0x00000604    ; 023ac: ds_store_b128 v4, v[6:9] offset:64
    dd 0xbfa40014    ; 023b4: s_cbranch_vccnz 20
    dd 0xca220080, 0x07060282    ; 023b8: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0x50040d02    ; 023c0: v_add_nc_u64_e32 v[2:3], v[2:3], v[6:7]
    dd 0xbf850001    ; 023c4: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000d002    ; 023c8: global_load_b128 v[6:9], v[2:3], off offset:208
    dd 0xee05c07c, 0x0000000a, 0x0000c002    ; 023d4: global_load_b128 v[10:13], v[2:3], off offset:192
    dd 0xbfc00001    ; 023e0: s_wait_loadcnt 0x1
    dd 0xcc294046, 0x1a028d06    ; 023e4: v_pk_add_f32 v[70:71], v[6:7], v[70:71]
    dd 0xcc294048, 0x1a029108    ; 023ec: v_pk_add_f32 v[72:73], v[8:9], v[72:73]
    dd 0xbfc00000    ; 023f4: s_wait_loadcnt 0x0
    dd 0xcc294044, 0x1a02890c    ; 023f8: v_pk_add_f32 v[68:69], v[12:13], v[68:69]
    dd 0xcc294042, 0x1a02850a    ; 02400: v_pk_add_f32 v[66:67], v[10:11], v[66:67]
    dd 0xd6100001, 0x02052142    ; 02408: v_bfe_u32 v1, v66, 16, 1
    dd 0xd6100002, 0x02052143    ; 02410: v_bfe_u32 v2, v67, 16, 1
    dd 0xd6100003, 0x02052144    ; 02418: v_bfe_u32 v3, v68, 16, 1
    dd 0xd6100005, 0x02052145    ; 02420: v_bfe_u32 v5, v69, 16, 1
    dd 0xd6100006, 0x02052146    ; 02428: v_bfe_u32 v6, v70, 16, 1
    dd 0xd6550001, 0x03fe0342, 0x00007fff    ; 02430: v_add3_u32 v1, v66, v1, 0x7fff
    dd 0xd6550002, 0x03fe0543, 0x00007fff    ; 0243c: v_add3_u32 v2, v67, v2, 0x7fff
    dd 0xd6550003, 0x03fe0744, 0x00007fff    ; 02448: v_add3_u32 v3, v68, v3, 0x7fff
    dd 0xd6550005, 0x03fe0b45, 0x00007fff    ; 02454: v_add3_u32 v5, v69, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d46, 0x00007fff    ; 02460: v_add3_u32 v6, v70, v6, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 0246c: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00010000, 0x07400201    ; 02474: v_dual_lshrrev_b32 v1, 16, v1 :: v_dual_bitop2_b32 v7, s0, v2 bitop3:0x40
    dd 0xd6100008, 0x02052148    ; 02480: v_bfe_u32 v8, v72, 16, 1
    dd 0xd610000a, 0x02052149    ; 02488: v_bfe_u32 v10, v73, 16, 1
    dd 0x36120aff, 0xffff0000    ; 02490: v_and_b32_e32 v9, 0xffff0000, v5
    dd 0x7c9a02ff, 0x00008000    ; 02498: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v1
    dd 0x32060690    ; 024a0: v_lshrrev_b32_e32 v3, 16, v3
    dd 0xd6550008, 0x03fe1148, 0x00007fff    ; 024a4: v_add3_u32 v8, v72, v8, 0x7fff
    dd 0xca6a0280, 0x01060c90    ; 024b0: v_dual_cndmask_b32 v1, 0, v1 :: v_dual_lshrrev_b32 v6, 16, v6
    dd 0x7c8204ff, 0x8000ffff    ; 024b8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v2
    dd 0x02040e80    ; 024c0: v_cndmask_b32_e32 v2, 0, v7, vcc_lo
    dd 0x7c9a06ff, 0x00008000    ; 024c4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v3
    dd 0xd6100007, 0x02052147    ; 024cc: v_bfe_u32 v7, v71, 16, 1
    dd 0x02060680    ; 024d4: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 024d8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xd6550007, 0x03fe0f47, 0x00007fff    ; 024e0: v_add3_u32 v7, v71, v7, 0x7fff
    dd 0x020a1280    ; 024ec: v_cndmask_b32_e32 v5, 0, v9, vcc_lo
    dd 0x7c9a0cff, 0x00008000    ; 024f0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xd6550009, 0x03fe1549, 0x00007fff    ; 024f8: v_add3_u32 v9, v73, v10, 0x7fff
    dd 0x36140eff, 0xffff0000    ; 02504: v_and_b32_e32 v10, 0xffff0000, v7
    dd 0xca6a0c80, 0x0b081090    ; 0250c: v_dual_cndmask_b32 v11, 0, v6 :: v_dual_lshrrev_b32 v8, 16, v8
    dd 0x7c820eff, 0x8000ffff    ; 02514: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x360c12ff, 0xffff0000    ; 0251c: v_and_b32_e32 v6, 0xffff0000, v9
    dd 0xcf252080, 0x6a0a0103, 0x0754050a    ; 02524: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v7, v3, v5 bitop3:0x54
    dd 0x7c9a10ff, 0x00008000    ; 02530: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0x02181080    ; 02538: v_cndmask_b32_e32 v12, 0, v8, vcc_lo
    dd 0x7c8212ff, 0x8000ffff    ; 0253c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x3810150b    ; 02544: v_or_b32_e32 v8, v11, v10
    dd 0x02120c80    ; 02548: v_cndmask_b32_e32 v9, 0, v6, vcc_lo
    dd 0x380c0501    ; 0254c: v_or_b32_e32 v6, v1, v2
    dd 0x3812130c    ; 02550: v_or_b32_e32 v9, v12, v9
    dd 0xdb7c0060, 0x00000604    ; 02554: ds_store_b128 v4, v[6:9] offset:96
    dd 0x8c7e027e    ; 0255c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6560002, 0x00c90763    ; 02560: v_lshl_or_b32 v2, v99, 3, s50
    dd 0xcf215080, 0x00000084, 0x0f000003    ; 02568: v_dual_mov_b32 v3, 0 :: v_dual_lshrrev_b32 v15, 4, v0
    dd 0xbfc60000    ; 02574: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02578: s_barrier_signal -1
    dd 0xbe810080    ; 0257c: s_mov_b32 s1, 0
    dd 0xd6fa0002, 0x04087c2f    ; 02580: v_mad_nc_u64_u32 v[2:3], s47, s62, v[2:3]
    dd 0xbe80000f    ; 02588: s_mov_b32 s0, s15
    dd 0x84808100    ; 0258c: s_lshl_b64 s[0:1], s[0:1], 1
    dd 0xbf02800e    ; 02590: s_cmp_gt_i32 s14, 0
    dd 0x980d80c1    ; 02594: s_cselect_b32 s13, -1, 0
    dd 0xbf02810e    ; 02598: s_cmp_gt_i32 s14, 1
    dd 0x3e000481    ; 0259c: v_lshlrev_b64_e32 v[0:1], 1, v[2:3]
    dd 0x3004c684    ; 025a0: v_lshlrev_b32_e32 v2, 4, v99
    dd 0x980c80c1    ; 025a4: s_cselect_b32 s12, -1, 0
    dd 0xbf02820e    ; 025a8: s_cmp_gt_i32 s14, 2
    dd 0x980380c1    ; 025ac: s_cselect_b32 s3, -1, 0
    dd 0x50140004    ; 025b0: v_add_nc_u64_e32 v[10:11], s[4:5], v[0:1]
    dd 0x50100006    ; 025b4: v_add_nc_u64_e32 v[8:9], s[6:7], v[0:1]
    dd 0x500c0008    ; 025b8: v_add_nc_u64_e32 v[6:7], s[8:9], v[0:1]
    dd 0x5008000a    ; 025bc: v_add_nc_u64_e32 v[4:5], s[10:11], v[0:1]
    dd 0xd60b000e, 0x0409ff0f, 0x00000110    ; 025c0: v_mad_u32_u24 v14, v15, 0x110, v2
    dd 0xbf02830e    ; 025cc: s_cmp_gt_i32 s14, 3
    dd 0xbf94ffff    ; 025d0: s_barrier_wait 0xffff
    dd 0x980280c1    ; 025d4: s_cselect_b32 s2, -1, 0
    dd 0x8b6a167e    ; 025d8: s_and_b32 vcc_lo, exec_lo, s22
    dd 0xbfa30162    ; 025dc: s_cbranch_vccz 354
    dd 0x4a1e1e22    ; 025e0: v_add_nc_u32_e32 v15, s34, v15
    dd 0xdbfc0000, 0x0000000e    ; 025e4: ds_load_b128 v[0:3], v14
    dd 0x8b047e0d    ; 025ec: s_and_b32 s4, s13, exec_lo
    dd 0xd6fa000c, 0x02021e00    ; 025f0: v_mad_nc_u64_u32 v[12:13], s0, v15, 0
    dd 0xd635000d, 0x04361e01    ; 025f8: v_mad_u32 v13, s1, v15, v13
    dd 0xbfa10005    ; 02600: s_cbranch_scc0 5
    dd 0x5020150c    ; 02604: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 02608: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0260c: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e0c    ; 02618: s_and_b32 s4, s12, exec_lo
    dd 0xbfa2025a    ; 0261c: s_cbranch_scc1 602
    dd 0x8b047e03    ; 02620: s_and_b32 s4, s3, exec_lo
    dd 0xbfa2025f    ; 02624: s_cbranch_scc1 607
    dd 0x8b047e02    ; 02628: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 0262c: s_cbranch_scc0 5
    dd 0x5018090c    ; 02630: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 02634: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 02638: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0x4a201e88    ; 02644: v_add_nc_u32_e32 v16, 8, v15
    dd 0xbfc60000    ; 02648: s_wait_dscnt 0x0
    dd 0xdbfc0880, 0x0000000e    ; 0264c: ds_load_b128 v[0:3], v14 offset:2176
    dd 0x8b047e0d    ; 02654: s_and_b32 s4, s13, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 02658: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xd635000d, 0x04362001    ; 02660: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10005    ; 02668: s_cbranch_scc0 5
    dd 0x5020150c    ; 0266c: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 02670: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 02674: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e0c    ; 02680: s_and_b32 s4, s12, exec_lo
    dd 0xbfa2024f    ; 02684: s_cbranch_scc1 591
    dd 0x8b047e03    ; 02688: s_and_b32 s4, s3, exec_lo
    dd 0xbfa20254    ; 0268c: s_cbranch_scc1 596
    dd 0x8b047e02    ; 02690: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 02694: s_cbranch_scc0 5
    dd 0x5018090c    ; 02698: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 0269c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 026a0: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0x4a201e90    ; 026ac: v_add_nc_u32_e32 v16, 16, v15
    dd 0xbfc60000    ; 026b0: s_wait_dscnt 0x0
    dd 0xdbfc1100, 0x0000000e    ; 026b4: ds_load_b128 v[0:3], v14 offset:4352
    dd 0x8b047e0d    ; 026bc: s_and_b32 s4, s13, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 026c0: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xd635000d, 0x04362001    ; 026c8: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10005    ; 026d0: s_cbranch_scc0 5
    dd 0x5020150c    ; 026d4: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 026d8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 026dc: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e0c    ; 026e8: s_and_b32 s4, s12, exec_lo
    dd 0xbfa20244    ; 026ec: s_cbranch_scc1 580
    dd 0x8b047e03    ; 026f0: s_and_b32 s4, s3, exec_lo
    dd 0xbfa20249    ; 026f4: s_cbranch_scc1 585
    dd 0x8b047e02    ; 026f8: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 026fc: s_cbranch_scc0 5
    dd 0x5018090c    ; 02700: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 02704: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 02708: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0x4a1e1e98    ; 02714: v_add_nc_u32_e32 v15, 24, v15
    dd 0xbfc60000    ; 02718: s_wait_dscnt 0x0
    dd 0xdbfc1980, 0x0000000e    ; 0271c: ds_load_b128 v[0:3], v14 offset:6528
    dd 0xd6fa000c, 0x02021e00    ; 02724: v_mad_nc_u64_u32 v[12:13], s0, v15, 0
    dd 0x8b007e0d    ; 0272c: s_and_b32 s0, s13, exec_lo
    dd 0xd635000d, 0x04361e01    ; 02730: v_mad_u32 v13, s1, v15, v13
    dd 0xbfa10005    ; 02738: s_cbranch_scc0 5
    dd 0x5014150c    ; 0273c: v_add_nc_u64_e32 v[10:11], v[12:13], v[10:11]
    dd 0xbfc60000    ; 02740: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000a    ; 02744: global_store_b128 v[10:11], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e0c    ; 02750: s_and_b32 s0, s12, exec_lo
    dd 0xbfa20239    ; 02754: s_cbranch_scc1 569
    dd 0x8b007e03    ; 02758: s_and_b32 s0, s3, exec_lo
    dd 0xbfa2023e    ; 0275c: s_cbranch_scc1 574
    dd 0x8b007e02    ; 02760: s_and_b32 s0, s2, exec_lo
    dd 0xbfa20243    ; 02764: s_cbranch_scc1 579
    dd 0xbfa00247    ; 02768: s_branch 583
    dd 0xd60b0004, 0x0411ff01, 0x00000090    ; 0276c: v_mad_u32_u24 v4, v1, 0x90, v4
    dd 0xbe84007e    ; 02778: s_mov_b32 s4, exec_lo
    dd 0x7d980221    ; 0277c: v_cmpx_gt_u32_e32 s33, v1
    dd 0xbfa50009    ; 02780: s_cbranch_execz 9
    dd 0xdbfc0000, 0x06000004    ; 02784: ds_load_b128 v[6:9], v4
    dd 0x4a0a0222    ; 0278c: v_add_nc_u32_e32 v5, s34, v1
    dd 0xd6fa000a, 0x040a0a00    ; 02790: v_mad_nc_u64_u32 v[10:11], s0, v5, v[2:3]
    dd 0xbfc60000    ; 02798: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 0279c: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 027a8: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 027ac: s_or_b32 exec_lo, exec_lo, s4
    dd 0x38020290    ; 027b0: v_or_b32_e32 v1, 16, v1
    dd 0xbe84007e    ; 027b4: s_mov_b32 s4, exec_lo
    dd 0x7d980221    ; 027b8: v_cmpx_gt_u32_e32 s33, v1
    dd 0xbfa50009    ; 027bc: s_cbranch_execz 9
    dd 0xdbfc0900, 0x04000004    ; 027c0: ds_load_b128 v[4:7], v4 offset:2304
    dd 0x4a020222    ; 027c8: v_add_nc_u32_e32 v1, s34, v1
    dd 0xd6fa0002, 0x040a0200    ; 027cc: v_mad_nc_u64_u32 v[2:3], s0, v1, v[2:3]
    dd 0xbfc60000    ; 027d4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000002    ; 027d8: global_store_b128 v[2:3], v[4:7], off
    dd 0xbfc50000    ; 027e4: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 027e8: s_or_b32 exec_lo, exec_lo, s4
    dd 0x8980a021    ; 027ec: s_min_u32 s0, s33, 32
    dd 0x7c980000    ; 027f0: v_cmp_gt_u32_e32 vcc_lo, s0, v0
    dd 0xbe80206a    ; 027f4: s_and_saveexec_b32 s0, vcc_lo
    dd 0xbfa50223    ; 027f8: s_cbranch_execz 547
    dd 0xcf452082, 0x00000022, 0x00540001    ; 027fc: v_dual_lshlrev_b32 v1, 2, v0 :: v_dual_bitop2_b32 v0, s34, v0 bitop3:0x54
    dd 0xd8d81200, 0x02000001    ; 02808: ds_load_b32 v2, v1 offset:4608
    dd 0xd6fa0000, 0x000a0001    ; 02810: v_mad_nc_u64_u32 v[0:1], s1, v0, s[2:3]
    dd 0xbfc60000    ; 02818: s_wait_dscnt 0x0
    dd 0xee06807c, 0x01000000, 0x00000000    ; 0281c: global_store_b32 v[0:1], v2, off
    dd 0xbfb60003    ; 02828: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 0282c: s_endpgm
    dd 0x1602c6ff, 0x00000210    ; 02830: v_mul_u32_u24_e32 v1, 0x210, v99
    dd 0xca220080, 0x65020c85    ; 02838: v_dual_mov_b32 v101, 0 :: v_dual_lshlrev_b32 v2, 5, v6
    dd 0xb8230210    ; 02840: s_mulk_i32 s35, 0x210
    dd 0xbeb30080    ; 02844: s_mov_b32 s51, 0
    dd 0x87802315    ; 02848: s_lshl2_add_u32 s0, s21, s35
    dd 0x84828232    ; 0284c: s_lshl_b64 s[2:3], s[50:51], 2
    dd 0xd6550001, 0x040a0200    ; 02850: v_add3_u32 v1, s0, v1, v2
    dd 0xaa803e3c    ; 02858: s_mul_u64 s[0:1], s[60:61], s[62:63]
    dd 0x32040085    ; 0285c: v_lshrrev_b32_e32 v2, 5, v0
    dd 0xdb7c0000, 0x00005a01    ; 02860: ds_store_b128 v1, v[90:93]
    dd 0xdb7c0010, 0x00005e01    ; 02868: ds_store_b128 v1, v[94:97] offset:16
    dd 0xdb7c0040, 0x00005201    ; 02870: ds_store_b128 v1, v[82:85] offset:64
    dd 0xdb7c0050, 0x00005601    ; 02878: ds_store_b128 v1, v[86:89] offset:80
    dd 0xdb7c0080, 0x00004a01    ; 02880: ds_store_b128 v1, v[74:77] offset:128
    dd 0xdb7c0090, 0x00004e01    ; 02888: ds_store_b128 v1, v[78:81] offset:144
    dd 0xdb7c00c0, 0x00004201    ; 02890: ds_store_b128 v1, v[66:69] offset:192
    dd 0xdb7c00d0, 0x00004601    ; 02898: ds_store_b128 v1, v[70:73] offset:208
    dd 0xbfc60000    ; 028a0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 028a4: s_barrier_signal -1
    dd 0x84808200    ; 028a8: s_lshl_b64 s[0:1], s[0:1], 2
    dd 0x8b6a167e    ; 028ac: s_and_b32 vcc_lo, exec_lo, s22
    dd 0xa980002c    ; 028b0: s_add_nc_u64 s[0:1], s[44:45], s[0:1]
    dd 0xa9800200    ; 028b4: s_add_nc_u64 s[0:1], s[0:1], s[2:3]
    dd 0x5000c800    ; 028b8: v_add_nc_u64_e32 v[0:1], s[0:1], v[100:101]
    dd 0xbf94ffff    ; 028bc: s_barrier_wait 0xffff
    dd 0xbfa30127    ; 028c0: s_cbranch_vccz 295
    dd 0xcf412022, 0x00020022, 0x03540228    ; 028c4: v_dual_add_nc_u32 v40, s34, v2 :: v_dual_bitop2_b32 v3, s34, v2 bitop3:0x54
    dd 0xd60b0020, 0x0591ff02, 0x00000210    ; 028d0: v_mad_u32_u24 v32, v2, 0x210, v100
    dd 0xdbfc2100, 0x12000020    ; 028dc: ds_load_b128 v[18:21], v32 offset:8448
    dd 0xdbfc2940, 0x16000020    ; 028e4: ds_load_b128 v[22:25], v32 offset:10560
    dd 0xcf410084, 0x00280088, 0x0b00280a    ; 028ec: v_dual_add_nc_u32 v10, 4, v40 :: v_dual_add_nc_u32 v11, 8, v40
    dd 0xd6fa001a, 0x02020631    ; 028f8: v_mad_nc_u64_u32 v[26:27], s49, v3, 0
    dd 0xdbfc0000, 0x02000020    ; 02900: ds_load_b128 v[2:5], v32
    dd 0xdbfc0840, 0x06000020    ; 02908: ds_load_b128 v[6:9], v32 offset:2112
    dd 0xcf41008c, 0x00280090, 0x2a002829    ; 02910: v_dual_add_nc_u32 v41, 12, v40 :: v_dual_add_nc_u32 v42, 16, v40
    dd 0xd6fa001c, 0x02021431    ; 0291c: v_mad_nc_u64_u32 v[28:29], s49, v10, 0
    dd 0xd6fa001e, 0x02021631    ; 02924: v_mad_nc_u64_u32 v[30:31], s49, v11, 0
    dd 0xdbfc1080, 0x0a000020    ; 0292c: ds_load_b128 v[10:13], v32 offset:4224
    dd 0xdbfc18c0, 0x0e000020    ; 02934: ds_load_b128 v[14:17], v32 offset:6336
    dd 0xcf410094, 0x00280098, 0x2e00282c    ; 0293c: v_dual_add_nc_u32 v44, 20, v40 :: v_dual_add_nc_u32 v46, 24, v40
    dd 0xd6520022, 0x0401051a    ; 02948: v_lshl_add_u64 v[34:35], v[26:27], 2, v[0:1]
    dd 0x4a60509c    ; 02950: v_add_nc_u32_e32 v48, 28, v40
    dd 0xd6fa0028, 0x02025231    ; 02954: v_mad_nc_u64_u32 v[40:41], s49, v41, 0
    dd 0xd6520024, 0x0401051c    ; 0295c: v_lshl_add_u64 v[36:37], v[28:29], 2, v[0:1]
    dd 0xd6520026, 0x0401051e    ; 02964: v_lshl_add_u64 v[38:39], v[30:31], 2, v[0:1]
    dd 0xdbfc3180, 0x1a000020    ; 0296c: ds_load_b128 v[26:29], v32 offset:12672
    dd 0xdbfc39c0, 0x1e000020    ; 02974: ds_load_b128 v[30:33], v32 offset:14784
    dd 0xd6fa002a, 0x02025431    ; 0297c: v_mad_nc_u64_u32 v[42:43], s49, v42, 0
    dd 0xd6fa002c, 0x02025831    ; 02984: v_mad_nc_u64_u32 v[44:45], s49, v44, 0
    dd 0xd6fa002e, 0x02025c31    ; 0298c: v_mad_nc_u64_u32 v[46:47], s49, v46, 0
    dd 0xd6fa0030, 0x02026031    ; 02994: v_mad_nc_u64_u32 v[48:49], s49, v48, 0
    dd 0xbfc60005    ; 0299c: s_wait_dscnt 0x5
    dd 0xee07407c, 0x01000000, 0x00000022    ; 029a0: global_store_b128 v[34:35], v[2:5], off
    dd 0xbfc60004    ; 029ac: s_wait_dscnt 0x4
    dd 0xee07407c, 0x03000000, 0x00000024    ; 029b0: global_store_b128 v[36:37], v[6:9], off
    dd 0xbfc60003    ; 029bc: s_wait_dscnt 0x3
    dd 0xee07407c, 0x05000000, 0x00000026    ; 029c0: global_store_b128 v[38:39], v[10:13], off
    dd 0xbfc50002    ; 029cc: s_wait_xcnt 0x2
    dd 0xd6520002, 0x04010528    ; 029d0: v_lshl_add_u64 v[2:3], v[40:41], 2, v[0:1]
    dd 0xd6520004, 0x0401052a    ; 029d8: v_lshl_add_u64 v[4:5], v[42:43], 2, v[0:1]
    dd 0xbfc50001    ; 029e0: s_wait_xcnt 0x1
    dd 0xd6520006, 0x0401052c    ; 029e4: v_lshl_add_u64 v[6:7], v[44:45], 2, v[0:1]
    dd 0xd6520008, 0x0401052e    ; 029ec: v_lshl_add_u64 v[8:9], v[46:47], 2, v[0:1]
    dd 0xd6520000, 0x04010530    ; 029f4: v_lshl_add_u64 v[0:1], v[48:49], 2, v[0:1]
    dd 0xbfc60002    ; 029fc: s_wait_dscnt 0x2
    dd 0xbf850002    ; 02a00: s_clause 0x2
    dd 0xee07407c, 0x07000000, 0x00000002    ; 02a04: global_store_b128 v[2:3], v[14:17], off
    dd 0xee07407c, 0x09000000, 0x00000004    ; 02a10: global_store_b128 v[4:5], v[18:21], off
    dd 0xee07407c, 0x0b000000, 0x00000006    ; 02a1c: global_store_b128 v[6:7], v[22:25], off
    dd 0xbfc60001    ; 02a28: s_wait_dscnt 0x1
    dd 0xee07407c, 0x0d000000, 0x00000008    ; 02a2c: global_store_b128 v[8:9], v[26:29], off
    dd 0xbfc60000    ; 02a38: s_wait_dscnt 0x0
    dd 0xee07407c, 0x0f000000, 0x00000000    ; 02a3c: global_store_b128 v[0:1], v[30:33], off
    dd 0xbfb60003    ; 02a48: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 02a4c: s_endpgm
    dd 0xd60b0002, 0x0409ff04, 0x00000110    ; 02a50: v_mad_u32_u24 v2, v4, 0x110, v2
    dd 0xbe80007e    ; 02a5c: s_mov_b32 s0, exec_lo
    dd 0x7d980821    ; 02a60: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000b    ; 02a64: s_cbranch_execz 11
    dd 0xdbfc0000, 0x06000002    ; 02a68: ds_load_b128 v[6:9], v2
    dd 0x4a060822    ; 02a70: v_add_nc_u32_e32 v3, s34, v4
    dd 0xd6fa000a, 0x02020631    ; 02a74: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401030a    ; 02a7c: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xbfc60000    ; 02a84: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 02a88: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 02a94: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 02a98: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060888    ; 02a9c: v_or_b32_e32 v3, 8, v4
    dd 0xbe80007e    ; 02aa0: s_mov_b32 s0, exec_lo
    dd 0x7d980621    ; 02aa4: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000b    ; 02aa8: s_cbranch_execz 11
    dd 0xdbfc0880, 0x06000002    ; 02aac: ds_load_b128 v[6:9], v2 offset:2176
    dd 0x4a060622    ; 02ab4: v_add_nc_u32_e32 v3, s34, v3
    dd 0xd6fa000a, 0x02020631    ; 02ab8: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401030a    ; 02ac0: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xbfc60000    ; 02ac8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 02acc: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 02ad8: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 02adc: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060890    ; 02ae0: v_or_b32_e32 v3, 16, v4
    dd 0xbe80007e    ; 02ae4: s_mov_b32 s0, exec_lo
    dd 0x7d980621    ; 02ae8: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000b    ; 02aec: s_cbranch_execz 11
    dd 0xdbfc1100, 0x06000002    ; 02af0: ds_load_b128 v[6:9], v2 offset:4352
    dd 0x4a060622    ; 02af8: v_add_nc_u32_e32 v3, s34, v3
    dd 0xd6fa000a, 0x02020631    ; 02afc: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401030a    ; 02b04: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xbfc60000    ; 02b0c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 02b10: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 02b1c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 02b20: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060898    ; 02b24: v_or_b32_e32 v3, 24, v4
    dd 0xbe80007e    ; 02b28: s_mov_b32 s0, exec_lo
    dd 0x7d980621    ; 02b2c: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa50155    ; 02b30: s_cbranch_execz 341
    dd 0xdbfc1980, 0x04000002    ; 02b34: ds_load_b128 v[4:7], v2 offset:6528
    dd 0x4a040622    ; 02b3c: v_add_nc_u32_e32 v2, s34, v3
    dd 0xd6fa0002, 0x02020431    ; 02b40: v_mad_nc_u64_u32 v[2:3], s49, v2, 0
    dd 0xd6520000, 0x04010302    ; 02b48: v_lshl_add_u64 v[0:1], v[2:3], 1, v[0:1]
    dd 0xbfc60000    ; 02b50: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000000    ; 02b54: global_store_b128 v[0:1], v[4:7], off
    dd 0xbfb60003    ; 02b60: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 02b64: s_endpgm
    dd 0xbe84007e    ; 02b68: s_mov_b32 s4, exec_lo
    dd 0x7d981e21    ; 02b6c: v_cmpx_gt_u32_e32 s33, v15
    dd 0xbfa5001a    ; 02b70: s_cbranch_execz 26
    dd 0x4a201e22    ; 02b74: v_add_nc_u32_e32 v16, s34, v15
    dd 0xdbfc0000, 0x0000000e    ; 02b78: ds_load_b128 v[0:3], v14
    dd 0x8b057e0d    ; 02b80: s_and_b32 s5, s13, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 02b84: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xd635000d, 0x04362001    ; 02b8c: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10005    ; 02b94: s_cbranch_scc0 5
    dd 0x5020150c    ; 02b98: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 02b9c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 02ba0: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e0c    ; 02bac: s_and_b32 s5, s12, exec_lo
    dd 0xbfa20137    ; 02bb0: s_cbranch_scc1 311
    dd 0x8b057e03    ; 02bb4: s_and_b32 s5, s3, exec_lo
    dd 0xbfa2013c    ; 02bb8: s_cbranch_scc1 316
    dd 0x8b057e02    ; 02bbc: s_and_b32 s5, s2, exec_lo
    dd 0xbfa10005    ; 02bc0: s_cbranch_scc0 5
    dd 0x5018090c    ; 02bc4: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 02bc8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 02bcc: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 02bd8: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 02bdc: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 02be0: s_wait_dscnt 0x0
    dd 0x38001e88    ; 02be4: v_or_b32_e32 v0, 8, v15
    dd 0xbe84007e    ; 02be8: s_mov_b32 s4, exec_lo
    dd 0x7d980021    ; 02bec: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa5001a    ; 02bf0: s_cbranch_execz 26
    dd 0x4a200022    ; 02bf4: v_add_nc_u32_e32 v16, s34, v0
    dd 0xdbfc0880, 0x0000000e    ; 02bf8: ds_load_b128 v[0:3], v14 offset:2176
    dd 0x8b057e0d    ; 02c00: s_and_b32 s5, s13, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 02c04: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xd635000d, 0x04362001    ; 02c0c: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10005    ; 02c14: s_cbranch_scc0 5
    dd 0x5020150c    ; 02c18: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 02c1c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 02c20: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e0c    ; 02c2c: s_and_b32 s5, s12, exec_lo
    dd 0xbfa20126    ; 02c30: s_cbranch_scc1 294
    dd 0x8b057e03    ; 02c34: s_and_b32 s5, s3, exec_lo
    dd 0xbfa2012b    ; 02c38: s_cbranch_scc1 299
    dd 0x8b057e02    ; 02c3c: s_and_b32 s5, s2, exec_lo
    dd 0xbfa10005    ; 02c40: s_cbranch_scc0 5
    dd 0x5018090c    ; 02c44: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 02c48: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 02c4c: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 02c58: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 02c5c: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 02c60: s_wait_dscnt 0x0
    dd 0x38001e90    ; 02c64: v_or_b32_e32 v0, 16, v15
    dd 0xbe84007e    ; 02c68: s_mov_b32 s4, exec_lo
    dd 0x7d980021    ; 02c6c: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa5001a    ; 02c70: s_cbranch_execz 26
    dd 0x4a200022    ; 02c74: v_add_nc_u32_e32 v16, s34, v0
    dd 0xdbfc1100, 0x0000000e    ; 02c78: ds_load_b128 v[0:3], v14 offset:4352
    dd 0x8b057e0d    ; 02c80: s_and_b32 s5, s13, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 02c84: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xd635000d, 0x04362001    ; 02c8c: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10005    ; 02c94: s_cbranch_scc0 5
    dd 0x5020150c    ; 02c98: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 02c9c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 02ca0: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e0c    ; 02cac: s_and_b32 s5, s12, exec_lo
    dd 0xbfa20115    ; 02cb0: s_cbranch_scc1 277
    dd 0x8b057e03    ; 02cb4: s_and_b32 s5, s3, exec_lo
    dd 0xbfa2011a    ; 02cb8: s_cbranch_scc1 282
    dd 0x8b057e02    ; 02cbc: s_and_b32 s5, s2, exec_lo
    dd 0xbfa10005    ; 02cc0: s_cbranch_scc0 5
    dd 0x5018090c    ; 02cc4: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 02cc8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 02ccc: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 02cd8: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 02cdc: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 02ce0: s_wait_dscnt 0x0
    dd 0x38001e98    ; 02ce4: v_or_b32_e32 v0, 24, v15
    dd 0xbe84007e    ; 02ce8: s_mov_b32 s4, exec_lo
    dd 0x7d980021    ; 02cec: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa500e5    ; 02cf0: s_cbranch_execz 229
    dd 0x4a1e0022    ; 02cf4: v_add_nc_u32_e32 v15, s34, v0
    dd 0xdbfc1980, 0x0000000e    ; 02cf8: ds_load_b128 v[0:3], v14 offset:6528
    dd 0xd6fa000c, 0x02021e00    ; 02d00: v_mad_nc_u64_u32 v[12:13], s0, v15, 0
    dd 0x8b007e0d    ; 02d08: s_and_b32 s0, s13, exec_lo
    dd 0xd635000d, 0x04361e01    ; 02d0c: v_mad_u32 v13, s1, v15, v13
    dd 0xbfa10005    ; 02d14: s_cbranch_scc0 5
    dd 0x5014150c    ; 02d18: v_add_nc_u64_e32 v[10:11], v[12:13], v[10:11]
    dd 0xbfc60000    ; 02d1c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000a    ; 02d20: global_store_b128 v[10:11], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e0c    ; 02d2c: s_and_b32 s0, s12, exec_lo
    dd 0xbfa20104    ; 02d30: s_cbranch_scc1 260
    dd 0x8b007e03    ; 02d34: s_and_b32 s0, s3, exec_lo
    dd 0xbfa20109    ; 02d38: s_cbranch_scc1 265
    dd 0x8b007e02    ; 02d3c: s_and_b32 s0, s2, exec_lo
    dd 0xbfa10005    ; 02d40: s_cbranch_scc0 5
    dd 0x5008090c    ; 02d44: v_add_nc_u64_e32 v[4:5], v[12:13], v[4:5]
    dd 0xbfc60000    ; 02d48: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000004    ; 02d4c: global_store_b128 v[4:5], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 02d58: s_wait_xcnt 0x0
    dd 0xbfb00000    ; 02d5c: s_endpgm
    dd 0xd60b0003, 0x0591ff02, 0x00000210    ; 02d60: v_mad_u32_u24 v3, v2, 0x210, v100
    dd 0xbe80007e    ; 02d6c: s_mov_b32 s0, exec_lo
    dd 0x7d980421    ; 02d70: v_cmpx_gt_u32_e32 s33, v2
    dd 0xbfa5000b    ; 02d74: s_cbranch_execz 11
    dd 0xdbfc0000, 0x04000003    ; 02d78: ds_load_b128 v[4:7], v3
    dd 0x38100422    ; 02d80: v_or_b32_e32 v8, s34, v2
    dd 0xd6fa0008, 0x02021031    ; 02d84: v_mad_nc_u64_u32 v[8:9], s49, v8, 0
    dd 0xd6520008, 0x04010508    ; 02d8c: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 02d94: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 02d98: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 02da4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 02da8: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38080484    ; 02dac: v_or_b32_e32 v4, 4, v2
    dd 0xbe80007e    ; 02db0: s_mov_b32 s0, exec_lo
    dd 0x7d980821    ; 02db4: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000b    ; 02db8: s_cbranch_execz 11
    dd 0xdbfc0840, 0x06000003    ; 02dbc: ds_load_b128 v[6:9], v3 offset:2112
    dd 0x4a080822    ; 02dc4: v_add_nc_u32_e32 v4, s34, v4
    dd 0xd6fa0004, 0x02020831    ; 02dc8: v_mad_nc_u64_u32 v[4:5], s49, v4, 0
    dd 0xd6520004, 0x04010504    ; 02dd0: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 02dd8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 02ddc: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 02de8: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 02dec: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38080488    ; 02df0: v_or_b32_e32 v4, 8, v2
    dd 0xbe80007e    ; 02df4: s_mov_b32 s0, exec_lo
    dd 0x7d980821    ; 02df8: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000b    ; 02dfc: s_cbranch_execz 11
    dd 0xdbfc1080, 0x06000003    ; 02e00: ds_load_b128 v[6:9], v3 offset:4224
    dd 0x4a080822    ; 02e08: v_add_nc_u32_e32 v4, s34, v4
    dd 0xd6fa0004, 0x02020831    ; 02e0c: v_mad_nc_u64_u32 v[4:5], s49, v4, 0
    dd 0xd6520004, 0x04010504    ; 02e14: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 02e1c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 02e20: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 02e2c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 02e30: s_or_b32 exec_lo, exec_lo, s0
    dd 0x3808048c    ; 02e34: v_or_b32_e32 v4, 12, v2
    dd 0xbe80007e    ; 02e38: s_mov_b32 s0, exec_lo
    dd 0x7d980821    ; 02e3c: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000b    ; 02e40: s_cbranch_execz 11
    dd 0xdbfc18c0, 0x06000003    ; 02e44: ds_load_b128 v[6:9], v3 offset:6336
    dd 0x4a080822    ; 02e4c: v_add_nc_u32_e32 v4, s34, v4
    dd 0xd6fa0004, 0x02020831    ; 02e50: v_mad_nc_u64_u32 v[4:5], s49, v4, 0
    dd 0xd6520004, 0x04010504    ; 02e58: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 02e60: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 02e64: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 02e70: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 02e74: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38080490    ; 02e78: v_or_b32_e32 v4, 16, v2
    dd 0xbe80007e    ; 02e7c: s_mov_b32 s0, exec_lo
    dd 0x7d980821    ; 02e80: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000b    ; 02e84: s_cbranch_execz 11
    dd 0xdbfc2100, 0x06000003    ; 02e88: ds_load_b128 v[6:9], v3 offset:8448
    dd 0x4a080822    ; 02e90: v_add_nc_u32_e32 v4, s34, v4
    dd 0xd6fa0004, 0x02020831    ; 02e94: v_mad_nc_u64_u32 v[4:5], s49, v4, 0
    dd 0xd6520004, 0x04010504    ; 02e9c: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 02ea4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 02ea8: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 02eb4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 02eb8: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38080494    ; 02ebc: v_or_b32_e32 v4, 20, v2
    dd 0xbe80007e    ; 02ec0: s_mov_b32 s0, exec_lo
    dd 0x7d980821    ; 02ec4: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000b    ; 02ec8: s_cbranch_execz 11
    dd 0xdbfc2940, 0x06000003    ; 02ecc: ds_load_b128 v[6:9], v3 offset:10560
    dd 0x4a080822    ; 02ed4: v_add_nc_u32_e32 v4, s34, v4
    dd 0xd6fa0004, 0x02020831    ; 02ed8: v_mad_nc_u64_u32 v[4:5], s49, v4, 0
    dd 0xd6520004, 0x04010504    ; 02ee0: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 02ee8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 02eec: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 02ef8: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 02efc: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38080498    ; 02f00: v_or_b32_e32 v4, 24, v2
    dd 0xbe80007e    ; 02f04: s_mov_b32 s0, exec_lo
    dd 0x7d980821    ; 02f08: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000b    ; 02f0c: s_cbranch_execz 11
    dd 0xdbfc3180, 0x06000003    ; 02f10: ds_load_b128 v[6:9], v3 offset:12672
    dd 0x4a080822    ; 02f18: v_add_nc_u32_e32 v4, s34, v4
    dd 0xd6fa0004, 0x02020831    ; 02f1c: v_mad_nc_u64_u32 v[4:5], s49, v4, 0
    dd 0xd6520004, 0x04010504    ; 02f24: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 02f2c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 02f30: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 02f3c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 02f40: s_or_b32 exec_lo, exec_lo, s0
    dd 0x3804049c    ; 02f44: v_or_b32_e32 v2, 28, v2
    dd 0xbe80007e    ; 02f48: s_mov_b32 s0, exec_lo
    dd 0x7d980421    ; 02f4c: v_cmpx_gt_u32_e32 s33, v2
    dd 0xbfa5004d    ; 02f50: s_cbranch_execz 77
    dd 0xdbfc39c0, 0x04000003    ; 02f54: ds_load_b128 v[4:7], v3 offset:14784
    dd 0x4a040422    ; 02f5c: v_add_nc_u32_e32 v2, s34, v2
    dd 0xd6fa0002, 0x02020431    ; 02f60: v_mad_nc_u64_u32 v[2:3], s49, v2, 0
    dd 0xd6520000, 0x04010502    ; 02f68: v_lshl_add_u64 v[0:1], v[2:3], 2, v[0:1]
    dd 0xbfc60000    ; 02f70: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000000    ; 02f74: global_store_b128 v[0:1], v[4:7], off
    dd 0xbfb60003    ; 02f80: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 02f84: s_endpgm
    dd 0x5020110c    ; 02f88: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 02f8c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 02f90: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 02f9c: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1fda1    ; 02fa0: s_cbranch_scc0 64929
    dd 0x50200d0c    ; 02fa4: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 02fa8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 02fac: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 02fb8: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2fd9c    ; 02fbc: s_cbranch_scc1 64924
    dd 0xbfa0fda0    ; 02fc0: s_branch 64928
    dd 0x5020110c    ; 02fc4: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 02fc8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 02fcc: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 02fd8: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1fdac    ; 02fdc: s_cbranch_scc0 64940
    dd 0x50200d0c    ; 02fe0: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 02fe4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 02fe8: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 02ff4: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2fda7    ; 02ff8: s_cbranch_scc1 64935
    dd 0xbfa0fdab    ; 02ffc: s_branch 64939
    dd 0x5020110c    ; 03000: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 03004: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 03008: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 03014: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1fdb7    ; 03018: s_cbranch_scc0 64951
    dd 0x50200d0c    ; 0301c: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 03020: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 03024: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 03030: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2fdb2    ; 03034: s_cbranch_scc1 64946
    dd 0xbfa0fdb6    ; 03038: s_branch 64950
    dd 0x5010110c    ; 0303c: v_add_nc_u64_e32 v[8:9], v[12:13], v[8:9]
    dd 0xbfc60000    ; 03040: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000008    ; 03044: global_store_b128 v[8:9], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e03    ; 03050: s_and_b32 s0, s3, exec_lo
    dd 0xbfa1fdc2    ; 03054: s_cbranch_scc0 64962
    dd 0x500c0d0c    ; 03058: v_add_nc_u64_e32 v[6:7], v[12:13], v[6:7]
    dd 0xbfc60000    ; 0305c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000006    ; 03060: global_store_b128 v[6:7], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e02    ; 0306c: s_and_b32 s0, s2, exec_lo
    dd 0xbfa10005    ; 03070: s_cbranch_scc0 5
    dd 0x5008090c    ; 03074: v_add_nc_u64_e32 v[4:5], v[12:13], v[4:5]
    dd 0xbfc60000    ; 03078: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000004    ; 0307c: global_store_b128 v[4:5], v[0:3], off scope:SCOPE_SYS
    dd 0xbfb60003    ; 03088: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 0308c: s_endpgm
    dd 0x5020110c    ; 03090: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 03094: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 03098: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e03    ; 030a4: s_and_b32 s5, s3, exec_lo
    dd 0xbfa1fec4    ; 030a8: s_cbranch_scc0 65220
    dd 0x50200d0c    ; 030ac: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 030b0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 030b4: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e02    ; 030c0: s_and_b32 s5, s2, exec_lo
    dd 0xbfa2febf    ; 030c4: s_cbranch_scc1 65215
    dd 0xbfa0fec3    ; 030c8: s_branch 65219
    dd 0x5020110c    ; 030cc: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 030d0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 030d4: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e03    ; 030e0: s_and_b32 s5, s3, exec_lo
    dd 0xbfa1fed5    ; 030e4: s_cbranch_scc0 65237
    dd 0x50200d0c    ; 030e8: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 030ec: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 030f0: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e02    ; 030fc: s_and_b32 s5, s2, exec_lo
    dd 0xbfa2fed0    ; 03100: s_cbranch_scc1 65232
    dd 0xbfa0fed4    ; 03104: s_branch 65236
    dd 0x5020110c    ; 03108: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 0310c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 03110: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e03    ; 0311c: s_and_b32 s5, s3, exec_lo
    dd 0xbfa1fee6    ; 03120: s_cbranch_scc0 65254
    dd 0x50200d0c    ; 03124: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 03128: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0312c: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e02    ; 03138: s_and_b32 s5, s2, exec_lo
    dd 0xbfa2fee1    ; 0313c: s_cbranch_scc1 65249
    dd 0xbfa0fee5    ; 03140: s_branch 65253
    dd 0x5010110c    ; 03144: v_add_nc_u64_e32 v[8:9], v[12:13], v[8:9]
    dd 0xbfc60000    ; 03148: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000008    ; 0314c: global_store_b128 v[8:9], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e03    ; 03158: s_and_b32 s0, s3, exec_lo
    dd 0xbfa1fef7    ; 0315c: s_cbranch_scc0 65271
    dd 0x500c0d0c    ; 03160: v_add_nc_u64_e32 v[6:7], v[12:13], v[6:7]
    dd 0xbfc60000    ; 03164: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000006    ; 03168: global_store_b128 v[6:7], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e02    ; 03174: s_and_b32 s0, s2, exec_lo
    dd 0xbfa2fef2    ; 03178: s_cbranch_scc1 65266
    dd 0xbfa0fef6    ; 0317c: s_branch 65270
