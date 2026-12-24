; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; MXFP8 GEMM, 128x224 tile, ceil(M/128) x 2 workgroup cluster, 6 LDS buffers, BF16 output, filled by tensor_load_to_lds.
; Weights and row counts: C64_GEMM in host/plan/dsv41_step_plan.c.
; LDS 308544 B, kernarg 216 B, code 12628 B.
bits 64

    db 0x40, 0xb5, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0xd8, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x30, 0x06, 0x00, 0x00
    db 0x20, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

; ---- code ----
    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xbf850002    ; 0001c: s_clause 0x2
    dd 0xf4108100, 0xf8000000    ; 00020: s_load_b512 s[4:19], s[0:1], 0x0 nv
    dd 0xf4108900, 0xf8000040    ; 00028: s_load_b512 s[36:51], s[0:1], 0x40 nv
    dd 0xf4108d00, 0xf8000080    ; 00030: s_load_b512 s[52:67], s[0:1], 0x80 nv
    dd 0xbfc70000    ; 00038: s_wait_kmcnt 0x0
    dd 0x8100ff0e, 0x0000007f    ; 0003c: s_add_co_i32 s0, s14, 0x7f
    dd 0x8102ff0e, 0xfffffdff    ; 00044: s_add_co_i32 s2, s14, 0xfffffdff
    dd 0x85018700    ; 0004c: s_lshr_b32 s1, s0, 7
    dd 0xbf0aff02, 0xfffffe00    ; 00050: s_cmp_lt_u32 s2, 0xfffffe00
    dd 0x980080c1    ; 00058: s_cselect_b32 s0, -1, 0
    dd 0xbf078112    ; 0005c: s_cmp_lg_u32 s18, 1
    dd 0x980280c1    ; 00060: s_cselect_b32 s2, -1, 0
    dd 0x8c000002    ; 00064: s_or_b32 s0, s2, s0
    dd 0xbf02812e    ; 00068: s_cmp_gt_i32 s46, 1
    dd 0x980280c1    ; 0006c: s_cselect_b32 s2, -1, 0
    dd 0x8c000002    ; 00070: s_or_b32 s0, s2, s0
    dd 0xbf078113    ; 00074: s_cmp_lg_u32 s19, 1
    dd 0x980280c1    ; 00078: s_cselect_b32 s2, -1, 0
    dd 0x8c000002    ; 0007c: s_or_b32 s0, s2, s0
    dd 0xbf078030    ; 00080: s_cmp_lg_u32 s48, 0
    dd 0x980280c1    ; 00084: s_cselect_b32 s2, -1, 0
    dd 0x8103ff10, 0xffffe7ff    ; 00088: s_add_co_i32 s3, s16, 0xffffe7ff
    dd 0x8c000002    ; 00090: s_or_b32 s0, s2, s0
    dd 0xbf0aff03, 0xffffeaff    ; 00094: s_cmp_lt_u32 s3, 0xffffeaff
    dd 0x980280c1    ; 0009c: s_cselect_b32 s2, -1, 0
    dd 0x8b03ff10, 0x0000007f    ; 000a0: s_and_b32 s3, s16, 0x7f
    dd 0x8b129f0f    ; 000a8: s_and_b32 s18, s15, 31
    dd 0x8c000002    ; 000ac: s_or_b32 s0, s2, s0
    dd 0x8c020312    ; 000b0: s_or_b32 s2, s18, s3
    dd 0x980280c1    ; 000b4: s_cselect_b32 s2, -1, 0
    dd 0xb883199c    ; 000b8: s_getreg_b32 s3, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x8c000002    ; 000bc: s_or_b32 s0, s2, s0
    dd 0xbf068003    ; 000c0: s_cmp_eq_u32 s3, 0
    dd 0x980280c1    ; 000c4: s_cselect_b32 s2, -1, 0
    dd 0x8703c101    ; 000c8: s_lshl1_add_u32 s3, s1, -1
    dd 0x9312ff72, 0x0004000c    ; 000cc: s_bfe_u32 s18, ttmp6, 0x4000c
    dd 0x8c000002    ; 000d4: s_or_b32 s0, s2, s0
    dd 0xbf070312    ; 000d8: s_cmp_lg_u32 s18, s3
    dd 0x980280c1    ; 000dc: s_cselect_b32 s2, -1, 0
    dd 0x8c000002    ; 000e0: s_or_b32 s0, s2, s0
    dd 0x8b6a007e    ; 000e4: s_and_b32 vcc_lo, exec_lo, s0
    dd 0xbfa40c18    ; 000e8: s_cbranch_vccnz 3096
    dd 0xbf068080    ; 000ec: s_cmp_eq_u32 0, 0
    dd 0x7e5a0500    ; 000f0: v_readfirstlane_b32 s45, v0
    dd 0xbe804fc1    ; 000f4: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 000f8: s_barrier_wait 0xffff
    dd 0x98008081    ; 000fc: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 00100: s_cmp_lg_u32 s0, 1
    dd 0xbfa20001    ; 00104: s_cbranch_scc1 1
    dd 0xbe804ec3    ; 00108: s_barrier_signal -3
    dd 0x8b008f72    ; 0010c: s_and_b32 s0, ttmp6, 15
    dd 0x8503852d    ; 00110: s_lshr_b32 s3, s45, 5
    dd 0xbf090100    ; 00114: s_cmp_ge_u32 s0, s1
    dd 0xbf94fffd    ; 00118: s_barrier_wait 0xfffd
    dd 0x98158001    ; 0011c: s_cselect_b32 s21, s1, 0
    dd 0x98028081    ; 00120: s_cselect_b32 s2, 1, 0
    dd 0x84148175    ; 00124: s_lshl_b32 s20, ttmp9, 1
    dd 0x81931500    ; 00128: s_sub_co_i32 s19, s0, s21
    dd 0x84000181    ; 0012c: s_lshl_b32 s0, 1, s1
    dd 0x8c020214    ; 00130: s_or_b32 s2, s20, s2
    dd 0x84128713    ; 00134: s_lshl_b32 s18, s19, 7
    dd 0x8c148100    ; 00138: s_or_b32 s20, s0, 1
    dd 0xbf06802f    ; 0013c: s_cmp_eq_u32 s47, 0
    dd 0x961cff02, 0x000000e0    ; 00140: s_mul_i32 s28, s2, 0xe0
    dd 0x98192f10    ; 00148: s_cselect_b32 s25, s16, s47
    dd 0x8a821c0f    ; 0014c: s_max_u32 s2, s15, s28
    dd 0x85008510    ; 00150: s_lshr_b32 s0, s16, 5
    dd 0x81a11c02    ; 00154: s_sub_co_i32 s33, s2, s28
    dd 0x8a8f120e    ; 00158: s_max_u32 s15, s14, s18
    dd 0x851d8421    ; 0015c: s_lshr_b32 s29, s33, 4
    dd 0xbf068003    ; 00160: s_cmp_eq_u32 s3, 0
    dd 0x980280c1    ; 00164: s_cselect_b32 s2, -1, 0
    dd 0xbf08120e    ; 00168: s_cmp_gt_u32 s14, s18
    dd 0x981680c1    ; 0016c: s_cselect_b32 s22, -1, 0
    dd 0x8b021602    ; 00170: s_and_b32 s2, s2, s22
    dd 0x8b027e02    ; 00174: s_and_b32 s2, s2, exec_lo
    dd 0x98168081    ; 00178: s_cselect_b32 s22, 1, 0
    dd 0x95021501    ; 0017c: s_bfm_b32 s2, s1, s21
    dd 0xbf078116    ; 00180: s_cmp_lg_u32 s22, 1
    dd 0xbe8100c1    ; 00184: s_mov_b32 s1, -1
    dd 0xbfa10024    ; 00188: s_cbranch_scc0 36
    dd 0xbf078203    ; 0018c: s_cmp_lg_u32 s3, 2
    dd 0x980180c1    ; 00190: s_cselect_b32 s1, -1, 0
    dd 0xbf06801d    ; 00194: s_cmp_eq_u32 s29, 0
    dd 0x981580c1    ; 00198: s_cselect_b32 s21, -1, 0
    dd 0x8c010115    ; 0019c: s_or_b32 s1, s21, s1
    dd 0x8b6a017e    ; 001a0: s_and_b32 vcc_lo, exec_lo, s1
    dd 0xbfa4001c    ; 001a4: s_cbranch_vccnz 28
    dd 0xbeab0080    ; 001a8: s_mov_b32 s43, 0
    dd 0x852a851c    ; 001ac: s_lshr_b32 s42, s28, 5
    dd 0xbe81002b    ; 001b0: s_mov_b32 s1, s43
    dd 0xbeb100ff, 0x0004b000    ; 001b4: s_mov_b32 s49, 0x4b000
    dd 0xaa96002a    ; 001bc: s_mul_u64 s[22:23], s[42:43], s[0:1]
    dd 0x84018b21    ; 001c0: s_lshl_b32 s1, s33, 11
    dd 0xa9b20a16    ; 001c4: s_add_nc_u64 s[50:51], s[22:23], s[10:11]
    dd 0x8b26ff01, 0xffff0000    ; 001c8: s_and_b32 s38, s1, 0xffff0000
    dd 0x8b01ff33, 0x01ffffff    ; 001d0: s_and_b32 s1, s51, 0x1ffffff
    dd 0xbeb00081    ; 001d8: s_mov_b32 s48, 1
    dd 0x8c24ff02, 0x00200000    ; 001dc: s_or_b32 s36, s2, 0x200000
    dd 0x84259000    ; 001e4: s_lshl_b32 s37, s0, 16
    dd 0xbeaa00ff, 0x00010000    ; 001e8: s_mov_b32 s42, 0x10000
    dd 0x8c33ff01, 0x80000000    ; 001f0: s_or_b32 s51, s1, 0x80000000
    dd 0xbea80087    ; 001f8: s_mov_b32 s40, 7
    dd 0xbea700ff, 0x00c00000    ; 001fc: s_mov_b32 s39, 0xc00000
    dd 0xbea90000    ; 00204: s_mov_b32 s41, s0
    dd 0xd0710001, 0x7c000000, 0x7c7c2430    ; 00208: tensor_load_to_lds s[48:51], s[36:43]
    dd 0x7e000000    ; 00214: v_nop
    dd 0xbe810080    ; 00218: s_mov_b32 s1, 0
    dd 0x840a1314    ; 0021c: s_lshl_b32 s10, s20, s19
    dd 0x818f120f    ; 00220: s_sub_co_i32 s15, s15, s18
    dd 0x8b017e01    ; 00224: s_and_b32 s1, s1, exec_lo
    dd 0x98018081    ; 00228: s_cselect_b32 s1, 1, 0
    dd 0xbf078101    ; 0022c: s_cmp_lg_u32 s1, 1
    dd 0xbfa2001c    ; 00230: s_cbranch_scc1 28
    dd 0xbe930080    ; 00234: s_mov_b32 s19, 0
    dd 0x851a8519    ; 00238: s_lshr_b32 s26, s25, 5
    dd 0xbe9b0013    ; 0023c: s_mov_b32 s27, s19
    dd 0x84259000    ; 00240: s_lshl_b32 s37, s0, 16
    dd 0xaa961a12    ; 00244: s_mul_u64 s[22:23], s[18:19], s[26:27]
    dd 0xbe9500ff, 0x00045000    ; 00248: s_mov_b32 s21, 0x45000
    dd 0xa9960616    ; 00250: s_add_nc_u64 s[22:23], s[22:23], s[6:7]
    dd 0xbe940081    ; 00254: s_mov_b32 s20, 1
    dd 0x8b00ff17, 0x01ffffff    ; 00258: s_and_b32 s0, s23, 0x1ffffff
    dd 0x8c24ff0a, 0x00200000    ; 00260: s_or_b32 s36, s10, 0x200000
    dd 0x8426900f    ; 00268: s_lshl_b32 s38, s15, 16
    dd 0xbeaa00ff, 0x00010000    ; 0026c: s_mov_b32 s42, 0x10000
    dd 0xb0280080    ; 00274: s_movk_i32 s40, 0x80
    dd 0x8c17ff00, 0x80000000    ; 00278: s_or_b32 s23, s0, 0x80000000
    dd 0xbea700ff, 0x00c00000    ; 00280: s_mov_b32 s39, 0xc00000
    dd 0xbea9001a    ; 00288: s_mov_b32 s41, s26
    dd 0xbeab0013    ; 0028c: s_mov_b32 s43, s19
    dd 0xbfcb000a    ; 00290: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c2414    ; 00294: tensor_load_to_lds s[20:23], s[36:43]
    dd 0x7e000000    ; 002a0: v_nop
    dd 0x8b2e8103    ; 002a4: s_and_b32 s46, s3, 1
    dd 0xbeab0080    ; 002a8: s_mov_b32 s43, 0
    dd 0x8413862e    ; 002ac: s_lshl_b32 s19, s46, 6
    dd 0x9603872e    ; 002b0: s_mul_i32 s3, s46, 7
    dd 0x8c2a1213    ; 002b4: s_or_b32 s42, s19, s18
    dd 0xbe800019    ; 002b8: s_mov_b32 s0, s25
    dd 0xbe81002b    ; 002bc: s_mov_b32 s1, s43
    dd 0x850b841c    ; 002c0: s_lshr_b32 s11, s28, 4
    dd 0xaa86002a    ; 002c4: s_mul_u64 s[6:7], s[42:43], s[0:1]
    dd 0x812a0b03    ; 002c8: s_add_co_i32 s42, s3, s11
    dd 0x84008410    ; 002cc: s_lshl_b32 s0, s16, 4
    dd 0xbf08bf2d    ; 002d0: s_cmp_gt_u32 s45, 63
    dd 0xaa94002a    ; 002d4: s_mul_u64 s[20:21], s[42:43], s[0:1]
    dd 0x982280c1    ; 002d8: s_cselect_b32 s34, -1, 0
    dd 0xbf08031d    ; 002dc: s_cmp_gt_u32 s29, s3
    dd 0xbea50490    ; 002e0: s_brev_b32 s37, 16
    dd 0x982380c1    ; 002e4: s_cselect_b32 s35, -1, 0
    dd 0x8183031d    ; 002e8: s_sub_co_i32 s3, s29, s3
    dd 0x8c24ff02, 0x00200000    ; 002ec: s_or_b32 s36, s2, 0x200000
    dd 0x84269003    ; 002f4: s_lshl_b32 s38, s3, 16
    dd 0xbf08130f    ; 002f8: s_cmp_gt_u32 s15, s19
    dd 0xbea90000    ; 002fc: s_mov_b32 s41, s0
    dd 0x982c80c1    ; 00300: s_cselect_b32 s44, -1, 0
    dd 0x8180130f    ; 00304: s_sub_co_i32 s0, s15, s19
    dd 0xbea80087    ; 00308: s_mov_b32 s40, 7
    dd 0xa99e0814    ; 0030c: s_add_nc_u64 s[30:31], s[20:21], s[8:9]
    dd 0x9601ff2e, 0x00003800    ; 00310: s_mul_i32 s1, s46, 0x3800
    dd 0xbeaa00ff, 0x00010000    ; 00318: s_mov_b32 s42, 0x10000
    dd 0xbea70025    ; 00320: s_mov_b32 s39, s37
    dd 0xb82e2400    ; 00324: s_mulk_i32 s46, 0x2400
    dd 0x8c14ff0a, 0x07300000    ; 00328: s_or_b32 s20, s10, 0x7300000
    dd 0x84169000    ; 00330: s_lshl_b32 s22, s0, 16
    dd 0xbe9800c0    ; 00334: s_mov_b32 s24, 64
    dd 0xbe9500ff, 0x00800000    ; 00338: s_mov_b32 s21, 0x800000
    dd 0x8b6a227e    ; 00340: s_and_b32 vcc_lo, exec_lo, s34
    dd 0xbe8000c1    ; 00344: s_mov_b32 s0, -1
    dd 0xbfa30010    ; 00348: s_cbranch_vccz 16
    dd 0x8b007e23    ; 0034c: s_and_b32 s0, s35, exec_lo
    dd 0x98008081    ; 00350: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 00354: s_cmp_lg_u32 s0, 1
    dd 0xbfa2000b    ; 00358: s_cbranch_scc1 11
    dd 0x8b02ff1f, 0x01ffffff    ; 0035c: s_and_b32 s2, s31, 0x1ffffff
    dd 0xbe800081    ; 00364: s_mov_b32 s0, 1
    dd 0x8c03ff02, 0x80000000    ; 00368: s_or_b32 s3, s2, 0x80000000
    dd 0xbe82001e    ; 00370: s_mov_b32 s2, s30
    dd 0xbfcb000a    ; 00374: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c2400    ; 00378: tensor_load_to_lds s[0:3], s[36:43]
    dd 0x7e000000    ; 00384: v_nop
    dd 0xbe800080    ; 00388: s_mov_b32 s0, 0
    dd 0xa9820406    ; 0038c: s_add_nc_u64 s[2:3], s[6:7], s[4:5]
    dd 0x8105ff2e, 0x0002a000    ; 00390: s_add_co_i32 s5, s46, 0x2a000
    dd 0x8b007e00    ; 00398: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 0039c: s_cselect_b32 s0, 1, 0
    dd 0xbe970015    ; 003a0: s_mov_b32 s23, s21
    dd 0xbe9a002a    ; 003a4: s_mov_b32 s26, s42
    dd 0xbf078100    ; 003a8: s_cmp_lg_u32 s0, 1
    dd 0xbe9b002b    ; 003ac: s_mov_b32 s27, s43
    dd 0xbfa2000f    ; 003b0: s_cbranch_scc1 15
    dd 0x8b007e2c    ; 003b4: s_and_b32 s0, s44, exec_lo
    dd 0x98008081    ; 003b8: s_cselect_b32 s0, 1, 0
    dd 0xbe840081    ; 003bc: s_mov_b32 s4, 1
    dd 0xbf078100    ; 003c0: s_cmp_lg_u32 s0, 1
    dd 0xbfa2000a    ; 003c4: s_cbranch_scc1 10
    dd 0x8b00ff03, 0x01ffffff    ; 003c8: s_and_b32 s0, s3, 0x1ffffff
    dd 0xbe860002    ; 003d0: s_mov_b32 s6, s2
    dd 0x8c07ff00, 0x80000000    ; 003d4: s_or_b32 s7, s0, 0x80000000
    dd 0xbfcb000a    ; 003dc: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1404    ; 003e0: tensor_load_to_lds s[4:7], s[20:27]
    dd 0x7e000000    ; 003ec: v_nop
    dd 0x8b00227e    ; 003f0: s_and_b32 s0, exec_lo, s34
    dd 0x98008081    ; 003f4: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 003f8: s_cmp_lg_u32 s0, 1
    dd 0xbe8000c1    ; 003fc: s_mov_b32 s0, -1
    dd 0xbfa20013    ; 00400: s_cbranch_scc1 19
    dd 0x8b007e23    ; 00404: s_and_b32 s0, s35, exec_lo
    dd 0x98008081    ; 00408: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 0040c: s_cmp_lg_u32 s0, 1
    dd 0xbfa2000e    ; 00410: s_cbranch_scc1 14
    dd 0xa98aff1e, 0x00000800    ; 00414: s_add_nc_u64 s[10:11], s[30:31], 0x800
    dd 0x8109ff01, 0x00007000    ; 0041c: s_add_co_i32 s9, s1, 0x7000
    dd 0x8b00ff0b, 0x01ffffff    ; 00424: s_and_b32 s0, s11, 0x1ffffff
    dd 0xbe880081    ; 0042c: s_mov_b32 s8, 1
    dd 0x8c0bff00, 0x80000000    ; 00430: s_or_b32 s11, s0, 0x80000000
    dd 0xbfcb000a    ; 00438: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c2408    ; 0043c: tensor_load_to_lds s[8:11], s[36:43]
    dd 0x7e000000    ; 00448: v_nop
    dd 0xbe800080    ; 0044c: s_mov_b32 s0, 0
    dd 0x8b007e00    ; 00450: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 00454: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 00458: s_cmp_lg_u32 s0, 1
    dd 0xbfa20012    ; 0045c: s_cbranch_scc1 18
    dd 0x8b007e2c    ; 00460: s_and_b32 s0, s44, exec_lo
    dd 0x98008081    ; 00464: s_cselect_b32 s0, 1, 0
    dd 0xbe880081    ; 00468: s_mov_b32 s8, 1
    dd 0xbf078100    ; 0046c: s_cmp_lg_u32 s0, 1
    dd 0xbfa2000d    ; 00470: s_cbranch_scc1 13
    dd 0xa98aff02, 0x00000080    ; 00474: s_add_nc_u64 s[10:11], s[2:3], 0x80
    dd 0x8109ff2e, 0x0002e800    ; 0047c: s_add_co_i32 s9, s46, 0x2e800
    dd 0x8b00ff0b, 0x01ffffff    ; 00484: s_and_b32 s0, s11, 0x1ffffff
    dd 0x8c0bff00, 0x80000000    ; 0048c: s_or_b32 s11, s0, 0x80000000
    dd 0xbfcb000a    ; 00494: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1408    ; 00498: tensor_load_to_lds s[8:11], s[20:27]
    dd 0x7e000000    ; 004a4: v_nop
    dd 0x8b00227e    ; 004a8: s_and_b32 s0, exec_lo, s34
    dd 0x98008081    ; 004ac: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 004b0: s_cmp_lg_u32 s0, 1
    dd 0xbe8000c1    ; 004b4: s_mov_b32 s0, -1
    dd 0xbfa20013    ; 004b8: s_cbranch_scc1 19
    dd 0x8b007e23    ; 004bc: s_and_b32 s0, s35, exec_lo
    dd 0x98008081    ; 004c0: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 004c4: s_cmp_lg_u32 s0, 1
    dd 0xbfa2000e    ; 004c8: s_cbranch_scc1 14
    dd 0xa98aff1e, 0x00001000    ; 004cc: s_add_nc_u64 s[10:11], s[30:31], 0x1000
    dd 0x8109ff01, 0x0000e000    ; 004d4: s_add_co_i32 s9, s1, 0xe000
    dd 0x8b00ff0b, 0x01ffffff    ; 004dc: s_and_b32 s0, s11, 0x1ffffff
    dd 0xbe880081    ; 004e4: s_mov_b32 s8, 1
    dd 0x8c0bff00, 0x80000000    ; 004e8: s_or_b32 s11, s0, 0x80000000
    dd 0xbfcb000a    ; 004f0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c2408    ; 004f4: tensor_load_to_lds s[8:11], s[36:43]
    dd 0x7e000000    ; 00500: v_nop
    dd 0xbe800080    ; 00504: s_mov_b32 s0, 0
    dd 0x8b007e00    ; 00508: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 0050c: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 00510: s_cmp_lg_u32 s0, 1
    dd 0xbfa20012    ; 00514: s_cbranch_scc1 18
    dd 0x8b007e2c    ; 00518: s_and_b32 s0, s44, exec_lo
    dd 0x98008081    ; 0051c: s_cselect_b32 s0, 1, 0
    dd 0xbe880081    ; 00520: s_mov_b32 s8, 1
    dd 0xbf078100    ; 00524: s_cmp_lg_u32 s0, 1
    dd 0xbfa2000d    ; 00528: s_cbranch_scc1 13
    dd 0xa98aff02, 0x00000100    ; 0052c: s_add_nc_u64 s[10:11], s[2:3], 0x100
    dd 0x8109ff2e, 0x00033000    ; 00534: s_add_co_i32 s9, s46, 0x33000
    dd 0x8b00ff0b, 0x01ffffff    ; 0053c: s_and_b32 s0, s11, 0x1ffffff
    dd 0x8c0bff00, 0x80000000    ; 00544: s_or_b32 s11, s0, 0x80000000
    dd 0xbfcb000a    ; 0054c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1408    ; 00550: tensor_load_to_lds s[8:11], s[20:27]
    dd 0x7e000000    ; 0055c: v_nop
    dd 0x8b00227e    ; 00560: s_and_b32 s0, exec_lo, s34
    dd 0x98008081    ; 00564: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 00568: s_cmp_lg_u32 s0, 1
    dd 0xbe8000c1    ; 0056c: s_mov_b32 s0, -1
    dd 0xbfa20013    ; 00570: s_cbranch_scc1 19
    dd 0x8b007e23    ; 00574: s_and_b32 s0, s35, exec_lo
    dd 0x98008081    ; 00578: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 0057c: s_cmp_lg_u32 s0, 1
    dd 0xbfa2000e    ; 00580: s_cbranch_scc1 14
    dd 0xa98aff1e, 0x00001800    ; 00584: s_add_nc_u64 s[10:11], s[30:31], 0x1800
    dd 0x8109ff01, 0x00015000    ; 0058c: s_add_co_i32 s9, s1, 0x15000
    dd 0x8b00ff0b, 0x01ffffff    ; 00594: s_and_b32 s0, s11, 0x1ffffff
    dd 0xbe880081    ; 0059c: s_mov_b32 s8, 1
    dd 0x8c0bff00, 0x80000000    ; 005a0: s_or_b32 s11, s0, 0x80000000
    dd 0xbfcb000a    ; 005a8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c2408    ; 005ac: tensor_load_to_lds s[8:11], s[36:43]
    dd 0x7e000000    ; 005b8: v_nop
    dd 0xbe800080    ; 005bc: s_mov_b32 s0, 0
    dd 0x8b007e00    ; 005c0: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 005c4: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 005c8: s_cmp_lg_u32 s0, 1
    dd 0xbfa20012    ; 005cc: s_cbranch_scc1 18
    dd 0x8b007e2c    ; 005d0: s_and_b32 s0, s44, exec_lo
    dd 0x98008081    ; 005d4: s_cselect_b32 s0, 1, 0
    dd 0xbe880081    ; 005d8: s_mov_b32 s8, 1
    dd 0xbf078100    ; 005dc: s_cmp_lg_u32 s0, 1
    dd 0xbfa2000d    ; 005e0: s_cbranch_scc1 13
    dd 0xa98aff02, 0x00000180    ; 005e4: s_add_nc_u64 s[10:11], s[2:3], 0x180
    dd 0x8109ff2e, 0x00037800    ; 005ec: s_add_co_i32 s9, s46, 0x37800
    dd 0x8b00ff0b, 0x01ffffff    ; 005f4: s_and_b32 s0, s11, 0x1ffffff
    dd 0x8c0bff00, 0x80000000    ; 005fc: s_or_b32 s11, s0, 0x80000000
    dd 0xbfcb000a    ; 00604: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1408    ; 00608: tensor_load_to_lds s[8:11], s[20:27]
    dd 0x7e000000    ; 00614: v_nop
    dd 0x8b00227e    ; 00618: s_and_b32 s0, exec_lo, s34
    dd 0x98008081    ; 0061c: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 00620: s_cmp_lg_u32 s0, 1
    dd 0xbe8000c1    ; 00624: s_mov_b32 s0, -1
    dd 0xbfa20013    ; 00628: s_cbranch_scc1 19
    dd 0x8b007e23    ; 0062c: s_and_b32 s0, s35, exec_lo
    dd 0x98008081    ; 00630: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 00634: s_cmp_lg_u32 s0, 1
    dd 0xbfa2000e    ; 00638: s_cbranch_scc1 14
    dd 0xa98aff1e, 0x00002000    ; 0063c: s_add_nc_u64 s[10:11], s[30:31], 0x2000
    dd 0x8c09ff01, 0x0001c000    ; 00644: s_or_b32 s9, s1, 0x1c000
    dd 0x8b00ff0b, 0x01ffffff    ; 0064c: s_and_b32 s0, s11, 0x1ffffff
    dd 0xbe880081    ; 00654: s_mov_b32 s8, 1
    dd 0x8c0bff00, 0x80000000    ; 00658: s_or_b32 s11, s0, 0x80000000
    dd 0xbfcb000a    ; 00660: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c2408    ; 00664: tensor_load_to_lds s[8:11], s[36:43]
    dd 0x7e000000    ; 00670: v_nop
    dd 0xbe800080    ; 00674: s_mov_b32 s0, 0
    dd 0x8b007e00    ; 00678: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 0067c: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 00680: s_cmp_lg_u32 s0, 1
    dd 0xbfa20012    ; 00684: s_cbranch_scc1 18
    dd 0x8b007e2c    ; 00688: s_and_b32 s0, s44, exec_lo
    dd 0x98008081    ; 0068c: s_cselect_b32 s0, 1, 0
    dd 0xbe880081    ; 00690: s_mov_b32 s8, 1
    dd 0xbf078100    ; 00694: s_cmp_lg_u32 s0, 1
    dd 0xbfa2000d    ; 00698: s_cbranch_scc1 13
    dd 0xa98aff02, 0x00000200    ; 0069c: s_add_nc_u64 s[10:11], s[2:3], 0x200
    dd 0x8c09ff2e, 0x0003c000    ; 006a4: s_or_b32 s9, s46, 0x3c000
    dd 0x8b00ff0b, 0x01ffffff    ; 006ac: s_and_b32 s0, s11, 0x1ffffff
    dd 0x8c0bff00, 0x80000000    ; 006b4: s_or_b32 s11, s0, 0x80000000
    dd 0xbfcb000a    ; 006bc: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1408    ; 006c0: tensor_load_to_lds s[8:11], s[20:27]
    dd 0x7e000000    ; 006cc: v_nop
    dd 0xca220080, 0x62000084    ; 006d0: v_dual_mov_b32 v98, 0 :: v_dual_lshlrev_b32 v1, 4, v0
    dd 0xbf860040    ; 006d8: s_set_vgpr_msb 64
    dd 0x3696008f    ; 006dc: v_and_b32_e32 v75 /*v331*/, 15, v0
    dd 0x8500862d    ; 006e0: s_lshr_b32 s0, s45, 6
    dd 0xb00600c0    ; 006e4: s_movk_i32 s6, 0xc0
    dd 0x96078700    ; 006e8: s_mul_i32 s7, s0, 7
    dd 0x7e840362    ; 006ec: v_mov_b32_e32 v66 /*v322*/, v98
    dd 0xbf864004    ; 006f0: s_set_vgpr_msb 0x4004
    dd 0xcf212162, 0x00000013, 0x02544b63    ; 006f4: v_dual_mov_b32 v99, v98 :: v_dual_bitop2_b32 v2, s19, v75 /*v331*/ bitop3:0x54
    dd 0xbe8400ff, 0x000001f0    ; 00700: s_mov_b32 s4, 0x1f0
    dd 0xbf860400    ; 00708: s_set_vgpr_msb 0x400
    dd 0xcf212162, 0x00000004, 0x01400164    ; 0070c: v_dual_mov_b32 v100, v98 :: v_dual_bitop2_b32 v1, s4, v1 bitop3:0x40
    dd 0xbf860040    ; 00718: s_set_vgpr_msb 64
    dd 0xcf212162, 0x00000090, 0x4c400043    ; 0071c: v_dual_mov_b32 v67 /*v323*/, v98 :: v_dual_bitop2_b32 v76 /*v332*/, 16, v0 bitop3:0x40
    dd 0xbf864000    ; 00728: s_set_vgpr_msb 0x4000
    dd 0x160604ff, 0x00000090    ; 0072c: v_mul_u32_u24_e32 v3, 0x90, v2
    dd 0xbf860044    ; 00734: s_set_vgpr_msb 0x44
    dd 0xd60b004e, 0x03fc0d02, 0x00045000    ; 00738: v_mad_u32_u24 v78 /*v334*/, v2, s6, 0x45000
    dd 0x81068107    ; 00744: s_add_co_i32 s6, s7, 1
    dd 0x81098207    ; 00748: s_add_co_i32 s9, s7, 2
    dd 0x852e8106    ; 0074c: s_lshr_b32 s46, s6, 1
    dd 0x81068307    ; 00750: s_add_co_i32 s6, s7, 3
    dd 0xd656004d, 0x04051607    ; 00754: v_lshl_or_b32 v77 /*v333*/, s7, 11, v1
    dd 0x852d8107    ; 0075c: s_lshr_b32 s45, s7, 1
    dd 0x852f8109    ; 00760: s_lshr_b32 s47, s9, 1
    dd 0x81098407    ; 00764: s_add_co_i32 s9, s7, 4
    dd 0x85308106    ; 00768: s_lshr_b32 s48, s6, 1
    dd 0x81068507    ; 0076c: s_add_co_i32 s6, s7, 5
    dd 0x81078607    ; 00770: s_add_co_i32 s7, s7, 6
    dd 0xd655004a, 0x03fe9903, 0x0002a000    ; 00774: v_add3_u32 v74 /*v330*/, v3, v76 /*v332*/, 0x2a000
    dd 0xbf864400    ; 00780: s_set_vgpr_msb 0x4400
    dd 0xca100162, 0x65660162    ; 00784: v_dual_mov_b32 v101, v98 :: v_dual_mov_b32 v102, v98
    dd 0xca100162, 0x67680162    ; 0078c: v_dual_mov_b32 v103, v98 :: v_dual_mov_b32 v104, v98
    dd 0xca100162, 0x697a0162    ; 00794: v_dual_mov_b32 v105, v98 :: v_dual_mov_b32 v122, v98
    dd 0xbf860040    ; 0079c: s_set_vgpr_msb 64
    dd 0xca100162, 0x44440162    ; 007a0: v_dual_mov_b32 v68 /*v324*/, v98 :: v_dual_mov_b32 v69 /*v325*/, v98
    dd 0xca100162, 0x46460162    ; 007a8: v_dual_mov_b32 v70 /*v326*/, v98 :: v_dual_mov_b32 v71 /*v327*/, v98
    dd 0xca100162, 0x48480162    ; 007b0: v_dual_mov_b32 v72 /*v328*/, v98 :: v_dual_mov_b32 v73 /*v329*/, v98
    dd 0xca100162, 0x50500162    ; 007b8: v_dual_mov_b32 v80 /*v336*/, v98 :: v_dual_mov_b32 v81 /*v337*/, v98
    dd 0xca100162, 0x52520162    ; 007c0: v_dual_mov_b32 v82 /*v338*/, v98 :: v_dual_mov_b32 v83 /*v339*/, v98
    dd 0xca100162, 0x54540162    ; 007c8: v_dual_mov_b32 v84 /*v340*/, v98 :: v_dual_mov_b32 v85 /*v341*/, v98
    dd 0xca100162, 0x56560162    ; 007d0: v_dual_mov_b32 v86 /*v342*/, v98 :: v_dual_mov_b32 v87 /*v343*/, v98
    dd 0xbf864000    ; 007d8: s_set_vgpr_msb 0x4000
    dd 0xca100162, 0x7b7c0162    ; 007dc: v_dual_mov_b32 v123, v98 :: v_dual_mov_b32 v124, v98
    dd 0xca100162, 0x7d7e0162    ; 007e4: v_dual_mov_b32 v125, v98 :: v_dual_mov_b32 v126, v98
    dd 0xca100162, 0x7f800162    ; 007ec: v_dual_mov_b32 v127, v98 :: v_dual_mov_b32 v128, v98
    dd 0xca100162, 0x81fa0162    ; 007f4: v_dual_mov_b32 v129, v98 :: v_dual_mov_b32 v250, v98
    dd 0xbf860040    ; 007fc: s_set_vgpr_msb 64
    dd 0xca100162, 0x3a3a0162    ; 00800: v_dual_mov_b32 v58 /*v314*/, v98 :: v_dual_mov_b32 v59 /*v315*/, v98
    dd 0xca100162, 0x3c3c0162    ; 00808: v_dual_mov_b32 v60 /*v316*/, v98 :: v_dual_mov_b32 v61 /*v317*/, v98
    dd 0xca100162, 0x3e3e0162    ; 00810: v_dual_mov_b32 v62 /*v318*/, v98 :: v_dual_mov_b32 v63 /*v319*/, v98
    dd 0xca100162, 0x40400162    ; 00818: v_dual_mov_b32 v64 /*v320*/, v98 :: v_dual_mov_b32 v65 /*v321*/, v98
    dd 0xca100162, 0x32320162    ; 00820: v_dual_mov_b32 v50 /*v306*/, v98 :: v_dual_mov_b32 v51 /*v307*/, v98
    dd 0xca100162, 0x34340162    ; 00828: v_dual_mov_b32 v52 /*v308*/, v98 :: v_dual_mov_b32 v53 /*v309*/, v98
    dd 0xca100162, 0x36360162    ; 00830: v_dual_mov_b32 v54 /*v310*/, v98 :: v_dual_mov_b32 v55 /*v311*/, v98
    dd 0xca100162, 0x38380162    ; 00838: v_dual_mov_b32 v56 /*v312*/, v98 :: v_dual_mov_b32 v57 /*v313*/, v98
    dd 0xca100162, 0x2a2a0162    ; 00840: v_dual_mov_b32 v42 /*v298*/, v98 :: v_dual_mov_b32 v43 /*v299*/, v98
    dd 0xca100162, 0x2c2c0162    ; 00848: v_dual_mov_b32 v44 /*v300*/, v98 :: v_dual_mov_b32 v45 /*v301*/, v98
    dd 0xca100162, 0x2e2e0162    ; 00850: v_dual_mov_b32 v46 /*v302*/, v98 :: v_dual_mov_b32 v47 /*v303*/, v98
    dd 0xca100162, 0x30300162    ; 00858: v_dual_mov_b32 v48 /*v304*/, v98 :: v_dual_mov_b32 v49 /*v305*/, v98
    dd 0xca100162, 0x22220162    ; 00860: v_dual_mov_b32 v34 /*v290*/, v98 :: v_dual_mov_b32 v35 /*v291*/, v98
    dd 0xca100162, 0x24240162    ; 00868: v_dual_mov_b32 v36 /*v292*/, v98 :: v_dual_mov_b32 v37 /*v293*/, v98
    dd 0xca100162, 0x26260162    ; 00870: v_dual_mov_b32 v38 /*v294*/, v98 :: v_dual_mov_b32 v39 /*v295*/, v98
    dd 0xca100162, 0x28280162    ; 00878: v_dual_mov_b32 v40 /*v296*/, v98 :: v_dual_mov_b32 v41 /*v297*/, v98
    dd 0xca100162, 0x1a1a0162    ; 00880: v_dual_mov_b32 v26 /*v282*/, v98 :: v_dual_mov_b32 v27 /*v283*/, v98
    dd 0xca100162, 0x1c1c0162    ; 00888: v_dual_mov_b32 v28 /*v284*/, v98 :: v_dual_mov_b32 v29 /*v285*/, v98
    dd 0xca100162, 0x1e1e0162    ; 00890: v_dual_mov_b32 v30 /*v286*/, v98 :: v_dual_mov_b32 v31 /*v287*/, v98
    dd 0xca100162, 0x20200162    ; 00898: v_dual_mov_b32 v32 /*v288*/, v98 :: v_dual_mov_b32 v33 /*v289*/, v98
    dd 0xca100162, 0x12120162    ; 008a0: v_dual_mov_b32 v18 /*v274*/, v98 :: v_dual_mov_b32 v19 /*v275*/, v98
    dd 0xca100162, 0x14140162    ; 008a8: v_dual_mov_b32 v20 /*v276*/, v98 :: v_dual_mov_b32 v21 /*v277*/, v98
    dd 0xca100162, 0x16160162    ; 008b0: v_dual_mov_b32 v22 /*v278*/, v98 :: v_dual_mov_b32 v23 /*v279*/, v98
    dd 0xca100162, 0x18180162    ; 008b8: v_dual_mov_b32 v24 /*v280*/, v98 :: v_dual_mov_b32 v25 /*v281*/, v98
    dd 0xca100162, 0x0a0a0162    ; 008c0: v_dual_mov_b32 v10 /*v266*/, v98 :: v_dual_mov_b32 v11 /*v267*/, v98
    dd 0xca100162, 0x0c0c0162    ; 008c8: v_dual_mov_b32 v12 /*v268*/, v98 :: v_dual_mov_b32 v13 /*v269*/, v98
    dd 0xca100162, 0x0e0e0162    ; 008d0: v_dual_mov_b32 v14 /*v270*/, v98 :: v_dual_mov_b32 v15 /*v271*/, v98
    dd 0xca100162, 0x10100162    ; 008d8: v_dual_mov_b32 v16 /*v272*/, v98 :: v_dual_mov_b32 v17 /*v273*/, v98
    dd 0xca100162, 0x02020162    ; 008e0: v_dual_mov_b32 v2 /*v258*/, v98 :: v_dual_mov_b32 v3 /*v259*/, v98
    dd 0xca100162, 0x04040162    ; 008e8: v_dual_mov_b32 v4 /*v260*/, v98 :: v_dual_mov_b32 v5 /*v261*/, v98
    dd 0xca100162, 0x06060162    ; 008f0: v_dual_mov_b32 v6 /*v262*/, v98 :: v_dual_mov_b32 v7 /*v263*/, v98
    dd 0xca100162, 0x08080162    ; 008f8: v_dual_mov_b32 v8 /*v264*/, v98 :: v_dual_mov_b32 v9 /*v265*/, v98
    dd 0xbf864000    ; 00900: s_set_vgpr_msb 0x4000
    dd 0xca100162, 0xfbfc0162    ; 00904: v_dual_mov_b32 v251, v98 :: v_dual_mov_b32 v252, v98
    dd 0xca100162, 0xfdfe0162    ; 0090c: v_dual_mov_b32 v253, v98 :: v_dual_mov_b32 v254, v98
    dd 0xca100162, 0xfff20162    ; 00914: v_dual_mov_b32 v255, v98 :: v_dual_mov_b32 v242, v98
    dd 0xbf860040    ; 0091c: s_set_vgpr_msb 64
    dd 0xca100162, 0x00000162    ; 00920: v_dual_mov_b32 v0 /*v256*/, v98 :: v_dual_mov_b32 v1 /*v257*/, v98
    dd 0xbf864000    ; 00928: s_set_vgpr_msb 0x4000
    dd 0xca100162, 0xf3f40162    ; 0092c: v_dual_mov_b32 v243, v98 :: v_dual_mov_b32 v244, v98
    dd 0xca100162, 0xf5f60162    ; 00934: v_dual_mov_b32 v245, v98 :: v_dual_mov_b32 v246, v98
    dd 0xca100162, 0xf7f80162    ; 0093c: v_dual_mov_b32 v247, v98 :: v_dual_mov_b32 v248, v98
    dd 0xca100162, 0xf9ea0162    ; 00944: v_dual_mov_b32 v249, v98 :: v_dual_mov_b32 v234, v98
    dd 0xca100162, 0xebec0162    ; 0094c: v_dual_mov_b32 v235, v98 :: v_dual_mov_b32 v236, v98
    dd 0xca100162, 0xedee0162    ; 00954: v_dual_mov_b32 v237, v98 :: v_dual_mov_b32 v238, v98
    dd 0xca100162, 0xeff00162    ; 0095c: v_dual_mov_b32 v239, v98 :: v_dual_mov_b32 v240, v98
    dd 0xca100162, 0xf1e20162    ; 00964: v_dual_mov_b32 v241, v98 :: v_dual_mov_b32 v226, v98
    dd 0xca100162, 0xe3e40162    ; 0096c: v_dual_mov_b32 v227, v98 :: v_dual_mov_b32 v228, v98
    dd 0xca100162, 0xe5e60162    ; 00974: v_dual_mov_b32 v229, v98 :: v_dual_mov_b32 v230, v98
    dd 0xca100162, 0xe7e80162    ; 0097c: v_dual_mov_b32 v231, v98 :: v_dual_mov_b32 v232, v98
    dd 0xca100162, 0xe9da0162    ; 00984: v_dual_mov_b32 v233, v98 :: v_dual_mov_b32 v218, v98
    dd 0xca100162, 0xdbdc0162    ; 0098c: v_dual_mov_b32 v219, v98 :: v_dual_mov_b32 v220, v98
    dd 0xca100162, 0xddde0162    ; 00994: v_dual_mov_b32 v221, v98 :: v_dual_mov_b32 v222, v98
    dd 0xca100162, 0xdfe00162    ; 0099c: v_dual_mov_b32 v223, v98 :: v_dual_mov_b32 v224, v98
    dd 0xca100162, 0xe1d20162    ; 009a4: v_dual_mov_b32 v225, v98 :: v_dual_mov_b32 v210, v98
    dd 0xca100162, 0xd3d40162    ; 009ac: v_dual_mov_b32 v211, v98 :: v_dual_mov_b32 v212, v98
    dd 0xca100162, 0xd5d60162    ; 009b4: v_dual_mov_b32 v213, v98 :: v_dual_mov_b32 v214, v98
    dd 0xca100162, 0xd7d80162    ; 009bc: v_dual_mov_b32 v215, v98 :: v_dual_mov_b32 v216, v98
    dd 0xca100162, 0xd9ca0162    ; 009c4: v_dual_mov_b32 v217, v98 :: v_dual_mov_b32 v202, v98
    dd 0xca100162, 0xcbcc0162    ; 009cc: v_dual_mov_b32 v203, v98 :: v_dual_mov_b32 v204, v98
    dd 0xca100162, 0xcdce0162    ; 009d4: v_dual_mov_b32 v205, v98 :: v_dual_mov_b32 v206, v98
    dd 0xca100162, 0xcfd00162    ; 009dc: v_dual_mov_b32 v207, v98 :: v_dual_mov_b32 v208, v98
    dd 0xca100162, 0xd1c20162    ; 009e4: v_dual_mov_b32 v209, v98 :: v_dual_mov_b32 v194, v98
    dd 0xca100162, 0xc3c40162    ; 009ec: v_dual_mov_b32 v195, v98 :: v_dual_mov_b32 v196, v98
    dd 0xca100162, 0xc5c60162    ; 009f4: v_dual_mov_b32 v197, v98 :: v_dual_mov_b32 v198, v98
    dd 0xca100162, 0xc7c80162    ; 009fc: v_dual_mov_b32 v199, v98 :: v_dual_mov_b32 v200, v98
    dd 0xca100162, 0xc9ba0162    ; 00a04: v_dual_mov_b32 v201, v98 :: v_dual_mov_b32 v186, v98
    dd 0xca100162, 0xbbbc0162    ; 00a0c: v_dual_mov_b32 v187, v98 :: v_dual_mov_b32 v188, v98
    dd 0xca100162, 0xbdbe0162    ; 00a14: v_dual_mov_b32 v189, v98 :: v_dual_mov_b32 v190, v98
    dd 0xca100162, 0xbfc00162    ; 00a1c: v_dual_mov_b32 v191, v98 :: v_dual_mov_b32 v192, v98
    dd 0xca100162, 0xc1b20162    ; 00a24: v_dual_mov_b32 v193, v98 :: v_dual_mov_b32 v178, v98
    dd 0xca100162, 0xb3b40162    ; 00a2c: v_dual_mov_b32 v179, v98 :: v_dual_mov_b32 v180, v98
    dd 0xca100162, 0xb5b60162    ; 00a34: v_dual_mov_b32 v181, v98 :: v_dual_mov_b32 v182, v98
    dd 0xca100162, 0xb7b80162    ; 00a3c: v_dual_mov_b32 v183, v98 :: v_dual_mov_b32 v184, v98
    dd 0xca100162, 0xb9aa0162    ; 00a44: v_dual_mov_b32 v185, v98 :: v_dual_mov_b32 v170, v98
    dd 0xca100162, 0xabac0162    ; 00a4c: v_dual_mov_b32 v171, v98 :: v_dual_mov_b32 v172, v98
    dd 0xca100162, 0xadae0162    ; 00a54: v_dual_mov_b32 v173, v98 :: v_dual_mov_b32 v174, v98
    dd 0xca100162, 0xafb00162    ; 00a5c: v_dual_mov_b32 v175, v98 :: v_dual_mov_b32 v176, v98
    dd 0xca100162, 0xb1a20162    ; 00a64: v_dual_mov_b32 v177, v98 :: v_dual_mov_b32 v162, v98
    dd 0xca100162, 0xa3a40162    ; 00a6c: v_dual_mov_b32 v163, v98 :: v_dual_mov_b32 v164, v98
    dd 0xca100162, 0xa5a60162    ; 00a74: v_dual_mov_b32 v165, v98 :: v_dual_mov_b32 v166, v98
    dd 0xca100162, 0xa7a80162    ; 00a7c: v_dual_mov_b32 v167, v98 :: v_dual_mov_b32 v168, v98
    dd 0xca100162, 0xa99a0162    ; 00a84: v_dual_mov_b32 v169, v98 :: v_dual_mov_b32 v154, v98
    dd 0xca100162, 0x9b9c0162    ; 00a8c: v_dual_mov_b32 v155, v98 :: v_dual_mov_b32 v156, v98
    dd 0xca100162, 0x9d9e0162    ; 00a94: v_dual_mov_b32 v157, v98 :: v_dual_mov_b32 v158, v98
    dd 0xca100162, 0x9fa00162    ; 00a9c: v_dual_mov_b32 v159, v98 :: v_dual_mov_b32 v160, v98
    dd 0xca100162, 0xa1920162    ; 00aa4: v_dual_mov_b32 v161, v98 :: v_dual_mov_b32 v146, v98
    dd 0xca100162, 0x93940162    ; 00aac: v_dual_mov_b32 v147, v98 :: v_dual_mov_b32 v148, v98
    dd 0xca100162, 0x95960162    ; 00ab4: v_dual_mov_b32 v149, v98 :: v_dual_mov_b32 v150, v98
    dd 0xca100162, 0x97980162    ; 00abc: v_dual_mov_b32 v151, v98 :: v_dual_mov_b32 v152, v98
    dd 0xca100162, 0x998a0162    ; 00ac4: v_dual_mov_b32 v153, v98 :: v_dual_mov_b32 v138, v98
    dd 0xca100162, 0x8b8c0162    ; 00acc: v_dual_mov_b32 v139, v98 :: v_dual_mov_b32 v140, v98
    dd 0xca100162, 0x8d8e0162    ; 00ad4: v_dual_mov_b32 v141, v98 :: v_dual_mov_b32 v142, v98
    dd 0xca100162, 0x8f900162    ; 00adc: v_dual_mov_b32 v143, v98 :: v_dual_mov_b32 v144, v98
    dd 0xca100162, 0x91820162    ; 00ae4: v_dual_mov_b32 v145, v98 :: v_dual_mov_b32 v130, v98
    dd 0xca100162, 0x83840162    ; 00aec: v_dual_mov_b32 v131, v98 :: v_dual_mov_b32 v132, v98
    dd 0xca100162, 0x85860162    ; 00af4: v_dual_mov_b32 v133, v98 :: v_dual_mov_b32 v134, v98
    dd 0xca100162, 0x87880162    ; 00afc: v_dual_mov_b32 v135, v98 :: v_dual_mov_b32 v136, v98
    dd 0x7f120362    ; 00b04: v_mov_b32_e32 v137, v98
    dd 0x85048710    ; 00b08: s_lshr_b32 s4, s16, 7
    dd 0xbfcb0004    ; 00b0c: s_wait_tensorcnt 0x4
    dd 0x85318109    ; 00b10: s_lshr_b32 s49, s9, 1
    dd 0x85328106    ; 00b14: s_lshr_b32 s50, s6, 1
    dd 0x85338107    ; 00b18: s_lshr_b32 s51, s7, 1
    dd 0x8110c104    ; 00b1c: s_add_co_i32 s16, s4, -1
    dd 0xbe880081    ; 00b20: s_mov_b32 s8, 1
    dd 0xb82d00c0    ; 00b24: s_mulk_i32 s45, 0xc0
    dd 0xb82e00c0    ; 00b28: s_mulk_i32 s46, 0xc0
    dd 0xb82f00c0    ; 00b2c: s_mulk_i32 s47, 0xc0
    dd 0xb83000c0    ; 00b30: s_mulk_i32 s48, 0xc0
    dd 0xb83100c0    ; 00b34: s_mulk_i32 s49, 0xc0
    dd 0xbeb60085    ; 00b38: s_mov_b32 s54, 5
    dd 0xb83200c0    ; 00b3c: s_mulk_i32 s50, 0xc0
    dd 0xb83300c0    ; 00b40: s_mulk_i32 s51, 0xc0
    dd 0xbe870080    ; 00b44: s_mov_b32 s7, 0
    dd 0xbe860080    ; 00b48: s_mov_b32 s6, 0
    dd 0xbeb40080    ; 00b4c: s_mov_b32 s52, 0
    dd 0xbe804ec1    ; 00b50: s_barrier_signal -1
    dd 0xbfa0001a    ; 00b54: s_branch 26
    dd 0xbe804ec1    ; 00b58: s_barrier_signal -1
    dd 0xbf860050    ; 00b5c: s_set_vgpr_msb 0x50
    dd 0xbfc60000    ; 00b60: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202d901, 0xcc33000a, 0x042a2522    ; 00b64: v_wmma_scale_f32_16x16x128_f8f6f4 v[10:17] /*v[266:273]*/, v[34:49], v[18:33], v[10:17] /*v[266:273]*/, v1, v108
    dd 0x81068135    ; 00b74: s_add_co_i32 s6, s53, 1
    dd 0xbeb60035    ; 00b78: s_mov_b32 s54, s53
    dd 0xbf078606    ; 00b7c: s_cmp_lg_u32 s6, 6
    dd 0x98068006    ; 00b80: s_cselect_b32 s6, s6, 0
    dd 0xbf060434    ; 00b84: s_cmp_eq_u32 s52, s4
    dd 0xbf865000    ; 00b88: s_set_vgpr_msb 0x5000
    dd 0xcc350000, 0x0202db01, 0xcc3300d2, 0x074a6522    ; 00b8c: v_wmma_scale_f32_16x16x128_f8f6f4 v[210:217], v[34:49], v[50:65], v[210:217], v1, v109
    dd 0xcc350000, 0x0202d501, 0xcc33009a, 0x066a8522    ; 00b9c: v_wmma_scale_f32_16x16x128_f8f6f4 v[154:161], v[34:49], v[66:81], v[154:161], v1, v106
    dd 0xcc350000, 0x0202d701, 0xcc330062, 0x058a0522    ; 00bac: v_wmma_scale_f32_16x16x128_f8f6f4 v[98:105], v[34:49], v[2:17], v[98:105], v1, v107
    dd 0xbfa20162    ; 00bbc: s_cbranch_scc1 354
    dd 0xbf94ffff    ; 00bc0: s_barrier_wait 0xffff
    dd 0xbeb50006    ; 00bc4: s_mov_b32 s53, s6
    dd 0xbf068034    ; 00bc8: s_cmp_eq_u32 s52, 0
    dd 0xbfa20008    ; 00bcc: s_cbranch_scc1 8
    dd 0xbf068080    ; 00bd0: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 00bd4: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 00bd8: s_barrier_wait 0xffff
    dd 0x98068081    ; 00bdc: s_cselect_b32 s6, 1, 0
    dd 0xbf078106    ; 00be0: s_cmp_lg_u32 s6, 1
    dd 0xbfa20001    ; 00be4: s_cbranch_scc1 1
    dd 0xbe804ec3    ; 00be8: s_barrier_signal -3
    dd 0xbf94fffd    ; 00bec: s_barrier_wait 0xfffd
    dd 0x81378534    ; 00bf0: s_add_co_i32 s55, s52, 5
    dd 0xbe860010    ; 00bf4: s_mov_b32 s6, s16
    dd 0xbf090437    ; 00bf8: s_cmp_ge_u32 s55, s4
    dd 0xbfa2002b    ; 00bfc: s_cbranch_scc1 43
    dd 0x8b6a227e    ; 00c00: s_and_b32 vcc_lo, exec_lo, s34
    dd 0xbe8600c1    ; 00c04: s_mov_b32 s6, -1
    dd 0xbfa30012    ; 00c08: s_cbranch_vccz 18
    dd 0x8b067e23    ; 00c0c: s_and_b32 s6, s35, exec_lo
    dd 0x98068081    ; 00c10: s_cselect_b32 s6, 1, 0
    dd 0xbf078106    ; 00c14: s_cmp_lg_u32 s6, 1
    dd 0xbfa2000d    ; 00c18: s_cbranch_scc1 13
    dd 0x84068b37    ; 00c1c: s_lshl_b32 s6, s55, 11
    dd 0xa98a061e    ; 00c20: s_add_nc_u64 s[10:11], s[30:31], s[6:7]
    dd 0x9606ff36, 0x00007000    ; 00c24: s_mul_i32 s6, s54, 0x7000
    dd 0x8b0bff0b, 0x01ffffff    ; 00c2c: s_and_b32 s11, s11, 0x1ffffff
    dd 0x81090601    ; 00c34: s_add_co_i32 s9, s1, s6
    dd 0xbe8b129f    ; 00c38: s_bitset1_b32 s11, 31
    dd 0xbfcb000a    ; 00c3c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c2408    ; 00c40: tensor_load_to_lds s[8:11], s[36:43]
    dd 0x7e000000    ; 00c4c: v_nop
    dd 0xbe860080    ; 00c50: s_mov_b32 s6, 0
    dd 0x8b067e06    ; 00c54: s_and_b32 s6, s6, exec_lo
    dd 0x98068081    ; 00c58: s_cselect_b32 s6, 1, 0
    dd 0xbf078106    ; 00c5c: s_cmp_lg_u32 s6, 1
    dd 0xbfa20011    ; 00c60: s_cbranch_scc1 17
    dd 0x8b067e2c    ; 00c64: s_and_b32 s6, s44, exec_lo
    dd 0x98068081    ; 00c68: s_cselect_b32 s6, 1, 0
    dd 0xbf078106    ; 00c6c: s_cmp_lg_u32 s6, 1
    dd 0xbfa2000d    ; 00c70: s_cbranch_scc1 13
    dd 0x84068737    ; 00c74: s_lshl_b32 s6, s55, 7
    dd 0xa98a0602    ; 00c78: s_add_nc_u64 s[10:11], s[2:3], s[6:7]
    dd 0x9606ff36, 0x00004800    ; 00c7c: s_mul_i32 s6, s54, 0x4800
    dd 0x8b0bff0b, 0x01ffffff    ; 00c84: s_and_b32 s11, s11, 0x1ffffff
    dd 0x81090605    ; 00c8c: s_add_co_i32 s9, s5, s6
    dd 0xbe8b129f    ; 00c90: s_bitset1_b32 s11, 31
    dd 0xbfcb000a    ; 00c94: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1408    ; 00c98: tensor_load_to_lds s[8:11], s[20:27]
    dd 0x7e000000    ; 00ca4: v_nop
    dd 0xbe860037    ; 00ca8: s_mov_b32 s6, s55
    dd 0x84098234    ; 00cac: s_lshl_b32 s9, s52, 2
    dd 0xbf860014    ; 00cb0: s_set_vgpr_msb 20
    dd 0xd6350073, 0x0535fe35, 0x00007000    ; 00cb4: v_mad_u32 v115, s53, 0x7000, v77 /*v333*/
    dd 0x7e000000    ; 00cc0: v_nop
    dd 0x7e000000    ; 00cc4: v_nop
    dd 0x7e000000    ; 00cc8: v_nop
    dd 0x4a049c09    ; 00ccc: v_add_nc_u32_e32 v2, s9, v78 /*v334*/
    dd 0x8109ff09, 0x0004b000    ; 00cd0: s_add_co_i32 s9, s9, 0x4b000
    dd 0xd635000e, 0x0529fe35, 0x00004800    ; 00cd8: v_mad_u32 v14, s53, 0x4800, v74 /*v330*/
    dd 0x810a2d09    ; 00ce4: s_add_co_i32 s10, s9, s45
    dd 0x810b2f09    ; 00ce8: s_add_co_i32 s11, s9, s47
    dd 0x7e02020a    ; 00cec: v_mov_b32_e32 v1, s10
    dd 0x810a2e09    ; 00cf0: s_add_co_i32 s10, s9, s46
    dd 0xdbfc0000, 0x22000073    ; 00cf4: ds_load_b128 v[34:37], v115
    dd 0xdbfc0200, 0x26000073    ; 00cfc: ds_load_b128 v[38:41], v115 offset:512
    dd 0xdbfc0400, 0x2a000073    ; 00d04: ds_load_b128 v[42:45], v115 offset:1024
    dd 0xdbfc0600, 0x2e000073    ; 00d0c: ds_load_b128 v[46:49], v115 offset:1536
    dd 0xd8d80000, 0x52000001    ; 00d14: ds_load_b32 v82, v1
    dd 0xdbfc0900, 0x3200000e    ; 00d1c: ds_load_b128 v[50:53], v14 offset:2304
    dd 0xdbfc0920, 0x3600000e    ; 00d24: ds_load_b128 v[54:57], v14 offset:2336
    dd 0x81363009    ; 00d2c: s_add_co_i32 s54, s9, s48
    dd 0xcf20800a, 0x0000000b, 0x03000001    ; 00d30: v_dual_mov_b32 v1, s10 :: v_dual_mov_b32 v3, s11
    dd 0x81373109    ; 00d3c: s_add_co_i32 s55, s9, s49
    dd 0x81383209    ; 00d40: s_add_co_i32 s56, s9, s50
    dd 0x81093309    ; 00d44: s_add_co_i32 s9, s9, s51
    dd 0xca100036, 0x04040037    ; 00d48: v_dual_mov_b32 v4, s54 :: v_dual_mov_b32 v5, s55
    dd 0xca100038, 0x06060009    ; 00d50: v_dual_mov_b32 v6, s56 :: v_dual_mov_b32 v7, s9
    dd 0xdbfc0000, 0x1200000e    ; 00d58: ds_load_b128 v[18:21], v14
    dd 0xdbfc0020, 0x1600000e    ; 00d60: ds_load_b128 v[22:25], v14 offset:32
    dd 0xdbfc0040, 0x1a00000e    ; 00d68: ds_load_b128 v[26:29], v14 offset:64
    dd 0xdbfc0060, 0x1e00000e    ; 00d70: ds_load_b128 v[30:33], v14 offset:96
    dd 0xd8e00c00, 0x6c000002    ; 00d78: ds_load_2addr_stride64_b32 v[108:109], v2 offset1:12
    dd 0xd8d80000, 0x6e000001    ; 00d80: ds_load_b32 v110, v1
    dd 0xd8d80000, 0x6f000003    ; 00d88: ds_load_b32 v111, v3
    dd 0xd8d80000, 0x70000004    ; 00d90: ds_load_b32 v112, v4
    dd 0xd8d80000, 0x71000005    ; 00d98: ds_load_b32 v113, v5
    dd 0xd8d80000, 0x72000006    ; 00da0: ds_load_b32 v114, v6
    dd 0xd8d80000, 0x01000007    ; 00da8: ds_load_b32 v1, v7
    dd 0xdbfc0940, 0x3a00000e    ; 00db0: ds_load_b128 v[58:61], v14 offset:2368
    dd 0xdbfc0960, 0x3e00000e    ; 00db8: ds_load_b128 v[62:65], v14 offset:2400
    dd 0xdbfc1200, 0x4200000e    ; 00dc0: ds_load_b128 v[66:69], v14 offset:4608
    dd 0xdbfc1220, 0x4600000e    ; 00dc8: ds_load_b128 v[70:73], v14 offset:4640
    dd 0xdbfc1240, 0x4a00000e    ; 00dd0: ds_load_b128 v[74:77], v14 offset:4672
    dd 0xdbfc1260, 0x4e00000e    ; 00dd8: ds_load_b128 v[78:81], v14 offset:4704
    dd 0xd8e02418, 0x6a000002    ; 00de0: ds_load_2addr_stride64_b32 v[106:107], v2 offset0:24 offset1:36
    dd 0xdbfc1b00, 0x0200000e    ; 00de8: ds_load_b128 v[2:5], v14 offset:6912
    dd 0xdbfc1b20, 0x0600000e    ; 00df0: ds_load_b128 v[6:9], v14 offset:6944
    dd 0xdbfc1b40, 0x0a00000e    ; 00df8: ds_load_b128 v[10:13], v14 offset:6976
    dd 0xdbfc1b60, 0x0e00000e    ; 00e00: ds_load_b128 v[14:17], v14 offset:7008
    dd 0xdbfc0e00, 0x5e000073    ; 00e08: ds_load_b128 v[94:97], v115 offset:3584
    dd 0xdbfc0c00, 0x5a000073    ; 00e10: ds_load_b128 v[90:93], v115 offset:3072
    dd 0x81348134    ; 00e18: s_add_co_i32 s52, s52, 1
    dd 0xbf861450    ; 00e1c: s_set_vgpr_msb 0x1450
    dd 0xbfc60013    ; 00e20: s_wait_dscnt 0x13
    dd 0xcc350000, 0x0202d952, 0xcc33003a, 0x04ea2522    ; 00e24: v_wmma_scale_f32_16x16x128_f8f6f4 v[58:65] /*v[314:321]*/, v[34:49], v[18:33], v[58:65] /*v[314:321]*/, v82, v108
    dd 0xbf090434    ; 00e34: s_cmp_ge_u32 s52, s4
    dd 0xbfc6000b    ; 00e38: s_wait_dscnt 0xb
    dd 0xcc350000, 0x0202db52, 0xcc330002, 0x040a6522    ; 00e3c: v_wmma_scale_f32_16x16x128_f8f6f4 v[2:9] /*v[258:265]*/, v[34:49], v[50:65], v[2:9] /*v[258:265]*/, v82, v109
    dd 0xbf865000    ; 00e4c: s_set_vgpr_msb 0x5000
    dd 0xbfc60006    ; 00e50: s_wait_dscnt 0x6
    dd 0xcc350000, 0x0202d552, 0xcc3300ca, 0x072a8522    ; 00e54: v_wmma_scale_f32_16x16x128_f8f6f4 v[202:209], v[34:49], v[66:81], v[202:209], v82, v106
    dd 0xbfc60002    ; 00e64: s_wait_dscnt 0x2
    dd 0xcc350000, 0x0202d752, 0xcc330092, 0x064a0522    ; 00e68: v_wmma_scale_f32_16x16x128_f8f6f4 v[146:153], v[34:49], v[2:17], v[146:153], v82, v107
    dd 0xdbfc0a00, 0x56000073    ; 00e78: ds_load_b128 v[86:89], v115 offset:2560
    dd 0xdbfc0800, 0x52000073    ; 00e80: ds_load_b128 v[82:85], v115 offset:2048
    dd 0xdbfc1600, 0x2e000073    ; 00e88: ds_load_b128 v[46:49], v115 offset:5632
    dd 0xdbfc1400, 0x2a000073    ; 00e90: ds_load_b128 v[42:45], v115 offset:5120
    dd 0xdbfc1200, 0x26000073    ; 00e98: ds_load_b128 v[38:41], v115 offset:4608
    dd 0xdbfc1000, 0x22000073    ; 00ea0: ds_load_b128 v[34:37], v115 offset:4096
    dd 0xbf860050    ; 00ea8: s_set_vgpr_msb 0x50
    dd 0xbfc60004    ; 00eac: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0202d96e, 0xcc330032, 0x04ca2552    ; 00eb0: v_wmma_scale_f32_16x16x128_f8f6f4 v[50:57] /*v[306:313]*/, v[82:97], v[18:33], v[50:57] /*v[306:313]*/, v110, v108
    dd 0xbf865000    ; 00ec0: s_set_vgpr_msb 0x5000
    dd 0xcc350000, 0x0202db6e, 0xcc3300fa, 0x07ea6552    ; 00ec4: v_wmma_scale_f32_16x16x128_f8f6f4 v[250:257], v[82:97], v[50:65], v[250:257], v110, v109
    dd 0xcc350000, 0x0202d56e, 0xcc3300c2, 0x070a8552    ; 00ed4: v_wmma_scale_f32_16x16x128_f8f6f4 v[194:201], v[82:97], v[66:81], v[194:201], v110, v106
    dd 0xcc350000, 0x0202d76e, 0xcc33008a, 0x062a0552    ; 00ee4: v_wmma_scale_f32_16x16x128_f8f6f4 v[138:145], v[82:97], v[2:17], v[138:145], v110, v107
    dd 0xdbfc1e00, 0x5e000073    ; 00ef4: ds_load_b128 v[94:97], v115 offset:7680
    dd 0xdbfc1c00, 0x5a000073    ; 00efc: ds_load_b128 v[90:93], v115 offset:7168
    dd 0xdbfc1a00, 0x56000073    ; 00f04: ds_load_b128 v[86:89], v115 offset:6656
    dd 0xdbfc1800, 0x52000073    ; 00f0c: ds_load_b128 v[82:85], v115 offset:6144
    dd 0xbf860050    ; 00f14: s_set_vgpr_msb 0x50
    dd 0xbfc60004    ; 00f18: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0202d96f, 0xcc33002a, 0x04aa2522    ; 00f1c: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49] /*v[298:305]*/, v[34:49], v[18:33], v[42:49] /*v[298:305]*/, v111, v108
    dd 0xbf865000    ; 00f2c: s_set_vgpr_msb 0x5000
    dd 0xcc350000, 0x0202db6f, 0xcc3300f2, 0x07ca6522    ; 00f30: v_wmma_scale_f32_16x16x128_f8f6f4 v[242:249], v[34:49], v[50:65], v[242:249], v111, v109
    dd 0xcc350000, 0x0202d56f, 0xcc3300ba, 0x06ea8522    ; 00f40: v_wmma_scale_f32_16x16x128_f8f6f4 v[186:193], v[34:49], v[66:81], v[186:193], v111, v106
    dd 0xcc350000, 0x0202d76f, 0xcc330082, 0x060a0522    ; 00f50: v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[34:49], v[2:17], v[130:137], v111, v107
    dd 0xdbfc2600, 0x2e000073    ; 00f60: ds_load_b128 v[46:49], v115 offset:9728
    dd 0xdbfc2400, 0x2a000073    ; 00f68: ds_load_b128 v[42:45], v115 offset:9216
    dd 0xdbfc2200, 0x26000073    ; 00f70: ds_load_b128 v[38:41], v115 offset:8704
    dd 0xdbfc2000, 0x22000073    ; 00f78: ds_load_b128 v[34:37], v115 offset:8192
    dd 0xbf860050    ; 00f80: s_set_vgpr_msb 0x50
    dd 0xbfc60004    ; 00f84: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0202d970, 0xcc330022, 0x048a2552    ; 00f88: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41] /*v[290:297]*/, v[82:97], v[18:33], v[34:41] /*v[290:297]*/, v112, v108
    dd 0xbf865000    ; 00f98: s_set_vgpr_msb 0x5000
    dd 0xcc350000, 0x0202db70, 0xcc3300ea, 0x07aa6552    ; 00f9c: v_wmma_scale_f32_16x16x128_f8f6f4 v[234:241], v[82:97], v[50:65], v[234:241], v112, v109
    dd 0xcc350000, 0x0202d570, 0xcc3300b2, 0x06ca8552    ; 00fac: v_wmma_scale_f32_16x16x128_f8f6f4 v[178:185], v[82:97], v[66:81], v[178:185], v112, v106
    dd 0xcc350000, 0x0202d770, 0xcc33007a, 0x05ea0552    ; 00fbc: v_wmma_scale_f32_16x16x128_f8f6f4 v[122:129], v[82:97], v[2:17], v[122:129], v112, v107
    dd 0xdbfc2e00, 0x5e000073    ; 00fcc: ds_load_b128 v[94:97], v115 offset:11776
    dd 0xdbfc2c00, 0x5a000073    ; 00fd4: ds_load_b128 v[90:93], v115 offset:11264
    dd 0xdbfc2a00, 0x56000073    ; 00fdc: ds_load_b128 v[86:89], v115 offset:10752
    dd 0xdbfc2800, 0x52000073    ; 00fe4: ds_load_b128 v[82:85], v115 offset:10240
    dd 0xbf860050    ; 00fec: s_set_vgpr_msb 0x50
    dd 0xbfc60004    ; 00ff0: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0202d971, 0xcc33001a, 0x046a2522    ; 00ff4: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33] /*v[282:289]*/, v[34:49], v[18:33], v[26:33] /*v[282:289]*/, v113, v108
    dd 0xbf865000    ; 01004: s_set_vgpr_msb 0x5000
    dd 0xcc350000, 0x0202db71, 0xcc3300e2, 0x078a6522    ; 01008: v_wmma_scale_f32_16x16x128_f8f6f4 v[226:233], v[34:49], v[50:65], v[226:233], v113, v109
    dd 0xcc350000, 0x0202d571, 0xcc3300aa, 0x06aa8522    ; 01018: v_wmma_scale_f32_16x16x128_f8f6f4 v[170:177], v[34:49], v[66:81], v[170:177], v113, v106
    dd 0xbf860050    ; 01028: s_set_vgpr_msb 0x50
    dd 0xcc350000, 0x0202d771, 0xcc330050, 0x05420522    ; 0102c: v_wmma_scale_f32_16x16x128_f8f6f4 v[80:87] /*v[336:343]*/, v[34:49], v[2:17], v[80:87] /*v[336:343]*/, v113, v107
    dd 0xbf865000    ; 0103c: s_set_vgpr_msb 0x5000
    dd 0xdbfc3600, 0x2e000073    ; 01040: ds_load_b128 v[46:49], v115 offset:13824
    dd 0xdbfc3400, 0x2a000073    ; 01048: ds_load_b128 v[42:45], v115 offset:13312
    dd 0xdbfc3200, 0x26000073    ; 01050: ds_load_b128 v[38:41], v115 offset:12800
    dd 0xdbfc3000, 0x22000073    ; 01058: ds_load_b128 v[34:37], v115 offset:12288
    dd 0xbfc60000    ; 01060: s_wait_dscnt 0x0
    dd 0xbf860050    ; 01064: s_set_vgpr_msb 0x50
    dd 0xbfc60004    ; 01068: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0202d972, 0xcc330012, 0x044a2552    ; 0106c: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25] /*v[274:281]*/, v[82:97], v[18:33], v[18:25] /*v[274:281]*/, v114, v108
    dd 0xbf865000    ; 0107c: s_set_vgpr_msb 0x5000
    dd 0xcc350000, 0x0202db72, 0xcc3300da, 0x076a6552    ; 01080: v_wmma_scale_f32_16x16x128_f8f6f4 v[218:225], v[82:97], v[50:65], v[218:225], v114, v109
    dd 0xcc350000, 0x0202d572, 0xcc3300a2, 0x068a8552    ; 01090: v_wmma_scale_f32_16x16x128_f8f6f4 v[162:169], v[82:97], v[66:81], v[162:169], v114, v106
    dd 0xbf860050    ; 010a0: s_set_vgpr_msb 0x50
    dd 0xcc350000, 0x0202d772, 0xcc330042, 0x050a0552    ; 010a4: v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73] /*v[322:329]*/, v[82:97], v[2:17], v[66:73] /*v[322:329]*/, v114, v107
    dd 0xbf865000    ; 010b4: s_set_vgpr_msb 0x5000
    dd 0xbfa2fea8    ; 010b8: s_cbranch_scc1 65192
    dd 0x81863406    ; 010bc: s_sub_co_i32 s6, s6, s52
    dd 0xbe8900c1    ; 010c0: s_mov_b32 s9, -1
    dd 0xbf088306    ; 010c4: s_cmp_gt_u32 s6, 3
    dd 0xbfa2001b    ; 010c8: s_cbranch_scc1 27
    dd 0xbf048206    ; 010cc: s_cmp_lt_i32 s6, 2
    dd 0xbfa2000a    ; 010d0: s_cbranch_scc1 10
    dd 0xbf028206    ; 010d4: s_cmp_gt_i32 s6, 2
    dd 0xbfa10002    ; 010d8: s_cbranch_scc0 2
    dd 0xbfcb0003    ; 010dc: s_wait_tensorcnt 0x3
    dd 0xbe890080    ; 010e0: s_mov_b32 s9, 0
    dd 0x8b097e09    ; 010e4: s_and_b32 s9, s9, exec_lo
    dd 0x98098081    ; 010e8: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 010ec: s_cmp_lg_u32 s9, 1
    dd 0xbfa20001    ; 010f0: s_cbranch_scc1 1
    dd 0xbfcb0002    ; 010f4: s_wait_tensorcnt 0x2
    dd 0xbe890080    ; 010f8: s_mov_b32 s9, 0
    dd 0x8b097e09    ; 010fc: s_and_b32 s9, s9, exec_lo
    dd 0x98098081    ; 01100: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 01104: s_cmp_lg_u32 s9, 1
    dd 0xbfa2000a    ; 01108: s_cbranch_scc1 10
    dd 0xbf078106    ; 0110c: s_cmp_lg_u32 s6, 1
    dd 0xbe8600c1    ; 01110: s_mov_b32 s6, -1
    dd 0xbfa10002    ; 01114: s_cbranch_scc0 2
    dd 0xbfcb0000    ; 01118: s_wait_tensorcnt 0x0
    dd 0xbe860080    ; 0111c: s_mov_b32 s6, 0
    dd 0x8b067e06    ; 01120: s_and_b32 s6, s6, exec_lo
    dd 0x98068081    ; 01124: s_cselect_b32 s6, 1, 0
    dd 0xbf078106    ; 01128: s_cmp_lg_u32 s6, 1
    dd 0xbfa20001    ; 0112c: s_cbranch_scc1 1
    dd 0xbfcb0001    ; 01130: s_wait_tensorcnt 0x1
    dd 0xbe890080    ; 01134: s_mov_b32 s9, 0
    dd 0x8b6a097e    ; 01138: s_and_b32 vcc_lo, exec_lo, s9
    dd 0xbfa3fe86    ; 0113c: s_cbranch_vccz 65158
    dd 0xbfcb0004    ; 01140: s_wait_tensorcnt 0x4
    dd 0xbfa0fe84    ; 01144: s_branch 65156
    dd 0xbf068080    ; 01148: s_cmp_eq_u32 0, 0
    dd 0xbfcb0000    ; 0114c: s_wait_tensorcnt 0x0
    dd 0xbe804fc1    ; 01150: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 01154: s_barrier_wait 0xffff
    dd 0x98018081    ; 01158: s_cselect_b32 s1, 1, 0
    dd 0xbf078101    ; 0115c: s_cmp_lg_u32 s1, 1
    dd 0xbfa20001    ; 01160: s_cbranch_scc1 1
    dd 0xbe804ec3    ; 01164: s_barrier_signal -3
    dd 0xbf94fffd    ; 01168: s_barrier_wait 0xfffd
    dd 0xbfc60000    ; 0116c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01170: s_barrier_signal -1
    dd 0xbf08120e    ; 01174: s_cmp_gt_u32 s14, s18
    dd 0xbe840080    ; 01178: s_mov_b32 s4, 0
    dd 0x980180c1    ; 0117c: s_cselect_b32 s1, -1, 0
    dd 0xbf07801d    ; 01180: s_cmp_lg_u32 s29, 0
    dd 0x980280c1    ; 01184: s_cselect_b32 s2, -1, 0
    dd 0x8b010201    ; 01188: s_and_b32 s1, s1, s2
    dd 0x8b6a017e    ; 0118c: s_and_b32 vcc_lo, exec_lo, s1
    dd 0xbf94ffff    ; 01190: s_barrier_wait 0xffff
    dd 0xbfa307ed    ; 01194: s_cbranch_vccz 2029
    dd 0xbf860005    ; 01198: s_set_vgpr_msb 5
    dd 0x160296ff, 0x000001d0    ; 0119c: v_mul_u32_u24_e32 v1, 0x1d0, v75 /*v331*/
    dd 0xbf0aff21, 0x000000e0    ; 011a4: s_cmp_lt_u32 s33, 0xe0
    dd 0xb81301d0    ; 011ac: s_mulk_i32 s19, 0x1d0
    dd 0x9601ff00, 0x000000e0    ; 011b0: s_mul_i32 s1, s0, 0xe0
    dd 0x980080c1    ; 011b8: s_cselect_b32 s0, -1, 0
    dd 0x81011301    ; 011bc: s_add_co_i32 s1, s1, s19
    dd 0x7e000000    ; 011c0: v_nop
    dd 0x7e000000    ; 011c4: v_nop
    dd 0x7e000000    ; 011c8: v_nop
    dd 0xd76d0002, 0x0202773a    ; 011cc: v_cvt_pk_bf16_f32 v2, v58 /*v314*/, v59 /*v315*/
    dd 0xbf860510    ; 011d4: s_set_vgpr_msb 0x510
    dd 0xd6550001, 0x05320201    ; 011d8: v_add3_u32 v1, s1, v1, v76 /*v332*/
    dd 0xbf861005    ; 011e0: s_set_vgpr_msb 0x1005
    dd 0xd76d0003, 0x02027b3c    ; 011e4: v_cvt_pk_bf16_f32 v3, v60 /*v316*/, v61 /*v317*/
    dd 0xd76d0004, 0x02027f3e    ; 011ec: v_cvt_pk_bf16_f32 v4, v62 /*v318*/, v63 /*v319*/
    dd 0xd76d0005, 0x02028340    ; 011f4: v_cvt_pk_bf16_f32 v5, v64 /*v320*/, v65 /*v321*/
    dd 0xd76d0006, 0x02026732    ; 011fc: v_cvt_pk_bf16_f32 v6, v50 /*v306*/, v51 /*v307*/
    dd 0xd76d0007, 0x02026b34    ; 01204: v_cvt_pk_bf16_f32 v7, v52 /*v308*/, v53 /*v309*/
    dd 0xd76d0008, 0x02026f36    ; 0120c: v_cvt_pk_bf16_f32 v8, v54 /*v310*/, v55 /*v311*/
    dd 0xd76d0009, 0x02027338    ; 01214: v_cvt_pk_bf16_f32 v9, v56 /*v312*/, v57 /*v313*/
    dd 0xd76d000a, 0x0202572a    ; 0121c: v_cvt_pk_bf16_f32 v10, v42 /*v298*/, v43 /*v299*/
    dd 0xd76d000b, 0x02025b2c    ; 01224: v_cvt_pk_bf16_f32 v11, v44 /*v300*/, v45 /*v301*/
    dd 0xd76d000c, 0x02025f2e    ; 0122c: v_cvt_pk_bf16_f32 v12, v46 /*v302*/, v47 /*v303*/
    dd 0xd76d000d, 0x02026330    ; 01234: v_cvt_pk_bf16_f32 v13, v48 /*v304*/, v49 /*v305*/
    dd 0xd76d000e, 0x02024722    ; 0123c: v_cvt_pk_bf16_f32 v14, v34 /*v290*/, v35 /*v291*/
    dd 0xd76d000f, 0x02024b24    ; 01244: v_cvt_pk_bf16_f32 v15, v36 /*v292*/, v37 /*v293*/
    dd 0xd76d0010, 0x02024f26    ; 0124c: v_cvt_pk_bf16_f32 v16, v38 /*v294*/, v39 /*v295*/
    dd 0xd76d0011, 0x02025328    ; 01254: v_cvt_pk_bf16_f32 v17, v40 /*v296*/, v41 /*v297*/
    dd 0xbf860500    ; 0125c: s_set_vgpr_msb 0x500
    dd 0xdb7c0000, 0x00000201    ; 01260: ds_store_b128 v1, v[2:5]
    dd 0xdb7c0020, 0x00000601    ; 01268: ds_store_b128 v1, v[6:9] offset:32
    dd 0xdb7c0040, 0x00000a01    ; 01270: ds_store_b128 v1, v[10:13] offset:64
    dd 0xdb7c0060, 0x00000e01    ; 01278: ds_store_b128 v1, v[14:17] offset:96
    dd 0xbf860005    ; 01280: s_set_vgpr_msb 5
    dd 0xd76d0002, 0x0202371a    ; 01284: v_cvt_pk_bf16_f32 v2, v26 /*v282*/, v27 /*v283*/
    dd 0xd76d0003, 0x02023b1c    ; 0128c: v_cvt_pk_bf16_f32 v3, v28 /*v284*/, v29 /*v285*/
    dd 0xd76d0004, 0x02023f1e    ; 01294: v_cvt_pk_bf16_f32 v4, v30 /*v286*/, v31 /*v287*/
    dd 0xd76d0005, 0x02024320    ; 0129c: v_cvt_pk_bf16_f32 v5, v32 /*v288*/, v33 /*v289*/
    dd 0xd76d0006, 0x02022712    ; 012a4: v_cvt_pk_bf16_f32 v6, v18 /*v274*/, v19 /*v275*/
    dd 0xd76d0007, 0x02022b14    ; 012ac: v_cvt_pk_bf16_f32 v7, v20 /*v276*/, v21 /*v277*/
    dd 0xd76d0008, 0x02022f16    ; 012b4: v_cvt_pk_bf16_f32 v8, v22 /*v278*/, v23 /*v279*/
    dd 0xd76d0009, 0x02023318    ; 012bc: v_cvt_pk_bf16_f32 v9, v24 /*v280*/, v25 /*v281*/
    dd 0xd76d000a, 0x0202170a    ; 012c4: v_cvt_pk_bf16_f32 v10, v10 /*v266*/, v11 /*v267*/
    dd 0xd76d000b, 0x02021b0c    ; 012cc: v_cvt_pk_bf16_f32 v11, v12 /*v268*/, v13 /*v269*/
    dd 0xd76d000c, 0x02021f0e    ; 012d4: v_cvt_pk_bf16_f32 v12, v14 /*v270*/, v15 /*v271*/
    dd 0xd76d000d, 0x02022310    ; 012dc: v_cvt_pk_bf16_f32 v13, v16 /*v272*/, v17 /*v273*/
    dd 0xd76d000e, 0x02020702    ; 012e4: v_cvt_pk_bf16_f32 v14, v2 /*v258*/, v3 /*v259*/
    dd 0xd76d000f, 0x02020b04    ; 012ec: v_cvt_pk_bf16_f32 v15, v4 /*v260*/, v5 /*v261*/
    dd 0xd76d0010, 0x02020f06    ; 012f4: v_cvt_pk_bf16_f32 v16, v6 /*v262*/, v7 /*v263*/
    dd 0xd76d0011, 0x02021308    ; 012fc: v_cvt_pk_bf16_f32 v17, v8 /*v264*/, v9 /*v265*/
    dd 0xbf860500    ; 01304: s_set_vgpr_msb 0x500
    dd 0xd76d0012, 0x0203f7fa    ; 01308: v_cvt_pk_bf16_f32 v18, v250, v251
    dd 0xd76d0013, 0x0203fbfc    ; 01310: v_cvt_pk_bf16_f32 v19, v252, v253
    dd 0xd76d0014, 0x0203fffe    ; 01318: v_cvt_pk_bf16_f32 v20, v254, v255
    dd 0xbf860005    ; 01320: s_set_vgpr_msb 5
    dd 0xd76d0015, 0x02020300    ; 01324: v_cvt_pk_bf16_f32 v21, v0 /*v256*/, v1 /*v257*/
    dd 0xbf860500    ; 0132c: s_set_vgpr_msb 0x500
    dd 0xd76d0016, 0x0203e7f2    ; 01330: v_cvt_pk_bf16_f32 v22, v242, v243
    dd 0xd76d0017, 0x0203ebf4    ; 01338: v_cvt_pk_bf16_f32 v23, v244, v245
    dd 0xd76d0018, 0x0203eff6    ; 01340: v_cvt_pk_bf16_f32 v24, v246, v247
    dd 0xd76d0019, 0x0203f3f8    ; 01348: v_cvt_pk_bf16_f32 v25, v248, v249
    dd 0xdb7c0080, 0x00000201    ; 01350: ds_store_b128 v1, v[2:5] offset:128
    dd 0xdb7c00a0, 0x00000601    ; 01358: ds_store_b128 v1, v[6:9] offset:160
    dd 0xdb7c00c0, 0x00000a01    ; 01360: ds_store_b128 v1, v[10:13] offset:192
    dd 0xdb7c1d00, 0x00000e01    ; 01368: ds_store_b128 v1, v[14:17] offset:7424
    dd 0xdb7c1d20, 0x00001201    ; 01370: ds_store_b128 v1, v[18:21] offset:7456
    dd 0xdb7c1d40, 0x00001601    ; 01378: ds_store_b128 v1, v[22:25] offset:7488
    dd 0xd76d0002, 0x0203d7ea    ; 01380: v_cvt_pk_bf16_f32 v2, v234, v235
    dd 0xd76d0003, 0x0203dbec    ; 01388: v_cvt_pk_bf16_f32 v3, v236, v237
    dd 0xd76d0004, 0x0203dfee    ; 01390: v_cvt_pk_bf16_f32 v4, v238, v239
    dd 0xd76d0005, 0x0203e3f0    ; 01398: v_cvt_pk_bf16_f32 v5, v240, v241
    dd 0xd76d0006, 0x0203c7e2    ; 013a0: v_cvt_pk_bf16_f32 v6, v226, v227
    dd 0xd76d0007, 0x0203cbe4    ; 013a8: v_cvt_pk_bf16_f32 v7, v228, v229
    dd 0xd76d0008, 0x0203cfe6    ; 013b0: v_cvt_pk_bf16_f32 v8, v230, v231
    dd 0xd76d0009, 0x0203d3e8    ; 013b8: v_cvt_pk_bf16_f32 v9, v232, v233
    dd 0xd76d000a, 0x0203b7da    ; 013c0: v_cvt_pk_bf16_f32 v10, v218, v219
    dd 0xd76d000b, 0x0203bbdc    ; 013c8: v_cvt_pk_bf16_f32 v11, v220, v221
    dd 0xd76d000c, 0x0203bfde    ; 013d0: v_cvt_pk_bf16_f32 v12, v222, v223
    dd 0xd76d000d, 0x0203c3e0    ; 013d8: v_cvt_pk_bf16_f32 v13, v224, v225
    dd 0xd76d000e, 0x0203a7d2    ; 013e0: v_cvt_pk_bf16_f32 v14, v210, v211
    dd 0xd76d000f, 0x0203abd4    ; 013e8: v_cvt_pk_bf16_f32 v15, v212, v213
    dd 0xd76d0010, 0x0203afd6    ; 013f0: v_cvt_pk_bf16_f32 v16, v214, v215
    dd 0xd76d0011, 0x0203b3d8    ; 013f8: v_cvt_pk_bf16_f32 v17, v216, v217
    dd 0xd76d0012, 0x020397ca    ; 01400: v_cvt_pk_bf16_f32 v18, v202, v203
    dd 0xd76d0013, 0x02039bcc    ; 01408: v_cvt_pk_bf16_f32 v19, v204, v205
    dd 0xd76d0014, 0x02039fce    ; 01410: v_cvt_pk_bf16_f32 v20, v206, v207
    dd 0xd76d0015, 0x0203a3d0    ; 01418: v_cvt_pk_bf16_f32 v21, v208, v209
    dd 0xd76d0016, 0x020387c2    ; 01420: v_cvt_pk_bf16_f32 v22, v194, v195
    dd 0xd76d0017, 0x02038bc4    ; 01428: v_cvt_pk_bf16_f32 v23, v196, v197
    dd 0xd76d0018, 0x02038fc6    ; 01430: v_cvt_pk_bf16_f32 v24, v198, v199
    dd 0xd76d0019, 0x020393c8    ; 01438: v_cvt_pk_bf16_f32 v25, v200, v201
    dd 0xdb7c1d60, 0x00000201    ; 01440: ds_store_b128 v1, v[2:5] offset:7520
    dd 0xdb7c1d80, 0x00000601    ; 01448: ds_store_b128 v1, v[6:9] offset:7552
    dd 0xdb7c1da0, 0x00000a01    ; 01450: ds_store_b128 v1, v[10:13] offset:7584
    dd 0xdb7c1dc0, 0x00000e01    ; 01458: ds_store_b128 v1, v[14:17] offset:7616
    dd 0xdb7c3a00, 0x00001201    ; 01460: ds_store_b128 v1, v[18:21] offset:14848
    dd 0xdb7c3a20, 0x00001601    ; 01468: ds_store_b128 v1, v[22:25] offset:14880
    dd 0xd76d0002, 0x020377ba    ; 01470: v_cvt_pk_bf16_f32 v2, v186, v187
    dd 0xd76d0003, 0x02037bbc    ; 01478: v_cvt_pk_bf16_f32 v3, v188, v189
    dd 0xd76d0004, 0x02037fbe    ; 01480: v_cvt_pk_bf16_f32 v4, v190, v191
    dd 0xd76d0005, 0x020383c0    ; 01488: v_cvt_pk_bf16_f32 v5, v192, v193
    dd 0xd76d0006, 0x020367b2    ; 01490: v_cvt_pk_bf16_f32 v6, v178, v179
    dd 0xd76d0007, 0x02036bb4    ; 01498: v_cvt_pk_bf16_f32 v7, v180, v181
    dd 0xd76d0008, 0x02036fb6    ; 014a0: v_cvt_pk_bf16_f32 v8, v182, v183
    dd 0xd76d0009, 0x020373b8    ; 014a8: v_cvt_pk_bf16_f32 v9, v184, v185
    dd 0xd76d000a, 0x020357aa    ; 014b0: v_cvt_pk_bf16_f32 v10, v170, v171
    dd 0xd76d000b, 0x02035bac    ; 014b8: v_cvt_pk_bf16_f32 v11, v172, v173
    dd 0xd76d000c, 0x02035fae    ; 014c0: v_cvt_pk_bf16_f32 v12, v174, v175
    dd 0xd76d000d, 0x020363b0    ; 014c8: v_cvt_pk_bf16_f32 v13, v176, v177
    dd 0xd76d000e, 0x020347a2    ; 014d0: v_cvt_pk_bf16_f32 v14, v162, v163
    dd 0xd76d000f, 0x02034ba4    ; 014d8: v_cvt_pk_bf16_f32 v15, v164, v165
    dd 0xd76d0010, 0x02034fa6    ; 014e0: v_cvt_pk_bf16_f32 v16, v166, v167
    dd 0xd76d0011, 0x020353a8    ; 014e8: v_cvt_pk_bf16_f32 v17, v168, v169
    dd 0xd76d0012, 0x0203379a    ; 014f0: v_cvt_pk_bf16_f32 v18, v154, v155
    dd 0xd76d0013, 0x02033b9c    ; 014f8: v_cvt_pk_bf16_f32 v19, v156, v157
    dd 0xd76d0014, 0x02033f9e    ; 01500: v_cvt_pk_bf16_f32 v20, v158, v159
    dd 0xd76d0015, 0x020343a0    ; 01508: v_cvt_pk_bf16_f32 v21, v160, v161
    dd 0xd76d0016, 0x02032792    ; 01510: v_cvt_pk_bf16_f32 v22, v146, v147
    dd 0xd76d0017, 0x02032b94    ; 01518: v_cvt_pk_bf16_f32 v23, v148, v149
    dd 0xd76d0018, 0x02032f96    ; 01520: v_cvt_pk_bf16_f32 v24, v150, v151
    dd 0xd76d0019, 0x02033398    ; 01528: v_cvt_pk_bf16_f32 v25, v152, v153
    dd 0xdb7c3a40, 0x00000201    ; 01530: ds_store_b128 v1, v[2:5] offset:14912
    dd 0xdb7c3a60, 0x00000601    ; 01538: ds_store_b128 v1, v[6:9] offset:14944
    dd 0xdb7c3a80, 0x00000a01    ; 01540: ds_store_b128 v1, v[10:13] offset:14976
    dd 0xdb7c3aa0, 0x00000e01    ; 01548: ds_store_b128 v1, v[14:17] offset:15008
    dd 0xdb7c3ac0, 0x00001201    ; 01550: ds_store_b128 v1, v[18:21] offset:15040
    dd 0xdb7c5700, 0x00001601    ; 01558: ds_store_b128 v1, v[22:25] offset:22272
    dd 0xd76d0002, 0x0203178a    ; 01560: v_cvt_pk_bf16_f32 v2, v138, v139
    dd 0xd76d0003, 0x02031b8c    ; 01568: v_cvt_pk_bf16_f32 v3, v140, v141
    dd 0xd76d0004, 0x02031f8e    ; 01570: v_cvt_pk_bf16_f32 v4, v142, v143
    dd 0xd76d0005, 0x02032390    ; 01578: v_cvt_pk_bf16_f32 v5, v144, v145
    dd 0xd76d0006, 0x02030782    ; 01580: v_cvt_pk_bf16_f32 v6, v130, v131
    dd 0xd76d0007, 0x02030b84    ; 01588: v_cvt_pk_bf16_f32 v7, v132, v133
    dd 0xd76d0008, 0x02030f86    ; 01590: v_cvt_pk_bf16_f32 v8, v134, v135
    dd 0xd76d0009, 0x02031388    ; 01598: v_cvt_pk_bf16_f32 v9, v136, v137
    dd 0xd76d000a, 0x0202f77a    ; 015a0: v_cvt_pk_bf16_f32 v10, v122, v123
    dd 0xd76d000b, 0x0202fb7c    ; 015a8: v_cvt_pk_bf16_f32 v11, v124, v125
    dd 0xd76d000c, 0x0202ff7e    ; 015b0: v_cvt_pk_bf16_f32 v12, v126, v127
    dd 0xd76d000d, 0x02030380    ; 015b8: v_cvt_pk_bf16_f32 v13, v128, v129
    dd 0xbf860005    ; 015c0: s_set_vgpr_msb 5
    dd 0xd76d000e, 0x0202a350    ; 015c4: v_cvt_pk_bf16_f32 v14, v80 /*v336*/, v81 /*v337*/
    dd 0xd76d000f, 0x0202a752    ; 015cc: v_cvt_pk_bf16_f32 v15, v82 /*v338*/, v83 /*v339*/
    dd 0xd76d0010, 0x0202ab54    ; 015d4: v_cvt_pk_bf16_f32 v16, v84 /*v340*/, v85 /*v341*/
    dd 0xd76d0011, 0x0202af56    ; 015dc: v_cvt_pk_bf16_f32 v17, v86 /*v342*/, v87 /*v343*/
    dd 0xd76d0012, 0x02028742    ; 015e4: v_cvt_pk_bf16_f32 v18, v66 /*v322*/, v67 /*v323*/
    dd 0xd76d0013, 0x02028b44    ; 015ec: v_cvt_pk_bf16_f32 v19, v68 /*v324*/, v69 /*v325*/
    dd 0xd76d0014, 0x02028f46    ; 015f4: v_cvt_pk_bf16_f32 v20, v70 /*v326*/, v71 /*v327*/
    dd 0xd76d0015, 0x02029348    ; 015fc: v_cvt_pk_bf16_f32 v21, v72 /*v328*/, v73 /*v329*/
    dd 0xbf860500    ; 01604: s_set_vgpr_msb 0x500
    dd 0xd76d0016, 0x0202c762    ; 01608: v_cvt_pk_bf16_f32 v22, v98, v99
    dd 0xd76d0017, 0x0202cb64    ; 01610: v_cvt_pk_bf16_f32 v23, v100, v101
    dd 0xd76d0018, 0x0202cf66    ; 01618: v_cvt_pk_bf16_f32 v24, v102, v103
    dd 0xd76d0019, 0x0202d368    ; 01620: v_cvt_pk_bf16_f32 v25, v104, v105
    dd 0xdb7c5720, 0x00000201    ; 01628: ds_store_b128 v1, v[2:5] offset:22304
    dd 0xdb7c5740, 0x00000601    ; 01630: ds_store_b128 v1, v[6:9] offset:22336
    dd 0xdb7c5760, 0x00000a01    ; 01638: ds_store_b128 v1, v[10:13] offset:22368
    dd 0xdb7c5780, 0x00000e01    ; 01640: ds_store_b128 v1, v[14:17] offset:22400
    dd 0xdb7c57a0, 0x00001201    ; 01648: ds_store_b128 v1, v[18:21] offset:22432
    dd 0xdb7c57c0, 0x00001601    ; 01650: ds_store_b128 v1, v[22:25] offset:22464
    dd 0xbfc60000    ; 01658: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0165c: s_barrier_signal -1
    dd 0xbf0aff0f, 0x00000080    ; 01660: s_cmp_lt_u32 s15, 0x80
    dd 0xd72d0001, 0x0201ff00, 0x0924924a    ; 01668: v_mul_hi_u32 v1, v0, 0x924924a
    dd 0x980180c1    ; 01674: s_cselect_b32 s1, -1, 0
    dd 0x8c000001    ; 01678: s_or_b32 s0, s1, s0
    dd 0x8b6a007e    ; 0167c: s_and_b32 vcc_lo, exec_lo, s0
    dd 0xbf94ffff    ; 01680: s_barrier_wait 0xffff
    dd 0xbfa303a4    ; 01684: s_cbranch_vccz 932
    dd 0xd60a0002, 0x0401ff01, 0xffffffe4    ; 01688: v_mad_i32_i24 v2, v1, 0xffffffe4, v0
    dd 0x8401811d    ; 01694: s_lshl_b32 s1, s29, 1
    dd 0xbe830080    ; 01698: s_mov_b32 s3, 0
    dd 0x7c98020f    ; 0169c: v_cmp_gt_u32_e32 vcc_lo, s15, v1
    dd 0xbe9d0003    ; 016a0: s_mov_b32 s29, s3
    dd 0xd44c0000, 0x02020401    ; 016a4: v_cmp_gt_u32_e64 s0, s1, v2
    dd 0x8484811c    ; 016ac: s_lshl_b64 s[4:5], s[28:29], 1
    dd 0xbe820011    ; 016b0: s_mov_b32 s2, s17
    dd 0xa984040c    ; 016b4: s_add_nc_u64 s[4:5], s[12:13], s[4:5]
    dd 0x8b06006a    ; 016b8: s_and_b32 s6, vcc_lo, s0
    dd 0xbe802006    ; 016bc: s_and_saveexec_b32 s0, s6
    dd 0xbfa50012    ; 016c0: s_cbranch_execz 18
    dd 0xcf452084, 0x00020012, 0x07540106    ; 016c4: v_dual_lshlrev_b32 v6, 4, v2 :: v_dual_bitop2_b32 v7, s18, v1 bitop3:0x54
    dd 0xd60b0002, 0x0419ff01, 0x000001d0    ; 016d0: v_mad_u32_u24 v2, v1, 0x1d0, v6
    dd 0xd6fa0008, 0x02002307    ; 016dc: v_mad_nc_u64_u32 v[8:9], v7, s17, 0
    dd 0x7e0e0280    ; 016e4: v_mov_b32_e32 v7, 0
    dd 0xdbfc0000, 0x02000002    ; 016e8: ds_load_b128 v[2:5], v2
    dd 0xd6520008, 0x00110308    ; 016f0: v_lshl_add_u64 v[8:9], v[8:9], 1, s[4:5]
    dd 0x500c0d08    ; 016f8: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 016fc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x01000000, 0x00000006    ; 01700: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 0170c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01710: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380600ff, 0x00000080    ; 01714: v_or_b32_e32 v3, 0x80, v0
    dd 0xd72d0002, 0x0201ff03, 0x0924924a    ; 0171c: v_mul_hi_u32 v2, v3, 0x924924a
    dd 0xd60a0003, 0x040dff02, 0xffffffe4    ; 01728: v_mad_i32_i24 v3, v2, 0xffffffe4, v3
    dd 0x7c98040f    ; 01734: v_cmp_gt_u32_e32 vcc_lo, s15, v2
    dd 0xd44c0000, 0x02020601    ; 01738: v_cmp_gt_u32_e64 s0, s1, v3
    dd 0x8b06006a    ; 01740: s_and_b32 s6, vcc_lo, s0
    dd 0xbe802006    ; 01744: s_and_saveexec_b32 s0, s6
    dd 0xbfa50012    ; 01748: s_cbranch_execz 18
    dd 0xcf452084, 0x00030012, 0x07540206    ; 0174c: v_dual_lshlrev_b32 v6, 4, v3 :: v_dual_bitop2_b32 v7, s18, v2 bitop3:0x54
    dd 0xd60b0003, 0x0419ff02, 0x000001d0    ; 01758: v_mad_u32_u24 v3, v2, 0x1d0, v6
    dd 0xd6fa0008, 0x02002307    ; 01764: v_mad_nc_u64_u32 v[8:9], v7, s17, 0
    dd 0x7e0e0280    ; 0176c: v_mov_b32_e32 v7, 0
    dd 0xdbfc0000, 0x02000003    ; 01770: ds_load_b128 v[2:5], v3
    dd 0xd6520008, 0x00110308    ; 01778: v_lshl_add_u64 v[8:9], v[8:9], 1, s[4:5]
    dd 0x500c0d08    ; 01780: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 01784: s_wait_dscnt 0x0
    dd 0xee07407c, 0x01000000, 0x00000006    ; 01788: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 01794: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01798: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380600ff, 0x00000100    ; 0179c: v_or_b32_e32 v3, 0x100, v0
    dd 0xd72d0002, 0x0201ff03, 0x0924924a    ; 017a4: v_mul_hi_u32 v2, v3, 0x924924a
    dd 0xd60a0003, 0x040dff02, 0xffffffe4    ; 017b0: v_mad_i32_i24 v3, v2, 0xffffffe4, v3
    dd 0x7c98040f    ; 017bc: v_cmp_gt_u32_e32 vcc_lo, s15, v2
    dd 0xd44c0000, 0x02020601    ; 017c0: v_cmp_gt_u32_e64 s0, s1, v3
    dd 0x8b06006a    ; 017c8: s_and_b32 s6, vcc_lo, s0
    dd 0xbe802006    ; 017cc: s_and_saveexec_b32 s0, s6
    dd 0xbfa50012    ; 017d0: s_cbranch_execz 18
    dd 0xcf452084, 0x00030012, 0x07540206    ; 017d4: v_dual_lshlrev_b32 v6, 4, v3 :: v_dual_bitop2_b32 v7, s18, v2 bitop3:0x54
    dd 0xd60b0003, 0x0419ff02, 0x000001d0    ; 017e0: v_mad_u32_u24 v3, v2, 0x1d0, v6
    dd 0xd6fa0008, 0x02002307    ; 017ec: v_mad_nc_u64_u32 v[8:9], v7, s17, 0
    dd 0x7e0e0280    ; 017f4: v_mov_b32_e32 v7, 0
    dd 0xdbfc0000, 0x02000003    ; 017f8: ds_load_b128 v[2:5], v3
    dd 0xd6520008, 0x00110308    ; 01800: v_lshl_add_u64 v[8:9], v[8:9], 1, s[4:5]
    dd 0x500c0d08    ; 01808: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 0180c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x01000000, 0x00000006    ; 01810: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 0181c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01820: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380600ff, 0x00000180    ; 01824: v_or_b32_e32 v3, 0x180, v0
    dd 0xd72d0002, 0x0201ff03, 0x0924924a    ; 0182c: v_mul_hi_u32 v2, v3, 0x924924a
    dd 0xd60a0003, 0x040dff02, 0xffffffe4    ; 01838: v_mad_i32_i24 v3, v2, 0xffffffe4, v3
    dd 0x7c98040f    ; 01844: v_cmp_gt_u32_e32 vcc_lo, s15, v2
    dd 0xd44c0000, 0x02020601    ; 01848: v_cmp_gt_u32_e64 s0, s1, v3
    dd 0x8b06006a    ; 01850: s_and_b32 s6, vcc_lo, s0
    dd 0xbe802006    ; 01854: s_and_saveexec_b32 s0, s6
    dd 0xbfa50012    ; 01858: s_cbranch_execz 18
    dd 0xcf452084, 0x00030012, 0x07540206    ; 0185c: v_dual_lshlrev_b32 v6, 4, v3 :: v_dual_bitop2_b32 v7, s18, v2 bitop3:0x54
    dd 0xd60b0003, 0x0419ff02, 0x000001d0    ; 01868: v_mad_u32_u24 v3, v2, 0x1d0, v6
    dd 0xd6fa0008, 0x02002307    ; 01874: v_mad_nc_u64_u32 v[8:9], v7, s17, 0
    dd 0x7e0e0280    ; 0187c: v_mov_b32_e32 v7, 0
    dd 0xdbfc0000, 0x02000003    ; 01880: ds_load_b128 v[2:5], v3
    dd 0xd6520008, 0x00110308    ; 01888: v_lshl_add_u64 v[8:9], v[8:9], 1, s[4:5]
    dd 0x500c0d08    ; 01890: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 01894: s_wait_dscnt 0x0
    dd 0xee07407c, 0x01000000, 0x00000006    ; 01898: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 018a4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 018a8: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380600ff, 0x00000200    ; 018ac: v_or_b32_e32 v3, 0x200, v0
    dd 0xd72d0002, 0x0201ff03, 0x0924924a    ; 018b4: v_mul_hi_u32 v2, v3, 0x924924a
    dd 0xd60a0003, 0x040dff02, 0xffffffe4    ; 018c0: v_mad_i32_i24 v3, v2, 0xffffffe4, v3
    dd 0x7c98040f    ; 018cc: v_cmp_gt_u32_e32 vcc_lo, s15, v2
    dd 0xd44c0000, 0x02020601    ; 018d0: v_cmp_gt_u32_e64 s0, s1, v3
    dd 0x8b06006a    ; 018d8: s_and_b32 s6, vcc_lo, s0
    dd 0xbe802006    ; 018dc: s_and_saveexec_b32 s0, s6
    dd 0xbfa50012    ; 018e0: s_cbranch_execz 18
    dd 0xcf452084, 0x00030012, 0x07540206    ; 018e4: v_dual_lshlrev_b32 v6, 4, v3 :: v_dual_bitop2_b32 v7, s18, v2 bitop3:0x54
    dd 0xd60b0003, 0x0419ff02, 0x000001d0    ; 018f0: v_mad_u32_u24 v3, v2, 0x1d0, v6
    dd 0xd6fa0008, 0x02002307    ; 018fc: v_mad_nc_u64_u32 v[8:9], v7, s17, 0
    dd 0x7e0e0280    ; 01904: v_mov_b32_e32 v7, 0
    dd 0xdbfc0000, 0x02000003    ; 01908: ds_load_b128 v[2:5], v3
    dd 0xd6520008, 0x00110308    ; 01910: v_lshl_add_u64 v[8:9], v[8:9], 1, s[4:5]
    dd 0x500c0d08    ; 01918: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 0191c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x01000000, 0x00000006    ; 01920: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 0192c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01930: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380600ff, 0x00000280    ; 01934: v_or_b32_e32 v3, 0x280, v0
    dd 0xd72d0002, 0x0201ff03, 0x0924924a    ; 0193c: v_mul_hi_u32 v2, v3, 0x924924a
    dd 0xd60a0003, 0x040dff02, 0xffffffe4    ; 01948: v_mad_i32_i24 v3, v2, 0xffffffe4, v3
    dd 0x7c98040f    ; 01954: v_cmp_gt_u32_e32 vcc_lo, s15, v2
    dd 0xd44c0000, 0x02020601    ; 01958: v_cmp_gt_u32_e64 s0, s1, v3
    dd 0x8b06006a    ; 01960: s_and_b32 s6, vcc_lo, s0
    dd 0xbe802006    ; 01964: s_and_saveexec_b32 s0, s6
    dd 0xbfa50012    ; 01968: s_cbranch_execz 18
    dd 0xcf452084, 0x00030012, 0x07540206    ; 0196c: v_dual_lshlrev_b32 v6, 4, v3 :: v_dual_bitop2_b32 v7, s18, v2 bitop3:0x54
    dd 0xd60b0003, 0x0419ff02, 0x000001d0    ; 01978: v_mad_u32_u24 v3, v2, 0x1d0, v6
    dd 0xd6fa0008, 0x02002307    ; 01984: v_mad_nc_u64_u32 v[8:9], v7, s17, 0
    dd 0x7e0e0280    ; 0198c: v_mov_b32_e32 v7, 0
    dd 0xdbfc0000, 0x02000003    ; 01990: ds_load_b128 v[2:5], v3
    dd 0xd6520008, 0x00110308    ; 01998: v_lshl_add_u64 v[8:9], v[8:9], 1, s[4:5]
    dd 0x500c0d08    ; 019a0: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 019a4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x01000000, 0x00000006    ; 019a8: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 019b4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 019b8: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380600ff, 0x00000300    ; 019bc: v_or_b32_e32 v3, 0x300, v0
    dd 0xd72d0002, 0x0201ff03, 0x0924924a    ; 019c4: v_mul_hi_u32 v2, v3, 0x924924a
    dd 0xd60a0003, 0x040dff02, 0xffffffe4    ; 019d0: v_mad_i32_i24 v3, v2, 0xffffffe4, v3
    dd 0x7c98040f    ; 019dc: v_cmp_gt_u32_e32 vcc_lo, s15, v2
    dd 0xd44c0000, 0x02020601    ; 019e0: v_cmp_gt_u32_e64 s0, s1, v3
    dd 0x8b06006a    ; 019e8: s_and_b32 s6, vcc_lo, s0
    dd 0xbe802006    ; 019ec: s_and_saveexec_b32 s0, s6
    dd 0xbfa50012    ; 019f0: s_cbranch_execz 18
    dd 0xcf452084, 0x00030012, 0x07540206    ; 019f4: v_dual_lshlrev_b32 v6, 4, v3 :: v_dual_bitop2_b32 v7, s18, v2 bitop3:0x54
    dd 0xd60b0003, 0x0419ff02, 0x000001d0    ; 01a00: v_mad_u32_u24 v3, v2, 0x1d0, v6
    dd 0xd6fa0008, 0x02002307    ; 01a0c: v_mad_nc_u64_u32 v[8:9], v7, s17, 0
    dd 0x7e0e0280    ; 01a14: v_mov_b32_e32 v7, 0
    dd 0xdbfc0000, 0x02000003    ; 01a18: ds_load_b128 v[2:5], v3
    dd 0xd6520008, 0x00110308    ; 01a20: v_lshl_add_u64 v[8:9], v[8:9], 1, s[4:5]
    dd 0x500c0d08    ; 01a28: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 01a2c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x01000000, 0x00000006    ; 01a30: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 01a3c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01a40: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380600ff, 0x00000380    ; 01a44: v_or_b32_e32 v3, 0x380, v0
    dd 0xd72d0002, 0x0201ff03, 0x0924924a    ; 01a4c: v_mul_hi_u32 v2, v3, 0x924924a
    dd 0xd60a0003, 0x040dff02, 0xffffffe4    ; 01a58: v_mad_i32_i24 v3, v2, 0xffffffe4, v3
    dd 0x7c98040f    ; 01a64: v_cmp_gt_u32_e32 vcc_lo, s15, v2
    dd 0xd44c0000, 0x02020601    ; 01a68: v_cmp_gt_u32_e64 s0, s1, v3
    dd 0x8b06006a    ; 01a70: s_and_b32 s6, vcc_lo, s0
    dd 0xbe802006    ; 01a74: s_and_saveexec_b32 s0, s6
    dd 0xbfa50012    ; 01a78: s_cbranch_execz 18
    dd 0xcf452084, 0x00030012, 0x07540206    ; 01a7c: v_dual_lshlrev_b32 v6, 4, v3 :: v_dual_bitop2_b32 v7, s18, v2 bitop3:0x54
    dd 0xd60b0003, 0x0419ff02, 0x000001d0    ; 01a88: v_mad_u32_u24 v3, v2, 0x1d0, v6
    dd 0xd6fa0008, 0x02002307    ; 01a94: v_mad_nc_u64_u32 v[8:9], v7, s17, 0
    dd 0x7e0e0280    ; 01a9c: v_mov_b32_e32 v7, 0
    dd 0xdbfc0000, 0x02000003    ; 01aa0: ds_load_b128 v[2:5], v3
    dd 0xd6520008, 0x00110308    ; 01aa8: v_lshl_add_u64 v[8:9], v[8:9], 1, s[4:5]
    dd 0x500c0d08    ; 01ab0: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 01ab4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x01000000, 0x00000006    ; 01ab8: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 01ac4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01ac8: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380600ff, 0x00000400    ; 01acc: v_or_b32_e32 v3, 0x400, v0
    dd 0xd72d0002, 0x0201ff03, 0x0924924a    ; 01ad4: v_mul_hi_u32 v2, v3, 0x924924a
    dd 0xd60a0003, 0x040dff02, 0xffffffe4    ; 01ae0: v_mad_i32_i24 v3, v2, 0xffffffe4, v3
    dd 0x7c98040f    ; 01aec: v_cmp_gt_u32_e32 vcc_lo, s15, v2
    dd 0xd44c0000, 0x02020601    ; 01af0: v_cmp_gt_u32_e64 s0, s1, v3
    dd 0x8b06006a    ; 01af8: s_and_b32 s6, vcc_lo, s0
    dd 0xbe802006    ; 01afc: s_and_saveexec_b32 s0, s6
    dd 0xbfa50012    ; 01b00: s_cbranch_execz 18
    dd 0xcf452084, 0x00030012, 0x07540206    ; 01b04: v_dual_lshlrev_b32 v6, 4, v3 :: v_dual_bitop2_b32 v7, s18, v2 bitop3:0x54
    dd 0xd60b0003, 0x0419ff02, 0x000001d0    ; 01b10: v_mad_u32_u24 v3, v2, 0x1d0, v6
    dd 0xd6fa0008, 0x02002307    ; 01b1c: v_mad_nc_u64_u32 v[8:9], v7, s17, 0
    dd 0x7e0e0280    ; 01b24: v_mov_b32_e32 v7, 0
    dd 0xdbfc0000, 0x02000003    ; 01b28: ds_load_b128 v[2:5], v3
    dd 0xd6520008, 0x00110308    ; 01b30: v_lshl_add_u64 v[8:9], v[8:9], 1, s[4:5]
    dd 0x500c0d08    ; 01b38: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 01b3c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x01000000, 0x00000006    ; 01b40: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 01b4c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01b50: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380600ff, 0x00000480    ; 01b54: v_or_b32_e32 v3, 0x480, v0
    dd 0xd72d0002, 0x0201ff03, 0x0924924a    ; 01b5c: v_mul_hi_u32 v2, v3, 0x924924a
    dd 0xd60a0003, 0x040dff02, 0xffffffe4    ; 01b68: v_mad_i32_i24 v3, v2, 0xffffffe4, v3
    dd 0x7c98040f    ; 01b74: v_cmp_gt_u32_e32 vcc_lo, s15, v2
    dd 0xd44c0000, 0x02020601    ; 01b78: v_cmp_gt_u32_e64 s0, s1, v3
    dd 0x8b06006a    ; 01b80: s_and_b32 s6, vcc_lo, s0
    dd 0xbe802006    ; 01b84: s_and_saveexec_b32 s0, s6
    dd 0xbfa50012    ; 01b88: s_cbranch_execz 18
    dd 0xcf450084, 0x00030012, 0x07000206    ; 01b8c: v_dual_lshlrev_b32 v6, 4, v3 :: v_dual_add_nc_u32 v7, s18, v2
    dd 0xd60b0003, 0x0419ff02, 0x000001d0    ; 01b98: v_mad_u32_u24 v3, v2, 0x1d0, v6
    dd 0xd6fa0008, 0x02002307    ; 01ba4: v_mad_nc_u64_u32 v[8:9], v7, s17, 0
    dd 0x7e0e0280    ; 01bac: v_mov_b32_e32 v7, 0
    dd 0xdbfc0000, 0x02000003    ; 01bb0: ds_load_b128 v[2:5], v3
    dd 0xd6520008, 0x00110308    ; 01bb8: v_lshl_add_u64 v[8:9], v[8:9], 1, s[4:5]
    dd 0x500c0d08    ; 01bc0: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 01bc4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x01000000, 0x00000006    ; 01bc8: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 01bd4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01bd8: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380600ff, 0x00000500    ; 01bdc: v_or_b32_e32 v3, 0x500, v0
    dd 0xd72d0002, 0x0201ff03, 0x0924924a    ; 01be4: v_mul_hi_u32 v2, v3, 0x924924a
    dd 0xd60a0003, 0x040dff02, 0xffffffe4    ; 01bf0: v_mad_i32_i24 v3, v2, 0xffffffe4, v3
    dd 0x7c98040f    ; 01bfc: v_cmp_gt_u32_e32 vcc_lo, s15, v2
    dd 0xd44c0000, 0x02020601    ; 01c00: v_cmp_gt_u32_e64 s0, s1, v3
    dd 0x8b06006a    ; 01c08: s_and_b32 s6, vcc_lo, s0
    dd 0xbe802006    ; 01c0c: s_and_saveexec_b32 s0, s6
    dd 0xbfa50012    ; 01c10: s_cbranch_execz 18
    dd 0xcf450084, 0x00030012, 0x07000206    ; 01c14: v_dual_lshlrev_b32 v6, 4, v3 :: v_dual_add_nc_u32 v7, s18, v2
    dd 0xd60b0003, 0x0419ff02, 0x000001d0    ; 01c20: v_mad_u32_u24 v3, v2, 0x1d0, v6
    dd 0xd6fa0008, 0x02002307    ; 01c2c: v_mad_nc_u64_u32 v[8:9], v7, s17, 0
    dd 0x7e0e0280    ; 01c34: v_mov_b32_e32 v7, 0
    dd 0xdbfc0000, 0x02000003    ; 01c38: ds_load_b128 v[2:5], v3
    dd 0xd6520008, 0x00110308    ; 01c40: v_lshl_add_u64 v[8:9], v[8:9], 1, s[4:5]
    dd 0x500c0d08    ; 01c48: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 01c4c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x01000000, 0x00000006    ; 01c50: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 01c5c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01c60: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380600ff, 0x00000580    ; 01c64: v_or_b32_e32 v3, 0x580, v0
    dd 0xd72d0002, 0x0201ff03, 0x0924924a    ; 01c6c: v_mul_hi_u32 v2, v3, 0x924924a
    dd 0xd60a0003, 0x040dff02, 0xffffffe4    ; 01c78: v_mad_i32_i24 v3, v2, 0xffffffe4, v3
    dd 0x7c98040f    ; 01c84: v_cmp_gt_u32_e32 vcc_lo, s15, v2
    dd 0xd44c0000, 0x02020601    ; 01c88: v_cmp_gt_u32_e64 s0, s1, v3
    dd 0x8b06006a    ; 01c90: s_and_b32 s6, vcc_lo, s0
    dd 0xbe802006    ; 01c94: s_and_saveexec_b32 s0, s6
    dd 0xbfa50012    ; 01c98: s_cbranch_execz 18
    dd 0xcf450084, 0x00030012, 0x07000206    ; 01c9c: v_dual_lshlrev_b32 v6, 4, v3 :: v_dual_add_nc_u32 v7, s18, v2
    dd 0xd60b0003, 0x0419ff02, 0x000001d0    ; 01ca8: v_mad_u32_u24 v3, v2, 0x1d0, v6
    dd 0xd6fa0008, 0x02002307    ; 01cb4: v_mad_nc_u64_u32 v[8:9], v7, s17, 0
    dd 0x7e0e0280    ; 01cbc: v_mov_b32_e32 v7, 0
    dd 0xdbfc0000, 0x02000003    ; 01cc0: ds_load_b128 v[2:5], v3
    dd 0xd6520008, 0x00110308    ; 01cc8: v_lshl_add_u64 v[8:9], v[8:9], 1, s[4:5]
    dd 0x500c0d08    ; 01cd0: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 01cd4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x01000000, 0x00000006    ; 01cd8: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 01ce4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01ce8: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380600ff, 0x00000600    ; 01cec: v_or_b32_e32 v3, 0x600, v0
    dd 0xd72d0002, 0x0201ff03, 0x0924924a    ; 01cf4: v_mul_hi_u32 v2, v3, 0x924924a
    dd 0xd60a0003, 0x040dff02, 0xffffffe4    ; 01d00: v_mad_i32_i24 v3, v2, 0xffffffe4, v3
    dd 0x7c98040f    ; 01d0c: v_cmp_gt_u32_e32 vcc_lo, s15, v2
    dd 0xd44c0000, 0x02020601    ; 01d10: v_cmp_gt_u32_e64 s0, s1, v3
    dd 0x8b06006a    ; 01d18: s_and_b32 s6, vcc_lo, s0
    dd 0xbe802006    ; 01d1c: s_and_saveexec_b32 s0, s6
    dd 0xbfa50012    ; 01d20: s_cbranch_execz 18
    dd 0xcf450084, 0x00030012, 0x07000206    ; 01d24: v_dual_lshlrev_b32 v6, 4, v3 :: v_dual_add_nc_u32 v7, s18, v2
    dd 0xd60b0003, 0x0419ff02, 0x000001d0    ; 01d30: v_mad_u32_u24 v3, v2, 0x1d0, v6
    dd 0xd6fa0008, 0x02002307    ; 01d3c: v_mad_nc_u64_u32 v[8:9], v7, s17, 0
    dd 0x7e0e0280    ; 01d44: v_mov_b32_e32 v7, 0
    dd 0xdbfc0000, 0x02000003    ; 01d48: ds_load_b128 v[2:5], v3
    dd 0xd6520008, 0x00110308    ; 01d50: v_lshl_add_u64 v[8:9], v[8:9], 1, s[4:5]
    dd 0x500c0d08    ; 01d58: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 01d5c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x01000000, 0x00000006    ; 01d60: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 01d6c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01d70: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380600ff, 0x00000680    ; 01d74: v_or_b32_e32 v3, 0x680, v0
    dd 0xd72d0002, 0x0201ff03, 0x0924924a    ; 01d7c: v_mul_hi_u32 v2, v3, 0x924924a
    dd 0xd60a0003, 0x040dff02, 0xffffffe4    ; 01d88: v_mad_i32_i24 v3, v2, 0xffffffe4, v3
    dd 0x7c98040f    ; 01d94: v_cmp_gt_u32_e32 vcc_lo, s15, v2
    dd 0xd44c0000, 0x02020601    ; 01d98: v_cmp_gt_u32_e64 s0, s1, v3
    dd 0x8b06006a    ; 01da0: s_and_b32 s6, vcc_lo, s0
    dd 0xbe802006    ; 01da4: s_and_saveexec_b32 s0, s6
    dd 0xbfa50012    ; 01da8: s_cbranch_execz 18
    dd 0xcf450084, 0x00030012, 0x07000206    ; 01dac: v_dual_lshlrev_b32 v6, 4, v3 :: v_dual_add_nc_u32 v7, s18, v2
    dd 0xd60b0003, 0x0419ff02, 0x000001d0    ; 01db8: v_mad_u32_u24 v3, v2, 0x1d0, v6
    dd 0xd6fa0008, 0x02002307    ; 01dc4: v_mad_nc_u64_u32 v[8:9], v7, s17, 0
    dd 0x7e0e0280    ; 01dcc: v_mov_b32_e32 v7, 0
    dd 0xdbfc0000, 0x02000003    ; 01dd0: ds_load_b128 v[2:5], v3
    dd 0xd6520008, 0x00110308    ; 01dd8: v_lshl_add_u64 v[8:9], v[8:9], 1, s[4:5]
    dd 0x500c0d08    ; 01de0: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 01de4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x01000000, 0x00000006    ; 01de8: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 01df4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01df8: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380600ff, 0x00000700    ; 01dfc: v_or_b32_e32 v3, 0x700, v0
    dd 0xd72d0002, 0x0201ff03, 0x0924924a    ; 01e04: v_mul_hi_u32 v2, v3, 0x924924a
    dd 0xd60a0003, 0x040dff02, 0xffffffe4    ; 01e10: v_mad_i32_i24 v3, v2, 0xffffffe4, v3
    dd 0x7c98040f    ; 01e1c: v_cmp_gt_u32_e32 vcc_lo, s15, v2
    dd 0xd44c0000, 0x02020601    ; 01e20: v_cmp_gt_u32_e64 s0, s1, v3
    dd 0x8b06006a    ; 01e28: s_and_b32 s6, vcc_lo, s0
    dd 0xbe802006    ; 01e2c: s_and_saveexec_b32 s0, s6
    dd 0xbfa50012    ; 01e30: s_cbranch_execz 18
    dd 0xcf450084, 0x00030012, 0x07000206    ; 01e34: v_dual_lshlrev_b32 v6, 4, v3 :: v_dual_add_nc_u32 v7, s18, v2
    dd 0xd60b0003, 0x0419ff02, 0x000001d0    ; 01e40: v_mad_u32_u24 v3, v2, 0x1d0, v6
    dd 0xd6fa0008, 0x02002307    ; 01e4c: v_mad_nc_u64_u32 v[8:9], v7, s17, 0
    dd 0x7e0e0280    ; 01e54: v_mov_b32_e32 v7, 0
    dd 0xdbfc0000, 0x02000003    ; 01e58: ds_load_b128 v[2:5], v3
    dd 0xd6520008, 0x00110308    ; 01e60: v_lshl_add_u64 v[8:9], v[8:9], 1, s[4:5]
    dd 0x500c0d08    ; 01e68: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 01e6c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x01000000, 0x00000006    ; 01e70: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 01e7c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01e80: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380600ff, 0x00000780    ; 01e84: v_or_b32_e32 v3, 0x780, v0
    dd 0xd72d0002, 0x0201ff03, 0x0924924a    ; 01e8c: v_mul_hi_u32 v2, v3, 0x924924a
    dd 0xd60a0003, 0x040dff02, 0xffffffe4    ; 01e98: v_mad_i32_i24 v3, v2, 0xffffffe4, v3
    dd 0x7c98040f    ; 01ea4: v_cmp_gt_u32_e32 vcc_lo, s15, v2
    dd 0xd44c0000, 0x02020601    ; 01ea8: v_cmp_gt_u32_e64 s0, s1, v3
    dd 0x8b06006a    ; 01eb0: s_and_b32 s6, vcc_lo, s0
    dd 0xbe802006    ; 01eb4: s_and_saveexec_b32 s0, s6
    dd 0xbfa50012    ; 01eb8: s_cbranch_execz 18
    dd 0xcf450084, 0x00030012, 0x07000206    ; 01ebc: v_dual_lshlrev_b32 v6, 4, v3 :: v_dual_add_nc_u32 v7, s18, v2
    dd 0xd60b0003, 0x0419ff02, 0x000001d0    ; 01ec8: v_mad_u32_u24 v3, v2, 0x1d0, v6
    dd 0xd6fa0008, 0x02002307    ; 01ed4: v_mad_nc_u64_u32 v[8:9], v7, s17, 0
    dd 0x7e0e0280    ; 01edc: v_mov_b32_e32 v7, 0
    dd 0xdbfc0000, 0x02000003    ; 01ee0: ds_load_b128 v[2:5], v3
    dd 0xd6520008, 0x00110308    ; 01ee8: v_lshl_add_u64 v[8:9], v[8:9], 1, s[4:5]
    dd 0x500c0d08    ; 01ef0: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 01ef4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x01000000, 0x00000006    ; 01ef8: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 01f04: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01f08: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380600ff, 0x00000800    ; 01f0c: v_or_b32_e32 v3, 0x800, v0
    dd 0xd72d0002, 0x0201ff03, 0x0924924a    ; 01f14: v_mul_hi_u32 v2, v3, 0x924924a
    dd 0xd60a0003, 0x040dff02, 0xffffffe4    ; 01f20: v_mad_i32_i24 v3, v2, 0xffffffe4, v3
    dd 0x7c98040f    ; 01f2c: v_cmp_gt_u32_e32 vcc_lo, s15, v2
    dd 0xd44c0000, 0x02020601    ; 01f30: v_cmp_gt_u32_e64 s0, s1, v3
    dd 0x8b06006a    ; 01f38: s_and_b32 s6, vcc_lo, s0
    dd 0xbe802006    ; 01f3c: s_and_saveexec_b32 s0, s6
    dd 0xbfa50012    ; 01f40: s_cbranch_execz 18
    dd 0xcf452084, 0x00030012, 0x07540206    ; 01f44: v_dual_lshlrev_b32 v6, 4, v3 :: v_dual_bitop2_b32 v7, s18, v2 bitop3:0x54
    dd 0xd60b0003, 0x0419ff02, 0x000001d0    ; 01f50: v_mad_u32_u24 v3, v2, 0x1d0, v6
    dd 0xd6fa0008, 0x02002307    ; 01f5c: v_mad_nc_u64_u32 v[8:9], v7, s17, 0
    dd 0x7e0e0280    ; 01f64: v_mov_b32_e32 v7, 0
    dd 0xdbfc0000, 0x02000003    ; 01f68: ds_load_b128 v[2:5], v3
    dd 0xd6520008, 0x00110308    ; 01f70: v_lshl_add_u64 v[8:9], v[8:9], 1, s[4:5]
    dd 0x500c0d08    ; 01f78: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 01f7c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x01000000, 0x00000006    ; 01f80: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 01f8c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01f90: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380600ff, 0x00000880    ; 01f94: v_or_b32_e32 v3, 0x880, v0
    dd 0xd72d0002, 0x0201ff03, 0x0924924a    ; 01f9c: v_mul_hi_u32 v2, v3, 0x924924a
    dd 0xd60a0003, 0x040dff02, 0xffffffe4    ; 01fa8: v_mad_i32_i24 v3, v2, 0xffffffe4, v3
    dd 0x7c98040f    ; 01fb4: v_cmp_gt_u32_e32 vcc_lo, s15, v2
    dd 0xd44c0000, 0x02020601    ; 01fb8: v_cmp_gt_u32_e64 s0, s1, v3
    dd 0x8b06006a    ; 01fc0: s_and_b32 s6, vcc_lo, s0
    dd 0xbe802006    ; 01fc4: s_and_saveexec_b32 s0, s6
    dd 0xbfa50012    ; 01fc8: s_cbranch_execz 18
    dd 0xcf450084, 0x00030012, 0x07000206    ; 01fcc: v_dual_lshlrev_b32 v6, 4, v3 :: v_dual_add_nc_u32 v7, s18, v2
    dd 0xd60b0003, 0x0419ff02, 0x000001d0    ; 01fd8: v_mad_u32_u24 v3, v2, 0x1d0, v6
    dd 0xd6fa0008, 0x02002307    ; 01fe4: v_mad_nc_u64_u32 v[8:9], v7, s17, 0
    dd 0x7e0e0280    ; 01fec: v_mov_b32_e32 v7, 0
    dd 0xdbfc0000, 0x02000003    ; 01ff0: ds_load_b128 v[2:5], v3
    dd 0xd6520008, 0x00110308    ; 01ff8: v_lshl_add_u64 v[8:9], v[8:9], 1, s[4:5]
    dd 0x500c0d08    ; 02000: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 02004: s_wait_dscnt 0x0
    dd 0xee07407c, 0x01000000, 0x00000006    ; 02008: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 02014: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 02018: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380600ff, 0x00000900    ; 0201c: v_or_b32_e32 v3, 0x900, v0
    dd 0xd72d0002, 0x0201ff03, 0x0924924a    ; 02024: v_mul_hi_u32 v2, v3, 0x924924a
    dd 0xd60a0003, 0x040dff02, 0xffffffe4    ; 02030: v_mad_i32_i24 v3, v2, 0xffffffe4, v3
    dd 0x7c98040f    ; 0203c: v_cmp_gt_u32_e32 vcc_lo, s15, v2
    dd 0xd44c0000, 0x02020601    ; 02040: v_cmp_gt_u32_e64 s0, s1, v3
    dd 0x8b06006a    ; 02048: s_and_b32 s6, vcc_lo, s0
    dd 0xbe802006    ; 0204c: s_and_saveexec_b32 s0, s6
    dd 0xbfa50012    ; 02050: s_cbranch_execz 18
    dd 0xcf450084, 0x00030012, 0x07000206    ; 02054: v_dual_lshlrev_b32 v6, 4, v3 :: v_dual_add_nc_u32 v7, s18, v2
    dd 0xd60b0003, 0x0419ff02, 0x000001d0    ; 02060: v_mad_u32_u24 v3, v2, 0x1d0, v6
    dd 0xd6fa0008, 0x02002307    ; 0206c: v_mad_nc_u64_u32 v[8:9], v7, s17, 0
    dd 0x7e0e0280    ; 02074: v_mov_b32_e32 v7, 0
    dd 0xdbfc0000, 0x02000003    ; 02078: ds_load_b128 v[2:5], v3
    dd 0xd6520008, 0x00110308    ; 02080: v_lshl_add_u64 v[8:9], v[8:9], 1, s[4:5]
    dd 0x500c0d08    ; 02088: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 0208c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x01000000, 0x00000006    ; 02090: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 0209c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 020a0: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380600ff, 0x00000980    ; 020a4: v_or_b32_e32 v3, 0x980, v0
    dd 0xd72d0002, 0x0201ff03, 0x0924924a    ; 020ac: v_mul_hi_u32 v2, v3, 0x924924a
    dd 0xd60a0003, 0x040dff02, 0xffffffe4    ; 020b8: v_mad_i32_i24 v3, v2, 0xffffffe4, v3
    dd 0x7c98040f    ; 020c4: v_cmp_gt_u32_e32 vcc_lo, s15, v2
    dd 0xd44c0000, 0x02020601    ; 020c8: v_cmp_gt_u32_e64 s0, s1, v3
    dd 0x8b06006a    ; 020d0: s_and_b32 s6, vcc_lo, s0
    dd 0xbe802006    ; 020d4: s_and_saveexec_b32 s0, s6
    dd 0xbfa50012    ; 020d8: s_cbranch_execz 18
    dd 0xcf450084, 0x00030012, 0x07000206    ; 020dc: v_dual_lshlrev_b32 v6, 4, v3 :: v_dual_add_nc_u32 v7, s18, v2
    dd 0xd60b0003, 0x0419ff02, 0x000001d0    ; 020e8: v_mad_u32_u24 v3, v2, 0x1d0, v6
    dd 0xd6fa0008, 0x02002307    ; 020f4: v_mad_nc_u64_u32 v[8:9], v7, s17, 0
    dd 0x7e0e0280    ; 020fc: v_mov_b32_e32 v7, 0
    dd 0xdbfc0000, 0x02000003    ; 02100: ds_load_b128 v[2:5], v3
    dd 0xd6520008, 0x00110308    ; 02108: v_lshl_add_u64 v[8:9], v[8:9], 1, s[4:5]
    dd 0x500c0d08    ; 02110: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 02114: s_wait_dscnt 0x0
    dd 0xee07407c, 0x01000000, 0x00000006    ; 02118: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 02124: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 02128: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380600ff, 0x00000a00    ; 0212c: v_or_b32_e32 v3, 0xa00, v0
    dd 0xd72d0002, 0x0201ff03, 0x0924924a    ; 02134: v_mul_hi_u32 v2, v3, 0x924924a
    dd 0xd60a0003, 0x040dff02, 0xffffffe4    ; 02140: v_mad_i32_i24 v3, v2, 0xffffffe4, v3
    dd 0x7c98040f    ; 0214c: v_cmp_gt_u32_e32 vcc_lo, s15, v2
    dd 0xd44c0000, 0x02020601    ; 02150: v_cmp_gt_u32_e64 s0, s1, v3
    dd 0x8b06006a    ; 02158: s_and_b32 s6, vcc_lo, s0
    dd 0xbe802006    ; 0215c: s_and_saveexec_b32 s0, s6
    dd 0xbfa50012    ; 02160: s_cbranch_execz 18
    dd 0xcf450084, 0x00030012, 0x07000206    ; 02164: v_dual_lshlrev_b32 v6, 4, v3 :: v_dual_add_nc_u32 v7, s18, v2
    dd 0xd60b0003, 0x0419ff02, 0x000001d0    ; 02170: v_mad_u32_u24 v3, v2, 0x1d0, v6
    dd 0xd6fa0008, 0x02002307    ; 0217c: v_mad_nc_u64_u32 v[8:9], v7, s17, 0
    dd 0x7e0e0280    ; 02184: v_mov_b32_e32 v7, 0
    dd 0xdbfc0000, 0x02000003    ; 02188: ds_load_b128 v[2:5], v3
    dd 0xd6520008, 0x00110308    ; 02190: v_lshl_add_u64 v[8:9], v[8:9], 1, s[4:5]
    dd 0x500c0d08    ; 02198: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 0219c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x01000000, 0x00000006    ; 021a0: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 021ac: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 021b0: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380600ff, 0x00000a80    ; 021b4: v_or_b32_e32 v3, 0xa80, v0
    dd 0xd72d0002, 0x0201ff03, 0x0924924a    ; 021bc: v_mul_hi_u32 v2, v3, 0x924924a
    dd 0xd60a0003, 0x040dff02, 0xffffffe4    ; 021c8: v_mad_i32_i24 v3, v2, 0xffffffe4, v3
    dd 0x7c98040f    ; 021d4: v_cmp_gt_u32_e32 vcc_lo, s15, v2
    dd 0xd44c0000, 0x02020601    ; 021d8: v_cmp_gt_u32_e64 s0, s1, v3
    dd 0x8b06006a    ; 021e0: s_and_b32 s6, vcc_lo, s0
    dd 0xbe802006    ; 021e4: s_and_saveexec_b32 s0, s6
    dd 0xbfa50012    ; 021e8: s_cbranch_execz 18
    dd 0xcf450084, 0x00030012, 0x07000206    ; 021ec: v_dual_lshlrev_b32 v6, 4, v3 :: v_dual_add_nc_u32 v7, s18, v2
    dd 0xd60b0003, 0x0419ff02, 0x000001d0    ; 021f8: v_mad_u32_u24 v3, v2, 0x1d0, v6
    dd 0xd6fa0008, 0x02002307    ; 02204: v_mad_nc_u64_u32 v[8:9], v7, s17, 0
    dd 0x7e0e0280    ; 0220c: v_mov_b32_e32 v7, 0
    dd 0xdbfc0000, 0x02000003    ; 02210: ds_load_b128 v[2:5], v3
    dd 0xd6520008, 0x00110308    ; 02218: v_lshl_add_u64 v[8:9], v[8:9], 1, s[4:5]
    dd 0x500c0d08    ; 02220: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 02224: s_wait_dscnt 0x0
    dd 0xee07407c, 0x01000000, 0x00000006    ; 02228: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 02234: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 02238: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380600ff, 0x00000b00    ; 0223c: v_or_b32_e32 v3, 0xb00, v0
    dd 0xd72d0002, 0x0201ff03, 0x0924924a    ; 02244: v_mul_hi_u32 v2, v3, 0x924924a
    dd 0xd60a0003, 0x040dff02, 0xffffffe4    ; 02250: v_mad_i32_i24 v3, v2, 0xffffffe4, v3
    dd 0x7c98040f    ; 0225c: v_cmp_gt_u32_e32 vcc_lo, s15, v2
    dd 0xd44c0000, 0x02020601    ; 02260: v_cmp_gt_u32_e64 s0, s1, v3
    dd 0x8b06006a    ; 02268: s_and_b32 s6, vcc_lo, s0
    dd 0xbe802006    ; 0226c: s_and_saveexec_b32 s0, s6
    dd 0xbfa50012    ; 02270: s_cbranch_execz 18
    dd 0xcf450084, 0x00030012, 0x07000206    ; 02274: v_dual_lshlrev_b32 v6, 4, v3 :: v_dual_add_nc_u32 v7, s18, v2
    dd 0xd60b0003, 0x0419ff02, 0x000001d0    ; 02280: v_mad_u32_u24 v3, v2, 0x1d0, v6
    dd 0xd6fa0008, 0x02002307    ; 0228c: v_mad_nc_u64_u32 v[8:9], v7, s17, 0
    dd 0x7e0e0280    ; 02294: v_mov_b32_e32 v7, 0
    dd 0xdbfc0000, 0x02000003    ; 02298: ds_load_b128 v[2:5], v3
    dd 0xd6520008, 0x00110308    ; 022a0: v_lshl_add_u64 v[8:9], v[8:9], 1, s[4:5]
    dd 0x500c0d08    ; 022a8: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 022ac: s_wait_dscnt 0x0
    dd 0xee07407c, 0x01000000, 0x00000006    ; 022b0: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 022bc: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 022c0: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380600ff, 0x00000b80    ; 022c4: v_or_b32_e32 v3, 0xb80, v0
    dd 0xd72d0002, 0x0201ff03, 0x0924924a    ; 022cc: v_mul_hi_u32 v2, v3, 0x924924a
    dd 0xd60a0003, 0x040dff02, 0xffffffe4    ; 022d8: v_mad_i32_i24 v3, v2, 0xffffffe4, v3
    dd 0x7c98040f    ; 022e4: v_cmp_gt_u32_e32 vcc_lo, s15, v2
    dd 0xd44c0000, 0x02020601    ; 022e8: v_cmp_gt_u32_e64 s0, s1, v3
    dd 0x8b06006a    ; 022f0: s_and_b32 s6, vcc_lo, s0
    dd 0xbe802006    ; 022f4: s_and_saveexec_b32 s0, s6
    dd 0xbfa50012    ; 022f8: s_cbranch_execz 18
    dd 0xcf450084, 0x00030012, 0x07000206    ; 022fc: v_dual_lshlrev_b32 v6, 4, v3 :: v_dual_add_nc_u32 v7, s18, v2
    dd 0xd60b0003, 0x0419ff02, 0x000001d0    ; 02308: v_mad_u32_u24 v3, v2, 0x1d0, v6
    dd 0xd6fa0008, 0x02002307    ; 02314: v_mad_nc_u64_u32 v[8:9], v7, s17, 0
    dd 0x7e0e0280    ; 0231c: v_mov_b32_e32 v7, 0
    dd 0xdbfc0000, 0x02000003    ; 02320: ds_load_b128 v[2:5], v3
    dd 0xd6520008, 0x00110308    ; 02328: v_lshl_add_u64 v[8:9], v[8:9], 1, s[4:5]
    dd 0x500c0d08    ; 02330: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 02334: s_wait_dscnt 0x0
    dd 0xee07407c, 0x01000000, 0x00000006    ; 02338: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 02344: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 02348: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380600ff, 0x00000c00    ; 0234c: v_or_b32_e32 v3, 0xc00, v0
    dd 0xd72d0002, 0x0201ff03, 0x0924924a    ; 02354: v_mul_hi_u32 v2, v3, 0x924924a
    dd 0xd60a0003, 0x040dff02, 0xffffffe4    ; 02360: v_mad_i32_i24 v3, v2, 0xffffffe4, v3
    dd 0x7c98040f    ; 0236c: v_cmp_gt_u32_e32 vcc_lo, s15, v2
    dd 0xd44c0000, 0x02020601    ; 02370: v_cmp_gt_u32_e64 s0, s1, v3
    dd 0x8b06006a    ; 02378: s_and_b32 s6, vcc_lo, s0
    dd 0xbe802006    ; 0237c: s_and_saveexec_b32 s0, s6
    dd 0xbfa50012    ; 02380: s_cbranch_execz 18
    dd 0xcf450084, 0x00030012, 0x07000206    ; 02384: v_dual_lshlrev_b32 v6, 4, v3 :: v_dual_add_nc_u32 v7, s18, v2
    dd 0xd60b0003, 0x0419ff02, 0x000001d0    ; 02390: v_mad_u32_u24 v3, v2, 0x1d0, v6
    dd 0xd6fa0008, 0x02002307    ; 0239c: v_mad_nc_u64_u32 v[8:9], v7, s17, 0
    dd 0x7e0e0280    ; 023a4: v_mov_b32_e32 v7, 0
    dd 0xdbfc0000, 0x02000003    ; 023a8: ds_load_b128 v[2:5], v3
    dd 0xd6520008, 0x00110308    ; 023b0: v_lshl_add_u64 v[8:9], v[8:9], 1, s[4:5]
    dd 0x500c0d08    ; 023b8: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 023bc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x01000000, 0x00000006    ; 023c0: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 023cc: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 023d0: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380600ff, 0x00000c80    ; 023d4: v_or_b32_e32 v3, 0xc80, v0
    dd 0xd72d0002, 0x0201ff03, 0x0924924a    ; 023dc: v_mul_hi_u32 v2, v3, 0x924924a
    dd 0xd60a0003, 0x040dff02, 0xffffffe4    ; 023e8: v_mad_i32_i24 v3, v2, 0xffffffe4, v3
    dd 0x7c98040f    ; 023f4: v_cmp_gt_u32_e32 vcc_lo, s15, v2
    dd 0xd44c0000, 0x02020601    ; 023f8: v_cmp_gt_u32_e64 s0, s1, v3
    dd 0x8b06006a    ; 02400: s_and_b32 s6, vcc_lo, s0
    dd 0xbe802006    ; 02404: s_and_saveexec_b32 s0, s6
    dd 0xbfa50012    ; 02408: s_cbranch_execz 18
    dd 0xcf450084, 0x00030012, 0x07000206    ; 0240c: v_dual_lshlrev_b32 v6, 4, v3 :: v_dual_add_nc_u32 v7, s18, v2
    dd 0xd60b0003, 0x0419ff02, 0x000001d0    ; 02418: v_mad_u32_u24 v3, v2, 0x1d0, v6
    dd 0xd6fa0008, 0x02002307    ; 02424: v_mad_nc_u64_u32 v[8:9], v7, s17, 0
    dd 0x7e0e0280    ; 0242c: v_mov_b32_e32 v7, 0
    dd 0xdbfc0000, 0x02000003    ; 02430: ds_load_b128 v[2:5], v3
    dd 0xd6520008, 0x00110308    ; 02438: v_lshl_add_u64 v[8:9], v[8:9], 1, s[4:5]
    dd 0x500c0d08    ; 02440: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 02444: s_wait_dscnt 0x0
    dd 0xee07407c, 0x01000000, 0x00000006    ; 02448: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 02454: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 02458: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380600ff, 0x00000d00    ; 0245c: v_or_b32_e32 v3, 0xd00, v0
    dd 0xd72d0002, 0x0201ff03, 0x0924924a    ; 02464: v_mul_hi_u32 v2, v3, 0x924924a
    dd 0xd60a0003, 0x040dff02, 0xffffffe4    ; 02470: v_mad_i32_i24 v3, v2, 0xffffffe4, v3
    dd 0x7c98040f    ; 0247c: v_cmp_gt_u32_e32 vcc_lo, s15, v2
    dd 0xd44c0000, 0x02020601    ; 02480: v_cmp_gt_u32_e64 s0, s1, v3
    dd 0x8b06006a    ; 02488: s_and_b32 s6, vcc_lo, s0
    dd 0xbe802006    ; 0248c: s_and_saveexec_b32 s0, s6
    dd 0xbfa50012    ; 02490: s_cbranch_execz 18
    dd 0xcf450084, 0x00030012, 0x07000206    ; 02494: v_dual_lshlrev_b32 v6, 4, v3 :: v_dual_add_nc_u32 v7, s18, v2
    dd 0xd60b0003, 0x0419ff02, 0x000001d0    ; 024a0: v_mad_u32_u24 v3, v2, 0x1d0, v6
    dd 0xd6fa0008, 0x02002307    ; 024ac: v_mad_nc_u64_u32 v[8:9], v7, s17, 0
    dd 0x7e0e0280    ; 024b4: v_mov_b32_e32 v7, 0
    dd 0xdbfc0000, 0x02000003    ; 024b8: ds_load_b128 v[2:5], v3
    dd 0xd6520008, 0x00110308    ; 024c0: v_lshl_add_u64 v[8:9], v[8:9], 1, s[4:5]
    dd 0x500c0d08    ; 024c8: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 024cc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x01000000, 0x00000006    ; 024d0: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc50000    ; 024dc: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 024e0: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380400ff, 0x00000d80    ; 024e4: v_or_b32_e32 v2, 0xd80, v0
    dd 0xd72d0003, 0x0201ff02, 0x0924924a    ; 024ec: v_mul_hi_u32 v3, v2, 0x924924a
    dd 0xd60a0002, 0x0409ff03, 0xffffffe4    ; 024f8: v_mad_i32_i24 v2, v3, 0xffffffe4, v2
    dd 0x7c98060f    ; 02504: v_cmp_gt_u32_e32 vcc_lo, s15, v3
    dd 0xd44c0000, 0x02020401    ; 02508: v_cmp_gt_u32_e64 s0, s1, v2
    dd 0x8b04006a    ; 02510: s_and_b32 s4, vcc_lo, s0
    dd 0xbfa002f2    ; 02514: s_branch 754
    dd 0xbfa502f1    ; 02518: s_cbranch_execz 753
    dd 0xbe8000ff, 0x00000080    ; 0251c: s_mov_b32 s0, 0x80
    dd 0xcf212080, 0x00000000, 0x0454002b    ; 02524: v_dual_mov_b32 v43, 0 :: v_dual_bitop2_b32 v4, s0, v0 bitop3:0x54
    dd 0xbe830080    ; 02530: s_mov_b32 s3, 0
    dd 0xd60a0005, 0x0401ff01, 0xffffffe4    ; 02534: v_mad_i32_i24 v5, v1, 0xffffffe4, v0
    dd 0xbe9d0003    ; 02540: s_mov_b32 s29, s3
    dd 0xd72d000c, 0x0201ff04, 0x0924924a    ; 02544: v_mul_hi_u32 v12, v4, 0x924924a
    dd 0x8480811c    ; 02550: s_lshl_b64 s[0:1], s[28:29], 1
    dd 0xbe8200ff, 0x00000100    ; 02554: s_mov_b32 s2, 0x100
    dd 0xcf452084, 0x00050002, 0x0d540006    ; 0255c: v_dual_lshlrev_b32 v6, 4, v5 :: v_dual_bitop2_b32 v13, s2, v0 bitop3:0x54
    dd 0xa980000c    ; 02568: s_add_nc_u64 s[0:1], s[12:13], s[0:1]
    dd 0xbe8200ff, 0x00000180    ; 0256c: s_mov_b32 s2, 0x180
    dd 0xcf452083, 0x00050002, 0x1054002a    ; 02574: v_dual_lshlrev_b32 v42, 3, v5 :: v_dual_bitop2_b32 v16, s2, v0 bitop3:0x54
    dd 0xd72d0011, 0x0201ff0d, 0x0924924a    ; 02580: v_mul_hi_u32 v17, v13, 0x924924a
    dd 0xd60a000e, 0x0411ff0c, 0xffffffe4    ; 0258c: v_mad_i32_i24 v14, v12, 0xffffffe4, v4
    dd 0x38040212    ; 02598: v_or_b32_e32 v2, s18, v1
    dd 0x380e1812    ; 0259c: v_or_b32_e32 v7, s18, v12
    dd 0xd60b0001, 0x0419ff01, 0x000001d0    ; 025a0: v_mad_u32_u24 v1, v1, 0x1d0, v6
    dd 0xd72d0012, 0x0201ff10, 0x0924924a    ; 025ac: v_mul_hi_u32 v18, v16, 0x924924a
    dd 0x388200ff, 0x00000d80    ; 025b8: v_or_b32_e32 v65, 0xd80, v0
    dd 0xd6fa0002, 0x02002302    ; 025c0: v_mad_nc_u64_u32 v[2:3], v2, s17, 0
    dd 0xd60a0014, 0x0435ff11, 0xffffffe4    ; 025c8: v_mad_i32_i24 v20, v17, 0xffffffe4, v13
    dd 0x381e2212    ; 025d4: v_or_b32_e32 v15, s18, v17
    dd 0xbe820011    ; 025d8: s_mov_b32 s2, s17
    dd 0x8c047e04    ; 025dc: s_or_b32 s4, s4, exec_lo
    dd 0x386000ff, 0x00000400    ; 025e0: v_or_b32_e32 v48, 0x400, v0
    dd 0xd6520008, 0x00010302    ; 025e8: v_lshl_add_u64 v[8:9], v[2:3], 1, s[0:1]
    dd 0xdbfc0000, 0x02000001    ; 025f0: ds_load_b128 v[2:5], v1
    dd 0x30021c84    ; 025f8: v_lshlrev_b32_e32 v1, 4, v14
    dd 0xd652000a, 0x0421032a    ; 025fc: v_lshl_add_u64 v[10:11], v[42:43], 1, v[8:9]
    dd 0x30541c83    ; 02604: v_lshlrev_b32_e32 v42, 3, v14
    dd 0xd6fa0006, 0x02002307    ; 02608: v_mad_nc_u64_u32 v[6:7], v7, s17, 0
    dd 0xd60b0001, 0x0405ff0c, 0x000001d0    ; 02610: v_mad_u32_u24 v1, v12, 0x1d0, v1
    dd 0x381c2412    ; 0261c: v_or_b32_e32 v14, s18, v18
    dd 0xd6520006, 0x00010306    ; 02620: v_lshl_add_u64 v[6:7], v[6:7], 1, s[0:1]
    dd 0xd652001e, 0x0419032a    ; 02628: v_lshl_add_u64 v[30:31], v[42:43], 1, v[6:7]
    dd 0x30542883    ; 02630: v_lshlrev_b32_e32 v42, 3, v20
    dd 0xd6fa0008, 0x0200230f    ; 02634: v_mad_nc_u64_u32 v[8:9], v15, s17, 0
    dd 0xbfc60000    ; 0263c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x01000000, 0x0000000a    ; 02640: global_store_b128 v[10:11], v[2:5], off
    dd 0xd652000c, 0x00010308    ; 0264c: v_lshl_add_u64 v[12:13], v[8:9], 1, s[0:1]
    dd 0xdbfc0000, 0x06000001    ; 02654: ds_load_b128 v[6:9], v1
    dd 0xd60a0001, 0x0441ff12, 0xffffffe4    ; 0265c: v_mad_i32_i24 v1, v18, 0xffffffe4, v16
    dd 0x382600ff, 0x00000200    ; 02668: v_or_b32_e32 v19, 0x200, v0
    dd 0x382c00ff, 0x00000280    ; 02670: v_or_b32_e32 v22, 0x280, v0
    dd 0x30202884    ; 02678: v_lshlrev_b32_e32 v16, 4, v20
    dd 0xd6fa000e, 0x0200230e    ; 0267c: v_mad_nc_u64_u32 v[14:15], v14, s17, 0
    dd 0x302e0284    ; 02684: v_lshlrev_b32_e32 v23, 4, v1
    dd 0xd72d0015, 0x0201ff13, 0x0924924a    ; 02688: v_mul_hi_u32 v21, v19, 0x924924a
    dd 0xd6520020, 0x0431032a    ; 02694: v_lshl_add_u64 v[32:33], v[42:43], 1, v[12:13]
    dd 0x30540283    ; 0269c: v_lshlrev_b32_e32 v42, 3, v1
    dd 0xd72d0001, 0x0201ff16, 0x0924924a    ; 026a0: v_mul_hi_u32 v1, v22, 0x924924a
    dd 0xbfc50000    ; 026ac: s_wait_xcnt 0x0
    dd 0xd60b000a, 0x045dff12, 0x000001d0    ; 026b0: v_mad_u32_u24 v10, v18, 0x1d0, v23
    dd 0xd60b0002, 0x0441ff11, 0x000001d0    ; 026bc: v_mad_u32_u24 v2, v17, 0x1d0, v16
    dd 0xd652000c, 0x0001030e    ; 026c8: v_lshl_add_u64 v[12:13], v[14:15], 1, s[0:1]
    dd 0xd60a0013, 0x044dff15, 0xffffffe4    ; 026d0: v_mad_i32_i24 v19, v21, 0xffffffe4, v19
    dd 0x38282a12    ; 026dc: v_or_b32_e32 v20, s18, v21
    dd 0xd6520022, 0x0431032a    ; 026e0: v_lshl_add_u64 v[34:35], v[42:43], 1, v[12:13]
    dd 0x30242684    ; 026e8: v_lshlrev_b32_e32 v18, 4, v19
    dd 0xd6fa000e, 0x02002314    ; 026ec: v_mad_nc_u64_u32 v[14:15], v20, s17, 0
    dd 0xd60a0014, 0x0459ff01, 0xffffffe4    ; 026f4: v_mad_i32_i24 v20, v1, 0xffffffe4, v22
    dd 0x382c00ff, 0x00000300    ; 02700: v_or_b32_e32 v22, 0x300, v0
    dd 0xcf452083, 0x00130012, 0x0354012a    ; 02708: v_dual_lshlrev_b32 v42, 3, v19 :: v_dual_bitop2_b32 v3, s18, v1 bitop3:0x54
    dd 0xd60b0012, 0x0449ff15, 0x000001d0    ; 02714: v_mad_u32_u24 v18, v21, 0x1d0, v18
    dd 0x30262884    ; 02720: v_lshlrev_b32_e32 v19, 4, v20
    dd 0xd72d001a, 0x0201ff16, 0x0924924a    ; 02724: v_mul_hi_u32 v26, v22, 0x924924a
    dd 0xd652000e, 0x0001030e    ; 02730: v_lshl_add_u64 v[14:15], v[14:15], 1, s[0:1]
    dd 0xd6fa0010, 0x02002303    ; 02738: v_mad_nc_u64_u32 v[16:17], v3, s17, 0
    dd 0xdbfc0000, 0x02000002    ; 02740: ds_load_b128 v[2:5], v2
    dd 0xdbfc0000, 0x0a00000a    ; 02748: ds_load_b128 v[10:13], v10
    dd 0xbfc60002    ; 02750: s_wait_dscnt 0x2
    dd 0xee07407c, 0x03000000, 0x0000001e    ; 02754: global_store_b128 v[30:31], v[6:9], off
    dd 0xbfc60001    ; 02760: s_wait_dscnt 0x1
    dd 0xee07407c, 0x01000000, 0x00000020    ; 02764: global_store_b128 v[32:33], v[2:5], off
    dd 0xbfc60000    ; 02770: s_wait_dscnt 0x0
    dd 0xee07407c, 0x05000000, 0x00000022    ; 02774: global_store_b128 v[34:35], v[10:13], off
    dd 0xd60a002e, 0x0459ff1a, 0xffffffe4    ; 02780: v_mad_i32_i24 v46, v26, 0xffffffe4, v22
    dd 0x382e00ff, 0x00000380    ; 0278c: v_or_b32_e32 v23, 0x380, v0
    dd 0xd6520024, 0x0439032a    ; 02794: v_lshl_add_u64 v[36:37], v[42:43], 1, v[14:15]
    dd 0xcf452083, 0x00140012, 0x0e541a2a    ; 0279c: v_dual_lshlrev_b32 v42, 3, v20 :: v_dual_bitop2_b32 v14, s18, v26 bitop3:0x54
    dd 0x30385c84    ; 027a8: v_lshlrev_b32_e32 v28, 4, v46
    dd 0xd72d001b, 0x0201ff17, 0x0924924a    ; 027ac: v_mul_hi_u32 v27, v23, 0x924924a
    dd 0xd60b0001, 0x044dff01, 0x000001d0    ; 027b8: v_mad_u32_u24 v1, v1, 0x1d0, v19
    dd 0xd6fa0018, 0x0200230e    ; 027c4: v_mad_nc_u64_u32 v[24:25], v14, s17, 0
    dd 0xd60a002f, 0x045dff1b, 0xffffffe4    ; 027cc: v_mad_i32_i24 v47, v27, 0xffffffe4, v23
    dd 0xbfc50002    ; 027d8: s_wait_xcnt 0x2
    dd 0x381000ff, 0x00000480    ; 027dc: v_or_b32_e32 v8, 0x480, v0
    dd 0xd6520016, 0x00010310    ; 027e4: v_lshl_add_u64 v[22:23], v[16:17], 1, s[0:1]
    dd 0xdbfc0000, 0x0e000012    ; 027ec: ds_load_b128 v[14:17], v18
    dd 0xdbfc0000, 0x12000001    ; 027f4: ds_load_b128 v[18:21], v1
    dd 0xd60b0001, 0x0471ff1a, 0x000001d0    ; 027fc: v_mad_u32_u24 v1, v26, 0x1d0, v28
    dd 0x303a5e84    ; 02808: v_lshlrev_b32_e32 v29, 4, v47
    dd 0xbfc50000    ; 0280c: s_wait_xcnt 0x0
    dd 0xd72d000c, 0x0201ff08, 0x0924924a    ; 02810: v_mul_hi_u32 v12, v8, 0x924924a
    dd 0xd6520026, 0x0459032a    ; 0281c: v_lshl_add_u64 v[38:39], v[42:43], 1, v[22:23]
    dd 0x38543612    ; 02824: v_or_b32_e32 v42, s18, v27
    dd 0xd6520028, 0x00010318    ; 02828: v_lshl_add_u64 v[40:41], v[24:25], 1, s[0:1]
    dd 0xd60b001a, 0x0475ff1b, 0x000001d0    ; 02830: v_mad_u32_u24 v26, v27, 0x1d0, v29
    dd 0xdbfc0000, 0x16000001    ; 0283c: ds_load_b128 v[22:25], v1
    dd 0xdbfc0000, 0x1a00001a    ; 02844: ds_load_b128 v[26:29], v26
    dd 0xd72d0001, 0x0201ff30, 0x0924924a    ; 0284c: v_mul_hi_u32 v1, v48, 0x924924a
    dd 0x4a141812    ; 02858: v_add_nc_u32_e32 v10, s18, v12
    dd 0xd6fa002c, 0x0200232a    ; 0285c: v_mad_nc_u64_u32 v[44:45], v42, s17, 0
    dd 0x30545c83    ; 02864: v_lshlrev_b32_e32 v42, 3, v46
    dd 0xbfc60003    ; 02868: s_wait_dscnt 0x3
    dd 0xee07407c, 0x07000000, 0x00000024    ; 0286c: global_store_b128 v[36:37], v[14:17], off
    dd 0xbfc60002    ; 02878: s_wait_dscnt 0x2
    dd 0xee07407c, 0x09000000, 0x00000026    ; 0287c: global_store_b128 v[38:39], v[18:21], off
    dd 0x380c0212    ; 02888: v_or_b32_e32 v6, s18, v1
    dd 0xd6520002, 0x04a1032a    ; 0288c: v_lshl_add_u64 v[2:3], v[42:43], 1, v[40:41]
    dd 0xd6520004, 0x0001032c    ; 02894: v_lshl_add_u64 v[4:5], v[44:45], 1, s[0:1]
    dd 0x30545e83    ; 0289c: v_lshlrev_b32_e32 v42, 3, v47
    dd 0xd60a0009, 0x04c1ff01, 0xffffffe4    ; 028a0: v_mad_i32_i24 v9, v1, 0xffffffe4, v48
    dd 0x381a00ff, 0x00000500    ; 028ac: v_or_b32_e32 v13, 0x500, v0
    dd 0xd6fa0006, 0x02002306    ; 028b4: v_mad_nc_u64_u32 v[6:7], v6, s17, 0
    dd 0xbfc50001    ; 028bc: s_wait_xcnt 0x1
    dd 0xd60a000e, 0x0421ff0c, 0xffffffe4    ; 028c0: v_mad_i32_i24 v14, v12, 0xffffffe4, v8
    dd 0xd6520004, 0x0411032a    ; 028cc: v_lshl_add_u64 v[4:5], v[42:43], 1, v[4:5]
    dd 0x30161284    ; 028d4: v_lshlrev_b32_e32 v11, 4, v9
    dd 0xd72d0010, 0x0201ff0d, 0x0924924a    ; 028d8: v_mul_hi_u32 v16, v13, 0x924924a
    dd 0xbfc60001    ; 028e4: s_wait_dscnt 0x1
    dd 0xee07407c, 0x0b000000, 0x00000002    ; 028e8: global_store_b128 v[2:3], v[22:25], off
    dd 0xbe8500ff, 0x00000580    ; 028f4: s_mov_b32 s5, 0x580
    dd 0xcf452083, 0x00090005, 0x0f54002a    ; 028fc: v_dual_lshlrev_b32 v42, 3, v9 :: v_dual_bitop2_b32 v15, s5, v0 bitop3:0x54
    dd 0xbfc60000    ; 02908: s_wait_dscnt 0x0
    dd 0xee07407c, 0x0d000000, 0x00000004    ; 0290c: global_store_b128 v[4:5], v[26:29], off
    dd 0xbfc50000    ; 02918: s_wait_xcnt 0x0
    dd 0xd6fa0004, 0x0200230a    ; 0291c: v_mad_nc_u64_u32 v[4:5], v10, s17, 0
    dd 0xd6520002, 0x00010306    ; 02924: v_lshl_add_u64 v[2:3], v[6:7], 1, s[0:1]
    dd 0xd60b0001, 0x042dff01, 0x000001d0    ; 0292c: v_mad_u32_u24 v1, v1, 0x1d0, v11
    dd 0xcf411012, 0x00100084, 0x11000e08    ; 02938: v_dual_add_nc_u32 v8, s18, v16 :: v_dual_lshlrev_b32 v17, 4, v14
    dd 0xd72d0014, 0x0201ff0f, 0x0924924a    ; 02944: v_mul_hi_u32 v20, v15, 0x924924a
    dd 0xd652000a, 0x0409032a    ; 02950: v_lshl_add_u64 v[10:11], v[42:43], 1, v[2:3]
    dd 0x30541c83    ; 02958: v_lshlrev_b32_e32 v42, 3, v14
    dd 0xd6520006, 0x00010304    ; 0295c: v_lshl_add_u64 v[6:7], v[4:5], 1, s[0:1]
    dd 0xdbfc0000, 0x02000001    ; 02964: ds_load_b128 v[2:5], v1
    dd 0xd60b0001, 0x0445ff0c, 0x000001d0    ; 0296c: v_mad_u32_u24 v1, v12, 0x1d0, v17
    dd 0x382200ff, 0x00000600    ; 02978: v_or_b32_e32 v17, 0x600, v0
    dd 0xd6fa0008, 0x02002308    ; 02980: v_mad_nc_u64_u32 v[8:9], v8, s17, 0
    dd 0xd60a0015, 0x0435ff10, 0xffffffe4    ; 02988: v_mad_i32_i24 v21, v16, 0xffffffe4, v13
    dd 0xd6520012, 0x0419032a    ; 02994: v_lshl_add_u64 v[18:19], v[42:43], 1, v[6:7]
    dd 0x4a0c2812    ; 0299c: v_add_nc_u32_e32 v6, s18, v20
    dd 0xd72d0016, 0x0201ff11, 0x0924924a    ; 029a0: v_mul_hi_u32 v22, v17, 0x924924a
    dd 0xd60a0017, 0x043dff14, 0xffffffe4    ; 029ac: v_mad_i32_i24 v23, v20, 0xffffffe4, v15
    dd 0xbe8500ff, 0x00000680    ; 029b8: s_mov_b32 s5, 0x680
    dd 0xcf452083, 0x00150005, 0x1954002a    ; 029c0: v_dual_lshlrev_b32 v42, 3, v21 :: v_dual_bitop2_b32 v25, s5, v0 bitop3:0x54
    dd 0xd6fa000e, 0x02002306    ; 029cc: v_mad_nc_u64_u32 v[14:15], v6, s17, 0
    dd 0xd652000c, 0x00010308    ; 029d4: v_lshl_add_u64 v[12:13], v[8:9], 1, s[0:1]
    dd 0xdbfc0000, 0x06000001    ; 029dc: ds_load_b128 v[6:9], v1
    dd 0xcf451084, 0x00150084, 0x15001701    ; 029e4: v_dual_lshlrev_b32 v1, 4, v21 :: v_dual_lshlrev_b32 v21, 4, v23
    dd 0x4a302c12    ; 029f0: v_add_nc_u32_e32 v24, s18, v22
    dd 0xd652001a, 0x0431032a    ; 029f4: v_lshl_add_u64 v[26:27], v[42:43], 1, v[12:13]
    dd 0xd60a0011, 0x0445ff16, 0xffffffe4    ; 029fc: v_mad_i32_i24 v17, v22, 0xffffffe4, v17
    dd 0xd652000c, 0x0001030e    ; 02a08: v_lshl_add_u64 v[12:13], v[14:15], 1, s[0:1]
    dd 0x30542e83    ; 02a10: v_lshlrev_b32_e32 v42, 3, v23
    dd 0xd6fa000e, 0x02002318    ; 02a14: v_mad_nc_u64_u32 v[14:15], v24, s17, 0
    dd 0xd72d0018, 0x0201ff19, 0x0924924a    ; 02a1c: v_mul_hi_u32 v24, v25, 0x924924a
    dd 0xbe8500ff, 0x00000700    ; 02a28: s_mov_b32 s5, 0x700
    dd 0xcf452084, 0x00110005, 0x20540017    ; 02a30: v_dual_lshlrev_b32 v23, 4, v17 :: v_dual_bitop2_b32 v32, s5, v0 bitop3:0x54
    dd 0xd652001c, 0x0431032a    ; 02a3c: v_lshl_add_u64 v[28:29], v[42:43], 1, v[12:13]
    dd 0x30542283    ; 02a44: v_lshlrev_b32_e32 v42, 3, v17
    dd 0xbfc60001    ; 02a48: s_wait_dscnt 0x1
    dd 0xee07407c, 0x01000000, 0x0000000a    ; 02a4c: global_store_b128 v[10:11], v[2:5], off
    dd 0xd72d0023, 0x0201ff20, 0x0924924a    ; 02a58: v_mul_hi_u32 v35, v32, 0x924924a
    dd 0xd60b0001, 0x0405ff10, 0x000001d0    ; 02a64: v_mad_u32_u24 v1, v16, 0x1d0, v1
    dd 0xd60a0019, 0x0465ff18, 0xffffffe4    ; 02a70: v_mad_i32_i24 v25, v24, 0xffffffe4, v25
    dd 0xbfc50000    ; 02a7c: s_wait_xcnt 0x0
    dd 0x4a043012    ; 02a80: v_add_nc_u32_e32 v2, s18, v24
    dd 0x384200ff, 0x00000780    ; 02a84: v_or_b32_e32 v33, 0x780, v0
    dd 0xd60b000a, 0x0455ff14, 0x000001d0    ; 02a8c: v_mad_u32_u24 v10, v20, 0x1d0, v21
    dd 0xd60b0010, 0x045dff16, 0x000001d0    ; 02a98: v_mad_u32_u24 v16, v22, 0x1d0, v23
    dd 0x30443284    ; 02aa4: v_lshlrev_b32_e32 v34, 4, v25
    dd 0xd6520014, 0x0001030e    ; 02aa8: v_lshl_add_u64 v[20:21], v[14:15], 1, s[0:1]
    dd 0xd6fa0016, 0x02002302    ; 02ab0: v_mad_nc_u64_u32 v[22:23], v2, s17, 0
    dd 0xdbfc0000, 0x02000001    ; 02ab8: ds_load_b128 v[2:5], v1
    dd 0xdbfc0000, 0x0a00000a    ; 02ac0: ds_load_b128 v[10:13], v10
    dd 0xdbfc0000, 0x0e000010    ; 02ac8: ds_load_b128 v[14:17], v16
    dd 0xd60a0026, 0x0481ff23, 0xffffffe4    ; 02ad0: v_mad_i32_i24 v38, v35, 0xffffffe4, v32
    dd 0xd60b0001, 0x0489ff18, 0x000001d0    ; 02adc: v_mad_u32_u24 v1, v24, 0x1d0, v34
    dd 0x4a304612    ; 02ae8: v_add_nc_u32_e32 v24, s18, v35
    dd 0xd72d0024, 0x0201ff21, 0x0924924a    ; 02aec: v_mul_hi_u32 v36, v33, 0x924924a
    dd 0xd652001e, 0x0451032a    ; 02af8: v_lshl_add_u64 v[30:31], v[42:43], 1, v[20:21]
    dd 0xcf451083, 0x00190084, 0x1900262a    ; 02b00: v_dual_lshlrev_b32 v42, 3, v25 :: v_dual_lshlrev_b32 v25, 4, v38
    dd 0xd6520014, 0x00010316    ; 02b0c: v_lshl_add_u64 v[20:21], v[22:23], 1, s[0:1]
    dd 0xd6fa0016, 0x02002318    ; 02b14: v_mad_nc_u64_u32 v[22:23], v24, s17, 0
    dd 0xbfc60003    ; 02b1c: s_wait_dscnt 0x3
    dd 0xee07407c, 0x03000000, 0x00000012    ; 02b20: global_store_b128 v[18:19], v[6:9], off
    dd 0xbfc50000    ; 02b2c: s_wait_xcnt 0x0
    dd 0xdbfc0000, 0x06000001    ; 02b30: ds_load_b128 v[6:9], v1
    dd 0xd60a0027, 0x0485ff24, 0xffffffe4    ; 02b38: v_mad_i32_i24 v39, v36, 0xffffffe4, v33
    dd 0xd60b0001, 0x0465ff23, 0x000001d0    ; 02b44: v_mad_u32_u24 v1, v35, 0x1d0, v25
    dd 0xd6520020, 0x0451032a    ; 02b50: v_lshl_add_u64 v[32:33], v[42:43], 1, v[20:21]
    dd 0x385000ff, 0x00000800    ; 02b58: v_or_b32_e32 v40, 0x800, v0
    dd 0xcf451083, 0x00260084, 0x1800272a    ; 02b60: v_dual_lshlrev_b32 v42, 3, v38 :: v_dual_lshlrev_b32 v24, 4, v39
    dd 0xd6520022, 0x00010316    ; 02b6c: v_lshl_add_u64 v[34:35], v[22:23], 1, s[0:1]
    dd 0xbfc60003    ; 02b74: s_wait_dscnt 0x3
    dd 0xee07407c, 0x01000000, 0x0000001a    ; 02b78: global_store_b128 v[26:27], v[2:5], off
    dd 0xbfc60002    ; 02b84: s_wait_dscnt 0x2
    dd 0xee07407c, 0x05000000, 0x0000001c    ; 02b88: global_store_b128 v[28:29], v[10:13], off
    dd 0xbfc60001    ; 02b94: s_wait_dscnt 0x1
    dd 0xee07407c, 0x07000000, 0x0000001e    ; 02b98: global_store_b128 v[30:31], v[14:17], off
    dd 0xbfc50001    ; 02ba4: s_wait_xcnt 0x1
    dd 0x381400ff, 0x00000880    ; 02ba8: v_or_b32_e32 v10, 0x880, v0
    dd 0xd60b0018, 0x0461ff24, 0x000001d0    ; 02bb0: v_mad_u32_u24 v24, v36, 0x1d0, v24
    dd 0xdbfc0000, 0x12000001    ; 02bbc: ds_load_b128 v[18:21], v1
    dd 0xdbfc0000, 0x16000018    ; 02bc4: ds_load_b128 v[22:25], v24
    dd 0xd72d0001, 0x0201ff28, 0x0924924a    ; 02bcc: v_mul_hi_u32 v1, v40, 0x924924a
    dd 0x4a484812    ; 02bd8: v_add_nc_u32_e32 v36, s18, v36
    dd 0xd6520002, 0x0489032a    ; 02bdc: v_lshl_add_u64 v[2:3], v[42:43], 1, v[34:35]
    dd 0x30544e83    ; 02be4: v_lshlrev_b32_e32 v42, 3, v39
    dd 0xd72d000c, 0x0201ff0a, 0x0924924a    ; 02be8: v_mul_hi_u32 v12, v10, 0x924924a
    dd 0xbfc60002    ; 02bf4: s_wait_dscnt 0x2
    dd 0xee07407c, 0x03000000, 0x00000020    ; 02bf8: global_store_b128 v[32:33], v[6:9], off
    dd 0xd6fa0024, 0x02002324    ; 02c04: v_mad_nc_u64_u32 v[36:37], v36, s17, 0
    dd 0xbfc50000    ; 02c0c: s_wait_xcnt 0x0
    dd 0x384000ff, 0x00000c00    ; 02c10: v_or_b32_e32 v32, 0xc00, v0
    dd 0x38160212    ; 02c18: v_or_b32_e32 v11, s18, v1
    dd 0xd60a000d, 0x04a1ff01, 0xffffffe4    ; 02c1c: v_mad_i32_i24 v13, v1, 0xffffffe4, v40
    dd 0x381c00ff, 0x00000900    ; 02c28: v_or_b32_e32 v14, 0x900, v0
    dd 0x382200ff, 0x00000980    ; 02c30: v_or_b32_e32 v17, 0x980, v0
    dd 0xd60a000f, 0x0429ff0c, 0xffffffe4    ; 02c38: v_mad_i32_i24 v15, v12, 0xffffffe4, v10
    dd 0xd72d0022, 0x0201ff20, 0x0924924a    ; 02c44: v_mul_hi_u32 v34, v32, 0x924924a
    dd 0x30101a84    ; 02c50: v_lshlrev_b32_e32 v8, 4, v13
    dd 0xd72d0010, 0x0201ff0e, 0x0924924a    ; 02c54: v_mul_hi_u32 v16, v14, 0x924924a
    dd 0xd6520004, 0x00010324    ; 02c60: v_lshl_add_u64 v[4:5], v[36:37], 1, s[0:1]
    dd 0x384600ff, 0x00000c80    ; 02c68: v_or_b32_e32 v35, 0xc80, v0
    dd 0xbfc60001    ; 02c70: s_wait_dscnt 0x1
    dd 0xee07407c, 0x09000000, 0x00000002    ; 02c74: global_store_b128 v[2:3], v[18:21], off
    dd 0xbfc50000    ; 02c80: s_wait_xcnt 0x0
    dd 0x4a041812    ; 02c84: v_add_nc_u32_e32 v2, s18, v12
    dd 0xd6fa0006, 0x0200230b    ; 02c88: v_mad_nc_u64_u32 v[6:7], v11, s17, 0
    dd 0xd6520004, 0x0411032a    ; 02c90: v_lshl_add_u64 v[4:5], v[42:43], 1, v[4:5]
    dd 0xd60b0001, 0x0421ff01, 0x000001d0    ; 02c98: v_mad_u32_u24 v1, v1, 0x1d0, v8
    dd 0x30541a83    ; 02ca4: v_lshlrev_b32_e32 v42, 3, v13
    dd 0xd6fa0008, 0x02002302    ; 02ca8: v_mad_nc_u64_u32 v[8:9], v2, s17, 0
    dd 0x4a1a2012    ; 02cb0: v_add_nc_u32_e32 v13, s18, v16
    dd 0xbfc60000    ; 02cb4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x0b000000, 0x00000004    ; 02cb8: global_store_b128 v[4:5], v[22:25], off
    dd 0xbfc50000    ; 02cc4: s_wait_xcnt 0x0
    dd 0xdbfc0000, 0x02000001    ; 02cc8: ds_load_b128 v[2:5], v1
    dd 0xd6520006, 0x00010306    ; 02cd0: v_lshl_add_u64 v[6:7], v[6:7], 1, s[0:1]
    dd 0x30021e84    ; 02cd8: v_lshlrev_b32_e32 v1, 4, v15
    dd 0xd72d0012, 0x0201ff11, 0x0924924a    ; 02cdc: v_mul_hi_u32 v18, v17, 0x924924a
    dd 0x382600ff, 0x00000a00    ; 02ce8: v_or_b32_e32 v19, 0xa00, v0
    dd 0xd6520008, 0x00010308    ; 02cf0: v_lshl_add_u64 v[8:9], v[8:9], 1, s[0:1]
    dd 0xd652000a, 0x0419032a    ; 02cf8: v_lshl_add_u64 v[10:11], v[42:43], 1, v[6:7]
    dd 0xd6fa0006, 0x0200230d    ; 02d00: v_mad_nc_u64_u32 v[6:7], v13, s17, 0
    dd 0x30541e83    ; 02d08: v_lshlrev_b32_e32 v42, 3, v15
    dd 0xd60b0001, 0x0405ff0c, 0x000001d0    ; 02d0c: v_mad_u32_u24 v1, v12, 0x1d0, v1
    dd 0xd60a0014, 0x0439ff10, 0xffffffe4    ; 02d18: v_mad_i32_i24 v20, v16, 0xffffffe4, v14
    dd 0x4a1c2412    ; 02d24: v_add_nc_u32_e32 v14, s18, v18
    dd 0xd72d0015, 0x0201ff13, 0x0924924a    ; 02d28: v_mul_hi_u32 v21, v19, 0x924924a
    dd 0xd652002c, 0x0421032a    ; 02d34: v_lshl_add_u64 v[44:45], v[42:43], 1, v[8:9]
    dd 0xd60a0026, 0x0481ff22, 0xffffffe4    ; 02d3c: v_mad_i32_i24 v38, v34, 0xffffffe4, v32
    dd 0xd652000c, 0x00010306    ; 02d48: v_lshl_add_u64 v[12:13], v[6:7], 1, s[0:1]
    dd 0x30542883    ; 02d50: v_lshlrev_b32_e32 v42, 3, v20
    dd 0xdbfc0000, 0x06000001    ; 02d54: ds_load_b128 v[6:9], v1
    dd 0xd60a0001, 0x0445ff12, 0xffffffe4    ; 02d5c: v_mad_i32_i24 v1, v18, 0xffffffe4, v17
    dd 0xcf450084, 0x00140012, 0x16001511    ; 02d68: v_dual_lshlrev_b32 v17, 4, v20 :: v_dual_add_nc_u32 v22, s18, v21
    dd 0x382800ff, 0x00000a80    ; 02d74: v_or_b32_e32 v20, 0xa80, v0
    dd 0xd6fa000e, 0x0200230e    ; 02d7c: v_mad_nc_u64_u32 v[14:15], v14, s17, 0
    dd 0xd652002e, 0x0431032a    ; 02d84: v_lshl_add_u64 v[46:47], v[42:43], 1, v[12:13]
    dd 0xcf451084, 0x00010083, 0x2a000117    ; 02d8c: v_dual_lshlrev_b32 v23, 4, v1 :: v_dual_lshlrev_b32 v42, 3, v1
    dd 0xd72d0001, 0x0201ff14, 0x0924924a    ; 02d98: v_mul_hi_u32 v1, v20, 0x924924a
    dd 0xbfc60001    ; 02da4: s_wait_dscnt 0x1
    dd 0xee07407c, 0x01000000, 0x0000000a    ; 02da8: global_store_b128 v[10:11], v[2:5], off
    dd 0xbfc50000    ; 02db4: s_wait_xcnt 0x0
    dd 0xd60b0002, 0x0445ff10, 0x000001d0    ; 02db8: v_mad_u32_u24 v2, v16, 0x1d0, v17
    dd 0xd60b000a, 0x045dff12, 0x000001d0    ; 02dc4: v_mad_u32_u24 v10, v18, 0x1d0, v23
    dd 0xd652000c, 0x0001030e    ; 02dd0: v_lshl_add_u64 v[12:13], v[14:15], 1, s[0:1]
    dd 0xd6fa000e, 0x02002316    ; 02dd8: v_mad_nc_u64_u32 v[14:15], v22, s17, 0
    dd 0xd60a0012, 0x044dff15, 0xffffffe4    ; 02de0: v_mad_i32_i24 v18, v21, 0xffffffe4, v19
    dd 0xbe8500ff, 0x00000b00    ; 02dec: s_mov_b32 s5, 0xb00
    dd 0xcf412012, 0x00010005, 0x13540003    ; 02df4: v_dual_add_nc_u32 v3, s18, v1 :: v_dual_bitop2_b32 v19, s5, v0 bitop3:0x54
    dd 0xd6520030, 0x0431032a    ; 02e00: v_lshl_add_u64 v[48:49], v[42:43], 1, v[12:13]
    dd 0xbe8500ff, 0x00000b80    ; 02e08: s_mov_b32 s5, 0xb80
    dd 0xcf452083, 0x00120005, 0x1654002a    ; 02e10: v_dual_lshlrev_b32 v42, 3, v18 :: v_dual_bitop2_b32 v22, s5, v0 bitop3:0x54
    dd 0xd72d001a, 0x0201ff13, 0x0924924a    ; 02e1c: v_mul_hi_u32 v26, v19, 0x924924a
    dd 0xd6fa0010, 0x02002303    ; 02e28: v_mad_nc_u64_u32 v[16:17], v3, s17, 0
    dd 0x30242484    ; 02e30: v_lshlrev_b32_e32 v18, 4, v18
    dd 0xd652000e, 0x0001030e    ; 02e34: v_lshl_add_u64 v[14:15], v[14:15], 1, s[0:1]
    dd 0xd60a0014, 0x0451ff01, 0xffffffe4    ; 02e3c: v_mad_i32_i24 v20, v1, 0xffffffe4, v20
    dd 0xd72d001b, 0x0201ff16, 0x0924924a    ; 02e48: v_mul_hi_u32 v27, v22, 0x924924a
    dd 0xdbfc0000, 0x02000002    ; 02e54: ds_load_b128 v[2:5], v2
    dd 0xdbfc0000, 0x0a00000a    ; 02e5c: ds_load_b128 v[10:13], v10
    dd 0xd60b0012, 0x0449ff15, 0x000001d0    ; 02e64: v_mad_u32_u24 v18, v21, 0x1d0, v18
    dd 0xd6520032, 0x0439032a    ; 02e70: v_lshl_add_u64 v[50:51], v[42:43], 1, v[14:15]
    dd 0xcf450084, 0x00140012, 0x18001a17    ; 02e78: v_dual_lshlrev_b32 v23, 4, v20 :: v_dual_add_nc_u32 v24, s18, v26
    dd 0xd652000e, 0x00010310    ; 02e84: v_lshl_add_u64 v[14:15], v[16:17], 1, s[0:1]
    dd 0xd60a0013, 0x044dff1a, 0xffffffe4    ; 02e8c: v_mad_i32_i24 v19, v26, 0xffffffe4, v19
    dd 0x30542883    ; 02e98: v_lshlrev_b32_e32 v42, 3, v20
    dd 0xd60a001d, 0x0459ff1b, 0xffffffe4    ; 02e9c: v_mad_i32_i24 v29, v27, 0xffffffe4, v22
    dd 0xd6fa0010, 0x02002318    ; 02ea8: v_mad_nc_u64_u32 v[16:17], v24, s17, 0
    dd 0xd60b0001, 0x045dff01, 0x000001d0    ; 02eb0: v_mad_u32_u24 v1, v1, 0x1d0, v23
    dd 0x30382684    ; 02ebc: v_lshlrev_b32_e32 v28, 4, v19
    dd 0xd6520034, 0x0439032a    ; 02ec0: v_lshl_add_u64 v[52:53], v[42:43], 1, v[14:15]
    dd 0x4a1c3612    ; 02ec8: v_add_nc_u32_e32 v14, s18, v27
    dd 0xcf451083, 0x00130084, 0x1e001d2a    ; 02ecc: v_dual_lshlrev_b32 v42, 3, v19 :: v_dual_lshlrev_b32 v30, 4, v29
    dd 0x384800ff, 0x00000d00    ; 02ed8: v_or_b32_e32 v36, 0xd00, v0
    dd 0xd6520016, 0x00010310    ; 02ee0: v_lshl_add_u64 v[22:23], v[16:17], 1, s[0:1]
    dd 0xd6fa0018, 0x0200230e    ; 02ee8: v_mad_nc_u64_u32 v[24:25], v14, s17, 0
    dd 0xdbfc0000, 0x0e000012    ; 02ef0: ds_load_b128 v[14:17], v18
    dd 0xdbfc0000, 0x12000001    ; 02ef8: ds_load_b128 v[18:21], v1
    dd 0xd60b0001, 0x0471ff1a, 0x000001d0    ; 02f00: v_mad_u32_u24 v1, v26, 0x1d0, v28
    dd 0xd60b001a, 0x0479ff1b, 0x000001d0    ; 02f0c: v_mad_u32_u24 v26, v27, 0x1d0, v30
    dd 0xd6520036, 0x0459032a    ; 02f18: v_lshl_add_u64 v[54:55], v[42:43], 1, v[22:23]
    dd 0x4a2c4412    ; 02f20: v_add_nc_u32_e32 v22, s18, v34
    dd 0xd72d0025, 0x0201ff23, 0x0924924a    ; 02f24: v_mul_hi_u32 v37, v35, 0x924924a
    dd 0x30543a83    ; 02f30: v_lshlrev_b32_e32 v42, 3, v29
    dd 0xd72d0028, 0x0201ff24, 0x0924924a    ; 02f34: v_mul_hi_u32 v40, v36, 0x924924a
    dd 0xd652001e, 0x00010318    ; 02f40: v_lshl_add_u64 v[30:31], v[24:25], 1, s[0:1]
    dd 0xd6fa0020, 0x02002316    ; 02f48: v_mad_nc_u64_u32 v[32:33], v22, s17, 0
    dd 0xdbfc0000, 0x16000001    ; 02f50: ds_load_b128 v[22:25], v1
    dd 0xdbfc0000, 0x1a00001a    ; 02f58: ds_load_b128 v[26:29], v26
    dd 0xbfc60006    ; 02f60: s_wait_dscnt 0x6
    dd 0xee07407c, 0x03000000, 0x0000002c    ; 02f64: global_store_b128 v[44:45], v[6:9], off
    dd 0xbfc60005    ; 02f70: s_wait_dscnt 0x5
    dd 0xee07407c, 0x01000000, 0x0000002e    ; 02f74: global_store_b128 v[46:47], v[2:5], off
    dd 0xbfc60004    ; 02f80: s_wait_dscnt 0x4
    dd 0xee07407c, 0x05000000, 0x00000030    ; 02f84: global_store_b128 v[48:49], v[10:13], off
    dd 0xbfc50001    ; 02f90: s_wait_xcnt 0x1
    dd 0xd72d0003, 0x0201ff41, 0x0924924a    ; 02f94: v_mul_hi_u32 v3, v65, 0x924924a
    dd 0xd60a0001, 0x048dff25, 0xffffffe4    ; 02fa0: v_mad_i32_i24 v1, v37, 0xffffffe4, v35
    dd 0xd6520038, 0x0479032a    ; 02fac: v_lshl_add_u64 v[56:57], v[42:43], 1, v[30:31]
    dd 0xd60a0040, 0x0491ff28, 0xffffffe4    ; 02fb4: v_mad_i32_i24 v64, v40, 0xffffffe4, v36
    dd 0x30544c83    ; 02fc0: v_lshlrev_b32_e32 v42, 3, v38
    dd 0xd652001e, 0x00010320    ; 02fc4: v_lshl_add_u64 v[30:31], v[32:33], 1, s[0:1]
    dd 0xcf451084, 0x00010084, 0x23002620    ; 02fcc: v_dual_lshlrev_b32 v32, 4, v1 :: v_dual_lshlrev_b32 v35, 4, v38
    dd 0xcf411012, 0x00250084, 0x21004024    ; 02fd8: v_dual_add_nc_u32 v36, s18, v37 :: v_dual_lshlrev_b32 v33, 4, v64
    dd 0xd652003a, 0x0479032a    ; 02fe4: v_lshl_add_u64 v[58:59], v[42:43], 1, v[30:31]
    dd 0x4a545012    ; 02fec: v_add_nc_u32_e32 v42, s18, v40
    dd 0xd60b0022, 0x048dff22, 0x000001d0    ; 02ff0: v_mad_u32_u24 v34, v34, 0x1d0, v35
    dd 0xd6fa0026, 0x02002324    ; 02ffc: v_mad_nc_u64_u32 v[38:39], v36, s17, 0
    dd 0xd60b0023, 0x0481ff25, 0x000001d0    ; 03004: v_mad_u32_u24 v35, v37, 0x1d0, v32
    dd 0xd60a0002, 0x0505ff03, 0xffffffe4    ; 03010: v_mad_i32_i24 v2, v3, 0xffffffe4, v65
    dd 0xd6fa003e, 0x0200232a    ; 0301c: v_mad_nc_u64_u32 v[62:63], v42, s17, 0
    dd 0x30540283    ; 03024: v_lshlrev_b32_e32 v42, 3, v1
    dd 0xd60b0029, 0x0485ff28, 0x000001d0    ; 03028: v_mad_u32_u24 v41, v40, 0x1d0, v33
    dd 0xdbfc0000, 0x1e000022    ; 03034: ds_load_b128 v[30:33], v34
    dd 0xdbfc0000, 0x22000023    ; 0303c: ds_load_b128 v[34:37], v35
    dd 0xbfc60005    ; 03044: s_wait_dscnt 0x5
    dd 0xee07407c, 0x07000000, 0x00000032    ; 03048: global_store_b128 v[50:51], v[14:17], off
    dd 0xbfc60004    ; 03054: s_wait_dscnt 0x4
    dd 0xee07407c, 0x09000000, 0x00000034    ; 03058: global_store_b128 v[52:53], v[18:21], off
    dd 0xbfc60003    ; 03064: s_wait_dscnt 0x3
    dd 0xee07407c, 0x0b000000, 0x00000036    ; 03068: global_store_b128 v[54:55], v[22:25], off
    dd 0xbfc60002    ; 03074: s_wait_dscnt 0x2
    dd 0xee07407c, 0x0d000000, 0x00000038    ; 03078: global_store_b128 v[56:57], v[26:29], off
    dd 0xd652003c, 0x00010326    ; 03084: v_lshl_add_u64 v[60:61], v[38:39], 1, s[0:1]
    dd 0xdbfc0000, 0x26000029    ; 0308c: ds_load_b128 v[38:41], v41
    dd 0xd6520004, 0x0001033e    ; 03094: v_lshl_add_u64 v[4:5], v[62:63], 1, s[0:1]
    dd 0xd6520000, 0x04f1032a    ; 0309c: v_lshl_add_u64 v[0:1], v[42:43], 1, v[60:61]
    dd 0x30548083    ; 030a4: v_lshlrev_b32_e32 v42, 3, v64
    dd 0xbfc60002    ; 030a8: s_wait_dscnt 0x2
    dd 0xee07407c, 0x0f000000, 0x0000003a    ; 030ac: global_store_b128 v[58:59], v[30:33], off
    dd 0xbfc60001    ; 030b8: s_wait_dscnt 0x1
    dd 0xee07407c, 0x11000000, 0x00000000    ; 030bc: global_store_b128 v[0:1], v[34:37], off
    dd 0xd6520004, 0x0411032a    ; 030c8: v_lshl_add_u64 v[4:5], v[42:43], 1, v[4:5]
    dd 0xbfc60000    ; 030d0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x13000000, 0x00000004    ; 030d4: global_store_b128 v[4:5], v[38:41], off
    dd 0xbfc50000    ; 030e0: s_wait_xcnt 0x0
    dd 0xbe802004    ; 030e4: s_and_saveexec_b32 s0, s4
    dd 0xbfa50018    ; 030e8: s_cbranch_execz 24
    dd 0xcf450084, 0x00020012, 0x08000300    ; 030ec: v_dual_lshlrev_b32 v0, 4, v2 :: v_dual_add_nc_u32 v8, s18, v3
    dd 0x8480811c    ; 030f8: s_lshl_b64 s[0:1], s[28:29], 1
    dd 0x30040483    ; 030fc: v_lshlrev_b32_e32 v2, 3, v2
    dd 0xa980000c    ; 03100: s_add_nc_u64 s[0:1], s[12:13], s[0:1]
    dd 0xd6350003, 0x0401ff03, 0x000001d0    ; 03104: v_mad_u32 v3, v3, 0x1d0, v0
    dd 0xd6fa0000, 0x02021002    ; 03110: v_mad_nc_u64_u32 v[0:1], s2, v8, 0
    dd 0xdbfc0000, 0x04000003    ; 03118: ds_load_b128 v[4:7], v3
    dd 0xd6350001, 0x04061003    ; 03120: v_mad_u32 v1, s3, v8, v1
    dd 0x7e060280    ; 03128: v_mov_b32_e32 v3, 0
    dd 0xd6520000, 0x00010300    ; 0312c: v_lshl_add_u64 v[0:1], v[0:1], 1, s[0:1]
    dd 0xd6520000, 0x04010302    ; 03134: v_lshl_add_u64 v[0:1], v[2:3], 1, v[0:1]
    dd 0xbfc60000    ; 0313c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000000    ; 03140: global_store_b128 v[0:1], v[4:7], off
    dd 0xbfb60003    ; 0314c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 03150: s_endpgm
