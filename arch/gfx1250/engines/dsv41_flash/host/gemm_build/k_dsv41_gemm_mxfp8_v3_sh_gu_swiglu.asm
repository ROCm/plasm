; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; Shared-expert gate/up GEMM (32x64 tile, K step 512, 5 LDS buffers) with the clamped SwiGLU and the MXFP8 output
; in the same launch. No f32 intermediate.
; LDS 253760 B, kernarg 216 B, code 7792 B.
bits 64

    db 0x40, 0xdf, 0x03, 0x00, 0x00, 0x00, 0x00, 0x00, 0xd8, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xd0, 0x03, 0x00, 0x00
    db 0x20, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

; ---- code ----
    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xb980081a, 0x00000002    ; 0001c: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_SCHED_MODE, 0, 2), 2
    dd 0xbf850004    ; 00024: s_clause 0x4
    dd 0xf4108100, 0xf8000000    ; 00028: s_load_b512 s[4:19], s[0:1], 0x0 nv
    dd 0xf4108e00, 0xf8000040    ; 00030: s_load_b512 s[56:71], s[0:1], 0x40 nv
    dd 0xf4108a00, 0xf8000080    ; 00038: s_load_b512 s[40:55], s[0:1], 0x80 nv
    dd 0xf4102080, 0xf80000d0    ; 00040: s_load_b64 s[2:3], s[0:1], 0xd0 nv
    dd 0xf4105200, 0xf80000c0    ; 00048: s_load_b128 s[72:75], s[0:1], 0xc0 nv
    dd 0xbfc70000    ; 00050: s_wait_kmcnt 0x0
    dd 0xbf04810e    ; 00054: s_cmp_lt_i32 s14, 1
    dd 0x980080c1    ; 00058: s_cselect_b32 s0, -1, 0
    dd 0xbf078112    ; 0005c: s_cmp_lg_u32 s18, 1
    dd 0x980180c1    ; 00060: s_cselect_b32 s1, -1, 0
    dd 0x8c000100    ; 00064: s_or_b32 s0, s0, s1
    dd 0xbf028142    ; 00068: s_cmp_gt_i32 s66, 1
    dd 0x980180c1    ; 0006c: s_cselect_b32 s1, -1, 0
    dd 0x8102ff10, 0xffffebff    ; 00070: s_add_co_i32 s2, s16, 0xffffebff
    dd 0x8c000100    ; 00078: s_or_b32 s0, s0, s1
    dd 0xbf0aff02, 0xfffff5ff    ; 0007c: s_cmp_lt_u32 s2, 0xfffff5ff
    dd 0x980180c1    ; 00084: s_cselect_b32 s1, -1, 0
    dd 0x8b02ff10, 0x000001ff    ; 00088: s_and_b32 s2, s16, 0x1ff
    dd 0x8b03bf0f    ; 00090: s_and_b32 s3, s15, 63
    dd 0x8c000100    ; 00094: s_or_b32 s0, s0, s1
    dd 0x8c010203    ; 00098: s_or_b32 s1, s3, s2
    dd 0x980180c1    ; 0009c: s_cselect_b32 s1, -1, 0
    dd 0x8c000100    ; 000a0: s_or_b32 s0, s0, s1
    dd 0x8b6a007e    ; 000a4: s_and_b32 vcc_lo, exec_lo, s0
    dd 0xbfa4076f    ; 000a8: s_cbranch_vccnz 1903
    dd 0x81009f0e    ; 000ac: s_add_co_i32 s0, s14, 31
    dd 0x853c860f    ; 000b0: s_lshr_b32 s60, s15, 6
    dd 0x8b018f72    ; 000b4: s_and_b32 s1, ttmp6, 15
    dd 0x9302ff72, 0x0004000c    ; 000b8: s_bfe_u32 s2, ttmp6, 0x4000c
    dd 0xb883199c    ; 000c0: s_getreg_b32 s3, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x85008500    ; 000c4: s_lshr_b32 s0, s0, 5
    dd 0x81028102    ; 000c8: s_add_co_i32 s2, s2, 1
    dd 0x9600003c    ; 000cc: s_mul_i32 s0, s60, s0
    dd 0x96020275    ; 000d0: s_mul_i32 s2, ttmp9, s2
    dd 0x7e220500    ; 000d4: v_readfirstlane_b32 s17, v0
    dd 0x81010201    ; 000d8: s_add_co_i32 s1, s1, s2
    dd 0xbf068003    ; 000dc: s_cmp_eq_u32 s3, 0
    dd 0x98010175    ; 000e0: s_cselect_b32 s1, ttmp9, s1
    dd 0xbf090001    ; 000e4: s_cmp_ge_u32 s1, s0
    dd 0xbfa2075f    ; 000e8: s_cbranch_scc1 1887
    dd 0x85318511    ; 000ec: s_lshr_b32 s49, s17, 5
    dd 0x9312ff11, 0x00010005    ; 000f0: s_bfe_u32 s18, s17, 0x10005
    dd 0xbe82653c    ; 000f8: s_cvt_f32_u32 s2, s60
    dd 0xbeb30080    ; 000fc: s_mov_b32 s51, 0
    dd 0x81833c80    ; 00100: s_sub_co_i32 s3, 0, s60
    dd 0xbe800081    ; 00104: s_mov_b32 s0, 1
    dd 0xd6840002, 0x02010002    ; 00108: v_s_rcp_f32 s2, s2
    dd 0xa202ff02, 0x4f7ffffe    ; 00110: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbe826702    ; 00118: s_cvt_u32_f32 s2, s2
    dd 0x96030203    ; 0011c: s_mul_i32 s3, s3, s2
    dd 0x96830302    ; 00120: s_mul_hi_u32 s3, s2, s3
    dd 0x81020302    ; 00124: s_add_co_i32 s2, s2, s3
    dd 0x96820201    ; 00128: s_mul_hi_u32 s2, s1, s2
    dd 0x96033c02    ; 0012c: s_mul_i32 s3, s2, s60
    dd 0x810c8102    ; 00130: s_add_co_i32 s12, s2, 1
    dd 0x81830301    ; 00134: s_sub_co_i32 s3, s1, s3
    dd 0x818d3c03    ; 00138: s_sub_co_i32 s13, s3, s60
    dd 0xbf093c03    ; 0013c: s_cmp_ge_u32 s3, s60
    dd 0x9802020c    ; 00140: s_cselect_b32 s2, s12, s2
    dd 0x9803030d    ; 00144: s_cselect_b32 s3, s13, s3
    dd 0x810c8102    ; 00148: s_add_co_i32 s12, s2, 1
    dd 0xbf093c03    ; 0014c: s_cmp_ge_u32 s3, s60
    dd 0x9802020c    ; 00150: s_cselect_b32 s2, s12, s2
    dd 0x8538810f    ; 00154: s_lshr_b32 s56, s15, 1
    dd 0x96033c02    ; 00158: s_mul_i32 s3, s2, s60
    dd 0x84328502    ; 0015c: s_lshl_b32 s50, s2, 5
    dd 0x81bb0301    ; 00160: s_sub_co_i32 s59, s1, s3
    dd 0x843a853b    ; 00164: s_lshl_b32 s58, s59, 5
    dd 0x810f383a    ; 00168: s_add_co_i32 s15, s58, s56
    dd 0xbf068043    ; 0016c: s_cmp_eq_u32 s67, 0
    dd 0x98194310    ; 00170: s_cselect_b32 s25, s16, s67
    dd 0x850c8510    ; 00174: s_lshr_b32 s12, s16, 5
    dd 0x8a81320e    ; 00178: s_max_u32 s1, s14, s50
    dd 0x81b93201    ; 0017c: s_sub_co_i32 s57, s1, s50
    dd 0xbf068012    ; 00180: s_cmp_eq_u32 s18, 0
    dd 0x981380c1    ; 00184: s_cselect_b32 s19, -1, 0
    dd 0x8b3eff3b, 0x07ffffff    ; 00188: s_and_b32 s62, s59, 0x7ffffff
    dd 0xbf078031    ; 00190: s_cmp_lg_u32 s49, 0
    dd 0x980180c1    ; 00194: s_cselect_b32 s1, -1, 0
    dd 0xbf08320e    ; 00198: s_cmp_gt_u32 s14, s50
    dd 0x982180c1    ; 0019c: s_cselect_b32 s33, -1, 0
    dd 0xbf0b320e    ; 001a0: s_cmp_le_u32 s14, s50
    dd 0x980280c1    ; 001a4: s_cselect_b32 s2, -1, 0
    dd 0x8c010201    ; 001a8: s_or_b32 s1, s1, s2
    dd 0x8b6a017e    ; 001ac: s_and_b32 vcc_lo, exec_lo, s1
    dd 0xbfa4001a    ; 001b0: s_cbranch_vccnz 26
    dd 0x85028519    ; 001b4: s_lshr_b32 s2, s25, 5
    dd 0xbe8100ff, 0x0003ca00    ; 001b8: s_mov_b32 s1, 0x3ca00
    dd 0x8425900c    ; 001c0: s_lshl_b32 s37, s12, 16
    dd 0x84269039    ; 001c4: s_lshl_b32 s38, s57, 16
    dd 0xbeaa00ff, 0x00010000    ; 001c8: s_mov_b32 s42, 0x10000
    dd 0xbea800a0    ; 001d0: s_mov_b32 s40, 32
    dd 0xbea700ff, 0x00a00000    ; 001d4: s_mov_b32 s39, 0xa00000
    dd 0xbea400ff, 0x00200000    ; 001dc: s_mov_b32 s36, 0x200000
    dd 0xbe830033    ; 001e4: s_mov_b32 s3, s51
    dd 0xbeab0033    ; 001e8: s_mov_b32 s43, s51
    dd 0xaa8a3202    ; 001ec: s_mul_u64 s[10:11], s[2:3], s[50:51]
    dd 0xbea90002    ; 001f0: s_mov_b32 s41, s2
    dd 0xa982060a    ; 001f4: s_add_nc_u64 s[2:3], s[10:11], s[6:7]
    dd 0x8b03ff03, 0x01ffffff    ; 001f8: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbe83129f    ; 00200: s_bitset1_b32 s3, 31
    dd 0x7e000000    ; 00204: v_nop
    dd 0xd0710001, 0x7c000000, 0x7c7c2400    ; 00208: tensor_load_to_lds s[0:3], s[36:43]
    dd 0x7e000000    ; 00214: v_nop
    dd 0xbfa00028    ; 00218: s_branch 40
    dd 0x8500850f    ; 0021c: s_lshr_b32 s0, s15, 5
    dd 0xbe810080    ; 00220: s_mov_b32 s1, 0
    dd 0x8b027e13    ; 00224: s_and_b32 s2, s19, exec_lo
    dd 0x9800003e    ; 00228: s_cselect_b32 s0, s62, s0
    dd 0xbf048331    ; 0022c: s_cmp_lt_i32 s49, 3
    dd 0xbe8d0001    ; 00230: s_mov_b32 s13, s1
    dd 0xaa800c00    ; 00234: s_mul_u64 s[0:1], s[0:1], s[12:13]
    dd 0xa9820a00    ; 00238: s_add_nc_u64 s[2:3], s[0:1], s[10:11]
    dd 0xbfa10007    ; 0023c: s_cbranch_scc0 7
    dd 0xbf078231    ; 00240: s_cmp_lg_u32 s49, 2
    dd 0xbfa2001d    ; 00244: s_cbranch_scc1 29
    dd 0x8b03ff03, 0x01ffffff    ; 00248: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbe8100ff, 0x0003de00    ; 00250: s_mov_b32 s1, 0x3de00
    dd 0xbfa00006    ; 00258: s_branch 6
    dd 0xbf068331    ; 0025c: s_cmp_eq_u32 s49, 3
    dd 0xbfa10016    ; 00260: s_cbranch_scc0 22
    dd 0x8b03ff03, 0x01ffffff    ; 00264: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbe8100ff, 0x0003dea0    ; 0026c: s_mov_b32 s1, 0x3dea0
    dd 0xbe800081    ; 00274: s_mov_b32 s0, 1
    dd 0x8425900c    ; 00278: s_lshl_b32 s37, s12, 16
    dd 0xbeab0080    ; 0027c: s_mov_b32 s43, 0
    dd 0xbea700ff, 0x00a00000    ; 00280: s_mov_b32 s39, 0xa00000
    dd 0xbea600ff, 0x00010000    ; 00288: s_mov_b32 s38, 0x10000
    dd 0xbea9000c    ; 00290: s_mov_b32 s41, s12
    dd 0xbea400ff, 0x00200000    ; 00294: s_mov_b32 s36, 0x200000
    dd 0xbea80000    ; 0029c: s_mov_b32 s40, s0
    dd 0xbe83129f    ; 002a0: s_bitset1_b32 s3, 31
    dd 0xbeaa0026    ; 002a4: s_mov_b32 s42, s38
    dd 0x7e000000    ; 002a8: v_nop
    dd 0xd0710001, 0x7c400000, 0x7c7c2400    ; 002ac: tensor_load_to_lds s[0:3], s[36:43] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 002b8: v_nop
    dd 0x84268412    ; 002bc: s_lshl_b32 s38, s18, 4
    dd 0x84018e12    ; 002c0: s_lshl_b32 s1, s18, 14
    dd 0xbe9b0080    ; 002c4: s_mov_b32 s27, 0
    dd 0xb8122100    ; 002c8: s_mulk_i32 s18, 0x2100
    dd 0xbe980090    ; 002cc: s_mov_b32 s24, 16
    dd 0xbe9504c0    ; 002d0: s_brev_b32 s21, 64
    dd 0xbe9400ff, 0x07b00000    ; 002d4: s_mov_b32 s20, 0x7b00000
    dd 0x8b007e13    ; 002dc: s_and_b32 s0, s19, exec_lo
    dd 0x98000f3a    ; 002e0: s_cselect_b32 s0, s58, s15
    dd 0x8c1a2632    ; 002e4: s_or_b32 s26, s50, s38
    dd 0x840d8410    ; 002e8: s_lshl_b32 s13, s16, 4
    dd 0x85028400    ; 002ec: s_lshr_b32 s2, s0, 4
    dd 0xbf0ac011    ; 002f0: s_cmp_lt_u32 s17, 64
    dd 0xbe860019    ; 002f4: s_mov_b32 s6, s25
    dd 0x983d80c1    ; 002f8: s_cselect_b32 s61, -1, 0
    dd 0xbf08bf11    ; 002fc: s_cmp_gt_u32 s17, 63
    dd 0xbe87001b    ; 00300: s_mov_b32 s7, s27
    dd 0x983380c1    ; 00304: s_cselect_b32 s51, -1, 0
    dd 0xaa861a06    ; 00308: s_mul_u64 s[6:7], s[6:7], s[26:27]
    dd 0xbf0aff11, 0x00000080    ; 0030c: s_cmp_lt_u32 s17, 0x80
    dd 0xbe83001b    ; 00314: s_mov_b32 s3, s27
    dd 0x982780c1    ; 00318: s_cselect_b32 s39, -1, 0
    dd 0xbf082639    ; 0031c: s_cmp_gt_u32 s57, s38
    dd 0xa9a20406    ; 00320: s_add_nc_u64 s[34:35], s[6:7], s[4:5]
    dd 0x982880c1    ; 00324: s_cselect_b32 s40, -1, 0
    dd 0x8c05ff12, 0x00028000    ; 00328: s_or_b32 s5, s18, 0x28000
    dd 0x81802639    ; 00330: s_sub_co_i32 s0, s57, s38
    dd 0x8b6a337e    ; 00334: s_and_b32 vcc_lo, exec_lo, s51
    dd 0x84169000    ; 00338: s_lshl_b32 s22, s0, 16
    dd 0xbe970015    ; 0033c: s_mov_b32 s23, s21
    dd 0xbe9a000d    ; 00340: s_mov_b32 s26, s13
    dd 0xaa821a02    ; 00344: s_mul_u64 s[2:3], s[2:3], s[26:27]
    dd 0xbe9a00ff, 0x00010000    ; 00348: s_mov_b32 s26, 0x10000
    dd 0xa9a40802    ; 00350: s_add_nc_u64 s[36:37], s[2:3], s[8:9]
    dd 0xbfa4000e    ; 00354: s_cbranch_vccnz 14
    dd 0x8b007e28    ; 00358: s_and_b32 s0, s40, exec_lo
    dd 0xbe840081    ; 0035c: s_mov_b32 s4, 1
    dd 0xbfa10022    ; 00360: s_cbranch_scc0 34
    dd 0x8b00ff23, 0x01ffffff    ; 00364: s_and_b32 s0, s35, 0x1ffffff
    dd 0xbe860022    ; 0036c: s_mov_b32 s6, s34
    dd 0x8c07ff00, 0x80000000    ; 00370: s_or_b32 s7, s0, 0x80000000
    dd 0xbfcb000a    ; 00378: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1404    ; 0037c: tensor_load_to_lds s[4:7], s[20:27]
    dd 0x7e000000    ; 00388: v_nop
    dd 0xbfa00017    ; 0038c: s_branch 23
    dd 0x8b007e27    ; 00390: s_and_b32 s0, s39, exec_lo
    dd 0xbe800081    ; 00394: s_mov_b32 s0, 1
    dd 0xbfa10014    ; 00398: s_cbranch_scc0 20
    dd 0x8b03ff25, 0x01ffffff    ; 0039c: s_and_b32 s3, s37, 0x1ffffff
    dd 0xbe8f0080    ; 003a4: s_mov_b32 s15, 0
    dd 0xbe8e00ff, 0x00010000    ; 003a8: s_mov_b32 s14, 0x10000
    dd 0xbe8c0082    ; 003b0: s_mov_b32 s12, 2
    dd 0xbe8a00ff, 0x00020000    ; 003b4: s_mov_b32 s10, 0x20000
    dd 0xbe890484    ; 003bc: s_brev_b32 s9, 4
    dd 0xbe8800ff, 0x00200000    ; 003c0: s_mov_b32 s8, 0x200000
    dd 0xbe820024    ; 003c8: s_mov_b32 s2, s36
    dd 0xbe83129f    ; 003cc: s_bitset1_b32 s3, 31
    dd 0xbe8b0009    ; 003d0: s_mov_b32 s11, s9
    dd 0x7e000000    ; 003d4: v_nop
    dd 0xbfcb000a    ; 003d8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c0800    ; 003dc: tensor_load_to_lds s[0:3], s[8:15] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 003e8: v_nop
    dd 0x8b6a3d7e    ; 003ec: s_and_b32 vcc_lo, exec_lo, s61
    dd 0xbfa30011    ; 003f0: s_cbranch_vccz 17
    dd 0x8b007e28    ; 003f4: s_and_b32 s0, s40, exec_lo
    dd 0xbe880081    ; 003f8: s_mov_b32 s8, 1
    dd 0xbfa10028    ; 003fc: s_cbranch_scc0 40
    dd 0x8109ff12, 0x0002c200    ; 00400: s_add_co_i32 s9, s18, 0x2c200
    dd 0xa98aff22, 0x00000200    ; 00408: s_add_nc_u64 s[10:11], s[34:35], 0x200
    dd 0x8b00ff0b, 0x01ffffff    ; 00410: s_and_b32 s0, s11, 0x1ffffff
    dd 0x8c0bff00, 0x80000000    ; 00418: s_or_b32 s11, s0, 0x80000000
    dd 0xbfcb000a    ; 00420: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1408    ; 00424: tensor_load_to_lds s[8:11], s[20:27]
    dd 0x7e000000    ; 00430: v_nop
    dd 0xbfa0001a    ; 00434: s_branch 26
    dd 0x8b007e27    ; 00438: s_and_b32 s0, s39, exec_lo
    dd 0xbe9c0081    ; 0043c: s_mov_b32 s28, 1
    dd 0xbfa10017    ; 00440: s_cbranch_scc0 23
    dd 0x8c1dff01, 0x00008000    ; 00444: s_or_b32 s29, s1, 0x8000
    dd 0xa99eff24, 0x00002000    ; 0044c: s_add_nc_u64 s[30:31], s[36:37], 0x2000
    dd 0xbe8f0080    ; 00454: s_mov_b32 s15, 0
    dd 0xbe8e00ff, 0x00010000    ; 00458: s_mov_b32 s14, 0x10000
    dd 0xbe8c0082    ; 00460: s_mov_b32 s12, 2
    dd 0xbe8a00ff, 0x00020000    ; 00464: s_mov_b32 s10, 0x20000
    dd 0xbe890484    ; 0046c: s_brev_b32 s9, 4
    dd 0xbe8800ff, 0x00200000    ; 00470: s_mov_b32 s8, 0x200000
    dd 0x8b00ff1f, 0x01ffffff    ; 00478: s_and_b32 s0, s31, 0x1ffffff
    dd 0xbe8b0009    ; 00480: s_mov_b32 s11, s9
    dd 0x8c1fff00, 0x80000000    ; 00484: s_or_b32 s31, s0, 0x80000000
    dd 0xbfcb000a    ; 0048c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c081c    ; 00490: tensor_load_to_lds s[28:31], s[8:15] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 0049c: v_nop
    dd 0x8b6a3d7e    ; 004a0: s_and_b32 vcc_lo, exec_lo, s61
    dd 0xbfa30011    ; 004a4: s_cbranch_vccz 17
    dd 0x8b007e28    ; 004a8: s_and_b32 s0, s40, exec_lo
    dd 0xbe880081    ; 004ac: s_mov_b32 s8, 1
    dd 0xbfa10028    ; 004b0: s_cbranch_scc0 40
    dd 0x8109ff12, 0x00030400    ; 004b4: s_add_co_i32 s9, s18, 0x30400
    dd 0xa98aff22, 0x00000400    ; 004bc: s_add_nc_u64 s[10:11], s[34:35], 0x400
    dd 0x8b00ff0b, 0x01ffffff    ; 004c4: s_and_b32 s0, s11, 0x1ffffff
    dd 0x8c0bff00, 0x80000000    ; 004cc: s_or_b32 s11, s0, 0x80000000
    dd 0xbfcb000a    ; 004d4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1408    ; 004d8: tensor_load_to_lds s[8:11], s[20:27]
    dd 0x7e000000    ; 004e4: v_nop
    dd 0xbfa0001a    ; 004e8: s_branch 26
    dd 0x8b007e27    ; 004ec: s_and_b32 s0, s39, exec_lo
    dd 0xbe9c0081    ; 004f0: s_mov_b32 s28, 1
    dd 0xbfa10017    ; 004f4: s_cbranch_scc0 23
    dd 0xbe8e00ff, 0x00010000    ; 004f8: s_mov_b32 s14, 0x10000
    dd 0x8c1dff01, 0x00010000    ; 00500: s_or_b32 s29, s1, 0x10000
    dd 0xa99eff24, 0x00004000    ; 00508: s_add_nc_u64 s[30:31], s[36:37], 0x4000
    dd 0xbe8f0080    ; 00510: s_mov_b32 s15, 0
    dd 0xbe8c0082    ; 00514: s_mov_b32 s12, 2
    dd 0xbe8a00ff, 0x00020000    ; 00518: s_mov_b32 s10, 0x20000
    dd 0xbe890484    ; 00520: s_brev_b32 s9, 4
    dd 0xbe8800ff, 0x00200000    ; 00524: s_mov_b32 s8, 0x200000
    dd 0x8b00ff1f, 0x01ffffff    ; 0052c: s_and_b32 s0, s31, 0x1ffffff
    dd 0xbe8b0009    ; 00534: s_mov_b32 s11, s9
    dd 0x8c1fff00, 0x80000000    ; 00538: s_or_b32 s31, s0, 0x80000000
    dd 0xbfcb000a    ; 00540: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c081c    ; 00544: tensor_load_to_lds s[28:31], s[8:15] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 00550: v_nop
    dd 0x8b6a3d7e    ; 00554: s_and_b32 vcc_lo, exec_lo, s61
    dd 0xbfa30011    ; 00558: s_cbranch_vccz 17
    dd 0x8b007e28    ; 0055c: s_and_b32 s0, s40, exec_lo
    dd 0xbe880081    ; 00560: s_mov_b32 s8, 1
    dd 0xbfa10028    ; 00564: s_cbranch_scc0 40
    dd 0x8109ff12, 0x00034600    ; 00568: s_add_co_i32 s9, s18, 0x34600
    dd 0xa98aff22, 0x00000600    ; 00570: s_add_nc_u64 s[10:11], s[34:35], 0x600
    dd 0x8b00ff0b, 0x01ffffff    ; 00578: s_and_b32 s0, s11, 0x1ffffff
    dd 0x8c0bff00, 0x80000000    ; 00580: s_or_b32 s11, s0, 0x80000000
    dd 0xbfcb000a    ; 00588: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1408    ; 0058c: tensor_load_to_lds s[8:11], s[20:27]
    dd 0x7e000000    ; 00598: v_nop
    dd 0xbfa0001a    ; 0059c: s_branch 26
    dd 0x8b007e27    ; 005a0: s_and_b32 s0, s39, exec_lo
    dd 0xbe9c0081    ; 005a4: s_mov_b32 s28, 1
    dd 0xbfa10017    ; 005a8: s_cbranch_scc0 23
    dd 0x8c1dff01, 0x00018000    ; 005ac: s_or_b32 s29, s1, 0x18000
    dd 0xa99eff24, 0x00006000    ; 005b4: s_add_nc_u64 s[30:31], s[36:37], 0x6000
    dd 0xbe8f0080    ; 005bc: s_mov_b32 s15, 0
    dd 0xbe8e00ff, 0x00010000    ; 005c0: s_mov_b32 s14, 0x10000
    dd 0xbe8c0082    ; 005c8: s_mov_b32 s12, 2
    dd 0xbe8a00ff, 0x00020000    ; 005cc: s_mov_b32 s10, 0x20000
    dd 0xbe890484    ; 005d4: s_brev_b32 s9, 4
    dd 0xbe8800ff, 0x00200000    ; 005d8: s_mov_b32 s8, 0x200000
    dd 0x8b00ff1f, 0x01ffffff    ; 005e0: s_and_b32 s0, s31, 0x1ffffff
    dd 0xbe8b0009    ; 005e8: s_mov_b32 s11, s9
    dd 0x8c1fff00, 0x80000000    ; 005ec: s_or_b32 s31, s0, 0x80000000
    dd 0xbfcb000a    ; 005f4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c081c    ; 005f8: tensor_load_to_lds s[28:31], s[8:15] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 00604: v_nop
    dd 0xbfcb0003    ; 00608: s_wait_tensorcnt 0x3
    dd 0x36a6009f    ; 0060c: v_and_b32_e32 v83, 31, v0
    dd 0x36aa008f    ; 00610: v_and_b32_e32 v85, 15, v0
    dd 0xcf212080, 0x00000090, 0x01400042    ; 00614: v_dual_mov_b32 v66, 0 :: v_dual_bitop2_b32 v1, 16, v0 bitop3:0x40
    dd 0xca100080, 0x43440080    ; 00620: v_dual_mov_b32 v67, 0 :: v_dual_mov_b32 v68, 0
    dd 0xca100080, 0x45460080    ; 00628: v_dual_mov_b32 v69, 0 :: v_dual_mov_b32 v70, 0
    dd 0xca100080, 0x47480080    ; 00630: v_dual_mov_b32 v71, 0 :: v_dual_mov_b32 v72, 0
    dd 0x85048910    ; 00638: s_lshr_b32 s4, s16, 9
    dd 0x7e920280    ; 0063c: v_mov_b32_e32 v73, 0
    dd 0x85008611    ; 00640: s_lshr_b32 s0, s17, 6
    dd 0x7e940280    ; 00644: v_mov_b32_e32 v74, 0
    dd 0xbe8b0084    ; 00648: s_mov_b32 s11, 4
    dd 0x7e960280    ; 0064c: v_mov_b32_e32 v75, 0
    dd 0xb00200a0    ; 00650: s_movk_i32 s2, 0xa0
    dd 0x7e980280    ; 00654: v_mov_b32_e32 v76, 0
    dd 0xbe830080    ; 00658: s_mov_b32 s3, 0
    dd 0x7e9a0280    ; 0065c: v_mov_b32_e32 v77, 0
    dd 0xbe900081    ; 00660: s_mov_b32 s16, 1
    dd 0x7e9c0280    ; 00664: v_mov_b32_e32 v78, 0
    dd 0xbe8e00ff, 0x00010000    ; 00668: s_mov_b32 s14, 0x10000
    dd 0x7e9e0280    ; 00670: v_mov_b32_e32 v79, 0
    dd 0xbe8c0082    ; 00674: s_mov_b32 s12, 2
    dd 0x7ea00280    ; 00678: v_mov_b32_e32 v80, 0
    dd 0xbe8a00ff, 0x00020000    ; 0067c: s_mov_b32 s10, 0x20000
    dd 0x7ea20280    ; 00684: v_mov_b32_e32 v81, 0
    dd 0xbe890484    ; 00688: s_brev_b32 s9, 4
    dd 0x38a8aa26    ; 0068c: v_or_b32_e32 v84, s38, v85
    dd 0xbe8800ff, 0x00200000    ; 00690: s_mov_b32 s8, 0x200000
    dd 0x3004a684    ; 00698: v_lshlrev_b32_e32 v2, 4, v83
    dd 0xbe860080    ; 0069c: s_mov_b32 s6, 0
    dd 0xbe804ec1    ; 006a0: s_barrier_signal -1
    dd 0xd60b0001, 0x0405ff54, 0x00000210    ; 006a4: v_mad_u32_u24 v1, v84, 0x210, v1
    dd 0xbe9c0080    ; 006b0: s_mov_b32 s28, 0
    dd 0xd6560056, 0x04091c00    ; 006b4: v_lshl_or_b32 v86, s0, 14, v2
    dd 0x961dff00, 0x000000a0    ; 006bc: s_mul_i32 s29, s0, 0xa0
    dd 0xd60b0057, 0x03fc0554, 0x0003ca00    ; 006c4: v_mad_u32_u24 v87, v84, s2, 0x3ca00
    dd 0x8107c104    ; 006d0: s_add_co_i32 s7, s4, -1
    dd 0x38b002ff, 0x00028000    ; 006d4: v_or_b32_e32 v88, 0x28000, v1
    dd 0x8c1dff1d, 0x0003de00    ; 006dc: s_or_b32 s29, s29, 0x3de00
    dd 0xbfa0000d    ; 006e4: s_branch 13
    dd 0xbfcb0003    ; 006e8: s_wait_tensorcnt 0x3
    dd 0xbe804ec1    ; 006ec: s_barrier_signal -1
    dd 0xbfc60000    ; 006f0: s_wait_dscnt 0x0
    dd 0xcc350000, 0x02020352, 0xcc33004a, 0x052a0512    ; 006f4: v_wmma_scale_f32_16x16x128_f8f6f4 v[74:81], v[18:33], v[2:17], v[74:81], v82, v1
    dd 0x8102811c    ; 00704: s_add_co_i32 s2, s28, 1
    dd 0xbe8b001c    ; 00708: s_mov_b32 s11, s28
    dd 0xbf078502    ; 0070c: s_cmp_lg_u32 s2, 5
    dd 0x981c8002    ; 00710: s_cselect_b32 s28, s2, 0
    dd 0xbf060406    ; 00714: s_cmp_eq_u32 s6, s4
    dd 0xbfa200eb    ; 00718: s_cbranch_scc1 235
    dd 0xbf94ffff    ; 0071c: s_barrier_wait 0xffff
    dd 0x81028406    ; 00720: s_add_co_i32 s2, s6, 4
    dd 0xbf090402    ; 00724: s_cmp_ge_u32 s2, s4
    dd 0xbfa20022    ; 00728: s_cbranch_scc1 34
    dd 0x8b0f3d7e    ; 0072c: s_and_b32 s15, exec_lo, s61
    dd 0xbfa10010    ; 00730: s_cbranch_scc0 16
    dd 0x8b0f7e28    ; 00734: s_and_b32 s15, s40, exec_lo
    dd 0xbfa1001e    ; 00738: s_cbranch_scc0 30
    dd 0xb80b4200    ; 0073c: s_mulk_i32 s11, 0x4200
    dd 0x84928902    ; 00740: s_lshl_b64 s[18:19], s[2:3], 9
    dd 0x8111050b    ; 00744: s_add_co_i32 s17, s11, s5
    dd 0xa9921222    ; 00748: s_add_nc_u64 s[18:19], s[34:35], s[18:19]
    dd 0x8b0bff13, 0x01ffffff    ; 0074c: s_and_b32 s11, s19, 0x1ffffff
    dd 0x8c13ff0b, 0x80000000    ; 00754: s_or_b32 s19, s11, 0x80000000
    dd 0xbfcb000a    ; 0075c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1410    ; 00760: tensor_load_to_lds s[16:19], s[20:27]
    dd 0x7e000000    ; 0076c: v_nop
    dd 0xbfa00010    ; 00770: s_branch 16
    dd 0x8b0f7e27    ; 00774: s_and_b32 s15, s39, exec_lo
    dd 0xbfa1000e    ; 00778: s_cbranch_scc0 14
    dd 0x840b8f0b    ; 0077c: s_lshl_b32 s11, s11, 15
    dd 0x84928d02    ; 00780: s_lshl_b64 s[18:19], s[2:3], 13
    dd 0x8c11010b    ; 00784: s_or_b32 s17, s11, s1
    dd 0xa9921224    ; 00788: s_add_nc_u64 s[18:19], s[36:37], s[18:19]
    dd 0xbe8b0009    ; 0078c: s_mov_b32 s11, s9
    dd 0x8b13ff13, 0x01ffffff    ; 00790: s_and_b32 s19, s19, 0x1ffffff
    dd 0xbe8f0003    ; 00798: s_mov_b32 s15, s3
    dd 0xbe93129f    ; 0079c: s_bitset1_b32 s19, 31
    dd 0xbfcb000a    ; 007a0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c0810    ; 007a4: tensor_load_to_lds s[16:19], s[8:15] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 007b0: v_nop
    dd 0xbf88ff9b    ; 007b4: s_wait_alu depctr_vm_vsrc(6)
    dd 0xd635005b, 0x0561fe1c, 0x00004200    ; 007b8: v_mad_u32 v91, s28, 0x4200, v88
    dd 0x840b8406    ; 007c4: s_lshl_b32 s11, s6, 4
    dd 0x81068106    ; 007c8: s_add_co_i32 s6, s6, 1
    dd 0xbf88ff83    ; 007cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd656005c, 0x05591e1c    ; 007d0: v_lshl_or_b32 v92, s28, 15, v86
    dd 0x810f0b1d    ; 007d8: s_add_co_i32 s15, s29, s11
    dd 0xca20000f, 0x5e5cae0b    ; 007dc: v_dual_mov_b32 v94, s15 :: v_dual_add_nc_u32 v93, s11, v87
    dd 0xbf090406    ; 007e4: s_cmp_ge_u32 s6, s4
    dd 0xbf880f9f    ; 007e8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x0200005b    ; 007ec: ds_load_b128 v[2:5], v91
    dd 0xdbfc0000, 0x1200005c    ; 007f4: ds_load_b128 v[18:21], v92
    dd 0xd8d80000, 0x0100005d    ; 007fc: ds_load_b32 v1, v93
    dd 0xd8d80000, 0x2200005e    ; 00804: ds_load_b32 v34, v94
    dd 0xdbfc0400, 0x1a00005c    ; 0080c: ds_load_b128 v[26:29], v92 offset:1024
    dd 0xdbfc0600, 0x1e00005c    ; 00814: ds_load_b128 v[30:33], v92 offset:1536
    dd 0xdbfc0020, 0x0600005b    ; 0081c: ds_load_b128 v[6:9], v91 offset:32
    dd 0xdbfc0040, 0x0a00005b    ; 00824: ds_load_b128 v[10:13], v91 offset:64
    dd 0xdbfc0060, 0x0e00005b    ; 0082c: ds_load_b128 v[14:17], v91 offset:96
    dd 0xdbfc0200, 0x1600005c    ; 00834: ds_load_b128 v[22:25], v92 offset:512
    dd 0xbfc60006    ; 0083c: s_wait_dscnt 0x6
    dd 0xd8d80000, 0x2300005e    ; 00840: ds_load_b32 v35, v94
    dd 0xdbfc2000, 0x3200005c    ; 00848: ds_load_b128 v[50:53], v92 offset:8192
    dd 0xdbfc2600, 0x3e00005c    ; 00850: ds_load_b128 v[62:65], v92 offset:9728
    dd 0xdbfc2400, 0x3a00005c    ; 00858: ds_load_b128 v[58:61], v92 offset:9216
    dd 0xdbfc2200, 0x3600005c    ; 00860: ds_load_b128 v[54:57], v92 offset:8704
    dd 0xbfc60005    ; 00868: s_wait_dscnt 0x5
    dd 0xcc350000, 0x02020322, 0xcc330042, 0x050a0512    ; 0086c: v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[18:33], v[2:17], v[66:73], v34, v1
    dd 0xbfc60004    ; 0087c: s_wait_dscnt 0x4
    dd 0xd8d80004, 0x5200005e    ; 00880: ds_load_b32 v82, v94 offset:4
    dd 0xdbfc0e00, 0x2e00005c    ; 00888: ds_load_b128 v[46:49], v92 offset:3584
    dd 0xdbfc0c00, 0x2a00005c    ; 00890: ds_load_b128 v[42:45], v92 offset:3072
    dd 0xbfc60003    ; 00898: s_wait_dscnt 0x3
    dd 0xcc350000, 0x02020323, 0xcc33004a, 0x052a0532    ; 0089c: v_wmma_scale_f32_16x16x128_f8f6f4 v[74:81], v[50:65], v[2:17], v[74:81], v35, v1
    dd 0xbf880f9f    ; 008ac: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0800, 0x2200005c    ; 008b0: ds_load_b128 v[34:37], v92 offset:2048
    dd 0xdbfc00e0, 0x1e00005b    ; 008b8: ds_load_b128 v[30:33], v91 offset:224
    dd 0xdbfc00c0, 0x1a00005b    ; 008c0: ds_load_b128 v[26:29], v91 offset:192
    dd 0xdbfc0080, 0x1200005b    ; 008c8: ds_load_b128 v[18:21], v91 offset:128
    dd 0xdbfc00a0, 0x1600005b    ; 008d0: ds_load_b128 v[22:25], v91 offset:160
    dd 0xd8d80004, 0x0100005d    ; 008d8: ds_load_b32 v1, v93 offset:4
    dd 0xdbfc0a00, 0x2600005c    ; 008e0: ds_load_b128 v[38:41], v92 offset:2560
    dd 0xbfc60009    ; 008e8: s_wait_dscnt 0x9
    dd 0xd8d80004, 0x5900005e    ; 008ec: ds_load_b32 v89, v94 offset:4
    dd 0xdbfc2800, 0x3200005c    ; 008f4: ds_load_b128 v[50:53], v92 offset:10240
    dd 0xdbfc2e00, 0x3e00005c    ; 008fc: ds_load_b128 v[62:65], v92 offset:11776
    dd 0xdbfc2c00, 0x3a00005c    ; 00904: ds_load_b128 v[58:61], v92 offset:11264
    dd 0xdbfc2a00, 0x3600005c    ; 0090c: ds_load_b128 v[54:57], v92 offset:10752
    dd 0xbfc60005    ; 00914: s_wait_dscnt 0x5
    dd 0xcc350000, 0x02020352, 0xcc330042, 0x050a2522    ; 00918: v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[34:49], v[18:33], v[66:73], v82, v1
    dd 0xbfc60004    ; 00928: s_wait_dscnt 0x4
    dd 0xbf880f9f    ; 0092c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80008, 0x5200005e    ; 00930: ds_load_b32 v82, v94 offset:8
    dd 0xdbfc1600, 0x0e00005c    ; 00938: ds_load_b128 v[14:17], v92 offset:5632
    dd 0xdbfc1400, 0x0a00005c    ; 00940: ds_load_b128 v[10:13], v92 offset:5120
    dd 0xbfc60003    ; 00948: s_wait_dscnt 0x3
    dd 0xcc350000, 0x02020359, 0xcc33004a, 0x052a2532    ; 0094c: v_wmma_scale_f32_16x16x128_f8f6f4 v[74:81], v[50:65], v[18:33], v[74:81], v89, v1
    dd 0xdbfc1000, 0x0200005c    ; 0095c: ds_load_b128 v[2:5], v92 offset:4096
    dd 0xdbfc0160, 0x2e00005b    ; 00964: ds_load_b128 v[46:49], v91 offset:352
    dd 0xdbfc0140, 0x2a00005b    ; 0096c: ds_load_b128 v[42:45], v91 offset:320
    dd 0xdbfc0100, 0x2200005b    ; 00974: ds_load_b128 v[34:37], v91 offset:256
    dd 0xdbfc0120, 0x2600005b    ; 0097c: ds_load_b128 v[38:41], v91 offset:288
    dd 0xbf880f9f    ; 00984: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80008, 0x0100005d    ; 00988: ds_load_b32 v1, v93 offset:8
    dd 0xdbfc1200, 0x0600005c    ; 00990: ds_load_b128 v[6:9], v92 offset:4608
    dd 0xbfc60009    ; 00998: s_wait_dscnt 0x9
    dd 0xd8d80008, 0x5900005e    ; 0099c: ds_load_b32 v89, v94 offset:8
    dd 0xdbfc3000, 0x1200005c    ; 009a4: ds_load_b128 v[18:21], v92 offset:12288
    dd 0xdbfc3600, 0x1e00005c    ; 009ac: ds_load_b128 v[30:33], v92 offset:13824
    dd 0xdbfc3400, 0x1a00005c    ; 009b4: ds_load_b128 v[26:29], v92 offset:13312
    dd 0xdbfc3200, 0x1600005c    ; 009bc: ds_load_b128 v[22:25], v92 offset:12800
    dd 0xbfc60005    ; 009c4: s_wait_dscnt 0x5
    dd 0xcc350000, 0x02020352, 0xcc330042, 0x050a4502    ; 009c8: v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[2:17], v[34:49], v[66:73], v82, v1
    dd 0xbfc60004    ; 009d8: s_wait_dscnt 0x4
    dd 0xd8d8000c, 0x5a00005e    ; 009dc: ds_load_b32 v90, v94 offset:12
    dd 0xdbfc1e00, 0x3600005c    ; 009e4: ds_load_b128 v[54:57], v92 offset:7680
    dd 0xdbfc1c00, 0x3200005c    ; 009ec: ds_load_b128 v[50:53], v92 offset:7168
    dd 0xbfc60003    ; 009f4: s_wait_dscnt 0x3
    dd 0xcc350000, 0x02020359, 0xcc33004a, 0x052a4512    ; 009f8: v_wmma_scale_f32_16x16x128_f8f6f4 v[74:81], v[18:33], v[34:49], v[74:81], v89, v1
    dd 0xbf880f9f    ; 00a08: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1800, 0x2a00005c    ; 00a0c: ds_load_b128 v[42:45], v92 offset:6144
    dd 0xdbfc01e0, 0x0e00005b    ; 00a14: ds_load_b128 v[14:17], v91 offset:480
    dd 0xdbfc01c0, 0x0a00005b    ; 00a1c: ds_load_b128 v[10:13], v91 offset:448
    dd 0xdbfc0180, 0x0200005b    ; 00a24: ds_load_b128 v[2:5], v91 offset:384
    dd 0xdbfc01a0, 0x0600005b    ; 00a2c: ds_load_b128 v[6:9], v91 offset:416
    dd 0xd8d8000c, 0x0100005d    ; 00a34: ds_load_b32 v1, v93 offset:12
    dd 0xdbfc1a00, 0x2e00005c    ; 00a3c: ds_load_b128 v[46:49], v92 offset:6656
    dd 0xbfc60009    ; 00a44: s_wait_dscnt 0x9
    dd 0xd8d8000c, 0x5200005e    ; 00a48: ds_load_b32 v82, v94 offset:12
    dd 0xdbfc3800, 0x1200005c    ; 00a50: ds_load_b128 v[18:21], v92 offset:14336
    dd 0xdbfc3e00, 0x1e00005c    ; 00a58: ds_load_b128 v[30:33], v92 offset:15872
    dd 0xdbfc3c00, 0x1a00005c    ; 00a60: ds_load_b128 v[26:29], v92 offset:15360
    dd 0xdbfc3a00, 0x1600005c    ; 00a68: ds_load_b128 v[22:25], v92 offset:14848
    dd 0xbfc60005    ; 00a70: s_wait_dscnt 0x5
    dd 0xcc350000, 0x0202035a, 0xcc330042, 0x050a052a    ; 00a74: v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[42:57], v[2:17], v[66:73], v90, v1
    dd 0xbfc60004    ; 00a84: s_wait_dscnt 0x4
    dd 0xbfc60000    ; 00a88: s_wait_dscnt 0x0
    dd 0xbfa2ff18    ; 00a8c: s_cbranch_scc1 65304
    dd 0x89820702    ; 00a90: s_min_u32 s2, s2, s7
    dd 0x81820602    ; 00a94: s_sub_co_i32 s2, s2, s6
    dd 0xbf088202    ; 00a98: s_cmp_gt_u32 s2, 2
    dd 0xbfa2ff12    ; 00a9c: s_cbranch_scc1 65298
    dd 0xbf028102    ; 00aa0: s_cmp_gt_i32 s2, 1
    dd 0xbfa20004    ; 00aa4: s_cbranch_scc1 4
    dd 0xbf078102    ; 00aa8: s_cmp_lg_u32 s2, 1
    dd 0xbfa20004    ; 00aac: s_cbranch_scc1 4
    dd 0xbfcb0001    ; 00ab0: s_wait_tensorcnt 0x1
    dd 0xbfa0ff0d    ; 00ab4: s_branch 65293
    dd 0xbfcb0002    ; 00ab8: s_wait_tensorcnt 0x2
    dd 0xbfa0ff0b    ; 00abc: s_branch 65291
    dd 0xbfcb0000    ; 00ac0: s_wait_tensorcnt 0x0
    dd 0xbfa0ff09    ; 00ac4: s_branch 65289
    dd 0xbfcb0000    ; 00ac8: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 00acc: s_barrier_signal -1
    dd 0x8b6a217e    ; 00ad0: s_and_b32 vcc_lo, exec_lo, s33
    dd 0xbf94ffff    ; 00ad4: s_barrier_wait 0xffff
    dd 0xbfa304e3    ; 00ad8: s_cbranch_vccz 1251
    dd 0xbf068000    ; 00adc: s_cmp_eq_u32 s0, 0
    dd 0x3202a684    ; 00ae0: v_lshrrev_b32_e32 v1, 4, v83
    dd 0x980080c1    ; 00ae4: s_cselect_b32 s0, -1, 0
    dd 0x8b6a007e    ; 00ae8: s_and_b32 vcc_lo, exec_lo, s0
    dd 0xbfa40012    ; 00aec: s_cbranch_vccnz 18
    dd 0x7e000000    ; 00af0: v_nop
    dd 0x7e000000    ; 00af4: v_nop
    dd 0x7e000000    ; 00af8: v_nop
    dd 0x1604aaff, 0x00000110    ; 00afc: v_mul_u32_u24_e32 v2, 0x110, v85
    dd 0x30060285    ; 00b04: v_lshlrev_b32_e32 v3, 5, v1
    dd 0xb8260110    ; 00b08: s_mulk_i32 s38, 0x110
    dd 0xd6550002, 0x040e0426    ; 00b0c: v_add3_u32 v2, s38, v2, v3
    dd 0xbf880f9f    ; 00b14: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00004202    ; 00b18: ds_store_b128 v2, v[66:69]
    dd 0xdb7c0010, 0x00004602    ; 00b20: ds_store_b128 v2, v[70:73] offset:16
    dd 0xdb7c0040, 0x00004a02    ; 00b28: ds_store_b128 v2, v[74:77] offset:64
    dd 0xdb7c0050, 0x00004e02    ; 00b30: ds_store_b128 v2, v[78:81] offset:80
    dd 0xbfc60000    ; 00b38: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 00b3c: s_barrier_signal -1
    dd 0xbf089f39    ; 00b40: s_cmp_gt_u32 s57, 31
    dd 0x980180c1    ; 00b44: s_cselect_b32 s1, -1, 0
    dd 0xbf0aa039    ; 00b48: s_cmp_lt_u32 s57, 32
    dd 0x983f80c1    ; 00b4c: s_cselect_b32 s63, -1, 0
    dd 0x8b00007e    ; 00b50: s_and_b32 s0, exec_lo, s0
    dd 0xbf94ffff    ; 00b54: s_barrier_wait 0xffff
    dd 0xbfa103f5    ; 00b58: s_cbranch_scc0 1013
    dd 0x7c98a839    ; 00b5c: v_cmp_gt_u32_e32 vcc_lo, s57, v84
    dd 0x8c006a01    ; 00b60: s_or_b32 s0, s1, vcc_lo
    dd 0xbec02000    ; 00b64: s_and_saveexec_b32 s64, s0
    dd 0xbfa503f0    ; 00b68: s_cbranch_execz 1008
    dd 0xbe8000ff, 0x41200000    ; 00b6c: s_mov_b32 s0, 0x41200000
    dd 0xbf88ff83    ; 00b74: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000000    ; 00b78: v_nop
    dd 0x7e000000    ; 00b7c: v_nop
    dd 0xcf44b085, 0x00010000, 0x0a004202    ; 00b80: v_dual_lshlrev_b32 v2, 5, v1 :: v_dual_min_num_f32 v10, s0, v66
    dd 0xbe8000ff, 0x41200000    ; 00b8c: s_mov_b32 s0, 0x41200000
    dd 0xcf2cb000, 0x00430000, 0x1200440c    ; 00b94: v_dual_min_num_f32 v12, s0, v67 :: v_dual_min_num_f32 v18, s0, v68
    dd 0xbe8000ff, 0x41200000    ; 00ba0: s_mov_b32 s0, 0x41200000
    dd 0xcf2cb000, 0x00450000, 0x16004614    ; 00ba8: v_dual_min_num_f32 v20, s0, v69 :: v_dual_min_num_f32 v22, s0, v70
    dd 0xbe8000ff, 0x41200000    ; 00bb4: s_mov_b32 s0, 0x41200000
    dd 0xcf2cb000, 0x00470000, 0x1a004818    ; 00bbc: v_dual_min_num_f32 v24, s0, v71 :: v_dual_min_num_f32 v26, s0, v72
    dd 0xcad692ff, 0x1c0a94ff, 0x41200000    ; 00bc8: v_dual_min_num_f32 v28, 0x41200000, v73 :: v_dual_min_num_f32 v11, 0x41200000, v74
    dd 0xbe8000ff, 0x41200000    ; 00bd4: s_mov_b32 s0, 0x41200000
    dd 0xcf2cb000, 0x004b0000, 0x13004c0d    ; 00bdc: v_dual_min_num_f32 v13, s0, v75 :: v_dual_min_num_f32 v19, s0, v76
    dd 0xbe8000ff, 0x41200000    ; 00be8: s_mov_b32 s0, 0x41200000
    dd 0xcf2cb000, 0x004d0000, 0x17004e15    ; 00bf0: v_dual_min_num_f32 v21, s0, v77 :: v_dual_min_num_f32 v23, s0, v78
    dd 0xbe8000ff, 0x41200000    ; 00bfc: s_mov_b32 s0, 0x41200000
    dd 0xcf2cb000, 0x004f0000, 0x1b005019    ; 00c04: v_dual_min_num_f32 v25, s0, v79 :: v_dual_min_num_f32 v27, s0, v80
    dd 0x2a3aa2ff, 0x41200000    ; 00c10: v_min_num_f32_e32 v29, 0x41200000, v81
    dd 0x1206a8ff, 0xffffff20    ; 00c18: v_mul_i32_i24_e32 v3, 0xffffff20, v84
    dd 0x7f3e3880    ; 00c20: v_mov_b16_e32 v31.h, 0
    dd 0x7c940280    ; 00c24: v_cmp_eq_u32_e32 vcc_lo, 0, v1
    dd 0xd60b0052, 0x0409ff54, 0x00000110    ; 00c28: v_mad_u32_u24 v82, v84, 0x110, v2
    dd 0xd5080102, 0x0201ff0c, 0xbfb8aa3b    ; 00c34: v_mul_f32_e64 v2, |v12|, 0xbfb8aa3b
    dd 0xd41b0100, 0x0201ff0c, 0x42ce8ed0    ; 00c40: v_cmp_ngt_f32_e64 s0, |v12|, 0x42ce8ed0
    dd 0xd41e0101, 0x0201ff0c, 0xc2b17218    ; 00c4c: v_cmp_nlt_f32_e64 s1, |v12|, 0xc2b17218
    dd 0xd5080104, 0x0201ff0a, 0xbfb8aa3b    ; 00c58: v_mul_f32_e64 v4, |v10|, 0xbfb8aa3b
    dd 0xd41b0102, 0x0201ff0a, 0x42ce8ed0    ; 00c64: v_cmp_ngt_f32_e64 s2, |v10|, 0x42ce8ed0
    dd 0xd41e0103, 0x0201ff0a, 0xc2b17218    ; 00c70: v_cmp_nlt_f32_e64 s3, |v10|, 0xc2b17218
    dd 0xd5080105, 0x0201ff14, 0xbfb8aa3b    ; 00c7c: v_mul_f32_e64 v5, |v20|, 0xbfb8aa3b
    dd 0xd41b0104, 0x0201ff14, 0x42ce8ed0    ; 00c88: v_cmp_ngt_f32_e64 s4, |v20|, 0x42ce8ed0
    dd 0xd41e0105, 0x0201ff14, 0xc2b17218    ; 00c94: v_cmp_nlt_f32_e64 s5, |v20|, 0xc2b17218
    dd 0xd5080106, 0x0201ff12, 0xbfb8aa3b    ; 00ca0: v_mul_f32_e64 v6, |v18|, 0xbfb8aa3b
    dd 0xd41b0106, 0x0201ff12, 0x42ce8ed0    ; 00cac: v_cmp_ngt_f32_e64 s6, |v18|, 0x42ce8ed0
    dd 0xd41e0107, 0x0201ff12, 0xc2b17218    ; 00cb8: v_cmp_nlt_f32_e64 s7, |v18|, 0xc2b17218
    dd 0xd5080107, 0x0201ff18, 0xbfb8aa3b    ; 00cc4: v_mul_f32_e64 v7, |v24|, 0xbfb8aa3b
    dd 0xd41b0108, 0x0201ff18, 0x42ce8ed0    ; 00cd0: v_cmp_ngt_f32_e64 s8, |v24|, 0x42ce8ed0
    dd 0xd41e0109, 0x0201ff18, 0xc2b17218    ; 00cdc: v_cmp_nlt_f32_e64 s9, |v24|, 0xc2b17218
    dd 0xd5080108, 0x0201ff16, 0xbfb8aa3b    ; 00ce8: v_mul_f32_e64 v8, |v22|, 0xbfb8aa3b
    dd 0xd41b010a, 0x0201ff16, 0x42ce8ed0    ; 00cf4: v_cmp_ngt_f32_e64 s10, |v22|, 0x42ce8ed0
    dd 0xd41e010b, 0x0201ff16, 0xc2b17218    ; 00d00: v_cmp_nlt_f32_e64 s11, |v22|, 0xc2b17218
    dd 0xd5080109, 0x0201ff1c, 0xbfb8aa3b    ; 00d0c: v_mul_f32_e64 v9, |v28|, 0xbfb8aa3b
    dd 0xd41b010c, 0x0201ff1c, 0x42ce8ed0    ; 00d18: v_cmp_ngt_f32_e64 s12, |v28|, 0x42ce8ed0
    dd 0xd41e010d, 0x0201ff1c, 0xc2b17218    ; 00d24: v_cmp_nlt_f32_e64 s13, |v28|, 0xc2b17218
    dd 0xd508010e, 0x0201ff1a, 0xbfb8aa3b    ; 00d30: v_mul_f32_e64 v14, |v26|, 0xbfb8aa3b
    dd 0xd41b010e, 0x0201ff1a, 0x42ce8ed0    ; 00d3c: v_cmp_ngt_f32_e64 s14, |v26|, 0x42ce8ed0
    dd 0xd41e010f, 0x0201ff1a, 0xc2b17218    ; 00d48: v_cmp_nlt_f32_e64 s15, |v26|, 0xc2b17218
    dd 0xd508010f, 0x0201ff0d, 0xbfb8aa3b    ; 00d54: v_mul_f32_e64 v15, |v13|, 0xbfb8aa3b
    dd 0xd41b0110, 0x0201ff0d, 0x42ce8ed0    ; 00d60: v_cmp_ngt_f32_e64 s16, |v13|, 0x42ce8ed0
    dd 0xd41e0111, 0x0201ff0d, 0xc2b17218    ; 00d6c: v_cmp_nlt_f32_e64 s17, |v13|, 0xc2b17218
    dd 0xd5080110, 0x0201ff0b, 0xbfb8aa3b    ; 00d78: v_mul_f32_e64 v16, |v11|, 0xbfb8aa3b
    dd 0xd41b0112, 0x0201ff0b, 0x42ce8ed0    ; 00d84: v_cmp_ngt_f32_e64 s18, |v11|, 0x42ce8ed0
    dd 0xd41e0113, 0x0201ff0b, 0xc2b17218    ; 00d90: v_cmp_nlt_f32_e64 s19, |v11|, 0xc2b17218
    dd 0xd41c0014, 0x02021680    ; 00d9c: v_cmp_nle_f32_e64 s20, 0, v11
    dd 0xd41c0015, 0x02021480    ; 00da4: v_cmp_nle_f32_e64 s21, 0, v10
    dd 0xd41c0016, 0x02021a80    ; 00dac: v_cmp_nle_f32_e64 s22, 0, v13
    dd 0xd41c0017, 0x02021880    ; 00db4: v_cmp_nle_f32_e64 s23, 0, v12
    dd 0xd5080111, 0x0201ff15, 0xbfb8aa3b    ; 00dbc: v_mul_f32_e64 v17, |v21|, 0xbfb8aa3b
    dd 0xd41b0118, 0x0201ff15, 0x42ce8ed0    ; 00dc8: v_cmp_ngt_f32_e64 s24, |v21|, 0x42ce8ed0
    dd 0xd41e0119, 0x0201ff15, 0xc2b17218    ; 00dd4: v_cmp_nlt_f32_e64 s25, |v21|, 0xc2b17218
    dd 0xd508011e, 0x0201ff13, 0xbfb8aa3b    ; 00de0: v_mul_f32_e64 v30, |v19|, 0xbfb8aa3b
    dd 0xd41b011a, 0x0201ff13, 0x42ce8ed0    ; 00dec: v_cmp_ngt_f32_e64 s26, |v19|, 0x42ce8ed0
    dd 0xd41e011b, 0x0201ff13, 0xc2b17218    ; 00df8: v_cmp_nlt_f32_e64 s27, |v19|, 0xc2b17218
    dd 0xd41c001c, 0x02022680    ; 00e04: v_cmp_nle_f32_e64 s28, 0, v19
    dd 0xd41c001d, 0x02022480    ; 00e0c: v_cmp_nle_f32_e64 s29, 0, v18
    dd 0xd41c001e, 0x02022a80    ; 00e14: v_cmp_nle_f32_e64 s30, 0, v21
    dd 0xd41c001f, 0x02022880    ; 00e1c: v_cmp_nle_f32_e64 s31, 0, v20
    dd 0xd5080120, 0x0201ff19, 0xbfb8aa3b    ; 00e24: v_mul_f32_e64 v32, |v25|, 0xbfb8aa3b
    dd 0xd41b0121, 0x0201ff19, 0x42ce8ed0    ; 00e30: v_cmp_ngt_f32_e64 s33, |v25|, 0x42ce8ed0
    dd 0xd41e0122, 0x0201ff19, 0xc2b17218    ; 00e3c: v_cmp_nlt_f32_e64 s34, |v25|, 0xc2b17218
    dd 0xd5080121, 0x0201ff17, 0xbfb8aa3b    ; 00e48: v_mul_f32_e64 v33, |v23|, 0xbfb8aa3b
    dd 0xd41b0123, 0x0201ff17, 0x42ce8ed0    ; 00e54: v_cmp_ngt_f32_e64 s35, |v23|, 0x42ce8ed0
    dd 0xd41e0124, 0x0201ff17, 0xc2b17218    ; 00e60: v_cmp_nlt_f32_e64 s36, |v23|, 0xc2b17218
    dd 0xd41c0025, 0x02022e80    ; 00e6c: v_cmp_nle_f32_e64 s37, 0, v23
    dd 0xd41c0026, 0x02022c80    ; 00e74: v_cmp_nle_f32_e64 s38, 0, v22
    dd 0xd41c0027, 0x02023280    ; 00e7c: v_cmp_nle_f32_e64 s39, 0, v25
    dd 0xd41c0028, 0x02023080    ; 00e84: v_cmp_nle_f32_e64 s40, 0, v24
    dd 0xd5080122, 0x0201ff1d, 0xbfb8aa3b    ; 00e8c: v_mul_f32_e64 v34, |v29|, 0xbfb8aa3b
    dd 0xd41b0129, 0x0201ff1d, 0x42ce8ed0    ; 00e98: v_cmp_ngt_f32_e64 s41, |v29|, 0x42ce8ed0
    dd 0xd41e012a, 0x0201ff1d, 0xc2b17218    ; 00ea4: v_cmp_nlt_f32_e64 s42, |v29|, 0xc2b17218
    dd 0xd5080123, 0x0201ff1b, 0xbfb8aa3b    ; 00eb0: v_mul_f32_e64 v35, |v27|, 0xbfb8aa3b
    dd 0xd41b012b, 0x0201ff1b, 0x42ce8ed0    ; 00ebc: v_cmp_ngt_f32_e64 s43, |v27|, 0x42ce8ed0
    dd 0xd41e012c, 0x0201ff1b, 0xc2b17218    ; 00ec8: v_cmp_nlt_f32_e64 s44, |v27|, 0xc2b17218
    dd 0xd41c002d, 0x02023680    ; 00ed4: v_cmp_nle_f32_e64 s45, 0, v27
    dd 0xd41c002e, 0x02023480    ; 00edc: v_cmp_nle_f32_e64 s46, 0, v26
    dd 0xd41c002f, 0x02023a80    ; 00ee4: v_cmp_nle_f32_e64 s47, 0, v29
    dd 0xd41c0030, 0x02023880    ; 00eec: v_cmp_nle_f32_e64 s48, 0, v28
    dd 0xd60b0003, 0x040dff54, 0x00000110    ; 00ef4: v_mad_u32_u24 v3, v84, 0x110, v3
    dd 0xd6130124, 0x8409ff0c, 0xbfb8aa3b    ; 00f00: v_fma_f32 v36, |v12|, 0xbfb8aa3b, -v2
    dd 0x7e4a4702    ; 00f0c: v_rndne_f32_e32 v37, v2
    dd 0xd6130126, 0x8411ff0a, 0xbfb8aa3b    ; 00f10: v_fma_f32 v38, |v10|, 0xbfb8aa3b, -v4
    dd 0x7e4e4704    ; 00f1c: v_rndne_f32_e32 v39, v4
    dd 0xd6130128, 0x8415ff14, 0xbfb8aa3b    ; 00f20: v_fma_f32 v40, |v20|, 0xbfb8aa3b, -v5
    dd 0x7e524705    ; 00f2c: v_rndne_f32_e32 v41, v5
    dd 0xd613012a, 0x8419ff12, 0xbfb8aa3b    ; 00f30: v_fma_f32 v42, |v18|, 0xbfb8aa3b, -v6
    dd 0x7e564706    ; 00f3c: v_rndne_f32_e32 v43, v6
    dd 0xd613012c, 0x841dff18, 0xbfb8aa3b    ; 00f40: v_fma_f32 v44, |v24|, 0xbfb8aa3b, -v7
    dd 0x7e5a4707    ; 00f4c: v_rndne_f32_e32 v45, v7
    dd 0xd613012e, 0x8421ff16, 0xbfb8aa3b    ; 00f50: v_fma_f32 v46, |v22|, 0xbfb8aa3b, -v8
    dd 0x7e5e4708    ; 00f5c: v_rndne_f32_e32 v47, v8
    dd 0xd6130130, 0x8425ff1c, 0xbfb8aa3b    ; 00f60: v_fma_f32 v48, |v28|, 0xbfb8aa3b, -v9
    dd 0x7e624709    ; 00f6c: v_rndne_f32_e32 v49, v9
    dd 0xd6130132, 0x8439ff1a, 0xbfb8aa3b    ; 00f70: v_fma_f32 v50, |v26|, 0xbfb8aa3b, -v14
    dd 0x7e66470e    ; 00f7c: v_rndne_f32_e32 v51, v14
    dd 0xd6130134, 0x843dff0d, 0xbfb8aa3b    ; 00f80: v_fma_f32 v52, |v13|, 0xbfb8aa3b, -v15
    dd 0x7e6a470f    ; 00f8c: v_rndne_f32_e32 v53, v15
    dd 0xd6130136, 0x8441ff0b, 0xbfb8aa3b    ; 00f90: v_fma_f32 v54, |v11|, 0xbfb8aa3b, -v16
    dd 0x7e6e4710    ; 00f9c: v_rndne_f32_e32 v55, v16
    dd 0xd6130138, 0x8445ff15, 0xbfb8aa3b    ; 00fa0: v_fma_f32 v56, |v21|, 0xbfb8aa3b, -v17
    dd 0x7e724711    ; 00fac: v_rndne_f32_e32 v57, v17
    dd 0xd613013a, 0x8479ff13, 0xbfb8aa3b    ; 00fb0: v_fma_f32 v58, |v19|, 0xbfb8aa3b, -v30
    dd 0x7e76471e    ; 00fbc: v_rndne_f32_e32 v59, v30
    dd 0xd613013c, 0x8481ff19, 0xbfb8aa3b    ; 00fc0: v_fma_f32 v60, |v25|, 0xbfb8aa3b, -v32
    dd 0x7e7a4720    ; 00fcc: v_rndne_f32_e32 v61, v32
    dd 0xd613013e, 0x8485ff17, 0xbfb8aa3b    ; 00fd0: v_fma_f32 v62, |v23|, 0xbfb8aa3b, -v33
    dd 0x7e7e4721    ; 00fdc: v_rndne_f32_e32 v63, v33
    dd 0xd6130140, 0x8489ff1d, 0xbfb8aa3b    ; 00fe0: v_fma_f32 v64, |v29|, 0xbfb8aa3b, -v34
    dd 0x7e824722    ; 00fec: v_rndne_f32_e32 v65, v34
    dd 0xd6130142, 0x848dff1b, 0xbfb8aa3b    ; 00ff0: v_fma_f32 v66, |v27|, 0xbfb8aa3b, -v35
    dd 0x7e864723    ; 00ffc: v_rndne_f32_e32 v67, v35
    dd 0xd6560001, 0x040d0701    ; 01000: v_lshl_or_b32 v1, v1, 3, v3
    dd 0xd6130103, 0x0491ff0c, 0xb2a5705f    ; 01008: v_fma_f32 v3, |v12|, 0xb2a5705f, v36
    dd 0x08044b02    ; 01014: v_sub_f32_e32 v2, v2, v37
    dd 0x7e481125    ; 01018: v_cvt_i32_f32_e32 v36, v37
    dd 0xd6130125, 0x0499ff0a, 0xb2a5705f    ; 0101c: v_fma_f32 v37, |v10|, 0xb2a5705f, v38
    dd 0x08084f04    ; 01028: v_sub_f32_e32 v4, v4, v39
    dd 0x7e4c1127    ; 0102c: v_cvt_i32_f32_e32 v38, v39
    dd 0xd6130127, 0x04a1ff14, 0xb2a5705f    ; 01030: v_fma_f32 v39, |v20|, 0xb2a5705f, v40
    dd 0x080a5305    ; 0103c: v_sub_f32_e32 v5, v5, v41
    dd 0x7e501129    ; 01040: v_cvt_i32_f32_e32 v40, v41
    dd 0xd6130129, 0x04a9ff12, 0xb2a5705f    ; 01044: v_fma_f32 v41, |v18|, 0xb2a5705f, v42
    dd 0x080c5706    ; 01050: v_sub_f32_e32 v6, v6, v43
    dd 0x7e54112b    ; 01054: v_cvt_i32_f32_e32 v42, v43
    dd 0xd613012b, 0x04b1ff18, 0xb2a5705f    ; 01058: v_fma_f32 v43, |v24|, 0xb2a5705f, v44
    dd 0x080e5b07    ; 01064: v_sub_f32_e32 v7, v7, v45
    dd 0x7e58112d    ; 01068: v_cvt_i32_f32_e32 v44, v45
    dd 0xd613012d, 0x04b9ff16, 0xb2a5705f    ; 0106c: v_fma_f32 v45, |v22|, 0xb2a5705f, v46
    dd 0x08105f08    ; 01078: v_sub_f32_e32 v8, v8, v47
    dd 0x7e5c112f    ; 0107c: v_cvt_i32_f32_e32 v46, v47
    dd 0xd613012f, 0x04c1ff1c, 0xb2a5705f    ; 01080: v_fma_f32 v47, |v28|, 0xb2a5705f, v48
    dd 0x08126309    ; 0108c: v_sub_f32_e32 v9, v9, v49
    dd 0x7e601131    ; 01090: v_cvt_i32_f32_e32 v48, v49
    dd 0xd6130131, 0x04c9ff1a, 0xb2a5705f    ; 01094: v_fma_f32 v49, |v26|, 0xb2a5705f, v50
    dd 0x081c670e    ; 010a0: v_sub_f32_e32 v14, v14, v51
    dd 0x7e641133    ; 010a4: v_cvt_i32_f32_e32 v50, v51
    dd 0xd6130133, 0x04d1ff0d, 0xb2a5705f    ; 010a8: v_fma_f32 v51, |v13|, 0xb2a5705f, v52
    dd 0x081e6b0f    ; 010b4: v_sub_f32_e32 v15, v15, v53
    dd 0x7e681135    ; 010b8: v_cvt_i32_f32_e32 v52, v53
    dd 0xd6130135, 0x04d9ff0b, 0xb2a5705f    ; 010bc: v_fma_f32 v53, |v11|, 0xb2a5705f, v54
    dd 0x08206f10    ; 010c8: v_sub_f32_e32 v16, v16, v55
    dd 0x7e6c1137    ; 010cc: v_cvt_i32_f32_e32 v54, v55
    dd 0xd6130137, 0x04e1ff15, 0xb2a5705f    ; 010d0: v_fma_f32 v55, |v21|, 0xb2a5705f, v56
    dd 0x08227311    ; 010dc: v_sub_f32_e32 v17, v17, v57
    dd 0x7e701139    ; 010e0: v_cvt_i32_f32_e32 v56, v57
    dd 0xd6130139, 0x04e9ff13, 0xb2a5705f    ; 010e4: v_fma_f32 v57, |v19|, 0xb2a5705f, v58
    dd 0x083c771e    ; 010f0: v_sub_f32_e32 v30, v30, v59
    dd 0x7e74113b    ; 010f4: v_cvt_i32_f32_e32 v58, v59
    dd 0xd613013b, 0x04f1ff19, 0xb2a5705f    ; 010f8: v_fma_f32 v59, |v25|, 0xb2a5705f, v60
    dd 0x08407b20    ; 01104: v_sub_f32_e32 v32, v32, v61
    dd 0x7e88113d    ; 01108: v_cvt_i32_f32_e32 v68, v61
    dd 0xd613013c, 0x04f9ff17, 0xb2a5705f    ; 0110c: v_fma_f32 v60, |v23|, 0xb2a5705f, v62
    dd 0x08427f21    ; 01118: v_sub_f32_e32 v33, v33, v63
    dd 0x7e7c113f    ; 0111c: v_cvt_i32_f32_e32 v62, v63
    dd 0xd613013d, 0x0501ff1d, 0xb2a5705f    ; 01120: v_fma_f32 v61, |v29|, 0xb2a5705f, v64
    dd 0x08448322    ; 0112c: v_sub_f32_e32 v34, v34, v65
    dd 0x7e8a1141    ; 01130: v_cvt_i32_f32_e32 v69, v65
    dd 0xd613013f, 0x0509ff1b, 0xb2a5705f    ; 01134: v_fma_f32 v63, |v27|, 0xb2a5705f, v66
    dd 0x08468723    ; 01140: v_sub_f32_e32 v35, v35, v67
    dd 0x7e861143    ; 01144: v_cvt_i32_f32_e32 v67, v67
    dd 0xbec100ff, 0x00002000    ; 01148: s_mov_b32 s65, 0x2000
    dd 0xcf404041, 0x00010102, 0x01000355    ; 01150: v_dual_add_nc_u32 v85, s65, v1 :: v_dual_add_f32 v1, v2, v3
    dd 0xc9084b04, 0x02024f05    ; 0115c: v_dual_add_f32 v2, v4, v37 :: v_dual_add_f32 v3, v5, v39
    dd 0xc9085306, 0x04045707    ; 01164: v_dual_add_f32 v4, v6, v41 :: v_dual_add_f32 v5, v7, v43
    dd 0x7e024b01    ; 0116c: v_exp_f32_e32 v1, v1
    dd 0x060c5b08    ; 01170: v_add_f32_e32 v6, v8, v45
    dd 0x7e044b02    ; 01174: v_exp_f32_e32 v2, v2
    dd 0x060e5f09    ; 01178: v_add_f32_e32 v7, v9, v47
    dd 0x7e064b03    ; 0117c: v_exp_f32_e32 v3, v3
    dd 0x0610630e    ; 01180: v_add_f32_e32 v8, v14, v49
    dd 0x7e084b04    ; 01184: v_exp_f32_e32 v4, v4
    dd 0x0612670f    ; 01188: v_add_f32_e32 v9, v15, v51
    dd 0x7e0a4b05    ; 0118c: v_exp_f32_e32 v5, v5
    dd 0x061c6b10    ; 01190: v_add_f32_e32 v14, v16, v53
    dd 0x7e0c4b06    ; 01194: v_exp_f32_e32 v6, v6
    dd 0x061e6f11    ; 01198: v_add_f32_e32 v15, v17, v55
    dd 0x7e204b07    ; 0119c: v_exp_f32_e32 v16, v7
    dd 0x7e000000    ; 011a0: v_nop
    dd 0x060e731e    ; 011a4: v_add_f32_e32 v7, v30, v57
    dd 0x7e224b08    ; 011a8: v_exp_f32_e32 v17, v8
    dd 0x7e000000    ; 011ac: v_nop
    dd 0x06107720    ; 011b0: v_add_f32_e32 v8, v32, v59
    dd 0x7e3c4b09    ; 011b4: v_exp_f32_e32 v30, v9
    dd 0x7e000000    ; 011b8: v_nop
    dd 0x06127921    ; 011bc: v_add_f32_e32 v9, v33, v60
    dd 0x7e4a4b0e    ; 011c0: v_exp_f32_e32 v37, v14
    dd 0x7e000000    ; 011c4: v_nop
    dd 0x061c7b22    ; 011c8: v_add_f32_e32 v14, v34, v61
    dd 0x7e1e4b0f    ; 011cc: v_exp_f32_e32 v15, v15
    dd 0x06407f23    ; 011d0: v_add_f32_e32 v32, v35, v63
    dd 0x7e524b07    ; 011d4: v_exp_f32_e32 v41, v7
    dd 0xd71c0001, 0x02024901    ; 011d8: v_ldexp_f32 v1, v1, v36
    dd 0x7e564b08    ; 011e0: v_exp_f32_e32 v43, v8
    dd 0xd71c0002, 0x02024d02    ; 011e4: v_ldexp_f32 v2, v2, v38
    dd 0x7e5a4b09    ; 011ec: v_exp_f32_e32 v45, v9
    dd 0xd71c0003, 0x02025103    ; 011f0: v_ldexp_f32 v3, v3, v40
    dd 0x7e6a4b0e    ; 011f8: v_exp_f32_e32 v53, v14
    dd 0xd5010001, 0x00020280    ; 011fc: v_cndmask_b32_e64 v1, 0, v1, s0
    dd 0x7e724b20    ; 01204: v_exp_f32_e32 v57, v32
    dd 0xcf249080, 0x02020080, 0x07040302    ; 01208: v_dual_cndmask_b32 v2, 0, v2, s2 :: v_dual_cndmask_b32 v7, 0, v3, s4
    dd 0xd71c0004, 0x02025504    ; 01214: v_ldexp_f32 v4, v4, v42
    dd 0xd5010003, 0x000602ff, 0x7f800000    ; 0121c: v_cndmask_b32_e64 v3, 0x7f800000, v1, s1
    dd 0xd71c0001, 0x02025905    ; 01228: v_ldexp_f32 v1, v5, v44
    dd 0xd5010002, 0x000e04ff, 0x7f800000    ; 01230: v_cndmask_b32_e64 v2, 0x7f800000, v2, s3
    dd 0xd5010005, 0x00160eff, 0x7f800000    ; 0123c: v_cndmask_b32_e64 v5, 0x7f800000, v7, s5
    dd 0xd5010004, 0x001a0880    ; 01248: v_cndmask_b32_e64 v4, 0, v4, s6
    dd 0xd71c0008, 0x02025d06    ; 01250: v_ldexp_f32 v8, v6, v46
    dd 0xd5010001, 0x00220280    ; 01258: v_cndmask_b32_e64 v1, 0, v1, s8
    dd 0xcc294006, 0x0a01e502    ; 01260: v_pk_add_f32 v[6:7], v[2:3], 1.0 op_sel_hi:[1,0]
    dd 0xd71c0010, 0x02026110    ; 01268: v_ldexp_f32 v16, v16, v48
    dd 0xd5010004, 0x001e08ff, 0x7f800000    ; 01270: v_cndmask_b32_e64 v4, 0x7f800000, v4, s7
    dd 0xd5010008, 0x002a1080    ; 0127c: v_cndmask_b32_e64 v8, 0, v8, s10
    dd 0xd5010009, 0x002602ff, 0x7f800000    ; 01284: v_cndmask_b32_e64 v9, 0x7f800000, v1, s9
    dd 0x7e1c5506    ; 01290: v_rcp_f32_e32 v14, v6
    dd 0xd5010001, 0x00322080    ; 01294: v_cndmask_b32_e64 v1, 0, v16, s12
    dd 0x7e205507    ; 0129c: v_rcp_f32_e32 v16, v7
    dd 0xcc294020, 0x0a01e504    ; 012a0: v_pk_add_f32 v[32:33], v[4:5], 1.0 op_sel_hi:[1,0]
    dd 0xd5010008, 0x002e10ff, 0x7f800000    ; 012a8: v_cndmask_b32_e64 v8, 0x7f800000, v8, s11
    dd 0xd71c0011, 0x02026511    ; 012b4: v_ldexp_f32 v17, v17, v50
    dd 0xd5010023, 0x003602ff, 0x7f800000    ; 012bc: v_cndmask_b32_e64 v35, 0x7f800000, v1, s13
    dd 0xd71c0001, 0x0202691e    ; 012c8: v_ldexp_f32 v1, v30, v52
    dd 0x7e485520    ; 012d0: v_rcp_f32_e32 v36, v32
    dd 0xcc294026, 0x0a01e508    ; 012d4: v_pk_add_f32 v[38:39], v[8:9], 1.0 op_sel_hi:[1,0]
    dd 0x7e505521    ; 012dc: v_rcp_f32_e32 v40, v33
    dd 0xd5010011, 0x003a2280    ; 012e0: v_cndmask_b32_e64 v17, 0, v17, s14
    dd 0xd5010001, 0x00420280    ; 012e8: v_cndmask_b32_e64 v1, 0, v1, s16
    dd 0xd71c001e, 0x02026d25    ; 012f0: v_ldexp_f32 v30, v37, v54
    dd 0x7e545526    ; 012f8: v_rcp_f32_e32 v42, v38
    dd 0xd5010002, 0x005604f2    ; 012fc: v_cndmask_b32_e64 v2, 1.0, v2, s21
    dd 0x7e585527    ; 01304: v_rcp_f32_e32 v44, v39
    dd 0xd5010022, 0x003e22ff, 0x7f800000    ; 01308: v_cndmask_b32_e64 v34, 0x7f800000, v17, s15
    dd 0xd501002f, 0x004602ff, 0x7f800000    ; 01314: v_cndmask_b32_e64 v47, 0x7f800000, v1, s17
    dd 0xcf249080, 0x121e00f2, 0x30170301    ; 01320: v_dual_cndmask_b32 v1, 0, v30, s18 :: v_dual_cndmask_b32 v48, 1.0, v3, s23
    dd 0xd71c0003, 0x0202710f    ; 0132c: v_ldexp_f32 v3, v15, v56
    dd 0xcc294032, 0x0a01e522    ; 01334: v_pk_add_f32 v[50:51], v[34:35], 1.0 op_sel_hi:[1,0]
    dd 0xd5010031, 0x005a5ef2    ; 0133c: v_cndmask_b32_e64 v49, 1.0, v47, s22
    dd 0xd501002e, 0x004e02ff, 0x7f800000    ; 01344: v_cndmask_b32_e64 v46, 0x7f800000, v1, s19
    dd 0xd71c0001, 0x02027529    ; 01350: v_ldexp_f32 v1, v41, v58
    dd 0xd5010003, 0x00620680    ; 01358: v_cndmask_b32_e64 v3, 0, v3, s24
    dd 0x7e685532    ; 01360: v_rcp_f32_e32 v52, v50
    dd 0xd5010036, 0x007608f2    ; 01364: v_cndmask_b32_e64 v54, 1.0, v4, s29
    dd 0x7e705533    ; 0136c: v_rcp_f32_e32 v56, v51
    dd 0xcc29403a, 0x0a01e52e    ; 01370: v_pk_add_f32 v[58:59], v[46:47], 1.0 op_sel_hi:[1,0]
    dd 0xd5010001, 0x006a0280    ; 01378: v_cndmask_b32_e64 v1, 0, v1, s26
    dd 0xd501002f, 0x006606ff, 0x7f800000    ; 01380: v_cndmask_b32_e64 v47, 0x7f800000, v3, s25
    dd 0xcf2490f2, 0x142e00f2, 0x3c1f0503    ; 0138c: v_dual_cndmask_b32 v3, 1.0, v46, s20 :: v_dual_cndmask_b32 v60, 1.0, v5, s31
    dd 0x7e1e553a    ; 01398: v_rcp_f32_e32 v15, v58
    dd 0xd501002e, 0x006e02ff, 0x7f800000    ; 0139c: v_cndmask_b32_e64 v46, 0x7f800000, v1, s27
    dd 0x7e22553b    ; 013a8: v_rcp_f32_e32 v17, v59
    dd 0xd501003d, 0x007a5ef2    ; 013ac: v_cndmask_b32_e64 v61, 1.0, v47, s30
    dd 0xd71c0001, 0x0202892b    ; 013b4: v_ldexp_f32 v1, v43, v68
    dd 0xd71c0004, 0x02027d2d    ; 013bc: v_ldexp_f32 v4, v45, v62
    dd 0xcc29403e, 0x0a01e52e    ; 013c4: v_pk_add_f32 v[62:63], v[46:47], 1.0 op_sel_hi:[1,0]
    dd 0xd5010037, 0x00725cf2    ; 013cc: v_cndmask_b32_e64 v55, 1.0, v46, s28
    dd 0xcc28402e, 0x1a021d02    ; 013d4: v_pk_mul_f32 v[46:47], v[2:3], v[14:15]
    dd 0xcf249080, 0x21010080, 0x04230401    ; 013dc: v_dual_cndmask_b32 v1, 0, v1, s33 :: v_dual_cndmask_b32 v4, 0, v4, s35
    dd 0x7e4a553e    ; 013e8: v_rcp_f32_e32 v37, v62
    dd 0xcc284040, 0x1a022130    ; 013ec: v_pk_mul_f32 v[64:65], v[48:49], v[16:17]
    dd 0x7e52553f    ; 013f4: v_rcp_f32_e32 v41, v63
    dd 0xd5010005, 0x008a02ff, 0x7f800000    ; 013f8: v_cndmask_b32_e64 v5, 0x7f800000, v1, s34
    dd 0xd5010004, 0x009208ff, 0x7f800000    ; 01404: v_cndmask_b32_e64 v4, 0x7f800000, v4, s36
    dd 0xcf2490f2, 0x260800f2, 0x44280942    ; 01410: v_dual_cndmask_b32 v66, 1.0, v8, s38 :: v_dual_cndmask_b32 v68, 1.0, v9, s40
    dd 0xd71c0001, 0x02028b35    ; 0141c: v_ldexp_f32 v1, v53, v69
    dd 0xcc284046, 0x1a024936    ; 01424: v_pk_mul_f32 v[70:71], v[54:55], v[36:37]
    dd 0xcc294048, 0x0a01e504    ; 0142c: v_pk_add_f32 v[72:73], v[4:5], 1.0 op_sel_hi:[1,0]
    dd 0xd71c0008, 0x02028739    ; 01434: v_ldexp_f32 v8, v57, v67
    dd 0xcc28404a, 0x1a02513c    ; 0143c: v_pk_mul_f32 v[74:75], v[60:61], v[40:41]
    dd 0xcf249080, 0x290100f2, 0x43250401    ; 01444: v_dual_cndmask_b32 v1, 0, v1, s41 :: v_dual_cndmask_b32 v67, 1.0, v4, s37
    dd 0x7e565548    ; 01450: v_rcp_f32_e32 v43, v72
    dd 0xd5010004, 0x00ae1080    ; 01454: v_cndmask_b32_e64 v4, 0, v8, s43
    dd 0x7e5a5549    ; 0145c: v_rcp_f32_e32 v45, v73
    dd 0xd5010009, 0x00aa02ff, 0x7f800000    ; 01460: v_cndmask_b32_e64 v9, 0x7f800000, v1, s42
    dd 0xcf2490f2, 0x270500f2, 0x222e2245    ; 0146c: v_dual_cndmask_b32 v69, 1.0, v5, s39 :: v_dual_cndmask_b32 v34, 1.0, v34, s46
    dd 0xd5010008, 0x00b208ff, 0x7f800000    ; 01478: v_cndmask_b32_e64 v8, 0x7f800000, v4, s44
    dd 0xd501004c, 0x00c246f2    ; 01484: v_cndmask_b32_e64 v76, 1.0, v35, s48
    dd 0xcc28404e, 0x1a025542    ; 0148c: v_pk_mul_f32 v[78:79], v[66:67], v[42:43]
    dd 0xd501004d, 0x00be12f2    ; 01494: v_cndmask_b32_e64 v77, 1.0, v9, s47
    dd 0xcc284050, 0x1a025944    ; 0149c: v_pk_mul_f32 v[80:81], v[68:69], v[44:45]
    dd 0xcc294056, 0x0a01e508    ; 014a4: v_pk_add_f32 v[86:87], v[8:9], 1.0 op_sel_hi:[1,0]
    dd 0xd5010023, 0x00b610f2    ; 014ac: v_cndmask_b32_e64 v35, 1.0, v8, s45
    dd 0xd6440058, 0x03fe3f1f, 0x07060302    ; 014b4: v_perm_b32 v88, v31, v31, 0x7060302
    dd 0x7e6a5556    ; 014c0: v_rcp_f32_e32 v53, v86
    dd 0xd6440059, 0x03fe3f1f, 0x07060302    ; 014c4: v_perm_b32 v89, v31, v31, 0x7060302
    dd 0x7e725557    ; 014d0: v_rcp_f32_e32 v57, v87
    dd 0xd644001e, 0x03fe3f1f, 0x07060302    ; 014d4: v_perm_b32 v30, v31, v31, 0x7060302
    dd 0x7e3e399f    ; 014e0: v_mov_b16_e32 v31.l, v31.h
    dd 0xca100106, 0x0404013a    ; 014e4: v_dual_mov_b32 v4, v6 :: v_dual_mov_b32 v5, v58
    dd 0xcc28405a, 0x1a026922    ; 014ec: v_pk_mul_f32 v[90:91], v[34:35], v[52:53]
    dd 0x7e740307    ; 014f4: v_mov_b32_e32 v58, v7
    dd 0xcc28405c, 0x1a02714c    ; 014f8: v_pk_mul_f32 v[92:93], v[76:77], v[56:57]
    dd 0x7e0c0320    ; 01500: v_mov_b32_e32 v6, v32
    dd 0xcc1f4108, 0x3c0a5d04    ; 01504: v_pk_fma_f32 v[8:9], v[4:5], v[46:47], v[2:3] neg_lo:[1,0,0] neg_hi:[1,0,0]
    dd 0x7e0e033e    ; 0150c: v_mov_b32_e32 v7, v62
    dd 0xcc1f4130, 0x3cc2813a    ; 01510: v_pk_fma_f32 v[48:49], v[58:59], v[64:65], v[48:49] neg_lo:[1,0,0] neg_hi:[1,0,0]
    dd 0x7e7c0321    ; 01518: v_mov_b32_e32 v62, v33
    dd 0xbf880f9f    ; 0151c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0040, 0x02000052    ; 01520: ds_load_b128 v[2:5], v82 offset:64
    dd 0xcc1f400e, 0x1cba1d08    ; 01528: v_pk_fma_f32 v[14:15], v[8:9], v[14:15], v[46:47]
    dd 0xcc1f4120, 0x3cda8d06    ; 01530: v_pk_fma_f32 v[32:33], v[6:7], v[70:71], v[54:55] neg_lo:[1,0,0] neg_hi:[1,0,0]
    dd 0xcc1f4010, 0x1d022130    ; 01538: v_pk_fma_f32 v[16:17], v[48:49], v[16:17], v[64:65]
    dd 0xcc1f412e, 0x3cf2953e    ; 01540: v_pk_fma_f32 v[46:47], v[62:63], v[74:75], v[60:61] neg_lo:[1,0,0] neg_hi:[1,0,0]
    dd 0xbf882f9f    ; 01548: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc0000, 0x06000052    ; 0154c: ds_load_b128 v[6:9], v82
    dd 0xcc284030, 0x1a021d0a    ; 01554: v_pk_mul_f32 v[48:49], v[10:11], v[14:15]
    dd 0xcc1f4020, 0x1d1a4920    ; 0155c: v_pk_fma_f32 v[32:33], v[32:33], v[36:37], v[70:71]
    dd 0xcc284024, 0x1a02210c    ; 01564: v_pk_mul_f32 v[36:37], v[12:13], v[16:17]
    dd 0xcc1f4028, 0x1d2a512e    ; 0156c: v_pk_fma_f32 v[40:41], v[46:47], v[40:41], v[74:75]
    dd 0xbf881f9f    ; 01574: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc0010, 0x0a000052    ; 01578: ds_load_b128 v[10:13], v82 offset:16
    dd 0xdbfc0050, 0x0e000052    ; 01580: ds_load_b128 v[14:17], v82 offset:80
    dd 0xcc284012, 0x1a024112    ; 01588: v_pk_mul_f32 v[18:19], v[18:19], v[32:33]
    dd 0x7e400326    ; 01590: v_mov_b32_e32 v32, v38
    dd 0xcc284014, 0x1a025114    ; 01594: v_pk_mul_f32 v[20:21], v[20:21], v[40:41]
    dd 0xca100148, 0x21480127    ; 0159c: v_dual_mov_b32 v33, v72 :: v_dual_mov_b32 v72, v39
    dd 0x7e4c0332    ; 015a4: v_mov_b32_e32 v38, v50
    dd 0xbe8000ff, 0xc1200000    ; 015a8: s_mov_b32 s0, 0xc1200000
    dd 0x7e4e0356    ; 015b0: v_mov_b32_e32 v39, v86
    dd 0xbfc60003    ; 015b4: s_wait_dscnt 0x3
    dd 0xd6310029, 0x03fc0102, 0x41200000    ; 015b8: v_med3_num_f32 v41, v2, s0, 0x41200000
    dd 0xd6310003, 0x03fc0103, 0x41200000    ; 015c4: v_med3_num_f32 v3, v3, s0, 0x41200000
    dd 0xd631002f, 0x03fc0104, 0x41200000    ; 015d0: v_med3_num_f32 v47, v4, s0, 0x41200000
    dd 0xd6310005, 0x03fc0105, 0x41200000    ; 015dc: v_med3_num_f32 v5, v5, s0, 0x41200000
    dd 0xcc1f4120, 0x3d0a9d20    ; 015e8: v_pk_fma_f32 v[32:33], v[32:33], v[78:79], v[66:67] neg_lo:[1,0,0] neg_hi:[1,0,0]
    dd 0xbfc60002    ; 015f0: s_wait_dscnt 0x2
    dd 0xd6310028, 0x03fc0106, 0x41200000    ; 015f4: v_med3_num_f32 v40, v6, s0, 0x41200000
    dd 0xd6310002, 0x03fc0107, 0x41200000    ; 01600: v_med3_num_f32 v2, v7, s0, 0x41200000
    dd 0xd631002e, 0x03fc0108, 0x41200000    ; 0160c: v_med3_num_f32 v46, v8, s0, 0x41200000
    dd 0xd6310004, 0x03fc0109, 0x41200000    ; 01618: v_med3_num_f32 v4, v9, s0, 0x41200000
    dd 0xcc1f4106, 0x3d12a148    ; 01624: v_pk_fma_f32 v[6:7], v[72:73], v[80:81], v[68:69] neg_lo:[1,0,0] neg_hi:[1,0,0]
    dd 0xbfc60001    ; 0162c: s_wait_dscnt 0x1
    dd 0xd6310008, 0x03fc010a, 0x41200000    ; 01630: v_med3_num_f32 v8, v10, s0, 0x41200000
    dd 0xbfc60000    ; 0163c: s_wait_dscnt 0x0
    dd 0xd6310009, 0x03fc010e, 0x41200000    ; 01640: v_med3_num_f32 v9, v14, s0, 0x41200000
    dd 0xd631000f, 0x03fc010f, 0x41200000    ; 0164c: v_med3_num_f32 v15, v15, s0, 0x41200000
    dd 0xd631000e, 0x03fc010b, 0x41200000    ; 01658: v_med3_num_f32 v14, v11, s0, 0x41200000
    dd 0xd631000b, 0x03fc0110, 0x41200000    ; 01664: v_med3_num_f32 v11, v16, s0, 0x41200000
    dd 0xd631000a, 0x03fc010c, 0x41200000    ; 01670: v_med3_num_f32 v10, v12, s0, 0x41200000
    dd 0xd6310011, 0x03fc0111, 0x41200000    ; 0167c: v_med3_num_f32 v17, v17, s0, 0x41200000
    dd 0xd6310010, 0x03fc010d, 0x41200000    ; 01688: v_med3_num_f32 v16, v13, s0, 0x41200000
    dd 0xcc1f410c, 0x3c8ab526    ; 01694: v_pk_fma_f32 v[12:13], v[38:39], v[90:91], v[34:35] neg_lo:[1,0,0] neg_hi:[1,0,0]
    dd 0xcc284022, 0x1a025130    ; 0169c: v_pk_mul_f32 v[34:35], v[48:49], v[40:41]
    dd 0xcc284002, 0x1a020524    ; 016a4: v_pk_mul_f32 v[2:3], v[36:37], v[2:3]
    dd 0xcc1f4020, 0x1d3a5520    ; 016ac: v_pk_fma_f32 v[32:33], v[32:33], v[42:43], v[78:79]
    dd 0xcc284012, 0x1a025d12    ; 016b4: v_pk_mul_f32 v[18:19], v[18:19], v[46:47]
    dd 0xcc284004, 0x1a020914    ; 016bc: v_pk_mul_f32 v[4:5], v[20:21], v[4:5]
    dd 0xd6100001, 0x02052123    ; 016c4: v_bfe_u32 v1, v35, 16, 1
    dd 0xd6100014, 0x02052122    ; 016cc: v_bfe_u32 v20, v34, 16, 1
    dd 0xd6100024, 0x02052103    ; 016d4: v_bfe_u32 v36, v3, 16, 1
    dd 0xd6100015, 0x02052102    ; 016dc: v_bfe_u32 v21, v2, 16, 1
    dd 0xd6100025, 0x02052113    ; 016e4: v_bfe_u32 v37, v19, 16, 1
    dd 0xd6550023, 0x03fe0323, 0x00007fff    ; 016ec: v_add3_u32 v35, v35, v1, 0x7fff
    dd 0xd6550022, 0x03fe2922, 0x00007fff    ; 016f8: v_add3_u32 v34, v34, v20, 0x7fff
    dd 0xcc1f4006, 0x1d425906    ; 01704: v_pk_fma_f32 v[6:7], v[6:7], v[44:45], v[80:81]
    dd 0xd6550026, 0x03fe2b02, 0x00007fff    ; 0170c: v_add3_u32 v38, v2, v21, 0x7fff
    dd 0xcc284014, 0x1a024116    ; 01718: v_pk_mul_f32 v[20:21], v[22:23], v[32:33]
    dd 0x360246ff, 0xffff0000    ; 01720: v_and_b32_e32 v1, 0xffff0000, v35
    dd 0x362c44ff, 0xffff0000    ; 01728: v_and_b32_e32 v22, 0xffff0000, v34
    dd 0xd6550017, 0x03fe4903, 0x00007fff    ; 01730: v_add3_u32 v23, v3, v36, 0x7fff
    dd 0xd6100020, 0x02052112    ; 0173c: v_bfe_u32 v32, v18, 16, 1
    dd 0xcc284002, 0x1a020d18    ; 01744: v_pk_mul_f32 v[2:3], v[24:25], v[6:7]
    dd 0xcc1f4006, 0x1d6a690c    ; 0174c: v_pk_fma_f32 v[6:7], v[12:13], v[52:53], v[90:91]
    dd 0xd610000c, 0x02052105    ; 01754: v_bfe_u32 v12, v5, 16, 1
    dd 0xd610000d, 0x02052104    ; 0175c: v_bfe_u32 v13, v4, 16, 1
    dd 0xd6550012, 0x03fe4112, 0x00007fff    ; 01764: v_add3_u32 v18, v18, v32, 0x7fff
    dd 0xcc284008, 0x1a021114    ; 01770: v_pk_mul_f32 v[8:9], v[20:21], v[8:9]
    dd 0x36284cff, 0xffff0000    ; 01778: v_and_b32_e32 v20, 0xffff0000, v38
    dd 0xd6550013, 0x03fe4b13, 0x00007fff    ; 01780: v_add3_u32 v19, v19, v37, 0x7fff
    dd 0xd62a0501, 0x04050116    ; 0178c: v_max3_num_f32 v1, |v22|, 0, |v1|
    dd 0x362a2eff, 0xffff0000    ; 01794: v_and_b32_e32 v21, 0xffff0000, v23
    dd 0xd655000d, 0x03fe1b04, 0x00007fff    ; 0179c: v_add3_u32 v13, v4, v13, 0x7fff
    dd 0xcc284002, 0x1a021d02    ; 017a8: v_pk_mul_f32 v[2:3], v[2:3], v[14:15]
    dd 0xcc284006, 0x1a020d1a    ; 017b0: v_pk_mul_f32 v[6:7], v[26:27], v[6:7]
    dd 0xd655000c, 0x03fe1905, 0x00007fff    ; 017b8: v_add3_u32 v12, v5, v12, 0x7fff
    dd 0xd62a0601, 0x04562901    ; 017c4: v_max3_num_f32 v1, v1, |v20|, |v21|
    dd 0x360824ff, 0xffff0000    ; 017cc: v_and_b32_e32 v4, 0xffff0000, v18
    dd 0xd6100005, 0x02052109    ; 017d4: v_bfe_u32 v5, v9, 16, 1
    dd 0x361c26ff, 0xffff0000    ; 017dc: v_and_b32_e32 v14, 0xffff0000, v19
    dd 0xd610000f, 0x02052108    ; 017e4: v_bfe_u32 v15, v8, 16, 1
    dd 0x362818ff, 0xffff0000    ; 017ec: v_and_b32_e32 v20, 0xffff0000, v12
    dd 0x362a1aff, 0xffff0000    ; 017f4: v_and_b32_e32 v21, 0xffff0000, v13
    dd 0xd6100016, 0x02052103    ; 017fc: v_bfe_u32 v22, v3, 16, 1
    dd 0xd62a0601, 0x043a0901    ; 01804: v_max3_num_f32 v1, v1, |v4|, |v14|
    dd 0xd6550008, 0x03fe1f08, 0x00007fff    ; 0180c: v_add3_u32 v8, v8, v15, 0x7fff
    dd 0xd6550009, 0x03fe0b09, 0x00007fff    ; 01818: v_add3_u32 v9, v9, v5, 0x7fff
    dd 0xcc284004, 0x1a021506    ; 01824: v_pk_mul_f32 v[4:5], v[6:7], v[10:11]
    dd 0xd6100006, 0x02052102    ; 0182c: v_bfe_u32 v6, v2, 16, 1
    dd 0xd62a0601, 0x04522b01    ; 01834: v_max3_num_f32 v1, v1, |v21|, |v20|
    dd 0xd6550007, 0x03fe2d03, 0x00007fff    ; 0183c: v_add3_u32 v7, v3, v22, 0x7fff
    dd 0x360610ff, 0xffff0000    ; 01848: v_and_b32_e32 v3, 0xffff0000, v8
    dd 0xd610000a, 0x02052104    ; 01850: v_bfe_u32 v10, v4, 16, 1
    dd 0xd6550006, 0x03fe0d02, 0x00007fff    ; 01858: v_add3_u32 v6, v2, v6, 0x7fff
    dd 0xd6100002, 0x02052105    ; 01864: v_bfe_u32 v2, v5, 16, 1
    dd 0x361612ff, 0xffff0000    ; 0186c: v_and_b32_e32 v11, 0xffff0000, v9
    dd 0x361c0eff, 0xffff0000    ; 01874: v_and_b32_e32 v14, 0xffff0000, v7
    dd 0xd6550004, 0x03fe1504, 0x00007fff    ; 0187c: v_add3_u32 v4, v4, v10, 0x7fff
    dd 0x36140cff, 0xffff0000    ; 01888: v_and_b32_e32 v10, 0xffff0000, v6
    dd 0xd6550005, 0x03fe0505, 0x00007fff    ; 01890: v_add3_u32 v5, v5, v2, 0x7fff
    dd 0xd62a0601, 0x042e0701    ; 0189c: v_max3_num_f32 v1, v1, |v3|, |v11|
    dd 0xbe8100ff, 0xc3e00000    ; 018a4: s_mov_b32 s1, 0xc3e00000
    dd 0xbe8000ff, 0xffff0000    ; 018ac: s_mov_b32 s0, 0xffff0000
    dd 0xcf212133, 0x00000000, 0x0b400456    ; 018b4: v_dual_mov_b32 v86, v51 :: v_dual_bitop2_b32 v11, s0, v4 bitop3:0x40
    dd 0x361e0aff, 0xffff0000    ; 018c0: v_and_b32_e32 v15, 0xffff0000, v5
    dd 0xd62a0601, 0x043a1501    ; 018c8: v_max3_num_f32 v1, v1, |v10|, |v14|
    dd 0xcc1f4102, 0x3d32b956    ; 018d0: v_pk_fma_f32 v[2:3], v[86:87], v[92:93], v[76:77] neg_lo:[1,0,0] neg_hi:[1,0,0]
    dd 0xd62a0601, 0x043e1701    ; 018d8: v_max3_num_f32 v1, v1, |v11|, |v15|
    dd 0xcc1f4002, 0x1d727102    ; 018e0: v_pk_fma_f32 v[2:3], v[2:3], v[56:57], v[92:93]
    dd 0xcc284002, 0x1a02051c    ; 018e8: v_pk_mul_f32 v[2:3], v[28:29], v[2:3]
    dd 0xcc284002, 0x1a022102    ; 018f0: v_pk_mul_f32 v[2:3], v[2:3], v[16:17]
    dd 0xd610000a, 0x02052103    ; 018f8: v_bfe_u32 v10, v3, 16, 1
    dd 0xd610000b, 0x02052102    ; 01900: v_bfe_u32 v11, v2, 16, 1
    dd 0xd6550003, 0x03fe1503, 0x00007fff    ; 01908: v_add3_u32 v3, v3, v10, 0x7fff
    dd 0xd6550002, 0x03fe1702, 0x00007fff    ; 01914: v_add3_u32 v2, v2, v11, 0x7fff
    dd 0x361406ff, 0xffff0000    ; 01920: v_and_b32_e32 v10, 0xffff0000, v3
    dd 0x361604ff, 0xffff0000    ; 01928: v_and_b32_e32 v11, 0xffff0000, v2
    dd 0xd62a0601, 0x042a1701    ; 01930: v_max3_num_f32 v1, v1, |v11|, |v10|
    dd 0xd673000a, 0x02812101    ; 01938: v_permlane_xor_b32 v10, v1, 16, 32
    dd 0xd62a0001, 0x03fe1501, 0x38d1b717    ; 01940: v_max3_num_f32 v1, v1, v10, 0x38d1b717
    dd 0x4a1402ff, 0xfc1fffff    ; 0194c: v_add_nc_u32_e32 v10, 0xfc1fffff, v1
    dd 0xd44c0000, 0x020202ff, 0x7f800000    ; 01954: v_cmp_gt_u32_e64 s0, 0x7f800000, v1
    dd 0x32021497    ; 01960: v_lshrrev_b32_e32 v1, 23, v10
    dd 0xd5010001, 0x000202ff, 0x000000fe    ; 01964: v_cndmask_b32_e64 v1, 0xfe, v1, s0
    dd 0x30140297    ; 01970: v_lshlrev_b32_e32 v10, 23, v1
    dd 0xd44d0000, 0x020202ff, 0x000000fe    ; 01974: v_cmp_ne_u32_e64 s0, 0xfe, v1
    dd 0x4c1414ff, 0x7f000000    ; 01980: v_sub_nc_u32_e32 v10, 0x7f000000, v10
    dd 0xd501000a, 0x000214ff, 0x00400000    ; 01988: v_cndmask_b32_e64 v10, 0x400000, v10, s0
    dd 0xcc3d080b, 0x8a021522    ; 01994: v_fma_mix_f32_bf16 v11, v34, v10, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d080e, 0x8a021526    ; 0199c: v_fma_mix_f32_bf16 v14, v38, v10, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d080f, 0x8a021512    ; 019a4: v_fma_mix_f32_bf16 v15, v18, v10, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d080d, 0x8a02150d    ; 019ac: v_fma_mix_f32_bf16 v13, v13, v10, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0808, 0x8a021508    ; 019b4: v_fma_mix_f32_bf16 v8, v8, v10, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0806, 0x8a021506    ; 019bc: v_fma_mix_f32_bf16 v6, v6, v10, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0804, 0x8a021504    ; 019c4: v_fma_mix_f32_bf16 v4, v4, v10, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0802, 0x8a021502    ; 019cc: v_fma_mix_f32_bf16 v2, v2, v10, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0810, 0x8a021523    ; 019d4: v_fma_mix_f32_bf16 v16, v35, v10, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0811, 0x8a021517    ; 019dc: v_fma_mix_f32_bf16 v17, v23, v10, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0812, 0x8a021513    ; 019e4: v_fma_mix_f32_bf16 v18, v19, v10, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d080c, 0x8a02150c    ; 019ec: v_fma_mix_f32_bf16 v12, v12, v10, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0809, 0x8a021509    ; 019f4: v_fma_mix_f32_bf16 v9, v9, v10, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0807, 0x8a021507    ; 019fc: v_fma_mix_f32_bf16 v7, v7, v10, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0805, 0x8a021505    ; 01a04: v_fma_mix_f32_bf16 v5, v5, v10, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xcc3d0803, 0x8a021503    ; 01a0c: v_fma_mix_f32_bf16 v3, v3, v10, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xd631000a, 0x03fc030b, 0x43e00000    ; 01a14: v_med3_num_f32 v10, v11, s1, 0x43e00000
    dd 0xd631000b, 0x03fc030e, 0x43e00000    ; 01a20: v_med3_num_f32 v11, v14, s1, 0x43e00000
    dd 0xd631000e, 0x03fc030f, 0x43e00000    ; 01a2c: v_med3_num_f32 v14, v15, s1, 0x43e00000
    dd 0xd631000d, 0x03fc030d, 0x43e00000    ; 01a38: v_med3_num_f32 v13, v13, s1, 0x43e00000
    dd 0xd6310008, 0x03fc0308, 0x43e00000    ; 01a44: v_med3_num_f32 v8, v8, s1, 0x43e00000
    dd 0xd6310006, 0x03fc0306, 0x43e00000    ; 01a50: v_med3_num_f32 v6, v6, s1, 0x43e00000
    dd 0xd6310004, 0x03fc0304, 0x43e00000    ; 01a5c: v_med3_num_f32 v4, v4, s1, 0x43e00000
    dd 0xd6310002, 0x03fc0302, 0x43e00000    ; 01a68: v_med3_num_f32 v2, v2, s1, 0x43e00000
    dd 0xd631000f, 0x03fc0310, 0x43e00000    ; 01a74: v_med3_num_f32 v15, v16, s1, 0x43e00000
    dd 0xd6310010, 0x03fc0311, 0x43e00000    ; 01a80: v_med3_num_f32 v16, v17, s1, 0x43e00000
    dd 0xd6310011, 0x03fc0312, 0x43e00000    ; 01a8c: v_med3_num_f32 v17, v18, s1, 0x43e00000
    dd 0xd631000c, 0x03fc030c, 0x43e00000    ; 01a98: v_med3_num_f32 v12, v12, s1, 0x43e00000
    dd 0xd6310009, 0x03fc0309, 0x43e00000    ; 01aa4: v_med3_num_f32 v9, v9, s1, 0x43e00000
    dd 0xd6310007, 0x03fc0307, 0x43e00000    ; 01ab0: v_med3_num_f32 v7, v7, s1, 0x43e00000
    dd 0xd6310005, 0x03fc0305, 0x43e00000    ; 01abc: v_med3_num_f32 v5, v5, s1, 0x43e00000
    dd 0xd6310003, 0x03fc0303, 0x43e00000    ; 01ac8: v_med3_num_f32 v3, v3, s1, 0x43e00000
    dd 0xd7690058, 0x0202170a    ; 01ad4: v_cvt_pk_fp8_f32 v88.l, v10, v11
    dd 0xd7694058, 0x02021b0e    ; 01adc: v_cvt_pk_fp8_f32 v88.h, v14, v13 op_sel:[0,0,1]
    dd 0xd7690059, 0x02020d08    ; 01ae4: v_cvt_pk_fp8_f32 v89.l, v8, v6
    dd 0xd7694059, 0x02020504    ; 01aec: v_cvt_pk_fp8_f32 v89.h, v4, v2 op_sel:[0,0,1]
    dd 0xd769001e, 0x0202210f    ; 01af4: v_cvt_pk_fp8_f32 v30.l, v15, v16
    dd 0xd769401e, 0x02021911    ; 01afc: v_cvt_pk_fp8_f32 v30.h, v17, v12 op_sel:[0,0,1]
    dd 0xd769001f, 0x02020f09    ; 01b04: v_cvt_pk_fp8_f32 v31.l, v9, v7
    dd 0xd769401f, 0x02020705    ; 01b0c: v_cvt_pk_fp8_f32 v31.h, v5, v3 op_sel:[0,0,1]
    dd 0xbf880f9f    ; 01b14: s_wait_alu depctr_va_vdst(0)
    dd 0xd9384240, 0x001e5855    ; 01b18: ds_store_2addr_b64 v85, v[88:89], v[30:31] offset0:64 offset1:66
    dd 0x8b7e6a7e    ; 01b20: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xd8782800, 0x00000154    ; 01b24: ds_store_b8 v84, v1 offset:10240
    dd 0x8c7e407e    ; 01b2c: s_or_b32 exec_lo, exec_lo, s64
    dd 0xbfc60000    ; 01b30: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01b34: s_barrier_signal -1
    dd 0x8101c038    ; 01b38: s_add_co_i32 s1, s56, 64
    dd 0xbe830080    ; 01b3c: s_mov_b32 s3, 0
    dd 0xbe8400c1    ; 01b40: s_mov_b32 s4, -1
    dd 0xbf068048    ; 01b44: s_cmp_eq_u32 s72, 0
    dd 0x98004801    ; 01b48: s_cselect_b32 s0, s1, s72
    dd 0x85028501    ; 01b4c: s_lshr_b32 s2, s1, 5
    dd 0xbf068049    ; 01b50: s_cmp_eq_u32 s73, 0
    dd 0x98024902    ; 01b54: s_cselect_b32 s2, s2, s73
    dd 0x8105c13c    ; 01b58: s_add_co_i32 s5, s60, -1
    dd 0xbf06053b    ; 01b5c: s_cmp_eq_u32 s59, s5
    dd 0x980580c1    ; 01b60: s_cselect_b32 s5, -1, 0
    dd 0xbf94ffff    ; 01b64: s_barrier_wait 0xffff
    dd 0xbf090100    ; 01b68: s_cmp_ge_u32 s0, s1
    dd 0x980180c1    ; 01b6c: s_cselect_b32 s1, -1, 0
    dd 0x8b6a3f7e    ; 01b70: s_and_b32 vcc_lo, exec_lo, s63
    dd 0x8b010105    ; 01b74: s_and_b32 s1, s5, s1
    dd 0xbfa3001c    ; 01b78: s_cbranch_vccz 28
    dd 0x8b033d7e    ; 01b7c: s_and_b32 s3, exec_lo, s61
    dd 0xbfa1001d    ; 01b80: s_cbranch_scc0 29
    dd 0xbf88ff83    ; 01b84: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32020081    ; 01b88: v_lshrrev_b32_e32 v1, 1, v0
    dd 0xbe83007e    ; 01b8c: s_mov_b32 s3, exec_lo
    dd 0x7d980239    ; 01b90: v_cmpx_gt_u32_e32 s57, v1
    dd 0xbfa5003e    ; 01b94: s_cbranch_execz 62
    dd 0x7e000000    ; 01b98: v_nop
    dd 0xca220080, 0x07020084    ; 01b9c: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v2, 4, v0
    dd 0x4a060232    ; 01ba4: v_add_nc_u32_e32 v3, s50, v1
    dd 0xbebb0080    ; 01ba8: s_mov_b32 s59, 0
    dd 0x360c0490    ; 01bac: v_and_b32_e32 v6, 16, v2
    dd 0xd6fa0002, 0x00d20600    ; 01bb0: v_mad_nc_u64_u32 v[2:3], s0, v3, s[52:53]
    dd 0xd60b0001, 0x04196101    ; 01bb8: v_mad_u32_u24 v1, v1, 48, v6
    dd 0x5010043a    ; 01bc0: v_add_nc_u64_e32 v[8:9], s[58:59], v[2:3]
    dd 0xbf880f9f    ; 01bc4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2200, 0x02000001    ; 01bc8: ds_load_b128 v[2:5], v1 offset:8704
    dd 0x500c0d08    ; 01bd0: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 01bd4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01bd8: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x00000006    ; 01bdc: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfa00029    ; 01be8: s_branch 41
    dd 0x8b6a047e    ; 01bec: s_and_b32 vcc_lo, exec_lo, s4
    dd 0xbfa4002e    ; 01bf0: s_cbranch_vccnz 46
    dd 0xbfa00084    ; 01bf4: s_branch 132
    dd 0x7c98a639    ; 01bf8: v_cmp_gt_u32_e32 vcc_lo, s57, v83
    dd 0xbf078231    ; 01bfc: s_cmp_lg_u32 s49, 2
    dd 0xbfa20012    ; 01c00: s_cbranch_scc1 18
    dd 0xbe83206a    ; 01c04: s_and_saveexec_b32 s3, vcc_lo
    dd 0xbfa50021    ; 01c08: s_cbranch_execz 33
    dd 0xbf88ff83    ; 01c0c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3802a632    ; 01c10: v_or_b32_e32 v1, s50, v83
    dd 0xbf880f9f    ; 01c14: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e82800, 0x04000053    ; 01c18: ds_load_u8 v4, v83 offset:10240
    dd 0xbebf0080    ; 01c20: s_mov_b32 s63, 0
    dd 0x7e000000    ; 01c24: v_nop
    dd 0xd6fa0002, 0x00da0202    ; 01c28: v_mad_nc_u64_u32 v[2:3], s2, v1, s[54:55]
    dd 0x5004043e    ; 01c30: v_add_nc_u64_e32 v[2:3], s[62:63], v[2:3]
    dd 0xbfc60000    ; 01c34: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01c38: s_wait_alu depctr_va_vdst(0)
    dd 0xee06007c, 0x02000000, 0x00000002    ; 01c3c: global_store_b8 v[2:3], v4, off
    dd 0xbfa00011    ; 01c48: s_branch 17
    dd 0x8b046a01    ; 01c4c: s_and_b32 s4, s1, vcc_lo
    dd 0xbe832004    ; 01c50: s_and_saveexec_b32 s3, s4
    dd 0xbfa5000e    ; 01c54: s_cbranch_execz 14
    dd 0xbf88ff83    ; 01c58: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000000    ; 01c5c: v_nop
    dd 0x7e000000    ; 01c60: v_nop
    dd 0x3804a632    ; 01c64: v_or_b32_e32 v2, s50, v83
    dd 0x7e0238ff, 0x00007f7f    ; 01c68: v_mov_b16_e32 v1.l, 0x7f7f
    dd 0xbebd0080    ; 01c70: s_mov_b32 s61, 0
    dd 0xd6fa0002, 0x00da0402    ; 01c74: v_mad_nc_u64_u32 v[2:3], s2, v2, s[54:55]
    dd 0x5004043c    ; 01c7c: v_add_nc_u64_e32 v[2:3], s[60:61], v[2:3]
    dd 0xbf880f9f    ; 01c80: s_wait_alu depctr_va_vdst(0)
    dd 0xee06407c, 0x00800000, 0x00000002    ; 01c84: global_store_b16 v[2:3], v1, off
    dd 0xbfc50000    ; 01c90: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 01c94: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbf88ff83    ; 01c98: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32020082    ; 01c9c: v_lshrrev_b32_e32 v1, 2, v0
    dd 0x7c980239    ; 01ca0: v_cmp_gt_u32_e32 vcc_lo, s57, v1
    dd 0x8b036a01    ; 01ca4: s_and_b32 s3, s1, vcc_lo
    dd 0xbfa00057    ; 01ca8: s_branch 87
    dd 0x8b6a337e    ; 01cac: s_and_b32 vcc_lo, exec_lo, s51
    dd 0xbfa30017    ; 01cb0: s_cbranch_vccz 23
    dd 0xbf078231    ; 01cb4: s_cmp_lg_u32 s49, 2
    dd 0xbfa10018    ; 01cb8: s_cbranch_scc0 24
    dd 0xbe850080    ; 01cbc: s_mov_b32 s5, 0
    dd 0x8b6a017e    ; 01cc0: s_and_b32 vcc_lo, exec_lo, s1
    dd 0xbe840080    ; 01cc4: s_mov_b32 s4, 0
    dd 0xbfa30016    ; 01cc8: s_cbranch_vccz 22
    dd 0xbf88ff83    ; 01ccc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000000    ; 01cd0: v_nop
    dd 0x7e000000    ; 01cd4: v_nop
    dd 0x7e000000    ; 01cd8: v_nop
    dd 0x3804a632    ; 01cdc: v_or_b32_e32 v2, s50, v83
    dd 0xbebd0080    ; 01ce0: s_mov_b32 s61, 0
    dd 0x7e0238ff, 0x00007f7f    ; 01ce4: v_mov_b16_e32 v1.l, 0x7f7f
    dd 0xbe8400c1    ; 01cec: s_mov_b32 s4, -1
    dd 0xd6fa0002, 0x00da0402    ; 01cf0: v_mad_nc_u64_u32 v[2:3], s2, v2, s[54:55]
    dd 0x5004043c    ; 01cf8: v_add_nc_u64_e32 v[2:3], s[60:61], v[2:3]
    dd 0xbf880f9f    ; 01cfc: s_wait_alu depctr_va_vdst(0)
    dd 0xee06407c, 0x00800000, 0x00000002    ; 01d00: global_store_b16 v[2:3], v1, off
    dd 0xbfa00005    ; 01d0c: s_branch 5
    dd 0xbe8200c1    ; 01d10: s_mov_b32 s2, -1
    dd 0xbe840080    ; 01d14: s_mov_b32 s4, 0
    dd 0xbfa00016    ; 01d18: s_branch 22
    dd 0xbe8500c1    ; 01d1c: s_mov_b32 s5, -1
    dd 0xbe840080    ; 01d20: s_mov_b32 s4, 0
    dd 0x8b6a057e    ; 01d24: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbfa30011    ; 01d28: s_cbranch_vccz 17
    dd 0xbebf0080    ; 01d2c: s_mov_b32 s63, 0
    dd 0xbf88ff83    ; 01d30: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3802a632    ; 01d34: v_or_b32_e32 v1, s50, v83
    dd 0xbf880f9f    ; 01d38: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e82800, 0x04000053    ; 01d3c: ds_load_u8 v4, v83 offset:10240
    dd 0xbe8400c1    ; 01d44: s_mov_b32 s4, -1
    dd 0x7e000000    ; 01d48: v_nop
    dd 0x7e000000    ; 01d4c: v_nop
    dd 0xd6fa0002, 0x00da0202    ; 01d50: v_mad_nc_u64_u32 v[2:3], s2, v1, s[54:55]
    dd 0x5004043e    ; 01d58: v_add_nc_u64_e32 v[2:3], s[62:63], v[2:3]
    dd 0xbfc60000    ; 01d5c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01d60: s_wait_alu depctr_va_vdst(0)
    dd 0xee06007c, 0x02000000, 0x00000002    ; 01d64: global_store_b8 v[2:3], v4, off
    dd 0xbe820080    ; 01d70: s_mov_b32 s2, 0
    dd 0x8b6a027e    ; 01d74: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa3001b    ; 01d78: s_cbranch_vccz 27
    dd 0xbf88ff83    ; 01d7c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000000    ; 01d80: v_nop
    dd 0x7e000000    ; 01d84: v_nop
    dd 0x7e000000    ; 01d88: v_nop
    dd 0xcf551081, 0x00000084, 0x02000001    ; 01d8c: v_dual_lshrrev_b32 v1, 1, v0 :: v_dual_lshlrev_b32 v2, 4, v0
    dd 0x7e0e0280    ; 01d98: v_mov_b32_e32 v7, 0
    dd 0xbebb0080    ; 01d9c: s_mov_b32 s59, 0
    dd 0xbe8400c1    ; 01da0: s_mov_b32 s4, -1
    dd 0xcf412032, 0x00010090, 0x06400203    ; 01da4: v_dual_add_nc_u32 v3, s50, v1 :: v_dual_bitop2_b32 v6, 16, v2 bitop3:0x40
    dd 0xd6fa0008, 0x00d20600    ; 01db0: v_mad_nc_u64_u32 v[8:9], s0, v3, s[52:53]
    dd 0xd60b0001, 0x04196101    ; 01db8: v_mad_u32_u24 v1, v1, 48, v6
    dd 0xbf880f9f    ; 01dc0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2200, 0x02000001    ; 01dc4: ds_load_b128 v[2:5], v1 offset:8704
    dd 0x5010103a    ; 01dcc: v_add_nc_u64_e32 v[8:9], s[58:59], v[8:9]
    dd 0x500c0d08    ; 01dd0: v_add_nc_u64_e32 v[6:7], v[8:9], v[6:7]
    dd 0xbfc60000    ; 01dd4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01dd8: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x00000006    ; 01ddc: global_store_b128 v[6:7], v[2:5], off
    dd 0x8b027e04    ; 01de8: s_and_b32 s2, s4, exec_lo
    dd 0xbfa10006    ; 01dec: s_cbranch_scc0 6
    dd 0x8b6a017e    ; 01df0: s_and_b32 vcc_lo, exec_lo, s1
    dd 0xbfa30004    ; 01df4: s_cbranch_vccz 4
    dd 0xbf88ff83    ; 01df8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32020082    ; 01dfc: v_lshrrev_b32_e32 v1, 2, v0
    dd 0x8c037e03    ; 01e00: s_or_b32 s3, s3, exec_lo
    dd 0xbfa00000    ; 01e04: s_branch 0
    dd 0xbe812003    ; 01e08: s_and_saveexec_b32 s1, s3
    dd 0xbfa50016    ; 01e0c: s_cbranch_execz 22
    dd 0xbf88ff83    ; 01e10: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000000    ; 01e14: v_nop
    dd 0x7e000000    ; 01e18: v_nop
    dd 0x7e000000    ; 01e1c: v_nop
    dd 0xcf411032, 0x00010084, 0x00000002    ; 01e20: v_dual_add_nc_u32 v2, s50, v1 :: v_dual_lshlrev_b32 v0, 4, v0
    dd 0x7e020280    ; 01e2c: v_mov_b32_e32 v1, 0
    dd 0xbeb90080    ; 01e30: s_mov_b32 s57, 0
    dd 0xd6fa0004, 0x00d20400    ; 01e34: v_mad_nc_u64_u32 v[4:5], s0, v2, s[52:53]
    dd 0xcf212101, 0x000000b0, 0x00400002    ; 01e3c: v_dual_mov_b32 v2, v1 :: v_dual_bitop2_b32 v0, 48, v0 bitop3:0x40
    dd 0x7e060301    ; 01e48: v_mov_b32_e32 v3, v1
    dd 0x50080838    ; 01e4c: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0x50080104    ; 01e50: v_add_nc_u64_e32 v[4:5], v[4:5], v[0:1]
    dd 0x7e000301    ; 01e54: v_mov_b32_e32 v0, v1
    dd 0xbf880f9f    ; 01e58: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x00000004    ; 01e5c: global_store_b128 v[4:5], v[0:3], off
    dd 0xbfb60003    ; 01e68: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01e6c: s_endpgm
