; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; MXFP8 GEMM 128 x 128 with the push epilogue, non-temporal stores.
; LDS 291456 B, kernarg 216 B, code 45196 B.
bits 64

    db 0x80, 0x72, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0xd8, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xf0, 0x0f, 0x00, 0x00
    db 0x20, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xbf850004    ; 0001c: s_clause 0x4
    dd 0xf4108100, 0xf8000000    ; 00020: s_load_b512 s[4:19], s[0:1], 0x0 nv
    dd 0xf4108900, 0xf8000040    ; 00028: s_load_b512 s[36:51], s[0:1], 0x40 nv
    dd 0xf4108d00, 0xf8000080    ; 00030: s_load_b512 s[52:67], s[0:1], 0x80 nv
    dd 0xf4103300, 0xf80000d0    ; 00038: s_load_b64 s[76:77], s[0:1], 0xd0 nv
    dd 0xf4104700, 0xf80000c0    ; 00040: s_load_b128 s[28:31], s[0:1], 0xc0 nv
    dd 0xbfc70000    ; 00048: s_wait_kmcnt 0x0
    dd 0xbf04810e    ; 0004c: s_cmp_lt_i32 s14, 1
    dd 0xbeb20080    ; 00050: s_mov_b32 s50, 0
    dd 0x980080c1    ; 00054: s_cselect_b32 s0, -1, 0
    dd 0x8101c312    ; 00058: s_add_co_i32 s1, s18, -3
    dd 0xbf0ac201    ; 0005c: s_cmp_lt_u32 s1, -2
    dd 0x980180c1    ; 00060: s_cselect_b32 s1, -1, 0
    dd 0x8c000100    ; 00064: s_or_b32 s0, s0, s1
    dd 0xbf02812e    ; 00068: s_cmp_gt_i32 s46, 1
    dd 0x980180c1    ; 0006c: s_cselect_b32 s1, -1, 0
    dd 0x8102ff10, 0xffffebff    ; 00070: s_add_co_i32 s2, s16, 0xffffebff
    dd 0x8c000001    ; 00078: s_or_b32 s0, s1, s0
    dd 0xbf0aff02, 0xffffefff    ; 0007c: s_cmp_lt_u32 s2, 0xffffefff
    dd 0x980180c1    ; 00084: s_cselect_b32 s1, -1, 0
    dd 0x8c02100f    ; 00088: s_or_b32 s2, s15, s16
    dd 0x8c000001    ; 0008c: s_or_b32 s0, s1, s0
    dd 0x8b01ff02, 0x000000ff    ; 00090: s_and_b32 s1, s2, 0xff
    dd 0x980180c1    ; 00098: s_cselect_b32 s1, -1, 0
    dd 0xb882199c    ; 0009c: s_getreg_b32 s2, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x8c000001    ; 000a0: s_or_b32 s0, s1, s0
    dd 0xbf068002    ; 000a4: s_cmp_eq_u32 s2, 0
    dd 0x980180c1    ; 000a8: s_cselect_b32 s1, -1, 0
    dd 0x9302ff72, 0x0004000c    ; 000ac: s_bfe_u32 s2, ttmp6, 0x4000c
    dd 0xbf078702    ; 000b4: s_cmp_lg_u32 s2, 7
    dd 0x980280c1    ; 000b8: s_cselect_b32 s2, -1, 0
    dd 0x8c010102    ; 000bc: s_or_b32 s1, s2, s1
    dd 0x8c000001    ; 000c0: s_or_b32 s0, s1, s0
    dd 0x8b6a007e    ; 000c4: s_and_b32 vcc_lo, exec_lo, s0
    dd 0xbfa42238    ; 000c8: s_cbranch_vccnz 8760
    dd 0x8100ff0e, 0x000001ff    ; 000cc: s_add_co_i32 s0, s14, 0x1ff
    dd 0x7e620500    ; 000d4: v_readfirstlane_b32 s49, v0
    dd 0x85008900    ; 000d8: s_lshr_b32 s0, s0, 9
    dd 0x8514880f    ; 000dc: s_lshr_b32 s20, s15, 8
    dd 0xbf0a8212    ; 000e0: s_cmp_lt_u32 s18, 2
    dd 0x96001400    ; 000e4: s_mul_i32 s0, s0, s20
    dd 0xbfa20015    ; 000e8: s_cbranch_scc1 21
    dd 0xbe816500    ; 000ec: s_cvt_f32_u32 s1, s0
    dd 0x81820080    ; 000f0: s_sub_co_i32 s2, 0, s0
    dd 0xd6840001, 0x02010001    ; 000f4: v_s_rcp_f32 s1, s1
    dd 0xa201ff01, 0x4f7ffffe    ; 000fc: s_mul_f32 s1, s1, 0x4f7ffffe
    dd 0xbe816701    ; 00104: s_cvt_u32_f32 s1, s1
    dd 0x96020102    ; 00108: s_mul_i32 s2, s2, s1
    dd 0x96820201    ; 0010c: s_mul_hi_u32 s2, s1, s2
    dd 0x81010201    ; 00110: s_add_co_i32 s1, s1, s2
    dd 0x96810175    ; 00114: s_mul_hi_u32 s1, ttmp9, s1
    dd 0x96020001    ; 00118: s_mul_i32 s2, s1, s0
    dd 0x81038101    ; 0011c: s_add_co_i32 s3, s1, 1
    dd 0x81820275    ; 00120: s_sub_co_i32 s2, ttmp9, s2
    dd 0x81920002    ; 00124: s_sub_co_i32 s18, s2, s0
    dd 0xbf090002    ; 00128: s_cmp_ge_u32 s2, s0
    dd 0x98010103    ; 0012c: s_cselect_b32 s1, s3, s1
    dd 0x98020212    ; 00130: s_cselect_b32 s2, s18, s2
    dd 0x81038101    ; 00134: s_add_co_i32 s3, s1, 1
    dd 0xbf090002    ; 00138: s_cmp_ge_u32 s2, s0
    dd 0x98320103    ; 0013c: s_cselect_b32 s50, s3, s1
    dd 0xbe816514    ; 00140: s_cvt_f32_u32 s1, s20
    dd 0x81821480    ; 00144: s_sub_co_i32 s2, 0, s20
    dd 0x96000032    ; 00148: s_mul_i32 s0, s50, s0
    dd 0xbeb30080    ; 0014c: s_mov_b32 s51, 0
    dd 0xd6840001, 0x02010001    ; 00150: v_s_rcp_f32 s1, s1
    dd 0x81800075    ; 00158: s_sub_co_i32 s0, ttmp9, s0
    dd 0xbe830033    ; 0015c: s_mov_b32 s3, s51
    dd 0xa201ff01, 0x4f7ffffe    ; 00160: s_mul_f32 s1, s1, 0x4f7ffffe
    dd 0xbe816701    ; 00168: s_cvt_u32_f32 s1, s1
    dd 0x96020102    ; 0016c: s_mul_i32 s2, s2, s1
    dd 0x96820201    ; 00170: s_mul_hi_u32 s2, s1, s2
    dd 0x81020201    ; 00174: s_add_co_i32 s2, s1, s2
    dd 0xbf068080    ; 00178: s_cmp_eq_u32 0, 0
    dd 0xbe810033    ; 0017c: s_mov_b32 s1, s51
    dd 0xbe804fc1    ; 00180: s_barrier_signal_isfirst -1
    dd 0xaa820200    ; 00184: s_mul_u64 s[2:3], s[0:1], s[2:3]
    dd 0xbf94ffff    ; 00188: s_barrier_wait 0xffff
    dd 0x98018081    ; 0018c: s_cselect_b32 s1, 1, 0
    dd 0xbf078101    ; 00190: s_cmp_lg_u32 s1, 1
    dd 0xbfa20001    ; 00194: s_cbranch_scc1 1
    dd 0xbe804ec3    ; 00198: s_barrier_signal -3
    dd 0x96011403    ; 0019c: s_mul_i32 s1, s3, s20
    dd 0x85158531    ; 001a0: s_lshr_b32 s21, s49, 5
    dd 0x81810100    ; 001a4: s_sub_co_i32 s1, s0, s1
    dd 0x81028103    ; 001a8: s_add_co_i32 s2, s3, 1
    dd 0x81921401    ; 001ac: s_sub_co_i32 s18, s1, s20
    dd 0xbf091401    ; 001b0: s_cmp_ge_u32 s1, s20
    dd 0xbf94fffd    ; 001b4: s_barrier_wait 0xfffd
    dd 0x98020302    ; 001b8: s_cselect_b32 s2, s2, s3
    dd 0x98010112    ; 001bc: s_cselect_b32 s1, s18, s1
    dd 0x81038102    ; 001c0: s_add_co_i32 s3, s2, 1
    dd 0xbf091401    ; 001c4: s_cmp_ge_u32 s1, s20
    dd 0x98020203    ; 001c8: s_cselect_b32 s2, s3, s2
    dd 0x8b018372    ; 001cc: s_and_b32 s1, ttmp6, 3
    dd 0x84128902    ; 001d0: s_lshl_b32 s18, s2, 9
    dd 0x96021402    ; 001d4: s_mul_i32 s2, s2, s20
    dd 0x84038572    ; 001d8: s_lshl_b32 s3, ttmp6, 5
    dd 0x81800200    ; 001dc: s_sub_co_i32 s0, s0, s2
    dd 0x84168701    ; 001e0: s_lshl_b32 s22, s1, 7
    dd 0x8b02ff03, 0x00000180    ; 001e4: s_and_b32 s2, s3, 0x180
    dd 0x84008800    ; 001ec: s_lshl_b32 s0, s0, 8
    dd 0x8b038c72    ; 001f0: s_and_b32 s3, ttmp6, 12
    dd 0x8c221612    ; 001f4: s_or_b32 s34, s18, s22
    dd 0x812e0200    ; 001f8: s_add_co_i32 s46, s0, s2
    dd 0x8414038f    ; 001fc: s_lshl_b32 s20, 15, s3
    dd 0xbf06802f    ; 00200: s_cmp_eq_u32 s47, 0
    dd 0x98192f10    ; 00204: s_cselect_b32 s25, s16, s47
    dd 0x85028510    ; 00208: s_lshr_b32 s2, s16, 5
    dd 0x8a80220e    ; 0020c: s_max_u32 s0, s14, s34
    dd 0xbf068015    ; 00210: s_cmp_eq_u32 s21, 0
    dd 0x985080c1    ; 00214: s_cselect_b32 s80, -1, 0
    dd 0xbf08220e    ; 00218: s_cmp_gt_u32 s14, s34
    dd 0x982f80c1    ; 0021c: s_cselect_b32 s47, -1, 0
    dd 0x8b032f50    ; 00220: s_and_b32 s3, s80, s47
    dd 0x8b037e03    ; 00224: s_and_b32 s3, s3, exec_lo
    dd 0x98038081    ; 00228: s_cselect_b32 s3, 1, 0
    dd 0xbf078103    ; 0022c: s_cmp_lg_u32 s3, 1
    dd 0xbe8300c1    ; 00230: s_mov_b32 s3, -1
    dd 0xbfa10020    ; 00234: s_cbranch_scc0 32
    dd 0xbf078215    ; 00238: s_cmp_lg_u32 s21, 2
    dd 0xbfa2001d    ; 0023c: s_cbranch_scc1 29
    dd 0xbecb0080    ; 00240: s_mov_b32 s75, 0
    dd 0x854a852e    ; 00244: s_lshr_b32 s74, s46, 5
    dd 0xbe83004b    ; 00248: s_mov_b32 s3, s75
    dd 0xaa96322a    ; 0024c: s_mul_u64 s[22:23], s[42:43], s[50:51]
    dd 0xaa9a024a    ; 00250: s_mul_u64 s[26:27], s[74:75], s[2:3]
    dd 0xa98a0a16    ; 00254: s_add_nc_u64 s[10:11], s[22:23], s[10:11]
    dd 0xbed500ff, 0x00047000    ; 00258: s_mov_b32 s85, 0x47000
    dd 0xa9d61a0a    ; 00260: s_add_nc_u64 s[86:87], s[10:11], s[26:27]
    dd 0xbed40081    ; 00264: s_mov_b32 s84, 1
    dd 0x8b03ff57, 0x01ffffff    ; 00268: s_and_b32 s3, s87, 0x1ffffff
    dd 0x8c44ff14, 0x00200000    ; 00270: s_or_b32 s68, s20, 0x200000
    dd 0x84459002    ; 00278: s_lshl_b32 s69, s2, 16
    dd 0xbeca00ff, 0x00010000    ; 0027c: s_mov_b32 s74, 0x10000
    dd 0x8c57ff03, 0x80000000    ; 00284: s_or_b32 s87, s3, 0x80000000
    dd 0xbec80084    ; 0028c: s_mov_b32 s72, 4
    dd 0xbec700ff, 0x00a00000    ; 00290: s_mov_b32 s71, 0xa00000
    dd 0xbec600ff, 0x00040000    ; 00298: s_mov_b32 s70, 0x40000
    dd 0xbec90002    ; 002a0: s_mov_b32 s73, s2
    dd 0xd0710001, 0x7c000000, 0x7c7c4454    ; 002a4: tensor_load_to_lds s[84:87], s[68:75]
    dd 0x7e000000    ; 002b0: v_nop
    dd 0xbe830080    ; 002b4: s_mov_b32 s3, 0
    dd 0x840a0191    ; 002b8: s_lshl_b32 s10, 17, s1
    dd 0x81922200    ; 002bc: s_sub_co_i32 s18, s0, s34
    dd 0x8b007e03    ; 002c0: s_and_b32 s0, s3, exec_lo
    dd 0x98008081    ; 002c4: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 002c8: s_cmp_lg_u32 s0, 1
    dd 0xbe800081    ; 002cc: s_mov_b32 s0, 1
    dd 0xbfa2001d    ; 002d0: s_cbranch_scc1 29
    dd 0xbea30080    ; 002d4: s_mov_b32 s35, 0
    dd 0x85168519    ; 002d8: s_lshr_b32 s22, s25, 5
    dd 0xbe970023    ; 002dc: s_mov_b32 s23, s35
    dd 0xaa9a3226    ; 002e0: s_mul_u64 s[26:27], s[38:39], s[50:51]
    dd 0xaaa61622    ; 002e4: s_mul_u64 s[38:39], s[34:35], s[22:23]
    dd 0xa986061a    ; 002e8: s_add_nc_u64 s[6:7], s[26:27], s[6:7]
    dd 0x84459002    ; 002ec: s_lshl_b32 s69, s2, 16
    dd 0xa9822606    ; 002f0: s_add_nc_u64 s[2:3], s[6:7], s[38:39]
    dd 0xbe8100ff, 0x00042000    ; 002f4: s_mov_b32 s1, 0x42000
    dd 0x8b03ff03, 0x01ffffff    ; 002fc: s_and_b32 s3, s3, 0x1ffffff
    dd 0x8c44ff0a, 0x00200000    ; 00304: s_or_b32 s68, s10, 0x200000
    dd 0x84469012    ; 0030c: s_lshl_b32 s70, s18, 16
    dd 0xbeca00ff, 0x00010000    ; 00310: s_mov_b32 s74, 0x10000
    dd 0xbe83129f    ; 00318: s_bitset1_b32 s3, 31
    dd 0xb0480080    ; 0031c: s_movk_i32 s72, 0x80
    dd 0xbec700ff, 0x00a00000    ; 00320: s_mov_b32 s71, 0xa00000
    dd 0xbec90016    ; 00328: s_mov_b32 s73, s22
    dd 0xbecb0023    ; 0032c: s_mov_b32 s75, s35
    dd 0x7e000000    ; 00330: v_nop
    dd 0xbfcb000a    ; 00334: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c4400    ; 00338: tensor_load_to_lds s[0:3], s[68:75]
    dd 0x7e000000    ; 00344: v_nop
    dd 0x8b0b8115    ; 00348: s_and_b32 s11, s21, 1
    dd 0xbe870080    ; 0034c: s_mov_b32 s7, 0
    dd 0x8421860b    ; 00350: s_lshl_b32 s33, s11, 6
    dd 0x8415820b    ; 00354: s_lshl_b32 s21, s11, 2
    dd 0x8c062122    ; 00358: s_or_b32 s6, s34, s33
    dd 0xbe820019    ; 0035c: s_mov_b32 s2, s25
    dd 0xbe830007    ; 00360: s_mov_b32 s3, s7
    dd 0x8516842e    ; 00364: s_lshr_b32 s22, s46, 4
    dd 0xaa803224    ; 00368: s_mul_u64 s[0:1], s[36:37], s[50:51]
    dd 0xaa9a0206    ; 0036c: s_mul_u64 s[26:27], s[6:7], s[2:3]
    dd 0x8c061516    ; 00370: s_or_b32 s6, s22, s21
    dd 0x84168410    ; 00374: s_lshl_b32 s22, s16, 4
    dd 0xbe970007    ; 00378: s_mov_b32 s23, s7
    dd 0xaa823228    ; 0037c: s_mul_u64 s[2:3], s[40:41], s[50:51]
    dd 0xaaa61606    ; 00380: s_mul_u64 s[38:39], s[6:7], s[22:23]
    dd 0xa9a40400    ; 00384: s_add_nc_u64 s[36:37], s[0:1], s[4:5]
    dd 0xa9800802    ; 00388: s_add_nc_u64 s[0:1], s[2:3], s[8:9]
    dd 0xbf08bf31    ; 0038c: s_cmp_gt_u32 s49, 63
    dd 0xa9ce2600    ; 00390: s_add_nc_u64 s[78:79], s[0:1], s[38:39]
    dd 0x982380c1    ; 00394: s_cselect_b32 s35, -1, 0
    dd 0x84098e0b    ; 00398: s_lshl_b32 s9, s11, 14
    dd 0x8c00ff14, 0x00200000    ; 0039c: s_or_b32 s0, s20, 0x200000
    dd 0xbf082112    ; 003a4: s_cmp_gt_u32 s18, s33
    dd 0xbe810488    ; 003a8: s_brev_b32 s1, 8
    dd 0x985180c1    ; 003ac: s_cselect_b32 s81, -1, 0
    dd 0x81882112    ; 003b0: s_sub_co_i32 s8, s18, s33
    dd 0xbe840084    ; 003b4: s_mov_b32 s4, 4
    dd 0xbe8600ff, 0x00010000    ; 003b8: s_mov_b32 s6, 0x10000
    dd 0xbe8200ff, 0x00040000    ; 003c0: s_mov_b32 s2, 0x40000
    dd 0xbe830001    ; 003c8: s_mov_b32 s3, s1
    dd 0xbe850016    ; 003cc: s_mov_b32 s5, s22
    dd 0x9629ff0b, 0x00004400    ; 003d0: s_mul_i32 s41, s11, 0x4400
    dd 0x8c14ff0a, 0x07700000    ; 003d8: s_or_b32 s20, s10, 0x7700000
    dd 0x84169008    ; 003e0: s_lshl_b32 s22, s8, 16
    dd 0xbe9800c0    ; 003e4: s_mov_b32 s24, 64
    dd 0xbe9500ff, 0x01000000    ; 003e8: s_mov_b32 s21, 0x1000000
    dd 0x8b6a237e    ; 003f0: s_and_b32 vcc_lo, exec_lo, s35
    dd 0xbe8800c1    ; 003f4: s_mov_b32 s8, -1
    dd 0xbfa3000d    ; 003f8: s_cbranch_vccz 13
    dd 0x8b0aff4f, 0x01ffffff    ; 003fc: s_and_b32 s10, s79, 0x1ffffff
    dd 0xbe880081    ; 00404: s_mov_b32 s8, 1
    dd 0x8c0bff0a, 0x80000000    ; 00408: s_or_b32 s11, s10, 0x80000000
    dd 0xbe8a004e    ; 00410: s_mov_b32 s10, s78
    dd 0x7e000000    ; 00414: v_nop
    dd 0xbfcb000a    ; 00418: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0008    ; 0041c: tensor_load_to_lds s[8:11], s[0:7]
    dd 0x7e000000    ; 00428: v_nop
    dd 0xbe880007    ; 0042c: s_mov_b32 s8, s7
    dd 0xa98a1a24    ; 00430: s_add_nc_u64 s[10:11], s[36:37], s[26:27]
    dd 0x8c25ff29, 0x00020000    ; 00434: s_or_b32 s37, s41, 0x20000
    dd 0x8b087e08    ; 0043c: s_and_b32 s8, s8, exec_lo
    dd 0x98088081    ; 00440: s_cselect_b32 s8, 1, 0
    dd 0xbe970015    ; 00444: s_mov_b32 s23, s21
    dd 0xbe9a0006    ; 00448: s_mov_b32 s26, s6
    dd 0xbf078108    ; 0044c: s_cmp_lg_u32 s8, 1
    dd 0xbe9b0007    ; 00450: s_mov_b32 s27, s7
    dd 0xbfa2000f    ; 00454: s_cbranch_scc1 15
    dd 0x8b087e51    ; 00458: s_and_b32 s8, s81, exec_lo
    dd 0x98088081    ; 0045c: s_cselect_b32 s8, 1, 0
    dd 0xbf078108    ; 00460: s_cmp_lg_u32 s8, 1
    dd 0xbfa2000b    ; 00464: s_cbranch_scc1 11
    dd 0x8b08ff0b, 0x01ffffff    ; 00468: s_and_b32 s8, s11, 0x1ffffff
    dd 0xbea40081    ; 00470: s_mov_b32 s36, 1
    dd 0x8c27ff08, 0x80000000    ; 00474: s_or_b32 s39, s8, 0x80000000
    dd 0xbea6000a    ; 0047c: s_mov_b32 s38, s10
    dd 0xbfcb000a    ; 00480: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1424    ; 00484: tensor_load_to_lds s[36:39], s[20:27]
    dd 0x7e000000    ; 00490: v_nop
    dd 0x8b08237e    ; 00494: s_and_b32 s8, exec_lo, s35
    dd 0x98088081    ; 00498: s_cselect_b32 s8, 1, 0
    dd 0xbf078108    ; 0049c: s_cmp_lg_u32 s8, 1
    dd 0xbe8800c1    ; 004a0: s_mov_b32 s8, -1
    dd 0xbfa20010    ; 004a4: s_cbranch_scc1 16
    dd 0xa9c6ff4e, 0x00001000    ; 004a8: s_add_nc_u64 s[70:71], s[78:79], 0x1000
    dd 0x8c45ff09, 0x00008000    ; 004b0: s_or_b32 s69, s9, 0x8000
    dd 0x8b08ff47, 0x01ffffff    ; 004b8: s_and_b32 s8, s71, 0x1ffffff
    dd 0xbec40081    ; 004c0: s_mov_b32 s68, 1
    dd 0x8c47ff08, 0x80000000    ; 004c4: s_or_b32 s71, s8, 0x80000000
    dd 0xbe880080    ; 004cc: s_mov_b32 s8, 0
    dd 0x7e000000    ; 004d0: v_nop
    dd 0xbfcb000a    ; 004d4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0044    ; 004d8: tensor_load_to_lds s[68:71], s[0:7]
    dd 0x7e000000    ; 004e4: v_nop
    dd 0x8b087e08    ; 004e8: s_and_b32 s8, s8, exec_lo
    dd 0x98088081    ; 004ec: s_cselect_b32 s8, 1, 0
    dd 0xbf078108    ; 004f0: s_cmp_lg_u32 s8, 1
    dd 0xbfa20012    ; 004f4: s_cbranch_scc1 18
    dd 0x8b087e51    ; 004f8: s_and_b32 s8, s81, exec_lo
    dd 0x98088081    ; 004fc: s_cselect_b32 s8, 1, 0
    dd 0xbf078108    ; 00500: s_cmp_lg_u32 s8, 1
    dd 0xbfa2000e    ; 00504: s_cbranch_scc1 14
    dd 0xa9c6ff0a, 0x00000100    ; 00508: s_add_nc_u64 s[70:71], s[10:11], 0x100
    dd 0x8145ff29, 0x00028800    ; 00510: s_add_co_i32 s69, s41, 0x28800
    dd 0x8b08ff47, 0x01ffffff    ; 00518: s_and_b32 s8, s71, 0x1ffffff
    dd 0xbec40081    ; 00520: s_mov_b32 s68, 1
    dd 0x8c47ff08, 0x80000000    ; 00524: s_or_b32 s71, s8, 0x80000000
    dd 0xbfcb000a    ; 0052c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1444    ; 00530: tensor_load_to_lds s[68:71], s[20:27]
    dd 0x7e000000    ; 0053c: v_nop
    dd 0x8b08237e    ; 00540: s_and_b32 s8, exec_lo, s35
    dd 0x98088081    ; 00544: s_cselect_b32 s8, 1, 0
    dd 0xbf078108    ; 00548: s_cmp_lg_u32 s8, 1
    dd 0xbe8800c1    ; 0054c: s_mov_b32 s8, -1
    dd 0xbfa20010    ; 00550: s_cbranch_scc1 16
    dd 0xa9c6ff4e, 0x00002000    ; 00554: s_add_nc_u64 s[70:71], s[78:79], 0x2000
    dd 0x8c45ff09, 0x00010000    ; 0055c: s_or_b32 s69, s9, 0x10000
    dd 0x8b08ff47, 0x01ffffff    ; 00564: s_and_b32 s8, s71, 0x1ffffff
    dd 0xbec40081    ; 0056c: s_mov_b32 s68, 1
    dd 0x8c47ff08, 0x80000000    ; 00570: s_or_b32 s71, s8, 0x80000000
    dd 0xbe880080    ; 00578: s_mov_b32 s8, 0
    dd 0x7e000000    ; 0057c: v_nop
    dd 0xbfcb000a    ; 00580: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0044    ; 00584: tensor_load_to_lds s[68:71], s[0:7]
    dd 0x7e000000    ; 00590: v_nop
    dd 0x8b087e08    ; 00594: s_and_b32 s8, s8, exec_lo
    dd 0x98088081    ; 00598: s_cselect_b32 s8, 1, 0
    dd 0xbea80081    ; 0059c: s_mov_b32 s40, 1
    dd 0xbf078108    ; 005a0: s_cmp_lg_u32 s8, 1
    dd 0xbfa20012    ; 005a4: s_cbranch_scc1 18
    dd 0x8b087e51    ; 005a8: s_and_b32 s8, s81, exec_lo
    dd 0x98088081    ; 005ac: s_cselect_b32 s8, 1, 0
    dd 0xbf078108    ; 005b0: s_cmp_lg_u32 s8, 1
    dd 0xbfa2000e    ; 005b4: s_cbranch_scc1 14
    dd 0xa9c6ff0a, 0x00000200    ; 005b8: s_add_nc_u64 s[70:71], s[10:11], 0x200
    dd 0x8145ff29, 0x00031000    ; 005c0: s_add_co_i32 s69, s41, 0x31000
    dd 0x8b08ff47, 0x01ffffff    ; 005c8: s_and_b32 s8, s71, 0x1ffffff
    dd 0xbec40081    ; 005d0: s_mov_b32 s68, 1
    dd 0x8c47ff08, 0x80000000    ; 005d4: s_or_b32 s71, s8, 0x80000000
    dd 0xbfcb000a    ; 005dc: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1444    ; 005e0: tensor_load_to_lds s[68:71], s[20:27]
    dd 0x7e000000    ; 005ec: v_nop
    dd 0xcf212080, 0x0000008f, 0xf34000ca    ; 005f0: v_dual_mov_b32 v202, 0 :: v_dual_bitop2_b32 v243, 15, v0 bitop3:0x40
    dd 0x37f0009f    ; 005fc: v_and_b32_e32 v248, 31, v0
    dd 0x37ec0090    ; 00600: v_and_b32_e32 v246, 16, v0
    dd 0xa9c6ff4e, 0x00003000    ; 00604: s_add_nc_u64 s[70:71], s[78:79], 0x3000
    dd 0x85088631    ; 0060c: s_lshr_b32 s8, s49, 6
    dd 0xcf2121ca, 0x00000021, 0xf754f3cb    ; 00610: v_dual_mov_b32 v203, v202 :: v_dual_bitop2_b32 v247, s33, v243 bitop3:0x54
    dd 0xcf448084, 0x00f801ca, 0xcc0000f2    ; 0061c: v_dual_lshlrev_b32 v242, 4, v248 :: v_dual_mov_b32 v204, v202
    dd 0x8b24ff47, 0x01ffffff    ; 00628: s_and_b32 s36, s71, 0x1ffffff
    dd 0xa9caff0a, 0x00000300    ; 00630: s_add_nc_u64 s[74:75], s[10:11], 0x300
    dd 0xd60b0001, 0x07d9fff7, 0x00000110    ; 00638: v_mad_u32_u24 v1, v247, 0x110, v246
    dd 0x8c47ff24, 0x80000000    ; 00644: s_or_b32 s71, s36, 0x80000000
    dd 0xb02400a0    ; 0064c: s_movk_i32 s36, 0xa0
    dd 0xd65600fa, 0x07c91c08    ; 00650: v_lshl_or_b32 v250, s8, 14, v242
    dd 0xd60b00fb, 0x03fc49f7, 0x00042000    ; 00658: v_mad_u32_u24 v251, v247, s36, 0x42000
    dd 0xbea400ff, 0x00020000    ; 00664: s_mov_b32 s36, 0x20000
    dd 0xcf2121ca, 0x00000024, 0xf95401cd    ; 0066c: v_dual_mov_b32 v205, v202 :: v_dual_bitop2_b32 v249, s36, v1 bitop3:0x54
    dd 0xca1001ca, 0xcece01ca    ; 00678: v_dual_mov_b32 v206, v202 :: v_dual_mov_b32 v207, v202
    dd 0xca1001ca, 0xd0d001ca    ; 00680: v_dual_mov_b32 v208, v202 :: v_dual_mov_b32 v209, v202
    dd 0xca1001ca, 0xeaea01ca    ; 00688: v_dual_mov_b32 v234, v202 :: v_dual_mov_b32 v235, v202
    dd 0xca1001ca, 0xecec01ca    ; 00690: v_dual_mov_b32 v236, v202 :: v_dual_mov_b32 v237, v202
    dd 0xca1001ca, 0xeeee01ca    ; 00698: v_dual_mov_b32 v238, v202 :: v_dual_mov_b32 v239, v202
    dd 0xca1001ca, 0xf0f001ca    ; 006a0: v_dual_mov_b32 v240, v202 :: v_dual_mov_b32 v241, v202
    dd 0xca1001ca, 0xe2e201ca    ; 006a8: v_dual_mov_b32 v226, v202 :: v_dual_mov_b32 v227, v202
    dd 0xca1001ca, 0xe4e401ca    ; 006b0: v_dual_mov_b32 v228, v202 :: v_dual_mov_b32 v229, v202
    dd 0xca1001ca, 0xe6e601ca    ; 006b8: v_dual_mov_b32 v230, v202 :: v_dual_mov_b32 v231, v202
    dd 0xca1001ca, 0xe8e801ca    ; 006c0: v_dual_mov_b32 v232, v202 :: v_dual_mov_b32 v233, v202
    dd 0xca1001ca, 0xdada01ca    ; 006c8: v_dual_mov_b32 v218, v202 :: v_dual_mov_b32 v219, v202
    dd 0xca1001ca, 0xdcdc01ca    ; 006d0: v_dual_mov_b32 v220, v202 :: v_dual_mov_b32 v221, v202
    dd 0xca1001ca, 0xdede01ca    ; 006d8: v_dual_mov_b32 v222, v202 :: v_dual_mov_b32 v223, v202
    dd 0xca1001ca, 0xe0e001ca    ; 006e0: v_dual_mov_b32 v224, v202 :: v_dual_mov_b32 v225, v202
    dd 0xca1001ca, 0xd2d201ca    ; 006e8: v_dual_mov_b32 v210, v202 :: v_dual_mov_b32 v211, v202
    dd 0xca1001ca, 0xd4d401ca    ; 006f0: v_dual_mov_b32 v212, v202 :: v_dual_mov_b32 v213, v202
    dd 0xca1001ca, 0xd6d601ca    ; 006f8: v_dual_mov_b32 v214, v202 :: v_dual_mov_b32 v215, v202
    dd 0xca1001ca, 0xd8d801ca    ; 00700: v_dual_mov_b32 v216, v202 :: v_dual_mov_b32 v217, v202
    dd 0xca1001ca, 0xc2c201ca    ; 00708: v_dual_mov_b32 v194, v202 :: v_dual_mov_b32 v195, v202
    dd 0xca1001ca, 0xc4c401ca    ; 00710: v_dual_mov_b32 v196, v202 :: v_dual_mov_b32 v197, v202
    dd 0xca1001ca, 0xc6c601ca    ; 00718: v_dual_mov_b32 v198, v202 :: v_dual_mov_b32 v199, v202
    dd 0xca1001ca, 0xc8c801ca    ; 00720: v_dual_mov_b32 v200, v202 :: v_dual_mov_b32 v201, v202
    dd 0xca1001ca, 0xbaba01ca    ; 00728: v_dual_mov_b32 v186, v202 :: v_dual_mov_b32 v187, v202
    dd 0xca1001ca, 0xbcbc01ca    ; 00730: v_dual_mov_b32 v188, v202 :: v_dual_mov_b32 v189, v202
    dd 0xca1001ca, 0xbebe01ca    ; 00738: v_dual_mov_b32 v190, v202 :: v_dual_mov_b32 v191, v202
    dd 0xca1001ca, 0xc0c001ca    ; 00740: v_dual_mov_b32 v192, v202 :: v_dual_mov_b32 v193, v202
    dd 0xca1001ca, 0xb2b201ca    ; 00748: v_dual_mov_b32 v178, v202 :: v_dual_mov_b32 v179, v202
    dd 0xca1001ca, 0xb4b401ca    ; 00750: v_dual_mov_b32 v180, v202 :: v_dual_mov_b32 v181, v202
    dd 0xca1001ca, 0xb6b601ca    ; 00758: v_dual_mov_b32 v182, v202 :: v_dual_mov_b32 v183, v202
    dd 0xca1001ca, 0xb8b801ca    ; 00760: v_dual_mov_b32 v184, v202 :: v_dual_mov_b32 v185, v202
    dd 0xca1001ca, 0xaaaa01ca    ; 00768: v_dual_mov_b32 v170, v202 :: v_dual_mov_b32 v171, v202
    dd 0xca1001ca, 0xacac01ca    ; 00770: v_dual_mov_b32 v172, v202 :: v_dual_mov_b32 v173, v202
    dd 0xca1001ca, 0xaeae01ca    ; 00778: v_dual_mov_b32 v174, v202 :: v_dual_mov_b32 v175, v202
    dd 0xca1001ca, 0xb0b001ca    ; 00780: v_dual_mov_b32 v176, v202 :: v_dual_mov_b32 v177, v202
    dd 0xca1001ca, 0xa2a201ca    ; 00788: v_dual_mov_b32 v162, v202 :: v_dual_mov_b32 v163, v202
    dd 0xca1001ca, 0xa4a401ca    ; 00790: v_dual_mov_b32 v164, v202 :: v_dual_mov_b32 v165, v202
    dd 0xca1001ca, 0xa6a601ca    ; 00798: v_dual_mov_b32 v166, v202 :: v_dual_mov_b32 v167, v202
    dd 0xca1001ca, 0xa8a801ca    ; 007a0: v_dual_mov_b32 v168, v202 :: v_dual_mov_b32 v169, v202
    dd 0xca1001ca, 0x9a9a01ca    ; 007a8: v_dual_mov_b32 v154, v202 :: v_dual_mov_b32 v155, v202
    dd 0xca1001ca, 0x9c9c01ca    ; 007b0: v_dual_mov_b32 v156, v202 :: v_dual_mov_b32 v157, v202
    dd 0xca1001ca, 0x9e9e01ca    ; 007b8: v_dual_mov_b32 v158, v202 :: v_dual_mov_b32 v159, v202
    dd 0xca1001ca, 0xa0a001ca    ; 007c0: v_dual_mov_b32 v160, v202 :: v_dual_mov_b32 v161, v202
    dd 0xca1001ca, 0x929201ca    ; 007c8: v_dual_mov_b32 v146, v202 :: v_dual_mov_b32 v147, v202
    dd 0xca1001ca, 0x949401ca    ; 007d0: v_dual_mov_b32 v148, v202 :: v_dual_mov_b32 v149, v202
    dd 0xca1001ca, 0x969601ca    ; 007d8: v_dual_mov_b32 v150, v202 :: v_dual_mov_b32 v151, v202
    dd 0xca1001ca, 0x989801ca    ; 007e0: v_dual_mov_b32 v152, v202 :: v_dual_mov_b32 v153, v202
    dd 0xca1001ca, 0x8a8a01ca    ; 007e8: v_dual_mov_b32 v138, v202 :: v_dual_mov_b32 v139, v202
    dd 0xca1001ca, 0x8c8c01ca    ; 007f0: v_dual_mov_b32 v140, v202 :: v_dual_mov_b32 v141, v202
    dd 0xca1001ca, 0x8e8e01ca    ; 007f8: v_dual_mov_b32 v142, v202 :: v_dual_mov_b32 v143, v202
    dd 0xca1001ca, 0x909001ca    ; 00800: v_dual_mov_b32 v144, v202 :: v_dual_mov_b32 v145, v202
    dd 0xca1001ca, 0x828201ca    ; 00808: v_dual_mov_b32 v130, v202 :: v_dual_mov_b32 v131, v202
    dd 0xca1001ca, 0x848401ca    ; 00810: v_dual_mov_b32 v132, v202 :: v_dual_mov_b32 v133, v202
    dd 0xca1001ca, 0x868601ca    ; 00818: v_dual_mov_b32 v134, v202 :: v_dual_mov_b32 v135, v202
    dd 0xca1001ca, 0x888801ca    ; 00820: v_dual_mov_b32 v136, v202 :: v_dual_mov_b32 v137, v202
    dd 0xca1001ca, 0x7a7a01ca    ; 00828: v_dual_mov_b32 v122, v202 :: v_dual_mov_b32 v123, v202
    dd 0xca1001ca, 0x7c7c01ca    ; 00830: v_dual_mov_b32 v124, v202 :: v_dual_mov_b32 v125, v202
    dd 0xca1001ca, 0x7e7e01ca    ; 00838: v_dual_mov_b32 v126, v202 :: v_dual_mov_b32 v127, v202
    dd 0xca1001ca, 0x808001ca    ; 00840: v_dual_mov_b32 v128, v202 :: v_dual_mov_b32 v129, v202
    dd 0xca1001ca, 0x727201ca    ; 00848: v_dual_mov_b32 v114, v202 :: v_dual_mov_b32 v115, v202
    dd 0xca1001ca, 0x747401ca    ; 00850: v_dual_mov_b32 v116, v202 :: v_dual_mov_b32 v117, v202
    dd 0xca1001ca, 0x767601ca    ; 00858: v_dual_mov_b32 v118, v202 :: v_dual_mov_b32 v119, v202
    dd 0xca1001ca, 0x787801ca    ; 00860: v_dual_mov_b32 v120, v202 :: v_dual_mov_b32 v121, v202
    dd 0x85108810    ; 00868: s_lshr_b32 s16, s16, 8
    dd 0xbfcb0002    ; 0086c: s_wait_tensorcnt 0x2
    dd 0x8b26ff4b, 0x01ffffff    ; 00870: s_and_b32 s38, s75, 0x1ffffff
    dd 0x9652ff08, 0x00000140    ; 00878: s_mul_i32 s82, s8, 0x140
    dd 0x8c4bff26, 0x80000000    ; 00880: s_or_b32 s75, s38, 0x80000000
    dd 0x8124c110    ; 00888: s_add_co_i32 s36, s16, -1
    dd 0xbec40081    ; 0088c: s_mov_b32 s68, 1
    dd 0xbec80081    ; 00890: s_mov_b32 s72, 1
    dd 0x8152ff52, 0x00047000    ; 00894: s_add_co_i32 s82, s82, 0x47000
    dd 0xbed50083    ; 0089c: s_mov_b32 s85, 3
    dd 0xbea70080    ; 008a0: s_mov_b32 s39, 0
    dd 0xbea60080    ; 008a4: s_mov_b32 s38, 0
    dd 0xbed30080    ; 008a8: s_mov_b32 s83, 0
    dd 0xbe804ec1    ; 008ac: s_barrier_signal -1
    dd 0xbfa00018    ; 008b0: s_branch 24
    dd 0xbe804ec1    ; 008b4: s_barrier_signal -1
    dd 0xbfc60000    ; 008b8: s_wait_dscnt 0x0
    dd 0xcc350000, 0x02023501, 0xcc3300da, 0x076a4532    ; 008bc: v_wmma_scale_f32_16x16x128_f8f6f4 v[218:225], v[50:65], v[34:49], v[218:225], v1, v26
    dd 0x81268154    ; 008cc: s_add_co_i32 s38, s84, 1
    dd 0xbed50054    ; 008d0: s_mov_b32 s85, s84
    dd 0xbf078426    ; 008d4: s_cmp_lg_u32 s38, 4
    dd 0x98268026    ; 008d8: s_cselect_b32 s38, s38, 0
    dd 0xbf061053    ; 008dc: s_cmp_eq_u32 s83, s16
    dd 0xcc350000, 0x02023701, 0xcc3300b2, 0x06ca8532    ; 008e0: v_wmma_scale_f32_16x16x128_f8f6f4 v[178:185], v[50:65], v[66:81], v[178:185], v1, v27
    dd 0xcc350000, 0x02020501, 0xcc330092, 0x064aa532    ; 008f0: v_wmma_scale_f32_16x16x128_f8f6f4 v[146:153], v[50:65], v[82:97], v[146:153], v1, v2
    dd 0xcc350000, 0x02020701, 0xcc330072, 0x05ca1532    ; 00900: v_wmma_scale_f32_16x16x128_f8f6f4 v[114:121], v[50:65], v[10:25], v[114:121], v1, v3
    dd 0xbfa2019f    ; 00910: s_cbranch_scc1 415
    dd 0xbf078053    ; 00914: s_cmp_lg_u32 s83, 0
    dd 0xbf94ffff    ; 00918: s_barrier_wait 0xffff
    dd 0x982980c1    ; 0091c: s_cselect_b32 s41, -1, 0
    dd 0xbed40026    ; 00920: s_mov_b32 s84, s38
    dd 0x8b6a297e    ; 00924: s_and_b32 vcc_lo, exec_lo, s41
    dd 0xbeaa00c1    ; 00928: s_mov_b32 s42, -1
    dd 0xbfa30006    ; 0092c: s_cbranch_vccz 6
    dd 0x8b267e50    ; 00930: s_and_b32 s38, s80, exec_lo
    dd 0x98268081    ; 00934: s_cselect_b32 s38, 1, 0
    dd 0xbf078126    ; 00938: s_cmp_lg_u32 s38, 1
    dd 0xbfa20001    ; 0093c: s_cbranch_scc1 1
    dd 0xbe804ec3    ; 00940: s_barrier_signal -3
    dd 0xbeaa0080    ; 00944: s_mov_b32 s42, 0
    dd 0x81268353    ; 00948: s_add_co_i32 s38, s83, 3
    dd 0x8b2a7e2a    ; 0094c: s_and_b32 s42, s42, exec_lo
    dd 0x982a8081    ; 00950: s_cselect_b32 s42, 1, 0
    dd 0xbf07812a    ; 00954: s_cmp_lg_u32 s42, 1
    dd 0xbfa2001d    ; 00958: s_cbranch_scc1 29
    dd 0xbf091026    ; 0095c: s_cmp_ge_u32 s38, s16
    dd 0xbfa2001b    ; 00960: s_cbranch_scc1 27
    dd 0x8b6a237e    ; 00964: s_and_b32 vcc_lo, exec_lo, s35
    dd 0xbeaa00c1    ; 00968: s_mov_b32 s42, -1
    dd 0xbfa30008    ; 0096c: s_cbranch_vccz 8
    dd 0x842a8f55    ; 00970: s_lshl_b32 s42, s85, 15
    dd 0x8c452a09    ; 00974: s_or_b32 s69, s9, s42
    dd 0xbeaa0080    ; 00978: s_mov_b32 s42, 0
    dd 0xbfcb000a    ; 0097c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0044    ; 00980: tensor_load_to_lds s[68:71], s[0:7]
    dd 0x7e000000    ; 0098c: v_nop
    dd 0x8b2a7e2a    ; 00990: s_and_b32 s42, s42, exec_lo
    dd 0x982a8081    ; 00994: s_cselect_b32 s42, 1, 0
    dd 0xbf07812a    ; 00998: s_cmp_lg_u32 s42, 1
    dd 0xbfa2000c    ; 0099c: s_cbranch_scc1 12
    dd 0x8b2a7e51    ; 009a0: s_and_b32 s42, s81, exec_lo
    dd 0x982a8081    ; 009a4: s_cselect_b32 s42, 1, 0
    dd 0xbf07812a    ; 009a8: s_cmp_lg_u32 s42, 1
    dd 0xbfa20008    ; 009ac: s_cbranch_scc1 8
    dd 0x962aff55, 0x00008800    ; 009b0: s_mul_i32 s42, s85, 0x8800
    dd 0x81492a25    ; 009b8: s_add_co_i32 s73, s37, s42
    dd 0xbfcb000a    ; 009bc: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1448    ; 009c0: tensor_load_to_lds s[72:75], s[20:27]
    dd 0x7e000000    ; 009cc: v_nop
    dd 0xd63500fd, 0x07e5fe54, 0x00008800    ; 009d0: v_mad_u32 v253, s84, 0x8800, v249
    dd 0x842a8353    ; 009dc: s_lshl_b32 s42, s83, 3
    dd 0xbf0a1026    ; 009e0: s_cmp_lt_u32 s38, s16
    dd 0xd64600fc, 0x07e91e54    ; 009e4: v_lshl_add_u32 v252, s84, 15, v250
    dd 0x984580c1    ; 009ec: s_cselect_b32 s69, -1, 0
    dd 0x81492a52    ; 009f0: s_add_co_i32 s73, s82, s42
    dd 0xca200049, 0x01fff62a    ; 009f4: v_dual_mov_b32 v1, s73 :: v_dual_add_nc_u32 v254, s42, v251
    dd 0xdbfc0000, 0x220000fd    ; 009fc: ds_load_b128 v[34:37], v253
    dd 0xdbfc0020, 0x260000fd    ; 00a04: ds_load_b128 v[38:41], v253 offset:32
    dd 0xdbfc0040, 0x2a0000fd    ; 00a0c: ds_load_b128 v[42:45], v253 offset:64
    dd 0xdbfc0060, 0x2e0000fd    ; 00a14: ds_load_b128 v[46:49], v253 offset:96
    dd 0xd8e00a00, 0x620000fe    ; 00a1c: ds_load_2addr_stride64_b32 v[98:99], v254 offset1:10
    dd 0xdbfc0000, 0x520000fc    ; 00a24: ds_load_b128 v[82:85], v252
    dd 0xdbfc0200, 0x560000fc    ; 00a2c: ds_load_b128 v[86:89], v252 offset:512
    dd 0xd8d80000, 0x64000001    ; 00a34: ds_load_b32 v100, v1
    dd 0xdbfc0400, 0x5a0000fc    ; 00a3c: ds_load_b128 v[90:93], v252 offset:1024
    dd 0xdbfc0600, 0x5e0000fc    ; 00a44: ds_load_b128 v[94:97], v252 offset:1536
    dd 0xdbfc1100, 0x320000fd    ; 00a4c: ds_load_b128 v[50:53], v253 offset:4352
    dd 0xdbfc1120, 0x360000fd    ; 00a54: ds_load_b128 v[54:57], v253 offset:4384
    dd 0xdbfc1140, 0x3a0000fd    ; 00a5c: ds_load_b128 v[58:61], v253 offset:4416
    dd 0xdbfc1160, 0x3e0000fd    ; 00a64: ds_load_b128 v[62:65], v253 offset:4448
    dd 0xdbfc2200, 0x120000fd    ; 00a6c: ds_load_b128 v[18:21], v253 offset:8704
    dd 0xdbfc2220, 0x160000fd    ; 00a74: ds_load_b128 v[22:25], v253 offset:8736
    dd 0xdbfc2240, 0x1a0000fd    ; 00a7c: ds_load_b128 v[26:29], v253 offset:8768
    dd 0xdbfc2260, 0x1e0000fd    ; 00a84: ds_load_b128 v[30:33], v253 offset:8800
    dd 0xd8e01e14, 0xf40000fe    ; 00a8c: ds_load_2addr_stride64_b32 v[244:245], v254 offset0:20 offset1:30
    dd 0xdbfc3300, 0x020000fd    ; 00a94: ds_load_b128 v[2:5], v253 offset:13056
    dd 0xdbfc3320, 0x060000fd    ; 00a9c: ds_load_b128 v[6:9], v253 offset:13088
    dd 0xdbfc3340, 0x0a0000fd    ; 00aa4: ds_load_b128 v[10:13], v253 offset:13120
    dd 0xdbfc3360, 0x0e0000fd    ; 00aac: ds_load_b128 v[14:17], v253 offset:13152
    dd 0x8b29297e    ; 00ab4: s_and_b32 s41, exec_lo, s41
    dd 0x98298081    ; 00ab8: s_cselect_b32 s41, 1, 0
    dd 0xbfc6000f    ; 00abc: s_wait_dscnt 0xf
    dd 0xdbfc1600, 0x4e0000fc    ; 00ac0: ds_load_b128 v[78:81], v252 offset:5632
    dd 0xdbfc1400, 0x4a0000fc    ; 00ac8: ds_load_b128 v[74:77], v252 offset:5120
    dd 0xd8d80000, 0x01000001    ; 00ad0: ds_load_b32 v1, v1
    dd 0xdbfc1200, 0x460000fc    ; 00ad8: ds_load_b128 v[70:73], v252 offset:4608
    dd 0xdbfc1000, 0x420000fc    ; 00ae0: ds_load_b128 v[66:69], v252 offset:4096
    dd 0xbf078129    ; 00ae8: s_cmp_lg_u32 s41, 1
    dd 0xbfc6000e    ; 00aec: s_wait_dscnt 0xe
    dd 0xcc350000, 0x0202c764, 0xcc3300d2, 0x074a6552    ; 00af0: v_wmma_scale_f32_16x16x128_f8f6f4 v[210:217], v[82:97], v[50:65], v[210:217], v100, v99
    dd 0xbfc60002    ; 00b00: s_wait_dscnt 0x2
    dd 0xcc350000, 0x0202c564, 0xcc3300ca, 0x072a4552    ; 00b04: v_wmma_scale_f32_16x16x128_f8f6f4 v[202:209], v[82:97], v[34:49], v[202:209], v100, v98
    dd 0xcc350000, 0x0203e964, 0xcc3300aa, 0x06aa2552    ; 00b14: v_wmma_scale_f32_16x16x128_f8f6f4 v[170:177], v[82:97], v[18:33], v[170:177], v100, v244
    dd 0xcc350000, 0x0203eb64, 0xcc33008a, 0x062a0552    ; 00b24: v_wmma_scale_f32_16x16x128_f8f6f4 v[138:145], v[82:97], v[2:17], v[138:145], v100, v245
    dd 0xbfa2002c    ; 00b34: s_cbranch_scc1 44
    dd 0x8b297e45    ; 00b38: s_and_b32 s41, s69, exec_lo
    dd 0x98298081    ; 00b3c: s_cselect_b32 s41, 1, 0
    dd 0xbf94fffd    ; 00b40: s_barrier_wait 0xfffd
    dd 0xbf078129    ; 00b44: s_cmp_lg_u32 s41, 1
    dd 0xbfa20027    ; 00b48: s_cbranch_scc1 39
    dd 0x8b29237e    ; 00b4c: s_and_b32 s41, exec_lo, s35
    dd 0x98298081    ; 00b50: s_cselect_b32 s41, 1, 0
    dd 0xbf078129    ; 00b54: s_cmp_lg_u32 s41, 1
    dd 0xbea900c1    ; 00b58: s_mov_b32 s41, -1
    dd 0xbfa2000d    ; 00b5c: s_cbranch_scc1 13
    dd 0x84aa8c26    ; 00b60: s_lshl_b64 s[42:43], s[38:39], 12
    dd 0x84298f55    ; 00b64: s_lshl_b32 s41, s85, 15
    dd 0xa9aa4e2a    ; 00b68: s_add_nc_u64 s[42:43], s[42:43], s[78:79]
    dd 0x8c292909    ; 00b6c: s_or_b32 s41, s9, s41
    dd 0x8b2bff2b, 0x01ffffff    ; 00b70: s_and_b32 s43, s43, 0x1ffffff
    dd 0xbeab129f    ; 00b78: s_bitset1_b32 s43, 31
    dd 0xbfcb000a    ; 00b7c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0028    ; 00b80: tensor_load_to_lds s[40:43], s[0:7]
    dd 0x7e000000    ; 00b8c: v_nop
    dd 0xbea90080    ; 00b90: s_mov_b32 s41, 0
    dd 0x8b297e29    ; 00b94: s_and_b32 s41, s41, exec_lo
    dd 0x98298081    ; 00b98: s_cselect_b32 s41, 1, 0
    dd 0xbf078129    ; 00b9c: s_cmp_lg_u32 s41, 1
    dd 0xbfa20011    ; 00ba0: s_cbranch_scc1 17
    dd 0x8b297e51    ; 00ba4: s_and_b32 s41, s81, exec_lo
    dd 0x98298081    ; 00ba8: s_cselect_b32 s41, 1, 0
    dd 0xbf078129    ; 00bac: s_cmp_lg_u32 s41, 1
    dd 0xbfa2000d    ; 00bb0: s_cbranch_scc1 13
    dd 0x84aa8826    ; 00bb4: s_lshl_b64 s[42:43], s[38:39], 8
    dd 0x9629ff55, 0x00008800    ; 00bb8: s_mul_i32 s41, s85, 0x8800
    dd 0xa9aa0a2a    ; 00bc0: s_add_nc_u64 s[42:43], s[42:43], s[10:11]
    dd 0x81292925    ; 00bc4: s_add_co_i32 s41, s37, s41
    dd 0x8b2bff2b, 0x01ffffff    ; 00bc8: s_and_b32 s43, s43, 0x1ffffff
    dd 0xbeab129f    ; 00bd0: s_bitset1_b32 s43, 31
    dd 0xbfcb000a    ; 00bd4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1428    ; 00bd8: tensor_load_to_lds s[40:43], s[20:27]
    dd 0x7e000000    ; 00be4: v_nop
    dd 0x7ffe0249    ; 00be8: v_mov_b32_e32 v255, s73
    dd 0xbfc60000    ; 00bec: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202c501, 0xcc3300ea, 0x07aa4542    ; 00bf0: v_wmma_scale_f32_16x16x128_f8f6f4 v[234:241], v[66:81], v[34:49], v[234:241], v1, v98
    dd 0xdbfc2600, 0x560000fc    ; 00c00: ds_load_b128 v[86:89], v252 offset:9728
    dd 0xdbfc2400, 0x520000fc    ; 00c08: ds_load_b128 v[82:85], v252 offset:9216
    dd 0x81538153    ; 00c10: s_add_co_i32 s83, s83, 1
    dd 0xbf091053    ; 00c14: s_cmp_ge_u32 s83, s16
    dd 0xcc350000, 0x0202c701, 0xcc3300c2, 0x070a6542    ; 00c18: v_wmma_scale_f32_16x16x128_f8f6f4 v[194:201], v[66:81], v[50:65], v[194:201], v1, v99
    dd 0xcc350000, 0x0203e901, 0xcc3300a2, 0x068a2542    ; 00c28: v_wmma_scale_f32_16x16x128_f8f6f4 v[162:169], v[66:81], v[18:33], v[162:169], v1, v244
    dd 0xcc350000, 0x0203eb01, 0xcc330082, 0x060a0542    ; 00c38: v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[66:81], v[2:17], v[130:137], v1, v245
    dd 0xd8d800a0, 0x010000ff    ; 00c48: ds_load_b32 v1, v255 offset:160
    dd 0xdbfc2200, 0x4e0000fc    ; 00c50: ds_load_b128 v[78:81], v252 offset:8704
    dd 0xdbfc2000, 0x4a0000fc    ; 00c58: ds_load_b128 v[74:77], v252 offset:8192
    dd 0xbfc60002    ; 00c60: s_wait_dscnt 0x2
    dd 0xbfc60000    ; 00c64: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202c501, 0xcc3300e2, 0x078a454a    ; 00c68: v_wmma_scale_f32_16x16x128_f8f6f4 v[226:233], v[74:89], v[34:49], v[226:233], v1, v98
    dd 0xdbfc3600, 0x5e0000fc    ; 00c78: ds_load_b128 v[94:97], v252 offset:13824
    dd 0xdbfc3400, 0x5a0000fc    ; 00c80: ds_load_b128 v[90:93], v252 offset:13312
    dd 0xcc350000, 0x0202c701, 0xcc3300ba, 0x06ea654a    ; 00c88: v_wmma_scale_f32_16x16x128_f8f6f4 v[186:193], v[74:89], v[50:65], v[186:193], v1, v99
    dd 0xcc350000, 0x0203e901, 0xcc33009a, 0x066a254a    ; 00c98: v_wmma_scale_f32_16x16x128_f8f6f4 v[154:161], v[74:89], v[18:33], v[154:161], v1, v244
    dd 0xcc350000, 0x0203eb01, 0xcc33007a, 0x05ea054a    ; 00ca8: v_wmma_scale_f32_16x16x128_f8f6f4 v[122:129], v[74:89], v[2:17], v[122:129], v1, v245
    dd 0xd8d800a0, 0x010000ff    ; 00cb8: ds_load_b32 v1, v255 offset:160
    dd 0xdbfc3200, 0x560000fc    ; 00cc0: ds_load_b128 v[86:89], v252 offset:12800
    dd 0xdbfc3000, 0x520000fc    ; 00cc8: ds_load_b128 v[82:85], v252 offset:12288
    dd 0xbfc60002    ; 00cd0: s_wait_dscnt 0x2
    dd 0xbfc60000    ; 00cd4: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202c701, 0xcc3300b2, 0x06ca6552    ; 00cd8: v_wmma_scale_f32_16x16x128_f8f6f4 v[178:185], v[82:97], v[50:65], v[178:185], v1, v99
    dd 0xdbfc0e00, 0x6e0000fc    ; 00ce8: ds_load_b128 v[110:113], v252 offset:3584
    dd 0xdbfc0c00, 0x6a0000fc    ; 00cf0: ds_load_b128 v[106:109], v252 offset:3072
    dd 0x7e000000    ; 00cf8: v_nop
    dd 0x7e000000    ; 00cfc: v_nop
    dd 0x7e000000    ; 00d00: v_nop
    dd 0x7e000000    ; 00d04: v_nop
    dd 0x4a65fc84    ; 00d08: v_add_nc_u32_e32 v50, 4, v254
    dd 0xcc350000, 0x0203e901, 0xcc330092, 0x064a2552    ; 00d0c: v_wmma_scale_f32_16x16x128_f8f6f4 v[146:153], v[82:97], v[18:33], v[146:153], v1, v244
    dd 0xd8d80004, 0x1c0000ff    ; 00d1c: ds_load_b32 v28, v255 offset:4
    dd 0xd8e00a00, 0x1a000032    ; 00d24: ds_load_2addr_stride64_b32 v[26:27], v50 offset1:10
    dd 0xdbfc11e0, 0x4e0000fd    ; 00d2c: ds_load_b128 v[78:81], v253 offset:4576
    dd 0xdbfc11c0, 0x4a0000fd    ; 00d34: ds_load_b128 v[74:77], v253 offset:4544
    dd 0xdbfc11a0, 0x460000fd    ; 00d3c: ds_load_b128 v[70:73], v253 offset:4512
    dd 0xdbfc1180, 0x420000fd    ; 00d44: ds_load_b128 v[66:69], v253 offset:4480
    dd 0xdbfc33e0, 0x160000fd    ; 00d4c: ds_load_b128 v[22:25], v253 offset:13280
    dd 0xdbfc33c0, 0x120000fd    ; 00d54: ds_load_b128 v[18:21], v253 offset:13248
    dd 0xcc350000, 0x0202c501, 0xcc3300da, 0x076a4552    ; 00d5c: v_wmma_scale_f32_16x16x128_f8f6f4 v[218:225], v[82:97], v[34:49], v[218:225], v1, v98
    dd 0xdbfc0a00, 0x660000fc    ; 00d6c: ds_load_b128 v[102:105], v252 offset:2560
    dd 0xdbfc0800, 0x620000fc    ; 00d74: ds_load_b128 v[98:101], v252 offset:2048
    dd 0xdbfc00e0, 0x2e0000fd    ; 00d7c: ds_load_b128 v[46:49], v253 offset:224
    dd 0xdbfc00c0, 0x2a0000fd    ; 00d84: ds_load_b128 v[42:45], v253 offset:192
    dd 0xdbfc0080, 0x220000fd    ; 00d8c: ds_load_b128 v[34:37], v253 offset:128
    dd 0xdbfc00a0, 0x260000fd    ; 00d94: ds_load_b128 v[38:41], v253 offset:160
    dd 0xcc350000, 0x0203eb01, 0xcc330072, 0x05ca0552    ; 00d9c: v_wmma_scale_f32_16x16x128_f8f6f4 v[114:121], v[82:97], v[2:17], v[114:121], v1, v245
    dd 0xdbfc22e0, 0x5e0000fd    ; 00dac: ds_load_b128 v[94:97], v253 offset:8928
    dd 0xdbfc22c0, 0x5a0000fd    ; 00db4: ds_load_b128 v[90:93], v253 offset:8896
    dd 0xdbfc22a0, 0x560000fd    ; 00dbc: ds_load_b128 v[86:89], v253 offset:8864
    dd 0xdbfc2280, 0x520000fd    ; 00dc4: ds_load_b128 v[82:85], v253 offset:8832
    dd 0xd8e01e14, 0x02000032    ; 00dcc: ds_load_2addr_stride64_b32 v[2:3], v50 offset0:20 offset1:30
    dd 0xdbfc33a0, 0x0e0000fd    ; 00dd4: ds_load_b128 v[14:17], v253 offset:13216
    dd 0xdbfc3380, 0x0a0000fd    ; 00ddc: ds_load_b128 v[10:13], v253 offset:13184
    dd 0xbfc60014    ; 00de4: s_wait_dscnt 0x14
    dd 0xd8d80004, 0x010000ff    ; 00de8: ds_load_b32 v1, v255 offset:4
    dd 0xdbfc1e00, 0x3e0000fc    ; 00df0: ds_load_b128 v[62:65], v252 offset:7680
    dd 0xdbfc1c00, 0x3a0000fc    ; 00df8: ds_load_b128 v[58:61], v252 offset:7168
    dd 0xdbfc1a00, 0x360000fc    ; 00e00: ds_load_b128 v[54:57], v252 offset:6656
    dd 0xdbfc1800, 0x320000fc    ; 00e08: ds_load_b128 v[50:53], v252 offset:6144
    dd 0xbfc60004    ; 00e10: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0202351c, 0xcc3300ca, 0x072a4562    ; 00e14: v_wmma_scale_f32_16x16x128_f8f6f4 v[202:209], v[98:113], v[34:49], v[202:209], v28, v26
    dd 0xcc350000, 0x0202371c, 0xcc3300d2, 0x074a8562    ; 00e24: v_wmma_scale_f32_16x16x128_f8f6f4 v[210:217], v[98:113], v[66:81], v[210:217], v28, v27
    dd 0xcc350000, 0x0202051c, 0xcc3300aa, 0x06aaa562    ; 00e34: v_wmma_scale_f32_16x16x128_f8f6f4 v[170:177], v[98:113], v[82:97], v[170:177], v28, v2
    dd 0xcc350000, 0x0202071c, 0xcc33008a, 0x062a1562    ; 00e44: v_wmma_scale_f32_16x16x128_f8f6f4 v[138:145], v[98:113], v[10:25], v[138:145], v28, v3
    dd 0xd8d800a4, 0x040000ff    ; 00e54: ds_load_b32 v4, v255 offset:164
    dd 0xdbfc2e00, 0x6e0000fc    ; 00e5c: ds_load_b128 v[110:113], v252 offset:11776
    dd 0xdbfc2c00, 0x6a0000fc    ; 00e64: ds_load_b128 v[106:109], v252 offset:11264
    dd 0xdbfc2a00, 0x660000fc    ; 00e6c: ds_load_b128 v[102:105], v252 offset:10752
    dd 0xdbfc2800, 0x620000fc    ; 00e74: ds_load_b128 v[98:101], v252 offset:10240
    dd 0xbfc60004    ; 00e7c: s_wait_dscnt 0x4
    dd 0xcc350000, 0x02023501, 0xcc3300ea, 0x07aa4532    ; 00e80: v_wmma_scale_f32_16x16x128_f8f6f4 v[234:241], v[50:65], v[34:49], v[234:241], v1, v26
    dd 0xcc350000, 0x02023701, 0xcc3300c2, 0x070a8532    ; 00e90: v_wmma_scale_f32_16x16x128_f8f6f4 v[194:201], v[50:65], v[66:81], v[194:201], v1, v27
    dd 0xcc350000, 0x02020501, 0xcc3300a2, 0x068aa532    ; 00ea0: v_wmma_scale_f32_16x16x128_f8f6f4 v[162:169], v[50:65], v[82:97], v[162:169], v1, v2
    dd 0xcc350000, 0x02020701, 0xcc330082, 0x060a1532    ; 00eb0: v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[50:65], v[10:25], v[130:137], v1, v3
    dd 0xd8d800a4, 0x010000ff    ; 00ec0: ds_load_b32 v1, v255 offset:164
    dd 0xdbfc3e00, 0x3e0000fc    ; 00ec8: ds_load_b128 v[62:65], v252 offset:15872
    dd 0xdbfc3c00, 0x3a0000fc    ; 00ed0: ds_load_b128 v[58:61], v252 offset:15360
    dd 0xdbfc3a00, 0x360000fc    ; 00ed8: ds_load_b128 v[54:57], v252 offset:14848
    dd 0xdbfc3800, 0x320000fc    ; 00ee0: ds_load_b128 v[50:53], v252 offset:14336
    dd 0xbfc60004    ; 00ee8: s_wait_dscnt 0x4
    dd 0xcc350000, 0x02023504, 0xcc3300e2, 0x078a4562    ; 00eec: v_wmma_scale_f32_16x16x128_f8f6f4 v[226:233], v[98:113], v[34:49], v[226:233], v4, v26
    dd 0xbfc60000    ; 00efc: s_wait_dscnt 0x0
    dd 0xcc350000, 0x02023704, 0xcc3300ba, 0x06ea8562    ; 00f00: v_wmma_scale_f32_16x16x128_f8f6f4 v[186:193], v[98:113], v[66:81], v[186:193], v4, v27
    dd 0xcc350000, 0x02020504, 0xcc33009a, 0x066aa562    ; 00f10: v_wmma_scale_f32_16x16x128_f8f6f4 v[154:161], v[98:113], v[82:97], v[154:161], v4, v2
    dd 0xcc350000, 0x02020704, 0xcc33007a, 0x05ea1562    ; 00f20: v_wmma_scale_f32_16x16x128_f8f6f4 v[122:129], v[98:113], v[10:25], v[122:129], v4, v3
    dd 0xbfa2fe61    ; 00f30: s_cbranch_scc1 65121
    dd 0x8b297e45    ; 00f34: s_and_b32 s41, s69, exec_lo
    dd 0x98262426    ; 00f38: s_cselect_b32 s38, s38, s36
    dd 0xbea900c1    ; 00f3c: s_mov_b32 s41, -1
    dd 0x81a65326    ; 00f40: s_sub_co_i32 s38, s38, s83
    dd 0xbf088126    ; 00f44: s_cmp_gt_u32 s38, 1
    dd 0xbfa2000b    ; 00f48: s_cbranch_scc1 11
    dd 0xbf068126    ; 00f4c: s_cmp_eq_u32 s38, 1
    dd 0xbea600c1    ; 00f50: s_mov_b32 s38, -1
    dd 0xbfa20002    ; 00f54: s_cbranch_scc1 2
    dd 0xbea60080    ; 00f58: s_mov_b32 s38, 0
    dd 0xbfcb0000    ; 00f5c: s_wait_tensorcnt 0x0
    dd 0x8b267e26    ; 00f60: s_and_b32 s38, s38, exec_lo
    dd 0x98268081    ; 00f64: s_cselect_b32 s38, 1, 0
    dd 0xbf078126    ; 00f68: s_cmp_lg_u32 s38, 1
    dd 0xbfa20001    ; 00f6c: s_cbranch_scc1 1
    dd 0xbfcb0001    ; 00f70: s_wait_tensorcnt 0x1
    dd 0xbea90080    ; 00f74: s_mov_b32 s41, 0
    dd 0x8b267e29    ; 00f78: s_and_b32 s38, s41, exec_lo
    dd 0x98268081    ; 00f7c: s_cselect_b32 s38, 1, 0
    dd 0xbf078126    ; 00f80: s_cmp_lg_u32 s38, 1
    dd 0xbfa2fe4b    ; 00f84: s_cbranch_scc1 65099
    dd 0xbfcb0002    ; 00f88: s_wait_tensorcnt 0x2
    dd 0xbfa0fe49    ; 00f8c: s_branch 65097
    dd 0xbf068080    ; 00f90: s_cmp_eq_u32 0, 0
    dd 0xbfcb0000    ; 00f94: s_wait_tensorcnt 0x0
    dd 0xbe804fc1    ; 00f98: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 00f9c: s_barrier_wait 0xffff
    dd 0x98008081    ; 00fa0: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 00fa4: s_cmp_lg_u32 s0, 1
    dd 0xbfa20001    ; 00fa8: s_cbranch_scc1 1
    dd 0xbe804ec3    ; 00fac: s_barrier_signal -3
    dd 0xbf94fffd    ; 00fb0: s_barrier_wait 0xfffd
    dd 0xbe804ec1    ; 00fb4: s_barrier_signal -1
    dd 0x8b6a2f7e    ; 00fb8: s_and_b32 vcc_lo, exec_lo, s47
    dd 0xbf94ffff    ; 00fbc: s_barrier_wait 0xffff
    dd 0xbfa31e7a    ; 00fc0: s_cbranch_vccz 7802
    dd 0xbf08ff12, 0x0000007f    ; 00fc4: s_cmp_gt_u32 s18, 0x7f
    dd 0x3203f084    ; 00fcc: v_lshrrev_b32_e32 v1, 4, v248
    dd 0x980680c1    ; 00fd0: s_cselect_b32 s6, -1, 0
    dd 0xbf0aff12, 0x00000080    ; 00fd4: s_cmp_lt_u32 s18, 0x80
    dd 0x980480c1    ; 00fdc: s_cselect_b32 s4, -1, 0
    dd 0x8b05ff31, 0xffffffc0    ; 00fe0: s_and_b32 s5, s49, 0xffffffc0
    dd 0xbf078030    ; 00fe8: s_cmp_lg_u32 s48, 0
    dd 0xbfa11e71    ; 00fec: s_cbranch_scc0 7793
    dd 0x8b01c230    ; 00ff0: s_and_b32 s1, s48, -2
    dd 0x8100052e    ; 00ff4: s_add_co_i32 s0, s46, s5
    dd 0xbf078201    ; 00ff8: s_cmp_lg_u32 s1, 2
    dd 0xbe8100c1    ; 00ffc: s_mov_b32 s1, -1
    dd 0xbfa10cb8    ; 01000: s_cbranch_scc0 3256
    dd 0xbf078130    ; 01004: s_cmp_lg_u32 s48, 1
    dd 0xbfa20cb5    ; 01008: s_cbranch_scc1 3253
    dd 0xbf10803c    ; 0100c: s_cmp_eq_u64 s[60:61], 0
    dd 0xbe820180    ; 01010: s_mov_b64 s[2:3], 0
    dd 0xbfa20003    ; 01014: s_cbranch_scc1 3
    dd 0xaa82322c    ; 01018: s_mul_u64 s[2:3], s[44:45], s[50:51]
    dd 0x84828202    ; 0101c: s_lshl_b64 s[2:3], s[2:3], 2
    dd 0xa982023c    ; 01020: s_add_nc_u64 s[2:3], s[60:61], s[2:3]
    dd 0x7e000000    ; 01024: v_nop
    dd 0x7e000000    ; 01028: v_nop
    dd 0x7e000000    ; 0102c: v_nop
    dd 0xcf452083, 0x00010022, 0x0254f70c    ; 01030: v_dual_lshlrev_b32 v12, 3, v1 :: v_dual_bitop2_b32 v2, s34, v247 bitop3:0x54
    dd 0xbf118002    ; 0103c: s_cmp_lg_u64 s[2:3], 0
    dd 0xbe810080    ; 01040: s_mov_b32 s1, 0
    dd 0xd656000e, 0x07d90e08    ; 01044: v_lshl_or_b32 v14, s8, 7, v246
    dd 0x7c98040e    ; 0104c: v_cmp_gt_u32_e32 vcc_lo, s14, v2
    dd 0x980780c1    ; 01050: s_cselect_b32 s7, -1, 0
    dd 0x848a8200    ; 01054: s_lshl_b64 s[10:11], s[0:1], 2
    dd 0xa9820a02    ; 01058: s_add_nc_u64 s[2:3], s[2:3], s[10:11]
    dd 0x8c096a06    ; 0105c: s_or_b32 s9, s6, vcc_lo
    dd 0xbe812009    ; 01060: s_and_saveexec_b32 s1, s9
    dd 0xbfa501e0    ; 01064: s_cbranch_execz 480
    dd 0xd6fa0002, 0x02002302    ; 01068: v_mad_nc_u64_u32 v[2:3], v2, s17, 0
    dd 0x7e083bcc    ; 01070: v_mov_b64_e32 v[4:5], v[204:205]
    dd 0x7e0c3bce    ; 01074: v_mov_b64_e32 v[6:7], v[206:207]
    dd 0x7e103bd0    ; 01078: v_mov_b64_e32 v[8:9], v[208:209]
    dd 0x8b097e07    ; 0107c: s_and_b32 s9, s7, exec_lo
    dd 0x98098081    ; 01080: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 01084: s_cmp_lg_u32 s9, 1
    dd 0xd652000a, 0x00090502    ; 01088: v_lshl_add_u64 v[10:11], v[2:3], 2, s[2:3]
    dd 0x7e043bca    ; 01090: v_mov_b64_e32 v[2:3], v[202:203]
    dd 0xbfa20015    ; 01094: s_cbranch_scc1 21
    dd 0xca220080, 0x03021882    ; 01098: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v12
    dd 0x500c050a    ; 010a0: v_add_nc_u64_e32 v[6:7], v[10:11], v[2:3]
    dd 0xbf850001    ; 010a4: s_clause 0x1
    dd 0xee05c07c, 0x00000002, 0x00001006    ; 010a8: global_load_b128 v[2:5], v[6:7], off offset:16
    dd 0xee05c07c, 0x00000010, 0x00000006    ; 010b4: global_load_b128 v[16:19], v[6:7], off
    dd 0xbfc00001    ; 010c0: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 010c4: s_wait_xcnt 0x0
    dd 0xcc294006, 0x1a0205ce    ; 010c8: v_pk_add_f32 v[6:7], v[206:207], v[2:3]
    dd 0xcc294008, 0x1a0209d0    ; 010d0: v_pk_add_f32 v[8:9], v[208:209], v[4:5]
    dd 0xbfc00000    ; 010d8: s_wait_loadcnt 0x0
    dd 0xcc294004, 0x1a0225cc    ; 010dc: v_pk_add_f32 v[4:5], v[204:205], v[18:19]
    dd 0xcc294002, 0x1a0221ca    ; 010e4: v_pk_add_f32 v[2:3], v[202:203], v[16:17]
    dd 0xd610000d, 0x02052102    ; 010ec: v_bfe_u32 v13, v2, 16, 1
    dd 0xd610000f, 0x02052103    ; 010f4: v_bfe_u32 v15, v3, 16, 1
    dd 0xd6100010, 0x02052104    ; 010fc: v_bfe_u32 v16, v4, 16, 1
    dd 0xd6100011, 0x02052109    ; 01104: v_bfe_u32 v17, v9, 16, 1
    dd 0x8b097e07    ; 0110c: s_and_b32 s9, s7, exec_lo
    dd 0xd6550002, 0x03fe1b02, 0x00007fff    ; 01110: v_add3_u32 v2, v2, v13, 0x7fff
    dd 0xd610000d, 0x02052105    ; 0111c: v_bfe_u32 v13, v5, 16, 1
    dd 0xd6550003, 0x03fe1f03, 0x00007fff    ; 01124: v_add3_u32 v3, v3, v15, 0x7fff
    dd 0xd6550004, 0x03fe2104, 0x00007fff    ; 01130: v_add3_u32 v4, v4, v16, 0x7fff
    dd 0xd610000f, 0x02052106    ; 0113c: v_bfe_u32 v15, v6, 16, 1
    dd 0x32040490    ; 01144: v_lshrrev_b32_e32 v2, 16, v2
    dd 0xd6550005, 0x03fe1b05, 0x00007fff    ; 01148: v_add3_u32 v5, v5, v13, 0x7fff
    dd 0x361a06ff, 0xffff0000    ; 01154: v_and_b32_e32 v13, 0xffff0000, v3
    dd 0xd6550009, 0x03fe2309, 0x00007fff    ; 0115c: v_add3_u32 v9, v9, v17, 0x7fff
    dd 0xd6550006, 0x03fe1f06, 0x00007fff    ; 01168: v_add3_u32 v6, v6, v15, 0x7fff
    dd 0x7c9a04ff, 0x00008000    ; 01174: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32080890    ; 0117c: v_lshrrev_b32_e32 v4, 16, v4
    dd 0xd610000f, 0x02052108    ; 01180: v_bfe_u32 v15, v8, 16, 1
    dd 0xbe8900ff, 0xffff0000    ; 01188: s_mov_b32 s9, 0xffff0000
    dd 0xcf552090, 0x00060009, 0x10400506    ; 01190: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v16, s9, v5 bitop3:0x40
    dd 0x02040480    ; 0119c: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 011a0: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xd6550008, 0x03fe1f08, 0x00007fff    ; 011a8: v_add3_u32 v8, v8, v15, 0x7fff
    dd 0x98098081    ; 011b4: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 011b8: s_cmp_lg_u32 s9, 1
    dd 0x02061a80    ; 011bc: v_cndmask_b32_e32 v3, 0, v13, vcc_lo
    dd 0x7c9a08ff, 0x00008000    ; 011c0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v4
    dd 0xd610000d, 0x02052107    ; 011c8: v_bfe_u32 v13, v7, 16, 1
    dd 0x02080880    ; 011d0: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 011d4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xd6550007, 0x03fe1b07, 0x00007fff    ; 011dc: v_add3_u32 v7, v7, v13, 0x7fff
    dd 0xbe8900ff, 0xffff0000    ; 011e8: s_mov_b32 s9, 0xffff0000
    dd 0xcf252080, 0x6a100009, 0x0d400705    ; 011f0: v_dual_cndmask_b32 v5, 0, v16, vcc_lo :: v_dual_bitop2_b32 v13, s9, v7 bitop3:0x40
    dd 0x7c9a0cff, 0x00008000    ; 011fc: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xcf552090, 0x00080102, 0x10540308    ; 01204: v_dual_lshrrev_b32 v8, 16, v8 :: v_dual_bitop2_b32 v16, v2, v3 bitop3:0x54
    dd 0x38220b04    ; 01210: v_or_b32_e32 v17, v4, v5
    dd 0x7e043bea    ; 01214: v_mov_b64_e32 v[2:3], v[234:235]
    dd 0x020c0c80    ; 01218: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 0121c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x7e083bec    ; 01224: v_mov_b64_e32 v[4:5], v[236:237]
    dd 0x020e1a80    ; 01228: v_cndmask_b32_e32 v7, 0, v13, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 0122c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0x361e12ff, 0xffff0000    ; 01234: v_and_b32_e32 v15, 0xffff0000, v9
    dd 0xd60b000d, 0x0439fff7, 0x00000110    ; 0123c: v_mad_u32_u24 v13, v247, 0x110, v14
    dd 0x02101080    ; 01248: v_cndmask_b32_e32 v8, 0, v8, vcc_lo
    dd 0x7c8212ff, 0x8000ffff    ; 0124c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x02121e80    ; 01254: v_cndmask_b32_e32 v9, 0, v15, vcc_lo
    dd 0x38240f06    ; 01258: v_or_b32_e32 v18, v6, v7
    dd 0x7e0c3bee    ; 0125c: v_mov_b64_e32 v[6:7], v[238:239]
    dd 0x38261308    ; 01260: v_or_b32_e32 v19, v8, v9
    dd 0x7e103bf0    ; 01264: v_mov_b64_e32 v[8:9], v[240:241]
    dd 0xdb7c0000, 0x0000100d    ; 01268: ds_store_b128 v13, v[16:19]
    dd 0xbfa20015    ; 01270: s_cbranch_scc1 21
    dd 0xca220080, 0x03021882    ; 01274: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v12
    dd 0x500c050a    ; 0127c: v_add_nc_u64_e32 v[6:7], v[10:11], v[2:3]
    dd 0xbf850001    ; 01280: s_clause 0x1
    dd 0xee05c07c, 0x00000002, 0x00005006    ; 01284: global_load_b128 v[2:5], v[6:7], off offset:80
    dd 0xee05c07c, 0x00000010, 0x00004006    ; 01290: global_load_b128 v[16:19], v[6:7], off offset:64
    dd 0xbfc00001    ; 0129c: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 012a0: s_wait_xcnt 0x0
    dd 0xcc294006, 0x1a0205ee    ; 012a4: v_pk_add_f32 v[6:7], v[238:239], v[2:3]
    dd 0xcc294008, 0x1a0209f0    ; 012ac: v_pk_add_f32 v[8:9], v[240:241], v[4:5]
    dd 0xbfc00000    ; 012b4: s_wait_loadcnt 0x0
    dd 0xcc294004, 0x1a0225ec    ; 012b8: v_pk_add_f32 v[4:5], v[236:237], v[18:19]
    dd 0xcc294002, 0x1a0221ea    ; 012c0: v_pk_add_f32 v[2:3], v[234:235], v[16:17]
    dd 0xd610000f, 0x02052102    ; 012c8: v_bfe_u32 v15, v2, 16, 1
    dd 0xd6100010, 0x02052103    ; 012d0: v_bfe_u32 v16, v3, 16, 1
    dd 0xd6100011, 0x02052104    ; 012d8: v_bfe_u32 v17, v4, 16, 1
    dd 0xd6100012, 0x02052109    ; 012e0: v_bfe_u32 v18, v9, 16, 1
    dd 0x8b097e07    ; 012e8: s_and_b32 s9, s7, exec_lo
    dd 0xd6550002, 0x03fe1f02, 0x00007fff    ; 012ec: v_add3_u32 v2, v2, v15, 0x7fff
    dd 0xd610000f, 0x02052105    ; 012f8: v_bfe_u32 v15, v5, 16, 1
    dd 0xd6550003, 0x03fe2103, 0x00007fff    ; 01300: v_add3_u32 v3, v3, v16, 0x7fff
    dd 0xd6550004, 0x03fe2304, 0x00007fff    ; 0130c: v_add3_u32 v4, v4, v17, 0x7fff
    dd 0xd6100010, 0x02052106    ; 01318: v_bfe_u32 v16, v6, 16, 1
    dd 0x32040490    ; 01320: v_lshrrev_b32_e32 v2, 16, v2
    dd 0xd6550005, 0x03fe1f05, 0x00007fff    ; 01324: v_add3_u32 v5, v5, v15, 0x7fff
    dd 0x361e06ff, 0xffff0000    ; 01330: v_and_b32_e32 v15, 0xffff0000, v3
    dd 0xd6550009, 0x03fe2509, 0x00007fff    ; 01338: v_add3_u32 v9, v9, v18, 0x7fff
    dd 0xd6550006, 0x03fe2106, 0x00007fff    ; 01344: v_add3_u32 v6, v6, v16, 0x7fff
    dd 0x7c9a04ff, 0x00008000    ; 01350: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32080890    ; 01358: v_lshrrev_b32_e32 v4, 16, v4
    dd 0xd6100010, 0x02052108    ; 0135c: v_bfe_u32 v16, v8, 16, 1
    dd 0xbe8900ff, 0xffff0000    ; 01364: s_mov_b32 s9, 0xffff0000
    dd 0xcf552090, 0x00060009, 0x11400506    ; 0136c: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v17, s9, v5 bitop3:0x40
    dd 0x02040480    ; 01378: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 0137c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xd6550008, 0x03fe2108, 0x00007fff    ; 01384: v_add3_u32 v8, v8, v16, 0x7fff
    dd 0x98098081    ; 01390: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 01394: s_cmp_lg_u32 s9, 1
    dd 0x02061e80    ; 01398: v_cndmask_b32_e32 v3, 0, v15, vcc_lo
    dd 0x7c9a08ff, 0x00008000    ; 0139c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v4
    dd 0xd610000f, 0x02052107    ; 013a4: v_bfe_u32 v15, v7, 16, 1
    dd 0x02080880    ; 013ac: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 013b0: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xd6550007, 0x03fe1f07, 0x00007fff    ; 013b8: v_add3_u32 v7, v7, v15, 0x7fff
    dd 0xbe8900ff, 0xffff0000    ; 013c4: s_mov_b32 s9, 0xffff0000
    dd 0xcf252080, 0x6a110009, 0x0f400705    ; 013cc: v_dual_cndmask_b32 v5, 0, v17, vcc_lo :: v_dual_bitop2_b32 v15, s9, v7 bitop3:0x40
    dd 0x7c9a0cff, 0x00008000    ; 013d8: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xcf552090, 0x00080104, 0x11540508    ; 013e0: v_dual_lshrrev_b32 v8, 16, v8 :: v_dual_bitop2_b32 v17, v4, v5 bitop3:0x54
    dd 0x7e083be4    ; 013ec: v_mov_b64_e32 v[4:5], v[228:229]
    dd 0x020c0c80    ; 013f0: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 013f4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xbe8900ff, 0xffff0000    ; 013fc: s_mov_b32 s9, 0xffff0000
    dd 0xcf252080, 0x6a0f0009, 0x10400907    ; 01404: v_dual_cndmask_b32 v7, 0, v15, vcc_lo :: v_dual_bitop2_b32 v16, s9, v9 bitop3:0x40
    dd 0x7c9a10ff, 0x00008000    ; 01410: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xcf252080, 0x6a080106, 0x12540708    ; 01418: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v18, v6, v7 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 01424: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x7e0c3be6    ; 0142c: v_mov_b64_e32 v[6:7], v[230:231]
    dd 0xcf252080, 0x6a100102, 0x10540309    ; 01430: v_dual_cndmask_b32 v9, 0, v16, vcc_lo :: v_dual_bitop2_b32 v16, v2, v3 bitop3:0x54
    dd 0x7e043be2    ; 0143c: v_mov_b64_e32 v[2:3], v[226:227]
    dd 0x38261308    ; 01440: v_or_b32_e32 v19, v8, v9
    dd 0x7e103be8    ; 01444: v_mov_b64_e32 v[8:9], v[232:233]
    dd 0xdb7c0020, 0x0000100d    ; 01448: ds_store_b128 v13, v[16:19] offset:32
    dd 0xbfa20015    ; 01450: s_cbranch_scc1 21
    dd 0xca220080, 0x03021882    ; 01454: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v12
    dd 0x500c050a    ; 0145c: v_add_nc_u64_e32 v[6:7], v[10:11], v[2:3]
    dd 0xbf850001    ; 01460: s_clause 0x1
    dd 0xee05c07c, 0x00000002, 0x00009006    ; 01464: global_load_b128 v[2:5], v[6:7], off offset:144
    dd 0xee05c07c, 0x00000010, 0x00008006    ; 01470: global_load_b128 v[16:19], v[6:7], off offset:128
    dd 0xbfc00001    ; 0147c: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 01480: s_wait_xcnt 0x0
    dd 0xcc294006, 0x1a0205e6    ; 01484: v_pk_add_f32 v[6:7], v[230:231], v[2:3]
    dd 0xcc294008, 0x1a0209e8    ; 0148c: v_pk_add_f32 v[8:9], v[232:233], v[4:5]
    dd 0xbfc00000    ; 01494: s_wait_loadcnt 0x0
    dd 0xcc294004, 0x1a0225e4    ; 01498: v_pk_add_f32 v[4:5], v[228:229], v[18:19]
    dd 0xcc294002, 0x1a0221e2    ; 014a0: v_pk_add_f32 v[2:3], v[226:227], v[16:17]
    dd 0xd610000f, 0x02052102    ; 014a8: v_bfe_u32 v15, v2, 16, 1
    dd 0xd6100010, 0x02052103    ; 014b0: v_bfe_u32 v16, v3, 16, 1
    dd 0xd6100011, 0x02052104    ; 014b8: v_bfe_u32 v17, v4, 16, 1
    dd 0xd6100012, 0x02052109    ; 014c0: v_bfe_u32 v18, v9, 16, 1
    dd 0x8b097e07    ; 014c8: s_and_b32 s9, s7, exec_lo
    dd 0xd6550002, 0x03fe1f02, 0x00007fff    ; 014cc: v_add3_u32 v2, v2, v15, 0x7fff
    dd 0xd610000f, 0x02052105    ; 014d8: v_bfe_u32 v15, v5, 16, 1
    dd 0xd6550003, 0x03fe2103, 0x00007fff    ; 014e0: v_add3_u32 v3, v3, v16, 0x7fff
    dd 0xd6550004, 0x03fe2304, 0x00007fff    ; 014ec: v_add3_u32 v4, v4, v17, 0x7fff
    dd 0xd6100010, 0x02052106    ; 014f8: v_bfe_u32 v16, v6, 16, 1
    dd 0x32040490    ; 01500: v_lshrrev_b32_e32 v2, 16, v2
    dd 0xd6550005, 0x03fe1f05, 0x00007fff    ; 01504: v_add3_u32 v5, v5, v15, 0x7fff
    dd 0x361e06ff, 0xffff0000    ; 01510: v_and_b32_e32 v15, 0xffff0000, v3
    dd 0xd6550009, 0x03fe2509, 0x00007fff    ; 01518: v_add3_u32 v9, v9, v18, 0x7fff
    dd 0xd6550006, 0x03fe2106, 0x00007fff    ; 01524: v_add3_u32 v6, v6, v16, 0x7fff
    dd 0x7c9a04ff, 0x00008000    ; 01530: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32080890    ; 01538: v_lshrrev_b32_e32 v4, 16, v4
    dd 0xd6100010, 0x02052108    ; 0153c: v_bfe_u32 v16, v8, 16, 1
    dd 0xbe8900ff, 0xffff0000    ; 01544: s_mov_b32 s9, 0xffff0000
    dd 0xcf552090, 0x00060009, 0x11400506    ; 0154c: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v17, s9, v5 bitop3:0x40
    dd 0x02040480    ; 01558: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 0155c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xd6550008, 0x03fe2108, 0x00007fff    ; 01564: v_add3_u32 v8, v8, v16, 0x7fff
    dd 0x98098081    ; 01570: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 01574: s_cmp_lg_u32 s9, 1
    dd 0x02061e80    ; 01578: v_cndmask_b32_e32 v3, 0, v15, vcc_lo
    dd 0x7c9a08ff, 0x00008000    ; 0157c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v4
    dd 0xd610000f, 0x02052107    ; 01584: v_bfe_u32 v15, v7, 16, 1
    dd 0x02080880    ; 0158c: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 01590: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xd6550007, 0x03fe1f07, 0x00007fff    ; 01598: v_add3_u32 v7, v7, v15, 0x7fff
    dd 0xbe8900ff, 0xffff0000    ; 015a4: s_mov_b32 s9, 0xffff0000
    dd 0xcf252080, 0x6a110009, 0x0f400705    ; 015ac: v_dual_cndmask_b32 v5, 0, v17, vcc_lo :: v_dual_bitop2_b32 v15, s9, v7 bitop3:0x40
    dd 0x7c9a0cff, 0x00008000    ; 015b8: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xcf552090, 0x00080104, 0x11540508    ; 015c0: v_dual_lshrrev_b32 v8, 16, v8 :: v_dual_bitop2_b32 v17, v4, v5 bitop3:0x54
    dd 0x7e083bdc    ; 015cc: v_mov_b64_e32 v[4:5], v[220:221]
    dd 0x020c0c80    ; 015d0: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 015d4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xbe8900ff, 0xffff0000    ; 015dc: s_mov_b32 s9, 0xffff0000
    dd 0xcf252080, 0x6a0f0009, 0x10400907    ; 015e4: v_dual_cndmask_b32 v7, 0, v15, vcc_lo :: v_dual_bitop2_b32 v16, s9, v9 bitop3:0x40
    dd 0x7c9a10ff, 0x00008000    ; 015f0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xcf252080, 0x6a080106, 0x12540708    ; 015f8: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v18, v6, v7 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 01604: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x7e0c3bde    ; 0160c: v_mov_b64_e32 v[6:7], v[222:223]
    dd 0xcf252080, 0x6a100102, 0x10540309    ; 01610: v_dual_cndmask_b32 v9, 0, v16, vcc_lo :: v_dual_bitop2_b32 v16, v2, v3 bitop3:0x54
    dd 0x7e043bda    ; 0161c: v_mov_b64_e32 v[2:3], v[218:219]
    dd 0x38261308    ; 01620: v_or_b32_e32 v19, v8, v9
    dd 0x7e103be0    ; 01624: v_mov_b64_e32 v[8:9], v[224:225]
    dd 0xdb7c0040, 0x0000100d    ; 01628: ds_store_b128 v13, v[16:19] offset:64
    dd 0xbfa20015    ; 01630: s_cbranch_scc1 21
    dd 0xca220080, 0x03021882    ; 01634: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v12
    dd 0x500c050a    ; 0163c: v_add_nc_u64_e32 v[6:7], v[10:11], v[2:3]
    dd 0xbf850001    ; 01640: s_clause 0x1
    dd 0xee05c07c, 0x00000002, 0x0000d006    ; 01644: global_load_b128 v[2:5], v[6:7], off offset:208
    dd 0xee05c07c, 0x00000010, 0x0000c006    ; 01650: global_load_b128 v[16:19], v[6:7], off offset:192
    dd 0xbfc00001    ; 0165c: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 01660: s_wait_xcnt 0x0
    dd 0xcc294006, 0x1a0205de    ; 01664: v_pk_add_f32 v[6:7], v[222:223], v[2:3]
    dd 0xcc294008, 0x1a0209e0    ; 0166c: v_pk_add_f32 v[8:9], v[224:225], v[4:5]
    dd 0xbfc00000    ; 01674: s_wait_loadcnt 0x0
    dd 0xcc294004, 0x1a0225dc    ; 01678: v_pk_add_f32 v[4:5], v[220:221], v[18:19]
    dd 0xcc294002, 0x1a0221da    ; 01680: v_pk_add_f32 v[2:3], v[218:219], v[16:17]
    dd 0xd610000a, 0x02052102    ; 01688: v_bfe_u32 v10, v2, 16, 1
    dd 0xd610000b, 0x02052103    ; 01690: v_bfe_u32 v11, v3, 16, 1
    dd 0xd610000f, 0x02052104    ; 01698: v_bfe_u32 v15, v4, 16, 1
    dd 0xd6100010, 0x02052109    ; 016a0: v_bfe_u32 v16, v9, 16, 1
    dd 0xd6550002, 0x03fe1502, 0x00007fff    ; 016a8: v_add3_u32 v2, v2, v10, 0x7fff
    dd 0xd610000a, 0x02052105    ; 016b4: v_bfe_u32 v10, v5, 16, 1
    dd 0xd6550003, 0x03fe1703, 0x00007fff    ; 016bc: v_add3_u32 v3, v3, v11, 0x7fff
    dd 0xd6550004, 0x03fe1f04, 0x00007fff    ; 016c8: v_add3_u32 v4, v4, v15, 0x7fff
    dd 0xd610000b, 0x02052106    ; 016d4: v_bfe_u32 v11, v6, 16, 1
    dd 0x32040490    ; 016dc: v_lshrrev_b32_e32 v2, 16, v2
    dd 0xd6550005, 0x03fe1505, 0x00007fff    ; 016e0: v_add3_u32 v5, v5, v10, 0x7fff
    dd 0x361406ff, 0xffff0000    ; 016ec: v_and_b32_e32 v10, 0xffff0000, v3
    dd 0xd6550009, 0x03fe2109, 0x00007fff    ; 016f4: v_add3_u32 v9, v9, v16, 0x7fff
    dd 0xd6550006, 0x03fe1706, 0x00007fff    ; 01700: v_add3_u32 v6, v6, v11, 0x7fff
    dd 0x7c9a04ff, 0x00008000    ; 0170c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32080890    ; 01714: v_lshrrev_b32_e32 v4, 16, v4
    dd 0xd610000b, 0x02052108    ; 01718: v_bfe_u32 v11, v8, 16, 1
    dd 0xbe8900ff, 0xffff0000    ; 01720: s_mov_b32 s9, 0xffff0000
    dd 0xcf552090, 0x00060009, 0x0f400506    ; 01728: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v15, s9, v5 bitop3:0x40
    dd 0x02040480    ; 01734: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 01738: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xd6550008, 0x03fe1708, 0x00007fff    ; 01740: v_add3_u32 v8, v8, v11, 0x7fff
    dd 0x02061480    ; 0174c: v_cndmask_b32_e32 v3, 0, v10, vcc_lo
    dd 0x7c9a08ff, 0x00008000    ; 01750: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v4
    dd 0xd610000a, 0x02052107    ; 01758: v_bfe_u32 v10, v7, 16, 1
    dd 0x32101090    ; 01760: v_lshrrev_b32_e32 v8, 16, v8
    dd 0x02080880    ; 01764: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 01768: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xd6550007, 0x03fe1507, 0x00007fff    ; 01770: v_add3_u32 v7, v7, v10, 0x7fff
    dd 0x38040702    ; 0177c: v_or_b32_e32 v2, v2, v3
    dd 0x020a1e80    ; 01780: v_cndmask_b32_e32 v5, 0, v15, vcc_lo
    dd 0x7c9a0cff, 0x00008000    ; 01784: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x36140eff, 0xffff0000    ; 0178c: v_and_b32_e32 v10, 0xffff0000, v7
    dd 0xcf252080, 0x6a060104, 0x03540506    ; 01794: v_dual_cndmask_b32 v6, 0, v6, vcc_lo :: v_dual_bitop2_b32 v3, v4, v5 bitop3:0x54
    dd 0x7c820eff, 0x8000ffff    ; 017a0: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xbe8900ff, 0xffff0000    ; 017a8: s_mov_b32 s9, 0xffff0000
    dd 0xcf252080, 0x6a0a0009, 0x0b400907    ; 017b0: v_dual_cndmask_b32 v7, 0, v10, vcc_lo :: v_dual_bitop2_b32 v11, s9, v9 bitop3:0x40
    dd 0x7c9a10ff, 0x00008000    ; 017bc: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xcf252080, 0x6a080106, 0x04540708    ; 017c4: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v4, v6, v7 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 017d0: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x02121680    ; 017d8: v_cndmask_b32_e32 v9, 0, v11, vcc_lo
    dd 0x380a1308    ; 017dc: v_or_b32_e32 v5, v8, v9
    dd 0xdb7c0060, 0x0000020d    ; 017e0: ds_store_b128 v13, v[2:5] offset:96
    dd 0x8c7e017e    ; 017e8: s_or_b32 exec_lo, exec_lo, s1
    dd 0xd6580002, 0x024045f7    ; 017ec: v_or3_b32 v2, v247, s34, 16
    dd 0x7c98040e    ; 017f4: v_cmp_gt_u32_e32 vcc_lo, s14, v2
    dd 0x8c096a06    ; 017f8: s_or_b32 s9, s6, vcc_lo
    dd 0xbe812009    ; 017fc: s_and_saveexec_b32 s1, s9
    dd 0xbfa501e0    ; 01800: s_cbranch_execz 480
    dd 0xd6fa0002, 0x02002302    ; 01804: v_mad_nc_u64_u32 v[2:3], v2, s17, 0
    dd 0x7e083bd4    ; 0180c: v_mov_b64_e32 v[4:5], v[212:213]
    dd 0x7e0c3bd6    ; 01810: v_mov_b64_e32 v[6:7], v[214:215]
    dd 0x7e103bd8    ; 01814: v_mov_b64_e32 v[8:9], v[216:217]
    dd 0x8b097e07    ; 01818: s_and_b32 s9, s7, exec_lo
    dd 0x98098081    ; 0181c: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 01820: s_cmp_lg_u32 s9, 1
    dd 0xd652000a, 0x00090502    ; 01824: v_lshl_add_u64 v[10:11], v[2:3], 2, s[2:3]
    dd 0x7e043bd2    ; 0182c: v_mov_b64_e32 v[2:3], v[210:211]
    dd 0xbfa20015    ; 01830: s_cbranch_scc1 21
    dd 0xca220080, 0x03021882    ; 01834: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v12
    dd 0x500c050a    ; 0183c: v_add_nc_u64_e32 v[6:7], v[10:11], v[2:3]
    dd 0xbf850001    ; 01840: s_clause 0x1
    dd 0xee05c07c, 0x00000002, 0x00001006    ; 01844: global_load_b128 v[2:5], v[6:7], off offset:16
    dd 0xee05c07c, 0x00000010, 0x00000006    ; 01850: global_load_b128 v[16:19], v[6:7], off
    dd 0xbfc00001    ; 0185c: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 01860: s_wait_xcnt 0x0
    dd 0xcc294006, 0x1a0205d6    ; 01864: v_pk_add_f32 v[6:7], v[214:215], v[2:3]
    dd 0xcc294008, 0x1a0209d8    ; 0186c: v_pk_add_f32 v[8:9], v[216:217], v[4:5]
    dd 0xbfc00000    ; 01874: s_wait_loadcnt 0x0
    dd 0xcc294004, 0x1a0225d4    ; 01878: v_pk_add_f32 v[4:5], v[212:213], v[18:19]
    dd 0xcc294002, 0x1a0221d2    ; 01880: v_pk_add_f32 v[2:3], v[210:211], v[16:17]
    dd 0xd610000d, 0x02052102    ; 01888: v_bfe_u32 v13, v2, 16, 1
    dd 0xd610000f, 0x02052103    ; 01890: v_bfe_u32 v15, v3, 16, 1
    dd 0xd6100010, 0x02052104    ; 01898: v_bfe_u32 v16, v4, 16, 1
    dd 0xd6100011, 0x02052109    ; 018a0: v_bfe_u32 v17, v9, 16, 1
    dd 0x8b097e07    ; 018a8: s_and_b32 s9, s7, exec_lo
    dd 0xd6550002, 0x03fe1b02, 0x00007fff    ; 018ac: v_add3_u32 v2, v2, v13, 0x7fff
    dd 0xd610000d, 0x02052105    ; 018b8: v_bfe_u32 v13, v5, 16, 1
    dd 0xd6550003, 0x03fe1f03, 0x00007fff    ; 018c0: v_add3_u32 v3, v3, v15, 0x7fff
    dd 0xd6550004, 0x03fe2104, 0x00007fff    ; 018cc: v_add3_u32 v4, v4, v16, 0x7fff
    dd 0xd610000f, 0x02052106    ; 018d8: v_bfe_u32 v15, v6, 16, 1
    dd 0x32040490    ; 018e0: v_lshrrev_b32_e32 v2, 16, v2
    dd 0xd6550005, 0x03fe1b05, 0x00007fff    ; 018e4: v_add3_u32 v5, v5, v13, 0x7fff
    dd 0x361a06ff, 0xffff0000    ; 018f0: v_and_b32_e32 v13, 0xffff0000, v3
    dd 0xd6550009, 0x03fe2309, 0x00007fff    ; 018f8: v_add3_u32 v9, v9, v17, 0x7fff
    dd 0xd6550006, 0x03fe1f06, 0x00007fff    ; 01904: v_add3_u32 v6, v6, v15, 0x7fff
    dd 0x7c9a04ff, 0x00008000    ; 01910: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32080890    ; 01918: v_lshrrev_b32_e32 v4, 16, v4
    dd 0xd610000f, 0x02052108    ; 0191c: v_bfe_u32 v15, v8, 16, 1
    dd 0xbe8900ff, 0xffff0000    ; 01924: s_mov_b32 s9, 0xffff0000
    dd 0xcf552090, 0x00060009, 0x10400506    ; 0192c: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v16, s9, v5 bitop3:0x40
    dd 0x02040480    ; 01938: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 0193c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xd6550008, 0x03fe1f08, 0x00007fff    ; 01944: v_add3_u32 v8, v8, v15, 0x7fff
    dd 0x98098081    ; 01950: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 01954: s_cmp_lg_u32 s9, 1
    dd 0x02061a80    ; 01958: v_cndmask_b32_e32 v3, 0, v13, vcc_lo
    dd 0x7c9a08ff, 0x00008000    ; 0195c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v4
    dd 0xd610000d, 0x02052107    ; 01964: v_bfe_u32 v13, v7, 16, 1
    dd 0x02080880    ; 0196c: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 01970: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xd6550007, 0x03fe1b07, 0x00007fff    ; 01978: v_add3_u32 v7, v7, v13, 0x7fff
    dd 0xbe8900ff, 0xffff0000    ; 01984: s_mov_b32 s9, 0xffff0000
    dd 0xcf252080, 0x6a100009, 0x0d400705    ; 0198c: v_dual_cndmask_b32 v5, 0, v16, vcc_lo :: v_dual_bitop2_b32 v13, s9, v7 bitop3:0x40
    dd 0x7c9a0cff, 0x00008000    ; 01998: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xcf552090, 0x00080102, 0x10540308    ; 019a0: v_dual_lshrrev_b32 v8, 16, v8 :: v_dual_bitop2_b32 v16, v2, v3 bitop3:0x54
    dd 0x38220b04    ; 019ac: v_or_b32_e32 v17, v4, v5
    dd 0x7e043bc2    ; 019b0: v_mov_b64_e32 v[2:3], v[194:195]
    dd 0x020c0c80    ; 019b4: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 019b8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x7e083bc4    ; 019c0: v_mov_b64_e32 v[4:5], v[196:197]
    dd 0x020e1a80    ; 019c4: v_cndmask_b32_e32 v7, 0, v13, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 019c8: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0x361e12ff, 0xffff0000    ; 019d0: v_and_b32_e32 v15, 0xffff0000, v9
    dd 0xd60b000d, 0x0439fff7, 0x00000110    ; 019d8: v_mad_u32_u24 v13, v247, 0x110, v14
    dd 0x02101080    ; 019e4: v_cndmask_b32_e32 v8, 0, v8, vcc_lo
    dd 0x7c8212ff, 0x8000ffff    ; 019e8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x02121e80    ; 019f0: v_cndmask_b32_e32 v9, 0, v15, vcc_lo
    dd 0x38240f06    ; 019f4: v_or_b32_e32 v18, v6, v7
    dd 0x7e0c3bc6    ; 019f8: v_mov_b64_e32 v[6:7], v[198:199]
    dd 0x38261308    ; 019fc: v_or_b32_e32 v19, v8, v9
    dd 0x7e103bc8    ; 01a00: v_mov_b64_e32 v[8:9], v[200:201]
    dd 0xdb7c1100, 0x0000100d    ; 01a04: ds_store_b128 v13, v[16:19] offset:4352
    dd 0xbfa20015    ; 01a0c: s_cbranch_scc1 21
    dd 0xca220080, 0x03021882    ; 01a10: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v12
    dd 0x500c050a    ; 01a18: v_add_nc_u64_e32 v[6:7], v[10:11], v[2:3]
    dd 0xbf850001    ; 01a1c: s_clause 0x1
    dd 0xee05c07c, 0x00000002, 0x00005006    ; 01a20: global_load_b128 v[2:5], v[6:7], off offset:80
    dd 0xee05c07c, 0x00000010, 0x00004006    ; 01a2c: global_load_b128 v[16:19], v[6:7], off offset:64
    dd 0xbfc00001    ; 01a38: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 01a3c: s_wait_xcnt 0x0
    dd 0xcc294006, 0x1a0205c6    ; 01a40: v_pk_add_f32 v[6:7], v[198:199], v[2:3]
    dd 0xcc294008, 0x1a0209c8    ; 01a48: v_pk_add_f32 v[8:9], v[200:201], v[4:5]
    dd 0xbfc00000    ; 01a50: s_wait_loadcnt 0x0
    dd 0xcc294004, 0x1a0225c4    ; 01a54: v_pk_add_f32 v[4:5], v[196:197], v[18:19]
    dd 0xcc294002, 0x1a0221c2    ; 01a5c: v_pk_add_f32 v[2:3], v[194:195], v[16:17]
    dd 0xd610000f, 0x02052102    ; 01a64: v_bfe_u32 v15, v2, 16, 1
    dd 0xd6100010, 0x02052103    ; 01a6c: v_bfe_u32 v16, v3, 16, 1
    dd 0xd6100011, 0x02052104    ; 01a74: v_bfe_u32 v17, v4, 16, 1
    dd 0xd6100012, 0x02052109    ; 01a7c: v_bfe_u32 v18, v9, 16, 1
    dd 0x8b097e07    ; 01a84: s_and_b32 s9, s7, exec_lo
    dd 0xd6550002, 0x03fe1f02, 0x00007fff    ; 01a88: v_add3_u32 v2, v2, v15, 0x7fff
    dd 0xd610000f, 0x02052105    ; 01a94: v_bfe_u32 v15, v5, 16, 1
    dd 0xd6550003, 0x03fe2103, 0x00007fff    ; 01a9c: v_add3_u32 v3, v3, v16, 0x7fff
    dd 0xd6550004, 0x03fe2304, 0x00007fff    ; 01aa8: v_add3_u32 v4, v4, v17, 0x7fff
    dd 0xd6100010, 0x02052106    ; 01ab4: v_bfe_u32 v16, v6, 16, 1
    dd 0x32040490    ; 01abc: v_lshrrev_b32_e32 v2, 16, v2
    dd 0xd6550005, 0x03fe1f05, 0x00007fff    ; 01ac0: v_add3_u32 v5, v5, v15, 0x7fff
    dd 0x361e06ff, 0xffff0000    ; 01acc: v_and_b32_e32 v15, 0xffff0000, v3
    dd 0xd6550009, 0x03fe2509, 0x00007fff    ; 01ad4: v_add3_u32 v9, v9, v18, 0x7fff
    dd 0xd6550006, 0x03fe2106, 0x00007fff    ; 01ae0: v_add3_u32 v6, v6, v16, 0x7fff
    dd 0x7c9a04ff, 0x00008000    ; 01aec: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32080890    ; 01af4: v_lshrrev_b32_e32 v4, 16, v4
    dd 0xd6100010, 0x02052108    ; 01af8: v_bfe_u32 v16, v8, 16, 1
    dd 0xbe8900ff, 0xffff0000    ; 01b00: s_mov_b32 s9, 0xffff0000
    dd 0xcf552090, 0x00060009, 0x11400506    ; 01b08: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v17, s9, v5 bitop3:0x40
    dd 0x02040480    ; 01b14: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 01b18: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xd6550008, 0x03fe2108, 0x00007fff    ; 01b20: v_add3_u32 v8, v8, v16, 0x7fff
    dd 0x98098081    ; 01b2c: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 01b30: s_cmp_lg_u32 s9, 1
    dd 0x02061e80    ; 01b34: v_cndmask_b32_e32 v3, 0, v15, vcc_lo
    dd 0x7c9a08ff, 0x00008000    ; 01b38: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v4
    dd 0xd610000f, 0x02052107    ; 01b40: v_bfe_u32 v15, v7, 16, 1
    dd 0x02080880    ; 01b48: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 01b4c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xd6550007, 0x03fe1f07, 0x00007fff    ; 01b54: v_add3_u32 v7, v7, v15, 0x7fff
    dd 0xbe8900ff, 0xffff0000    ; 01b60: s_mov_b32 s9, 0xffff0000
    dd 0xcf252080, 0x6a110009, 0x0f400705    ; 01b68: v_dual_cndmask_b32 v5, 0, v17, vcc_lo :: v_dual_bitop2_b32 v15, s9, v7 bitop3:0x40
    dd 0x7c9a0cff, 0x00008000    ; 01b74: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xcf552090, 0x00080104, 0x11540508    ; 01b7c: v_dual_lshrrev_b32 v8, 16, v8 :: v_dual_bitop2_b32 v17, v4, v5 bitop3:0x54
    dd 0x7e083bbc    ; 01b88: v_mov_b64_e32 v[4:5], v[188:189]
    dd 0x020c0c80    ; 01b8c: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 01b90: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xbe8900ff, 0xffff0000    ; 01b98: s_mov_b32 s9, 0xffff0000
    dd 0xcf252080, 0x6a0f0009, 0x10400907    ; 01ba0: v_dual_cndmask_b32 v7, 0, v15, vcc_lo :: v_dual_bitop2_b32 v16, s9, v9 bitop3:0x40
    dd 0x7c9a10ff, 0x00008000    ; 01bac: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xcf252080, 0x6a080106, 0x12540708    ; 01bb4: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v18, v6, v7 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 01bc0: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x7e0c3bbe    ; 01bc8: v_mov_b64_e32 v[6:7], v[190:191]
    dd 0xcf252080, 0x6a100102, 0x10540309    ; 01bcc: v_dual_cndmask_b32 v9, 0, v16, vcc_lo :: v_dual_bitop2_b32 v16, v2, v3 bitop3:0x54
    dd 0x7e043bba    ; 01bd8: v_mov_b64_e32 v[2:3], v[186:187]
    dd 0x38261308    ; 01bdc: v_or_b32_e32 v19, v8, v9
    dd 0x7e103bc0    ; 01be0: v_mov_b64_e32 v[8:9], v[192:193]
    dd 0xdb7c1120, 0x0000100d    ; 01be4: ds_store_b128 v13, v[16:19] offset:4384
    dd 0xbfa20015    ; 01bec: s_cbranch_scc1 21
    dd 0xca220080, 0x03021882    ; 01bf0: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v12
    dd 0x500c050a    ; 01bf8: v_add_nc_u64_e32 v[6:7], v[10:11], v[2:3]
    dd 0xbf850001    ; 01bfc: s_clause 0x1
    dd 0xee05c07c, 0x00000002, 0x00009006    ; 01c00: global_load_b128 v[2:5], v[6:7], off offset:144
    dd 0xee05c07c, 0x00000010, 0x00008006    ; 01c0c: global_load_b128 v[16:19], v[6:7], off offset:128
    dd 0xbfc00001    ; 01c18: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 01c1c: s_wait_xcnt 0x0
    dd 0xcc294006, 0x1a0205be    ; 01c20: v_pk_add_f32 v[6:7], v[190:191], v[2:3]
    dd 0xcc294008, 0x1a0209c0    ; 01c28: v_pk_add_f32 v[8:9], v[192:193], v[4:5]
    dd 0xbfc00000    ; 01c30: s_wait_loadcnt 0x0
    dd 0xcc294004, 0x1a0225bc    ; 01c34: v_pk_add_f32 v[4:5], v[188:189], v[18:19]
    dd 0xcc294002, 0x1a0221ba    ; 01c3c: v_pk_add_f32 v[2:3], v[186:187], v[16:17]
    dd 0xd610000f, 0x02052102    ; 01c44: v_bfe_u32 v15, v2, 16, 1
    dd 0xd6100010, 0x02052103    ; 01c4c: v_bfe_u32 v16, v3, 16, 1
    dd 0xd6100011, 0x02052104    ; 01c54: v_bfe_u32 v17, v4, 16, 1
    dd 0xd6100012, 0x02052109    ; 01c5c: v_bfe_u32 v18, v9, 16, 1
    dd 0x8b097e07    ; 01c64: s_and_b32 s9, s7, exec_lo
    dd 0xd6550002, 0x03fe1f02, 0x00007fff    ; 01c68: v_add3_u32 v2, v2, v15, 0x7fff
    dd 0xd610000f, 0x02052105    ; 01c74: v_bfe_u32 v15, v5, 16, 1
    dd 0xd6550003, 0x03fe2103, 0x00007fff    ; 01c7c: v_add3_u32 v3, v3, v16, 0x7fff
    dd 0xd6550004, 0x03fe2304, 0x00007fff    ; 01c88: v_add3_u32 v4, v4, v17, 0x7fff
    dd 0xd6100010, 0x02052106    ; 01c94: v_bfe_u32 v16, v6, 16, 1
    dd 0x32040490    ; 01c9c: v_lshrrev_b32_e32 v2, 16, v2
    dd 0xd6550005, 0x03fe1f05, 0x00007fff    ; 01ca0: v_add3_u32 v5, v5, v15, 0x7fff
    dd 0x361e06ff, 0xffff0000    ; 01cac: v_and_b32_e32 v15, 0xffff0000, v3
    dd 0xd6550009, 0x03fe2509, 0x00007fff    ; 01cb4: v_add3_u32 v9, v9, v18, 0x7fff
    dd 0xd6550006, 0x03fe2106, 0x00007fff    ; 01cc0: v_add3_u32 v6, v6, v16, 0x7fff
    dd 0x7c9a04ff, 0x00008000    ; 01ccc: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32080890    ; 01cd4: v_lshrrev_b32_e32 v4, 16, v4
    dd 0xd6100010, 0x02052108    ; 01cd8: v_bfe_u32 v16, v8, 16, 1
    dd 0xbe8900ff, 0xffff0000    ; 01ce0: s_mov_b32 s9, 0xffff0000
    dd 0xcf552090, 0x00060009, 0x11400506    ; 01ce8: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v17, s9, v5 bitop3:0x40
    dd 0x02040480    ; 01cf4: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 01cf8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xd6550008, 0x03fe2108, 0x00007fff    ; 01d00: v_add3_u32 v8, v8, v16, 0x7fff
    dd 0x98098081    ; 01d0c: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 01d10: s_cmp_lg_u32 s9, 1
    dd 0x02061e80    ; 01d14: v_cndmask_b32_e32 v3, 0, v15, vcc_lo
    dd 0x7c9a08ff, 0x00008000    ; 01d18: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v4
    dd 0xd610000f, 0x02052107    ; 01d20: v_bfe_u32 v15, v7, 16, 1
    dd 0x02080880    ; 01d28: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 01d2c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xd6550007, 0x03fe1f07, 0x00007fff    ; 01d34: v_add3_u32 v7, v7, v15, 0x7fff
    dd 0xbe8900ff, 0xffff0000    ; 01d40: s_mov_b32 s9, 0xffff0000
    dd 0xcf252080, 0x6a110009, 0x0f400705    ; 01d48: v_dual_cndmask_b32 v5, 0, v17, vcc_lo :: v_dual_bitop2_b32 v15, s9, v7 bitop3:0x40
    dd 0x7c9a0cff, 0x00008000    ; 01d54: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xcf552090, 0x00080104, 0x11540508    ; 01d5c: v_dual_lshrrev_b32 v8, 16, v8 :: v_dual_bitop2_b32 v17, v4, v5 bitop3:0x54
    dd 0x7e083bb4    ; 01d68: v_mov_b64_e32 v[4:5], v[180:181]
    dd 0x020c0c80    ; 01d6c: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 01d70: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xbe8900ff, 0xffff0000    ; 01d78: s_mov_b32 s9, 0xffff0000
    dd 0xcf252080, 0x6a0f0009, 0x10400907    ; 01d80: v_dual_cndmask_b32 v7, 0, v15, vcc_lo :: v_dual_bitop2_b32 v16, s9, v9 bitop3:0x40
    dd 0x7c9a10ff, 0x00008000    ; 01d8c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xcf252080, 0x6a080106, 0x12540708    ; 01d94: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v18, v6, v7 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 01da0: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x7e0c3bb6    ; 01da8: v_mov_b64_e32 v[6:7], v[182:183]
    dd 0xcf252080, 0x6a100102, 0x10540309    ; 01dac: v_dual_cndmask_b32 v9, 0, v16, vcc_lo :: v_dual_bitop2_b32 v16, v2, v3 bitop3:0x54
    dd 0x7e043bb2    ; 01db8: v_mov_b64_e32 v[2:3], v[178:179]
    dd 0x38261308    ; 01dbc: v_or_b32_e32 v19, v8, v9
    dd 0x7e103bb8    ; 01dc0: v_mov_b64_e32 v[8:9], v[184:185]
    dd 0xdb7c1140, 0x0000100d    ; 01dc4: ds_store_b128 v13, v[16:19] offset:4416
    dd 0xbfa20015    ; 01dcc: s_cbranch_scc1 21
    dd 0xca220080, 0x03021882    ; 01dd0: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v12
    dd 0x500c050a    ; 01dd8: v_add_nc_u64_e32 v[6:7], v[10:11], v[2:3]
    dd 0xbf850001    ; 01ddc: s_clause 0x1
    dd 0xee05c07c, 0x00000002, 0x0000d006    ; 01de0: global_load_b128 v[2:5], v[6:7], off offset:208
    dd 0xee05c07c, 0x00000010, 0x0000c006    ; 01dec: global_load_b128 v[16:19], v[6:7], off offset:192
    dd 0xbfc00001    ; 01df8: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 01dfc: s_wait_xcnt 0x0
    dd 0xcc294006, 0x1a0205b6    ; 01e00: v_pk_add_f32 v[6:7], v[182:183], v[2:3]
    dd 0xcc294008, 0x1a0209b8    ; 01e08: v_pk_add_f32 v[8:9], v[184:185], v[4:5]
    dd 0xbfc00000    ; 01e10: s_wait_loadcnt 0x0
    dd 0xcc294004, 0x1a0225b4    ; 01e14: v_pk_add_f32 v[4:5], v[180:181], v[18:19]
    dd 0xcc294002, 0x1a0221b2    ; 01e1c: v_pk_add_f32 v[2:3], v[178:179], v[16:17]
    dd 0xd610000a, 0x02052102    ; 01e24: v_bfe_u32 v10, v2, 16, 1
    dd 0xd610000b, 0x02052103    ; 01e2c: v_bfe_u32 v11, v3, 16, 1
    dd 0xd610000f, 0x02052104    ; 01e34: v_bfe_u32 v15, v4, 16, 1
    dd 0xd6100010, 0x02052109    ; 01e3c: v_bfe_u32 v16, v9, 16, 1
    dd 0xd6550002, 0x03fe1502, 0x00007fff    ; 01e44: v_add3_u32 v2, v2, v10, 0x7fff
    dd 0xd610000a, 0x02052105    ; 01e50: v_bfe_u32 v10, v5, 16, 1
    dd 0xd6550003, 0x03fe1703, 0x00007fff    ; 01e58: v_add3_u32 v3, v3, v11, 0x7fff
    dd 0xd6550004, 0x03fe1f04, 0x00007fff    ; 01e64: v_add3_u32 v4, v4, v15, 0x7fff
    dd 0xd610000b, 0x02052106    ; 01e70: v_bfe_u32 v11, v6, 16, 1
    dd 0x32040490    ; 01e78: v_lshrrev_b32_e32 v2, 16, v2
    dd 0xd6550005, 0x03fe1505, 0x00007fff    ; 01e7c: v_add3_u32 v5, v5, v10, 0x7fff
    dd 0x361406ff, 0xffff0000    ; 01e88: v_and_b32_e32 v10, 0xffff0000, v3
    dd 0xd6550009, 0x03fe2109, 0x00007fff    ; 01e90: v_add3_u32 v9, v9, v16, 0x7fff
    dd 0xd6550006, 0x03fe1706, 0x00007fff    ; 01e9c: v_add3_u32 v6, v6, v11, 0x7fff
    dd 0x7c9a04ff, 0x00008000    ; 01ea8: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32080890    ; 01eb0: v_lshrrev_b32_e32 v4, 16, v4
    dd 0xd610000b, 0x02052108    ; 01eb4: v_bfe_u32 v11, v8, 16, 1
    dd 0xbe8900ff, 0xffff0000    ; 01ebc: s_mov_b32 s9, 0xffff0000
    dd 0xcf552090, 0x00060009, 0x0f400506    ; 01ec4: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v15, s9, v5 bitop3:0x40
    dd 0x02040480    ; 01ed0: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 01ed4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xd6550008, 0x03fe1708, 0x00007fff    ; 01edc: v_add3_u32 v8, v8, v11, 0x7fff
    dd 0x02061480    ; 01ee8: v_cndmask_b32_e32 v3, 0, v10, vcc_lo
    dd 0x7c9a08ff, 0x00008000    ; 01eec: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v4
    dd 0xd610000a, 0x02052107    ; 01ef4: v_bfe_u32 v10, v7, 16, 1
    dd 0x32101090    ; 01efc: v_lshrrev_b32_e32 v8, 16, v8
    dd 0x02080880    ; 01f00: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 01f04: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xd6550007, 0x03fe1507, 0x00007fff    ; 01f0c: v_add3_u32 v7, v7, v10, 0x7fff
    dd 0x38040702    ; 01f18: v_or_b32_e32 v2, v2, v3
    dd 0x020a1e80    ; 01f1c: v_cndmask_b32_e32 v5, 0, v15, vcc_lo
    dd 0x7c9a0cff, 0x00008000    ; 01f20: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x36140eff, 0xffff0000    ; 01f28: v_and_b32_e32 v10, 0xffff0000, v7
    dd 0xcf252080, 0x6a060104, 0x03540506    ; 01f30: v_dual_cndmask_b32 v6, 0, v6, vcc_lo :: v_dual_bitop2_b32 v3, v4, v5 bitop3:0x54
    dd 0x7c820eff, 0x8000ffff    ; 01f3c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xbe8900ff, 0xffff0000    ; 01f44: s_mov_b32 s9, 0xffff0000
    dd 0xcf252080, 0x6a0a0009, 0x0b400907    ; 01f4c: v_dual_cndmask_b32 v7, 0, v10, vcc_lo :: v_dual_bitop2_b32 v11, s9, v9 bitop3:0x40
    dd 0x7c9a10ff, 0x00008000    ; 01f58: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xcf252080, 0x6a080106, 0x04540708    ; 01f60: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v4, v6, v7 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 01f6c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x02121680    ; 01f74: v_cndmask_b32_e32 v9, 0, v11, vcc_lo
    dd 0x380a1308    ; 01f78: v_or_b32_e32 v5, v8, v9
    dd 0xdb7c1160, 0x0000020d    ; 01f7c: ds_store_b128 v13, v[2:5] offset:4448
    dd 0x8c7e017e    ; 01f84: s_or_b32 exec_lo, exec_lo, s1
    dd 0xd6580002, 0x028045f7    ; 01f88: v_or3_b32 v2, v247, s34, 32
    dd 0x7c98040e    ; 01f90: v_cmp_gt_u32_e32 vcc_lo, s14, v2
    dd 0x8c096a06    ; 01f94: s_or_b32 s9, s6, vcc_lo
    dd 0xbe812009    ; 01f98: s_and_saveexec_b32 s1, s9
    dd 0xbfa501e0    ; 01f9c: s_cbranch_execz 480
    dd 0xd6fa0002, 0x02002302    ; 01fa0: v_mad_nc_u64_u32 v[2:3], v2, s17, 0
    dd 0x7e083bac    ; 01fa8: v_mov_b64_e32 v[4:5], v[172:173]
    dd 0x7e0c3bae    ; 01fac: v_mov_b64_e32 v[6:7], v[174:175]
    dd 0x7e103bb0    ; 01fb0: v_mov_b64_e32 v[8:9], v[176:177]
    dd 0x8b097e07    ; 01fb4: s_and_b32 s9, s7, exec_lo
    dd 0x98098081    ; 01fb8: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 01fbc: s_cmp_lg_u32 s9, 1
    dd 0xd652000a, 0x00090502    ; 01fc0: v_lshl_add_u64 v[10:11], v[2:3], 2, s[2:3]
    dd 0x7e043baa    ; 01fc8: v_mov_b64_e32 v[2:3], v[170:171]
    dd 0xbfa20015    ; 01fcc: s_cbranch_scc1 21
    dd 0xca220080, 0x03021882    ; 01fd0: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v12
    dd 0x500c050a    ; 01fd8: v_add_nc_u64_e32 v[6:7], v[10:11], v[2:3]
    dd 0xbf850001    ; 01fdc: s_clause 0x1
    dd 0xee05c07c, 0x00000002, 0x00001006    ; 01fe0: global_load_b128 v[2:5], v[6:7], off offset:16
    dd 0xee05c07c, 0x00000010, 0x00000006    ; 01fec: global_load_b128 v[16:19], v[6:7], off
    dd 0xbfc00001    ; 01ff8: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 01ffc: s_wait_xcnt 0x0
    dd 0xcc294006, 0x1a0205ae    ; 02000: v_pk_add_f32 v[6:7], v[174:175], v[2:3]
    dd 0xcc294008, 0x1a0209b0    ; 02008: v_pk_add_f32 v[8:9], v[176:177], v[4:5]
    dd 0xbfc00000    ; 02010: s_wait_loadcnt 0x0
    dd 0xcc294004, 0x1a0225ac    ; 02014: v_pk_add_f32 v[4:5], v[172:173], v[18:19]
    dd 0xcc294002, 0x1a0221aa    ; 0201c: v_pk_add_f32 v[2:3], v[170:171], v[16:17]
    dd 0xd610000d, 0x02052102    ; 02024: v_bfe_u32 v13, v2, 16, 1
    dd 0xd610000f, 0x02052103    ; 0202c: v_bfe_u32 v15, v3, 16, 1
    dd 0xd6100010, 0x02052104    ; 02034: v_bfe_u32 v16, v4, 16, 1
    dd 0xd6100011, 0x02052109    ; 0203c: v_bfe_u32 v17, v9, 16, 1
    dd 0x8b097e07    ; 02044: s_and_b32 s9, s7, exec_lo
    dd 0xd6550002, 0x03fe1b02, 0x00007fff    ; 02048: v_add3_u32 v2, v2, v13, 0x7fff
    dd 0xd610000d, 0x02052105    ; 02054: v_bfe_u32 v13, v5, 16, 1
    dd 0xd6550003, 0x03fe1f03, 0x00007fff    ; 0205c: v_add3_u32 v3, v3, v15, 0x7fff
    dd 0xd6550004, 0x03fe2104, 0x00007fff    ; 02068: v_add3_u32 v4, v4, v16, 0x7fff
    dd 0xd610000f, 0x02052106    ; 02074: v_bfe_u32 v15, v6, 16, 1
    dd 0x32040490    ; 0207c: v_lshrrev_b32_e32 v2, 16, v2
    dd 0xd6550005, 0x03fe1b05, 0x00007fff    ; 02080: v_add3_u32 v5, v5, v13, 0x7fff
    dd 0x361a06ff, 0xffff0000    ; 0208c: v_and_b32_e32 v13, 0xffff0000, v3
    dd 0xd6550009, 0x03fe2309, 0x00007fff    ; 02094: v_add3_u32 v9, v9, v17, 0x7fff
    dd 0xd6550006, 0x03fe1f06, 0x00007fff    ; 020a0: v_add3_u32 v6, v6, v15, 0x7fff
    dd 0x7c9a04ff, 0x00008000    ; 020ac: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32080890    ; 020b4: v_lshrrev_b32_e32 v4, 16, v4
    dd 0xd610000f, 0x02052108    ; 020b8: v_bfe_u32 v15, v8, 16, 1
    dd 0xbe8900ff, 0xffff0000    ; 020c0: s_mov_b32 s9, 0xffff0000
    dd 0xcf552090, 0x00060009, 0x10400506    ; 020c8: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v16, s9, v5 bitop3:0x40
    dd 0x02040480    ; 020d4: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 020d8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xd6550008, 0x03fe1f08, 0x00007fff    ; 020e0: v_add3_u32 v8, v8, v15, 0x7fff
    dd 0x98098081    ; 020ec: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 020f0: s_cmp_lg_u32 s9, 1
    dd 0x02061a80    ; 020f4: v_cndmask_b32_e32 v3, 0, v13, vcc_lo
    dd 0x7c9a08ff, 0x00008000    ; 020f8: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v4
    dd 0xd610000d, 0x02052107    ; 02100: v_bfe_u32 v13, v7, 16, 1
    dd 0x02080880    ; 02108: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 0210c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xd6550007, 0x03fe1b07, 0x00007fff    ; 02114: v_add3_u32 v7, v7, v13, 0x7fff
    dd 0xbe8900ff, 0xffff0000    ; 02120: s_mov_b32 s9, 0xffff0000
    dd 0xcf252080, 0x6a100009, 0x0d400705    ; 02128: v_dual_cndmask_b32 v5, 0, v16, vcc_lo :: v_dual_bitop2_b32 v13, s9, v7 bitop3:0x40
    dd 0x7c9a0cff, 0x00008000    ; 02134: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xcf552090, 0x00080102, 0x10540308    ; 0213c: v_dual_lshrrev_b32 v8, 16, v8 :: v_dual_bitop2_b32 v16, v2, v3 bitop3:0x54
    dd 0x38220b04    ; 02148: v_or_b32_e32 v17, v4, v5
    dd 0x7e043ba2    ; 0214c: v_mov_b64_e32 v[2:3], v[162:163]
    dd 0x020c0c80    ; 02150: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 02154: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x7e083ba4    ; 0215c: v_mov_b64_e32 v[4:5], v[164:165]
    dd 0x020e1a80    ; 02160: v_cndmask_b32_e32 v7, 0, v13, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 02164: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0x361e12ff, 0xffff0000    ; 0216c: v_and_b32_e32 v15, 0xffff0000, v9
    dd 0xd60b000d, 0x0439fff7, 0x00000110    ; 02174: v_mad_u32_u24 v13, v247, 0x110, v14
    dd 0x02101080    ; 02180: v_cndmask_b32_e32 v8, 0, v8, vcc_lo
    dd 0x7c8212ff, 0x8000ffff    ; 02184: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x02121e80    ; 0218c: v_cndmask_b32_e32 v9, 0, v15, vcc_lo
    dd 0x38240f06    ; 02190: v_or_b32_e32 v18, v6, v7
    dd 0x7e0c3ba6    ; 02194: v_mov_b64_e32 v[6:7], v[166:167]
    dd 0x38261308    ; 02198: v_or_b32_e32 v19, v8, v9
    dd 0x7e103ba8    ; 0219c: v_mov_b64_e32 v[8:9], v[168:169]
    dd 0xdb7c2200, 0x0000100d    ; 021a0: ds_store_b128 v13, v[16:19] offset:8704
    dd 0xbfa20015    ; 021a8: s_cbranch_scc1 21
    dd 0xca220080, 0x03021882    ; 021ac: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v12
    dd 0x500c050a    ; 021b4: v_add_nc_u64_e32 v[6:7], v[10:11], v[2:3]
    dd 0xbf850001    ; 021b8: s_clause 0x1
    dd 0xee05c07c, 0x00000002, 0x00005006    ; 021bc: global_load_b128 v[2:5], v[6:7], off offset:80
    dd 0xee05c07c, 0x00000010, 0x00004006    ; 021c8: global_load_b128 v[16:19], v[6:7], off offset:64
    dd 0xbfc00001    ; 021d4: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 021d8: s_wait_xcnt 0x0
    dd 0xcc294006, 0x1a0205a6    ; 021dc: v_pk_add_f32 v[6:7], v[166:167], v[2:3]
    dd 0xcc294008, 0x1a0209a8    ; 021e4: v_pk_add_f32 v[8:9], v[168:169], v[4:5]
    dd 0xbfc00000    ; 021ec: s_wait_loadcnt 0x0
    dd 0xcc294004, 0x1a0225a4    ; 021f0: v_pk_add_f32 v[4:5], v[164:165], v[18:19]
    dd 0xcc294002, 0x1a0221a2    ; 021f8: v_pk_add_f32 v[2:3], v[162:163], v[16:17]
    dd 0xd610000f, 0x02052102    ; 02200: v_bfe_u32 v15, v2, 16, 1
    dd 0xd6100010, 0x02052103    ; 02208: v_bfe_u32 v16, v3, 16, 1
    dd 0xd6100011, 0x02052104    ; 02210: v_bfe_u32 v17, v4, 16, 1
    dd 0xd6100012, 0x02052109    ; 02218: v_bfe_u32 v18, v9, 16, 1
    dd 0x8b097e07    ; 02220: s_and_b32 s9, s7, exec_lo
    dd 0xd6550002, 0x03fe1f02, 0x00007fff    ; 02224: v_add3_u32 v2, v2, v15, 0x7fff
    dd 0xd610000f, 0x02052105    ; 02230: v_bfe_u32 v15, v5, 16, 1
    dd 0xd6550003, 0x03fe2103, 0x00007fff    ; 02238: v_add3_u32 v3, v3, v16, 0x7fff
    dd 0xd6550004, 0x03fe2304, 0x00007fff    ; 02244: v_add3_u32 v4, v4, v17, 0x7fff
    dd 0xd6100010, 0x02052106    ; 02250: v_bfe_u32 v16, v6, 16, 1
    dd 0x32040490    ; 02258: v_lshrrev_b32_e32 v2, 16, v2
    dd 0xd6550005, 0x03fe1f05, 0x00007fff    ; 0225c: v_add3_u32 v5, v5, v15, 0x7fff
    dd 0x361e06ff, 0xffff0000    ; 02268: v_and_b32_e32 v15, 0xffff0000, v3
    dd 0xd6550009, 0x03fe2509, 0x00007fff    ; 02270: v_add3_u32 v9, v9, v18, 0x7fff
    dd 0xd6550006, 0x03fe2106, 0x00007fff    ; 0227c: v_add3_u32 v6, v6, v16, 0x7fff
    dd 0x7c9a04ff, 0x00008000    ; 02288: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32080890    ; 02290: v_lshrrev_b32_e32 v4, 16, v4
    dd 0xd6100010, 0x02052108    ; 02294: v_bfe_u32 v16, v8, 16, 1
    dd 0xbe8900ff, 0xffff0000    ; 0229c: s_mov_b32 s9, 0xffff0000
    dd 0xcf552090, 0x00060009, 0x11400506    ; 022a4: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v17, s9, v5 bitop3:0x40
    dd 0x02040480    ; 022b0: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 022b4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xd6550008, 0x03fe2108, 0x00007fff    ; 022bc: v_add3_u32 v8, v8, v16, 0x7fff
    dd 0x98098081    ; 022c8: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 022cc: s_cmp_lg_u32 s9, 1
    dd 0x02061e80    ; 022d0: v_cndmask_b32_e32 v3, 0, v15, vcc_lo
    dd 0x7c9a08ff, 0x00008000    ; 022d4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v4
    dd 0xd610000f, 0x02052107    ; 022dc: v_bfe_u32 v15, v7, 16, 1
    dd 0x02080880    ; 022e4: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 022e8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xd6550007, 0x03fe1f07, 0x00007fff    ; 022f0: v_add3_u32 v7, v7, v15, 0x7fff
    dd 0xbe8900ff, 0xffff0000    ; 022fc: s_mov_b32 s9, 0xffff0000
    dd 0xcf252080, 0x6a110009, 0x0f400705    ; 02304: v_dual_cndmask_b32 v5, 0, v17, vcc_lo :: v_dual_bitop2_b32 v15, s9, v7 bitop3:0x40
    dd 0x7c9a0cff, 0x00008000    ; 02310: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xcf552090, 0x00080104, 0x11540508    ; 02318: v_dual_lshrrev_b32 v8, 16, v8 :: v_dual_bitop2_b32 v17, v4, v5 bitop3:0x54
    dd 0x7e083b9c    ; 02324: v_mov_b64_e32 v[4:5], v[156:157]
    dd 0x020c0c80    ; 02328: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 0232c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xbe8900ff, 0xffff0000    ; 02334: s_mov_b32 s9, 0xffff0000
    dd 0xcf252080, 0x6a0f0009, 0x10400907    ; 0233c: v_dual_cndmask_b32 v7, 0, v15, vcc_lo :: v_dual_bitop2_b32 v16, s9, v9 bitop3:0x40
    dd 0x7c9a10ff, 0x00008000    ; 02348: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xcf252080, 0x6a080106, 0x12540708    ; 02350: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v18, v6, v7 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 0235c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x7e0c3b9e    ; 02364: v_mov_b64_e32 v[6:7], v[158:159]
    dd 0xcf252080, 0x6a100102, 0x10540309    ; 02368: v_dual_cndmask_b32 v9, 0, v16, vcc_lo :: v_dual_bitop2_b32 v16, v2, v3 bitop3:0x54
    dd 0x7e043b9a    ; 02374: v_mov_b64_e32 v[2:3], v[154:155]
    dd 0x38261308    ; 02378: v_or_b32_e32 v19, v8, v9
    dd 0x7e103ba0    ; 0237c: v_mov_b64_e32 v[8:9], v[160:161]
    dd 0xdb7c2220, 0x0000100d    ; 02380: ds_store_b128 v13, v[16:19] offset:8736
    dd 0xbfa20015    ; 02388: s_cbranch_scc1 21
    dd 0xca220080, 0x03021882    ; 0238c: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v12
    dd 0x500c050a    ; 02394: v_add_nc_u64_e32 v[6:7], v[10:11], v[2:3]
    dd 0xbf850001    ; 02398: s_clause 0x1
    dd 0xee05c07c, 0x00000002, 0x00009006    ; 0239c: global_load_b128 v[2:5], v[6:7], off offset:144
    dd 0xee05c07c, 0x00000010, 0x00008006    ; 023a8: global_load_b128 v[16:19], v[6:7], off offset:128
    dd 0xbfc00001    ; 023b4: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 023b8: s_wait_xcnt 0x0
    dd 0xcc294006, 0x1a02059e    ; 023bc: v_pk_add_f32 v[6:7], v[158:159], v[2:3]
    dd 0xcc294008, 0x1a0209a0    ; 023c4: v_pk_add_f32 v[8:9], v[160:161], v[4:5]
    dd 0xbfc00000    ; 023cc: s_wait_loadcnt 0x0
    dd 0xcc294004, 0x1a02259c    ; 023d0: v_pk_add_f32 v[4:5], v[156:157], v[18:19]
    dd 0xcc294002, 0x1a02219a    ; 023d8: v_pk_add_f32 v[2:3], v[154:155], v[16:17]
    dd 0xd610000f, 0x02052102    ; 023e0: v_bfe_u32 v15, v2, 16, 1
    dd 0xd6100010, 0x02052103    ; 023e8: v_bfe_u32 v16, v3, 16, 1
    dd 0xd6100011, 0x02052104    ; 023f0: v_bfe_u32 v17, v4, 16, 1
    dd 0xd6100012, 0x02052109    ; 023f8: v_bfe_u32 v18, v9, 16, 1
    dd 0x8b097e07    ; 02400: s_and_b32 s9, s7, exec_lo
    dd 0xd6550002, 0x03fe1f02, 0x00007fff    ; 02404: v_add3_u32 v2, v2, v15, 0x7fff
    dd 0xd610000f, 0x02052105    ; 02410: v_bfe_u32 v15, v5, 16, 1
    dd 0xd6550003, 0x03fe2103, 0x00007fff    ; 02418: v_add3_u32 v3, v3, v16, 0x7fff
    dd 0xd6550004, 0x03fe2304, 0x00007fff    ; 02424: v_add3_u32 v4, v4, v17, 0x7fff
    dd 0xd6100010, 0x02052106    ; 02430: v_bfe_u32 v16, v6, 16, 1
    dd 0x32040490    ; 02438: v_lshrrev_b32_e32 v2, 16, v2
    dd 0xd6550005, 0x03fe1f05, 0x00007fff    ; 0243c: v_add3_u32 v5, v5, v15, 0x7fff
    dd 0x361e06ff, 0xffff0000    ; 02448: v_and_b32_e32 v15, 0xffff0000, v3
    dd 0xd6550009, 0x03fe2509, 0x00007fff    ; 02450: v_add3_u32 v9, v9, v18, 0x7fff
    dd 0xd6550006, 0x03fe2106, 0x00007fff    ; 0245c: v_add3_u32 v6, v6, v16, 0x7fff
    dd 0x7c9a04ff, 0x00008000    ; 02468: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32080890    ; 02470: v_lshrrev_b32_e32 v4, 16, v4
    dd 0xd6100010, 0x02052108    ; 02474: v_bfe_u32 v16, v8, 16, 1
    dd 0xbe8900ff, 0xffff0000    ; 0247c: s_mov_b32 s9, 0xffff0000
    dd 0xcf552090, 0x00060009, 0x11400506    ; 02484: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v17, s9, v5 bitop3:0x40
    dd 0x02040480    ; 02490: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 02494: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xd6550008, 0x03fe2108, 0x00007fff    ; 0249c: v_add3_u32 v8, v8, v16, 0x7fff
    dd 0x98098081    ; 024a8: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 024ac: s_cmp_lg_u32 s9, 1
    dd 0x02061e80    ; 024b0: v_cndmask_b32_e32 v3, 0, v15, vcc_lo
    dd 0x7c9a08ff, 0x00008000    ; 024b4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v4
    dd 0xd610000f, 0x02052107    ; 024bc: v_bfe_u32 v15, v7, 16, 1
    dd 0x02080880    ; 024c4: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 024c8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xd6550007, 0x03fe1f07, 0x00007fff    ; 024d0: v_add3_u32 v7, v7, v15, 0x7fff
    dd 0xbe8900ff, 0xffff0000    ; 024dc: s_mov_b32 s9, 0xffff0000
    dd 0xcf252080, 0x6a110009, 0x0f400705    ; 024e4: v_dual_cndmask_b32 v5, 0, v17, vcc_lo :: v_dual_bitop2_b32 v15, s9, v7 bitop3:0x40
    dd 0x7c9a0cff, 0x00008000    ; 024f0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xcf552090, 0x00080104, 0x11540508    ; 024f8: v_dual_lshrrev_b32 v8, 16, v8 :: v_dual_bitop2_b32 v17, v4, v5 bitop3:0x54
    dd 0x7e083b94    ; 02504: v_mov_b64_e32 v[4:5], v[148:149]
    dd 0x020c0c80    ; 02508: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 0250c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xbe8900ff, 0xffff0000    ; 02514: s_mov_b32 s9, 0xffff0000
    dd 0xcf252080, 0x6a0f0009, 0x10400907    ; 0251c: v_dual_cndmask_b32 v7, 0, v15, vcc_lo :: v_dual_bitop2_b32 v16, s9, v9 bitop3:0x40
    dd 0x7c9a10ff, 0x00008000    ; 02528: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xcf252080, 0x6a080106, 0x12540708    ; 02530: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v18, v6, v7 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 0253c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x7e0c3b96    ; 02544: v_mov_b64_e32 v[6:7], v[150:151]
    dd 0xcf252080, 0x6a100102, 0x10540309    ; 02548: v_dual_cndmask_b32 v9, 0, v16, vcc_lo :: v_dual_bitop2_b32 v16, v2, v3 bitop3:0x54
    dd 0x7e043b92    ; 02554: v_mov_b64_e32 v[2:3], v[146:147]
    dd 0x38261308    ; 02558: v_or_b32_e32 v19, v8, v9
    dd 0x7e103b98    ; 0255c: v_mov_b64_e32 v[8:9], v[152:153]
    dd 0xdb7c2240, 0x0000100d    ; 02560: ds_store_b128 v13, v[16:19] offset:8768
    dd 0xbfa20015    ; 02568: s_cbranch_scc1 21
    dd 0xca220080, 0x03021882    ; 0256c: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v12
    dd 0x500c050a    ; 02574: v_add_nc_u64_e32 v[6:7], v[10:11], v[2:3]
    dd 0xbf850001    ; 02578: s_clause 0x1
    dd 0xee05c07c, 0x00000002, 0x0000d006    ; 0257c: global_load_b128 v[2:5], v[6:7], off offset:208
    dd 0xee05c07c, 0x00000010, 0x0000c006    ; 02588: global_load_b128 v[16:19], v[6:7], off offset:192
    dd 0xbfc00001    ; 02594: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 02598: s_wait_xcnt 0x0
    dd 0xcc294006, 0x1a020596    ; 0259c: v_pk_add_f32 v[6:7], v[150:151], v[2:3]
    dd 0xcc294008, 0x1a020998    ; 025a4: v_pk_add_f32 v[8:9], v[152:153], v[4:5]
    dd 0xbfc00000    ; 025ac: s_wait_loadcnt 0x0
    dd 0xcc294004, 0x1a022594    ; 025b0: v_pk_add_f32 v[4:5], v[148:149], v[18:19]
    dd 0xcc294002, 0x1a022192    ; 025b8: v_pk_add_f32 v[2:3], v[146:147], v[16:17]
    dd 0xd610000a, 0x02052102    ; 025c0: v_bfe_u32 v10, v2, 16, 1
    dd 0xd610000b, 0x02052103    ; 025c8: v_bfe_u32 v11, v3, 16, 1
    dd 0xd610000f, 0x02052104    ; 025d0: v_bfe_u32 v15, v4, 16, 1
    dd 0xd6100010, 0x02052109    ; 025d8: v_bfe_u32 v16, v9, 16, 1
    dd 0xd6550002, 0x03fe1502, 0x00007fff    ; 025e0: v_add3_u32 v2, v2, v10, 0x7fff
    dd 0xd610000a, 0x02052105    ; 025ec: v_bfe_u32 v10, v5, 16, 1
    dd 0xd6550003, 0x03fe1703, 0x00007fff    ; 025f4: v_add3_u32 v3, v3, v11, 0x7fff
    dd 0xd6550004, 0x03fe1f04, 0x00007fff    ; 02600: v_add3_u32 v4, v4, v15, 0x7fff
    dd 0xd610000b, 0x02052106    ; 0260c: v_bfe_u32 v11, v6, 16, 1
    dd 0x32040490    ; 02614: v_lshrrev_b32_e32 v2, 16, v2
    dd 0xd6550005, 0x03fe1505, 0x00007fff    ; 02618: v_add3_u32 v5, v5, v10, 0x7fff
    dd 0x361406ff, 0xffff0000    ; 02624: v_and_b32_e32 v10, 0xffff0000, v3
    dd 0xd6550009, 0x03fe2109, 0x00007fff    ; 0262c: v_add3_u32 v9, v9, v16, 0x7fff
    dd 0xd6550006, 0x03fe1706, 0x00007fff    ; 02638: v_add3_u32 v6, v6, v11, 0x7fff
    dd 0x7c9a04ff, 0x00008000    ; 02644: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32080890    ; 0264c: v_lshrrev_b32_e32 v4, 16, v4
    dd 0xd610000b, 0x02052108    ; 02650: v_bfe_u32 v11, v8, 16, 1
    dd 0xbe8900ff, 0xffff0000    ; 02658: s_mov_b32 s9, 0xffff0000
    dd 0xcf552090, 0x00060009, 0x0f400506    ; 02660: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v15, s9, v5 bitop3:0x40
    dd 0x02040480    ; 0266c: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 02670: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xd6550008, 0x03fe1708, 0x00007fff    ; 02678: v_add3_u32 v8, v8, v11, 0x7fff
    dd 0x02061480    ; 02684: v_cndmask_b32_e32 v3, 0, v10, vcc_lo
    dd 0x7c9a08ff, 0x00008000    ; 02688: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v4
    dd 0xd610000a, 0x02052107    ; 02690: v_bfe_u32 v10, v7, 16, 1
    dd 0x32101090    ; 02698: v_lshrrev_b32_e32 v8, 16, v8
    dd 0x02080880    ; 0269c: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 026a0: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xd6550007, 0x03fe1507, 0x00007fff    ; 026a8: v_add3_u32 v7, v7, v10, 0x7fff
    dd 0x38040702    ; 026b4: v_or_b32_e32 v2, v2, v3
    dd 0x020a1e80    ; 026b8: v_cndmask_b32_e32 v5, 0, v15, vcc_lo
    dd 0x7c9a0cff, 0x00008000    ; 026bc: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x36140eff, 0xffff0000    ; 026c4: v_and_b32_e32 v10, 0xffff0000, v7
    dd 0xcf252080, 0x6a060104, 0x03540506    ; 026cc: v_dual_cndmask_b32 v6, 0, v6, vcc_lo :: v_dual_bitop2_b32 v3, v4, v5 bitop3:0x54
    dd 0x7c820eff, 0x8000ffff    ; 026d8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xbe8900ff, 0xffff0000    ; 026e0: s_mov_b32 s9, 0xffff0000
    dd 0xcf252080, 0x6a0a0009, 0x0b400907    ; 026e8: v_dual_cndmask_b32 v7, 0, v10, vcc_lo :: v_dual_bitop2_b32 v11, s9, v9 bitop3:0x40
    dd 0x7c9a10ff, 0x00008000    ; 026f4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xcf252080, 0x6a080106, 0x04540708    ; 026fc: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v4, v6, v7 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 02708: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x02121680    ; 02710: v_cndmask_b32_e32 v9, 0, v11, vcc_lo
    dd 0x380a1308    ; 02714: v_or_b32_e32 v5, v8, v9
    dd 0xdb7c2260, 0x0000020d    ; 02718: ds_store_b128 v13, v[2:5] offset:8800
    dd 0x8c7e017e    ; 02720: s_or_b32 exec_lo, exec_lo, s1
    dd 0xd6580002, 0x02c045f7    ; 02724: v_or3_b32 v2, v247, s34, 48
    dd 0x7c98040e    ; 0272c: v_cmp_gt_u32_e32 vcc_lo, s14, v2
    dd 0x8c096a06    ; 02730: s_or_b32 s9, s6, vcc_lo
    dd 0xbe812009    ; 02734: s_and_saveexec_b32 s1, s9
    dd 0xbfa501d9    ; 02738: s_cbranch_execz 473
    dd 0xd6fa0002, 0x02002302    ; 0273c: v_mad_nc_u64_u32 v[2:3], v2, s17, 0
    dd 0x30141882    ; 02744: v_lshlrev_b32_e32 v10, 2, v12
    dd 0x7e083b8c    ; 02748: v_mov_b64_e32 v[4:5], v[140:141]
    dd 0x7e0c3b8e    ; 0274c: v_mov_b64_e32 v[6:7], v[142:143]
    dd 0x7e103b90    ; 02750: v_mov_b64_e32 v[8:9], v[144:145]
    dd 0x8b097e07    ; 02754: s_and_b32 s9, s7, exec_lo
    dd 0x98098081    ; 02758: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 0275c: s_cmp_lg_u32 s9, 1
    dd 0xd652000c, 0x00090502    ; 02760: v_lshl_add_u64 v[12:13], v[2:3], 2, s[2:3]
    dd 0x7e043b8a    ; 02768: v_mov_b64_e32 v[2:3], v[138:139]
    dd 0xbfa20014    ; 0276c: s_cbranch_scc1 20
    dd 0x7e160280    ; 02770: v_mov_b32_e32 v11, 0
    dd 0x500c150c    ; 02774: v_add_nc_u64_e32 v[6:7], v[12:13], v[10:11]
    dd 0xbf850001    ; 02778: s_clause 0x1
    dd 0xee05c07c, 0x00000002, 0x00001006    ; 0277c: global_load_b128 v[2:5], v[6:7], off offset:16
    dd 0xee05c07c, 0x00000010, 0x00000006    ; 02788: global_load_b128 v[16:19], v[6:7], off
    dd 0xbfc00001    ; 02794: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 02798: s_wait_xcnt 0x0
    dd 0xcc294006, 0x1a02058e    ; 0279c: v_pk_add_f32 v[6:7], v[142:143], v[2:3]
    dd 0xcc294008, 0x1a020990    ; 027a4: v_pk_add_f32 v[8:9], v[144:145], v[4:5]
    dd 0xbfc00000    ; 027ac: s_wait_loadcnt 0x0
    dd 0xcc294004, 0x1a02258c    ; 027b0: v_pk_add_f32 v[4:5], v[140:141], v[18:19]
    dd 0xcc294002, 0x1a02218a    ; 027b8: v_pk_add_f32 v[2:3], v[138:139], v[16:17]
    dd 0xd610000b, 0x02052102    ; 027c0: v_bfe_u32 v11, v2, 16, 1
    dd 0xd610000f, 0x02052103    ; 027c8: v_bfe_u32 v15, v3, 16, 1
    dd 0xd6100010, 0x02052104    ; 027d0: v_bfe_u32 v16, v4, 16, 1
    dd 0xd6100011, 0x02052109    ; 027d8: v_bfe_u32 v17, v9, 16, 1
    dd 0xd60b000e, 0x0439fff7, 0x00000110    ; 027e0: v_mad_u32_u24 v14, v247, 0x110, v14
    dd 0xd6550002, 0x03fe1702, 0x00007fff    ; 027ec: v_add3_u32 v2, v2, v11, 0x7fff
    dd 0xd610000b, 0x02052105    ; 027f8: v_bfe_u32 v11, v5, 16, 1
    dd 0xd6550003, 0x03fe1f03, 0x00007fff    ; 02800: v_add3_u32 v3, v3, v15, 0x7fff
    dd 0xd6550004, 0x03fe2104, 0x00007fff    ; 0280c: v_add3_u32 v4, v4, v16, 0x7fff
    dd 0xd610000f, 0x02052106    ; 02818: v_bfe_u32 v15, v6, 16, 1
    dd 0x32040490    ; 02820: v_lshrrev_b32_e32 v2, 16, v2
    dd 0xd6550005, 0x03fe1705, 0x00007fff    ; 02824: v_add3_u32 v5, v5, v11, 0x7fff
    dd 0x361606ff, 0xffff0000    ; 02830: v_and_b32_e32 v11, 0xffff0000, v3
    dd 0xd6550009, 0x03fe2309, 0x00007fff    ; 02838: v_add3_u32 v9, v9, v17, 0x7fff
    dd 0xd6550006, 0x03fe1f06, 0x00007fff    ; 02844: v_add3_u32 v6, v6, v15, 0x7fff
    dd 0x7c9a04ff, 0x00008000    ; 02850: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32080890    ; 02858: v_lshrrev_b32_e32 v4, 16, v4
    dd 0xd610000f, 0x02052108    ; 0285c: v_bfe_u32 v15, v8, 16, 1
    dd 0xbe8200ff, 0xffff0000    ; 02864: s_mov_b32 s2, 0xffff0000
    dd 0xcf552090, 0x00060002, 0x10400506    ; 0286c: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v16, s2, v5 bitop3:0x40
    dd 0x02040480    ; 02878: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 0287c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xd6550008, 0x03fe1f08, 0x00007fff    ; 02884: v_add3_u32 v8, v8, v15, 0x7fff
    dd 0x8b027e07    ; 02890: s_and_b32 s2, s7, exec_lo
    dd 0x98028081    ; 02894: s_cselect_b32 s2, 1, 0
    dd 0x02061680    ; 02898: v_cndmask_b32_e32 v3, 0, v11, vcc_lo
    dd 0x7c9a08ff, 0x00008000    ; 0289c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v4
    dd 0xd610000b, 0x02052107    ; 028a4: v_bfe_u32 v11, v7, 16, 1
    dd 0xbf078102    ; 028ac: s_cmp_lg_u32 s2, 1
    dd 0x02080880    ; 028b0: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 028b4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xd6550007, 0x03fe1707, 0x00007fff    ; 028bc: v_add3_u32 v7, v7, v11, 0x7fff
    dd 0xbe8200ff, 0xffff0000    ; 028c8: s_mov_b32 s2, 0xffff0000
    dd 0xcf252080, 0x6a100002, 0x0b400705    ; 028d0: v_dual_cndmask_b32 v5, 0, v16, vcc_lo :: v_dual_bitop2_b32 v11, s2, v7 bitop3:0x40
    dd 0x7c9a0cff, 0x00008000    ; 028dc: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xcf552090, 0x00080102, 0x10540308    ; 028e4: v_dual_lshrrev_b32 v8, 16, v8 :: v_dual_bitop2_b32 v16, v2, v3 bitop3:0x54
    dd 0x38220b04    ; 028f0: v_or_b32_e32 v17, v4, v5
    dd 0x7e043b82    ; 028f4: v_mov_b64_e32 v[2:3], v[130:131]
    dd 0x020c0c80    ; 028f8: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 028fc: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x361e12ff, 0xffff0000    ; 02904: v_and_b32_e32 v15, 0xffff0000, v9
    dd 0x7e083b84    ; 0290c: v_mov_b64_e32 v[4:5], v[132:133]
    dd 0x020e1680    ; 02910: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 02914: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xcf252080, 0x6a080106, 0x12540708    ; 0291c: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v18, v6, v7 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 02928: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x7e0c3b86    ; 02930: v_mov_b64_e32 v[6:7], v[134:135]
    dd 0x02121e80    ; 02934: v_cndmask_b32_e32 v9, 0, v15, vcc_lo
    dd 0x38261308    ; 02938: v_or_b32_e32 v19, v8, v9
    dd 0x7e103b88    ; 0293c: v_mov_b64_e32 v[8:9], v[136:137]
    dd 0xdb7c3300, 0x0000100e    ; 02940: ds_store_b128 v14, v[16:19] offset:13056
    dd 0xbfa20014    ; 02948: s_cbranch_scc1 20
    dd 0x7e160280    ; 0294c: v_mov_b32_e32 v11, 0
    dd 0x500c150c    ; 02950: v_add_nc_u64_e32 v[6:7], v[12:13], v[10:11]
    dd 0xbf850001    ; 02954: s_clause 0x1
    dd 0xee05c07c, 0x00000002, 0x00005006    ; 02958: global_load_b128 v[2:5], v[6:7], off offset:80
    dd 0xee05c07c, 0x00000010, 0x00004006    ; 02964: global_load_b128 v[16:19], v[6:7], off offset:64
    dd 0xbfc00001    ; 02970: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 02974: s_wait_xcnt 0x0
    dd 0xcc294006, 0x1a020586    ; 02978: v_pk_add_f32 v[6:7], v[134:135], v[2:3]
    dd 0xcc294008, 0x1a020988    ; 02980: v_pk_add_f32 v[8:9], v[136:137], v[4:5]
    dd 0xbfc00000    ; 02988: s_wait_loadcnt 0x0
    dd 0xcc294004, 0x1a022584    ; 0298c: v_pk_add_f32 v[4:5], v[132:133], v[18:19]
    dd 0xcc294002, 0x1a022182    ; 02994: v_pk_add_f32 v[2:3], v[130:131], v[16:17]
    dd 0xd610000b, 0x02052102    ; 0299c: v_bfe_u32 v11, v2, 16, 1
    dd 0xd610000f, 0x02052103    ; 029a4: v_bfe_u32 v15, v3, 16, 1
    dd 0xd6100010, 0x02052104    ; 029ac: v_bfe_u32 v16, v4, 16, 1
    dd 0xd6100011, 0x02052109    ; 029b4: v_bfe_u32 v17, v9, 16, 1
    dd 0x8b027e07    ; 029bc: s_and_b32 s2, s7, exec_lo
    dd 0xd6550002, 0x03fe1702, 0x00007fff    ; 029c0: v_add3_u32 v2, v2, v11, 0x7fff
    dd 0xd610000b, 0x02052105    ; 029cc: v_bfe_u32 v11, v5, 16, 1
    dd 0xd6550003, 0x03fe1f03, 0x00007fff    ; 029d4: v_add3_u32 v3, v3, v15, 0x7fff
    dd 0xd6550004, 0x03fe2104, 0x00007fff    ; 029e0: v_add3_u32 v4, v4, v16, 0x7fff
    dd 0xd610000f, 0x02052106    ; 029ec: v_bfe_u32 v15, v6, 16, 1
    dd 0x32040490    ; 029f4: v_lshrrev_b32_e32 v2, 16, v2
    dd 0xd6550005, 0x03fe1705, 0x00007fff    ; 029f8: v_add3_u32 v5, v5, v11, 0x7fff
    dd 0x361606ff, 0xffff0000    ; 02a04: v_and_b32_e32 v11, 0xffff0000, v3
    dd 0xd6550009, 0x03fe2309, 0x00007fff    ; 02a0c: v_add3_u32 v9, v9, v17, 0x7fff
    dd 0xd6550006, 0x03fe1f06, 0x00007fff    ; 02a18: v_add3_u32 v6, v6, v15, 0x7fff
    dd 0x7c9a04ff, 0x00008000    ; 02a24: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32080890    ; 02a2c: v_lshrrev_b32_e32 v4, 16, v4
    dd 0xd610000f, 0x02052108    ; 02a30: v_bfe_u32 v15, v8, 16, 1
    dd 0xbe8200ff, 0xffff0000    ; 02a38: s_mov_b32 s2, 0xffff0000
    dd 0xcf552090, 0x00060002, 0x10400506    ; 02a40: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v16, s2, v5 bitop3:0x40
    dd 0x02040480    ; 02a4c: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 02a50: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xd6550008, 0x03fe1f08, 0x00007fff    ; 02a58: v_add3_u32 v8, v8, v15, 0x7fff
    dd 0x98028081    ; 02a64: s_cselect_b32 s2, 1, 0
    dd 0xbf078102    ; 02a68: s_cmp_lg_u32 s2, 1
    dd 0x02061680    ; 02a6c: v_cndmask_b32_e32 v3, 0, v11, vcc_lo
    dd 0x7c9a08ff, 0x00008000    ; 02a70: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v4
    dd 0xd610000b, 0x02052107    ; 02a78: v_bfe_u32 v11, v7, 16, 1
    dd 0x02080880    ; 02a80: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 02a84: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xd6550007, 0x03fe1707, 0x00007fff    ; 02a8c: v_add3_u32 v7, v7, v11, 0x7fff
    dd 0xbe8200ff, 0xffff0000    ; 02a98: s_mov_b32 s2, 0xffff0000
    dd 0xcf252080, 0x6a100002, 0x0b400705    ; 02aa0: v_dual_cndmask_b32 v5, 0, v16, vcc_lo :: v_dual_bitop2_b32 v11, s2, v7 bitop3:0x40
    dd 0x7c9a0cff, 0x00008000    ; 02aac: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xcf552090, 0x00080102, 0x10540308    ; 02ab4: v_dual_lshrrev_b32 v8, 16, v8 :: v_dual_bitop2_b32 v16, v2, v3 bitop3:0x54
    dd 0x38220b04    ; 02ac0: v_or_b32_e32 v17, v4, v5
    dd 0x7e043b7a    ; 02ac4: v_mov_b64_e32 v[2:3], v[122:123]
    dd 0x020c0c80    ; 02ac8: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 02acc: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x361e12ff, 0xffff0000    ; 02ad4: v_and_b32_e32 v15, 0xffff0000, v9
    dd 0x7e083b7c    ; 02adc: v_mov_b64_e32 v[4:5], v[124:125]
    dd 0x020e1680    ; 02ae0: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 02ae4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xcf252080, 0x6a080106, 0x12540708    ; 02aec: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v18, v6, v7 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 02af8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x7e0c3b7e    ; 02b00: v_mov_b64_e32 v[6:7], v[126:127]
    dd 0x02121e80    ; 02b04: v_cndmask_b32_e32 v9, 0, v15, vcc_lo
    dd 0x38261308    ; 02b08: v_or_b32_e32 v19, v8, v9
    dd 0x7e103b80    ; 02b0c: v_mov_b64_e32 v[8:9], v[128:129]
    dd 0xdb7c3320, 0x0000100e    ; 02b10: ds_store_b128 v14, v[16:19] offset:13088
    dd 0xbfa20014    ; 02b18: s_cbranch_scc1 20
    dd 0x7e160280    ; 02b1c: v_mov_b32_e32 v11, 0
    dd 0x500c150c    ; 02b20: v_add_nc_u64_e32 v[6:7], v[12:13], v[10:11]
    dd 0xbf850001    ; 02b24: s_clause 0x1
    dd 0xee05c07c, 0x00000002, 0x00009006    ; 02b28: global_load_b128 v[2:5], v[6:7], off offset:144
    dd 0xee05c07c, 0x00000010, 0x00008006    ; 02b34: global_load_b128 v[16:19], v[6:7], off offset:128
    dd 0xbfc00001    ; 02b40: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 02b44: s_wait_xcnt 0x0
    dd 0xcc294006, 0x1a02057e    ; 02b48: v_pk_add_f32 v[6:7], v[126:127], v[2:3]
    dd 0xcc294008, 0x1a020980    ; 02b50: v_pk_add_f32 v[8:9], v[128:129], v[4:5]
    dd 0xbfc00000    ; 02b58: s_wait_loadcnt 0x0
    dd 0xcc294004, 0x1a02257c    ; 02b5c: v_pk_add_f32 v[4:5], v[124:125], v[18:19]
    dd 0xcc294002, 0x1a02217a    ; 02b64: v_pk_add_f32 v[2:3], v[122:123], v[16:17]
    dd 0xd610000b, 0x02052102    ; 02b6c: v_bfe_u32 v11, v2, 16, 1
    dd 0xd610000f, 0x02052103    ; 02b74: v_bfe_u32 v15, v3, 16, 1
    dd 0xd6100010, 0x02052104    ; 02b7c: v_bfe_u32 v16, v4, 16, 1
    dd 0xd6100011, 0x02052109    ; 02b84: v_bfe_u32 v17, v9, 16, 1
    dd 0x8b027e07    ; 02b8c: s_and_b32 s2, s7, exec_lo
    dd 0xd6550002, 0x03fe1702, 0x00007fff    ; 02b90: v_add3_u32 v2, v2, v11, 0x7fff
    dd 0xd610000b, 0x02052105    ; 02b9c: v_bfe_u32 v11, v5, 16, 1
    dd 0xd6550003, 0x03fe1f03, 0x00007fff    ; 02ba4: v_add3_u32 v3, v3, v15, 0x7fff
    dd 0xd6550004, 0x03fe2104, 0x00007fff    ; 02bb0: v_add3_u32 v4, v4, v16, 0x7fff
    dd 0xd610000f, 0x02052106    ; 02bbc: v_bfe_u32 v15, v6, 16, 1
    dd 0x32040490    ; 02bc4: v_lshrrev_b32_e32 v2, 16, v2
    dd 0xd6550005, 0x03fe1705, 0x00007fff    ; 02bc8: v_add3_u32 v5, v5, v11, 0x7fff
    dd 0x361606ff, 0xffff0000    ; 02bd4: v_and_b32_e32 v11, 0xffff0000, v3
    dd 0xd6550009, 0x03fe2309, 0x00007fff    ; 02bdc: v_add3_u32 v9, v9, v17, 0x7fff
    dd 0xd6550006, 0x03fe1f06, 0x00007fff    ; 02be8: v_add3_u32 v6, v6, v15, 0x7fff
    dd 0x7c9a04ff, 0x00008000    ; 02bf4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32080890    ; 02bfc: v_lshrrev_b32_e32 v4, 16, v4
    dd 0xd610000f, 0x02052108    ; 02c00: v_bfe_u32 v15, v8, 16, 1
    dd 0xbe8200ff, 0xffff0000    ; 02c08: s_mov_b32 s2, 0xffff0000
    dd 0xcf552090, 0x00060002, 0x10400506    ; 02c10: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v16, s2, v5 bitop3:0x40
    dd 0x02040480    ; 02c1c: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 02c20: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xd6550008, 0x03fe1f08, 0x00007fff    ; 02c28: v_add3_u32 v8, v8, v15, 0x7fff
    dd 0x98028081    ; 02c34: s_cselect_b32 s2, 1, 0
    dd 0xbf078102    ; 02c38: s_cmp_lg_u32 s2, 1
    dd 0x02061680    ; 02c3c: v_cndmask_b32_e32 v3, 0, v11, vcc_lo
    dd 0x7c9a08ff, 0x00008000    ; 02c40: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v4
    dd 0xd610000b, 0x02052107    ; 02c48: v_bfe_u32 v11, v7, 16, 1
    dd 0x02080880    ; 02c50: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 02c54: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xd6550007, 0x03fe1707, 0x00007fff    ; 02c5c: v_add3_u32 v7, v7, v11, 0x7fff
    dd 0xbe8200ff, 0xffff0000    ; 02c68: s_mov_b32 s2, 0xffff0000
    dd 0xcf252080, 0x6a100002, 0x0b400705    ; 02c70: v_dual_cndmask_b32 v5, 0, v16, vcc_lo :: v_dual_bitop2_b32 v11, s2, v7 bitop3:0x40
    dd 0x7c9a0cff, 0x00008000    ; 02c7c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xcf552090, 0x00080102, 0x10540308    ; 02c84: v_dual_lshrrev_b32 v8, 16, v8 :: v_dual_bitop2_b32 v16, v2, v3 bitop3:0x54
    dd 0x38220b04    ; 02c90: v_or_b32_e32 v17, v4, v5
    dd 0x7e043b72    ; 02c94: v_mov_b64_e32 v[2:3], v[114:115]
    dd 0x020c0c80    ; 02c98: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 02c9c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x361e12ff, 0xffff0000    ; 02ca4: v_and_b32_e32 v15, 0xffff0000, v9
    dd 0x7e083b74    ; 02cac: v_mov_b64_e32 v[4:5], v[116:117]
    dd 0x020e1680    ; 02cb0: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 02cb4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xcf252080, 0x6a080106, 0x12540708    ; 02cbc: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v18, v6, v7 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 02cc8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x7e0c3b76    ; 02cd0: v_mov_b64_e32 v[6:7], v[118:119]
    dd 0x02121e80    ; 02cd4: v_cndmask_b32_e32 v9, 0, v15, vcc_lo
    dd 0x38261308    ; 02cd8: v_or_b32_e32 v19, v8, v9
    dd 0x7e103b78    ; 02cdc: v_mov_b64_e32 v[8:9], v[120:121]
    dd 0xdb7c3340, 0x0000100e    ; 02ce0: ds_store_b128 v14, v[16:19] offset:13120
    dd 0xbfa20014    ; 02ce8: s_cbranch_scc1 20
    dd 0x7e160280    ; 02cec: v_mov_b32_e32 v11, 0
    dd 0x500c150c    ; 02cf0: v_add_nc_u64_e32 v[6:7], v[12:13], v[10:11]
    dd 0xbf850001    ; 02cf4: s_clause 0x1
    dd 0xee05c07c, 0x00000002, 0x0000d006    ; 02cf8: global_load_b128 v[2:5], v[6:7], off offset:208
    dd 0xee05c07c, 0x0000000a, 0x0000c006    ; 02d04: global_load_b128 v[10:13], v[6:7], off offset:192
    dd 0xbfc00001    ; 02d10: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 02d14: s_wait_xcnt 0x0
    dd 0xcc294006, 0x1a020576    ; 02d18: v_pk_add_f32 v[6:7], v[118:119], v[2:3]
    dd 0xcc294008, 0x1a020978    ; 02d20: v_pk_add_f32 v[8:9], v[120:121], v[4:5]
    dd 0xbfc00000    ; 02d28: s_wait_loadcnt 0x0
    dd 0xcc294004, 0x1a021974    ; 02d2c: v_pk_add_f32 v[4:5], v[116:117], v[12:13]
    dd 0xcc294002, 0x1a021572    ; 02d34: v_pk_add_f32 v[2:3], v[114:115], v[10:11]
    dd 0xd610000a, 0x02052102    ; 02d3c: v_bfe_u32 v10, v2, 16, 1
    dd 0xd610000b, 0x02052103    ; 02d44: v_bfe_u32 v11, v3, 16, 1
    dd 0xd610000c, 0x02052104    ; 02d4c: v_bfe_u32 v12, v4, 16, 1
    dd 0xd610000d, 0x02052109    ; 02d54: v_bfe_u32 v13, v9, 16, 1
    dd 0xd6550002, 0x03fe1502, 0x00007fff    ; 02d5c: v_add3_u32 v2, v2, v10, 0x7fff
    dd 0xd610000a, 0x02052105    ; 02d68: v_bfe_u32 v10, v5, 16, 1
    dd 0xd6550003, 0x03fe1703, 0x00007fff    ; 02d70: v_add3_u32 v3, v3, v11, 0x7fff
    dd 0xd6550004, 0x03fe1904, 0x00007fff    ; 02d7c: v_add3_u32 v4, v4, v12, 0x7fff
    dd 0xd610000b, 0x02052106    ; 02d88: v_bfe_u32 v11, v6, 16, 1
    dd 0x32040490    ; 02d90: v_lshrrev_b32_e32 v2, 16, v2
    dd 0xd6550005, 0x03fe1505, 0x00007fff    ; 02d94: v_add3_u32 v5, v5, v10, 0x7fff
    dd 0x361406ff, 0xffff0000    ; 02da0: v_and_b32_e32 v10, 0xffff0000, v3
    dd 0xd6550009, 0x03fe1b09, 0x00007fff    ; 02da8: v_add3_u32 v9, v9, v13, 0x7fff
    dd 0xd6550006, 0x03fe1706, 0x00007fff    ; 02db4: v_add3_u32 v6, v6, v11, 0x7fff
    dd 0x7c9a04ff, 0x00008000    ; 02dc0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32080890    ; 02dc8: v_lshrrev_b32_e32 v4, 16, v4
    dd 0xd610000b, 0x02052108    ; 02dcc: v_bfe_u32 v11, v8, 16, 1
    dd 0xbe8200ff, 0xffff0000    ; 02dd4: s_mov_b32 s2, 0xffff0000
    dd 0xcf552090, 0x00060002, 0x0c400506    ; 02ddc: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v12, s2, v5 bitop3:0x40
    dd 0x02040480    ; 02de8: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 02dec: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xd6550008, 0x03fe1708, 0x00007fff    ; 02df4: v_add3_u32 v8, v8, v11, 0x7fff
    dd 0x02061480    ; 02e00: v_cndmask_b32_e32 v3, 0, v10, vcc_lo
    dd 0x7c9a08ff, 0x00008000    ; 02e04: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v4
    dd 0xd610000a, 0x02052107    ; 02e0c: v_bfe_u32 v10, v7, 16, 1
    dd 0x02080880    ; 02e14: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 02e18: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xd6550007, 0x03fe1507, 0x00007fff    ; 02e20: v_add3_u32 v7, v7, v10, 0x7fff
    dd 0xcf252080, 0x6a0c0102, 0x02540305    ; 02e2c: v_dual_cndmask_b32 v5, 0, v12, vcc_lo :: v_dual_bitop2_b32 v2, v2, v3 bitop3:0x54
    dd 0x36140eff, 0xffff0000    ; 02e38: v_and_b32_e32 v10, 0xffff0000, v7
    dd 0x7c9a0cff, 0x00008000    ; 02e40: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xcf552090, 0x00080104, 0x03540508    ; 02e48: v_dual_lshrrev_b32 v8, 16, v8 :: v_dual_bitop2_b32 v3, v4, v5 bitop3:0x54
    dd 0x020c0c80    ; 02e54: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 02e58: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xbe8200ff, 0xffff0000    ; 02e60: s_mov_b32 s2, 0xffff0000
    dd 0xcf252080, 0x6a0a0002, 0x0b400907    ; 02e68: v_dual_cndmask_b32 v7, 0, v10, vcc_lo :: v_dual_bitop2_b32 v11, s2, v9 bitop3:0x40
    dd 0x7c9a10ff, 0x00008000    ; 02e74: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xcf252080, 0x6a080106, 0x04540708    ; 02e7c: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v4, v6, v7 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 02e88: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x02121680    ; 02e90: v_cndmask_b32_e32 v9, 0, v11, vcc_lo
    dd 0x380a1308    ; 02e94: v_or_b32_e32 v5, v8, v9
    dd 0xdb7c3360, 0x0000020e    ; 02e98: ds_store_b128 v14, v[2:5] offset:13152
    dd 0x8c7e017e    ; 02ea0: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe830080    ; 02ea4: s_mov_b32 s3, 0
    dd 0xbe82000f    ; 02ea8: s_mov_b32 s2, s15
    dd 0xca220080, 0x0303e683    ; 02eac: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 3, v243
    dd 0xaa8a0232    ; 02eb4: s_mul_u64 s[10:11], s[50:51], s[2:3]
    dd 0xbeaf0003    ; 02eb8: s_mov_b32 s47, s3
    dd 0xbfc60000    ; 02ebc: s_wait_dscnt 0x0
    dd 0xa98a2e0a    ; 02ec0: s_add_nc_u64 s[10:11], s[10:11], s[46:47]
    dd 0xbe804ec1    ; 02ec4: s_barrier_signal -1
    dd 0x5004040a    ; 02ec8: v_add_nc_u64_e32 v[2:3], s[10:11], v[2:3]
    dd 0xbe82003f    ; 02ecc: s_mov_b32 s2, s63
    dd 0xcf551084, 0x00000084, 0x1100f310    ; 02ed0: v_dual_lshrrev_b32 v16, 4, v0 :: v_dual_lshlrev_b32 v17, 4, v243
    dd 0x84828102    ; 02edc: s_lshl_b64 s[2:3], s[2:3], 1
    dd 0xbf02803e    ; 02ee0: s_cmp_gt_i32 s62, 0
    dd 0x3e040481    ; 02ee4: v_lshlrev_b64_e32 v[2:3], 1, v[2:3]
    dd 0x980a80c1    ; 02ee8: s_cselect_b32 s10, -1, 0
    dd 0xbf02813e    ; 02eec: s_cmp_gt_i32 s62, 1
    dd 0xbe8b00c1    ; 02ef0: s_mov_b32 s11, -1
    dd 0x980980c1    ; 02ef4: s_cselect_b32 s9, -1, 0
    dd 0xbf02823e    ; 02ef8: s_cmp_gt_i32 s62, 2
    dd 0x50180434    ; 02efc: v_add_nc_u64_e32 v[12:13], s[52:53], v[2:3]
    dd 0x50140436    ; 02f00: v_add_nc_u64_e32 v[10:11], s[54:55], v[2:3]
    dd 0x50100438    ; 02f04: v_add_nc_u64_e32 v[8:9], s[56:57], v[2:3]
    dd 0x500c043a    ; 02f08: v_add_nc_u64_e32 v[6:7], s[58:59], v[2:3]
    dd 0x980780c1    ; 02f0c: s_cselect_b32 s7, -1, 0
    dd 0xbf02833e    ; 02f10: s_cmp_gt_i32 s62, 3
    dd 0xbf94ffff    ; 02f14: s_barrier_wait 0xffff
    dd 0x980180c1    ; 02f18: s_cselect_b32 s1, -1, 0
    dd 0x8b6a047e    ; 02f1c: s_and_b32 vcc_lo, exec_lo, s4
    dd 0xbfa302b6    ; 02f20: s_cbranch_vccz 694
    dd 0xbe8b007e    ; 02f24: s_mov_b32 s11, exec_lo
    dd 0x7d982012    ; 02f28: v_cmpx_gt_u32_e32 s18, v16
    dd 0xbfa50025    ; 02f2c: s_cbranch_execz 37
    dd 0xd60b0002, 0x0445ff10, 0x00000110    ; 02f30: v_mad_u32_u24 v2, v16, 0x110, v17
    dd 0x38242022    ; 02f3c: v_or_b32_e32 v18, s34, v16
    dd 0x8b107e0a    ; 02f40: s_and_b32 s16, s10, exec_lo
    dd 0x98108081    ; 02f44: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 02f48: s_cmp_lg_u32 s16, 1
    dd 0xdbfc0000, 0x02000002    ; 02f4c: ds_load_b128 v[2:5], v2
    dd 0xd6fa000e, 0x02022402    ; 02f54: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 02f5c: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 02f64: s_cbranch_scc1 5
    dd 0x5024190e    ; 02f68: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 02f6c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 02f70: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e09    ; 02f7c: s_and_b32 s16, s9, exec_lo
    dd 0x98108081    ; 02f80: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 02f84: s_cmp_lg_u32 s16, 1
    dd 0xbfa11f10    ; 02f88: s_cbranch_scc0 7952
    dd 0x8b107e07    ; 02f8c: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 02f90: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 02f94: s_cmp_lg_u32 s16, 1
    dd 0xbfa11f15    ; 02f98: s_cbranch_scc0 7957
    dd 0x8b107e01    ; 02f9c: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 02fa0: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 02fa4: s_cmp_lg_u32 s16, 1
    dd 0xbfa20005    ; 02fa8: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 02fac: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 02fb0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 02fb4: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 02fc0: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 02fc4: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbfc60000    ; 02fc8: s_wait_dscnt 0x0
    dd 0x38042088    ; 02fcc: v_or_b32_e32 v2, 8, v16
    dd 0xbe8b007e    ; 02fd0: s_mov_b32 s11, exec_lo
    dd 0x7d980412    ; 02fd4: v_cmpx_gt_u32_e32 s18, v2
    dd 0xbfa50025    ; 02fd8: s_cbranch_execz 37
    dd 0xd60b0003, 0x0445ff10, 0x00000110    ; 02fdc: v_mad_u32_u24 v3, v16, 0x110, v17
    dd 0x38240422    ; 02fe8: v_or_b32_e32 v18, s34, v2
    dd 0x8b107e0a    ; 02fec: s_and_b32 s16, s10, exec_lo
    dd 0x98108081    ; 02ff0: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 02ff4: s_cmp_lg_u32 s16, 1
    dd 0xdbfc0880, 0x02000003    ; 02ff8: ds_load_b128 v[2:5], v3 offset:2176
    dd 0xd6fa000e, 0x02022402    ; 03000: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 03008: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 03010: s_cbranch_scc1 5
    dd 0x5024190e    ; 03014: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 03018: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0301c: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e09    ; 03028: s_and_b32 s16, s9, exec_lo
    dd 0x98108081    ; 0302c: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03030: s_cmp_lg_u32 s16, 1
    dd 0xbfa11ef8    ; 03034: s_cbranch_scc0 7928
    dd 0x8b107e07    ; 03038: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 0303c: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03040: s_cmp_lg_u32 s16, 1
    dd 0xbfa11efd    ; 03044: s_cbranch_scc0 7933
    dd 0x8b107e01    ; 03048: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 0304c: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03050: s_cmp_lg_u32 s16, 1
    dd 0xbfa20005    ; 03054: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 03058: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 0305c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 03060: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 0306c: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 03070: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbfc60000    ; 03074: s_wait_dscnt 0x0
    dd 0x38042090    ; 03078: v_or_b32_e32 v2, 16, v16
    dd 0xbe8b007e    ; 0307c: s_mov_b32 s11, exec_lo
    dd 0x7d980412    ; 03080: v_cmpx_gt_u32_e32 s18, v2
    dd 0xbfa50025    ; 03084: s_cbranch_execz 37
    dd 0xd60b0003, 0x0445ff10, 0x00000110    ; 03088: v_mad_u32_u24 v3, v16, 0x110, v17
    dd 0x38240422    ; 03094: v_or_b32_e32 v18, s34, v2
    dd 0x8b107e0a    ; 03098: s_and_b32 s16, s10, exec_lo
    dd 0x98108081    ; 0309c: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 030a0: s_cmp_lg_u32 s16, 1
    dd 0xdbfc1100, 0x02000003    ; 030a4: ds_load_b128 v[2:5], v3 offset:4352
    dd 0xd6fa000e, 0x02022402    ; 030ac: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 030b4: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 030bc: s_cbranch_scc1 5
    dd 0x5024190e    ; 030c0: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 030c4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 030c8: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e09    ; 030d4: s_and_b32 s16, s9, exec_lo
    dd 0x98108081    ; 030d8: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 030dc: s_cmp_lg_u32 s16, 1
    dd 0xbfa11ee0    ; 030e0: s_cbranch_scc0 7904
    dd 0x8b107e07    ; 030e4: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 030e8: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 030ec: s_cmp_lg_u32 s16, 1
    dd 0xbfa11ee5    ; 030f0: s_cbranch_scc0 7909
    dd 0x8b107e01    ; 030f4: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 030f8: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 030fc: s_cmp_lg_u32 s16, 1
    dd 0xbfa20005    ; 03100: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 03104: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 03108: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 0310c: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 03118: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 0311c: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbfc60000    ; 03120: s_wait_dscnt 0x0
    dd 0x38042098    ; 03124: v_or_b32_e32 v2, 24, v16
    dd 0xbe8b007e    ; 03128: s_mov_b32 s11, exec_lo
    dd 0x7d980412    ; 0312c: v_cmpx_gt_u32_e32 s18, v2
    dd 0xbfa50025    ; 03130: s_cbranch_execz 37
    dd 0xd60b0003, 0x0445ff10, 0x00000110    ; 03134: v_mad_u32_u24 v3, v16, 0x110, v17
    dd 0x38240422    ; 03140: v_or_b32_e32 v18, s34, v2
    dd 0x8b107e0a    ; 03144: s_and_b32 s16, s10, exec_lo
    dd 0x98108081    ; 03148: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0314c: s_cmp_lg_u32 s16, 1
    dd 0xdbfc1980, 0x02000003    ; 03150: ds_load_b128 v[2:5], v3 offset:6528
    dd 0xd6fa000e, 0x02022402    ; 03158: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 03160: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 03168: s_cbranch_scc1 5
    dd 0x5024190e    ; 0316c: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 03170: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 03174: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e09    ; 03180: s_and_b32 s16, s9, exec_lo
    dd 0x98108081    ; 03184: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03188: s_cmp_lg_u32 s16, 1
    dd 0xbfa11ec8    ; 0318c: s_cbranch_scc0 7880
    dd 0x8b107e07    ; 03190: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 03194: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03198: s_cmp_lg_u32 s16, 1
    dd 0xbfa11ecd    ; 0319c: s_cbranch_scc0 7885
    dd 0x8b107e01    ; 031a0: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 031a4: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 031a8: s_cmp_lg_u32 s16, 1
    dd 0xbfa20005    ; 031ac: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 031b0: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 031b4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 031b8: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 031c4: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 031c8: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbfc60000    ; 031cc: s_wait_dscnt 0x0
    dd 0x380420a0    ; 031d0: v_or_b32_e32 v2, 32, v16
    dd 0xbe8b007e    ; 031d4: s_mov_b32 s11, exec_lo
    dd 0x7d980412    ; 031d8: v_cmpx_gt_u32_e32 s18, v2
    dd 0xbfa50025    ; 031dc: s_cbranch_execz 37
    dd 0xd60b0003, 0x0445ff10, 0x00000110    ; 031e0: v_mad_u32_u24 v3, v16, 0x110, v17
    dd 0x38240422    ; 031ec: v_or_b32_e32 v18, s34, v2
    dd 0x8b107e0a    ; 031f0: s_and_b32 s16, s10, exec_lo
    dd 0x98108081    ; 031f4: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 031f8: s_cmp_lg_u32 s16, 1
    dd 0xdbfc2200, 0x02000003    ; 031fc: ds_load_b128 v[2:5], v3 offset:8704
    dd 0xd6fa000e, 0x02022402    ; 03204: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 0320c: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 03214: s_cbranch_scc1 5
    dd 0x5024190e    ; 03218: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 0321c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 03220: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e09    ; 0322c: s_and_b32 s16, s9, exec_lo
    dd 0x98108081    ; 03230: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03234: s_cmp_lg_u32 s16, 1
    dd 0xbfa11eb0    ; 03238: s_cbranch_scc0 7856
    dd 0x8b107e07    ; 0323c: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 03240: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03244: s_cmp_lg_u32 s16, 1
    dd 0xbfa11eb5    ; 03248: s_cbranch_scc0 7861
    dd 0x8b107e01    ; 0324c: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 03250: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03254: s_cmp_lg_u32 s16, 1
    dd 0xbfa20005    ; 03258: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 0325c: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 03260: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 03264: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 03270: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 03274: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbfc60000    ; 03278: s_wait_dscnt 0x0
    dd 0x380420a8    ; 0327c: v_or_b32_e32 v2, 40, v16
    dd 0xbe8b007e    ; 03280: s_mov_b32 s11, exec_lo
    dd 0x7d980412    ; 03284: v_cmpx_gt_u32_e32 s18, v2
    dd 0xbfa50025    ; 03288: s_cbranch_execz 37
    dd 0xd60b0003, 0x0445ff10, 0x00000110    ; 0328c: v_mad_u32_u24 v3, v16, 0x110, v17
    dd 0x38240422    ; 03298: v_or_b32_e32 v18, s34, v2
    dd 0x8b107e0a    ; 0329c: s_and_b32 s16, s10, exec_lo
    dd 0x98108081    ; 032a0: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 032a4: s_cmp_lg_u32 s16, 1
    dd 0xdbfc2a80, 0x02000003    ; 032a8: ds_load_b128 v[2:5], v3 offset:10880
    dd 0xd6fa000e, 0x02022402    ; 032b0: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 032b8: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 032c0: s_cbranch_scc1 5
    dd 0x5024190e    ; 032c4: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 032c8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 032cc: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e09    ; 032d8: s_and_b32 s16, s9, exec_lo
    dd 0x98108081    ; 032dc: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 032e0: s_cmp_lg_u32 s16, 1
    dd 0xbfa11e98    ; 032e4: s_cbranch_scc0 7832
    dd 0x8b107e07    ; 032e8: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 032ec: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 032f0: s_cmp_lg_u32 s16, 1
    dd 0xbfa11e9d    ; 032f4: s_cbranch_scc0 7837
    dd 0x8b107e01    ; 032f8: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 032fc: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03300: s_cmp_lg_u32 s16, 1
    dd 0xbfa20005    ; 03304: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 03308: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 0330c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 03310: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 0331c: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 03320: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbfc60000    ; 03324: s_wait_dscnt 0x0
    dd 0x380420b0    ; 03328: v_or_b32_e32 v2, 48, v16
    dd 0xbe8b007e    ; 0332c: s_mov_b32 s11, exec_lo
    dd 0x7d980412    ; 03330: v_cmpx_gt_u32_e32 s18, v2
    dd 0xbfa50025    ; 03334: s_cbranch_execz 37
    dd 0xd60b0003, 0x0445ff10, 0x00000110    ; 03338: v_mad_u32_u24 v3, v16, 0x110, v17
    dd 0x38240422    ; 03344: v_or_b32_e32 v18, s34, v2
    dd 0x8b107e0a    ; 03348: s_and_b32 s16, s10, exec_lo
    dd 0x98108081    ; 0334c: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03350: s_cmp_lg_u32 s16, 1
    dd 0xdbfc3300, 0x02000003    ; 03354: ds_load_b128 v[2:5], v3 offset:13056
    dd 0xd6fa000e, 0x02022402    ; 0335c: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 03364: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 0336c: s_cbranch_scc1 5
    dd 0x5024190e    ; 03370: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 03374: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 03378: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e09    ; 03384: s_and_b32 s16, s9, exec_lo
    dd 0x98108081    ; 03388: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0338c: s_cmp_lg_u32 s16, 1
    dd 0xbfa11e80    ; 03390: s_cbranch_scc0 7808
    dd 0x8b107e07    ; 03394: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 03398: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0339c: s_cmp_lg_u32 s16, 1
    dd 0xbfa11e85    ; 033a0: s_cbranch_scc0 7813
    dd 0x8b107e01    ; 033a4: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 033a8: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 033ac: s_cmp_lg_u32 s16, 1
    dd 0xbfa20005    ; 033b0: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 033b4: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 033b8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 033bc: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 033c8: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 033cc: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbfc60000    ; 033d0: s_wait_dscnt 0x0
    dd 0x380420b8    ; 033d4: v_or_b32_e32 v2, 56, v16
    dd 0xbe8b007e    ; 033d8: s_mov_b32 s11, exec_lo
    dd 0x7d980412    ; 033dc: v_cmpx_gt_u32_e32 s18, v2
    dd 0xbfa50025    ; 033e0: s_cbranch_execz 37
    dd 0xd60b0003, 0x0445ff10, 0x00000110    ; 033e4: v_mad_u32_u24 v3, v16, 0x110, v17
    dd 0x38240422    ; 033f0: v_or_b32_e32 v18, s34, v2
    dd 0x8b107e0a    ; 033f4: s_and_b32 s16, s10, exec_lo
    dd 0x98108081    ; 033f8: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 033fc: s_cmp_lg_u32 s16, 1
    dd 0xdbfc3b80, 0x02000003    ; 03400: ds_load_b128 v[2:5], v3 offset:15232
    dd 0xd6fa000e, 0x02022402    ; 03408: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 03410: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 03418: s_cbranch_scc1 5
    dd 0x5024190e    ; 0341c: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 03420: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 03424: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e09    ; 03430: s_and_b32 s16, s9, exec_lo
    dd 0x98108081    ; 03434: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03438: s_cmp_lg_u32 s16, 1
    dd 0xbfa11e68    ; 0343c: s_cbranch_scc0 7784
    dd 0x8b107e07    ; 03440: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 03444: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03448: s_cmp_lg_u32 s16, 1
    dd 0xbfa11e6d    ; 0344c: s_cbranch_scc0 7789
    dd 0x8b107e01    ; 03450: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 03454: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03458: s_cmp_lg_u32 s16, 1
    dd 0xbfa20005    ; 0345c: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 03460: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 03464: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 03468: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 03474: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 03478: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbfc60000    ; 0347c: s_wait_dscnt 0x0
    dd 0x380420c0    ; 03480: v_or_b32_e32 v2, 64, v16
    dd 0xbe8b007e    ; 03484: s_mov_b32 s11, exec_lo
    dd 0x7d980412    ; 03488: v_cmpx_gt_u32_e32 s18, v2
    dd 0xbfa50025    ; 0348c: s_cbranch_execz 37
    dd 0xd60b0003, 0x0445ff10, 0x00000110    ; 03490: v_mad_u32_u24 v3, v16, 0x110, v17
    dd 0x38240422    ; 0349c: v_or_b32_e32 v18, s34, v2
    dd 0x8b107e0a    ; 034a0: s_and_b32 s16, s10, exec_lo
    dd 0x98108081    ; 034a4: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 034a8: s_cmp_lg_u32 s16, 1
    dd 0xdbfc4400, 0x02000003    ; 034ac: ds_load_b128 v[2:5], v3 offset:17408
    dd 0xd6fa000e, 0x02022402    ; 034b4: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 034bc: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 034c4: s_cbranch_scc1 5
    dd 0x5024190e    ; 034c8: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 034cc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 034d0: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e09    ; 034dc: s_and_b32 s16, s9, exec_lo
    dd 0x98108081    ; 034e0: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 034e4: s_cmp_lg_u32 s16, 1
    dd 0xbfa11e50    ; 034e8: s_cbranch_scc0 7760
    dd 0x8b107e07    ; 034ec: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 034f0: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 034f4: s_cmp_lg_u32 s16, 1
    dd 0xbfa11e55    ; 034f8: s_cbranch_scc0 7765
    dd 0x8b107e01    ; 034fc: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 03500: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03504: s_cmp_lg_u32 s16, 1
    dd 0xbfa20005    ; 03508: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 0350c: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 03510: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 03514: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 03520: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 03524: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbfc60000    ; 03528: s_wait_dscnt 0x0
    dd 0x380420ff, 0x00000048    ; 0352c: v_or_b32_e32 v2, 0x48, v16
    dd 0xbe8b007e    ; 03534: s_mov_b32 s11, exec_lo
    dd 0x7d980412    ; 03538: v_cmpx_gt_u32_e32 s18, v2
    dd 0xbfa50025    ; 0353c: s_cbranch_execz 37
    dd 0xd60b0003, 0x0445ff10, 0x00000110    ; 03540: v_mad_u32_u24 v3, v16, 0x110, v17
    dd 0x4a240422    ; 0354c: v_add_nc_u32_e32 v18, s34, v2
    dd 0x8b107e0a    ; 03550: s_and_b32 s16, s10, exec_lo
    dd 0x98108081    ; 03554: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03558: s_cmp_lg_u32 s16, 1
    dd 0xdbfc4c80, 0x02000003    ; 0355c: ds_load_b128 v[2:5], v3 offset:19584
    dd 0xd6fa000e, 0x02022402    ; 03564: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 0356c: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 03574: s_cbranch_scc1 5
    dd 0x5024190e    ; 03578: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 0357c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 03580: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e09    ; 0358c: s_and_b32 s16, s9, exec_lo
    dd 0x98108081    ; 03590: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03594: s_cmp_lg_u32 s16, 1
    dd 0xbfa11e37    ; 03598: s_cbranch_scc0 7735
    dd 0x8b107e07    ; 0359c: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 035a0: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 035a4: s_cmp_lg_u32 s16, 1
    dd 0xbfa11e3c    ; 035a8: s_cbranch_scc0 7740
    dd 0x8b107e01    ; 035ac: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 035b0: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 035b4: s_cmp_lg_u32 s16, 1
    dd 0xbfa20005    ; 035b8: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 035bc: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 035c0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 035c4: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 035d0: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 035d4: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbfc60000    ; 035d8: s_wait_dscnt 0x0
    dd 0x380420ff, 0x00000050    ; 035dc: v_or_b32_e32 v2, 0x50, v16
    dd 0xbe8b007e    ; 035e4: s_mov_b32 s11, exec_lo
    dd 0x7d980412    ; 035e8: v_cmpx_gt_u32_e32 s18, v2
    dd 0xbfa50025    ; 035ec: s_cbranch_execz 37
    dd 0xd60b0003, 0x0445ff10, 0x00000110    ; 035f0: v_mad_u32_u24 v3, v16, 0x110, v17
    dd 0x4a240422    ; 035fc: v_add_nc_u32_e32 v18, s34, v2
    dd 0x8b107e0a    ; 03600: s_and_b32 s16, s10, exec_lo
    dd 0x98108081    ; 03604: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03608: s_cmp_lg_u32 s16, 1
    dd 0xdbfc5500, 0x02000003    ; 0360c: ds_load_b128 v[2:5], v3 offset:21760
    dd 0xd6fa000e, 0x02022402    ; 03614: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 0361c: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 03624: s_cbranch_scc1 5
    dd 0x5024190e    ; 03628: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 0362c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 03630: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e09    ; 0363c: s_and_b32 s16, s9, exec_lo
    dd 0x98108081    ; 03640: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03644: s_cmp_lg_u32 s16, 1
    dd 0xbfa11e1e    ; 03648: s_cbranch_scc0 7710
    dd 0x8b107e07    ; 0364c: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 03650: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03654: s_cmp_lg_u32 s16, 1
    dd 0xbfa11e23    ; 03658: s_cbranch_scc0 7715
    dd 0x8b107e01    ; 0365c: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 03660: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03664: s_cmp_lg_u32 s16, 1
    dd 0xbfa20005    ; 03668: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 0366c: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 03670: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 03674: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 03680: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 03684: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbfc60000    ; 03688: s_wait_dscnt 0x0
    dd 0x380420ff, 0x00000058    ; 0368c: v_or_b32_e32 v2, 0x58, v16
    dd 0xbe8b007e    ; 03694: s_mov_b32 s11, exec_lo
    dd 0x7d980412    ; 03698: v_cmpx_gt_u32_e32 s18, v2
    dd 0xbfa50025    ; 0369c: s_cbranch_execz 37
    dd 0xd60b0003, 0x0445ff10, 0x00000110    ; 036a0: v_mad_u32_u24 v3, v16, 0x110, v17
    dd 0x4a240422    ; 036ac: v_add_nc_u32_e32 v18, s34, v2
    dd 0x8b107e0a    ; 036b0: s_and_b32 s16, s10, exec_lo
    dd 0x98108081    ; 036b4: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 036b8: s_cmp_lg_u32 s16, 1
    dd 0xdbfc5d80, 0x02000003    ; 036bc: ds_load_b128 v[2:5], v3 offset:23936
    dd 0xd6fa000e, 0x02022402    ; 036c4: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 036cc: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 036d4: s_cbranch_scc1 5
    dd 0x5024190e    ; 036d8: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 036dc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 036e0: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e09    ; 036ec: s_and_b32 s16, s9, exec_lo
    dd 0x98108081    ; 036f0: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 036f4: s_cmp_lg_u32 s16, 1
    dd 0xbfa11e05    ; 036f8: s_cbranch_scc0 7685
    dd 0x8b107e07    ; 036fc: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 03700: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03704: s_cmp_lg_u32 s16, 1
    dd 0xbfa11e0a    ; 03708: s_cbranch_scc0 7690
    dd 0x8b107e01    ; 0370c: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 03710: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03714: s_cmp_lg_u32 s16, 1
    dd 0xbfa20005    ; 03718: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 0371c: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 03720: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 03724: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 03730: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 03734: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbfc60000    ; 03738: s_wait_dscnt 0x0
    dd 0x380420ff, 0x00000060    ; 0373c: v_or_b32_e32 v2, 0x60, v16
    dd 0xbe8b007e    ; 03744: s_mov_b32 s11, exec_lo
    dd 0x7d980412    ; 03748: v_cmpx_gt_u32_e32 s18, v2
    dd 0xbfa50025    ; 0374c: s_cbranch_execz 37
    dd 0xd60b0003, 0x0445ff10, 0x00000110    ; 03750: v_mad_u32_u24 v3, v16, 0x110, v17
    dd 0x4a240422    ; 0375c: v_add_nc_u32_e32 v18, s34, v2
    dd 0x8b107e0a    ; 03760: s_and_b32 s16, s10, exec_lo
    dd 0x98108081    ; 03764: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03768: s_cmp_lg_u32 s16, 1
    dd 0xdbfc6600, 0x02000003    ; 0376c: ds_load_b128 v[2:5], v3 offset:26112
    dd 0xd6fa000e, 0x02022402    ; 03774: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 0377c: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 03784: s_cbranch_scc1 5
    dd 0x5024190e    ; 03788: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 0378c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 03790: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e09    ; 0379c: s_and_b32 s16, s9, exec_lo
    dd 0x98108081    ; 037a0: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 037a4: s_cmp_lg_u32 s16, 1
    dd 0xbfa11dec    ; 037a8: s_cbranch_scc0 7660
    dd 0x8b107e07    ; 037ac: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 037b0: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 037b4: s_cmp_lg_u32 s16, 1
    dd 0xbfa11df1    ; 037b8: s_cbranch_scc0 7665
    dd 0x8b107e01    ; 037bc: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 037c0: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 037c4: s_cmp_lg_u32 s16, 1
    dd 0xbfa20005    ; 037c8: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 037cc: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 037d0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 037d4: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 037e0: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 037e4: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbfc60000    ; 037e8: s_wait_dscnt 0x0
    dd 0x380420ff, 0x00000068    ; 037ec: v_or_b32_e32 v2, 0x68, v16
    dd 0xbe8b007e    ; 037f4: s_mov_b32 s11, exec_lo
    dd 0x7d980412    ; 037f8: v_cmpx_gt_u32_e32 s18, v2
    dd 0xbfa50025    ; 037fc: s_cbranch_execz 37
    dd 0xd60b0003, 0x0445ff10, 0x00000110    ; 03800: v_mad_u32_u24 v3, v16, 0x110, v17
    dd 0x4a240422    ; 0380c: v_add_nc_u32_e32 v18, s34, v2
    dd 0x8b107e0a    ; 03810: s_and_b32 s16, s10, exec_lo
    dd 0x98108081    ; 03814: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03818: s_cmp_lg_u32 s16, 1
    dd 0xdbfc6e80, 0x02000003    ; 0381c: ds_load_b128 v[2:5], v3 offset:28288
    dd 0xd6fa000e, 0x02022402    ; 03824: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 0382c: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 03834: s_cbranch_scc1 5
    dd 0x5024190e    ; 03838: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 0383c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 03840: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e09    ; 0384c: s_and_b32 s16, s9, exec_lo
    dd 0x98108081    ; 03850: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03854: s_cmp_lg_u32 s16, 1
    dd 0xbfa11dd3    ; 03858: s_cbranch_scc0 7635
    dd 0x8b107e07    ; 0385c: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 03860: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03864: s_cmp_lg_u32 s16, 1
    dd 0xbfa11dd8    ; 03868: s_cbranch_scc0 7640
    dd 0x8b107e01    ; 0386c: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 03870: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03874: s_cmp_lg_u32 s16, 1
    dd 0xbfa20005    ; 03878: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 0387c: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 03880: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 03884: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 03890: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 03894: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbfc60000    ; 03898: s_wait_dscnt 0x0
    dd 0x380420ff, 0x00000070    ; 0389c: v_or_b32_e32 v2, 0x70, v16
    dd 0xbe8b007e    ; 038a4: s_mov_b32 s11, exec_lo
    dd 0x7d980412    ; 038a8: v_cmpx_gt_u32_e32 s18, v2
    dd 0xbfa50025    ; 038ac: s_cbranch_execz 37
    dd 0xd60b0003, 0x0445ff10, 0x00000110    ; 038b0: v_mad_u32_u24 v3, v16, 0x110, v17
    dd 0x4a240422    ; 038bc: v_add_nc_u32_e32 v18, s34, v2
    dd 0x8b107e0a    ; 038c0: s_and_b32 s16, s10, exec_lo
    dd 0x98108081    ; 038c4: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 038c8: s_cmp_lg_u32 s16, 1
    dd 0xdbfc7700, 0x02000003    ; 038cc: ds_load_b128 v[2:5], v3 offset:30464
    dd 0xd6fa000e, 0x02022402    ; 038d4: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 038dc: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 038e4: s_cbranch_scc1 5
    dd 0x5024190e    ; 038e8: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 038ec: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 038f0: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e09    ; 038fc: s_and_b32 s16, s9, exec_lo
    dd 0x98108081    ; 03900: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03904: s_cmp_lg_u32 s16, 1
    dd 0xbfa11dba    ; 03908: s_cbranch_scc0 7610
    dd 0x8b107e07    ; 0390c: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 03910: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03914: s_cmp_lg_u32 s16, 1
    dd 0xbfa11dbf    ; 03918: s_cbranch_scc0 7615
    dd 0x8b107e01    ; 0391c: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 03920: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03924: s_cmp_lg_u32 s16, 1
    dd 0xbfa20005    ; 03928: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 0392c: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 03930: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 03934: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 03940: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 03944: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbfc60000    ; 03948: s_wait_dscnt 0x0
    dd 0x380420ff, 0x00000078    ; 0394c: v_or_b32_e32 v2, 0x78, v16
    dd 0xbe8b007e    ; 03954: s_mov_b32 s11, exec_lo
    dd 0x7d980412    ; 03958: v_cmpx_gt_u32_e32 s18, v2
    dd 0xbfa50025    ; 0395c: s_cbranch_execz 37
    dd 0xd60b0003, 0x0445ff10, 0x00000110    ; 03960: v_mad_u32_u24 v3, v16, 0x110, v17
    dd 0x4a240422    ; 0396c: v_add_nc_u32_e32 v18, s34, v2
    dd 0x8b107e0a    ; 03970: s_and_b32 s16, s10, exec_lo
    dd 0x98108081    ; 03974: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 03978: s_cmp_lg_u32 s16, 1
    dd 0xdbfc7f80, 0x02000003    ; 0397c: ds_load_b128 v[2:5], v3 offset:32640
    dd 0xd6fa000e, 0x02022402    ; 03984: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 0398c: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 03994: s_cbranch_scc1 5
    dd 0x5024190e    ; 03998: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 0399c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 039a0: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e09    ; 039ac: s_and_b32 s16, s9, exec_lo
    dd 0x98108081    ; 039b0: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 039b4: s_cmp_lg_u32 s16, 1
    dd 0xbfa11da1    ; 039b8: s_cbranch_scc0 7585
    dd 0x8b107e07    ; 039bc: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 039c0: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 039c4: s_cmp_lg_u32 s16, 1
    dd 0xbfa11da6    ; 039c8: s_cbranch_scc0 7590
    dd 0x8b107e01    ; 039cc: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 039d0: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 039d4: s_cmp_lg_u32 s16, 1
    dd 0xbfa20005    ; 039d8: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 039dc: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 039e0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 039e4: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbfc50000    ; 039f0: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 039f4: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe8b0080    ; 039f8: s_mov_b32 s11, 0
    dd 0x8b6a0b7e    ; 039fc: s_and_b32 vcc_lo, exec_lo, s11
    dd 0xbfa30237    ; 03a00: s_cbranch_vccz 567
    dd 0xd60b0011, 0x0445ff10, 0x00000110    ; 03a04: v_mad_u32_u24 v17, v16, 0x110, v17
    dd 0x38242022    ; 03a10: v_or_b32_e32 v18, s34, v16
    dd 0x8b6a0a7e    ; 03a14: s_and_b32 vcc_lo, exec_lo, s10
    dd 0xbfc60000    ; 03a18: s_wait_dscnt 0x0
    dd 0xdbfc0000, 0x02000011    ; 03a1c: ds_load_b128 v[2:5], v17
    dd 0xd6fa000e, 0x02022402    ; 03a24: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 03a2c: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa30005    ; 03a34: s_cbranch_vccz 5
    dd 0x5024190e    ; 03a38: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 03a3c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 03a40: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e09    ; 03a4c: s_and_b32 s11, s9, exec_lo
    dd 0x980b8081    ; 03a50: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03a54: s_cmp_lg_u32 s11, 1
    dd 0xbfa11b2c    ; 03a58: s_cbranch_scc0 6956
    dd 0x8b0b7e07    ; 03a5c: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 03a60: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03a64: s_cmp_lg_u32 s11, 1
    dd 0xbfa11b31    ; 03a68: s_cbranch_scc0 6961
    dd 0x8b0b7e01    ; 03a6c: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 03a70: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03a74: s_cmp_lg_u32 s11, 1
    dd 0xbfa20005    ; 03a78: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 03a7c: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 03a80: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 03a84: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6550012, 0x02204510    ; 03a90: v_add3_u32 v18, v16, s34, 8
    dd 0xbfc60000    ; 03a98: s_wait_dscnt 0x0
    dd 0xdbfc0880, 0x02000011    ; 03a9c: ds_load_b128 v[2:5], v17 offset:2176
    dd 0x8b0b0a7e    ; 03aa4: s_and_b32 s11, exec_lo, s10
    dd 0x980b8081    ; 03aa8: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03aac: s_cmp_lg_u32 s11, 1
    dd 0xd6fa000e, 0x02022402    ; 03ab0: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 03ab8: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 03ac0: s_cbranch_scc1 5
    dd 0x5024190e    ; 03ac4: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 03ac8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 03acc: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e09    ; 03ad8: s_and_b32 s11, s9, exec_lo
    dd 0x980b8081    ; 03adc: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03ae0: s_cmp_lg_u32 s11, 1
    dd 0xbfa11b1c    ; 03ae4: s_cbranch_scc0 6940
    dd 0x8b0b7e07    ; 03ae8: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 03aec: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03af0: s_cmp_lg_u32 s11, 1
    dd 0xbfa11b21    ; 03af4: s_cbranch_scc0 6945
    dd 0x8b0b7e01    ; 03af8: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 03afc: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03b00: s_cmp_lg_u32 s11, 1
    dd 0xbfa20005    ; 03b04: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 03b08: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 03b0c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 03b10: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6550012, 0x02404510    ; 03b1c: v_add3_u32 v18, v16, s34, 16
    dd 0xbfc60000    ; 03b24: s_wait_dscnt 0x0
    dd 0xdbfc1100, 0x02000011    ; 03b28: ds_load_b128 v[2:5], v17 offset:4352
    dd 0x8b0b0a7e    ; 03b30: s_and_b32 s11, exec_lo, s10
    dd 0x980b8081    ; 03b34: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03b38: s_cmp_lg_u32 s11, 1
    dd 0xd6fa000e, 0x02022402    ; 03b3c: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 03b44: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 03b4c: s_cbranch_scc1 5
    dd 0x5024190e    ; 03b50: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 03b54: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 03b58: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e09    ; 03b64: s_and_b32 s11, s9, exec_lo
    dd 0x980b8081    ; 03b68: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03b6c: s_cmp_lg_u32 s11, 1
    dd 0xbfa11b0c    ; 03b70: s_cbranch_scc0 6924
    dd 0x8b0b7e07    ; 03b74: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 03b78: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03b7c: s_cmp_lg_u32 s11, 1
    dd 0xbfa11b11    ; 03b80: s_cbranch_scc0 6929
    dd 0x8b0b7e01    ; 03b84: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 03b88: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03b8c: s_cmp_lg_u32 s11, 1
    dd 0xbfa20005    ; 03b90: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 03b94: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 03b98: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 03b9c: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6550012, 0x02604510    ; 03ba8: v_add3_u32 v18, v16, s34, 24
    dd 0xbfc60000    ; 03bb0: s_wait_dscnt 0x0
    dd 0xdbfc1980, 0x02000011    ; 03bb4: ds_load_b128 v[2:5], v17 offset:6528
    dd 0x8b0b0a7e    ; 03bbc: s_and_b32 s11, exec_lo, s10
    dd 0x980b8081    ; 03bc0: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03bc4: s_cmp_lg_u32 s11, 1
    dd 0xd6fa000e, 0x02022402    ; 03bc8: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 03bd0: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 03bd8: s_cbranch_scc1 5
    dd 0x5024190e    ; 03bdc: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 03be0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 03be4: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e09    ; 03bf0: s_and_b32 s11, s9, exec_lo
    dd 0x980b8081    ; 03bf4: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03bf8: s_cmp_lg_u32 s11, 1
    dd 0xbfa11afc    ; 03bfc: s_cbranch_scc0 6908
    dd 0x8b0b7e07    ; 03c00: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 03c04: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03c08: s_cmp_lg_u32 s11, 1
    dd 0xbfa11b01    ; 03c0c: s_cbranch_scc0 6913
    dd 0x8b0b7e01    ; 03c10: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 03c14: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03c18: s_cmp_lg_u32 s11, 1
    dd 0xbfa20005    ; 03c1c: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 03c20: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 03c24: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 03c28: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6550012, 0x02804510    ; 03c34: v_add3_u32 v18, v16, s34, 32
    dd 0xbfc60000    ; 03c3c: s_wait_dscnt 0x0
    dd 0xdbfc2200, 0x02000011    ; 03c40: ds_load_b128 v[2:5], v17 offset:8704
    dd 0x8b0b0a7e    ; 03c48: s_and_b32 s11, exec_lo, s10
    dd 0x980b8081    ; 03c4c: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03c50: s_cmp_lg_u32 s11, 1
    dd 0xd6fa000e, 0x02022402    ; 03c54: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 03c5c: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 03c64: s_cbranch_scc1 5
    dd 0x5024190e    ; 03c68: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 03c6c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 03c70: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e09    ; 03c7c: s_and_b32 s11, s9, exec_lo
    dd 0x980b8081    ; 03c80: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03c84: s_cmp_lg_u32 s11, 1
    dd 0xbfa11aec    ; 03c88: s_cbranch_scc0 6892
    dd 0x8b0b7e07    ; 03c8c: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 03c90: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03c94: s_cmp_lg_u32 s11, 1
    dd 0xbfa11af1    ; 03c98: s_cbranch_scc0 6897
    dd 0x8b0b7e01    ; 03c9c: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 03ca0: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03ca4: s_cmp_lg_u32 s11, 1
    dd 0xbfa20005    ; 03ca8: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 03cac: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 03cb0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 03cb4: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6550012, 0x02a04510    ; 03cc0: v_add3_u32 v18, v16, s34, 40
    dd 0xbfc60000    ; 03cc8: s_wait_dscnt 0x0
    dd 0xdbfc2a80, 0x02000011    ; 03ccc: ds_load_b128 v[2:5], v17 offset:10880
    dd 0x8b0b0a7e    ; 03cd4: s_and_b32 s11, exec_lo, s10
    dd 0x980b8081    ; 03cd8: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03cdc: s_cmp_lg_u32 s11, 1
    dd 0xd6fa000e, 0x02022402    ; 03ce0: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 03ce8: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 03cf0: s_cbranch_scc1 5
    dd 0x5024190e    ; 03cf4: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 03cf8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 03cfc: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e09    ; 03d08: s_and_b32 s11, s9, exec_lo
    dd 0x980b8081    ; 03d0c: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03d10: s_cmp_lg_u32 s11, 1
    dd 0xbfa11adc    ; 03d14: s_cbranch_scc0 6876
    dd 0x8b0b7e07    ; 03d18: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 03d1c: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03d20: s_cmp_lg_u32 s11, 1
    dd 0xbfa11ae1    ; 03d24: s_cbranch_scc0 6881
    dd 0x8b0b7e01    ; 03d28: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 03d2c: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03d30: s_cmp_lg_u32 s11, 1
    dd 0xbfa20005    ; 03d34: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 03d38: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 03d3c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 03d40: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6550012, 0x02c04510    ; 03d4c: v_add3_u32 v18, v16, s34, 48
    dd 0xbfc60000    ; 03d54: s_wait_dscnt 0x0
    dd 0xdbfc3300, 0x02000011    ; 03d58: ds_load_b128 v[2:5], v17 offset:13056
    dd 0x8b0b0a7e    ; 03d60: s_and_b32 s11, exec_lo, s10
    dd 0x980b8081    ; 03d64: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03d68: s_cmp_lg_u32 s11, 1
    dd 0xd6fa000e, 0x02022402    ; 03d6c: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 03d74: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 03d7c: s_cbranch_scc1 5
    dd 0x5024190e    ; 03d80: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 03d84: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 03d88: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e09    ; 03d94: s_and_b32 s11, s9, exec_lo
    dd 0x980b8081    ; 03d98: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03d9c: s_cmp_lg_u32 s11, 1
    dd 0xbfa11acc    ; 03da0: s_cbranch_scc0 6860
    dd 0x8b0b7e07    ; 03da4: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 03da8: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03dac: s_cmp_lg_u32 s11, 1
    dd 0xbfa11ad1    ; 03db0: s_cbranch_scc0 6865
    dd 0x8b0b7e01    ; 03db4: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 03db8: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03dbc: s_cmp_lg_u32 s11, 1
    dd 0xbfa20005    ; 03dc0: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 03dc4: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 03dc8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 03dcc: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6550012, 0x02e04510    ; 03dd8: v_add3_u32 v18, v16, s34, 56
    dd 0xbfc60000    ; 03de0: s_wait_dscnt 0x0
    dd 0xdbfc3b80, 0x02000011    ; 03de4: ds_load_b128 v[2:5], v17 offset:15232
    dd 0x8b0b0a7e    ; 03dec: s_and_b32 s11, exec_lo, s10
    dd 0x980b8081    ; 03df0: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03df4: s_cmp_lg_u32 s11, 1
    dd 0xd6fa000e, 0x02022402    ; 03df8: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 03e00: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 03e08: s_cbranch_scc1 5
    dd 0x5024190e    ; 03e0c: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 03e10: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 03e14: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e09    ; 03e20: s_and_b32 s11, s9, exec_lo
    dd 0x980b8081    ; 03e24: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03e28: s_cmp_lg_u32 s11, 1
    dd 0xbfa11abc    ; 03e2c: s_cbranch_scc0 6844
    dd 0x8b0b7e07    ; 03e30: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 03e34: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03e38: s_cmp_lg_u32 s11, 1
    dd 0xbfa11ac1    ; 03e3c: s_cbranch_scc0 6849
    dd 0x8b0b7e01    ; 03e40: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 03e44: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03e48: s_cmp_lg_u32 s11, 1
    dd 0xbfa20005    ; 03e4c: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 03e50: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 03e54: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 03e58: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6580012, 0x03004510    ; 03e64: v_or3_b32 v18, v16, s34, 64
    dd 0xbfc60000    ; 03e6c: s_wait_dscnt 0x0
    dd 0xdbfc4400, 0x02000011    ; 03e70: ds_load_b128 v[2:5], v17 offset:17408
    dd 0x8b0b0a7e    ; 03e78: s_and_b32 s11, exec_lo, s10
    dd 0x980b8081    ; 03e7c: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03e80: s_cmp_lg_u32 s11, 1
    dd 0xd6fa000e, 0x02022402    ; 03e84: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 03e8c: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 03e94: s_cbranch_scc1 5
    dd 0x5024190e    ; 03e98: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 03e9c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 03ea0: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e09    ; 03eac: s_and_b32 s11, s9, exec_lo
    dd 0x980b8081    ; 03eb0: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03eb4: s_cmp_lg_u32 s11, 1
    dd 0xbfa11aac    ; 03eb8: s_cbranch_scc0 6828
    dd 0x8b0b7e07    ; 03ebc: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 03ec0: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03ec4: s_cmp_lg_u32 s11, 1
    dd 0xbfa11ab1    ; 03ec8: s_cbranch_scc0 6833
    dd 0x8b0b7e01    ; 03ecc: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 03ed0: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03ed4: s_cmp_lg_u32 s11, 1
    dd 0xbfa20005    ; 03ed8: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 03edc: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 03ee0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 03ee4: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6550012, 0x03fc4510, 0x00000048    ; 03ef0: v_add3_u32 v18, v16, s34, 0x48
    dd 0xbfc60000    ; 03efc: s_wait_dscnt 0x0
    dd 0xdbfc4c80, 0x02000011    ; 03f00: ds_load_b128 v[2:5], v17 offset:19584
    dd 0x8b0b0a7e    ; 03f08: s_and_b32 s11, exec_lo, s10
    dd 0x980b8081    ; 03f0c: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03f10: s_cmp_lg_u32 s11, 1
    dd 0xd6fa000e, 0x02022402    ; 03f14: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 03f1c: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 03f24: s_cbranch_scc1 5
    dd 0x5024190e    ; 03f28: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 03f2c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 03f30: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e09    ; 03f3c: s_and_b32 s11, s9, exec_lo
    dd 0x980b8081    ; 03f40: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03f44: s_cmp_lg_u32 s11, 1
    dd 0xbfa11a9b    ; 03f48: s_cbranch_scc0 6811
    dd 0x8b0b7e07    ; 03f4c: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 03f50: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03f54: s_cmp_lg_u32 s11, 1
    dd 0xbfa11aa0    ; 03f58: s_cbranch_scc0 6816
    dd 0x8b0b7e01    ; 03f5c: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 03f60: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03f64: s_cmp_lg_u32 s11, 1
    dd 0xbfa20005    ; 03f68: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 03f6c: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 03f70: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 03f74: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6550012, 0x03fc4510, 0x00000050    ; 03f80: v_add3_u32 v18, v16, s34, 0x50
    dd 0xbfc60000    ; 03f8c: s_wait_dscnt 0x0
    dd 0xdbfc5500, 0x02000011    ; 03f90: ds_load_b128 v[2:5], v17 offset:21760
    dd 0x8b0b0a7e    ; 03f98: s_and_b32 s11, exec_lo, s10
    dd 0x980b8081    ; 03f9c: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03fa0: s_cmp_lg_u32 s11, 1
    dd 0xd6fa000e, 0x02022402    ; 03fa4: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 03fac: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 03fb4: s_cbranch_scc1 5
    dd 0x5024190e    ; 03fb8: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 03fbc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 03fc0: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e09    ; 03fcc: s_and_b32 s11, s9, exec_lo
    dd 0x980b8081    ; 03fd0: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03fd4: s_cmp_lg_u32 s11, 1
    dd 0xbfa11a8a    ; 03fd8: s_cbranch_scc0 6794
    dd 0x8b0b7e07    ; 03fdc: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 03fe0: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03fe4: s_cmp_lg_u32 s11, 1
    dd 0xbfa11a8f    ; 03fe8: s_cbranch_scc0 6799
    dd 0x8b0b7e01    ; 03fec: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 03ff0: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 03ff4: s_cmp_lg_u32 s11, 1
    dd 0xbfa20005    ; 03ff8: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 03ffc: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 04000: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 04004: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6550012, 0x03fc4510, 0x00000058    ; 04010: v_add3_u32 v18, v16, s34, 0x58
    dd 0xbfc60000    ; 0401c: s_wait_dscnt 0x0
    dd 0xdbfc5d80, 0x02000011    ; 04020: ds_load_b128 v[2:5], v17 offset:23936
    dd 0x8b0b0a7e    ; 04028: s_and_b32 s11, exec_lo, s10
    dd 0x980b8081    ; 0402c: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 04030: s_cmp_lg_u32 s11, 1
    dd 0xd6fa000e, 0x02022402    ; 04034: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 0403c: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 04044: s_cbranch_scc1 5
    dd 0x5024190e    ; 04048: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 0404c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 04050: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e09    ; 0405c: s_and_b32 s11, s9, exec_lo
    dd 0x980b8081    ; 04060: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 04064: s_cmp_lg_u32 s11, 1
    dd 0xbfa11a79    ; 04068: s_cbranch_scc0 6777
    dd 0x8b0b7e07    ; 0406c: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 04070: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 04074: s_cmp_lg_u32 s11, 1
    dd 0xbfa11a7e    ; 04078: s_cbranch_scc0 6782
    dd 0x8b0b7e01    ; 0407c: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 04080: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 04084: s_cmp_lg_u32 s11, 1
    dd 0xbfa20005    ; 04088: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 0408c: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 04090: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 04094: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6550012, 0x03fc4510, 0x00000060    ; 040a0: v_add3_u32 v18, v16, s34, 0x60
    dd 0xbfc60000    ; 040ac: s_wait_dscnt 0x0
    dd 0xdbfc6600, 0x02000011    ; 040b0: ds_load_b128 v[2:5], v17 offset:26112
    dd 0x8b0b0a7e    ; 040b8: s_and_b32 s11, exec_lo, s10
    dd 0x980b8081    ; 040bc: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 040c0: s_cmp_lg_u32 s11, 1
    dd 0xd6fa000e, 0x02022402    ; 040c4: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 040cc: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 040d4: s_cbranch_scc1 5
    dd 0x5024190e    ; 040d8: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 040dc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 040e0: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e09    ; 040ec: s_and_b32 s11, s9, exec_lo
    dd 0x980b8081    ; 040f0: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 040f4: s_cmp_lg_u32 s11, 1
    dd 0xbfa11a68    ; 040f8: s_cbranch_scc0 6760
    dd 0x8b0b7e07    ; 040fc: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 04100: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 04104: s_cmp_lg_u32 s11, 1
    dd 0xbfa11a6d    ; 04108: s_cbranch_scc0 6765
    dd 0x8b0b7e01    ; 0410c: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 04110: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 04114: s_cmp_lg_u32 s11, 1
    dd 0xbfa20005    ; 04118: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 0411c: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 04120: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 04124: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6550012, 0x03fc4510, 0x00000068    ; 04130: v_add3_u32 v18, v16, s34, 0x68
    dd 0xbfc60000    ; 0413c: s_wait_dscnt 0x0
    dd 0xdbfc6e80, 0x02000011    ; 04140: ds_load_b128 v[2:5], v17 offset:28288
    dd 0x8b0b0a7e    ; 04148: s_and_b32 s11, exec_lo, s10
    dd 0x980b8081    ; 0414c: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 04150: s_cmp_lg_u32 s11, 1
    dd 0xd6fa000e, 0x02022402    ; 04154: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 0415c: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 04164: s_cbranch_scc1 5
    dd 0x5024190e    ; 04168: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 0416c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 04170: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e09    ; 0417c: s_and_b32 s11, s9, exec_lo
    dd 0x980b8081    ; 04180: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 04184: s_cmp_lg_u32 s11, 1
    dd 0xbfa11a57    ; 04188: s_cbranch_scc0 6743
    dd 0x8b0b7e07    ; 0418c: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 04190: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 04194: s_cmp_lg_u32 s11, 1
    dd 0xbfa11a5c    ; 04198: s_cbranch_scc0 6748
    dd 0x8b0b7e01    ; 0419c: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 041a0: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 041a4: s_cmp_lg_u32 s11, 1
    dd 0xbfa20005    ; 041a8: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 041ac: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 041b0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 041b4: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6550012, 0x03fc4510, 0x00000070    ; 041c0: v_add3_u32 v18, v16, s34, 0x70
    dd 0xbfc60000    ; 041cc: s_wait_dscnt 0x0
    dd 0xdbfc7700, 0x02000011    ; 041d0: ds_load_b128 v[2:5], v17 offset:30464
    dd 0x8b0b0a7e    ; 041d8: s_and_b32 s11, exec_lo, s10
    dd 0x980b8081    ; 041dc: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 041e0: s_cmp_lg_u32 s11, 1
    dd 0xd6fa000e, 0x02022402    ; 041e4: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 041ec: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 041f4: s_cbranch_scc1 5
    dd 0x5024190e    ; 041f8: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 041fc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 04200: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e09    ; 0420c: s_and_b32 s11, s9, exec_lo
    dd 0x980b8081    ; 04210: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 04214: s_cmp_lg_u32 s11, 1
    dd 0xbfa11a46    ; 04218: s_cbranch_scc0 6726
    dd 0x8b0b7e07    ; 0421c: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 04220: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 04224: s_cmp_lg_u32 s11, 1
    dd 0xbfa11a4b    ; 04228: s_cbranch_scc0 6731
    dd 0x8b0b7e01    ; 0422c: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 04230: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 04234: s_cmp_lg_u32 s11, 1
    dd 0xbfa20005    ; 04238: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 0423c: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 04240: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000e    ; 04244: global_store_b128 v[14:15], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xd6550010, 0x03fc4510, 0x00000078    ; 04250: v_add3_u32 v16, v16, s34, 0x78
    dd 0xbfc60000    ; 0425c: s_wait_dscnt 0x0
    dd 0xdbfc7f80, 0x02000011    ; 04260: ds_load_b128 v[2:5], v17 offset:32640
    dd 0xd6fa000e, 0x02022002    ; 04268: v_mad_nc_u64_u32 v[14:15], s2, v16, 0
    dd 0x8b020a7e    ; 04270: s_and_b32 s2, exec_lo, s10
    dd 0x98028081    ; 04274: s_cselect_b32 s2, 1, 0
    dd 0xbf078102    ; 04278: s_cmp_lg_u32 s2, 1
    dd 0xd635000f, 0x043e2003    ; 0427c: v_mad_u32 v15, s3, v16, v15
    dd 0xbfa20005    ; 04284: s_cbranch_scc1 5
    dd 0x5018190e    ; 04288: v_add_nc_u64_e32 v[12:13], v[14:15], v[12:13]
    dd 0xbfc60000    ; 0428c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000c    ; 04290: global_store_b128 v[12:13], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b027e09    ; 0429c: s_and_b32 s2, s9, exec_lo
    dd 0x98028081    ; 042a0: s_cselect_b32 s2, 1, 0
    dd 0xbf078102    ; 042a4: s_cmp_lg_u32 s2, 1
    dd 0xbfa11a35    ; 042a8: s_cbranch_scc0 6709
    dd 0x8b027e07    ; 042ac: s_and_b32 s2, s7, exec_lo
    dd 0x98028081    ; 042b0: s_cselect_b32 s2, 1, 0
    dd 0xbf078102    ; 042b4: s_cmp_lg_u32 s2, 1
    dd 0xbfa11a3a    ; 042b8: s_cbranch_scc0 6714
    dd 0x8b017e01    ; 042bc: s_and_b32 s1, s1, exec_lo
    dd 0x98018081    ; 042c0: s_cselect_b32 s1, 1, 0
    dd 0xbf078101    ; 042c4: s_cmp_lg_u32 s1, 1
    dd 0xbfa20005    ; 042c8: s_cbranch_scc1 5
    dd 0x500c0d0e    ; 042cc: v_add_nc_u64_e32 v[6:7], v[14:15], v[6:7]
    dd 0xbfc60000    ; 042d0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000006    ; 042d4: global_store_b128 v[6:7], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbe810080    ; 042e0: s_mov_b32 s1, 0
    dd 0x8b017e01    ; 042e4: s_and_b32 s1, s1, exec_lo
    dd 0x98018081    ; 042e8: s_cselect_b32 s1, 1, 0
    dd 0xbf078101    ; 042ec: s_cmp_lg_u32 s1, 1
    dd 0xbfa211a9    ; 042f0: s_cbranch_scc1 4521
    dd 0xbfc60000    ; 042f4: s_wait_dscnt 0x0
    dd 0x7e000000    ; 042f8: v_nop
    dd 0x7e000000    ; 042fc: v_nop
    dd 0x7e000000    ; 04300: v_nop
    dd 0xcf452083, 0x00010022, 0x0454f715    ; 04304: v_dual_lshlrev_b32 v21, 3, v1 :: v_dual_bitop2_b32 v4, s34, v247 bitop3:0x54
    dd 0x96010f32    ; 04310: s_mul_i32 s1, s50, s15
    dd 0xd6560014, 0x03fd0501, 0x7fffff20    ; 04314: v_lshl_or_b32 v20, v1, 2, 0x7fffff20
    dd 0x81020100    ; 04320: s_add_co_i32 s2, s0, s1
    dd 0xd44c0000, 0x0202080e    ; 04324: v_cmp_gt_u32_e64 s0, s14, v4
    dd 0xbf068330    ; 0432c: s_cmp_eq_u32 s48, 3
    dd 0x7c940280    ; 04330: v_cmp_eq_u32_e32 vcc_lo, 0, v1
    dd 0x980380c1    ; 04334: s_cselect_b32 s3, -1, 0
    dd 0x84078108    ; 04338: s_lshl_b32 s7, s8, 1
    dd 0x8c090006    ; 0433c: s_or_b32 s9, s6, s0
    dd 0xbe802009    ; 04340: s_and_saveexec_b32 s0, s9
    dd 0xbfa50415    ; 04344: s_cbranch_execz 1045
    dd 0x7e043a80    ; 04348: v_mov_b64_e32 v[2:3], 0
    dd 0x8b097e03    ; 0434c: s_and_b32 s9, s3, exec_lo
    dd 0x98098081    ; 04350: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 04354: s_cmp_lg_u32 s9, 1
    dd 0xbfa20009    ; 04358: s_cbranch_scc1 9
    dd 0x7e0a0280    ; 0435c: v_mov_b32_e32 v5, 0
    dd 0xd6520002, 0x01310504    ; 04360: v_lshl_add_u64 v[2:3], v[4:5], 2, s[76:77]
    dd 0xee05007c, 0x00000004, 0x00000002    ; 04368: global_load_b32 v4, v[2:3], off
    dd 0xbfc00000    ; 04374: s_wait_loadcnt 0x0
    dd 0x3e040888    ; 04378: v_lshlrev_b64_e32 v[2:3], 8, v[4:5]
    dd 0x5004041e    ; 0437c: v_add_nc_u64_e32 v[2:3], s[30:31], v[2:3]
    dd 0xd6100005, 0x020521ea    ; 04380: v_bfe_u32 v5, v234, 16, 1
    dd 0xd6100006, 0x020521cb    ; 04388: v_bfe_u32 v6, v203, 16, 1
    dd 0xd6100007, 0x020521eb    ; 04390: v_bfe_u32 v7, v235, 16, 1
    dd 0xd6100008, 0x020521cc    ; 04398: v_bfe_u32 v8, v204, 16, 1
    dd 0xd6100009, 0x020521ec    ; 043a0: v_bfe_u32 v9, v236, 16, 1
    dd 0xd610000b, 0x020521ee    ; 043a8: v_bfe_u32 v11, v238, 16, 1
    dd 0xd610000c, 0x020521cf    ; 043b0: v_bfe_u32 v12, v207, 16, 1
    dd 0xd6550005, 0x03fe0bea, 0x00007fff    ; 043b8: v_add3_u32 v5, v234, v5, 0x7fff
    dd 0xd6550006, 0x03fe0dcb, 0x00007fff    ; 043c4: v_add3_u32 v6, v203, v6, 0x7fff
    dd 0xd6550007, 0x03fe0feb, 0x00007fff    ; 043d0: v_add3_u32 v7, v235, v7, 0x7fff
    dd 0xd6550008, 0x03fe11cc, 0x00007fff    ; 043dc: v_add3_u32 v8, v204, v8, 0x7fff
    dd 0xd6550009, 0x03fe13ec, 0x00007fff    ; 043e8: v_add3_u32 v9, v236, v9, 0x7fff
    dd 0xd655000b, 0x03fe17ee, 0x00007fff    ; 043f4: v_add3_u32 v11, v238, v11, 0x7fff
    dd 0xd655000d, 0x03fe19cf, 0x00007fff    ; 04400: v_add3_u32 v13, v207, v12, 0x7fff
    dd 0xd6100004, 0x020521ca    ; 0440c: v_bfe_u32 v4, v202, 16, 1
    dd 0x361c0aff, 0xffff0000    ; 04414: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x360a0cff, 0xffff0000    ; 0441c: v_and_b32_e32 v5, 0xffff0000, v6
    dd 0x361e0eff, 0xffff0000    ; 04424: v_and_b32_e32 v15, 0xffff0000, v7
    dd 0x360c10ff, 0xffff0000    ; 0442c: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0x361012ff, 0xffff0000    ; 04434: v_and_b32_e32 v8, 0xffff0000, v9
    dd 0xd6100007, 0x020521cd    ; 0443c: v_bfe_u32 v7, v205, 16, 1
    dd 0xd6100009, 0x020521ed    ; 04444: v_bfe_u32 v9, v237, 16, 1
    dd 0xd610000a, 0x020521ce    ; 0444c: v_bfe_u32 v10, v206, 16, 1
    dd 0x361816ff, 0xffff0000    ; 04454: v_and_b32_e32 v12, 0xffff0000, v11
    dd 0x36161aff, 0xffff0000    ; 0445c: v_and_b32_e32 v11, 0xffff0000, v13
    dd 0xd610000d, 0x020521ef    ; 04464: v_bfe_u32 v13, v239, 16, 1
    dd 0xd6100010, 0x020521d0    ; 0446c: v_bfe_u32 v16, v208, 16, 1
    dd 0xd6100011, 0x020521f0    ; 04474: v_bfe_u32 v17, v240, 16, 1
    dd 0xd6100012, 0x020521d1    ; 0447c: v_bfe_u32 v18, v209, 16, 1
    dd 0xd6100013, 0x020521f1    ; 04484: v_bfe_u32 v19, v241, 16, 1
    dd 0xd6550004, 0x03fe09ca, 0x00007fff    ; 0448c: v_add3_u32 v4, v202, v4, 0x7fff
    dd 0xd6550007, 0x03fe0fcd, 0x00007fff    ; 04498: v_add3_u32 v7, v205, v7, 0x7fff
    dd 0xd6550009, 0x03fe13ed, 0x00007fff    ; 044a4: v_add3_u32 v9, v237, v9, 0x7fff
    dd 0xd655000a, 0x03fe15ce, 0x00007fff    ; 044b0: v_add3_u32 v10, v206, v10, 0x7fff
    dd 0xd655000d, 0x03fe1bef, 0x00007fff    ; 044bc: v_add3_u32 v13, v239, v13, 0x7fff
    dd 0xd6550010, 0x03fe21d0, 0x00007fff    ; 044c8: v_add3_u32 v16, v208, v16, 0x7fff
    dd 0xd6550011, 0x03fe23f0, 0x00007fff    ; 044d4: v_add3_u32 v17, v240, v17, 0x7fff
    dd 0xd6550016, 0x03fe25d1, 0x00007fff    ; 044e0: v_add3_u32 v22, v209, v18, 0x7fff
    dd 0xd6550017, 0x03fe27f1, 0x00007fff    ; 044ec: v_add3_u32 v23, v241, v19, 0x7fff
    dd 0x360808ff, 0xffff0000    ; 044f8: v_and_b32_e32 v4, 0xffff0000, v4
    dd 0x360e0eff, 0xffff0000    ; 04500: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x361212ff, 0xffff0000    ; 04508: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361414ff, 0xffff0000    ; 04510: v_and_b32_e32 v10, 0xffff0000, v10
    dd 0x361a1aff, 0xffff0000    ; 04518: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0x362420ff, 0xffff0000    ; 04520: v_and_b32_e32 v18, 0xffff0000, v16
    dd 0x362022ff, 0xffff0000    ; 04528: v_and_b32_e32 v16, 0xffff0000, v17
    dd 0x36262cff, 0xffff0000    ; 04530: v_and_b32_e32 v19, 0xffff0000, v22
    dd 0x36222eff, 0xffff0000    ; 04538: v_and_b32_e32 v17, 0xffff0000, v23
    dd 0x8b097e03    ; 04540: s_and_b32 s9, s3, exec_lo
    dd 0x98098081    ; 04544: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 04548: s_cmp_lg_u32 s9, 1
    dd 0xbfa200ff    ; 0454c: s_cbranch_scc1 255
    dd 0x9309ff02, 0x00040005    ; 04550: s_bfe_u32 s9, s2, 0x40005
    dd 0xbf0a8e09    ; 04558: s_cmp_lt_u32 s9, 14
    dd 0xbfa200fb    ; 0455c: s_cbranch_scc1 251
    dd 0x84098409    ; 04560: s_lshl_b32 s9, s9, 4
    dd 0xca10010e, 0x2d2e0107    ; 04564: v_dual_mov_b32 v45, v14 :: v_dual_mov_b32 v46, v7
    dd 0xd647001e, 0x02062809    ; 0456c: v_add_lshl_u32 v30, s9, v20, 1
    dd 0xca100080, 0x1f300109    ; 04574: v_dual_mov_b32 v31, 0 :: v_dual_mov_b32 v48, v9
    dd 0xcf20810b, 0x0000010d, 0x34000032    ; 0457c: v_dual_mov_b32 v50, v11 :: v_dual_mov_b32 v52, v13
    dd 0xca2c0113, 0x36163c9f    ; 04588: v_dual_mov_b32 v54, v19 :: v_dual_ashrrev_i32 v23, 31, v30
    dd 0x7e2c031e    ; 04590: v_mov_b32_e32 v22, v30
    dd 0xd652001a, 0x0409051e    ; 04594: v_lshl_add_u64 v[26:27], v[30:31], 2, v[2:3]
    dd 0xcf408090, 0x001e010f, 0x2c00001e    ; 0459c: v_dual_add_nc_u32 v30, 16, v30 :: v_dual_mov_b32 v44, v15
    dd 0xd6520020, 0x04090516    ; 045a8: v_lshl_add_u64 v[32:33], v[22:23], 2, v[2:3]
    dd 0xbf850001    ; 045b0: s_clause 0x1
    dd 0xee05007c, 0x00000026, 0x0000001a    ; 045b4: global_load_b32 v38, v[26:27], off
    dd 0xee05c07c, 0x00000016, 0x00000420    ; 045c0: global_load_b128 v[22:25], v[32:33], off offset:4
    dd 0xd6520022, 0x0409051e    ; 045cc: v_lshl_add_u64 v[34:35], v[30:31], 2, v[2:3]
    dd 0x343e3c9f    ; 045d4: v_ashrrev_i32_e32 v31, 31, v30
    dd 0xbf850001    ; 045d8: s_clause 0x1
    dd 0xee05807c, 0x0000001a, 0x00001420    ; 045dc: global_load_b96 v[26:28], v[32:33], off offset:20
    dd 0xee05007c, 0x00000028, 0x00000022    ; 045e8: global_load_b32 v40, v[34:35], off
    dd 0x7e700311    ; 045f4: v_mov_b32_e32 v56, v17
    dd 0xd652002a, 0x0409051e    ; 045f8: v_lshl_add_u64 v[42:43], v[30:31], 2, v[2:3]
    dd 0xbf850001    ; 04600: s_clause 0x1
    dd 0xee05c07c, 0x0000001e, 0x0000042a    ; 04604: global_load_b128 v[30:33], v[42:43], off offset:4
    dd 0xee05807c, 0x00000022, 0x0000142a    ; 04610: global_load_b96 v[34:36], v[42:43], off offset:20
    dd 0xbfc50000    ; 0461c: s_wait_xcnt 0x0
    dd 0xca100105, 0x2a2a0104    ; 04620: v_dual_mov_b32 v42, v5 :: v_dual_mov_b32 v43, v4
    dd 0xbfc00005    ; 04628: s_wait_loadcnt 0x5
    dd 0xcc284004, 0x12020926    ; 0462c: v_pk_mul_f32 v[4:5], v[38:39], v[4:5] op_sel_hi:[0,1]
    dd 0xbfc00004    ; 04634: s_wait_loadcnt 0x4
    dd 0xcc28402a, 0x12025516    ; 04638: v_pk_mul_f32 v[42:43], v[22:23], v[42:43] op_sel_hi:[0,1]
    dd 0xca100118, 0x273a0119    ; 04640: v_dual_mov_b32 v39, v24 :: v_dual_mov_b32 v58, v25
    dd 0xbfc00003    ; 04648: s_wait_loadcnt 0x3
    dd 0xca100118, 0x163c011c    ; 0464c: v_dual_mov_b32 v22, v24 :: v_dual_mov_b32 v61, v28
    dd 0xca10011a, 0x3b3c011b    ; 04654: v_dual_mov_b32 v59, v26 :: v_dual_mov_b32 v60, v27
    dd 0xca10011a, 0x181c011b    ; 0465c: v_dual_mov_b32 v24, v26 :: v_dual_mov_b32 v29, v27
    dd 0xcc29421a, 0x5a025504    ; 04664: v_pk_add_f32 v[26:27], v[4:5], v[42:43] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294004, 0x1a025504    ; 0466c: v_pk_add_f32 v[4:5], v[4:5], v[42:43]
    dd 0x7e4c0317    ; 04674: v_mov_b32_e32 v38, v23
    dd 0xbfc00002    ; 04678: s_wait_loadcnt 0x2
    dd 0xcc28400e, 0x12021d28    ; 0467c: v_pk_mul_f32 v[14:15], v[40:41], v[14:15] op_sel_hi:[0,1]
    dd 0xbfc00001    ; 04684: s_wait_loadcnt 0x1
    dd 0xca10011f, 0x28280120    ; 04688: v_dual_mov_b32 v40, v31 :: v_dual_mov_b32 v41, v32
    dd 0xd6100004, 0x02052105    ; 04690: v_bfe_u32 v4, v5, 16, 1
    dd 0xbfc00000    ; 04698: s_wait_loadcnt 0x0
    dd 0xca100121, 0x2a2a0122    ; 0469c: v_dual_mov_b32 v42, v33 :: v_dual_mov_b32 v43, v34
    dd 0xcc28402c, 0x1202591e    ; 046a4: v_pk_mul_f32 v[44:45], v[30:31], v[44:45] op_sel_hi:[0,1]
    dd 0xcc284006, 0x0a020d26    ; 046ac: v_pk_mul_f32 v[6:7], v[38:39], v[6:7] op_sel_hi:[1,0]
    dd 0xcc284016, 0x0a025d16    ; 046b4: v_pk_mul_f32 v[22:23], v[22:23], v[46:47] op_sel_hi:[1,0]
    dd 0xcf208120, 0x00000122, 0x2000001e    ; 046bc: v_dual_mov_b32 v30, v32 :: v_dual_mov_b32 v32, v34
    dd 0xcc28400a, 0x0a02153a    ; 046c8: v_pk_mul_f32 v[10:11], v[58:59], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a026518    ; 046d0: v_pk_mul_f32 v[24:25], v[24:25], v[50:51] op_sel_hi:[1,0]
    dd 0xca100123, 0x3e3e0124    ; 046d8: v_dual_mov_b32 v62, v35 :: v_dual_mov_b32 v63, v36
    dd 0xcc284012, 0x0a02253c    ; 046e0: v_pk_mul_f32 v[18:19], v[60:61], v[18:19] op_sel_hi:[1,0]
    dd 0xcc28401c, 0x0a026d1c    ; 046e8: v_pk_mul_f32 v[28:29], v[28:29], v[54:55] op_sel_hi:[1,0]
    dd 0xd6550004, 0x03fe0905, 0x00007fff    ; 046f0: v_add3_u32 v4, v5, v4, 0x7fff
    dd 0x7e4a0323    ; 046fc: v_mov_b32_e32 v37, v35
    dd 0xcc294226, 0x5a022d06    ; 04700: v_pk_add_f32 v[38:39], v[6:7], v[22:23] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294006, 0x1a022d06    ; 04708: v_pk_add_f32 v[6:7], v[6:7], v[22:23]
    dd 0xcc284008, 0x0a021128    ; 04710: v_pk_mul_f32 v[8:9], v[40:41], v[8:9] op_sel_hi:[1,0]
    dd 0xcc284016, 0x0a02611e    ; 04718: v_pk_mul_f32 v[22:23], v[30:31], v[48:49] op_sel_hi:[1,0]
    dd 0xcc29421e, 0x5a02310a    ; 04720: v_pk_add_f32 v[30:31], v[10:11], v[24:25] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400a, 0x1a02310a    ; 04728: v_pk_add_f32 v[10:11], v[10:11], v[24:25]
    dd 0xcc28400c, 0x0a02192a    ; 04730: v_pk_mul_f32 v[12:13], v[42:43], v[12:13] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a026920    ; 04738: v_pk_mul_f32 v[24:25], v[32:33], v[52:53] op_sel_hi:[1,0]
    dd 0xcc294220, 0x5a023912    ; 04740: v_pk_add_f32 v[32:33], v[18:19], v[28:29] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294012, 0x1a023912    ; 04748: v_pk_add_f32 v[18:19], v[18:19], v[28:29]
    dd 0xcc284010, 0x0a02213e    ; 04750: v_pk_mul_f32 v[16:17], v[62:63], v[16:17] op_sel_hi:[1,0]
    dd 0x360a08ff, 0xffff0000    ; 04758: v_and_b32_e32 v5, 0xffff0000, v4
    dd 0xcc28401c, 0x0a027124    ; 04760: v_pk_mul_f32 v[28:29], v[36:37], v[56:57] op_sel_hi:[1,0]
    dd 0xcc294222, 0x5a02590e    ; 04768: v_pk_add_f32 v[34:35], v[14:15], v[44:45] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400e, 0x1a02590e    ; 04770: v_pk_add_f32 v[14:15], v[14:15], v[44:45]
    dd 0xcc294224, 0x5a022d08    ; 04778: v_pk_add_f32 v[36:37], v[8:9], v[22:23] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294008, 0x1a022d08    ; 04780: v_pk_add_f32 v[8:9], v[8:9], v[22:23]
    dd 0xcc294216, 0x5a02310c    ; 04788: v_pk_add_f32 v[22:23], v[12:13], v[24:25] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400c, 0x1a02310c    ; 04790: v_pk_add_f32 v[12:13], v[12:13], v[24:25]
    dd 0xd6100006, 0x0205211a    ; 04798: v_bfe_u32 v6, v26, 16, 1
    dd 0xd6100008, 0x02052113    ; 047a0: v_bfe_u32 v8, v19, 16, 1
    dd 0xd610000a, 0x02052120    ; 047a8: v_bfe_u32 v10, v32, 16, 1
    dd 0xd610000c, 0x0205210b    ; 047b0: v_bfe_u32 v12, v11, 16, 1
    dd 0xd610000e, 0x0205211e    ; 047b8: v_bfe_u32 v14, v30, 16, 1
    dd 0xcc294218, 0x5a023910    ; 047c0: v_pk_add_f32 v[24:25], v[16:17], v[28:29] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294010, 0x1a023910    ; 047c8: v_pk_add_f32 v[16:17], v[16:17], v[28:29]
    dd 0xd6100012, 0x02052107    ; 047d0: v_bfe_u32 v18, v7, 16, 1
    dd 0xd6100017, 0x02052126    ; 047d8: v_bfe_u32 v23, v38, 16, 1
    dd 0xd6550006, 0x03fe0d1a, 0x00007fff    ; 047e0: v_add3_u32 v6, v26, v6, 0x7fff
    dd 0xd6100010, 0x0205210f    ; 047ec: v_bfe_u32 v16, v15, 16, 1
    dd 0xd6100019, 0x02052122    ; 047f4: v_bfe_u32 v25, v34, 16, 1
    dd 0xd655000e, 0x03fe1d1e, 0x00007fff    ; 047fc: v_add3_u32 v14, v30, v14, 0x7fff
    dd 0xd655000b, 0x03fe190b, 0x00007fff    ; 04808: v_add3_u32 v11, v11, v12, 0x7fff
    dd 0xd655000a, 0x03fe1520, 0x00007fff    ; 04814: v_add3_u32 v10, v32, v10, 0x7fff
    dd 0xd6550008, 0x03fe1113, 0x00007fff    ; 04820: v_add3_u32 v8, v19, v8, 0x7fff
    dd 0xd610000c, 0x02052111    ; 0482c: v_bfe_u32 v12, v17, 16, 1
    dd 0xd610001a, 0x02052118    ; 04834: v_bfe_u32 v26, v24, 16, 1
    dd 0xd610001b, 0x0205210d    ; 0483c: v_bfe_u32 v27, v13, 16, 1
    dd 0xd610001c, 0x02052116    ; 04844: v_bfe_u32 v28, v22, 16, 1
    dd 0xd610001d, 0x02052109    ; 0484c: v_bfe_u32 v29, v9, 16, 1
    dd 0xd610001e, 0x02052124    ; 04854: v_bfe_u32 v30, v36, 16, 1
    dd 0xd6550017, 0x03fe2f26, 0x00007fff    ; 0485c: v_add3_u32 v23, v38, v23, 0x7fff
    dd 0xd6550007, 0x03fe2507, 0x00007fff    ; 04868: v_add3_u32 v7, v7, v18, 0x7fff
    dd 0xd6550019, 0x03fe3322, 0x00007fff    ; 04874: v_add3_u32 v25, v34, v25, 0x7fff
    dd 0xd655000f, 0x03fe210f, 0x00007fff    ; 04880: v_add3_u32 v15, v15, v16, 0x7fff
    dd 0x362610ff, 0xffff0000    ; 0488c: v_and_b32_e32 v19, 0xffff0000, v8
    dd 0x362414ff, 0xffff0000    ; 04894: v_and_b32_e32 v18, 0xffff0000, v10
    dd 0x36141cff, 0xffff0000    ; 0489c: v_and_b32_e32 v10, 0xffff0000, v14
    dd 0xd6550008, 0x03fe3d24, 0x00007fff    ; 048a4: v_add3_u32 v8, v36, v30, 0x7fff
    dd 0xd6550009, 0x03fe3b09, 0x00007fff    ; 048b0: v_add3_u32 v9, v9, v29, 0x7fff
    dd 0xd655000c, 0x03fe1911, 0x00007fff    ; 048bc: v_add3_u32 v12, v17, v12, 0x7fff
    dd 0xd655000e, 0x03fe3518, 0x00007fff    ; 048c8: v_add3_u32 v14, v24, v26, 0x7fff
    dd 0xd655000d, 0x03fe370d, 0x00007fff    ; 048d4: v_add3_u32 v13, v13, v27, 0x7fff
    dd 0xd6550016, 0x03fe3916, 0x00007fff    ; 048e0: v_add3_u32 v22, v22, v28, 0x7fff
    dd 0x36080cff, 0xffff0000    ; 048ec: v_and_b32_e32 v4, 0xffff0000, v6
    dd 0x361616ff, 0xffff0000    ; 048f4: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0x360e0eff, 0xffff0000    ; 048fc: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x360c2eff, 0xffff0000    ; 04904: v_and_b32_e32 v6, 0xffff0000, v23
    dd 0x361e1eff, 0xffff0000    ; 0490c: v_and_b32_e32 v15, 0xffff0000, v15
    dd 0x362218ff, 0xffff0000    ; 04914: v_and_b32_e32 v17, 0xffff0000, v12
    dd 0x36201cff, 0xffff0000    ; 0491c: v_and_b32_e32 v16, 0xffff0000, v14
    dd 0x361a1aff, 0xffff0000    ; 04924: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0x36182cff, 0xffff0000    ; 0492c: v_and_b32_e32 v12, 0xffff0000, v22
    dd 0x361212ff, 0xffff0000    ; 04934: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361010ff, 0xffff0000    ; 0493c: v_and_b32_e32 v8, 0xffff0000, v8
    dd 0x361c32ff, 0xffff0000    ; 04944: v_and_b32_e32 v14, 0xffff0000, v25
    dd 0xd62a0516, 0x04390104    ; 0494c: v_max3_num_f32 v22, |v4|, 0, |v14|
    dd 0xca100104, 0x18180106    ; 04954: v_dual_mov_b32 v24, v4 :: v_dual_mov_b32 v25, v6
    dd 0xd60b001c, 0x0015fff7, 0x00000090    ; 0495c: v_mad_u32_u24 v28, v247, 0x90, s5
    dd 0xca10010a, 0x1a1a0112    ; 04968: v_dual_mov_b32 v26, v10 :: v_dual_mov_b32 v27, v18
    dd 0xd62a0616, 0x043e0b16    ; 04970: v_max3_num_f32 v22, v22, |v5|, |v15|
    dd 0xca100108, 0x1f20010c    ; 04978: v_dual_mov_b32 v31, v8 :: v_dual_mov_b32 v32, v12
    dd 0x7f3a3880    ; 04980: v_mov_b16_e32 v29.h, 0
    dd 0xbe8900ff, 0xc3e00000    ; 04984: s_mov_b32 s9, 0xc3e00000
    dd 0xd62a0616, 0x04220d16    ; 0498c: v_max3_num_f32 v22, v22, |v6|, |v8|
    dd 0xcf20810f, 0x0000010e, 0x1e000008    ; 04994: v_dual_mov_b32 v8, v15 :: v_dual_mov_b32 v30, v14
    dd 0x7e44399d    ; 049a0: v_mov_b16_e32 v34.l, v29.h
    dd 0x7f44399d    ; 049a4: v_mov_b16_e32 v34.h, v29.h
    dd 0xd62a0616, 0x04260f16    ; 049a8: v_max3_num_f32 v22, v22, |v7|, |v9|
    dd 0x7e46399d    ; 049b0: v_mov_b16_e32 v35.l, v29.h
    dd 0x7f46399d    ; 049b4: v_mov_b16_e32 v35.h, v29.h
    dd 0x7e3a399d    ; 049b8: v_mov_b16_e32 v29.l, v29.h
    dd 0xd62a0616, 0x04321516    ; 049bc: v_max3_num_f32 v22, v22, |v10|, |v12|
    dd 0xd62a0616, 0x04361716    ; 049c4: v_max3_num_f32 v22, v22, |v11|, |v13|
    dd 0xd62a0616, 0x04422516    ; 049cc: v_max3_num_f32 v22, v22, |v18|, |v16|
    dd 0x7e24030b    ; 049d4: v_mov_b32_e32 v18, v11
    dd 0xd62a0616, 0x04462716    ; 049d8: v_max3_num_f32 v22, v22, |v19|, |v17|
    dd 0xd6730017, 0x02812116    ; 049e0: v_permlane_xor_b32 v23, v22, 16, 32
    dd 0xd62a0004, 0x03fe2f16, 0x38d1b717    ; 049e8: v_max3_num_f32 v4, v22, v23, 0x38d1b717
    dd 0x4a2c2b1c    ; 049f4: v_add_nc_u32_e32 v22, v28, v21
    dd 0x7e38399d    ; 049f8: v_mov_b16_e32 v28.l, v29.h
    dd 0x7f38399d    ; 049fc: v_mov_b16_e32 v28.h, v29.h
    dd 0xc8d008ff, 0x04200110, 0x3b124925    ; 04a00: v_dual_mul_f32 v4, 0x3b124925, v4 :: v_dual_mov_b32 v33, v16
    dd 0xbe8a00ff, 0x007fffff    ; 04a0c: s_mov_b32 s10, 0x7fffff
    dd 0xcf21010d, 0x0000000a, 0x04000410    ; 04a14: v_dual_mov_b32 v16, v13 :: v_dual_add_nc_u32 v4, s10, v4
    dd 0x360c08ff, 0xff800000    ; 04a20: v_and_b32_e32 v6, 0xff800000, v4
    dd 0xbe8a00ff, 0x7f000000    ; 04a28: s_mov_b32 s10, 0x7f000000
    dd 0xcf50800a, 0x00060105, 0x0600000a    ; 04a30: v_dual_sub_nc_u32 v10, s10, v6 :: v_dual_mov_b32 v6, v5
    dd 0xcc28400c, 0x0a021518    ; 04a3c: v_pk_mul_f32 v[12:13], v[24:25], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284006, 0x0a021506    ; 04a44: v_pk_mul_f32 v[6:7], v[6:7], v[10:11] op_sel_hi:[1,0]
    dd 0xcc28400e, 0x0a02151a    ; 04a4c: v_pk_mul_f32 v[14:15], v[26:27], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284012, 0x0a021512    ; 04a54: v_pk_mul_f32 v[18:19], v[18:19], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a02151e    ; 04a5c: v_pk_mul_f32 v[24:25], v[30:31], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284008, 0x0a021508    ; 04a64: v_pk_mul_f32 v[8:9], v[8:9], v[10:11] op_sel_hi:[1,0]
    dd 0xcc28401a, 0x0a021520    ; 04a6c: v_pk_mul_f32 v[26:27], v[32:33], v[10:11] op_sel_hi:[1,0]
    dd 0xcc28400a, 0x0a021510    ; 04a74: v_pk_mul_f32 v[10:11], v[16:17], v[10:11] op_sel_hi:[1,0]
    dd 0xd6310005, 0x03fc130d, 0x43e00000    ; 04a7c: v_med3_num_f32 v5, v13, s9, 0x43e00000
    dd 0xd631000c, 0x03fc130c, 0x43e00000    ; 04a88: v_med3_num_f32 v12, v12, s9, 0x43e00000
    dd 0xd6310007, 0x03fc1307, 0x43e00000    ; 04a94: v_med3_num_f32 v7, v7, s9, 0x43e00000
    dd 0xd6310006, 0x03fc1306, 0x43e00000    ; 04aa0: v_med3_num_f32 v6, v6, s9, 0x43e00000
    dd 0xd631000d, 0x03fc130f, 0x43e00000    ; 04aac: v_med3_num_f32 v13, v15, s9, 0x43e00000
    dd 0xd631000e, 0x03fc130e, 0x43e00000    ; 04ab8: v_med3_num_f32 v14, v14, s9, 0x43e00000
    dd 0xd631000f, 0x03fc1313, 0x43e00000    ; 04ac4: v_med3_num_f32 v15, v19, s9, 0x43e00000
    dd 0xd6310010, 0x03fc1312, 0x43e00000    ; 04ad0: v_med3_num_f32 v16, v18, s9, 0x43e00000
    dd 0xd6310011, 0x03fc1319, 0x43e00000    ; 04adc: v_med3_num_f32 v17, v25, s9, 0x43e00000
    dd 0xd6310012, 0x03fc1318, 0x43e00000    ; 04ae8: v_med3_num_f32 v18, v24, s9, 0x43e00000
    dd 0xd6310009, 0x03fc1309, 0x43e00000    ; 04af4: v_med3_num_f32 v9, v9, s9, 0x43e00000
    dd 0xd6310008, 0x03fc1308, 0x43e00000    ; 04b00: v_med3_num_f32 v8, v8, s9, 0x43e00000
    dd 0xd6310013, 0x03fc131b, 0x43e00000    ; 04b0c: v_med3_num_f32 v19, v27, s9, 0x43e00000
    dd 0xd6310017, 0x03fc131a, 0x43e00000    ; 04b18: v_med3_num_f32 v23, v26, s9, 0x43e00000
    dd 0xd631000b, 0x03fc130b, 0x43e00000    ; 04b24: v_med3_num_f32 v11, v11, s9, 0x43e00000
    dd 0xd631000a, 0x03fc130a, 0x43e00000    ; 04b30: v_med3_num_f32 v10, v10, s9, 0x43e00000
    dd 0xd7690022, 0x02020d0c    ; 04b3c: v_cvt_pk_fp8_f32 v34.l, v12, v6
    dd 0xd7694022, 0x02020f05    ; 04b44: v_cvt_pk_fp8_f32 v34.h, v5, v7 op_sel:[0,0,1]
    dd 0xd7690023, 0x0202210e    ; 04b4c: v_cvt_pk_fp8_f32 v35.l, v14, v16
    dd 0xd7694023, 0x02021f0d    ; 04b54: v_cvt_pk_fp8_f32 v35.h, v13, v15 op_sel:[0,0,1]
    dd 0xd769001c, 0x02021112    ; 04b5c: v_cvt_pk_fp8_f32 v28.l, v18, v8
    dd 0xd769401c, 0x02021311    ; 04b64: v_cvt_pk_fp8_f32 v28.h, v17, v9 op_sel:[0,0,1]
    dd 0xd769001d, 0x02021517    ; 04b6c: v_cvt_pk_fp8_f32 v29.l, v23, v10
    dd 0xd769401d, 0x02021713    ; 04b74: v_cvt_pk_fp8_f32 v29.h, v19, v11 op_sel:[0,0,1]
    dd 0xd6460017, 0x001d05f7    ; 04b7c: v_lshl_add_u32 v23, v247, 2, s7
    dd 0xd9380200, 0x001c2216    ; 04b84: ds_store_2addr_b64 v22, v[34:35], v[28:29] offset1:2
    dd 0xbe89206a    ; 04b8c: s_and_saveexec_b32 s9, vcc_lo
    dd 0x32080897    ; 04b90: v_lshrrev_b32_e32 v4, 23, v4
    dd 0xd8784800, 0x00000417    ; 04b94: ds_store_b8 v23, v4 offset:18432
    dd 0x8c7e097e    ; 04b9c: s_or_b32 exec_lo, exec_lo, s9
    dd 0xd6100005, 0x020521da    ; 04ba0: v_bfe_u32 v5, v218, 16, 1
    dd 0xd6100006, 0x020521e3    ; 04ba8: v_bfe_u32 v6, v227, 16, 1
    dd 0xd6100007, 0x020521db    ; 04bb0: v_bfe_u32 v7, v219, 16, 1
    dd 0xd6100008, 0x020521e4    ; 04bb8: v_bfe_u32 v8, v228, 16, 1
    dd 0xd6100009, 0x020521dc    ; 04bc0: v_bfe_u32 v9, v220, 16, 1
    dd 0xd610000b, 0x020521de    ; 04bc8: v_bfe_u32 v11, v222, 16, 1
    dd 0xd610000c, 0x020521e7    ; 04bd0: v_bfe_u32 v12, v231, 16, 1
    dd 0xd6550005, 0x03fe0bda, 0x00007fff    ; 04bd8: v_add3_u32 v5, v218, v5, 0x7fff
    dd 0xd6550006, 0x03fe0de3, 0x00007fff    ; 04be4: v_add3_u32 v6, v227, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fdb, 0x00007fff    ; 04bf0: v_add3_u32 v7, v219, v7, 0x7fff
    dd 0xd6550008, 0x03fe11e4, 0x00007fff    ; 04bfc: v_add3_u32 v8, v228, v8, 0x7fff
    dd 0xd6550009, 0x03fe13dc, 0x00007fff    ; 04c08: v_add3_u32 v9, v220, v9, 0x7fff
    dd 0xd655000b, 0x03fe17de, 0x00007fff    ; 04c14: v_add3_u32 v11, v222, v11, 0x7fff
    dd 0xd655000d, 0x03fe19e7, 0x00007fff    ; 04c20: v_add3_u32 v13, v231, v12, 0x7fff
    dd 0xd6100004, 0x020521e2    ; 04c2c: v_bfe_u32 v4, v226, 16, 1
    dd 0x361c0aff, 0xffff0000    ; 04c34: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x360a0cff, 0xffff0000    ; 04c3c: v_and_b32_e32 v5, 0xffff0000, v6
    dd 0x361e0eff, 0xffff0000    ; 04c44: v_and_b32_e32 v15, 0xffff0000, v7
    dd 0x360c10ff, 0xffff0000    ; 04c4c: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0x361012ff, 0xffff0000    ; 04c54: v_and_b32_e32 v8, 0xffff0000, v9
    dd 0xd6100007, 0x020521e5    ; 04c5c: v_bfe_u32 v7, v229, 16, 1
    dd 0xd6100009, 0x020521dd    ; 04c64: v_bfe_u32 v9, v221, 16, 1
    dd 0xd610000a, 0x020521e6    ; 04c6c: v_bfe_u32 v10, v230, 16, 1
    dd 0x361816ff, 0xffff0000    ; 04c74: v_and_b32_e32 v12, 0xffff0000, v11
    dd 0x36161aff, 0xffff0000    ; 04c7c: v_and_b32_e32 v11, 0xffff0000, v13
    dd 0xd610000d, 0x020521df    ; 04c84: v_bfe_u32 v13, v223, 16, 1
    dd 0xd6100010, 0x020521e8    ; 04c8c: v_bfe_u32 v16, v232, 16, 1
    dd 0xd6100011, 0x020521e0    ; 04c94: v_bfe_u32 v17, v224, 16, 1
    dd 0xd6100012, 0x020521e9    ; 04c9c: v_bfe_u32 v18, v233, 16, 1
    dd 0xd6100013, 0x020521e1    ; 04ca4: v_bfe_u32 v19, v225, 16, 1
    dd 0xd6550004, 0x03fe09e2, 0x00007fff    ; 04cac: v_add3_u32 v4, v226, v4, 0x7fff
    dd 0xd6550007, 0x03fe0fe5, 0x00007fff    ; 04cb8: v_add3_u32 v7, v229, v7, 0x7fff
    dd 0xd6550009, 0x03fe13dd, 0x00007fff    ; 04cc4: v_add3_u32 v9, v221, v9, 0x7fff
    dd 0xd655000a, 0x03fe15e6, 0x00007fff    ; 04cd0: v_add3_u32 v10, v230, v10, 0x7fff
    dd 0xd655000d, 0x03fe1bdf, 0x00007fff    ; 04cdc: v_add3_u32 v13, v223, v13, 0x7fff
    dd 0xd6550010, 0x03fe21e8, 0x00007fff    ; 04ce8: v_add3_u32 v16, v232, v16, 0x7fff
    dd 0xd6550011, 0x03fe23e0, 0x00007fff    ; 04cf4: v_add3_u32 v17, v224, v17, 0x7fff
    dd 0xd6550018, 0x03fe25e9, 0x00007fff    ; 04d00: v_add3_u32 v24, v233, v18, 0x7fff
    dd 0xd6550019, 0x03fe27e1, 0x00007fff    ; 04d0c: v_add3_u32 v25, v225, v19, 0x7fff
    dd 0x360808ff, 0xffff0000    ; 04d18: v_and_b32_e32 v4, 0xffff0000, v4
    dd 0x360e0eff, 0xffff0000    ; 04d20: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x361212ff, 0xffff0000    ; 04d28: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361414ff, 0xffff0000    ; 04d30: v_and_b32_e32 v10, 0xffff0000, v10
    dd 0x361a1aff, 0xffff0000    ; 04d38: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0x362420ff, 0xffff0000    ; 04d40: v_and_b32_e32 v18, 0xffff0000, v16
    dd 0x362022ff, 0xffff0000    ; 04d48: v_and_b32_e32 v16, 0xffff0000, v17
    dd 0x362630ff, 0xffff0000    ; 04d50: v_and_b32_e32 v19, 0xffff0000, v24
    dd 0x362232ff, 0xffff0000    ; 04d58: v_and_b32_e32 v17, 0xffff0000, v25
    dd 0x8b097e03    ; 04d60: s_and_b32 s9, s3, exec_lo
    dd 0x98098081    ; 04d64: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 04d68: s_cmp_lg_u32 s9, 1
    dd 0xbfa20100    ; 04d6c: s_cbranch_scc1 256
    dd 0x8109a002    ; 04d70: s_add_co_i32 s9, s2, 32
    dd 0x9309ff09, 0x00040005    ; 04d74: s_bfe_u32 s9, s9, 0x40005
    dd 0xbf0a8e09    ; 04d7c: s_cmp_lt_u32 s9, 14
    dd 0xbfa200fb    ; 04d80: s_cbranch_scc1 251
    dd 0x84098409    ; 04d84: s_lshl_b32 s9, s9, 4
    dd 0xca10010e, 0x2d2e0107    ; 04d88: v_dual_mov_b32 v45, v14 :: v_dual_mov_b32 v46, v7
    dd 0xd6470020, 0x02062809    ; 04d90: v_add_lshl_u32 v32, s9, v20, 1
    dd 0xca100080, 0x21300109    ; 04d98: v_dual_mov_b32 v33, 0 :: v_dual_mov_b32 v48, v9
    dd 0xcf20810b, 0x0000010d, 0x34000032    ; 04da0: v_dual_mov_b32 v50, v11 :: v_dual_mov_b32 v52, v13
    dd 0xca2c0113, 0x3618409f    ; 04dac: v_dual_mov_b32 v54, v19 :: v_dual_ashrrev_i32 v25, 31, v32
    dd 0x7e300320    ; 04db4: v_mov_b32_e32 v24, v32
    dd 0xd652001c, 0x04090520    ; 04db8: v_lshl_add_u64 v[28:29], v[32:33], 2, v[2:3]
    dd 0xcf408090, 0x0020010f, 0x2c000020    ; 04dc0: v_dual_add_nc_u32 v32, 16, v32 :: v_dual_mov_b32 v44, v15
    dd 0xd6520022, 0x04090518    ; 04dcc: v_lshl_add_u64 v[34:35], v[24:25], 2, v[2:3]
    dd 0xbf850001    ; 04dd4: s_clause 0x1
    dd 0xee05007c, 0x00000028, 0x0000001c    ; 04dd8: global_load_b32 v40, v[28:29], off
    dd 0xee05c07c, 0x00000018, 0x00000422    ; 04de4: global_load_b128 v[24:27], v[34:35], off offset:4
    dd 0xd6520024, 0x04090520    ; 04df0: v_lshl_add_u64 v[36:37], v[32:33], 2, v[2:3]
    dd 0x3442409f    ; 04df8: v_ashrrev_i32_e32 v33, 31, v32
    dd 0xbf850001    ; 04dfc: s_clause 0x1
    dd 0xee05807c, 0x0000001c, 0x00001422    ; 04e00: global_load_b96 v[28:30], v[34:35], off offset:20
    dd 0xee05007c, 0x0000002a, 0x00000024    ; 04e0c: global_load_b32 v42, v[36:37], off
    dd 0x7e700311    ; 04e18: v_mov_b32_e32 v56, v17
    dd 0xd6520002, 0x04090520    ; 04e1c: v_lshl_add_u64 v[2:3], v[32:33], 2, v[2:3]
    dd 0xbf850001    ; 04e24: s_clause 0x1
    dd 0xee05c07c, 0x00000020, 0x00000402    ; 04e28: global_load_b128 v[32:35], v[2:3], off offset:4
    dd 0xee05807c, 0x00000024, 0x00001402    ; 04e34: global_load_b96 v[36:38], v[2:3], off offset:20
    dd 0xbfc50000    ; 04e40: s_wait_xcnt 0x0
    dd 0xca100105, 0x02020104    ; 04e44: v_dual_mov_b32 v2, v5 :: v_dual_mov_b32 v3, v4
    dd 0xbfc00005    ; 04e4c: s_wait_loadcnt 0x5
    dd 0xcc284004, 0x12020928    ; 04e50: v_pk_mul_f32 v[4:5], v[40:41], v[4:5] op_sel_hi:[0,1]
    dd 0xbfc00004    ; 04e58: s_wait_loadcnt 0x4
    dd 0xcc284002, 0x12020518    ; 04e5c: v_pk_mul_f32 v[2:3], v[24:25], v[2:3] op_sel_hi:[0,1]
    dd 0xca100119, 0x2828011a    ; 04e64: v_dual_mov_b32 v40, v25 :: v_dual_mov_b32 v41, v26
    dd 0xbfc00003    ; 04e6c: s_wait_loadcnt 0x3
    dd 0xca10011b, 0x3a3a011c    ; 04e70: v_dual_mov_b32 v58, v27 :: v_dual_mov_b32 v59, v28
    dd 0xca10011d, 0x3c3c011e    ; 04e78: v_dual_mov_b32 v60, v29 :: v_dual_mov_b32 v61, v30
    dd 0xcf20811a, 0x0000011c, 0x1a000018    ; 04e80: v_dual_mov_b32 v24, v26 :: v_dual_mov_b32 v26, v28
    dd 0x7e3e031d    ; 04e8c: v_mov_b32_e32 v31, v29
    dd 0xcc29421c, 0x5a020504    ; 04e90: v_pk_add_f32 v[28:29], v[4:5], v[2:3] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294002, 0x1a020504    ; 04e98: v_pk_add_f32 v[2:3], v[4:5], v[2:3]
    dd 0xbfc00001    ; 04ea0: s_wait_loadcnt 0x1
    dd 0xca100121, 0x04040122    ; 04ea4: v_dual_mov_b32 v4, v33 :: v_dual_mov_b32 v5, v34
    dd 0xcc28402c, 0x12025920    ; 04eac: v_pk_mul_f32 v[44:45], v[32:33], v[44:45] op_sel_hi:[0,1]
    dd 0xbfc00000    ; 04eb4: s_wait_loadcnt 0x0
    dd 0xcf208122, 0x00000124, 0x22000020    ; 04eb8: v_dual_mov_b32 v32, v34 :: v_dual_mov_b32 v34, v36
    dd 0xcc284006, 0x0a020d28    ; 04ec4: v_pk_mul_f32 v[6:7], v[40:41], v[6:7] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a025d18    ; 04ecc: v_pk_mul_f32 v[24:25], v[24:25], v[46:47] op_sel_hi:[1,0]
    dd 0xcc28400a, 0x0a02153a    ; 04ed4: v_pk_mul_f32 v[10:11], v[58:59], v[10:11] op_sel_hi:[1,0]
    dd 0xcc28401a, 0x0a02651a    ; 04edc: v_pk_mul_f32 v[26:27], v[26:27], v[50:51] op_sel_hi:[1,0]
    dd 0xcc284012, 0x0a02253c    ; 04ee4: v_pk_mul_f32 v[18:19], v[60:61], v[18:19] op_sel_hi:[1,0]
    dd 0xcc28401e, 0x0a026d1e    ; 04eec: v_pk_mul_f32 v[30:31], v[30:31], v[54:55] op_sel_hi:[1,0]
    dd 0xcc284004, 0x0a021104    ; 04ef4: v_pk_mul_f32 v[4:5], v[4:5], v[8:9] op_sel_hi:[1,0]
    dd 0xcc284008, 0x0a026120    ; 04efc: v_pk_mul_f32 v[8:9], v[32:33], v[48:49] op_sel_hi:[1,0]
    dd 0xcc294228, 0x5a023106    ; 04f04: v_pk_add_f32 v[40:41], v[6:7], v[24:25] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294006, 0x1a023106    ; 04f0c: v_pk_add_f32 v[6:7], v[6:7], v[24:25]
    dd 0xcc294218, 0x5a02350a    ; 04f14: v_pk_add_f32 v[24:25], v[10:11], v[26:27] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400a, 0x1a02350a    ; 04f1c: v_pk_add_f32 v[10:11], v[10:11], v[26:27]
    dd 0xcc294220, 0x5a023d12    ; 04f24: v_pk_add_f32 v[32:33], v[18:19], v[30:31] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xd6100002, 0x02052103    ; 04f2c: v_bfe_u32 v2, v3, 16, 1
    dd 0xcc28400e, 0x12021d2a    ; 04f34: v_pk_mul_f32 v[14:15], v[42:43], v[14:15] op_sel_hi:[0,1]
    dd 0xca100123, 0x2a2a0124    ; 04f3c: v_dual_mov_b32 v42, v35 :: v_dual_mov_b32 v43, v36
    dd 0xcc28401a, 0x0a026922    ; 04f44: v_pk_mul_f32 v[26:27], v[34:35], v[52:53] op_sel_hi:[1,0]
    dd 0xcc294012, 0x1a023d12    ; 04f4c: v_pk_add_f32 v[18:19], v[18:19], v[30:31]
    dd 0xcc294222, 0x5a021104    ; 04f54: v_pk_add_f32 v[34:35], v[4:5], v[8:9] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294008, 0x1a021104    ; 04f5c: v_pk_add_f32 v[8:9], v[4:5], v[8:9]
    dd 0xca100125, 0x3e3e0126    ; 04f64: v_dual_mov_b32 v62, v37 :: v_dual_mov_b32 v63, v38
    dd 0xd6100005, 0x02052120    ; 04f6c: v_bfe_u32 v5, v32, 16, 1
    dd 0xd6100008, 0x0205210b    ; 04f74: v_bfe_u32 v8, v11, 16, 1
    dd 0xd6550012, 0x03fe0503, 0x00007fff    ; 04f7c: v_add3_u32 v18, v3, v2, 0x7fff
    dd 0x7e4e0325    ; 04f88: v_mov_b32_e32 v39, v37
    dd 0xcc28400c, 0x0a02192a    ; 04f8c: v_pk_mul_f32 v[12:13], v[42:43], v[12:13] op_sel_hi:[1,0]
    dd 0xcc284010, 0x0a02213e    ; 04f94: v_pk_mul_f32 v[16:17], v[62:63], v[16:17] op_sel_hi:[1,0]
    dd 0xd6550008, 0x03fe110b, 0x00007fff    ; 04f9c: v_add3_u32 v8, v11, v8, 0x7fff
    dd 0xd655000b, 0x03fe0b20, 0x00007fff    ; 04fa8: v_add3_u32 v11, v32, v5, 0x7fff
    dd 0x360a24ff, 0xffff0000    ; 04fb4: v_and_b32_e32 v5, 0xffff0000, v18
    dd 0xcc28401e, 0x0a027126    ; 04fbc: v_pk_mul_f32 v[30:31], v[38:39], v[56:57] op_sel_hi:[1,0]
    dd 0xcc294224, 0x5a02590e    ; 04fc4: v_pk_add_f32 v[36:37], v[14:15], v[44:45] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400e, 0x1a02590e    ; 04fcc: v_pk_add_f32 v[14:15], v[14:15], v[44:45]
    dd 0xcc294226, 0x5a02350c    ; 04fd4: v_pk_add_f32 v[38:39], v[12:13], v[26:27] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400c, 0x1a02350c    ; 04fdc: v_pk_add_f32 v[12:13], v[12:13], v[26:27]
    dd 0xd6100006, 0x0205211c    ; 04fe4: v_bfe_u32 v6, v28, 16, 1
    dd 0xd6100004, 0x02052113    ; 04fec: v_bfe_u32 v4, v19, 16, 1
    dd 0xd610000a, 0x02052118    ; 04ff4: v_bfe_u32 v10, v24, 16, 1
    dd 0xd610000c, 0x02052107    ; 04ffc: v_bfe_u32 v12, v7, 16, 1
    dd 0xd610000e, 0x02052128    ; 05004: v_bfe_u32 v14, v40, 16, 1
    dd 0xcc294202, 0x5a023d10    ; 0500c: v_pk_add_f32 v[2:3], v[16:17], v[30:31] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294010, 0x1a023d10    ; 05014: v_pk_add_f32 v[16:17], v[16:17], v[30:31]
    dd 0xd6550006, 0x03fe0d1c, 0x00007fff    ; 0501c: v_add3_u32 v6, v28, v6, 0x7fff
    dd 0xd6100003, 0x0205210f    ; 05028: v_bfe_u32 v3, v15, 16, 1
    dd 0xd6100010, 0x02052124    ; 05030: v_bfe_u32 v16, v36, 16, 1
    dd 0xd655000e, 0x03fe1d28, 0x00007fff    ; 05038: v_add3_u32 v14, v40, v14, 0x7fff
    dd 0xd6550007, 0x03fe1907, 0x00007fff    ; 05044: v_add3_u32 v7, v7, v12, 0x7fff
    dd 0xd655000a, 0x03fe1518, 0x00007fff    ; 05050: v_add3_u32 v10, v24, v10, 0x7fff
    dd 0xd655000c, 0x03fe0913, 0x00007fff    ; 0505c: v_add3_u32 v12, v19, v4, 0x7fff
    dd 0xd6100018, 0x02052111    ; 05068: v_bfe_u32 v24, v17, 16, 1
    dd 0xd6100019, 0x02052102    ; 05070: v_bfe_u32 v25, v2, 16, 1
    dd 0xd610001a, 0x0205210d    ; 05078: v_bfe_u32 v26, v13, 16, 1
    dd 0xd610001b, 0x02052126    ; 05080: v_bfe_u32 v27, v38, 16, 1
    dd 0xd610001c, 0x02052109    ; 05088: v_bfe_u32 v28, v9, 16, 1
    dd 0xd610001d, 0x02052122    ; 05090: v_bfe_u32 v29, v34, 16, 1
    dd 0x36080cff, 0xffff0000    ; 05098: v_and_b32_e32 v4, 0xffff0000, v6
    dd 0xd655001e, 0x03fe2124, 0x00007fff    ; 050a0: v_add3_u32 v30, v36, v16, 0x7fff
    dd 0xd6550003, 0x03fe070f, 0x00007fff    ; 050ac: v_add3_u32 v3, v15, v3, 0x7fff
    dd 0x362618ff, 0xffff0000    ; 050b8: v_and_b32_e32 v19, 0xffff0000, v12
    dd 0x362416ff, 0xffff0000    ; 050c0: v_and_b32_e32 v18, 0xffff0000, v11
    dd 0x361610ff, 0xffff0000    ; 050c8: v_and_b32_e32 v11, 0xffff0000, v8
    dd 0x360c1cff, 0xffff0000    ; 050d0: v_and_b32_e32 v6, 0xffff0000, v14
    dd 0xd6550008, 0x03fe3b22, 0x00007fff    ; 050d8: v_add3_u32 v8, v34, v29, 0x7fff
    dd 0xd6550009, 0x03fe3909, 0x00007fff    ; 050e4: v_add3_u32 v9, v9, v28, 0x7fff
    dd 0xd655000c, 0x03fe3111, 0x00007fff    ; 050f0: v_add3_u32 v12, v17, v24, 0x7fff
    dd 0xd6550002, 0x03fe3302, 0x00007fff    ; 050fc: v_add3_u32 v2, v2, v25, 0x7fff
    dd 0xd655000d, 0x03fe350d, 0x00007fff    ; 05108: v_add3_u32 v13, v13, v26, 0x7fff
    dd 0xd655000e, 0x03fe3726, 0x00007fff    ; 05114: v_add3_u32 v14, v38, v27, 0x7fff
    dd 0x361414ff, 0xffff0000    ; 05120: v_and_b32_e32 v10, 0xffff0000, v10
    dd 0x360e0eff, 0xffff0000    ; 05128: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x361e06ff, 0xffff0000    ; 05130: v_and_b32_e32 v15, 0xffff0000, v3
    dd 0x362218ff, 0xffff0000    ; 05138: v_and_b32_e32 v17, 0xffff0000, v12
    dd 0x362004ff, 0xffff0000    ; 05140: v_and_b32_e32 v16, 0xffff0000, v2
    dd 0x361a1aff, 0xffff0000    ; 05148: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0x36181cff, 0xffff0000    ; 05150: v_and_b32_e32 v12, 0xffff0000, v14
    dd 0x361212ff, 0xffff0000    ; 05158: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361010ff, 0xffff0000    ; 05160: v_and_b32_e32 v8, 0xffff0000, v8
    dd 0x361c3cff, 0xffff0000    ; 05168: v_and_b32_e32 v14, 0xffff0000, v30
    dd 0xd62a0502, 0x04390104    ; 05170: v_max3_num_f32 v2, |v4|, 0, |v14|
    dd 0xca100104, 0x18180106    ; 05178: v_dual_mov_b32 v24, v4 :: v_dual_mov_b32 v25, v6
    dd 0xca10010a, 0x1a1a0112    ; 05180: v_dual_mov_b32 v26, v10 :: v_dual_mov_b32 v27, v18
    dd 0xd62a0602, 0x043e0b02    ; 05188: v_max3_num_f32 v2, v2, |v5|, |v15|
    dd 0xca100108, 0x1f20010c    ; 05190: v_dual_mov_b32 v31, v8 :: v_dual_mov_b32 v32, v12
    dd 0x7f3a3880    ; 05198: v_mov_b16_e32 v29.h, 0
    dd 0xbe8900ff, 0xc3e00000    ; 0519c: s_mov_b32 s9, 0xc3e00000
    dd 0xd62a0602, 0x04220d02    ; 051a4: v_max3_num_f32 v2, v2, |v6|, |v8|
    dd 0xca10010e, 0x1e200110    ; 051ac: v_dual_mov_b32 v30, v14 :: v_dual_mov_b32 v33, v16
    dd 0x7e44399d    ; 051b4: v_mov_b16_e32 v34.l, v29.h
    dd 0x7f44399d    ; 051b8: v_mov_b16_e32 v34.h, v29.h
    dd 0xd62a0602, 0x04260f02    ; 051bc: v_max3_num_f32 v2, v2, |v7|, |v9|
    dd 0x7e46399d    ; 051c4: v_mov_b16_e32 v35.l, v29.h
    dd 0x7f46399d    ; 051c8: v_mov_b16_e32 v35.h, v29.h
    dd 0x7e38399d    ; 051cc: v_mov_b16_e32 v28.l, v29.h
    dd 0x7f38399d    ; 051d0: v_mov_b16_e32 v28.h, v29.h
    dd 0xd62a0602, 0x04321502    ; 051d4: v_max3_num_f32 v2, v2, |v10|, |v12|
    dd 0x7e3a399d    ; 051dc: v_mov_b16_e32 v29.l, v29.h
    dd 0xcf208105, 0x0000010f, 0x08000006    ; 051e0: v_dual_mov_b32 v6, v5 :: v_dual_mov_b32 v8, v15
    dd 0xd62a0602, 0x04361702    ; 051ec: v_max3_num_f32 v2, v2, |v11|, |v13|
    dd 0xd62a0602, 0x04422502    ; 051f4: v_max3_num_f32 v2, v2, |v18|, |v16|
    dd 0xcf20810b, 0x0000010d, 0x10000012    ; 051fc: v_dual_mov_b32 v18, v11 :: v_dual_mov_b32 v16, v13
    dd 0xd62a0602, 0x04462702    ; 05208: v_max3_num_f32 v2, v2, |v19|, |v17|
    dd 0xd6730003, 0x02812102    ; 05210: v_permlane_xor_b32 v3, v2, 16, 32
    dd 0xd62a0002, 0x03fe0702, 0x38d1b717    ; 05218: v_max3_num_f32 v2, v2, v3, 0x38d1b717
    dd 0x100404ff, 0x3b124925    ; 05224: v_mul_f32_e32 v2, 0x3b124925, v2
    dd 0x4a0404ff, 0x007fffff    ; 0522c: v_add_nc_u32_e32 v2, 0x7fffff, v2
    dd 0x360604ff, 0xff800000    ; 05234: v_and_b32_e32 v3, 0xff800000, v2
    dd 0x4c0806ff, 0x7f000000    ; 0523c: v_sub_nc_u32_e32 v4, 0x7f000000, v3
    dd 0xcc28400a, 0x0a020918    ; 05244: v_pk_mul_f32 v[10:11], v[24:25], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284006, 0x0a020906    ; 0524c: v_pk_mul_f32 v[6:7], v[6:7], v[4:5] op_sel_hi:[1,0]
    dd 0xcc28400c, 0x0a02091a    ; 05254: v_pk_mul_f32 v[12:13], v[26:27], v[4:5] op_sel_hi:[1,0]
    dd 0xcc28400e, 0x0a020912    ; 0525c: v_pk_mul_f32 v[14:15], v[18:19], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284012, 0x0a02091e    ; 05264: v_pk_mul_f32 v[18:19], v[30:31], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284008, 0x0a020908    ; 0526c: v_pk_mul_f32 v[8:9], v[8:9], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a020920    ; 05274: v_pk_mul_f32 v[24:25], v[32:33], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284004, 0x0a020910    ; 0527c: v_pk_mul_f32 v[4:5], v[16:17], v[4:5] op_sel_hi:[1,0]
    dd 0xd6310003, 0x03fc130b, 0x43e00000    ; 05284: v_med3_num_f32 v3, v11, s9, 0x43e00000
    dd 0xd631000a, 0x03fc130a, 0x43e00000    ; 05290: v_med3_num_f32 v10, v10, s9, 0x43e00000
    dd 0xd6310007, 0x03fc1307, 0x43e00000    ; 0529c: v_med3_num_f32 v7, v7, s9, 0x43e00000
    dd 0xd6310006, 0x03fc1306, 0x43e00000    ; 052a8: v_med3_num_f32 v6, v6, s9, 0x43e00000
    dd 0xd631000b, 0x03fc130d, 0x43e00000    ; 052b4: v_med3_num_f32 v11, v13, s9, 0x43e00000
    dd 0xd631000c, 0x03fc130c, 0x43e00000    ; 052c0: v_med3_num_f32 v12, v12, s9, 0x43e00000
    dd 0xd631000d, 0x03fc130f, 0x43e00000    ; 052cc: v_med3_num_f32 v13, v15, s9, 0x43e00000
    dd 0xd631000e, 0x03fc130e, 0x43e00000    ; 052d8: v_med3_num_f32 v14, v14, s9, 0x43e00000
    dd 0xd631000f, 0x03fc1313, 0x43e00000    ; 052e4: v_med3_num_f32 v15, v19, s9, 0x43e00000
    dd 0xd6310010, 0x03fc1312, 0x43e00000    ; 052f0: v_med3_num_f32 v16, v18, s9, 0x43e00000
    dd 0xd6310009, 0x03fc1309, 0x43e00000    ; 052fc: v_med3_num_f32 v9, v9, s9, 0x43e00000
    dd 0xd6310008, 0x03fc1308, 0x43e00000    ; 05308: v_med3_num_f32 v8, v8, s9, 0x43e00000
    dd 0xd6310011, 0x03fc1319, 0x43e00000    ; 05314: v_med3_num_f32 v17, v25, s9, 0x43e00000
    dd 0xd6310012, 0x03fc1318, 0x43e00000    ; 05320: v_med3_num_f32 v18, v24, s9, 0x43e00000
    dd 0xd6310005, 0x03fc1305, 0x43e00000    ; 0532c: v_med3_num_f32 v5, v5, s9, 0x43e00000
    dd 0xd6310004, 0x03fc1304, 0x43e00000    ; 05338: v_med3_num_f32 v4, v4, s9, 0x43e00000
    dd 0xd7690022, 0x02020d0a    ; 05344: v_cvt_pk_fp8_f32 v34.l, v10, v6
    dd 0xd7694022, 0x02020f03    ; 0534c: v_cvt_pk_fp8_f32 v34.h, v3, v7 op_sel:[0,0,1]
    dd 0xd7690023, 0x02021d0c    ; 05354: v_cvt_pk_fp8_f32 v35.l, v12, v14
    dd 0xd7694023, 0x02021b0b    ; 0535c: v_cvt_pk_fp8_f32 v35.h, v11, v13 op_sel:[0,0,1]
    dd 0xd769001c, 0x02021110    ; 05364: v_cvt_pk_fp8_f32 v28.l, v16, v8
    dd 0xd769401c, 0x0202130f    ; 0536c: v_cvt_pk_fp8_f32 v28.h, v15, v9 op_sel:[0,0,1]
    dd 0xd769001d, 0x02020912    ; 05374: v_cvt_pk_fp8_f32 v29.l, v18, v4
    dd 0xd769401d, 0x02020b11    ; 0537c: v_cvt_pk_fp8_f32 v29.h, v17, v5 op_sel:[0,0,1]
    dd 0xd9380604, 0x001c2216    ; 05384: ds_store_2addr_b64 v22, v[34:35], v[28:29] offset0:4 offset1:6
    dd 0x8b7e6a7e    ; 0538c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0x32040497    ; 05390: v_lshrrev_b32_e32 v2, 23, v2
    dd 0xd8784801, 0x00000217    ; 05394: ds_store_b8 v23, v2 offset:18433
    dd 0x8c7e007e    ; 0539c: s_or_b32 exec_lo, exec_lo, s0
    dd 0xd6580002, 0x024045f7    ; 053a0: v_or3_b32 v2, v247, s34, 16
    dd 0xd44c0000, 0x0202040e    ; 053a8: v_cmp_gt_u32_e64 s0, s14, v2
    dd 0x8c090006    ; 053b0: s_or_b32 s9, s6, s0
    dd 0xbe802009    ; 053b4: s_and_saveexec_b32 s0, s9
    dd 0xbfa50419    ; 053b8: s_cbranch_execz 1049
    dd 0x7e043a80    ; 053bc: v_mov_b64_e32 v[2:3], 0
    dd 0x8b097e03    ; 053c0: s_and_b32 s9, s3, exec_lo
    dd 0x98098081    ; 053c4: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 053c8: s_cmp_lg_u32 s9, 1
    dd 0xbfa2000a    ; 053cc: s_cbranch_scc1 10
    dd 0xca200080, 0x0303ee22    ; 053d0: v_dual_mov_b32 v3, 0 :: v_dual_add_nc_u32 v2, s34, v247
    dd 0xd6520004, 0x01310502    ; 053d8: v_lshl_add_u64 v[4:5], v[2:3], 2, s[76:77]
    dd 0xee05007c, 0x00000002, 0x00004004    ; 053e0: global_load_b32 v2, v[4:5], off offset:64
    dd 0xbfc00000    ; 053ec: s_wait_loadcnt 0x0
    dd 0x3e040488    ; 053f0: v_lshlrev_b64_e32 v[2:3], 8, v[2:3]
    dd 0x5004041e    ; 053f4: v_add_nc_u64_e32 v[2:3], s[30:31], v[2:3]
    dd 0xd6100005, 0x020521c2    ; 053f8: v_bfe_u32 v5, v194, 16, 1
    dd 0xd6100006, 0x020521d3    ; 05400: v_bfe_u32 v6, v211, 16, 1
    dd 0xd6100007, 0x020521c3    ; 05408: v_bfe_u32 v7, v195, 16, 1
    dd 0xd6100008, 0x020521d4    ; 05410: v_bfe_u32 v8, v212, 16, 1
    dd 0xd6100009, 0x020521c4    ; 05418: v_bfe_u32 v9, v196, 16, 1
    dd 0xd610000b, 0x020521c6    ; 05420: v_bfe_u32 v11, v198, 16, 1
    dd 0xd610000c, 0x020521d7    ; 05428: v_bfe_u32 v12, v215, 16, 1
    dd 0xd6550005, 0x03fe0bc2, 0x00007fff    ; 05430: v_add3_u32 v5, v194, v5, 0x7fff
    dd 0xd6550006, 0x03fe0dd3, 0x00007fff    ; 0543c: v_add3_u32 v6, v211, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fc3, 0x00007fff    ; 05448: v_add3_u32 v7, v195, v7, 0x7fff
    dd 0xd6550008, 0x03fe11d4, 0x00007fff    ; 05454: v_add3_u32 v8, v212, v8, 0x7fff
    dd 0xd6550009, 0x03fe13c4, 0x00007fff    ; 05460: v_add3_u32 v9, v196, v9, 0x7fff
    dd 0xd655000b, 0x03fe17c6, 0x00007fff    ; 0546c: v_add3_u32 v11, v198, v11, 0x7fff
    dd 0xd655000d, 0x03fe19d7, 0x00007fff    ; 05478: v_add3_u32 v13, v215, v12, 0x7fff
    dd 0xd6100004, 0x020521d2    ; 05484: v_bfe_u32 v4, v210, 16, 1
    dd 0x361c0aff, 0xffff0000    ; 0548c: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x360a0cff, 0xffff0000    ; 05494: v_and_b32_e32 v5, 0xffff0000, v6
    dd 0x361e0eff, 0xffff0000    ; 0549c: v_and_b32_e32 v15, 0xffff0000, v7
    dd 0x360c10ff, 0xffff0000    ; 054a4: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0x361012ff, 0xffff0000    ; 054ac: v_and_b32_e32 v8, 0xffff0000, v9
    dd 0xd6100007, 0x020521d5    ; 054b4: v_bfe_u32 v7, v213, 16, 1
    dd 0xd6100009, 0x020521c5    ; 054bc: v_bfe_u32 v9, v197, 16, 1
    dd 0xd610000a, 0x020521d6    ; 054c4: v_bfe_u32 v10, v214, 16, 1
    dd 0x361816ff, 0xffff0000    ; 054cc: v_and_b32_e32 v12, 0xffff0000, v11
    dd 0x36161aff, 0xffff0000    ; 054d4: v_and_b32_e32 v11, 0xffff0000, v13
    dd 0xd610000d, 0x020521c7    ; 054dc: v_bfe_u32 v13, v199, 16, 1
    dd 0xd6100010, 0x020521d8    ; 054e4: v_bfe_u32 v16, v216, 16, 1
    dd 0xd6100011, 0x020521c8    ; 054ec: v_bfe_u32 v17, v200, 16, 1
    dd 0xd6100012, 0x020521d9    ; 054f4: v_bfe_u32 v18, v217, 16, 1
    dd 0xd6100013, 0x020521c9    ; 054fc: v_bfe_u32 v19, v201, 16, 1
    dd 0xd6550004, 0x03fe09d2, 0x00007fff    ; 05504: v_add3_u32 v4, v210, v4, 0x7fff
    dd 0xd6550007, 0x03fe0fd5, 0x00007fff    ; 05510: v_add3_u32 v7, v213, v7, 0x7fff
    dd 0xd6550009, 0x03fe13c5, 0x00007fff    ; 0551c: v_add3_u32 v9, v197, v9, 0x7fff
    dd 0xd655000a, 0x03fe15d6, 0x00007fff    ; 05528: v_add3_u32 v10, v214, v10, 0x7fff
    dd 0xd655000d, 0x03fe1bc7, 0x00007fff    ; 05534: v_add3_u32 v13, v199, v13, 0x7fff
    dd 0xd6550010, 0x03fe21d8, 0x00007fff    ; 05540: v_add3_u32 v16, v216, v16, 0x7fff
    dd 0xd6550011, 0x03fe23c8, 0x00007fff    ; 0554c: v_add3_u32 v17, v200, v17, 0x7fff
    dd 0xd6550016, 0x03fe25d9, 0x00007fff    ; 05558: v_add3_u32 v22, v217, v18, 0x7fff
    dd 0xd6550017, 0x03fe27c9, 0x00007fff    ; 05564: v_add3_u32 v23, v201, v19, 0x7fff
    dd 0x360808ff, 0xffff0000    ; 05570: v_and_b32_e32 v4, 0xffff0000, v4
    dd 0x360e0eff, 0xffff0000    ; 05578: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x361212ff, 0xffff0000    ; 05580: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361414ff, 0xffff0000    ; 05588: v_and_b32_e32 v10, 0xffff0000, v10
    dd 0x361a1aff, 0xffff0000    ; 05590: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0x362420ff, 0xffff0000    ; 05598: v_and_b32_e32 v18, 0xffff0000, v16
    dd 0x362022ff, 0xffff0000    ; 055a0: v_and_b32_e32 v16, 0xffff0000, v17
    dd 0x36262cff, 0xffff0000    ; 055a8: v_and_b32_e32 v19, 0xffff0000, v22
    dd 0x36222eff, 0xffff0000    ; 055b0: v_and_b32_e32 v17, 0xffff0000, v23
    dd 0x8b097e03    ; 055b8: s_and_b32 s9, s3, exec_lo
    dd 0x98098081    ; 055bc: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 055c0: s_cmp_lg_u32 s9, 1
    dd 0xbfa200ff    ; 055c4: s_cbranch_scc1 255
    dd 0x9309ff02, 0x00040005    ; 055c8: s_bfe_u32 s9, s2, 0x40005
    dd 0xbf0a8e09    ; 055d0: s_cmp_lt_u32 s9, 14
    dd 0xbfa200fb    ; 055d4: s_cbranch_scc1 251
    dd 0x84098409    ; 055d8: s_lshl_b32 s9, s9, 4
    dd 0xca10010e, 0x2d2e0107    ; 055dc: v_dual_mov_b32 v45, v14 :: v_dual_mov_b32 v46, v7
    dd 0xd647001e, 0x02062809    ; 055e4: v_add_lshl_u32 v30, s9, v20, 1
    dd 0xca100080, 0x1f300109    ; 055ec: v_dual_mov_b32 v31, 0 :: v_dual_mov_b32 v48, v9
    dd 0xcf20810b, 0x0000010d, 0x34000032    ; 055f4: v_dual_mov_b32 v50, v11 :: v_dual_mov_b32 v52, v13
    dd 0xca2c0113, 0x36163c9f    ; 05600: v_dual_mov_b32 v54, v19 :: v_dual_ashrrev_i32 v23, 31, v30
    dd 0x7e2c031e    ; 05608: v_mov_b32_e32 v22, v30
    dd 0xd652001a, 0x0409051e    ; 0560c: v_lshl_add_u64 v[26:27], v[30:31], 2, v[2:3]
    dd 0xcf408090, 0x001e010f, 0x2c00001e    ; 05614: v_dual_add_nc_u32 v30, 16, v30 :: v_dual_mov_b32 v44, v15
    dd 0xd6520020, 0x04090516    ; 05620: v_lshl_add_u64 v[32:33], v[22:23], 2, v[2:3]
    dd 0xbf850001    ; 05628: s_clause 0x1
    dd 0xee05007c, 0x00000026, 0x0000001a    ; 0562c: global_load_b32 v38, v[26:27], off
    dd 0xee05c07c, 0x00000016, 0x00000420    ; 05638: global_load_b128 v[22:25], v[32:33], off offset:4
    dd 0xd6520022, 0x0409051e    ; 05644: v_lshl_add_u64 v[34:35], v[30:31], 2, v[2:3]
    dd 0x343e3c9f    ; 0564c: v_ashrrev_i32_e32 v31, 31, v30
    dd 0xbf850001    ; 05650: s_clause 0x1
    dd 0xee05807c, 0x0000001a, 0x00001420    ; 05654: global_load_b96 v[26:28], v[32:33], off offset:20
    dd 0xee05007c, 0x00000028, 0x00000022    ; 05660: global_load_b32 v40, v[34:35], off
    dd 0x7e700311    ; 0566c: v_mov_b32_e32 v56, v17
    dd 0xd652002a, 0x0409051e    ; 05670: v_lshl_add_u64 v[42:43], v[30:31], 2, v[2:3]
    dd 0xbf850001    ; 05678: s_clause 0x1
    dd 0xee05c07c, 0x0000001e, 0x0000042a    ; 0567c: global_load_b128 v[30:33], v[42:43], off offset:4
    dd 0xee05807c, 0x00000022, 0x0000142a    ; 05688: global_load_b96 v[34:36], v[42:43], off offset:20
    dd 0xbfc50000    ; 05694: s_wait_xcnt 0x0
    dd 0xca100105, 0x2a2a0104    ; 05698: v_dual_mov_b32 v42, v5 :: v_dual_mov_b32 v43, v4
    dd 0xbfc00005    ; 056a0: s_wait_loadcnt 0x5
    dd 0xcc284004, 0x12020926    ; 056a4: v_pk_mul_f32 v[4:5], v[38:39], v[4:5] op_sel_hi:[0,1]
    dd 0xbfc00004    ; 056ac: s_wait_loadcnt 0x4
    dd 0xcc28402a, 0x12025516    ; 056b0: v_pk_mul_f32 v[42:43], v[22:23], v[42:43] op_sel_hi:[0,1]
    dd 0xca100118, 0x273a0119    ; 056b8: v_dual_mov_b32 v39, v24 :: v_dual_mov_b32 v58, v25
    dd 0xbfc00003    ; 056c0: s_wait_loadcnt 0x3
    dd 0xca100118, 0x163c011c    ; 056c4: v_dual_mov_b32 v22, v24 :: v_dual_mov_b32 v61, v28
    dd 0xca10011a, 0x3b3c011b    ; 056cc: v_dual_mov_b32 v59, v26 :: v_dual_mov_b32 v60, v27
    dd 0xca10011a, 0x181c011b    ; 056d4: v_dual_mov_b32 v24, v26 :: v_dual_mov_b32 v29, v27
    dd 0xcc29421a, 0x5a025504    ; 056dc: v_pk_add_f32 v[26:27], v[4:5], v[42:43] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294004, 0x1a025504    ; 056e4: v_pk_add_f32 v[4:5], v[4:5], v[42:43]
    dd 0x7e4c0317    ; 056ec: v_mov_b32_e32 v38, v23
    dd 0xbfc00002    ; 056f0: s_wait_loadcnt 0x2
    dd 0xcc28400e, 0x12021d28    ; 056f4: v_pk_mul_f32 v[14:15], v[40:41], v[14:15] op_sel_hi:[0,1]
    dd 0xbfc00001    ; 056fc: s_wait_loadcnt 0x1
    dd 0xca10011f, 0x28280120    ; 05700: v_dual_mov_b32 v40, v31 :: v_dual_mov_b32 v41, v32
    dd 0xd6100004, 0x02052105    ; 05708: v_bfe_u32 v4, v5, 16, 1
    dd 0xbfc00000    ; 05710: s_wait_loadcnt 0x0
    dd 0xca100121, 0x2a2a0122    ; 05714: v_dual_mov_b32 v42, v33 :: v_dual_mov_b32 v43, v34
    dd 0xcc28402c, 0x1202591e    ; 0571c: v_pk_mul_f32 v[44:45], v[30:31], v[44:45] op_sel_hi:[0,1]
    dd 0xcc284006, 0x0a020d26    ; 05724: v_pk_mul_f32 v[6:7], v[38:39], v[6:7] op_sel_hi:[1,0]
    dd 0xcc284016, 0x0a025d16    ; 0572c: v_pk_mul_f32 v[22:23], v[22:23], v[46:47] op_sel_hi:[1,0]
    dd 0xcf208120, 0x00000122, 0x2000001e    ; 05734: v_dual_mov_b32 v30, v32 :: v_dual_mov_b32 v32, v34
    dd 0xcc28400a, 0x0a02153a    ; 05740: v_pk_mul_f32 v[10:11], v[58:59], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a026518    ; 05748: v_pk_mul_f32 v[24:25], v[24:25], v[50:51] op_sel_hi:[1,0]
    dd 0xca100123, 0x3e3e0124    ; 05750: v_dual_mov_b32 v62, v35 :: v_dual_mov_b32 v63, v36
    dd 0xcc284012, 0x0a02253c    ; 05758: v_pk_mul_f32 v[18:19], v[60:61], v[18:19] op_sel_hi:[1,0]
    dd 0xcc28401c, 0x0a026d1c    ; 05760: v_pk_mul_f32 v[28:29], v[28:29], v[54:55] op_sel_hi:[1,0]
    dd 0xd6550004, 0x03fe0905, 0x00007fff    ; 05768: v_add3_u32 v4, v5, v4, 0x7fff
    dd 0x7e4a0323    ; 05774: v_mov_b32_e32 v37, v35
    dd 0xcc294226, 0x5a022d06    ; 05778: v_pk_add_f32 v[38:39], v[6:7], v[22:23] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294006, 0x1a022d06    ; 05780: v_pk_add_f32 v[6:7], v[6:7], v[22:23]
    dd 0xcc284008, 0x0a021128    ; 05788: v_pk_mul_f32 v[8:9], v[40:41], v[8:9] op_sel_hi:[1,0]
    dd 0xcc284016, 0x0a02611e    ; 05790: v_pk_mul_f32 v[22:23], v[30:31], v[48:49] op_sel_hi:[1,0]
    dd 0xcc29421e, 0x5a02310a    ; 05798: v_pk_add_f32 v[30:31], v[10:11], v[24:25] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400a, 0x1a02310a    ; 057a0: v_pk_add_f32 v[10:11], v[10:11], v[24:25]
    dd 0xcc28400c, 0x0a02192a    ; 057a8: v_pk_mul_f32 v[12:13], v[42:43], v[12:13] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a026920    ; 057b0: v_pk_mul_f32 v[24:25], v[32:33], v[52:53] op_sel_hi:[1,0]
    dd 0xcc294220, 0x5a023912    ; 057b8: v_pk_add_f32 v[32:33], v[18:19], v[28:29] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294012, 0x1a023912    ; 057c0: v_pk_add_f32 v[18:19], v[18:19], v[28:29]
    dd 0xcc284010, 0x0a02213e    ; 057c8: v_pk_mul_f32 v[16:17], v[62:63], v[16:17] op_sel_hi:[1,0]
    dd 0x360a08ff, 0xffff0000    ; 057d0: v_and_b32_e32 v5, 0xffff0000, v4
    dd 0xcc28401c, 0x0a027124    ; 057d8: v_pk_mul_f32 v[28:29], v[36:37], v[56:57] op_sel_hi:[1,0]
    dd 0xcc294222, 0x5a02590e    ; 057e0: v_pk_add_f32 v[34:35], v[14:15], v[44:45] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400e, 0x1a02590e    ; 057e8: v_pk_add_f32 v[14:15], v[14:15], v[44:45]
    dd 0xcc294224, 0x5a022d08    ; 057f0: v_pk_add_f32 v[36:37], v[8:9], v[22:23] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294008, 0x1a022d08    ; 057f8: v_pk_add_f32 v[8:9], v[8:9], v[22:23]
    dd 0xcc294216, 0x5a02310c    ; 05800: v_pk_add_f32 v[22:23], v[12:13], v[24:25] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400c, 0x1a02310c    ; 05808: v_pk_add_f32 v[12:13], v[12:13], v[24:25]
    dd 0xd6100006, 0x0205211a    ; 05810: v_bfe_u32 v6, v26, 16, 1
    dd 0xd6100008, 0x02052113    ; 05818: v_bfe_u32 v8, v19, 16, 1
    dd 0xd610000a, 0x02052120    ; 05820: v_bfe_u32 v10, v32, 16, 1
    dd 0xd610000c, 0x0205210b    ; 05828: v_bfe_u32 v12, v11, 16, 1
    dd 0xd610000e, 0x0205211e    ; 05830: v_bfe_u32 v14, v30, 16, 1
    dd 0xcc294218, 0x5a023910    ; 05838: v_pk_add_f32 v[24:25], v[16:17], v[28:29] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294010, 0x1a023910    ; 05840: v_pk_add_f32 v[16:17], v[16:17], v[28:29]
    dd 0xd6100012, 0x02052107    ; 05848: v_bfe_u32 v18, v7, 16, 1
    dd 0xd6100017, 0x02052126    ; 05850: v_bfe_u32 v23, v38, 16, 1
    dd 0xd6550006, 0x03fe0d1a, 0x00007fff    ; 05858: v_add3_u32 v6, v26, v6, 0x7fff
    dd 0xd6100010, 0x0205210f    ; 05864: v_bfe_u32 v16, v15, 16, 1
    dd 0xd6100019, 0x02052122    ; 0586c: v_bfe_u32 v25, v34, 16, 1
    dd 0xd655000e, 0x03fe1d1e, 0x00007fff    ; 05874: v_add3_u32 v14, v30, v14, 0x7fff
    dd 0xd655000b, 0x03fe190b, 0x00007fff    ; 05880: v_add3_u32 v11, v11, v12, 0x7fff
    dd 0xd655000a, 0x03fe1520, 0x00007fff    ; 0588c: v_add3_u32 v10, v32, v10, 0x7fff
    dd 0xd6550008, 0x03fe1113, 0x00007fff    ; 05898: v_add3_u32 v8, v19, v8, 0x7fff
    dd 0xd610000c, 0x02052111    ; 058a4: v_bfe_u32 v12, v17, 16, 1
    dd 0xd610001a, 0x02052118    ; 058ac: v_bfe_u32 v26, v24, 16, 1
    dd 0xd610001b, 0x0205210d    ; 058b4: v_bfe_u32 v27, v13, 16, 1
    dd 0xd610001c, 0x02052116    ; 058bc: v_bfe_u32 v28, v22, 16, 1
    dd 0xd610001d, 0x02052109    ; 058c4: v_bfe_u32 v29, v9, 16, 1
    dd 0xd610001e, 0x02052124    ; 058cc: v_bfe_u32 v30, v36, 16, 1
    dd 0xd6550017, 0x03fe2f26, 0x00007fff    ; 058d4: v_add3_u32 v23, v38, v23, 0x7fff
    dd 0xd6550007, 0x03fe2507, 0x00007fff    ; 058e0: v_add3_u32 v7, v7, v18, 0x7fff
    dd 0xd6550019, 0x03fe3322, 0x00007fff    ; 058ec: v_add3_u32 v25, v34, v25, 0x7fff
    dd 0xd655000f, 0x03fe210f, 0x00007fff    ; 058f8: v_add3_u32 v15, v15, v16, 0x7fff
    dd 0x362610ff, 0xffff0000    ; 05904: v_and_b32_e32 v19, 0xffff0000, v8
    dd 0x362414ff, 0xffff0000    ; 0590c: v_and_b32_e32 v18, 0xffff0000, v10
    dd 0x36141cff, 0xffff0000    ; 05914: v_and_b32_e32 v10, 0xffff0000, v14
    dd 0xd6550008, 0x03fe3d24, 0x00007fff    ; 0591c: v_add3_u32 v8, v36, v30, 0x7fff
    dd 0xd6550009, 0x03fe3b09, 0x00007fff    ; 05928: v_add3_u32 v9, v9, v29, 0x7fff
    dd 0xd655000c, 0x03fe1911, 0x00007fff    ; 05934: v_add3_u32 v12, v17, v12, 0x7fff
    dd 0xd655000e, 0x03fe3518, 0x00007fff    ; 05940: v_add3_u32 v14, v24, v26, 0x7fff
    dd 0xd655000d, 0x03fe370d, 0x00007fff    ; 0594c: v_add3_u32 v13, v13, v27, 0x7fff
    dd 0xd6550016, 0x03fe3916, 0x00007fff    ; 05958: v_add3_u32 v22, v22, v28, 0x7fff
    dd 0x36080cff, 0xffff0000    ; 05964: v_and_b32_e32 v4, 0xffff0000, v6
    dd 0x361616ff, 0xffff0000    ; 0596c: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0x360e0eff, 0xffff0000    ; 05974: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x360c2eff, 0xffff0000    ; 0597c: v_and_b32_e32 v6, 0xffff0000, v23
    dd 0x361e1eff, 0xffff0000    ; 05984: v_and_b32_e32 v15, 0xffff0000, v15
    dd 0x362218ff, 0xffff0000    ; 0598c: v_and_b32_e32 v17, 0xffff0000, v12
    dd 0x36201cff, 0xffff0000    ; 05994: v_and_b32_e32 v16, 0xffff0000, v14
    dd 0x361a1aff, 0xffff0000    ; 0599c: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0x36182cff, 0xffff0000    ; 059a4: v_and_b32_e32 v12, 0xffff0000, v22
    dd 0x361212ff, 0xffff0000    ; 059ac: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361010ff, 0xffff0000    ; 059b4: v_and_b32_e32 v8, 0xffff0000, v8
    dd 0x361c32ff, 0xffff0000    ; 059bc: v_and_b32_e32 v14, 0xffff0000, v25
    dd 0xd62a0516, 0x04390104    ; 059c4: v_max3_num_f32 v22, |v4|, 0, |v14|
    dd 0xca100104, 0x18180106    ; 059cc: v_dual_mov_b32 v24, v4 :: v_dual_mov_b32 v25, v6
    dd 0xd60b001c, 0x0015fff7, 0x00000090    ; 059d4: v_mad_u32_u24 v28, v247, 0x90, s5
    dd 0xca10010a, 0x1a1a0112    ; 059e0: v_dual_mov_b32 v26, v10 :: v_dual_mov_b32 v27, v18
    dd 0xd62a0616, 0x043e0b16    ; 059e8: v_max3_num_f32 v22, v22, |v5|, |v15|
    dd 0x7f3a3880    ; 059f0: v_mov_b16_e32 v29.h, 0
    dd 0xca100108, 0x1f20010c    ; 059f4: v_dual_mov_b32 v31, v8 :: v_dual_mov_b32 v32, v12
    dd 0xbe8900ff, 0xc3e00000    ; 059fc: s_mov_b32 s9, 0xc3e00000
    dd 0xd62a0616, 0x04220d16    ; 05a04: v_max3_num_f32 v22, v22, |v6|, |v8|
    dd 0x7f44399d    ; 05a0c: v_mov_b16_e32 v34.h, v29.h
    dd 0x7e10030f    ; 05a10: v_mov_b32_e32 v8, v15
    dd 0x7e44399d    ; 05a14: v_mov_b16_e32 v34.l, v29.h
    dd 0x7e46399d    ; 05a18: v_mov_b16_e32 v35.l, v29.h
    dd 0xd62a0616, 0x04260f16    ; 05a1c: v_max3_num_f32 v22, v22, |v7|, |v9|
    dd 0x7f46399d    ; 05a24: v_mov_b16_e32 v35.h, v29.h
    dd 0x7e3a399d    ; 05a28: v_mov_b16_e32 v29.l, v29.h
    dd 0x7e3c030e    ; 05a2c: v_mov_b32_e32 v30, v14
    dd 0xd62a0616, 0x04321516    ; 05a30: v_max3_num_f32 v22, v22, |v10|, |v12|
    dd 0xd62a0616, 0x04361716    ; 05a38: v_max3_num_f32 v22, v22, |v11|, |v13|
    dd 0xd62a0616, 0x04422516    ; 05a40: v_max3_num_f32 v22, v22, |v18|, |v16|
    dd 0x7e24030b    ; 05a48: v_mov_b32_e32 v18, v11
    dd 0xd62a0616, 0x04462716    ; 05a4c: v_max3_num_f32 v22, v22, |v19|, |v17|
    dd 0xd6730017, 0x02812116    ; 05a54: v_permlane_xor_b32 v23, v22, 16, 32
    dd 0xd62a0004, 0x03fe2f16, 0x38d1b717    ; 05a5c: v_max3_num_f32 v4, v22, v23, 0x38d1b717
    dd 0x4a2c2b1c    ; 05a68: v_add_nc_u32_e32 v22, v28, v21
    dd 0x7e38399d    ; 05a6c: v_mov_b16_e32 v28.l, v29.h
    dd 0x7f38399d    ; 05a70: v_mov_b16_e32 v28.h, v29.h
    dd 0xc8d008ff, 0x04200110, 0x3b124925    ; 05a74: v_dual_mul_f32 v4, 0x3b124925, v4 :: v_dual_mov_b32 v33, v16
    dd 0xbe8a00ff, 0x007fffff    ; 05a80: s_mov_b32 s10, 0x7fffff
    dd 0xcf21010d, 0x0000000a, 0x04000410    ; 05a88: v_dual_mov_b32 v16, v13 :: v_dual_add_nc_u32 v4, s10, v4
    dd 0x360c08ff, 0xff800000    ; 05a94: v_and_b32_e32 v6, 0xff800000, v4
    dd 0xbe8a00ff, 0x7f000000    ; 05a9c: s_mov_b32 s10, 0x7f000000
    dd 0xcf50800a, 0x00060105, 0x0600000a    ; 05aa4: v_dual_sub_nc_u32 v10, s10, v6 :: v_dual_mov_b32 v6, v5
    dd 0xcc28400c, 0x0a021518    ; 05ab0: v_pk_mul_f32 v[12:13], v[24:25], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284006, 0x0a021506    ; 05ab8: v_pk_mul_f32 v[6:7], v[6:7], v[10:11] op_sel_hi:[1,0]
    dd 0xcc28400e, 0x0a02151a    ; 05ac0: v_pk_mul_f32 v[14:15], v[26:27], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284012, 0x0a021512    ; 05ac8: v_pk_mul_f32 v[18:19], v[18:19], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a02151e    ; 05ad0: v_pk_mul_f32 v[24:25], v[30:31], v[10:11] op_sel_hi:[1,0]
    dd 0xd6310005, 0x03fc130d, 0x43e00000    ; 05ad8: v_med3_num_f32 v5, v13, s9, 0x43e00000
    dd 0xd6310007, 0x03fc1307, 0x43e00000    ; 05ae4: v_med3_num_f32 v7, v7, s9, 0x43e00000
    dd 0xcc284008, 0x0a021508    ; 05af0: v_pk_mul_f32 v[8:9], v[8:9], v[10:11] op_sel_hi:[1,0]
    dd 0xcc28401a, 0x0a021520    ; 05af8: v_pk_mul_f32 v[26:27], v[32:33], v[10:11] op_sel_hi:[1,0]
    dd 0xd631000c, 0x03fc130c, 0x43e00000    ; 05b00: v_med3_num_f32 v12, v12, s9, 0x43e00000
    dd 0xd6310006, 0x03fc1306, 0x43e00000    ; 05b0c: v_med3_num_f32 v6, v6, s9, 0x43e00000
    dd 0xd7694022, 0x02020f05    ; 05b18: v_cvt_pk_fp8_f32 v34.h, v5, v7 op_sel:[0,0,1]
    dd 0x4a0a2cff, 0x00000800    ; 05b20: v_add_nc_u32_e32 v5, 0x800, v22
    dd 0xcc28400a, 0x0a021510    ; 05b28: v_pk_mul_f32 v[10:11], v[16:17], v[10:11] op_sel_hi:[1,0]
    dd 0xd631000d, 0x03fc130f, 0x43e00000    ; 05b30: v_med3_num_f32 v13, v15, s9, 0x43e00000
    dd 0xd631000e, 0x03fc130e, 0x43e00000    ; 05b3c: v_med3_num_f32 v14, v14, s9, 0x43e00000
    dd 0xd631000f, 0x03fc1313, 0x43e00000    ; 05b48: v_med3_num_f32 v15, v19, s9, 0x43e00000
    dd 0xd6310010, 0x03fc1312, 0x43e00000    ; 05b54: v_med3_num_f32 v16, v18, s9, 0x43e00000
    dd 0xd6310011, 0x03fc1319, 0x43e00000    ; 05b60: v_med3_num_f32 v17, v25, s9, 0x43e00000
    dd 0xd6310012, 0x03fc1318, 0x43e00000    ; 05b6c: v_med3_num_f32 v18, v24, s9, 0x43e00000
    dd 0xd6310009, 0x03fc1309, 0x43e00000    ; 05b78: v_med3_num_f32 v9, v9, s9, 0x43e00000
    dd 0xd6310008, 0x03fc1308, 0x43e00000    ; 05b84: v_med3_num_f32 v8, v8, s9, 0x43e00000
    dd 0xd6310013, 0x03fc131b, 0x43e00000    ; 05b90: v_med3_num_f32 v19, v27, s9, 0x43e00000
    dd 0xd6310017, 0x03fc131a, 0x43e00000    ; 05b9c: v_med3_num_f32 v23, v26, s9, 0x43e00000
    dd 0xd631000b, 0x03fc130b, 0x43e00000    ; 05ba8: v_med3_num_f32 v11, v11, s9, 0x43e00000
    dd 0xd631000a, 0x03fc130a, 0x43e00000    ; 05bb4: v_med3_num_f32 v10, v10, s9, 0x43e00000
    dd 0xd7690022, 0x02020d0c    ; 05bc0: v_cvt_pk_fp8_f32 v34.l, v12, v6
    dd 0xd7690023, 0x0202210e    ; 05bc8: v_cvt_pk_fp8_f32 v35.l, v14, v16
    dd 0xd7694023, 0x02021f0d    ; 05bd0: v_cvt_pk_fp8_f32 v35.h, v13, v15 op_sel:[0,0,1]
    dd 0xd769001c, 0x02021112    ; 05bd8: v_cvt_pk_fp8_f32 v28.l, v18, v8
    dd 0xd769401c, 0x02021311    ; 05be0: v_cvt_pk_fp8_f32 v28.h, v17, v9 op_sel:[0,0,1]
    dd 0xd769001d, 0x02021517    ; 05be8: v_cvt_pk_fp8_f32 v29.l, v23, v10
    dd 0xd769401d, 0x02021713    ; 05bf0: v_cvt_pk_fp8_f32 v29.h, v19, v11 op_sel:[0,0,1]
    dd 0xd6460017, 0x001d05f7    ; 05bf8: v_lshl_add_u32 v23, v247, 2, s7
    dd 0xd9382220, 0x001c2205    ; 05c00: ds_store_2addr_b64 v5, v[34:35], v[28:29] offset0:32 offset1:34
    dd 0xbe89206a    ; 05c08: s_and_saveexec_b32 s9, vcc_lo
    dd 0x32080897    ; 05c0c: v_lshrrev_b32_e32 v4, 23, v4
    dd 0xd8784840, 0x00000417    ; 05c10: ds_store_b8 v23, v4 offset:18496
    dd 0x8c7e097e    ; 05c18: s_or_b32 exec_lo, exec_lo, s9
    dd 0xd6100005, 0x020521b2    ; 05c1c: v_bfe_u32 v5, v178, 16, 1
    dd 0xd6100006, 0x020521bb    ; 05c24: v_bfe_u32 v6, v187, 16, 1
    dd 0xd6100007, 0x020521b3    ; 05c2c: v_bfe_u32 v7, v179, 16, 1
    dd 0xd6100008, 0x020521bc    ; 05c34: v_bfe_u32 v8, v188, 16, 1
    dd 0xd6100009, 0x020521b4    ; 05c3c: v_bfe_u32 v9, v180, 16, 1
    dd 0xd610000b, 0x020521b6    ; 05c44: v_bfe_u32 v11, v182, 16, 1
    dd 0xd610000c, 0x020521bf    ; 05c4c: v_bfe_u32 v12, v191, 16, 1
    dd 0xd6550005, 0x03fe0bb2, 0x00007fff    ; 05c54: v_add3_u32 v5, v178, v5, 0x7fff
    dd 0xd6550006, 0x03fe0dbb, 0x00007fff    ; 05c60: v_add3_u32 v6, v187, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fb3, 0x00007fff    ; 05c6c: v_add3_u32 v7, v179, v7, 0x7fff
    dd 0xd6550008, 0x03fe11bc, 0x00007fff    ; 05c78: v_add3_u32 v8, v188, v8, 0x7fff
    dd 0xd6550009, 0x03fe13b4, 0x00007fff    ; 05c84: v_add3_u32 v9, v180, v9, 0x7fff
    dd 0xd655000b, 0x03fe17b6, 0x00007fff    ; 05c90: v_add3_u32 v11, v182, v11, 0x7fff
    dd 0xd655000d, 0x03fe19bf, 0x00007fff    ; 05c9c: v_add3_u32 v13, v191, v12, 0x7fff
    dd 0xd6100004, 0x020521ba    ; 05ca8: v_bfe_u32 v4, v186, 16, 1
    dd 0x361c0aff, 0xffff0000    ; 05cb0: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x360a0cff, 0xffff0000    ; 05cb8: v_and_b32_e32 v5, 0xffff0000, v6
    dd 0x361e0eff, 0xffff0000    ; 05cc0: v_and_b32_e32 v15, 0xffff0000, v7
    dd 0x360c10ff, 0xffff0000    ; 05cc8: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0x361012ff, 0xffff0000    ; 05cd0: v_and_b32_e32 v8, 0xffff0000, v9
    dd 0xd6100007, 0x020521bd    ; 05cd8: v_bfe_u32 v7, v189, 16, 1
    dd 0xd6100009, 0x020521b5    ; 05ce0: v_bfe_u32 v9, v181, 16, 1
    dd 0xd610000a, 0x020521be    ; 05ce8: v_bfe_u32 v10, v190, 16, 1
    dd 0x361816ff, 0xffff0000    ; 05cf0: v_and_b32_e32 v12, 0xffff0000, v11
    dd 0x36161aff, 0xffff0000    ; 05cf8: v_and_b32_e32 v11, 0xffff0000, v13
    dd 0xd610000d, 0x020521b7    ; 05d00: v_bfe_u32 v13, v183, 16, 1
    dd 0xd6100010, 0x020521c0    ; 05d08: v_bfe_u32 v16, v192, 16, 1
    dd 0xd6100011, 0x020521b8    ; 05d10: v_bfe_u32 v17, v184, 16, 1
    dd 0xd6100012, 0x020521c1    ; 05d18: v_bfe_u32 v18, v193, 16, 1
    dd 0xd6100013, 0x020521b9    ; 05d20: v_bfe_u32 v19, v185, 16, 1
    dd 0xd6550004, 0x03fe09ba, 0x00007fff    ; 05d28: v_add3_u32 v4, v186, v4, 0x7fff
    dd 0xd6550007, 0x03fe0fbd, 0x00007fff    ; 05d34: v_add3_u32 v7, v189, v7, 0x7fff
    dd 0xd6550009, 0x03fe13b5, 0x00007fff    ; 05d40: v_add3_u32 v9, v181, v9, 0x7fff
    dd 0xd655000a, 0x03fe15be, 0x00007fff    ; 05d4c: v_add3_u32 v10, v190, v10, 0x7fff
    dd 0xd655000d, 0x03fe1bb7, 0x00007fff    ; 05d58: v_add3_u32 v13, v183, v13, 0x7fff
    dd 0xd6550010, 0x03fe21c0, 0x00007fff    ; 05d64: v_add3_u32 v16, v192, v16, 0x7fff
    dd 0xd6550011, 0x03fe23b8, 0x00007fff    ; 05d70: v_add3_u32 v17, v184, v17, 0x7fff
    dd 0xd6550018, 0x03fe25c1, 0x00007fff    ; 05d7c: v_add3_u32 v24, v193, v18, 0x7fff
    dd 0xd6550019, 0x03fe27b9, 0x00007fff    ; 05d88: v_add3_u32 v25, v185, v19, 0x7fff
    dd 0x360808ff, 0xffff0000    ; 05d94: v_and_b32_e32 v4, 0xffff0000, v4
    dd 0x360e0eff, 0xffff0000    ; 05d9c: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x361212ff, 0xffff0000    ; 05da4: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361414ff, 0xffff0000    ; 05dac: v_and_b32_e32 v10, 0xffff0000, v10
    dd 0x361a1aff, 0xffff0000    ; 05db4: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0x362420ff, 0xffff0000    ; 05dbc: v_and_b32_e32 v18, 0xffff0000, v16
    dd 0x362022ff, 0xffff0000    ; 05dc4: v_and_b32_e32 v16, 0xffff0000, v17
    dd 0x362630ff, 0xffff0000    ; 05dcc: v_and_b32_e32 v19, 0xffff0000, v24
    dd 0x362232ff, 0xffff0000    ; 05dd4: v_and_b32_e32 v17, 0xffff0000, v25
    dd 0x8b097e03    ; 05ddc: s_and_b32 s9, s3, exec_lo
    dd 0x98098081    ; 05de0: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 05de4: s_cmp_lg_u32 s9, 1
    dd 0xbfa20100    ; 05de8: s_cbranch_scc1 256
    dd 0x8109a002    ; 05dec: s_add_co_i32 s9, s2, 32
    dd 0x9309ff09, 0x00040005    ; 05df0: s_bfe_u32 s9, s9, 0x40005
    dd 0xbf0a8e09    ; 05df8: s_cmp_lt_u32 s9, 14
    dd 0xbfa200fb    ; 05dfc: s_cbranch_scc1 251
    dd 0x84098409    ; 05e00: s_lshl_b32 s9, s9, 4
    dd 0xca10010e, 0x2d2e0107    ; 05e04: v_dual_mov_b32 v45, v14 :: v_dual_mov_b32 v46, v7
    dd 0xd6470020, 0x02062809    ; 05e0c: v_add_lshl_u32 v32, s9, v20, 1
    dd 0xca100080, 0x21300109    ; 05e14: v_dual_mov_b32 v33, 0 :: v_dual_mov_b32 v48, v9
    dd 0xcf20810b, 0x0000010d, 0x34000032    ; 05e1c: v_dual_mov_b32 v50, v11 :: v_dual_mov_b32 v52, v13
    dd 0xca2c0113, 0x3618409f    ; 05e28: v_dual_mov_b32 v54, v19 :: v_dual_ashrrev_i32 v25, 31, v32
    dd 0x7e300320    ; 05e30: v_mov_b32_e32 v24, v32
    dd 0xd652001c, 0x04090520    ; 05e34: v_lshl_add_u64 v[28:29], v[32:33], 2, v[2:3]
    dd 0xcf408090, 0x0020010f, 0x2c000020    ; 05e3c: v_dual_add_nc_u32 v32, 16, v32 :: v_dual_mov_b32 v44, v15
    dd 0xd6520022, 0x04090518    ; 05e48: v_lshl_add_u64 v[34:35], v[24:25], 2, v[2:3]
    dd 0xbf850001    ; 05e50: s_clause 0x1
    dd 0xee05007c, 0x00000028, 0x0000001c    ; 05e54: global_load_b32 v40, v[28:29], off
    dd 0xee05c07c, 0x00000018, 0x00000422    ; 05e60: global_load_b128 v[24:27], v[34:35], off offset:4
    dd 0xd6520024, 0x04090520    ; 05e6c: v_lshl_add_u64 v[36:37], v[32:33], 2, v[2:3]
    dd 0x3442409f    ; 05e74: v_ashrrev_i32_e32 v33, 31, v32
    dd 0xbf850001    ; 05e78: s_clause 0x1
    dd 0xee05807c, 0x0000001c, 0x00001422    ; 05e7c: global_load_b96 v[28:30], v[34:35], off offset:20
    dd 0xee05007c, 0x0000002a, 0x00000024    ; 05e88: global_load_b32 v42, v[36:37], off
    dd 0x7e700311    ; 05e94: v_mov_b32_e32 v56, v17
    dd 0xd6520002, 0x04090520    ; 05e98: v_lshl_add_u64 v[2:3], v[32:33], 2, v[2:3]
    dd 0xbf850001    ; 05ea0: s_clause 0x1
    dd 0xee05c07c, 0x00000020, 0x00000402    ; 05ea4: global_load_b128 v[32:35], v[2:3], off offset:4
    dd 0xee05807c, 0x00000024, 0x00001402    ; 05eb0: global_load_b96 v[36:38], v[2:3], off offset:20
    dd 0xbfc50000    ; 05ebc: s_wait_xcnt 0x0
    dd 0xca100105, 0x02020104    ; 05ec0: v_dual_mov_b32 v2, v5 :: v_dual_mov_b32 v3, v4
    dd 0xbfc00005    ; 05ec8: s_wait_loadcnt 0x5
    dd 0xcc284004, 0x12020928    ; 05ecc: v_pk_mul_f32 v[4:5], v[40:41], v[4:5] op_sel_hi:[0,1]
    dd 0xbfc00004    ; 05ed4: s_wait_loadcnt 0x4
    dd 0xcc284002, 0x12020518    ; 05ed8: v_pk_mul_f32 v[2:3], v[24:25], v[2:3] op_sel_hi:[0,1]
    dd 0xca100119, 0x2828011a    ; 05ee0: v_dual_mov_b32 v40, v25 :: v_dual_mov_b32 v41, v26
    dd 0xbfc00003    ; 05ee8: s_wait_loadcnt 0x3
    dd 0xca10011b, 0x3a3a011c    ; 05eec: v_dual_mov_b32 v58, v27 :: v_dual_mov_b32 v59, v28
    dd 0xca10011d, 0x3c3c011e    ; 05ef4: v_dual_mov_b32 v60, v29 :: v_dual_mov_b32 v61, v30
    dd 0xcf20811a, 0x0000011c, 0x1a000018    ; 05efc: v_dual_mov_b32 v24, v26 :: v_dual_mov_b32 v26, v28
    dd 0x7e3e031d    ; 05f08: v_mov_b32_e32 v31, v29
    dd 0xcc29421c, 0x5a020504    ; 05f0c: v_pk_add_f32 v[28:29], v[4:5], v[2:3] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294002, 0x1a020504    ; 05f14: v_pk_add_f32 v[2:3], v[4:5], v[2:3]
    dd 0xbfc00001    ; 05f1c: s_wait_loadcnt 0x1
    dd 0xca100121, 0x04040122    ; 05f20: v_dual_mov_b32 v4, v33 :: v_dual_mov_b32 v5, v34
    dd 0xcc28402c, 0x12025920    ; 05f28: v_pk_mul_f32 v[44:45], v[32:33], v[44:45] op_sel_hi:[0,1]
    dd 0xbfc00000    ; 05f30: s_wait_loadcnt 0x0
    dd 0xcf208122, 0x00000124, 0x22000020    ; 05f34: v_dual_mov_b32 v32, v34 :: v_dual_mov_b32 v34, v36
    dd 0xcc284006, 0x0a020d28    ; 05f40: v_pk_mul_f32 v[6:7], v[40:41], v[6:7] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a025d18    ; 05f48: v_pk_mul_f32 v[24:25], v[24:25], v[46:47] op_sel_hi:[1,0]
    dd 0xcc28400a, 0x0a02153a    ; 05f50: v_pk_mul_f32 v[10:11], v[58:59], v[10:11] op_sel_hi:[1,0]
    dd 0xcc28401a, 0x0a02651a    ; 05f58: v_pk_mul_f32 v[26:27], v[26:27], v[50:51] op_sel_hi:[1,0]
    dd 0xcc284012, 0x0a02253c    ; 05f60: v_pk_mul_f32 v[18:19], v[60:61], v[18:19] op_sel_hi:[1,0]
    dd 0xcc28401e, 0x0a026d1e    ; 05f68: v_pk_mul_f32 v[30:31], v[30:31], v[54:55] op_sel_hi:[1,0]
    dd 0xcc284004, 0x0a021104    ; 05f70: v_pk_mul_f32 v[4:5], v[4:5], v[8:9] op_sel_hi:[1,0]
    dd 0xcc284008, 0x0a026120    ; 05f78: v_pk_mul_f32 v[8:9], v[32:33], v[48:49] op_sel_hi:[1,0]
    dd 0xcc294228, 0x5a023106    ; 05f80: v_pk_add_f32 v[40:41], v[6:7], v[24:25] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294006, 0x1a023106    ; 05f88: v_pk_add_f32 v[6:7], v[6:7], v[24:25]
    dd 0xcc294218, 0x5a02350a    ; 05f90: v_pk_add_f32 v[24:25], v[10:11], v[26:27] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400a, 0x1a02350a    ; 05f98: v_pk_add_f32 v[10:11], v[10:11], v[26:27]
    dd 0xcc294220, 0x5a023d12    ; 05fa0: v_pk_add_f32 v[32:33], v[18:19], v[30:31] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xd6100002, 0x02052103    ; 05fa8: v_bfe_u32 v2, v3, 16, 1
    dd 0xcc28400e, 0x12021d2a    ; 05fb0: v_pk_mul_f32 v[14:15], v[42:43], v[14:15] op_sel_hi:[0,1]
    dd 0xca100123, 0x2a2a0124    ; 05fb8: v_dual_mov_b32 v42, v35 :: v_dual_mov_b32 v43, v36
    dd 0xcc28401a, 0x0a026922    ; 05fc0: v_pk_mul_f32 v[26:27], v[34:35], v[52:53] op_sel_hi:[1,0]
    dd 0xcc294012, 0x1a023d12    ; 05fc8: v_pk_add_f32 v[18:19], v[18:19], v[30:31]
    dd 0xcc294222, 0x5a021104    ; 05fd0: v_pk_add_f32 v[34:35], v[4:5], v[8:9] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294008, 0x1a021104    ; 05fd8: v_pk_add_f32 v[8:9], v[4:5], v[8:9]
    dd 0xca100125, 0x3e3e0126    ; 05fe0: v_dual_mov_b32 v62, v37 :: v_dual_mov_b32 v63, v38
    dd 0xd6100005, 0x02052120    ; 05fe8: v_bfe_u32 v5, v32, 16, 1
    dd 0xd6100008, 0x0205210b    ; 05ff0: v_bfe_u32 v8, v11, 16, 1
    dd 0xd6550012, 0x03fe0503, 0x00007fff    ; 05ff8: v_add3_u32 v18, v3, v2, 0x7fff
    dd 0x7e4e0325    ; 06004: v_mov_b32_e32 v39, v37
    dd 0xcc28400c, 0x0a02192a    ; 06008: v_pk_mul_f32 v[12:13], v[42:43], v[12:13] op_sel_hi:[1,0]
    dd 0xcc284010, 0x0a02213e    ; 06010: v_pk_mul_f32 v[16:17], v[62:63], v[16:17] op_sel_hi:[1,0]
    dd 0xd6550008, 0x03fe110b, 0x00007fff    ; 06018: v_add3_u32 v8, v11, v8, 0x7fff
    dd 0xd655000b, 0x03fe0b20, 0x00007fff    ; 06024: v_add3_u32 v11, v32, v5, 0x7fff
    dd 0x360a24ff, 0xffff0000    ; 06030: v_and_b32_e32 v5, 0xffff0000, v18
    dd 0xcc28401e, 0x0a027126    ; 06038: v_pk_mul_f32 v[30:31], v[38:39], v[56:57] op_sel_hi:[1,0]
    dd 0xcc294224, 0x5a02590e    ; 06040: v_pk_add_f32 v[36:37], v[14:15], v[44:45] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400e, 0x1a02590e    ; 06048: v_pk_add_f32 v[14:15], v[14:15], v[44:45]
    dd 0xcc294226, 0x5a02350c    ; 06050: v_pk_add_f32 v[38:39], v[12:13], v[26:27] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400c, 0x1a02350c    ; 06058: v_pk_add_f32 v[12:13], v[12:13], v[26:27]
    dd 0xd6100006, 0x0205211c    ; 06060: v_bfe_u32 v6, v28, 16, 1
    dd 0xd6100004, 0x02052113    ; 06068: v_bfe_u32 v4, v19, 16, 1
    dd 0xd610000a, 0x02052118    ; 06070: v_bfe_u32 v10, v24, 16, 1
    dd 0xd610000c, 0x02052107    ; 06078: v_bfe_u32 v12, v7, 16, 1
    dd 0xd610000e, 0x02052128    ; 06080: v_bfe_u32 v14, v40, 16, 1
    dd 0xcc294202, 0x5a023d10    ; 06088: v_pk_add_f32 v[2:3], v[16:17], v[30:31] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294010, 0x1a023d10    ; 06090: v_pk_add_f32 v[16:17], v[16:17], v[30:31]
    dd 0xd6550006, 0x03fe0d1c, 0x00007fff    ; 06098: v_add3_u32 v6, v28, v6, 0x7fff
    dd 0xd6100003, 0x0205210f    ; 060a4: v_bfe_u32 v3, v15, 16, 1
    dd 0xd6100010, 0x02052124    ; 060ac: v_bfe_u32 v16, v36, 16, 1
    dd 0xd655000e, 0x03fe1d28, 0x00007fff    ; 060b4: v_add3_u32 v14, v40, v14, 0x7fff
    dd 0xd6550007, 0x03fe1907, 0x00007fff    ; 060c0: v_add3_u32 v7, v7, v12, 0x7fff
    dd 0xd655000a, 0x03fe1518, 0x00007fff    ; 060cc: v_add3_u32 v10, v24, v10, 0x7fff
    dd 0xd655000c, 0x03fe0913, 0x00007fff    ; 060d8: v_add3_u32 v12, v19, v4, 0x7fff
    dd 0xd6100018, 0x02052111    ; 060e4: v_bfe_u32 v24, v17, 16, 1
    dd 0xd6100019, 0x02052102    ; 060ec: v_bfe_u32 v25, v2, 16, 1
    dd 0xd610001a, 0x0205210d    ; 060f4: v_bfe_u32 v26, v13, 16, 1
    dd 0xd610001b, 0x02052126    ; 060fc: v_bfe_u32 v27, v38, 16, 1
    dd 0xd610001c, 0x02052109    ; 06104: v_bfe_u32 v28, v9, 16, 1
    dd 0xd610001d, 0x02052122    ; 0610c: v_bfe_u32 v29, v34, 16, 1
    dd 0x36080cff, 0xffff0000    ; 06114: v_and_b32_e32 v4, 0xffff0000, v6
    dd 0xd655001e, 0x03fe2124, 0x00007fff    ; 0611c: v_add3_u32 v30, v36, v16, 0x7fff
    dd 0xd6550003, 0x03fe070f, 0x00007fff    ; 06128: v_add3_u32 v3, v15, v3, 0x7fff
    dd 0x362618ff, 0xffff0000    ; 06134: v_and_b32_e32 v19, 0xffff0000, v12
    dd 0x362416ff, 0xffff0000    ; 0613c: v_and_b32_e32 v18, 0xffff0000, v11
    dd 0x361610ff, 0xffff0000    ; 06144: v_and_b32_e32 v11, 0xffff0000, v8
    dd 0x360c1cff, 0xffff0000    ; 0614c: v_and_b32_e32 v6, 0xffff0000, v14
    dd 0xd6550008, 0x03fe3b22, 0x00007fff    ; 06154: v_add3_u32 v8, v34, v29, 0x7fff
    dd 0xd6550009, 0x03fe3909, 0x00007fff    ; 06160: v_add3_u32 v9, v9, v28, 0x7fff
    dd 0xd655000c, 0x03fe3111, 0x00007fff    ; 0616c: v_add3_u32 v12, v17, v24, 0x7fff
    dd 0xd6550002, 0x03fe3302, 0x00007fff    ; 06178: v_add3_u32 v2, v2, v25, 0x7fff
    dd 0xd655000d, 0x03fe350d, 0x00007fff    ; 06184: v_add3_u32 v13, v13, v26, 0x7fff
    dd 0xd655000e, 0x03fe3726, 0x00007fff    ; 06190: v_add3_u32 v14, v38, v27, 0x7fff
    dd 0x361414ff, 0xffff0000    ; 0619c: v_and_b32_e32 v10, 0xffff0000, v10
    dd 0x360e0eff, 0xffff0000    ; 061a4: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x361e06ff, 0xffff0000    ; 061ac: v_and_b32_e32 v15, 0xffff0000, v3
    dd 0x362218ff, 0xffff0000    ; 061b4: v_and_b32_e32 v17, 0xffff0000, v12
    dd 0x362004ff, 0xffff0000    ; 061bc: v_and_b32_e32 v16, 0xffff0000, v2
    dd 0x361a1aff, 0xffff0000    ; 061c4: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0x36181cff, 0xffff0000    ; 061cc: v_and_b32_e32 v12, 0xffff0000, v14
    dd 0x361212ff, 0xffff0000    ; 061d4: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361010ff, 0xffff0000    ; 061dc: v_and_b32_e32 v8, 0xffff0000, v8
    dd 0x361c3cff, 0xffff0000    ; 061e4: v_and_b32_e32 v14, 0xffff0000, v30
    dd 0xd62a0502, 0x04390104    ; 061ec: v_max3_num_f32 v2, |v4|, 0, |v14|
    dd 0xca100104, 0x18180106    ; 061f4: v_dual_mov_b32 v24, v4 :: v_dual_mov_b32 v25, v6
    dd 0xca10010a, 0x1a1a0112    ; 061fc: v_dual_mov_b32 v26, v10 :: v_dual_mov_b32 v27, v18
    dd 0xd62a0602, 0x043e0b02    ; 06204: v_max3_num_f32 v2, v2, |v5|, |v15|
    dd 0xca100108, 0x1f20010c    ; 0620c: v_dual_mov_b32 v31, v8 :: v_dual_mov_b32 v32, v12
    dd 0x7f3a3880    ; 06214: v_mov_b16_e32 v29.h, 0
    dd 0xbe8900ff, 0xc3e00000    ; 06218: s_mov_b32 s9, 0xc3e00000
    dd 0xd62a0602, 0x04220d02    ; 06220: v_max3_num_f32 v2, v2, |v6|, |v8|
    dd 0xca10010e, 0x1e200110    ; 06228: v_dual_mov_b32 v30, v14 :: v_dual_mov_b32 v33, v16
    dd 0x7e44399d    ; 06230: v_mov_b16_e32 v34.l, v29.h
    dd 0x7f44399d    ; 06234: v_mov_b16_e32 v34.h, v29.h
    dd 0xd62a0602, 0x04260f02    ; 06238: v_max3_num_f32 v2, v2, |v7|, |v9|
    dd 0x7e46399d    ; 06240: v_mov_b16_e32 v35.l, v29.h
    dd 0x7f46399d    ; 06244: v_mov_b16_e32 v35.h, v29.h
    dd 0x7e38399d    ; 06248: v_mov_b16_e32 v28.l, v29.h
    dd 0x7f38399d    ; 0624c: v_mov_b16_e32 v28.h, v29.h
    dd 0xd62a0602, 0x04321502    ; 06250: v_max3_num_f32 v2, v2, |v10|, |v12|
    dd 0x7e3a399d    ; 06258: v_mov_b16_e32 v29.l, v29.h
    dd 0xcf208105, 0x0000010f, 0x08000006    ; 0625c: v_dual_mov_b32 v6, v5 :: v_dual_mov_b32 v8, v15
    dd 0xd62a0602, 0x04361702    ; 06268: v_max3_num_f32 v2, v2, |v11|, |v13|
    dd 0xd62a0602, 0x04422502    ; 06270: v_max3_num_f32 v2, v2, |v18|, |v16|
    dd 0xcf20810b, 0x0000010d, 0x10000012    ; 06278: v_dual_mov_b32 v18, v11 :: v_dual_mov_b32 v16, v13
    dd 0xd62a0602, 0x04462702    ; 06284: v_max3_num_f32 v2, v2, |v19|, |v17|
    dd 0xd6730003, 0x02812102    ; 0628c: v_permlane_xor_b32 v3, v2, 16, 32
    dd 0xd62a0002, 0x03fe0702, 0x38d1b717    ; 06294: v_max3_num_f32 v2, v2, v3, 0x38d1b717
    dd 0x100404ff, 0x3b124925    ; 062a0: v_mul_f32_e32 v2, 0x3b124925, v2
    dd 0x4a0404ff, 0x007fffff    ; 062a8: v_add_nc_u32_e32 v2, 0x7fffff, v2
    dd 0x360604ff, 0xff800000    ; 062b0: v_and_b32_e32 v3, 0xff800000, v2
    dd 0x4c0806ff, 0x7f000000    ; 062b8: v_sub_nc_u32_e32 v4, 0x7f000000, v3
    dd 0xcc28400a, 0x0a020918    ; 062c0: v_pk_mul_f32 v[10:11], v[24:25], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284006, 0x0a020906    ; 062c8: v_pk_mul_f32 v[6:7], v[6:7], v[4:5] op_sel_hi:[1,0]
    dd 0xcc28400c, 0x0a02091a    ; 062d0: v_pk_mul_f32 v[12:13], v[26:27], v[4:5] op_sel_hi:[1,0]
    dd 0xcc28400e, 0x0a020912    ; 062d8: v_pk_mul_f32 v[14:15], v[18:19], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284012, 0x0a02091e    ; 062e0: v_pk_mul_f32 v[18:19], v[30:31], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284008, 0x0a020908    ; 062e8: v_pk_mul_f32 v[8:9], v[8:9], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a020920    ; 062f0: v_pk_mul_f32 v[24:25], v[32:33], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284004, 0x0a020910    ; 062f8: v_pk_mul_f32 v[4:5], v[16:17], v[4:5] op_sel_hi:[1,0]
    dd 0xd6310003, 0x03fc130b, 0x43e00000    ; 06300: v_med3_num_f32 v3, v11, s9, 0x43e00000
    dd 0xd631000a, 0x03fc130a, 0x43e00000    ; 0630c: v_med3_num_f32 v10, v10, s9, 0x43e00000
    dd 0xd6310007, 0x03fc1307, 0x43e00000    ; 06318: v_med3_num_f32 v7, v7, s9, 0x43e00000
    dd 0xd6310006, 0x03fc1306, 0x43e00000    ; 06324: v_med3_num_f32 v6, v6, s9, 0x43e00000
    dd 0xd631000b, 0x03fc130d, 0x43e00000    ; 06330: v_med3_num_f32 v11, v13, s9, 0x43e00000
    dd 0xd631000c, 0x03fc130c, 0x43e00000    ; 0633c: v_med3_num_f32 v12, v12, s9, 0x43e00000
    dd 0xd631000d, 0x03fc130f, 0x43e00000    ; 06348: v_med3_num_f32 v13, v15, s9, 0x43e00000
    dd 0xd631000e, 0x03fc130e, 0x43e00000    ; 06354: v_med3_num_f32 v14, v14, s9, 0x43e00000
    dd 0xd631000f, 0x03fc1313, 0x43e00000    ; 06360: v_med3_num_f32 v15, v19, s9, 0x43e00000
    dd 0xd6310010, 0x03fc1312, 0x43e00000    ; 0636c: v_med3_num_f32 v16, v18, s9, 0x43e00000
    dd 0xd6310009, 0x03fc1309, 0x43e00000    ; 06378: v_med3_num_f32 v9, v9, s9, 0x43e00000
    dd 0xd6310008, 0x03fc1308, 0x43e00000    ; 06384: v_med3_num_f32 v8, v8, s9, 0x43e00000
    dd 0xd6310011, 0x03fc1319, 0x43e00000    ; 06390: v_med3_num_f32 v17, v25, s9, 0x43e00000
    dd 0xd6310012, 0x03fc1318, 0x43e00000    ; 0639c: v_med3_num_f32 v18, v24, s9, 0x43e00000
    dd 0xd6310005, 0x03fc1305, 0x43e00000    ; 063a8: v_med3_num_f32 v5, v5, s9, 0x43e00000
    dd 0xd6310004, 0x03fc1304, 0x43e00000    ; 063b4: v_med3_num_f32 v4, v4, s9, 0x43e00000
    dd 0xd7690022, 0x02020d0a    ; 063c0: v_cvt_pk_fp8_f32 v34.l, v10, v6
    dd 0xd7694022, 0x02020f03    ; 063c8: v_cvt_pk_fp8_f32 v34.h, v3, v7 op_sel:[0,0,1]
    dd 0xd7690023, 0x02021d0c    ; 063d0: v_cvt_pk_fp8_f32 v35.l, v12, v14
    dd 0xd7694023, 0x02021b0b    ; 063d8: v_cvt_pk_fp8_f32 v35.h, v11, v13 op_sel:[0,0,1]
    dd 0xd769001c, 0x02021110    ; 063e0: v_cvt_pk_fp8_f32 v28.l, v16, v8
    dd 0xd769401c, 0x0202130f    ; 063e8: v_cvt_pk_fp8_f32 v28.h, v15, v9 op_sel:[0,0,1]
    dd 0xd769001d, 0x02020912    ; 063f0: v_cvt_pk_fp8_f32 v29.l, v18, v4
    dd 0xd769401d, 0x02020b11    ; 063f8: v_cvt_pk_fp8_f32 v29.h, v17, v5 op_sel:[0,0,1]
    dd 0x4a062cff, 0x00000800    ; 06400: v_add_nc_u32_e32 v3, 0x800, v22
    dd 0xd9382624, 0x001c2203    ; 06408: ds_store_2addr_b64 v3, v[34:35], v[28:29] offset0:36 offset1:38
    dd 0x8b7e6a7e    ; 06410: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0x32040497    ; 06414: v_lshrrev_b32_e32 v2, 23, v2
    dd 0xd8784841, 0x00000217    ; 06418: ds_store_b8 v23, v2 offset:18497
    dd 0x8c7e007e    ; 06420: s_or_b32 exec_lo, exec_lo, s0
    dd 0xd6580002, 0x028045f7    ; 06424: v_or3_b32 v2, v247, s34, 32
    dd 0xd44c0000, 0x0202040e    ; 0642c: v_cmp_gt_u32_e64 s0, s14, v2
    dd 0x8c090006    ; 06434: s_or_b32 s9, s6, s0
    dd 0xbe802009    ; 06438: s_and_saveexec_b32 s0, s9
    dd 0xbfa50419    ; 0643c: s_cbranch_execz 1049
    dd 0x7e043a80    ; 06440: v_mov_b64_e32 v[2:3], 0
    dd 0x8b097e03    ; 06444: s_and_b32 s9, s3, exec_lo
    dd 0x98098081    ; 06448: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 0644c: s_cmp_lg_u32 s9, 1
    dd 0xbfa2000a    ; 06450: s_cbranch_scc1 10
    dd 0xca200080, 0x0303ee22    ; 06454: v_dual_mov_b32 v3, 0 :: v_dual_add_nc_u32 v2, s34, v247
    dd 0xd6520004, 0x01310502    ; 0645c: v_lshl_add_u64 v[4:5], v[2:3], 2, s[76:77]
    dd 0xee05007c, 0x00000002, 0x00008004    ; 06464: global_load_b32 v2, v[4:5], off offset:128
    dd 0xbfc00000    ; 06470: s_wait_loadcnt 0x0
    dd 0x3e040488    ; 06474: v_lshlrev_b64_e32 v[2:3], 8, v[2:3]
    dd 0x5004041e    ; 06478: v_add_nc_u64_e32 v[2:3], s[30:31], v[2:3]
    dd 0xd6100005, 0x020521a2    ; 0647c: v_bfe_u32 v5, v162, 16, 1
    dd 0xd6100006, 0x020521ab    ; 06484: v_bfe_u32 v6, v171, 16, 1
    dd 0xd6100007, 0x020521a3    ; 0648c: v_bfe_u32 v7, v163, 16, 1
    dd 0xd6100008, 0x020521ac    ; 06494: v_bfe_u32 v8, v172, 16, 1
    dd 0xd6100009, 0x020521a4    ; 0649c: v_bfe_u32 v9, v164, 16, 1
    dd 0xd610000b, 0x020521a6    ; 064a4: v_bfe_u32 v11, v166, 16, 1
    dd 0xd610000c, 0x020521af    ; 064ac: v_bfe_u32 v12, v175, 16, 1
    dd 0xd6550005, 0x03fe0ba2, 0x00007fff    ; 064b4: v_add3_u32 v5, v162, v5, 0x7fff
    dd 0xd6550006, 0x03fe0dab, 0x00007fff    ; 064c0: v_add3_u32 v6, v171, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fa3, 0x00007fff    ; 064cc: v_add3_u32 v7, v163, v7, 0x7fff
    dd 0xd6550008, 0x03fe11ac, 0x00007fff    ; 064d8: v_add3_u32 v8, v172, v8, 0x7fff
    dd 0xd6550009, 0x03fe13a4, 0x00007fff    ; 064e4: v_add3_u32 v9, v164, v9, 0x7fff
    dd 0xd655000b, 0x03fe17a6, 0x00007fff    ; 064f0: v_add3_u32 v11, v166, v11, 0x7fff
    dd 0xd655000d, 0x03fe19af, 0x00007fff    ; 064fc: v_add3_u32 v13, v175, v12, 0x7fff
    dd 0xd6100004, 0x020521aa    ; 06508: v_bfe_u32 v4, v170, 16, 1
    dd 0x361c0aff, 0xffff0000    ; 06510: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x360a0cff, 0xffff0000    ; 06518: v_and_b32_e32 v5, 0xffff0000, v6
    dd 0x361e0eff, 0xffff0000    ; 06520: v_and_b32_e32 v15, 0xffff0000, v7
    dd 0x360c10ff, 0xffff0000    ; 06528: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0x361012ff, 0xffff0000    ; 06530: v_and_b32_e32 v8, 0xffff0000, v9
    dd 0xd6100007, 0x020521ad    ; 06538: v_bfe_u32 v7, v173, 16, 1
    dd 0xd6100009, 0x020521a5    ; 06540: v_bfe_u32 v9, v165, 16, 1
    dd 0xd610000a, 0x020521ae    ; 06548: v_bfe_u32 v10, v174, 16, 1
    dd 0x361816ff, 0xffff0000    ; 06550: v_and_b32_e32 v12, 0xffff0000, v11
    dd 0x36161aff, 0xffff0000    ; 06558: v_and_b32_e32 v11, 0xffff0000, v13
    dd 0xd610000d, 0x020521a7    ; 06560: v_bfe_u32 v13, v167, 16, 1
    dd 0xd6100010, 0x020521b0    ; 06568: v_bfe_u32 v16, v176, 16, 1
    dd 0xd6100011, 0x020521a8    ; 06570: v_bfe_u32 v17, v168, 16, 1
    dd 0xd6100012, 0x020521b1    ; 06578: v_bfe_u32 v18, v177, 16, 1
    dd 0xd6100013, 0x020521a9    ; 06580: v_bfe_u32 v19, v169, 16, 1
    dd 0xd6550004, 0x03fe09aa, 0x00007fff    ; 06588: v_add3_u32 v4, v170, v4, 0x7fff
    dd 0xd6550007, 0x03fe0fad, 0x00007fff    ; 06594: v_add3_u32 v7, v173, v7, 0x7fff
    dd 0xd6550009, 0x03fe13a5, 0x00007fff    ; 065a0: v_add3_u32 v9, v165, v9, 0x7fff
    dd 0xd655000a, 0x03fe15ae, 0x00007fff    ; 065ac: v_add3_u32 v10, v174, v10, 0x7fff
    dd 0xd655000d, 0x03fe1ba7, 0x00007fff    ; 065b8: v_add3_u32 v13, v167, v13, 0x7fff
    dd 0xd6550010, 0x03fe21b0, 0x00007fff    ; 065c4: v_add3_u32 v16, v176, v16, 0x7fff
    dd 0xd6550011, 0x03fe23a8, 0x00007fff    ; 065d0: v_add3_u32 v17, v168, v17, 0x7fff
    dd 0xd6550016, 0x03fe25b1, 0x00007fff    ; 065dc: v_add3_u32 v22, v177, v18, 0x7fff
    dd 0xd6550017, 0x03fe27a9, 0x00007fff    ; 065e8: v_add3_u32 v23, v169, v19, 0x7fff
    dd 0x360808ff, 0xffff0000    ; 065f4: v_and_b32_e32 v4, 0xffff0000, v4
    dd 0x360e0eff, 0xffff0000    ; 065fc: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x361212ff, 0xffff0000    ; 06604: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361414ff, 0xffff0000    ; 0660c: v_and_b32_e32 v10, 0xffff0000, v10
    dd 0x361a1aff, 0xffff0000    ; 06614: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0x362420ff, 0xffff0000    ; 0661c: v_and_b32_e32 v18, 0xffff0000, v16
    dd 0x362022ff, 0xffff0000    ; 06624: v_and_b32_e32 v16, 0xffff0000, v17
    dd 0x36262cff, 0xffff0000    ; 0662c: v_and_b32_e32 v19, 0xffff0000, v22
    dd 0x36222eff, 0xffff0000    ; 06634: v_and_b32_e32 v17, 0xffff0000, v23
    dd 0x8b097e03    ; 0663c: s_and_b32 s9, s3, exec_lo
    dd 0x98098081    ; 06640: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 06644: s_cmp_lg_u32 s9, 1
    dd 0xbfa200ff    ; 06648: s_cbranch_scc1 255
    dd 0x9309ff02, 0x00040005    ; 0664c: s_bfe_u32 s9, s2, 0x40005
    dd 0xbf0a8e09    ; 06654: s_cmp_lt_u32 s9, 14
    dd 0xbfa200fb    ; 06658: s_cbranch_scc1 251
    dd 0x84098409    ; 0665c: s_lshl_b32 s9, s9, 4
    dd 0xca10010e, 0x2d2e0107    ; 06660: v_dual_mov_b32 v45, v14 :: v_dual_mov_b32 v46, v7
    dd 0xd647001e, 0x02062809    ; 06668: v_add_lshl_u32 v30, s9, v20, 1
    dd 0xca100080, 0x1f300109    ; 06670: v_dual_mov_b32 v31, 0 :: v_dual_mov_b32 v48, v9
    dd 0xcf20810b, 0x0000010d, 0x34000032    ; 06678: v_dual_mov_b32 v50, v11 :: v_dual_mov_b32 v52, v13
    dd 0xca2c0113, 0x36163c9f    ; 06684: v_dual_mov_b32 v54, v19 :: v_dual_ashrrev_i32 v23, 31, v30
    dd 0x7e2c031e    ; 0668c: v_mov_b32_e32 v22, v30
    dd 0xd652001a, 0x0409051e    ; 06690: v_lshl_add_u64 v[26:27], v[30:31], 2, v[2:3]
    dd 0xcf408090, 0x001e010f, 0x2c00001e    ; 06698: v_dual_add_nc_u32 v30, 16, v30 :: v_dual_mov_b32 v44, v15
    dd 0xd6520020, 0x04090516    ; 066a4: v_lshl_add_u64 v[32:33], v[22:23], 2, v[2:3]
    dd 0xbf850001    ; 066ac: s_clause 0x1
    dd 0xee05007c, 0x00000026, 0x0000001a    ; 066b0: global_load_b32 v38, v[26:27], off
    dd 0xee05c07c, 0x00000016, 0x00000420    ; 066bc: global_load_b128 v[22:25], v[32:33], off offset:4
    dd 0xd6520022, 0x0409051e    ; 066c8: v_lshl_add_u64 v[34:35], v[30:31], 2, v[2:3]
    dd 0x343e3c9f    ; 066d0: v_ashrrev_i32_e32 v31, 31, v30
    dd 0xbf850001    ; 066d4: s_clause 0x1
    dd 0xee05807c, 0x0000001a, 0x00001420    ; 066d8: global_load_b96 v[26:28], v[32:33], off offset:20
    dd 0xee05007c, 0x00000028, 0x00000022    ; 066e4: global_load_b32 v40, v[34:35], off
    dd 0x7e700311    ; 066f0: v_mov_b32_e32 v56, v17
    dd 0xd652002a, 0x0409051e    ; 066f4: v_lshl_add_u64 v[42:43], v[30:31], 2, v[2:3]
    dd 0xbf850001    ; 066fc: s_clause 0x1
    dd 0xee05c07c, 0x0000001e, 0x0000042a    ; 06700: global_load_b128 v[30:33], v[42:43], off offset:4
    dd 0xee05807c, 0x00000022, 0x0000142a    ; 0670c: global_load_b96 v[34:36], v[42:43], off offset:20
    dd 0xbfc50000    ; 06718: s_wait_xcnt 0x0
    dd 0xca100105, 0x2a2a0104    ; 0671c: v_dual_mov_b32 v42, v5 :: v_dual_mov_b32 v43, v4
    dd 0xbfc00005    ; 06724: s_wait_loadcnt 0x5
    dd 0xcc284004, 0x12020926    ; 06728: v_pk_mul_f32 v[4:5], v[38:39], v[4:5] op_sel_hi:[0,1]
    dd 0xbfc00004    ; 06730: s_wait_loadcnt 0x4
    dd 0xcc28402a, 0x12025516    ; 06734: v_pk_mul_f32 v[42:43], v[22:23], v[42:43] op_sel_hi:[0,1]
    dd 0xca100118, 0x273a0119    ; 0673c: v_dual_mov_b32 v39, v24 :: v_dual_mov_b32 v58, v25
    dd 0xbfc00003    ; 06744: s_wait_loadcnt 0x3
    dd 0xca100118, 0x163c011c    ; 06748: v_dual_mov_b32 v22, v24 :: v_dual_mov_b32 v61, v28
    dd 0xca10011a, 0x3b3c011b    ; 06750: v_dual_mov_b32 v59, v26 :: v_dual_mov_b32 v60, v27
    dd 0xca10011a, 0x181c011b    ; 06758: v_dual_mov_b32 v24, v26 :: v_dual_mov_b32 v29, v27
    dd 0xcc29421a, 0x5a025504    ; 06760: v_pk_add_f32 v[26:27], v[4:5], v[42:43] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294004, 0x1a025504    ; 06768: v_pk_add_f32 v[4:5], v[4:5], v[42:43]
    dd 0x7e4c0317    ; 06770: v_mov_b32_e32 v38, v23
    dd 0xbfc00002    ; 06774: s_wait_loadcnt 0x2
    dd 0xcc28400e, 0x12021d28    ; 06778: v_pk_mul_f32 v[14:15], v[40:41], v[14:15] op_sel_hi:[0,1]
    dd 0xbfc00001    ; 06780: s_wait_loadcnt 0x1
    dd 0xca10011f, 0x28280120    ; 06784: v_dual_mov_b32 v40, v31 :: v_dual_mov_b32 v41, v32
    dd 0xd6100004, 0x02052105    ; 0678c: v_bfe_u32 v4, v5, 16, 1
    dd 0xbfc00000    ; 06794: s_wait_loadcnt 0x0
    dd 0xca100121, 0x2a2a0122    ; 06798: v_dual_mov_b32 v42, v33 :: v_dual_mov_b32 v43, v34
    dd 0xcc28402c, 0x1202591e    ; 067a0: v_pk_mul_f32 v[44:45], v[30:31], v[44:45] op_sel_hi:[0,1]
    dd 0xcc284006, 0x0a020d26    ; 067a8: v_pk_mul_f32 v[6:7], v[38:39], v[6:7] op_sel_hi:[1,0]
    dd 0xcc284016, 0x0a025d16    ; 067b0: v_pk_mul_f32 v[22:23], v[22:23], v[46:47] op_sel_hi:[1,0]
    dd 0xcf208120, 0x00000122, 0x2000001e    ; 067b8: v_dual_mov_b32 v30, v32 :: v_dual_mov_b32 v32, v34
    dd 0xcc28400a, 0x0a02153a    ; 067c4: v_pk_mul_f32 v[10:11], v[58:59], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a026518    ; 067cc: v_pk_mul_f32 v[24:25], v[24:25], v[50:51] op_sel_hi:[1,0]
    dd 0xca100123, 0x3e3e0124    ; 067d4: v_dual_mov_b32 v62, v35 :: v_dual_mov_b32 v63, v36
    dd 0xcc284012, 0x0a02253c    ; 067dc: v_pk_mul_f32 v[18:19], v[60:61], v[18:19] op_sel_hi:[1,0]
    dd 0xcc28401c, 0x0a026d1c    ; 067e4: v_pk_mul_f32 v[28:29], v[28:29], v[54:55] op_sel_hi:[1,0]
    dd 0xd6550004, 0x03fe0905, 0x00007fff    ; 067ec: v_add3_u32 v4, v5, v4, 0x7fff
    dd 0x7e4a0323    ; 067f8: v_mov_b32_e32 v37, v35
    dd 0xcc294226, 0x5a022d06    ; 067fc: v_pk_add_f32 v[38:39], v[6:7], v[22:23] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294006, 0x1a022d06    ; 06804: v_pk_add_f32 v[6:7], v[6:7], v[22:23]
    dd 0xcc284008, 0x0a021128    ; 0680c: v_pk_mul_f32 v[8:9], v[40:41], v[8:9] op_sel_hi:[1,0]
    dd 0xcc284016, 0x0a02611e    ; 06814: v_pk_mul_f32 v[22:23], v[30:31], v[48:49] op_sel_hi:[1,0]
    dd 0xcc29421e, 0x5a02310a    ; 0681c: v_pk_add_f32 v[30:31], v[10:11], v[24:25] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400a, 0x1a02310a    ; 06824: v_pk_add_f32 v[10:11], v[10:11], v[24:25]
    dd 0xcc28400c, 0x0a02192a    ; 0682c: v_pk_mul_f32 v[12:13], v[42:43], v[12:13] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a026920    ; 06834: v_pk_mul_f32 v[24:25], v[32:33], v[52:53] op_sel_hi:[1,0]
    dd 0xcc294220, 0x5a023912    ; 0683c: v_pk_add_f32 v[32:33], v[18:19], v[28:29] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294012, 0x1a023912    ; 06844: v_pk_add_f32 v[18:19], v[18:19], v[28:29]
    dd 0xcc284010, 0x0a02213e    ; 0684c: v_pk_mul_f32 v[16:17], v[62:63], v[16:17] op_sel_hi:[1,0]
    dd 0x360a08ff, 0xffff0000    ; 06854: v_and_b32_e32 v5, 0xffff0000, v4
    dd 0xcc28401c, 0x0a027124    ; 0685c: v_pk_mul_f32 v[28:29], v[36:37], v[56:57] op_sel_hi:[1,0]
    dd 0xcc294222, 0x5a02590e    ; 06864: v_pk_add_f32 v[34:35], v[14:15], v[44:45] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400e, 0x1a02590e    ; 0686c: v_pk_add_f32 v[14:15], v[14:15], v[44:45]
    dd 0xcc294224, 0x5a022d08    ; 06874: v_pk_add_f32 v[36:37], v[8:9], v[22:23] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294008, 0x1a022d08    ; 0687c: v_pk_add_f32 v[8:9], v[8:9], v[22:23]
    dd 0xcc294216, 0x5a02310c    ; 06884: v_pk_add_f32 v[22:23], v[12:13], v[24:25] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400c, 0x1a02310c    ; 0688c: v_pk_add_f32 v[12:13], v[12:13], v[24:25]
    dd 0xd6100006, 0x0205211a    ; 06894: v_bfe_u32 v6, v26, 16, 1
    dd 0xd6100008, 0x02052113    ; 0689c: v_bfe_u32 v8, v19, 16, 1
    dd 0xd610000a, 0x02052120    ; 068a4: v_bfe_u32 v10, v32, 16, 1
    dd 0xd610000c, 0x0205210b    ; 068ac: v_bfe_u32 v12, v11, 16, 1
    dd 0xd610000e, 0x0205211e    ; 068b4: v_bfe_u32 v14, v30, 16, 1
    dd 0xcc294218, 0x5a023910    ; 068bc: v_pk_add_f32 v[24:25], v[16:17], v[28:29] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294010, 0x1a023910    ; 068c4: v_pk_add_f32 v[16:17], v[16:17], v[28:29]
    dd 0xd6100012, 0x02052107    ; 068cc: v_bfe_u32 v18, v7, 16, 1
    dd 0xd6100017, 0x02052126    ; 068d4: v_bfe_u32 v23, v38, 16, 1
    dd 0xd6550006, 0x03fe0d1a, 0x00007fff    ; 068dc: v_add3_u32 v6, v26, v6, 0x7fff
    dd 0xd6100010, 0x0205210f    ; 068e8: v_bfe_u32 v16, v15, 16, 1
    dd 0xd6100019, 0x02052122    ; 068f0: v_bfe_u32 v25, v34, 16, 1
    dd 0xd655000e, 0x03fe1d1e, 0x00007fff    ; 068f8: v_add3_u32 v14, v30, v14, 0x7fff
    dd 0xd655000b, 0x03fe190b, 0x00007fff    ; 06904: v_add3_u32 v11, v11, v12, 0x7fff
    dd 0xd655000a, 0x03fe1520, 0x00007fff    ; 06910: v_add3_u32 v10, v32, v10, 0x7fff
    dd 0xd6550008, 0x03fe1113, 0x00007fff    ; 0691c: v_add3_u32 v8, v19, v8, 0x7fff
    dd 0xd610000c, 0x02052111    ; 06928: v_bfe_u32 v12, v17, 16, 1
    dd 0xd610001a, 0x02052118    ; 06930: v_bfe_u32 v26, v24, 16, 1
    dd 0xd610001b, 0x0205210d    ; 06938: v_bfe_u32 v27, v13, 16, 1
    dd 0xd610001c, 0x02052116    ; 06940: v_bfe_u32 v28, v22, 16, 1
    dd 0xd610001d, 0x02052109    ; 06948: v_bfe_u32 v29, v9, 16, 1
    dd 0xd610001e, 0x02052124    ; 06950: v_bfe_u32 v30, v36, 16, 1
    dd 0xd6550017, 0x03fe2f26, 0x00007fff    ; 06958: v_add3_u32 v23, v38, v23, 0x7fff
    dd 0xd6550007, 0x03fe2507, 0x00007fff    ; 06964: v_add3_u32 v7, v7, v18, 0x7fff
    dd 0xd6550019, 0x03fe3322, 0x00007fff    ; 06970: v_add3_u32 v25, v34, v25, 0x7fff
    dd 0xd655000f, 0x03fe210f, 0x00007fff    ; 0697c: v_add3_u32 v15, v15, v16, 0x7fff
    dd 0x362610ff, 0xffff0000    ; 06988: v_and_b32_e32 v19, 0xffff0000, v8
    dd 0x362414ff, 0xffff0000    ; 06990: v_and_b32_e32 v18, 0xffff0000, v10
    dd 0x36141cff, 0xffff0000    ; 06998: v_and_b32_e32 v10, 0xffff0000, v14
    dd 0xd6550008, 0x03fe3d24, 0x00007fff    ; 069a0: v_add3_u32 v8, v36, v30, 0x7fff
    dd 0xd6550009, 0x03fe3b09, 0x00007fff    ; 069ac: v_add3_u32 v9, v9, v29, 0x7fff
    dd 0xd655000c, 0x03fe1911, 0x00007fff    ; 069b8: v_add3_u32 v12, v17, v12, 0x7fff
    dd 0xd655000e, 0x03fe3518, 0x00007fff    ; 069c4: v_add3_u32 v14, v24, v26, 0x7fff
    dd 0xd655000d, 0x03fe370d, 0x00007fff    ; 069d0: v_add3_u32 v13, v13, v27, 0x7fff
    dd 0xd6550016, 0x03fe3916, 0x00007fff    ; 069dc: v_add3_u32 v22, v22, v28, 0x7fff
    dd 0x36080cff, 0xffff0000    ; 069e8: v_and_b32_e32 v4, 0xffff0000, v6
    dd 0x361616ff, 0xffff0000    ; 069f0: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0x360e0eff, 0xffff0000    ; 069f8: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x360c2eff, 0xffff0000    ; 06a00: v_and_b32_e32 v6, 0xffff0000, v23
    dd 0x361e1eff, 0xffff0000    ; 06a08: v_and_b32_e32 v15, 0xffff0000, v15
    dd 0x362218ff, 0xffff0000    ; 06a10: v_and_b32_e32 v17, 0xffff0000, v12
    dd 0x36201cff, 0xffff0000    ; 06a18: v_and_b32_e32 v16, 0xffff0000, v14
    dd 0x361a1aff, 0xffff0000    ; 06a20: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0x36182cff, 0xffff0000    ; 06a28: v_and_b32_e32 v12, 0xffff0000, v22
    dd 0x361212ff, 0xffff0000    ; 06a30: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361010ff, 0xffff0000    ; 06a38: v_and_b32_e32 v8, 0xffff0000, v8
    dd 0x361c32ff, 0xffff0000    ; 06a40: v_and_b32_e32 v14, 0xffff0000, v25
    dd 0xd62a0516, 0x04390104    ; 06a48: v_max3_num_f32 v22, |v4|, 0, |v14|
    dd 0xca100104, 0x18180106    ; 06a50: v_dual_mov_b32 v24, v4 :: v_dual_mov_b32 v25, v6
    dd 0xd60b001c, 0x0015fff7, 0x00000090    ; 06a58: v_mad_u32_u24 v28, v247, 0x90, s5
    dd 0xca10010a, 0x1a1a0112    ; 06a64: v_dual_mov_b32 v26, v10 :: v_dual_mov_b32 v27, v18
    dd 0xd62a0616, 0x043e0b16    ; 06a6c: v_max3_num_f32 v22, v22, |v5|, |v15|
    dd 0x7f3a3880    ; 06a74: v_mov_b16_e32 v29.h, 0
    dd 0xca100108, 0x1f20010c    ; 06a78: v_dual_mov_b32 v31, v8 :: v_dual_mov_b32 v32, v12
    dd 0xbe8900ff, 0xc3e00000    ; 06a80: s_mov_b32 s9, 0xc3e00000
    dd 0xd62a0616, 0x04220d16    ; 06a88: v_max3_num_f32 v22, v22, |v6|, |v8|
    dd 0x7f44399d    ; 06a90: v_mov_b16_e32 v34.h, v29.h
    dd 0x7e10030f    ; 06a94: v_mov_b32_e32 v8, v15
    dd 0x7e44399d    ; 06a98: v_mov_b16_e32 v34.l, v29.h
    dd 0x7e46399d    ; 06a9c: v_mov_b16_e32 v35.l, v29.h
    dd 0xd62a0616, 0x04260f16    ; 06aa0: v_max3_num_f32 v22, v22, |v7|, |v9|
    dd 0x7f46399d    ; 06aa8: v_mov_b16_e32 v35.h, v29.h
    dd 0x7e3a399d    ; 06aac: v_mov_b16_e32 v29.l, v29.h
    dd 0x7e3c030e    ; 06ab0: v_mov_b32_e32 v30, v14
    dd 0xd62a0616, 0x04321516    ; 06ab4: v_max3_num_f32 v22, v22, |v10|, |v12|
    dd 0xd62a0616, 0x04361716    ; 06abc: v_max3_num_f32 v22, v22, |v11|, |v13|
    dd 0xd62a0616, 0x04422516    ; 06ac4: v_max3_num_f32 v22, v22, |v18|, |v16|
    dd 0x7e24030b    ; 06acc: v_mov_b32_e32 v18, v11
    dd 0xd62a0616, 0x04462716    ; 06ad0: v_max3_num_f32 v22, v22, |v19|, |v17|
    dd 0xd6730017, 0x02812116    ; 06ad8: v_permlane_xor_b32 v23, v22, 16, 32
    dd 0xd62a0004, 0x03fe2f16, 0x38d1b717    ; 06ae0: v_max3_num_f32 v4, v22, v23, 0x38d1b717
    dd 0x4a2c2b1c    ; 06aec: v_add_nc_u32_e32 v22, v28, v21
    dd 0x7e38399d    ; 06af0: v_mov_b16_e32 v28.l, v29.h
    dd 0x7f38399d    ; 06af4: v_mov_b16_e32 v28.h, v29.h
    dd 0xc8d008ff, 0x04200110, 0x3b124925    ; 06af8: v_dual_mul_f32 v4, 0x3b124925, v4 :: v_dual_mov_b32 v33, v16
    dd 0xbe8a00ff, 0x007fffff    ; 06b04: s_mov_b32 s10, 0x7fffff
    dd 0xcf21010d, 0x0000000a, 0x04000410    ; 06b0c: v_dual_mov_b32 v16, v13 :: v_dual_add_nc_u32 v4, s10, v4
    dd 0x360c08ff, 0xff800000    ; 06b18: v_and_b32_e32 v6, 0xff800000, v4
    dd 0xbe8a00ff, 0x7f000000    ; 06b20: s_mov_b32 s10, 0x7f000000
    dd 0xcf50800a, 0x00060105, 0x0600000a    ; 06b28: v_dual_sub_nc_u32 v10, s10, v6 :: v_dual_mov_b32 v6, v5
    dd 0xcc28400c, 0x0a021518    ; 06b34: v_pk_mul_f32 v[12:13], v[24:25], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284006, 0x0a021506    ; 06b3c: v_pk_mul_f32 v[6:7], v[6:7], v[10:11] op_sel_hi:[1,0]
    dd 0xcc28400e, 0x0a02151a    ; 06b44: v_pk_mul_f32 v[14:15], v[26:27], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284012, 0x0a021512    ; 06b4c: v_pk_mul_f32 v[18:19], v[18:19], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a02151e    ; 06b54: v_pk_mul_f32 v[24:25], v[30:31], v[10:11] op_sel_hi:[1,0]
    dd 0xd6310005, 0x03fc130d, 0x43e00000    ; 06b5c: v_med3_num_f32 v5, v13, s9, 0x43e00000
    dd 0xd6310007, 0x03fc1307, 0x43e00000    ; 06b68: v_med3_num_f32 v7, v7, s9, 0x43e00000
    dd 0xcc284008, 0x0a021508    ; 06b74: v_pk_mul_f32 v[8:9], v[8:9], v[10:11] op_sel_hi:[1,0]
    dd 0xcc28401a, 0x0a021520    ; 06b7c: v_pk_mul_f32 v[26:27], v[32:33], v[10:11] op_sel_hi:[1,0]
    dd 0xd631000c, 0x03fc130c, 0x43e00000    ; 06b84: v_med3_num_f32 v12, v12, s9, 0x43e00000
    dd 0xd6310006, 0x03fc1306, 0x43e00000    ; 06b90: v_med3_num_f32 v6, v6, s9, 0x43e00000
    dd 0xd7694022, 0x02020f05    ; 06b9c: v_cvt_pk_fp8_f32 v34.h, v5, v7 op_sel:[0,0,1]
    dd 0x4a0a2cff, 0x00001000    ; 06ba4: v_add_nc_u32_e32 v5, 0x1000, v22
    dd 0xcc28400a, 0x0a021510    ; 06bac: v_pk_mul_f32 v[10:11], v[16:17], v[10:11] op_sel_hi:[1,0]
    dd 0xd631000d, 0x03fc130f, 0x43e00000    ; 06bb4: v_med3_num_f32 v13, v15, s9, 0x43e00000
    dd 0xd631000e, 0x03fc130e, 0x43e00000    ; 06bc0: v_med3_num_f32 v14, v14, s9, 0x43e00000
    dd 0xd631000f, 0x03fc1313, 0x43e00000    ; 06bcc: v_med3_num_f32 v15, v19, s9, 0x43e00000
    dd 0xd6310010, 0x03fc1312, 0x43e00000    ; 06bd8: v_med3_num_f32 v16, v18, s9, 0x43e00000
    dd 0xd6310011, 0x03fc1319, 0x43e00000    ; 06be4: v_med3_num_f32 v17, v25, s9, 0x43e00000
    dd 0xd6310012, 0x03fc1318, 0x43e00000    ; 06bf0: v_med3_num_f32 v18, v24, s9, 0x43e00000
    dd 0xd6310009, 0x03fc1309, 0x43e00000    ; 06bfc: v_med3_num_f32 v9, v9, s9, 0x43e00000
    dd 0xd6310008, 0x03fc1308, 0x43e00000    ; 06c08: v_med3_num_f32 v8, v8, s9, 0x43e00000
    dd 0xd6310013, 0x03fc131b, 0x43e00000    ; 06c14: v_med3_num_f32 v19, v27, s9, 0x43e00000
    dd 0xd6310017, 0x03fc131a, 0x43e00000    ; 06c20: v_med3_num_f32 v23, v26, s9, 0x43e00000
    dd 0xd631000b, 0x03fc130b, 0x43e00000    ; 06c2c: v_med3_num_f32 v11, v11, s9, 0x43e00000
    dd 0xd631000a, 0x03fc130a, 0x43e00000    ; 06c38: v_med3_num_f32 v10, v10, s9, 0x43e00000
    dd 0xd7690022, 0x02020d0c    ; 06c44: v_cvt_pk_fp8_f32 v34.l, v12, v6
    dd 0xd7690023, 0x0202210e    ; 06c4c: v_cvt_pk_fp8_f32 v35.l, v14, v16
    dd 0xd7694023, 0x02021f0d    ; 06c54: v_cvt_pk_fp8_f32 v35.h, v13, v15 op_sel:[0,0,1]
    dd 0xd769001c, 0x02021112    ; 06c5c: v_cvt_pk_fp8_f32 v28.l, v18, v8
    dd 0xd769401c, 0x02021311    ; 06c64: v_cvt_pk_fp8_f32 v28.h, v17, v9 op_sel:[0,0,1]
    dd 0xd769001d, 0x02021517    ; 06c6c: v_cvt_pk_fp8_f32 v29.l, v23, v10
    dd 0xd769401d, 0x02021713    ; 06c74: v_cvt_pk_fp8_f32 v29.h, v19, v11 op_sel:[0,0,1]
    dd 0xd6460017, 0x001d05f7    ; 06c7c: v_lshl_add_u32 v23, v247, 2, s7
    dd 0xd9384240, 0x001c2205    ; 06c84: ds_store_2addr_b64 v5, v[34:35], v[28:29] offset0:64 offset1:66
    dd 0xbe89206a    ; 06c8c: s_and_saveexec_b32 s9, vcc_lo
    dd 0x32080897    ; 06c90: v_lshrrev_b32_e32 v4, 23, v4
    dd 0xd8784880, 0x00000417    ; 06c94: ds_store_b8 v23, v4 offset:18560
    dd 0x8c7e097e    ; 06c9c: s_or_b32 exec_lo, exec_lo, s9
    dd 0xd6100005, 0x02052192    ; 06ca0: v_bfe_u32 v5, v146, 16, 1
    dd 0xd6100006, 0x0205219b    ; 06ca8: v_bfe_u32 v6, v155, 16, 1
    dd 0xd6100007, 0x02052193    ; 06cb0: v_bfe_u32 v7, v147, 16, 1
    dd 0xd6100008, 0x0205219c    ; 06cb8: v_bfe_u32 v8, v156, 16, 1
    dd 0xd6100009, 0x02052194    ; 06cc0: v_bfe_u32 v9, v148, 16, 1
    dd 0xd610000b, 0x02052196    ; 06cc8: v_bfe_u32 v11, v150, 16, 1
    dd 0xd610000c, 0x0205219f    ; 06cd0: v_bfe_u32 v12, v159, 16, 1
    dd 0xd6550005, 0x03fe0b92, 0x00007fff    ; 06cd8: v_add3_u32 v5, v146, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d9b, 0x00007fff    ; 06ce4: v_add3_u32 v6, v155, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f93, 0x00007fff    ; 06cf0: v_add3_u32 v7, v147, v7, 0x7fff
    dd 0xd6550008, 0x03fe119c, 0x00007fff    ; 06cfc: v_add3_u32 v8, v156, v8, 0x7fff
    dd 0xd6550009, 0x03fe1394, 0x00007fff    ; 06d08: v_add3_u32 v9, v148, v9, 0x7fff
    dd 0xd655000b, 0x03fe1796, 0x00007fff    ; 06d14: v_add3_u32 v11, v150, v11, 0x7fff
    dd 0xd655000d, 0x03fe199f, 0x00007fff    ; 06d20: v_add3_u32 v13, v159, v12, 0x7fff
    dd 0xd6100004, 0x0205219a    ; 06d2c: v_bfe_u32 v4, v154, 16, 1
    dd 0x361c0aff, 0xffff0000    ; 06d34: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x360a0cff, 0xffff0000    ; 06d3c: v_and_b32_e32 v5, 0xffff0000, v6
    dd 0x361e0eff, 0xffff0000    ; 06d44: v_and_b32_e32 v15, 0xffff0000, v7
    dd 0x360c10ff, 0xffff0000    ; 06d4c: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0x361012ff, 0xffff0000    ; 06d54: v_and_b32_e32 v8, 0xffff0000, v9
    dd 0xd6100007, 0x0205219d    ; 06d5c: v_bfe_u32 v7, v157, 16, 1
    dd 0xd6100009, 0x02052195    ; 06d64: v_bfe_u32 v9, v149, 16, 1
    dd 0xd610000a, 0x0205219e    ; 06d6c: v_bfe_u32 v10, v158, 16, 1
    dd 0x361816ff, 0xffff0000    ; 06d74: v_and_b32_e32 v12, 0xffff0000, v11
    dd 0x36161aff, 0xffff0000    ; 06d7c: v_and_b32_e32 v11, 0xffff0000, v13
    dd 0xd610000d, 0x02052197    ; 06d84: v_bfe_u32 v13, v151, 16, 1
    dd 0xd6100010, 0x020521a0    ; 06d8c: v_bfe_u32 v16, v160, 16, 1
    dd 0xd6100011, 0x02052198    ; 06d94: v_bfe_u32 v17, v152, 16, 1
    dd 0xd6100012, 0x020521a1    ; 06d9c: v_bfe_u32 v18, v161, 16, 1
    dd 0xd6100013, 0x02052199    ; 06da4: v_bfe_u32 v19, v153, 16, 1
    dd 0xd6550004, 0x03fe099a, 0x00007fff    ; 06dac: v_add3_u32 v4, v154, v4, 0x7fff
    dd 0xd6550007, 0x03fe0f9d, 0x00007fff    ; 06db8: v_add3_u32 v7, v157, v7, 0x7fff
    dd 0xd6550009, 0x03fe1395, 0x00007fff    ; 06dc4: v_add3_u32 v9, v149, v9, 0x7fff
    dd 0xd655000a, 0x03fe159e, 0x00007fff    ; 06dd0: v_add3_u32 v10, v158, v10, 0x7fff
    dd 0xd655000d, 0x03fe1b97, 0x00007fff    ; 06ddc: v_add3_u32 v13, v151, v13, 0x7fff
    dd 0xd6550010, 0x03fe21a0, 0x00007fff    ; 06de8: v_add3_u32 v16, v160, v16, 0x7fff
    dd 0xd6550011, 0x03fe2398, 0x00007fff    ; 06df4: v_add3_u32 v17, v152, v17, 0x7fff
    dd 0xd6550018, 0x03fe25a1, 0x00007fff    ; 06e00: v_add3_u32 v24, v161, v18, 0x7fff
    dd 0xd6550019, 0x03fe2799, 0x00007fff    ; 06e0c: v_add3_u32 v25, v153, v19, 0x7fff
    dd 0x360808ff, 0xffff0000    ; 06e18: v_and_b32_e32 v4, 0xffff0000, v4
    dd 0x360e0eff, 0xffff0000    ; 06e20: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x361212ff, 0xffff0000    ; 06e28: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361414ff, 0xffff0000    ; 06e30: v_and_b32_e32 v10, 0xffff0000, v10
    dd 0x361a1aff, 0xffff0000    ; 06e38: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0x362420ff, 0xffff0000    ; 06e40: v_and_b32_e32 v18, 0xffff0000, v16
    dd 0x362022ff, 0xffff0000    ; 06e48: v_and_b32_e32 v16, 0xffff0000, v17
    dd 0x362630ff, 0xffff0000    ; 06e50: v_and_b32_e32 v19, 0xffff0000, v24
    dd 0x362232ff, 0xffff0000    ; 06e58: v_and_b32_e32 v17, 0xffff0000, v25
    dd 0x8b097e03    ; 06e60: s_and_b32 s9, s3, exec_lo
    dd 0x98098081    ; 06e64: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 06e68: s_cmp_lg_u32 s9, 1
    dd 0xbfa20100    ; 06e6c: s_cbranch_scc1 256
    dd 0x8109a002    ; 06e70: s_add_co_i32 s9, s2, 32
    dd 0x9309ff09, 0x00040005    ; 06e74: s_bfe_u32 s9, s9, 0x40005
    dd 0xbf0a8e09    ; 06e7c: s_cmp_lt_u32 s9, 14
    dd 0xbfa200fb    ; 06e80: s_cbranch_scc1 251
    dd 0x84098409    ; 06e84: s_lshl_b32 s9, s9, 4
    dd 0xca10010e, 0x2d2e0107    ; 06e88: v_dual_mov_b32 v45, v14 :: v_dual_mov_b32 v46, v7
    dd 0xd6470020, 0x02062809    ; 06e90: v_add_lshl_u32 v32, s9, v20, 1
    dd 0xca100080, 0x21300109    ; 06e98: v_dual_mov_b32 v33, 0 :: v_dual_mov_b32 v48, v9
    dd 0xcf20810b, 0x0000010d, 0x34000032    ; 06ea0: v_dual_mov_b32 v50, v11 :: v_dual_mov_b32 v52, v13
    dd 0xca2c0113, 0x3618409f    ; 06eac: v_dual_mov_b32 v54, v19 :: v_dual_ashrrev_i32 v25, 31, v32
    dd 0x7e300320    ; 06eb4: v_mov_b32_e32 v24, v32
    dd 0xd652001c, 0x04090520    ; 06eb8: v_lshl_add_u64 v[28:29], v[32:33], 2, v[2:3]
    dd 0xcf408090, 0x0020010f, 0x2c000020    ; 06ec0: v_dual_add_nc_u32 v32, 16, v32 :: v_dual_mov_b32 v44, v15
    dd 0xd6520022, 0x04090518    ; 06ecc: v_lshl_add_u64 v[34:35], v[24:25], 2, v[2:3]
    dd 0xbf850001    ; 06ed4: s_clause 0x1
    dd 0xee05007c, 0x00000028, 0x0000001c    ; 06ed8: global_load_b32 v40, v[28:29], off
    dd 0xee05c07c, 0x00000018, 0x00000422    ; 06ee4: global_load_b128 v[24:27], v[34:35], off offset:4
    dd 0xd6520024, 0x04090520    ; 06ef0: v_lshl_add_u64 v[36:37], v[32:33], 2, v[2:3]
    dd 0x3442409f    ; 06ef8: v_ashrrev_i32_e32 v33, 31, v32
    dd 0xbf850001    ; 06efc: s_clause 0x1
    dd 0xee05807c, 0x0000001c, 0x00001422    ; 06f00: global_load_b96 v[28:30], v[34:35], off offset:20
    dd 0xee05007c, 0x0000002a, 0x00000024    ; 06f0c: global_load_b32 v42, v[36:37], off
    dd 0x7e700311    ; 06f18: v_mov_b32_e32 v56, v17
    dd 0xd6520002, 0x04090520    ; 06f1c: v_lshl_add_u64 v[2:3], v[32:33], 2, v[2:3]
    dd 0xbf850001    ; 06f24: s_clause 0x1
    dd 0xee05c07c, 0x00000020, 0x00000402    ; 06f28: global_load_b128 v[32:35], v[2:3], off offset:4
    dd 0xee05807c, 0x00000024, 0x00001402    ; 06f34: global_load_b96 v[36:38], v[2:3], off offset:20
    dd 0xbfc50000    ; 06f40: s_wait_xcnt 0x0
    dd 0xca100105, 0x02020104    ; 06f44: v_dual_mov_b32 v2, v5 :: v_dual_mov_b32 v3, v4
    dd 0xbfc00005    ; 06f4c: s_wait_loadcnt 0x5
    dd 0xcc284004, 0x12020928    ; 06f50: v_pk_mul_f32 v[4:5], v[40:41], v[4:5] op_sel_hi:[0,1]
    dd 0xbfc00004    ; 06f58: s_wait_loadcnt 0x4
    dd 0xcc284002, 0x12020518    ; 06f5c: v_pk_mul_f32 v[2:3], v[24:25], v[2:3] op_sel_hi:[0,1]
    dd 0xca100119, 0x2828011a    ; 06f64: v_dual_mov_b32 v40, v25 :: v_dual_mov_b32 v41, v26
    dd 0xbfc00003    ; 06f6c: s_wait_loadcnt 0x3
    dd 0xca10011b, 0x3a3a011c    ; 06f70: v_dual_mov_b32 v58, v27 :: v_dual_mov_b32 v59, v28
    dd 0xca10011d, 0x3c3c011e    ; 06f78: v_dual_mov_b32 v60, v29 :: v_dual_mov_b32 v61, v30
    dd 0xcf20811a, 0x0000011c, 0x1a000018    ; 06f80: v_dual_mov_b32 v24, v26 :: v_dual_mov_b32 v26, v28
    dd 0x7e3e031d    ; 06f8c: v_mov_b32_e32 v31, v29
    dd 0xcc29421c, 0x5a020504    ; 06f90: v_pk_add_f32 v[28:29], v[4:5], v[2:3] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294002, 0x1a020504    ; 06f98: v_pk_add_f32 v[2:3], v[4:5], v[2:3]
    dd 0xbfc00001    ; 06fa0: s_wait_loadcnt 0x1
    dd 0xca100121, 0x04040122    ; 06fa4: v_dual_mov_b32 v4, v33 :: v_dual_mov_b32 v5, v34
    dd 0xcc28402c, 0x12025920    ; 06fac: v_pk_mul_f32 v[44:45], v[32:33], v[44:45] op_sel_hi:[0,1]
    dd 0xbfc00000    ; 06fb4: s_wait_loadcnt 0x0
    dd 0xcf208122, 0x00000124, 0x22000020    ; 06fb8: v_dual_mov_b32 v32, v34 :: v_dual_mov_b32 v34, v36
    dd 0xcc284006, 0x0a020d28    ; 06fc4: v_pk_mul_f32 v[6:7], v[40:41], v[6:7] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a025d18    ; 06fcc: v_pk_mul_f32 v[24:25], v[24:25], v[46:47] op_sel_hi:[1,0]
    dd 0xcc28400a, 0x0a02153a    ; 06fd4: v_pk_mul_f32 v[10:11], v[58:59], v[10:11] op_sel_hi:[1,0]
    dd 0xcc28401a, 0x0a02651a    ; 06fdc: v_pk_mul_f32 v[26:27], v[26:27], v[50:51] op_sel_hi:[1,0]
    dd 0xcc284012, 0x0a02253c    ; 06fe4: v_pk_mul_f32 v[18:19], v[60:61], v[18:19] op_sel_hi:[1,0]
    dd 0xcc28401e, 0x0a026d1e    ; 06fec: v_pk_mul_f32 v[30:31], v[30:31], v[54:55] op_sel_hi:[1,0]
    dd 0xcc284004, 0x0a021104    ; 06ff4: v_pk_mul_f32 v[4:5], v[4:5], v[8:9] op_sel_hi:[1,0]
    dd 0xcc284008, 0x0a026120    ; 06ffc: v_pk_mul_f32 v[8:9], v[32:33], v[48:49] op_sel_hi:[1,0]
    dd 0xcc294228, 0x5a023106    ; 07004: v_pk_add_f32 v[40:41], v[6:7], v[24:25] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294006, 0x1a023106    ; 0700c: v_pk_add_f32 v[6:7], v[6:7], v[24:25]
    dd 0xcc294218, 0x5a02350a    ; 07014: v_pk_add_f32 v[24:25], v[10:11], v[26:27] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400a, 0x1a02350a    ; 0701c: v_pk_add_f32 v[10:11], v[10:11], v[26:27]
    dd 0xcc294220, 0x5a023d12    ; 07024: v_pk_add_f32 v[32:33], v[18:19], v[30:31] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xd6100002, 0x02052103    ; 0702c: v_bfe_u32 v2, v3, 16, 1
    dd 0xcc28400e, 0x12021d2a    ; 07034: v_pk_mul_f32 v[14:15], v[42:43], v[14:15] op_sel_hi:[0,1]
    dd 0xca100123, 0x2a2a0124    ; 0703c: v_dual_mov_b32 v42, v35 :: v_dual_mov_b32 v43, v36
    dd 0xcc28401a, 0x0a026922    ; 07044: v_pk_mul_f32 v[26:27], v[34:35], v[52:53] op_sel_hi:[1,0]
    dd 0xcc294012, 0x1a023d12    ; 0704c: v_pk_add_f32 v[18:19], v[18:19], v[30:31]
    dd 0xcc294222, 0x5a021104    ; 07054: v_pk_add_f32 v[34:35], v[4:5], v[8:9] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294008, 0x1a021104    ; 0705c: v_pk_add_f32 v[8:9], v[4:5], v[8:9]
    dd 0xca100125, 0x3e3e0126    ; 07064: v_dual_mov_b32 v62, v37 :: v_dual_mov_b32 v63, v38
    dd 0xd6100005, 0x02052120    ; 0706c: v_bfe_u32 v5, v32, 16, 1
    dd 0xd6100008, 0x0205210b    ; 07074: v_bfe_u32 v8, v11, 16, 1
    dd 0xd6550012, 0x03fe0503, 0x00007fff    ; 0707c: v_add3_u32 v18, v3, v2, 0x7fff
    dd 0x7e4e0325    ; 07088: v_mov_b32_e32 v39, v37
    dd 0xcc28400c, 0x0a02192a    ; 0708c: v_pk_mul_f32 v[12:13], v[42:43], v[12:13] op_sel_hi:[1,0]
    dd 0xcc284010, 0x0a02213e    ; 07094: v_pk_mul_f32 v[16:17], v[62:63], v[16:17] op_sel_hi:[1,0]
    dd 0xd6550008, 0x03fe110b, 0x00007fff    ; 0709c: v_add3_u32 v8, v11, v8, 0x7fff
    dd 0xd655000b, 0x03fe0b20, 0x00007fff    ; 070a8: v_add3_u32 v11, v32, v5, 0x7fff
    dd 0x360a24ff, 0xffff0000    ; 070b4: v_and_b32_e32 v5, 0xffff0000, v18
    dd 0xcc28401e, 0x0a027126    ; 070bc: v_pk_mul_f32 v[30:31], v[38:39], v[56:57] op_sel_hi:[1,0]
    dd 0xcc294224, 0x5a02590e    ; 070c4: v_pk_add_f32 v[36:37], v[14:15], v[44:45] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400e, 0x1a02590e    ; 070cc: v_pk_add_f32 v[14:15], v[14:15], v[44:45]
    dd 0xcc294226, 0x5a02350c    ; 070d4: v_pk_add_f32 v[38:39], v[12:13], v[26:27] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400c, 0x1a02350c    ; 070dc: v_pk_add_f32 v[12:13], v[12:13], v[26:27]
    dd 0xd6100006, 0x0205211c    ; 070e4: v_bfe_u32 v6, v28, 16, 1
    dd 0xd6100004, 0x02052113    ; 070ec: v_bfe_u32 v4, v19, 16, 1
    dd 0xd610000a, 0x02052118    ; 070f4: v_bfe_u32 v10, v24, 16, 1
    dd 0xd610000c, 0x02052107    ; 070fc: v_bfe_u32 v12, v7, 16, 1
    dd 0xd610000e, 0x02052128    ; 07104: v_bfe_u32 v14, v40, 16, 1
    dd 0xcc294202, 0x5a023d10    ; 0710c: v_pk_add_f32 v[2:3], v[16:17], v[30:31] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294010, 0x1a023d10    ; 07114: v_pk_add_f32 v[16:17], v[16:17], v[30:31]
    dd 0xd6550006, 0x03fe0d1c, 0x00007fff    ; 0711c: v_add3_u32 v6, v28, v6, 0x7fff
    dd 0xd6100003, 0x0205210f    ; 07128: v_bfe_u32 v3, v15, 16, 1
    dd 0xd6100010, 0x02052124    ; 07130: v_bfe_u32 v16, v36, 16, 1
    dd 0xd655000e, 0x03fe1d28, 0x00007fff    ; 07138: v_add3_u32 v14, v40, v14, 0x7fff
    dd 0xd6550007, 0x03fe1907, 0x00007fff    ; 07144: v_add3_u32 v7, v7, v12, 0x7fff
    dd 0xd655000a, 0x03fe1518, 0x00007fff    ; 07150: v_add3_u32 v10, v24, v10, 0x7fff
    dd 0xd655000c, 0x03fe0913, 0x00007fff    ; 0715c: v_add3_u32 v12, v19, v4, 0x7fff
    dd 0xd6100018, 0x02052111    ; 07168: v_bfe_u32 v24, v17, 16, 1
    dd 0xd6100019, 0x02052102    ; 07170: v_bfe_u32 v25, v2, 16, 1
    dd 0xd610001a, 0x0205210d    ; 07178: v_bfe_u32 v26, v13, 16, 1
    dd 0xd610001b, 0x02052126    ; 07180: v_bfe_u32 v27, v38, 16, 1
    dd 0xd610001c, 0x02052109    ; 07188: v_bfe_u32 v28, v9, 16, 1
    dd 0xd610001d, 0x02052122    ; 07190: v_bfe_u32 v29, v34, 16, 1
    dd 0x36080cff, 0xffff0000    ; 07198: v_and_b32_e32 v4, 0xffff0000, v6
    dd 0xd655001e, 0x03fe2124, 0x00007fff    ; 071a0: v_add3_u32 v30, v36, v16, 0x7fff
    dd 0xd6550003, 0x03fe070f, 0x00007fff    ; 071ac: v_add3_u32 v3, v15, v3, 0x7fff
    dd 0x362618ff, 0xffff0000    ; 071b8: v_and_b32_e32 v19, 0xffff0000, v12
    dd 0x362416ff, 0xffff0000    ; 071c0: v_and_b32_e32 v18, 0xffff0000, v11
    dd 0x361610ff, 0xffff0000    ; 071c8: v_and_b32_e32 v11, 0xffff0000, v8
    dd 0x360c1cff, 0xffff0000    ; 071d0: v_and_b32_e32 v6, 0xffff0000, v14
    dd 0xd6550008, 0x03fe3b22, 0x00007fff    ; 071d8: v_add3_u32 v8, v34, v29, 0x7fff
    dd 0xd6550009, 0x03fe3909, 0x00007fff    ; 071e4: v_add3_u32 v9, v9, v28, 0x7fff
    dd 0xd655000c, 0x03fe3111, 0x00007fff    ; 071f0: v_add3_u32 v12, v17, v24, 0x7fff
    dd 0xd6550002, 0x03fe3302, 0x00007fff    ; 071fc: v_add3_u32 v2, v2, v25, 0x7fff
    dd 0xd655000d, 0x03fe350d, 0x00007fff    ; 07208: v_add3_u32 v13, v13, v26, 0x7fff
    dd 0xd655000e, 0x03fe3726, 0x00007fff    ; 07214: v_add3_u32 v14, v38, v27, 0x7fff
    dd 0x361414ff, 0xffff0000    ; 07220: v_and_b32_e32 v10, 0xffff0000, v10
    dd 0x360e0eff, 0xffff0000    ; 07228: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x361e06ff, 0xffff0000    ; 07230: v_and_b32_e32 v15, 0xffff0000, v3
    dd 0x362218ff, 0xffff0000    ; 07238: v_and_b32_e32 v17, 0xffff0000, v12
    dd 0x362004ff, 0xffff0000    ; 07240: v_and_b32_e32 v16, 0xffff0000, v2
    dd 0x361a1aff, 0xffff0000    ; 07248: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0x36181cff, 0xffff0000    ; 07250: v_and_b32_e32 v12, 0xffff0000, v14
    dd 0x361212ff, 0xffff0000    ; 07258: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361010ff, 0xffff0000    ; 07260: v_and_b32_e32 v8, 0xffff0000, v8
    dd 0x361c3cff, 0xffff0000    ; 07268: v_and_b32_e32 v14, 0xffff0000, v30
    dd 0xd62a0502, 0x04390104    ; 07270: v_max3_num_f32 v2, |v4|, 0, |v14|
    dd 0xca100104, 0x18180106    ; 07278: v_dual_mov_b32 v24, v4 :: v_dual_mov_b32 v25, v6
    dd 0xca10010a, 0x1a1a0112    ; 07280: v_dual_mov_b32 v26, v10 :: v_dual_mov_b32 v27, v18
    dd 0xd62a0602, 0x043e0b02    ; 07288: v_max3_num_f32 v2, v2, |v5|, |v15|
    dd 0xca100108, 0x1f20010c    ; 07290: v_dual_mov_b32 v31, v8 :: v_dual_mov_b32 v32, v12
    dd 0x7f3a3880    ; 07298: v_mov_b16_e32 v29.h, 0
    dd 0xbe8900ff, 0xc3e00000    ; 0729c: s_mov_b32 s9, 0xc3e00000
    dd 0xd62a0602, 0x04220d02    ; 072a4: v_max3_num_f32 v2, v2, |v6|, |v8|
    dd 0xca10010e, 0x1e200110    ; 072ac: v_dual_mov_b32 v30, v14 :: v_dual_mov_b32 v33, v16
    dd 0x7e44399d    ; 072b4: v_mov_b16_e32 v34.l, v29.h
    dd 0x7f44399d    ; 072b8: v_mov_b16_e32 v34.h, v29.h
    dd 0xd62a0602, 0x04260f02    ; 072bc: v_max3_num_f32 v2, v2, |v7|, |v9|
    dd 0x7e46399d    ; 072c4: v_mov_b16_e32 v35.l, v29.h
    dd 0x7f46399d    ; 072c8: v_mov_b16_e32 v35.h, v29.h
    dd 0x7e38399d    ; 072cc: v_mov_b16_e32 v28.l, v29.h
    dd 0x7f38399d    ; 072d0: v_mov_b16_e32 v28.h, v29.h
    dd 0xd62a0602, 0x04321502    ; 072d4: v_max3_num_f32 v2, v2, |v10|, |v12|
    dd 0x7e3a399d    ; 072dc: v_mov_b16_e32 v29.l, v29.h
    dd 0xcf208105, 0x0000010f, 0x08000006    ; 072e0: v_dual_mov_b32 v6, v5 :: v_dual_mov_b32 v8, v15
    dd 0xd62a0602, 0x04361702    ; 072ec: v_max3_num_f32 v2, v2, |v11|, |v13|
    dd 0xd62a0602, 0x04422502    ; 072f4: v_max3_num_f32 v2, v2, |v18|, |v16|
    dd 0xcf20810b, 0x0000010d, 0x10000012    ; 072fc: v_dual_mov_b32 v18, v11 :: v_dual_mov_b32 v16, v13
    dd 0xd62a0602, 0x04462702    ; 07308: v_max3_num_f32 v2, v2, |v19|, |v17|
    dd 0xd6730003, 0x02812102    ; 07310: v_permlane_xor_b32 v3, v2, 16, 32
    dd 0xd62a0002, 0x03fe0702, 0x38d1b717    ; 07318: v_max3_num_f32 v2, v2, v3, 0x38d1b717
    dd 0x100404ff, 0x3b124925    ; 07324: v_mul_f32_e32 v2, 0x3b124925, v2
    dd 0x4a0404ff, 0x007fffff    ; 0732c: v_add_nc_u32_e32 v2, 0x7fffff, v2
    dd 0x360604ff, 0xff800000    ; 07334: v_and_b32_e32 v3, 0xff800000, v2
    dd 0x4c0806ff, 0x7f000000    ; 0733c: v_sub_nc_u32_e32 v4, 0x7f000000, v3
    dd 0xcc28400a, 0x0a020918    ; 07344: v_pk_mul_f32 v[10:11], v[24:25], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284006, 0x0a020906    ; 0734c: v_pk_mul_f32 v[6:7], v[6:7], v[4:5] op_sel_hi:[1,0]
    dd 0xcc28400c, 0x0a02091a    ; 07354: v_pk_mul_f32 v[12:13], v[26:27], v[4:5] op_sel_hi:[1,0]
    dd 0xcc28400e, 0x0a020912    ; 0735c: v_pk_mul_f32 v[14:15], v[18:19], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284012, 0x0a02091e    ; 07364: v_pk_mul_f32 v[18:19], v[30:31], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284008, 0x0a020908    ; 0736c: v_pk_mul_f32 v[8:9], v[8:9], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a020920    ; 07374: v_pk_mul_f32 v[24:25], v[32:33], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284004, 0x0a020910    ; 0737c: v_pk_mul_f32 v[4:5], v[16:17], v[4:5] op_sel_hi:[1,0]
    dd 0xd6310003, 0x03fc130b, 0x43e00000    ; 07384: v_med3_num_f32 v3, v11, s9, 0x43e00000
    dd 0xd631000a, 0x03fc130a, 0x43e00000    ; 07390: v_med3_num_f32 v10, v10, s9, 0x43e00000
    dd 0xd6310007, 0x03fc1307, 0x43e00000    ; 0739c: v_med3_num_f32 v7, v7, s9, 0x43e00000
    dd 0xd6310006, 0x03fc1306, 0x43e00000    ; 073a8: v_med3_num_f32 v6, v6, s9, 0x43e00000
    dd 0xd631000b, 0x03fc130d, 0x43e00000    ; 073b4: v_med3_num_f32 v11, v13, s9, 0x43e00000
    dd 0xd631000c, 0x03fc130c, 0x43e00000    ; 073c0: v_med3_num_f32 v12, v12, s9, 0x43e00000
    dd 0xd631000d, 0x03fc130f, 0x43e00000    ; 073cc: v_med3_num_f32 v13, v15, s9, 0x43e00000
    dd 0xd631000e, 0x03fc130e, 0x43e00000    ; 073d8: v_med3_num_f32 v14, v14, s9, 0x43e00000
    dd 0xd631000f, 0x03fc1313, 0x43e00000    ; 073e4: v_med3_num_f32 v15, v19, s9, 0x43e00000
    dd 0xd6310010, 0x03fc1312, 0x43e00000    ; 073f0: v_med3_num_f32 v16, v18, s9, 0x43e00000
    dd 0xd6310009, 0x03fc1309, 0x43e00000    ; 073fc: v_med3_num_f32 v9, v9, s9, 0x43e00000
    dd 0xd6310008, 0x03fc1308, 0x43e00000    ; 07408: v_med3_num_f32 v8, v8, s9, 0x43e00000
    dd 0xd6310011, 0x03fc1319, 0x43e00000    ; 07414: v_med3_num_f32 v17, v25, s9, 0x43e00000
    dd 0xd6310012, 0x03fc1318, 0x43e00000    ; 07420: v_med3_num_f32 v18, v24, s9, 0x43e00000
    dd 0xd6310005, 0x03fc1305, 0x43e00000    ; 0742c: v_med3_num_f32 v5, v5, s9, 0x43e00000
    dd 0xd6310004, 0x03fc1304, 0x43e00000    ; 07438: v_med3_num_f32 v4, v4, s9, 0x43e00000
    dd 0xd7690022, 0x02020d0a    ; 07444: v_cvt_pk_fp8_f32 v34.l, v10, v6
    dd 0xd7694022, 0x02020f03    ; 0744c: v_cvt_pk_fp8_f32 v34.h, v3, v7 op_sel:[0,0,1]
    dd 0xd7690023, 0x02021d0c    ; 07454: v_cvt_pk_fp8_f32 v35.l, v12, v14
    dd 0xd7694023, 0x02021b0b    ; 0745c: v_cvt_pk_fp8_f32 v35.h, v11, v13 op_sel:[0,0,1]
    dd 0xd769001c, 0x02021110    ; 07464: v_cvt_pk_fp8_f32 v28.l, v16, v8
    dd 0xd769401c, 0x0202130f    ; 0746c: v_cvt_pk_fp8_f32 v28.h, v15, v9 op_sel:[0,0,1]
    dd 0xd769001d, 0x02020912    ; 07474: v_cvt_pk_fp8_f32 v29.l, v18, v4
    dd 0xd769401d, 0x02020b11    ; 0747c: v_cvt_pk_fp8_f32 v29.h, v17, v5 op_sel:[0,0,1]
    dd 0x4a062cff, 0x00001000    ; 07484: v_add_nc_u32_e32 v3, 0x1000, v22
    dd 0xd9384644, 0x001c2203    ; 0748c: ds_store_2addr_b64 v3, v[34:35], v[28:29] offset0:68 offset1:70
    dd 0x8b7e6a7e    ; 07494: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0x32040497    ; 07498: v_lshrrev_b32_e32 v2, 23, v2
    dd 0xd8784881, 0x00000217    ; 0749c: ds_store_b8 v23, v2 offset:18561
    dd 0x8c7e007e    ; 074a4: s_or_b32 exec_lo, exec_lo, s0
    dd 0xd6580002, 0x02c045f7    ; 074a8: v_or3_b32 v2, v247, s34, 48
    dd 0xd44c0000, 0x0202040e    ; 074b0: v_cmp_gt_u32_e64 s0, s14, v2
    dd 0x8c060006    ; 074b8: s_or_b32 s6, s6, s0
    dd 0xbe802006    ; 074bc: s_and_saveexec_b32 s0, s6
    dd 0xbfa50418    ; 074c0: s_cbranch_execz 1048
    dd 0x7e043a80    ; 074c4: v_mov_b64_e32 v[2:3], 0
    dd 0x8b067e03    ; 074c8: s_and_b32 s6, s3, exec_lo
    dd 0x98068081    ; 074cc: s_cselect_b32 s6, 1, 0
    dd 0xbf078106    ; 074d0: s_cmp_lg_u32 s6, 1
    dd 0xbfa2000a    ; 074d4: s_cbranch_scc1 10
    dd 0xca200080, 0x0303ee22    ; 074d8: v_dual_mov_b32 v3, 0 :: v_dual_add_nc_u32 v2, s34, v247
    dd 0xd6520004, 0x01310502    ; 074e0: v_lshl_add_u64 v[4:5], v[2:3], 2, s[76:77]
    dd 0xee05007c, 0x00000002, 0x0000c004    ; 074e8: global_load_b32 v2, v[4:5], off offset:192
    dd 0xbfc00000    ; 074f4: s_wait_loadcnt 0x0
    dd 0x3e040488    ; 074f8: v_lshlrev_b64_e32 v[2:3], 8, v[2:3]
    dd 0x5004041e    ; 074fc: v_add_nc_u64_e32 v[2:3], s[30:31], v[2:3]
    dd 0xd6100005, 0x02052182    ; 07500: v_bfe_u32 v5, v130, 16, 1
    dd 0xd6100006, 0x0205218b    ; 07508: v_bfe_u32 v6, v139, 16, 1
    dd 0xd6100007, 0x02052183    ; 07510: v_bfe_u32 v7, v131, 16, 1
    dd 0xd6100008, 0x0205218c    ; 07518: v_bfe_u32 v8, v140, 16, 1
    dd 0xd6100009, 0x02052184    ; 07520: v_bfe_u32 v9, v132, 16, 1
    dd 0xd610000b, 0x02052186    ; 07528: v_bfe_u32 v11, v134, 16, 1
    dd 0xd610000c, 0x0205218f    ; 07530: v_bfe_u32 v12, v143, 16, 1
    dd 0xd6550005, 0x03fe0b82, 0x00007fff    ; 07538: v_add3_u32 v5, v130, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d8b, 0x00007fff    ; 07544: v_add3_u32 v6, v139, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f83, 0x00007fff    ; 07550: v_add3_u32 v7, v131, v7, 0x7fff
    dd 0xd6550008, 0x03fe118c, 0x00007fff    ; 0755c: v_add3_u32 v8, v140, v8, 0x7fff
    dd 0xd6550009, 0x03fe1384, 0x00007fff    ; 07568: v_add3_u32 v9, v132, v9, 0x7fff
    dd 0xd655000b, 0x03fe1786, 0x00007fff    ; 07574: v_add3_u32 v11, v134, v11, 0x7fff
    dd 0xd655000d, 0x03fe198f, 0x00007fff    ; 07580: v_add3_u32 v13, v143, v12, 0x7fff
    dd 0xd6100004, 0x0205218a    ; 0758c: v_bfe_u32 v4, v138, 16, 1
    dd 0x361c0aff, 0xffff0000    ; 07594: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x360a0cff, 0xffff0000    ; 0759c: v_and_b32_e32 v5, 0xffff0000, v6
    dd 0x361e0eff, 0xffff0000    ; 075a4: v_and_b32_e32 v15, 0xffff0000, v7
    dd 0x360c10ff, 0xffff0000    ; 075ac: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0x361012ff, 0xffff0000    ; 075b4: v_and_b32_e32 v8, 0xffff0000, v9
    dd 0xd6100007, 0x0205218d    ; 075bc: v_bfe_u32 v7, v141, 16, 1
    dd 0xd6100009, 0x02052185    ; 075c4: v_bfe_u32 v9, v133, 16, 1
    dd 0xd610000a, 0x0205218e    ; 075cc: v_bfe_u32 v10, v142, 16, 1
    dd 0x361816ff, 0xffff0000    ; 075d4: v_and_b32_e32 v12, 0xffff0000, v11
    dd 0x36161aff, 0xffff0000    ; 075dc: v_and_b32_e32 v11, 0xffff0000, v13
    dd 0xd610000d, 0x02052187    ; 075e4: v_bfe_u32 v13, v135, 16, 1
    dd 0xd6100010, 0x02052190    ; 075ec: v_bfe_u32 v16, v144, 16, 1
    dd 0xd6100011, 0x02052188    ; 075f4: v_bfe_u32 v17, v136, 16, 1
    dd 0xd6100012, 0x02052191    ; 075fc: v_bfe_u32 v18, v145, 16, 1
    dd 0xd6100013, 0x02052189    ; 07604: v_bfe_u32 v19, v137, 16, 1
    dd 0xd6550004, 0x03fe098a, 0x00007fff    ; 0760c: v_add3_u32 v4, v138, v4, 0x7fff
    dd 0xd6550007, 0x03fe0f8d, 0x00007fff    ; 07618: v_add3_u32 v7, v141, v7, 0x7fff
    dd 0xd6550009, 0x03fe1385, 0x00007fff    ; 07624: v_add3_u32 v9, v133, v9, 0x7fff
    dd 0xd655000a, 0x03fe158e, 0x00007fff    ; 07630: v_add3_u32 v10, v142, v10, 0x7fff
    dd 0xd655000d, 0x03fe1b87, 0x00007fff    ; 0763c: v_add3_u32 v13, v135, v13, 0x7fff
    dd 0xd6550010, 0x03fe2190, 0x00007fff    ; 07648: v_add3_u32 v16, v144, v16, 0x7fff
    dd 0xd6550011, 0x03fe2388, 0x00007fff    ; 07654: v_add3_u32 v17, v136, v17, 0x7fff
    dd 0xd6550016, 0x03fe2591, 0x00007fff    ; 07660: v_add3_u32 v22, v145, v18, 0x7fff
    dd 0xd6550017, 0x03fe2789, 0x00007fff    ; 0766c: v_add3_u32 v23, v137, v19, 0x7fff
    dd 0x360808ff, 0xffff0000    ; 07678: v_and_b32_e32 v4, 0xffff0000, v4
    dd 0x360e0eff, 0xffff0000    ; 07680: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x361212ff, 0xffff0000    ; 07688: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361414ff, 0xffff0000    ; 07690: v_and_b32_e32 v10, 0xffff0000, v10
    dd 0x361a1aff, 0xffff0000    ; 07698: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0x362420ff, 0xffff0000    ; 076a0: v_and_b32_e32 v18, 0xffff0000, v16
    dd 0x362022ff, 0xffff0000    ; 076a8: v_and_b32_e32 v16, 0xffff0000, v17
    dd 0x36262cff, 0xffff0000    ; 076b0: v_and_b32_e32 v19, 0xffff0000, v22
    dd 0x36222eff, 0xffff0000    ; 076b8: v_and_b32_e32 v17, 0xffff0000, v23
    dd 0x8b067e03    ; 076c0: s_and_b32 s6, s3, exec_lo
    dd 0x98068081    ; 076c4: s_cselect_b32 s6, 1, 0
    dd 0xbf078106    ; 076c8: s_cmp_lg_u32 s6, 1
    dd 0xbfa200ff    ; 076cc: s_cbranch_scc1 255
    dd 0x9306ff02, 0x00040005    ; 076d0: s_bfe_u32 s6, s2, 0x40005
    dd 0xbf0a8e06    ; 076d8: s_cmp_lt_u32 s6, 14
    dd 0xbfa200fb    ; 076dc: s_cbranch_scc1 251
    dd 0x84068406    ; 076e0: s_lshl_b32 s6, s6, 4
    dd 0xca10010e, 0x2d2e0107    ; 076e4: v_dual_mov_b32 v45, v14 :: v_dual_mov_b32 v46, v7
    dd 0xd647001e, 0x02062806    ; 076ec: v_add_lshl_u32 v30, s6, v20, 1
    dd 0xca100080, 0x1f300109    ; 076f4: v_dual_mov_b32 v31, 0 :: v_dual_mov_b32 v48, v9
    dd 0xcf20810b, 0x0000010d, 0x34000032    ; 076fc: v_dual_mov_b32 v50, v11 :: v_dual_mov_b32 v52, v13
    dd 0xca2c0113, 0x36163c9f    ; 07708: v_dual_mov_b32 v54, v19 :: v_dual_ashrrev_i32 v23, 31, v30
    dd 0x7e2c031e    ; 07710: v_mov_b32_e32 v22, v30
    dd 0xd652001a, 0x0409051e    ; 07714: v_lshl_add_u64 v[26:27], v[30:31], 2, v[2:3]
    dd 0xcf408090, 0x001e010f, 0x2c00001e    ; 0771c: v_dual_add_nc_u32 v30, 16, v30 :: v_dual_mov_b32 v44, v15
    dd 0xd6520020, 0x04090516    ; 07728: v_lshl_add_u64 v[32:33], v[22:23], 2, v[2:3]
    dd 0xbf850001    ; 07730: s_clause 0x1
    dd 0xee05007c, 0x00000026, 0x0000001a    ; 07734: global_load_b32 v38, v[26:27], off
    dd 0xee05c07c, 0x00000016, 0x00000420    ; 07740: global_load_b128 v[22:25], v[32:33], off offset:4
    dd 0xd6520022, 0x0409051e    ; 0774c: v_lshl_add_u64 v[34:35], v[30:31], 2, v[2:3]
    dd 0x343e3c9f    ; 07754: v_ashrrev_i32_e32 v31, 31, v30
    dd 0xbf850001    ; 07758: s_clause 0x1
    dd 0xee05807c, 0x0000001a, 0x00001420    ; 0775c: global_load_b96 v[26:28], v[32:33], off offset:20
    dd 0xee05007c, 0x00000028, 0x00000022    ; 07768: global_load_b32 v40, v[34:35], off
    dd 0x7e700311    ; 07774: v_mov_b32_e32 v56, v17
    dd 0xd652002a, 0x0409051e    ; 07778: v_lshl_add_u64 v[42:43], v[30:31], 2, v[2:3]
    dd 0xbf850001    ; 07780: s_clause 0x1
    dd 0xee05c07c, 0x0000001e, 0x0000042a    ; 07784: global_load_b128 v[30:33], v[42:43], off offset:4
    dd 0xee05807c, 0x00000022, 0x0000142a    ; 07790: global_load_b96 v[34:36], v[42:43], off offset:20
    dd 0xbfc50000    ; 0779c: s_wait_xcnt 0x0
    dd 0xca100105, 0x2a2a0104    ; 077a0: v_dual_mov_b32 v42, v5 :: v_dual_mov_b32 v43, v4
    dd 0xbfc00005    ; 077a8: s_wait_loadcnt 0x5
    dd 0xcc284004, 0x12020926    ; 077ac: v_pk_mul_f32 v[4:5], v[38:39], v[4:5] op_sel_hi:[0,1]
    dd 0xbfc00004    ; 077b4: s_wait_loadcnt 0x4
    dd 0xcc28402a, 0x12025516    ; 077b8: v_pk_mul_f32 v[42:43], v[22:23], v[42:43] op_sel_hi:[0,1]
    dd 0xca100118, 0x273a0119    ; 077c0: v_dual_mov_b32 v39, v24 :: v_dual_mov_b32 v58, v25
    dd 0xbfc00003    ; 077c8: s_wait_loadcnt 0x3
    dd 0xca100118, 0x163c011c    ; 077cc: v_dual_mov_b32 v22, v24 :: v_dual_mov_b32 v61, v28
    dd 0xca10011a, 0x3b3c011b    ; 077d4: v_dual_mov_b32 v59, v26 :: v_dual_mov_b32 v60, v27
    dd 0xca10011a, 0x181c011b    ; 077dc: v_dual_mov_b32 v24, v26 :: v_dual_mov_b32 v29, v27
    dd 0xcc29421a, 0x5a025504    ; 077e4: v_pk_add_f32 v[26:27], v[4:5], v[42:43] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294004, 0x1a025504    ; 077ec: v_pk_add_f32 v[4:5], v[4:5], v[42:43]
    dd 0x7e4c0317    ; 077f4: v_mov_b32_e32 v38, v23
    dd 0xbfc00002    ; 077f8: s_wait_loadcnt 0x2
    dd 0xcc28400e, 0x12021d28    ; 077fc: v_pk_mul_f32 v[14:15], v[40:41], v[14:15] op_sel_hi:[0,1]
    dd 0xbfc00001    ; 07804: s_wait_loadcnt 0x1
    dd 0xca10011f, 0x28280120    ; 07808: v_dual_mov_b32 v40, v31 :: v_dual_mov_b32 v41, v32
    dd 0xd6100004, 0x02052105    ; 07810: v_bfe_u32 v4, v5, 16, 1
    dd 0xbfc00000    ; 07818: s_wait_loadcnt 0x0
    dd 0xca100121, 0x2a2a0122    ; 0781c: v_dual_mov_b32 v42, v33 :: v_dual_mov_b32 v43, v34
    dd 0xcc28402c, 0x1202591e    ; 07824: v_pk_mul_f32 v[44:45], v[30:31], v[44:45] op_sel_hi:[0,1]
    dd 0xcc284006, 0x0a020d26    ; 0782c: v_pk_mul_f32 v[6:7], v[38:39], v[6:7] op_sel_hi:[1,0]
    dd 0xcc284016, 0x0a025d16    ; 07834: v_pk_mul_f32 v[22:23], v[22:23], v[46:47] op_sel_hi:[1,0]
    dd 0xcf208120, 0x00000122, 0x2000001e    ; 0783c: v_dual_mov_b32 v30, v32 :: v_dual_mov_b32 v32, v34
    dd 0xcc28400a, 0x0a02153a    ; 07848: v_pk_mul_f32 v[10:11], v[58:59], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a026518    ; 07850: v_pk_mul_f32 v[24:25], v[24:25], v[50:51] op_sel_hi:[1,0]
    dd 0xca100123, 0x3e3e0124    ; 07858: v_dual_mov_b32 v62, v35 :: v_dual_mov_b32 v63, v36
    dd 0xcc284012, 0x0a02253c    ; 07860: v_pk_mul_f32 v[18:19], v[60:61], v[18:19] op_sel_hi:[1,0]
    dd 0xcc28401c, 0x0a026d1c    ; 07868: v_pk_mul_f32 v[28:29], v[28:29], v[54:55] op_sel_hi:[1,0]
    dd 0xd6550004, 0x03fe0905, 0x00007fff    ; 07870: v_add3_u32 v4, v5, v4, 0x7fff
    dd 0x7e4a0323    ; 0787c: v_mov_b32_e32 v37, v35
    dd 0xcc294226, 0x5a022d06    ; 07880: v_pk_add_f32 v[38:39], v[6:7], v[22:23] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294006, 0x1a022d06    ; 07888: v_pk_add_f32 v[6:7], v[6:7], v[22:23]
    dd 0xcc284008, 0x0a021128    ; 07890: v_pk_mul_f32 v[8:9], v[40:41], v[8:9] op_sel_hi:[1,0]
    dd 0xcc284016, 0x0a02611e    ; 07898: v_pk_mul_f32 v[22:23], v[30:31], v[48:49] op_sel_hi:[1,0]
    dd 0xcc29421e, 0x5a02310a    ; 078a0: v_pk_add_f32 v[30:31], v[10:11], v[24:25] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400a, 0x1a02310a    ; 078a8: v_pk_add_f32 v[10:11], v[10:11], v[24:25]
    dd 0xcc28400c, 0x0a02192a    ; 078b0: v_pk_mul_f32 v[12:13], v[42:43], v[12:13] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a026920    ; 078b8: v_pk_mul_f32 v[24:25], v[32:33], v[52:53] op_sel_hi:[1,0]
    dd 0xcc294220, 0x5a023912    ; 078c0: v_pk_add_f32 v[32:33], v[18:19], v[28:29] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294012, 0x1a023912    ; 078c8: v_pk_add_f32 v[18:19], v[18:19], v[28:29]
    dd 0xcc284010, 0x0a02213e    ; 078d0: v_pk_mul_f32 v[16:17], v[62:63], v[16:17] op_sel_hi:[1,0]
    dd 0x360a08ff, 0xffff0000    ; 078d8: v_and_b32_e32 v5, 0xffff0000, v4
    dd 0xcc28401c, 0x0a027124    ; 078e0: v_pk_mul_f32 v[28:29], v[36:37], v[56:57] op_sel_hi:[1,0]
    dd 0xcc294222, 0x5a02590e    ; 078e8: v_pk_add_f32 v[34:35], v[14:15], v[44:45] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400e, 0x1a02590e    ; 078f0: v_pk_add_f32 v[14:15], v[14:15], v[44:45]
    dd 0xcc294224, 0x5a022d08    ; 078f8: v_pk_add_f32 v[36:37], v[8:9], v[22:23] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294008, 0x1a022d08    ; 07900: v_pk_add_f32 v[8:9], v[8:9], v[22:23]
    dd 0xcc294216, 0x5a02310c    ; 07908: v_pk_add_f32 v[22:23], v[12:13], v[24:25] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400c, 0x1a02310c    ; 07910: v_pk_add_f32 v[12:13], v[12:13], v[24:25]
    dd 0xd6100006, 0x0205211a    ; 07918: v_bfe_u32 v6, v26, 16, 1
    dd 0xd6100008, 0x02052113    ; 07920: v_bfe_u32 v8, v19, 16, 1
    dd 0xd610000a, 0x02052120    ; 07928: v_bfe_u32 v10, v32, 16, 1
    dd 0xd610000c, 0x0205210b    ; 07930: v_bfe_u32 v12, v11, 16, 1
    dd 0xd610000e, 0x0205211e    ; 07938: v_bfe_u32 v14, v30, 16, 1
    dd 0xcc294218, 0x5a023910    ; 07940: v_pk_add_f32 v[24:25], v[16:17], v[28:29] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294010, 0x1a023910    ; 07948: v_pk_add_f32 v[16:17], v[16:17], v[28:29]
    dd 0xd6100012, 0x02052107    ; 07950: v_bfe_u32 v18, v7, 16, 1
    dd 0xd6100017, 0x02052126    ; 07958: v_bfe_u32 v23, v38, 16, 1
    dd 0xd6550006, 0x03fe0d1a, 0x00007fff    ; 07960: v_add3_u32 v6, v26, v6, 0x7fff
    dd 0xd6100010, 0x0205210f    ; 0796c: v_bfe_u32 v16, v15, 16, 1
    dd 0xd6100019, 0x02052122    ; 07974: v_bfe_u32 v25, v34, 16, 1
    dd 0xd655000e, 0x03fe1d1e, 0x00007fff    ; 0797c: v_add3_u32 v14, v30, v14, 0x7fff
    dd 0xd655000b, 0x03fe190b, 0x00007fff    ; 07988: v_add3_u32 v11, v11, v12, 0x7fff
    dd 0xd655000a, 0x03fe1520, 0x00007fff    ; 07994: v_add3_u32 v10, v32, v10, 0x7fff
    dd 0xd6550008, 0x03fe1113, 0x00007fff    ; 079a0: v_add3_u32 v8, v19, v8, 0x7fff
    dd 0xd610000c, 0x02052111    ; 079ac: v_bfe_u32 v12, v17, 16, 1
    dd 0xd610001a, 0x02052118    ; 079b4: v_bfe_u32 v26, v24, 16, 1
    dd 0xd610001b, 0x0205210d    ; 079bc: v_bfe_u32 v27, v13, 16, 1
    dd 0xd610001c, 0x02052116    ; 079c4: v_bfe_u32 v28, v22, 16, 1
    dd 0xd610001d, 0x02052109    ; 079cc: v_bfe_u32 v29, v9, 16, 1
    dd 0xd610001e, 0x02052124    ; 079d4: v_bfe_u32 v30, v36, 16, 1
    dd 0xd6550017, 0x03fe2f26, 0x00007fff    ; 079dc: v_add3_u32 v23, v38, v23, 0x7fff
    dd 0xd6550007, 0x03fe2507, 0x00007fff    ; 079e8: v_add3_u32 v7, v7, v18, 0x7fff
    dd 0xd6550019, 0x03fe3322, 0x00007fff    ; 079f4: v_add3_u32 v25, v34, v25, 0x7fff
    dd 0xd655000f, 0x03fe210f, 0x00007fff    ; 07a00: v_add3_u32 v15, v15, v16, 0x7fff
    dd 0x362610ff, 0xffff0000    ; 07a0c: v_and_b32_e32 v19, 0xffff0000, v8
    dd 0x362414ff, 0xffff0000    ; 07a14: v_and_b32_e32 v18, 0xffff0000, v10
    dd 0x36141cff, 0xffff0000    ; 07a1c: v_and_b32_e32 v10, 0xffff0000, v14
    dd 0xd6550008, 0x03fe3d24, 0x00007fff    ; 07a24: v_add3_u32 v8, v36, v30, 0x7fff
    dd 0xd6550009, 0x03fe3b09, 0x00007fff    ; 07a30: v_add3_u32 v9, v9, v29, 0x7fff
    dd 0xd655000c, 0x03fe1911, 0x00007fff    ; 07a3c: v_add3_u32 v12, v17, v12, 0x7fff
    dd 0xd655000e, 0x03fe3518, 0x00007fff    ; 07a48: v_add3_u32 v14, v24, v26, 0x7fff
    dd 0xd655000d, 0x03fe370d, 0x00007fff    ; 07a54: v_add3_u32 v13, v13, v27, 0x7fff
    dd 0xd6550016, 0x03fe3916, 0x00007fff    ; 07a60: v_add3_u32 v22, v22, v28, 0x7fff
    dd 0x36080cff, 0xffff0000    ; 07a6c: v_and_b32_e32 v4, 0xffff0000, v6
    dd 0x361616ff, 0xffff0000    ; 07a74: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0x360e0eff, 0xffff0000    ; 07a7c: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x360c2eff, 0xffff0000    ; 07a84: v_and_b32_e32 v6, 0xffff0000, v23
    dd 0x361e1eff, 0xffff0000    ; 07a8c: v_and_b32_e32 v15, 0xffff0000, v15
    dd 0x362218ff, 0xffff0000    ; 07a94: v_and_b32_e32 v17, 0xffff0000, v12
    dd 0x36201cff, 0xffff0000    ; 07a9c: v_and_b32_e32 v16, 0xffff0000, v14
    dd 0x361a1aff, 0xffff0000    ; 07aa4: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0x36182cff, 0xffff0000    ; 07aac: v_and_b32_e32 v12, 0xffff0000, v22
    dd 0x361212ff, 0xffff0000    ; 07ab4: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361010ff, 0xffff0000    ; 07abc: v_and_b32_e32 v8, 0xffff0000, v8
    dd 0x361c32ff, 0xffff0000    ; 07ac4: v_and_b32_e32 v14, 0xffff0000, v25
    dd 0xd62a0516, 0x04390104    ; 07acc: v_max3_num_f32 v22, |v4|, 0, |v14|
    dd 0xd60b001a, 0x0015fff7, 0x00000090    ; 07ad4: v_mad_u32_u24 v26, v247, 0x90, s5
    dd 0x7f363880    ; 07ae0: v_mov_b16_e32 v27.h, 0
    dd 0xca100108, 0x1d1e010c    ; 07ae4: v_dual_mov_b32 v29, v8 :: v_dual_mov_b32 v30, v12
    dd 0xd62a0616, 0x043e0b16    ; 07aec: v_max3_num_f32 v22, v22, |v5|, |v15|
    dd 0xbe8600ff, 0xc3e00000    ; 07af4: s_mov_b32 s6, 0xc3e00000
    dd 0x7f40399b    ; 07afc: v_mov_b16_e32 v32.h, v27.h
    dd 0x7e40399b    ; 07b00: v_mov_b16_e32 v32.l, v27.h
    dd 0x7e42399b    ; 07b04: v_mov_b16_e32 v33.l, v27.h
    dd 0xd62a0616, 0x04220d16    ; 07b08: v_max3_num_f32 v22, v22, |v6|, |v8|
    dd 0x7e10030f    ; 07b10: v_mov_b32_e32 v8, v15
    dd 0x7f42399b    ; 07b14: v_mov_b16_e32 v33.h, v27.h
    dd 0x7e36399b    ; 07b18: v_mov_b16_e32 v27.l, v27.h
    dd 0x7e2e0306    ; 07b1c: v_mov_b32_e32 v23, v6
    dd 0xd62a0616, 0x04260f16    ; 07b20: v_max3_num_f32 v22, v22, |v7|, |v9|
    dd 0x7e38030e    ; 07b28: v_mov_b32_e32 v28, v14
    dd 0x4a2a2b1a    ; 07b2c: v_add_nc_u32_e32 v21, v26, v21
    dd 0x7e34399b    ; 07b30: v_mov_b16_e32 v26.l, v27.h
    dd 0x7f34399b    ; 07b34: v_mov_b16_e32 v26.h, v27.h
    dd 0xd62a0616, 0x04321516    ; 07b38: v_max3_num_f32 v22, v22, |v10|, |v12|
    dd 0xd62a0616, 0x04361716    ; 07b40: v_max3_num_f32 v22, v22, |v11|, |v13|
    dd 0xd62a0616, 0x04422516    ; 07b48: v_max3_num_f32 v22, v22, |v18|, |v16|
    dd 0xd62a0618, 0x04462716    ; 07b50: v_max3_num_f32 v24, v22, |v19|, |v17|
    dd 0x7e2c0304    ; 07b58: v_mov_b32_e32 v22, v4
    dd 0xd6730019, 0x02812118    ; 07b5c: v_permlane_xor_b32 v25, v24, 16, 32
    dd 0xd62a0004, 0x03fe3318, 0x38d1b717    ; 07b64: v_max3_num_f32 v4, v24, v25, 0x38d1b717
    dd 0xca10010a, 0x18180112    ; 07b70: v_dual_mov_b32 v24, v10 :: v_dual_mov_b32 v25, v18
    dd 0xbe8900ff, 0x3b124925    ; 07b78: s_mov_b32 s9, 0x3b124925
    dd 0xcf20310b, 0x00000009, 0x04000412    ; 07b80: v_dual_mov_b32 v18, v11 :: v_dual_mul_f32 v4, s9, v4
    dd 0xca100110, 0x1f10010d    ; 07b8c: v_dual_mov_b32 v31, v16 :: v_dual_mov_b32 v16, v13
    dd 0x4a0808ff, 0x007fffff    ; 07b94: v_add_nc_u32_e32 v4, 0x7fffff, v4
    dd 0x360c08ff, 0xff800000    ; 07b9c: v_and_b32_e32 v6, 0xff800000, v4
    dd 0xbe8900ff, 0x7f000000    ; 07ba4: s_mov_b32 s9, 0x7f000000
    dd 0xcf508009, 0x00060105, 0x0600000a    ; 07bac: v_dual_sub_nc_u32 v10, s9, v6 :: v_dual_mov_b32 v6, v5
    dd 0xcc28400c, 0x0a021516    ; 07bb8: v_pk_mul_f32 v[12:13], v[22:23], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284006, 0x0a021506    ; 07bc0: v_pk_mul_f32 v[6:7], v[6:7], v[10:11] op_sel_hi:[1,0]
    dd 0xcc28400e, 0x0a021518    ; 07bc8: v_pk_mul_f32 v[14:15], v[24:25], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284012, 0x0a021512    ; 07bd0: v_pk_mul_f32 v[18:19], v[18:19], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284016, 0x0a02151c    ; 07bd8: v_pk_mul_f32 v[22:23], v[28:29], v[10:11] op_sel_hi:[1,0]
    dd 0xd6310005, 0x03fc0d0d, 0x43e00000    ; 07be0: v_med3_num_f32 v5, v13, s6, 0x43e00000
    dd 0xd6310007, 0x03fc0d07, 0x43e00000    ; 07bec: v_med3_num_f32 v7, v7, s6, 0x43e00000
    dd 0xcc284008, 0x0a021508    ; 07bf8: v_pk_mul_f32 v[8:9], v[8:9], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a02151e    ; 07c00: v_pk_mul_f32 v[24:25], v[30:31], v[10:11] op_sel_hi:[1,0]
    dd 0xd631000c, 0x03fc0d0c, 0x43e00000    ; 07c08: v_med3_num_f32 v12, v12, s6, 0x43e00000
    dd 0xd6310006, 0x03fc0d06, 0x43e00000    ; 07c14: v_med3_num_f32 v6, v6, s6, 0x43e00000
    dd 0xd7694020, 0x02020f05    ; 07c20: v_cvt_pk_fp8_f32 v32.h, v5, v7 op_sel:[0,0,1]
    dd 0x4a0a2aff, 0x00001800    ; 07c28: v_add_nc_u32_e32 v5, 0x1800, v21
    dd 0xcc28400a, 0x0a021510    ; 07c30: v_pk_mul_f32 v[10:11], v[16:17], v[10:11] op_sel_hi:[1,0]
    dd 0xd631000d, 0x03fc0d0f, 0x43e00000    ; 07c38: v_med3_num_f32 v13, v15, s6, 0x43e00000
    dd 0xd631000e, 0x03fc0d0e, 0x43e00000    ; 07c44: v_med3_num_f32 v14, v14, s6, 0x43e00000
    dd 0xd631000f, 0x03fc0d13, 0x43e00000    ; 07c50: v_med3_num_f32 v15, v19, s6, 0x43e00000
    dd 0xd6310010, 0x03fc0d12, 0x43e00000    ; 07c5c: v_med3_num_f32 v16, v18, s6, 0x43e00000
    dd 0xd6310011, 0x03fc0d17, 0x43e00000    ; 07c68: v_med3_num_f32 v17, v23, s6, 0x43e00000
    dd 0xd6310012, 0x03fc0d16, 0x43e00000    ; 07c74: v_med3_num_f32 v18, v22, s6, 0x43e00000
    dd 0xd6310009, 0x03fc0d09, 0x43e00000    ; 07c80: v_med3_num_f32 v9, v9, s6, 0x43e00000
    dd 0xd6310008, 0x03fc0d08, 0x43e00000    ; 07c8c: v_med3_num_f32 v8, v8, s6, 0x43e00000
    dd 0xd6310013, 0x03fc0d19, 0x43e00000    ; 07c98: v_med3_num_f32 v19, v25, s6, 0x43e00000
    dd 0xd6310016, 0x03fc0d18, 0x43e00000    ; 07ca4: v_med3_num_f32 v22, v24, s6, 0x43e00000
    dd 0xd631000b, 0x03fc0d0b, 0x43e00000    ; 07cb0: v_med3_num_f32 v11, v11, s6, 0x43e00000
    dd 0xd631000a, 0x03fc0d0a, 0x43e00000    ; 07cbc: v_med3_num_f32 v10, v10, s6, 0x43e00000
    dd 0xd7690020, 0x02020d0c    ; 07cc8: v_cvt_pk_fp8_f32 v32.l, v12, v6
    dd 0xd7690021, 0x0202210e    ; 07cd0: v_cvt_pk_fp8_f32 v33.l, v14, v16
    dd 0xd7694021, 0x02021f0d    ; 07cd8: v_cvt_pk_fp8_f32 v33.h, v13, v15 op_sel:[0,0,1]
    dd 0xd769001a, 0x02021112    ; 07ce0: v_cvt_pk_fp8_f32 v26.l, v18, v8
    dd 0xd769401a, 0x02021311    ; 07ce8: v_cvt_pk_fp8_f32 v26.h, v17, v9 op_sel:[0,0,1]
    dd 0xd769001b, 0x02021516    ; 07cf0: v_cvt_pk_fp8_f32 v27.l, v22, v10
    dd 0xd769401b, 0x02021713    ; 07cf8: v_cvt_pk_fp8_f32 v27.h, v19, v11 op_sel:[0,0,1]
    dd 0xd6460016, 0x001d05f7    ; 07d00: v_lshl_add_u32 v22, v247, 2, s7
    dd 0xd9386260, 0x001a2005    ; 07d08: ds_store_2addr_b64 v5, v[32:33], v[26:27] offset0:96 offset1:98
    dd 0xbe86206a    ; 07d10: s_and_saveexec_b32 s6, vcc_lo
    dd 0x32080897    ; 07d14: v_lshrrev_b32_e32 v4, 23, v4
    dd 0xd87848c0, 0x00000416    ; 07d18: ds_store_b8 v22, v4 offset:18624
    dd 0x8c7e067e    ; 07d20: s_or_b32 exec_lo, exec_lo, s6
    dd 0xd6100005, 0x02052172    ; 07d24: v_bfe_u32 v5, v114, 16, 1
    dd 0xd6100006, 0x0205217b    ; 07d2c: v_bfe_u32 v6, v123, 16, 1
    dd 0xd6100007, 0x02052173    ; 07d34: v_bfe_u32 v7, v115, 16, 1
    dd 0xd6100008, 0x0205217c    ; 07d3c: v_bfe_u32 v8, v124, 16, 1
    dd 0xd6100009, 0x02052174    ; 07d44: v_bfe_u32 v9, v116, 16, 1
    dd 0xd610000b, 0x02052176    ; 07d4c: v_bfe_u32 v11, v118, 16, 1
    dd 0xd610000c, 0x0205217f    ; 07d54: v_bfe_u32 v12, v127, 16, 1
    dd 0xd6550005, 0x03fe0b72, 0x00007fff    ; 07d5c: v_add3_u32 v5, v114, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d7b, 0x00007fff    ; 07d68: v_add3_u32 v6, v123, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f73, 0x00007fff    ; 07d74: v_add3_u32 v7, v115, v7, 0x7fff
    dd 0xd6550008, 0x03fe117c, 0x00007fff    ; 07d80: v_add3_u32 v8, v124, v8, 0x7fff
    dd 0xd6550009, 0x03fe1374, 0x00007fff    ; 07d8c: v_add3_u32 v9, v116, v9, 0x7fff
    dd 0xd655000b, 0x03fe1776, 0x00007fff    ; 07d98: v_add3_u32 v11, v118, v11, 0x7fff
    dd 0xd655000d, 0x03fe197f, 0x00007fff    ; 07da4: v_add3_u32 v13, v127, v12, 0x7fff
    dd 0xd6100004, 0x0205217a    ; 07db0: v_bfe_u32 v4, v122, 16, 1
    dd 0x361c0aff, 0xffff0000    ; 07db8: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x360a0cff, 0xffff0000    ; 07dc0: v_and_b32_e32 v5, 0xffff0000, v6
    dd 0x361e0eff, 0xffff0000    ; 07dc8: v_and_b32_e32 v15, 0xffff0000, v7
    dd 0x360c10ff, 0xffff0000    ; 07dd0: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0x361012ff, 0xffff0000    ; 07dd8: v_and_b32_e32 v8, 0xffff0000, v9
    dd 0xd6100007, 0x0205217d    ; 07de0: v_bfe_u32 v7, v125, 16, 1
    dd 0xd6100009, 0x02052175    ; 07de8: v_bfe_u32 v9, v117, 16, 1
    dd 0xd610000a, 0x0205217e    ; 07df0: v_bfe_u32 v10, v126, 16, 1
    dd 0x361816ff, 0xffff0000    ; 07df8: v_and_b32_e32 v12, 0xffff0000, v11
    dd 0x36161aff, 0xffff0000    ; 07e00: v_and_b32_e32 v11, 0xffff0000, v13
    dd 0xd610000d, 0x02052177    ; 07e08: v_bfe_u32 v13, v119, 16, 1
    dd 0xd6100010, 0x02052180    ; 07e10: v_bfe_u32 v16, v128, 16, 1
    dd 0xd6100011, 0x02052178    ; 07e18: v_bfe_u32 v17, v120, 16, 1
    dd 0xd6100012, 0x02052181    ; 07e20: v_bfe_u32 v18, v129, 16, 1
    dd 0xd6100013, 0x02052179    ; 07e28: v_bfe_u32 v19, v121, 16, 1
    dd 0xd6550004, 0x03fe097a, 0x00007fff    ; 07e30: v_add3_u32 v4, v122, v4, 0x7fff
    dd 0xd6550007, 0x03fe0f7d, 0x00007fff    ; 07e3c: v_add3_u32 v7, v125, v7, 0x7fff
    dd 0xd6550009, 0x03fe1375, 0x00007fff    ; 07e48: v_add3_u32 v9, v117, v9, 0x7fff
    dd 0xd655000a, 0x03fe157e, 0x00007fff    ; 07e54: v_add3_u32 v10, v126, v10, 0x7fff
    dd 0xd655000d, 0x03fe1b77, 0x00007fff    ; 07e60: v_add3_u32 v13, v119, v13, 0x7fff
    dd 0xd6550010, 0x03fe2180, 0x00007fff    ; 07e6c: v_add3_u32 v16, v128, v16, 0x7fff
    dd 0xd6550011, 0x03fe2378, 0x00007fff    ; 07e78: v_add3_u32 v17, v120, v17, 0x7fff
    dd 0xd6550017, 0x03fe2581, 0x00007fff    ; 07e84: v_add3_u32 v23, v129, v18, 0x7fff
    dd 0xd6550018, 0x03fe2779, 0x00007fff    ; 07e90: v_add3_u32 v24, v121, v19, 0x7fff
    dd 0x360808ff, 0xffff0000    ; 07e9c: v_and_b32_e32 v4, 0xffff0000, v4
    dd 0x360e0eff, 0xffff0000    ; 07ea4: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x361212ff, 0xffff0000    ; 07eac: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361414ff, 0xffff0000    ; 07eb4: v_and_b32_e32 v10, 0xffff0000, v10
    dd 0x361a1aff, 0xffff0000    ; 07ebc: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0x362420ff, 0xffff0000    ; 07ec4: v_and_b32_e32 v18, 0xffff0000, v16
    dd 0x362022ff, 0xffff0000    ; 07ecc: v_and_b32_e32 v16, 0xffff0000, v17
    dd 0x36262eff, 0xffff0000    ; 07ed4: v_and_b32_e32 v19, 0xffff0000, v23
    dd 0x362230ff, 0xffff0000    ; 07edc: v_and_b32_e32 v17, 0xffff0000, v24
    dd 0x8b037e03    ; 07ee4: s_and_b32 s3, s3, exec_lo
    dd 0x98038081    ; 07ee8: s_cselect_b32 s3, 1, 0
    dd 0xbf078103    ; 07eec: s_cmp_lg_u32 s3, 1
    dd 0xbfa200ff    ; 07ef0: s_cbranch_scc1 255
    dd 0x8102a002    ; 07ef4: s_add_co_i32 s2, s2, 32
    dd 0x9302ff02, 0x00040005    ; 07ef8: s_bfe_u32 s2, s2, 0x40005
    dd 0xbf0a8e02    ; 07f00: s_cmp_lt_u32 s2, 14
    dd 0xbfa200fa    ; 07f04: s_cbranch_scc1 250
    dd 0x84028402    ; 07f08: s_lshl_b32 s2, s2, 4
    dd 0xca10010e, 0x2b2c0107    ; 07f0c: v_dual_mov_b32 v43, v14 :: v_dual_mov_b32 v44, v7
    dd 0xd6470020, 0x02062802    ; 07f14: v_add_lshl_u32 v32, s2, v20, 1
    dd 0xca100080, 0x2132010d    ; 07f1c: v_dual_mov_b32 v33, 0 :: v_dual_mov_b32 v50, v13
    dd 0xcf208113, 0x00000109, 0x2e000034    ; 07f24: v_dual_mov_b32 v52, v19 :: v_dual_mov_b32 v46, v9
    dd 0xca2c010b, 0x3018409f    ; 07f30: v_dual_mov_b32 v48, v11 :: v_dual_ashrrev_i32 v25, 31, v32
    dd 0x7e300320    ; 07f38: v_mov_b32_e32 v24, v32
    dd 0xd652001c, 0x04090520    ; 07f3c: v_lshl_add_u64 v[28:29], v[32:33], 2, v[2:3]
    dd 0xcf408090, 0x0020010f, 0x2a000020    ; 07f44: v_dual_add_nc_u32 v32, 16, v32 :: v_dual_mov_b32 v42, v15
    dd 0xd6520022, 0x04090518    ; 07f50: v_lshl_add_u64 v[34:35], v[24:25], 2, v[2:3]
    dd 0xbf850001    ; 07f58: s_clause 0x1
    dd 0xee05007c, 0x00000014, 0x0000001c    ; 07f5c: global_load_b32 v20, v[28:29], off
    dd 0xee05c07c, 0x00000018, 0x00000422    ; 07f68: global_load_b128 v[24:27], v[34:35], off offset:4
    dd 0xd6520024, 0x04090520    ; 07f74: v_lshl_add_u64 v[36:37], v[32:33], 2, v[2:3]
    dd 0x3442409f    ; 07f7c: v_ashrrev_i32_e32 v33, 31, v32
    dd 0xbf850001    ; 07f80: s_clause 0x1
    dd 0xee05807c, 0x0000001c, 0x00001422    ; 07f84: global_load_b96 v[28:30], v[34:35], off offset:20
    dd 0xee05007c, 0x00000028, 0x00000024    ; 07f90: global_load_b32 v40, v[36:37], off
    dd 0x7e6c0311    ; 07f9c: v_mov_b32_e32 v54, v17
    dd 0xd6520002, 0x04090520    ; 07fa0: v_lshl_add_u64 v[2:3], v[32:33], 2, v[2:3]
    dd 0xbf850001    ; 07fa8: s_clause 0x1
    dd 0xee05c07c, 0x00000020, 0x00000402    ; 07fac: global_load_b128 v[32:35], v[2:3], off offset:4
    dd 0xee05807c, 0x00000024, 0x00001402    ; 07fb8: global_load_b96 v[36:38], v[2:3], off offset:20
    dd 0xbfc50000    ; 07fc4: s_wait_xcnt 0x0
    dd 0xca100105, 0x02020104    ; 07fc8: v_dual_mov_b32 v2, v5 :: v_dual_mov_b32 v3, v4
    dd 0xbfc00005    ; 07fd0: s_wait_loadcnt 0x5
    dd 0xcc284004, 0x12020914    ; 07fd4: v_pk_mul_f32 v[4:5], v[20:21], v[4:5] op_sel_hi:[0,1]
    dd 0xbfc00004    ; 07fdc: s_wait_loadcnt 0x4
    dd 0xcc284002, 0x12020518    ; 07fe0: v_pk_mul_f32 v[2:3], v[24:25], v[2:3] op_sel_hi:[0,1]
    dd 0xca10011a, 0x393a011b    ; 07fe8: v_dual_mov_b32 v57, v26 :: v_dual_mov_b32 v58, v27
    dd 0xbfc00003    ; 07ff0: s_wait_loadcnt 0x3
    dd 0xca10011a, 0x183c011e    ; 07ff4: v_dual_mov_b32 v24, v26 :: v_dual_mov_b32 v61, v30
    dd 0xca10011c, 0x3b3c011d    ; 07ffc: v_dual_mov_b32 v59, v28 :: v_dual_mov_b32 v60, v29
    dd 0xca10011c, 0x1a1e011d    ; 08004: v_dual_mov_b32 v26, v28 :: v_dual_mov_b32 v31, v29
    dd 0x7e700319    ; 0800c: v_mov_b32_e32 v56, v25
    dd 0xcc29421c, 0x5a020504    ; 08010: v_pk_add_f32 v[28:29], v[4:5], v[2:3] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294002, 0x1a020504    ; 08018: v_pk_add_f32 v[2:3], v[4:5], v[2:3]
    dd 0xbfc00001    ; 08020: s_wait_loadcnt 0x1
    dd 0xca100121, 0x04040122    ; 08024: v_dual_mov_b32 v4, v33 :: v_dual_mov_b32 v5, v34
    dd 0xcc28402a, 0x12025520    ; 0802c: v_pk_mul_f32 v[42:43], v[32:33], v[42:43] op_sel_hi:[0,1]
    dd 0xbfc00000    ; 08034: s_wait_loadcnt 0x0
    dd 0xcf208122, 0x00000124, 0x22000020    ; 08038: v_dual_mov_b32 v32, v34 :: v_dual_mov_b32 v34, v36
    dd 0xcc284012, 0x0a02253c    ; 08044: v_pk_mul_f32 v[18:19], v[60:61], v[18:19] op_sel_hi:[1,0]
    dd 0xcc28401e, 0x0a02691e    ; 0804c: v_pk_mul_f32 v[30:31], v[30:31], v[52:53] op_sel_hi:[1,0]
    dd 0xcc28400e, 0x12021d28    ; 08054: v_pk_mul_f32 v[14:15], v[40:41], v[14:15] op_sel_hi:[0,1]
    dd 0xcc284006, 0x0a020d38    ; 0805c: v_pk_mul_f32 v[6:7], v[56:57], v[6:7] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a025918    ; 08064: v_pk_mul_f32 v[24:25], v[24:25], v[44:45] op_sel_hi:[1,0]
    dd 0xcc28400a, 0x0a02153a    ; 0806c: v_pk_mul_f32 v[10:11], v[58:59], v[10:11] op_sel_hi:[1,0]
    dd 0xcc28401a, 0x0a02611a    ; 08074: v_pk_mul_f32 v[26:27], v[26:27], v[48:49] op_sel_hi:[1,0]
    dd 0xd6100002, 0x02052103    ; 0807c: v_bfe_u32 v2, v3, 16, 1
    dd 0xcc284004, 0x0a021104    ; 08084: v_pk_mul_f32 v[4:5], v[4:5], v[8:9] op_sel_hi:[1,0]
    dd 0xcc284008, 0x0a025d20    ; 0808c: v_pk_mul_f32 v[8:9], v[32:33], v[46:47] op_sel_hi:[1,0]
    dd 0xcc294220, 0x5a023d12    ; 08094: v_pk_add_f32 v[32:33], v[18:19], v[30:31] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294012, 0x1a023d12    ; 0809c: v_pk_add_f32 v[18:19], v[18:19], v[30:31]
    dd 0xca100123, 0x28280124    ; 080a4: v_dual_mov_b32 v40, v35 :: v_dual_mov_b32 v41, v36
    dd 0xca100125, 0x3e3e0126    ; 080ac: v_dual_mov_b32 v62, v37 :: v_dual_mov_b32 v63, v38
    dd 0xd6550012, 0x03fe0503, 0x00007fff    ; 080b4: v_add3_u32 v18, v3, v2, 0x7fff
    dd 0x7e4e0325    ; 080c0: v_mov_b32_e32 v39, v37
    dd 0xcc294224, 0x5a02550e    ; 080c4: v_pk_add_f32 v[36:37], v[14:15], v[42:43] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400e, 0x1a02550e    ; 080cc: v_pk_add_f32 v[14:15], v[14:15], v[42:43]
    dd 0xcc29422a, 0x5a023106    ; 080d4: v_pk_add_f32 v[42:43], v[6:7], v[24:25] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294006, 0x1a023106    ; 080dc: v_pk_add_f32 v[6:7], v[6:7], v[24:25]
    dd 0xcc294218, 0x5a02350a    ; 080e4: v_pk_add_f32 v[24:25], v[10:11], v[26:27] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400a, 0x1a02350a    ; 080ec: v_pk_add_f32 v[10:11], v[10:11], v[26:27]
    dd 0xcc28401a, 0x0a026522    ; 080f4: v_pk_mul_f32 v[26:27], v[34:35], v[50:51] op_sel_hi:[1,0]
    dd 0xcc294222, 0x5a021104    ; 080fc: v_pk_add_f32 v[34:35], v[4:5], v[8:9] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294008, 0x1a021104    ; 08104: v_pk_add_f32 v[8:9], v[4:5], v[8:9]
    dd 0xd6100005, 0x02052120    ; 0810c: v_bfe_u32 v5, v32, 16, 1
    dd 0xd6100008, 0x0205210b    ; 08114: v_bfe_u32 v8, v11, 16, 1
    dd 0xcc28400c, 0x0a021928    ; 0811c: v_pk_mul_f32 v[12:13], v[40:41], v[12:13] op_sel_hi:[1,0]
    dd 0xcc284010, 0x0a02213e    ; 08124: v_pk_mul_f32 v[16:17], v[62:63], v[16:17] op_sel_hi:[1,0]
    dd 0xd6100006, 0x0205211c    ; 0812c: v_bfe_u32 v6, v28, 16, 1
    dd 0xd6100004, 0x02052113    ; 08134: v_bfe_u32 v4, v19, 16, 1
    dd 0xd6550008, 0x03fe110b, 0x00007fff    ; 0813c: v_add3_u32 v8, v11, v8, 0x7fff
    dd 0xd655000b, 0x03fe0b20, 0x00007fff    ; 08148: v_add3_u32 v11, v32, v5, 0x7fff
    dd 0x360a24ff, 0xffff0000    ; 08154: v_and_b32_e32 v5, 0xffff0000, v18
    dd 0xcc28401e, 0x0a026d26    ; 0815c: v_pk_mul_f32 v[30:31], v[38:39], v[54:55] op_sel_hi:[1,0]
    dd 0xcc294226, 0x5a02350c    ; 08164: v_pk_add_f32 v[38:39], v[12:13], v[26:27] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400c, 0x1a02350c    ; 0816c: v_pk_add_f32 v[12:13], v[12:13], v[26:27]
    dd 0xd610000a, 0x02052118    ; 08174: v_bfe_u32 v10, v24, 16, 1
    dd 0xd610000c, 0x02052107    ; 0817c: v_bfe_u32 v12, v7, 16, 1
    dd 0xd610000e, 0x0205212a    ; 08184: v_bfe_u32 v14, v42, 16, 1
    dd 0xcc294202, 0x5a023d10    ; 0818c: v_pk_add_f32 v[2:3], v[16:17], v[30:31] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294010, 0x1a023d10    ; 08194: v_pk_add_f32 v[16:17], v[16:17], v[30:31]
    dd 0xd6550006, 0x03fe0d1c, 0x00007fff    ; 0819c: v_add3_u32 v6, v28, v6, 0x7fff
    dd 0xd6100003, 0x0205210f    ; 081a8: v_bfe_u32 v3, v15, 16, 1
    dd 0xd6100010, 0x02052124    ; 081b0: v_bfe_u32 v16, v36, 16, 1
    dd 0xd655000e, 0x03fe1d2a, 0x00007fff    ; 081b8: v_add3_u32 v14, v42, v14, 0x7fff
    dd 0xd6550007, 0x03fe1907, 0x00007fff    ; 081c4: v_add3_u32 v7, v7, v12, 0x7fff
    dd 0xd655000a, 0x03fe1518, 0x00007fff    ; 081d0: v_add3_u32 v10, v24, v10, 0x7fff
    dd 0xd655000c, 0x03fe0913, 0x00007fff    ; 081dc: v_add3_u32 v12, v19, v4, 0x7fff
    dd 0xd6100014, 0x02052111    ; 081e8: v_bfe_u32 v20, v17, 16, 1
    dd 0xd6100017, 0x02052102    ; 081f0: v_bfe_u32 v23, v2, 16, 1
    dd 0xd6100018, 0x0205210d    ; 081f8: v_bfe_u32 v24, v13, 16, 1
    dd 0xd6100019, 0x02052126    ; 08200: v_bfe_u32 v25, v38, 16, 1
    dd 0xd610001a, 0x02052109    ; 08208: v_bfe_u32 v26, v9, 16, 1
    dd 0xd610001b, 0x02052122    ; 08210: v_bfe_u32 v27, v34, 16, 1
    dd 0x36080cff, 0xffff0000    ; 08218: v_and_b32_e32 v4, 0xffff0000, v6
    dd 0xd655001c, 0x03fe2124, 0x00007fff    ; 08220: v_add3_u32 v28, v36, v16, 0x7fff
    dd 0xd6550003, 0x03fe070f, 0x00007fff    ; 0822c: v_add3_u32 v3, v15, v3, 0x7fff
    dd 0x362618ff, 0xffff0000    ; 08238: v_and_b32_e32 v19, 0xffff0000, v12
    dd 0x362416ff, 0xffff0000    ; 08240: v_and_b32_e32 v18, 0xffff0000, v11
    dd 0x361610ff, 0xffff0000    ; 08248: v_and_b32_e32 v11, 0xffff0000, v8
    dd 0x360c1cff, 0xffff0000    ; 08250: v_and_b32_e32 v6, 0xffff0000, v14
    dd 0xd6550008, 0x03fe3722, 0x00007fff    ; 08258: v_add3_u32 v8, v34, v27, 0x7fff
    dd 0xd6550009, 0x03fe3509, 0x00007fff    ; 08264: v_add3_u32 v9, v9, v26, 0x7fff
    dd 0xd655000c, 0x03fe2911, 0x00007fff    ; 08270: v_add3_u32 v12, v17, v20, 0x7fff
    dd 0xd6550002, 0x03fe2f02, 0x00007fff    ; 0827c: v_add3_u32 v2, v2, v23, 0x7fff
    dd 0xd655000d, 0x03fe310d, 0x00007fff    ; 08288: v_add3_u32 v13, v13, v24, 0x7fff
    dd 0xd655000e, 0x03fe3326, 0x00007fff    ; 08294: v_add3_u32 v14, v38, v25, 0x7fff
    dd 0x361414ff, 0xffff0000    ; 082a0: v_and_b32_e32 v10, 0xffff0000, v10
    dd 0x360e0eff, 0xffff0000    ; 082a8: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x361e06ff, 0xffff0000    ; 082b0: v_and_b32_e32 v15, 0xffff0000, v3
    dd 0x362218ff, 0xffff0000    ; 082b8: v_and_b32_e32 v17, 0xffff0000, v12
    dd 0x362004ff, 0xffff0000    ; 082c0: v_and_b32_e32 v16, 0xffff0000, v2
    dd 0x361a1aff, 0xffff0000    ; 082c8: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0x36181cff, 0xffff0000    ; 082d0: v_and_b32_e32 v12, 0xffff0000, v14
    dd 0x361212ff, 0xffff0000    ; 082d8: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361010ff, 0xffff0000    ; 082e0: v_and_b32_e32 v8, 0xffff0000, v8
    dd 0x361c38ff, 0xffff0000    ; 082e8: v_and_b32_e32 v14, 0xffff0000, v28
    dd 0xd62a0502, 0x04390104    ; 082f0: v_max3_num_f32 v2, |v4|, 0, |v14|
    dd 0xca100104, 0x18180106    ; 082f8: v_dual_mov_b32 v24, v4 :: v_dual_mov_b32 v25, v6
    dd 0xca10010a, 0x1a1a0112    ; 08300: v_dual_mov_b32 v26, v10 :: v_dual_mov_b32 v27, v18
    dd 0xd62a0602, 0x043e0b02    ; 08308: v_max3_num_f32 v2, v2, |v5|, |v15|
    dd 0xca100108, 0x1f20010c    ; 08310: v_dual_mov_b32 v31, v8 :: v_dual_mov_b32 v32, v12
    dd 0x7f3a3880    ; 08318: v_mov_b16_e32 v29.h, 0
    dd 0xbe8200ff, 0xc3e00000    ; 0831c: s_mov_b32 s2, 0xc3e00000
    dd 0xd62a0602, 0x04220d02    ; 08324: v_max3_num_f32 v2, v2, |v6|, |v8|
    dd 0xca10010e, 0x1e200110    ; 0832c: v_dual_mov_b32 v30, v14 :: v_dual_mov_b32 v33, v16
    dd 0x7e44399d    ; 08334: v_mov_b16_e32 v34.l, v29.h
    dd 0x7f44399d    ; 08338: v_mov_b16_e32 v34.h, v29.h
    dd 0xd62a0602, 0x04260f02    ; 0833c: v_max3_num_f32 v2, v2, |v7|, |v9|
    dd 0x7e46399d    ; 08344: v_mov_b16_e32 v35.l, v29.h
    dd 0x7f46399d    ; 08348: v_mov_b16_e32 v35.h, v29.h
    dd 0x7e38399d    ; 0834c: v_mov_b16_e32 v28.l, v29.h
    dd 0x7f38399d    ; 08350: v_mov_b16_e32 v28.h, v29.h
    dd 0xd62a0602, 0x04321502    ; 08354: v_max3_num_f32 v2, v2, |v10|, |v12|
    dd 0x7e3a399d    ; 0835c: v_mov_b16_e32 v29.l, v29.h
    dd 0xcf208105, 0x0000010f, 0x08000006    ; 08360: v_dual_mov_b32 v6, v5 :: v_dual_mov_b32 v8, v15
    dd 0xd62a0602, 0x04361702    ; 0836c: v_max3_num_f32 v2, v2, |v11|, |v13|
    dd 0xd62a0602, 0x04422502    ; 08374: v_max3_num_f32 v2, v2, |v18|, |v16|
    dd 0xcf20810b, 0x0000010d, 0x10000012    ; 0837c: v_dual_mov_b32 v18, v11 :: v_dual_mov_b32 v16, v13
    dd 0xd62a0602, 0x04462702    ; 08388: v_max3_num_f32 v2, v2, |v19|, |v17|
    dd 0xd6730003, 0x02812102    ; 08390: v_permlane_xor_b32 v3, v2, 16, 32
    dd 0xd62a0002, 0x03fe0702, 0x38d1b717    ; 08398: v_max3_num_f32 v2, v2, v3, 0x38d1b717
    dd 0x100404ff, 0x3b124925    ; 083a4: v_mul_f32_e32 v2, 0x3b124925, v2
    dd 0x4a0404ff, 0x007fffff    ; 083ac: v_add_nc_u32_e32 v2, 0x7fffff, v2
    dd 0x360604ff, 0xff800000    ; 083b4: v_and_b32_e32 v3, 0xff800000, v2
    dd 0x4c0806ff, 0x7f000000    ; 083bc: v_sub_nc_u32_e32 v4, 0x7f000000, v3
    dd 0xcc28400a, 0x0a020918    ; 083c4: v_pk_mul_f32 v[10:11], v[24:25], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284006, 0x0a020906    ; 083cc: v_pk_mul_f32 v[6:7], v[6:7], v[4:5] op_sel_hi:[1,0]
    dd 0xcc28400c, 0x0a02091a    ; 083d4: v_pk_mul_f32 v[12:13], v[26:27], v[4:5] op_sel_hi:[1,0]
    dd 0xcc28400e, 0x0a020912    ; 083dc: v_pk_mul_f32 v[14:15], v[18:19], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284012, 0x0a02091e    ; 083e4: v_pk_mul_f32 v[18:19], v[30:31], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284008, 0x0a020908    ; 083ec: v_pk_mul_f32 v[8:9], v[8:9], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a020920    ; 083f4: v_pk_mul_f32 v[24:25], v[32:33], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284004, 0x0a020910    ; 083fc: v_pk_mul_f32 v[4:5], v[16:17], v[4:5] op_sel_hi:[1,0]
    dd 0xd6310003, 0x03fc050b, 0x43e00000    ; 08404: v_med3_num_f32 v3, v11, s2, 0x43e00000
    dd 0xd631000a, 0x03fc050a, 0x43e00000    ; 08410: v_med3_num_f32 v10, v10, s2, 0x43e00000
    dd 0xd6310007, 0x03fc0507, 0x43e00000    ; 0841c: v_med3_num_f32 v7, v7, s2, 0x43e00000
    dd 0xd6310006, 0x03fc0506, 0x43e00000    ; 08428: v_med3_num_f32 v6, v6, s2, 0x43e00000
    dd 0xd631000b, 0x03fc050d, 0x43e00000    ; 08434: v_med3_num_f32 v11, v13, s2, 0x43e00000
    dd 0xd631000c, 0x03fc050c, 0x43e00000    ; 08440: v_med3_num_f32 v12, v12, s2, 0x43e00000
    dd 0xd631000d, 0x03fc050f, 0x43e00000    ; 0844c: v_med3_num_f32 v13, v15, s2, 0x43e00000
    dd 0xd631000e, 0x03fc050e, 0x43e00000    ; 08458: v_med3_num_f32 v14, v14, s2, 0x43e00000
    dd 0xd631000f, 0x03fc0513, 0x43e00000    ; 08464: v_med3_num_f32 v15, v19, s2, 0x43e00000
    dd 0xd6310010, 0x03fc0512, 0x43e00000    ; 08470: v_med3_num_f32 v16, v18, s2, 0x43e00000
    dd 0xd6310009, 0x03fc0509, 0x43e00000    ; 0847c: v_med3_num_f32 v9, v9, s2, 0x43e00000
    dd 0xd6310008, 0x03fc0508, 0x43e00000    ; 08488: v_med3_num_f32 v8, v8, s2, 0x43e00000
    dd 0xd6310011, 0x03fc0519, 0x43e00000    ; 08494: v_med3_num_f32 v17, v25, s2, 0x43e00000
    dd 0xd6310012, 0x03fc0518, 0x43e00000    ; 084a0: v_med3_num_f32 v18, v24, s2, 0x43e00000
    dd 0xd6310005, 0x03fc0505, 0x43e00000    ; 084ac: v_med3_num_f32 v5, v5, s2, 0x43e00000
    dd 0xd6310004, 0x03fc0504, 0x43e00000    ; 084b8: v_med3_num_f32 v4, v4, s2, 0x43e00000
    dd 0xd7690022, 0x02020d0a    ; 084c4: v_cvt_pk_fp8_f32 v34.l, v10, v6
    dd 0xd7694022, 0x02020f03    ; 084cc: v_cvt_pk_fp8_f32 v34.h, v3, v7 op_sel:[0,0,1]
    dd 0xd7690023, 0x02021d0c    ; 084d4: v_cvt_pk_fp8_f32 v35.l, v12, v14
    dd 0xd7694023, 0x02021b0b    ; 084dc: v_cvt_pk_fp8_f32 v35.h, v11, v13 op_sel:[0,0,1]
    dd 0xd769001c, 0x02021110    ; 084e4: v_cvt_pk_fp8_f32 v28.l, v16, v8
    dd 0xd769401c, 0x0202130f    ; 084ec: v_cvt_pk_fp8_f32 v28.h, v15, v9 op_sel:[0,0,1]
    dd 0xd769001d, 0x02020912    ; 084f4: v_cvt_pk_fp8_f32 v29.l, v18, v4
    dd 0xd769401d, 0x02020b11    ; 084fc: v_cvt_pk_fp8_f32 v29.h, v17, v5 op_sel:[0,0,1]
    dd 0x4a062aff, 0x00001800    ; 08504: v_add_nc_u32_e32 v3, 0x1800, v21
    dd 0xd9386664, 0x001c2203    ; 0850c: ds_store_2addr_b64 v3, v[34:35], v[28:29] offset0:100 offset1:102
    dd 0x8b7e6a7e    ; 08514: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0x32040497    ; 08518: v_lshrrev_b32_e32 v2, 23, v2
    dd 0xd87848c1, 0x00000216    ; 0851c: ds_store_b8 v22, v2 offset:18625
    dd 0x8c7e007e    ; 08524: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 08528: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0852c: s_barrier_signal -1
    dd 0xcf551083, 0x00000084, 0x02000006    ; 08530: v_dual_lshrrev_b32 v6, 3, v0 :: v_dual_lshlrev_b32 v2, 4, v0
    dd 0x7e0a0280    ; 0853c: v_mov_b32_e32 v5, 0
    dd 0x8100012e    ; 08540: s_add_co_i32 s0, s46, s1
    dd 0xbe810080    ; 08544: s_mov_b32 s1, 0
    dd 0xbe8200c1    ; 08548: s_mov_b32 s2, -1
    dd 0x360804ff, 0x00000070    ; 0854c: v_and_b32_e32 v4, 0x70, v2
    dd 0xa9860040    ; 08554: s_add_nc_u64 s[6:7], s[64:65], s[0:1]
    dd 0x85008500    ; 08558: s_lshr_b32 s0, s0, 5
    dd 0x8b6a047e    ; 0855c: s_and_b32 vcc_lo, exec_lo, s4
    dd 0xa9800042    ; 08560: s_add_nc_u64 s[0:1], s[66:67], s[0:1]
    dd 0x50040806    ; 08564: v_add_nc_u64_e32 v[2:3], s[6:7], v[4:5]
    dd 0xbf94ffff    ; 08568: s_barrier_wait 0xffff
    dd 0xbfa300a3    ; 0856c: s_cbranch_vccz 163
    dd 0xbe82007e    ; 08570: s_mov_b32 s2, exec_lo
    dd 0x7d980c12    ; 08574: v_cmpx_gt_u32_e32 s18, v6
    dd 0xbfa5000c    ; 08578: s_cbranch_execz 12
    dd 0xd60b0005, 0x0411ff06, 0x00000090    ; 0857c: v_mad_u32_u24 v5, v6, 0x90, v4
    dd 0xdbfc0000, 0x08000005    ; 08588: ds_load_b128 v[8:11], v5
    dd 0x380a0c22    ; 08590: v_or_b32_e32 v5, s34, v6
    dd 0xd6fa000c, 0x04083905    ; 08594: v_mad_nc_u64_u32 v[12:13], v5, s28, v[2:3]
    dd 0xbfc60000    ; 0859c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 085a0: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 085ac: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 085b0: s_or_b32 exec_lo, exec_lo, s2
    dd 0x380a0c90    ; 085b4: v_or_b32_e32 v5, 16, v6
    dd 0xbe82007e    ; 085b8: s_mov_b32 s2, exec_lo
    dd 0x7d980a12    ; 085bc: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000c    ; 085c0: s_cbranch_execz 12
    dd 0xd60b0007, 0x0411ff06, 0x00000090    ; 085c4: v_mad_u32_u24 v7, v6, 0x90, v4
    dd 0x4a0a0a22    ; 085d0: v_add_nc_u32_e32 v5, s34, v5
    dd 0xdbfc0900, 0x08000007    ; 085d4: ds_load_b128 v[8:11], v7 offset:2304
    dd 0xd6fa000c, 0x04083905    ; 085dc: v_mad_nc_u64_u32 v[12:13], v5, s28, v[2:3]
    dd 0xbfc60000    ; 085e4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 085e8: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 085f4: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 085f8: s_or_b32 exec_lo, exec_lo, s2
    dd 0x380a0ca0    ; 085fc: v_or_b32_e32 v5, 32, v6
    dd 0xbe82007e    ; 08600: s_mov_b32 s2, exec_lo
    dd 0x7d980a12    ; 08604: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000c    ; 08608: s_cbranch_execz 12
    dd 0xd60b0007, 0x0411ff06, 0x00000090    ; 0860c: v_mad_u32_u24 v7, v6, 0x90, v4
    dd 0x4a0a0a22    ; 08618: v_add_nc_u32_e32 v5, s34, v5
    dd 0xdbfc1200, 0x08000007    ; 0861c: ds_load_b128 v[8:11], v7 offset:4608
    dd 0xd6fa000c, 0x04083905    ; 08624: v_mad_nc_u64_u32 v[12:13], v5, s28, v[2:3]
    dd 0xbfc60000    ; 0862c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 08630: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 0863c: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 08640: s_or_b32 exec_lo, exec_lo, s2
    dd 0x380a0cb0    ; 08644: v_or_b32_e32 v5, 48, v6
    dd 0xbe82007e    ; 08648: s_mov_b32 s2, exec_lo
    dd 0x7d980a12    ; 0864c: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000c    ; 08650: s_cbranch_execz 12
    dd 0xd60b0007, 0x0411ff06, 0x00000090    ; 08654: v_mad_u32_u24 v7, v6, 0x90, v4
    dd 0x4a0a0a22    ; 08660: v_add_nc_u32_e32 v5, s34, v5
    dd 0xdbfc1b00, 0x08000007    ; 08664: ds_load_b128 v[8:11], v7 offset:6912
    dd 0xd6fa000c, 0x04083905    ; 0866c: v_mad_nc_u64_u32 v[12:13], v5, s28, v[2:3]
    dd 0xbfc60000    ; 08674: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 08678: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 08684: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 08688: s_or_b32 exec_lo, exec_lo, s2
    dd 0x380a0cc0    ; 0868c: v_or_b32_e32 v5, 64, v6
    dd 0xbe82007e    ; 08690: s_mov_b32 s2, exec_lo
    dd 0x7d980a12    ; 08694: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000c    ; 08698: s_cbranch_execz 12
    dd 0xd60b0007, 0x0411ff06, 0x00000090    ; 0869c: v_mad_u32_u24 v7, v6, 0x90, v4
    dd 0x4a0a0a22    ; 086a8: v_add_nc_u32_e32 v5, s34, v5
    dd 0xdbfc2400, 0x08000007    ; 086ac: ds_load_b128 v[8:11], v7 offset:9216
    dd 0xd6fa000c, 0x04083905    ; 086b4: v_mad_nc_u64_u32 v[12:13], v5, s28, v[2:3]
    dd 0xbfc60000    ; 086bc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 086c0: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 086cc: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 086d0: s_or_b32 exec_lo, exec_lo, s2
    dd 0x380a0cff, 0x00000050    ; 086d4: v_or_b32_e32 v5, 0x50, v6
    dd 0xbe82007e    ; 086dc: s_mov_b32 s2, exec_lo
    dd 0x7d980a12    ; 086e0: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000c    ; 086e4: s_cbranch_execz 12
    dd 0xd60b0007, 0x0411ff06, 0x00000090    ; 086e8: v_mad_u32_u24 v7, v6, 0x90, v4
    dd 0x4a0a0a22    ; 086f4: v_add_nc_u32_e32 v5, s34, v5
    dd 0xdbfc2d00, 0x08000007    ; 086f8: ds_load_b128 v[8:11], v7 offset:11520
    dd 0xd6fa000c, 0x04083905    ; 08700: v_mad_nc_u64_u32 v[12:13], v5, s28, v[2:3]
    dd 0xbfc60000    ; 08708: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 0870c: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 08718: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 0871c: s_or_b32 exec_lo, exec_lo, s2
    dd 0x380a0cff, 0x00000060    ; 08720: v_or_b32_e32 v5, 0x60, v6
    dd 0xbe82007e    ; 08728: s_mov_b32 s2, exec_lo
    dd 0x7d980a12    ; 0872c: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000c    ; 08730: s_cbranch_execz 12
    dd 0xd60b0007, 0x0411ff06, 0x00000090    ; 08734: v_mad_u32_u24 v7, v6, 0x90, v4
    dd 0x4a0a0a22    ; 08740: v_add_nc_u32_e32 v5, s34, v5
    dd 0xdbfc3600, 0x08000007    ; 08744: ds_load_b128 v[8:11], v7 offset:13824
    dd 0xd6fa000c, 0x04083905    ; 0874c: v_mad_nc_u64_u32 v[12:13], v5, s28, v[2:3]
    dd 0xbfc60000    ; 08754: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 08758: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 08764: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 08768: s_or_b32 exec_lo, exec_lo, s2
    dd 0x380a0cff, 0x00000070    ; 0876c: v_or_b32_e32 v5, 0x70, v6
    dd 0xbe82007e    ; 08774: s_mov_b32 s2, exec_lo
    dd 0x7d980a12    ; 08778: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000c    ; 0877c: s_cbranch_execz 12
    dd 0xd60b0007, 0x0411ff06, 0x00000090    ; 08780: v_mad_u32_u24 v7, v6, 0x90, v4
    dd 0x4a0a0a22    ; 0878c: v_add_nc_u32_e32 v5, s34, v5
    dd 0xdbfc3f00, 0x08000007    ; 08790: ds_load_b128 v[8:11], v7 offset:16128
    dd 0xd6fa000c, 0x04083905    ; 08798: v_mad_nc_u64_u32 v[12:13], v5, s28, v[2:3]
    dd 0xbfc60000    ; 087a0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 087a4: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 087b0: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 087b4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbe82007e    ; 087b8: s_mov_b32 s2, exec_lo
    dd 0x7d980012    ; 087bc: v_cmpx_gt_u32_e32 s18, v0
    dd 0xbfa5000b    ; 087c0: s_cbranch_execz 11
    dd 0xcf452082, 0x00000022, 0x07540005    ; 087c4: v_dual_lshlrev_b32 v5, 2, v0 :: v_dual_bitop2_b32 v7, s34, v0 bitop3:0x54
    dd 0xd8d84800, 0x05000005    ; 087d0: ds_load_b32 v5, v5 offset:18432
    dd 0xd6fa0008, 0x00003b07    ; 087d8: v_mad_nc_u64_u32 v[8:9], v7, s29, s[0:1]
    dd 0xbfc60000    ; 087e0: s_wait_dscnt 0x0
    dd 0xee06807c, 0x02800000, 0x00000008    ; 087e4: global_store_b32 v[8:9], v5, off
    dd 0xbfc50000    ; 087f0: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 087f4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbe820080    ; 087f8: s_mov_b32 s2, 0
    dd 0x8b6a027e    ; 087fc: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa30065    ; 08800: s_cbranch_vccz 101
    dd 0xcf412022, 0x00060022, 0x05540626    ; 08804: v_dual_add_nc_u32 v38, s34, v6 :: v_dual_bitop2_b32 v5, s34, v6 bitop3:0x54
    dd 0xd60b0020, 0x0411ff06, 0x00000090    ; 08810: v_mad_u32_u24 v32, v6, 0x90, v4
    dd 0xbf0aff31, 0x00000080    ; 0881c: s_cmp_lt_u32 s49, 0x80
    dd 0xdbfc1200, 0x0c000020    ; 08824: ds_load_b128 v[12:15], v32 offset:4608
    dd 0xdbfc1b00, 0x10000020    ; 0882c: ds_load_b128 v[16:19], v32 offset:6912
    dd 0xdbfc2400, 0x14000020    ; 08834: ds_load_b128 v[20:23], v32 offset:9216
    dd 0xdbfc2d00, 0x18000020    ; 0883c: ds_load_b128 v[24:27], v32 offset:11520
    dd 0xd6fa0024, 0x04083905    ; 08844: v_mad_nc_u64_u32 v[36:37], v5, s28, v[2:3]
    dd 0xdbfc0000, 0x04000020    ; 0884c: ds_load_b128 v[4:7], v32
    dd 0xdbfc0900, 0x08000020    ; 08854: ds_load_b128 v[8:11], v32 offset:2304
    dd 0xdbfc3600, 0x1c000020    ; 0885c: ds_load_b128 v[28:31], v32 offset:13824
    dd 0xdbfc3f00, 0x20000020    ; 08864: ds_load_b128 v[32:35], v32 offset:16128
    dd 0xcf410090, 0x002600a0, 0x28002627    ; 0886c: v_dual_add_nc_u32 v39, 16, v38 :: v_dual_add_nc_u32 v40, 32, v38
    dd 0xbe8200ff, 0x00000060    ; 08878: s_mov_b32 s2, 0x60
    dd 0xcf410002, 0x002600b0, 0x2a002630    ; 08880: v_dual_add_nc_u32 v48, s2, v38 :: v_dual_add_nc_u32 v42, 48, v38
    dd 0xbe8200ff, 0x00000050    ; 0888c: s_mov_b32 s2, 0x50
    dd 0xcf4100c0, 0x00260002, 0x2e00262c    ; 08894: v_dual_add_nc_u32 v44, 64, v38 :: v_dual_add_nc_u32 v46, s2, v38
    dd 0x4a644cff, 0x00000070    ; 088a0: v_add_nc_u32_e32 v50, 0x70, v38
    dd 0xd6fa0026, 0x04083927    ; 088a8: v_mad_nc_u64_u32 v[38:39], v39, s28, v[2:3]
    dd 0xd6fa0030, 0x04083930    ; 088b0: v_mad_nc_u64_u32 v[48:49], v48, s28, v[2:3]
    dd 0xd6fa0028, 0x04083928    ; 088b8: v_mad_nc_u64_u32 v[40:41], v40, s28, v[2:3]
    dd 0xd6fa002a, 0x0408392a    ; 088c0: v_mad_nc_u64_u32 v[42:43], v42, s28, v[2:3]
    dd 0xd6fa002c, 0x0408392c    ; 088c8: v_mad_nc_u64_u32 v[44:45], v44, s28, v[2:3]
    dd 0xd6fa002e, 0x0408392e    ; 088d0: v_mad_nc_u64_u32 v[46:47], v46, s28, v[2:3]
    dd 0xd6fa0002, 0x04083932    ; 088d8: v_mad_nc_u64_u32 v[2:3], v50, s28, v[2:3]
    dd 0xbfc60003    ; 088e0: s_wait_dscnt 0x3
    dd 0xee07407c, 0x02000000, 0x00000024    ; 088e4: global_store_b128 v[36:37], v[4:7], off
    dd 0xbfc60002    ; 088f0: s_wait_dscnt 0x2
    dd 0xbf850004    ; 088f4: s_clause 0x4
    dd 0xee07407c, 0x04000000, 0x00000026    ; 088f8: global_store_b128 v[38:39], v[8:11], off
    dd 0xee07407c, 0x06000000, 0x00000028    ; 08904: global_store_b128 v[40:41], v[12:15], off
    dd 0xee07407c, 0x08000000, 0x0000002a    ; 08910: global_store_b128 v[42:43], v[16:19], off
    dd 0xee07407c, 0x0a000000, 0x0000002c    ; 0891c: global_store_b128 v[44:45], v[20:23], off
    dd 0xee07407c, 0x0c000000, 0x0000002e    ; 08928: global_store_b128 v[46:47], v[24:27], off
    dd 0xbfc60001    ; 08934: s_wait_dscnt 0x1
    dd 0xee07407c, 0x0e000000, 0x00000030    ; 08938: global_store_b128 v[48:49], v[28:31], off
    dd 0xbfc60000    ; 08944: s_wait_dscnt 0x0
    dd 0xee07407c, 0x10000000, 0x00000002    ; 08948: global_store_b128 v[2:3], v[32:35], off
    dd 0xbfa10010    ; 08954: s_cbranch_scc0 16
    dd 0x30040082    ; 08958: v_lshlrev_b32_e32 v2, 2, v0
    dd 0xd8d84800, 0x04000002    ; 0895c: ds_load_b32 v4, v2 offset:18432
    dd 0x4a040022    ; 08964: v_add_nc_u32_e32 v2, s34, v0
    dd 0xd6fa0002, 0x00003b02    ; 08968: v_mad_nc_u64_u32 v[2:3], v2, s29, s[0:1]
    dd 0xbe800080    ; 08970: s_mov_b32 s0, 0
    dd 0xbfc60000    ; 08974: s_wait_dscnt 0x0
    dd 0xee06807c, 0x02000000, 0x00000002    ; 08978: global_store_b32 v[2:3], v4, off
    dd 0x8b007e00    ; 08984: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 08988: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 0898c: s_cmp_lg_u32 s0, 1
    dd 0xbfa20006    ; 08990: s_cbranch_scc1 6
    dd 0xbfa0000c    ; 08994: s_branch 12
    dd 0xbe800080    ; 08998: s_mov_b32 s0, 0
    dd 0x8b007e00    ; 0899c: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 089a0: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 089a4: s_cmp_lg_u32 s0, 1
    dd 0xbfa10007    ; 089a8: s_cbranch_scc0 7
    dd 0xbfb60003    ; 089ac: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 089b0: s_endpgm
    dd 0xbe8000c1    ; 089b4: s_mov_b32 s0, -1
    dd 0x8b007e00    ; 089b8: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 089bc: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 089c0: s_cmp_lg_u32 s0, 1
    dd 0xbfa2fff9    ; 089c4: s_cbranch_scc1 65529
    dd 0xbf068013    ; 089c8: s_cmp_eq_u32 s19, 0
    dd 0xbeaf0080    ; 089cc: s_mov_b32 s47, 0
    dd 0xbfa202d0    ; 089d0: s_cbranch_scc1 720
    dd 0xbfc60000    ; 089d4: s_wait_dscnt 0x0
    dd 0x1607e6ff, 0x00000110    ; 089d8: v_mul_u32_u24_e32 v3, 0x110, v243
    dd 0x9600ff21, 0x00000110    ; 089e0: s_mul_i32 s0, s33, 0x110
    dd 0x84018708    ; 089e8: s_lshl_b32 s1, s8, 7
    dd 0xd76d0002, 0x020397ca    ; 089ec: v_cvt_pk_bf16_f32 v2, v202, v203
    dd 0x81010001    ; 089f4: s_add_co_i32 s1, s1, s0
    dd 0xd76d0004, 0x02039fce    ; 089f8: v_cvt_pk_bf16_f32 v4, v206, v207
    dd 0x7e000000    ; 08a00: v_nop
    dd 0x7e000000    ; 08a04: v_nop
    dd 0xd655000a, 0x07da0601    ; 08a08: v_add3_u32 v10, s1, v3, v246
    dd 0xd76d0003, 0x02039bcc    ; 08a10: v_cvt_pk_bf16_f32 v3, v204, v205
    dd 0xd76d0005, 0x0203a3d0    ; 08a18: v_cvt_pk_bf16_f32 v5, v208, v209
    dd 0xd76d0006, 0x0203d7ea    ; 08a20: v_cvt_pk_bf16_f32 v6, v234, v235
    dd 0xd76d0007, 0x0203dbec    ; 08a28: v_cvt_pk_bf16_f32 v7, v236, v237
    dd 0xd76d0008, 0x0203dfee    ; 08a30: v_cvt_pk_bf16_f32 v8, v238, v239
    dd 0xd76d0009, 0x0203e3f0    ; 08a38: v_cvt_pk_bf16_f32 v9, v240, v241
    dd 0xdb7c0000, 0x0000020a    ; 08a40: ds_store_b128 v10, v[2:5]
    dd 0xdb7c0020, 0x0000060a    ; 08a48: ds_store_b128 v10, v[6:9] offset:32
    dd 0xd76d0002, 0x0203c7e2    ; 08a50: v_cvt_pk_bf16_f32 v2, v226, v227
    dd 0xd76d0003, 0x0203cbe4    ; 08a58: v_cvt_pk_bf16_f32 v3, v228, v229
    dd 0xd76d0004, 0x0203cfe6    ; 08a60: v_cvt_pk_bf16_f32 v4, v230, v231
    dd 0xd76d0005, 0x0203d3e8    ; 08a68: v_cvt_pk_bf16_f32 v5, v232, v233
    dd 0xd76d0006, 0x0203b7da    ; 08a70: v_cvt_pk_bf16_f32 v6, v218, v219
    dd 0xd76d0007, 0x0203bbdc    ; 08a78: v_cvt_pk_bf16_f32 v7, v220, v221
    dd 0xd76d0008, 0x0203bfde    ; 08a80: v_cvt_pk_bf16_f32 v8, v222, v223
    dd 0xd76d0009, 0x0203c3e0    ; 08a88: v_cvt_pk_bf16_f32 v9, v224, v225
    dd 0xdb7c0040, 0x0000020a    ; 08a90: ds_store_b128 v10, v[2:5] offset:64
    dd 0xdb7c0060, 0x0000060a    ; 08a98: ds_store_b128 v10, v[6:9] offset:96
    dd 0xd76d0002, 0x0203a7d2    ; 08aa0: v_cvt_pk_bf16_f32 v2, v210, v211
    dd 0xd76d0003, 0x0203abd4    ; 08aa8: v_cvt_pk_bf16_f32 v3, v212, v213
    dd 0xd76d0004, 0x0203afd6    ; 08ab0: v_cvt_pk_bf16_f32 v4, v214, v215
    dd 0xd76d0005, 0x0203b3d8    ; 08ab8: v_cvt_pk_bf16_f32 v5, v216, v217
    dd 0xd76d0006, 0x020387c2    ; 08ac0: v_cvt_pk_bf16_f32 v6, v194, v195
    dd 0xd76d0007, 0x02038bc4    ; 08ac8: v_cvt_pk_bf16_f32 v7, v196, v197
    dd 0xd76d0008, 0x02038fc6    ; 08ad0: v_cvt_pk_bf16_f32 v8, v198, v199
    dd 0xd76d0009, 0x020393c8    ; 08ad8: v_cvt_pk_bf16_f32 v9, v200, v201
    dd 0xdb7c1100, 0x0000020a    ; 08ae0: ds_store_b128 v10, v[2:5] offset:4352
    dd 0xdb7c1120, 0x0000060a    ; 08ae8: ds_store_b128 v10, v[6:9] offset:4384
    dd 0xd76d0002, 0x020377ba    ; 08af0: v_cvt_pk_bf16_f32 v2, v186, v187
    dd 0xd76d0003, 0x02037bbc    ; 08af8: v_cvt_pk_bf16_f32 v3, v188, v189
    dd 0xd76d0004, 0x02037fbe    ; 08b00: v_cvt_pk_bf16_f32 v4, v190, v191
    dd 0xd76d0005, 0x020383c0    ; 08b08: v_cvt_pk_bf16_f32 v5, v192, v193
    dd 0xd76d0006, 0x020367b2    ; 08b10: v_cvt_pk_bf16_f32 v6, v178, v179
    dd 0xd76d0007, 0x02036bb4    ; 08b18: v_cvt_pk_bf16_f32 v7, v180, v181
    dd 0xd76d0008, 0x02036fb6    ; 08b20: v_cvt_pk_bf16_f32 v8, v182, v183
    dd 0xd76d0009, 0x020373b8    ; 08b28: v_cvt_pk_bf16_f32 v9, v184, v185
    dd 0xdb7c1140, 0x0000020a    ; 08b30: ds_store_b128 v10, v[2:5] offset:4416
    dd 0xdb7c1160, 0x0000060a    ; 08b38: ds_store_b128 v10, v[6:9] offset:4448
    dd 0xd76d0002, 0x020357aa    ; 08b40: v_cvt_pk_bf16_f32 v2, v170, v171
    dd 0xd76d0003, 0x02035bac    ; 08b48: v_cvt_pk_bf16_f32 v3, v172, v173
    dd 0xd76d0004, 0x02035fae    ; 08b50: v_cvt_pk_bf16_f32 v4, v174, v175
    dd 0xd76d0005, 0x020363b0    ; 08b58: v_cvt_pk_bf16_f32 v5, v176, v177
    dd 0xd76d0006, 0x020347a2    ; 08b60: v_cvt_pk_bf16_f32 v6, v162, v163
    dd 0xd76d0007, 0x02034ba4    ; 08b68: v_cvt_pk_bf16_f32 v7, v164, v165
    dd 0xd76d0008, 0x02034fa6    ; 08b70: v_cvt_pk_bf16_f32 v8, v166, v167
    dd 0xd76d0009, 0x020353a8    ; 08b78: v_cvt_pk_bf16_f32 v9, v168, v169
    dd 0xdb7c2200, 0x0000020a    ; 08b80: ds_store_b128 v10, v[2:5] offset:8704
    dd 0xdb7c2220, 0x0000060a    ; 08b88: ds_store_b128 v10, v[6:9] offset:8736
    dd 0xd76d0002, 0x0203379a    ; 08b90: v_cvt_pk_bf16_f32 v2, v154, v155
    dd 0xd76d0003, 0x02033b9c    ; 08b98: v_cvt_pk_bf16_f32 v3, v156, v157
    dd 0xd76d0004, 0x02033f9e    ; 08ba0: v_cvt_pk_bf16_f32 v4, v158, v159
    dd 0xd76d0005, 0x020343a0    ; 08ba8: v_cvt_pk_bf16_f32 v5, v160, v161
    dd 0xd76d0006, 0x02032792    ; 08bb0: v_cvt_pk_bf16_f32 v6, v146, v147
    dd 0xd76d0007, 0x02032b94    ; 08bb8: v_cvt_pk_bf16_f32 v7, v148, v149
    dd 0xd76d0008, 0x02032f96    ; 08bc0: v_cvt_pk_bf16_f32 v8, v150, v151
    dd 0xd76d0009, 0x02033398    ; 08bc8: v_cvt_pk_bf16_f32 v9, v152, v153
    dd 0xdb7c2240, 0x0000020a    ; 08bd0: ds_store_b128 v10, v[2:5] offset:8768
    dd 0xdb7c2260, 0x0000060a    ; 08bd8: ds_store_b128 v10, v[6:9] offset:8800
    dd 0xd76d0002, 0x0203178a    ; 08be0: v_cvt_pk_bf16_f32 v2, v138, v139
    dd 0xd76d0003, 0x02031b8c    ; 08be8: v_cvt_pk_bf16_f32 v3, v140, v141
    dd 0xd76d0004, 0x02031f8e    ; 08bf0: v_cvt_pk_bf16_f32 v4, v142, v143
    dd 0xd76d0005, 0x02032390    ; 08bf8: v_cvt_pk_bf16_f32 v5, v144, v145
    dd 0xd76d0006, 0x02030782    ; 08c00: v_cvt_pk_bf16_f32 v6, v130, v131
    dd 0xd76d0007, 0x02030b84    ; 08c08: v_cvt_pk_bf16_f32 v7, v132, v133
    dd 0xd76d0008, 0x02030f86    ; 08c10: v_cvt_pk_bf16_f32 v8, v134, v135
    dd 0xd76d0009, 0x02031388    ; 08c18: v_cvt_pk_bf16_f32 v9, v136, v137
    dd 0xdb7c3300, 0x0000020a    ; 08c20: ds_store_b128 v10, v[2:5] offset:13056
    dd 0xdb7c3320, 0x0000060a    ; 08c28: ds_store_b128 v10, v[6:9] offset:13088
    dd 0xd76d0002, 0x0202f77a    ; 08c30: v_cvt_pk_bf16_f32 v2, v122, v123
    dd 0xd76d0003, 0x0202fb7c    ; 08c38: v_cvt_pk_bf16_f32 v3, v124, v125
    dd 0xd76d0004, 0x0202ff7e    ; 08c40: v_cvt_pk_bf16_f32 v4, v126, v127
    dd 0xd76d0005, 0x02030380    ; 08c48: v_cvt_pk_bf16_f32 v5, v128, v129
    dd 0xd76d0006, 0x0202e772    ; 08c50: v_cvt_pk_bf16_f32 v6, v114, v115
    dd 0xd76d0007, 0x0202eb74    ; 08c58: v_cvt_pk_bf16_f32 v7, v116, v117
    dd 0xd76d0008, 0x0202ef76    ; 08c60: v_cvt_pk_bf16_f32 v8, v118, v119
    dd 0xd76d0009, 0x0202f378    ; 08c68: v_cvt_pk_bf16_f32 v9, v120, v121
    dd 0xdb7c3340, 0x0000020a    ; 08c70: ds_store_b128 v10, v[2:5] offset:13120
    dd 0xdb7c3360, 0x0000060a    ; 08c78: ds_store_b128 v10, v[6:9] offset:13152
    dd 0xbfc90000    ; 08c80: s_wait_storecnt_dscnt 0x0
    dd 0xbe804ec1    ; 08c84: s_barrier_signal -1
    dd 0xaa80322c    ; 08c88: s_mul_u64 s[0:1], s[44:45], s[50:51]
    dd 0xca220080, 0x0505e684    ; 08c8c: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v4, 4, v243
    dd 0x84808100    ; 08c94: s_lshl_b64 s[0:1], s[0:1], 1
    dd 0x8482812e    ; 08c98: s_lshl_b64 s[2:3], s[46:47], 1
    dd 0xa980000c    ; 08c9c: s_add_nc_u64 s[0:1], s[12:13], s[0:1]
    dd 0x320c0084    ; 08ca0: v_lshrrev_b32_e32 v6, 4, v0
    dd 0xa9800200    ; 08ca4: s_add_nc_u64 s[0:1], s[0:1], s[2:3]
    dd 0x8b6a047e    ; 08ca8: s_and_b32 vcc_lo, exec_lo, s4
    dd 0x50040800    ; 08cac: v_add_nc_u64_e32 v[2:3], s[0:1], v[4:5]
    dd 0xbe8000c1    ; 08cb0: s_mov_b32 s0, -1
    dd 0xbf94ffff    ; 08cb4: s_barrier_wait 0xffff
    dd 0xbfa30147    ; 08cb8: s_cbranch_vccz 327
    dd 0xbe80007e    ; 08cbc: s_mov_b32 s0, exec_lo
    dd 0x7d980c12    ; 08cc0: v_cmpx_gt_u32_e32 s18, v6
    dd 0xbfa5000e    ; 08cc4: s_cbranch_execz 14
    dd 0xd60b0005, 0x0411ff06, 0x00000110    ; 08cc8: v_mad_u32_u24 v5, v6, 0x110, v4
    dd 0xdbfc0000, 0x08000005    ; 08cd4: ds_load_b128 v[8:11], v5
    dd 0x380a0c22    ; 08cdc: v_or_b32_e32 v5, s34, v6
    dd 0xd6fa000c, 0x02002305    ; 08ce0: v_mad_nc_u64_u32 v[12:13], v5, s17, 0
    dd 0xd652000c, 0x0409030c    ; 08ce8: v_lshl_add_u64 v[12:13], v[12:13], 1, v[2:3]
    dd 0xbfc60000    ; 08cf0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 08cf4: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 08d00: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 08d04: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380a0c88    ; 08d08: v_or_b32_e32 v5, 8, v6
    dd 0xbe80007e    ; 08d0c: s_mov_b32 s0, exec_lo
    dd 0x7d980a12    ; 08d10: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000e    ; 08d14: s_cbranch_execz 14
    dd 0xd60b0007, 0x0411ff06, 0x00000110    ; 08d18: v_mad_u32_u24 v7, v6, 0x110, v4
    dd 0x380a0a22    ; 08d24: v_or_b32_e32 v5, s34, v5
    dd 0xdbfc0880, 0x08000007    ; 08d28: ds_load_b128 v[8:11], v7 offset:2176
    dd 0xd6fa000c, 0x02002305    ; 08d30: v_mad_nc_u64_u32 v[12:13], v5, s17, 0
    dd 0xd652000c, 0x0409030c    ; 08d38: v_lshl_add_u64 v[12:13], v[12:13], 1, v[2:3]
    dd 0xbfc60000    ; 08d40: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 08d44: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 08d50: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 08d54: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380a0c90    ; 08d58: v_or_b32_e32 v5, 16, v6
    dd 0xbe80007e    ; 08d5c: s_mov_b32 s0, exec_lo
    dd 0x7d980a12    ; 08d60: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000e    ; 08d64: s_cbranch_execz 14
    dd 0xd60b0007, 0x0411ff06, 0x00000110    ; 08d68: v_mad_u32_u24 v7, v6, 0x110, v4
    dd 0x380a0a22    ; 08d74: v_or_b32_e32 v5, s34, v5
    dd 0xdbfc1100, 0x08000007    ; 08d78: ds_load_b128 v[8:11], v7 offset:4352
    dd 0xd6fa000c, 0x02002305    ; 08d80: v_mad_nc_u64_u32 v[12:13], v5, s17, 0
    dd 0xd652000c, 0x0409030c    ; 08d88: v_lshl_add_u64 v[12:13], v[12:13], 1, v[2:3]
    dd 0xbfc60000    ; 08d90: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 08d94: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 08da0: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 08da4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380a0c98    ; 08da8: v_or_b32_e32 v5, 24, v6
    dd 0xbe80007e    ; 08dac: s_mov_b32 s0, exec_lo
    dd 0x7d980a12    ; 08db0: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000e    ; 08db4: s_cbranch_execz 14
    dd 0xd60b0007, 0x0411ff06, 0x00000110    ; 08db8: v_mad_u32_u24 v7, v6, 0x110, v4
    dd 0x380a0a22    ; 08dc4: v_or_b32_e32 v5, s34, v5
    dd 0xdbfc1980, 0x08000007    ; 08dc8: ds_load_b128 v[8:11], v7 offset:6528
    dd 0xd6fa000c, 0x02002305    ; 08dd0: v_mad_nc_u64_u32 v[12:13], v5, s17, 0
    dd 0xd652000c, 0x0409030c    ; 08dd8: v_lshl_add_u64 v[12:13], v[12:13], 1, v[2:3]
    dd 0xbfc60000    ; 08de0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 08de4: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 08df0: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 08df4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380a0ca0    ; 08df8: v_or_b32_e32 v5, 32, v6
    dd 0xbe80007e    ; 08dfc: s_mov_b32 s0, exec_lo
    dd 0x7d980a12    ; 08e00: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000e    ; 08e04: s_cbranch_execz 14
    dd 0xd60b0007, 0x0411ff06, 0x00000110    ; 08e08: v_mad_u32_u24 v7, v6, 0x110, v4
    dd 0x380a0a22    ; 08e14: v_or_b32_e32 v5, s34, v5
    dd 0xdbfc2200, 0x08000007    ; 08e18: ds_load_b128 v[8:11], v7 offset:8704
    dd 0xd6fa000c, 0x02002305    ; 08e20: v_mad_nc_u64_u32 v[12:13], v5, s17, 0
    dd 0xd652000c, 0x0409030c    ; 08e28: v_lshl_add_u64 v[12:13], v[12:13], 1, v[2:3]
    dd 0xbfc60000    ; 08e30: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 08e34: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 08e40: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 08e44: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380a0ca8    ; 08e48: v_or_b32_e32 v5, 40, v6
    dd 0xbe80007e    ; 08e4c: s_mov_b32 s0, exec_lo
    dd 0x7d980a12    ; 08e50: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000e    ; 08e54: s_cbranch_execz 14
    dd 0xd60b0007, 0x0411ff06, 0x00000110    ; 08e58: v_mad_u32_u24 v7, v6, 0x110, v4
    dd 0x380a0a22    ; 08e64: v_or_b32_e32 v5, s34, v5
    dd 0xdbfc2a80, 0x08000007    ; 08e68: ds_load_b128 v[8:11], v7 offset:10880
    dd 0xd6fa000c, 0x02002305    ; 08e70: v_mad_nc_u64_u32 v[12:13], v5, s17, 0
    dd 0xd652000c, 0x0409030c    ; 08e78: v_lshl_add_u64 v[12:13], v[12:13], 1, v[2:3]
    dd 0xbfc60000    ; 08e80: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 08e84: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 08e90: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 08e94: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380a0cb0    ; 08e98: v_or_b32_e32 v5, 48, v6
    dd 0xbe80007e    ; 08e9c: s_mov_b32 s0, exec_lo
    dd 0x7d980a12    ; 08ea0: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000e    ; 08ea4: s_cbranch_execz 14
    dd 0xd60b0007, 0x0411ff06, 0x00000110    ; 08ea8: v_mad_u32_u24 v7, v6, 0x110, v4
    dd 0x380a0a22    ; 08eb4: v_or_b32_e32 v5, s34, v5
    dd 0xdbfc3300, 0x08000007    ; 08eb8: ds_load_b128 v[8:11], v7 offset:13056
    dd 0xd6fa000c, 0x02002305    ; 08ec0: v_mad_nc_u64_u32 v[12:13], v5, s17, 0
    dd 0xd652000c, 0x0409030c    ; 08ec8: v_lshl_add_u64 v[12:13], v[12:13], 1, v[2:3]
    dd 0xbfc60000    ; 08ed0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 08ed4: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 08ee0: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 08ee4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380a0cb8    ; 08ee8: v_or_b32_e32 v5, 56, v6
    dd 0xbe80007e    ; 08eec: s_mov_b32 s0, exec_lo
    dd 0x7d980a12    ; 08ef0: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000e    ; 08ef4: s_cbranch_execz 14
    dd 0xd60b0007, 0x0411ff06, 0x00000110    ; 08ef8: v_mad_u32_u24 v7, v6, 0x110, v4
    dd 0x380a0a22    ; 08f04: v_or_b32_e32 v5, s34, v5
    dd 0xdbfc3b80, 0x08000007    ; 08f08: ds_load_b128 v[8:11], v7 offset:15232
    dd 0xd6fa000c, 0x02002305    ; 08f10: v_mad_nc_u64_u32 v[12:13], v5, s17, 0
    dd 0xd652000c, 0x0409030c    ; 08f18: v_lshl_add_u64 v[12:13], v[12:13], 1, v[2:3]
    dd 0xbfc60000    ; 08f20: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 08f24: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 08f30: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 08f34: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380a0cc0    ; 08f38: v_or_b32_e32 v5, 64, v6
    dd 0xbe80007e    ; 08f3c: s_mov_b32 s0, exec_lo
    dd 0x7d980a12    ; 08f40: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000e    ; 08f44: s_cbranch_execz 14
    dd 0xd60b0007, 0x0411ff06, 0x00000110    ; 08f48: v_mad_u32_u24 v7, v6, 0x110, v4
    dd 0x380a0a22    ; 08f54: v_or_b32_e32 v5, s34, v5
    dd 0xdbfc4400, 0x08000007    ; 08f58: ds_load_b128 v[8:11], v7 offset:17408
    dd 0xd6fa000c, 0x02002305    ; 08f60: v_mad_nc_u64_u32 v[12:13], v5, s17, 0
    dd 0xd652000c, 0x0409030c    ; 08f68: v_lshl_add_u64 v[12:13], v[12:13], 1, v[2:3]
    dd 0xbfc60000    ; 08f70: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 08f74: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 08f80: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 08f84: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380a0cff, 0x00000048    ; 08f88: v_or_b32_e32 v5, 0x48, v6
    dd 0xbe80007e    ; 08f90: s_mov_b32 s0, exec_lo
    dd 0x7d980a12    ; 08f94: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000e    ; 08f98: s_cbranch_execz 14
    dd 0xd60b0007, 0x0411ff06, 0x00000110    ; 08f9c: v_mad_u32_u24 v7, v6, 0x110, v4
    dd 0x4a0a0a22    ; 08fa8: v_add_nc_u32_e32 v5, s34, v5
    dd 0xdbfc4c80, 0x08000007    ; 08fac: ds_load_b128 v[8:11], v7 offset:19584
    dd 0xd6fa000c, 0x02002305    ; 08fb4: v_mad_nc_u64_u32 v[12:13], v5, s17, 0
    dd 0xd652000c, 0x0409030c    ; 08fbc: v_lshl_add_u64 v[12:13], v[12:13], 1, v[2:3]
    dd 0xbfc60000    ; 08fc4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 08fc8: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 08fd4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 08fd8: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380a0cff, 0x00000050    ; 08fdc: v_or_b32_e32 v5, 0x50, v6
    dd 0xbe80007e    ; 08fe4: s_mov_b32 s0, exec_lo
    dd 0x7d980a12    ; 08fe8: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000e    ; 08fec: s_cbranch_execz 14
    dd 0xd60b0007, 0x0411ff06, 0x00000110    ; 08ff0: v_mad_u32_u24 v7, v6, 0x110, v4
    dd 0x4a0a0a22    ; 08ffc: v_add_nc_u32_e32 v5, s34, v5
    dd 0xdbfc5500, 0x08000007    ; 09000: ds_load_b128 v[8:11], v7 offset:21760
    dd 0xd6fa000c, 0x02002305    ; 09008: v_mad_nc_u64_u32 v[12:13], v5, s17, 0
    dd 0xd652000c, 0x0409030c    ; 09010: v_lshl_add_u64 v[12:13], v[12:13], 1, v[2:3]
    dd 0xbfc60000    ; 09018: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 0901c: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 09028: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 0902c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380a0cff, 0x00000058    ; 09030: v_or_b32_e32 v5, 0x58, v6
    dd 0xbe80007e    ; 09038: s_mov_b32 s0, exec_lo
    dd 0x7d980a12    ; 0903c: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000e    ; 09040: s_cbranch_execz 14
    dd 0xd60b0007, 0x0411ff06, 0x00000110    ; 09044: v_mad_u32_u24 v7, v6, 0x110, v4
    dd 0x4a0a0a22    ; 09050: v_add_nc_u32_e32 v5, s34, v5
    dd 0xdbfc5d80, 0x08000007    ; 09054: ds_load_b128 v[8:11], v7 offset:23936
    dd 0xd6fa000c, 0x02002305    ; 0905c: v_mad_nc_u64_u32 v[12:13], v5, s17, 0
    dd 0xd652000c, 0x0409030c    ; 09064: v_lshl_add_u64 v[12:13], v[12:13], 1, v[2:3]
    dd 0xbfc60000    ; 0906c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 09070: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 0907c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09080: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380a0cff, 0x00000060    ; 09084: v_or_b32_e32 v5, 0x60, v6
    dd 0xbe80007e    ; 0908c: s_mov_b32 s0, exec_lo
    dd 0x7d980a12    ; 09090: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000e    ; 09094: s_cbranch_execz 14
    dd 0xd60b0007, 0x0411ff06, 0x00000110    ; 09098: v_mad_u32_u24 v7, v6, 0x110, v4
    dd 0x4a0a0a22    ; 090a4: v_add_nc_u32_e32 v5, s34, v5
    dd 0xdbfc6600, 0x08000007    ; 090a8: ds_load_b128 v[8:11], v7 offset:26112
    dd 0xd6fa000c, 0x02002305    ; 090b0: v_mad_nc_u64_u32 v[12:13], v5, s17, 0
    dd 0xd652000c, 0x0409030c    ; 090b8: v_lshl_add_u64 v[12:13], v[12:13], 1, v[2:3]
    dd 0xbfc60000    ; 090c0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 090c4: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 090d0: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 090d4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380a0cff, 0x00000068    ; 090d8: v_or_b32_e32 v5, 0x68, v6
    dd 0xbe80007e    ; 090e0: s_mov_b32 s0, exec_lo
    dd 0x7d980a12    ; 090e4: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000e    ; 090e8: s_cbranch_execz 14
    dd 0xd60b0007, 0x0411ff06, 0x00000110    ; 090ec: v_mad_u32_u24 v7, v6, 0x110, v4
    dd 0x4a0a0a22    ; 090f8: v_add_nc_u32_e32 v5, s34, v5
    dd 0xdbfc6e80, 0x08000007    ; 090fc: ds_load_b128 v[8:11], v7 offset:28288
    dd 0xd6fa000c, 0x02002305    ; 09104: v_mad_nc_u64_u32 v[12:13], v5, s17, 0
    dd 0xd652000c, 0x0409030c    ; 0910c: v_lshl_add_u64 v[12:13], v[12:13], 1, v[2:3]
    dd 0xbfc60000    ; 09114: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 09118: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 09124: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09128: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380a0cff, 0x00000070    ; 0912c: v_or_b32_e32 v5, 0x70, v6
    dd 0xbe80007e    ; 09134: s_mov_b32 s0, exec_lo
    dd 0x7d980a12    ; 09138: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000e    ; 0913c: s_cbranch_execz 14
    dd 0xd60b0007, 0x0411ff06, 0x00000110    ; 09140: v_mad_u32_u24 v7, v6, 0x110, v4
    dd 0x4a0a0a22    ; 0914c: v_add_nc_u32_e32 v5, s34, v5
    dd 0xdbfc7700, 0x08000007    ; 09150: ds_load_b128 v[8:11], v7 offset:30464
    dd 0xd6fa000c, 0x02002305    ; 09158: v_mad_nc_u64_u32 v[12:13], v5, s17, 0
    dd 0xd652000c, 0x0409030c    ; 09160: v_lshl_add_u64 v[12:13], v[12:13], 1, v[2:3]
    dd 0xbfc60000    ; 09168: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 0916c: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 09178: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 0917c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380a0cff, 0x00000078    ; 09180: v_or_b32_e32 v5, 0x78, v6
    dd 0xbe80007e    ; 09188: s_mov_b32 s0, exec_lo
    dd 0x7d980a12    ; 0918c: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000e    ; 09190: s_cbranch_execz 14
    dd 0xd60b0007, 0x0411ff06, 0x00000110    ; 09194: v_mad_u32_u24 v7, v6, 0x110, v4
    dd 0x4a0a0a22    ; 091a0: v_add_nc_u32_e32 v5, s34, v5
    dd 0xdbfc7f80, 0x08000007    ; 091a4: ds_load_b128 v[8:11], v7 offset:32640
    dd 0xd6fa000c, 0x02002305    ; 091ac: v_mad_nc_u64_u32 v[12:13], v5, s17, 0
    dd 0xd652000c, 0x0409030c    ; 091b4: v_lshl_add_u64 v[12:13], v[12:13], 1, v[2:3]
    dd 0xbfc60000    ; 091bc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 091c0: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 091cc: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 091d0: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbe800080    ; 091d4: s_mov_b32 s0, 0
    dd 0x8b6a007e    ; 091d8: s_and_b32 vcc_lo, exec_lo, s0
    dd 0xbfa300c7    ; 091dc: s_cbranch_vccz 199
    dd 0xd60b002a, 0x0411ff06, 0x00000110    ; 091e0: v_mad_u32_u24 v42, v6, 0x110, v4
    dd 0xcf412022, 0x00060022, 0x2654062b    ; 091ec: v_dual_add_nc_u32 v43, s34, v6 :: v_dual_bitop2_b32 v38, s34, v6 bitop3:0x54
    dd 0xdbfc0000, 0x0400002a    ; 091f8: ds_load_b128 v[4:7], v42
    dd 0xdbfc0880, 0x0800002a    ; 09200: ds_load_b128 v[8:11], v42 offset:2176
    dd 0xdbfc1100, 0x0c00002a    ; 09208: ds_load_b128 v[12:15], v42 offset:4352
    dd 0xcf410088, 0x002b0090, 0x15002b14    ; 09210: v_dual_add_nc_u32 v20, 8, v43 :: v_dual_add_nc_u32 v21, 16, v43
    dd 0xd6fa001c, 0x02002326    ; 0921c: v_mad_nc_u64_u32 v[28:29], v38, s17, 0
    dd 0xdbfc1980, 0x1000002a    ; 09224: ds_load_b128 v[16:19], v42 offset:6528
    dd 0xcf410098, 0x002b00a0, 0x24002b22    ; 0922c: v_dual_add_nc_u32 v34, 24, v43 :: v_dual_add_nc_u32 v36, 32, v43
    dd 0xd6fa001e, 0x02002314    ; 09238: v_mad_nc_u64_u32 v[30:31], v20, s17, 0
    dd 0xd6fa0020, 0x02002315    ; 09240: v_mad_nc_u64_u32 v[32:33], v21, s17, 0
    dd 0xdbfc2200, 0x1400002a    ; 09248: ds_load_b128 v[20:23], v42 offset:8704
    dd 0xdbfc2a80, 0x1800002a    ; 09250: ds_load_b128 v[24:27], v42 offset:10880
    dd 0xd6fa0022, 0x02002322    ; 09258: v_mad_nc_u64_u32 v[34:35], v34, s17, 0
    dd 0xd652001c, 0x0409031c    ; 09260: v_lshl_add_u64 v[28:29], v[28:29], 1, v[2:3]
    dd 0xd6fa0024, 0x02002324    ; 09268: v_mad_nc_u64_u32 v[36:37], v36, s17, 0
    dd 0xcf4100a8, 0x002b00b0, 0x28002b27    ; 09270: v_dual_add_nc_u32 v39, 40, v43 :: v_dual_add_nc_u32 v40, 48, v43
    dd 0xd652001e, 0x0409031e    ; 0927c: v_lshl_add_u64 v[30:31], v[30:31], 1, v[2:3]
    dd 0xd6520020, 0x04090320    ; 09284: v_lshl_add_u64 v[32:33], v[32:33], 1, v[2:3]
    dd 0x4a5856ff, 0x00000058    ; 0928c: v_add_nc_u32_e32 v44, 0x58, v43
    dd 0x4a5a56ff, 0x00000060    ; 09294: v_add_nc_u32_e32 v45, 0x60, v43
    dd 0x4a5c56ff, 0x00000068    ; 0929c: v_add_nc_u32_e32 v46, 0x68, v43
    dd 0xbfc60005    ; 092a4: s_wait_dscnt 0x5
    dd 0xee07407c, 0x02000000, 0x0000001c    ; 092a8: global_store_b128 v[28:29], v[4:7], off
    dd 0xbfc60004    ; 092b4: s_wait_dscnt 0x4
    dd 0xee07407c, 0x04000000, 0x0000001e    ; 092b8: global_store_b128 v[30:31], v[8:11], off
    dd 0xbfc60003    ; 092c4: s_wait_dscnt 0x3
    dd 0xee07407c, 0x06000000, 0x00000020    ; 092c8: global_store_b128 v[32:33], v[12:15], off
    dd 0xbfc50002    ; 092d4: s_wait_xcnt 0x2
    dd 0xdbfc3300, 0x0400002a    ; 092d8: ds_load_b128 v[4:7], v42 offset:13056
    dd 0xbfc50001    ; 092e0: s_wait_xcnt 0x1
    dd 0xdbfc3b80, 0x0800002a    ; 092e4: ds_load_b128 v[8:11], v42 offset:15232
    dd 0xbfc50000    ; 092ec: s_wait_xcnt 0x0
    dd 0x4a4056b8    ; 092f0: v_add_nc_u32_e32 v32, 56, v43
    dd 0xd6fa000c, 0x02002327    ; 092f4: v_mad_nc_u64_u32 v[12:13], v39, s17, 0
    dd 0xd652000e, 0x04090322    ; 092fc: v_lshl_add_u64 v[14:15], v[34:35], 1, v[2:3]
    dd 0xd6fa001e, 0x02002328    ; 09304: v_mad_nc_u64_u32 v[30:31], v40, s17, 0
    dd 0x38444cc0    ; 0930c: v_or_b32_e32 v34, 64, v38
    dd 0xd652001c, 0x04090324    ; 09310: v_lshl_add_u64 v[28:29], v[36:37], 1, v[2:3]
    dd 0xd6fa0020, 0x02002320    ; 09318: v_mad_nc_u64_u32 v[32:33], v32, s17, 0
    dd 0xbfc60004    ; 09320: s_wait_dscnt 0x4
    dd 0xee07407c, 0x08000000, 0x0000000e    ; 09324: global_store_b128 v[14:15], v[16:19], off
    dd 0xbfc60003    ; 09330: s_wait_dscnt 0x3
    dd 0xee07407c, 0x0a000000, 0x0000001c    ; 09334: global_store_b128 v[28:29], v[20:23], off
    dd 0xbfc50001    ; 09340: s_wait_xcnt 0x1
    dd 0xd6fa000e, 0x02002322    ; 09344: v_mad_nc_u64_u32 v[14:15], v34, s17, 0
    dd 0xbfc50000    ; 0934c: s_wait_xcnt 0x0
    dd 0x4a2856ff, 0x00000048    ; 09350: v_add_nc_u32_e32 v20, 0x48, v43
    dd 0x4a2c56ff, 0x00000050    ; 09358: v_add_nc_u32_e32 v22, 0x50, v43
    dd 0xd652000c, 0x0409030c    ; 09360: v_lshl_add_u64 v[12:13], v[12:13], 1, v[2:3]
    dd 0xd6520010, 0x0409031e    ; 09368: v_lshl_add_u64 v[16:17], v[30:31], 1, v[2:3]
    dd 0xd6520012, 0x04090320    ; 09370: v_lshl_add_u64 v[18:19], v[32:33], 1, v[2:3]
    dd 0xd6fa0014, 0x02002314    ; 09378: v_mad_nc_u64_u32 v[20:21], v20, s17, 0
    dd 0xd6fa0016, 0x02002316    ; 09380: v_mad_nc_u64_u32 v[22:23], v22, s17, 0
    dd 0xbfc60002    ; 09388: s_wait_dscnt 0x2
    dd 0xee07407c, 0x0c000000, 0x0000000c    ; 0938c: global_store_b128 v[12:13], v[24:27], off
    dd 0xbfc60001    ; 09398: s_wait_dscnt 0x1
    dd 0xee07407c, 0x02000000, 0x00000010    ; 0939c: global_store_b128 v[16:17], v[4:7], off
    dd 0xbfc60000    ; 093a8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x00000012    ; 093ac: global_store_b128 v[18:19], v[8:11], off
    dd 0xd6520024, 0x0409030e    ; 093b8: v_lshl_add_u64 v[36:37], v[14:15], 1, v[2:3]
    dd 0xbfc50001    ; 093c0: s_wait_xcnt 0x1
    dd 0xdbfc4400, 0x0400002a    ; 093c4: ds_load_b128 v[4:7], v42 offset:17408
    dd 0xbfc50000    ; 093cc: s_wait_xcnt 0x0
    dd 0xdbfc4c80, 0x0800002a    ; 093d0: ds_load_b128 v[8:11], v42 offset:19584
    dd 0xdbfc5500, 0x0c00002a    ; 093d8: ds_load_b128 v[12:15], v42 offset:21760
    dd 0xdbfc5d80, 0x1000002a    ; 093e0: ds_load_b128 v[16:19], v42 offset:23936
    dd 0xdbfc7700, 0x1c00002a    ; 093e8: ds_load_b128 v[28:31], v42 offset:30464
    dd 0xdbfc7f80, 0x2000002a    ; 093f0: ds_load_b128 v[32:35], v42 offset:32640
    dd 0xd6520026, 0x04090314    ; 093f8: v_lshl_add_u64 v[38:39], v[20:21], 1, v[2:3]
    dd 0xd6520028, 0x04090316    ; 09400: v_lshl_add_u64 v[40:41], v[22:23], 1, v[2:3]
    dd 0xdbfc6600, 0x1400002a    ; 09408: ds_load_b128 v[20:23], v42 offset:26112
    dd 0xdbfc6e80, 0x1800002a    ; 09410: ds_load_b128 v[24:27], v42 offset:28288
    dd 0x4a6056ff, 0x00000070    ; 09418: v_add_nc_u32_e32 v48, 0x70, v43
    dd 0x4a6456ff, 0x00000078    ; 09420: v_add_nc_u32_e32 v50, 0x78, v43
    dd 0xd6fa002a, 0x0200232c    ; 09428: v_mad_nc_u64_u32 v[42:43], v44, s17, 0
    dd 0xd6fa002c, 0x0200232d    ; 09430: v_mad_nc_u64_u32 v[44:45], v45, s17, 0
    dd 0xd6fa002e, 0x0200232e    ; 09438: v_mad_nc_u64_u32 v[46:47], v46, s17, 0
    dd 0xd6fa0030, 0x02002330    ; 09440: v_mad_nc_u64_u32 v[48:49], v48, s17, 0
    dd 0xd6fa0032, 0x02002332    ; 09448: v_mad_nc_u64_u32 v[50:51], v50, s17, 0
    dd 0xbfc60007    ; 09450: s_wait_dscnt 0x7
    dd 0xee07407c, 0x02000000, 0x00000024    ; 09454: global_store_b128 v[36:37], v[4:7], off
    dd 0xbfc60006    ; 09460: s_wait_dscnt 0x6
    dd 0xee07407c, 0x04000000, 0x00000026    ; 09464: global_store_b128 v[38:39], v[8:11], off
    dd 0xbfc60005    ; 09470: s_wait_dscnt 0x5
    dd 0xee07407c, 0x06000000, 0x00000028    ; 09474: global_store_b128 v[40:41], v[12:15], off
    dd 0xbfc50002    ; 09480: s_wait_xcnt 0x2
    dd 0xd6520004, 0x0409032a    ; 09484: v_lshl_add_u64 v[4:5], v[42:43], 1, v[2:3]
    dd 0xd6520006, 0x0409032c    ; 0948c: v_lshl_add_u64 v[6:7], v[44:45], 1, v[2:3]
    dd 0xbfc50001    ; 09494: s_wait_xcnt 0x1
    dd 0xd6520008, 0x0409032e    ; 09498: v_lshl_add_u64 v[8:9], v[46:47], 1, v[2:3]
    dd 0xd652000a, 0x04090330    ; 094a0: v_lshl_add_u64 v[10:11], v[48:49], 1, v[2:3]
    dd 0xd6520002, 0x04090332    ; 094a8: v_lshl_add_u64 v[2:3], v[50:51], 1, v[2:3]
    dd 0xbfc60004    ; 094b0: s_wait_dscnt 0x4
    dd 0xee07407c, 0x08000000, 0x00000004    ; 094b4: global_store_b128 v[4:5], v[16:19], off
    dd 0xbfc60001    ; 094c0: s_wait_dscnt 0x1
    dd 0xee07407c, 0x0a000000, 0x00000006    ; 094c4: global_store_b128 v[6:7], v[20:23], off
    dd 0xbfc60000    ; 094d0: s_wait_dscnt 0x0
    dd 0xbf850002    ; 094d4: s_clause 0x2
    dd 0xee07407c, 0x0c000000, 0x00000008    ; 094d8: global_store_b128 v[8:9], v[24:27], off
    dd 0xee07407c, 0x0e000000, 0x0000000a    ; 094e4: global_store_b128 v[10:11], v[28:31], off
    dd 0xee07407c, 0x10000000, 0x00000002    ; 094f0: global_store_b128 v[2:3], v[32:35], off
    dd 0xbe800080    ; 094fc: s_mov_b32 s0, 0
    dd 0x8b007e00    ; 09500: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 09504: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 09508: s_cmp_lg_u32 s0, 1
    dd 0xbfa2fd27    ; 0950c: s_cbranch_scc1 64807
    dd 0xbfa00005    ; 09510: s_branch 5
    dd 0xbe8000c1    ; 09514: s_mov_b32 s0, -1
    dd 0x8b007e00    ; 09518: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 0951c: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 09520: s_cmp_lg_u32 s0, 1
    dd 0xbfa2fd21    ; 09524: s_cbranch_scc1 64801
    dd 0xbfc60000    ; 09528: s_wait_dscnt 0x0
    dd 0x1605e6ff, 0x00000210    ; 0952c: v_mul_u32_u24_e32 v2, 0x210, v243
    dd 0xcf448085, 0x00010080, 0xf3000001    ; 09534: v_dual_lshlrev_b32 v1, 5, v1 :: v_dual_mov_b32 v243, 0
    dd 0xb8210210    ; 09540: s_mulk_i32 s33, 0x210
    dd 0x8482822e    ; 09544: s_lshl_b64 s[2:3], s[46:47], 2
    dd 0x87802105    ; 09548: s_lshl2_add_u32 s0, s5, s33
    dd 0x8b6a047e    ; 0954c: s_and_b32 vcc_lo, exec_lo, s4
    dd 0xd6550001, 0x04060400    ; 09550: v_add3_u32 v1, s0, v2, v1
    dd 0xaa80322c    ; 09558: s_mul_u64 s[0:1], s[44:45], s[50:51]
    dd 0x32040085    ; 0955c: v_lshrrev_b32_e32 v2, 5, v0
    dd 0xdb7c0000, 0x0000ca01    ; 09560: ds_store_b128 v1, v[202:205]
    dd 0xdb7c0010, 0x0000ce01    ; 09568: ds_store_b128 v1, v[206:209] offset:16
    dd 0xdb7c0040, 0x0000ea01    ; 09570: ds_store_b128 v1, v[234:237] offset:64
    dd 0xdb7c0050, 0x0000ee01    ; 09578: ds_store_b128 v1, v[238:241] offset:80
    dd 0xdb7c0080, 0x0000e201    ; 09580: ds_store_b128 v1, v[226:229] offset:128
    dd 0xdb7c0090, 0x0000e601    ; 09588: ds_store_b128 v1, v[230:233] offset:144
    dd 0xdb7c00c0, 0x0000da01    ; 09590: ds_store_b128 v1, v[218:221] offset:192
    dd 0xdb7c00d0, 0x0000de01    ; 09598: ds_store_b128 v1, v[222:225] offset:208
    dd 0xdb7c2100, 0x0000d201    ; 095a0: ds_store_b128 v1, v[210:213] offset:8448
    dd 0xdb7c2110, 0x0000d601    ; 095a8: ds_store_b128 v1, v[214:217] offset:8464
    dd 0xdb7c2140, 0x0000c201    ; 095b0: ds_store_b128 v1, v[194:197] offset:8512
    dd 0xdb7c2150, 0x0000c601    ; 095b8: ds_store_b128 v1, v[198:201] offset:8528
    dd 0xdb7c2180, 0x0000ba01    ; 095c0: ds_store_b128 v1, v[186:189] offset:8576
    dd 0xdb7c2190, 0x0000be01    ; 095c8: ds_store_b128 v1, v[190:193] offset:8592
    dd 0xdb7c21c0, 0x0000b201    ; 095d0: ds_store_b128 v1, v[178:181] offset:8640
    dd 0xdb7c21d0, 0x0000b601    ; 095d8: ds_store_b128 v1, v[182:185] offset:8656
    dd 0xdb7c4200, 0x0000aa01    ; 095e0: ds_store_b128 v1, v[170:173] offset:16896
    dd 0xdb7c4210, 0x0000ae01    ; 095e8: ds_store_b128 v1, v[174:177] offset:16912
    dd 0xdb7c4240, 0x0000a201    ; 095f0: ds_store_b128 v1, v[162:165] offset:16960
    dd 0xdb7c4250, 0x0000a601    ; 095f8: ds_store_b128 v1, v[166:169] offset:16976
    dd 0xdb7c4280, 0x00009a01    ; 09600: ds_store_b128 v1, v[154:157] offset:17024
    dd 0xdb7c4290, 0x00009e01    ; 09608: ds_store_b128 v1, v[158:161] offset:17040
    dd 0xdb7c42c0, 0x00009201    ; 09610: ds_store_b128 v1, v[146:149] offset:17088
    dd 0xdb7c42d0, 0x00009601    ; 09618: ds_store_b128 v1, v[150:153] offset:17104
    dd 0xdb7c6300, 0x00008a01    ; 09620: ds_store_b128 v1, v[138:141] offset:25344
    dd 0xdb7c6310, 0x00008e01    ; 09628: ds_store_b128 v1, v[142:145] offset:25360
    dd 0xdb7c6340, 0x00008201    ; 09630: ds_store_b128 v1, v[130:133] offset:25408
    dd 0xdb7c6350, 0x00008601    ; 09638: ds_store_b128 v1, v[134:137] offset:25424
    dd 0xdb7c6380, 0x00007a01    ; 09640: ds_store_b128 v1, v[122:125] offset:25472
    dd 0xdb7c6390, 0x00007e01    ; 09648: ds_store_b128 v1, v[126:129] offset:25488
    dd 0xdb7c63c0, 0x00007201    ; 09650: ds_store_b128 v1, v[114:117] offset:25536
    dd 0xdb7c63d0, 0x00007601    ; 09658: ds_store_b128 v1, v[118:121] offset:25552
    dd 0xbfc90000    ; 09660: s_wait_storecnt_dscnt 0x0
    dd 0xbe804ec1    ; 09664: s_barrier_signal -1
    dd 0x84808200    ; 09668: s_lshl_b64 s[0:1], s[0:1], 2
    dd 0xa980000c    ; 0966c: s_add_nc_u64 s[0:1], s[12:13], s[0:1]
    dd 0xa9800200    ; 09670: s_add_nc_u64 s[0:1], s[0:1], s[2:3]
    dd 0x5001e400    ; 09674: v_add_nc_u64_e32 v[0:1], s[0:1], v[242:243]
    dd 0xbe8000c1    ; 09678: s_mov_b32 s0, -1
    dd 0xbf94ffff    ; 0967c: s_barrier_wait 0xffff
    dd 0xbfa3028f    ; 09680: s_cbranch_vccz 655
    dd 0xbe80007e    ; 09684: s_mov_b32 s0, exec_lo
    dd 0x7d980412    ; 09688: v_cmpx_gt_u32_e32 s18, v2
    dd 0xbfa5000e    ; 0968c: s_cbranch_execz 14
    dd 0xd60b0003, 0x07c9ff02, 0x00000210    ; 09690: v_mad_u32_u24 v3, v2, 0x210, v242
    dd 0xdbfc0000, 0x04000003    ; 0969c: ds_load_b128 v[4:7], v3
    dd 0x38060422    ; 096a4: v_or_b32_e32 v3, s34, v2
    dd 0xd6fa0008, 0x02002303    ; 096a8: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 096b0: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 096b8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 096bc: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 096c8: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 096cc: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060484    ; 096d0: v_or_b32_e32 v3, 4, v2
    dd 0xbe80007e    ; 096d4: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 096d8: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 096dc: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 096e0: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x38060622    ; 096ec: v_or_b32_e32 v3, s34, v3
    dd 0xdbfc0840, 0x04000004    ; 096f0: ds_load_b128 v[4:7], v4 offset:2112
    dd 0xd6fa0008, 0x02002303    ; 096f8: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 09700: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 09708: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 0970c: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 09718: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 0971c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060488    ; 09720: v_or_b32_e32 v3, 8, v2
    dd 0xbe80007e    ; 09724: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 09728: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 0972c: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 09730: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x38060622    ; 0973c: v_or_b32_e32 v3, s34, v3
    dd 0xdbfc1080, 0x04000004    ; 09740: ds_load_b128 v[4:7], v4 offset:4224
    dd 0xd6fa0008, 0x02002303    ; 09748: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 09750: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 09758: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 0975c: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 09768: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 0976c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x3806048c    ; 09770: v_or_b32_e32 v3, 12, v2
    dd 0xbe80007e    ; 09774: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 09778: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 0977c: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 09780: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x38060622    ; 0978c: v_or_b32_e32 v3, s34, v3
    dd 0xdbfc18c0, 0x04000004    ; 09790: ds_load_b128 v[4:7], v4 offset:6336
    dd 0xd6fa0008, 0x02002303    ; 09798: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 097a0: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 097a8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 097ac: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 097b8: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 097bc: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060490    ; 097c0: v_or_b32_e32 v3, 16, v2
    dd 0xbe80007e    ; 097c4: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 097c8: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 097cc: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 097d0: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x38060622    ; 097dc: v_or_b32_e32 v3, s34, v3
    dd 0xdbfc2100, 0x04000004    ; 097e0: ds_load_b128 v[4:7], v4 offset:8448
    dd 0xd6fa0008, 0x02002303    ; 097e8: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 097f0: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 097f8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 097fc: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 09808: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 0980c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060494    ; 09810: v_or_b32_e32 v3, 20, v2
    dd 0xbe80007e    ; 09814: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 09818: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 0981c: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 09820: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x38060622    ; 0982c: v_or_b32_e32 v3, s34, v3
    dd 0xdbfc2940, 0x04000004    ; 09830: ds_load_b128 v[4:7], v4 offset:10560
    dd 0xd6fa0008, 0x02002303    ; 09838: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 09840: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 09848: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 0984c: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 09858: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 0985c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060498    ; 09860: v_or_b32_e32 v3, 24, v2
    dd 0xbe80007e    ; 09864: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 09868: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 0986c: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 09870: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x38060622    ; 0987c: v_or_b32_e32 v3, s34, v3
    dd 0xdbfc3180, 0x04000004    ; 09880: ds_load_b128 v[4:7], v4 offset:12672
    dd 0xd6fa0008, 0x02002303    ; 09888: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 09890: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 09898: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 0989c: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 098a8: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 098ac: s_or_b32 exec_lo, exec_lo, s0
    dd 0x3806049c    ; 098b0: v_or_b32_e32 v3, 28, v2
    dd 0xbe80007e    ; 098b4: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 098b8: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 098bc: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 098c0: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x38060622    ; 098cc: v_or_b32_e32 v3, s34, v3
    dd 0xdbfc39c0, 0x04000004    ; 098d0: ds_load_b128 v[4:7], v4 offset:14784
    dd 0xd6fa0008, 0x02002303    ; 098d8: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 098e0: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 098e8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 098ec: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 098f8: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 098fc: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604a0    ; 09900: v_or_b32_e32 v3, 32, v2
    dd 0xbe80007e    ; 09904: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 09908: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 0990c: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 09910: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x38060622    ; 0991c: v_or_b32_e32 v3, s34, v3
    dd 0xdbfc4200, 0x04000004    ; 09920: ds_load_b128 v[4:7], v4 offset:16896
    dd 0xd6fa0008, 0x02002303    ; 09928: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 09930: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 09938: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 0993c: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 09948: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 0994c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604a4    ; 09950: v_or_b32_e32 v3, 36, v2
    dd 0xbe80007e    ; 09954: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 09958: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 0995c: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 09960: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x38060622    ; 0996c: v_or_b32_e32 v3, s34, v3
    dd 0xdbfc4a40, 0x04000004    ; 09970: ds_load_b128 v[4:7], v4 offset:19008
    dd 0xd6fa0008, 0x02002303    ; 09978: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 09980: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 09988: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 0998c: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 09998: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 0999c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604a8    ; 099a0: v_or_b32_e32 v3, 40, v2
    dd 0xbe80007e    ; 099a4: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 099a8: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 099ac: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 099b0: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x38060622    ; 099bc: v_or_b32_e32 v3, s34, v3
    dd 0xdbfc5280, 0x04000004    ; 099c0: ds_load_b128 v[4:7], v4 offset:21120
    dd 0xd6fa0008, 0x02002303    ; 099c8: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 099d0: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 099d8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 099dc: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 099e8: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 099ec: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604ac    ; 099f0: v_or_b32_e32 v3, 44, v2
    dd 0xbe80007e    ; 099f4: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 099f8: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 099fc: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 09a00: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x38060622    ; 09a0c: v_or_b32_e32 v3, s34, v3
    dd 0xdbfc5ac0, 0x04000004    ; 09a10: ds_load_b128 v[4:7], v4 offset:23232
    dd 0xd6fa0008, 0x02002303    ; 09a18: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 09a20: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 09a28: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 09a2c: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 09a38: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09a3c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604b0    ; 09a40: v_or_b32_e32 v3, 48, v2
    dd 0xbe80007e    ; 09a44: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 09a48: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 09a4c: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 09a50: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x38060622    ; 09a5c: v_or_b32_e32 v3, s34, v3
    dd 0xdbfc6300, 0x04000004    ; 09a60: ds_load_b128 v[4:7], v4 offset:25344
    dd 0xd6fa0008, 0x02002303    ; 09a68: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 09a70: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 09a78: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 09a7c: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 09a88: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09a8c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604b4    ; 09a90: v_or_b32_e32 v3, 52, v2
    dd 0xbe80007e    ; 09a94: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 09a98: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 09a9c: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 09aa0: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x38060622    ; 09aac: v_or_b32_e32 v3, s34, v3
    dd 0xdbfc6b40, 0x04000004    ; 09ab0: ds_load_b128 v[4:7], v4 offset:27456
    dd 0xd6fa0008, 0x02002303    ; 09ab8: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 09ac0: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 09ac8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 09acc: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 09ad8: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09adc: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604b8    ; 09ae0: v_or_b32_e32 v3, 56, v2
    dd 0xbe80007e    ; 09ae4: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 09ae8: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 09aec: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 09af0: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x38060622    ; 09afc: v_or_b32_e32 v3, s34, v3
    dd 0xdbfc7380, 0x04000004    ; 09b00: ds_load_b128 v[4:7], v4 offset:29568
    dd 0xd6fa0008, 0x02002303    ; 09b08: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 09b10: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 09b18: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 09b1c: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 09b28: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09b2c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604bc    ; 09b30: v_or_b32_e32 v3, 60, v2
    dd 0xbe80007e    ; 09b34: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 09b38: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 09b3c: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 09b40: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x38060622    ; 09b4c: v_or_b32_e32 v3, s34, v3
    dd 0xdbfc7bc0, 0x04000004    ; 09b50: ds_load_b128 v[4:7], v4 offset:31680
    dd 0xd6fa0008, 0x02002303    ; 09b58: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 09b60: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 09b68: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 09b6c: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 09b78: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09b7c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604c0    ; 09b80: v_or_b32_e32 v3, 64, v2
    dd 0xbe80007e    ; 09b84: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 09b88: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 09b8c: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 09b90: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x38060622    ; 09b9c: v_or_b32_e32 v3, s34, v3
    dd 0xdbfc8400, 0x04000004    ; 09ba0: ds_load_b128 v[4:7], v4 offset:33792
    dd 0xd6fa0008, 0x02002303    ; 09ba8: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 09bb0: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 09bb8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 09bbc: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 09bc8: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09bcc: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604ff, 0x00000044    ; 09bd0: v_or_b32_e32 v3, 0x44, v2
    dd 0xbe80007e    ; 09bd8: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 09bdc: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 09be0: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 09be4: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x38060622    ; 09bf0: v_or_b32_e32 v3, s34, v3
    dd 0xdbfc8c40, 0x04000004    ; 09bf4: ds_load_b128 v[4:7], v4 offset:35904
    dd 0xd6fa0008, 0x02002303    ; 09bfc: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 09c04: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 09c0c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 09c10: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 09c1c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09c20: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604ff, 0x00000048    ; 09c24: v_or_b32_e32 v3, 0x48, v2
    dd 0xbe80007e    ; 09c2c: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 09c30: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 09c34: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 09c38: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x38060622    ; 09c44: v_or_b32_e32 v3, s34, v3
    dd 0xdbfc9480, 0x04000004    ; 09c48: ds_load_b128 v[4:7], v4 offset:38016
    dd 0xd6fa0008, 0x02002303    ; 09c50: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 09c58: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 09c60: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 09c64: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 09c70: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09c74: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604ff, 0x0000004c    ; 09c78: v_or_b32_e32 v3, 0x4c, v2
    dd 0xbe80007e    ; 09c80: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 09c84: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 09c88: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 09c8c: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x38060622    ; 09c98: v_or_b32_e32 v3, s34, v3
    dd 0xdbfc9cc0, 0x04000004    ; 09c9c: ds_load_b128 v[4:7], v4 offset:40128
    dd 0xd6fa0008, 0x02002303    ; 09ca4: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 09cac: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 09cb4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 09cb8: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 09cc4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09cc8: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604ff, 0x00000050    ; 09ccc: v_or_b32_e32 v3, 0x50, v2
    dd 0xbe80007e    ; 09cd4: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 09cd8: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 09cdc: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 09ce0: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x38060622    ; 09cec: v_or_b32_e32 v3, s34, v3
    dd 0xdbfca500, 0x04000004    ; 09cf0: ds_load_b128 v[4:7], v4 offset:42240
    dd 0xd6fa0008, 0x02002303    ; 09cf8: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 09d00: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 09d08: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 09d0c: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 09d18: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09d1c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604ff, 0x00000054    ; 09d20: v_or_b32_e32 v3, 0x54, v2
    dd 0xbe80007e    ; 09d28: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 09d2c: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 09d30: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 09d34: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x38060622    ; 09d40: v_or_b32_e32 v3, s34, v3
    dd 0xdbfcad40, 0x04000004    ; 09d44: ds_load_b128 v[4:7], v4 offset:44352
    dd 0xd6fa0008, 0x02002303    ; 09d4c: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 09d54: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 09d5c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 09d60: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 09d6c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09d70: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604ff, 0x00000058    ; 09d74: v_or_b32_e32 v3, 0x58, v2
    dd 0xbe80007e    ; 09d7c: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 09d80: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 09d84: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 09d88: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x38060622    ; 09d94: v_or_b32_e32 v3, s34, v3
    dd 0xdbfcb580, 0x04000004    ; 09d98: ds_load_b128 v[4:7], v4 offset:46464
    dd 0xd6fa0008, 0x02002303    ; 09da0: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 09da8: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 09db0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 09db4: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 09dc0: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09dc4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604ff, 0x0000005c    ; 09dc8: v_or_b32_e32 v3, 0x5c, v2
    dd 0xbe80007e    ; 09dd0: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 09dd4: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 09dd8: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 09ddc: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x38060622    ; 09de8: v_or_b32_e32 v3, s34, v3
    dd 0xdbfcbdc0, 0x04000004    ; 09dec: ds_load_b128 v[4:7], v4 offset:48576
    dd 0xd6fa0008, 0x02002303    ; 09df4: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 09dfc: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 09e04: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 09e08: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 09e14: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09e18: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604ff, 0x00000060    ; 09e1c: v_or_b32_e32 v3, 0x60, v2
    dd 0xbe80007e    ; 09e24: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 09e28: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 09e2c: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 09e30: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x38060622    ; 09e3c: v_or_b32_e32 v3, s34, v3
    dd 0xdbfcc600, 0x04000004    ; 09e40: ds_load_b128 v[4:7], v4 offset:50688
    dd 0xd6fa0008, 0x02002303    ; 09e48: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 09e50: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 09e58: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 09e5c: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 09e68: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09e6c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604ff, 0x00000064    ; 09e70: v_or_b32_e32 v3, 0x64, v2
    dd 0xbe80007e    ; 09e78: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 09e7c: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 09e80: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 09e84: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x4a060622    ; 09e90: v_add_nc_u32_e32 v3, s34, v3
    dd 0xdbfcce40, 0x04000004    ; 09e94: ds_load_b128 v[4:7], v4 offset:52800
    dd 0xd6fa0008, 0x02002303    ; 09e9c: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 09ea4: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 09eac: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 09eb0: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 09ebc: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09ec0: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604ff, 0x00000068    ; 09ec4: v_or_b32_e32 v3, 0x68, v2
    dd 0xbe80007e    ; 09ecc: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 09ed0: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 09ed4: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 09ed8: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x4a060622    ; 09ee4: v_add_nc_u32_e32 v3, s34, v3
    dd 0xdbfcd680, 0x04000004    ; 09ee8: ds_load_b128 v[4:7], v4 offset:54912
    dd 0xd6fa0008, 0x02002303    ; 09ef0: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 09ef8: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 09f00: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 09f04: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 09f10: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09f14: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604ff, 0x0000006c    ; 09f18: v_or_b32_e32 v3, 0x6c, v2
    dd 0xbe80007e    ; 09f20: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 09f24: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 09f28: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 09f2c: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x4a060622    ; 09f38: v_add_nc_u32_e32 v3, s34, v3
    dd 0xdbfcdec0, 0x04000004    ; 09f3c: ds_load_b128 v[4:7], v4 offset:57024
    dd 0xd6fa0008, 0x02002303    ; 09f44: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 09f4c: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 09f54: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 09f58: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 09f64: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09f68: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604ff, 0x00000070    ; 09f6c: v_or_b32_e32 v3, 0x70, v2
    dd 0xbe80007e    ; 09f74: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 09f78: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 09f7c: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 09f80: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x4a060622    ; 09f8c: v_add_nc_u32_e32 v3, s34, v3
    dd 0xdbfce700, 0x04000004    ; 09f90: ds_load_b128 v[4:7], v4 offset:59136
    dd 0xd6fa0008, 0x02002303    ; 09f98: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 09fa0: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 09fa8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 09fac: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 09fb8: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09fbc: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604ff, 0x00000074    ; 09fc0: v_or_b32_e32 v3, 0x74, v2
    dd 0xbe80007e    ; 09fc8: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 09fcc: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 09fd0: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 09fd4: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x4a060622    ; 09fe0: v_add_nc_u32_e32 v3, s34, v3
    dd 0xdbfcef40, 0x04000004    ; 09fe4: ds_load_b128 v[4:7], v4 offset:61248
    dd 0xd6fa0008, 0x02002303    ; 09fec: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 09ff4: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 09ffc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 0a000: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 0a00c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 0a010: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604ff, 0x00000078    ; 0a014: v_or_b32_e32 v3, 0x78, v2
    dd 0xbe80007e    ; 0a01c: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 0a020: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 0a024: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 0a028: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x4a060622    ; 0a034: v_add_nc_u32_e32 v3, s34, v3
    dd 0xdbfcf780, 0x04000004    ; 0a038: ds_load_b128 v[4:7], v4 offset:63360
    dd 0xd6fa0008, 0x02002303    ; 0a040: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 0a048: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 0a050: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 0a054: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 0a060: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 0a064: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604ff, 0x0000007c    ; 0a068: v_or_b32_e32 v3, 0x7c, v2
    dd 0xbe80007e    ; 0a070: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 0a074: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 0a078: s_cbranch_execz 14
    dd 0xd60b0004, 0x07c9ff02, 0x00000210    ; 0a07c: v_mad_u32_u24 v4, v2, 0x210, v242
    dd 0x4a060622    ; 0a088: v_add_nc_u32_e32 v3, s34, v3
    dd 0xdbfcffc0, 0x04000004    ; 0a08c: ds_load_b128 v[4:7], v4 offset:65472
    dd 0xd6fa0008, 0x02002303    ; 0a094: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 0a09c: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 0a0a4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 0a0a8: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 0a0b4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 0a0b8: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbe800080    ; 0a0bc: s_mov_b32 s0, 0
    dd 0x8b6a007e    ; 0a0c0: s_and_b32 vcc_lo, exec_lo, s0
    dd 0xbfa3fa39    ; 0a0c4: s_cbranch_vccz 64057
    dd 0xd60b002b, 0x07c9ff02, 0x00000210    ; 0a0c8: v_mad_u32_u24 v43, v2, 0x210, v242
    dd 0xcf412022, 0x00020022, 0x2a54022c    ; 0a0d4: v_dual_add_nc_u32 v44, s34, v2 :: v_dual_bitop2_b32 v42, s34, v2 bitop3:0x54
    dd 0xdbfc0000, 0x0200002b    ; 0a0e0: ds_load_b128 v[2:5], v43
    dd 0xdbfc0840, 0x0600002b    ; 0a0e8: ds_load_b128 v[6:9], v43 offset:2112
    dd 0xd6fa001a, 0x0200232a    ; 0a0f0: v_mad_nc_u64_u32 v[26:27], v42, s17, 0
    dd 0xcf410084, 0x002c0088, 0x17002c16    ; 0a0f8: v_dual_add_nc_u32 v22, 4, v44 :: v_dual_add_nc_u32 v23, 8, v44
    dd 0xdbfc1080, 0x0a00002b    ; 0a104: ds_load_b128 v[10:13], v43 offset:4224
    dd 0xdbfc18c0, 0x0e00002b    ; 0a10c: ds_load_b128 v[14:17], v43 offset:6336
    dd 0xdbfc2100, 0x1200002b    ; 0a114: ds_load_b128 v[18:21], v43 offset:8448
    dd 0xcf41008c, 0x002c0090, 0x22002c18    ; 0a11c: v_dual_add_nc_u32 v24, 12, v44 :: v_dual_add_nc_u32 v34, 16, v44
    dd 0xd6fa001c, 0x02002316    ; 0a128: v_mad_nc_u64_u32 v[28:29], v22, s17, 0
    dd 0xd6fa001e, 0x02002317    ; 0a130: v_mad_nc_u64_u32 v[30:31], v23, s17, 0
    dd 0xd652001a, 0x0401051a    ; 0a138: v_lshl_add_u64 v[26:27], v[26:27], 2, v[0:1]
    dd 0xd6fa0020, 0x02002318    ; 0a140: v_mad_nc_u64_u32 v[32:33], v24, s17, 0
    dd 0xd6fa0022, 0x02002322    ; 0a148: v_mad_nc_u64_u32 v[34:35], v34, s17, 0
    dd 0xdbfc2940, 0x1600002b    ; 0a150: ds_load_b128 v[22:25], v43 offset:10560
    dd 0xcf410094, 0x002c0098, 0x26002c24    ; 0a158: v_dual_add_nc_u32 v36, 20, v44 :: v_dual_add_nc_u32 v38, 24, v44
    dd 0xd652001c, 0x0401051c    ; 0a164: v_lshl_add_u64 v[28:29], v[28:29], 2, v[0:1]
    dd 0xd652001e, 0x0401051e    ; 0a16c: v_lshl_add_u64 v[30:31], v[30:31], 2, v[0:1]
    dd 0x4a5058ff, 0x00000044    ; 0a174: v_add_nc_u32_e32 v40, 0x44, v44
    dd 0xbfc60005    ; 0a17c: s_wait_dscnt 0x5
    dd 0xee07407c, 0x01000000, 0x0000001a    ; 0a180: global_store_b128 v[26:27], v[2:5], off
    dd 0xbfc50000    ; 0a18c: s_wait_xcnt 0x0
    dd 0xdbfc3180, 0x0200002b    ; 0a190: ds_load_b128 v[2:5], v43 offset:12672
    dd 0xd6520020, 0x04010520    ; 0a198: v_lshl_add_u64 v[32:33], v[32:33], 2, v[0:1]
    dd 0xd6520022, 0x04010522    ; 0a1a0: v_lshl_add_u64 v[34:35], v[34:35], 2, v[0:1]
    dd 0xd6fa0024, 0x02002324    ; 0a1a8: v_mad_nc_u64_u32 v[36:37], v36, s17, 0
    dd 0xbfc60005    ; 0a1b0: s_wait_dscnt 0x5
    dd 0xee07407c, 0x03000000, 0x0000001c    ; 0a1b4: global_store_b128 v[28:29], v[6:9], off
    dd 0xbfc50000    ; 0a1c0: s_wait_xcnt 0x0
    dd 0xdbfc39c0, 0x0600002b    ; 0a1c4: ds_load_b128 v[6:9], v43 offset:14784
    dd 0xd6fa001a, 0x02002326    ; 0a1cc: v_mad_nc_u64_u32 v[26:27], v38, s17, 0
    dd 0xbfc60005    ; 0a1d4: s_wait_dscnt 0x5
    dd 0xee07407c, 0x05000000, 0x0000001e    ; 0a1d8: global_store_b128 v[30:31], v[10:13], off
    dd 0xbfc60004    ; 0a1e4: s_wait_dscnt 0x4
    dd 0xee07407c, 0x07000000, 0x00000020    ; 0a1e8: global_store_b128 v[32:33], v[14:17], off
    dd 0xbfc60003    ; 0a1f4: s_wait_dscnt 0x3
    dd 0xee07407c, 0x09000000, 0x00000022    ; 0a1f8: global_store_b128 v[34:35], v[18:21], off
    dd 0xbfc50001    ; 0a204: s_wait_xcnt 0x1
    dd 0xcf41209c, 0x002c00a0, 0x20542a1e    ; 0a208: v_dual_add_nc_u32 v30, 28, v44 :: v_dual_bitop2_b32 v32, 32, v42 bitop3:0x54
    dd 0xdbfc4200, 0x0a00002b    ; 0a214: ds_load_b128 v[10:13], v43 offset:16896
    dd 0xdbfc4a40, 0x0e00002b    ; 0a21c: ds_load_b128 v[14:17], v43 offset:19008
    dd 0xbfc50000    ; 0a224: s_wait_xcnt 0x0
    dd 0xdbfc5280, 0x1200002b    ; 0a228: ds_load_b128 v[18:21], v43 offset:21120
    dd 0xd652001c, 0x04010524    ; 0a230: v_lshl_add_u64 v[28:29], v[36:37], 2, v[0:1]
    dd 0xcf4100a4, 0x002c00a8, 0x23002c22    ; 0a238: v_dual_add_nc_u32 v34, 36, v44 :: v_dual_add_nc_u32 v35, 40, v44
    dd 0xd6fa001e, 0x0200231e    ; 0a244: v_mad_nc_u64_u32 v[30:31], v30, s17, 0
    dd 0xd652001a, 0x0401051a    ; 0a24c: v_lshl_add_u64 v[26:27], v[26:27], 2, v[0:1]
    dd 0xd6fa0020, 0x02002320    ; 0a254: v_mad_nc_u64_u32 v[32:33], v32, s17, 0
    dd 0xbfc60005    ; 0a25c: s_wait_dscnt 0x5
    dd 0xee07407c, 0x0b000000, 0x0000001c    ; 0a260: global_store_b128 v[28:29], v[22:25], off
    dd 0xbfc50000    ; 0a26c: s_wait_xcnt 0x0
    dd 0xd6fa0016, 0x02002322    ; 0a270: v_mad_nc_u64_u32 v[22:23], v34, s17, 0
    dd 0xd6fa0018, 0x02002323    ; 0a278: v_mad_nc_u64_u32 v[24:25], v35, s17, 0
    dd 0xbfc60004    ; 0a280: s_wait_dscnt 0x4
    dd 0xee07407c, 0x01000000, 0x0000001a    ; 0a284: global_store_b128 v[26:27], v[2:5], off
    dd 0xbfc50000    ; 0a290: s_wait_xcnt 0x0
    dd 0xdbfc5ac0, 0x0200002b    ; 0a294: ds_load_b128 v[2:5], v43 offset:23232
    dd 0xd652001a, 0x0401051e    ; 0a29c: v_lshl_add_u64 v[26:27], v[30:31], 2, v[0:1]
    dd 0x4a4458ac    ; 0a2a4: v_add_nc_u32_e32 v34, 44, v44
    dd 0xd652001c, 0x04010520    ; 0a2a8: v_lshl_add_u64 v[28:29], v[32:33], 2, v[0:1]
    dd 0xd6fa0028, 0x02002328    ; 0a2b0: v_mad_nc_u64_u32 v[40:41], v40, s17, 0
    dd 0xd6520016, 0x04010516    ; 0a2b8: v_lshl_add_u64 v[22:23], v[22:23], 2, v[0:1]
    dd 0xbfc60004    ; 0a2c0: s_wait_dscnt 0x4
    dd 0xee07407c, 0x03000000, 0x0000001a    ; 0a2c4: global_store_b128 v[26:27], v[6:9], off
    dd 0xbfc50000    ; 0a2d0: s_wait_xcnt 0x0
    dd 0x4a0c58b0    ; 0a2d4: v_add_nc_u32_e32 v6, 48, v44
    dd 0xd6520018, 0x04010518    ; 0a2d8: v_lshl_add_u64 v[24:25], v[24:25], 2, v[0:1]
    dd 0xd6fa001e, 0x02002322    ; 0a2e0: v_mad_nc_u64_u32 v[30:31], v34, s17, 0
    dd 0xbfc60003    ; 0a2e8: s_wait_dscnt 0x3
    dd 0xee07407c, 0x05000000, 0x0000001c    ; 0a2ec: global_store_b128 v[28:29], v[10:13], off
    dd 0xbfc60002    ; 0a2f8: s_wait_dscnt 0x2
    dd 0xee07407c, 0x07000000, 0x00000016    ; 0a2fc: global_store_b128 v[22:23], v[14:17], off
    dd 0xbfc60001    ; 0a308: s_wait_dscnt 0x1
    dd 0xee07407c, 0x09000000, 0x00000018    ; 0a30c: global_store_b128 v[24:25], v[18:21], off
    dd 0xbfc50000    ; 0a318: s_wait_xcnt 0x0
    dd 0xd6fa0018, 0x02002306    ; 0a31c: v_mad_nc_u64_u32 v[24:25], v6, s17, 0
    dd 0xdbfc6300, 0x0600002b    ; 0a324: ds_load_b128 v[6:9], v43 offset:25344
    dd 0xdbfc6b40, 0x0a00002b    ; 0a32c: ds_load_b128 v[10:13], v43 offset:27456
    dd 0xcf4100b4, 0x002c00b8, 0x1c002c1a    ; 0a334: v_dual_add_nc_u32 v26, 52, v44 :: v_dual_add_nc_u32 v28, 56, v44
    dd 0xdbfc7380, 0x0e00002b    ; 0a340: ds_load_b128 v[14:17], v43 offset:29568
    dd 0xdbfc7bc0, 0x1200002b    ; 0a348: ds_load_b128 v[18:21], v43 offset:31680
    dd 0xd6520016, 0x0401051e    ; 0a350: v_lshl_add_u64 v[22:23], v[30:31], 2, v[0:1]
    dd 0xcf4120bc, 0x002c00c0, 0x26542a1e    ; 0a358: v_dual_add_nc_u32 v30, 60, v44 :: v_dual_bitop2_b32 v38, 64, v42 bitop3:0x54
    dd 0xd6fa001a, 0x0200231a    ; 0a364: v_mad_nc_u64_u32 v[26:27], v26, s17, 0
    dd 0xd6fa001c, 0x0200231c    ; 0a36c: v_mad_nc_u64_u32 v[28:29], v28, s17, 0
    dd 0xbfc60004    ; 0a374: s_wait_dscnt 0x4
    dd 0xee07407c, 0x01000000, 0x00000016    ; 0a378: global_store_b128 v[22:23], v[2:5], off
    dd 0xd6520020, 0x04010518    ; 0a384: v_lshl_add_u64 v[32:33], v[24:25], 2, v[0:1]
    dd 0xbfc50000    ; 0a38c: s_wait_xcnt 0x0
    dd 0xdbfc8400, 0x0200002b    ; 0a390: ds_load_b128 v[2:5], v43 offset:33792
    dd 0xdbfc8c40, 0x1600002b    ; 0a398: ds_load_b128 v[22:25], v43 offset:35904
    dd 0xd6fa001e, 0x0200231e    ; 0a3a0: v_mad_nc_u64_u32 v[30:31], v30, s17, 0
    dd 0xd6fa0026, 0x02002326    ; 0a3a8: v_mad_nc_u64_u32 v[38:39], v38, s17, 0
    dd 0x4a5a58ff, 0x00000074    ; 0a3b0: v_add_nc_u32_e32 v45, 0x74, v44
    dd 0xd6520022, 0x0401051a    ; 0a3b8: v_lshl_add_u64 v[34:35], v[26:27], 2, v[0:1]
    dd 0xd6520024, 0x0401051c    ; 0a3c0: v_lshl_add_u64 v[36:37], v[28:29], 2, v[0:1]
    dd 0xdbfc9480, 0x1a00002b    ; 0a3c8: ds_load_b128 v[26:29], v43 offset:38016
    dd 0x4a5c58ff, 0x00000078    ; 0a3d0: v_add_nc_u32_e32 v46, 0x78, v44
    dd 0xbfc60006    ; 0a3d8: s_wait_dscnt 0x6
    dd 0xee07407c, 0x03000000, 0x00000020    ; 0a3dc: global_store_b128 v[32:33], v[6:9], off
    dd 0xbfc50000    ; 0a3e8: s_wait_xcnt 0x0
    dd 0x4a0c58ff, 0x00000048    ; 0a3ec: v_add_nc_u32_e32 v6, 0x48, v44
    dd 0xd652001e, 0x0401051e    ; 0a3f4: v_lshl_add_u64 v[30:31], v[30:31], 2, v[0:1]
    dd 0xbfc60005    ; 0a3fc: s_wait_dscnt 0x5
    dd 0xee07407c, 0x05000000, 0x00000022    ; 0a400: global_store_b128 v[34:35], v[10:13], off
    dd 0xbfc60004    ; 0a40c: s_wait_dscnt 0x4
    dd 0xee07407c, 0x07000000, 0x00000024    ; 0a410: global_store_b128 v[36:37], v[14:17], off
    dd 0xbfc60003    ; 0a41c: s_wait_dscnt 0x3
    dd 0xee07407c, 0x09000000, 0x0000001e    ; 0a420: global_store_b128 v[30:31], v[18:21], off
    dd 0xbfc50001    ; 0a42c: s_wait_xcnt 0x1
    dd 0xd6fa0010, 0x02002306    ; 0a430: v_mad_nc_u64_u32 v[16:17], v6, s17, 0
    dd 0xd652000e, 0x04010526    ; 0a438: v_lshl_add_u64 v[14:15], v[38:39], 2, v[0:1]
    dd 0xbfc50000    ; 0a440: s_wait_xcnt 0x0
    dd 0xd6520012, 0x04010528    ; 0a444: v_lshl_add_u64 v[18:19], v[40:41], 2, v[0:1]
    dd 0xdbfc9cc0, 0x0600002b    ; 0a44c: ds_load_b128 v[6:9], v43 offset:40128
    dd 0xdbfca500, 0x0a00002b    ; 0a454: ds_load_b128 v[10:13], v43 offset:42240
    dd 0x4a2858ff, 0x0000004c    ; 0a45c: v_add_nc_u32_e32 v20, 0x4c, v44
    dd 0x4a2a58ff, 0x00000050    ; 0a464: v_add_nc_u32_e32 v21, 0x50, v44
    dd 0xbfc60004    ; 0a46c: s_wait_dscnt 0x4
    dd 0xee07407c, 0x01000000, 0x0000000e    ; 0a470: global_store_b128 v[14:15], v[2:5], off
    dd 0xbfc60003    ; 0a47c: s_wait_dscnt 0x3
    dd 0xee07407c, 0x0b000000, 0x00000012    ; 0a480: global_store_b128 v[18:19], v[22:25], off
    dd 0xbfc50001    ; 0a48c: s_wait_xcnt 0x1
    dd 0xd652000e, 0x04010510    ; 0a490: v_lshl_add_u64 v[14:15], v[16:17], 2, v[0:1]
    dd 0x4a3c58ff, 0x00000054    ; 0a498: v_add_nc_u32_e32 v30, 0x54, v44
    dd 0xbfc50000    ; 0a4a0: s_wait_xcnt 0x0
    dd 0xd6fa0016, 0x02002314    ; 0a4a4: v_mad_nc_u64_u32 v[22:23], v20, s17, 0
    dd 0xd6fa0018, 0x02002315    ; 0a4ac: v_mad_nc_u64_u32 v[24:25], v21, s17, 0
    dd 0xdbfcad40, 0x0200002b    ; 0a4b4: ds_load_b128 v[2:5], v43 offset:44352
    dd 0xbfc60003    ; 0a4bc: s_wait_dscnt 0x3
    dd 0xee07407c, 0x0d000000, 0x0000000e    ; 0a4c0: global_store_b128 v[14:15], v[26:29], off
    dd 0xbfc50000    ; 0a4cc: s_wait_xcnt 0x0
    dd 0xdbfcb580, 0x0e00002b    ; 0a4d0: ds_load_b128 v[14:17], v43 offset:46464
    dd 0xdbfcbdc0, 0x1200002b    ; 0a4d8: ds_load_b128 v[18:21], v43 offset:48576
    dd 0x4a3858ff, 0x00000058    ; 0a4e0: v_add_nc_u32_e32 v28, 0x58, v44
    dd 0xd6fa001a, 0x0200231e    ; 0a4e8: v_mad_nc_u64_u32 v[26:27], v30, s17, 0
    dd 0x4a3c58ff, 0x0000005c    ; 0a4f0: v_add_nc_u32_e32 v30, 0x5c, v44
    dd 0xd6520016, 0x04010516    ; 0a4f8: v_lshl_add_u64 v[22:23], v[22:23], 2, v[0:1]
    dd 0x384054ff, 0x00000060    ; 0a500: v_or_b32_e32 v32, 0x60, v42
    dd 0xd6fa001c, 0x0200231c    ; 0a508: v_mad_nc_u64_u32 v[28:29], v28, s17, 0
    dd 0xd6520018, 0x04010518    ; 0a510: v_lshl_add_u64 v[24:25], v[24:25], 2, v[0:1]
    dd 0xd6fa001e, 0x0200231e    ; 0a518: v_mad_nc_u64_u32 v[30:31], v30, s17, 0
    dd 0xbfc60004    ; 0a520: s_wait_dscnt 0x4
    dd 0xee07407c, 0x03000000, 0x00000016    ; 0a524: global_store_b128 v[22:23], v[6:9], off
    dd 0xbfc60003    ; 0a530: s_wait_dscnt 0x3
    dd 0xee07407c, 0x05000000, 0x00000018    ; 0a534: global_store_b128 v[24:25], v[10:13], off
    dd 0xbfc50001    ; 0a540: s_wait_xcnt 0x1
    dd 0xd6fa0008, 0x02002320    ; 0a544: v_mad_nc_u64_u32 v[8:9], v32, s17, 0
    dd 0x4a2c58ff, 0x00000064    ; 0a54c: v_add_nc_u32_e32 v22, 0x64, v44
    dd 0xbfc50000    ; 0a554: s_wait_xcnt 0x0
    dd 0x4a3058ff, 0x00000068    ; 0a558: v_add_nc_u32_e32 v24, 0x68, v44
    dd 0xd6520006, 0x0401051a    ; 0a560: v_lshl_add_u64 v[6:7], v[26:27], 2, v[0:1]
    dd 0xd652000a, 0x0401051c    ; 0a568: v_lshl_add_u64 v[10:11], v[28:29], 2, v[0:1]
    dd 0xd652000c, 0x0401051e    ; 0a570: v_lshl_add_u64 v[12:13], v[30:31], 2, v[0:1]
    dd 0xd6fa0016, 0x02002316    ; 0a578: v_mad_nc_u64_u32 v[22:23], v22, s17, 0
    dd 0xd6fa0018, 0x02002318    ; 0a580: v_mad_nc_u64_u32 v[24:25], v24, s17, 0
    dd 0xbfc60002    ; 0a588: s_wait_dscnt 0x2
    dd 0xee07407c, 0x01000000, 0x00000006    ; 0a58c: global_store_b128 v[6:7], v[2:5], off
    dd 0xbfc60001    ; 0a598: s_wait_dscnt 0x1
    dd 0xee07407c, 0x07000000, 0x0000000a    ; 0a59c: global_store_b128 v[10:11], v[14:17], off
    dd 0xbfc60000    ; 0a5a8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x09000000, 0x0000000c    ; 0a5ac: global_store_b128 v[12:13], v[18:21], off
    dd 0xd6520022, 0x04010508    ; 0a5b8: v_lshl_add_u64 v[34:35], v[8:9], 2, v[0:1]
    dd 0xbfc50002    ; 0a5c0: s_wait_xcnt 0x2
    dd 0xdbfcc600, 0x0200002b    ; 0a5c4: ds_load_b128 v[2:5], v43 offset:50688
    dd 0xdbfcce40, 0x0600002b    ; 0a5cc: ds_load_b128 v[6:9], v43 offset:52800
    dd 0xbfc50000    ; 0a5d4: s_wait_xcnt 0x0
    dd 0xdbfcd680, 0x0a00002b    ; 0a5d8: ds_load_b128 v[10:13], v43 offset:54912
    dd 0xdbfcdec0, 0x0e00002b    ; 0a5e0: ds_load_b128 v[14:17], v43 offset:57024
    dd 0xdbfcf780, 0x1a00002b    ; 0a5e8: ds_load_b128 v[26:29], v43 offset:63360
    dd 0xdbfcffc0, 0x1e00002b    ; 0a5f0: ds_load_b128 v[30:33], v43 offset:65472
    dd 0xd6520024, 0x04010516    ; 0a5f8: v_lshl_add_u64 v[36:37], v[22:23], 2, v[0:1]
    dd 0xd6520026, 0x04010518    ; 0a600: v_lshl_add_u64 v[38:39], v[24:25], 2, v[0:1]
    dd 0xdbfce700, 0x1200002b    ; 0a608: ds_load_b128 v[18:21], v43 offset:59136
    dd 0xdbfcef40, 0x1600002b    ; 0a610: ds_load_b128 v[22:25], v43 offset:61248
    dd 0x4a5058ff, 0x0000006c    ; 0a618: v_add_nc_u32_e32 v40, 0x6c, v44
    dd 0x4a5458ff, 0x00000070    ; 0a620: v_add_nc_u32_e32 v42, 0x70, v44
    dd 0x4a6058ff, 0x0000007c    ; 0a628: v_add_nc_u32_e32 v48, 0x7c, v44
    dd 0xd6fa002c, 0x0200232d    ; 0a630: v_mad_nc_u64_u32 v[44:45], v45, s17, 0
    dd 0xd6fa002e, 0x0200232e    ; 0a638: v_mad_nc_u64_u32 v[46:47], v46, s17, 0
    dd 0xd6fa0028, 0x02002328    ; 0a640: v_mad_nc_u64_u32 v[40:41], v40, s17, 0
    dd 0xd6fa002a, 0x0200232a    ; 0a648: v_mad_nc_u64_u32 v[42:43], v42, s17, 0
    dd 0xd6fa0030, 0x02002330    ; 0a650: v_mad_nc_u64_u32 v[48:49], v48, s17, 0
    dd 0xbfc60007    ; 0a658: s_wait_dscnt 0x7
    dd 0xee07407c, 0x01000000, 0x00000022    ; 0a65c: global_store_b128 v[34:35], v[2:5], off
    dd 0xbfc60006    ; 0a668: s_wait_dscnt 0x6
    dd 0xee07407c, 0x03000000, 0x00000024    ; 0a66c: global_store_b128 v[36:37], v[6:9], off
    dd 0xbfc60005    ; 0a678: s_wait_dscnt 0x5
    dd 0xee07407c, 0x05000000, 0x00000026    ; 0a67c: global_store_b128 v[38:39], v[10:13], off
    dd 0xbfc50002    ; 0a688: s_wait_xcnt 0x2
    dd 0xd6520002, 0x04010528    ; 0a68c: v_lshl_add_u64 v[2:3], v[40:41], 2, v[0:1]
    dd 0xd6520004, 0x0401052a    ; 0a694: v_lshl_add_u64 v[4:5], v[42:43], 2, v[0:1]
    dd 0xbfc50001    ; 0a69c: s_wait_xcnt 0x1
    dd 0xd6520006, 0x0401052c    ; 0a6a0: v_lshl_add_u64 v[6:7], v[44:45], 2, v[0:1]
    dd 0xd6520008, 0x0401052e    ; 0a6a8: v_lshl_add_u64 v[8:9], v[46:47], 2, v[0:1]
    dd 0xd6520000, 0x04010530    ; 0a6b0: v_lshl_add_u64 v[0:1], v[48:49], 2, v[0:1]
    dd 0xbfc60004    ; 0a6b8: s_wait_dscnt 0x4
    dd 0xee07407c, 0x07000000, 0x00000002    ; 0a6bc: global_store_b128 v[2:3], v[14:17], off
    dd 0xbfc60001    ; 0a6c8: s_wait_dscnt 0x1
    dd 0xee07407c, 0x09000000, 0x00000004    ; 0a6cc: global_store_b128 v[4:5], v[18:21], off
    dd 0xbfc60000    ; 0a6d8: s_wait_dscnt 0x0
    dd 0xbf850002    ; 0a6dc: s_clause 0x2
    dd 0xee07407c, 0x0b000000, 0x00000006    ; 0a6e0: global_store_b128 v[6:7], v[22:25], off
    dd 0xee07407c, 0x0d000000, 0x00000008    ; 0a6ec: global_store_b128 v[8:9], v[26:29], off
    dd 0xee07407c, 0x0f000000, 0x00000000    ; 0a6f8: global_store_b128 v[0:1], v[30:33], off
    dd 0xbfb60003    ; 0a704: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 0a708: s_endpgm
    dd 0x5024150e    ; 0a70c: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0a710: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0a714: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e07    ; 0a720: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 0a724: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0a728: s_cmp_lg_u32 s11, 1
    dd 0xbfa2e4cf    ; 0a72c: s_cbranch_scc1 58575
    dd 0x5024110e    ; 0a730: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0a734: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0a738: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e01    ; 0a744: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 0a748: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0a74c: s_cmp_lg_u32 s11, 1
    dd 0xbfa1e4ca    ; 0a750: s_cbranch_scc0 58570
    dd 0xbfa0e4ce    ; 0a754: s_branch 58574
    dd 0x5024150e    ; 0a758: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0a75c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0a760: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e07    ; 0a76c: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 0a770: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0a774: s_cmp_lg_u32 s11, 1
    dd 0xbfa2e4df    ; 0a778: s_cbranch_scc1 58591
    dd 0x5024110e    ; 0a77c: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0a780: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0a784: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e01    ; 0a790: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 0a794: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0a798: s_cmp_lg_u32 s11, 1
    dd 0xbfa1e4da    ; 0a79c: s_cbranch_scc0 58586
    dd 0xbfa0e4de    ; 0a7a0: s_branch 58590
    dd 0x5024150e    ; 0a7a4: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0a7a8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0a7ac: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e07    ; 0a7b8: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 0a7bc: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0a7c0: s_cmp_lg_u32 s11, 1
    dd 0xbfa2e4ef    ; 0a7c4: s_cbranch_scc1 58607
    dd 0x5024110e    ; 0a7c8: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0a7cc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0a7d0: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e01    ; 0a7dc: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 0a7e0: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0a7e4: s_cmp_lg_u32 s11, 1
    dd 0xbfa1e4ea    ; 0a7e8: s_cbranch_scc0 58602
    dd 0xbfa0e4ee    ; 0a7ec: s_branch 58606
    dd 0x5024150e    ; 0a7f0: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0a7f4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0a7f8: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e07    ; 0a804: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 0a808: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0a80c: s_cmp_lg_u32 s11, 1
    dd 0xbfa2e4ff    ; 0a810: s_cbranch_scc1 58623
    dd 0x5024110e    ; 0a814: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0a818: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0a81c: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e01    ; 0a828: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 0a82c: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0a830: s_cmp_lg_u32 s11, 1
    dd 0xbfa1e4fa    ; 0a834: s_cbranch_scc0 58618
    dd 0xbfa0e4fe    ; 0a838: s_branch 58622
    dd 0x5024150e    ; 0a83c: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0a840: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0a844: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e07    ; 0a850: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 0a854: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0a858: s_cmp_lg_u32 s11, 1
    dd 0xbfa2e50f    ; 0a85c: s_cbranch_scc1 58639
    dd 0x5024110e    ; 0a860: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0a864: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0a868: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e01    ; 0a874: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 0a878: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0a87c: s_cmp_lg_u32 s11, 1
    dd 0xbfa1e50a    ; 0a880: s_cbranch_scc0 58634
    dd 0xbfa0e50e    ; 0a884: s_branch 58638
    dd 0x5024150e    ; 0a888: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0a88c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0a890: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e07    ; 0a89c: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 0a8a0: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0a8a4: s_cmp_lg_u32 s11, 1
    dd 0xbfa2e51f    ; 0a8a8: s_cbranch_scc1 58655
    dd 0x5024110e    ; 0a8ac: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0a8b0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0a8b4: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e01    ; 0a8c0: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 0a8c4: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0a8c8: s_cmp_lg_u32 s11, 1
    dd 0xbfa1e51a    ; 0a8cc: s_cbranch_scc0 58650
    dd 0xbfa0e51e    ; 0a8d0: s_branch 58654
    dd 0x5024150e    ; 0a8d4: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0a8d8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0a8dc: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e07    ; 0a8e8: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 0a8ec: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0a8f0: s_cmp_lg_u32 s11, 1
    dd 0xbfa2e52f    ; 0a8f4: s_cbranch_scc1 58671
    dd 0x5024110e    ; 0a8f8: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0a8fc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0a900: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e01    ; 0a90c: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 0a910: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0a914: s_cmp_lg_u32 s11, 1
    dd 0xbfa1e52a    ; 0a918: s_cbranch_scc0 58666
    dd 0xbfa0e52e    ; 0a91c: s_branch 58670
    dd 0x5024150e    ; 0a920: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0a924: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0a928: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e07    ; 0a934: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 0a938: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0a93c: s_cmp_lg_u32 s11, 1
    dd 0xbfa2e53f    ; 0a940: s_cbranch_scc1 58687
    dd 0x5024110e    ; 0a944: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0a948: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0a94c: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e01    ; 0a958: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 0a95c: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0a960: s_cmp_lg_u32 s11, 1
    dd 0xbfa1e53a    ; 0a964: s_cbranch_scc0 58682
    dd 0xbfa0e53e    ; 0a968: s_branch 58686
    dd 0x5024150e    ; 0a96c: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0a970: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0a974: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e07    ; 0a980: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 0a984: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0a988: s_cmp_lg_u32 s11, 1
    dd 0xbfa2e54f    ; 0a98c: s_cbranch_scc1 58703
    dd 0x5024110e    ; 0a990: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0a994: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0a998: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e01    ; 0a9a4: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 0a9a8: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0a9ac: s_cmp_lg_u32 s11, 1
    dd 0xbfa1e54a    ; 0a9b0: s_cbranch_scc0 58698
    dd 0xbfa0e54e    ; 0a9b4: s_branch 58702
    dd 0x5024150e    ; 0a9b8: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0a9bc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0a9c0: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e07    ; 0a9cc: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 0a9d0: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0a9d4: s_cmp_lg_u32 s11, 1
    dd 0xbfa2e560    ; 0a9d8: s_cbranch_scc1 58720
    dd 0x5024110e    ; 0a9dc: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0a9e0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0a9e4: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e01    ; 0a9f0: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 0a9f4: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0a9f8: s_cmp_lg_u32 s11, 1
    dd 0xbfa1e55b    ; 0a9fc: s_cbranch_scc0 58715
    dd 0xbfa0e55f    ; 0aa00: s_branch 58719
    dd 0x5024150e    ; 0aa04: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0aa08: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0aa0c: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e07    ; 0aa18: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 0aa1c: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0aa20: s_cmp_lg_u32 s11, 1
    dd 0xbfa2e571    ; 0aa24: s_cbranch_scc1 58737
    dd 0x5024110e    ; 0aa28: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0aa2c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0aa30: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e01    ; 0aa3c: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 0aa40: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0aa44: s_cmp_lg_u32 s11, 1
    dd 0xbfa1e56c    ; 0aa48: s_cbranch_scc0 58732
    dd 0xbfa0e570    ; 0aa4c: s_branch 58736
    dd 0x5024150e    ; 0aa50: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0aa54: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0aa58: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e07    ; 0aa64: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 0aa68: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0aa6c: s_cmp_lg_u32 s11, 1
    dd 0xbfa2e582    ; 0aa70: s_cbranch_scc1 58754
    dd 0x5024110e    ; 0aa74: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0aa78: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0aa7c: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e01    ; 0aa88: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 0aa8c: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0aa90: s_cmp_lg_u32 s11, 1
    dd 0xbfa1e57d    ; 0aa94: s_cbranch_scc0 58749
    dd 0xbfa0e581    ; 0aa98: s_branch 58753
    dd 0x5024150e    ; 0aa9c: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0aaa0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0aaa4: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e07    ; 0aab0: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 0aab4: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0aab8: s_cmp_lg_u32 s11, 1
    dd 0xbfa2e593    ; 0aabc: s_cbranch_scc1 58771
    dd 0x5024110e    ; 0aac0: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0aac4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0aac8: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e01    ; 0aad4: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 0aad8: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0aadc: s_cmp_lg_u32 s11, 1
    dd 0xbfa1e58e    ; 0aae0: s_cbranch_scc0 58766
    dd 0xbfa0e592    ; 0aae4: s_branch 58770
    dd 0x5024150e    ; 0aae8: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0aaec: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0aaf0: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e07    ; 0aafc: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 0ab00: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0ab04: s_cmp_lg_u32 s11, 1
    dd 0xbfa2e5a4    ; 0ab08: s_cbranch_scc1 58788
    dd 0x5024110e    ; 0ab0c: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0ab10: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0ab14: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e01    ; 0ab20: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 0ab24: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0ab28: s_cmp_lg_u32 s11, 1
    dd 0xbfa1e59f    ; 0ab2c: s_cbranch_scc0 58783
    dd 0xbfa0e5a3    ; 0ab30: s_branch 58787
    dd 0x5024150e    ; 0ab34: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0ab38: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0ab3c: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e07    ; 0ab48: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 0ab4c: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0ab50: s_cmp_lg_u32 s11, 1
    dd 0xbfa2e5b5    ; 0ab54: s_cbranch_scc1 58805
    dd 0x5024110e    ; 0ab58: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0ab5c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0ab60: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b0b7e01    ; 0ab6c: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 0ab70: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0ab74: s_cmp_lg_u32 s11, 1
    dd 0xbfa1e5b0    ; 0ab78: s_cbranch_scc0 58800
    dd 0xbfa0e5b4    ; 0ab7c: s_branch 58804
    dd 0x5014150e    ; 0ab80: v_add_nc_u64_e32 v[10:11], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0ab84: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x0000000a    ; 0ab88: global_store_b128 v[10:11], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b027e07    ; 0ab94: s_and_b32 s2, s7, exec_lo
    dd 0x98028081    ; 0ab98: s_cselect_b32 s2, 1, 0
    dd 0xbf078102    ; 0ab9c: s_cmp_lg_u32 s2, 1
    dd 0xbfa2e5c6    ; 0aba0: s_cbranch_scc1 58822
    dd 0x5010110e    ; 0aba4: v_add_nc_u64_e32 v[8:9], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0aba8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000008    ; 0abac: global_store_b128 v[8:9], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b017e01    ; 0abb8: s_and_b32 s1, s1, exec_lo
    dd 0x98018081    ; 0abbc: s_cselect_b32 s1, 1, 0
    dd 0xbf078101    ; 0abc0: s_cmp_lg_u32 s1, 1
    dd 0xbfa1e5c1    ; 0abc4: s_cbranch_scc0 58817
    dd 0xbfa0e5c5    ; 0abc8: s_branch 58821
    dd 0x5024150e    ; 0abcc: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0abd0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0abd4: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e07    ; 0abe0: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 0abe4: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0abe8: s_cmp_lg_u32 s16, 1
    dd 0xbfa2e0eb    ; 0abec: s_cbranch_scc1 57579
    dd 0x5024110e    ; 0abf0: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0abf4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0abf8: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e01    ; 0ac04: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 0ac08: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0ac0c: s_cmp_lg_u32 s16, 1
    dd 0xbfa1e0e6    ; 0ac10: s_cbranch_scc0 57574
    dd 0xbfa0e0ea    ; 0ac14: s_branch 57578
    dd 0x5024150e    ; 0ac18: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0ac1c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0ac20: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e07    ; 0ac2c: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 0ac30: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0ac34: s_cmp_lg_u32 s16, 1
    dd 0xbfa2e103    ; 0ac38: s_cbranch_scc1 57603
    dd 0x5024110e    ; 0ac3c: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0ac40: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0ac44: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e01    ; 0ac50: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 0ac54: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0ac58: s_cmp_lg_u32 s16, 1
    dd 0xbfa1e0fe    ; 0ac5c: s_cbranch_scc0 57598
    dd 0xbfa0e102    ; 0ac60: s_branch 57602
    dd 0x5024150e    ; 0ac64: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0ac68: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0ac6c: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e07    ; 0ac78: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 0ac7c: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0ac80: s_cmp_lg_u32 s16, 1
    dd 0xbfa2e11b    ; 0ac84: s_cbranch_scc1 57627
    dd 0x5024110e    ; 0ac88: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0ac8c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0ac90: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e01    ; 0ac9c: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 0aca0: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0aca4: s_cmp_lg_u32 s16, 1
    dd 0xbfa1e116    ; 0aca8: s_cbranch_scc0 57622
    dd 0xbfa0e11a    ; 0acac: s_branch 57626
    dd 0x5024150e    ; 0acb0: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0acb4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0acb8: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e07    ; 0acc4: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 0acc8: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0accc: s_cmp_lg_u32 s16, 1
    dd 0xbfa2e133    ; 0acd0: s_cbranch_scc1 57651
    dd 0x5024110e    ; 0acd4: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0acd8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0acdc: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e01    ; 0ace8: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 0acec: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0acf0: s_cmp_lg_u32 s16, 1
    dd 0xbfa1e12e    ; 0acf4: s_cbranch_scc0 57646
    dd 0xbfa0e132    ; 0acf8: s_branch 57650
    dd 0x5024150e    ; 0acfc: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0ad00: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0ad04: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e07    ; 0ad10: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 0ad14: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0ad18: s_cmp_lg_u32 s16, 1
    dd 0xbfa2e14b    ; 0ad1c: s_cbranch_scc1 57675
    dd 0x5024110e    ; 0ad20: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0ad24: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0ad28: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e01    ; 0ad34: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 0ad38: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0ad3c: s_cmp_lg_u32 s16, 1
    dd 0xbfa1e146    ; 0ad40: s_cbranch_scc0 57670
    dd 0xbfa0e14a    ; 0ad44: s_branch 57674
    dd 0x5024150e    ; 0ad48: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0ad4c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0ad50: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e07    ; 0ad5c: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 0ad60: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0ad64: s_cmp_lg_u32 s16, 1
    dd 0xbfa2e163    ; 0ad68: s_cbranch_scc1 57699
    dd 0x5024110e    ; 0ad6c: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0ad70: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0ad74: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e01    ; 0ad80: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 0ad84: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0ad88: s_cmp_lg_u32 s16, 1
    dd 0xbfa1e15e    ; 0ad8c: s_cbranch_scc0 57694
    dd 0xbfa0e162    ; 0ad90: s_branch 57698
    dd 0x5024150e    ; 0ad94: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0ad98: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0ad9c: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e07    ; 0ada8: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 0adac: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0adb0: s_cmp_lg_u32 s16, 1
    dd 0xbfa2e17b    ; 0adb4: s_cbranch_scc1 57723
    dd 0x5024110e    ; 0adb8: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0adbc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0adc0: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e01    ; 0adcc: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 0add0: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0add4: s_cmp_lg_u32 s16, 1
    dd 0xbfa1e176    ; 0add8: s_cbranch_scc0 57718
    dd 0xbfa0e17a    ; 0addc: s_branch 57722
    dd 0x5024150e    ; 0ade0: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0ade4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0ade8: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e07    ; 0adf4: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 0adf8: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0adfc: s_cmp_lg_u32 s16, 1
    dd 0xbfa2e193    ; 0ae00: s_cbranch_scc1 57747
    dd 0x5024110e    ; 0ae04: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0ae08: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0ae0c: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e01    ; 0ae18: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 0ae1c: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0ae20: s_cmp_lg_u32 s16, 1
    dd 0xbfa1e18e    ; 0ae24: s_cbranch_scc0 57742
    dd 0xbfa0e192    ; 0ae28: s_branch 57746
    dd 0x5024150e    ; 0ae2c: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0ae30: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0ae34: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e07    ; 0ae40: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 0ae44: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0ae48: s_cmp_lg_u32 s16, 1
    dd 0xbfa2e1ab    ; 0ae4c: s_cbranch_scc1 57771
    dd 0x5024110e    ; 0ae50: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0ae54: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0ae58: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e01    ; 0ae64: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 0ae68: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0ae6c: s_cmp_lg_u32 s16, 1
    dd 0xbfa1e1a6    ; 0ae70: s_cbranch_scc0 57766
    dd 0xbfa0e1aa    ; 0ae74: s_branch 57770
    dd 0x5024150e    ; 0ae78: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0ae7c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0ae80: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e07    ; 0ae8c: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 0ae90: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0ae94: s_cmp_lg_u32 s16, 1
    dd 0xbfa2e1c4    ; 0ae98: s_cbranch_scc1 57796
    dd 0x5024110e    ; 0ae9c: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0aea0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0aea4: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e01    ; 0aeb0: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 0aeb4: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0aeb8: s_cmp_lg_u32 s16, 1
    dd 0xbfa1e1bf    ; 0aebc: s_cbranch_scc0 57791
    dd 0xbfa0e1c3    ; 0aec0: s_branch 57795
    dd 0x5024150e    ; 0aec4: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0aec8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0aecc: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e07    ; 0aed8: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 0aedc: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0aee0: s_cmp_lg_u32 s16, 1
    dd 0xbfa2e1dd    ; 0aee4: s_cbranch_scc1 57821
    dd 0x5024110e    ; 0aee8: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0aeec: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0aef0: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e01    ; 0aefc: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 0af00: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0af04: s_cmp_lg_u32 s16, 1
    dd 0xbfa1e1d8    ; 0af08: s_cbranch_scc0 57816
    dd 0xbfa0e1dc    ; 0af0c: s_branch 57820
    dd 0x5024150e    ; 0af10: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0af14: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0af18: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e07    ; 0af24: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 0af28: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0af2c: s_cmp_lg_u32 s16, 1
    dd 0xbfa2e1f6    ; 0af30: s_cbranch_scc1 57846
    dd 0x5024110e    ; 0af34: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0af38: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0af3c: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e01    ; 0af48: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 0af4c: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0af50: s_cmp_lg_u32 s16, 1
    dd 0xbfa1e1f1    ; 0af54: s_cbranch_scc0 57841
    dd 0xbfa0e1f5    ; 0af58: s_branch 57845
    dd 0x5024150e    ; 0af5c: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0af60: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0af64: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e07    ; 0af70: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 0af74: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0af78: s_cmp_lg_u32 s16, 1
    dd 0xbfa2e20f    ; 0af7c: s_cbranch_scc1 57871
    dd 0x5024110e    ; 0af80: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0af84: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0af88: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e01    ; 0af94: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 0af98: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0af9c: s_cmp_lg_u32 s16, 1
    dd 0xbfa1e20a    ; 0afa0: s_cbranch_scc0 57866
    dd 0xbfa0e20e    ; 0afa4: s_branch 57870
    dd 0x5024150e    ; 0afa8: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0afac: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0afb0: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e07    ; 0afbc: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 0afc0: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0afc4: s_cmp_lg_u32 s16, 1
    dd 0xbfa2e228    ; 0afc8: s_cbranch_scc1 57896
    dd 0x5024110e    ; 0afcc: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0afd0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0afd4: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e01    ; 0afe0: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 0afe4: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0afe8: s_cmp_lg_u32 s16, 1
    dd 0xbfa1e223    ; 0afec: s_cbranch_scc0 57891
    dd 0xbfa0e227    ; 0aff0: s_branch 57895
    dd 0x5024150e    ; 0aff4: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0aff8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0affc: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e07    ; 0b008: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 0b00c: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0b010: s_cmp_lg_u32 s16, 1
    dd 0xbfa2e241    ; 0b014: s_cbranch_scc1 57921
    dd 0x5024110e    ; 0b018: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0b01c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0b020: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e01    ; 0b02c: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 0b030: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0b034: s_cmp_lg_u32 s16, 1
    dd 0xbfa1e23c    ; 0b038: s_cbranch_scc0 57916
    dd 0xbfa0e240    ; 0b03c: s_branch 57920
    dd 0x5024150e    ; 0b040: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 0b044: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0b048: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e07    ; 0b054: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 0b058: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0b05c: s_cmp_lg_u32 s16, 1
    dd 0xbfa2e25a    ; 0b060: s_cbranch_scc1 57946
    dd 0x5024110e    ; 0b064: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 0b068: s_wait_dscnt 0x0
    dd 0xee07407c, 0x011c0000, 0x00000012    ; 0b06c: global_store_b128 v[18:19], v[2:5], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0x8b107e01    ; 0b078: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 0b07c: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0b080: s_cmp_lg_u32 s16, 1
    dd 0xbfa1e255    ; 0b084: s_cbranch_scc0 57941
    dd 0xbfa0e259    ; 0b088: s_branch 57945
