; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; MXFP8 GEMM 128 x 160 with the push epilogue, non-temporal stores.
; LDS 311616 B, kernarg 216 B, code 19644 B.
bits 64

    db 0x40, 0xc1, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0xd8, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xa0, 0x09, 0x00, 0x00
    db 0x20, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xbf850003    ; 0001c: s_clause 0x3
    dd 0xf4108900, 0xf8000000    ; 00020: s_load_b512 s[36:51], s[0:1], 0x0 nv
    dd 0xf4108d00, 0xf8000040    ; 00028: s_load_b512 s[52:67], s[0:1], 0x40 nv
    dd 0xf4108100, 0xf8000080    ; 00030: s_load_b512 s[4:19], s[0:1], 0x80 nv
    dd 0xf4102500, 0xf80000d0    ; 00038: s_load_b64 s[20:21], s[0:1], 0xd0 nv
    dd 0xbfc50000    ; 00040: s_wait_xcnt 0x0
    dd 0xf4104000, 0xf80000c0    ; 00044: s_load_b128 s[0:3], s[0:1], 0xc0 nv
    dd 0xbfc70000    ; 0004c: s_wait_kmcnt 0x0
    dd 0xbf04812e    ; 00050: s_cmp_lt_i32 s46, 1
    dd 0x980080c1    ; 00054: s_cselect_b32 s0, -1, 0
    dd 0x8101c332    ; 00058: s_add_co_i32 s1, s50, -3
    dd 0xbf0ac201    ; 0005c: s_cmp_lt_u32 s1, -2
    dd 0x980180c1    ; 00060: s_cselect_b32 s1, -1, 0
    dd 0x8c000100    ; 00064: s_or_b32 s0, s0, s1
    dd 0xbf02813e    ; 00068: s_cmp_gt_i32 s62, 1
    dd 0x980180c1    ; 0006c: s_cselect_b32 s1, -1, 0
    dd 0x8102ff30, 0xfffff7ff    ; 00070: s_add_co_i32 s2, s48, 0xfffff7ff
    dd 0x8c000001    ; 00078: s_or_b32 s0, s1, s0
    dd 0xbf0aff02, 0xfffffbff    ; 0007c: s_cmp_lt_u32 s2, 0xfffffbff
    dd 0x9681ff2f, 0xcccccccd    ; 00084: s_mul_hi_u32 s1, s47, 0xcccccccd
    dd 0x980280c1    ; 0008c: s_cselect_b32 s2, -1, 0
    dd 0x85018801    ; 00090: s_lshr_b32 s1, s1, 8
    dd 0x8b03ff30, 0x000000ff    ; 00094: s_and_b32 s3, s48, 0xff
    dd 0xb8010140    ; 0009c: s_mulk_i32 s1, 0x140
    dd 0x8c000200    ; 000a0: s_or_b32 s0, s0, s2
    dd 0x8181012f    ; 000a4: s_sub_co_i32 s1, s47, s1
    dd 0xb882199c    ; 000a8: s_getreg_b32 s2, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x8c010301    ; 000ac: s_or_b32 s1, s1, s3
    dd 0x980180c1    ; 000b0: s_cselect_b32 s1, -1, 0
    dd 0x8c000100    ; 000b4: s_or_b32 s0, s0, s1
    dd 0xbf068002    ; 000b8: s_cmp_eq_u32 s2, 0
    dd 0x980180c1    ; 000bc: s_cselect_b32 s1, -1, 0
    dd 0x9302ff72, 0x0004000c    ; 000c0: s_bfe_u32 s2, ttmp6, 0x4000c
    dd 0xbf078702    ; 000c8: s_cmp_lg_u32 s2, 7
    dd 0x980280c1    ; 000cc: s_cselect_b32 s2, -1, 0
    dd 0x8c010102    ; 000d0: s_or_b32 s1, s2, s1
    dd 0x8c000001    ; 000d4: s_or_b32 s0, s1, s0
    dd 0xbf02ff2e, 0x00000400    ; 000d8: s_cmp_gt_i32 s46, 0x400
    dd 0x980180c1    ; 000e0: s_cselect_b32 s1, -1, 0
    dd 0x8c000100    ; 000e4: s_or_b32 s0, s0, s1
    dd 0xbf07ff2f, 0x00001400    ; 000e8: s_cmp_lg_u32 s47, 0x1400
    dd 0x980180c1    ; 000f0: s_cselect_b32 s1, -1, 0
    dd 0x8c000001    ; 000f4: s_or_b32 s0, s1, s0
    dd 0xbf07ff30, 0x00000800    ; 000f8: s_cmp_lg_u32 s48, 0x800
    dd 0x980180c1    ; 00100: s_cselect_b32 s1, -1, 0
    dd 0x8c000100    ; 00104: s_or_b32 s0, s0, s1
    dd 0xbf078132    ; 00108: s_cmp_lg_u32 s50, 1
    dd 0x980180c1    ; 0010c: s_cselect_b32 s1, -1, 0
    dd 0x8c000100    ; 00110: s_or_b32 s0, s0, s1
    dd 0xbf078140    ; 00114: s_cmp_lg_u32 s64, 1
    dd 0x980180c1    ; 00118: s_cselect_b32 s1, -1, 0
    dd 0x8c000100    ; 0011c: s_or_b32 s0, s0, s1
    dd 0xbf07840e    ; 00120: s_cmp_lg_u32 s14, 4
    dd 0x980180c1    ; 00124: s_cselect_b32 s1, -1, 0
    dd 0x8c000100    ; 00128: s_or_b32 s0, s0, s1
    dd 0xbf07ff0f, 0x00001400    ; 0012c: s_cmp_lg_u32 s15, 0x1400
    dd 0x980180c1    ; 00134: s_cselect_b32 s1, -1, 0
    dd 0x8c000100    ; 00138: s_or_b32 s0, s0, s1
    dd 0x8b6a007e    ; 0013c: s_and_b32 vcc_lo, exec_lo, s0
    dd 0xbfa412dd    ; 00140: s_cbranch_vccnz 4829
    dd 0xbf068080    ; 00144: s_cmp_eq_u32 0, 0
    dd 0x7e640500    ; 00148: v_readfirstlane_b32 s50, v0
    dd 0xbe804fc1    ; 0014c: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 00150: s_barrier_wait 0xffff
    dd 0x98008081    ; 00154: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 00158: s_cmp_lg_u32 s0, 1
    dd 0xbfa20001    ; 0015c: s_cbranch_scc1 1
    dd 0xbe804ec3    ; 00160: s_barrier_signal -3
    dd 0x84038175    ; 00164: s_lshl_b32 s3, ttmp9, 1
    dd 0x9301ff72, 0x00020002    ; 00168: s_bfe_u32 s1, ttmp6, 0x20002
    dd 0x8b028372    ; 00170: s_and_b32 s2, ttmp6, 3
    dd 0x8b039e03    ; 00174: s_and_b32 s3, s3, 30
    dd 0x840f8575    ; 00178: s_lshl_b32 s15, ttmp9, 5
    dd 0x840e8702    ; 0017c: s_lshl_b32 s14, s2, 7
    dd 0x81100103    ; 00180: s_add_co_i32 s16, s3, s1
    dd 0x8b01ff0f, 0xfffffe00    ; 00184: s_and_b32 s1, s15, 0xfffffe00
    dd 0x8b038c72    ; 0018c: s_and_b32 s3, ttmp6, 12
    dd 0x85008532    ; 00190: s_lshr_b32 s0, s50, 5
    dd 0x8c220e01    ; 00194: s_or_b32 s34, s1, s14
    dd 0x8401038f    ; 00198: s_lshl_b32 s1, 15, s3
    dd 0xbf07803f    ; 0019c: s_cmp_lg_u32 s63, 0
    dd 0xbf94fffd    ; 001a0: s_barrier_wait 0xfffd
    dd 0x9815ff3f, 0x00000800    ; 001a4: s_cselect_b32 s21, s63, 0x800
    dd 0x8a83222e    ; 001ac: s_max_u32 s3, s46, s34
    dd 0xbf068000    ; 001b0: s_cmp_eq_u32 s0, 0
    dd 0x982f80c1    ; 001b4: s_cselect_b32 s47, -1, 0
    dd 0xbf08222e    ; 001b8: s_cmp_gt_u32 s46, s34
    dd 0x980f80c1    ; 001bc: s_cselect_b32 s15, -1, 0
    dd 0x8b0e0f2f    ; 001c0: s_and_b32 s14, s47, s15
    dd 0x8b0e7e0e    ; 001c4: s_and_b32 s14, s14, exec_lo
    dd 0x98118081    ; 001c8: s_cselect_b32 s17, 1, 0
    dd 0x960eff10, 0x000000a0    ; 001cc: s_mul_i32 s14, s16, 0xa0
    dd 0xbf078111    ; 001d4: s_cmp_lg_u32 s17, 1
    dd 0xbe9000c1    ; 001d8: s_mov_b32 s16, -1
    dd 0xbfa1001b    ; 001dc: s_cbranch_scc0 27
    dd 0xbf078200    ; 001e0: s_cmp_lg_u32 s0, 2
    dd 0xbfa20018    ; 001e4: s_cbranch_scc1 24
    dd 0x841e810e    ; 001e8: s_lshl_b32 s30, s14, 1
    dd 0xbe9f0080    ; 001ec: s_mov_b32 s31, 0
    dd 0xbe9900ff, 0x00400000    ; 001f0: s_mov_b32 s25, 0x400000
    dd 0xa9922a1e    ; 001f8: s_add_nc_u64 s[18:19], s[30:31], s[42:43]
    dd 0xbe900081    ; 001fc: s_mov_b32 s16, 1
    dd 0x8b13ff13, 0x01ffffff    ; 00200: s_and_b32 s19, s19, 0x1ffffff
    dd 0xbe9100ff, 0x0004c000    ; 00208: s_mov_b32 s17, 0x4c000
    dd 0xbe93129f    ; 00210: s_bitset1_b32 s19, 31
    dd 0x8c18ff01, 0x00200000    ; 00214: s_or_b32 s24, s1, 0x200000
    dd 0xbe9e00ff, 0x00010000    ; 0021c: s_mov_b32 s30, 0x10000
    dd 0xbe9d00c0    ; 00224: s_mov_b32 s29, 64
    dd 0xbe9c0085    ; 00228: s_mov_b32 s28, 5
    dd 0xbe9a00ff, 0x00050000    ; 0022c: s_mov_b32 s26, 0x50000
    dd 0xbe9b0019    ; 00234: s_mov_b32 s27, s25
    dd 0xd0710001, 0x7c000000, 0x7c7c1810    ; 00238: tensor_load_to_lds s[16:19], s[24:31]
    dd 0x7e000000    ; 00244: v_nop
    dd 0xbe900080    ; 00248: s_mov_b32 s16, 0
    dd 0x84020291    ; 0024c: s_lshl_b32 s2, 17, s2
    dd 0x81a12203    ; 00250: s_sub_co_i32 s33, s3, s34
    dd 0x8b037e10    ; 00254: s_and_b32 s3, s16, exec_lo
    dd 0x98038081    ; 00258: s_cselect_b32 s3, 1, 0
    dd 0xbf078103    ; 0025c: s_cmp_lg_u32 s3, 1
    dd 0xbfa2001c    ; 00260: s_cbranch_scc1 28
    dd 0xbea30080    ; 00264: s_mov_b32 s35, 0
    dd 0x85168515    ; 00268: s_lshr_b32 s22, s21, 5
    dd 0xbe970023    ; 0026c: s_mov_b32 s23, s35
    dd 0xbe9900ff, 0x00400000    ; 00270: s_mov_b32 s25, 0x400000
    dd 0xaa922216    ; 00278: s_mul_u64 s[18:19], s[22:23], s[34:35]
    dd 0xbe9100ff, 0x0004a000    ; 0027c: s_mov_b32 s17, 0x4a000
    dd 0xa9922612    ; 00284: s_add_nc_u64 s[18:19], s[18:19], s[38:39]
    dd 0xbe900081    ; 00288: s_mov_b32 s16, 1
    dd 0x8b03ff13, 0x01ffffff    ; 0028c: s_and_b32 s3, s19, 0x1ffffff
    dd 0x8c18ff02, 0x00200000    ; 00294: s_or_b32 s24, s2, 0x200000
    dd 0x841a9021    ; 0029c: s_lshl_b32 s26, s33, 16
    dd 0xbe9e00ff, 0x00010000    ; 002a0: s_mov_b32 s30, 0x10000
    dd 0xb01c0080    ; 002a8: s_movk_i32 s28, 0x80
    dd 0x8c13ff03, 0x80000000    ; 002ac: s_or_b32 s19, s3, 0x80000000
    dd 0xbe9b0019    ; 002b4: s_mov_b32 s27, s25
    dd 0xbe9d0016    ; 002b8: s_mov_b32 s29, s22
    dd 0xbe9f0023    ; 002bc: s_mov_b32 s31, s35
    dd 0xbfcb000a    ; 002c0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1810    ; 002c4: tensor_load_to_lds s[16:19], s[24:31]
    dd 0x7e000000    ; 002d0: v_nop
    dd 0x8b348100    ; 002d4: s_and_b32 s52, s0, 1
    dd 0xbe970080    ; 002d8: s_mov_b32 s23, 0
    dd 0x84338634    ; 002dc: s_lshl_b32 s51, s52, 6
    dd 0x96038534    ; 002e0: s_mul_i32 s3, s52, 5
    dd 0x8512840e    ; 002e4: s_lshr_b32 s18, s14, 4
    dd 0x8c163322    ; 002e8: s_or_b32 s22, s34, s51
    dd 0xbe900015    ; 002ec: s_mov_b32 s16, s21
    dd 0xbe910017    ; 002f0: s_mov_b32 s17, s23
    dd 0x81120312    ; 002f4: s_add_co_i32 s18, s18, s3
    dd 0xaaa61610    ; 002f8: s_mul_u64 s[38:39], s[16:17], s[22:23]
    dd 0x84168f12    ; 002fc: s_lshl_b32 s22, s18, 15
    dd 0xbf08bf32    ; 00300: s_cmp_gt_u32 s50, 63
    dd 0xbe800081    ; 00304: s_mov_b32 s0, 1
    dd 0x982380c1    ; 00308: s_cselect_b32 s35, -1, 0
    dd 0x8c18ff01, 0x00200000    ; 0030c: s_or_b32 s24, s1, 0x200000
    dd 0xbf083321    ; 00314: s_cmp_gt_u32 s33, s51
    dd 0xbe9c0085    ; 00318: s_mov_b32 s28, 5
    dd 0x983080c1    ; 0031c: s_cselect_b32 s48, -1, 0
    dd 0x81833321    ; 00320: s_sub_co_i32 s3, s33, s51
    dd 0xa9ac2816    ; 00324: s_add_nc_u64 s[44:45], s[22:23], s[40:41]
    dd 0x9601ff34, 0x00005000    ; 00328: s_mul_i32 s1, s52, 0x5000
    dd 0xb8344400    ; 00330: s_mulk_i32 s52, 0x4400
    dd 0x8c10ff02, 0x07700000    ; 00334: s_or_b32 s16, s2, 0x7700000
    dd 0x84129003    ; 0033c: s_lshl_b32 s18, s3, 16
    dd 0xbe9600ff, 0x00010000    ; 00340: s_mov_b32 s22, 0x10000
    dd 0xbe9400c0    ; 00348: s_mov_b32 s20, 64
    dd 0xbe9100ff, 0x01000000    ; 0034c: s_mov_b32 s17, 0x1000000
    dd 0x8b6a237e    ; 00354: s_and_b32 vcc_lo, exec_lo, s35
    dd 0xbe8200c1    ; 00358: s_mov_b32 s2, -1
    dd 0xbfa30012    ; 0035c: s_cbranch_vccz 18
    dd 0x8b03ff2d, 0x01ffffff    ; 00360: s_and_b32 s3, s45, 0x1ffffff
    dd 0xbe990488    ; 00368: s_brev_b32 s25, 8
    dd 0xbe82002c    ; 0036c: s_mov_b32 s2, s44
    dd 0xbe83129f    ; 00370: s_bitset1_b32 s3, 31
    dd 0xbe9d00ff, 0x00008000    ; 00374: s_mov_b32 s29, 0x8000
    dd 0xbe9a00ff, 0x00050000    ; 0037c: s_mov_b32 s26, 0x50000
    dd 0xbe9b0019    ; 00384: s_mov_b32 s27, s25
    dd 0xbe9e0016    ; 00388: s_mov_b32 s30, s22
    dd 0xbe9f0017    ; 0038c: s_mov_b32 s31, s23
    dd 0xbfcb000a    ; 00390: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1800    ; 00394: tensor_load_to_lds s[0:3], s[24:31]
    dd 0x7e000000    ; 003a0: v_nop
    dd 0xbe820017    ; 003a4: s_mov_b32 s2, s23
    dd 0x8c29ff34, 0x00028000    ; 003a8: s_or_b32 s41, s52, 0x28000
    dd 0x8b007e02    ; 003b0: s_and_b32 s0, s2, exec_lo
    dd 0x98008081    ; 003b4: s_cselect_b32 s0, 1, 0
    dd 0xa9822426    ; 003b8: s_add_nc_u64 s[2:3], s[38:39], s[36:37]
    dd 0xbf078100    ; 003bc: s_cmp_lg_u32 s0, 1
    dd 0xbe930011    ; 003c0: s_mov_b32 s19, s17
    dd 0xbfa2000f    ; 003c4: s_cbranch_scc1 15
    dd 0x8b007e30    ; 003c8: s_and_b32 s0, s48, exec_lo
    dd 0x98008081    ; 003cc: s_cselect_b32 s0, 1, 0
    dd 0xbea80081    ; 003d0: s_mov_b32 s40, 1
    dd 0xbf078100    ; 003d4: s_cmp_lg_u32 s0, 1
    dd 0xbfa2000a    ; 003d8: s_cbranch_scc1 10
    dd 0x8b00ff03, 0x01ffffff    ; 003dc: s_and_b32 s0, s3, 0x1ffffff
    dd 0xbeaa0002    ; 003e4: s_mov_b32 s42, s2
    dd 0x8c2bff00, 0x80000000    ; 003e8: s_or_b32 s43, s0, 0x80000000
    dd 0xbfcb000a    ; 003f0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1028    ; 003f4: tensor_load_to_lds s[40:43], s[16:23]
    dd 0x7e000000    ; 00400: v_nop
    dd 0x8b00237e    ; 00404: s_and_b32 s0, exec_lo, s35
    dd 0x98008081    ; 00408: s_cselect_b32 s0, 1, 0
    dd 0xbe9f00c1    ; 0040c: s_mov_b32 s31, -1
    dd 0xbf078100    ; 00410: s_cmp_lg_u32 s0, 1
    dd 0xbea40081    ; 00414: s_mov_b32 s36, 1
    dd 0xbfa20016    ; 00418: s_cbranch_scc1 22
    dd 0xa9a6ff2c, 0x00001000    ; 0041c: s_add_nc_u64 s[38:39], s[44:45], 0x1000
    dd 0xbe990488    ; 00424: s_brev_b32 s25, 8
    dd 0x8b00ff27, 0x01ffffff    ; 00428: s_and_b32 s0, s39, 0x1ffffff
    dd 0x8125ff01, 0x0000a000    ; 00430: s_add_co_i32 s37, s1, 0xa000
    dd 0xbe9f0080    ; 00438: s_mov_b32 s31, 0
    dd 0x8c27ff00, 0x80000000    ; 0043c: s_or_b32 s39, s0, 0x80000000
    dd 0xbe9e00ff, 0x00010000    ; 00444: s_mov_b32 s30, 0x10000
    dd 0xbe9d00ff, 0x00008000    ; 0044c: s_mov_b32 s29, 0x8000
    dd 0xbe9a00ff, 0x00050000    ; 00454: s_mov_b32 s26, 0x50000
    dd 0xbe9b0019    ; 0045c: s_mov_b32 s27, s25
    dd 0xbfcb000a    ; 00460: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1824    ; 00464: tensor_load_to_lds s[36:39], s[24:31]
    dd 0x7e000000    ; 00470: v_nop
    dd 0x8b007e1f    ; 00474: s_and_b32 s0, s31, exec_lo
    dd 0x98008081    ; 00478: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 0047c: s_cmp_lg_u32 s0, 1
    dd 0xbfa20012    ; 00480: s_cbranch_scc1 18
    dd 0x8b007e30    ; 00484: s_and_b32 s0, s48, exec_lo
    dd 0x98008081    ; 00488: s_cselect_b32 s0, 1, 0
    dd 0xbe9c0081    ; 0048c: s_mov_b32 s28, 1
    dd 0xbf078100    ; 00490: s_cmp_lg_u32 s0, 1
    dd 0xbfa2000d    ; 00494: s_cbranch_scc1 13
    dd 0xa99eff02, 0x00000100    ; 00498: s_add_nc_u64 s[30:31], s[2:3], 0x100
    dd 0x811dff34, 0x00030800    ; 004a0: s_add_co_i32 s29, s52, 0x30800
    dd 0x8b00ff1f, 0x01ffffff    ; 004a8: s_and_b32 s0, s31, 0x1ffffff
    dd 0x8c1fff00, 0x80000000    ; 004b0: s_or_b32 s31, s0, 0x80000000
    dd 0xbfcb000a    ; 004b8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c101c    ; 004bc: tensor_load_to_lds s[28:31], s[16:23]
    dd 0x7e000000    ; 004c8: v_nop
    dd 0x8b00237e    ; 004cc: s_and_b32 s0, exec_lo, s35
    dd 0x98008081    ; 004d0: s_cselect_b32 s0, 1, 0
    dd 0xbe9f00c1    ; 004d4: s_mov_b32 s31, -1
    dd 0xbf078100    ; 004d8: s_cmp_lg_u32 s0, 1
    dd 0xbfa20017    ; 004dc: s_cbranch_scc1 23
    dd 0xa9a6ff2c, 0x00002000    ; 004e0: s_add_nc_u64 s[38:39], s[44:45], 0x2000
    dd 0xbe990488    ; 004e8: s_brev_b32 s25, 8
    dd 0x8b00ff27, 0x01ffffff    ; 004ec: s_and_b32 s0, s39, 0x1ffffff
    dd 0x8125ff01, 0x00014000    ; 004f4: s_add_co_i32 s37, s1, 0x14000
    dd 0xbe9f0080    ; 004fc: s_mov_b32 s31, 0
    dd 0x8c27ff00, 0x80000000    ; 00500: s_or_b32 s39, s0, 0x80000000
    dd 0xbe9e00ff, 0x00010000    ; 00508: s_mov_b32 s30, 0x10000
    dd 0xbe9d00ff, 0x00008000    ; 00510: s_mov_b32 s29, 0x8000
    dd 0xbe9c0085    ; 00518: s_mov_b32 s28, 5
    dd 0xbe9a00ff, 0x00050000    ; 0051c: s_mov_b32 s26, 0x50000
    dd 0xbe9b0019    ; 00524: s_mov_b32 s27, s25
    dd 0xbfcb000a    ; 00528: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1824    ; 0052c: tensor_load_to_lds s[36:39], s[24:31]
    dd 0x7e000000    ; 00538: v_nop
    dd 0x8b007e1f    ; 0053c: s_and_b32 s0, s31, exec_lo
    dd 0x98008081    ; 00540: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 00544: s_cmp_lg_u32 s0, 1
    dd 0xbfa20012    ; 00548: s_cbranch_scc1 18
    dd 0x8b007e30    ; 0054c: s_and_b32 s0, s48, exec_lo
    dd 0x98008081    ; 00550: s_cselect_b32 s0, 1, 0
    dd 0xbe9c0081    ; 00554: s_mov_b32 s28, 1
    dd 0xbf078100    ; 00558: s_cmp_lg_u32 s0, 1
    dd 0xbfa2000d    ; 0055c: s_cbranch_scc1 13
    dd 0xa99eff02, 0x00000200    ; 00560: s_add_nc_u64 s[30:31], s[2:3], 0x200
    dd 0x811dff34, 0x00039000    ; 00568: s_add_co_i32 s29, s52, 0x39000
    dd 0x8b00ff1f, 0x01ffffff    ; 00570: s_and_b32 s0, s31, 0x1ffffff
    dd 0x8c1fff00, 0x80000000    ; 00578: s_or_b32 s31, s0, 0x80000000
    dd 0xbfcb000a    ; 00580: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c101c    ; 00584: tensor_load_to_lds s[28:31], s[16:23]
    dd 0x7e000000    ; 00590: v_nop
    dd 0xbf860040    ; 00594: s_set_vgpr_msb 64
    dd 0xcf452084, 0x0000008f, 0x23400022    ; 00598: v_dual_lshlrev_b32 v34 /*v290*/, 4, v0 :: v_dual_bitop2_b32 v35 /*v291*/, 15, v0 bitop3:0x40
    dd 0x85008632    ; 005a4: s_lshr_b32 s0, s50, 6
    dd 0xa9a6ff2c, 0x00003000    ; 005a8: s_add_nc_u64 s[38:39], s[44:45], 0x3000
    dd 0xa9b6ff02, 0x00000300    ; 005b0: s_add_nc_u64 s[54:55], s[2:3], 0x300
    dd 0xbf864044    ; 005b8: s_set_vgpr_msb 0x4044
    dd 0xcf212080, 0x00000033, 0x2454231a    ; 005bc: v_dual_mov_b32 v26 /*v282*/, 0 :: v_dual_bitop2_b32 v36 /*v292*/, s51, v35 /*v291*/ bitop3:0x54
    dd 0xbf864440    ; 005c8: s_set_vgpr_msb 0x4440
    dd 0x364a0090    ; 005cc: v_and_b32_e32 v37 /*v293*/, 16, v0
    dd 0x8b19ff27, 0x01ffffff    ; 005d0: s_and_b32 s25, s39, 0x1ffffff
    dd 0x8b1aff37, 0x01ffffff    ; 005d8: s_and_b32 s26, s55, 0x1ffffff
    dd 0xbf864004    ; 005e0: s_set_vgpr_msb 0x4004
    dd 0x160248ff, 0x00000110    ; 005e4: v_mul_u32_u24_e32 v1, 0x110, v36 /*v292*/
    dd 0x9628ff00, 0x000000a0    ; 005ec: s_mul_i32 s40, s0, 0xa0
    dd 0x961bff00, 0x00005000    ; 005f4: s_mul_i32 s27, s0, 0x5000
    dd 0x8c27ff19, 0x80000000    ; 005fc: s_or_b32 s39, s25, 0x80000000
    dd 0x8c37ff1a, 0x80000000    ; 00604: s_or_b32 s55, s26, 0x80000000
    dd 0x8119a028    ; 0060c: s_add_co_i32 s25, s40, 32
    dd 0x811ac028    ; 00610: s_add_co_i32 s26, s40, 64
    dd 0xbf860441    ; 00614: s_set_vgpr_msb 0x441
    dd 0xd6570027, 0x006dff22, 0x000001f0    ; 00618: v_and_or_b32 v39 /*v295*/, v34 /*v290*/, 0x1f0, s27
    dd 0xd6560028, 0x03fd0d24, 0x0004a000    ; 00624: v_lshl_or_b32 v40 /*v296*/, v36 /*v292*/, 6, 0x4a000
    dd 0x7e36031a    ; 00630: v_mov_b32_e32 v27 /*v283*/, v26 /*v282*/
    dd 0xd6550026, 0x03fe0325, 0x00028000    ; 00634: v_add3_u32 v38 /*v294*/, v37 /*v293*/, v1, 0x28000
    dd 0xca10011a, 0x1c1c011a    ; 00640: v_dual_mov_b32 v28 /*v284*/, v26 /*v282*/ :: v_dual_mov_b32 v29 /*v285*/, v26 /*v282*/
    dd 0xca10011a, 0x1e1e011a    ; 00648: v_dual_mov_b32 v30 /*v286*/, v26 /*v282*/ :: v_dual_mov_b32 v31 /*v287*/, v26 /*v282*/
    dd 0xca10011a, 0x2020011a    ; 00650: v_dual_mov_b32 v32 /*v288*/, v26 /*v282*/ :: v_dual_mov_b32 v33 /*v289*/, v26 /*v282*/
    dd 0xca10011a, 0x1212011a    ; 00658: v_dual_mov_b32 v18 /*v274*/, v26 /*v282*/ :: v_dual_mov_b32 v19 /*v275*/, v26 /*v282*/
    dd 0xca10011a, 0x1414011a    ; 00660: v_dual_mov_b32 v20 /*v276*/, v26 /*v282*/ :: v_dual_mov_b32 v21 /*v277*/, v26 /*v282*/
    dd 0xca10011a, 0x1616011a    ; 00668: v_dual_mov_b32 v22 /*v278*/, v26 /*v282*/ :: v_dual_mov_b32 v23 /*v279*/, v26 /*v282*/
    dd 0xca10011a, 0x1818011a    ; 00670: v_dual_mov_b32 v24 /*v280*/, v26 /*v282*/ :: v_dual_mov_b32 v25 /*v281*/, v26 /*v282*/
    dd 0xca10011a, 0x0a0a011a    ; 00678: v_dual_mov_b32 v10 /*v266*/, v26 /*v282*/ :: v_dual_mov_b32 v11 /*v267*/, v26 /*v282*/
    dd 0xca10011a, 0x0c0c011a    ; 00680: v_dual_mov_b32 v12 /*v268*/, v26 /*v282*/ :: v_dual_mov_b32 v13 /*v269*/, v26 /*v282*/
    dd 0xca10011a, 0x0e0e011a    ; 00688: v_dual_mov_b32 v14 /*v270*/, v26 /*v282*/ :: v_dual_mov_b32 v15 /*v271*/, v26 /*v282*/
    dd 0xca10011a, 0x1010011a    ; 00690: v_dual_mov_b32 v16 /*v272*/, v26 /*v282*/ :: v_dual_mov_b32 v17 /*v273*/, v26 /*v282*/
    dd 0xca10011a, 0x0202011a    ; 00698: v_dual_mov_b32 v2 /*v258*/, v26 /*v282*/ :: v_dual_mov_b32 v3 /*v259*/, v26 /*v282*/
    dd 0xca10011a, 0x0404011a    ; 006a0: v_dual_mov_b32 v4 /*v260*/, v26 /*v282*/ :: v_dual_mov_b32 v5 /*v261*/, v26 /*v282*/
    dd 0xca10011a, 0x0606011a    ; 006a8: v_dual_mov_b32 v6 /*v262*/, v26 /*v282*/ :: v_dual_mov_b32 v7 /*v263*/, v26 /*v282*/
    dd 0xca10011a, 0x0808011a    ; 006b0: v_dual_mov_b32 v8 /*v264*/, v26 /*v282*/ :: v_dual_mov_b32 v9 /*v265*/, v26 /*v282*/
    dd 0xbf864101    ; 006b8: s_set_vgpr_msb 0x4101
    dd 0xca10011a, 0xfafa011a    ; 006bc: v_dual_mov_b32 v250, v26 /*v282*/ :: v_dual_mov_b32 v251, v26 /*v282*/
    dd 0xca10011a, 0xfcfc011a    ; 006c4: v_dual_mov_b32 v252, v26 /*v282*/ :: v_dual_mov_b32 v253, v26 /*v282*/
    dd 0xca10011a, 0xfefe011a    ; 006cc: v_dual_mov_b32 v254, v26 /*v282*/ :: v_dual_mov_b32 v255, v26 /*v282*/
    dd 0xbf860141    ; 006d4: s_set_vgpr_msb 0x141
    dd 0xca10011a, 0x0000011a    ; 006d8: v_dual_mov_b32 v0 /*v256*/, v26 /*v282*/ :: v_dual_mov_b32 v1 /*v257*/, v26 /*v282*/
    dd 0xbf864101    ; 006e0: s_set_vgpr_msb 0x4101
    dd 0xca10011a, 0xf2f2011a    ; 006e4: v_dual_mov_b32 v242, v26 /*v282*/ :: v_dual_mov_b32 v243, v26 /*v282*/
    dd 0xca10011a, 0xf4f4011a    ; 006ec: v_dual_mov_b32 v244, v26 /*v282*/ :: v_dual_mov_b32 v245, v26 /*v282*/
    dd 0xca10011a, 0xf6f6011a    ; 006f4: v_dual_mov_b32 v246, v26 /*v282*/ :: v_dual_mov_b32 v247, v26 /*v282*/
    dd 0xca10011a, 0xf8f8011a    ; 006fc: v_dual_mov_b32 v248, v26 /*v282*/ :: v_dual_mov_b32 v249, v26 /*v282*/
    dd 0xca10011a, 0xeaea011a    ; 00704: v_dual_mov_b32 v234, v26 /*v282*/ :: v_dual_mov_b32 v235, v26 /*v282*/
    dd 0xca10011a, 0xecec011a    ; 0070c: v_dual_mov_b32 v236, v26 /*v282*/ :: v_dual_mov_b32 v237, v26 /*v282*/
    dd 0xca10011a, 0xeeee011a    ; 00714: v_dual_mov_b32 v238, v26 /*v282*/ :: v_dual_mov_b32 v239, v26 /*v282*/
    dd 0xca10011a, 0xf0f0011a    ; 0071c: v_dual_mov_b32 v240, v26 /*v282*/ :: v_dual_mov_b32 v241, v26 /*v282*/
    dd 0xca10011a, 0xe2e2011a    ; 00724: v_dual_mov_b32 v226, v26 /*v282*/ :: v_dual_mov_b32 v227, v26 /*v282*/
    dd 0xca10011a, 0xe4e4011a    ; 0072c: v_dual_mov_b32 v228, v26 /*v282*/ :: v_dual_mov_b32 v229, v26 /*v282*/
    dd 0xca10011a, 0xe6e6011a    ; 00734: v_dual_mov_b32 v230, v26 /*v282*/ :: v_dual_mov_b32 v231, v26 /*v282*/
    dd 0xca10011a, 0xe8e8011a    ; 0073c: v_dual_mov_b32 v232, v26 /*v282*/ :: v_dual_mov_b32 v233, v26 /*v282*/
    dd 0xca10011a, 0xdada011a    ; 00744: v_dual_mov_b32 v218, v26 /*v282*/ :: v_dual_mov_b32 v219, v26 /*v282*/
    dd 0xca10011a, 0xdcdc011a    ; 0074c: v_dual_mov_b32 v220, v26 /*v282*/ :: v_dual_mov_b32 v221, v26 /*v282*/
    dd 0xca10011a, 0xdede011a    ; 00754: v_dual_mov_b32 v222, v26 /*v282*/ :: v_dual_mov_b32 v223, v26 /*v282*/
    dd 0xca10011a, 0xe0e0011a    ; 0075c: v_dual_mov_b32 v224, v26 /*v282*/ :: v_dual_mov_b32 v225, v26 /*v282*/
    dd 0xca10011a, 0xd2d2011a    ; 00764: v_dual_mov_b32 v210, v26 /*v282*/ :: v_dual_mov_b32 v211, v26 /*v282*/
    dd 0xca10011a, 0xd4d4011a    ; 0076c: v_dual_mov_b32 v212, v26 /*v282*/ :: v_dual_mov_b32 v213, v26 /*v282*/
    dd 0xca10011a, 0xd6d6011a    ; 00774: v_dual_mov_b32 v214, v26 /*v282*/ :: v_dual_mov_b32 v215, v26 /*v282*/
    dd 0xca10011a, 0xd8d8011a    ; 0077c: v_dual_mov_b32 v216, v26 /*v282*/ :: v_dual_mov_b32 v217, v26 /*v282*/
    dd 0xca10011a, 0xcaca011a    ; 00784: v_dual_mov_b32 v202, v26 /*v282*/ :: v_dual_mov_b32 v203, v26 /*v282*/
    dd 0xca10011a, 0xcccc011a    ; 0078c: v_dual_mov_b32 v204, v26 /*v282*/ :: v_dual_mov_b32 v205, v26 /*v282*/
    dd 0xca10011a, 0xcece011a    ; 00794: v_dual_mov_b32 v206, v26 /*v282*/ :: v_dual_mov_b32 v207, v26 /*v282*/
    dd 0xca10011a, 0xd0d0011a    ; 0079c: v_dual_mov_b32 v208, v26 /*v282*/ :: v_dual_mov_b32 v209, v26 /*v282*/
    dd 0xca10011a, 0xc2c2011a    ; 007a4: v_dual_mov_b32 v194, v26 /*v282*/ :: v_dual_mov_b32 v195, v26 /*v282*/
    dd 0xca10011a, 0xc4c4011a    ; 007ac: v_dual_mov_b32 v196, v26 /*v282*/ :: v_dual_mov_b32 v197, v26 /*v282*/
    dd 0xca10011a, 0xc6c6011a    ; 007b4: v_dual_mov_b32 v198, v26 /*v282*/ :: v_dual_mov_b32 v199, v26 /*v282*/
    dd 0xca10011a, 0xc8c8011a    ; 007bc: v_dual_mov_b32 v200, v26 /*v282*/ :: v_dual_mov_b32 v201, v26 /*v282*/
    dd 0xca10011a, 0xbaba011a    ; 007c4: v_dual_mov_b32 v186, v26 /*v282*/ :: v_dual_mov_b32 v187, v26 /*v282*/
    dd 0xca10011a, 0xbcbc011a    ; 007cc: v_dual_mov_b32 v188, v26 /*v282*/ :: v_dual_mov_b32 v189, v26 /*v282*/
    dd 0xca10011a, 0xbebe011a    ; 007d4: v_dual_mov_b32 v190, v26 /*v282*/ :: v_dual_mov_b32 v191, v26 /*v282*/
    dd 0xca10011a, 0xc0c0011a    ; 007dc: v_dual_mov_b32 v192, v26 /*v282*/ :: v_dual_mov_b32 v193, v26 /*v282*/
    dd 0xca10011a, 0xb2b2011a    ; 007e4: v_dual_mov_b32 v178, v26 /*v282*/ :: v_dual_mov_b32 v179, v26 /*v282*/
    dd 0xca10011a, 0xb4b4011a    ; 007ec: v_dual_mov_b32 v180, v26 /*v282*/ :: v_dual_mov_b32 v181, v26 /*v282*/
    dd 0xca10011a, 0xb6b6011a    ; 007f4: v_dual_mov_b32 v182, v26 /*v282*/ :: v_dual_mov_b32 v183, v26 /*v282*/
    dd 0xca10011a, 0xb8b8011a    ; 007fc: v_dual_mov_b32 v184, v26 /*v282*/ :: v_dual_mov_b32 v185, v26 /*v282*/
    dd 0xca10011a, 0xaaaa011a    ; 00804: v_dual_mov_b32 v170, v26 /*v282*/ :: v_dual_mov_b32 v171, v26 /*v282*/
    dd 0xca10011a, 0xacac011a    ; 0080c: v_dual_mov_b32 v172, v26 /*v282*/ :: v_dual_mov_b32 v173, v26 /*v282*/
    dd 0xca10011a, 0xaeae011a    ; 00814: v_dual_mov_b32 v174, v26 /*v282*/ :: v_dual_mov_b32 v175, v26 /*v282*/
    dd 0xca10011a, 0xb0b0011a    ; 0081c: v_dual_mov_b32 v176, v26 /*v282*/ :: v_dual_mov_b32 v177, v26 /*v282*/
    dd 0xca10011a, 0xa2a2011a    ; 00824: v_dual_mov_b32 v162, v26 /*v282*/ :: v_dual_mov_b32 v163, v26 /*v282*/
    dd 0xca10011a, 0xa4a4011a    ; 0082c: v_dual_mov_b32 v164, v26 /*v282*/ :: v_dual_mov_b32 v165, v26 /*v282*/
    dd 0xca10011a, 0xa6a6011a    ; 00834: v_dual_mov_b32 v166, v26 /*v282*/ :: v_dual_mov_b32 v167, v26 /*v282*/
    dd 0xca10011a, 0xa8a8011a    ; 0083c: v_dual_mov_b32 v168, v26 /*v282*/ :: v_dual_mov_b32 v169, v26 /*v282*/
    dd 0xca10011a, 0x9a9a011a    ; 00844: v_dual_mov_b32 v154, v26 /*v282*/ :: v_dual_mov_b32 v155, v26 /*v282*/
    dd 0xca10011a, 0x9c9c011a    ; 0084c: v_dual_mov_b32 v156, v26 /*v282*/ :: v_dual_mov_b32 v157, v26 /*v282*/
    dd 0xca10011a, 0x9e9e011a    ; 00854: v_dual_mov_b32 v158, v26 /*v282*/ :: v_dual_mov_b32 v159, v26 /*v282*/
    dd 0xca10011a, 0xa0a0011a    ; 0085c: v_dual_mov_b32 v160, v26 /*v282*/ :: v_dual_mov_b32 v161, v26 /*v282*/
    dd 0xca10011a, 0x9292011a    ; 00864: v_dual_mov_b32 v146, v26 /*v282*/ :: v_dual_mov_b32 v147, v26 /*v282*/
    dd 0xca10011a, 0x9494011a    ; 0086c: v_dual_mov_b32 v148, v26 /*v282*/ :: v_dual_mov_b32 v149, v26 /*v282*/
    dd 0xca10011a, 0x9696011a    ; 00874: v_dual_mov_b32 v150, v26 /*v282*/ :: v_dual_mov_b32 v151, v26 /*v282*/
    dd 0xca10011a, 0x9898011a    ; 0087c: v_dual_mov_b32 v152, v26 /*v282*/ :: v_dual_mov_b32 v153, v26 /*v282*/
    dd 0xca10011a, 0x8a8a011a    ; 00884: v_dual_mov_b32 v138, v26 /*v282*/ :: v_dual_mov_b32 v139, v26 /*v282*/
    dd 0xca10011a, 0x8c8c011a    ; 0088c: v_dual_mov_b32 v140, v26 /*v282*/ :: v_dual_mov_b32 v141, v26 /*v282*/
    dd 0xca10011a, 0x8e8e011a    ; 00894: v_dual_mov_b32 v142, v26 /*v282*/ :: v_dual_mov_b32 v143, v26 /*v282*/
    dd 0xca10011a, 0x9090011a    ; 0089c: v_dual_mov_b32 v144, v26 /*v282*/ :: v_dual_mov_b32 v145, v26 /*v282*/
    dd 0xca10011a, 0x8282011a    ; 008a4: v_dual_mov_b32 v130, v26 /*v282*/ :: v_dual_mov_b32 v131, v26 /*v282*/
    dd 0xca10011a, 0x8484011a    ; 008ac: v_dual_mov_b32 v132, v26 /*v282*/ :: v_dual_mov_b32 v133, v26 /*v282*/
    dd 0xca10011a, 0x8686011a    ; 008b4: v_dual_mov_b32 v134, v26 /*v282*/ :: v_dual_mov_b32 v135, v26 /*v282*/
    dd 0xca10011a, 0x8888011a    ; 008bc: v_dual_mov_b32 v136, v26 /*v282*/ :: v_dual_mov_b32 v137, v26 /*v282*/
    dd 0xbfcb0002    ; 008c4: s_wait_tensorcnt 0x2
    dd 0x8b2bff19, 0x7fffffc0    ; 008c8: s_and_b32 s43, s25, 0x7fffffc0
    dd 0x8b32ff1a, 0x7fffffc0    ; 008d0: s_and_b32 s50, s26, 0x7fffffc0
    dd 0x8119ff28, 0x00000060    ; 008d8: s_add_co_i32 s25, s40, 0x60
    dd 0x811aff28, 0x00000080    ; 008e0: s_add_co_i32 s26, s40, 0x80
    dd 0xbe9f0080    ; 008e8: s_mov_b32 s31, 0
    dd 0x8b2aff28, 0x7fffffc0    ; 008ec: s_and_b32 s42, s40, 0x7fffffc0
    dd 0x8b33ff19, 0x7fffffc0    ; 008f4: s_and_b32 s51, s25, 0x7fffffc0
    dd 0x8b3cff1a, 0x7fffffc0    ; 008fc: s_and_b32 s60, s26, 0x7fffffc0
    dd 0xbeb80081    ; 00904: s_mov_b32 s56, 1
    dd 0xbeb40081    ; 00908: s_mov_b32 s52, 1
    dd 0xbebf0083    ; 0090c: s_mov_b32 s63, 3
    dd 0xbe9e00ff, 0x00010000    ; 00910: s_mov_b32 s30, 0x10000
    dd 0xbe9d00ff, 0x00008000    ; 00918: s_mov_b32 s29, 0x8000
    dd 0xbe9c0085    ; 00920: s_mov_b32 s28, 5
    dd 0xbe9a00ff, 0x00050000    ; 00924: s_mov_b32 s26, 0x50000
    dd 0xbe990488    ; 0092c: s_brev_b32 s25, 8
    dd 0xbe9b001f    ; 00930: s_mov_b32 s27, s31
    dd 0xbebd001f    ; 00934: s_mov_b32 s61, s31
    dd 0xbf860100    ; 00938: s_set_vgpr_msb 0x100
    dd 0xbe804ec1    ; 0093c: s_barrier_signal -1
    dd 0xbfa00019    ; 00940: s_branch 25
    dd 0xbe804ec1    ; 00944: s_barrier_signal -1
    dd 0xbfc60000    ; 00948: s_wait_dscnt 0x0
    dd 0xcc350000, 0x02023501, 0xcc3300fa, 0x07ea4532    ; 0094c: v_wmma_scale_f32_16x16x128_f8f6f4 v[250:257], v[50:65], v[34:49], v[250:257], v1, v26
    dd 0x811b813e    ; 0095c: s_add_co_i32 s27, s62, 1
    dd 0xbebf003e    ; 00960: s_mov_b32 s63, s62
    dd 0xbf07841b    ; 00964: s_cmp_lg_u32 s27, 4
    dd 0x981b801b    ; 00968: s_cselect_b32 s27, s27, 0
    dd 0x813d813d    ; 0096c: s_add_co_i32 s61, s61, 1
    dd 0xbf06883d    ; 00970: s_cmp_eq_u32 s61, 8
    dd 0xcc350000, 0x02023701, 0xcc3300d2, 0x074a8532    ; 00974: v_wmma_scale_f32_16x16x128_f8f6f4 v[210:217], v[50:65], v[66:81], v[210:217], v1, v27
    dd 0xcc350000, 0x02020501, 0xcc3300aa, 0x06aaa532    ; 00984: v_wmma_scale_f32_16x16x128_f8f6f4 v[170:177], v[50:65], v[82:97], v[170:177], v1, v2
    dd 0xcc350000, 0x02020701, 0xcc330082, 0x060a1532    ; 00994: v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[50:65], v[10:25], v[130:137], v1, v3
    dd 0xbfa2021f    ; 009a4: s_cbranch_scc1 543
    dd 0xbf07803d    ; 009a8: s_cmp_lg_u32 s61, 0
    dd 0xbf94ffff    ; 009ac: s_barrier_wait 0xffff
    dd 0x983980c1    ; 009b0: s_cselect_b32 s57, -1, 0
    dd 0xbebe001b    ; 009b4: s_mov_b32 s62, s27
    dd 0x8b6a397e    ; 009b8: s_and_b32 vcc_lo, exec_lo, s57
    dd 0xbfa3000b    ; 009bc: s_cbranch_vccz 11
    dd 0x8b1b7e2f    ; 009c0: s_and_b32 s27, s47, exec_lo
    dd 0x981b8081    ; 009c4: s_cselect_b32 s27, 1, 0
    dd 0xbf07811b    ; 009c8: s_cmp_lg_u32 s27, 1
    dd 0xbfa20001    ; 009cc: s_cbranch_scc1 1
    dd 0xbe804ec3    ; 009d0: s_barrier_signal -3
    dd 0xbe9b0080    ; 009d4: s_mov_b32 s27, 0
    dd 0x8b1b7e1b    ; 009d8: s_and_b32 s27, s27, exec_lo
    dd 0x981b8081    ; 009dc: s_cselect_b32 s27, 1, 0
    dd 0xbf07811b    ; 009e0: s_cmp_lg_u32 s27, 1
    dd 0xbfa10006    ; 009e4: s_cbranch_scc0 6
    dd 0xbfa00022    ; 009e8: s_branch 34
    dd 0xbe9b00c1    ; 009ec: s_mov_b32 s27, -1
    dd 0x8b1b7e1b    ; 009f0: s_and_b32 s27, s27, exec_lo
    dd 0x981b8081    ; 009f4: s_cselect_b32 s27, 1, 0
    dd 0xbf07811b    ; 009f8: s_cmp_lg_u32 s27, 1
    dd 0xbfa2001d    ; 009fc: s_cbranch_scc1 29
    dd 0x8b6a237e    ; 00a00: s_and_b32 vcc_lo, exec_lo, s35
    dd 0xbe9b00c1    ; 00a04: s_mov_b32 s27, -1
    dd 0xbfa3000a    ; 00a08: s_cbranch_vccz 10
    dd 0x961bff3f, 0x0000a000    ; 00a0c: s_mul_i32 s27, s63, 0xa000
    dd 0x81251b01    ; 00a14: s_add_co_i32 s37, s1, s27
    dd 0xbe9b0019    ; 00a18: s_mov_b32 s27, s25
    dd 0xbfcb000a    ; 00a1c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1824    ; 00a20: tensor_load_to_lds s[36:39], s[24:31]
    dd 0x7e000000    ; 00a2c: v_nop
    dd 0xbe9b0080    ; 00a30: s_mov_b32 s27, 0
    dd 0x8b1b7e1b    ; 00a34: s_and_b32 s27, s27, exec_lo
    dd 0x981b8081    ; 00a38: s_cselect_b32 s27, 1, 0
    dd 0xbf07811b    ; 00a3c: s_cmp_lg_u32 s27, 1
    dd 0xbfa2000c    ; 00a40: s_cbranch_scc1 12
    dd 0x8b1b7e30    ; 00a44: s_and_b32 s27, s48, exec_lo
    dd 0x981b8081    ; 00a48: s_cselect_b32 s27, 1, 0
    dd 0xbf07811b    ; 00a4c: s_cmp_lg_u32 s27, 1
    dd 0xbfa20008    ; 00a50: s_cbranch_scc1 8
    dd 0x961bff3f, 0x00008800    ; 00a54: s_mul_i32 s27, s63, 0x8800
    dd 0x81351b29    ; 00a5c: s_add_co_i32 s53, s41, s27
    dd 0xbfcb000a    ; 00a60: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1034    ; 00a64: tensor_load_to_lds s[52:55], s[16:23]
    dd 0x7e000000    ; 00a70: v_nop
    dd 0x8125833d    ; 00a74: s_add_co_i32 s37, s61, 3
    dd 0xbf860010    ; 00a78: s_set_vgpr_msb 16
    dd 0xd6350076, 0x0499fe3e, 0x00008800    ; 00a7c: v_mad_u32 v118, s62, 0x8800, v38 /*v294*/
    dd 0x841b833d    ; 00a88: s_lshl_b32 s27, s61, 3
    dd 0xbf0a853d    ; 00a8c: s_cmp_lt_u32 s61, 5
    dd 0xbf861050    ; 00a90: s_set_vgpr_msb 0x1050
    dd 0xd6350029, 0x049dfe3e, 0x0000a000    ; 00a94: v_mad_u32 v41 /*v297*/, s62, 0xa000, v39 /*v295*/
    dd 0x983580c1    ; 00aa0: s_cselect_b32 s53, -1, 0
    dd 0x8142ff1b, 0x0004c000    ; 00aa4: s_add_co_i32 s66, s27, 0x4c000
    dd 0xbf865004    ; 00aac: s_set_vgpr_msb 0x5004
    dd 0xdbfc0000, 0x22000076    ; 00ab0: ds_load_b128 v[34:37], v118
    dd 0xdbfc0020, 0x26000076    ; 00ab8: ds_load_b128 v[38:41], v118 offset:32
    dd 0x81402a42    ; 00ac0: s_add_co_i32 s64, s66, s42
    dd 0xcf40801b, 0x00280040, 0x01000077    ; 00ac4: v_dual_add_nc_u32 v119, s27, v40 /*v296*/ :: v_dual_mov_b32 v1, s64
    dd 0xdbfc0040, 0x2a000076    ; 00ad0: ds_load_b128 v[42:45], v118 offset:64
    dd 0xdbfc0060, 0x2e000076    ; 00ad8: ds_load_b128 v[46:49], v118 offset:96
    dd 0xd8e00400, 0x74000077    ; 00ae0: ds_load_2addr_stride64_b32 v[116:117], v119 offset1:4
    dd 0xbf860401    ; 00ae8: s_set_vgpr_msb 0x401
    dd 0xdbfc0000, 0x52000029    ; 00aec: ds_load_b128 v[82:85], v41 /*v297*/
    dd 0xdbfc0200, 0x56000029    ; 00af4: ds_load_b128 v[86:89], v41 /*v297*/ offset:512
    dd 0xbf860100    ; 00afc: s_set_vgpr_msb 0x100
    dd 0xd8d80000, 0x62000001    ; 00b00: ds_load_b32 v98, v1
    dd 0xbf860001    ; 00b08: s_set_vgpr_msb 1
    dd 0xdbfc0400, 0x5a000029    ; 00b0c: ds_load_b128 v[90:93], v41 /*v297*/ offset:1024
    dd 0xdbfc0600, 0x5e000029    ; 00b14: ds_load_b128 v[94:97], v41 /*v297*/ offset:1536
    dd 0xbf860100    ; 00b1c: s_set_vgpr_msb 0x100
    dd 0xdbfc1100, 0x32000076    ; 00b20: ds_load_b128 v[50:53], v118 offset:4352
    dd 0xdbfc1120, 0x36000076    ; 00b28: ds_load_b128 v[54:57], v118 offset:4384
    dd 0xdbfc1140, 0x3a000076    ; 00b30: ds_load_b128 v[58:61], v118 offset:4416
    dd 0xdbfc1160, 0x3e000076    ; 00b38: ds_load_b128 v[62:65], v118 offset:4448
    dd 0xdbfc2200, 0x12000076    ; 00b40: ds_load_b128 v[18:21], v118 offset:8704
    dd 0xdbfc2220, 0x16000076    ; 00b48: ds_load_b128 v[22:25], v118 offset:8736
    dd 0xdbfc2240, 0x1a000076    ; 00b50: ds_load_b128 v[26:29], v118 offset:8768
    dd 0xdbfc2260, 0x1e000076    ; 00b58: ds_load_b128 v[30:33], v118 offset:8800
    dd 0xd8e00c08, 0x72000077    ; 00b60: ds_load_2addr_stride64_b32 v[114:115], v119 offset0:8 offset1:12
    dd 0xdbfc3300, 0x02000076    ; 00b68: ds_load_b128 v[2:5], v118 offset:13056
    dd 0xdbfc3320, 0x06000076    ; 00b70: ds_load_b128 v[6:9], v118 offset:13088
    dd 0xdbfc3340, 0x0a000076    ; 00b78: ds_load_b128 v[10:13], v118 offset:13120
    dd 0xdbfc3360, 0x0e000076    ; 00b80: ds_load_b128 v[14:17], v118 offset:13152
    dd 0x81412b42    ; 00b88: s_add_co_i32 s65, s66, s43
    dd 0xbfc6000f    ; 00b8c: s_wait_dscnt 0xf
    dd 0x7e020241    ; 00b90: v_mov_b32_e32 v1, s65
    dd 0xbf860001    ; 00b94: s_set_vgpr_msb 1
    dd 0xdbfc1600, 0x4e000029    ; 00b98: ds_load_b128 v[78:81], v41 /*v297*/ offset:5632
    dd 0xdbfc1400, 0x4a000029    ; 00ba0: ds_load_b128 v[74:77], v41 /*v297*/ offset:5120
    dd 0xbf860100    ; 00ba8: s_set_vgpr_msb 0x100
    dd 0xd8d80000, 0x01000001    ; 00bac: ds_load_b32 v1, v1
    dd 0xbf860001    ; 00bb4: s_set_vgpr_msb 1
    dd 0xdbfc1200, 0x46000029    ; 00bb8: ds_load_b128 v[70:73], v41 /*v297*/ offset:4608
    dd 0xdbfc1000, 0x42000029    ; 00bc0: ds_load_b128 v[66:69], v41 /*v297*/ offset:4096
    dd 0xbf860100    ; 00bc8: s_set_vgpr_msb 0x100
    dd 0xbfc6000e    ; 00bcc: s_wait_dscnt 0xe
    dd 0xcc350000, 0x0202eb62, 0xcc3300f2, 0x07ca6552    ; 00bd0: v_wmma_scale_f32_16x16x128_f8f6f4 v[242:249], v[82:97], v[50:65], v[242:249], v98, v117
    dd 0x8b1b397e    ; 00be0: s_and_b32 s27, exec_lo, s57
    dd 0x981b8081    ; 00be4: s_cselect_b32 s27, 1, 0
    dd 0xbfc60002    ; 00be8: s_wait_dscnt 0x2
    dd 0xbf860050    ; 00bec: s_set_vgpr_msb 0x50
    dd 0xcc350000, 0x0202e962, 0xcc33001a, 0x046a4552    ; 00bf0: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33] /*v[282:289]*/, v[82:97], v[34:49], v[26:33] /*v[282:289]*/, v98, v116
    dd 0xbf07811b    ; 00c00: s_cmp_lg_u32 s27, 1
    dd 0xbf865000    ; 00c04: s_set_vgpr_msb 0x5000
    dd 0xcc350000, 0x0202e562, 0xcc3300ca, 0x072a2552    ; 00c08: v_wmma_scale_f32_16x16x128_f8f6f4 v[202:209], v[82:97], v[18:33], v[202:209], v98, v114
    dd 0xcc350000, 0x0202e762, 0xcc3300a2, 0x068a0552    ; 00c18: v_wmma_scale_f32_16x16x128_f8f6f4 v[162:169], v[82:97], v[2:17], v[162:169], v98, v115
    dd 0xbfa20030    ; 00c28: s_cbranch_scc1 48
    dd 0x8b1b7e35    ; 00c2c: s_and_b32 s27, s53, exec_lo
    dd 0x981b8081    ; 00c30: s_cselect_b32 s27, 1, 0
    dd 0xbf94fffd    ; 00c34: s_barrier_wait 0xfffd
    dd 0xbf07811b    ; 00c38: s_cmp_lg_u32 s27, 1
    dd 0xbfa2002b    ; 00c3c: s_cbranch_scc1 43
    dd 0x8b1b237e    ; 00c40: s_and_b32 s27, exec_lo, s35
    dd 0x981b8081    ; 00c44: s_cselect_b32 s27, 1, 0
    dd 0xbf07811b    ; 00c48: s_cmp_lg_u32 s27, 1
    dd 0xbe9b00c1    ; 00c4c: s_mov_b32 s27, -1
    dd 0xbfa20010    ; 00c50: s_cbranch_scc1 16
    dd 0x843a8c25    ; 00c54: s_lshl_b32 s58, s37, 12
    dd 0xbebb001f    ; 00c58: s_mov_b32 s59, s31
    dd 0x961bff3f, 0x0000a000    ; 00c5c: s_mul_i32 s27, s63, 0xa000
    dd 0xa9ba3a2c    ; 00c64: s_add_nc_u64 s[58:59], s[44:45], s[58:59]
    dd 0x81391b01    ; 00c68: s_add_co_i32 s57, s1, s27
    dd 0x8b3bff3b, 0x01ffffff    ; 00c6c: s_and_b32 s59, s59, 0x1ffffff
    dd 0xbe9b0019    ; 00c74: s_mov_b32 s27, s25
    dd 0xbebb129f    ; 00c78: s_bitset1_b32 s59, 31
    dd 0xbfcb000a    ; 00c7c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1838    ; 00c80: tensor_load_to_lds s[56:59], s[24:31]
    dd 0x7e000000    ; 00c8c: v_nop
    dd 0xbe9b0080    ; 00c90: s_mov_b32 s27, 0
    dd 0x8b1b7e1b    ; 00c94: s_and_b32 s27, s27, exec_lo
    dd 0x981b8081    ; 00c98: s_cselect_b32 s27, 1, 0
    dd 0xbf07811b    ; 00c9c: s_cmp_lg_u32 s27, 1
    dd 0xbfa20012    ; 00ca0: s_cbranch_scc1 18
    dd 0x8b1b7e30    ; 00ca4: s_and_b32 s27, s48, exec_lo
    dd 0x981b8081    ; 00ca8: s_cselect_b32 s27, 1, 0
    dd 0xbf07811b    ; 00cac: s_cmp_lg_u32 s27, 1
    dd 0xbfa2000e    ; 00cb0: s_cbranch_scc1 14
    dd 0x843a8825    ; 00cb4: s_lshl_b32 s58, s37, 8
    dd 0xbebb001f    ; 00cb8: s_mov_b32 s59, s31
    dd 0x961bff3f, 0x00008800    ; 00cbc: s_mul_i32 s27, s63, 0x8800
    dd 0xa9ba3a02    ; 00cc4: s_add_nc_u64 s[58:59], s[2:3], s[58:59]
    dd 0x81391b29    ; 00cc8: s_add_co_i32 s57, s41, s27
    dd 0x8b3bff3b, 0x01ffffff    ; 00ccc: s_and_b32 s59, s59, 0x1ffffff
    dd 0xbebb129f    ; 00cd4: s_bitset1_b32 s59, 31
    dd 0xbfcb000a    ; 00cd8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1038    ; 00cdc: tensor_load_to_lds s[56:59], s[16:23]
    dd 0x7e000000    ; 00ce8: v_nop
    dd 0x811b3242    ; 00cec: s_add_co_i32 s27, s66, s50
    dd 0xbf860050    ; 00cf0: s_set_vgpr_msb 0x50
    dd 0xbfc60000    ; 00cf4: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202e901, 0xcc330012, 0x044a4542    ; 00cf8: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25] /*v[274:281]*/, v[66:81], v[34:49], v[18:25] /*v[274:281]*/, v1, v116
    dd 0xbf865001    ; 00d08: s_set_vgpr_msb 0x5001
    dd 0xdbfc2600, 0x56000029    ; 00d0c: ds_load_b128 v[86:89], v41 /*v297*/ offset:9728
    dd 0xdbfc2400, 0x52000029    ; 00d14: ds_load_b128 v[82:85], v41 /*v297*/ offset:9216
    dd 0x7ef0021b    ; 00d1c: v_mov_b32_e32 v120, s27
    dd 0x811b3342    ; 00d20: s_add_co_i32 s27, s66, s51
    dd 0xbf860140    ; 00d24: s_set_vgpr_msb 0x140
    dd 0x7e54021b    ; 00d28: v_mov_b32_e32 v42 /*v298*/, s27
    dd 0x811b3c42    ; 00d2c: s_add_co_i32 s27, s66, s60
    dd 0xbf864000    ; 00d30: s_set_vgpr_msb 0x4000
    dd 0xcc350000, 0x0202eb01, 0xcc3300ea, 0x07aa6542    ; 00d34: v_wmma_scale_f32_16x16x128_f8f6f4 v[234:241], v[66:81], v[50:65], v[234:241], v1, v117
    dd 0xbf06873d    ; 00d44: s_cmp_eq_u32 s61, 7
    dd 0xbf860040    ; 00d48: s_set_vgpr_msb 64
    dd 0x7e56021b    ; 00d4c: v_mov_b32_e32 v43 /*v299*/, s27
    dd 0xbf864000    ; 00d50: s_set_vgpr_msb 0x4000
    dd 0xcc350000, 0x0202e501, 0xcc3300c2, 0x070a2542    ; 00d54: v_wmma_scale_f32_16x16x128_f8f6f4 v[194:201], v[66:81], v[18:33], v[194:201], v1, v114
    dd 0xcc350000, 0x0202e701, 0xcc33009a, 0x066a0542    ; 00d64: v_wmma_scale_f32_16x16x128_f8f6f4 v[154:161], v[66:81], v[2:17], v[154:161], v1, v115
    dd 0xd8d80000, 0x01000078    ; 00d74: ds_load_b32 v1, v120
    dd 0xbf860001    ; 00d7c: s_set_vgpr_msb 1
    dd 0xdbfc2200, 0x4e000029    ; 00d80: ds_load_b128 v[78:81], v41 /*v297*/ offset:8704
    dd 0xdbfc2000, 0x4a000029    ; 00d88: ds_load_b128 v[74:77], v41 /*v297*/ offset:8192
    dd 0xbf860100    ; 00d90: s_set_vgpr_msb 0x100
    dd 0xbfc60002    ; 00d94: s_wait_dscnt 0x2
    dd 0xbf860050    ; 00d98: s_set_vgpr_msb 0x50
    dd 0xbfc60000    ; 00d9c: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202e901, 0xcc33000a, 0x042a454a    ; 00da0: v_wmma_scale_f32_16x16x128_f8f6f4 v[10:17] /*v[266:273]*/, v[74:89], v[34:49], v[10:17] /*v[266:273]*/, v1, v116
    dd 0xbf865001    ; 00db0: s_set_vgpr_msb 0x5001
    dd 0xdbfc3600, 0x6e000029    ; 00db4: ds_load_b128 v[110:113], v41 /*v297*/ offset:13824
    dd 0xdbfc3400, 0x6a000029    ; 00dbc: ds_load_b128 v[106:109], v41 /*v297*/ offset:13312
    dd 0xbf860100    ; 00dc4: s_set_vgpr_msb 0x100
    dd 0xcc350000, 0x0202eb01, 0xcc3300e2, 0x078a654a    ; 00dc8: v_wmma_scale_f32_16x16x128_f8f6f4 v[226:233], v[74:89], v[50:65], v[226:233], v1, v117
    dd 0xcc350000, 0x0202e501, 0xcc3300ba, 0x06ea254a    ; 00dd8: v_wmma_scale_f32_16x16x128_f8f6f4 v[186:193], v[74:89], v[18:33], v[186:193], v1, v114
    dd 0xcc350000, 0x0202e701, 0xcc330092, 0x064a054a    ; 00de8: v_wmma_scale_f32_16x16x128_f8f6f4 v[146:153], v[74:89], v[2:17], v[146:153], v1, v115
    dd 0xbf860001    ; 00df8: s_set_vgpr_msb 1
    dd 0xd8d80000, 0x0100002a    ; 00dfc: ds_load_b32 v1, v42 /*v298*/
    dd 0xdbfc3200, 0x66000029    ; 00e04: ds_load_b128 v[102:105], v41 /*v297*/ offset:12800
    dd 0xdbfc3000, 0x62000029    ; 00e0c: ds_load_b128 v[98:101], v41 /*v297*/ offset:12288
    dd 0xbf860100    ; 00e14: s_set_vgpr_msb 0x100
    dd 0xbfc60002    ; 00e18: s_wait_dscnt 0x2
    dd 0xbf860050    ; 00e1c: s_set_vgpr_msb 0x50
    dd 0xbfc60000    ; 00e20: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202e901, 0xcc330002, 0x040a4562    ; 00e24: v_wmma_scale_f32_16x16x128_f8f6f4 v[2:9] /*v[258:265]*/, v[98:113], v[34:49], v[2:9] /*v[258:265]*/, v1, v116
    dd 0xbf865001    ; 00e34: s_set_vgpr_msb 0x5001
    dd 0xdbfc4600, 0x5e000029    ; 00e38: ds_load_b128 v[94:97], v41 /*v297*/ offset:17920
    dd 0xdbfc4400, 0x5a000029    ; 00e40: ds_load_b128 v[90:93], v41 /*v297*/ offset:17408
    dd 0xbf860100    ; 00e48: s_set_vgpr_msb 0x100
    dd 0xcc350000, 0x0202eb01, 0xcc3300da, 0x076a6562    ; 00e4c: v_wmma_scale_f32_16x16x128_f8f6f4 v[218:225], v[98:113], v[50:65], v[218:225], v1, v117
    dd 0xcc350000, 0x0202e501, 0xcc3300b2, 0x06ca2562    ; 00e5c: v_wmma_scale_f32_16x16x128_f8f6f4 v[178:185], v[98:113], v[18:33], v[178:185], v1, v114
    dd 0xcc350000, 0x0202e701, 0xcc33008a, 0x062a0562    ; 00e6c: v_wmma_scale_f32_16x16x128_f8f6f4 v[138:145], v[98:113], v[2:17], v[138:145], v1, v115
    dd 0xbf860001    ; 00e7c: s_set_vgpr_msb 1
    dd 0xd8d80000, 0x0100002b    ; 00e80: ds_load_b32 v1, v43 /*v299*/
    dd 0xdbfc4200, 0x56000029    ; 00e88: ds_load_b128 v[86:89], v41 /*v297*/ offset:16896
    dd 0xdbfc4000, 0x52000029    ; 00e90: ds_load_b128 v[82:85], v41 /*v297*/ offset:16384
    dd 0xbf860100    ; 00e98: s_set_vgpr_msb 0x100
    dd 0xbfc60002    ; 00e9c: s_wait_dscnt 0x2
    dd 0xbfc60000    ; 00ea0: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202eb01, 0xcc3300d2, 0x074a6552    ; 00ea4: v_wmma_scale_f32_16x16x128_f8f6f4 v[210:217], v[82:97], v[50:65], v[210:217], v1, v117
    dd 0xbf860001    ; 00eb4: s_set_vgpr_msb 1
    dd 0xdbfc0e00, 0x6e000029    ; 00eb8: ds_load_b128 v[110:113], v41 /*v297*/ offset:3584
    dd 0xdbfc0c00, 0x6a000029    ; 00ec0: ds_load_b128 v[106:109], v41 /*v297*/ offset:3072
    dd 0x7e000000    ; 00ec8: v_nop
    dd 0x7e000000    ; 00ecc: v_nop
    dd 0x7e000000    ; 00ed0: v_nop
    dd 0x7e000000    ; 00ed4: v_nop
    dd 0x7e640240    ; 00ed8: v_mov_b32_e32 v50, s64
    dd 0xbf860100    ; 00edc: s_set_vgpr_msb 0x100
    dd 0xcc350000, 0x0202e901, 0xcc3300fa, 0x07ea4552    ; 00ee0: v_wmma_scale_f32_16x16x128_f8f6f4 v[250:257], v[82:97], v[34:49], v[250:257], v1, v116
    dd 0xbf860001    ; 00ef0: s_set_vgpr_msb 1
    dd 0xdbfc0a00, 0x66000029    ; 00ef4: ds_load_b128 v[102:105], v41 /*v297*/ offset:2560
    dd 0xdbfc0800, 0x62000029    ; 00efc: ds_load_b128 v[98:101], v41 /*v297*/ offset:2048
    dd 0xbf860100    ; 00f04: s_set_vgpr_msb 0x100
    dd 0xdbfc00e0, 0x2e000076    ; 00f08: ds_load_b128 v[46:49], v118 offset:224
    dd 0xdbfc00c0, 0x2a000076    ; 00f10: ds_load_b128 v[42:45], v118 offset:192
    dd 0xdbfc0080, 0x22000076    ; 00f18: ds_load_b128 v[34:37], v118 offset:128
    dd 0xdbfc00a0, 0x26000076    ; 00f20: ds_load_b128 v[38:41], v118 offset:160
    dd 0x4a66ee84    ; 00f28: v_add_nc_u32_e32 v51, 4, v119
    dd 0xcc350000, 0x0202e501, 0xcc3300aa, 0x06aa2552    ; 00f2c: v_wmma_scale_f32_16x16x128_f8f6f4 v[170:177], v[82:97], v[18:33], v[170:177], v1, v114
    dd 0xcc350000, 0x0202e701, 0xcc330082, 0x060a0552    ; 00f3c: v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[82:97], v[2:17], v[130:137], v1, v115
    dd 0x7e020241    ; 00f4c: v_mov_b32_e32 v1, s65
    dd 0xd8d80004, 0x1c000032    ; 00f50: ds_load_b32 v28, v50 offset:4
    dd 0xd8e00400, 0x1a000033    ; 00f58: ds_load_2addr_stride64_b32 v[26:27], v51 offset1:4
    dd 0xdbfc11e0, 0x4e000076    ; 00f60: ds_load_b128 v[78:81], v118 offset:4576
    dd 0xdbfc11c0, 0x4a000076    ; 00f68: ds_load_b128 v[74:77], v118 offset:4544
    dd 0xdbfc11a0, 0x46000076    ; 00f70: ds_load_b128 v[70:73], v118 offset:4512
    dd 0xdbfc1180, 0x42000076    ; 00f78: ds_load_b128 v[66:69], v118 offset:4480
    dd 0xdbfc33e0, 0x16000076    ; 00f80: ds_load_b128 v[22:25], v118 offset:13280
    dd 0xdbfc33c0, 0x12000076    ; 00f88: ds_load_b128 v[18:21], v118 offset:13248
    dd 0xdbfc22e0, 0x5e000076    ; 00f90: ds_load_b128 v[94:97], v118 offset:8928
    dd 0xdbfc22c0, 0x5a000076    ; 00f98: ds_load_b128 v[90:93], v118 offset:8896
    dd 0xdbfc22a0, 0x56000076    ; 00fa0: ds_load_b128 v[86:89], v118 offset:8864
    dd 0xdbfc2280, 0x52000076    ; 00fa8: ds_load_b128 v[82:85], v118 offset:8832
    dd 0xd8e00c08, 0x02000033    ; 00fb0: ds_load_2addr_stride64_b32 v[2:3], v51 offset0:8 offset1:12
    dd 0xdbfc33a0, 0x0e000076    ; 00fb8: ds_load_b128 v[14:17], v118 offset:13216
    dd 0xdbfc3380, 0x0a000076    ; 00fc0: ds_load_b128 v[10:13], v118 offset:13184
    dd 0xbfc6000e    ; 00fc8: s_wait_dscnt 0xe
    dd 0xd8d80004, 0x01000001    ; 00fcc: ds_load_b32 v1, v1 offset:4
    dd 0xbf860001    ; 00fd4: s_set_vgpr_msb 1
    dd 0xdbfc1e00, 0x3e000029    ; 00fd8: ds_load_b128 v[62:65], v41 /*v297*/ offset:7680
    dd 0xdbfc1c00, 0x3a000029    ; 00fe0: ds_load_b128 v[58:61], v41 /*v297*/ offset:7168
    dd 0xdbfc1a00, 0x36000029    ; 00fe8: ds_load_b128 v[54:57], v41 /*v297*/ offset:6656
    dd 0xdbfc1800, 0x32000029    ; 00ff0: ds_load_b128 v[50:53], v41 /*v297*/ offset:6144
    dd 0xbf860100    ; 00ff8: s_set_vgpr_msb 0x100
    dd 0xbfc60004    ; 00ffc: s_wait_dscnt 0x4
    dd 0xd8d80004, 0x04000078    ; 01000: ds_load_b32 v4, v120 offset:4
    dd 0xbf860001    ; 01008: s_set_vgpr_msb 1
    dd 0xdbfc2e00, 0x7e000029    ; 0100c: ds_load_b128 v[126:129], v41 /*v297*/ offset:11776
    dd 0xdbfc2c00, 0x7a000029    ; 01014: ds_load_b128 v[122:125], v41 /*v297*/ offset:11264
    dd 0xbf860150    ; 0101c: s_set_vgpr_msb 0x150
    dd 0xcc350000, 0x0202351c, 0xcc33001a, 0x046a4562    ; 01020: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33] /*v[282:289]*/, v[98:113], v[34:49], v[26:33] /*v[282:289]*/, v28, v26
    dd 0xbf865001    ; 01030: s_set_vgpr_msb 0x5001
    dd 0xdbfc2a00, 0x76000029    ; 01034: ds_load_b128 v[118:121], v41 /*v297*/ offset:10752
    dd 0xdbfc2800, 0x72000029    ; 0103c: ds_load_b128 v[114:117], v41 /*v297*/ offset:10240
    dd 0xbf860100    ; 01044: s_set_vgpr_msb 0x100
    dd 0xbfc60004    ; 01048: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0202371c, 0xcc3300f2, 0x07ca8562    ; 0104c: v_wmma_scale_f32_16x16x128_f8f6f4 v[242:249], v[98:113], v[66:81], v[242:249], v28, v27
    dd 0xcc350000, 0x0202051c, 0xcc3300ca, 0x072aa562    ; 0105c: v_wmma_scale_f32_16x16x128_f8f6f4 v[202:209], v[98:113], v[82:97], v[202:209], v28, v2
    dd 0xcc350000, 0x0202071c, 0xcc3300a2, 0x068a1562    ; 0106c: v_wmma_scale_f32_16x16x128_f8f6f4 v[162:169], v[98:113], v[10:25], v[162:169], v28, v3
    dd 0xbf860001    ; 0107c: s_set_vgpr_msb 1
    dd 0xd8d80004, 0x0500002a    ; 01080: ds_load_b32 v5, v42 /*v298*/ offset:4
    dd 0xdbfc3e00, 0x6e000029    ; 01088: ds_load_b128 v[110:113], v41 /*v297*/ offset:15872
    dd 0xdbfc3c00, 0x6a000029    ; 01090: ds_load_b128 v[106:109], v41 /*v297*/ offset:15360
    dd 0xdbfc3a00, 0x66000029    ; 01098: ds_load_b128 v[102:105], v41 /*v297*/ offset:14848
    dd 0xdbfc3800, 0x62000029    ; 010a0: ds_load_b128 v[98:101], v41 /*v297*/ offset:14336
    dd 0xbf860100    ; 010a8: s_set_vgpr_msb 0x100
    dd 0xbfc60004    ; 010ac: s_wait_dscnt 0x4
    dd 0xbf860050    ; 010b0: s_set_vgpr_msb 0x50
    dd 0xcc350000, 0x02023501, 0xcc330012, 0x044a4532    ; 010b4: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25] /*v[274:281]*/, v[50:65], v[34:49], v[18:25] /*v[274:281]*/, v1, v26
    dd 0xbf865000    ; 010c4: s_set_vgpr_msb 0x5000
    dd 0xcc350000, 0x02023701, 0xcc3300ea, 0x07aa8532    ; 010c8: v_wmma_scale_f32_16x16x128_f8f6f4 v[234:241], v[50:65], v[66:81], v[234:241], v1, v27
    dd 0xcc350000, 0x02020501, 0xcc3300c2, 0x070aa532    ; 010d8: v_wmma_scale_f32_16x16x128_f8f6f4 v[194:201], v[50:65], v[82:97], v[194:201], v1, v2
    dd 0xcc350000, 0x02020701, 0xcc33009a, 0x066a1532    ; 010e8: v_wmma_scale_f32_16x16x128_f8f6f4 v[154:161], v[50:65], v[10:25], v[154:161], v1, v3
    dd 0xbf860001    ; 010f8: s_set_vgpr_msb 1
    dd 0xd8d80004, 0x0100002b    ; 010fc: ds_load_b32 v1, v43 /*v299*/ offset:4
    dd 0xdbfc4e00, 0x3e000029    ; 01104: ds_load_b128 v[62:65], v41 /*v297*/ offset:19968
    dd 0xdbfc4c00, 0x3a000029    ; 0110c: ds_load_b128 v[58:61], v41 /*v297*/ offset:19456
    dd 0xdbfc4a00, 0x36000029    ; 01114: ds_load_b128 v[54:57], v41 /*v297*/ offset:18944
    dd 0xdbfc4800, 0x32000029    ; 0111c: ds_load_b128 v[50:53], v41 /*v297*/ offset:18432
    dd 0xbf860100    ; 01124: s_set_vgpr_msb 0x100
    dd 0xbfc60004    ; 01128: s_wait_dscnt 0x4
    dd 0xbf860050    ; 0112c: s_set_vgpr_msb 0x50
    dd 0xcc350000, 0x02023504, 0xcc33000a, 0x042a4572    ; 01130: v_wmma_scale_f32_16x16x128_f8f6f4 v[10:17] /*v[266:273]*/, v[114:129], v[34:49], v[10:17] /*v[266:273]*/, v4, v26
    dd 0xbfc60000    ; 01140: s_wait_dscnt 0x0
    dd 0xbf865000    ; 01144: s_set_vgpr_msb 0x5000
    dd 0xcc350000, 0x02023704, 0xcc3300e2, 0x078a8572    ; 01148: v_wmma_scale_f32_16x16x128_f8f6f4 v[226:233], v[114:129], v[66:81], v[226:233], v4, v27
    dd 0xcc350000, 0x02020504, 0xcc3300ba, 0x06eaa572    ; 01158: v_wmma_scale_f32_16x16x128_f8f6f4 v[186:193], v[114:129], v[82:97], v[186:193], v4, v2
    dd 0xcc350000, 0x02020704, 0xcc330092, 0x064a1572    ; 01168: v_wmma_scale_f32_16x16x128_f8f6f4 v[146:153], v[114:129], v[10:25], v[146:153], v4, v3
    dd 0xbf860050    ; 01178: s_set_vgpr_msb 0x50
    dd 0xcc350000, 0x02023505, 0xcc330002, 0x040a4562    ; 0117c: v_wmma_scale_f32_16x16x128_f8f6f4 v[2:9] /*v[258:265]*/, v[98:113], v[34:49], v[2:9] /*v[258:265]*/, v5, v26
    dd 0xbf865000    ; 0118c: s_set_vgpr_msb 0x5000
    dd 0xcc350000, 0x02023705, 0xcc3300da, 0x076a8562    ; 01190: v_wmma_scale_f32_16x16x128_f8f6f4 v[218:225], v[98:113], v[66:81], v[218:225], v5, v27
    dd 0xcc350000, 0x02020505, 0xcc3300b2, 0x06caa562    ; 011a0: v_wmma_scale_f32_16x16x128_f8f6f4 v[178:185], v[98:113], v[82:97], v[178:185], v5, v2
    dd 0xcc350000, 0x02020705, 0xcc33008a, 0x062a1562    ; 011b0: v_wmma_scale_f32_16x16x128_f8f6f4 v[138:145], v[98:113], v[10:25], v[138:145], v5, v3
    dd 0xbfa2fde1    ; 011c0: s_cbranch_scc1 64993
    dd 0xbe9b1e3d    ; 011c4: s_not_b32 s27, s61
    dd 0x8b357e35    ; 011c8: s_and_b32 s53, s53, exec_lo
    dd 0x98258725    ; 011cc: s_cselect_b32 s37, s37, 7
    dd 0x811b1b25    ; 011d0: s_add_co_i32 s27, s37, s27
    dd 0xbea500c1    ; 011d4: s_mov_b32 s37, -1
    dd 0xbf08811b    ; 011d8: s_cmp_gt_u32 s27, 1
    dd 0xbfa2000b    ; 011dc: s_cbranch_scc1 11
    dd 0xbf06811b    ; 011e0: s_cmp_eq_u32 s27, 1
    dd 0xbe9b00c1    ; 011e4: s_mov_b32 s27, -1
    dd 0xbfa20002    ; 011e8: s_cbranch_scc1 2
    dd 0xbe9b0080    ; 011ec: s_mov_b32 s27, 0
    dd 0xbfcb0000    ; 011f0: s_wait_tensorcnt 0x0
    dd 0x8b1b7e1b    ; 011f4: s_and_b32 s27, s27, exec_lo
    dd 0x981b8081    ; 011f8: s_cselect_b32 s27, 1, 0
    dd 0xbf07811b    ; 011fc: s_cmp_lg_u32 s27, 1
    dd 0xbfa20001    ; 01200: s_cbranch_scc1 1
    dd 0xbfcb0001    ; 01204: s_wait_tensorcnt 0x1
    dd 0xbea50080    ; 01208: s_mov_b32 s37, 0
    dd 0x8b1b7e25    ; 0120c: s_and_b32 s27, s37, exec_lo
    dd 0x981b8081    ; 01210: s_cselect_b32 s27, 1, 0
    dd 0xbf07811b    ; 01214: s_cmp_lg_u32 s27, 1
    dd 0xbfa2fdca    ; 01218: s_cbranch_scc1 64970
    dd 0xbfcb0002    ; 0121c: s_wait_tensorcnt 0x2
    dd 0xbfa0fdc8    ; 01220: s_branch 64968
    dd 0xbf068080    ; 01224: s_cmp_eq_u32 0, 0
    dd 0xbfcb0000    ; 01228: s_wait_tensorcnt 0x0
    dd 0xbe804fc1    ; 0122c: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 01230: s_barrier_wait 0xffff
    dd 0x98018081    ; 01234: s_cselect_b32 s1, 1, 0
    dd 0xbf078101    ; 01238: s_cmp_lg_u32 s1, 1
    dd 0xbfa20001    ; 0123c: s_cbranch_scc1 1
    dd 0xbe804ec3    ; 01240: s_barrier_signal -3
    dd 0xbf94fffd    ; 01244: s_barrier_wait 0xfffd
    dd 0xbe804ec1    ; 01248: s_barrier_signal -1
    dd 0x8b6a0f7e    ; 0124c: s_and_b32 vcc_lo, exec_lo, s15
    dd 0xbf94ffff    ; 01250: s_barrier_wait 0xffff
    dd 0xbfa30e98    ; 01254: s_cbranch_vccz 3736
    dd 0xbf860004    ; 01258: s_set_vgpr_msb 4
    dd 0xcf412028, 0x00250022, 0x02542401    ; 0125c: v_dual_add_nc_u32 v1, s40, v37 /*v293*/ :: v_dual_bitop2_b32 v2, s34, v36 /*v292*/ bitop3:0x54
    dd 0xbf08ff21, 0x0000007f    ; 01268: s_cmp_gt_u32 s33, 0x7f
    dd 0xbf860400    ; 01270: s_set_vgpr_msb 0x400
    dd 0x32060081    ; 01274: v_lshrrev_b32_e32 v3, 1, v0
    dd 0x980f80c1    ; 01278: s_cselect_b32 s15, -1, 0
    dd 0xbf0aff21, 0x00000080    ; 0127c: s_cmp_lt_u32 s33, 0x80
    dd 0xb8000050    ; 01284: s_mulk_i32 s0, 0x50
    dd 0x980280c1    ; 01288: s_cselect_b32 s2, -1, 0
    dd 0x8100000e    ; 0128c: s_add_co_i32 s0, s14, s0
    dd 0x7c98042e    ; 01290: v_cmp_gt_u32_e32 vcc_lo, s46, v2
    dd 0xbf11800c    ; 01294: s_cmp_lg_u64 s[12:13], 0
    dd 0xbe810080    ; 01298: s_mov_b32 s1, 0
    dd 0x36080688    ; 0129c: v_and_b32_e32 v4, 8, v3
    dd 0x980380c1    ; 012a0: s_cselect_b32 s3, -1, 0
    dd 0x84808200    ; 012a4: s_lshl_b64 s[0:1], s[0:1], 2
    dd 0xa980000c    ; 012a8: s_add_nc_u64 s[0:1], s[12:13], s[0:1]
    dd 0x8c0d6a0f    ; 012ac: s_or_b32 s13, s15, vcc_lo
    dd 0xbe8c200d    ; 012b0: s_and_saveexec_b32 s12, s13
    dd 0xbfa5026b    ; 012b4: s_cbranch_execz 619
    dd 0xd6fa0002, 0x02020431    ; 012b8: v_mad_nc_u64_u32 v[2:3], s49, v2, 0
    dd 0x8b0d7e03    ; 012c0: s_and_b32 s13, s3, exec_lo
    dd 0x980d8081    ; 012c4: s_cselect_b32 s13, 1, 0
    dd 0xbf07810d    ; 012c8: s_cmp_lg_u32 s13, 1
    dd 0xd6520002, 0x00010502    ; 012cc: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0xbfa20016    ; 012d4: s_cbranch_scc1 22
    dd 0xca220080, 0x07060882    ; 012d8: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v4
    dd 0x501c0d02    ; 012e0: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 012e4: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000100e    ; 012e8: global_load_b128 v[6:9], v[14:15], off offset:16
    dd 0xee05c07c, 0x0000000a, 0x0000000e    ; 012f4: global_load_b128 v[10:13], v[14:15], off
    dd 0xbf860041    ; 01300: s_set_vgpr_msb 0x41
    dd 0xbfc00001    ; 01304: s_wait_loadcnt 0x1
    dd 0xcc29401e, 0x1a020d1e    ; 01308: v_pk_add_f32 v[30:31] /*v[286:287]*/, v[30:31] /*v[286:287]*/, v[6:7]
    dd 0xcc294020, 0x1a021120    ; 01310: v_pk_add_f32 v[32:33] /*v[288:289]*/, v[32:33] /*v[288:289]*/, v[8:9]
    dd 0xbfc00000    ; 01318: s_wait_loadcnt 0x0
    dd 0xcc29401c, 0x1a02191c    ; 0131c: v_pk_add_f32 v[28:29] /*v[284:285]*/, v[28:29] /*v[284:285]*/, v[12:13]
    dd 0xcc29401a, 0x1a02151a    ; 01324: v_pk_add_f32 v[26:27] /*v[282:283]*/, v[26:27] /*v[282:283]*/, v[10:11]
    dd 0xbf864100    ; 0132c: s_set_vgpr_msb 0x4100
    dd 0xbf860001    ; 01330: s_set_vgpr_msb 1
    dd 0xd6100005, 0x0205211a    ; 01334: v_bfe_u32 v5, v26 /*v282*/, 16, 1
    dd 0xd6100006, 0x0205211b    ; 0133c: v_bfe_u32 v6, v27 /*v283*/, 16, 1
    dd 0xd6100007, 0x0205211c    ; 01344: v_bfe_u32 v7, v28 /*v284*/, 16, 1
    dd 0xd6100008, 0x0205211d    ; 0134c: v_bfe_u32 v8, v29 /*v285*/, 16, 1
    dd 0xd6100009, 0x0205211e    ; 01354: v_bfe_u32 v9, v30 /*v286*/, 16, 1
    dd 0xd6550005, 0x03fe0b1a, 0x00007fff    ; 0135c: v_add3_u32 v5, v26 /*v282*/, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d1b, 0x00007fff    ; 01368: v_add3_u32 v6, v27 /*v283*/, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f1c, 0x00007fff    ; 01374: v_add3_u32 v7, v28 /*v284*/, v7, 0x7fff
    dd 0xd6550008, 0x03fe111d, 0x00007fff    ; 01380: v_add3_u32 v8, v29 /*v285*/, v8, 0x7fff
    dd 0xd610000d, 0x02052121    ; 0138c: v_bfe_u32 v13, v33 /*v289*/, 16, 1
    dd 0xbe8d00ff, 0xffff0000    ; 01394: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x0005000d, 0x0a400605    ; 0139c: v_dual_lshrrev_b32 v5, 16, v5 :: v_dual_bitop2_b32 v10, s13, v6 bitop3:0x40
    dd 0x8b0d7e03    ; 013a8: s_and_b32 s13, s3, exec_lo
    dd 0x980d8081    ; 013ac: s_cselect_b32 s13, 1, 0
    dd 0xbf07810d    ; 013b0: s_cmp_lg_u32 s13, 1
    dd 0x7c9a0aff, 0x00008000    ; 013b4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0xcf549090, 0x00070080, 0x0b6a0507    ; 013bc: v_dual_lshrrev_b32 v7, 16, v7 :: v_dual_cndmask_b32 v11, 0, v5, vcc_lo
    dd 0x7c820cff, 0x8000ffff    ; 013c8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0xd6550005, 0x03fe131e, 0x00007fff    ; 013d0: v_add3_u32 v5, v30 /*v286*/, v9, 0x7fff
    dd 0xd6100009, 0x0205211f    ; 013dc: v_bfe_u32 v9, v31 /*v287*/, 16, 1
    dd 0xbe8d00ff, 0xffff0000    ; 013e4: s_mov_b32 s13, 0xffff0000
    dd 0xcf252080, 0x6a0a000d, 0x0c400806    ; 013ec: v_dual_cndmask_b32 v6, 0, v10, vcc_lo :: v_dual_bitop2_b32 v12, s13, v8 bitop3:0x40
    dd 0x7c9a0eff, 0x00008000    ; 013f8: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v7
    dd 0xd610000a, 0x02052120    ; 01400: v_bfe_u32 v10, v32 /*v288*/, 16, 1
    dd 0x320a0a90    ; 01408: v_lshrrev_b32_e32 v5, 16, v5
    dd 0xd6550009, 0x03fe131f, 0x00007fff    ; 0140c: v_add3_u32 v9, v31 /*v287*/, v9, 0x7fff
    dd 0x020e0e80    ; 01418: v_cndmask_b32_e32 v7, 0, v7, vcc_lo
    dd 0x7c8210ff, 0x8000ffff    ; 0141c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v8
    dd 0xd655000a, 0x03fe1520, 0x00007fff    ; 01424: v_add3_u32 v10, v32 /*v288*/, v10, 0x7fff
    dd 0xbf860100    ; 01430: s_set_vgpr_msb 0x100
    dd 0xcf252080, 0x6a0c010b, 0x06540608    ; 01434: v_dual_cndmask_b32 v8, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v11, v6 bitop3:0x54
    dd 0x7c9a0aff, 0x00008000    ; 01440: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0xbf860001    ; 01448: s_set_vgpr_msb 1
    dd 0xd655000c, 0x03fe1b21, 0x00007fff    ; 0144c: v_add3_u32 v12, v33 /*v289*/, v13, 0x7fff
    dd 0xbe8d00ff, 0xffff0000    ; 01458: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x000a000d, 0x0d40090a    ; 01460: v_dual_lshrrev_b32 v10, 16, v10 :: v_dual_bitop2_b32 v13, s13, v9 bitop3:0x40
    dd 0xbf860100    ; 0146c: s_set_vgpr_msb 0x100
    dd 0xcf252080, 0x6a050107, 0x0754080e    ; 01470: v_dual_cndmask_b32 v14, 0, v5, vcc_lo :: v_dual_bitop2_b32 v7, v7, v8 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 0147c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0xbe8d00ff, 0xffff0000    ; 01484: s_mov_b32 s13, 0xffff0000
    dd 0xcf252080, 0x6a0d000d, 0x05400c09    ; 0148c: v_dual_cndmask_b32 v9, 0, v13, vcc_lo :: v_dual_bitop2_b32 v5, s13, v12 bitop3:0x40
    dd 0x7c9a14ff, 0x00008000    ; 01498: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xcf252080, 0x6a0a010e, 0x0854090a    ; 014a0: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v8, v14, v9 bitop3:0x54
    dd 0x7c8218ff, 0x8000ffff    ; 014ac: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v12
    dd 0x02180a80    ; 014b4: v_cndmask_b32_e32 v12, 0, v5, vcc_lo
    dd 0xbf860001    ; 014b8: s_set_vgpr_msb 1
    dd 0xd60b0005, 0x0405ff24, 0x00000150    ; 014bc: v_mad_u32_u24 v5, v36 /*v292*/, 0x150, v1
    dd 0xbf860100    ; 014c8: s_set_vgpr_msb 0x100
    dd 0x3812190a    ; 014cc: v_or_b32_e32 v9, v10, v12
    dd 0xdb7c0000, 0x00000605    ; 014d0: ds_store_b128 v5, v[6:9]
    dd 0xbfa20016    ; 014d8: s_cbranch_scc1 22
    dd 0xca220080, 0x07060882    ; 014dc: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v4
    dd 0x501c0d02    ; 014e4: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 014e8: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000500e    ; 014ec: global_load_b128 v[6:9], v[14:15], off offset:80
    dd 0xee05c07c, 0x0000000a, 0x0000400e    ; 014f8: global_load_b128 v[10:13], v[14:15], off offset:64
    dd 0xbf860041    ; 01504: s_set_vgpr_msb 0x41
    dd 0xbfc00001    ; 01508: s_wait_loadcnt 0x1
    dd 0xcc294016, 0x1a020d16    ; 0150c: v_pk_add_f32 v[22:23] /*v[278:279]*/, v[22:23] /*v[278:279]*/, v[6:7]
    dd 0xcc294018, 0x1a021118    ; 01514: v_pk_add_f32 v[24:25] /*v[280:281]*/, v[24:25] /*v[280:281]*/, v[8:9]
    dd 0xbfc00000    ; 0151c: s_wait_loadcnt 0x0
    dd 0xcc294014, 0x1a021914    ; 01520: v_pk_add_f32 v[20:21] /*v[276:277]*/, v[20:21] /*v[276:277]*/, v[12:13]
    dd 0xcc294012, 0x1a021512    ; 01528: v_pk_add_f32 v[18:19] /*v[274:275]*/, v[18:19] /*v[274:275]*/, v[10:11]
    dd 0xbf864100    ; 01530: s_set_vgpr_msb 0x4100
    dd 0xbf860001    ; 01534: s_set_vgpr_msb 1
    dd 0xd6100006, 0x02052112    ; 01538: v_bfe_u32 v6, v18 /*v274*/, 16, 1
    dd 0xd6100007, 0x02052113    ; 01540: v_bfe_u32 v7, v19 /*v275*/, 16, 1
    dd 0xd6100008, 0x02052114    ; 01548: v_bfe_u32 v8, v20 /*v276*/, 16, 1
    dd 0xd6100009, 0x02052115    ; 01550: v_bfe_u32 v9, v21 /*v277*/, 16, 1
    dd 0xd610000a, 0x02052116    ; 01558: v_bfe_u32 v10, v22 /*v278*/, 16, 1
    dd 0xd6550006, 0x03fe0d12, 0x00007fff    ; 01560: v_add3_u32 v6, v18 /*v274*/, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f13, 0x00007fff    ; 0156c: v_add3_u32 v7, v19 /*v275*/, v7, 0x7fff
    dd 0xd6550008, 0x03fe1114, 0x00007fff    ; 01578: v_add3_u32 v8, v20 /*v276*/, v8, 0x7fff
    dd 0xd6550009, 0x03fe1315, 0x00007fff    ; 01584: v_add3_u32 v9, v21 /*v277*/, v9, 0x7fff
    dd 0xd655000a, 0x03fe1516, 0x00007fff    ; 01590: v_add3_u32 v10, v22 /*v278*/, v10, 0x7fff
    dd 0xbe8d00ff, 0xffff0000    ; 0159c: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x0006000d, 0x0b400706    ; 015a4: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v11, s13, v7 bitop3:0x40
    dd 0xd610000c, 0x02052118    ; 015b0: v_bfe_u32 v12, v24 /*v280*/, 16, 1
    dd 0xbe8d00ff, 0xffff0000    ; 015b8: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x000a000d, 0x0d40090a    ; 015c0: v_dual_lshrrev_b32 v10, 16, v10 :: v_dual_bitop2_b32 v13, s13, v9 bitop3:0x40
    dd 0x7c9a0cff, 0x00008000    ; 015cc: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x32101090    ; 015d4: v_lshrrev_b32_e32 v8, 16, v8
    dd 0xd610000e, 0x02052119    ; 015d8: v_bfe_u32 v14, v25 /*v281*/, 16, 1
    dd 0xd655000c, 0x03fe1918, 0x00007fff    ; 015e0: v_add3_u32 v12, v24 /*v280*/, v12, 0x7fff
    dd 0x8b0d7e03    ; 015ec: s_and_b32 s13, s3, exec_lo
    dd 0x020c0c80    ; 015f0: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 015f4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x980d8081    ; 015fc: s_cselect_b32 s13, 1, 0
    dd 0xbf07810d    ; 01600: s_cmp_lg_u32 s13, 1
    dd 0x020e1680    ; 01604: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 01608: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xd610000b, 0x02052117    ; 01610: v_bfe_u32 v11, v23 /*v279*/, 16, 1
    dd 0x02101080    ; 01618: v_cndmask_b32_e32 v8, 0, v8, vcc_lo
    dd 0x7c8212ff, 0x8000ffff    ; 0161c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0xd655000b, 0x03fe1717, 0x00007fff    ; 01624: v_add3_u32 v11, v23 /*v279*/, v11, 0x7fff
    dd 0xbf860100    ; 01630: s_set_vgpr_msb 0x100
    dd 0xcf252080, 0x6a0d0106, 0x06540709    ; 01634: v_dual_cndmask_b32 v9, 0, v13, vcc_lo :: v_dual_bitop2_b32 v6, v6, v7 bitop3:0x54
    dd 0x7c9a14ff, 0x00008000    ; 01640: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xbf860001    ; 01648: s_set_vgpr_msb 1
    dd 0xd655000d, 0x03fe1d19, 0x00007fff    ; 0164c: v_add3_u32 v13, v25 /*v281*/, v14, 0x7fff
    dd 0xbe8d00ff, 0xffff0000    ; 01658: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x000c000d, 0x0e400b0c    ; 01660: v_dual_lshrrev_b32 v12, 16, v12 :: v_dual_bitop2_b32 v14, s13, v11 bitop3:0x40
    dd 0xbf860100    ; 0166c: s_set_vgpr_msb 0x100
    dd 0xcf252080, 0x6a0a0108, 0x0754090a    ; 01670: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v7, v8, v9 bitop3:0x54
    dd 0x7c8216ff, 0x8000ffff    ; 0167c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v11
    dd 0xbe8d00ff, 0xffff0000    ; 01684: s_mov_b32 s13, 0xffff0000
    dd 0xcf252080, 0x6a0e000d, 0x0f400d0b    ; 0168c: v_dual_cndmask_b32 v11, 0, v14, vcc_lo :: v_dual_bitop2_b32 v15, s13, v13 bitop3:0x40
    dd 0x7c9a18ff, 0x00008000    ; 01698: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v12
    dd 0xcf252080, 0x6a0c010a, 0x08540b0c    ; 016a0: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v8, v10, v11 bitop3:0x54
    dd 0x7c821aff, 0x8000ffff    ; 016ac: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v13
    dd 0x021a1e80    ; 016b4: v_cndmask_b32_e32 v13, 0, v15, vcc_lo
    dd 0x38121b0c    ; 016b8: v_or_b32_e32 v9, v12, v13
    dd 0xdb7c0020, 0x00000605    ; 016bc: ds_store_b128 v5, v[6:9] offset:32
    dd 0xbfa20016    ; 016c4: s_cbranch_scc1 22
    dd 0xca220080, 0x07060882    ; 016c8: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v4
    dd 0x501c0d02    ; 016d0: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 016d4: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000900e    ; 016d8: global_load_b128 v[6:9], v[14:15], off offset:144
    dd 0xee05c07c, 0x0000000a, 0x0000800e    ; 016e4: global_load_b128 v[10:13], v[14:15], off offset:128
    dd 0xbf860041    ; 016f0: s_set_vgpr_msb 0x41
    dd 0xbfc00001    ; 016f4: s_wait_loadcnt 0x1
    dd 0xcc29400e, 0x1a020d0e    ; 016f8: v_pk_add_f32 v[14:15] /*v[270:271]*/, v[14:15] /*v[270:271]*/, v[6:7]
    dd 0xcc294010, 0x1a021110    ; 01700: v_pk_add_f32 v[16:17] /*v[272:273]*/, v[16:17] /*v[272:273]*/, v[8:9]
    dd 0xbfc00000    ; 01708: s_wait_loadcnt 0x0
    dd 0xcc29400c, 0x1a02190c    ; 0170c: v_pk_add_f32 v[12:13] /*v[268:269]*/, v[12:13] /*v[268:269]*/, v[12:13]
    dd 0xcc29400a, 0x1a02150a    ; 01714: v_pk_add_f32 v[10:11] /*v[266:267]*/, v[10:11] /*v[266:267]*/, v[10:11]
    dd 0xbf864100    ; 0171c: s_set_vgpr_msb 0x4100
    dd 0xbf860001    ; 01720: s_set_vgpr_msb 1
    dd 0xd6100006, 0x0205210a    ; 01724: v_bfe_u32 v6, v10 /*v266*/, 16, 1
    dd 0xd6100007, 0x0205210b    ; 0172c: v_bfe_u32 v7, v11 /*v267*/, 16, 1
    dd 0xd6100008, 0x0205210c    ; 01734: v_bfe_u32 v8, v12 /*v268*/, 16, 1
    dd 0xd6100009, 0x0205210d    ; 0173c: v_bfe_u32 v9, v13 /*v269*/, 16, 1
    dd 0xd610000a, 0x0205210e    ; 01744: v_bfe_u32 v10, v14 /*v270*/, 16, 1
    dd 0xd6550006, 0x03fe0d0a, 0x00007fff    ; 0174c: v_add3_u32 v6, v10 /*v266*/, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f0b, 0x00007fff    ; 01758: v_add3_u32 v7, v11 /*v267*/, v7, 0x7fff
    dd 0xd6550008, 0x03fe110c, 0x00007fff    ; 01764: v_add3_u32 v8, v12 /*v268*/, v8, 0x7fff
    dd 0xd6550009, 0x03fe130d, 0x00007fff    ; 01770: v_add3_u32 v9, v13 /*v269*/, v9, 0x7fff
    dd 0xd655000a, 0x03fe150e, 0x00007fff    ; 0177c: v_add3_u32 v10, v14 /*v270*/, v10, 0x7fff
    dd 0xbe8d00ff, 0xffff0000    ; 01788: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x0006000d, 0x0b400706    ; 01790: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v11, s13, v7 bitop3:0x40
    dd 0xd610000c, 0x02052110    ; 0179c: v_bfe_u32 v12, v16 /*v272*/, 16, 1
    dd 0xbe8d00ff, 0xffff0000    ; 017a4: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x000a000d, 0x0d40090a    ; 017ac: v_dual_lshrrev_b32 v10, 16, v10 :: v_dual_bitop2_b32 v13, s13, v9 bitop3:0x40
    dd 0x7c9a0cff, 0x00008000    ; 017b8: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x32101090    ; 017c0: v_lshrrev_b32_e32 v8, 16, v8
    dd 0xd610000e, 0x02052111    ; 017c4: v_bfe_u32 v14, v17 /*v273*/, 16, 1
    dd 0xd655000c, 0x03fe1910, 0x00007fff    ; 017cc: v_add3_u32 v12, v16 /*v272*/, v12, 0x7fff
    dd 0x8b0d7e03    ; 017d8: s_and_b32 s13, s3, exec_lo
    dd 0x020c0c80    ; 017dc: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 017e0: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x980d8081    ; 017e8: s_cselect_b32 s13, 1, 0
    dd 0xbf07810d    ; 017ec: s_cmp_lg_u32 s13, 1
    dd 0x020e1680    ; 017f0: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 017f4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xd610000b, 0x0205210f    ; 017fc: v_bfe_u32 v11, v15 /*v271*/, 16, 1
    dd 0x02101080    ; 01804: v_cndmask_b32_e32 v8, 0, v8, vcc_lo
    dd 0x7c8212ff, 0x8000ffff    ; 01808: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0xd655000b, 0x03fe170f, 0x00007fff    ; 01810: v_add3_u32 v11, v15 /*v271*/, v11, 0x7fff
    dd 0xbf860100    ; 0181c: s_set_vgpr_msb 0x100
    dd 0xcf252080, 0x6a0d0106, 0x06540709    ; 01820: v_dual_cndmask_b32 v9, 0, v13, vcc_lo :: v_dual_bitop2_b32 v6, v6, v7 bitop3:0x54
    dd 0x7c9a14ff, 0x00008000    ; 0182c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xbf860001    ; 01834: s_set_vgpr_msb 1
    dd 0xd655000d, 0x03fe1d11, 0x00007fff    ; 01838: v_add3_u32 v13, v17 /*v273*/, v14, 0x7fff
    dd 0xbe8d00ff, 0xffff0000    ; 01844: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x000c000d, 0x0e400b0c    ; 0184c: v_dual_lshrrev_b32 v12, 16, v12 :: v_dual_bitop2_b32 v14, s13, v11 bitop3:0x40
    dd 0xbf860100    ; 01858: s_set_vgpr_msb 0x100
    dd 0xcf252080, 0x6a0a0108, 0x0754090a    ; 0185c: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v7, v8, v9 bitop3:0x54
    dd 0x7c8216ff, 0x8000ffff    ; 01868: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v11
    dd 0xbe8d00ff, 0xffff0000    ; 01870: s_mov_b32 s13, 0xffff0000
    dd 0xcf252080, 0x6a0e000d, 0x0f400d0b    ; 01878: v_dual_cndmask_b32 v11, 0, v14, vcc_lo :: v_dual_bitop2_b32 v15, s13, v13 bitop3:0x40
    dd 0x7c9a18ff, 0x00008000    ; 01884: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v12
    dd 0xcf252080, 0x6a0c010a, 0x08540b0c    ; 0188c: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v8, v10, v11 bitop3:0x54
    dd 0x7c821aff, 0x8000ffff    ; 01898: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v13
    dd 0x021a1e80    ; 018a0: v_cndmask_b32_e32 v13, 0, v15, vcc_lo
    dd 0x38121b0c    ; 018a4: v_or_b32_e32 v9, v12, v13
    dd 0xdb7c0040, 0x00000605    ; 018a8: ds_store_b128 v5, v[6:9] offset:64
    dd 0xbfa20016    ; 018b0: s_cbranch_scc1 22
    dd 0xca220080, 0x07060882    ; 018b4: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v4
    dd 0x501c0d02    ; 018bc: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 018c0: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000d00e    ; 018c4: global_load_b128 v[6:9], v[14:15], off offset:208
    dd 0xee05c07c, 0x0000000a, 0x0000c00e    ; 018d0: global_load_b128 v[10:13], v[14:15], off offset:192
    dd 0xbf860041    ; 018dc: s_set_vgpr_msb 0x41
    dd 0xbfc00001    ; 018e0: s_wait_loadcnt 0x1
    dd 0xcc294006, 0x1a020d06    ; 018e4: v_pk_add_f32 v[6:7] /*v[262:263]*/, v[6:7] /*v[262:263]*/, v[6:7]
    dd 0xcc294008, 0x1a021108    ; 018ec: v_pk_add_f32 v[8:9] /*v[264:265]*/, v[8:9] /*v[264:265]*/, v[8:9]
    dd 0xbfc00000    ; 018f4: s_wait_loadcnt 0x0
    dd 0xcc294004, 0x1a021904    ; 018f8: v_pk_add_f32 v[4:5] /*v[260:261]*/, v[4:5] /*v[260:261]*/, v[12:13]
    dd 0xcc294002, 0x1a021502    ; 01900: v_pk_add_f32 v[2:3] /*v[258:259]*/, v[2:3] /*v[258:259]*/, v[10:11]
    dd 0xbf864100    ; 01908: s_set_vgpr_msb 0x4100
    dd 0xbf860001    ; 0190c: s_set_vgpr_msb 1
    dd 0xd6100006, 0x02052102    ; 01910: v_bfe_u32 v6, v2 /*v258*/, 16, 1
    dd 0xd6100007, 0x02052103    ; 01918: v_bfe_u32 v7, v3 /*v259*/, 16, 1
    dd 0xd6100008, 0x02052104    ; 01920: v_bfe_u32 v8, v4 /*v260*/, 16, 1
    dd 0xd6100009, 0x02052105    ; 01928: v_bfe_u32 v9, v5 /*v261*/, 16, 1
    dd 0xd610000a, 0x02052106    ; 01930: v_bfe_u32 v10, v6 /*v262*/, 16, 1
    dd 0xd6550006, 0x03fe0d02, 0x00007fff    ; 01938: v_add3_u32 v6, v2 /*v258*/, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f03, 0x00007fff    ; 01944: v_add3_u32 v7, v3 /*v259*/, v7, 0x7fff
    dd 0xd6550008, 0x03fe1104, 0x00007fff    ; 01950: v_add3_u32 v8, v4 /*v260*/, v8, 0x7fff
    dd 0xd6550009, 0x03fe1305, 0x00007fff    ; 0195c: v_add3_u32 v9, v5 /*v261*/, v9, 0x7fff
    dd 0xd655000a, 0x03fe1506, 0x00007fff    ; 01968: v_add3_u32 v10, v6 /*v262*/, v10, 0x7fff
    dd 0xbe8d00ff, 0xffff0000    ; 01974: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x0006000d, 0x0b400706    ; 0197c: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v11, s13, v7 bitop3:0x40
    dd 0xd610000c, 0x02052108    ; 01988: v_bfe_u32 v12, v8 /*v264*/, 16, 1
    dd 0xbe8d00ff, 0xffff0000    ; 01990: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x000a000d, 0x0d40090a    ; 01998: v_dual_lshrrev_b32 v10, 16, v10 :: v_dual_bitop2_b32 v13, s13, v9 bitop3:0x40
    dd 0x7c9a0cff, 0x00008000    ; 019a4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x32101090    ; 019ac: v_lshrrev_b32_e32 v8, 16, v8
    dd 0xd610000e, 0x02052109    ; 019b0: v_bfe_u32 v14, v9 /*v265*/, 16, 1
    dd 0xd655000c, 0x03fe1908, 0x00007fff    ; 019b8: v_add3_u32 v12, v8 /*v264*/, v12, 0x7fff
    dd 0x8b0d7e03    ; 019c4: s_and_b32 s13, s3, exec_lo
    dd 0x020c0c80    ; 019c8: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 019cc: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x980d8081    ; 019d4: s_cselect_b32 s13, 1, 0
    dd 0xbf07810d    ; 019d8: s_cmp_lg_u32 s13, 1
    dd 0x020e1680    ; 019dc: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 019e0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xd610000b, 0x02052107    ; 019e8: v_bfe_u32 v11, v7 /*v263*/, 16, 1
    dd 0x02101080    ; 019f0: v_cndmask_b32_e32 v8, 0, v8, vcc_lo
    dd 0x7c8212ff, 0x8000ffff    ; 019f4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0xd655000b, 0x03fe1707, 0x00007fff    ; 019fc: v_add3_u32 v11, v7 /*v263*/, v11, 0x7fff
    dd 0xbf860100    ; 01a08: s_set_vgpr_msb 0x100
    dd 0xcf252080, 0x6a0d0106, 0x06540709    ; 01a0c: v_dual_cndmask_b32 v9, 0, v13, vcc_lo :: v_dual_bitop2_b32 v6, v6, v7 bitop3:0x54
    dd 0x7c9a14ff, 0x00008000    ; 01a18: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xbf860001    ; 01a20: s_set_vgpr_msb 1
    dd 0xd655000d, 0x03fe1d09, 0x00007fff    ; 01a24: v_add3_u32 v13, v9 /*v265*/, v14, 0x7fff
    dd 0xbe8d00ff, 0xffff0000    ; 01a30: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x000c000d, 0x0e400b0c    ; 01a38: v_dual_lshrrev_b32 v12, 16, v12 :: v_dual_bitop2_b32 v14, s13, v11 bitop3:0x40
    dd 0xbf860100    ; 01a44: s_set_vgpr_msb 0x100
    dd 0xcf252080, 0x6a0a0108, 0x0754090a    ; 01a48: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v7, v8, v9 bitop3:0x54
    dd 0x7c8216ff, 0x8000ffff    ; 01a54: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v11
    dd 0xbe8d00ff, 0xffff0000    ; 01a5c: s_mov_b32 s13, 0xffff0000
    dd 0xcf252080, 0x6a0e000d, 0x0f400d0b    ; 01a64: v_dual_cndmask_b32 v11, 0, v14, vcc_lo :: v_dual_bitop2_b32 v15, s13, v13 bitop3:0x40
    dd 0x7c9a18ff, 0x00008000    ; 01a70: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v12
    dd 0xcf252080, 0x6a0c010a, 0x08540b0c    ; 01a78: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v8, v10, v11 bitop3:0x54
    dd 0x7c821aff, 0x8000ffff    ; 01a84: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v13
    dd 0x021a1e80    ; 01a8c: v_cndmask_b32_e32 v13, 0, v15, vcc_lo
    dd 0x38121b0c    ; 01a90: v_or_b32_e32 v9, v12, v13
    dd 0xdb7c0060, 0x00000605    ; 01a94: ds_store_b128 v5, v[6:9] offset:96
    dd 0xbfa20016    ; 01a9c: s_cbranch_scc1 22
    dd 0xca220080, 0x07060882    ; 01aa0: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v4
    dd 0x50040d02    ; 01aa8: v_add_nc_u64_e32 v[2:3], v[2:3], v[6:7]
    dd 0xbf850001    ; 01aac: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x00011002    ; 01ab0: global_load_b128 v[6:9], v[2:3], off offset:272
    dd 0xee05c07c, 0x0000000a, 0x00010002    ; 01abc: global_load_b128 v[10:13], v[2:3], off offset:256
    dd 0xbfc00001    ; 01ac8: s_wait_loadcnt 0x1
    dd 0xcc2940fe, 0x1a020dfe    ; 01acc: v_pk_add_f32 v[254:255], v[254:255], v[6:7]
    dd 0xbf860041    ; 01ad4: s_set_vgpr_msb 0x41
    dd 0xcc294000, 0x1a021100    ; 01ad8: v_pk_add_f32 v[0:1] /*v[256:257]*/, v[0:1] /*v[256:257]*/, v[8:9]
    dd 0xbf864100    ; 01ae0: s_set_vgpr_msb 0x4100
    dd 0xbfc00000    ; 01ae4: s_wait_loadcnt 0x0
    dd 0xcc2940fc, 0x1a0219fc    ; 01ae8: v_pk_add_f32 v[252:253], v[252:253], v[12:13]
    dd 0xcc2940fa, 0x1a0215fa    ; 01af0: v_pk_add_f32 v[250:251], v[250:251], v[10:11]
    dd 0xd6100002, 0x020521fa    ; 01af8: v_bfe_u32 v2, v250, 16, 1
    dd 0xd6100003, 0x020521fb    ; 01b00: v_bfe_u32 v3, v251, 16, 1
    dd 0xd6100006, 0x020521fc    ; 01b08: v_bfe_u32 v6, v252, 16, 1
    dd 0xd6100007, 0x020521fd    ; 01b10: v_bfe_u32 v7, v253, 16, 1
    dd 0xd6100008, 0x020521fe    ; 01b18: v_bfe_u32 v8, v254, 16, 1
    dd 0xd6550002, 0x03fe05fa, 0x00007fff    ; 01b20: v_add3_u32 v2, v250, v2, 0x7fff
    dd 0xd6550003, 0x03fe07fb, 0x00007fff    ; 01b2c: v_add3_u32 v3, v251, v3, 0x7fff
    dd 0xd6550006, 0x03fe0dfc, 0x00007fff    ; 01b38: v_add3_u32 v6, v252, v6, 0x7fff
    dd 0xd6550007, 0x03fe0ffd, 0x00007fff    ; 01b44: v_add3_u32 v7, v253, v7, 0x7fff
    dd 0xd6550008, 0x03fe11fe, 0x00007fff    ; 01b50: v_add3_u32 v8, v254, v8, 0x7fff
    dd 0xbe8d00ff, 0xffff0000    ; 01b5c: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x0002000d, 0x09400302    ; 01b64: v_dual_lshrrev_b32 v2, 16, v2 :: v_dual_bitop2_b32 v9, s13, v3 bitop3:0x40
    dd 0xbf860001    ; 01b70: s_set_vgpr_msb 1
    dd 0xd610000a, 0x02052100    ; 01b74: v_bfe_u32 v10, v0 /*v256*/, 16, 1
    dd 0xd610000c, 0x02052101    ; 01b7c: v_bfe_u32 v12, v1 /*v257*/, 16, 1
    dd 0x36160eff, 0xffff0000    ; 01b84: v_and_b32_e32 v11, 0xffff0000, v7
    dd 0x7c9a04ff, 0x00008000    ; 01b8c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32101090    ; 01b94: v_lshrrev_b32_e32 v8, 16, v8
    dd 0xd655000a, 0x03fe1500, 0x00007fff    ; 01b98: v_add3_u32 v10, v0 /*v256*/, v10, 0x7fff
    dd 0x02040480    ; 01ba4: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 01ba8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xca6a1280, 0x03060c90    ; 01bb0: v_dual_cndmask_b32 v3, 0, v9 :: v_dual_lshrrev_b32 v6, 16, v6
    dd 0x7c9a0cff, 0x00008000    ; 01bb8: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x02120c80    ; 01bc0: v_cndmask_b32_e32 v9, 0, v6, vcc_lo
    dd 0xbf860100    ; 01bc4: s_set_vgpr_msb 0x100
    dd 0xd6100006, 0x020521ff    ; 01bc8: v_bfe_u32 v6, v255, 16, 1
    dd 0x7c820eff, 0x8000ffff    ; 01bd0: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xd6550006, 0x03fe0dff, 0x00007fff    ; 01bd8: v_add3_u32 v6, v255, v6, 0x7fff
    dd 0x020e1680    ; 01be4: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 01be8: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xbf860001    ; 01bf0: s_set_vgpr_msb 1
    dd 0xd655000b, 0x03fe1901, 0x00007fff    ; 01bf4: v_add3_u32 v11, v1 /*v257*/, v12, 0x7fff
    dd 0x32141490    ; 01c00: v_lshrrev_b32_e32 v10, 16, v10
    dd 0x36180cff, 0xffff0000    ; 01c04: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0xbf860100    ; 01c0c: s_set_vgpr_msb 0x100
    dd 0xcf252080, 0x6a080109, 0x07540708    ; 01c10: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v7, v9, v7 bitop3:0x54
    dd 0x7c820cff, 0x8000ffff    ; 01c1c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0x361a16ff, 0xffff0000    ; 01c24: v_and_b32_e32 v13, 0xffff0000, v11
    dd 0xcf252080, 0x6a0c0102, 0x0654030c    ; 01c2c: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v2, v3 bitop3:0x54
    dd 0x7c9a14ff, 0x00008000    ; 01c38: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xcf252080, 0x6a0a0108, 0x08540c0a    ; 01c40: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v8, v8, v12 bitop3:0x54
    dd 0x7c8216ff, 0x8000ffff    ; 01c4c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v11
    dd 0x02161a80    ; 01c54: v_cndmask_b32_e32 v11, 0, v13, vcc_lo
    dd 0x3812170a    ; 01c58: v_or_b32_e32 v9, v10, v11
    dd 0xdb7c0080, 0x00000605    ; 01c5c: ds_store_b128 v5, v[6:9] offset:128
    dd 0x8c7e0c7e    ; 01c64: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbf860001    ; 01c68: s_set_vgpr_msb 1
    dd 0xd6580002, 0x02404524    ; 01c6c: v_or3_b32 v2, v36 /*v292*/, s34, 16
    dd 0x7c98042e    ; 01c74: v_cmp_gt_u32_e32 vcc_lo, s46, v2
    dd 0x8c0d6a0f    ; 01c78: s_or_b32 s13, s15, vcc_lo
    dd 0xbe8c200d    ; 01c7c: s_and_saveexec_b32 s12, s13
    dd 0xbf860100    ; 01c80: s_set_vgpr_msb 0x100
    dd 0xbfa5024d    ; 01c84: s_cbranch_execz 589
    dd 0xd6fa0002, 0x02020431    ; 01c88: v_mad_nc_u64_u32 v[2:3], s49, v2, 0
    dd 0x8b0d7e03    ; 01c90: s_and_b32 s13, s3, exec_lo
    dd 0x980d8081    ; 01c94: s_cselect_b32 s13, 1, 0
    dd 0xbf07810d    ; 01c98: s_cmp_lg_u32 s13, 1
    dd 0xd6520002, 0x00010502    ; 01c9c: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0xbfa20014    ; 01ca4: s_cbranch_scc1 20
    dd 0xca220080, 0x07060882    ; 01ca8: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v4
    dd 0x501c0d02    ; 01cb0: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 01cb4: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000100e    ; 01cb8: global_load_b128 v[6:9], v[14:15], off offset:16
    dd 0xee05c07c, 0x0000000a, 0x0000000e    ; 01cc4: global_load_b128 v[10:13], v[14:15], off
    dd 0xbfc00001    ; 01cd0: s_wait_loadcnt 0x1
    dd 0xcc2940f6, 0x1a020df6    ; 01cd4: v_pk_add_f32 v[246:247], v[246:247], v[6:7]
    dd 0xcc2940f8, 0x1a0211f8    ; 01cdc: v_pk_add_f32 v[248:249], v[248:249], v[8:9]
    dd 0xbfc00000    ; 01ce4: s_wait_loadcnt 0x0
    dd 0xcc2940f4, 0x1a0219f4    ; 01ce8: v_pk_add_f32 v[244:245], v[244:245], v[12:13]
    dd 0xcc2940f2, 0x1a0215f2    ; 01cf0: v_pk_add_f32 v[242:243], v[242:243], v[10:11]
    dd 0xd6100005, 0x020521f2    ; 01cf8: v_bfe_u32 v5, v242, 16, 1
    dd 0xd6100006, 0x020521f3    ; 01d00: v_bfe_u32 v6, v243, 16, 1
    dd 0xd6100007, 0x020521f4    ; 01d08: v_bfe_u32 v7, v244, 16, 1
    dd 0xd6100008, 0x020521f5    ; 01d10: v_bfe_u32 v8, v245, 16, 1
    dd 0xd6100009, 0x020521f6    ; 01d18: v_bfe_u32 v9, v246, 16, 1
    dd 0xd6550005, 0x03fe0bf2, 0x00007fff    ; 01d20: v_add3_u32 v5, v242, v5, 0x7fff
    dd 0xd6550006, 0x03fe0df3, 0x00007fff    ; 01d2c: v_add3_u32 v6, v243, v6, 0x7fff
    dd 0xd6550007, 0x03fe0ff4, 0x00007fff    ; 01d38: v_add3_u32 v7, v244, v7, 0x7fff
    dd 0xd6550008, 0x03fe11f5, 0x00007fff    ; 01d44: v_add3_u32 v8, v245, v8, 0x7fff
    dd 0xd610000d, 0x020521f9    ; 01d50: v_bfe_u32 v13, v249, 16, 1
    dd 0xbe8d00ff, 0xffff0000    ; 01d58: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x0005000d, 0x0a400605    ; 01d60: v_dual_lshrrev_b32 v5, 16, v5 :: v_dual_bitop2_b32 v10, s13, v6 bitop3:0x40
    dd 0x8b0d7e03    ; 01d6c: s_and_b32 s13, s3, exec_lo
    dd 0x980d8081    ; 01d70: s_cselect_b32 s13, 1, 0
    dd 0xbf07810d    ; 01d74: s_cmp_lg_u32 s13, 1
    dd 0x7c9a0aff, 0x00008000    ; 01d78: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0xcf549090, 0x00070080, 0x0b6a0507    ; 01d80: v_dual_lshrrev_b32 v7, 16, v7 :: v_dual_cndmask_b32 v11, 0, v5, vcc_lo
    dd 0x7c820cff, 0x8000ffff    ; 01d8c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0xd6550005, 0x03fe13f6, 0x00007fff    ; 01d94: v_add3_u32 v5, v246, v9, 0x7fff
    dd 0xd6100009, 0x020521f7    ; 01da0: v_bfe_u32 v9, v247, 16, 1
    dd 0xbe8d00ff, 0xffff0000    ; 01da8: s_mov_b32 s13, 0xffff0000
    dd 0xcf252080, 0x6a0a000d, 0x0c400806    ; 01db0: v_dual_cndmask_b32 v6, 0, v10, vcc_lo :: v_dual_bitop2_b32 v12, s13, v8 bitop3:0x40
    dd 0x7c9a0eff, 0x00008000    ; 01dbc: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v7
    dd 0xd610000a, 0x020521f8    ; 01dc4: v_bfe_u32 v10, v248, 16, 1
    dd 0x320a0a90    ; 01dcc: v_lshrrev_b32_e32 v5, 16, v5
    dd 0xd6550009, 0x03fe13f7, 0x00007fff    ; 01dd0: v_add3_u32 v9, v247, v9, 0x7fff
    dd 0x020e0e80    ; 01ddc: v_cndmask_b32_e32 v7, 0, v7, vcc_lo
    dd 0x7c8210ff, 0x8000ffff    ; 01de0: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v8
    dd 0xd655000a, 0x03fe15f8, 0x00007fff    ; 01de8: v_add3_u32 v10, v248, v10, 0x7fff
    dd 0xcf252080, 0x6a0c010b, 0x06540608    ; 01df4: v_dual_cndmask_b32 v8, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v11, v6 bitop3:0x54
    dd 0x7c9a0aff, 0x00008000    ; 01e00: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0xd655000c, 0x03fe1bf9, 0x00007fff    ; 01e08: v_add3_u32 v12, v249, v13, 0x7fff
    dd 0xbe8d00ff, 0xffff0000    ; 01e14: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x000a000d, 0x0d40090a    ; 01e1c: v_dual_lshrrev_b32 v10, 16, v10 :: v_dual_bitop2_b32 v13, s13, v9 bitop3:0x40
    dd 0xcf252080, 0x6a050107, 0x0754080e    ; 01e28: v_dual_cndmask_b32 v14, 0, v5, vcc_lo :: v_dual_bitop2_b32 v7, v7, v8 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 01e34: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0xbe8d00ff, 0xffff0000    ; 01e3c: s_mov_b32 s13, 0xffff0000
    dd 0xcf252080, 0x6a0d000d, 0x05400c09    ; 01e44: v_dual_cndmask_b32 v9, 0, v13, vcc_lo :: v_dual_bitop2_b32 v5, s13, v12 bitop3:0x40
    dd 0x7c9a14ff, 0x00008000    ; 01e50: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xcf252080, 0x6a0a010e, 0x0854090a    ; 01e58: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v8, v14, v9 bitop3:0x54
    dd 0x7c8218ff, 0x8000ffff    ; 01e64: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v12
    dd 0x02180a80    ; 01e6c: v_cndmask_b32_e32 v12, 0, v5, vcc_lo
    dd 0xbf860001    ; 01e70: s_set_vgpr_msb 1
    dd 0xd60b0005, 0x0405ff24, 0x00000150    ; 01e74: v_mad_u32_u24 v5, v36 /*v292*/, 0x150, v1
    dd 0xbf860100    ; 01e80: s_set_vgpr_msb 0x100
    dd 0x3812190a    ; 01e84: v_or_b32_e32 v9, v10, v12
    dd 0xdb7c1500, 0x00000605    ; 01e88: ds_store_b128 v5, v[6:9] offset:5376
    dd 0xbfa20014    ; 01e90: s_cbranch_scc1 20
    dd 0xca220080, 0x07060882    ; 01e94: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v4
    dd 0x501c0d02    ; 01e9c: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 01ea0: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000500e    ; 01ea4: global_load_b128 v[6:9], v[14:15], off offset:80
    dd 0xee05c07c, 0x0000000a, 0x0000400e    ; 01eb0: global_load_b128 v[10:13], v[14:15], off offset:64
    dd 0xbfc00001    ; 01ebc: s_wait_loadcnt 0x1
    dd 0xcc2940ee, 0x1a020dee    ; 01ec0: v_pk_add_f32 v[238:239], v[238:239], v[6:7]
    dd 0xcc2940f0, 0x1a0211f0    ; 01ec8: v_pk_add_f32 v[240:241], v[240:241], v[8:9]
    dd 0xbfc00000    ; 01ed0: s_wait_loadcnt 0x0
    dd 0xcc2940ec, 0x1a0219ec    ; 01ed4: v_pk_add_f32 v[236:237], v[236:237], v[12:13]
    dd 0xcc2940ea, 0x1a0215ea    ; 01edc: v_pk_add_f32 v[234:235], v[234:235], v[10:11]
    dd 0xd6100006, 0x020521ea    ; 01ee4: v_bfe_u32 v6, v234, 16, 1
    dd 0xd6100007, 0x020521eb    ; 01eec: v_bfe_u32 v7, v235, 16, 1
    dd 0xd6100008, 0x020521ec    ; 01ef4: v_bfe_u32 v8, v236, 16, 1
    dd 0xd6100009, 0x020521ed    ; 01efc: v_bfe_u32 v9, v237, 16, 1
    dd 0xd610000a, 0x020521ee    ; 01f04: v_bfe_u32 v10, v238, 16, 1
    dd 0xd6550006, 0x03fe0dea, 0x00007fff    ; 01f0c: v_add3_u32 v6, v234, v6, 0x7fff
    dd 0xd6550007, 0x03fe0feb, 0x00007fff    ; 01f18: v_add3_u32 v7, v235, v7, 0x7fff
    dd 0xd6550008, 0x03fe11ec, 0x00007fff    ; 01f24: v_add3_u32 v8, v236, v8, 0x7fff
    dd 0xd6550009, 0x03fe13ed, 0x00007fff    ; 01f30: v_add3_u32 v9, v237, v9, 0x7fff
    dd 0xd655000a, 0x03fe15ee, 0x00007fff    ; 01f3c: v_add3_u32 v10, v238, v10, 0x7fff
    dd 0xbe8d00ff, 0xffff0000    ; 01f48: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x0006000d, 0x0b400706    ; 01f50: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v11, s13, v7 bitop3:0x40
    dd 0xd610000c, 0x020521f0    ; 01f5c: v_bfe_u32 v12, v240, 16, 1
    dd 0xbe8d00ff, 0xffff0000    ; 01f64: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x000a000d, 0x0d40090a    ; 01f6c: v_dual_lshrrev_b32 v10, 16, v10 :: v_dual_bitop2_b32 v13, s13, v9 bitop3:0x40
    dd 0x7c9a0cff, 0x00008000    ; 01f78: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x32101090    ; 01f80: v_lshrrev_b32_e32 v8, 16, v8
    dd 0xd610000e, 0x020521f1    ; 01f84: v_bfe_u32 v14, v241, 16, 1
    dd 0xd655000c, 0x03fe19f0, 0x00007fff    ; 01f8c: v_add3_u32 v12, v240, v12, 0x7fff
    dd 0x8b0d7e03    ; 01f98: s_and_b32 s13, s3, exec_lo
    dd 0x020c0c80    ; 01f9c: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 01fa0: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x980d8081    ; 01fa8: s_cselect_b32 s13, 1, 0
    dd 0xbf07810d    ; 01fac: s_cmp_lg_u32 s13, 1
    dd 0x020e1680    ; 01fb0: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 01fb4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xd610000b, 0x020521ef    ; 01fbc: v_bfe_u32 v11, v239, 16, 1
    dd 0x02101080    ; 01fc4: v_cndmask_b32_e32 v8, 0, v8, vcc_lo
    dd 0x7c8212ff, 0x8000ffff    ; 01fc8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0xd655000b, 0x03fe17ef, 0x00007fff    ; 01fd0: v_add3_u32 v11, v239, v11, 0x7fff
    dd 0xcf252080, 0x6a0d0106, 0x06540709    ; 01fdc: v_dual_cndmask_b32 v9, 0, v13, vcc_lo :: v_dual_bitop2_b32 v6, v6, v7 bitop3:0x54
    dd 0x7c9a14ff, 0x00008000    ; 01fe8: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xd655000d, 0x03fe1df1, 0x00007fff    ; 01ff0: v_add3_u32 v13, v241, v14, 0x7fff
    dd 0xbe8d00ff, 0xffff0000    ; 01ffc: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x000c000d, 0x0e400b0c    ; 02004: v_dual_lshrrev_b32 v12, 16, v12 :: v_dual_bitop2_b32 v14, s13, v11 bitop3:0x40
    dd 0xcf252080, 0x6a0a0108, 0x0754090a    ; 02010: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v7, v8, v9 bitop3:0x54
    dd 0x7c8216ff, 0x8000ffff    ; 0201c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v11
    dd 0xbe8d00ff, 0xffff0000    ; 02024: s_mov_b32 s13, 0xffff0000
    dd 0xcf252080, 0x6a0e000d, 0x0f400d0b    ; 0202c: v_dual_cndmask_b32 v11, 0, v14, vcc_lo :: v_dual_bitop2_b32 v15, s13, v13 bitop3:0x40
    dd 0x7c9a18ff, 0x00008000    ; 02038: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v12
    dd 0xcf252080, 0x6a0c010a, 0x08540b0c    ; 02040: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v8, v10, v11 bitop3:0x54
    dd 0x7c821aff, 0x8000ffff    ; 0204c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v13
    dd 0x021a1e80    ; 02054: v_cndmask_b32_e32 v13, 0, v15, vcc_lo
    dd 0x38121b0c    ; 02058: v_or_b32_e32 v9, v12, v13
    dd 0xdb7c1520, 0x00000605    ; 0205c: ds_store_b128 v5, v[6:9] offset:5408
    dd 0xbfa20014    ; 02064: s_cbranch_scc1 20
    dd 0xca220080, 0x07060882    ; 02068: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v4
    dd 0x501c0d02    ; 02070: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 02074: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000900e    ; 02078: global_load_b128 v[6:9], v[14:15], off offset:144
    dd 0xee05c07c, 0x0000000a, 0x0000800e    ; 02084: global_load_b128 v[10:13], v[14:15], off offset:128
    dd 0xbfc00001    ; 02090: s_wait_loadcnt 0x1
    dd 0xcc2940e6, 0x1a020de6    ; 02094: v_pk_add_f32 v[230:231], v[230:231], v[6:7]
    dd 0xcc2940e8, 0x1a0211e8    ; 0209c: v_pk_add_f32 v[232:233], v[232:233], v[8:9]
    dd 0xbfc00000    ; 020a4: s_wait_loadcnt 0x0
    dd 0xcc2940e4, 0x1a0219e4    ; 020a8: v_pk_add_f32 v[228:229], v[228:229], v[12:13]
    dd 0xcc2940e2, 0x1a0215e2    ; 020b0: v_pk_add_f32 v[226:227], v[226:227], v[10:11]
    dd 0xd6100006, 0x020521e2    ; 020b8: v_bfe_u32 v6, v226, 16, 1
    dd 0xd6100007, 0x020521e3    ; 020c0: v_bfe_u32 v7, v227, 16, 1
    dd 0xd6100008, 0x020521e4    ; 020c8: v_bfe_u32 v8, v228, 16, 1
    dd 0xd6100009, 0x020521e5    ; 020d0: v_bfe_u32 v9, v229, 16, 1
    dd 0xd610000a, 0x020521e6    ; 020d8: v_bfe_u32 v10, v230, 16, 1
    dd 0xd6550006, 0x03fe0de2, 0x00007fff    ; 020e0: v_add3_u32 v6, v226, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fe3, 0x00007fff    ; 020ec: v_add3_u32 v7, v227, v7, 0x7fff
    dd 0xd6550008, 0x03fe11e4, 0x00007fff    ; 020f8: v_add3_u32 v8, v228, v8, 0x7fff
    dd 0xd6550009, 0x03fe13e5, 0x00007fff    ; 02104: v_add3_u32 v9, v229, v9, 0x7fff
    dd 0xd655000a, 0x03fe15e6, 0x00007fff    ; 02110: v_add3_u32 v10, v230, v10, 0x7fff
    dd 0xbe8d00ff, 0xffff0000    ; 0211c: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x0006000d, 0x0b400706    ; 02124: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v11, s13, v7 bitop3:0x40
    dd 0xd610000c, 0x020521e8    ; 02130: v_bfe_u32 v12, v232, 16, 1
    dd 0xbe8d00ff, 0xffff0000    ; 02138: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x000a000d, 0x0d40090a    ; 02140: v_dual_lshrrev_b32 v10, 16, v10 :: v_dual_bitop2_b32 v13, s13, v9 bitop3:0x40
    dd 0x7c9a0cff, 0x00008000    ; 0214c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x32101090    ; 02154: v_lshrrev_b32_e32 v8, 16, v8
    dd 0xd610000e, 0x020521e9    ; 02158: v_bfe_u32 v14, v233, 16, 1
    dd 0xd655000c, 0x03fe19e8, 0x00007fff    ; 02160: v_add3_u32 v12, v232, v12, 0x7fff
    dd 0x8b0d7e03    ; 0216c: s_and_b32 s13, s3, exec_lo
    dd 0x020c0c80    ; 02170: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 02174: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x980d8081    ; 0217c: s_cselect_b32 s13, 1, 0
    dd 0xbf07810d    ; 02180: s_cmp_lg_u32 s13, 1
    dd 0x020e1680    ; 02184: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 02188: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xd610000b, 0x020521e7    ; 02190: v_bfe_u32 v11, v231, 16, 1
    dd 0x02101080    ; 02198: v_cndmask_b32_e32 v8, 0, v8, vcc_lo
    dd 0x7c8212ff, 0x8000ffff    ; 0219c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0xd655000b, 0x03fe17e7, 0x00007fff    ; 021a4: v_add3_u32 v11, v231, v11, 0x7fff
    dd 0xcf252080, 0x6a0d0106, 0x06540709    ; 021b0: v_dual_cndmask_b32 v9, 0, v13, vcc_lo :: v_dual_bitop2_b32 v6, v6, v7 bitop3:0x54
    dd 0x7c9a14ff, 0x00008000    ; 021bc: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xd655000d, 0x03fe1de9, 0x00007fff    ; 021c4: v_add3_u32 v13, v233, v14, 0x7fff
    dd 0xbe8d00ff, 0xffff0000    ; 021d0: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x000c000d, 0x0e400b0c    ; 021d8: v_dual_lshrrev_b32 v12, 16, v12 :: v_dual_bitop2_b32 v14, s13, v11 bitop3:0x40
    dd 0xcf252080, 0x6a0a0108, 0x0754090a    ; 021e4: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v7, v8, v9 bitop3:0x54
    dd 0x7c8216ff, 0x8000ffff    ; 021f0: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v11
    dd 0xbe8d00ff, 0xffff0000    ; 021f8: s_mov_b32 s13, 0xffff0000
    dd 0xcf252080, 0x6a0e000d, 0x0f400d0b    ; 02200: v_dual_cndmask_b32 v11, 0, v14, vcc_lo :: v_dual_bitop2_b32 v15, s13, v13 bitop3:0x40
    dd 0x7c9a18ff, 0x00008000    ; 0220c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v12
    dd 0xcf252080, 0x6a0c010a, 0x08540b0c    ; 02214: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v8, v10, v11 bitop3:0x54
    dd 0x7c821aff, 0x8000ffff    ; 02220: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v13
    dd 0x021a1e80    ; 02228: v_cndmask_b32_e32 v13, 0, v15, vcc_lo
    dd 0x38121b0c    ; 0222c: v_or_b32_e32 v9, v12, v13
    dd 0xdb7c1540, 0x00000605    ; 02230: ds_store_b128 v5, v[6:9] offset:5440
    dd 0xbfa20014    ; 02238: s_cbranch_scc1 20
    dd 0xca220080, 0x07060882    ; 0223c: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v4
    dd 0x501c0d02    ; 02244: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 02248: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000d00e    ; 0224c: global_load_b128 v[6:9], v[14:15], off offset:208
    dd 0xee05c07c, 0x0000000a, 0x0000c00e    ; 02258: global_load_b128 v[10:13], v[14:15], off offset:192
    dd 0xbfc00001    ; 02264: s_wait_loadcnt 0x1
    dd 0xcc2940de, 0x1a020dde    ; 02268: v_pk_add_f32 v[222:223], v[222:223], v[6:7]
    dd 0xcc2940e0, 0x1a0211e0    ; 02270: v_pk_add_f32 v[224:225], v[224:225], v[8:9]
    dd 0xbfc00000    ; 02278: s_wait_loadcnt 0x0
    dd 0xcc2940dc, 0x1a0219dc    ; 0227c: v_pk_add_f32 v[220:221], v[220:221], v[12:13]
    dd 0xcc2940da, 0x1a0215da    ; 02284: v_pk_add_f32 v[218:219], v[218:219], v[10:11]
    dd 0xd6100006, 0x020521da    ; 0228c: v_bfe_u32 v6, v218, 16, 1
    dd 0xd6100007, 0x020521db    ; 02294: v_bfe_u32 v7, v219, 16, 1
    dd 0xd6100008, 0x020521dc    ; 0229c: v_bfe_u32 v8, v220, 16, 1
    dd 0xd6100009, 0x020521dd    ; 022a4: v_bfe_u32 v9, v221, 16, 1
    dd 0xd610000a, 0x020521de    ; 022ac: v_bfe_u32 v10, v222, 16, 1
    dd 0xd6550006, 0x03fe0dda, 0x00007fff    ; 022b4: v_add3_u32 v6, v218, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fdb, 0x00007fff    ; 022c0: v_add3_u32 v7, v219, v7, 0x7fff
    dd 0xd6550008, 0x03fe11dc, 0x00007fff    ; 022cc: v_add3_u32 v8, v220, v8, 0x7fff
    dd 0xd6550009, 0x03fe13dd, 0x00007fff    ; 022d8: v_add3_u32 v9, v221, v9, 0x7fff
    dd 0xd655000a, 0x03fe15de, 0x00007fff    ; 022e4: v_add3_u32 v10, v222, v10, 0x7fff
    dd 0xbe8d00ff, 0xffff0000    ; 022f0: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x0006000d, 0x0b400706    ; 022f8: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v11, s13, v7 bitop3:0x40
    dd 0xd610000c, 0x020521e0    ; 02304: v_bfe_u32 v12, v224, 16, 1
    dd 0xbe8d00ff, 0xffff0000    ; 0230c: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x000a000d, 0x0d40090a    ; 02314: v_dual_lshrrev_b32 v10, 16, v10 :: v_dual_bitop2_b32 v13, s13, v9 bitop3:0x40
    dd 0x7c9a0cff, 0x00008000    ; 02320: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x32101090    ; 02328: v_lshrrev_b32_e32 v8, 16, v8
    dd 0xd610000e, 0x020521e1    ; 0232c: v_bfe_u32 v14, v225, 16, 1
    dd 0xd655000c, 0x03fe19e0, 0x00007fff    ; 02334: v_add3_u32 v12, v224, v12, 0x7fff
    dd 0x8b0d7e03    ; 02340: s_and_b32 s13, s3, exec_lo
    dd 0x020c0c80    ; 02344: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 02348: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x980d8081    ; 02350: s_cselect_b32 s13, 1, 0
    dd 0xbf07810d    ; 02354: s_cmp_lg_u32 s13, 1
    dd 0x020e1680    ; 02358: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 0235c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xd610000b, 0x020521df    ; 02364: v_bfe_u32 v11, v223, 16, 1
    dd 0x02101080    ; 0236c: v_cndmask_b32_e32 v8, 0, v8, vcc_lo
    dd 0x7c8212ff, 0x8000ffff    ; 02370: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0xd655000b, 0x03fe17df, 0x00007fff    ; 02378: v_add3_u32 v11, v223, v11, 0x7fff
    dd 0xcf252080, 0x6a0d0106, 0x06540709    ; 02384: v_dual_cndmask_b32 v9, 0, v13, vcc_lo :: v_dual_bitop2_b32 v6, v6, v7 bitop3:0x54
    dd 0x7c9a14ff, 0x00008000    ; 02390: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xd655000d, 0x03fe1de1, 0x00007fff    ; 02398: v_add3_u32 v13, v225, v14, 0x7fff
    dd 0xbe8d00ff, 0xffff0000    ; 023a4: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x000c000d, 0x0e400b0c    ; 023ac: v_dual_lshrrev_b32 v12, 16, v12 :: v_dual_bitop2_b32 v14, s13, v11 bitop3:0x40
    dd 0xcf252080, 0x6a0a0108, 0x0754090a    ; 023b8: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v7, v8, v9 bitop3:0x54
    dd 0x7c8216ff, 0x8000ffff    ; 023c4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v11
    dd 0xbe8d00ff, 0xffff0000    ; 023cc: s_mov_b32 s13, 0xffff0000
    dd 0xcf252080, 0x6a0e000d, 0x0f400d0b    ; 023d4: v_dual_cndmask_b32 v11, 0, v14, vcc_lo :: v_dual_bitop2_b32 v15, s13, v13 bitop3:0x40
    dd 0x7c9a18ff, 0x00008000    ; 023e0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v12
    dd 0xcf252080, 0x6a0c010a, 0x08540b0c    ; 023e8: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v8, v10, v11 bitop3:0x54
    dd 0x7c821aff, 0x8000ffff    ; 023f4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v13
    dd 0x021a1e80    ; 023fc: v_cndmask_b32_e32 v13, 0, v15, vcc_lo
    dd 0x38121b0c    ; 02400: v_or_b32_e32 v9, v12, v13
    dd 0xdb7c1560, 0x00000605    ; 02404: ds_store_b128 v5, v[6:9] offset:5472
    dd 0xbfa20014    ; 0240c: s_cbranch_scc1 20
    dd 0xca220080, 0x07060882    ; 02410: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v4
    dd 0x50040d02    ; 02418: v_add_nc_u64_e32 v[2:3], v[2:3], v[6:7]
    dd 0xbf850001    ; 0241c: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x00011002    ; 02420: global_load_b128 v[6:9], v[2:3], off offset:272
    dd 0xee05c07c, 0x0000000a, 0x00010002    ; 0242c: global_load_b128 v[10:13], v[2:3], off offset:256
    dd 0xbfc00001    ; 02438: s_wait_loadcnt 0x1
    dd 0xcc2940d6, 0x1a020dd6    ; 0243c: v_pk_add_f32 v[214:215], v[214:215], v[6:7]
    dd 0xcc2940d8, 0x1a0211d8    ; 02444: v_pk_add_f32 v[216:217], v[216:217], v[8:9]
    dd 0xbfc00000    ; 0244c: s_wait_loadcnt 0x0
    dd 0xcc2940d4, 0x1a0219d4    ; 02450: v_pk_add_f32 v[212:213], v[212:213], v[12:13]
    dd 0xcc2940d2, 0x1a0215d2    ; 02458: v_pk_add_f32 v[210:211], v[210:211], v[10:11]
    dd 0xd6100002, 0x020521d2    ; 02460: v_bfe_u32 v2, v210, 16, 1
    dd 0xd6100003, 0x020521d3    ; 02468: v_bfe_u32 v3, v211, 16, 1
    dd 0xd6100006, 0x020521d4    ; 02470: v_bfe_u32 v6, v212, 16, 1
    dd 0xd6100007, 0x020521d5    ; 02478: v_bfe_u32 v7, v213, 16, 1
    dd 0xd6100008, 0x020521d6    ; 02480: v_bfe_u32 v8, v214, 16, 1
    dd 0xd6550002, 0x03fe05d2, 0x00007fff    ; 02488: v_add3_u32 v2, v210, v2, 0x7fff
    dd 0xd6550003, 0x03fe07d3, 0x00007fff    ; 02494: v_add3_u32 v3, v211, v3, 0x7fff
    dd 0xd6550006, 0x03fe0dd4, 0x00007fff    ; 024a0: v_add3_u32 v6, v212, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fd5, 0x00007fff    ; 024ac: v_add3_u32 v7, v213, v7, 0x7fff
    dd 0xd6550008, 0x03fe11d6, 0x00007fff    ; 024b8: v_add3_u32 v8, v214, v8, 0x7fff
    dd 0xbe8d00ff, 0xffff0000    ; 024c4: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x0002000d, 0x09400302    ; 024cc: v_dual_lshrrev_b32 v2, 16, v2 :: v_dual_bitop2_b32 v9, s13, v3 bitop3:0x40
    dd 0xd610000a, 0x020521d8    ; 024d8: v_bfe_u32 v10, v216, 16, 1
    dd 0xd610000c, 0x020521d9    ; 024e0: v_bfe_u32 v12, v217, 16, 1
    dd 0x36160eff, 0xffff0000    ; 024e8: v_and_b32_e32 v11, 0xffff0000, v7
    dd 0x7c9a04ff, 0x00008000    ; 024f0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32101090    ; 024f8: v_lshrrev_b32_e32 v8, 16, v8
    dd 0xd655000a, 0x03fe15d8, 0x00007fff    ; 024fc: v_add3_u32 v10, v216, v10, 0x7fff
    dd 0x02040480    ; 02508: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 0250c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xca6a1280, 0x03060c90    ; 02514: v_dual_cndmask_b32 v3, 0, v9 :: v_dual_lshrrev_b32 v6, 16, v6
    dd 0x7c9a0cff, 0x00008000    ; 0251c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x02120c80    ; 02524: v_cndmask_b32_e32 v9, 0, v6, vcc_lo
    dd 0xd6100006, 0x020521d7    ; 02528: v_bfe_u32 v6, v215, 16, 1
    dd 0x7c820eff, 0x8000ffff    ; 02530: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xd6550006, 0x03fe0dd7, 0x00007fff    ; 02538: v_add3_u32 v6, v215, v6, 0x7fff
    dd 0x020e1680    ; 02544: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 02548: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xd655000b, 0x03fe19d9, 0x00007fff    ; 02550: v_add3_u32 v11, v217, v12, 0x7fff
    dd 0x32141490    ; 0255c: v_lshrrev_b32_e32 v10, 16, v10
    dd 0x36180cff, 0xffff0000    ; 02560: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0xcf252080, 0x6a080109, 0x07540708    ; 02568: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v7, v9, v7 bitop3:0x54
    dd 0x7c820cff, 0x8000ffff    ; 02574: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0x361a16ff, 0xffff0000    ; 0257c: v_and_b32_e32 v13, 0xffff0000, v11
    dd 0xcf252080, 0x6a0c0102, 0x0654030c    ; 02584: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v2, v3 bitop3:0x54
    dd 0x7c9a14ff, 0x00008000    ; 02590: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xcf252080, 0x6a0a0108, 0x08540c0a    ; 02598: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v8, v8, v12 bitop3:0x54
    dd 0x7c8216ff, 0x8000ffff    ; 025a4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v11
    dd 0x02161a80    ; 025ac: v_cndmask_b32_e32 v11, 0, v13, vcc_lo
    dd 0x3812170a    ; 025b0: v_or_b32_e32 v9, v10, v11
    dd 0xdb7c1580, 0x00000605    ; 025b4: ds_store_b128 v5, v[6:9] offset:5504
    dd 0x8c7e0c7e    ; 025bc: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbf860001    ; 025c0: s_set_vgpr_msb 1
    dd 0xd6580002, 0x02804524    ; 025c4: v_or3_b32 v2, v36 /*v292*/, s34, 32
    dd 0x7c98042e    ; 025cc: v_cmp_gt_u32_e32 vcc_lo, s46, v2
    dd 0x8c0d6a0f    ; 025d0: s_or_b32 s13, s15, vcc_lo
    dd 0xbe8c200d    ; 025d4: s_and_saveexec_b32 s12, s13
    dd 0xbf860100    ; 025d8: s_set_vgpr_msb 0x100
    dd 0xbfa5024d    ; 025dc: s_cbranch_execz 589
    dd 0xd6fa0002, 0x02020431    ; 025e0: v_mad_nc_u64_u32 v[2:3], s49, v2, 0
    dd 0x8b0d7e03    ; 025e8: s_and_b32 s13, s3, exec_lo
    dd 0x980d8081    ; 025ec: s_cselect_b32 s13, 1, 0
    dd 0xbf07810d    ; 025f0: s_cmp_lg_u32 s13, 1
    dd 0xd6520002, 0x00010502    ; 025f4: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0xbfa20014    ; 025fc: s_cbranch_scc1 20
    dd 0xca220080, 0x07060882    ; 02600: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v4
    dd 0x501c0d02    ; 02608: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 0260c: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000100e    ; 02610: global_load_b128 v[6:9], v[14:15], off offset:16
    dd 0xee05c07c, 0x0000000a, 0x0000000e    ; 0261c: global_load_b128 v[10:13], v[14:15], off
    dd 0xbfc00001    ; 02628: s_wait_loadcnt 0x1
    dd 0xcc2940ce, 0x1a020dce    ; 0262c: v_pk_add_f32 v[206:207], v[206:207], v[6:7]
    dd 0xcc2940d0, 0x1a0211d0    ; 02634: v_pk_add_f32 v[208:209], v[208:209], v[8:9]
    dd 0xbfc00000    ; 0263c: s_wait_loadcnt 0x0
    dd 0xcc2940cc, 0x1a0219cc    ; 02640: v_pk_add_f32 v[204:205], v[204:205], v[12:13]
    dd 0xcc2940ca, 0x1a0215ca    ; 02648: v_pk_add_f32 v[202:203], v[202:203], v[10:11]
    dd 0xd6100005, 0x020521ca    ; 02650: v_bfe_u32 v5, v202, 16, 1
    dd 0xd6100006, 0x020521cb    ; 02658: v_bfe_u32 v6, v203, 16, 1
    dd 0xd6100007, 0x020521cc    ; 02660: v_bfe_u32 v7, v204, 16, 1
    dd 0xd6100008, 0x020521cd    ; 02668: v_bfe_u32 v8, v205, 16, 1
    dd 0xd6100009, 0x020521ce    ; 02670: v_bfe_u32 v9, v206, 16, 1
    dd 0xd6550005, 0x03fe0bca, 0x00007fff    ; 02678: v_add3_u32 v5, v202, v5, 0x7fff
    dd 0xd6550006, 0x03fe0dcb, 0x00007fff    ; 02684: v_add3_u32 v6, v203, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fcc, 0x00007fff    ; 02690: v_add3_u32 v7, v204, v7, 0x7fff
    dd 0xd6550008, 0x03fe11cd, 0x00007fff    ; 0269c: v_add3_u32 v8, v205, v8, 0x7fff
    dd 0xd610000d, 0x020521d1    ; 026a8: v_bfe_u32 v13, v209, 16, 1
    dd 0xbe8d00ff, 0xffff0000    ; 026b0: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x0005000d, 0x0a400605    ; 026b8: v_dual_lshrrev_b32 v5, 16, v5 :: v_dual_bitop2_b32 v10, s13, v6 bitop3:0x40
    dd 0x8b0d7e03    ; 026c4: s_and_b32 s13, s3, exec_lo
    dd 0x980d8081    ; 026c8: s_cselect_b32 s13, 1, 0
    dd 0xbf07810d    ; 026cc: s_cmp_lg_u32 s13, 1
    dd 0x7c9a0aff, 0x00008000    ; 026d0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0xcf549090, 0x00070080, 0x0b6a0507    ; 026d8: v_dual_lshrrev_b32 v7, 16, v7 :: v_dual_cndmask_b32 v11, 0, v5, vcc_lo
    dd 0x7c820cff, 0x8000ffff    ; 026e4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0xd6550005, 0x03fe13ce, 0x00007fff    ; 026ec: v_add3_u32 v5, v206, v9, 0x7fff
    dd 0xd6100009, 0x020521cf    ; 026f8: v_bfe_u32 v9, v207, 16, 1
    dd 0xbe8d00ff, 0xffff0000    ; 02700: s_mov_b32 s13, 0xffff0000
    dd 0xcf252080, 0x6a0a000d, 0x0c400806    ; 02708: v_dual_cndmask_b32 v6, 0, v10, vcc_lo :: v_dual_bitop2_b32 v12, s13, v8 bitop3:0x40
    dd 0x7c9a0eff, 0x00008000    ; 02714: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v7
    dd 0xd610000a, 0x020521d0    ; 0271c: v_bfe_u32 v10, v208, 16, 1
    dd 0x320a0a90    ; 02724: v_lshrrev_b32_e32 v5, 16, v5
    dd 0xd6550009, 0x03fe13cf, 0x00007fff    ; 02728: v_add3_u32 v9, v207, v9, 0x7fff
    dd 0x020e0e80    ; 02734: v_cndmask_b32_e32 v7, 0, v7, vcc_lo
    dd 0x7c8210ff, 0x8000ffff    ; 02738: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v8
    dd 0xd655000a, 0x03fe15d0, 0x00007fff    ; 02740: v_add3_u32 v10, v208, v10, 0x7fff
    dd 0xcf252080, 0x6a0c010b, 0x06540608    ; 0274c: v_dual_cndmask_b32 v8, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v11, v6 bitop3:0x54
    dd 0x7c9a0aff, 0x00008000    ; 02758: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0xd655000c, 0x03fe1bd1, 0x00007fff    ; 02760: v_add3_u32 v12, v209, v13, 0x7fff
    dd 0xbe8d00ff, 0xffff0000    ; 0276c: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x000a000d, 0x0d40090a    ; 02774: v_dual_lshrrev_b32 v10, 16, v10 :: v_dual_bitop2_b32 v13, s13, v9 bitop3:0x40
    dd 0xcf252080, 0x6a050107, 0x0754080e    ; 02780: v_dual_cndmask_b32 v14, 0, v5, vcc_lo :: v_dual_bitop2_b32 v7, v7, v8 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 0278c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0xbe8d00ff, 0xffff0000    ; 02794: s_mov_b32 s13, 0xffff0000
    dd 0xcf252080, 0x6a0d000d, 0x05400c09    ; 0279c: v_dual_cndmask_b32 v9, 0, v13, vcc_lo :: v_dual_bitop2_b32 v5, s13, v12 bitop3:0x40
    dd 0x7c9a14ff, 0x00008000    ; 027a8: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xcf252080, 0x6a0a010e, 0x0854090a    ; 027b0: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v8, v14, v9 bitop3:0x54
    dd 0x7c8218ff, 0x8000ffff    ; 027bc: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v12
    dd 0x02180a80    ; 027c4: v_cndmask_b32_e32 v12, 0, v5, vcc_lo
    dd 0xbf860001    ; 027c8: s_set_vgpr_msb 1
    dd 0xd60b0005, 0x0405ff24, 0x00000150    ; 027cc: v_mad_u32_u24 v5, v36 /*v292*/, 0x150, v1
    dd 0xbf860100    ; 027d8: s_set_vgpr_msb 0x100
    dd 0x3812190a    ; 027dc: v_or_b32_e32 v9, v10, v12
    dd 0xdb7c2a00, 0x00000605    ; 027e0: ds_store_b128 v5, v[6:9] offset:10752
    dd 0xbfa20014    ; 027e8: s_cbranch_scc1 20
    dd 0xca220080, 0x07060882    ; 027ec: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v4
    dd 0x501c0d02    ; 027f4: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 027f8: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000500e    ; 027fc: global_load_b128 v[6:9], v[14:15], off offset:80
    dd 0xee05c07c, 0x0000000a, 0x0000400e    ; 02808: global_load_b128 v[10:13], v[14:15], off offset:64
    dd 0xbfc00001    ; 02814: s_wait_loadcnt 0x1
    dd 0xcc2940c6, 0x1a020dc6    ; 02818: v_pk_add_f32 v[198:199], v[198:199], v[6:7]
    dd 0xcc2940c8, 0x1a0211c8    ; 02820: v_pk_add_f32 v[200:201], v[200:201], v[8:9]
    dd 0xbfc00000    ; 02828: s_wait_loadcnt 0x0
    dd 0xcc2940c4, 0x1a0219c4    ; 0282c: v_pk_add_f32 v[196:197], v[196:197], v[12:13]
    dd 0xcc2940c2, 0x1a0215c2    ; 02834: v_pk_add_f32 v[194:195], v[194:195], v[10:11]
    dd 0xd6100006, 0x020521c2    ; 0283c: v_bfe_u32 v6, v194, 16, 1
    dd 0xd6100007, 0x020521c3    ; 02844: v_bfe_u32 v7, v195, 16, 1
    dd 0xd6100008, 0x020521c4    ; 0284c: v_bfe_u32 v8, v196, 16, 1
    dd 0xd6100009, 0x020521c5    ; 02854: v_bfe_u32 v9, v197, 16, 1
    dd 0xd610000a, 0x020521c6    ; 0285c: v_bfe_u32 v10, v198, 16, 1
    dd 0xd6550006, 0x03fe0dc2, 0x00007fff    ; 02864: v_add3_u32 v6, v194, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fc3, 0x00007fff    ; 02870: v_add3_u32 v7, v195, v7, 0x7fff
    dd 0xd6550008, 0x03fe11c4, 0x00007fff    ; 0287c: v_add3_u32 v8, v196, v8, 0x7fff
    dd 0xd6550009, 0x03fe13c5, 0x00007fff    ; 02888: v_add3_u32 v9, v197, v9, 0x7fff
    dd 0xd655000a, 0x03fe15c6, 0x00007fff    ; 02894: v_add3_u32 v10, v198, v10, 0x7fff
    dd 0xbe8d00ff, 0xffff0000    ; 028a0: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x0006000d, 0x0b400706    ; 028a8: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v11, s13, v7 bitop3:0x40
    dd 0xd610000c, 0x020521c8    ; 028b4: v_bfe_u32 v12, v200, 16, 1
    dd 0xbe8d00ff, 0xffff0000    ; 028bc: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x000a000d, 0x0d40090a    ; 028c4: v_dual_lshrrev_b32 v10, 16, v10 :: v_dual_bitop2_b32 v13, s13, v9 bitop3:0x40
    dd 0x7c9a0cff, 0x00008000    ; 028d0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x32101090    ; 028d8: v_lshrrev_b32_e32 v8, 16, v8
    dd 0xd610000e, 0x020521c9    ; 028dc: v_bfe_u32 v14, v201, 16, 1
    dd 0xd655000c, 0x03fe19c8, 0x00007fff    ; 028e4: v_add3_u32 v12, v200, v12, 0x7fff
    dd 0x8b0d7e03    ; 028f0: s_and_b32 s13, s3, exec_lo
    dd 0x020c0c80    ; 028f4: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 028f8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x980d8081    ; 02900: s_cselect_b32 s13, 1, 0
    dd 0xbf07810d    ; 02904: s_cmp_lg_u32 s13, 1
    dd 0x020e1680    ; 02908: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 0290c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xd610000b, 0x020521c7    ; 02914: v_bfe_u32 v11, v199, 16, 1
    dd 0x02101080    ; 0291c: v_cndmask_b32_e32 v8, 0, v8, vcc_lo
    dd 0x7c8212ff, 0x8000ffff    ; 02920: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0xd655000b, 0x03fe17c7, 0x00007fff    ; 02928: v_add3_u32 v11, v199, v11, 0x7fff
    dd 0xcf252080, 0x6a0d0106, 0x06540709    ; 02934: v_dual_cndmask_b32 v9, 0, v13, vcc_lo :: v_dual_bitop2_b32 v6, v6, v7 bitop3:0x54
    dd 0x7c9a14ff, 0x00008000    ; 02940: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xd655000d, 0x03fe1dc9, 0x00007fff    ; 02948: v_add3_u32 v13, v201, v14, 0x7fff
    dd 0xbe8d00ff, 0xffff0000    ; 02954: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x000c000d, 0x0e400b0c    ; 0295c: v_dual_lshrrev_b32 v12, 16, v12 :: v_dual_bitop2_b32 v14, s13, v11 bitop3:0x40
    dd 0xcf252080, 0x6a0a0108, 0x0754090a    ; 02968: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v7, v8, v9 bitop3:0x54
    dd 0x7c8216ff, 0x8000ffff    ; 02974: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v11
    dd 0xbe8d00ff, 0xffff0000    ; 0297c: s_mov_b32 s13, 0xffff0000
    dd 0xcf252080, 0x6a0e000d, 0x0f400d0b    ; 02984: v_dual_cndmask_b32 v11, 0, v14, vcc_lo :: v_dual_bitop2_b32 v15, s13, v13 bitop3:0x40
    dd 0x7c9a18ff, 0x00008000    ; 02990: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v12
    dd 0xcf252080, 0x6a0c010a, 0x08540b0c    ; 02998: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v8, v10, v11 bitop3:0x54
    dd 0x7c821aff, 0x8000ffff    ; 029a4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v13
    dd 0x021a1e80    ; 029ac: v_cndmask_b32_e32 v13, 0, v15, vcc_lo
    dd 0x38121b0c    ; 029b0: v_or_b32_e32 v9, v12, v13
    dd 0xdb7c2a20, 0x00000605    ; 029b4: ds_store_b128 v5, v[6:9] offset:10784
    dd 0xbfa20014    ; 029bc: s_cbranch_scc1 20
    dd 0xca220080, 0x07060882    ; 029c0: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v4
    dd 0x501c0d02    ; 029c8: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 029cc: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000900e    ; 029d0: global_load_b128 v[6:9], v[14:15], off offset:144
    dd 0xee05c07c, 0x0000000a, 0x0000800e    ; 029dc: global_load_b128 v[10:13], v[14:15], off offset:128
    dd 0xbfc00001    ; 029e8: s_wait_loadcnt 0x1
    dd 0xcc2940be, 0x1a020dbe    ; 029ec: v_pk_add_f32 v[190:191], v[190:191], v[6:7]
    dd 0xcc2940c0, 0x1a0211c0    ; 029f4: v_pk_add_f32 v[192:193], v[192:193], v[8:9]
    dd 0xbfc00000    ; 029fc: s_wait_loadcnt 0x0
    dd 0xcc2940bc, 0x1a0219bc    ; 02a00: v_pk_add_f32 v[188:189], v[188:189], v[12:13]
    dd 0xcc2940ba, 0x1a0215ba    ; 02a08: v_pk_add_f32 v[186:187], v[186:187], v[10:11]
    dd 0xd6100006, 0x020521ba    ; 02a10: v_bfe_u32 v6, v186, 16, 1
    dd 0xd6100007, 0x020521bb    ; 02a18: v_bfe_u32 v7, v187, 16, 1
    dd 0xd6100008, 0x020521bc    ; 02a20: v_bfe_u32 v8, v188, 16, 1
    dd 0xd6100009, 0x020521bd    ; 02a28: v_bfe_u32 v9, v189, 16, 1
    dd 0xd610000a, 0x020521be    ; 02a30: v_bfe_u32 v10, v190, 16, 1
    dd 0xd6550006, 0x03fe0dba, 0x00007fff    ; 02a38: v_add3_u32 v6, v186, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fbb, 0x00007fff    ; 02a44: v_add3_u32 v7, v187, v7, 0x7fff
    dd 0xd6550008, 0x03fe11bc, 0x00007fff    ; 02a50: v_add3_u32 v8, v188, v8, 0x7fff
    dd 0xd6550009, 0x03fe13bd, 0x00007fff    ; 02a5c: v_add3_u32 v9, v189, v9, 0x7fff
    dd 0xd655000a, 0x03fe15be, 0x00007fff    ; 02a68: v_add3_u32 v10, v190, v10, 0x7fff
    dd 0xbe8d00ff, 0xffff0000    ; 02a74: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x0006000d, 0x0b400706    ; 02a7c: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v11, s13, v7 bitop3:0x40
    dd 0xd610000c, 0x020521c0    ; 02a88: v_bfe_u32 v12, v192, 16, 1
    dd 0xbe8d00ff, 0xffff0000    ; 02a90: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x000a000d, 0x0d40090a    ; 02a98: v_dual_lshrrev_b32 v10, 16, v10 :: v_dual_bitop2_b32 v13, s13, v9 bitop3:0x40
    dd 0x7c9a0cff, 0x00008000    ; 02aa4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x32101090    ; 02aac: v_lshrrev_b32_e32 v8, 16, v8
    dd 0xd610000e, 0x020521c1    ; 02ab0: v_bfe_u32 v14, v193, 16, 1
    dd 0xd655000c, 0x03fe19c0, 0x00007fff    ; 02ab8: v_add3_u32 v12, v192, v12, 0x7fff
    dd 0x8b0d7e03    ; 02ac4: s_and_b32 s13, s3, exec_lo
    dd 0x020c0c80    ; 02ac8: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 02acc: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x980d8081    ; 02ad4: s_cselect_b32 s13, 1, 0
    dd 0xbf07810d    ; 02ad8: s_cmp_lg_u32 s13, 1
    dd 0x020e1680    ; 02adc: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 02ae0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xd610000b, 0x020521bf    ; 02ae8: v_bfe_u32 v11, v191, 16, 1
    dd 0x02101080    ; 02af0: v_cndmask_b32_e32 v8, 0, v8, vcc_lo
    dd 0x7c8212ff, 0x8000ffff    ; 02af4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0xd655000b, 0x03fe17bf, 0x00007fff    ; 02afc: v_add3_u32 v11, v191, v11, 0x7fff
    dd 0xcf252080, 0x6a0d0106, 0x06540709    ; 02b08: v_dual_cndmask_b32 v9, 0, v13, vcc_lo :: v_dual_bitop2_b32 v6, v6, v7 bitop3:0x54
    dd 0x7c9a14ff, 0x00008000    ; 02b14: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xd655000d, 0x03fe1dc1, 0x00007fff    ; 02b1c: v_add3_u32 v13, v193, v14, 0x7fff
    dd 0xbe8d00ff, 0xffff0000    ; 02b28: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x000c000d, 0x0e400b0c    ; 02b30: v_dual_lshrrev_b32 v12, 16, v12 :: v_dual_bitop2_b32 v14, s13, v11 bitop3:0x40
    dd 0xcf252080, 0x6a0a0108, 0x0754090a    ; 02b3c: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v7, v8, v9 bitop3:0x54
    dd 0x7c8216ff, 0x8000ffff    ; 02b48: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v11
    dd 0xbe8d00ff, 0xffff0000    ; 02b50: s_mov_b32 s13, 0xffff0000
    dd 0xcf252080, 0x6a0e000d, 0x0f400d0b    ; 02b58: v_dual_cndmask_b32 v11, 0, v14, vcc_lo :: v_dual_bitop2_b32 v15, s13, v13 bitop3:0x40
    dd 0x7c9a18ff, 0x00008000    ; 02b64: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v12
    dd 0xcf252080, 0x6a0c010a, 0x08540b0c    ; 02b6c: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v8, v10, v11 bitop3:0x54
    dd 0x7c821aff, 0x8000ffff    ; 02b78: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v13
    dd 0x021a1e80    ; 02b80: v_cndmask_b32_e32 v13, 0, v15, vcc_lo
    dd 0x38121b0c    ; 02b84: v_or_b32_e32 v9, v12, v13
    dd 0xdb7c2a40, 0x00000605    ; 02b88: ds_store_b128 v5, v[6:9] offset:10816
    dd 0xbfa20014    ; 02b90: s_cbranch_scc1 20
    dd 0xca220080, 0x07060882    ; 02b94: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v4
    dd 0x501c0d02    ; 02b9c: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 02ba0: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000d00e    ; 02ba4: global_load_b128 v[6:9], v[14:15], off offset:208
    dd 0xee05c07c, 0x0000000a, 0x0000c00e    ; 02bb0: global_load_b128 v[10:13], v[14:15], off offset:192
    dd 0xbfc00001    ; 02bbc: s_wait_loadcnt 0x1
    dd 0xcc2940b6, 0x1a020db6    ; 02bc0: v_pk_add_f32 v[182:183], v[182:183], v[6:7]
    dd 0xcc2940b8, 0x1a0211b8    ; 02bc8: v_pk_add_f32 v[184:185], v[184:185], v[8:9]
    dd 0xbfc00000    ; 02bd0: s_wait_loadcnt 0x0
    dd 0xcc2940b4, 0x1a0219b4    ; 02bd4: v_pk_add_f32 v[180:181], v[180:181], v[12:13]
    dd 0xcc2940b2, 0x1a0215b2    ; 02bdc: v_pk_add_f32 v[178:179], v[178:179], v[10:11]
    dd 0xd6100006, 0x020521b2    ; 02be4: v_bfe_u32 v6, v178, 16, 1
    dd 0xd6100007, 0x020521b3    ; 02bec: v_bfe_u32 v7, v179, 16, 1
    dd 0xd6100008, 0x020521b4    ; 02bf4: v_bfe_u32 v8, v180, 16, 1
    dd 0xd6100009, 0x020521b5    ; 02bfc: v_bfe_u32 v9, v181, 16, 1
    dd 0xd610000a, 0x020521b6    ; 02c04: v_bfe_u32 v10, v182, 16, 1
    dd 0xd6550006, 0x03fe0db2, 0x00007fff    ; 02c0c: v_add3_u32 v6, v178, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fb3, 0x00007fff    ; 02c18: v_add3_u32 v7, v179, v7, 0x7fff
    dd 0xd6550008, 0x03fe11b4, 0x00007fff    ; 02c24: v_add3_u32 v8, v180, v8, 0x7fff
    dd 0xd6550009, 0x03fe13b5, 0x00007fff    ; 02c30: v_add3_u32 v9, v181, v9, 0x7fff
    dd 0xd655000a, 0x03fe15b6, 0x00007fff    ; 02c3c: v_add3_u32 v10, v182, v10, 0x7fff
    dd 0xbe8d00ff, 0xffff0000    ; 02c48: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x0006000d, 0x0b400706    ; 02c50: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v11, s13, v7 bitop3:0x40
    dd 0xd610000c, 0x020521b8    ; 02c5c: v_bfe_u32 v12, v184, 16, 1
    dd 0xbe8d00ff, 0xffff0000    ; 02c64: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x000a000d, 0x0d40090a    ; 02c6c: v_dual_lshrrev_b32 v10, 16, v10 :: v_dual_bitop2_b32 v13, s13, v9 bitop3:0x40
    dd 0x7c9a0cff, 0x00008000    ; 02c78: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x32101090    ; 02c80: v_lshrrev_b32_e32 v8, 16, v8
    dd 0xd610000e, 0x020521b9    ; 02c84: v_bfe_u32 v14, v185, 16, 1
    dd 0xd655000c, 0x03fe19b8, 0x00007fff    ; 02c8c: v_add3_u32 v12, v184, v12, 0x7fff
    dd 0x8b0d7e03    ; 02c98: s_and_b32 s13, s3, exec_lo
    dd 0x020c0c80    ; 02c9c: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 02ca0: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x980d8081    ; 02ca8: s_cselect_b32 s13, 1, 0
    dd 0xbf07810d    ; 02cac: s_cmp_lg_u32 s13, 1
    dd 0x020e1680    ; 02cb0: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 02cb4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xd610000b, 0x020521b7    ; 02cbc: v_bfe_u32 v11, v183, 16, 1
    dd 0x02101080    ; 02cc4: v_cndmask_b32_e32 v8, 0, v8, vcc_lo
    dd 0x7c8212ff, 0x8000ffff    ; 02cc8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0xd655000b, 0x03fe17b7, 0x00007fff    ; 02cd0: v_add3_u32 v11, v183, v11, 0x7fff
    dd 0xcf252080, 0x6a0d0106, 0x06540709    ; 02cdc: v_dual_cndmask_b32 v9, 0, v13, vcc_lo :: v_dual_bitop2_b32 v6, v6, v7 bitop3:0x54
    dd 0x7c9a14ff, 0x00008000    ; 02ce8: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xd655000d, 0x03fe1db9, 0x00007fff    ; 02cf0: v_add3_u32 v13, v185, v14, 0x7fff
    dd 0xbe8d00ff, 0xffff0000    ; 02cfc: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x000c000d, 0x0e400b0c    ; 02d04: v_dual_lshrrev_b32 v12, 16, v12 :: v_dual_bitop2_b32 v14, s13, v11 bitop3:0x40
    dd 0xcf252080, 0x6a0a0108, 0x0754090a    ; 02d10: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v7, v8, v9 bitop3:0x54
    dd 0x7c8216ff, 0x8000ffff    ; 02d1c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v11
    dd 0xbe8d00ff, 0xffff0000    ; 02d24: s_mov_b32 s13, 0xffff0000
    dd 0xcf252080, 0x6a0e000d, 0x0f400d0b    ; 02d2c: v_dual_cndmask_b32 v11, 0, v14, vcc_lo :: v_dual_bitop2_b32 v15, s13, v13 bitop3:0x40
    dd 0x7c9a18ff, 0x00008000    ; 02d38: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v12
    dd 0xcf252080, 0x6a0c010a, 0x08540b0c    ; 02d40: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v8, v10, v11 bitop3:0x54
    dd 0x7c821aff, 0x8000ffff    ; 02d4c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v13
    dd 0x021a1e80    ; 02d54: v_cndmask_b32_e32 v13, 0, v15, vcc_lo
    dd 0x38121b0c    ; 02d58: v_or_b32_e32 v9, v12, v13
    dd 0xdb7c2a60, 0x00000605    ; 02d5c: ds_store_b128 v5, v[6:9] offset:10848
    dd 0xbfa20014    ; 02d64: s_cbranch_scc1 20
    dd 0xca220080, 0x07060882    ; 02d68: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v4
    dd 0x50040d02    ; 02d70: v_add_nc_u64_e32 v[2:3], v[2:3], v[6:7]
    dd 0xbf850001    ; 02d74: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x00011002    ; 02d78: global_load_b128 v[6:9], v[2:3], off offset:272
    dd 0xee05c07c, 0x0000000a, 0x00010002    ; 02d84: global_load_b128 v[10:13], v[2:3], off offset:256
    dd 0xbfc00001    ; 02d90: s_wait_loadcnt 0x1
    dd 0xcc2940ae, 0x1a020dae    ; 02d94: v_pk_add_f32 v[174:175], v[174:175], v[6:7]
    dd 0xcc2940b0, 0x1a0211b0    ; 02d9c: v_pk_add_f32 v[176:177], v[176:177], v[8:9]
    dd 0xbfc00000    ; 02da4: s_wait_loadcnt 0x0
    dd 0xcc2940ac, 0x1a0219ac    ; 02da8: v_pk_add_f32 v[172:173], v[172:173], v[12:13]
    dd 0xcc2940aa, 0x1a0215aa    ; 02db0: v_pk_add_f32 v[170:171], v[170:171], v[10:11]
    dd 0xd6100002, 0x020521aa    ; 02db8: v_bfe_u32 v2, v170, 16, 1
    dd 0xd6100003, 0x020521ab    ; 02dc0: v_bfe_u32 v3, v171, 16, 1
    dd 0xd6100006, 0x020521ac    ; 02dc8: v_bfe_u32 v6, v172, 16, 1
    dd 0xd6100007, 0x020521ad    ; 02dd0: v_bfe_u32 v7, v173, 16, 1
    dd 0xd6100008, 0x020521ae    ; 02dd8: v_bfe_u32 v8, v174, 16, 1
    dd 0xd6550002, 0x03fe05aa, 0x00007fff    ; 02de0: v_add3_u32 v2, v170, v2, 0x7fff
    dd 0xd6550003, 0x03fe07ab, 0x00007fff    ; 02dec: v_add3_u32 v3, v171, v3, 0x7fff
    dd 0xd6550006, 0x03fe0dac, 0x00007fff    ; 02df8: v_add3_u32 v6, v172, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fad, 0x00007fff    ; 02e04: v_add3_u32 v7, v173, v7, 0x7fff
    dd 0xd6550008, 0x03fe11ae, 0x00007fff    ; 02e10: v_add3_u32 v8, v174, v8, 0x7fff
    dd 0xbe8d00ff, 0xffff0000    ; 02e1c: s_mov_b32 s13, 0xffff0000
    dd 0xcf552090, 0x0002000d, 0x09400302    ; 02e24: v_dual_lshrrev_b32 v2, 16, v2 :: v_dual_bitop2_b32 v9, s13, v3 bitop3:0x40
    dd 0xd610000a, 0x020521b0    ; 02e30: v_bfe_u32 v10, v176, 16, 1
    dd 0xd610000c, 0x020521b1    ; 02e38: v_bfe_u32 v12, v177, 16, 1
    dd 0x36160eff, 0xffff0000    ; 02e40: v_and_b32_e32 v11, 0xffff0000, v7
    dd 0x7c9a04ff, 0x00008000    ; 02e48: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32101090    ; 02e50: v_lshrrev_b32_e32 v8, 16, v8
    dd 0xd655000a, 0x03fe15b0, 0x00007fff    ; 02e54: v_add3_u32 v10, v176, v10, 0x7fff
    dd 0x02040480    ; 02e60: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 02e64: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xca6a1280, 0x03060c90    ; 02e6c: v_dual_cndmask_b32 v3, 0, v9 :: v_dual_lshrrev_b32 v6, 16, v6
    dd 0x7c9a0cff, 0x00008000    ; 02e74: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x02120c80    ; 02e7c: v_cndmask_b32_e32 v9, 0, v6, vcc_lo
    dd 0xd6100006, 0x020521af    ; 02e80: v_bfe_u32 v6, v175, 16, 1
    dd 0x7c820eff, 0x8000ffff    ; 02e88: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xd6550006, 0x03fe0daf, 0x00007fff    ; 02e90: v_add3_u32 v6, v175, v6, 0x7fff
    dd 0x020e1680    ; 02e9c: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 02ea0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xd655000b, 0x03fe19b1, 0x00007fff    ; 02ea8: v_add3_u32 v11, v177, v12, 0x7fff
    dd 0x32141490    ; 02eb4: v_lshrrev_b32_e32 v10, 16, v10
    dd 0x36180cff, 0xffff0000    ; 02eb8: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0xcf252080, 0x6a080109, 0x07540708    ; 02ec0: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v7, v9, v7 bitop3:0x54
    dd 0x7c820cff, 0x8000ffff    ; 02ecc: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0x361a16ff, 0xffff0000    ; 02ed4: v_and_b32_e32 v13, 0xffff0000, v11
    dd 0xcf252080, 0x6a0c0102, 0x0654030c    ; 02edc: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v2, v3 bitop3:0x54
    dd 0x7c9a14ff, 0x00008000    ; 02ee8: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xcf252080, 0x6a0a0108, 0x08540c0a    ; 02ef0: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v8, v8, v12 bitop3:0x54
    dd 0x7c8216ff, 0x8000ffff    ; 02efc: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v11
    dd 0x02161a80    ; 02f04: v_cndmask_b32_e32 v11, 0, v13, vcc_lo
    dd 0x3812170a    ; 02f08: v_or_b32_e32 v9, v10, v11
    dd 0xdb7c2a80, 0x00000605    ; 02f0c: ds_store_b128 v5, v[6:9] offset:10880
    dd 0x8c7e0c7e    ; 02f14: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbf860001    ; 02f18: s_set_vgpr_msb 1
    dd 0xd6580002, 0x02c04524    ; 02f1c: v_or3_b32 v2, v36 /*v292*/, s34, 48
    dd 0x7c98042e    ; 02f24: v_cmp_gt_u32_e32 vcc_lo, s46, v2
    dd 0x8c0d6a0f    ; 02f28: s_or_b32 s13, s15, vcc_lo
    dd 0xbe8c200d    ; 02f2c: s_and_saveexec_b32 s12, s13
    dd 0xbf860100    ; 02f30: s_set_vgpr_msb 0x100
    dd 0xbfa5024e    ; 02f34: s_cbranch_execz 590
    dd 0xd6fa0002, 0x02020431    ; 02f38: v_mad_nc_u64_u32 v[2:3], s49, v2, 0
    dd 0x8b0d7e03    ; 02f40: s_and_b32 s13, s3, exec_lo
    dd 0x30080882    ; 02f44: v_lshlrev_b32_e32 v4, 2, v4
    dd 0x980d8081    ; 02f48: s_cselect_b32 s13, 1, 0
    dd 0xbf07810d    ; 02f4c: s_cmp_lg_u32 s13, 1
    dd 0xd6520002, 0x00010502    ; 02f50: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0xbfa20013    ; 02f58: s_cbranch_scc1 19
    dd 0x7e0a0280    ; 02f5c: v_mov_b32_e32 v5, 0
    dd 0x501c0902    ; 02f60: v_add_nc_u64_e32 v[14:15], v[2:3], v[4:5]
    dd 0xbf850001    ; 02f64: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000100e    ; 02f68: global_load_b128 v[6:9], v[14:15], off offset:16
    dd 0xee05c07c, 0x0000000a, 0x0000000e    ; 02f74: global_load_b128 v[10:13], v[14:15], off
    dd 0xbfc00001    ; 02f80: s_wait_loadcnt 0x1
    dd 0xcc2940a6, 0x1a020da6    ; 02f84: v_pk_add_f32 v[166:167], v[166:167], v[6:7]
    dd 0xcc2940a8, 0x1a0211a8    ; 02f8c: v_pk_add_f32 v[168:169], v[168:169], v[8:9]
    dd 0xbfc00000    ; 02f94: s_wait_loadcnt 0x0
    dd 0xcc2940a4, 0x1a0219a4    ; 02f98: v_pk_add_f32 v[164:165], v[164:165], v[12:13]
    dd 0xcc2940a2, 0x1a0215a2    ; 02fa0: v_pk_add_f32 v[162:163], v[162:163], v[10:11]
    dd 0xd6100005, 0x020521a2    ; 02fa8: v_bfe_u32 v5, v162, 16, 1
    dd 0xd6100006, 0x020521a3    ; 02fb0: v_bfe_u32 v6, v163, 16, 1
    dd 0xd6100007, 0x020521a4    ; 02fb8: v_bfe_u32 v7, v164, 16, 1
    dd 0xd6100008, 0x020521a5    ; 02fc0: v_bfe_u32 v8, v165, 16, 1
    dd 0xd6100009, 0x020521a6    ; 02fc8: v_bfe_u32 v9, v166, 16, 1
    dd 0xd6550005, 0x03fe0ba2, 0x00007fff    ; 02fd0: v_add3_u32 v5, v162, v5, 0x7fff
    dd 0xd6550006, 0x03fe0da3, 0x00007fff    ; 02fdc: v_add3_u32 v6, v163, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fa4, 0x00007fff    ; 02fe8: v_add3_u32 v7, v164, v7, 0x7fff
    dd 0xd6550008, 0x03fe11a5, 0x00007fff    ; 02ff4: v_add3_u32 v8, v165, v8, 0x7fff
    dd 0xd6550009, 0x03fe13a6, 0x00007fff    ; 03000: v_add3_u32 v9, v166, v9, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 0300c: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00050000, 0x0a400605    ; 03014: v_dual_lshrrev_b32 v5, 16, v5 :: v_dual_bitop2_b32 v10, s0, v6 bitop3:0x40
    dd 0xd610000b, 0x020521a8    ; 03020: v_bfe_u32 v11, v168, 16, 1
    dd 0xbe8000ff, 0xffff0000    ; 03028: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00090000, 0x0c400809    ; 03030: v_dual_lshrrev_b32 v9, 16, v9 :: v_dual_bitop2_b32 v12, s0, v8 bitop3:0x40
    dd 0x7c9a0aff, 0x00008000    ; 0303c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0x320e0e90    ; 03044: v_lshrrev_b32_e32 v7, 16, v7
    dd 0xd610000d, 0x020521a9    ; 03048: v_bfe_u32 v13, v169, 16, 1
    dd 0xd655000b, 0x03fe17a8, 0x00007fff    ; 03050: v_add3_u32 v11, v168, v11, 0x7fff
    dd 0xbf860001    ; 0305c: s_set_vgpr_msb 1
    dd 0xd60b0001, 0x0405ff24, 0x00000150    ; 03060: v_mad_u32_u24 v1, v36 /*v292*/, 0x150, v1
    dd 0x020a0a80    ; 0306c: v_cndmask_b32_e32 v5, 0, v5, vcc_lo
    dd 0x7c820cff, 0x8000ffff    ; 03070: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0x8b007e03    ; 03078: s_and_b32 s0, s3, exec_lo
    dd 0x98008081    ; 0307c: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 03080: s_cmp_lg_u32 s0, 1
    dd 0x020c1480    ; 03084: v_cndmask_b32_e32 v6, 0, v10, vcc_lo
    dd 0x7c9a0eff, 0x00008000    ; 03088: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v7
    dd 0xbf860100    ; 03090: s_set_vgpr_msb 0x100
    dd 0xd610000a, 0x020521a7    ; 03094: v_bfe_u32 v10, v167, 16, 1
    dd 0x020e0e80    ; 0309c: v_cndmask_b32_e32 v7, 0, v7, vcc_lo
    dd 0x7c8210ff, 0x8000ffff    ; 030a0: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v8
    dd 0xd655000a, 0x03fe15a7, 0x00007fff    ; 030a8: v_add3_u32 v10, v167, v10, 0x7fff
    dd 0xcf252080, 0x6a0c0105, 0x06540608    ; 030b4: v_dual_cndmask_b32 v8, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v5, v6 bitop3:0x54
    dd 0x7c9a12ff, 0x00008000    ; 030c0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v9
    dd 0xd655000c, 0x03fe1ba9, 0x00007fff    ; 030c8: v_add3_u32 v12, v169, v13, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 030d4: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x000b0000, 0x0d400a0b    ; 030dc: v_dual_lshrrev_b32 v11, 16, v11 :: v_dual_bitop2_b32 v13, s0, v10 bitop3:0x40
    dd 0xcf252080, 0x6a090107, 0x07540809    ; 030e8: v_dual_cndmask_b32 v9, 0, v9, vcc_lo :: v_dual_bitop2_b32 v7, v7, v8 bitop3:0x54
    dd 0x7c8214ff, 0x8000ffff    ; 030f4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v10
    dd 0xbe8000ff, 0xffff0000    ; 030fc: s_mov_b32 s0, 0xffff0000
    dd 0xcf252080, 0x6a0d0000, 0x0e400c0a    ; 03104: v_dual_cndmask_b32 v10, 0, v13, vcc_lo :: v_dual_bitop2_b32 v14, s0, v12 bitop3:0x40
    dd 0x7c9a16ff, 0x00008000    ; 03110: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v11
    dd 0xcf252080, 0x6a0b0109, 0x08540a0b    ; 03118: v_dual_cndmask_b32 v11, 0, v11, vcc_lo :: v_dual_bitop2_b32 v8, v9, v10 bitop3:0x54
    dd 0x7c8218ff, 0x8000ffff    ; 03124: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v12
    dd 0x02181c80    ; 0312c: v_cndmask_b32_e32 v12, 0, v14, vcc_lo
    dd 0x3812190b    ; 03130: v_or_b32_e32 v9, v11, v12
    dd 0xdb7c3f00, 0x00000601    ; 03134: ds_store_b128 v1, v[6:9] offset:16128
    dd 0xbfa20013    ; 0313c: s_cbranch_scc1 19
    dd 0x7e0a0280    ; 03140: v_mov_b32_e32 v5, 0
    dd 0x501c0902    ; 03144: v_add_nc_u64_e32 v[14:15], v[2:3], v[4:5]
    dd 0xbf850001    ; 03148: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000500e    ; 0314c: global_load_b128 v[6:9], v[14:15], off offset:80
    dd 0xee05c07c, 0x0000000a, 0x0000400e    ; 03158: global_load_b128 v[10:13], v[14:15], off offset:64
    dd 0xbfc00001    ; 03164: s_wait_loadcnt 0x1
    dd 0xcc29409e, 0x1a020d9e    ; 03168: v_pk_add_f32 v[158:159], v[158:159], v[6:7]
    dd 0xcc2940a0, 0x1a0211a0    ; 03170: v_pk_add_f32 v[160:161], v[160:161], v[8:9]
    dd 0xbfc00000    ; 03178: s_wait_loadcnt 0x0
    dd 0xcc29409c, 0x1a02199c    ; 0317c: v_pk_add_f32 v[156:157], v[156:157], v[12:13]
    dd 0xcc29409a, 0x1a02159a    ; 03184: v_pk_add_f32 v[154:155], v[154:155], v[10:11]
    dd 0xd6100005, 0x0205219a    ; 0318c: v_bfe_u32 v5, v154, 16, 1
    dd 0xd6100006, 0x0205219b    ; 03194: v_bfe_u32 v6, v155, 16, 1
    dd 0xd6100007, 0x0205219c    ; 0319c: v_bfe_u32 v7, v156, 16, 1
    dd 0xd6100008, 0x0205219d    ; 031a4: v_bfe_u32 v8, v157, 16, 1
    dd 0xd6100009, 0x0205219e    ; 031ac: v_bfe_u32 v9, v158, 16, 1
    dd 0xd6550005, 0x03fe0b9a, 0x00007fff    ; 031b4: v_add3_u32 v5, v154, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d9b, 0x00007fff    ; 031c0: v_add3_u32 v6, v155, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f9c, 0x00007fff    ; 031cc: v_add3_u32 v7, v156, v7, 0x7fff
    dd 0xd6550008, 0x03fe119d, 0x00007fff    ; 031d8: v_add3_u32 v8, v157, v8, 0x7fff
    dd 0xd6550009, 0x03fe139e, 0x00007fff    ; 031e4: v_add3_u32 v9, v158, v9, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 031f0: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00050000, 0x0a400605    ; 031f8: v_dual_lshrrev_b32 v5, 16, v5 :: v_dual_bitop2_b32 v10, s0, v6 bitop3:0x40
    dd 0xd610000b, 0x020521a0    ; 03204: v_bfe_u32 v11, v160, 16, 1
    dd 0xbe8000ff, 0xffff0000    ; 0320c: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00090000, 0x0c400809    ; 03214: v_dual_lshrrev_b32 v9, 16, v9 :: v_dual_bitop2_b32 v12, s0, v8 bitop3:0x40
    dd 0x7c9a0aff, 0x00008000    ; 03220: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0x320e0e90    ; 03228: v_lshrrev_b32_e32 v7, 16, v7
    dd 0xd610000d, 0x020521a1    ; 0322c: v_bfe_u32 v13, v161, 16, 1
    dd 0xd655000b, 0x03fe17a0, 0x00007fff    ; 03234: v_add3_u32 v11, v160, v11, 0x7fff
    dd 0x8b007e03    ; 03240: s_and_b32 s0, s3, exec_lo
    dd 0x020a0a80    ; 03244: v_cndmask_b32_e32 v5, 0, v5, vcc_lo
    dd 0x7c820cff, 0x8000ffff    ; 03248: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0x98008081    ; 03250: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 03254: s_cmp_lg_u32 s0, 1
    dd 0x020c1480    ; 03258: v_cndmask_b32_e32 v6, 0, v10, vcc_lo
    dd 0x7c9a0eff, 0x00008000    ; 0325c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v7
    dd 0xd610000a, 0x0205219f    ; 03264: v_bfe_u32 v10, v159, 16, 1
    dd 0x020e0e80    ; 0326c: v_cndmask_b32_e32 v7, 0, v7, vcc_lo
    dd 0x7c8210ff, 0x8000ffff    ; 03270: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v8
    dd 0xd655000a, 0x03fe159f, 0x00007fff    ; 03278: v_add3_u32 v10, v159, v10, 0x7fff
    dd 0xcf252080, 0x6a0c0105, 0x06540608    ; 03284: v_dual_cndmask_b32 v8, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v5, v6 bitop3:0x54
    dd 0x7c9a12ff, 0x00008000    ; 03290: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v9
    dd 0xd655000c, 0x03fe1ba1, 0x00007fff    ; 03298: v_add3_u32 v12, v161, v13, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 032a4: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x000b0000, 0x0d400a0b    ; 032ac: v_dual_lshrrev_b32 v11, 16, v11 :: v_dual_bitop2_b32 v13, s0, v10 bitop3:0x40
    dd 0xcf252080, 0x6a090107, 0x07540809    ; 032b8: v_dual_cndmask_b32 v9, 0, v9, vcc_lo :: v_dual_bitop2_b32 v7, v7, v8 bitop3:0x54
    dd 0x7c8214ff, 0x8000ffff    ; 032c4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v10
    dd 0xbe8000ff, 0xffff0000    ; 032cc: s_mov_b32 s0, 0xffff0000
    dd 0xcf252080, 0x6a0d0000, 0x0e400c0a    ; 032d4: v_dual_cndmask_b32 v10, 0, v13, vcc_lo :: v_dual_bitop2_b32 v14, s0, v12 bitop3:0x40
    dd 0x7c9a16ff, 0x00008000    ; 032e0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v11
    dd 0xcf252080, 0x6a0b0109, 0x08540a0b    ; 032e8: v_dual_cndmask_b32 v11, 0, v11, vcc_lo :: v_dual_bitop2_b32 v8, v9, v10 bitop3:0x54
    dd 0x7c8218ff, 0x8000ffff    ; 032f4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v12
    dd 0x02181c80    ; 032fc: v_cndmask_b32_e32 v12, 0, v14, vcc_lo
    dd 0x3812190b    ; 03300: v_or_b32_e32 v9, v11, v12
    dd 0xdb7c3f20, 0x00000601    ; 03304: ds_store_b128 v1, v[6:9] offset:16160
    dd 0xbfa20013    ; 0330c: s_cbranch_scc1 19
    dd 0x7e0a0280    ; 03310: v_mov_b32_e32 v5, 0
    dd 0x501c0902    ; 03314: v_add_nc_u64_e32 v[14:15], v[2:3], v[4:5]
    dd 0xbf850001    ; 03318: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000900e    ; 0331c: global_load_b128 v[6:9], v[14:15], off offset:144
    dd 0xee05c07c, 0x0000000a, 0x0000800e    ; 03328: global_load_b128 v[10:13], v[14:15], off offset:128
    dd 0xbfc00001    ; 03334: s_wait_loadcnt 0x1
    dd 0xcc294096, 0x1a020d96    ; 03338: v_pk_add_f32 v[150:151], v[150:151], v[6:7]
    dd 0xcc294098, 0x1a021198    ; 03340: v_pk_add_f32 v[152:153], v[152:153], v[8:9]
    dd 0xbfc00000    ; 03348: s_wait_loadcnt 0x0
    dd 0xcc294094, 0x1a021994    ; 0334c: v_pk_add_f32 v[148:149], v[148:149], v[12:13]
    dd 0xcc294092, 0x1a021592    ; 03354: v_pk_add_f32 v[146:147], v[146:147], v[10:11]
    dd 0xd6100005, 0x02052192    ; 0335c: v_bfe_u32 v5, v146, 16, 1
    dd 0xd6100006, 0x02052193    ; 03364: v_bfe_u32 v6, v147, 16, 1
    dd 0xd6100007, 0x02052194    ; 0336c: v_bfe_u32 v7, v148, 16, 1
    dd 0xd6100008, 0x02052195    ; 03374: v_bfe_u32 v8, v149, 16, 1
    dd 0xd6100009, 0x02052196    ; 0337c: v_bfe_u32 v9, v150, 16, 1
    dd 0xd6550005, 0x03fe0b92, 0x00007fff    ; 03384: v_add3_u32 v5, v146, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d93, 0x00007fff    ; 03390: v_add3_u32 v6, v147, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f94, 0x00007fff    ; 0339c: v_add3_u32 v7, v148, v7, 0x7fff
    dd 0xd6550008, 0x03fe1195, 0x00007fff    ; 033a8: v_add3_u32 v8, v149, v8, 0x7fff
    dd 0xd6550009, 0x03fe1396, 0x00007fff    ; 033b4: v_add3_u32 v9, v150, v9, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 033c0: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00050000, 0x0a400605    ; 033c8: v_dual_lshrrev_b32 v5, 16, v5 :: v_dual_bitop2_b32 v10, s0, v6 bitop3:0x40
    dd 0xd610000b, 0x02052198    ; 033d4: v_bfe_u32 v11, v152, 16, 1
    dd 0xbe8000ff, 0xffff0000    ; 033dc: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00090000, 0x0c400809    ; 033e4: v_dual_lshrrev_b32 v9, 16, v9 :: v_dual_bitop2_b32 v12, s0, v8 bitop3:0x40
    dd 0x7c9a0aff, 0x00008000    ; 033f0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0x320e0e90    ; 033f8: v_lshrrev_b32_e32 v7, 16, v7
    dd 0xd610000d, 0x02052199    ; 033fc: v_bfe_u32 v13, v153, 16, 1
    dd 0xd655000b, 0x03fe1798, 0x00007fff    ; 03404: v_add3_u32 v11, v152, v11, 0x7fff
    dd 0x8b007e03    ; 03410: s_and_b32 s0, s3, exec_lo
    dd 0x020a0a80    ; 03414: v_cndmask_b32_e32 v5, 0, v5, vcc_lo
    dd 0x7c820cff, 0x8000ffff    ; 03418: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0x98008081    ; 03420: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 03424: s_cmp_lg_u32 s0, 1
    dd 0x020c1480    ; 03428: v_cndmask_b32_e32 v6, 0, v10, vcc_lo
    dd 0x7c9a0eff, 0x00008000    ; 0342c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v7
    dd 0xd610000a, 0x02052197    ; 03434: v_bfe_u32 v10, v151, 16, 1
    dd 0x020e0e80    ; 0343c: v_cndmask_b32_e32 v7, 0, v7, vcc_lo
    dd 0x7c8210ff, 0x8000ffff    ; 03440: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v8
    dd 0xd655000a, 0x03fe1597, 0x00007fff    ; 03448: v_add3_u32 v10, v151, v10, 0x7fff
    dd 0xcf252080, 0x6a0c0105, 0x06540608    ; 03454: v_dual_cndmask_b32 v8, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v5, v6 bitop3:0x54
    dd 0x7c9a12ff, 0x00008000    ; 03460: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v9
    dd 0xd655000c, 0x03fe1b99, 0x00007fff    ; 03468: v_add3_u32 v12, v153, v13, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 03474: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x000b0000, 0x0d400a0b    ; 0347c: v_dual_lshrrev_b32 v11, 16, v11 :: v_dual_bitop2_b32 v13, s0, v10 bitop3:0x40
    dd 0xcf252080, 0x6a090107, 0x07540809    ; 03488: v_dual_cndmask_b32 v9, 0, v9, vcc_lo :: v_dual_bitop2_b32 v7, v7, v8 bitop3:0x54
    dd 0x7c8214ff, 0x8000ffff    ; 03494: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v10
    dd 0xbe8000ff, 0xffff0000    ; 0349c: s_mov_b32 s0, 0xffff0000
    dd 0xcf252080, 0x6a0d0000, 0x0e400c0a    ; 034a4: v_dual_cndmask_b32 v10, 0, v13, vcc_lo :: v_dual_bitop2_b32 v14, s0, v12 bitop3:0x40
    dd 0x7c9a16ff, 0x00008000    ; 034b0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v11
    dd 0xcf252080, 0x6a0b0109, 0x08540a0b    ; 034b8: v_dual_cndmask_b32 v11, 0, v11, vcc_lo :: v_dual_bitop2_b32 v8, v9, v10 bitop3:0x54
    dd 0x7c8218ff, 0x8000ffff    ; 034c4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v12
    dd 0x02181c80    ; 034cc: v_cndmask_b32_e32 v12, 0, v14, vcc_lo
    dd 0x3812190b    ; 034d0: v_or_b32_e32 v9, v11, v12
    dd 0xdb7c3f40, 0x00000601    ; 034d4: ds_store_b128 v1, v[6:9] offset:16192
    dd 0xbfa20013    ; 034dc: s_cbranch_scc1 19
    dd 0x7e0a0280    ; 034e0: v_mov_b32_e32 v5, 0
    dd 0x501c0902    ; 034e4: v_add_nc_u64_e32 v[14:15], v[2:3], v[4:5]
    dd 0xbf850001    ; 034e8: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000d00e    ; 034ec: global_load_b128 v[6:9], v[14:15], off offset:208
    dd 0xee05c07c, 0x0000000a, 0x0000c00e    ; 034f8: global_load_b128 v[10:13], v[14:15], off offset:192
    dd 0xbfc00001    ; 03504: s_wait_loadcnt 0x1
    dd 0xcc29408e, 0x1a020d8e    ; 03508: v_pk_add_f32 v[142:143], v[142:143], v[6:7]
    dd 0xcc294090, 0x1a021190    ; 03510: v_pk_add_f32 v[144:145], v[144:145], v[8:9]
    dd 0xbfc00000    ; 03518: s_wait_loadcnt 0x0
    dd 0xcc29408c, 0x1a02198c    ; 0351c: v_pk_add_f32 v[140:141], v[140:141], v[12:13]
    dd 0xcc29408a, 0x1a02158a    ; 03524: v_pk_add_f32 v[138:139], v[138:139], v[10:11]
    dd 0xd6100005, 0x0205218a    ; 0352c: v_bfe_u32 v5, v138, 16, 1
    dd 0xd6100006, 0x0205218b    ; 03534: v_bfe_u32 v6, v139, 16, 1
    dd 0xd6100007, 0x0205218c    ; 0353c: v_bfe_u32 v7, v140, 16, 1
    dd 0xd6100008, 0x0205218d    ; 03544: v_bfe_u32 v8, v141, 16, 1
    dd 0xd6100009, 0x0205218e    ; 0354c: v_bfe_u32 v9, v142, 16, 1
    dd 0xd6550005, 0x03fe0b8a, 0x00007fff    ; 03554: v_add3_u32 v5, v138, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d8b, 0x00007fff    ; 03560: v_add3_u32 v6, v139, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f8c, 0x00007fff    ; 0356c: v_add3_u32 v7, v140, v7, 0x7fff
    dd 0xd6550008, 0x03fe118d, 0x00007fff    ; 03578: v_add3_u32 v8, v141, v8, 0x7fff
    dd 0xd6550009, 0x03fe138e, 0x00007fff    ; 03584: v_add3_u32 v9, v142, v9, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 03590: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00050000, 0x0a400605    ; 03598: v_dual_lshrrev_b32 v5, 16, v5 :: v_dual_bitop2_b32 v10, s0, v6 bitop3:0x40
    dd 0xd610000b, 0x02052190    ; 035a4: v_bfe_u32 v11, v144, 16, 1
    dd 0xbe8000ff, 0xffff0000    ; 035ac: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00090000, 0x0c400809    ; 035b4: v_dual_lshrrev_b32 v9, 16, v9 :: v_dual_bitop2_b32 v12, s0, v8 bitop3:0x40
    dd 0x7c9a0aff, 0x00008000    ; 035c0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0x320e0e90    ; 035c8: v_lshrrev_b32_e32 v7, 16, v7
    dd 0xd610000d, 0x02052191    ; 035cc: v_bfe_u32 v13, v145, 16, 1
    dd 0xd655000b, 0x03fe1790, 0x00007fff    ; 035d4: v_add3_u32 v11, v144, v11, 0x7fff
    dd 0x8b007e03    ; 035e0: s_and_b32 s0, s3, exec_lo
    dd 0x020a0a80    ; 035e4: v_cndmask_b32_e32 v5, 0, v5, vcc_lo
    dd 0x7c820cff, 0x8000ffff    ; 035e8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0x98008081    ; 035f0: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 035f4: s_cmp_lg_u32 s0, 1
    dd 0x020c1480    ; 035f8: v_cndmask_b32_e32 v6, 0, v10, vcc_lo
    dd 0x7c9a0eff, 0x00008000    ; 035fc: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v7
    dd 0xd610000a, 0x0205218f    ; 03604: v_bfe_u32 v10, v143, 16, 1
    dd 0x020e0e80    ; 0360c: v_cndmask_b32_e32 v7, 0, v7, vcc_lo
    dd 0x7c8210ff, 0x8000ffff    ; 03610: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v8
    dd 0xd655000a, 0x03fe158f, 0x00007fff    ; 03618: v_add3_u32 v10, v143, v10, 0x7fff
    dd 0xcf252080, 0x6a0c0105, 0x06540608    ; 03624: v_dual_cndmask_b32 v8, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v5, v6 bitop3:0x54
    dd 0x7c9a12ff, 0x00008000    ; 03630: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v9
    dd 0xd655000c, 0x03fe1b91, 0x00007fff    ; 03638: v_add3_u32 v12, v145, v13, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 03644: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x000b0000, 0x0d400a0b    ; 0364c: v_dual_lshrrev_b32 v11, 16, v11 :: v_dual_bitop2_b32 v13, s0, v10 bitop3:0x40
    dd 0xcf252080, 0x6a090107, 0x07540809    ; 03658: v_dual_cndmask_b32 v9, 0, v9, vcc_lo :: v_dual_bitop2_b32 v7, v7, v8 bitop3:0x54
    dd 0x7c8214ff, 0x8000ffff    ; 03664: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v10
    dd 0xbe8000ff, 0xffff0000    ; 0366c: s_mov_b32 s0, 0xffff0000
    dd 0xcf252080, 0x6a0d0000, 0x0e400c0a    ; 03674: v_dual_cndmask_b32 v10, 0, v13, vcc_lo :: v_dual_bitop2_b32 v14, s0, v12 bitop3:0x40
    dd 0x7c9a16ff, 0x00008000    ; 03680: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v11
    dd 0xcf252080, 0x6a0b0109, 0x08540a0b    ; 03688: v_dual_cndmask_b32 v11, 0, v11, vcc_lo :: v_dual_bitop2_b32 v8, v9, v10 bitop3:0x54
    dd 0x7c8218ff, 0x8000ffff    ; 03694: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v12
    dd 0x02181c80    ; 0369c: v_cndmask_b32_e32 v12, 0, v14, vcc_lo
    dd 0x3812190b    ; 036a0: v_or_b32_e32 v9, v11, v12
    dd 0xdb7c3f60, 0x00000601    ; 036a4: ds_store_b128 v1, v[6:9] offset:16224
    dd 0xbfa20013    ; 036ac: s_cbranch_scc1 19
    dd 0x7e0a0280    ; 036b0: v_mov_b32_e32 v5, 0
    dd 0x50140902    ; 036b4: v_add_nc_u64_e32 v[10:11], v[2:3], v[4:5]
    dd 0xbf850001    ; 036b8: s_clause 0x1
    dd 0xee05c07c, 0x00000002, 0x0001100a    ; 036bc: global_load_b128 v[2:5], v[10:11], off offset:272
    dd 0xee05c07c, 0x00000006, 0x0001000a    ; 036c8: global_load_b128 v[6:9], v[10:11], off offset:256
    dd 0xbfc00001    ; 036d4: s_wait_loadcnt 0x1
    dd 0xcc294086, 0x1a020586    ; 036d8: v_pk_add_f32 v[134:135], v[134:135], v[2:3]
    dd 0xcc294088, 0x1a020988    ; 036e0: v_pk_add_f32 v[136:137], v[136:137], v[4:5]
    dd 0xbfc00000    ; 036e8: s_wait_loadcnt 0x0
    dd 0xcc294084, 0x1a021184    ; 036ec: v_pk_add_f32 v[132:133], v[132:133], v[8:9]
    dd 0xcc294082, 0x1a020d82    ; 036f4: v_pk_add_f32 v[130:131], v[130:131], v[6:7]
    dd 0xd6100002, 0x02052182    ; 036fc: v_bfe_u32 v2, v130, 16, 1
    dd 0xd6100003, 0x02052183    ; 03704: v_bfe_u32 v3, v131, 16, 1
    dd 0xd6100004, 0x02052184    ; 0370c: v_bfe_u32 v4, v132, 16, 1
    dd 0xd6100005, 0x02052185    ; 03714: v_bfe_u32 v5, v133, 16, 1
    dd 0xd6100006, 0x02052186    ; 0371c: v_bfe_u32 v6, v134, 16, 1
    dd 0xd6550002, 0x03fe0582, 0x00007fff    ; 03724: v_add3_u32 v2, v130, v2, 0x7fff
    dd 0xd6550003, 0x03fe0783, 0x00007fff    ; 03730: v_add3_u32 v3, v131, v3, 0x7fff
    dd 0xd6550004, 0x03fe0984, 0x00007fff    ; 0373c: v_add3_u32 v4, v132, v4, 0x7fff
    dd 0xd6550005, 0x03fe0b85, 0x00007fff    ; 03748: v_add3_u32 v5, v133, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d86, 0x00007fff    ; 03754: v_add3_u32 v6, v134, v6, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 03760: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00020000, 0x07400302    ; 03768: v_dual_lshrrev_b32 v2, 16, v2 :: v_dual_bitop2_b32 v7, s0, v3 bitop3:0x40
    dd 0xd6100008, 0x02052188    ; 03774: v_bfe_u32 v8, v136, 16, 1
    dd 0xbe8000ff, 0xffff0000    ; 0377c: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00060000, 0x09400506    ; 03784: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v9, s0, v5 bitop3:0x40
    dd 0x7c9a04ff, 0x00008000    ; 03790: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32080890    ; 03798: v_lshrrev_b32_e32 v4, 16, v4
    dd 0xd610000a, 0x02052189    ; 0379c: v_bfe_u32 v10, v137, 16, 1
    dd 0xd6550008, 0x03fe1188, 0x00007fff    ; 037a4: v_add3_u32 v8, v136, v8, 0x7fff
    dd 0x02040480    ; 037b0: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 037b4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0x02060e80    ; 037bc: v_cndmask_b32_e32 v3, 0, v7, vcc_lo
    dd 0x7c9a08ff, 0x00008000    ; 037c0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v4
    dd 0xd6100007, 0x02052187    ; 037c8: v_bfe_u32 v7, v135, 16, 1
    dd 0x02080880    ; 037d0: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 037d4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xd6550007, 0x03fe0f87, 0x00007fff    ; 037dc: v_add3_u32 v7, v135, v7, 0x7fff
    dd 0xcf252080, 0x6a090102, 0x02540305    ; 037e8: v_dual_cndmask_b32 v5, 0, v9, vcc_lo :: v_dual_bitop2_b32 v2, v2, v3 bitop3:0x54
    dd 0x7c9a0cff, 0x00008000    ; 037f4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xd6550009, 0x03fe1589, 0x00007fff    ; 037fc: v_add3_u32 v9, v137, v10, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 03808: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00080000, 0x0a400708    ; 03810: v_dual_lshrrev_b32 v8, 16, v8 :: v_dual_bitop2_b32 v10, s0, v7 bitop3:0x40
    dd 0xcf252080, 0x6a060104, 0x03540506    ; 0381c: v_dual_cndmask_b32 v6, 0, v6, vcc_lo :: v_dual_bitop2_b32 v3, v4, v5 bitop3:0x54
    dd 0x7c820eff, 0x8000ffff    ; 03828: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xbe8000ff, 0xffff0000    ; 03830: s_mov_b32 s0, 0xffff0000
    dd 0xcf252080, 0x6a0a0000, 0x0b400907    ; 03838: v_dual_cndmask_b32 v7, 0, v10, vcc_lo :: v_dual_bitop2_b32 v11, s0, v9 bitop3:0x40
    dd 0x7c9a10ff, 0x00008000    ; 03844: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xcf252080, 0x6a080106, 0x04540708    ; 0384c: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v4, v6, v7 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 03858: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x02121680    ; 03860: v_cndmask_b32_e32 v9, 0, v11, vcc_lo
    dd 0x380a1308    ; 03864: v_or_b32_e32 v5, v8, v9
    dd 0xdb7c3f80, 0x00000201    ; 03868: ds_store_b128 v1, v[2:5] offset:16256
    dd 0x8c7e0c7e    ; 03870: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbfc60000    ; 03874: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 03878: s_barrier_signal -1
    dd 0x32020084    ; 0387c: v_lshrrev_b32_e32 v1, 4, v0
    dd 0xbe8000c1    ; 03880: s_mov_b32 s0, -1
    dd 0x8b6a027e    ; 03884: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbf94ffff    ; 03888: s_barrier_wait 0xffff
    dd 0xbfa302f8    ; 0388c: s_cbranch_vccz 760
    dd 0xbe8f0080    ; 03890: s_mov_b32 s15, 0
    dd 0xbe80007e    ; 03894: s_mov_b32 s0, exec_lo
    dd 0x7d980221    ; 03898: v_cmpx_gt_u32_e32 s33, v1
    dd 0xbfa50021    ; 0389c: s_cbranch_execz 33
    dd 0x380e0222    ; 038a0: v_or_b32_e32 v7, s34, v1
    dd 0xbf860004    ; 038a4: s_set_vgpr_msb 4
    dd 0x300c4684    ; 038a8: v_lshlrev_b32_e32 v6, 4, v35 /*v291*/
    dd 0xd6fa0008, 0x0039ff07, 0x00001400    ; 038ac: v_mad_nc_u64_u32 v[8:9], v7, 0x1400, s[14:15]
    dd 0x7e0e0280    ; 038b8: v_mov_b32_e32 v7, 0
    dd 0xd60b0002, 0x0419ff01, 0x00000150    ; 038bc: v_mad_u32_u24 v2, v1, 0x150, v6
    dd 0xdbfc0000, 0x02000002    ; 038c8: ds_load_b128 v[2:5], v2
    dd 0xd6520006, 0x04190308    ; 038d0: v_lshl_add_u64 v[6:7], v[8:9], 1, v[6:7]
    dd 0xbf860400    ; 038d8: s_set_vgpr_msb 0x400
    dd 0x50100c04    ; 038dc: v_add_nc_u64_e32 v[8:9], s[4:5], v[6:7]
    dd 0xbfc60000    ; 038e0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 038e4: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50140c06    ; 038f0: v_add_nc_u64_e32 v[10:11], s[6:7], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 038f4: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50180c08    ; 03900: v_add_nc_u64_e32 v[12:13], s[8:9], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 03904: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x500c0c0a    ; 03910: v_add_nc_u64_e32 v[6:7], s[10:11], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x00000006    ; 03914: global_store_b128 v[6:7], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 03920: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 03924: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38040288    ; 03928: v_or_b32_e32 v2, 8, v1
    dd 0xbe80007e    ; 0392c: s_mov_b32 s0, exec_lo
    dd 0x7d980421    ; 03930: v_cmpx_gt_u32_e32 s33, v2
    dd 0xbfa50021    ; 03934: s_cbranch_execz 33
    dd 0x380e0422    ; 03938: v_or_b32_e32 v7, s34, v2
    dd 0xbf860004    ; 0393c: s_set_vgpr_msb 4
    dd 0x300c4684    ; 03940: v_lshlrev_b32_e32 v6, 4, v35 /*v291*/
    dd 0xd6fa0008, 0x0039ff07, 0x00001400    ; 03944: v_mad_nc_u64_u32 v[8:9], v7, 0x1400, s[14:15]
    dd 0x7e0e0280    ; 03950: v_mov_b32_e32 v7, 0
    dd 0xd60b0003, 0x0419ff01, 0x00000150    ; 03954: v_mad_u32_u24 v3, v1, 0x150, v6
    dd 0xdbfc0a80, 0x02000003    ; 03960: ds_load_b128 v[2:5], v3 offset:2688
    dd 0xd6520006, 0x04190308    ; 03968: v_lshl_add_u64 v[6:7], v[8:9], 1, v[6:7]
    dd 0xbf860400    ; 03970: s_set_vgpr_msb 0x400
    dd 0x50100c04    ; 03974: v_add_nc_u64_e32 v[8:9], s[4:5], v[6:7]
    dd 0xbfc60000    ; 03978: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 0397c: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50140c06    ; 03988: v_add_nc_u64_e32 v[10:11], s[6:7], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 0398c: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50180c08    ; 03998: v_add_nc_u64_e32 v[12:13], s[8:9], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 0399c: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x500c0c0a    ; 039a8: v_add_nc_u64_e32 v[6:7], s[10:11], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x00000006    ; 039ac: global_store_b128 v[6:7], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 039b8: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 039bc: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38040290    ; 039c0: v_or_b32_e32 v2, 16, v1
    dd 0xbe80007e    ; 039c4: s_mov_b32 s0, exec_lo
    dd 0x7d980421    ; 039c8: v_cmpx_gt_u32_e32 s33, v2
    dd 0xbfa50021    ; 039cc: s_cbranch_execz 33
    dd 0x380e0422    ; 039d0: v_or_b32_e32 v7, s34, v2
    dd 0xbf860004    ; 039d4: s_set_vgpr_msb 4
    dd 0x300c4684    ; 039d8: v_lshlrev_b32_e32 v6, 4, v35 /*v291*/
    dd 0xd6fa0008, 0x0039ff07, 0x00001400    ; 039dc: v_mad_nc_u64_u32 v[8:9], v7, 0x1400, s[14:15]
    dd 0x7e0e0280    ; 039e8: v_mov_b32_e32 v7, 0
    dd 0xd60b0003, 0x0419ff01, 0x00000150    ; 039ec: v_mad_u32_u24 v3, v1, 0x150, v6
    dd 0xdbfc1500, 0x02000003    ; 039f8: ds_load_b128 v[2:5], v3 offset:5376
    dd 0xd6520006, 0x04190308    ; 03a00: v_lshl_add_u64 v[6:7], v[8:9], 1, v[6:7]
    dd 0xbf860400    ; 03a08: s_set_vgpr_msb 0x400
    dd 0x50100c04    ; 03a0c: v_add_nc_u64_e32 v[8:9], s[4:5], v[6:7]
    dd 0xbfc60000    ; 03a10: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 03a14: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50140c06    ; 03a20: v_add_nc_u64_e32 v[10:11], s[6:7], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 03a24: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50180c08    ; 03a30: v_add_nc_u64_e32 v[12:13], s[8:9], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 03a34: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x500c0c0a    ; 03a40: v_add_nc_u64_e32 v[6:7], s[10:11], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x00000006    ; 03a44: global_store_b128 v[6:7], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 03a50: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 03a54: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38040298    ; 03a58: v_or_b32_e32 v2, 24, v1
    dd 0xbe80007e    ; 03a5c: s_mov_b32 s0, exec_lo
    dd 0x7d980421    ; 03a60: v_cmpx_gt_u32_e32 s33, v2
    dd 0xbfa50021    ; 03a64: s_cbranch_execz 33
    dd 0x380e0422    ; 03a68: v_or_b32_e32 v7, s34, v2
    dd 0xbf860004    ; 03a6c: s_set_vgpr_msb 4
    dd 0x300c4684    ; 03a70: v_lshlrev_b32_e32 v6, 4, v35 /*v291*/
    dd 0xd6fa0008, 0x0039ff07, 0x00001400    ; 03a74: v_mad_nc_u64_u32 v[8:9], v7, 0x1400, s[14:15]
    dd 0x7e0e0280    ; 03a80: v_mov_b32_e32 v7, 0
    dd 0xd60b0003, 0x0419ff01, 0x00000150    ; 03a84: v_mad_u32_u24 v3, v1, 0x150, v6
    dd 0xdbfc1f80, 0x02000003    ; 03a90: ds_load_b128 v[2:5], v3 offset:8064
    dd 0xd6520006, 0x04190308    ; 03a98: v_lshl_add_u64 v[6:7], v[8:9], 1, v[6:7]
    dd 0xbf860400    ; 03aa0: s_set_vgpr_msb 0x400
    dd 0x50100c04    ; 03aa4: v_add_nc_u64_e32 v[8:9], s[4:5], v[6:7]
    dd 0xbfc60000    ; 03aa8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 03aac: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50140c06    ; 03ab8: v_add_nc_u64_e32 v[10:11], s[6:7], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 03abc: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50180c08    ; 03ac8: v_add_nc_u64_e32 v[12:13], s[8:9], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 03acc: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x500c0c0a    ; 03ad8: v_add_nc_u64_e32 v[6:7], s[10:11], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x00000006    ; 03adc: global_store_b128 v[6:7], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 03ae8: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 03aec: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380402a0    ; 03af0: v_or_b32_e32 v2, 32, v1
    dd 0xbe80007e    ; 03af4: s_mov_b32 s0, exec_lo
    dd 0x7d980421    ; 03af8: v_cmpx_gt_u32_e32 s33, v2
    dd 0xbfa50021    ; 03afc: s_cbranch_execz 33
    dd 0x380e0422    ; 03b00: v_or_b32_e32 v7, s34, v2
    dd 0xbf860004    ; 03b04: s_set_vgpr_msb 4
    dd 0x300c4684    ; 03b08: v_lshlrev_b32_e32 v6, 4, v35 /*v291*/
    dd 0xd6fa0008, 0x0039ff07, 0x00001400    ; 03b0c: v_mad_nc_u64_u32 v[8:9], v7, 0x1400, s[14:15]
    dd 0x7e0e0280    ; 03b18: v_mov_b32_e32 v7, 0
    dd 0xd60b0003, 0x0419ff01, 0x00000150    ; 03b1c: v_mad_u32_u24 v3, v1, 0x150, v6
    dd 0xdbfc2a00, 0x02000003    ; 03b28: ds_load_b128 v[2:5], v3 offset:10752
    dd 0xd6520006, 0x04190308    ; 03b30: v_lshl_add_u64 v[6:7], v[8:9], 1, v[6:7]
    dd 0xbf860400    ; 03b38: s_set_vgpr_msb 0x400
    dd 0x50100c04    ; 03b3c: v_add_nc_u64_e32 v[8:9], s[4:5], v[6:7]
    dd 0xbfc60000    ; 03b40: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 03b44: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50140c06    ; 03b50: v_add_nc_u64_e32 v[10:11], s[6:7], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 03b54: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50180c08    ; 03b60: v_add_nc_u64_e32 v[12:13], s[8:9], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 03b64: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x500c0c0a    ; 03b70: v_add_nc_u64_e32 v[6:7], s[10:11], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x00000006    ; 03b74: global_store_b128 v[6:7], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 03b80: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 03b84: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380402a8    ; 03b88: v_or_b32_e32 v2, 40, v1
    dd 0xbe80007e    ; 03b8c: s_mov_b32 s0, exec_lo
    dd 0x7d980421    ; 03b90: v_cmpx_gt_u32_e32 s33, v2
    dd 0xbfa50021    ; 03b94: s_cbranch_execz 33
    dd 0x380e0422    ; 03b98: v_or_b32_e32 v7, s34, v2
    dd 0xbf860004    ; 03b9c: s_set_vgpr_msb 4
    dd 0x300c4684    ; 03ba0: v_lshlrev_b32_e32 v6, 4, v35 /*v291*/
    dd 0xd6fa0008, 0x0039ff07, 0x00001400    ; 03ba4: v_mad_nc_u64_u32 v[8:9], v7, 0x1400, s[14:15]
    dd 0x7e0e0280    ; 03bb0: v_mov_b32_e32 v7, 0
    dd 0xd60b0003, 0x0419ff01, 0x00000150    ; 03bb4: v_mad_u32_u24 v3, v1, 0x150, v6
    dd 0xdbfc3480, 0x02000003    ; 03bc0: ds_load_b128 v[2:5], v3 offset:13440
    dd 0xd6520006, 0x04190308    ; 03bc8: v_lshl_add_u64 v[6:7], v[8:9], 1, v[6:7]
    dd 0xbf860400    ; 03bd0: s_set_vgpr_msb 0x400
    dd 0x50100c04    ; 03bd4: v_add_nc_u64_e32 v[8:9], s[4:5], v[6:7]
    dd 0xbfc60000    ; 03bd8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 03bdc: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50140c06    ; 03be8: v_add_nc_u64_e32 v[10:11], s[6:7], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 03bec: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50180c08    ; 03bf8: v_add_nc_u64_e32 v[12:13], s[8:9], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 03bfc: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x500c0c0a    ; 03c08: v_add_nc_u64_e32 v[6:7], s[10:11], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x00000006    ; 03c0c: global_store_b128 v[6:7], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 03c18: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 03c1c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380402b0    ; 03c20: v_or_b32_e32 v2, 48, v1
    dd 0xbe80007e    ; 03c24: s_mov_b32 s0, exec_lo
    dd 0x7d980421    ; 03c28: v_cmpx_gt_u32_e32 s33, v2
    dd 0xbfa50021    ; 03c2c: s_cbranch_execz 33
    dd 0x380e0422    ; 03c30: v_or_b32_e32 v7, s34, v2
    dd 0xbf860004    ; 03c34: s_set_vgpr_msb 4
    dd 0x300c4684    ; 03c38: v_lshlrev_b32_e32 v6, 4, v35 /*v291*/
    dd 0xd6fa0008, 0x0039ff07, 0x00001400    ; 03c3c: v_mad_nc_u64_u32 v[8:9], v7, 0x1400, s[14:15]
    dd 0x7e0e0280    ; 03c48: v_mov_b32_e32 v7, 0
    dd 0xd60b0003, 0x0419ff01, 0x00000150    ; 03c4c: v_mad_u32_u24 v3, v1, 0x150, v6
    dd 0xdbfc3f00, 0x02000003    ; 03c58: ds_load_b128 v[2:5], v3 offset:16128
    dd 0xd6520006, 0x04190308    ; 03c60: v_lshl_add_u64 v[6:7], v[8:9], 1, v[6:7]
    dd 0xbf860400    ; 03c68: s_set_vgpr_msb 0x400
    dd 0x50100c04    ; 03c6c: v_add_nc_u64_e32 v[8:9], s[4:5], v[6:7]
    dd 0xbfc60000    ; 03c70: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 03c74: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50140c06    ; 03c80: v_add_nc_u64_e32 v[10:11], s[6:7], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 03c84: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50180c08    ; 03c90: v_add_nc_u64_e32 v[12:13], s[8:9], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 03c94: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x500c0c0a    ; 03ca0: v_add_nc_u64_e32 v[6:7], s[10:11], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x00000006    ; 03ca4: global_store_b128 v[6:7], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 03cb0: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 03cb4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380402b8    ; 03cb8: v_or_b32_e32 v2, 56, v1
    dd 0xbe80007e    ; 03cbc: s_mov_b32 s0, exec_lo
    dd 0x7d980421    ; 03cc0: v_cmpx_gt_u32_e32 s33, v2
    dd 0xbfa50021    ; 03cc4: s_cbranch_execz 33
    dd 0x380e0422    ; 03cc8: v_or_b32_e32 v7, s34, v2
    dd 0xbf860004    ; 03ccc: s_set_vgpr_msb 4
    dd 0x300c4684    ; 03cd0: v_lshlrev_b32_e32 v6, 4, v35 /*v291*/
    dd 0xd6fa0008, 0x0039ff07, 0x00001400    ; 03cd4: v_mad_nc_u64_u32 v[8:9], v7, 0x1400, s[14:15]
    dd 0x7e0e0280    ; 03ce0: v_mov_b32_e32 v7, 0
    dd 0xd60b0003, 0x0419ff01, 0x00000150    ; 03ce4: v_mad_u32_u24 v3, v1, 0x150, v6
    dd 0xdbfc4980, 0x02000003    ; 03cf0: ds_load_b128 v[2:5], v3 offset:18816
    dd 0xd6520006, 0x04190308    ; 03cf8: v_lshl_add_u64 v[6:7], v[8:9], 1, v[6:7]
    dd 0xbf860400    ; 03d00: s_set_vgpr_msb 0x400
    dd 0x50100c04    ; 03d04: v_add_nc_u64_e32 v[8:9], s[4:5], v[6:7]
    dd 0xbfc60000    ; 03d08: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 03d0c: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50140c06    ; 03d18: v_add_nc_u64_e32 v[10:11], s[6:7], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 03d1c: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50180c08    ; 03d28: v_add_nc_u64_e32 v[12:13], s[8:9], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 03d2c: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x500c0c0a    ; 03d38: v_add_nc_u64_e32 v[6:7], s[10:11], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x00000006    ; 03d3c: global_store_b128 v[6:7], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 03d48: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 03d4c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380402c0    ; 03d50: v_or_b32_e32 v2, 64, v1
    dd 0xbe80007e    ; 03d54: s_mov_b32 s0, exec_lo
    dd 0x7d980421    ; 03d58: v_cmpx_gt_u32_e32 s33, v2
    dd 0xbfa50021    ; 03d5c: s_cbranch_execz 33
    dd 0x380e0422    ; 03d60: v_or_b32_e32 v7, s34, v2
    dd 0xbf860004    ; 03d64: s_set_vgpr_msb 4
    dd 0x300c4684    ; 03d68: v_lshlrev_b32_e32 v6, 4, v35 /*v291*/
    dd 0xd6fa0008, 0x0039ff07, 0x00001400    ; 03d6c: v_mad_nc_u64_u32 v[8:9], v7, 0x1400, s[14:15]
    dd 0x7e0e0280    ; 03d78: v_mov_b32_e32 v7, 0
    dd 0xd60b0003, 0x0419ff01, 0x00000150    ; 03d7c: v_mad_u32_u24 v3, v1, 0x150, v6
    dd 0xdbfc5400, 0x02000003    ; 03d88: ds_load_b128 v[2:5], v3 offset:21504
    dd 0xd6520006, 0x04190308    ; 03d90: v_lshl_add_u64 v[6:7], v[8:9], 1, v[6:7]
    dd 0xbf860400    ; 03d98: s_set_vgpr_msb 0x400
    dd 0x50100c04    ; 03d9c: v_add_nc_u64_e32 v[8:9], s[4:5], v[6:7]
    dd 0xbfc60000    ; 03da0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 03da4: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50140c06    ; 03db0: v_add_nc_u64_e32 v[10:11], s[6:7], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 03db4: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50180c08    ; 03dc0: v_add_nc_u64_e32 v[12:13], s[8:9], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 03dc4: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x500c0c0a    ; 03dd0: v_add_nc_u64_e32 v[6:7], s[10:11], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x00000006    ; 03dd4: global_store_b128 v[6:7], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 03de0: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 03de4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380402ff, 0x00000048    ; 03de8: v_or_b32_e32 v2, 0x48, v1
    dd 0xbe80007e    ; 03df0: s_mov_b32 s0, exec_lo
    dd 0x7d980421    ; 03df4: v_cmpx_gt_u32_e32 s33, v2
    dd 0xbfa50021    ; 03df8: s_cbranch_execz 33
    dd 0x4a0e0422    ; 03dfc: v_add_nc_u32_e32 v7, s34, v2
    dd 0xbf860004    ; 03e00: s_set_vgpr_msb 4
    dd 0x300c4684    ; 03e04: v_lshlrev_b32_e32 v6, 4, v35 /*v291*/
    dd 0xd6fa0008, 0x0039ff07, 0x00001400    ; 03e08: v_mad_nc_u64_u32 v[8:9], v7, 0x1400, s[14:15]
    dd 0x7e0e0280    ; 03e14: v_mov_b32_e32 v7, 0
    dd 0xd60b0003, 0x0419ff01, 0x00000150    ; 03e18: v_mad_u32_u24 v3, v1, 0x150, v6
    dd 0xdbfc5e80, 0x02000003    ; 03e24: ds_load_b128 v[2:5], v3 offset:24192
    dd 0xd6520006, 0x04190308    ; 03e2c: v_lshl_add_u64 v[6:7], v[8:9], 1, v[6:7]
    dd 0xbf860400    ; 03e34: s_set_vgpr_msb 0x400
    dd 0x50100c04    ; 03e38: v_add_nc_u64_e32 v[8:9], s[4:5], v[6:7]
    dd 0xbfc60000    ; 03e3c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 03e40: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50140c06    ; 03e4c: v_add_nc_u64_e32 v[10:11], s[6:7], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 03e50: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50180c08    ; 03e5c: v_add_nc_u64_e32 v[12:13], s[8:9], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 03e60: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x500c0c0a    ; 03e6c: v_add_nc_u64_e32 v[6:7], s[10:11], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x00000006    ; 03e70: global_store_b128 v[6:7], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 03e7c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 03e80: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380402ff, 0x00000050    ; 03e84: v_or_b32_e32 v2, 0x50, v1
    dd 0xbe80007e    ; 03e8c: s_mov_b32 s0, exec_lo
    dd 0x7d980421    ; 03e90: v_cmpx_gt_u32_e32 s33, v2
    dd 0xbfa50021    ; 03e94: s_cbranch_execz 33
    dd 0x4a0e0422    ; 03e98: v_add_nc_u32_e32 v7, s34, v2
    dd 0xbf860004    ; 03e9c: s_set_vgpr_msb 4
    dd 0x300c4684    ; 03ea0: v_lshlrev_b32_e32 v6, 4, v35 /*v291*/
    dd 0xd6fa0008, 0x0039ff07, 0x00001400    ; 03ea4: v_mad_nc_u64_u32 v[8:9], v7, 0x1400, s[14:15]
    dd 0x7e0e0280    ; 03eb0: v_mov_b32_e32 v7, 0
    dd 0xd60b0003, 0x0419ff01, 0x00000150    ; 03eb4: v_mad_u32_u24 v3, v1, 0x150, v6
    dd 0xdbfc6900, 0x02000003    ; 03ec0: ds_load_b128 v[2:5], v3 offset:26880
    dd 0xd6520006, 0x04190308    ; 03ec8: v_lshl_add_u64 v[6:7], v[8:9], 1, v[6:7]
    dd 0xbf860400    ; 03ed0: s_set_vgpr_msb 0x400
    dd 0x50100c04    ; 03ed4: v_add_nc_u64_e32 v[8:9], s[4:5], v[6:7]
    dd 0xbfc60000    ; 03ed8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 03edc: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50140c06    ; 03ee8: v_add_nc_u64_e32 v[10:11], s[6:7], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 03eec: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50180c08    ; 03ef8: v_add_nc_u64_e32 v[12:13], s[8:9], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 03efc: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x500c0c0a    ; 03f08: v_add_nc_u64_e32 v[6:7], s[10:11], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x00000006    ; 03f0c: global_store_b128 v[6:7], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 03f18: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 03f1c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380402ff, 0x00000058    ; 03f20: v_or_b32_e32 v2, 0x58, v1
    dd 0xbe80007e    ; 03f28: s_mov_b32 s0, exec_lo
    dd 0x7d980421    ; 03f2c: v_cmpx_gt_u32_e32 s33, v2
    dd 0xbfa50021    ; 03f30: s_cbranch_execz 33
    dd 0x4a0e0422    ; 03f34: v_add_nc_u32_e32 v7, s34, v2
    dd 0xbf860004    ; 03f38: s_set_vgpr_msb 4
    dd 0x300c4684    ; 03f3c: v_lshlrev_b32_e32 v6, 4, v35 /*v291*/
    dd 0xd6fa0008, 0x0039ff07, 0x00001400    ; 03f40: v_mad_nc_u64_u32 v[8:9], v7, 0x1400, s[14:15]
    dd 0x7e0e0280    ; 03f4c: v_mov_b32_e32 v7, 0
    dd 0xd60b0003, 0x0419ff01, 0x00000150    ; 03f50: v_mad_u32_u24 v3, v1, 0x150, v6
    dd 0xdbfc7380, 0x02000003    ; 03f5c: ds_load_b128 v[2:5], v3 offset:29568
    dd 0xd6520006, 0x04190308    ; 03f64: v_lshl_add_u64 v[6:7], v[8:9], 1, v[6:7]
    dd 0xbf860400    ; 03f6c: s_set_vgpr_msb 0x400
    dd 0x50100c04    ; 03f70: v_add_nc_u64_e32 v[8:9], s[4:5], v[6:7]
    dd 0xbfc60000    ; 03f74: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 03f78: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50140c06    ; 03f84: v_add_nc_u64_e32 v[10:11], s[6:7], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 03f88: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50180c08    ; 03f94: v_add_nc_u64_e32 v[12:13], s[8:9], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 03f98: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x500c0c0a    ; 03fa4: v_add_nc_u64_e32 v[6:7], s[10:11], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x00000006    ; 03fa8: global_store_b128 v[6:7], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 03fb4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 03fb8: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380402ff, 0x00000060    ; 03fbc: v_or_b32_e32 v2, 0x60, v1
    dd 0xbe80007e    ; 03fc4: s_mov_b32 s0, exec_lo
    dd 0x7d980421    ; 03fc8: v_cmpx_gt_u32_e32 s33, v2
    dd 0xbfa50021    ; 03fcc: s_cbranch_execz 33
    dd 0x4a0e0422    ; 03fd0: v_add_nc_u32_e32 v7, s34, v2
    dd 0xbf860004    ; 03fd4: s_set_vgpr_msb 4
    dd 0x300c4684    ; 03fd8: v_lshlrev_b32_e32 v6, 4, v35 /*v291*/
    dd 0xd6fa0008, 0x0039ff07, 0x00001400    ; 03fdc: v_mad_nc_u64_u32 v[8:9], v7, 0x1400, s[14:15]
    dd 0x7e0e0280    ; 03fe8: v_mov_b32_e32 v7, 0
    dd 0xd60b0003, 0x0419ff01, 0x00000150    ; 03fec: v_mad_u32_u24 v3, v1, 0x150, v6
    dd 0xdbfc7e00, 0x02000003    ; 03ff8: ds_load_b128 v[2:5], v3 offset:32256
    dd 0xd6520006, 0x04190308    ; 04000: v_lshl_add_u64 v[6:7], v[8:9], 1, v[6:7]
    dd 0xbf860400    ; 04008: s_set_vgpr_msb 0x400
    dd 0x50100c04    ; 0400c: v_add_nc_u64_e32 v[8:9], s[4:5], v[6:7]
    dd 0xbfc60000    ; 04010: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 04014: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50140c06    ; 04020: v_add_nc_u64_e32 v[10:11], s[6:7], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 04024: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50180c08    ; 04030: v_add_nc_u64_e32 v[12:13], s[8:9], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 04034: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x500c0c0a    ; 04040: v_add_nc_u64_e32 v[6:7], s[10:11], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x00000006    ; 04044: global_store_b128 v[6:7], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 04050: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04054: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380402ff, 0x00000068    ; 04058: v_or_b32_e32 v2, 0x68, v1
    dd 0xbe80007e    ; 04060: s_mov_b32 s0, exec_lo
    dd 0x7d980421    ; 04064: v_cmpx_gt_u32_e32 s33, v2
    dd 0xbfa50021    ; 04068: s_cbranch_execz 33
    dd 0x4a0e0422    ; 0406c: v_add_nc_u32_e32 v7, s34, v2
    dd 0xbf860004    ; 04070: s_set_vgpr_msb 4
    dd 0x300c4684    ; 04074: v_lshlrev_b32_e32 v6, 4, v35 /*v291*/
    dd 0xd6fa0008, 0x0039ff07, 0x00001400    ; 04078: v_mad_nc_u64_u32 v[8:9], v7, 0x1400, s[14:15]
    dd 0x7e0e0280    ; 04084: v_mov_b32_e32 v7, 0
    dd 0xd60b0003, 0x0419ff01, 0x00000150    ; 04088: v_mad_u32_u24 v3, v1, 0x150, v6
    dd 0xdbfc8880, 0x02000003    ; 04094: ds_load_b128 v[2:5], v3 offset:34944
    dd 0xd6520006, 0x04190308    ; 0409c: v_lshl_add_u64 v[6:7], v[8:9], 1, v[6:7]
    dd 0xbf860400    ; 040a4: s_set_vgpr_msb 0x400
    dd 0x50100c04    ; 040a8: v_add_nc_u64_e32 v[8:9], s[4:5], v[6:7]
    dd 0xbfc60000    ; 040ac: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 040b0: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50140c06    ; 040bc: v_add_nc_u64_e32 v[10:11], s[6:7], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 040c0: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50180c08    ; 040cc: v_add_nc_u64_e32 v[12:13], s[8:9], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 040d0: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x500c0c0a    ; 040dc: v_add_nc_u64_e32 v[6:7], s[10:11], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x00000006    ; 040e0: global_store_b128 v[6:7], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 040ec: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 040f0: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380402ff, 0x00000070    ; 040f4: v_or_b32_e32 v2, 0x70, v1
    dd 0xbe80007e    ; 040fc: s_mov_b32 s0, exec_lo
    dd 0x7d980421    ; 04100: v_cmpx_gt_u32_e32 s33, v2
    dd 0xbfa50021    ; 04104: s_cbranch_execz 33
    dd 0x4a0e0422    ; 04108: v_add_nc_u32_e32 v7, s34, v2
    dd 0xbf860004    ; 0410c: s_set_vgpr_msb 4
    dd 0x300c4684    ; 04110: v_lshlrev_b32_e32 v6, 4, v35 /*v291*/
    dd 0xd6fa0008, 0x0039ff07, 0x00001400    ; 04114: v_mad_nc_u64_u32 v[8:9], v7, 0x1400, s[14:15]
    dd 0x7e0e0280    ; 04120: v_mov_b32_e32 v7, 0
    dd 0xd60b0003, 0x0419ff01, 0x00000150    ; 04124: v_mad_u32_u24 v3, v1, 0x150, v6
    dd 0xdbfc9300, 0x02000003    ; 04130: ds_load_b128 v[2:5], v3 offset:37632
    dd 0xd6520006, 0x04190308    ; 04138: v_lshl_add_u64 v[6:7], v[8:9], 1, v[6:7]
    dd 0xbf860400    ; 04140: s_set_vgpr_msb 0x400
    dd 0x50100c04    ; 04144: v_add_nc_u64_e32 v[8:9], s[4:5], v[6:7]
    dd 0xbfc60000    ; 04148: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 0414c: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50140c06    ; 04158: v_add_nc_u64_e32 v[10:11], s[6:7], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 0415c: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50180c08    ; 04168: v_add_nc_u64_e32 v[12:13], s[8:9], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 0416c: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x500c0c0a    ; 04178: v_add_nc_u64_e32 v[6:7], s[10:11], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x00000006    ; 0417c: global_store_b128 v[6:7], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 04188: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 0418c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380402ff, 0x00000078    ; 04190: v_or_b32_e32 v2, 0x78, v1
    dd 0xbe80007e    ; 04198: s_mov_b32 s0, exec_lo
    dd 0x7d980421    ; 0419c: v_cmpx_gt_u32_e32 s33, v2
    dd 0xbfa50021    ; 041a0: s_cbranch_execz 33
    dd 0x4a0e0422    ; 041a4: v_add_nc_u32_e32 v7, s34, v2
    dd 0xbf860004    ; 041a8: s_set_vgpr_msb 4
    dd 0x300c4684    ; 041ac: v_lshlrev_b32_e32 v6, 4, v35 /*v291*/
    dd 0xd6fa0008, 0x0039ff07, 0x00001400    ; 041b0: v_mad_nc_u64_u32 v[8:9], v7, 0x1400, s[14:15]
    dd 0x7e0e0280    ; 041bc: v_mov_b32_e32 v7, 0
    dd 0xd60b0003, 0x0419ff01, 0x00000150    ; 041c0: v_mad_u32_u24 v3, v1, 0x150, v6
    dd 0xdbfc9d80, 0x02000003    ; 041cc: ds_load_b128 v[2:5], v3 offset:40320
    dd 0xd6520006, 0x04190308    ; 041d4: v_lshl_add_u64 v[6:7], v[8:9], 1, v[6:7]
    dd 0xbf860400    ; 041dc: s_set_vgpr_msb 0x400
    dd 0x50100c04    ; 041e0: v_add_nc_u64_e32 v[8:9], s[4:5], v[6:7]
    dd 0xbfc60000    ; 041e4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 041e8: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50140c06    ; 041f4: v_add_nc_u64_e32 v[10:11], s[6:7], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 041f8: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50180c08    ; 04204: v_add_nc_u64_e32 v[12:13], s[8:9], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 04208: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x500c0c0a    ; 04214: v_add_nc_u64_e32 v[6:7], s[10:11], v[6:7]
    dd 0xee07407c, 0x011c0000, 0x00000006    ; 04218: global_store_b128 v[6:7], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 04224: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04228: s_or_b32 exec_lo, exec_lo, s0
    dd 0xd6570002, 0x02410700    ; 0422c: v_and_or_b32 v2, v0, 3, 16
    dd 0x32080082    ; 04234: v_lshrrev_b32_e32 v4, 2, v0
    dd 0xbe80007e    ; 04238: s_mov_b32 s0, exec_lo
    dd 0x30040484    ; 0423c: v_lshlrev_b32_e32 v2, 4, v2
    dd 0x7d980821    ; 04240: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5001e    ; 04244: s_cbranch_execz 30
    dd 0xd60b0003, 0x0409ff04, 0x00000150    ; 04248: v_mad_u32_u24 v3, v4, 0x150, v2
    dd 0x4a0a0822    ; 04254: v_add_nc_u32_e32 v5, s34, v4
    dd 0xdbfc0000, 0x06000003    ; 04258: ds_load_b128 v[6:9], v3
    dd 0x7e060280    ; 04260: v_mov_b32_e32 v3, 0
    dd 0xd6fa000a, 0x0039ff05, 0x00001400    ; 04264: v_mad_nc_u64_u32 v[10:11], v5, 0x1400, s[14:15]
    dd 0xd652000a, 0x0409030a    ; 04270: v_lshl_add_u64 v[10:11], v[10:11], 1, v[2:3]
    dd 0x50181404    ; 04278: v_add_nc_u64_e32 v[12:13], s[4:5], v[10:11]
    dd 0xbfc60000    ; 0427c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x031c0000, 0x0000000c    ; 04280: global_store_b128 v[12:13], v[6:9], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x501c1406    ; 0428c: v_add_nc_u64_e32 v[14:15], s[6:7], v[10:11]
    dd 0xee07407c, 0x031c0000, 0x0000000e    ; 04290: global_store_b128 v[14:15], v[6:9], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50201408    ; 0429c: v_add_nc_u64_e32 v[16:17], s[8:9], v[10:11]
    dd 0xee07407c, 0x031c0000, 0x00000010    ; 042a0: global_store_b128 v[16:17], v[6:9], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x5014140a    ; 042ac: v_add_nc_u64_e32 v[10:11], s[10:11], v[10:11]
    dd 0xee07407c, 0x031c0000, 0x0000000a    ; 042b0: global_store_b128 v[10:11], v[6:9], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 042bc: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 042c0: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380608a0    ; 042c4: v_or_b32_e32 v3, 32, v4
    dd 0xbe80007e    ; 042c8: s_mov_b32 s0, exec_lo
    dd 0x7d980621    ; 042cc: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5001e    ; 042d0: s_cbranch_execz 30
    dd 0x4a060622    ; 042d4: v_add_nc_u32_e32 v3, s34, v3
    dd 0xd60b0005, 0x0409ff04, 0x00000150    ; 042d8: v_mad_u32_u24 v5, v4, 0x150, v2
    dd 0xd6fa000a, 0x0039ff03, 0x00001400    ; 042e4: v_mad_nc_u64_u32 v[10:11], v3, 0x1400, s[14:15]
    dd 0x7e060280    ; 042f0: v_mov_b32_e32 v3, 0
    dd 0xdbfc2a00, 0x06000005    ; 042f4: ds_load_b128 v[6:9], v5 offset:10752
    dd 0xd652000a, 0x0409030a    ; 042fc: v_lshl_add_u64 v[10:11], v[10:11], 1, v[2:3]
    dd 0x50181404    ; 04304: v_add_nc_u64_e32 v[12:13], s[4:5], v[10:11]
    dd 0xbfc60000    ; 04308: s_wait_dscnt 0x0
    dd 0xee07407c, 0x031c0000, 0x0000000c    ; 0430c: global_store_b128 v[12:13], v[6:9], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x501c1406    ; 04318: v_add_nc_u64_e32 v[14:15], s[6:7], v[10:11]
    dd 0xee07407c, 0x031c0000, 0x0000000e    ; 0431c: global_store_b128 v[14:15], v[6:9], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50201408    ; 04328: v_add_nc_u64_e32 v[16:17], s[8:9], v[10:11]
    dd 0xee07407c, 0x031c0000, 0x00000010    ; 0432c: global_store_b128 v[16:17], v[6:9], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x5014140a    ; 04338: v_add_nc_u64_e32 v[10:11], s[10:11], v[10:11]
    dd 0xee07407c, 0x031c0000, 0x0000000a    ; 0433c: global_store_b128 v[10:11], v[6:9], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 04348: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 0434c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380608c0    ; 04350: v_or_b32_e32 v3, 64, v4
    dd 0xbe80007e    ; 04354: s_mov_b32 s0, exec_lo
    dd 0x7d980621    ; 04358: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5001e    ; 0435c: s_cbranch_execz 30
    dd 0x4a060622    ; 04360: v_add_nc_u32_e32 v3, s34, v3
    dd 0xd60b0005, 0x0409ff04, 0x00000150    ; 04364: v_mad_u32_u24 v5, v4, 0x150, v2
    dd 0xd6fa000a, 0x0039ff03, 0x00001400    ; 04370: v_mad_nc_u64_u32 v[10:11], v3, 0x1400, s[14:15]
    dd 0x7e060280    ; 0437c: v_mov_b32_e32 v3, 0
    dd 0xdbfc5400, 0x06000005    ; 04380: ds_load_b128 v[6:9], v5 offset:21504
    dd 0xd652000a, 0x0409030a    ; 04388: v_lshl_add_u64 v[10:11], v[10:11], 1, v[2:3]
    dd 0x50181404    ; 04390: v_add_nc_u64_e32 v[12:13], s[4:5], v[10:11]
    dd 0xbfc60000    ; 04394: s_wait_dscnt 0x0
    dd 0xee07407c, 0x031c0000, 0x0000000c    ; 04398: global_store_b128 v[12:13], v[6:9], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x501c1406    ; 043a4: v_add_nc_u64_e32 v[14:15], s[6:7], v[10:11]
    dd 0xee07407c, 0x031c0000, 0x0000000e    ; 043a8: global_store_b128 v[14:15], v[6:9], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50201408    ; 043b4: v_add_nc_u64_e32 v[16:17], s[8:9], v[10:11]
    dd 0xee07407c, 0x031c0000, 0x00000010    ; 043b8: global_store_b128 v[16:17], v[6:9], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x5014140a    ; 043c4: v_add_nc_u64_e32 v[10:11], s[10:11], v[10:11]
    dd 0xee07407c, 0x031c0000, 0x0000000a    ; 043c8: global_store_b128 v[10:11], v[6:9], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 043d4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 043d8: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380608ff, 0x00000060    ; 043dc: v_or_b32_e32 v3, 0x60, v4
    dd 0xbe80007e    ; 043e4: s_mov_b32 s0, exec_lo
    dd 0x7d980621    ; 043e8: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5001e    ; 043ec: s_cbranch_execz 30
    dd 0x4a060622    ; 043f0: v_add_nc_u32_e32 v3, s34, v3
    dd 0xd60b0004, 0x0409ff04, 0x00000150    ; 043f4: v_mad_u32_u24 v4, v4, 0x150, v2
    dd 0xd6fa0008, 0x0039ff03, 0x00001400    ; 04400: v_mad_nc_u64_u32 v[8:9], v3, 0x1400, s[14:15]
    dd 0x7e060280    ; 0440c: v_mov_b32_e32 v3, 0
    dd 0xdbfc7e00, 0x04000004    ; 04410: ds_load_b128 v[4:7], v4 offset:32256
    dd 0xd6520002, 0x04090308    ; 04418: v_lshl_add_u64 v[2:3], v[8:9], 1, v[2:3]
    dd 0x50100404    ; 04420: v_add_nc_u64_e32 v[8:9], s[4:5], v[2:3]
    dd 0xbfc60000    ; 04424: s_wait_dscnt 0x0
    dd 0xee07407c, 0x021c0000, 0x00000008    ; 04428: global_store_b128 v[8:9], v[4:7], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50140406    ; 04434: v_add_nc_u64_e32 v[10:11], s[6:7], v[2:3]
    dd 0xee07407c, 0x021c0000, 0x0000000a    ; 04438: global_store_b128 v[10:11], v[4:7], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50180408    ; 04444: v_add_nc_u64_e32 v[12:13], s[8:9], v[2:3]
    dd 0xee07407c, 0x021c0000, 0x0000000c    ; 04448: global_store_b128 v[12:13], v[4:7], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x5004040a    ; 04454: v_add_nc_u64_e32 v[2:3], s[10:11], v[2:3]
    dd 0xee07407c, 0x021c0000, 0x00000002    ; 04458: global_store_b128 v[2:3], v[4:7], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 04464: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04468: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbe800080    ; 0446c: s_mov_b32 s0, 0
    dd 0x8b6a007e    ; 04470: s_and_b32 vcc_lo, exec_lo, s0
    dd 0xbfa30210    ; 04474: s_cbranch_vccz 528
    dd 0xbf860004    ; 04478: s_set_vgpr_msb 4
    dd 0xca220080, 0x07064684    ; 0447c: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 4, v35 /*v291*/
    dd 0xbf860400    ; 04484: s_set_vgpr_msb 0x400
    dd 0x38220222    ; 04488: v_or_b32_e32 v17, s34, v1
    dd 0xbe8f0080    ; 0448c: s_mov_b32 s15, 0
    dd 0xd60b0010, 0x0419ff01, 0x00000150    ; 04490: v_mad_u32_u24 v16, v1, 0x150, v6
    dd 0x4a020222    ; 0449c: v_add_nc_u32_e32 v1, s34, v1
    dd 0xdbfc0000, 0x02000010    ; 044a0: ds_load_b128 v[2:5], v16
    dd 0x4a240288    ; 044a8: v_add_nc_u32_e32 v18, 8, v1
    dd 0xd6fa0008, 0x0039ff11, 0x00001400    ; 044ac: v_mad_nc_u64_u32 v[8:9], v17, 0x1400, s[14:15]
    dd 0x382222c0    ; 044b8: v_or_b32_e32 v17, 64, v17
    dd 0xd6520008, 0x04190308    ; 044bc: v_lshl_add_u64 v[8:9], v[8:9], 1, v[6:7]
    dd 0x50141004    ; 044c4: v_add_nc_u64_e32 v[10:11], s[4:5], v[8:9]
    dd 0xbfc60000    ; 044c8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 044cc: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50181006    ; 044d8: v_add_nc_u64_e32 v[12:13], s[6:7], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 044dc: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x501c1008    ; 044e8: v_add_nc_u64_e32 v[14:15], s[8:9], v[8:9]
    dd 0x5010100a    ; 044ec: v_add_nc_u64_e32 v[8:9], s[10:11], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 044f0: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 044fc: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6fa0008, 0x0039ff12, 0x00001400    ; 04508: v_mad_nc_u64_u32 v[8:9], v18, 0x1400, s[14:15]
    dd 0x4a240290    ; 04514: v_add_nc_u32_e32 v18, 16, v1
    dd 0xdbfc0a80, 0x02000010    ; 04518: ds_load_b128 v[2:5], v16 offset:2688
    dd 0xd6520008, 0x04190308    ; 04520: v_lshl_add_u64 v[8:9], v[8:9], 1, v[6:7]
    dd 0x50141004    ; 04528: v_add_nc_u64_e32 v[10:11], s[4:5], v[8:9]
    dd 0xbfc60000    ; 0452c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 04530: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50181006    ; 0453c: v_add_nc_u64_e32 v[12:13], s[6:7], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 04540: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x501c1008    ; 0454c: v_add_nc_u64_e32 v[14:15], s[8:9], v[8:9]
    dd 0x5010100a    ; 04550: v_add_nc_u64_e32 v[8:9], s[10:11], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 04554: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 04560: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6fa0008, 0x0039ff12, 0x00001400    ; 0456c: v_mad_nc_u64_u32 v[8:9], v18, 0x1400, s[14:15]
    dd 0x4a240298    ; 04578: v_add_nc_u32_e32 v18, 24, v1
    dd 0xdbfc1500, 0x02000010    ; 0457c: ds_load_b128 v[2:5], v16 offset:5376
    dd 0xd6520008, 0x04190308    ; 04584: v_lshl_add_u64 v[8:9], v[8:9], 1, v[6:7]
    dd 0x50141004    ; 0458c: v_add_nc_u64_e32 v[10:11], s[4:5], v[8:9]
    dd 0xbfc60000    ; 04590: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 04594: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50181006    ; 045a0: v_add_nc_u64_e32 v[12:13], s[6:7], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 045a4: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x501c1008    ; 045b0: v_add_nc_u64_e32 v[14:15], s[8:9], v[8:9]
    dd 0x5010100a    ; 045b4: v_add_nc_u64_e32 v[8:9], s[10:11], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 045b8: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 045c4: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6fa0008, 0x0039ff12, 0x00001400    ; 045d0: v_mad_nc_u64_u32 v[8:9], v18, 0x1400, s[14:15]
    dd 0x4a2402a0    ; 045dc: v_add_nc_u32_e32 v18, 32, v1
    dd 0xdbfc1f80, 0x02000010    ; 045e0: ds_load_b128 v[2:5], v16 offset:8064
    dd 0xd6520008, 0x04190308    ; 045e8: v_lshl_add_u64 v[8:9], v[8:9], 1, v[6:7]
    dd 0x50141004    ; 045f0: v_add_nc_u64_e32 v[10:11], s[4:5], v[8:9]
    dd 0xbfc60000    ; 045f4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 045f8: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50181006    ; 04604: v_add_nc_u64_e32 v[12:13], s[6:7], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 04608: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x501c1008    ; 04614: v_add_nc_u64_e32 v[14:15], s[8:9], v[8:9]
    dd 0x5010100a    ; 04618: v_add_nc_u64_e32 v[8:9], s[10:11], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 0461c: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 04628: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6fa0008, 0x0039ff12, 0x00001400    ; 04634: v_mad_nc_u64_u32 v[8:9], v18, 0x1400, s[14:15]
    dd 0x4a2402a8    ; 04640: v_add_nc_u32_e32 v18, 40, v1
    dd 0xdbfc2a00, 0x02000010    ; 04644: ds_load_b128 v[2:5], v16 offset:10752
    dd 0xd6520008, 0x04190308    ; 0464c: v_lshl_add_u64 v[8:9], v[8:9], 1, v[6:7]
    dd 0x50141004    ; 04654: v_add_nc_u64_e32 v[10:11], s[4:5], v[8:9]
    dd 0xbfc60000    ; 04658: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 0465c: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50181006    ; 04668: v_add_nc_u64_e32 v[12:13], s[6:7], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 0466c: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x501c1008    ; 04678: v_add_nc_u64_e32 v[14:15], s[8:9], v[8:9]
    dd 0x5010100a    ; 0467c: v_add_nc_u64_e32 v[8:9], s[10:11], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 04680: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 0468c: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6fa0008, 0x0039ff12, 0x00001400    ; 04698: v_mad_nc_u64_u32 v[8:9], v18, 0x1400, s[14:15]
    dd 0x4a2402b0    ; 046a4: v_add_nc_u32_e32 v18, 48, v1
    dd 0xdbfc3480, 0x02000010    ; 046a8: ds_load_b128 v[2:5], v16 offset:13440
    dd 0xd6520008, 0x04190308    ; 046b0: v_lshl_add_u64 v[8:9], v[8:9], 1, v[6:7]
    dd 0x50141004    ; 046b8: v_add_nc_u64_e32 v[10:11], s[4:5], v[8:9]
    dd 0xbfc60000    ; 046bc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 046c0: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50181006    ; 046cc: v_add_nc_u64_e32 v[12:13], s[6:7], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 046d0: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x501c1008    ; 046dc: v_add_nc_u64_e32 v[14:15], s[8:9], v[8:9]
    dd 0x5010100a    ; 046e0: v_add_nc_u64_e32 v[8:9], s[10:11], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 046e4: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 046f0: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6fa0008, 0x0039ff12, 0x00001400    ; 046fc: v_mad_nc_u64_u32 v[8:9], v18, 0x1400, s[14:15]
    dd 0x4a2402b8    ; 04708: v_add_nc_u32_e32 v18, 56, v1
    dd 0xdbfc3f00, 0x02000010    ; 0470c: ds_load_b128 v[2:5], v16 offset:16128
    dd 0xd6520008, 0x04190308    ; 04714: v_lshl_add_u64 v[8:9], v[8:9], 1, v[6:7]
    dd 0x50141004    ; 0471c: v_add_nc_u64_e32 v[10:11], s[4:5], v[8:9]
    dd 0xbfc60000    ; 04720: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 04724: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50181006    ; 04730: v_add_nc_u64_e32 v[12:13], s[6:7], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 04734: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x501c1008    ; 04740: v_add_nc_u64_e32 v[14:15], s[8:9], v[8:9]
    dd 0x5010100a    ; 04744: v_add_nc_u64_e32 v[8:9], s[10:11], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 04748: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 04754: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6fa0008, 0x0039ff12, 0x00001400    ; 04760: v_mad_nc_u64_u32 v[8:9], v18, 0x1400, s[14:15]
    dd 0xdbfc4980, 0x02000010    ; 0476c: ds_load_b128 v[2:5], v16 offset:18816
    dd 0xd6520008, 0x04190308    ; 04774: v_lshl_add_u64 v[8:9], v[8:9], 1, v[6:7]
    dd 0x50141004    ; 0477c: v_add_nc_u64_e32 v[10:11], s[4:5], v[8:9]
    dd 0xbfc60000    ; 04780: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 04784: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50181006    ; 04790: v_add_nc_u64_e32 v[12:13], s[6:7], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 04794: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x501c1008    ; 047a0: v_add_nc_u64_e32 v[14:15], s[8:9], v[8:9]
    dd 0x5010100a    ; 047a4: v_add_nc_u64_e32 v[8:9], s[10:11], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 047a8: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 047b4: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6fa0008, 0x0039ff11, 0x00001400    ; 047c0: v_mad_nc_u64_u32 v[8:9], v17, 0x1400, s[14:15]
    dd 0x4a2202ff, 0x00000048    ; 047cc: v_add_nc_u32_e32 v17, 0x48, v1
    dd 0xdbfc5400, 0x02000010    ; 047d4: ds_load_b128 v[2:5], v16 offset:21504
    dd 0xd6520008, 0x04190308    ; 047dc: v_lshl_add_u64 v[8:9], v[8:9], 1, v[6:7]
    dd 0x50141004    ; 047e4: v_add_nc_u64_e32 v[10:11], s[4:5], v[8:9]
    dd 0xbfc60000    ; 047e8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 047ec: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50181006    ; 047f8: v_add_nc_u64_e32 v[12:13], s[6:7], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 047fc: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x501c1008    ; 04808: v_add_nc_u64_e32 v[14:15], s[8:9], v[8:9]
    dd 0x5010100a    ; 0480c: v_add_nc_u64_e32 v[8:9], s[10:11], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 04810: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 0481c: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6fa0008, 0x0039ff11, 0x00001400    ; 04828: v_mad_nc_u64_u32 v[8:9], v17, 0x1400, s[14:15]
    dd 0x4a2202ff, 0x00000050    ; 04834: v_add_nc_u32_e32 v17, 0x50, v1
    dd 0xdbfc5e80, 0x02000010    ; 0483c: ds_load_b128 v[2:5], v16 offset:24192
    dd 0xd6520008, 0x04190308    ; 04844: v_lshl_add_u64 v[8:9], v[8:9], 1, v[6:7]
    dd 0x50141004    ; 0484c: v_add_nc_u64_e32 v[10:11], s[4:5], v[8:9]
    dd 0xbfc60000    ; 04850: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 04854: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50181006    ; 04860: v_add_nc_u64_e32 v[12:13], s[6:7], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 04864: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x501c1008    ; 04870: v_add_nc_u64_e32 v[14:15], s[8:9], v[8:9]
    dd 0x5010100a    ; 04874: v_add_nc_u64_e32 v[8:9], s[10:11], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 04878: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 04884: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6fa0008, 0x0039ff11, 0x00001400    ; 04890: v_mad_nc_u64_u32 v[8:9], v17, 0x1400, s[14:15]
    dd 0x4a2202ff, 0x00000058    ; 0489c: v_add_nc_u32_e32 v17, 0x58, v1
    dd 0xdbfc6900, 0x02000010    ; 048a4: ds_load_b128 v[2:5], v16 offset:26880
    dd 0xd6520008, 0x04190308    ; 048ac: v_lshl_add_u64 v[8:9], v[8:9], 1, v[6:7]
    dd 0x50141004    ; 048b4: v_add_nc_u64_e32 v[10:11], s[4:5], v[8:9]
    dd 0xbfc60000    ; 048b8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 048bc: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50181006    ; 048c8: v_add_nc_u64_e32 v[12:13], s[6:7], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 048cc: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x501c1008    ; 048d8: v_add_nc_u64_e32 v[14:15], s[8:9], v[8:9]
    dd 0x5010100a    ; 048dc: v_add_nc_u64_e32 v[8:9], s[10:11], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 048e0: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 048ec: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6fa0008, 0x0039ff11, 0x00001400    ; 048f8: v_mad_nc_u64_u32 v[8:9], v17, 0x1400, s[14:15]
    dd 0x4a2202ff, 0x00000060    ; 04904: v_add_nc_u32_e32 v17, 0x60, v1
    dd 0xdbfc7380, 0x02000010    ; 0490c: ds_load_b128 v[2:5], v16 offset:29568
    dd 0xd6520008, 0x04190308    ; 04914: v_lshl_add_u64 v[8:9], v[8:9], 1, v[6:7]
    dd 0x50141004    ; 0491c: v_add_nc_u64_e32 v[10:11], s[4:5], v[8:9]
    dd 0xbfc60000    ; 04920: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 04924: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50181006    ; 04930: v_add_nc_u64_e32 v[12:13], s[6:7], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 04934: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x501c1008    ; 04940: v_add_nc_u64_e32 v[14:15], s[8:9], v[8:9]
    dd 0x5010100a    ; 04944: v_add_nc_u64_e32 v[8:9], s[10:11], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 04948: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 04954: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6fa0008, 0x0039ff11, 0x00001400    ; 04960: v_mad_nc_u64_u32 v[8:9], v17, 0x1400, s[14:15]
    dd 0x4a2202ff, 0x00000068    ; 0496c: v_add_nc_u32_e32 v17, 0x68, v1
    dd 0xdbfc7e00, 0x02000010    ; 04974: ds_load_b128 v[2:5], v16 offset:32256
    dd 0xd6520008, 0x04190308    ; 0497c: v_lshl_add_u64 v[8:9], v[8:9], 1, v[6:7]
    dd 0x50141004    ; 04984: v_add_nc_u64_e32 v[10:11], s[4:5], v[8:9]
    dd 0xbfc60000    ; 04988: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 0498c: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50181006    ; 04998: v_add_nc_u64_e32 v[12:13], s[6:7], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 0499c: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x501c1008    ; 049a8: v_add_nc_u64_e32 v[14:15], s[8:9], v[8:9]
    dd 0x5010100a    ; 049ac: v_add_nc_u64_e32 v[8:9], s[10:11], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 049b0: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 049bc: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6fa0008, 0x0039ff11, 0x00001400    ; 049c8: v_mad_nc_u64_u32 v[8:9], v17, 0x1400, s[14:15]
    dd 0x4a2202ff, 0x00000070    ; 049d4: v_add_nc_u32_e32 v17, 0x70, v1
    dd 0xdbfc8880, 0x02000010    ; 049dc: ds_load_b128 v[2:5], v16 offset:34944
    dd 0x4a0202ff, 0x00000078    ; 049e4: v_add_nc_u32_e32 v1, 0x78, v1
    dd 0xd6520008, 0x04190308    ; 049ec: v_lshl_add_u64 v[8:9], v[8:9], 1, v[6:7]
    dd 0x50141004    ; 049f4: v_add_nc_u64_e32 v[10:11], s[4:5], v[8:9]
    dd 0xbfc60000    ; 049f8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 049fc: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50181006    ; 04a08: v_add_nc_u64_e32 v[12:13], s[6:7], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 04a0c: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x501c1008    ; 04a18: v_add_nc_u64_e32 v[14:15], s[8:9], v[8:9]
    dd 0x5010100a    ; 04a1c: v_add_nc_u64_e32 v[8:9], s[10:11], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 04a20: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 04a2c: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6fa0008, 0x0039ff11, 0x00001400    ; 04a38: v_mad_nc_u64_u32 v[8:9], v17, 0x1400, s[14:15]
    dd 0xdbfc9300, 0x02000010    ; 04a44: ds_load_b128 v[2:5], v16 offset:37632
    dd 0xd6520008, 0x04190308    ; 04a4c: v_lshl_add_u64 v[8:9], v[8:9], 1, v[6:7]
    dd 0x50141004    ; 04a54: v_add_nc_u64_e32 v[10:11], s[4:5], v[8:9]
    dd 0xbfc60000    ; 04a58: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 04a5c: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50181006    ; 04a68: v_add_nc_u64_e32 v[12:13], s[6:7], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 04a6c: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x501c1008    ; 04a78: v_add_nc_u64_e32 v[14:15], s[8:9], v[8:9]
    dd 0x5010100a    ; 04a7c: v_add_nc_u64_e32 v[8:9], s[10:11], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 04a80: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 04a8c: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6fa0008, 0x0039ff01, 0x00001400    ; 04a98: v_mad_nc_u64_u32 v[8:9], v1, 0x1400, s[14:15]
    dd 0xdbfc9d80, 0x02000010    ; 04aa4: ds_load_b128 v[2:5], v16 offset:40320
    dd 0xbf860004    ; 04aac: s_set_vgpr_msb 4
    dd 0x361c44b0    ; 04ab0: v_and_b32_e32 v14, 48, v34 /*v290*/
    dd 0xd6520008, 0x04190308    ; 04ab4: v_lshl_add_u64 v[8:9], v[8:9], 1, v[6:7]
    dd 0xbf860400    ; 04abc: s_set_vgpr_msb 0x400
    dd 0x320c0082    ; 04ac0: v_lshrrev_b32_e32 v6, 2, v0
    dd 0x50001004    ; 04ac4: v_add_nc_u64_e32 v[0:1], s[4:5], v[8:9]
    dd 0x4a200c22    ; 04ac8: v_add_nc_u32_e32 v16, s34, v6
    dd 0xbfc60000    ; 04acc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000000    ; 04ad0: global_store_b128 v[0:1], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50141006    ; 04adc: v_add_nc_u64_e32 v[10:11], s[6:7], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 04ae0: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50181008    ; 04aec: v_add_nc_u64_e32 v[12:13], s[8:9], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 04af0: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x5010100a    ; 04afc: v_add_nc_u64_e32 v[8:9], s[10:11], v[8:9]
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 04b00: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6fa0004, 0x0039ff10, 0x00001400    ; 04b0c: v_mad_nc_u64_u32 v[4:5], v16, 0x1400, s[14:15]
    dd 0xd60b000f, 0x0439ff06, 0x00000150    ; 04b18: v_mad_u32_u24 v15, v6, 0x150, v14
    dd 0xbe8000ff, 0x00000100    ; 04b24: s_mov_b32 s0, 0x100
    dd 0xcf4120a0, 0x00100000, 0x06540e0e    ; 04b2c: v_dual_add_nc_u32 v14, 32, v16 :: v_dual_bitop2_b32 v6, s0, v14 bitop3:0x54
    dd 0xdbfc0100, 0x0000000f    ; 04b38: ds_load_b128 v[0:3], v15 offset:256
    dd 0xd6520004, 0x04190304    ; 04b40: v_lshl_add_u64 v[4:5], v[4:5], 1, v[6:7]
    dd 0x50100804    ; 04b48: v_add_nc_u64_e32 v[8:9], s[4:5], v[4:5]
    dd 0xbfc60000    ; 04b4c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x001c0000, 0x00000008    ; 04b50: global_store_b128 v[8:9], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50140806    ; 04b5c: v_add_nc_u64_e32 v[10:11], s[6:7], v[4:5]
    dd 0xee07407c, 0x001c0000, 0x0000000a    ; 04b60: global_store_b128 v[10:11], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50180808    ; 04b6c: v_add_nc_u64_e32 v[12:13], s[8:9], v[4:5]
    dd 0x5008080a    ; 04b70: v_add_nc_u64_e32 v[4:5], s[10:11], v[4:5]
    dd 0xee07407c, 0x001c0000, 0x0000000c    ; 04b74: global_store_b128 v[12:13], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xee07407c, 0x001c0000, 0x00000004    ; 04b80: global_store_b128 v[4:5], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6fa0004, 0x0039ff0e, 0x00001400    ; 04b8c: v_mad_nc_u64_u32 v[4:5], v14, 0x1400, s[14:15]
    dd 0x4a1c20c0    ; 04b98: v_add_nc_u32_e32 v14, 64, v16
    dd 0xdbfc2b00, 0x0000000f    ; 04b9c: ds_load_b128 v[0:3], v15 offset:11008
    dd 0xd6520004, 0x04190304    ; 04ba4: v_lshl_add_u64 v[4:5], v[4:5], 1, v[6:7]
    dd 0x50100804    ; 04bac: v_add_nc_u64_e32 v[8:9], s[4:5], v[4:5]
    dd 0xbfc60000    ; 04bb0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x001c0000, 0x00000008    ; 04bb4: global_store_b128 v[8:9], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50140806    ; 04bc0: v_add_nc_u64_e32 v[10:11], s[6:7], v[4:5]
    dd 0xee07407c, 0x001c0000, 0x0000000a    ; 04bc4: global_store_b128 v[10:11], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50180808    ; 04bd0: v_add_nc_u64_e32 v[12:13], s[8:9], v[4:5]
    dd 0x5008080a    ; 04bd4: v_add_nc_u64_e32 v[4:5], s[10:11], v[4:5]
    dd 0xee07407c, 0x001c0000, 0x0000000c    ; 04bd8: global_store_b128 v[12:13], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xee07407c, 0x001c0000, 0x00000004    ; 04be4: global_store_b128 v[4:5], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6fa0004, 0x0039ff0e, 0x00001400    ; 04bf0: v_mad_nc_u64_u32 v[4:5], v14, 0x1400, s[14:15]
    dd 0xdbfc5500, 0x0000000f    ; 04bfc: ds_load_b128 v[0:3], v15 offset:21760
    dd 0xd6520004, 0x04190304    ; 04c04: v_lshl_add_u64 v[4:5], v[4:5], 1, v[6:7]
    dd 0x50100804    ; 04c0c: v_add_nc_u64_e32 v[8:9], s[4:5], v[4:5]
    dd 0xbfc60000    ; 04c10: s_wait_dscnt 0x0
    dd 0xee07407c, 0x001c0000, 0x00000008    ; 04c14: global_store_b128 v[8:9], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x4a1020ff, 0x00000060    ; 04c20: v_add_nc_u32_e32 v8, 0x60, v16
    dd 0x50140806    ; 04c28: v_add_nc_u64_e32 v[10:11], s[6:7], v[4:5]
    dd 0xee07407c, 0x001c0000, 0x0000000a    ; 04c2c: global_store_b128 v[10:11], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50180808    ; 04c38: v_add_nc_u64_e32 v[12:13], s[8:9], v[4:5]
    dd 0x5008080a    ; 04c3c: v_add_nc_u64_e32 v[4:5], s[10:11], v[4:5]
    dd 0xee07407c, 0x001c0000, 0x0000000c    ; 04c40: global_store_b128 v[12:13], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xee07407c, 0x001c0000, 0x00000004    ; 04c4c: global_store_b128 v[4:5], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6fa0004, 0x0039ff08, 0x00001400    ; 04c58: v_mad_nc_u64_u32 v[4:5], v8, 0x1400, s[14:15]
    dd 0xdbfc7f00, 0x0000000f    ; 04c64: ds_load_b128 v[0:3], v15 offset:32512
    dd 0xd6520004, 0x04190304    ; 04c6c: v_lshl_add_u64 v[4:5], v[4:5], 1, v[6:7]
    dd 0x500c0804    ; 04c74: v_add_nc_u64_e32 v[6:7], s[4:5], v[4:5]
    dd 0xbfc60000    ; 04c78: s_wait_dscnt 0x0
    dd 0xee07407c, 0x001c0000, 0x00000006    ; 04c7c: global_store_b128 v[6:7], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50100806    ; 04c88: v_add_nc_u64_e32 v[8:9], s[6:7], v[4:5]
    dd 0xee07407c, 0x001c0000, 0x00000008    ; 04c8c: global_store_b128 v[8:9], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x50140808    ; 04c98: v_add_nc_u64_e32 v[10:11], s[8:9], v[4:5]
    dd 0xee07407c, 0x001c0000, 0x0000000a    ; 04c9c: global_store_b128 v[10:11], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x5008080a    ; 04ca8: v_add_nc_u64_e32 v[4:5], s[10:11], v[4:5]
    dd 0xee07407c, 0x001c0000, 0x00000004    ; 04cac: global_store_b128 v[4:5], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfb00000    ; 04cb8: s_endpgm
