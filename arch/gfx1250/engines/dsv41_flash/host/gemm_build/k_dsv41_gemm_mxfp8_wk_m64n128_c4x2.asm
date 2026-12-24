; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; MXFP8 GEMM, 64x128 tile, 4x2 workgroup cluster, K up to 15360, filled by tensor_load_to_lds.
; Weights and row counts: C64_GEMM in host/plan/dsv41_step_plan.c.
; LDS 233344 B, kernarg 216 B, code 24264 B.
bits 64

    db 0x80, 0x8f, 0x03, 0x00, 0x00, 0x00, 0x00, 0x00, 0xd8, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xe0, 0x0b, 0x00, 0x00
    db 0x20, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

; ---- code ----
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
    dd 0x8102ff10, 0xffffc3ff    ; 00070: s_add_co_i32 s2, s16, 0xffffc3ff
    dd 0x8c000001    ; 00078: s_or_b32 s0, s1, s0
    dd 0xbf0aff02, 0xffffc7ff    ; 0007c: s_cmp_lt_u32 s2, 0xffffc7ff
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
    dd 0xbfa4128f    ; 000c8: s_cbranch_vccnz 4751
    dd 0x8100ff0e, 0x000000ff    ; 000cc: s_add_co_i32 s0, s14, 0xff
    dd 0x7e620500    ; 000d4: v_readfirstlane_b32 s49, v0
    dd 0x85008800    ; 000d8: s_lshr_b32 s0, s0, 8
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
    dd 0x84128802    ; 001d0: s_lshl_b32 s18, s2, 8
    dd 0x96021402    ; 001d4: s_mul_i32 s2, s2, s20
    dd 0x84038572    ; 001d8: s_lshl_b32 s3, ttmp6, 5
    dd 0x81800200    ; 001dc: s_sub_co_i32 s0, s0, s2
    dd 0x84168601    ; 001e0: s_lshl_b32 s22, s1, 6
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
    dd 0xbed500ff, 0x00038800    ; 00258: s_mov_b32 s85, 0x38800
    dd 0xa9d61a0a    ; 00260: s_add_nc_u64 s[86:87], s[10:11], s[26:27]
    dd 0xbed40081    ; 00264: s_mov_b32 s84, 1
    dd 0x8b03ff57, 0x01ffffff    ; 00268: s_and_b32 s3, s87, 0x1ffffff
    dd 0x8c44ff14, 0x00200000    ; 00270: s_or_b32 s68, s20, 0x200000
    dd 0x84459002    ; 00278: s_lshl_b32 s69, s2, 16
    dd 0xbeca00ff, 0x00010000    ; 0027c: s_mov_b32 s74, 0x10000
    dd 0x8c57ff03, 0x80000000    ; 00284: s_or_b32 s87, s3, 0x80000000
    dd 0xbec80084    ; 0028c: s_mov_b32 s72, 4
    dd 0xbec700ff, 0x01e00000    ; 00290: s_mov_b32 s71, 0x1e00000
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
    dd 0xbe8100ff, 0x00031000    ; 002f4: s_mov_b32 s1, 0x31000
    dd 0x8b03ff03, 0x01ffffff    ; 002fc: s_and_b32 s3, s3, 0x1ffffff
    dd 0x8c44ff0a, 0x00200000    ; 00304: s_or_b32 s68, s10, 0x200000
    dd 0x84469012    ; 0030c: s_lshl_b32 s70, s18, 16
    dd 0xbeca00ff, 0x00010000    ; 00310: s_mov_b32 s74, 0x10000
    dd 0xbe83129f    ; 00318: s_bitset1_b32 s3, 31
    dd 0xbec800c0    ; 0031c: s_mov_b32 s72, 64
    dd 0xbec700ff, 0x01e00000    ; 00320: s_mov_b32 s71, 0x1e00000
    dd 0xbec90016    ; 00328: s_mov_b32 s73, s22
    dd 0xbecb0023    ; 0032c: s_mov_b32 s75, s35
    dd 0x7e000000    ; 00330: v_nop
    dd 0xbfcb000a    ; 00334: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c4400    ; 00338: tensor_load_to_lds s[0:3], s[68:75]
    dd 0x7e000000    ; 00344: v_nop
    dd 0x8b0b8115    ; 00348: s_and_b32 s11, s21, 1
    dd 0xbe870080    ; 0034c: s_mov_b32 s7, 0
    dd 0x8421850b    ; 00350: s_lshl_b32 s33, s11, 5
    dd 0xbe820019    ; 00354: s_mov_b32 s2, s25
    dd 0x8c062122    ; 00358: s_or_b32 s6, s34, s33
    dd 0xbe830007    ; 0035c: s_mov_b32 s3, s7
    dd 0xaa803224    ; 00360: s_mul_u64 s[0:1], s[36:37], s[50:51]
    dd 0x8415820b    ; 00364: s_lshl_b32 s21, s11, 2
    dd 0xaaa40206    ; 00368: s_mul_u64 s[36:37], s[6:7], s[2:3]
    dd 0x8502842e    ; 0036c: s_lshr_b32 s2, s46, 4
    dd 0x84168410    ; 00370: s_lshl_b32 s22, s16, 4
    dd 0x8c061502    ; 00374: s_or_b32 s6, s2, s21
    dd 0xa99a0400    ; 00378: s_add_nc_u64 s[26:27], s[0:1], s[4:5]
    dd 0xaa803228    ; 0037c: s_mul_u64 s[0:1], s[40:41], s[50:51]
    dd 0xbe970007    ; 00380: s_mov_b32 s23, s7
    dd 0xbf0ac031    ; 00384: s_cmp_lt_u32 s49, 64
    dd 0xa9800800    ; 00388: s_add_nc_u64 s[0:1], s[0:1], s[8:9]
    dd 0xaa821606    ; 0038c: s_mul_u64 s[2:3], s[6:7], s[22:23]
    dd 0x982380c1    ; 00390: s_cselect_b32 s35, -1, 0
    dd 0xbf08bf31    ; 00394: s_cmp_gt_u32 s49, 63
    dd 0xa9ce0200    ; 00398: s_add_nc_u64 s[78:79], s[0:1], s[2:3]
    dd 0x985180c1    ; 0039c: s_cselect_b32 s81, -1, 0
    dd 0x84098e0b    ; 003a0: s_lshl_b32 s9, s11, 14
    dd 0x8c00ff14, 0x00200000    ; 003a4: s_or_b32 s0, s20, 0x200000
    dd 0xbf082112    ; 003ac: s_cmp_gt_u32 s18, s33
    dd 0xbe810488    ; 003b0: s_brev_b32 s1, 8
    dd 0x985280c1    ; 003b4: s_cselect_b32 s82, -1, 0
    dd 0x81882112    ; 003b8: s_sub_co_i32 s8, s18, s33
    dd 0xbe840084    ; 003bc: s_mov_b32 s4, 4
    dd 0xbe8600ff, 0x00010000    ; 003c0: s_mov_b32 s6, 0x10000
    dd 0xbe8200ff, 0x00040000    ; 003c8: s_mov_b32 s2, 0x40000
    dd 0xbe830001    ; 003d0: s_mov_b32 s3, s1
    dd 0xbe850016    ; 003d4: s_mov_b32 s5, s22
    dd 0x9629ff0b, 0x00002200    ; 003d8: s_mul_i32 s41, s11, 0x2200
    dd 0x8c14ff0a, 0x07700000    ; 003e0: s_or_b32 s20, s10, 0x7700000
    dd 0x84169008    ; 003e8: s_lshl_b32 s22, s8, 16
    dd 0xbe9800a0    ; 003ec: s_mov_b32 s24, 32
    dd 0xbe9500ff, 0x01000000    ; 003f0: s_mov_b32 s21, 0x1000000
    dd 0x8b6a517e    ; 003f8: s_and_b32 vcc_lo, exec_lo, s81
    dd 0xbe8800c1    ; 003fc: s_mov_b32 s8, -1
    dd 0xbfa3000d    ; 00400: s_cbranch_vccz 13
    dd 0x8b0aff4f, 0x01ffffff    ; 00404: s_and_b32 s10, s79, 0x1ffffff
    dd 0xbe880081    ; 0040c: s_mov_b32 s8, 1
    dd 0x8c0bff0a, 0x80000000    ; 00410: s_or_b32 s11, s10, 0x80000000
    dd 0xbe8a004e    ; 00418: s_mov_b32 s10, s78
    dd 0x7e000000    ; 0041c: v_nop
    dd 0xbfcb000a    ; 00420: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0008    ; 00424: tensor_load_to_lds s[8:11], s[0:7]
    dd 0x7e000000    ; 00430: v_nop
    dd 0xbe880007    ; 00434: s_mov_b32 s8, s7
    dd 0xa98a241a    ; 00438: s_add_nc_u64 s[10:11], s[26:27], s[36:37]
    dd 0x8c25ff29, 0x00020000    ; 0043c: s_or_b32 s37, s41, 0x20000
    dd 0x8b087e08    ; 00444: s_and_b32 s8, s8, exec_lo
    dd 0x98088081    ; 00448: s_cselect_b32 s8, 1, 0
    dd 0xbe970015    ; 0044c: s_mov_b32 s23, s21
    dd 0xbe9a0006    ; 00450: s_mov_b32 s26, s6
    dd 0xbf078108    ; 00454: s_cmp_lg_u32 s8, 1
    dd 0xbe9b0007    ; 00458: s_mov_b32 s27, s7
    dd 0xbfa2000f    ; 0045c: s_cbranch_scc1 15
    dd 0x8b087e52    ; 00460: s_and_b32 s8, s82, exec_lo
    dd 0x98088081    ; 00464: s_cselect_b32 s8, 1, 0
    dd 0xbf078108    ; 00468: s_cmp_lg_u32 s8, 1
    dd 0xbfa2000b    ; 0046c: s_cbranch_scc1 11
    dd 0x8b08ff0b, 0x01ffffff    ; 00470: s_and_b32 s8, s11, 0x1ffffff
    dd 0xbea40081    ; 00478: s_mov_b32 s36, 1
    dd 0x8c27ff08, 0x80000000    ; 0047c: s_or_b32 s39, s8, 0x80000000
    dd 0xbea6000a    ; 00484: s_mov_b32 s38, s10
    dd 0xbfcb000a    ; 00488: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1424    ; 0048c: tensor_load_to_lds s[36:39], s[20:27]
    dd 0x7e000000    ; 00498: v_nop
    dd 0x8b08517e    ; 0049c: s_and_b32 s8, exec_lo, s81
    dd 0x98088081    ; 004a0: s_cselect_b32 s8, 1, 0
    dd 0xbf078108    ; 004a4: s_cmp_lg_u32 s8, 1
    dd 0xbe8800c1    ; 004a8: s_mov_b32 s8, -1
    dd 0xbfa20010    ; 004ac: s_cbranch_scc1 16
    dd 0xa9c6ff4e, 0x00001000    ; 004b0: s_add_nc_u64 s[70:71], s[78:79], 0x1000
    dd 0x8c45ff09, 0x00008000    ; 004b8: s_or_b32 s69, s9, 0x8000
    dd 0x8b08ff47, 0x01ffffff    ; 004c0: s_and_b32 s8, s71, 0x1ffffff
    dd 0xbec40081    ; 004c8: s_mov_b32 s68, 1
    dd 0x8c47ff08, 0x80000000    ; 004cc: s_or_b32 s71, s8, 0x80000000
    dd 0xbe880080    ; 004d4: s_mov_b32 s8, 0
    dd 0x7e000000    ; 004d8: v_nop
    dd 0xbfcb000a    ; 004dc: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0044    ; 004e0: tensor_load_to_lds s[68:71], s[0:7]
    dd 0x7e000000    ; 004ec: v_nop
    dd 0x8b087e08    ; 004f0: s_and_b32 s8, s8, exec_lo
    dd 0x98088081    ; 004f4: s_cselect_b32 s8, 1, 0
    dd 0xbf078108    ; 004f8: s_cmp_lg_u32 s8, 1
    dd 0xbfa20012    ; 004fc: s_cbranch_scc1 18
    dd 0x8b087e52    ; 00500: s_and_b32 s8, s82, exec_lo
    dd 0x98088081    ; 00504: s_cselect_b32 s8, 1, 0
    dd 0xbf078108    ; 00508: s_cmp_lg_u32 s8, 1
    dd 0xbfa2000e    ; 0050c: s_cbranch_scc1 14
    dd 0xa9c6ff0a, 0x00000100    ; 00510: s_add_nc_u64 s[70:71], s[10:11], 0x100
    dd 0x8145ff29, 0x00024400    ; 00518: s_add_co_i32 s69, s41, 0x24400
    dd 0x8b08ff47, 0x01ffffff    ; 00520: s_and_b32 s8, s71, 0x1ffffff
    dd 0xbec40081    ; 00528: s_mov_b32 s68, 1
    dd 0x8c47ff08, 0x80000000    ; 0052c: s_or_b32 s71, s8, 0x80000000
    dd 0xbfcb000a    ; 00534: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1444    ; 00538: tensor_load_to_lds s[68:71], s[20:27]
    dd 0x7e000000    ; 00544: v_nop
    dd 0x8b08517e    ; 00548: s_and_b32 s8, exec_lo, s81
    dd 0x98088081    ; 0054c: s_cselect_b32 s8, 1, 0
    dd 0xbf078108    ; 00550: s_cmp_lg_u32 s8, 1
    dd 0xbe8800c1    ; 00554: s_mov_b32 s8, -1
    dd 0xbfa20010    ; 00558: s_cbranch_scc1 16
    dd 0xa9c6ff4e, 0x00002000    ; 0055c: s_add_nc_u64 s[70:71], s[78:79], 0x2000
    dd 0x8c45ff09, 0x00010000    ; 00564: s_or_b32 s69, s9, 0x10000
    dd 0x8b08ff47, 0x01ffffff    ; 0056c: s_and_b32 s8, s71, 0x1ffffff
    dd 0xbec40081    ; 00574: s_mov_b32 s68, 1
    dd 0x8c47ff08, 0x80000000    ; 00578: s_or_b32 s71, s8, 0x80000000
    dd 0xbe880080    ; 00580: s_mov_b32 s8, 0
    dd 0x7e000000    ; 00584: v_nop
    dd 0xbfcb000a    ; 00588: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0044    ; 0058c: tensor_load_to_lds s[68:71], s[0:7]
    dd 0x7e000000    ; 00598: v_nop
    dd 0x8b087e08    ; 0059c: s_and_b32 s8, s8, exec_lo
    dd 0x98088081    ; 005a0: s_cselect_b32 s8, 1, 0
    dd 0xbea80081    ; 005a4: s_mov_b32 s40, 1
    dd 0xbf078108    ; 005a8: s_cmp_lg_u32 s8, 1
    dd 0xbfa20012    ; 005ac: s_cbranch_scc1 18
    dd 0x8b087e52    ; 005b0: s_and_b32 s8, s82, exec_lo
    dd 0x98088081    ; 005b4: s_cselect_b32 s8, 1, 0
    dd 0xbf078108    ; 005b8: s_cmp_lg_u32 s8, 1
    dd 0xbfa2000e    ; 005bc: s_cbranch_scc1 14
    dd 0xa9c6ff0a, 0x00000200    ; 005c0: s_add_nc_u64 s[70:71], s[10:11], 0x200
    dd 0x8145ff29, 0x00028800    ; 005c8: s_add_co_i32 s69, s41, 0x28800
    dd 0x8b08ff47, 0x01ffffff    ; 005d0: s_and_b32 s8, s71, 0x1ffffff
    dd 0xbec40081    ; 005d8: s_mov_b32 s68, 1
    dd 0x8c47ff08, 0x80000000    ; 005dc: s_or_b32 s71, s8, 0x80000000
    dd 0xbfcb000a    ; 005e4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1444    ; 005e8: tensor_load_to_lds s[68:71], s[20:27]
    dd 0x7e000000    ; 005f4: v_nop
    dd 0xcf212080, 0x0000008f, 0x9340006a    ; 005f8: v_dual_mov_b32 v106, 0 :: v_dual_bitop2_b32 v147, 15, v0 bitop3:0x40
    dd 0x3730009f    ; 00604: v_and_b32_e32 v152, 31, v0
    dd 0x372c0090    ; 00608: v_and_b32_e32 v150, 16, v0
    dd 0xa9c6ff4e, 0x00003000    ; 0060c: s_add_nc_u64 s[70:71], s[78:79], 0x3000
    dd 0x85088631    ; 00614: s_lshr_b32 s8, s49, 6
    dd 0xcf21216a, 0x00000021, 0x9754936b    ; 00618: v_dual_mov_b32 v107, v106 :: v_dual_bitop2_b32 v151, s33, v147 bitop3:0x54
    dd 0xcf448084, 0x0098016a, 0x6c000092    ; 00624: v_dual_lshlrev_b32 v146, 4, v152 :: v_dual_mov_b32 v108, v106
    dd 0x8b24ff47, 0x01ffffff    ; 00630: s_and_b32 s36, s71, 0x1ffffff
    dd 0xa9caff0a, 0x00000300    ; 00638: s_add_nc_u64 s[74:75], s[10:11], 0x300
    dd 0xd60b0001, 0x0659ff97, 0x00000110    ; 00640: v_mad_u32_u24 v1, v151, 0x110, v150
    dd 0x8c47ff24, 0x80000000    ; 0064c: s_or_b32 s71, s36, 0x80000000
    dd 0xb02401e0    ; 00654: s_movk_i32 s36, 0x1e0
    dd 0xd656009a, 0x06491c08    ; 00658: v_lshl_or_b32 v154, s8, 14, v146
    dd 0xd60b009b, 0x03fc4997, 0x00031000    ; 00660: v_mad_u32_u24 v155, v151, s36, 0x31000
    dd 0xbea400ff, 0x00020000    ; 0066c: s_mov_b32 s36, 0x20000
    dd 0xcf21216a, 0x00000024, 0x9954016d    ; 00674: v_dual_mov_b32 v109, v106 :: v_dual_bitop2_b32 v153, s36, v1 bitop3:0x54
    dd 0xca10016a, 0x6e6e016a    ; 00680: v_dual_mov_b32 v110, v106 :: v_dual_mov_b32 v111, v106
    dd 0xca10016a, 0x7070016a    ; 00688: v_dual_mov_b32 v112, v106 :: v_dual_mov_b32 v113, v106
    dd 0xca10016a, 0x8a8a016a    ; 00690: v_dual_mov_b32 v138, v106 :: v_dual_mov_b32 v139, v106
    dd 0xca10016a, 0x8c8c016a    ; 00698: v_dual_mov_b32 v140, v106 :: v_dual_mov_b32 v141, v106
    dd 0xca10016a, 0x8e8e016a    ; 006a0: v_dual_mov_b32 v142, v106 :: v_dual_mov_b32 v143, v106
    dd 0xca10016a, 0x9090016a    ; 006a8: v_dual_mov_b32 v144, v106 :: v_dual_mov_b32 v145, v106
    dd 0xca10016a, 0x8282016a    ; 006b0: v_dual_mov_b32 v130, v106 :: v_dual_mov_b32 v131, v106
    dd 0xca10016a, 0x8484016a    ; 006b8: v_dual_mov_b32 v132, v106 :: v_dual_mov_b32 v133, v106
    dd 0xca10016a, 0x8686016a    ; 006c0: v_dual_mov_b32 v134, v106 :: v_dual_mov_b32 v135, v106
    dd 0xca10016a, 0x8888016a    ; 006c8: v_dual_mov_b32 v136, v106 :: v_dual_mov_b32 v137, v106
    dd 0xca10016a, 0x7a7a016a    ; 006d0: v_dual_mov_b32 v122, v106 :: v_dual_mov_b32 v123, v106
    dd 0xca10016a, 0x7c7c016a    ; 006d8: v_dual_mov_b32 v124, v106 :: v_dual_mov_b32 v125, v106
    dd 0xca10016a, 0x7e7e016a    ; 006e0: v_dual_mov_b32 v126, v106 :: v_dual_mov_b32 v127, v106
    dd 0xca10016a, 0x8080016a    ; 006e8: v_dual_mov_b32 v128, v106 :: v_dual_mov_b32 v129, v106
    dd 0xca10016a, 0x7272016a    ; 006f0: v_dual_mov_b32 v114, v106 :: v_dual_mov_b32 v115, v106
    dd 0xca10016a, 0x7474016a    ; 006f8: v_dual_mov_b32 v116, v106 :: v_dual_mov_b32 v117, v106
    dd 0xca10016a, 0x7676016a    ; 00700: v_dual_mov_b32 v118, v106 :: v_dual_mov_b32 v119, v106
    dd 0xca10016a, 0x7878016a    ; 00708: v_dual_mov_b32 v120, v106 :: v_dual_mov_b32 v121, v106
    dd 0xca10016a, 0x6262016a    ; 00710: v_dual_mov_b32 v98, v106 :: v_dual_mov_b32 v99, v106
    dd 0xca10016a, 0x6464016a    ; 00718: v_dual_mov_b32 v100, v106 :: v_dual_mov_b32 v101, v106
    dd 0xca10016a, 0x6666016a    ; 00720: v_dual_mov_b32 v102, v106 :: v_dual_mov_b32 v103, v106
    dd 0xca10016a, 0x6868016a    ; 00728: v_dual_mov_b32 v104, v106 :: v_dual_mov_b32 v105, v106
    dd 0xca10016a, 0x5a5a016a    ; 00730: v_dual_mov_b32 v90, v106 :: v_dual_mov_b32 v91, v106
    dd 0xca10016a, 0x5c5c016a    ; 00738: v_dual_mov_b32 v92, v106 :: v_dual_mov_b32 v93, v106
    dd 0xca10016a, 0x5e5e016a    ; 00740: v_dual_mov_b32 v94, v106 :: v_dual_mov_b32 v95, v106
    dd 0xca10016a, 0x6060016a    ; 00748: v_dual_mov_b32 v96, v106 :: v_dual_mov_b32 v97, v106
    dd 0xca10016a, 0x5252016a    ; 00750: v_dual_mov_b32 v82, v106 :: v_dual_mov_b32 v83, v106
    dd 0xca10016a, 0x5454016a    ; 00758: v_dual_mov_b32 v84, v106 :: v_dual_mov_b32 v85, v106
    dd 0xca10016a, 0x5656016a    ; 00760: v_dual_mov_b32 v86, v106 :: v_dual_mov_b32 v87, v106
    dd 0xca10016a, 0x5858016a    ; 00768: v_dual_mov_b32 v88, v106 :: v_dual_mov_b32 v89, v106
    dd 0x85108810    ; 00770: s_lshr_b32 s16, s16, 8
    dd 0xbfcb0002    ; 00774: s_wait_tensorcnt 0x2
    dd 0x8b26ff4b, 0x01ffffff    ; 00778: s_and_b32 s38, s75, 0x1ffffff
    dd 0x9653ff08, 0x000003c0    ; 00780: s_mul_i32 s83, s8, 0x3c0
    dd 0x8c4bff26, 0x80000000    ; 00788: s_or_b32 s75, s38, 0x80000000
    dd 0x8124c110    ; 00790: s_add_co_i32 s36, s16, -1
    dd 0xbec40081    ; 00794: s_mov_b32 s68, 1
    dd 0xbec80081    ; 00798: s_mov_b32 s72, 1
    dd 0x8153ff53, 0x00038800    ; 0079c: s_add_co_i32 s83, s83, 0x38800
    dd 0xbed60083    ; 007a4: s_mov_b32 s86, 3
    dd 0xbea70080    ; 007a8: s_mov_b32 s39, 0
    dd 0xbea60080    ; 007ac: s_mov_b32 s38, 0
    dd 0xbed40080    ; 007b0: s_mov_b32 s84, 0
    dd 0xbe804ec1    ; 007b4: s_barrier_signal -1
    dd 0xbfa00010    ; 007b8: s_branch 16
    dd 0xbe804ec1    ; 007bc: s_barrier_signal -1
    dd 0xbfc60000    ; 007c0: s_wait_dscnt 0x0
    dd 0xcc350000, 0x02023501, 0xcc33007a, 0x05ea4532    ; 007c4: v_wmma_scale_f32_16x16x128_f8f6f4 v[122:129], v[50:65], v[34:49], v[122:129], v1, v26
    dd 0x81268155    ; 007d4: s_add_co_i32 s38, s85, 1
    dd 0xbed60055    ; 007d8: s_mov_b32 s86, s85
    dd 0xbf078426    ; 007dc: s_cmp_lg_u32 s38, 4
    dd 0x98268026    ; 007e0: s_cselect_b32 s38, s38, 0
    dd 0xbf061054    ; 007e4: s_cmp_eq_u32 s84, s16
    dd 0xcc350000, 0x02023701, 0xcc330052, 0x054a1532    ; 007e8: v_wmma_scale_f32_16x16x128_f8f6f4 v[82:89], v[50:65], v[10:25], v[82:89], v1, v27
    dd 0xbfa20142    ; 007f8: s_cbranch_scc1 322
    dd 0xbf078054    ; 007fc: s_cmp_lg_u32 s84, 0
    dd 0xbf94ffff    ; 00800: s_barrier_wait 0xffff
    dd 0x982980c1    ; 00804: s_cselect_b32 s41, -1, 0
    dd 0xbed50026    ; 00808: s_mov_b32 s85, s38
    dd 0x8b6a297e    ; 0080c: s_and_b32 vcc_lo, exec_lo, s41
    dd 0xbeaa00c1    ; 00810: s_mov_b32 s42, -1
    dd 0xbfa30006    ; 00814: s_cbranch_vccz 6
    dd 0x8b267e50    ; 00818: s_and_b32 s38, s80, exec_lo
    dd 0x98268081    ; 0081c: s_cselect_b32 s38, 1, 0
    dd 0xbf078126    ; 00820: s_cmp_lg_u32 s38, 1
    dd 0xbfa20001    ; 00824: s_cbranch_scc1 1
    dd 0xbe804ec3    ; 00828: s_barrier_signal -3
    dd 0xbeaa0080    ; 0082c: s_mov_b32 s42, 0
    dd 0x81268354    ; 00830: s_add_co_i32 s38, s84, 3
    dd 0x8b2a7e2a    ; 00834: s_and_b32 s42, s42, exec_lo
    dd 0x982a8081    ; 00838: s_cselect_b32 s42, 1, 0
    dd 0xbf07812a    ; 0083c: s_cmp_lg_u32 s42, 1
    dd 0xbfa2001d    ; 00840: s_cbranch_scc1 29
    dd 0xbf091026    ; 00844: s_cmp_ge_u32 s38, s16
    dd 0xbfa2001b    ; 00848: s_cbranch_scc1 27
    dd 0x8b6a517e    ; 0084c: s_and_b32 vcc_lo, exec_lo, s81
    dd 0xbeaa00c1    ; 00850: s_mov_b32 s42, -1
    dd 0xbfa30008    ; 00854: s_cbranch_vccz 8
    dd 0x842a8f56    ; 00858: s_lshl_b32 s42, s86, 15
    dd 0x8c452a09    ; 0085c: s_or_b32 s69, s9, s42
    dd 0xbeaa0080    ; 00860: s_mov_b32 s42, 0
    dd 0xbfcb000a    ; 00864: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0044    ; 00868: tensor_load_to_lds s[68:71], s[0:7]
    dd 0x7e000000    ; 00874: v_nop
    dd 0x8b2a7e2a    ; 00878: s_and_b32 s42, s42, exec_lo
    dd 0x982a8081    ; 0087c: s_cselect_b32 s42, 1, 0
    dd 0xbf07812a    ; 00880: s_cmp_lg_u32 s42, 1
    dd 0xbfa2000c    ; 00884: s_cbranch_scc1 12
    dd 0x8b2a7e52    ; 00888: s_and_b32 s42, s82, exec_lo
    dd 0x982a8081    ; 0088c: s_cselect_b32 s42, 1, 0
    dd 0xbf07812a    ; 00890: s_cmp_lg_u32 s42, 1
    dd 0xbfa20008    ; 00894: s_cbranch_scc1 8
    dd 0x962aff56, 0x00004400    ; 00898: s_mul_i32 s42, s86, 0x4400
    dd 0x81492a25    ; 008a0: s_add_co_i32 s73, s37, s42
    dd 0xbfcb000a    ; 008a4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1448    ; 008a8: tensor_load_to_lds s[72:75], s[20:27]
    dd 0x7e000000    ; 008b4: v_nop
    dd 0xd635009d, 0x0665fe55, 0x00004400    ; 008b8: v_mad_u32 v157, s85, 0x4400, v153
    dd 0x842a8354    ; 008c4: s_lshl_b32 s42, s84, 3
    dd 0xbf0a1026    ; 008c8: s_cmp_lt_u32 s38, s16
    dd 0xd646009c, 0x06691e55    ; 008cc: v_lshl_add_u32 v156, s85, 15, v154
    dd 0x984580c1    ; 008d4: s_cselect_b32 s69, -1, 0
    dd 0x81492a53    ; 008d8: s_add_co_i32 s73, s83, s42
    dd 0xca200049, 0x019f362a    ; 008dc: v_dual_mov_b32 v1, s73 :: v_dual_add_nc_u32 v158, s42, v155
    dd 0xdbfc0000, 0x1200009d    ; 008e4: ds_load_b128 v[18:21], v157
    dd 0xdbfc0020, 0x1600009d    ; 008ec: ds_load_b128 v[22:25], v157 offset:32
    dd 0xd8e01e00, 0x9400009e    ; 008f4: ds_load_2addr_stride64_b32 v[148:149], v158 offset1:30
    dd 0xdbfc0000, 0x3200009c    ; 008fc: ds_load_b128 v[50:53], v156
    dd 0xdbfc0200, 0x3600009c    ; 00904: ds_load_b128 v[54:57], v156 offset:512
    dd 0xd8d80000, 0x42000001    ; 0090c: ds_load_b32 v66, v1
    dd 0xdbfc0400, 0x3a00009c    ; 00914: ds_load_b128 v[58:61], v156 offset:1024
    dd 0xdbfc0600, 0x3e00009c    ; 0091c: ds_load_b128 v[62:65], v156 offset:1536
    dd 0xdbfc0040, 0x1a00009d    ; 00924: ds_load_b128 v[26:29], v157 offset:64
    dd 0xdbfc0060, 0x1e00009d    ; 0092c: ds_load_b128 v[30:33], v157 offset:96
    dd 0xdbfc1100, 0x0200009d    ; 00934: ds_load_b128 v[2:5], v157 offset:4352
    dd 0xdbfc1120, 0x0600009d    ; 0093c: ds_load_b128 v[6:9], v157 offset:4384
    dd 0xdbfc1140, 0x0a00009d    ; 00944: ds_load_b128 v[10:13], v157 offset:4416
    dd 0xdbfc1160, 0x0e00009d    ; 0094c: ds_load_b128 v[14:17], v157 offset:4448
    dd 0x8b29297e    ; 00954: s_and_b32 s41, exec_lo, s41
    dd 0x98298081    ; 00958: s_cselect_b32 s41, 1, 0
    dd 0xbfc60008    ; 0095c: s_wait_dscnt 0x8
    dd 0xdbfc1600, 0x2e00009c    ; 00960: ds_load_b128 v[46:49], v156 offset:5632
    dd 0xdbfc1400, 0x2a00009c    ; 00968: ds_load_b128 v[42:45], v156 offset:5120
    dd 0xd8d80000, 0x01000001    ; 00970: ds_load_b32 v1, v1
    dd 0xdbfc1200, 0x2600009c    ; 00978: ds_load_b128 v[38:41], v156 offset:4608
    dd 0xdbfc1000, 0x2200009c    ; 00980: ds_load_b128 v[34:37], v156 offset:4096
    dd 0xbfc60009    ; 00988: s_wait_dscnt 0x9
    dd 0xcc350000, 0x02032942, 0xcc33006a, 0x05aa2532    ; 0098c: v_wmma_scale_f32_16x16x128_f8f6f4 v[106:113], v[50:65], v[18:33], v[106:113], v66, v148
    dd 0xbf078129    ; 0099c: s_cmp_lg_u32 s41, 1
    dd 0xbfc60002    ; 009a0: s_wait_dscnt 0x2
    dd 0xcc350000, 0x02032b42, 0xcc330072, 0x05ca0532    ; 009a4: v_wmma_scale_f32_16x16x128_f8f6f4 v[114:121], v[50:65], v[2:17], v[114:121], v66, v149
    dd 0xbfa2002c    ; 009b4: s_cbranch_scc1 44
    dd 0x8b297e45    ; 009b8: s_and_b32 s41, s69, exec_lo
    dd 0x98298081    ; 009bc: s_cselect_b32 s41, 1, 0
    dd 0xbf94fffd    ; 009c0: s_barrier_wait 0xfffd
    dd 0xbf078129    ; 009c4: s_cmp_lg_u32 s41, 1
    dd 0xbfa20027    ; 009c8: s_cbranch_scc1 39
    dd 0x8b29517e    ; 009cc: s_and_b32 s41, exec_lo, s81
    dd 0x98298081    ; 009d0: s_cselect_b32 s41, 1, 0
    dd 0xbf078129    ; 009d4: s_cmp_lg_u32 s41, 1
    dd 0xbea900c1    ; 009d8: s_mov_b32 s41, -1
    dd 0xbfa2000d    ; 009dc: s_cbranch_scc1 13
    dd 0x84aa8c26    ; 009e0: s_lshl_b64 s[42:43], s[38:39], 12
    dd 0x84298f56    ; 009e4: s_lshl_b32 s41, s86, 15
    dd 0xa9aa4e2a    ; 009e8: s_add_nc_u64 s[42:43], s[42:43], s[78:79]
    dd 0x8c292909    ; 009ec: s_or_b32 s41, s9, s41
    dd 0x8b2bff2b, 0x01ffffff    ; 009f0: s_and_b32 s43, s43, 0x1ffffff
    dd 0xbeab129f    ; 009f8: s_bitset1_b32 s43, 31
    dd 0xbfcb000a    ; 009fc: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0028    ; 00a00: tensor_load_to_lds s[40:43], s[0:7]
    dd 0x7e000000    ; 00a0c: v_nop
    dd 0xbea90080    ; 00a10: s_mov_b32 s41, 0
    dd 0x8b297e29    ; 00a14: s_and_b32 s41, s41, exec_lo
    dd 0x98298081    ; 00a18: s_cselect_b32 s41, 1, 0
    dd 0xbf078129    ; 00a1c: s_cmp_lg_u32 s41, 1
    dd 0xbfa20011    ; 00a20: s_cbranch_scc1 17
    dd 0x8b297e52    ; 00a24: s_and_b32 s41, s82, exec_lo
    dd 0x98298081    ; 00a28: s_cselect_b32 s41, 1, 0
    dd 0xbf078129    ; 00a2c: s_cmp_lg_u32 s41, 1
    dd 0xbfa2000d    ; 00a30: s_cbranch_scc1 13
    dd 0x84aa8826    ; 00a34: s_lshl_b64 s[42:43], s[38:39], 8
    dd 0x9629ff56, 0x00004400    ; 00a38: s_mul_i32 s41, s86, 0x4400
    dd 0xa9aa0a2a    ; 00a40: s_add_nc_u64 s[42:43], s[42:43], s[10:11]
    dd 0x81292925    ; 00a44: s_add_co_i32 s41, s37, s41
    dd 0x8b2bff2b, 0x01ffffff    ; 00a48: s_and_b32 s43, s43, 0x1ffffff
    dd 0xbeab129f    ; 00a50: s_bitset1_b32 s43, 31
    dd 0xbfcb000a    ; 00a54: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1428    ; 00a58: tensor_load_to_lds s[40:43], s[20:27]
    dd 0x7e000000    ; 00a64: v_nop
    dd 0xcf210049, 0x00000084, 0x9e009ea0    ; 00a68: v_dual_mov_b32 v160, s73 :: v_dual_add_nc_u32 v158, 4, v158
    dd 0xbfc60000    ; 00a74: s_wait_dscnt 0x0
    dd 0xcc350000, 0x02032901, 0xcc33008a, 0x062a2522    ; 00a78: v_wmma_scale_f32_16x16x128_f8f6f4 v[138:145], v[34:49], v[18:33], v[138:145], v1, v148
    dd 0xdbfc2200, 0x3600009c    ; 00a88: ds_load_b128 v[54:57], v156 offset:8704
    dd 0xdbfc2000, 0x3200009c    ; 00a90: ds_load_b128 v[50:53], v156 offset:8192
    dd 0x81548154    ; 00a98: s_add_co_i32 s84, s84, 1
    dd 0xd8d801e0, 0x9f0000a0    ; 00a9c: ds_load_b32 v159, v160 offset:480
    dd 0xdbfc2600, 0x3e00009c    ; 00aa4: ds_load_b128 v[62:65], v156 offset:9728
    dd 0xdbfc2400, 0x3a00009c    ; 00aac: ds_load_b128 v[58:61], v156 offset:9216
    dd 0xbf091054    ; 00ab4: s_cmp_ge_u32 s84, s16
    dd 0xbfc60002    ; 00ab8: s_wait_dscnt 0x2
    dd 0xcc350000, 0x02032b01, 0xcc330062, 0x058a0522    ; 00abc: v_wmma_scale_f32_16x16x128_f8f6f4 v[98:105], v[34:49], v[2:17], v[98:105], v1, v149
    dd 0xd8d801e0, 0x010000a0    ; 00acc: ds_load_b32 v1, v160 offset:480
    dd 0xdbfc3600, 0x4e00009c    ; 00ad4: ds_load_b128 v[78:81], v156 offset:13824
    dd 0xdbfc3400, 0x4a00009c    ; 00adc: ds_load_b128 v[74:77], v156 offset:13312
    dd 0xdbfc3200, 0x4600009c    ; 00ae4: ds_load_b128 v[70:73], v156 offset:12800
    dd 0xdbfc3000, 0x4200009c    ; 00aec: ds_load_b128 v[66:69], v156 offset:12288
    dd 0xbfc60004    ; 00af4: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0203299f, 0xcc330082, 0x060a2532    ; 00af8: v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[50:65], v[18:33], v[130:137], v159, v148
    dd 0xbfc60000    ; 00b08: s_wait_dscnt 0x0
    dd 0xcc350000, 0x02032901, 0xcc33007a, 0x05ea2542    ; 00b0c: v_wmma_scale_f32_16x16x128_f8f6f4 v[122:129], v[66:81], v[18:33], v[122:129], v1, v148
    dd 0xd8d80004, 0x1c0000a0    ; 00b1c: ds_load_b32 v28, v160 offset:4
    dd 0xd8e01e00, 0x1a00009e    ; 00b24: ds_load_2addr_stride64_b32 v[26:27], v158 offset1:30
    dd 0xdbfc11e0, 0x1600009d    ; 00b2c: ds_load_b128 v[22:25], v157 offset:4576
    dd 0xdbfc11c0, 0x1200009d    ; 00b34: ds_load_b128 v[18:21], v157 offset:4544
    dd 0xcc350000, 0x02032b9f, 0xcc33005a, 0x056a0532    ; 00b3c: v_wmma_scale_f32_16x16x128_f8f6f4 v[90:97], v[50:65], v[2:17], v[90:97], v159, v149
    dd 0xdbfc0e00, 0x3e00009c    ; 00b4c: ds_load_b128 v[62:65], v156 offset:3584
    dd 0xdbfc0c00, 0x3a00009c    ; 00b54: ds_load_b128 v[58:61], v156 offset:3072
    dd 0xdbfc0a00, 0x3600009c    ; 00b5c: ds_load_b128 v[54:57], v156 offset:2560
    dd 0xdbfc0800, 0x3200009c    ; 00b64: ds_load_b128 v[50:53], v156 offset:2048
    dd 0xdbfc00e0, 0x2e00009d    ; 00b6c: ds_load_b128 v[46:49], v157 offset:224
    dd 0xdbfc00c0, 0x2a00009d    ; 00b74: ds_load_b128 v[42:45], v157 offset:192
    dd 0xdbfc0080, 0x2200009d    ; 00b7c: ds_load_b128 v[34:37], v157 offset:128
    dd 0xdbfc00a0, 0x2600009d    ; 00b84: ds_load_b128 v[38:41], v157 offset:160
    dd 0xcc350000, 0x02032b01, 0xcc330052, 0x054a0542    ; 00b8c: v_wmma_scale_f32_16x16x128_f8f6f4 v[82:89], v[66:81], v[2:17], v[82:89], v1, v149
    dd 0xdbfc11a0, 0x0e00009d    ; 00b9c: ds_load_b128 v[14:17], v157 offset:4512
    dd 0xdbfc1180, 0x0a00009d    ; 00ba4: ds_load_b128 v[10:13], v157 offset:4480
    dd 0xbfc6000d    ; 00bac: s_wait_dscnt 0xd
    dd 0xd8d80004, 0x010000a0    ; 00bb0: ds_load_b32 v1, v160 offset:4
    dd 0xdbfc1e00, 0x4600009c    ; 00bb8: ds_load_b128 v[70:73], v156 offset:7680
    dd 0xdbfc1c00, 0x4200009c    ; 00bc0: ds_load_b128 v[66:69], v156 offset:7168
    dd 0xbfc60005    ; 00bc8: s_wait_dscnt 0x5
    dd 0xcc350000, 0x0202351c, 0xcc33006a, 0x05aa4532    ; 00bcc: v_wmma_scale_f32_16x16x128_f8f6f4 v[106:113], v[50:65], v[34:49], v[106:113], v28, v26
    dd 0xbfc60003    ; 00bdc: s_wait_dscnt 0x3
    dd 0xcc350000, 0x0202371c, 0xcc330072, 0x05ca1532    ; 00be0: v_wmma_scale_f32_16x16x128_f8f6f4 v[114:121], v[50:65], v[10:25], v[114:121], v28, v27
    dd 0xdbfc1a00, 0x3e00009c    ; 00bf0: ds_load_b128 v[62:65], v156 offset:6656
    dd 0xdbfc1800, 0x3a00009c    ; 00bf8: ds_load_b128 v[58:61], v156 offset:6144
    dd 0xbfc60004    ; 00c00: s_wait_dscnt 0x4
    dd 0xd8d801e4, 0x020000a0    ; 00c04: ds_load_b32 v2, v160 offset:484
    dd 0xdbfc2e00, 0x4e00009c    ; 00c0c: ds_load_b128 v[78:81], v156 offset:11776
    dd 0xdbfc2c00, 0x4a00009c    ; 00c14: ds_load_b128 v[74:77], v156 offset:11264
    dd 0xbfc60003    ; 00c1c: s_wait_dscnt 0x3
    dd 0xcc350000, 0x02023501, 0xcc33008a, 0x062a453a    ; 00c20: v_wmma_scale_f32_16x16x128_f8f6f4 v[138:145], v[58:73], v[34:49], v[138:145], v1, v26
    dd 0xcc350000, 0x02023701, 0xcc330062, 0x058a153a    ; 00c30: v_wmma_scale_f32_16x16x128_f8f6f4 v[98:105], v[58:73], v[10:25], v[98:105], v1, v27
    dd 0xdbfc2a00, 0x4600009c    ; 00c40: ds_load_b128 v[70:73], v156 offset:10752
    dd 0xdbfc2800, 0x4200009c    ; 00c48: ds_load_b128 v[66:69], v156 offset:10240
    dd 0xbfc60004    ; 00c50: s_wait_dscnt 0x4
    dd 0xd8d801e4, 0x010000a0    ; 00c54: ds_load_b32 v1, v160 offset:484
    dd 0xdbfc3e00, 0x3e00009c    ; 00c5c: ds_load_b128 v[62:65], v156 offset:15872
    dd 0xdbfc3c00, 0x3a00009c    ; 00c64: ds_load_b128 v[58:61], v156 offset:15360
    dd 0xdbfc3a00, 0x3600009c    ; 00c6c: ds_load_b128 v[54:57], v156 offset:14848
    dd 0xdbfc3800, 0x3200009c    ; 00c74: ds_load_b128 v[50:53], v156 offset:14336
    dd 0xbfc60004    ; 00c7c: s_wait_dscnt 0x4
    dd 0xcc350000, 0x02023502, 0xcc330082, 0x060a4542    ; 00c80: v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[66:81], v[34:49], v[130:137], v2, v26
    dd 0xbfc60000    ; 00c90: s_wait_dscnt 0x0
    dd 0xcc350000, 0x02023702, 0xcc33005a, 0x056a1542    ; 00c94: v_wmma_scale_f32_16x16x128_f8f6f4 v[90:97], v[66:81], v[10:25], v[90:97], v2, v27
    dd 0xbfa2fec6    ; 00ca4: s_cbranch_scc1 65222
    dd 0x8b297e45    ; 00ca8: s_and_b32 s41, s69, exec_lo
    dd 0x98262426    ; 00cac: s_cselect_b32 s38, s38, s36
    dd 0xbea900c1    ; 00cb0: s_mov_b32 s41, -1
    dd 0x81a65426    ; 00cb4: s_sub_co_i32 s38, s38, s84
    dd 0xbf088126    ; 00cb8: s_cmp_gt_u32 s38, 1
    dd 0xbfa2000b    ; 00cbc: s_cbranch_scc1 11
    dd 0xbf068126    ; 00cc0: s_cmp_eq_u32 s38, 1
    dd 0xbea600c1    ; 00cc4: s_mov_b32 s38, -1
    dd 0xbfa20002    ; 00cc8: s_cbranch_scc1 2
    dd 0xbea60080    ; 00ccc: s_mov_b32 s38, 0
    dd 0xbfcb0000    ; 00cd0: s_wait_tensorcnt 0x0
    dd 0x8b267e26    ; 00cd4: s_and_b32 s38, s38, exec_lo
    dd 0x98268081    ; 00cd8: s_cselect_b32 s38, 1, 0
    dd 0xbf078126    ; 00cdc: s_cmp_lg_u32 s38, 1
    dd 0xbfa20001    ; 00ce0: s_cbranch_scc1 1
    dd 0xbfcb0001    ; 00ce4: s_wait_tensorcnt 0x1
    dd 0xbea90080    ; 00ce8: s_mov_b32 s41, 0
    dd 0x8b267e29    ; 00cec: s_and_b32 s38, s41, exec_lo
    dd 0x98268081    ; 00cf0: s_cselect_b32 s38, 1, 0
    dd 0xbf078126    ; 00cf4: s_cmp_lg_u32 s38, 1
    dd 0xbfa2feb0    ; 00cf8: s_cbranch_scc1 65200
    dd 0xbfcb0002    ; 00cfc: s_wait_tensorcnt 0x2
    dd 0xbfa0feae    ; 00d00: s_branch 65198
    dd 0xbf068080    ; 00d04: s_cmp_eq_u32 0, 0
    dd 0xbfcb0000    ; 00d08: s_wait_tensorcnt 0x0
    dd 0xbe804fc1    ; 00d0c: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 00d10: s_barrier_wait 0xffff
    dd 0x98008081    ; 00d14: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 00d18: s_cmp_lg_u32 s0, 1
    dd 0xbfa20001    ; 00d1c: s_cbranch_scc1 1
    dd 0xbe804ec3    ; 00d20: s_barrier_signal -3
    dd 0xbf94fffd    ; 00d24: s_barrier_wait 0xfffd
    dd 0xbe804ec1    ; 00d28: s_barrier_signal -1
    dd 0x8b6a2f7e    ; 00d2c: s_and_b32 vcc_lo, exec_lo, s47
    dd 0xbf94ffff    ; 00d30: s_barrier_wait 0xffff
    dd 0xbfa30f74    ; 00d34: s_cbranch_vccz 3956
    dd 0xbf08bf12    ; 00d38: s_cmp_gt_u32 s18, 63
    dd 0x32033084    ; 00d3c: v_lshrrev_b32_e32 v1, 4, v152
    dd 0x980680c1    ; 00d40: s_cselect_b32 s6, -1, 0
    dd 0xbf0ac012    ; 00d44: s_cmp_lt_u32 s18, 64
    dd 0x980480c1    ; 00d48: s_cselect_b32 s4, -1, 0
    dd 0x8b05ff31, 0xffffffc0    ; 00d4c: s_and_b32 s5, s49, 0xffffffc0
    dd 0xbf078030    ; 00d54: s_cmp_lg_u32 s48, 0
    dd 0xbfa10f6d    ; 00d58: s_cbranch_scc0 3949
    dd 0x8b01c230    ; 00d5c: s_and_b32 s1, s48, -2
    dd 0x8100052e    ; 00d60: s_add_co_i32 s0, s46, s5
    dd 0xbf078201    ; 00d64: s_cmp_lg_u32 s1, 2
    dd 0xbe8100c1    ; 00d68: s_mov_b32 s1, -1
    dd 0xbfa1066c    ; 00d6c: s_cbranch_scc0 1644
    dd 0xbf078130    ; 00d70: s_cmp_lg_u32 s48, 1
    dd 0xbfa20669    ; 00d74: s_cbranch_scc1 1641
    dd 0xbf10803c    ; 00d78: s_cmp_eq_u64 s[60:61], 0
    dd 0xbe820180    ; 00d7c: s_mov_b64 s[2:3], 0
    dd 0xbfa20003    ; 00d80: s_cbranch_scc1 3
    dd 0xaa82322c    ; 00d84: s_mul_u64 s[2:3], s[44:45], s[50:51]
    dd 0x84828202    ; 00d88: s_lshl_b64 s[2:3], s[2:3], 2
    dd 0xa982023c    ; 00d8c: s_add_nc_u64 s[2:3], s[60:61], s[2:3]
    dd 0x7e000000    ; 00d90: v_nop
    dd 0x7e000000    ; 00d94: v_nop
    dd 0x7e000000    ; 00d98: v_nop
    dd 0xcf452083, 0x00010022, 0x0254970c    ; 00d9c: v_dual_lshlrev_b32 v12, 3, v1 :: v_dual_bitop2_b32 v2, s34, v151 bitop3:0x54
    dd 0xbf118002    ; 00da8: s_cmp_lg_u64 s[2:3], 0
    dd 0xbe810080    ; 00dac: s_mov_b32 s1, 0
    dd 0xd656000e, 0x06590e08    ; 00db0: v_lshl_or_b32 v14, s8, 7, v150
    dd 0x7c98040e    ; 00db8: v_cmp_gt_u32_e32 vcc_lo, s14, v2
    dd 0x980780c1    ; 00dbc: s_cselect_b32 s7, -1, 0
    dd 0x848a8200    ; 00dc0: s_lshl_b64 s[10:11], s[0:1], 2
    dd 0xa9820a02    ; 00dc4: s_add_nc_u64 s[2:3], s[2:3], s[10:11]
    dd 0x8c096a06    ; 00dc8: s_or_b32 s9, s6, vcc_lo
    dd 0xbe812009    ; 00dcc: s_and_saveexec_b32 s1, s9
    dd 0xbfa501e0    ; 00dd0: s_cbranch_execz 480
    dd 0xd6fa0002, 0x02002302    ; 00dd4: v_mad_nc_u64_u32 v[2:3], v2, s17, 0
    dd 0x7e083b6c    ; 00ddc: v_mov_b64_e32 v[4:5], v[108:109]
    dd 0x7e0c3b6e    ; 00de0: v_mov_b64_e32 v[6:7], v[110:111]
    dd 0x7e103b70    ; 00de4: v_mov_b64_e32 v[8:9], v[112:113]
    dd 0x8b097e07    ; 00de8: s_and_b32 s9, s7, exec_lo
    dd 0x98098081    ; 00dec: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 00df0: s_cmp_lg_u32 s9, 1
    dd 0xd652000a, 0x00090502    ; 00df4: v_lshl_add_u64 v[10:11], v[2:3], 2, s[2:3]
    dd 0x7e043b6a    ; 00dfc: v_mov_b64_e32 v[2:3], v[106:107]
    dd 0xbfa20015    ; 00e00: s_cbranch_scc1 21
    dd 0xca220080, 0x03021882    ; 00e04: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v12
    dd 0x500c050a    ; 00e0c: v_add_nc_u64_e32 v[6:7], v[10:11], v[2:3]
    dd 0xbf850001    ; 00e10: s_clause 0x1
    dd 0xee05c07c, 0x00000002, 0x00001006    ; 00e14: global_load_b128 v[2:5], v[6:7], off offset:16
    dd 0xee05c07c, 0x00000010, 0x00000006    ; 00e20: global_load_b128 v[16:19], v[6:7], off
    dd 0xbfc00001    ; 00e2c: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 00e30: s_wait_xcnt 0x0
    dd 0xcc294006, 0x1a02056e    ; 00e34: v_pk_add_f32 v[6:7], v[110:111], v[2:3]
    dd 0xcc294008, 0x1a020970    ; 00e3c: v_pk_add_f32 v[8:9], v[112:113], v[4:5]
    dd 0xbfc00000    ; 00e44: s_wait_loadcnt 0x0
    dd 0xcc294004, 0x1a02256c    ; 00e48: v_pk_add_f32 v[4:5], v[108:109], v[18:19]
    dd 0xcc294002, 0x1a02216a    ; 00e50: v_pk_add_f32 v[2:3], v[106:107], v[16:17]
    dd 0xd610000d, 0x02052102    ; 00e58: v_bfe_u32 v13, v2, 16, 1
    dd 0xd610000f, 0x02052103    ; 00e60: v_bfe_u32 v15, v3, 16, 1
    dd 0xd6100010, 0x02052104    ; 00e68: v_bfe_u32 v16, v4, 16, 1
    dd 0xd6100011, 0x02052109    ; 00e70: v_bfe_u32 v17, v9, 16, 1
    dd 0x8b097e07    ; 00e78: s_and_b32 s9, s7, exec_lo
    dd 0xd6550002, 0x03fe1b02, 0x00007fff    ; 00e7c: v_add3_u32 v2, v2, v13, 0x7fff
    dd 0xd610000d, 0x02052105    ; 00e88: v_bfe_u32 v13, v5, 16, 1
    dd 0xd6550003, 0x03fe1f03, 0x00007fff    ; 00e90: v_add3_u32 v3, v3, v15, 0x7fff
    dd 0xd6550004, 0x03fe2104, 0x00007fff    ; 00e9c: v_add3_u32 v4, v4, v16, 0x7fff
    dd 0xd610000f, 0x02052106    ; 00ea8: v_bfe_u32 v15, v6, 16, 1
    dd 0x32040490    ; 00eb0: v_lshrrev_b32_e32 v2, 16, v2
    dd 0xd6550005, 0x03fe1b05, 0x00007fff    ; 00eb4: v_add3_u32 v5, v5, v13, 0x7fff
    dd 0x361a06ff, 0xffff0000    ; 00ec0: v_and_b32_e32 v13, 0xffff0000, v3
    dd 0xd6550009, 0x03fe2309, 0x00007fff    ; 00ec8: v_add3_u32 v9, v9, v17, 0x7fff
    dd 0xd6550006, 0x03fe1f06, 0x00007fff    ; 00ed4: v_add3_u32 v6, v6, v15, 0x7fff
    dd 0x7c9a04ff, 0x00008000    ; 00ee0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32080890    ; 00ee8: v_lshrrev_b32_e32 v4, 16, v4
    dd 0xd610000f, 0x02052108    ; 00eec: v_bfe_u32 v15, v8, 16, 1
    dd 0xbe8900ff, 0xffff0000    ; 00ef4: s_mov_b32 s9, 0xffff0000
    dd 0xcf552090, 0x00060009, 0x10400506    ; 00efc: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v16, s9, v5 bitop3:0x40
    dd 0x02040480    ; 00f08: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 00f0c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xd6550008, 0x03fe1f08, 0x00007fff    ; 00f14: v_add3_u32 v8, v8, v15, 0x7fff
    dd 0x98098081    ; 00f20: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 00f24: s_cmp_lg_u32 s9, 1
    dd 0x02061a80    ; 00f28: v_cndmask_b32_e32 v3, 0, v13, vcc_lo
    dd 0x7c9a08ff, 0x00008000    ; 00f2c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v4
    dd 0xd610000d, 0x02052107    ; 00f34: v_bfe_u32 v13, v7, 16, 1
    dd 0x02080880    ; 00f3c: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 00f40: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xd6550007, 0x03fe1b07, 0x00007fff    ; 00f48: v_add3_u32 v7, v7, v13, 0x7fff
    dd 0xbe8900ff, 0xffff0000    ; 00f54: s_mov_b32 s9, 0xffff0000
    dd 0xcf252080, 0x6a100009, 0x0d400705    ; 00f5c: v_dual_cndmask_b32 v5, 0, v16, vcc_lo :: v_dual_bitop2_b32 v13, s9, v7 bitop3:0x40
    dd 0x7c9a0cff, 0x00008000    ; 00f68: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xcf552090, 0x00080102, 0x10540308    ; 00f70: v_dual_lshrrev_b32 v8, 16, v8 :: v_dual_bitop2_b32 v16, v2, v3 bitop3:0x54
    dd 0x38220b04    ; 00f7c: v_or_b32_e32 v17, v4, v5
    dd 0x7e043b8a    ; 00f80: v_mov_b64_e32 v[2:3], v[138:139]
    dd 0x020c0c80    ; 00f84: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 00f88: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x7e083b8c    ; 00f90: v_mov_b64_e32 v[4:5], v[140:141]
    dd 0x020e1a80    ; 00f94: v_cndmask_b32_e32 v7, 0, v13, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 00f98: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0x361e12ff, 0xffff0000    ; 00fa0: v_and_b32_e32 v15, 0xffff0000, v9
    dd 0xd60b000d, 0x0439ff97, 0x00000110    ; 00fa8: v_mad_u32_u24 v13, v151, 0x110, v14
    dd 0x02101080    ; 00fb4: v_cndmask_b32_e32 v8, 0, v8, vcc_lo
    dd 0x7c8212ff, 0x8000ffff    ; 00fb8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x02121e80    ; 00fc0: v_cndmask_b32_e32 v9, 0, v15, vcc_lo
    dd 0x38240f06    ; 00fc4: v_or_b32_e32 v18, v6, v7
    dd 0x7e0c3b8e    ; 00fc8: v_mov_b64_e32 v[6:7], v[142:143]
    dd 0x38261308    ; 00fcc: v_or_b32_e32 v19, v8, v9
    dd 0x7e103b90    ; 00fd0: v_mov_b64_e32 v[8:9], v[144:145]
    dd 0xdb7c0000, 0x0000100d    ; 00fd4: ds_store_b128 v13, v[16:19]
    dd 0xbfa20015    ; 00fdc: s_cbranch_scc1 21
    dd 0xca220080, 0x03021882    ; 00fe0: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v12
    dd 0x500c050a    ; 00fe8: v_add_nc_u64_e32 v[6:7], v[10:11], v[2:3]
    dd 0xbf850001    ; 00fec: s_clause 0x1
    dd 0xee05c07c, 0x00000002, 0x00005006    ; 00ff0: global_load_b128 v[2:5], v[6:7], off offset:80
    dd 0xee05c07c, 0x00000010, 0x00004006    ; 00ffc: global_load_b128 v[16:19], v[6:7], off offset:64
    dd 0xbfc00001    ; 01008: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 0100c: s_wait_xcnt 0x0
    dd 0xcc294006, 0x1a02058e    ; 01010: v_pk_add_f32 v[6:7], v[142:143], v[2:3]
    dd 0xcc294008, 0x1a020990    ; 01018: v_pk_add_f32 v[8:9], v[144:145], v[4:5]
    dd 0xbfc00000    ; 01020: s_wait_loadcnt 0x0
    dd 0xcc294004, 0x1a02258c    ; 01024: v_pk_add_f32 v[4:5], v[140:141], v[18:19]
    dd 0xcc294002, 0x1a02218a    ; 0102c: v_pk_add_f32 v[2:3], v[138:139], v[16:17]
    dd 0xd610000f, 0x02052102    ; 01034: v_bfe_u32 v15, v2, 16, 1
    dd 0xd6100010, 0x02052103    ; 0103c: v_bfe_u32 v16, v3, 16, 1
    dd 0xd6100011, 0x02052104    ; 01044: v_bfe_u32 v17, v4, 16, 1
    dd 0xd6100012, 0x02052109    ; 0104c: v_bfe_u32 v18, v9, 16, 1
    dd 0x8b097e07    ; 01054: s_and_b32 s9, s7, exec_lo
    dd 0xd6550002, 0x03fe1f02, 0x00007fff    ; 01058: v_add3_u32 v2, v2, v15, 0x7fff
    dd 0xd610000f, 0x02052105    ; 01064: v_bfe_u32 v15, v5, 16, 1
    dd 0xd6550003, 0x03fe2103, 0x00007fff    ; 0106c: v_add3_u32 v3, v3, v16, 0x7fff
    dd 0xd6550004, 0x03fe2304, 0x00007fff    ; 01078: v_add3_u32 v4, v4, v17, 0x7fff
    dd 0xd6100010, 0x02052106    ; 01084: v_bfe_u32 v16, v6, 16, 1
    dd 0x32040490    ; 0108c: v_lshrrev_b32_e32 v2, 16, v2
    dd 0xd6550005, 0x03fe1f05, 0x00007fff    ; 01090: v_add3_u32 v5, v5, v15, 0x7fff
    dd 0x361e06ff, 0xffff0000    ; 0109c: v_and_b32_e32 v15, 0xffff0000, v3
    dd 0xd6550009, 0x03fe2509, 0x00007fff    ; 010a4: v_add3_u32 v9, v9, v18, 0x7fff
    dd 0xd6550006, 0x03fe2106, 0x00007fff    ; 010b0: v_add3_u32 v6, v6, v16, 0x7fff
    dd 0x7c9a04ff, 0x00008000    ; 010bc: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32080890    ; 010c4: v_lshrrev_b32_e32 v4, 16, v4
    dd 0xd6100010, 0x02052108    ; 010c8: v_bfe_u32 v16, v8, 16, 1
    dd 0xbe8900ff, 0xffff0000    ; 010d0: s_mov_b32 s9, 0xffff0000
    dd 0xcf552090, 0x00060009, 0x11400506    ; 010d8: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v17, s9, v5 bitop3:0x40
    dd 0x02040480    ; 010e4: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 010e8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xd6550008, 0x03fe2108, 0x00007fff    ; 010f0: v_add3_u32 v8, v8, v16, 0x7fff
    dd 0x98098081    ; 010fc: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 01100: s_cmp_lg_u32 s9, 1
    dd 0x02061e80    ; 01104: v_cndmask_b32_e32 v3, 0, v15, vcc_lo
    dd 0x7c9a08ff, 0x00008000    ; 01108: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v4
    dd 0xd610000f, 0x02052107    ; 01110: v_bfe_u32 v15, v7, 16, 1
    dd 0x02080880    ; 01118: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 0111c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xd6550007, 0x03fe1f07, 0x00007fff    ; 01124: v_add3_u32 v7, v7, v15, 0x7fff
    dd 0xbe8900ff, 0xffff0000    ; 01130: s_mov_b32 s9, 0xffff0000
    dd 0xcf252080, 0x6a110009, 0x0f400705    ; 01138: v_dual_cndmask_b32 v5, 0, v17, vcc_lo :: v_dual_bitop2_b32 v15, s9, v7 bitop3:0x40
    dd 0x7c9a0cff, 0x00008000    ; 01144: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xcf552090, 0x00080104, 0x11540508    ; 0114c: v_dual_lshrrev_b32 v8, 16, v8 :: v_dual_bitop2_b32 v17, v4, v5 bitop3:0x54
    dd 0x7e083b84    ; 01158: v_mov_b64_e32 v[4:5], v[132:133]
    dd 0x020c0c80    ; 0115c: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 01160: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xbe8900ff, 0xffff0000    ; 01168: s_mov_b32 s9, 0xffff0000
    dd 0xcf252080, 0x6a0f0009, 0x10400907    ; 01170: v_dual_cndmask_b32 v7, 0, v15, vcc_lo :: v_dual_bitop2_b32 v16, s9, v9 bitop3:0x40
    dd 0x7c9a10ff, 0x00008000    ; 0117c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xcf252080, 0x6a080106, 0x12540708    ; 01184: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v18, v6, v7 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 01190: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x7e0c3b86    ; 01198: v_mov_b64_e32 v[6:7], v[134:135]
    dd 0xcf252080, 0x6a100102, 0x10540309    ; 0119c: v_dual_cndmask_b32 v9, 0, v16, vcc_lo :: v_dual_bitop2_b32 v16, v2, v3 bitop3:0x54
    dd 0x7e043b82    ; 011a8: v_mov_b64_e32 v[2:3], v[130:131]
    dd 0x38261308    ; 011ac: v_or_b32_e32 v19, v8, v9
    dd 0x7e103b88    ; 011b0: v_mov_b64_e32 v[8:9], v[136:137]
    dd 0xdb7c0020, 0x0000100d    ; 011b4: ds_store_b128 v13, v[16:19] offset:32
    dd 0xbfa20015    ; 011bc: s_cbranch_scc1 21
    dd 0xca220080, 0x03021882    ; 011c0: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v12
    dd 0x500c050a    ; 011c8: v_add_nc_u64_e32 v[6:7], v[10:11], v[2:3]
    dd 0xbf850001    ; 011cc: s_clause 0x1
    dd 0xee05c07c, 0x00000002, 0x00009006    ; 011d0: global_load_b128 v[2:5], v[6:7], off offset:144
    dd 0xee05c07c, 0x00000010, 0x00008006    ; 011dc: global_load_b128 v[16:19], v[6:7], off offset:128
    dd 0xbfc00001    ; 011e8: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 011ec: s_wait_xcnt 0x0
    dd 0xcc294006, 0x1a020586    ; 011f0: v_pk_add_f32 v[6:7], v[134:135], v[2:3]
    dd 0xcc294008, 0x1a020988    ; 011f8: v_pk_add_f32 v[8:9], v[136:137], v[4:5]
    dd 0xbfc00000    ; 01200: s_wait_loadcnt 0x0
    dd 0xcc294004, 0x1a022584    ; 01204: v_pk_add_f32 v[4:5], v[132:133], v[18:19]
    dd 0xcc294002, 0x1a022182    ; 0120c: v_pk_add_f32 v[2:3], v[130:131], v[16:17]
    dd 0xd610000f, 0x02052102    ; 01214: v_bfe_u32 v15, v2, 16, 1
    dd 0xd6100010, 0x02052103    ; 0121c: v_bfe_u32 v16, v3, 16, 1
    dd 0xd6100011, 0x02052104    ; 01224: v_bfe_u32 v17, v4, 16, 1
    dd 0xd6100012, 0x02052109    ; 0122c: v_bfe_u32 v18, v9, 16, 1
    dd 0x8b097e07    ; 01234: s_and_b32 s9, s7, exec_lo
    dd 0xd6550002, 0x03fe1f02, 0x00007fff    ; 01238: v_add3_u32 v2, v2, v15, 0x7fff
    dd 0xd610000f, 0x02052105    ; 01244: v_bfe_u32 v15, v5, 16, 1
    dd 0xd6550003, 0x03fe2103, 0x00007fff    ; 0124c: v_add3_u32 v3, v3, v16, 0x7fff
    dd 0xd6550004, 0x03fe2304, 0x00007fff    ; 01258: v_add3_u32 v4, v4, v17, 0x7fff
    dd 0xd6100010, 0x02052106    ; 01264: v_bfe_u32 v16, v6, 16, 1
    dd 0x32040490    ; 0126c: v_lshrrev_b32_e32 v2, 16, v2
    dd 0xd6550005, 0x03fe1f05, 0x00007fff    ; 01270: v_add3_u32 v5, v5, v15, 0x7fff
    dd 0x361e06ff, 0xffff0000    ; 0127c: v_and_b32_e32 v15, 0xffff0000, v3
    dd 0xd6550009, 0x03fe2509, 0x00007fff    ; 01284: v_add3_u32 v9, v9, v18, 0x7fff
    dd 0xd6550006, 0x03fe2106, 0x00007fff    ; 01290: v_add3_u32 v6, v6, v16, 0x7fff
    dd 0x7c9a04ff, 0x00008000    ; 0129c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32080890    ; 012a4: v_lshrrev_b32_e32 v4, 16, v4
    dd 0xd6100010, 0x02052108    ; 012a8: v_bfe_u32 v16, v8, 16, 1
    dd 0xbe8900ff, 0xffff0000    ; 012b0: s_mov_b32 s9, 0xffff0000
    dd 0xcf552090, 0x00060009, 0x11400506    ; 012b8: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v17, s9, v5 bitop3:0x40
    dd 0x02040480    ; 012c4: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 012c8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xd6550008, 0x03fe2108, 0x00007fff    ; 012d0: v_add3_u32 v8, v8, v16, 0x7fff
    dd 0x98098081    ; 012dc: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 012e0: s_cmp_lg_u32 s9, 1
    dd 0x02061e80    ; 012e4: v_cndmask_b32_e32 v3, 0, v15, vcc_lo
    dd 0x7c9a08ff, 0x00008000    ; 012e8: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v4
    dd 0xd610000f, 0x02052107    ; 012f0: v_bfe_u32 v15, v7, 16, 1
    dd 0x02080880    ; 012f8: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 012fc: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xd6550007, 0x03fe1f07, 0x00007fff    ; 01304: v_add3_u32 v7, v7, v15, 0x7fff
    dd 0xbe8900ff, 0xffff0000    ; 01310: s_mov_b32 s9, 0xffff0000
    dd 0xcf252080, 0x6a110009, 0x0f400705    ; 01318: v_dual_cndmask_b32 v5, 0, v17, vcc_lo :: v_dual_bitop2_b32 v15, s9, v7 bitop3:0x40
    dd 0x7c9a0cff, 0x00008000    ; 01324: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xcf552090, 0x00080104, 0x11540508    ; 0132c: v_dual_lshrrev_b32 v8, 16, v8 :: v_dual_bitop2_b32 v17, v4, v5 bitop3:0x54
    dd 0x7e083b7c    ; 01338: v_mov_b64_e32 v[4:5], v[124:125]
    dd 0x020c0c80    ; 0133c: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 01340: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xbe8900ff, 0xffff0000    ; 01348: s_mov_b32 s9, 0xffff0000
    dd 0xcf252080, 0x6a0f0009, 0x10400907    ; 01350: v_dual_cndmask_b32 v7, 0, v15, vcc_lo :: v_dual_bitop2_b32 v16, s9, v9 bitop3:0x40
    dd 0x7c9a10ff, 0x00008000    ; 0135c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xcf252080, 0x6a080106, 0x12540708    ; 01364: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v18, v6, v7 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 01370: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x7e0c3b7e    ; 01378: v_mov_b64_e32 v[6:7], v[126:127]
    dd 0xcf252080, 0x6a100102, 0x10540309    ; 0137c: v_dual_cndmask_b32 v9, 0, v16, vcc_lo :: v_dual_bitop2_b32 v16, v2, v3 bitop3:0x54
    dd 0x7e043b7a    ; 01388: v_mov_b64_e32 v[2:3], v[122:123]
    dd 0x38261308    ; 0138c: v_or_b32_e32 v19, v8, v9
    dd 0x7e103b80    ; 01390: v_mov_b64_e32 v[8:9], v[128:129]
    dd 0xdb7c0040, 0x0000100d    ; 01394: ds_store_b128 v13, v[16:19] offset:64
    dd 0xbfa20015    ; 0139c: s_cbranch_scc1 21
    dd 0xca220080, 0x03021882    ; 013a0: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v12
    dd 0x500c050a    ; 013a8: v_add_nc_u64_e32 v[6:7], v[10:11], v[2:3]
    dd 0xbf850001    ; 013ac: s_clause 0x1
    dd 0xee05c07c, 0x00000002, 0x0000d006    ; 013b0: global_load_b128 v[2:5], v[6:7], off offset:208
    dd 0xee05c07c, 0x00000010, 0x0000c006    ; 013bc: global_load_b128 v[16:19], v[6:7], off offset:192
    dd 0xbfc00001    ; 013c8: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 013cc: s_wait_xcnt 0x0
    dd 0xcc294006, 0x1a02057e    ; 013d0: v_pk_add_f32 v[6:7], v[126:127], v[2:3]
    dd 0xcc294008, 0x1a020980    ; 013d8: v_pk_add_f32 v[8:9], v[128:129], v[4:5]
    dd 0xbfc00000    ; 013e0: s_wait_loadcnt 0x0
    dd 0xcc294004, 0x1a02257c    ; 013e4: v_pk_add_f32 v[4:5], v[124:125], v[18:19]
    dd 0xcc294002, 0x1a02217a    ; 013ec: v_pk_add_f32 v[2:3], v[122:123], v[16:17]
    dd 0xd610000a, 0x02052102    ; 013f4: v_bfe_u32 v10, v2, 16, 1
    dd 0xd610000b, 0x02052103    ; 013fc: v_bfe_u32 v11, v3, 16, 1
    dd 0xd610000f, 0x02052104    ; 01404: v_bfe_u32 v15, v4, 16, 1
    dd 0xd6100010, 0x02052109    ; 0140c: v_bfe_u32 v16, v9, 16, 1
    dd 0xd6550002, 0x03fe1502, 0x00007fff    ; 01414: v_add3_u32 v2, v2, v10, 0x7fff
    dd 0xd610000a, 0x02052105    ; 01420: v_bfe_u32 v10, v5, 16, 1
    dd 0xd6550003, 0x03fe1703, 0x00007fff    ; 01428: v_add3_u32 v3, v3, v11, 0x7fff
    dd 0xd6550004, 0x03fe1f04, 0x00007fff    ; 01434: v_add3_u32 v4, v4, v15, 0x7fff
    dd 0xd610000b, 0x02052106    ; 01440: v_bfe_u32 v11, v6, 16, 1
    dd 0x32040490    ; 01448: v_lshrrev_b32_e32 v2, 16, v2
    dd 0xd6550005, 0x03fe1505, 0x00007fff    ; 0144c: v_add3_u32 v5, v5, v10, 0x7fff
    dd 0x361406ff, 0xffff0000    ; 01458: v_and_b32_e32 v10, 0xffff0000, v3
    dd 0xd6550009, 0x03fe2109, 0x00007fff    ; 01460: v_add3_u32 v9, v9, v16, 0x7fff
    dd 0xd6550006, 0x03fe1706, 0x00007fff    ; 0146c: v_add3_u32 v6, v6, v11, 0x7fff
    dd 0x7c9a04ff, 0x00008000    ; 01478: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32080890    ; 01480: v_lshrrev_b32_e32 v4, 16, v4
    dd 0xd610000b, 0x02052108    ; 01484: v_bfe_u32 v11, v8, 16, 1
    dd 0xbe8900ff, 0xffff0000    ; 0148c: s_mov_b32 s9, 0xffff0000
    dd 0xcf552090, 0x00060009, 0x0f400506    ; 01494: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v15, s9, v5 bitop3:0x40
    dd 0x02040480    ; 014a0: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 014a4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xd6550008, 0x03fe1708, 0x00007fff    ; 014ac: v_add3_u32 v8, v8, v11, 0x7fff
    dd 0x02061480    ; 014b8: v_cndmask_b32_e32 v3, 0, v10, vcc_lo
    dd 0x7c9a08ff, 0x00008000    ; 014bc: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v4
    dd 0xd610000a, 0x02052107    ; 014c4: v_bfe_u32 v10, v7, 16, 1
    dd 0x32101090    ; 014cc: v_lshrrev_b32_e32 v8, 16, v8
    dd 0x02080880    ; 014d0: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 014d4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xd6550007, 0x03fe1507, 0x00007fff    ; 014dc: v_add3_u32 v7, v7, v10, 0x7fff
    dd 0x38040702    ; 014e8: v_or_b32_e32 v2, v2, v3
    dd 0x020a1e80    ; 014ec: v_cndmask_b32_e32 v5, 0, v15, vcc_lo
    dd 0x7c9a0cff, 0x00008000    ; 014f0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x36140eff, 0xffff0000    ; 014f8: v_and_b32_e32 v10, 0xffff0000, v7
    dd 0xcf252080, 0x6a060104, 0x03540506    ; 01500: v_dual_cndmask_b32 v6, 0, v6, vcc_lo :: v_dual_bitop2_b32 v3, v4, v5 bitop3:0x54
    dd 0x7c820eff, 0x8000ffff    ; 0150c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xbe8900ff, 0xffff0000    ; 01514: s_mov_b32 s9, 0xffff0000
    dd 0xcf252080, 0x6a0a0009, 0x0b400907    ; 0151c: v_dual_cndmask_b32 v7, 0, v10, vcc_lo :: v_dual_bitop2_b32 v11, s9, v9 bitop3:0x40
    dd 0x7c9a10ff, 0x00008000    ; 01528: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xcf252080, 0x6a080106, 0x04540708    ; 01530: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v4, v6, v7 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 0153c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x02121680    ; 01544: v_cndmask_b32_e32 v9, 0, v11, vcc_lo
    dd 0x380a1308    ; 01548: v_or_b32_e32 v5, v8, v9
    dd 0xdb7c0060, 0x0000020d    ; 0154c: ds_store_b128 v13, v[2:5] offset:96
    dd 0x8c7e017e    ; 01554: s_or_b32 exec_lo, exec_lo, s1
    dd 0xd6580002, 0x02404597    ; 01558: v_or3_b32 v2, v151, s34, 16
    dd 0x7c98040e    ; 01560: v_cmp_gt_u32_e32 vcc_lo, s14, v2
    dd 0x8c096a06    ; 01564: s_or_b32 s9, s6, vcc_lo
    dd 0xbe812009    ; 01568: s_and_saveexec_b32 s1, s9
    dd 0xbfa501d9    ; 0156c: s_cbranch_execz 473
    dd 0xd6fa0002, 0x02002302    ; 01570: v_mad_nc_u64_u32 v[2:3], v2, s17, 0
    dd 0x30141882    ; 01578: v_lshlrev_b32_e32 v10, 2, v12
    dd 0x7e083b74    ; 0157c: v_mov_b64_e32 v[4:5], v[116:117]
    dd 0x7e0c3b76    ; 01580: v_mov_b64_e32 v[6:7], v[118:119]
    dd 0x7e103b78    ; 01584: v_mov_b64_e32 v[8:9], v[120:121]
    dd 0x8b097e07    ; 01588: s_and_b32 s9, s7, exec_lo
    dd 0x98098081    ; 0158c: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 01590: s_cmp_lg_u32 s9, 1
    dd 0xd652000c, 0x00090502    ; 01594: v_lshl_add_u64 v[12:13], v[2:3], 2, s[2:3]
    dd 0x7e043b72    ; 0159c: v_mov_b64_e32 v[2:3], v[114:115]
    dd 0xbfa20014    ; 015a0: s_cbranch_scc1 20
    dd 0x7e160280    ; 015a4: v_mov_b32_e32 v11, 0
    dd 0x500c150c    ; 015a8: v_add_nc_u64_e32 v[6:7], v[12:13], v[10:11]
    dd 0xbf850001    ; 015ac: s_clause 0x1
    dd 0xee05c07c, 0x00000002, 0x00001006    ; 015b0: global_load_b128 v[2:5], v[6:7], off offset:16
    dd 0xee05c07c, 0x00000010, 0x00000006    ; 015bc: global_load_b128 v[16:19], v[6:7], off
    dd 0xbfc00001    ; 015c8: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 015cc: s_wait_xcnt 0x0
    dd 0xcc294006, 0x1a020576    ; 015d0: v_pk_add_f32 v[6:7], v[118:119], v[2:3]
    dd 0xcc294008, 0x1a020978    ; 015d8: v_pk_add_f32 v[8:9], v[120:121], v[4:5]
    dd 0xbfc00000    ; 015e0: s_wait_loadcnt 0x0
    dd 0xcc294004, 0x1a022574    ; 015e4: v_pk_add_f32 v[4:5], v[116:117], v[18:19]
    dd 0xcc294002, 0x1a022172    ; 015ec: v_pk_add_f32 v[2:3], v[114:115], v[16:17]
    dd 0xd610000b, 0x02052102    ; 015f4: v_bfe_u32 v11, v2, 16, 1
    dd 0xd610000f, 0x02052103    ; 015fc: v_bfe_u32 v15, v3, 16, 1
    dd 0xd6100010, 0x02052104    ; 01604: v_bfe_u32 v16, v4, 16, 1
    dd 0xd6100011, 0x02052109    ; 0160c: v_bfe_u32 v17, v9, 16, 1
    dd 0xd60b000e, 0x0439ff97, 0x00000110    ; 01614: v_mad_u32_u24 v14, v151, 0x110, v14
    dd 0xd6550002, 0x03fe1702, 0x00007fff    ; 01620: v_add3_u32 v2, v2, v11, 0x7fff
    dd 0xd610000b, 0x02052105    ; 0162c: v_bfe_u32 v11, v5, 16, 1
    dd 0xd6550003, 0x03fe1f03, 0x00007fff    ; 01634: v_add3_u32 v3, v3, v15, 0x7fff
    dd 0xd6550004, 0x03fe2104, 0x00007fff    ; 01640: v_add3_u32 v4, v4, v16, 0x7fff
    dd 0xd610000f, 0x02052106    ; 0164c: v_bfe_u32 v15, v6, 16, 1
    dd 0x32040490    ; 01654: v_lshrrev_b32_e32 v2, 16, v2
    dd 0xd6550005, 0x03fe1705, 0x00007fff    ; 01658: v_add3_u32 v5, v5, v11, 0x7fff
    dd 0x361606ff, 0xffff0000    ; 01664: v_and_b32_e32 v11, 0xffff0000, v3
    dd 0xd6550009, 0x03fe2309, 0x00007fff    ; 0166c: v_add3_u32 v9, v9, v17, 0x7fff
    dd 0xd6550006, 0x03fe1f06, 0x00007fff    ; 01678: v_add3_u32 v6, v6, v15, 0x7fff
    dd 0x7c9a04ff, 0x00008000    ; 01684: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32080890    ; 0168c: v_lshrrev_b32_e32 v4, 16, v4
    dd 0xd610000f, 0x02052108    ; 01690: v_bfe_u32 v15, v8, 16, 1
    dd 0xbe8200ff, 0xffff0000    ; 01698: s_mov_b32 s2, 0xffff0000
    dd 0xcf552090, 0x00060002, 0x10400506    ; 016a0: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v16, s2, v5 bitop3:0x40
    dd 0x02040480    ; 016ac: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 016b0: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xd6550008, 0x03fe1f08, 0x00007fff    ; 016b8: v_add3_u32 v8, v8, v15, 0x7fff
    dd 0x8b027e07    ; 016c4: s_and_b32 s2, s7, exec_lo
    dd 0x98028081    ; 016c8: s_cselect_b32 s2, 1, 0
    dd 0x02061680    ; 016cc: v_cndmask_b32_e32 v3, 0, v11, vcc_lo
    dd 0x7c9a08ff, 0x00008000    ; 016d0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v4
    dd 0xd610000b, 0x02052107    ; 016d8: v_bfe_u32 v11, v7, 16, 1
    dd 0xbf078102    ; 016e0: s_cmp_lg_u32 s2, 1
    dd 0x02080880    ; 016e4: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 016e8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xd6550007, 0x03fe1707, 0x00007fff    ; 016f0: v_add3_u32 v7, v7, v11, 0x7fff
    dd 0xbe8200ff, 0xffff0000    ; 016fc: s_mov_b32 s2, 0xffff0000
    dd 0xcf252080, 0x6a100002, 0x0b400705    ; 01704: v_dual_cndmask_b32 v5, 0, v16, vcc_lo :: v_dual_bitop2_b32 v11, s2, v7 bitop3:0x40
    dd 0x7c9a0cff, 0x00008000    ; 01710: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xcf552090, 0x00080102, 0x10540308    ; 01718: v_dual_lshrrev_b32 v8, 16, v8 :: v_dual_bitop2_b32 v16, v2, v3 bitop3:0x54
    dd 0x38220b04    ; 01724: v_or_b32_e32 v17, v4, v5
    dd 0x7e043b62    ; 01728: v_mov_b64_e32 v[2:3], v[98:99]
    dd 0x020c0c80    ; 0172c: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 01730: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x361e12ff, 0xffff0000    ; 01738: v_and_b32_e32 v15, 0xffff0000, v9
    dd 0x7e083b64    ; 01740: v_mov_b64_e32 v[4:5], v[100:101]
    dd 0x020e1680    ; 01744: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 01748: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xcf252080, 0x6a080106, 0x12540708    ; 01750: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v18, v6, v7 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 0175c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x7e0c3b66    ; 01764: v_mov_b64_e32 v[6:7], v[102:103]
    dd 0x02121e80    ; 01768: v_cndmask_b32_e32 v9, 0, v15, vcc_lo
    dd 0x38261308    ; 0176c: v_or_b32_e32 v19, v8, v9
    dd 0x7e103b68    ; 01770: v_mov_b64_e32 v[8:9], v[104:105]
    dd 0xdb7c1100, 0x0000100e    ; 01774: ds_store_b128 v14, v[16:19] offset:4352
    dd 0xbfa20014    ; 0177c: s_cbranch_scc1 20
    dd 0x7e160280    ; 01780: v_mov_b32_e32 v11, 0
    dd 0x500c150c    ; 01784: v_add_nc_u64_e32 v[6:7], v[12:13], v[10:11]
    dd 0xbf850001    ; 01788: s_clause 0x1
    dd 0xee05c07c, 0x00000002, 0x00005006    ; 0178c: global_load_b128 v[2:5], v[6:7], off offset:80
    dd 0xee05c07c, 0x00000010, 0x00004006    ; 01798: global_load_b128 v[16:19], v[6:7], off offset:64
    dd 0xbfc00001    ; 017a4: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 017a8: s_wait_xcnt 0x0
    dd 0xcc294006, 0x1a020566    ; 017ac: v_pk_add_f32 v[6:7], v[102:103], v[2:3]
    dd 0xcc294008, 0x1a020968    ; 017b4: v_pk_add_f32 v[8:9], v[104:105], v[4:5]
    dd 0xbfc00000    ; 017bc: s_wait_loadcnt 0x0
    dd 0xcc294004, 0x1a022564    ; 017c0: v_pk_add_f32 v[4:5], v[100:101], v[18:19]
    dd 0xcc294002, 0x1a022162    ; 017c8: v_pk_add_f32 v[2:3], v[98:99], v[16:17]
    dd 0xd610000b, 0x02052102    ; 017d0: v_bfe_u32 v11, v2, 16, 1
    dd 0xd610000f, 0x02052103    ; 017d8: v_bfe_u32 v15, v3, 16, 1
    dd 0xd6100010, 0x02052104    ; 017e0: v_bfe_u32 v16, v4, 16, 1
    dd 0xd6100011, 0x02052109    ; 017e8: v_bfe_u32 v17, v9, 16, 1
    dd 0x8b027e07    ; 017f0: s_and_b32 s2, s7, exec_lo
    dd 0xd6550002, 0x03fe1702, 0x00007fff    ; 017f4: v_add3_u32 v2, v2, v11, 0x7fff
    dd 0xd610000b, 0x02052105    ; 01800: v_bfe_u32 v11, v5, 16, 1
    dd 0xd6550003, 0x03fe1f03, 0x00007fff    ; 01808: v_add3_u32 v3, v3, v15, 0x7fff
    dd 0xd6550004, 0x03fe2104, 0x00007fff    ; 01814: v_add3_u32 v4, v4, v16, 0x7fff
    dd 0xd610000f, 0x02052106    ; 01820: v_bfe_u32 v15, v6, 16, 1
    dd 0x32040490    ; 01828: v_lshrrev_b32_e32 v2, 16, v2
    dd 0xd6550005, 0x03fe1705, 0x00007fff    ; 0182c: v_add3_u32 v5, v5, v11, 0x7fff
    dd 0x361606ff, 0xffff0000    ; 01838: v_and_b32_e32 v11, 0xffff0000, v3
    dd 0xd6550009, 0x03fe2309, 0x00007fff    ; 01840: v_add3_u32 v9, v9, v17, 0x7fff
    dd 0xd6550006, 0x03fe1f06, 0x00007fff    ; 0184c: v_add3_u32 v6, v6, v15, 0x7fff
    dd 0x7c9a04ff, 0x00008000    ; 01858: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32080890    ; 01860: v_lshrrev_b32_e32 v4, 16, v4
    dd 0xd610000f, 0x02052108    ; 01864: v_bfe_u32 v15, v8, 16, 1
    dd 0xbe8200ff, 0xffff0000    ; 0186c: s_mov_b32 s2, 0xffff0000
    dd 0xcf552090, 0x00060002, 0x10400506    ; 01874: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v16, s2, v5 bitop3:0x40
    dd 0x02040480    ; 01880: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 01884: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xd6550008, 0x03fe1f08, 0x00007fff    ; 0188c: v_add3_u32 v8, v8, v15, 0x7fff
    dd 0x98028081    ; 01898: s_cselect_b32 s2, 1, 0
    dd 0xbf078102    ; 0189c: s_cmp_lg_u32 s2, 1
    dd 0x02061680    ; 018a0: v_cndmask_b32_e32 v3, 0, v11, vcc_lo
    dd 0x7c9a08ff, 0x00008000    ; 018a4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v4
    dd 0xd610000b, 0x02052107    ; 018ac: v_bfe_u32 v11, v7, 16, 1
    dd 0x02080880    ; 018b4: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 018b8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xd6550007, 0x03fe1707, 0x00007fff    ; 018c0: v_add3_u32 v7, v7, v11, 0x7fff
    dd 0xbe8200ff, 0xffff0000    ; 018cc: s_mov_b32 s2, 0xffff0000
    dd 0xcf252080, 0x6a100002, 0x0b400705    ; 018d4: v_dual_cndmask_b32 v5, 0, v16, vcc_lo :: v_dual_bitop2_b32 v11, s2, v7 bitop3:0x40
    dd 0x7c9a0cff, 0x00008000    ; 018e0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xcf552090, 0x00080102, 0x10540308    ; 018e8: v_dual_lshrrev_b32 v8, 16, v8 :: v_dual_bitop2_b32 v16, v2, v3 bitop3:0x54
    dd 0x38220b04    ; 018f4: v_or_b32_e32 v17, v4, v5
    dd 0x7e043b5a    ; 018f8: v_mov_b64_e32 v[2:3], v[90:91]
    dd 0x020c0c80    ; 018fc: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 01900: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x361e12ff, 0xffff0000    ; 01908: v_and_b32_e32 v15, 0xffff0000, v9
    dd 0x7e083b5c    ; 01910: v_mov_b64_e32 v[4:5], v[92:93]
    dd 0x020e1680    ; 01914: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 01918: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xcf252080, 0x6a080106, 0x12540708    ; 01920: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v18, v6, v7 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 0192c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x7e0c3b5e    ; 01934: v_mov_b64_e32 v[6:7], v[94:95]
    dd 0x02121e80    ; 01938: v_cndmask_b32_e32 v9, 0, v15, vcc_lo
    dd 0x38261308    ; 0193c: v_or_b32_e32 v19, v8, v9
    dd 0x7e103b60    ; 01940: v_mov_b64_e32 v[8:9], v[96:97]
    dd 0xdb7c1120, 0x0000100e    ; 01944: ds_store_b128 v14, v[16:19] offset:4384
    dd 0xbfa20014    ; 0194c: s_cbranch_scc1 20
    dd 0x7e160280    ; 01950: v_mov_b32_e32 v11, 0
    dd 0x500c150c    ; 01954: v_add_nc_u64_e32 v[6:7], v[12:13], v[10:11]
    dd 0xbf850001    ; 01958: s_clause 0x1
    dd 0xee05c07c, 0x00000002, 0x00009006    ; 0195c: global_load_b128 v[2:5], v[6:7], off offset:144
    dd 0xee05c07c, 0x00000010, 0x00008006    ; 01968: global_load_b128 v[16:19], v[6:7], off offset:128
    dd 0xbfc00001    ; 01974: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 01978: s_wait_xcnt 0x0
    dd 0xcc294006, 0x1a02055e    ; 0197c: v_pk_add_f32 v[6:7], v[94:95], v[2:3]
    dd 0xcc294008, 0x1a020960    ; 01984: v_pk_add_f32 v[8:9], v[96:97], v[4:5]
    dd 0xbfc00000    ; 0198c: s_wait_loadcnt 0x0
    dd 0xcc294004, 0x1a02255c    ; 01990: v_pk_add_f32 v[4:5], v[92:93], v[18:19]
    dd 0xcc294002, 0x1a02215a    ; 01998: v_pk_add_f32 v[2:3], v[90:91], v[16:17]
    dd 0xd610000b, 0x02052102    ; 019a0: v_bfe_u32 v11, v2, 16, 1
    dd 0xd610000f, 0x02052103    ; 019a8: v_bfe_u32 v15, v3, 16, 1
    dd 0xd6100010, 0x02052104    ; 019b0: v_bfe_u32 v16, v4, 16, 1
    dd 0xd6100011, 0x02052109    ; 019b8: v_bfe_u32 v17, v9, 16, 1
    dd 0x8b027e07    ; 019c0: s_and_b32 s2, s7, exec_lo
    dd 0xd6550002, 0x03fe1702, 0x00007fff    ; 019c4: v_add3_u32 v2, v2, v11, 0x7fff
    dd 0xd610000b, 0x02052105    ; 019d0: v_bfe_u32 v11, v5, 16, 1
    dd 0xd6550003, 0x03fe1f03, 0x00007fff    ; 019d8: v_add3_u32 v3, v3, v15, 0x7fff
    dd 0xd6550004, 0x03fe2104, 0x00007fff    ; 019e4: v_add3_u32 v4, v4, v16, 0x7fff
    dd 0xd610000f, 0x02052106    ; 019f0: v_bfe_u32 v15, v6, 16, 1
    dd 0x32040490    ; 019f8: v_lshrrev_b32_e32 v2, 16, v2
    dd 0xd6550005, 0x03fe1705, 0x00007fff    ; 019fc: v_add3_u32 v5, v5, v11, 0x7fff
    dd 0x361606ff, 0xffff0000    ; 01a08: v_and_b32_e32 v11, 0xffff0000, v3
    dd 0xd6550009, 0x03fe2309, 0x00007fff    ; 01a10: v_add3_u32 v9, v9, v17, 0x7fff
    dd 0xd6550006, 0x03fe1f06, 0x00007fff    ; 01a1c: v_add3_u32 v6, v6, v15, 0x7fff
    dd 0x7c9a04ff, 0x00008000    ; 01a28: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32080890    ; 01a30: v_lshrrev_b32_e32 v4, 16, v4
    dd 0xd610000f, 0x02052108    ; 01a34: v_bfe_u32 v15, v8, 16, 1
    dd 0xbe8200ff, 0xffff0000    ; 01a3c: s_mov_b32 s2, 0xffff0000
    dd 0xcf552090, 0x00060002, 0x10400506    ; 01a44: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v16, s2, v5 bitop3:0x40
    dd 0x02040480    ; 01a50: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 01a54: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xd6550008, 0x03fe1f08, 0x00007fff    ; 01a5c: v_add3_u32 v8, v8, v15, 0x7fff
    dd 0x98028081    ; 01a68: s_cselect_b32 s2, 1, 0
    dd 0xbf078102    ; 01a6c: s_cmp_lg_u32 s2, 1
    dd 0x02061680    ; 01a70: v_cndmask_b32_e32 v3, 0, v11, vcc_lo
    dd 0x7c9a08ff, 0x00008000    ; 01a74: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v4
    dd 0xd610000b, 0x02052107    ; 01a7c: v_bfe_u32 v11, v7, 16, 1
    dd 0x02080880    ; 01a84: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 01a88: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xd6550007, 0x03fe1707, 0x00007fff    ; 01a90: v_add3_u32 v7, v7, v11, 0x7fff
    dd 0xbe8200ff, 0xffff0000    ; 01a9c: s_mov_b32 s2, 0xffff0000
    dd 0xcf252080, 0x6a100002, 0x0b400705    ; 01aa4: v_dual_cndmask_b32 v5, 0, v16, vcc_lo :: v_dual_bitop2_b32 v11, s2, v7 bitop3:0x40
    dd 0x7c9a0cff, 0x00008000    ; 01ab0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xcf552090, 0x00080102, 0x10540308    ; 01ab8: v_dual_lshrrev_b32 v8, 16, v8 :: v_dual_bitop2_b32 v16, v2, v3 bitop3:0x54
    dd 0x38220b04    ; 01ac4: v_or_b32_e32 v17, v4, v5
    dd 0x7e043b52    ; 01ac8: v_mov_b64_e32 v[2:3], v[82:83]
    dd 0x020c0c80    ; 01acc: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 01ad0: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x361e12ff, 0xffff0000    ; 01ad8: v_and_b32_e32 v15, 0xffff0000, v9
    dd 0x7e083b54    ; 01ae0: v_mov_b64_e32 v[4:5], v[84:85]
    dd 0x020e1680    ; 01ae4: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 01ae8: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xcf252080, 0x6a080106, 0x12540708    ; 01af0: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v18, v6, v7 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 01afc: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x7e0c3b56    ; 01b04: v_mov_b64_e32 v[6:7], v[86:87]
    dd 0x02121e80    ; 01b08: v_cndmask_b32_e32 v9, 0, v15, vcc_lo
    dd 0x38261308    ; 01b0c: v_or_b32_e32 v19, v8, v9
    dd 0x7e103b58    ; 01b10: v_mov_b64_e32 v[8:9], v[88:89]
    dd 0xdb7c1140, 0x0000100e    ; 01b14: ds_store_b128 v14, v[16:19] offset:4416
    dd 0xbfa20014    ; 01b1c: s_cbranch_scc1 20
    dd 0x7e160280    ; 01b20: v_mov_b32_e32 v11, 0
    dd 0x500c150c    ; 01b24: v_add_nc_u64_e32 v[6:7], v[12:13], v[10:11]
    dd 0xbf850001    ; 01b28: s_clause 0x1
    dd 0xee05c07c, 0x00000002, 0x0000d006    ; 01b2c: global_load_b128 v[2:5], v[6:7], off offset:208
    dd 0xee05c07c, 0x0000000a, 0x0000c006    ; 01b38: global_load_b128 v[10:13], v[6:7], off offset:192
    dd 0xbfc00001    ; 01b44: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 01b48: s_wait_xcnt 0x0
    dd 0xcc294006, 0x1a020556    ; 01b4c: v_pk_add_f32 v[6:7], v[86:87], v[2:3]
    dd 0xcc294008, 0x1a020958    ; 01b54: v_pk_add_f32 v[8:9], v[88:89], v[4:5]
    dd 0xbfc00000    ; 01b5c: s_wait_loadcnt 0x0
    dd 0xcc294004, 0x1a021954    ; 01b60: v_pk_add_f32 v[4:5], v[84:85], v[12:13]
    dd 0xcc294002, 0x1a021552    ; 01b68: v_pk_add_f32 v[2:3], v[82:83], v[10:11]
    dd 0xd610000a, 0x02052102    ; 01b70: v_bfe_u32 v10, v2, 16, 1
    dd 0xd610000b, 0x02052103    ; 01b78: v_bfe_u32 v11, v3, 16, 1
    dd 0xd610000c, 0x02052104    ; 01b80: v_bfe_u32 v12, v4, 16, 1
    dd 0xd610000d, 0x02052109    ; 01b88: v_bfe_u32 v13, v9, 16, 1
    dd 0xd6550002, 0x03fe1502, 0x00007fff    ; 01b90: v_add3_u32 v2, v2, v10, 0x7fff
    dd 0xd610000a, 0x02052105    ; 01b9c: v_bfe_u32 v10, v5, 16, 1
    dd 0xd6550003, 0x03fe1703, 0x00007fff    ; 01ba4: v_add3_u32 v3, v3, v11, 0x7fff
    dd 0xd6550004, 0x03fe1904, 0x00007fff    ; 01bb0: v_add3_u32 v4, v4, v12, 0x7fff
    dd 0xd610000b, 0x02052106    ; 01bbc: v_bfe_u32 v11, v6, 16, 1
    dd 0x32040490    ; 01bc4: v_lshrrev_b32_e32 v2, 16, v2
    dd 0xd6550005, 0x03fe1505, 0x00007fff    ; 01bc8: v_add3_u32 v5, v5, v10, 0x7fff
    dd 0x361406ff, 0xffff0000    ; 01bd4: v_and_b32_e32 v10, 0xffff0000, v3
    dd 0xd6550009, 0x03fe1b09, 0x00007fff    ; 01bdc: v_add3_u32 v9, v9, v13, 0x7fff
    dd 0xd6550006, 0x03fe1706, 0x00007fff    ; 01be8: v_add3_u32 v6, v6, v11, 0x7fff
    dd 0x7c9a04ff, 0x00008000    ; 01bf4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32080890    ; 01bfc: v_lshrrev_b32_e32 v4, 16, v4
    dd 0xd610000b, 0x02052108    ; 01c00: v_bfe_u32 v11, v8, 16, 1
    dd 0xbe8200ff, 0xffff0000    ; 01c08: s_mov_b32 s2, 0xffff0000
    dd 0xcf552090, 0x00060002, 0x0c400506    ; 01c10: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v12, s2, v5 bitop3:0x40
    dd 0x02040480    ; 01c1c: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 01c20: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xd6550008, 0x03fe1708, 0x00007fff    ; 01c28: v_add3_u32 v8, v8, v11, 0x7fff
    dd 0x02061480    ; 01c34: v_cndmask_b32_e32 v3, 0, v10, vcc_lo
    dd 0x7c9a08ff, 0x00008000    ; 01c38: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v4
    dd 0xd610000a, 0x02052107    ; 01c40: v_bfe_u32 v10, v7, 16, 1
    dd 0x02080880    ; 01c48: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 01c4c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xd6550007, 0x03fe1507, 0x00007fff    ; 01c54: v_add3_u32 v7, v7, v10, 0x7fff
    dd 0xcf252080, 0x6a0c0102, 0x02540305    ; 01c60: v_dual_cndmask_b32 v5, 0, v12, vcc_lo :: v_dual_bitop2_b32 v2, v2, v3 bitop3:0x54
    dd 0x36140eff, 0xffff0000    ; 01c6c: v_and_b32_e32 v10, 0xffff0000, v7
    dd 0x7c9a0cff, 0x00008000    ; 01c74: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xcf552090, 0x00080104, 0x03540508    ; 01c7c: v_dual_lshrrev_b32 v8, 16, v8 :: v_dual_bitop2_b32 v3, v4, v5 bitop3:0x54
    dd 0x020c0c80    ; 01c88: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 01c8c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xbe8200ff, 0xffff0000    ; 01c94: s_mov_b32 s2, 0xffff0000
    dd 0xcf252080, 0x6a0a0002, 0x0b400907    ; 01c9c: v_dual_cndmask_b32 v7, 0, v10, vcc_lo :: v_dual_bitop2_b32 v11, s2, v9 bitop3:0x40
    dd 0x7c9a10ff, 0x00008000    ; 01ca8: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xcf252080, 0x6a080106, 0x04540708    ; 01cb0: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v4, v6, v7 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 01cbc: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x02121680    ; 01cc4: v_cndmask_b32_e32 v9, 0, v11, vcc_lo
    dd 0x380a1308    ; 01cc8: v_or_b32_e32 v5, v8, v9
    dd 0xdb7c1160, 0x0000020e    ; 01ccc: ds_store_b128 v14, v[2:5] offset:4448
    dd 0x8c7e017e    ; 01cd4: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe830080    ; 01cd8: s_mov_b32 s3, 0
    dd 0xbe82000f    ; 01cdc: s_mov_b32 s2, s15
    dd 0xca220080, 0x03032683    ; 01ce0: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 3, v147
    dd 0xaa8a0232    ; 01ce8: s_mul_u64 s[10:11], s[50:51], s[2:3]
    dd 0xbeaf0003    ; 01cec: s_mov_b32 s47, s3
    dd 0xbfc60000    ; 01cf0: s_wait_dscnt 0x0
    dd 0xa98a2e0a    ; 01cf4: s_add_nc_u64 s[10:11], s[10:11], s[46:47]
    dd 0xbe804ec1    ; 01cf8: s_barrier_signal -1
    dd 0x5004040a    ; 01cfc: v_add_nc_u64_e32 v[2:3], s[10:11], v[2:3]
    dd 0xbe82003f    ; 01d00: s_mov_b32 s2, s63
    dd 0xcf551084, 0x00000084, 0x11009310    ; 01d04: v_dual_lshrrev_b32 v16, 4, v0 :: v_dual_lshlrev_b32 v17, 4, v147
    dd 0x84828102    ; 01d10: s_lshl_b64 s[2:3], s[2:3], 1
    dd 0xbf02803e    ; 01d14: s_cmp_gt_i32 s62, 0
    dd 0x3e040481    ; 01d18: v_lshlrev_b64_e32 v[2:3], 1, v[2:3]
    dd 0x980a80c1    ; 01d1c: s_cselect_b32 s10, -1, 0
    dd 0xbf02813e    ; 01d20: s_cmp_gt_i32 s62, 1
    dd 0xbe8b00c1    ; 01d24: s_mov_b32 s11, -1
    dd 0x980980c1    ; 01d28: s_cselect_b32 s9, -1, 0
    dd 0xbf02823e    ; 01d2c: s_cmp_gt_i32 s62, 2
    dd 0x50180434    ; 01d30: v_add_nc_u64_e32 v[12:13], s[52:53], v[2:3]
    dd 0x50140436    ; 01d34: v_add_nc_u64_e32 v[10:11], s[54:55], v[2:3]
    dd 0x50100438    ; 01d38: v_add_nc_u64_e32 v[8:9], s[56:57], v[2:3]
    dd 0x500c043a    ; 01d3c: v_add_nc_u64_e32 v[6:7], s[58:59], v[2:3]
    dd 0x980780c1    ; 01d40: s_cselect_b32 s7, -1, 0
    dd 0xbf02833e    ; 01d44: s_cmp_gt_i32 s62, 3
    dd 0xbf94ffff    ; 01d48: s_barrier_wait 0xffff
    dd 0x980180c1    ; 01d4c: s_cselect_b32 s1, -1, 0
    dd 0x8b6a047e    ; 01d50: s_and_b32 vcc_lo, exec_lo, s4
    dd 0xbfa30157    ; 01d54: s_cbranch_vccz 343
    dd 0xbe8b007e    ; 01d58: s_mov_b32 s11, exec_lo
    dd 0x7d982012    ; 01d5c: v_cmpx_gt_u32_e32 s18, v16
    dd 0xbfa50025    ; 01d60: s_cbranch_execz 37
    dd 0xd60b0002, 0x0445ff10, 0x00000110    ; 01d64: v_mad_u32_u24 v2, v16, 0x110, v17
    dd 0x38242022    ; 01d70: v_or_b32_e32 v18, s34, v16
    dd 0x8b107e0a    ; 01d74: s_and_b32 s16, s10, exec_lo
    dd 0x98108081    ; 01d78: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 01d7c: s_cmp_lg_u32 s16, 1
    dd 0xdbfc0000, 0x02000002    ; 01d80: ds_load_b128 v[2:5], v2
    dd 0xd6fa000e, 0x02022402    ; 01d88: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 01d90: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 01d98: s_cbranch_scc1 5
    dd 0x5024190e    ; 01d9c: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 01da0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 01da4: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b107e09    ; 01db0: s_and_b32 s16, s9, exec_lo
    dd 0x98108081    ; 01db4: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 01db8: s_cmp_lg_u32 s16, 1
    dd 0xbfa10faa    ; 01dbc: s_cbranch_scc0 4010
    dd 0x8b107e07    ; 01dc0: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 01dc4: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 01dc8: s_cmp_lg_u32 s16, 1
    dd 0xbfa10faf    ; 01dcc: s_cbranch_scc0 4015
    dd 0x8b107e01    ; 01dd0: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 01dd4: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 01dd8: s_cmp_lg_u32 s16, 1
    dd 0xbfa20005    ; 01ddc: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 01de0: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 01de4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x0000000e    ; 01de8: global_store_b128 v[14:15], v[2:5], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 01df4: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 01df8: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbfc60000    ; 01dfc: s_wait_dscnt 0x0
    dd 0x38042088    ; 01e00: v_or_b32_e32 v2, 8, v16
    dd 0xbe8b007e    ; 01e04: s_mov_b32 s11, exec_lo
    dd 0x7d980412    ; 01e08: v_cmpx_gt_u32_e32 s18, v2
    dd 0xbfa50025    ; 01e0c: s_cbranch_execz 37
    dd 0xd60b0003, 0x0445ff10, 0x00000110    ; 01e10: v_mad_u32_u24 v3, v16, 0x110, v17
    dd 0x4a240422    ; 01e1c: v_add_nc_u32_e32 v18, s34, v2
    dd 0x8b107e0a    ; 01e20: s_and_b32 s16, s10, exec_lo
    dd 0x98108081    ; 01e24: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 01e28: s_cmp_lg_u32 s16, 1
    dd 0xdbfc0880, 0x02000003    ; 01e2c: ds_load_b128 v[2:5], v3 offset:2176
    dd 0xd6fa000e, 0x02022402    ; 01e34: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 01e3c: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 01e44: s_cbranch_scc1 5
    dd 0x5024190e    ; 01e48: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 01e4c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 01e50: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b107e09    ; 01e5c: s_and_b32 s16, s9, exec_lo
    dd 0x98108081    ; 01e60: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 01e64: s_cmp_lg_u32 s16, 1
    dd 0xbfa10f92    ; 01e68: s_cbranch_scc0 3986
    dd 0x8b107e07    ; 01e6c: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 01e70: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 01e74: s_cmp_lg_u32 s16, 1
    dd 0xbfa10f97    ; 01e78: s_cbranch_scc0 3991
    dd 0x8b107e01    ; 01e7c: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 01e80: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 01e84: s_cmp_lg_u32 s16, 1
    dd 0xbfa20005    ; 01e88: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 01e8c: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 01e90: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x0000000e    ; 01e94: global_store_b128 v[14:15], v[2:5], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 01ea0: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 01ea4: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbfc60000    ; 01ea8: s_wait_dscnt 0x0
    dd 0x38042090    ; 01eac: v_or_b32_e32 v2, 16, v16
    dd 0xbe8b007e    ; 01eb0: s_mov_b32 s11, exec_lo
    dd 0x7d980412    ; 01eb4: v_cmpx_gt_u32_e32 s18, v2
    dd 0xbfa50025    ; 01eb8: s_cbranch_execz 37
    dd 0xd60b0003, 0x0445ff10, 0x00000110    ; 01ebc: v_mad_u32_u24 v3, v16, 0x110, v17
    dd 0x4a240422    ; 01ec8: v_add_nc_u32_e32 v18, s34, v2
    dd 0x8b107e0a    ; 01ecc: s_and_b32 s16, s10, exec_lo
    dd 0x98108081    ; 01ed0: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 01ed4: s_cmp_lg_u32 s16, 1
    dd 0xdbfc1100, 0x02000003    ; 01ed8: ds_load_b128 v[2:5], v3 offset:4352
    dd 0xd6fa000e, 0x02022402    ; 01ee0: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 01ee8: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 01ef0: s_cbranch_scc1 5
    dd 0x5024190e    ; 01ef4: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 01ef8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 01efc: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b107e09    ; 01f08: s_and_b32 s16, s9, exec_lo
    dd 0x98108081    ; 01f0c: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 01f10: s_cmp_lg_u32 s16, 1
    dd 0xbfa10f7a    ; 01f14: s_cbranch_scc0 3962
    dd 0x8b107e07    ; 01f18: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 01f1c: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 01f20: s_cmp_lg_u32 s16, 1
    dd 0xbfa10f7f    ; 01f24: s_cbranch_scc0 3967
    dd 0x8b107e01    ; 01f28: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 01f2c: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 01f30: s_cmp_lg_u32 s16, 1
    dd 0xbfa20005    ; 01f34: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 01f38: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 01f3c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x0000000e    ; 01f40: global_store_b128 v[14:15], v[2:5], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 01f4c: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 01f50: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbfc60000    ; 01f54: s_wait_dscnt 0x0
    dd 0x38042098    ; 01f58: v_or_b32_e32 v2, 24, v16
    dd 0xbe8b007e    ; 01f5c: s_mov_b32 s11, exec_lo
    dd 0x7d980412    ; 01f60: v_cmpx_gt_u32_e32 s18, v2
    dd 0xbfa50025    ; 01f64: s_cbranch_execz 37
    dd 0xd60b0003, 0x0445ff10, 0x00000110    ; 01f68: v_mad_u32_u24 v3, v16, 0x110, v17
    dd 0x4a240422    ; 01f74: v_add_nc_u32_e32 v18, s34, v2
    dd 0x8b107e0a    ; 01f78: s_and_b32 s16, s10, exec_lo
    dd 0x98108081    ; 01f7c: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 01f80: s_cmp_lg_u32 s16, 1
    dd 0xdbfc1980, 0x02000003    ; 01f84: ds_load_b128 v[2:5], v3 offset:6528
    dd 0xd6fa000e, 0x02022402    ; 01f8c: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 01f94: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 01f9c: s_cbranch_scc1 5
    dd 0x5024190e    ; 01fa0: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 01fa4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 01fa8: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b107e09    ; 01fb4: s_and_b32 s16, s9, exec_lo
    dd 0x98108081    ; 01fb8: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 01fbc: s_cmp_lg_u32 s16, 1
    dd 0xbfa10f62    ; 01fc0: s_cbranch_scc0 3938
    dd 0x8b107e07    ; 01fc4: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 01fc8: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 01fcc: s_cmp_lg_u32 s16, 1
    dd 0xbfa10f67    ; 01fd0: s_cbranch_scc0 3943
    dd 0x8b107e01    ; 01fd4: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 01fd8: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 01fdc: s_cmp_lg_u32 s16, 1
    dd 0xbfa20005    ; 01fe0: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 01fe4: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 01fe8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x0000000e    ; 01fec: global_store_b128 v[14:15], v[2:5], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 01ff8: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 01ffc: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbfc60000    ; 02000: s_wait_dscnt 0x0
    dd 0x380420a0    ; 02004: v_or_b32_e32 v2, 32, v16
    dd 0xbe8b007e    ; 02008: s_mov_b32 s11, exec_lo
    dd 0x7d980412    ; 0200c: v_cmpx_gt_u32_e32 s18, v2
    dd 0xbfa50025    ; 02010: s_cbranch_execz 37
    dd 0xd60b0003, 0x0445ff10, 0x00000110    ; 02014: v_mad_u32_u24 v3, v16, 0x110, v17
    dd 0x4a240422    ; 02020: v_add_nc_u32_e32 v18, s34, v2
    dd 0x8b107e0a    ; 02024: s_and_b32 s16, s10, exec_lo
    dd 0x98108081    ; 02028: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0202c: s_cmp_lg_u32 s16, 1
    dd 0xdbfc2200, 0x02000003    ; 02030: ds_load_b128 v[2:5], v3 offset:8704
    dd 0xd6fa000e, 0x02022402    ; 02038: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 02040: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 02048: s_cbranch_scc1 5
    dd 0x5024190e    ; 0204c: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 02050: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 02054: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b107e09    ; 02060: s_and_b32 s16, s9, exec_lo
    dd 0x98108081    ; 02064: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 02068: s_cmp_lg_u32 s16, 1
    dd 0xbfa10f4a    ; 0206c: s_cbranch_scc0 3914
    dd 0x8b107e07    ; 02070: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 02074: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 02078: s_cmp_lg_u32 s16, 1
    dd 0xbfa10f4f    ; 0207c: s_cbranch_scc0 3919
    dd 0x8b107e01    ; 02080: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 02084: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 02088: s_cmp_lg_u32 s16, 1
    dd 0xbfa20005    ; 0208c: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 02090: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 02094: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x0000000e    ; 02098: global_store_b128 v[14:15], v[2:5], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 020a4: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 020a8: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbfc60000    ; 020ac: s_wait_dscnt 0x0
    dd 0x380420a8    ; 020b0: v_or_b32_e32 v2, 40, v16
    dd 0xbe8b007e    ; 020b4: s_mov_b32 s11, exec_lo
    dd 0x7d980412    ; 020b8: v_cmpx_gt_u32_e32 s18, v2
    dd 0xbfa50025    ; 020bc: s_cbranch_execz 37
    dd 0xd60b0003, 0x0445ff10, 0x00000110    ; 020c0: v_mad_u32_u24 v3, v16, 0x110, v17
    dd 0x4a240422    ; 020cc: v_add_nc_u32_e32 v18, s34, v2
    dd 0x8b107e0a    ; 020d0: s_and_b32 s16, s10, exec_lo
    dd 0x98108081    ; 020d4: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 020d8: s_cmp_lg_u32 s16, 1
    dd 0xdbfc2a80, 0x02000003    ; 020dc: ds_load_b128 v[2:5], v3 offset:10880
    dd 0xd6fa000e, 0x02022402    ; 020e4: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 020ec: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 020f4: s_cbranch_scc1 5
    dd 0x5024190e    ; 020f8: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 020fc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 02100: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b107e09    ; 0210c: s_and_b32 s16, s9, exec_lo
    dd 0x98108081    ; 02110: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 02114: s_cmp_lg_u32 s16, 1
    dd 0xbfa10f32    ; 02118: s_cbranch_scc0 3890
    dd 0x8b107e07    ; 0211c: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 02120: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 02124: s_cmp_lg_u32 s16, 1
    dd 0xbfa10f37    ; 02128: s_cbranch_scc0 3895
    dd 0x8b107e01    ; 0212c: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 02130: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 02134: s_cmp_lg_u32 s16, 1
    dd 0xbfa20005    ; 02138: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 0213c: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 02140: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x0000000e    ; 02144: global_store_b128 v[14:15], v[2:5], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 02150: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 02154: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbfc60000    ; 02158: s_wait_dscnt 0x0
    dd 0x380420b0    ; 0215c: v_or_b32_e32 v2, 48, v16
    dd 0xbe8b007e    ; 02160: s_mov_b32 s11, exec_lo
    dd 0x7d980412    ; 02164: v_cmpx_gt_u32_e32 s18, v2
    dd 0xbfa50025    ; 02168: s_cbranch_execz 37
    dd 0xd60b0003, 0x0445ff10, 0x00000110    ; 0216c: v_mad_u32_u24 v3, v16, 0x110, v17
    dd 0x4a240422    ; 02178: v_add_nc_u32_e32 v18, s34, v2
    dd 0x8b107e0a    ; 0217c: s_and_b32 s16, s10, exec_lo
    dd 0x98108081    ; 02180: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 02184: s_cmp_lg_u32 s16, 1
    dd 0xdbfc3300, 0x02000003    ; 02188: ds_load_b128 v[2:5], v3 offset:13056
    dd 0xd6fa000e, 0x02022402    ; 02190: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 02198: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 021a0: s_cbranch_scc1 5
    dd 0x5024190e    ; 021a4: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 021a8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 021ac: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b107e09    ; 021b8: s_and_b32 s16, s9, exec_lo
    dd 0x98108081    ; 021bc: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 021c0: s_cmp_lg_u32 s16, 1
    dd 0xbfa10f1a    ; 021c4: s_cbranch_scc0 3866
    dd 0x8b107e07    ; 021c8: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 021cc: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 021d0: s_cmp_lg_u32 s16, 1
    dd 0xbfa10f1f    ; 021d4: s_cbranch_scc0 3871
    dd 0x8b107e01    ; 021d8: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 021dc: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 021e0: s_cmp_lg_u32 s16, 1
    dd 0xbfa20005    ; 021e4: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 021e8: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 021ec: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x0000000e    ; 021f0: global_store_b128 v[14:15], v[2:5], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 021fc: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 02200: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbfc60000    ; 02204: s_wait_dscnt 0x0
    dd 0x380420b8    ; 02208: v_or_b32_e32 v2, 56, v16
    dd 0xbe8b007e    ; 0220c: s_mov_b32 s11, exec_lo
    dd 0x7d980412    ; 02210: v_cmpx_gt_u32_e32 s18, v2
    dd 0xbfa50025    ; 02214: s_cbranch_execz 37
    dd 0xd60b0003, 0x0445ff10, 0x00000110    ; 02218: v_mad_u32_u24 v3, v16, 0x110, v17
    dd 0x4a240422    ; 02224: v_add_nc_u32_e32 v18, s34, v2
    dd 0x8b107e0a    ; 02228: s_and_b32 s16, s10, exec_lo
    dd 0x98108081    ; 0222c: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 02230: s_cmp_lg_u32 s16, 1
    dd 0xdbfc3b80, 0x02000003    ; 02234: ds_load_b128 v[2:5], v3 offset:15232
    dd 0xd6fa000e, 0x02022402    ; 0223c: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 02244: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 0224c: s_cbranch_scc1 5
    dd 0x5024190e    ; 02250: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 02254: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 02258: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b107e09    ; 02264: s_and_b32 s16, s9, exec_lo
    dd 0x98108081    ; 02268: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0226c: s_cmp_lg_u32 s16, 1
    dd 0xbfa10f02    ; 02270: s_cbranch_scc0 3842
    dd 0x8b107e07    ; 02274: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 02278: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0227c: s_cmp_lg_u32 s16, 1
    dd 0xbfa10f07    ; 02280: s_cbranch_scc0 3847
    dd 0x8b107e01    ; 02284: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 02288: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 0228c: s_cmp_lg_u32 s16, 1
    dd 0xbfa20005    ; 02290: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 02294: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 02298: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x0000000e    ; 0229c: global_store_b128 v[14:15], v[2:5], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 022a8: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 022ac: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe8b0080    ; 022b0: s_mov_b32 s11, 0
    dd 0x8b6a0b7e    ; 022b4: s_and_b32 vcc_lo, exec_lo, s11
    dd 0xbfa30118    ; 022b8: s_cbranch_vccz 280
    dd 0xd60b0011, 0x0445ff10, 0x00000110    ; 022bc: v_mad_u32_u24 v17, v16, 0x110, v17
    dd 0x38242022    ; 022c8: v_or_b32_e32 v18, s34, v16
    dd 0x8b6a0a7e    ; 022cc: s_and_b32 vcc_lo, exec_lo, s10
    dd 0xbfc60000    ; 022d0: s_wait_dscnt 0x0
    dd 0xdbfc0000, 0x02000011    ; 022d4: ds_load_b128 v[2:5], v17
    dd 0xd6fa000e, 0x02022402    ; 022dc: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 022e4: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa30005    ; 022ec: s_cbranch_vccz 5
    dd 0x5024190e    ; 022f0: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 022f4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 022f8: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b0b7e09    ; 02304: s_and_b32 s11, s9, exec_lo
    dd 0x980b8081    ; 02308: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0230c: s_cmp_lg_u32 s11, 1
    dd 0xbfa10dbd    ; 02310: s_cbranch_scc0 3517
    dd 0x8b0b7e07    ; 02314: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 02318: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0231c: s_cmp_lg_u32 s11, 1
    dd 0xbfa10dc2    ; 02320: s_cbranch_scc0 3522
    dd 0x8b0b7e01    ; 02324: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 02328: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0232c: s_cmp_lg_u32 s11, 1
    dd 0xbfa20005    ; 02330: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 02334: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 02338: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x0000000e    ; 0233c: global_store_b128 v[14:15], v[2:5], off scope:SCOPE_SYS
    dd 0xd6550012, 0x02204510    ; 02348: v_add3_u32 v18, v16, s34, 8
    dd 0xbfc60000    ; 02350: s_wait_dscnt 0x0
    dd 0xdbfc0880, 0x02000011    ; 02354: ds_load_b128 v[2:5], v17 offset:2176
    dd 0x8b0b0a7e    ; 0235c: s_and_b32 s11, exec_lo, s10
    dd 0x980b8081    ; 02360: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 02364: s_cmp_lg_u32 s11, 1
    dd 0xd6fa000e, 0x02022402    ; 02368: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 02370: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 02378: s_cbranch_scc1 5
    dd 0x5024190e    ; 0237c: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 02380: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 02384: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b0b7e09    ; 02390: s_and_b32 s11, s9, exec_lo
    dd 0x980b8081    ; 02394: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 02398: s_cmp_lg_u32 s11, 1
    dd 0xbfa10dad    ; 0239c: s_cbranch_scc0 3501
    dd 0x8b0b7e07    ; 023a0: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 023a4: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 023a8: s_cmp_lg_u32 s11, 1
    dd 0xbfa10db2    ; 023ac: s_cbranch_scc0 3506
    dd 0x8b0b7e01    ; 023b0: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 023b4: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 023b8: s_cmp_lg_u32 s11, 1
    dd 0xbfa20005    ; 023bc: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 023c0: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 023c4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x0000000e    ; 023c8: global_store_b128 v[14:15], v[2:5], off scope:SCOPE_SYS
    dd 0xd6550012, 0x02404510    ; 023d4: v_add3_u32 v18, v16, s34, 16
    dd 0xbfc60000    ; 023dc: s_wait_dscnt 0x0
    dd 0xdbfc1100, 0x02000011    ; 023e0: ds_load_b128 v[2:5], v17 offset:4352
    dd 0x8b0b0a7e    ; 023e8: s_and_b32 s11, exec_lo, s10
    dd 0x980b8081    ; 023ec: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 023f0: s_cmp_lg_u32 s11, 1
    dd 0xd6fa000e, 0x02022402    ; 023f4: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 023fc: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 02404: s_cbranch_scc1 5
    dd 0x5024190e    ; 02408: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 0240c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 02410: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b0b7e09    ; 0241c: s_and_b32 s11, s9, exec_lo
    dd 0x980b8081    ; 02420: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 02424: s_cmp_lg_u32 s11, 1
    dd 0xbfa10d9d    ; 02428: s_cbranch_scc0 3485
    dd 0x8b0b7e07    ; 0242c: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 02430: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 02434: s_cmp_lg_u32 s11, 1
    dd 0xbfa10da2    ; 02438: s_cbranch_scc0 3490
    dd 0x8b0b7e01    ; 0243c: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 02440: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 02444: s_cmp_lg_u32 s11, 1
    dd 0xbfa20005    ; 02448: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 0244c: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 02450: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x0000000e    ; 02454: global_store_b128 v[14:15], v[2:5], off scope:SCOPE_SYS
    dd 0xd6550012, 0x02604510    ; 02460: v_add3_u32 v18, v16, s34, 24
    dd 0xbfc60000    ; 02468: s_wait_dscnt 0x0
    dd 0xdbfc1980, 0x02000011    ; 0246c: ds_load_b128 v[2:5], v17 offset:6528
    dd 0x8b0b0a7e    ; 02474: s_and_b32 s11, exec_lo, s10
    dd 0x980b8081    ; 02478: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0247c: s_cmp_lg_u32 s11, 1
    dd 0xd6fa000e, 0x02022402    ; 02480: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 02488: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 02490: s_cbranch_scc1 5
    dd 0x5024190e    ; 02494: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 02498: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 0249c: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b0b7e09    ; 024a8: s_and_b32 s11, s9, exec_lo
    dd 0x980b8081    ; 024ac: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 024b0: s_cmp_lg_u32 s11, 1
    dd 0xbfa10d8d    ; 024b4: s_cbranch_scc0 3469
    dd 0x8b0b7e07    ; 024b8: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 024bc: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 024c0: s_cmp_lg_u32 s11, 1
    dd 0xbfa10d92    ; 024c4: s_cbranch_scc0 3474
    dd 0x8b0b7e01    ; 024c8: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 024cc: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 024d0: s_cmp_lg_u32 s11, 1
    dd 0xbfa20005    ; 024d4: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 024d8: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 024dc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x0000000e    ; 024e0: global_store_b128 v[14:15], v[2:5], off scope:SCOPE_SYS
    dd 0xd6550012, 0x02804510    ; 024ec: v_add3_u32 v18, v16, s34, 32
    dd 0xbfc60000    ; 024f4: s_wait_dscnt 0x0
    dd 0xdbfc2200, 0x02000011    ; 024f8: ds_load_b128 v[2:5], v17 offset:8704
    dd 0x8b0b0a7e    ; 02500: s_and_b32 s11, exec_lo, s10
    dd 0x980b8081    ; 02504: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 02508: s_cmp_lg_u32 s11, 1
    dd 0xd6fa000e, 0x02022402    ; 0250c: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 02514: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 0251c: s_cbranch_scc1 5
    dd 0x5024190e    ; 02520: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 02524: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 02528: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b0b7e09    ; 02534: s_and_b32 s11, s9, exec_lo
    dd 0x980b8081    ; 02538: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0253c: s_cmp_lg_u32 s11, 1
    dd 0xbfa10d7d    ; 02540: s_cbranch_scc0 3453
    dd 0x8b0b7e07    ; 02544: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 02548: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0254c: s_cmp_lg_u32 s11, 1
    dd 0xbfa10d82    ; 02550: s_cbranch_scc0 3458
    dd 0x8b0b7e01    ; 02554: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 02558: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 0255c: s_cmp_lg_u32 s11, 1
    dd 0xbfa20005    ; 02560: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 02564: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 02568: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x0000000e    ; 0256c: global_store_b128 v[14:15], v[2:5], off scope:SCOPE_SYS
    dd 0xd6550012, 0x02a04510    ; 02578: v_add3_u32 v18, v16, s34, 40
    dd 0xbfc60000    ; 02580: s_wait_dscnt 0x0
    dd 0xdbfc2a80, 0x02000011    ; 02584: ds_load_b128 v[2:5], v17 offset:10880
    dd 0x8b0b0a7e    ; 0258c: s_and_b32 s11, exec_lo, s10
    dd 0x980b8081    ; 02590: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 02594: s_cmp_lg_u32 s11, 1
    dd 0xd6fa000e, 0x02022402    ; 02598: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 025a0: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 025a8: s_cbranch_scc1 5
    dd 0x5024190e    ; 025ac: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 025b0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 025b4: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b0b7e09    ; 025c0: s_and_b32 s11, s9, exec_lo
    dd 0x980b8081    ; 025c4: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 025c8: s_cmp_lg_u32 s11, 1
    dd 0xbfa10d6d    ; 025cc: s_cbranch_scc0 3437
    dd 0x8b0b7e07    ; 025d0: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 025d4: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 025d8: s_cmp_lg_u32 s11, 1
    dd 0xbfa10d72    ; 025dc: s_cbranch_scc0 3442
    dd 0x8b0b7e01    ; 025e0: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 025e4: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 025e8: s_cmp_lg_u32 s11, 1
    dd 0xbfa20005    ; 025ec: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 025f0: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 025f4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x0000000e    ; 025f8: global_store_b128 v[14:15], v[2:5], off scope:SCOPE_SYS
    dd 0xd6550012, 0x02c04510    ; 02604: v_add3_u32 v18, v16, s34, 48
    dd 0xbfc60000    ; 0260c: s_wait_dscnt 0x0
    dd 0xdbfc3300, 0x02000011    ; 02610: ds_load_b128 v[2:5], v17 offset:13056
    dd 0x8b0b0a7e    ; 02618: s_and_b32 s11, exec_lo, s10
    dd 0x980b8081    ; 0261c: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 02620: s_cmp_lg_u32 s11, 1
    dd 0xd6fa000e, 0x02022402    ; 02624: v_mad_nc_u64_u32 v[14:15], s2, v18, 0
    dd 0xd635000f, 0x043e2403    ; 0262c: v_mad_u32 v15, s3, v18, v15
    dd 0xbfa20005    ; 02634: s_cbranch_scc1 5
    dd 0x5024190e    ; 02638: v_add_nc_u64_e32 v[18:19], v[14:15], v[12:13]
    dd 0xbfc60000    ; 0263c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 02640: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b0b7e09    ; 0264c: s_and_b32 s11, s9, exec_lo
    dd 0x980b8081    ; 02650: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 02654: s_cmp_lg_u32 s11, 1
    dd 0xbfa10d5d    ; 02658: s_cbranch_scc0 3421
    dd 0x8b0b7e07    ; 0265c: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 02660: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 02664: s_cmp_lg_u32 s11, 1
    dd 0xbfa10d62    ; 02668: s_cbranch_scc0 3426
    dd 0x8b0b7e01    ; 0266c: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 02670: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 02674: s_cmp_lg_u32 s11, 1
    dd 0xbfa20005    ; 02678: s_cbranch_scc1 5
    dd 0x501c0d0e    ; 0267c: v_add_nc_u64_e32 v[14:15], v[14:15], v[6:7]
    dd 0xbfc60000    ; 02680: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x0000000e    ; 02684: global_store_b128 v[14:15], v[2:5], off scope:SCOPE_SYS
    dd 0xd6550010, 0x02e04510    ; 02690: v_add3_u32 v16, v16, s34, 56
    dd 0xbfc60000    ; 02698: s_wait_dscnt 0x0
    dd 0xdbfc3b80, 0x02000011    ; 0269c: ds_load_b128 v[2:5], v17 offset:15232
    dd 0xd6fa000e, 0x02022002    ; 026a4: v_mad_nc_u64_u32 v[14:15], s2, v16, 0
    dd 0x8b020a7e    ; 026ac: s_and_b32 s2, exec_lo, s10
    dd 0x98028081    ; 026b0: s_cselect_b32 s2, 1, 0
    dd 0xbf078102    ; 026b4: s_cmp_lg_u32 s2, 1
    dd 0xd635000f, 0x043e2003    ; 026b8: v_mad_u32 v15, s3, v16, v15
    dd 0xbfa20005    ; 026c0: s_cbranch_scc1 5
    dd 0x5018190e    ; 026c4: v_add_nc_u64_e32 v[12:13], v[14:15], v[12:13]
    dd 0xbfc60000    ; 026c8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x0000000c    ; 026cc: global_store_b128 v[12:13], v[2:5], off scope:SCOPE_SYS
    dd 0x8b027e09    ; 026d8: s_and_b32 s2, s9, exec_lo
    dd 0x98028081    ; 026dc: s_cselect_b32 s2, 1, 0
    dd 0xbf078102    ; 026e0: s_cmp_lg_u32 s2, 1
    dd 0xbfa10d4d    ; 026e4: s_cbranch_scc0 3405
    dd 0x8b027e07    ; 026e8: s_and_b32 s2, s7, exec_lo
    dd 0x98028081    ; 026ec: s_cselect_b32 s2, 1, 0
    dd 0xbf078102    ; 026f0: s_cmp_lg_u32 s2, 1
    dd 0xbfa10d52    ; 026f4: s_cbranch_scc0 3410
    dd 0x8b017e01    ; 026f8: s_and_b32 s1, s1, exec_lo
    dd 0x98018081    ; 026fc: s_cselect_b32 s1, 1, 0
    dd 0xbf078101    ; 02700: s_cmp_lg_u32 s1, 1
    dd 0xbfa20005    ; 02704: s_cbranch_scc1 5
    dd 0x500c0d0e    ; 02708: v_add_nc_u64_e32 v[6:7], v[14:15], v[6:7]
    dd 0xbfc60000    ; 0270c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000006    ; 02710: global_store_b128 v[6:7], v[2:5], off scope:SCOPE_SYS
    dd 0xbe810080    ; 0271c: s_mov_b32 s1, 0
    dd 0x8b017e01    ; 02720: s_and_b32 s1, s1, exec_lo
    dd 0x98018081    ; 02724: s_cselect_b32 s1, 1, 0
    dd 0xbf078101    ; 02728: s_cmp_lg_u32 s1, 1
    dd 0xbfa208f1    ; 0272c: s_cbranch_scc1 2289
    dd 0xbfc60000    ; 02730: s_wait_dscnt 0x0
    dd 0x7e000000    ; 02734: v_nop
    dd 0x7e000000    ; 02738: v_nop
    dd 0x7e000000    ; 0273c: v_nop
    dd 0xcf452083, 0x00010022, 0x04549715    ; 02740: v_dual_lshlrev_b32 v21, 3, v1 :: v_dual_bitop2_b32 v4, s34, v151 bitop3:0x54
    dd 0x96010f32    ; 0274c: s_mul_i32 s1, s50, s15
    dd 0xd6560014, 0x03fd0501, 0x7fffff20    ; 02750: v_lshl_or_b32 v20, v1, 2, 0x7fffff20
    dd 0x81020100    ; 0275c: s_add_co_i32 s2, s0, s1
    dd 0xd44c0000, 0x0202080e    ; 02760: v_cmp_gt_u32_e64 s0, s14, v4
    dd 0xbf068330    ; 02768: s_cmp_eq_u32 s48, 3
    dd 0x7c940280    ; 0276c: v_cmp_eq_u32_e32 vcc_lo, 0, v1
    dd 0x980380c1    ; 02770: s_cselect_b32 s3, -1, 0
    dd 0x84078108    ; 02774: s_lshl_b32 s7, s8, 1
    dd 0x8c090006    ; 02778: s_or_b32 s9, s6, s0
    dd 0xbe802009    ; 0277c: s_and_saveexec_b32 s0, s9
    dd 0xbfa50415    ; 02780: s_cbranch_execz 1045
    dd 0x7e043a80    ; 02784: v_mov_b64_e32 v[2:3], 0
    dd 0x8b097e03    ; 02788: s_and_b32 s9, s3, exec_lo
    dd 0x98098081    ; 0278c: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 02790: s_cmp_lg_u32 s9, 1
    dd 0xbfa20009    ; 02794: s_cbranch_scc1 9
    dd 0x7e0a0280    ; 02798: v_mov_b32_e32 v5, 0
    dd 0xd6520002, 0x01310504    ; 0279c: v_lshl_add_u64 v[2:3], v[4:5], 2, s[76:77]
    dd 0xee05007c, 0x00000004, 0x00000002    ; 027a4: global_load_b32 v4, v[2:3], off
    dd 0xbfc00000    ; 027b0: s_wait_loadcnt 0x0
    dd 0x3e040888    ; 027b4: v_lshlrev_b64_e32 v[2:3], 8, v[4:5]
    dd 0x5004041e    ; 027b8: v_add_nc_u64_e32 v[2:3], s[30:31], v[2:3]
    dd 0xd6100005, 0x0205218a    ; 027bc: v_bfe_u32 v5, v138, 16, 1
    dd 0xd6100006, 0x0205216b    ; 027c4: v_bfe_u32 v6, v107, 16, 1
    dd 0xd6100007, 0x0205218b    ; 027cc: v_bfe_u32 v7, v139, 16, 1
    dd 0xd6100008, 0x0205216c    ; 027d4: v_bfe_u32 v8, v108, 16, 1
    dd 0xd6100009, 0x0205218c    ; 027dc: v_bfe_u32 v9, v140, 16, 1
    dd 0xd610000b, 0x0205218e    ; 027e4: v_bfe_u32 v11, v142, 16, 1
    dd 0xd610000c, 0x0205216f    ; 027ec: v_bfe_u32 v12, v111, 16, 1
    dd 0xd6550005, 0x03fe0b8a, 0x00007fff    ; 027f4: v_add3_u32 v5, v138, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d6b, 0x00007fff    ; 02800: v_add3_u32 v6, v107, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f8b, 0x00007fff    ; 0280c: v_add3_u32 v7, v139, v7, 0x7fff
    dd 0xd6550008, 0x03fe116c, 0x00007fff    ; 02818: v_add3_u32 v8, v108, v8, 0x7fff
    dd 0xd6550009, 0x03fe138c, 0x00007fff    ; 02824: v_add3_u32 v9, v140, v9, 0x7fff
    dd 0xd655000b, 0x03fe178e, 0x00007fff    ; 02830: v_add3_u32 v11, v142, v11, 0x7fff
    dd 0xd655000d, 0x03fe196f, 0x00007fff    ; 0283c: v_add3_u32 v13, v111, v12, 0x7fff
    dd 0xd6100004, 0x0205216a    ; 02848: v_bfe_u32 v4, v106, 16, 1
    dd 0x361c0aff, 0xffff0000    ; 02850: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x360a0cff, 0xffff0000    ; 02858: v_and_b32_e32 v5, 0xffff0000, v6
    dd 0x361e0eff, 0xffff0000    ; 02860: v_and_b32_e32 v15, 0xffff0000, v7
    dd 0x360c10ff, 0xffff0000    ; 02868: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0x361012ff, 0xffff0000    ; 02870: v_and_b32_e32 v8, 0xffff0000, v9
    dd 0xd6100007, 0x0205216d    ; 02878: v_bfe_u32 v7, v109, 16, 1
    dd 0xd6100009, 0x0205218d    ; 02880: v_bfe_u32 v9, v141, 16, 1
    dd 0xd610000a, 0x0205216e    ; 02888: v_bfe_u32 v10, v110, 16, 1
    dd 0x361816ff, 0xffff0000    ; 02890: v_and_b32_e32 v12, 0xffff0000, v11
    dd 0x36161aff, 0xffff0000    ; 02898: v_and_b32_e32 v11, 0xffff0000, v13
    dd 0xd610000d, 0x0205218f    ; 028a0: v_bfe_u32 v13, v143, 16, 1
    dd 0xd6100010, 0x02052170    ; 028a8: v_bfe_u32 v16, v112, 16, 1
    dd 0xd6100011, 0x02052190    ; 028b0: v_bfe_u32 v17, v144, 16, 1
    dd 0xd6100012, 0x02052171    ; 028b8: v_bfe_u32 v18, v113, 16, 1
    dd 0xd6100013, 0x02052191    ; 028c0: v_bfe_u32 v19, v145, 16, 1
    dd 0xd6550004, 0x03fe096a, 0x00007fff    ; 028c8: v_add3_u32 v4, v106, v4, 0x7fff
    dd 0xd6550007, 0x03fe0f6d, 0x00007fff    ; 028d4: v_add3_u32 v7, v109, v7, 0x7fff
    dd 0xd6550009, 0x03fe138d, 0x00007fff    ; 028e0: v_add3_u32 v9, v141, v9, 0x7fff
    dd 0xd655000a, 0x03fe156e, 0x00007fff    ; 028ec: v_add3_u32 v10, v110, v10, 0x7fff
    dd 0xd655000d, 0x03fe1b8f, 0x00007fff    ; 028f8: v_add3_u32 v13, v143, v13, 0x7fff
    dd 0xd6550010, 0x03fe2170, 0x00007fff    ; 02904: v_add3_u32 v16, v112, v16, 0x7fff
    dd 0xd6550011, 0x03fe2390, 0x00007fff    ; 02910: v_add3_u32 v17, v144, v17, 0x7fff
    dd 0xd6550016, 0x03fe2571, 0x00007fff    ; 0291c: v_add3_u32 v22, v113, v18, 0x7fff
    dd 0xd6550017, 0x03fe2791, 0x00007fff    ; 02928: v_add3_u32 v23, v145, v19, 0x7fff
    dd 0x360808ff, 0xffff0000    ; 02934: v_and_b32_e32 v4, 0xffff0000, v4
    dd 0x360e0eff, 0xffff0000    ; 0293c: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x361212ff, 0xffff0000    ; 02944: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361414ff, 0xffff0000    ; 0294c: v_and_b32_e32 v10, 0xffff0000, v10
    dd 0x361a1aff, 0xffff0000    ; 02954: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0x362420ff, 0xffff0000    ; 0295c: v_and_b32_e32 v18, 0xffff0000, v16
    dd 0x362022ff, 0xffff0000    ; 02964: v_and_b32_e32 v16, 0xffff0000, v17
    dd 0x36262cff, 0xffff0000    ; 0296c: v_and_b32_e32 v19, 0xffff0000, v22
    dd 0x36222eff, 0xffff0000    ; 02974: v_and_b32_e32 v17, 0xffff0000, v23
    dd 0x8b097e03    ; 0297c: s_and_b32 s9, s3, exec_lo
    dd 0x98098081    ; 02980: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 02984: s_cmp_lg_u32 s9, 1
    dd 0xbfa200ff    ; 02988: s_cbranch_scc1 255
    dd 0x9309ff02, 0x00040005    ; 0298c: s_bfe_u32 s9, s2, 0x40005
    dd 0xbf0a8e09    ; 02994: s_cmp_lt_u32 s9, 14
    dd 0xbfa200fb    ; 02998: s_cbranch_scc1 251
    dd 0x84098409    ; 0299c: s_lshl_b32 s9, s9, 4
    dd 0xca10010e, 0x2d2e0107    ; 029a0: v_dual_mov_b32 v45, v14 :: v_dual_mov_b32 v46, v7
    dd 0xd647001e, 0x02062809    ; 029a8: v_add_lshl_u32 v30, s9, v20, 1
    dd 0xca100080, 0x1f300109    ; 029b0: v_dual_mov_b32 v31, 0 :: v_dual_mov_b32 v48, v9
    dd 0xcf20810b, 0x0000010d, 0x34000032    ; 029b8: v_dual_mov_b32 v50, v11 :: v_dual_mov_b32 v52, v13
    dd 0xca2c0113, 0x36163c9f    ; 029c4: v_dual_mov_b32 v54, v19 :: v_dual_ashrrev_i32 v23, 31, v30
    dd 0x7e2c031e    ; 029cc: v_mov_b32_e32 v22, v30
    dd 0xd652001a, 0x0409051e    ; 029d0: v_lshl_add_u64 v[26:27], v[30:31], 2, v[2:3]
    dd 0xcf408090, 0x001e010f, 0x2c00001e    ; 029d8: v_dual_add_nc_u32 v30, 16, v30 :: v_dual_mov_b32 v44, v15
    dd 0xd6520020, 0x04090516    ; 029e4: v_lshl_add_u64 v[32:33], v[22:23], 2, v[2:3]
    dd 0xbf850001    ; 029ec: s_clause 0x1
    dd 0xee05007c, 0x00000026, 0x0000001a    ; 029f0: global_load_b32 v38, v[26:27], off
    dd 0xee05c07c, 0x00000016, 0x00000420    ; 029fc: global_load_b128 v[22:25], v[32:33], off offset:4
    dd 0xd6520022, 0x0409051e    ; 02a08: v_lshl_add_u64 v[34:35], v[30:31], 2, v[2:3]
    dd 0x343e3c9f    ; 02a10: v_ashrrev_i32_e32 v31, 31, v30
    dd 0xbf850001    ; 02a14: s_clause 0x1
    dd 0xee05807c, 0x0000001a, 0x00001420    ; 02a18: global_load_b96 v[26:28], v[32:33], off offset:20
    dd 0xee05007c, 0x00000028, 0x00000022    ; 02a24: global_load_b32 v40, v[34:35], off
    dd 0x7e700311    ; 02a30: v_mov_b32_e32 v56, v17
    dd 0xd652002a, 0x0409051e    ; 02a34: v_lshl_add_u64 v[42:43], v[30:31], 2, v[2:3]
    dd 0xbf850001    ; 02a3c: s_clause 0x1
    dd 0xee05c07c, 0x0000001e, 0x0000042a    ; 02a40: global_load_b128 v[30:33], v[42:43], off offset:4
    dd 0xee05807c, 0x00000022, 0x0000142a    ; 02a4c: global_load_b96 v[34:36], v[42:43], off offset:20
    dd 0xbfc50000    ; 02a58: s_wait_xcnt 0x0
    dd 0xca100105, 0x2a2a0104    ; 02a5c: v_dual_mov_b32 v42, v5 :: v_dual_mov_b32 v43, v4
    dd 0xbfc00005    ; 02a64: s_wait_loadcnt 0x5
    dd 0xcc284004, 0x12020926    ; 02a68: v_pk_mul_f32 v[4:5], v[38:39], v[4:5] op_sel_hi:[0,1]
    dd 0xbfc00004    ; 02a70: s_wait_loadcnt 0x4
    dd 0xcc28402a, 0x12025516    ; 02a74: v_pk_mul_f32 v[42:43], v[22:23], v[42:43] op_sel_hi:[0,1]
    dd 0xca100118, 0x273a0119    ; 02a7c: v_dual_mov_b32 v39, v24 :: v_dual_mov_b32 v58, v25
    dd 0xbfc00003    ; 02a84: s_wait_loadcnt 0x3
    dd 0xca100118, 0x163c011c    ; 02a88: v_dual_mov_b32 v22, v24 :: v_dual_mov_b32 v61, v28
    dd 0xca10011a, 0x3b3c011b    ; 02a90: v_dual_mov_b32 v59, v26 :: v_dual_mov_b32 v60, v27
    dd 0xca10011a, 0x181c011b    ; 02a98: v_dual_mov_b32 v24, v26 :: v_dual_mov_b32 v29, v27
    dd 0xcc29421a, 0x5a025504    ; 02aa0: v_pk_add_f32 v[26:27], v[4:5], v[42:43] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294004, 0x1a025504    ; 02aa8: v_pk_add_f32 v[4:5], v[4:5], v[42:43]
    dd 0x7e4c0317    ; 02ab0: v_mov_b32_e32 v38, v23
    dd 0xbfc00002    ; 02ab4: s_wait_loadcnt 0x2
    dd 0xcc28400e, 0x12021d28    ; 02ab8: v_pk_mul_f32 v[14:15], v[40:41], v[14:15] op_sel_hi:[0,1]
    dd 0xbfc00001    ; 02ac0: s_wait_loadcnt 0x1
    dd 0xca10011f, 0x28280120    ; 02ac4: v_dual_mov_b32 v40, v31 :: v_dual_mov_b32 v41, v32
    dd 0xd6100004, 0x02052105    ; 02acc: v_bfe_u32 v4, v5, 16, 1
    dd 0xbfc00000    ; 02ad4: s_wait_loadcnt 0x0
    dd 0xca100121, 0x2a2a0122    ; 02ad8: v_dual_mov_b32 v42, v33 :: v_dual_mov_b32 v43, v34
    dd 0xcc28402c, 0x1202591e    ; 02ae0: v_pk_mul_f32 v[44:45], v[30:31], v[44:45] op_sel_hi:[0,1]
    dd 0xcc284006, 0x0a020d26    ; 02ae8: v_pk_mul_f32 v[6:7], v[38:39], v[6:7] op_sel_hi:[1,0]
    dd 0xcc284016, 0x0a025d16    ; 02af0: v_pk_mul_f32 v[22:23], v[22:23], v[46:47] op_sel_hi:[1,0]
    dd 0xcf208120, 0x00000122, 0x2000001e    ; 02af8: v_dual_mov_b32 v30, v32 :: v_dual_mov_b32 v32, v34
    dd 0xcc28400a, 0x0a02153a    ; 02b04: v_pk_mul_f32 v[10:11], v[58:59], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a026518    ; 02b0c: v_pk_mul_f32 v[24:25], v[24:25], v[50:51] op_sel_hi:[1,0]
    dd 0xca100123, 0x3e3e0124    ; 02b14: v_dual_mov_b32 v62, v35 :: v_dual_mov_b32 v63, v36
    dd 0xcc284012, 0x0a02253c    ; 02b1c: v_pk_mul_f32 v[18:19], v[60:61], v[18:19] op_sel_hi:[1,0]
    dd 0xcc28401c, 0x0a026d1c    ; 02b24: v_pk_mul_f32 v[28:29], v[28:29], v[54:55] op_sel_hi:[1,0]
    dd 0xd6550004, 0x03fe0905, 0x00007fff    ; 02b2c: v_add3_u32 v4, v5, v4, 0x7fff
    dd 0x7e4a0323    ; 02b38: v_mov_b32_e32 v37, v35
    dd 0xcc294226, 0x5a022d06    ; 02b3c: v_pk_add_f32 v[38:39], v[6:7], v[22:23] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294006, 0x1a022d06    ; 02b44: v_pk_add_f32 v[6:7], v[6:7], v[22:23]
    dd 0xcc284008, 0x0a021128    ; 02b4c: v_pk_mul_f32 v[8:9], v[40:41], v[8:9] op_sel_hi:[1,0]
    dd 0xcc284016, 0x0a02611e    ; 02b54: v_pk_mul_f32 v[22:23], v[30:31], v[48:49] op_sel_hi:[1,0]
    dd 0xcc29421e, 0x5a02310a    ; 02b5c: v_pk_add_f32 v[30:31], v[10:11], v[24:25] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400a, 0x1a02310a    ; 02b64: v_pk_add_f32 v[10:11], v[10:11], v[24:25]
    dd 0xcc28400c, 0x0a02192a    ; 02b6c: v_pk_mul_f32 v[12:13], v[42:43], v[12:13] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a026920    ; 02b74: v_pk_mul_f32 v[24:25], v[32:33], v[52:53] op_sel_hi:[1,0]
    dd 0xcc294220, 0x5a023912    ; 02b7c: v_pk_add_f32 v[32:33], v[18:19], v[28:29] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294012, 0x1a023912    ; 02b84: v_pk_add_f32 v[18:19], v[18:19], v[28:29]
    dd 0xcc284010, 0x0a02213e    ; 02b8c: v_pk_mul_f32 v[16:17], v[62:63], v[16:17] op_sel_hi:[1,0]
    dd 0x360a08ff, 0xffff0000    ; 02b94: v_and_b32_e32 v5, 0xffff0000, v4
    dd 0xcc28401c, 0x0a027124    ; 02b9c: v_pk_mul_f32 v[28:29], v[36:37], v[56:57] op_sel_hi:[1,0]
    dd 0xcc294222, 0x5a02590e    ; 02ba4: v_pk_add_f32 v[34:35], v[14:15], v[44:45] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400e, 0x1a02590e    ; 02bac: v_pk_add_f32 v[14:15], v[14:15], v[44:45]
    dd 0xcc294224, 0x5a022d08    ; 02bb4: v_pk_add_f32 v[36:37], v[8:9], v[22:23] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294008, 0x1a022d08    ; 02bbc: v_pk_add_f32 v[8:9], v[8:9], v[22:23]
    dd 0xcc294216, 0x5a02310c    ; 02bc4: v_pk_add_f32 v[22:23], v[12:13], v[24:25] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400c, 0x1a02310c    ; 02bcc: v_pk_add_f32 v[12:13], v[12:13], v[24:25]
    dd 0xd6100006, 0x0205211a    ; 02bd4: v_bfe_u32 v6, v26, 16, 1
    dd 0xd6100008, 0x02052113    ; 02bdc: v_bfe_u32 v8, v19, 16, 1
    dd 0xd610000a, 0x02052120    ; 02be4: v_bfe_u32 v10, v32, 16, 1
    dd 0xd610000c, 0x0205210b    ; 02bec: v_bfe_u32 v12, v11, 16, 1
    dd 0xd610000e, 0x0205211e    ; 02bf4: v_bfe_u32 v14, v30, 16, 1
    dd 0xcc294218, 0x5a023910    ; 02bfc: v_pk_add_f32 v[24:25], v[16:17], v[28:29] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294010, 0x1a023910    ; 02c04: v_pk_add_f32 v[16:17], v[16:17], v[28:29]
    dd 0xd6100012, 0x02052107    ; 02c0c: v_bfe_u32 v18, v7, 16, 1
    dd 0xd6100017, 0x02052126    ; 02c14: v_bfe_u32 v23, v38, 16, 1
    dd 0xd6550006, 0x03fe0d1a, 0x00007fff    ; 02c1c: v_add3_u32 v6, v26, v6, 0x7fff
    dd 0xd6100010, 0x0205210f    ; 02c28: v_bfe_u32 v16, v15, 16, 1
    dd 0xd6100019, 0x02052122    ; 02c30: v_bfe_u32 v25, v34, 16, 1
    dd 0xd655000e, 0x03fe1d1e, 0x00007fff    ; 02c38: v_add3_u32 v14, v30, v14, 0x7fff
    dd 0xd655000b, 0x03fe190b, 0x00007fff    ; 02c44: v_add3_u32 v11, v11, v12, 0x7fff
    dd 0xd655000a, 0x03fe1520, 0x00007fff    ; 02c50: v_add3_u32 v10, v32, v10, 0x7fff
    dd 0xd6550008, 0x03fe1113, 0x00007fff    ; 02c5c: v_add3_u32 v8, v19, v8, 0x7fff
    dd 0xd610000c, 0x02052111    ; 02c68: v_bfe_u32 v12, v17, 16, 1
    dd 0xd610001a, 0x02052118    ; 02c70: v_bfe_u32 v26, v24, 16, 1
    dd 0xd610001b, 0x0205210d    ; 02c78: v_bfe_u32 v27, v13, 16, 1
    dd 0xd610001c, 0x02052116    ; 02c80: v_bfe_u32 v28, v22, 16, 1
    dd 0xd610001d, 0x02052109    ; 02c88: v_bfe_u32 v29, v9, 16, 1
    dd 0xd610001e, 0x02052124    ; 02c90: v_bfe_u32 v30, v36, 16, 1
    dd 0xd6550017, 0x03fe2f26, 0x00007fff    ; 02c98: v_add3_u32 v23, v38, v23, 0x7fff
    dd 0xd6550007, 0x03fe2507, 0x00007fff    ; 02ca4: v_add3_u32 v7, v7, v18, 0x7fff
    dd 0xd6550019, 0x03fe3322, 0x00007fff    ; 02cb0: v_add3_u32 v25, v34, v25, 0x7fff
    dd 0xd655000f, 0x03fe210f, 0x00007fff    ; 02cbc: v_add3_u32 v15, v15, v16, 0x7fff
    dd 0x362610ff, 0xffff0000    ; 02cc8: v_and_b32_e32 v19, 0xffff0000, v8
    dd 0x362414ff, 0xffff0000    ; 02cd0: v_and_b32_e32 v18, 0xffff0000, v10
    dd 0x36141cff, 0xffff0000    ; 02cd8: v_and_b32_e32 v10, 0xffff0000, v14
    dd 0xd6550008, 0x03fe3d24, 0x00007fff    ; 02ce0: v_add3_u32 v8, v36, v30, 0x7fff
    dd 0xd6550009, 0x03fe3b09, 0x00007fff    ; 02cec: v_add3_u32 v9, v9, v29, 0x7fff
    dd 0xd655000c, 0x03fe1911, 0x00007fff    ; 02cf8: v_add3_u32 v12, v17, v12, 0x7fff
    dd 0xd655000e, 0x03fe3518, 0x00007fff    ; 02d04: v_add3_u32 v14, v24, v26, 0x7fff
    dd 0xd655000d, 0x03fe370d, 0x00007fff    ; 02d10: v_add3_u32 v13, v13, v27, 0x7fff
    dd 0xd6550016, 0x03fe3916, 0x00007fff    ; 02d1c: v_add3_u32 v22, v22, v28, 0x7fff
    dd 0x36080cff, 0xffff0000    ; 02d28: v_and_b32_e32 v4, 0xffff0000, v6
    dd 0x361616ff, 0xffff0000    ; 02d30: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0x360e0eff, 0xffff0000    ; 02d38: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x360c2eff, 0xffff0000    ; 02d40: v_and_b32_e32 v6, 0xffff0000, v23
    dd 0x361e1eff, 0xffff0000    ; 02d48: v_and_b32_e32 v15, 0xffff0000, v15
    dd 0x362218ff, 0xffff0000    ; 02d50: v_and_b32_e32 v17, 0xffff0000, v12
    dd 0x36201cff, 0xffff0000    ; 02d58: v_and_b32_e32 v16, 0xffff0000, v14
    dd 0x361a1aff, 0xffff0000    ; 02d60: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0x36182cff, 0xffff0000    ; 02d68: v_and_b32_e32 v12, 0xffff0000, v22
    dd 0x361212ff, 0xffff0000    ; 02d70: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361010ff, 0xffff0000    ; 02d78: v_and_b32_e32 v8, 0xffff0000, v8
    dd 0x361c32ff, 0xffff0000    ; 02d80: v_and_b32_e32 v14, 0xffff0000, v25
    dd 0xd62a0516, 0x04390104    ; 02d88: v_max3_num_f32 v22, |v4|, 0, |v14|
    dd 0xca100104, 0x18180106    ; 02d90: v_dual_mov_b32 v24, v4 :: v_dual_mov_b32 v25, v6
    dd 0xd60b001c, 0x0015ff97, 0x00000090    ; 02d98: v_mad_u32_u24 v28, v151, 0x90, s5
    dd 0xca10010a, 0x1a1a0112    ; 02da4: v_dual_mov_b32 v26, v10 :: v_dual_mov_b32 v27, v18
    dd 0xd62a0616, 0x043e0b16    ; 02dac: v_max3_num_f32 v22, v22, |v5|, |v15|
    dd 0xca100108, 0x1f20010c    ; 02db4: v_dual_mov_b32 v31, v8 :: v_dual_mov_b32 v32, v12
    dd 0x7f3a3880    ; 02dbc: v_mov_b16_e32 v29.h, 0
    dd 0xbe8900ff, 0xc3e00000    ; 02dc0: s_mov_b32 s9, 0xc3e00000
    dd 0xd62a0616, 0x04220d16    ; 02dc8: v_max3_num_f32 v22, v22, |v6|, |v8|
    dd 0xcf20810f, 0x0000010e, 0x1e000008    ; 02dd0: v_dual_mov_b32 v8, v15 :: v_dual_mov_b32 v30, v14
    dd 0x7e44399d    ; 02ddc: v_mov_b16_e32 v34.l, v29.h
    dd 0x7f44399d    ; 02de0: v_mov_b16_e32 v34.h, v29.h
    dd 0xd62a0616, 0x04260f16    ; 02de4: v_max3_num_f32 v22, v22, |v7|, |v9|
    dd 0x7e46399d    ; 02dec: v_mov_b16_e32 v35.l, v29.h
    dd 0x7f46399d    ; 02df0: v_mov_b16_e32 v35.h, v29.h
    dd 0x7e3a399d    ; 02df4: v_mov_b16_e32 v29.l, v29.h
    dd 0xd62a0616, 0x04321516    ; 02df8: v_max3_num_f32 v22, v22, |v10|, |v12|
    dd 0xd62a0616, 0x04361716    ; 02e00: v_max3_num_f32 v22, v22, |v11|, |v13|
    dd 0xd62a0616, 0x04422516    ; 02e08: v_max3_num_f32 v22, v22, |v18|, |v16|
    dd 0x7e24030b    ; 02e10: v_mov_b32_e32 v18, v11
    dd 0xd62a0616, 0x04462716    ; 02e14: v_max3_num_f32 v22, v22, |v19|, |v17|
    dd 0xd6730017, 0x02812116    ; 02e1c: v_permlane_xor_b32 v23, v22, 16, 32
    dd 0xd62a0004, 0x03fe2f16, 0x38d1b717    ; 02e24: v_max3_num_f32 v4, v22, v23, 0x38d1b717
    dd 0x4a2c2b1c    ; 02e30: v_add_nc_u32_e32 v22, v28, v21
    dd 0x7e38399d    ; 02e34: v_mov_b16_e32 v28.l, v29.h
    dd 0x7f38399d    ; 02e38: v_mov_b16_e32 v28.h, v29.h
    dd 0xc8d008ff, 0x04200110, 0x3b124925    ; 02e3c: v_dual_mul_f32 v4, 0x3b124925, v4 :: v_dual_mov_b32 v33, v16
    dd 0xbe8a00ff, 0x007fffff    ; 02e48: s_mov_b32 s10, 0x7fffff
    dd 0xcf21010d, 0x0000000a, 0x04000410    ; 02e50: v_dual_mov_b32 v16, v13 :: v_dual_add_nc_u32 v4, s10, v4
    dd 0x360c08ff, 0xff800000    ; 02e5c: v_and_b32_e32 v6, 0xff800000, v4
    dd 0xbe8a00ff, 0x7f000000    ; 02e64: s_mov_b32 s10, 0x7f000000
    dd 0xcf50800a, 0x00060105, 0x0600000a    ; 02e6c: v_dual_sub_nc_u32 v10, s10, v6 :: v_dual_mov_b32 v6, v5
    dd 0xcc28400c, 0x0a021518    ; 02e78: v_pk_mul_f32 v[12:13], v[24:25], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284006, 0x0a021506    ; 02e80: v_pk_mul_f32 v[6:7], v[6:7], v[10:11] op_sel_hi:[1,0]
    dd 0xcc28400e, 0x0a02151a    ; 02e88: v_pk_mul_f32 v[14:15], v[26:27], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284012, 0x0a021512    ; 02e90: v_pk_mul_f32 v[18:19], v[18:19], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a02151e    ; 02e98: v_pk_mul_f32 v[24:25], v[30:31], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284008, 0x0a021508    ; 02ea0: v_pk_mul_f32 v[8:9], v[8:9], v[10:11] op_sel_hi:[1,0]
    dd 0xcc28401a, 0x0a021520    ; 02ea8: v_pk_mul_f32 v[26:27], v[32:33], v[10:11] op_sel_hi:[1,0]
    dd 0xcc28400a, 0x0a021510    ; 02eb0: v_pk_mul_f32 v[10:11], v[16:17], v[10:11] op_sel_hi:[1,0]
    dd 0xd6310005, 0x03fc130d, 0x43e00000    ; 02eb8: v_med3_num_f32 v5, v13, s9, 0x43e00000
    dd 0xd631000c, 0x03fc130c, 0x43e00000    ; 02ec4: v_med3_num_f32 v12, v12, s9, 0x43e00000
    dd 0xd6310007, 0x03fc1307, 0x43e00000    ; 02ed0: v_med3_num_f32 v7, v7, s9, 0x43e00000
    dd 0xd6310006, 0x03fc1306, 0x43e00000    ; 02edc: v_med3_num_f32 v6, v6, s9, 0x43e00000
    dd 0xd631000d, 0x03fc130f, 0x43e00000    ; 02ee8: v_med3_num_f32 v13, v15, s9, 0x43e00000
    dd 0xd631000e, 0x03fc130e, 0x43e00000    ; 02ef4: v_med3_num_f32 v14, v14, s9, 0x43e00000
    dd 0xd631000f, 0x03fc1313, 0x43e00000    ; 02f00: v_med3_num_f32 v15, v19, s9, 0x43e00000
    dd 0xd6310010, 0x03fc1312, 0x43e00000    ; 02f0c: v_med3_num_f32 v16, v18, s9, 0x43e00000
    dd 0xd6310011, 0x03fc1319, 0x43e00000    ; 02f18: v_med3_num_f32 v17, v25, s9, 0x43e00000
    dd 0xd6310012, 0x03fc1318, 0x43e00000    ; 02f24: v_med3_num_f32 v18, v24, s9, 0x43e00000
    dd 0xd6310009, 0x03fc1309, 0x43e00000    ; 02f30: v_med3_num_f32 v9, v9, s9, 0x43e00000
    dd 0xd6310008, 0x03fc1308, 0x43e00000    ; 02f3c: v_med3_num_f32 v8, v8, s9, 0x43e00000
    dd 0xd6310013, 0x03fc131b, 0x43e00000    ; 02f48: v_med3_num_f32 v19, v27, s9, 0x43e00000
    dd 0xd6310017, 0x03fc131a, 0x43e00000    ; 02f54: v_med3_num_f32 v23, v26, s9, 0x43e00000
    dd 0xd631000b, 0x03fc130b, 0x43e00000    ; 02f60: v_med3_num_f32 v11, v11, s9, 0x43e00000
    dd 0xd631000a, 0x03fc130a, 0x43e00000    ; 02f6c: v_med3_num_f32 v10, v10, s9, 0x43e00000
    dd 0xd7690022, 0x02020d0c    ; 02f78: v_cvt_pk_fp8_f32 v34.l, v12, v6
    dd 0xd7694022, 0x02020f05    ; 02f80: v_cvt_pk_fp8_f32 v34.h, v5, v7 op_sel:[0,0,1]
    dd 0xd7690023, 0x0202210e    ; 02f88: v_cvt_pk_fp8_f32 v35.l, v14, v16
    dd 0xd7694023, 0x02021f0d    ; 02f90: v_cvt_pk_fp8_f32 v35.h, v13, v15 op_sel:[0,0,1]
    dd 0xd769001c, 0x02021112    ; 02f98: v_cvt_pk_fp8_f32 v28.l, v18, v8
    dd 0xd769401c, 0x02021311    ; 02fa0: v_cvt_pk_fp8_f32 v28.h, v17, v9 op_sel:[0,0,1]
    dd 0xd769001d, 0x02021517    ; 02fa8: v_cvt_pk_fp8_f32 v29.l, v23, v10
    dd 0xd769401d, 0x02021713    ; 02fb0: v_cvt_pk_fp8_f32 v29.h, v19, v11 op_sel:[0,0,1]
    dd 0xd6460017, 0x001d0597    ; 02fb8: v_lshl_add_u32 v23, v151, 2, s7
    dd 0xd9380200, 0x001c2216    ; 02fc0: ds_store_2addr_b64 v22, v[34:35], v[28:29] offset1:2
    dd 0xbe89206a    ; 02fc8: s_and_saveexec_b32 s9, vcc_lo
    dd 0x32080897    ; 02fcc: v_lshrrev_b32_e32 v4, 23, v4
    dd 0xd8782400, 0x00000417    ; 02fd0: ds_store_b8 v23, v4 offset:9216
    dd 0x8c7e097e    ; 02fd8: s_or_b32 exec_lo, exec_lo, s9
    dd 0xd6100005, 0x0205217a    ; 02fdc: v_bfe_u32 v5, v122, 16, 1
    dd 0xd6100006, 0x02052183    ; 02fe4: v_bfe_u32 v6, v131, 16, 1
    dd 0xd6100007, 0x0205217b    ; 02fec: v_bfe_u32 v7, v123, 16, 1
    dd 0xd6100008, 0x02052184    ; 02ff4: v_bfe_u32 v8, v132, 16, 1
    dd 0xd6100009, 0x0205217c    ; 02ffc: v_bfe_u32 v9, v124, 16, 1
    dd 0xd610000b, 0x0205217e    ; 03004: v_bfe_u32 v11, v126, 16, 1
    dd 0xd610000c, 0x02052187    ; 0300c: v_bfe_u32 v12, v135, 16, 1
    dd 0xd6550005, 0x03fe0b7a, 0x00007fff    ; 03014: v_add3_u32 v5, v122, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d83, 0x00007fff    ; 03020: v_add3_u32 v6, v131, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f7b, 0x00007fff    ; 0302c: v_add3_u32 v7, v123, v7, 0x7fff
    dd 0xd6550008, 0x03fe1184, 0x00007fff    ; 03038: v_add3_u32 v8, v132, v8, 0x7fff
    dd 0xd6550009, 0x03fe137c, 0x00007fff    ; 03044: v_add3_u32 v9, v124, v9, 0x7fff
    dd 0xd655000b, 0x03fe177e, 0x00007fff    ; 03050: v_add3_u32 v11, v126, v11, 0x7fff
    dd 0xd655000d, 0x03fe1987, 0x00007fff    ; 0305c: v_add3_u32 v13, v135, v12, 0x7fff
    dd 0xd6100004, 0x02052182    ; 03068: v_bfe_u32 v4, v130, 16, 1
    dd 0x361c0aff, 0xffff0000    ; 03070: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x360a0cff, 0xffff0000    ; 03078: v_and_b32_e32 v5, 0xffff0000, v6
    dd 0x361e0eff, 0xffff0000    ; 03080: v_and_b32_e32 v15, 0xffff0000, v7
    dd 0x360c10ff, 0xffff0000    ; 03088: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0x361012ff, 0xffff0000    ; 03090: v_and_b32_e32 v8, 0xffff0000, v9
    dd 0xd6100007, 0x02052185    ; 03098: v_bfe_u32 v7, v133, 16, 1
    dd 0xd6100009, 0x0205217d    ; 030a0: v_bfe_u32 v9, v125, 16, 1
    dd 0xd610000a, 0x02052186    ; 030a8: v_bfe_u32 v10, v134, 16, 1
    dd 0x361816ff, 0xffff0000    ; 030b0: v_and_b32_e32 v12, 0xffff0000, v11
    dd 0x36161aff, 0xffff0000    ; 030b8: v_and_b32_e32 v11, 0xffff0000, v13
    dd 0xd610000d, 0x0205217f    ; 030c0: v_bfe_u32 v13, v127, 16, 1
    dd 0xd6100010, 0x02052188    ; 030c8: v_bfe_u32 v16, v136, 16, 1
    dd 0xd6100011, 0x02052180    ; 030d0: v_bfe_u32 v17, v128, 16, 1
    dd 0xd6100012, 0x02052189    ; 030d8: v_bfe_u32 v18, v137, 16, 1
    dd 0xd6100013, 0x02052181    ; 030e0: v_bfe_u32 v19, v129, 16, 1
    dd 0xd6550004, 0x03fe0982, 0x00007fff    ; 030e8: v_add3_u32 v4, v130, v4, 0x7fff
    dd 0xd6550007, 0x03fe0f85, 0x00007fff    ; 030f4: v_add3_u32 v7, v133, v7, 0x7fff
    dd 0xd6550009, 0x03fe137d, 0x00007fff    ; 03100: v_add3_u32 v9, v125, v9, 0x7fff
    dd 0xd655000a, 0x03fe1586, 0x00007fff    ; 0310c: v_add3_u32 v10, v134, v10, 0x7fff
    dd 0xd655000d, 0x03fe1b7f, 0x00007fff    ; 03118: v_add3_u32 v13, v127, v13, 0x7fff
    dd 0xd6550010, 0x03fe2188, 0x00007fff    ; 03124: v_add3_u32 v16, v136, v16, 0x7fff
    dd 0xd6550011, 0x03fe2380, 0x00007fff    ; 03130: v_add3_u32 v17, v128, v17, 0x7fff
    dd 0xd6550018, 0x03fe2589, 0x00007fff    ; 0313c: v_add3_u32 v24, v137, v18, 0x7fff
    dd 0xd6550019, 0x03fe2781, 0x00007fff    ; 03148: v_add3_u32 v25, v129, v19, 0x7fff
    dd 0x360808ff, 0xffff0000    ; 03154: v_and_b32_e32 v4, 0xffff0000, v4
    dd 0x360e0eff, 0xffff0000    ; 0315c: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x361212ff, 0xffff0000    ; 03164: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361414ff, 0xffff0000    ; 0316c: v_and_b32_e32 v10, 0xffff0000, v10
    dd 0x361a1aff, 0xffff0000    ; 03174: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0x362420ff, 0xffff0000    ; 0317c: v_and_b32_e32 v18, 0xffff0000, v16
    dd 0x362022ff, 0xffff0000    ; 03184: v_and_b32_e32 v16, 0xffff0000, v17
    dd 0x362630ff, 0xffff0000    ; 0318c: v_and_b32_e32 v19, 0xffff0000, v24
    dd 0x362232ff, 0xffff0000    ; 03194: v_and_b32_e32 v17, 0xffff0000, v25
    dd 0x8b097e03    ; 0319c: s_and_b32 s9, s3, exec_lo
    dd 0x98098081    ; 031a0: s_cselect_b32 s9, 1, 0
    dd 0xbf078109    ; 031a4: s_cmp_lg_u32 s9, 1
    dd 0xbfa20100    ; 031a8: s_cbranch_scc1 256
    dd 0x8109a002    ; 031ac: s_add_co_i32 s9, s2, 32
    dd 0x9309ff09, 0x00040005    ; 031b0: s_bfe_u32 s9, s9, 0x40005
    dd 0xbf0a8e09    ; 031b8: s_cmp_lt_u32 s9, 14
    dd 0xbfa200fb    ; 031bc: s_cbranch_scc1 251
    dd 0x84098409    ; 031c0: s_lshl_b32 s9, s9, 4
    dd 0xca10010e, 0x2d2e0107    ; 031c4: v_dual_mov_b32 v45, v14 :: v_dual_mov_b32 v46, v7
    dd 0xd6470020, 0x02062809    ; 031cc: v_add_lshl_u32 v32, s9, v20, 1
    dd 0xca100080, 0x21300109    ; 031d4: v_dual_mov_b32 v33, 0 :: v_dual_mov_b32 v48, v9
    dd 0xcf20810b, 0x0000010d, 0x34000032    ; 031dc: v_dual_mov_b32 v50, v11 :: v_dual_mov_b32 v52, v13
    dd 0xca2c0113, 0x3618409f    ; 031e8: v_dual_mov_b32 v54, v19 :: v_dual_ashrrev_i32 v25, 31, v32
    dd 0x7e300320    ; 031f0: v_mov_b32_e32 v24, v32
    dd 0xd652001c, 0x04090520    ; 031f4: v_lshl_add_u64 v[28:29], v[32:33], 2, v[2:3]
    dd 0xcf408090, 0x0020010f, 0x2c000020    ; 031fc: v_dual_add_nc_u32 v32, 16, v32 :: v_dual_mov_b32 v44, v15
    dd 0xd6520022, 0x04090518    ; 03208: v_lshl_add_u64 v[34:35], v[24:25], 2, v[2:3]
    dd 0xbf850001    ; 03210: s_clause 0x1
    dd 0xee05007c, 0x00000028, 0x0000001c    ; 03214: global_load_b32 v40, v[28:29], off
    dd 0xee05c07c, 0x00000018, 0x00000422    ; 03220: global_load_b128 v[24:27], v[34:35], off offset:4
    dd 0xd6520024, 0x04090520    ; 0322c: v_lshl_add_u64 v[36:37], v[32:33], 2, v[2:3]
    dd 0x3442409f    ; 03234: v_ashrrev_i32_e32 v33, 31, v32
    dd 0xbf850001    ; 03238: s_clause 0x1
    dd 0xee05807c, 0x0000001c, 0x00001422    ; 0323c: global_load_b96 v[28:30], v[34:35], off offset:20
    dd 0xee05007c, 0x0000002a, 0x00000024    ; 03248: global_load_b32 v42, v[36:37], off
    dd 0x7e700311    ; 03254: v_mov_b32_e32 v56, v17
    dd 0xd6520002, 0x04090520    ; 03258: v_lshl_add_u64 v[2:3], v[32:33], 2, v[2:3]
    dd 0xbf850001    ; 03260: s_clause 0x1
    dd 0xee05c07c, 0x00000020, 0x00000402    ; 03264: global_load_b128 v[32:35], v[2:3], off offset:4
    dd 0xee05807c, 0x00000024, 0x00001402    ; 03270: global_load_b96 v[36:38], v[2:3], off offset:20
    dd 0xbfc50000    ; 0327c: s_wait_xcnt 0x0
    dd 0xca100105, 0x02020104    ; 03280: v_dual_mov_b32 v2, v5 :: v_dual_mov_b32 v3, v4
    dd 0xbfc00005    ; 03288: s_wait_loadcnt 0x5
    dd 0xcc284004, 0x12020928    ; 0328c: v_pk_mul_f32 v[4:5], v[40:41], v[4:5] op_sel_hi:[0,1]
    dd 0xbfc00004    ; 03294: s_wait_loadcnt 0x4
    dd 0xcc284002, 0x12020518    ; 03298: v_pk_mul_f32 v[2:3], v[24:25], v[2:3] op_sel_hi:[0,1]
    dd 0xca100119, 0x2828011a    ; 032a0: v_dual_mov_b32 v40, v25 :: v_dual_mov_b32 v41, v26
    dd 0xbfc00003    ; 032a8: s_wait_loadcnt 0x3
    dd 0xca10011b, 0x3a3a011c    ; 032ac: v_dual_mov_b32 v58, v27 :: v_dual_mov_b32 v59, v28
    dd 0xca10011d, 0x3c3c011e    ; 032b4: v_dual_mov_b32 v60, v29 :: v_dual_mov_b32 v61, v30
    dd 0xcf20811a, 0x0000011c, 0x1a000018    ; 032bc: v_dual_mov_b32 v24, v26 :: v_dual_mov_b32 v26, v28
    dd 0x7e3e031d    ; 032c8: v_mov_b32_e32 v31, v29
    dd 0xcc29421c, 0x5a020504    ; 032cc: v_pk_add_f32 v[28:29], v[4:5], v[2:3] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294002, 0x1a020504    ; 032d4: v_pk_add_f32 v[2:3], v[4:5], v[2:3]
    dd 0xbfc00001    ; 032dc: s_wait_loadcnt 0x1
    dd 0xca100121, 0x04040122    ; 032e0: v_dual_mov_b32 v4, v33 :: v_dual_mov_b32 v5, v34
    dd 0xcc28402c, 0x12025920    ; 032e8: v_pk_mul_f32 v[44:45], v[32:33], v[44:45] op_sel_hi:[0,1]
    dd 0xbfc00000    ; 032f0: s_wait_loadcnt 0x0
    dd 0xcf208122, 0x00000124, 0x22000020    ; 032f4: v_dual_mov_b32 v32, v34 :: v_dual_mov_b32 v34, v36
    dd 0xcc284006, 0x0a020d28    ; 03300: v_pk_mul_f32 v[6:7], v[40:41], v[6:7] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a025d18    ; 03308: v_pk_mul_f32 v[24:25], v[24:25], v[46:47] op_sel_hi:[1,0]
    dd 0xcc28400a, 0x0a02153a    ; 03310: v_pk_mul_f32 v[10:11], v[58:59], v[10:11] op_sel_hi:[1,0]
    dd 0xcc28401a, 0x0a02651a    ; 03318: v_pk_mul_f32 v[26:27], v[26:27], v[50:51] op_sel_hi:[1,0]
    dd 0xcc284012, 0x0a02253c    ; 03320: v_pk_mul_f32 v[18:19], v[60:61], v[18:19] op_sel_hi:[1,0]
    dd 0xcc28401e, 0x0a026d1e    ; 03328: v_pk_mul_f32 v[30:31], v[30:31], v[54:55] op_sel_hi:[1,0]
    dd 0xcc284004, 0x0a021104    ; 03330: v_pk_mul_f32 v[4:5], v[4:5], v[8:9] op_sel_hi:[1,0]
    dd 0xcc284008, 0x0a026120    ; 03338: v_pk_mul_f32 v[8:9], v[32:33], v[48:49] op_sel_hi:[1,0]
    dd 0xcc294228, 0x5a023106    ; 03340: v_pk_add_f32 v[40:41], v[6:7], v[24:25] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294006, 0x1a023106    ; 03348: v_pk_add_f32 v[6:7], v[6:7], v[24:25]
    dd 0xcc294218, 0x5a02350a    ; 03350: v_pk_add_f32 v[24:25], v[10:11], v[26:27] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400a, 0x1a02350a    ; 03358: v_pk_add_f32 v[10:11], v[10:11], v[26:27]
    dd 0xcc294220, 0x5a023d12    ; 03360: v_pk_add_f32 v[32:33], v[18:19], v[30:31] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xd6100002, 0x02052103    ; 03368: v_bfe_u32 v2, v3, 16, 1
    dd 0xcc28400e, 0x12021d2a    ; 03370: v_pk_mul_f32 v[14:15], v[42:43], v[14:15] op_sel_hi:[0,1]
    dd 0xca100123, 0x2a2a0124    ; 03378: v_dual_mov_b32 v42, v35 :: v_dual_mov_b32 v43, v36
    dd 0xcc28401a, 0x0a026922    ; 03380: v_pk_mul_f32 v[26:27], v[34:35], v[52:53] op_sel_hi:[1,0]
    dd 0xcc294012, 0x1a023d12    ; 03388: v_pk_add_f32 v[18:19], v[18:19], v[30:31]
    dd 0xcc294222, 0x5a021104    ; 03390: v_pk_add_f32 v[34:35], v[4:5], v[8:9] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294008, 0x1a021104    ; 03398: v_pk_add_f32 v[8:9], v[4:5], v[8:9]
    dd 0xca100125, 0x3e3e0126    ; 033a0: v_dual_mov_b32 v62, v37 :: v_dual_mov_b32 v63, v38
    dd 0xd6100005, 0x02052120    ; 033a8: v_bfe_u32 v5, v32, 16, 1
    dd 0xd6100008, 0x0205210b    ; 033b0: v_bfe_u32 v8, v11, 16, 1
    dd 0xd6550012, 0x03fe0503, 0x00007fff    ; 033b8: v_add3_u32 v18, v3, v2, 0x7fff
    dd 0x7e4e0325    ; 033c4: v_mov_b32_e32 v39, v37
    dd 0xcc28400c, 0x0a02192a    ; 033c8: v_pk_mul_f32 v[12:13], v[42:43], v[12:13] op_sel_hi:[1,0]
    dd 0xcc284010, 0x0a02213e    ; 033d0: v_pk_mul_f32 v[16:17], v[62:63], v[16:17] op_sel_hi:[1,0]
    dd 0xd6550008, 0x03fe110b, 0x00007fff    ; 033d8: v_add3_u32 v8, v11, v8, 0x7fff
    dd 0xd655000b, 0x03fe0b20, 0x00007fff    ; 033e4: v_add3_u32 v11, v32, v5, 0x7fff
    dd 0x360a24ff, 0xffff0000    ; 033f0: v_and_b32_e32 v5, 0xffff0000, v18
    dd 0xcc28401e, 0x0a027126    ; 033f8: v_pk_mul_f32 v[30:31], v[38:39], v[56:57] op_sel_hi:[1,0]
    dd 0xcc294224, 0x5a02590e    ; 03400: v_pk_add_f32 v[36:37], v[14:15], v[44:45] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400e, 0x1a02590e    ; 03408: v_pk_add_f32 v[14:15], v[14:15], v[44:45]
    dd 0xcc294226, 0x5a02350c    ; 03410: v_pk_add_f32 v[38:39], v[12:13], v[26:27] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400c, 0x1a02350c    ; 03418: v_pk_add_f32 v[12:13], v[12:13], v[26:27]
    dd 0xd6100006, 0x0205211c    ; 03420: v_bfe_u32 v6, v28, 16, 1
    dd 0xd6100004, 0x02052113    ; 03428: v_bfe_u32 v4, v19, 16, 1
    dd 0xd610000a, 0x02052118    ; 03430: v_bfe_u32 v10, v24, 16, 1
    dd 0xd610000c, 0x02052107    ; 03438: v_bfe_u32 v12, v7, 16, 1
    dd 0xd610000e, 0x02052128    ; 03440: v_bfe_u32 v14, v40, 16, 1
    dd 0xcc294202, 0x5a023d10    ; 03448: v_pk_add_f32 v[2:3], v[16:17], v[30:31] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294010, 0x1a023d10    ; 03450: v_pk_add_f32 v[16:17], v[16:17], v[30:31]
    dd 0xd6550006, 0x03fe0d1c, 0x00007fff    ; 03458: v_add3_u32 v6, v28, v6, 0x7fff
    dd 0xd6100003, 0x0205210f    ; 03464: v_bfe_u32 v3, v15, 16, 1
    dd 0xd6100010, 0x02052124    ; 0346c: v_bfe_u32 v16, v36, 16, 1
    dd 0xd655000e, 0x03fe1d28, 0x00007fff    ; 03474: v_add3_u32 v14, v40, v14, 0x7fff
    dd 0xd6550007, 0x03fe1907, 0x00007fff    ; 03480: v_add3_u32 v7, v7, v12, 0x7fff
    dd 0xd655000a, 0x03fe1518, 0x00007fff    ; 0348c: v_add3_u32 v10, v24, v10, 0x7fff
    dd 0xd655000c, 0x03fe0913, 0x00007fff    ; 03498: v_add3_u32 v12, v19, v4, 0x7fff
    dd 0xd6100018, 0x02052111    ; 034a4: v_bfe_u32 v24, v17, 16, 1
    dd 0xd6100019, 0x02052102    ; 034ac: v_bfe_u32 v25, v2, 16, 1
    dd 0xd610001a, 0x0205210d    ; 034b4: v_bfe_u32 v26, v13, 16, 1
    dd 0xd610001b, 0x02052126    ; 034bc: v_bfe_u32 v27, v38, 16, 1
    dd 0xd610001c, 0x02052109    ; 034c4: v_bfe_u32 v28, v9, 16, 1
    dd 0xd610001d, 0x02052122    ; 034cc: v_bfe_u32 v29, v34, 16, 1
    dd 0x36080cff, 0xffff0000    ; 034d4: v_and_b32_e32 v4, 0xffff0000, v6
    dd 0xd655001e, 0x03fe2124, 0x00007fff    ; 034dc: v_add3_u32 v30, v36, v16, 0x7fff
    dd 0xd6550003, 0x03fe070f, 0x00007fff    ; 034e8: v_add3_u32 v3, v15, v3, 0x7fff
    dd 0x362618ff, 0xffff0000    ; 034f4: v_and_b32_e32 v19, 0xffff0000, v12
    dd 0x362416ff, 0xffff0000    ; 034fc: v_and_b32_e32 v18, 0xffff0000, v11
    dd 0x361610ff, 0xffff0000    ; 03504: v_and_b32_e32 v11, 0xffff0000, v8
    dd 0x360c1cff, 0xffff0000    ; 0350c: v_and_b32_e32 v6, 0xffff0000, v14
    dd 0xd6550008, 0x03fe3b22, 0x00007fff    ; 03514: v_add3_u32 v8, v34, v29, 0x7fff
    dd 0xd6550009, 0x03fe3909, 0x00007fff    ; 03520: v_add3_u32 v9, v9, v28, 0x7fff
    dd 0xd655000c, 0x03fe3111, 0x00007fff    ; 0352c: v_add3_u32 v12, v17, v24, 0x7fff
    dd 0xd6550002, 0x03fe3302, 0x00007fff    ; 03538: v_add3_u32 v2, v2, v25, 0x7fff
    dd 0xd655000d, 0x03fe350d, 0x00007fff    ; 03544: v_add3_u32 v13, v13, v26, 0x7fff
    dd 0xd655000e, 0x03fe3726, 0x00007fff    ; 03550: v_add3_u32 v14, v38, v27, 0x7fff
    dd 0x361414ff, 0xffff0000    ; 0355c: v_and_b32_e32 v10, 0xffff0000, v10
    dd 0x360e0eff, 0xffff0000    ; 03564: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x361e06ff, 0xffff0000    ; 0356c: v_and_b32_e32 v15, 0xffff0000, v3
    dd 0x362218ff, 0xffff0000    ; 03574: v_and_b32_e32 v17, 0xffff0000, v12
    dd 0x362004ff, 0xffff0000    ; 0357c: v_and_b32_e32 v16, 0xffff0000, v2
    dd 0x361a1aff, 0xffff0000    ; 03584: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0x36181cff, 0xffff0000    ; 0358c: v_and_b32_e32 v12, 0xffff0000, v14
    dd 0x361212ff, 0xffff0000    ; 03594: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361010ff, 0xffff0000    ; 0359c: v_and_b32_e32 v8, 0xffff0000, v8
    dd 0x361c3cff, 0xffff0000    ; 035a4: v_and_b32_e32 v14, 0xffff0000, v30
    dd 0xd62a0502, 0x04390104    ; 035ac: v_max3_num_f32 v2, |v4|, 0, |v14|
    dd 0xca100104, 0x18180106    ; 035b4: v_dual_mov_b32 v24, v4 :: v_dual_mov_b32 v25, v6
    dd 0xca10010a, 0x1a1a0112    ; 035bc: v_dual_mov_b32 v26, v10 :: v_dual_mov_b32 v27, v18
    dd 0xd62a0602, 0x043e0b02    ; 035c4: v_max3_num_f32 v2, v2, |v5|, |v15|
    dd 0xca100108, 0x1f20010c    ; 035cc: v_dual_mov_b32 v31, v8 :: v_dual_mov_b32 v32, v12
    dd 0x7f3a3880    ; 035d4: v_mov_b16_e32 v29.h, 0
    dd 0xbe8900ff, 0xc3e00000    ; 035d8: s_mov_b32 s9, 0xc3e00000
    dd 0xd62a0602, 0x04220d02    ; 035e0: v_max3_num_f32 v2, v2, |v6|, |v8|
    dd 0xca10010e, 0x1e200110    ; 035e8: v_dual_mov_b32 v30, v14 :: v_dual_mov_b32 v33, v16
    dd 0x7e44399d    ; 035f0: v_mov_b16_e32 v34.l, v29.h
    dd 0x7f44399d    ; 035f4: v_mov_b16_e32 v34.h, v29.h
    dd 0xd62a0602, 0x04260f02    ; 035f8: v_max3_num_f32 v2, v2, |v7|, |v9|
    dd 0x7e46399d    ; 03600: v_mov_b16_e32 v35.l, v29.h
    dd 0x7f46399d    ; 03604: v_mov_b16_e32 v35.h, v29.h
    dd 0x7e38399d    ; 03608: v_mov_b16_e32 v28.l, v29.h
    dd 0x7f38399d    ; 0360c: v_mov_b16_e32 v28.h, v29.h
    dd 0xd62a0602, 0x04321502    ; 03610: v_max3_num_f32 v2, v2, |v10|, |v12|
    dd 0x7e3a399d    ; 03618: v_mov_b16_e32 v29.l, v29.h
    dd 0xcf208105, 0x0000010f, 0x08000006    ; 0361c: v_dual_mov_b32 v6, v5 :: v_dual_mov_b32 v8, v15
    dd 0xd62a0602, 0x04361702    ; 03628: v_max3_num_f32 v2, v2, |v11|, |v13|
    dd 0xd62a0602, 0x04422502    ; 03630: v_max3_num_f32 v2, v2, |v18|, |v16|
    dd 0xcf20810b, 0x0000010d, 0x10000012    ; 03638: v_dual_mov_b32 v18, v11 :: v_dual_mov_b32 v16, v13
    dd 0xd62a0602, 0x04462702    ; 03644: v_max3_num_f32 v2, v2, |v19|, |v17|
    dd 0xd6730003, 0x02812102    ; 0364c: v_permlane_xor_b32 v3, v2, 16, 32
    dd 0xd62a0002, 0x03fe0702, 0x38d1b717    ; 03654: v_max3_num_f32 v2, v2, v3, 0x38d1b717
    dd 0x100404ff, 0x3b124925    ; 03660: v_mul_f32_e32 v2, 0x3b124925, v2
    dd 0x4a0404ff, 0x007fffff    ; 03668: v_add_nc_u32_e32 v2, 0x7fffff, v2
    dd 0x360604ff, 0xff800000    ; 03670: v_and_b32_e32 v3, 0xff800000, v2
    dd 0x4c0806ff, 0x7f000000    ; 03678: v_sub_nc_u32_e32 v4, 0x7f000000, v3
    dd 0xcc28400a, 0x0a020918    ; 03680: v_pk_mul_f32 v[10:11], v[24:25], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284006, 0x0a020906    ; 03688: v_pk_mul_f32 v[6:7], v[6:7], v[4:5] op_sel_hi:[1,0]
    dd 0xcc28400c, 0x0a02091a    ; 03690: v_pk_mul_f32 v[12:13], v[26:27], v[4:5] op_sel_hi:[1,0]
    dd 0xcc28400e, 0x0a020912    ; 03698: v_pk_mul_f32 v[14:15], v[18:19], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284012, 0x0a02091e    ; 036a0: v_pk_mul_f32 v[18:19], v[30:31], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284008, 0x0a020908    ; 036a8: v_pk_mul_f32 v[8:9], v[8:9], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a020920    ; 036b0: v_pk_mul_f32 v[24:25], v[32:33], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284004, 0x0a020910    ; 036b8: v_pk_mul_f32 v[4:5], v[16:17], v[4:5] op_sel_hi:[1,0]
    dd 0xd6310003, 0x03fc130b, 0x43e00000    ; 036c0: v_med3_num_f32 v3, v11, s9, 0x43e00000
    dd 0xd631000a, 0x03fc130a, 0x43e00000    ; 036cc: v_med3_num_f32 v10, v10, s9, 0x43e00000
    dd 0xd6310007, 0x03fc1307, 0x43e00000    ; 036d8: v_med3_num_f32 v7, v7, s9, 0x43e00000
    dd 0xd6310006, 0x03fc1306, 0x43e00000    ; 036e4: v_med3_num_f32 v6, v6, s9, 0x43e00000
    dd 0xd631000b, 0x03fc130d, 0x43e00000    ; 036f0: v_med3_num_f32 v11, v13, s9, 0x43e00000
    dd 0xd631000c, 0x03fc130c, 0x43e00000    ; 036fc: v_med3_num_f32 v12, v12, s9, 0x43e00000
    dd 0xd631000d, 0x03fc130f, 0x43e00000    ; 03708: v_med3_num_f32 v13, v15, s9, 0x43e00000
    dd 0xd631000e, 0x03fc130e, 0x43e00000    ; 03714: v_med3_num_f32 v14, v14, s9, 0x43e00000
    dd 0xd631000f, 0x03fc1313, 0x43e00000    ; 03720: v_med3_num_f32 v15, v19, s9, 0x43e00000
    dd 0xd6310010, 0x03fc1312, 0x43e00000    ; 0372c: v_med3_num_f32 v16, v18, s9, 0x43e00000
    dd 0xd6310009, 0x03fc1309, 0x43e00000    ; 03738: v_med3_num_f32 v9, v9, s9, 0x43e00000
    dd 0xd6310008, 0x03fc1308, 0x43e00000    ; 03744: v_med3_num_f32 v8, v8, s9, 0x43e00000
    dd 0xd6310011, 0x03fc1319, 0x43e00000    ; 03750: v_med3_num_f32 v17, v25, s9, 0x43e00000
    dd 0xd6310012, 0x03fc1318, 0x43e00000    ; 0375c: v_med3_num_f32 v18, v24, s9, 0x43e00000
    dd 0xd6310005, 0x03fc1305, 0x43e00000    ; 03768: v_med3_num_f32 v5, v5, s9, 0x43e00000
    dd 0xd6310004, 0x03fc1304, 0x43e00000    ; 03774: v_med3_num_f32 v4, v4, s9, 0x43e00000
    dd 0xd7690022, 0x02020d0a    ; 03780: v_cvt_pk_fp8_f32 v34.l, v10, v6
    dd 0xd7694022, 0x02020f03    ; 03788: v_cvt_pk_fp8_f32 v34.h, v3, v7 op_sel:[0,0,1]
    dd 0xd7690023, 0x02021d0c    ; 03790: v_cvt_pk_fp8_f32 v35.l, v12, v14
    dd 0xd7694023, 0x02021b0b    ; 03798: v_cvt_pk_fp8_f32 v35.h, v11, v13 op_sel:[0,0,1]
    dd 0xd769001c, 0x02021110    ; 037a0: v_cvt_pk_fp8_f32 v28.l, v16, v8
    dd 0xd769401c, 0x0202130f    ; 037a8: v_cvt_pk_fp8_f32 v28.h, v15, v9 op_sel:[0,0,1]
    dd 0xd769001d, 0x02020912    ; 037b0: v_cvt_pk_fp8_f32 v29.l, v18, v4
    dd 0xd769401d, 0x02020b11    ; 037b8: v_cvt_pk_fp8_f32 v29.h, v17, v5 op_sel:[0,0,1]
    dd 0xd9380604, 0x001c2216    ; 037c0: ds_store_2addr_b64 v22, v[34:35], v[28:29] offset0:4 offset1:6
    dd 0x8b7e6a7e    ; 037c8: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0x32040497    ; 037cc: v_lshrrev_b32_e32 v2, 23, v2
    dd 0xd8782401, 0x00000217    ; 037d0: ds_store_b8 v23, v2 offset:9217
    dd 0x8c7e007e    ; 037d8: s_or_b32 exec_lo, exec_lo, s0
    dd 0xd6580002, 0x02404597    ; 037dc: v_or3_b32 v2, v151, s34, 16
    dd 0xd44c0000, 0x0202040e    ; 037e4: v_cmp_gt_u32_e64 s0, s14, v2
    dd 0x8c060006    ; 037ec: s_or_b32 s6, s6, s0
    dd 0xbe802006    ; 037f0: s_and_saveexec_b32 s0, s6
    dd 0xbfa50418    ; 037f4: s_cbranch_execz 1048
    dd 0x7e043a80    ; 037f8: v_mov_b64_e32 v[2:3], 0
    dd 0x8b067e03    ; 037fc: s_and_b32 s6, s3, exec_lo
    dd 0x98068081    ; 03800: s_cselect_b32 s6, 1, 0
    dd 0xbf078106    ; 03804: s_cmp_lg_u32 s6, 1
    dd 0xbfa2000a    ; 03808: s_cbranch_scc1 10
    dd 0xca200080, 0x03032e22    ; 0380c: v_dual_mov_b32 v3, 0 :: v_dual_add_nc_u32 v2, s34, v151
    dd 0xd6520004, 0x01310502    ; 03814: v_lshl_add_u64 v[4:5], v[2:3], 2, s[76:77]
    dd 0xee05007c, 0x00000002, 0x00004004    ; 0381c: global_load_b32 v2, v[4:5], off offset:64
    dd 0xbfc00000    ; 03828: s_wait_loadcnt 0x0
    dd 0x3e040488    ; 0382c: v_lshlrev_b64_e32 v[2:3], 8, v[2:3]
    dd 0x5004041e    ; 03830: v_add_nc_u64_e32 v[2:3], s[30:31], v[2:3]
    dd 0xd6100005, 0x02052162    ; 03834: v_bfe_u32 v5, v98, 16, 1
    dd 0xd6100006, 0x02052173    ; 0383c: v_bfe_u32 v6, v115, 16, 1
    dd 0xd6100007, 0x02052163    ; 03844: v_bfe_u32 v7, v99, 16, 1
    dd 0xd6100008, 0x02052174    ; 0384c: v_bfe_u32 v8, v116, 16, 1
    dd 0xd6100009, 0x02052164    ; 03854: v_bfe_u32 v9, v100, 16, 1
    dd 0xd610000b, 0x02052166    ; 0385c: v_bfe_u32 v11, v102, 16, 1
    dd 0xd610000c, 0x02052177    ; 03864: v_bfe_u32 v12, v119, 16, 1
    dd 0xd6550005, 0x03fe0b62, 0x00007fff    ; 0386c: v_add3_u32 v5, v98, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d73, 0x00007fff    ; 03878: v_add3_u32 v6, v115, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f63, 0x00007fff    ; 03884: v_add3_u32 v7, v99, v7, 0x7fff
    dd 0xd6550008, 0x03fe1174, 0x00007fff    ; 03890: v_add3_u32 v8, v116, v8, 0x7fff
    dd 0xd6550009, 0x03fe1364, 0x00007fff    ; 0389c: v_add3_u32 v9, v100, v9, 0x7fff
    dd 0xd655000b, 0x03fe1766, 0x00007fff    ; 038a8: v_add3_u32 v11, v102, v11, 0x7fff
    dd 0xd655000d, 0x03fe1977, 0x00007fff    ; 038b4: v_add3_u32 v13, v119, v12, 0x7fff
    dd 0xd6100004, 0x02052172    ; 038c0: v_bfe_u32 v4, v114, 16, 1
    dd 0x361c0aff, 0xffff0000    ; 038c8: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x360a0cff, 0xffff0000    ; 038d0: v_and_b32_e32 v5, 0xffff0000, v6
    dd 0x361e0eff, 0xffff0000    ; 038d8: v_and_b32_e32 v15, 0xffff0000, v7
    dd 0x360c10ff, 0xffff0000    ; 038e0: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0x361012ff, 0xffff0000    ; 038e8: v_and_b32_e32 v8, 0xffff0000, v9
    dd 0xd6100007, 0x02052175    ; 038f0: v_bfe_u32 v7, v117, 16, 1
    dd 0xd6100009, 0x02052165    ; 038f8: v_bfe_u32 v9, v101, 16, 1
    dd 0xd610000a, 0x02052176    ; 03900: v_bfe_u32 v10, v118, 16, 1
    dd 0x361816ff, 0xffff0000    ; 03908: v_and_b32_e32 v12, 0xffff0000, v11
    dd 0x36161aff, 0xffff0000    ; 03910: v_and_b32_e32 v11, 0xffff0000, v13
    dd 0xd610000d, 0x02052167    ; 03918: v_bfe_u32 v13, v103, 16, 1
    dd 0xd6100010, 0x02052178    ; 03920: v_bfe_u32 v16, v120, 16, 1
    dd 0xd6100011, 0x02052168    ; 03928: v_bfe_u32 v17, v104, 16, 1
    dd 0xd6100012, 0x02052179    ; 03930: v_bfe_u32 v18, v121, 16, 1
    dd 0xd6100013, 0x02052169    ; 03938: v_bfe_u32 v19, v105, 16, 1
    dd 0xd6550004, 0x03fe0972, 0x00007fff    ; 03940: v_add3_u32 v4, v114, v4, 0x7fff
    dd 0xd6550007, 0x03fe0f75, 0x00007fff    ; 0394c: v_add3_u32 v7, v117, v7, 0x7fff
    dd 0xd6550009, 0x03fe1365, 0x00007fff    ; 03958: v_add3_u32 v9, v101, v9, 0x7fff
    dd 0xd655000a, 0x03fe1576, 0x00007fff    ; 03964: v_add3_u32 v10, v118, v10, 0x7fff
    dd 0xd655000d, 0x03fe1b67, 0x00007fff    ; 03970: v_add3_u32 v13, v103, v13, 0x7fff
    dd 0xd6550010, 0x03fe2178, 0x00007fff    ; 0397c: v_add3_u32 v16, v120, v16, 0x7fff
    dd 0xd6550011, 0x03fe2368, 0x00007fff    ; 03988: v_add3_u32 v17, v104, v17, 0x7fff
    dd 0xd6550016, 0x03fe2579, 0x00007fff    ; 03994: v_add3_u32 v22, v121, v18, 0x7fff
    dd 0xd6550017, 0x03fe2769, 0x00007fff    ; 039a0: v_add3_u32 v23, v105, v19, 0x7fff
    dd 0x360808ff, 0xffff0000    ; 039ac: v_and_b32_e32 v4, 0xffff0000, v4
    dd 0x360e0eff, 0xffff0000    ; 039b4: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x361212ff, 0xffff0000    ; 039bc: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361414ff, 0xffff0000    ; 039c4: v_and_b32_e32 v10, 0xffff0000, v10
    dd 0x361a1aff, 0xffff0000    ; 039cc: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0x362420ff, 0xffff0000    ; 039d4: v_and_b32_e32 v18, 0xffff0000, v16
    dd 0x362022ff, 0xffff0000    ; 039dc: v_and_b32_e32 v16, 0xffff0000, v17
    dd 0x36262cff, 0xffff0000    ; 039e4: v_and_b32_e32 v19, 0xffff0000, v22
    dd 0x36222eff, 0xffff0000    ; 039ec: v_and_b32_e32 v17, 0xffff0000, v23
    dd 0x8b067e03    ; 039f4: s_and_b32 s6, s3, exec_lo
    dd 0x98068081    ; 039f8: s_cselect_b32 s6, 1, 0
    dd 0xbf078106    ; 039fc: s_cmp_lg_u32 s6, 1
    dd 0xbfa200ff    ; 03a00: s_cbranch_scc1 255
    dd 0x9306ff02, 0x00040005    ; 03a04: s_bfe_u32 s6, s2, 0x40005
    dd 0xbf0a8e06    ; 03a0c: s_cmp_lt_u32 s6, 14
    dd 0xbfa200fb    ; 03a10: s_cbranch_scc1 251
    dd 0x84068406    ; 03a14: s_lshl_b32 s6, s6, 4
    dd 0xca10010e, 0x2d2e0107    ; 03a18: v_dual_mov_b32 v45, v14 :: v_dual_mov_b32 v46, v7
    dd 0xd647001e, 0x02062806    ; 03a20: v_add_lshl_u32 v30, s6, v20, 1
    dd 0xca100080, 0x1f300109    ; 03a28: v_dual_mov_b32 v31, 0 :: v_dual_mov_b32 v48, v9
    dd 0xcf20810b, 0x0000010d, 0x34000032    ; 03a30: v_dual_mov_b32 v50, v11 :: v_dual_mov_b32 v52, v13
    dd 0xca2c0113, 0x36163c9f    ; 03a3c: v_dual_mov_b32 v54, v19 :: v_dual_ashrrev_i32 v23, 31, v30
    dd 0x7e2c031e    ; 03a44: v_mov_b32_e32 v22, v30
    dd 0xd652001a, 0x0409051e    ; 03a48: v_lshl_add_u64 v[26:27], v[30:31], 2, v[2:3]
    dd 0xcf408090, 0x001e010f, 0x2c00001e    ; 03a50: v_dual_add_nc_u32 v30, 16, v30 :: v_dual_mov_b32 v44, v15
    dd 0xd6520020, 0x04090516    ; 03a5c: v_lshl_add_u64 v[32:33], v[22:23], 2, v[2:3]
    dd 0xbf850001    ; 03a64: s_clause 0x1
    dd 0xee05007c, 0x00000026, 0x0000001a    ; 03a68: global_load_b32 v38, v[26:27], off
    dd 0xee05c07c, 0x00000016, 0x00000420    ; 03a74: global_load_b128 v[22:25], v[32:33], off offset:4
    dd 0xd6520022, 0x0409051e    ; 03a80: v_lshl_add_u64 v[34:35], v[30:31], 2, v[2:3]
    dd 0x343e3c9f    ; 03a88: v_ashrrev_i32_e32 v31, 31, v30
    dd 0xbf850001    ; 03a8c: s_clause 0x1
    dd 0xee05807c, 0x0000001a, 0x00001420    ; 03a90: global_load_b96 v[26:28], v[32:33], off offset:20
    dd 0xee05007c, 0x00000028, 0x00000022    ; 03a9c: global_load_b32 v40, v[34:35], off
    dd 0x7e700311    ; 03aa8: v_mov_b32_e32 v56, v17
    dd 0xd652002a, 0x0409051e    ; 03aac: v_lshl_add_u64 v[42:43], v[30:31], 2, v[2:3]
    dd 0xbf850001    ; 03ab4: s_clause 0x1
    dd 0xee05c07c, 0x0000001e, 0x0000042a    ; 03ab8: global_load_b128 v[30:33], v[42:43], off offset:4
    dd 0xee05807c, 0x00000022, 0x0000142a    ; 03ac4: global_load_b96 v[34:36], v[42:43], off offset:20
    dd 0xbfc50000    ; 03ad0: s_wait_xcnt 0x0
    dd 0xca100105, 0x2a2a0104    ; 03ad4: v_dual_mov_b32 v42, v5 :: v_dual_mov_b32 v43, v4
    dd 0xbfc00005    ; 03adc: s_wait_loadcnt 0x5
    dd 0xcc284004, 0x12020926    ; 03ae0: v_pk_mul_f32 v[4:5], v[38:39], v[4:5] op_sel_hi:[0,1]
    dd 0xbfc00004    ; 03ae8: s_wait_loadcnt 0x4
    dd 0xcc28402a, 0x12025516    ; 03aec: v_pk_mul_f32 v[42:43], v[22:23], v[42:43] op_sel_hi:[0,1]
    dd 0xca100118, 0x273a0119    ; 03af4: v_dual_mov_b32 v39, v24 :: v_dual_mov_b32 v58, v25
    dd 0xbfc00003    ; 03afc: s_wait_loadcnt 0x3
    dd 0xca100118, 0x163c011c    ; 03b00: v_dual_mov_b32 v22, v24 :: v_dual_mov_b32 v61, v28
    dd 0xca10011a, 0x3b3c011b    ; 03b08: v_dual_mov_b32 v59, v26 :: v_dual_mov_b32 v60, v27
    dd 0xca10011a, 0x181c011b    ; 03b10: v_dual_mov_b32 v24, v26 :: v_dual_mov_b32 v29, v27
    dd 0xcc29421a, 0x5a025504    ; 03b18: v_pk_add_f32 v[26:27], v[4:5], v[42:43] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294004, 0x1a025504    ; 03b20: v_pk_add_f32 v[4:5], v[4:5], v[42:43]
    dd 0x7e4c0317    ; 03b28: v_mov_b32_e32 v38, v23
    dd 0xbfc00002    ; 03b2c: s_wait_loadcnt 0x2
    dd 0xcc28400e, 0x12021d28    ; 03b30: v_pk_mul_f32 v[14:15], v[40:41], v[14:15] op_sel_hi:[0,1]
    dd 0xbfc00001    ; 03b38: s_wait_loadcnt 0x1
    dd 0xca10011f, 0x28280120    ; 03b3c: v_dual_mov_b32 v40, v31 :: v_dual_mov_b32 v41, v32
    dd 0xd6100004, 0x02052105    ; 03b44: v_bfe_u32 v4, v5, 16, 1
    dd 0xbfc00000    ; 03b4c: s_wait_loadcnt 0x0
    dd 0xca100121, 0x2a2a0122    ; 03b50: v_dual_mov_b32 v42, v33 :: v_dual_mov_b32 v43, v34
    dd 0xcc28402c, 0x1202591e    ; 03b58: v_pk_mul_f32 v[44:45], v[30:31], v[44:45] op_sel_hi:[0,1]
    dd 0xcc284006, 0x0a020d26    ; 03b60: v_pk_mul_f32 v[6:7], v[38:39], v[6:7] op_sel_hi:[1,0]
    dd 0xcc284016, 0x0a025d16    ; 03b68: v_pk_mul_f32 v[22:23], v[22:23], v[46:47] op_sel_hi:[1,0]
    dd 0xcf208120, 0x00000122, 0x2000001e    ; 03b70: v_dual_mov_b32 v30, v32 :: v_dual_mov_b32 v32, v34
    dd 0xcc28400a, 0x0a02153a    ; 03b7c: v_pk_mul_f32 v[10:11], v[58:59], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a026518    ; 03b84: v_pk_mul_f32 v[24:25], v[24:25], v[50:51] op_sel_hi:[1,0]
    dd 0xca100123, 0x3e3e0124    ; 03b8c: v_dual_mov_b32 v62, v35 :: v_dual_mov_b32 v63, v36
    dd 0xcc284012, 0x0a02253c    ; 03b94: v_pk_mul_f32 v[18:19], v[60:61], v[18:19] op_sel_hi:[1,0]
    dd 0xcc28401c, 0x0a026d1c    ; 03b9c: v_pk_mul_f32 v[28:29], v[28:29], v[54:55] op_sel_hi:[1,0]
    dd 0xd6550004, 0x03fe0905, 0x00007fff    ; 03ba4: v_add3_u32 v4, v5, v4, 0x7fff
    dd 0x7e4a0323    ; 03bb0: v_mov_b32_e32 v37, v35
    dd 0xcc294226, 0x5a022d06    ; 03bb4: v_pk_add_f32 v[38:39], v[6:7], v[22:23] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294006, 0x1a022d06    ; 03bbc: v_pk_add_f32 v[6:7], v[6:7], v[22:23]
    dd 0xcc284008, 0x0a021128    ; 03bc4: v_pk_mul_f32 v[8:9], v[40:41], v[8:9] op_sel_hi:[1,0]
    dd 0xcc284016, 0x0a02611e    ; 03bcc: v_pk_mul_f32 v[22:23], v[30:31], v[48:49] op_sel_hi:[1,0]
    dd 0xcc29421e, 0x5a02310a    ; 03bd4: v_pk_add_f32 v[30:31], v[10:11], v[24:25] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400a, 0x1a02310a    ; 03bdc: v_pk_add_f32 v[10:11], v[10:11], v[24:25]
    dd 0xcc28400c, 0x0a02192a    ; 03be4: v_pk_mul_f32 v[12:13], v[42:43], v[12:13] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a026920    ; 03bec: v_pk_mul_f32 v[24:25], v[32:33], v[52:53] op_sel_hi:[1,0]
    dd 0xcc294220, 0x5a023912    ; 03bf4: v_pk_add_f32 v[32:33], v[18:19], v[28:29] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294012, 0x1a023912    ; 03bfc: v_pk_add_f32 v[18:19], v[18:19], v[28:29]
    dd 0xcc284010, 0x0a02213e    ; 03c04: v_pk_mul_f32 v[16:17], v[62:63], v[16:17] op_sel_hi:[1,0]
    dd 0x360a08ff, 0xffff0000    ; 03c0c: v_and_b32_e32 v5, 0xffff0000, v4
    dd 0xcc28401c, 0x0a027124    ; 03c14: v_pk_mul_f32 v[28:29], v[36:37], v[56:57] op_sel_hi:[1,0]
    dd 0xcc294222, 0x5a02590e    ; 03c1c: v_pk_add_f32 v[34:35], v[14:15], v[44:45] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400e, 0x1a02590e    ; 03c24: v_pk_add_f32 v[14:15], v[14:15], v[44:45]
    dd 0xcc294224, 0x5a022d08    ; 03c2c: v_pk_add_f32 v[36:37], v[8:9], v[22:23] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294008, 0x1a022d08    ; 03c34: v_pk_add_f32 v[8:9], v[8:9], v[22:23]
    dd 0xcc294216, 0x5a02310c    ; 03c3c: v_pk_add_f32 v[22:23], v[12:13], v[24:25] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400c, 0x1a02310c    ; 03c44: v_pk_add_f32 v[12:13], v[12:13], v[24:25]
    dd 0xd6100006, 0x0205211a    ; 03c4c: v_bfe_u32 v6, v26, 16, 1
    dd 0xd6100008, 0x02052113    ; 03c54: v_bfe_u32 v8, v19, 16, 1
    dd 0xd610000a, 0x02052120    ; 03c5c: v_bfe_u32 v10, v32, 16, 1
    dd 0xd610000c, 0x0205210b    ; 03c64: v_bfe_u32 v12, v11, 16, 1
    dd 0xd610000e, 0x0205211e    ; 03c6c: v_bfe_u32 v14, v30, 16, 1
    dd 0xcc294218, 0x5a023910    ; 03c74: v_pk_add_f32 v[24:25], v[16:17], v[28:29] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294010, 0x1a023910    ; 03c7c: v_pk_add_f32 v[16:17], v[16:17], v[28:29]
    dd 0xd6100012, 0x02052107    ; 03c84: v_bfe_u32 v18, v7, 16, 1
    dd 0xd6100017, 0x02052126    ; 03c8c: v_bfe_u32 v23, v38, 16, 1
    dd 0xd6550006, 0x03fe0d1a, 0x00007fff    ; 03c94: v_add3_u32 v6, v26, v6, 0x7fff
    dd 0xd6100010, 0x0205210f    ; 03ca0: v_bfe_u32 v16, v15, 16, 1
    dd 0xd6100019, 0x02052122    ; 03ca8: v_bfe_u32 v25, v34, 16, 1
    dd 0xd655000e, 0x03fe1d1e, 0x00007fff    ; 03cb0: v_add3_u32 v14, v30, v14, 0x7fff
    dd 0xd655000b, 0x03fe190b, 0x00007fff    ; 03cbc: v_add3_u32 v11, v11, v12, 0x7fff
    dd 0xd655000a, 0x03fe1520, 0x00007fff    ; 03cc8: v_add3_u32 v10, v32, v10, 0x7fff
    dd 0xd6550008, 0x03fe1113, 0x00007fff    ; 03cd4: v_add3_u32 v8, v19, v8, 0x7fff
    dd 0xd610000c, 0x02052111    ; 03ce0: v_bfe_u32 v12, v17, 16, 1
    dd 0xd610001a, 0x02052118    ; 03ce8: v_bfe_u32 v26, v24, 16, 1
    dd 0xd610001b, 0x0205210d    ; 03cf0: v_bfe_u32 v27, v13, 16, 1
    dd 0xd610001c, 0x02052116    ; 03cf8: v_bfe_u32 v28, v22, 16, 1
    dd 0xd610001d, 0x02052109    ; 03d00: v_bfe_u32 v29, v9, 16, 1
    dd 0xd610001e, 0x02052124    ; 03d08: v_bfe_u32 v30, v36, 16, 1
    dd 0xd6550017, 0x03fe2f26, 0x00007fff    ; 03d10: v_add3_u32 v23, v38, v23, 0x7fff
    dd 0xd6550007, 0x03fe2507, 0x00007fff    ; 03d1c: v_add3_u32 v7, v7, v18, 0x7fff
    dd 0xd6550019, 0x03fe3322, 0x00007fff    ; 03d28: v_add3_u32 v25, v34, v25, 0x7fff
    dd 0xd655000f, 0x03fe210f, 0x00007fff    ; 03d34: v_add3_u32 v15, v15, v16, 0x7fff
    dd 0x362610ff, 0xffff0000    ; 03d40: v_and_b32_e32 v19, 0xffff0000, v8
    dd 0x362414ff, 0xffff0000    ; 03d48: v_and_b32_e32 v18, 0xffff0000, v10
    dd 0x36141cff, 0xffff0000    ; 03d50: v_and_b32_e32 v10, 0xffff0000, v14
    dd 0xd6550008, 0x03fe3d24, 0x00007fff    ; 03d58: v_add3_u32 v8, v36, v30, 0x7fff
    dd 0xd6550009, 0x03fe3b09, 0x00007fff    ; 03d64: v_add3_u32 v9, v9, v29, 0x7fff
    dd 0xd655000c, 0x03fe1911, 0x00007fff    ; 03d70: v_add3_u32 v12, v17, v12, 0x7fff
    dd 0xd655000e, 0x03fe3518, 0x00007fff    ; 03d7c: v_add3_u32 v14, v24, v26, 0x7fff
    dd 0xd655000d, 0x03fe370d, 0x00007fff    ; 03d88: v_add3_u32 v13, v13, v27, 0x7fff
    dd 0xd6550016, 0x03fe3916, 0x00007fff    ; 03d94: v_add3_u32 v22, v22, v28, 0x7fff
    dd 0x36080cff, 0xffff0000    ; 03da0: v_and_b32_e32 v4, 0xffff0000, v6
    dd 0x361616ff, 0xffff0000    ; 03da8: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0x360e0eff, 0xffff0000    ; 03db0: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x360c2eff, 0xffff0000    ; 03db8: v_and_b32_e32 v6, 0xffff0000, v23
    dd 0x361e1eff, 0xffff0000    ; 03dc0: v_and_b32_e32 v15, 0xffff0000, v15
    dd 0x362218ff, 0xffff0000    ; 03dc8: v_and_b32_e32 v17, 0xffff0000, v12
    dd 0x36201cff, 0xffff0000    ; 03dd0: v_and_b32_e32 v16, 0xffff0000, v14
    dd 0x361a1aff, 0xffff0000    ; 03dd8: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0x36182cff, 0xffff0000    ; 03de0: v_and_b32_e32 v12, 0xffff0000, v22
    dd 0x361212ff, 0xffff0000    ; 03de8: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361010ff, 0xffff0000    ; 03df0: v_and_b32_e32 v8, 0xffff0000, v8
    dd 0x361c32ff, 0xffff0000    ; 03df8: v_and_b32_e32 v14, 0xffff0000, v25
    dd 0xd62a0516, 0x04390104    ; 03e00: v_max3_num_f32 v22, |v4|, 0, |v14|
    dd 0xd60b001a, 0x0015ff97, 0x00000090    ; 03e08: v_mad_u32_u24 v26, v151, 0x90, s5
    dd 0x7f363880    ; 03e14: v_mov_b16_e32 v27.h, 0
    dd 0xca100108, 0x1d1e010c    ; 03e18: v_dual_mov_b32 v29, v8 :: v_dual_mov_b32 v30, v12
    dd 0xd62a0616, 0x043e0b16    ; 03e20: v_max3_num_f32 v22, v22, |v5|, |v15|
    dd 0xbe8600ff, 0xc3e00000    ; 03e28: s_mov_b32 s6, 0xc3e00000
    dd 0x7f40399b    ; 03e30: v_mov_b16_e32 v32.h, v27.h
    dd 0x7e40399b    ; 03e34: v_mov_b16_e32 v32.l, v27.h
    dd 0x7e42399b    ; 03e38: v_mov_b16_e32 v33.l, v27.h
    dd 0xd62a0616, 0x04220d16    ; 03e3c: v_max3_num_f32 v22, v22, |v6|, |v8|
    dd 0x7e10030f    ; 03e44: v_mov_b32_e32 v8, v15
    dd 0x7f42399b    ; 03e48: v_mov_b16_e32 v33.h, v27.h
    dd 0x7e36399b    ; 03e4c: v_mov_b16_e32 v27.l, v27.h
    dd 0x7e2e0306    ; 03e50: v_mov_b32_e32 v23, v6
    dd 0xd62a0616, 0x04260f16    ; 03e54: v_max3_num_f32 v22, v22, |v7|, |v9|
    dd 0x7e38030e    ; 03e5c: v_mov_b32_e32 v28, v14
    dd 0x4a2a2b1a    ; 03e60: v_add_nc_u32_e32 v21, v26, v21
    dd 0x7e34399b    ; 03e64: v_mov_b16_e32 v26.l, v27.h
    dd 0x7f34399b    ; 03e68: v_mov_b16_e32 v26.h, v27.h
    dd 0xd62a0616, 0x04321516    ; 03e6c: v_max3_num_f32 v22, v22, |v10|, |v12|
    dd 0xd62a0616, 0x04361716    ; 03e74: v_max3_num_f32 v22, v22, |v11|, |v13|
    dd 0xd62a0616, 0x04422516    ; 03e7c: v_max3_num_f32 v22, v22, |v18|, |v16|
    dd 0xd62a0618, 0x04462716    ; 03e84: v_max3_num_f32 v24, v22, |v19|, |v17|
    dd 0x7e2c0304    ; 03e8c: v_mov_b32_e32 v22, v4
    dd 0xd6730019, 0x02812118    ; 03e90: v_permlane_xor_b32 v25, v24, 16, 32
    dd 0xd62a0004, 0x03fe3318, 0x38d1b717    ; 03e98: v_max3_num_f32 v4, v24, v25, 0x38d1b717
    dd 0xca10010a, 0x18180112    ; 03ea4: v_dual_mov_b32 v24, v10 :: v_dual_mov_b32 v25, v18
    dd 0xbe8900ff, 0x3b124925    ; 03eac: s_mov_b32 s9, 0x3b124925
    dd 0xcf20310b, 0x00000009, 0x04000412    ; 03eb4: v_dual_mov_b32 v18, v11 :: v_dual_mul_f32 v4, s9, v4
    dd 0xca100110, 0x1f10010d    ; 03ec0: v_dual_mov_b32 v31, v16 :: v_dual_mov_b32 v16, v13
    dd 0x4a0808ff, 0x007fffff    ; 03ec8: v_add_nc_u32_e32 v4, 0x7fffff, v4
    dd 0x360c08ff, 0xff800000    ; 03ed0: v_and_b32_e32 v6, 0xff800000, v4
    dd 0xbe8900ff, 0x7f000000    ; 03ed8: s_mov_b32 s9, 0x7f000000
    dd 0xcf508009, 0x00060105, 0x0600000a    ; 03ee0: v_dual_sub_nc_u32 v10, s9, v6 :: v_dual_mov_b32 v6, v5
    dd 0xcc28400c, 0x0a021516    ; 03eec: v_pk_mul_f32 v[12:13], v[22:23], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284006, 0x0a021506    ; 03ef4: v_pk_mul_f32 v[6:7], v[6:7], v[10:11] op_sel_hi:[1,0]
    dd 0xcc28400e, 0x0a021518    ; 03efc: v_pk_mul_f32 v[14:15], v[24:25], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284012, 0x0a021512    ; 03f04: v_pk_mul_f32 v[18:19], v[18:19], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284016, 0x0a02151c    ; 03f0c: v_pk_mul_f32 v[22:23], v[28:29], v[10:11] op_sel_hi:[1,0]
    dd 0xd6310005, 0x03fc0d0d, 0x43e00000    ; 03f14: v_med3_num_f32 v5, v13, s6, 0x43e00000
    dd 0xd6310007, 0x03fc0d07, 0x43e00000    ; 03f20: v_med3_num_f32 v7, v7, s6, 0x43e00000
    dd 0xcc284008, 0x0a021508    ; 03f2c: v_pk_mul_f32 v[8:9], v[8:9], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a02151e    ; 03f34: v_pk_mul_f32 v[24:25], v[30:31], v[10:11] op_sel_hi:[1,0]
    dd 0xd631000c, 0x03fc0d0c, 0x43e00000    ; 03f3c: v_med3_num_f32 v12, v12, s6, 0x43e00000
    dd 0xd6310006, 0x03fc0d06, 0x43e00000    ; 03f48: v_med3_num_f32 v6, v6, s6, 0x43e00000
    dd 0xd7694020, 0x02020f05    ; 03f54: v_cvt_pk_fp8_f32 v32.h, v5, v7 op_sel:[0,0,1]
    dd 0x4a0a2aff, 0x00000800    ; 03f5c: v_add_nc_u32_e32 v5, 0x800, v21
    dd 0xcc28400a, 0x0a021510    ; 03f64: v_pk_mul_f32 v[10:11], v[16:17], v[10:11] op_sel_hi:[1,0]
    dd 0xd631000d, 0x03fc0d0f, 0x43e00000    ; 03f6c: v_med3_num_f32 v13, v15, s6, 0x43e00000
    dd 0xd631000e, 0x03fc0d0e, 0x43e00000    ; 03f78: v_med3_num_f32 v14, v14, s6, 0x43e00000
    dd 0xd631000f, 0x03fc0d13, 0x43e00000    ; 03f84: v_med3_num_f32 v15, v19, s6, 0x43e00000
    dd 0xd6310010, 0x03fc0d12, 0x43e00000    ; 03f90: v_med3_num_f32 v16, v18, s6, 0x43e00000
    dd 0xd6310011, 0x03fc0d17, 0x43e00000    ; 03f9c: v_med3_num_f32 v17, v23, s6, 0x43e00000
    dd 0xd6310012, 0x03fc0d16, 0x43e00000    ; 03fa8: v_med3_num_f32 v18, v22, s6, 0x43e00000
    dd 0xd6310009, 0x03fc0d09, 0x43e00000    ; 03fb4: v_med3_num_f32 v9, v9, s6, 0x43e00000
    dd 0xd6310008, 0x03fc0d08, 0x43e00000    ; 03fc0: v_med3_num_f32 v8, v8, s6, 0x43e00000
    dd 0xd6310013, 0x03fc0d19, 0x43e00000    ; 03fcc: v_med3_num_f32 v19, v25, s6, 0x43e00000
    dd 0xd6310016, 0x03fc0d18, 0x43e00000    ; 03fd8: v_med3_num_f32 v22, v24, s6, 0x43e00000
    dd 0xd631000b, 0x03fc0d0b, 0x43e00000    ; 03fe4: v_med3_num_f32 v11, v11, s6, 0x43e00000
    dd 0xd631000a, 0x03fc0d0a, 0x43e00000    ; 03ff0: v_med3_num_f32 v10, v10, s6, 0x43e00000
    dd 0xd7690020, 0x02020d0c    ; 03ffc: v_cvt_pk_fp8_f32 v32.l, v12, v6
    dd 0xd7690021, 0x0202210e    ; 04004: v_cvt_pk_fp8_f32 v33.l, v14, v16
    dd 0xd7694021, 0x02021f0d    ; 0400c: v_cvt_pk_fp8_f32 v33.h, v13, v15 op_sel:[0,0,1]
    dd 0xd769001a, 0x02021112    ; 04014: v_cvt_pk_fp8_f32 v26.l, v18, v8
    dd 0xd769401a, 0x02021311    ; 0401c: v_cvt_pk_fp8_f32 v26.h, v17, v9 op_sel:[0,0,1]
    dd 0xd769001b, 0x02021516    ; 04024: v_cvt_pk_fp8_f32 v27.l, v22, v10
    dd 0xd769401b, 0x02021713    ; 0402c: v_cvt_pk_fp8_f32 v27.h, v19, v11 op_sel:[0,0,1]
    dd 0xd6460016, 0x001d0597    ; 04034: v_lshl_add_u32 v22, v151, 2, s7
    dd 0xd9382220, 0x001a2005    ; 0403c: ds_store_2addr_b64 v5, v[32:33], v[26:27] offset0:32 offset1:34
    dd 0xbe86206a    ; 04044: s_and_saveexec_b32 s6, vcc_lo
    dd 0x32080897    ; 04048: v_lshrrev_b32_e32 v4, 23, v4
    dd 0xd8782440, 0x00000416    ; 0404c: ds_store_b8 v22, v4 offset:9280
    dd 0x8c7e067e    ; 04054: s_or_b32 exec_lo, exec_lo, s6
    dd 0xd6100005, 0x02052152    ; 04058: v_bfe_u32 v5, v82, 16, 1
    dd 0xd6100006, 0x0205215b    ; 04060: v_bfe_u32 v6, v91, 16, 1
    dd 0xd6100007, 0x02052153    ; 04068: v_bfe_u32 v7, v83, 16, 1
    dd 0xd6100008, 0x0205215c    ; 04070: v_bfe_u32 v8, v92, 16, 1
    dd 0xd6100009, 0x02052154    ; 04078: v_bfe_u32 v9, v84, 16, 1
    dd 0xd610000b, 0x02052156    ; 04080: v_bfe_u32 v11, v86, 16, 1
    dd 0xd610000c, 0x0205215f    ; 04088: v_bfe_u32 v12, v95, 16, 1
    dd 0xd6550005, 0x03fe0b52, 0x00007fff    ; 04090: v_add3_u32 v5, v82, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d5b, 0x00007fff    ; 0409c: v_add3_u32 v6, v91, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f53, 0x00007fff    ; 040a8: v_add3_u32 v7, v83, v7, 0x7fff
    dd 0xd6550008, 0x03fe115c, 0x00007fff    ; 040b4: v_add3_u32 v8, v92, v8, 0x7fff
    dd 0xd6550009, 0x03fe1354, 0x00007fff    ; 040c0: v_add3_u32 v9, v84, v9, 0x7fff
    dd 0xd655000b, 0x03fe1756, 0x00007fff    ; 040cc: v_add3_u32 v11, v86, v11, 0x7fff
    dd 0xd655000d, 0x03fe195f, 0x00007fff    ; 040d8: v_add3_u32 v13, v95, v12, 0x7fff
    dd 0xd6100004, 0x0205215a    ; 040e4: v_bfe_u32 v4, v90, 16, 1
    dd 0x361c0aff, 0xffff0000    ; 040ec: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x360a0cff, 0xffff0000    ; 040f4: v_and_b32_e32 v5, 0xffff0000, v6
    dd 0x361e0eff, 0xffff0000    ; 040fc: v_and_b32_e32 v15, 0xffff0000, v7
    dd 0x360c10ff, 0xffff0000    ; 04104: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0x361012ff, 0xffff0000    ; 0410c: v_and_b32_e32 v8, 0xffff0000, v9
    dd 0xd6100007, 0x0205215d    ; 04114: v_bfe_u32 v7, v93, 16, 1
    dd 0xd6100009, 0x02052155    ; 0411c: v_bfe_u32 v9, v85, 16, 1
    dd 0xd610000a, 0x0205215e    ; 04124: v_bfe_u32 v10, v94, 16, 1
    dd 0x361816ff, 0xffff0000    ; 0412c: v_and_b32_e32 v12, 0xffff0000, v11
    dd 0x36161aff, 0xffff0000    ; 04134: v_and_b32_e32 v11, 0xffff0000, v13
    dd 0xd610000d, 0x02052157    ; 0413c: v_bfe_u32 v13, v87, 16, 1
    dd 0xd6100010, 0x02052160    ; 04144: v_bfe_u32 v16, v96, 16, 1
    dd 0xd6100011, 0x02052158    ; 0414c: v_bfe_u32 v17, v88, 16, 1
    dd 0xd6100012, 0x02052161    ; 04154: v_bfe_u32 v18, v97, 16, 1
    dd 0xd6100013, 0x02052159    ; 0415c: v_bfe_u32 v19, v89, 16, 1
    dd 0xd6550004, 0x03fe095a, 0x00007fff    ; 04164: v_add3_u32 v4, v90, v4, 0x7fff
    dd 0xd6550007, 0x03fe0f5d, 0x00007fff    ; 04170: v_add3_u32 v7, v93, v7, 0x7fff
    dd 0xd6550009, 0x03fe1355, 0x00007fff    ; 0417c: v_add3_u32 v9, v85, v9, 0x7fff
    dd 0xd655000a, 0x03fe155e, 0x00007fff    ; 04188: v_add3_u32 v10, v94, v10, 0x7fff
    dd 0xd655000d, 0x03fe1b57, 0x00007fff    ; 04194: v_add3_u32 v13, v87, v13, 0x7fff
    dd 0xd6550010, 0x03fe2160, 0x00007fff    ; 041a0: v_add3_u32 v16, v96, v16, 0x7fff
    dd 0xd6550011, 0x03fe2358, 0x00007fff    ; 041ac: v_add3_u32 v17, v88, v17, 0x7fff
    dd 0xd6550017, 0x03fe2561, 0x00007fff    ; 041b8: v_add3_u32 v23, v97, v18, 0x7fff
    dd 0xd6550018, 0x03fe2759, 0x00007fff    ; 041c4: v_add3_u32 v24, v89, v19, 0x7fff
    dd 0x360808ff, 0xffff0000    ; 041d0: v_and_b32_e32 v4, 0xffff0000, v4
    dd 0x360e0eff, 0xffff0000    ; 041d8: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x361212ff, 0xffff0000    ; 041e0: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361414ff, 0xffff0000    ; 041e8: v_and_b32_e32 v10, 0xffff0000, v10
    dd 0x361a1aff, 0xffff0000    ; 041f0: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0x362420ff, 0xffff0000    ; 041f8: v_and_b32_e32 v18, 0xffff0000, v16
    dd 0x362022ff, 0xffff0000    ; 04200: v_and_b32_e32 v16, 0xffff0000, v17
    dd 0x36262eff, 0xffff0000    ; 04208: v_and_b32_e32 v19, 0xffff0000, v23
    dd 0x362230ff, 0xffff0000    ; 04210: v_and_b32_e32 v17, 0xffff0000, v24
    dd 0x8b037e03    ; 04218: s_and_b32 s3, s3, exec_lo
    dd 0x98038081    ; 0421c: s_cselect_b32 s3, 1, 0
    dd 0xbf078103    ; 04220: s_cmp_lg_u32 s3, 1
    dd 0xbfa200ff    ; 04224: s_cbranch_scc1 255
    dd 0x8102a002    ; 04228: s_add_co_i32 s2, s2, 32
    dd 0x9302ff02, 0x00040005    ; 0422c: s_bfe_u32 s2, s2, 0x40005
    dd 0xbf0a8e02    ; 04234: s_cmp_lt_u32 s2, 14
    dd 0xbfa200fa    ; 04238: s_cbranch_scc1 250
    dd 0x84028402    ; 0423c: s_lshl_b32 s2, s2, 4
    dd 0xca10010e, 0x2b2c0107    ; 04240: v_dual_mov_b32 v43, v14 :: v_dual_mov_b32 v44, v7
    dd 0xd6470020, 0x02062802    ; 04248: v_add_lshl_u32 v32, s2, v20, 1
    dd 0xca100080, 0x2132010d    ; 04250: v_dual_mov_b32 v33, 0 :: v_dual_mov_b32 v50, v13
    dd 0xcf208113, 0x00000109, 0x2e000034    ; 04258: v_dual_mov_b32 v52, v19 :: v_dual_mov_b32 v46, v9
    dd 0xca2c010b, 0x3018409f    ; 04264: v_dual_mov_b32 v48, v11 :: v_dual_ashrrev_i32 v25, 31, v32
    dd 0x7e300320    ; 0426c: v_mov_b32_e32 v24, v32
    dd 0xd652001c, 0x04090520    ; 04270: v_lshl_add_u64 v[28:29], v[32:33], 2, v[2:3]
    dd 0xcf408090, 0x0020010f, 0x2a000020    ; 04278: v_dual_add_nc_u32 v32, 16, v32 :: v_dual_mov_b32 v42, v15
    dd 0xd6520022, 0x04090518    ; 04284: v_lshl_add_u64 v[34:35], v[24:25], 2, v[2:3]
    dd 0xbf850001    ; 0428c: s_clause 0x1
    dd 0xee05007c, 0x00000014, 0x0000001c    ; 04290: global_load_b32 v20, v[28:29], off
    dd 0xee05c07c, 0x00000018, 0x00000422    ; 0429c: global_load_b128 v[24:27], v[34:35], off offset:4
    dd 0xd6520024, 0x04090520    ; 042a8: v_lshl_add_u64 v[36:37], v[32:33], 2, v[2:3]
    dd 0x3442409f    ; 042b0: v_ashrrev_i32_e32 v33, 31, v32
    dd 0xbf850001    ; 042b4: s_clause 0x1
    dd 0xee05807c, 0x0000001c, 0x00001422    ; 042b8: global_load_b96 v[28:30], v[34:35], off offset:20
    dd 0xee05007c, 0x00000028, 0x00000024    ; 042c4: global_load_b32 v40, v[36:37], off
    dd 0x7e6c0311    ; 042d0: v_mov_b32_e32 v54, v17
    dd 0xd6520002, 0x04090520    ; 042d4: v_lshl_add_u64 v[2:3], v[32:33], 2, v[2:3]
    dd 0xbf850001    ; 042dc: s_clause 0x1
    dd 0xee05c07c, 0x00000020, 0x00000402    ; 042e0: global_load_b128 v[32:35], v[2:3], off offset:4
    dd 0xee05807c, 0x00000024, 0x00001402    ; 042ec: global_load_b96 v[36:38], v[2:3], off offset:20
    dd 0xbfc50000    ; 042f8: s_wait_xcnt 0x0
    dd 0xca100105, 0x02020104    ; 042fc: v_dual_mov_b32 v2, v5 :: v_dual_mov_b32 v3, v4
    dd 0xbfc00005    ; 04304: s_wait_loadcnt 0x5
    dd 0xcc284004, 0x12020914    ; 04308: v_pk_mul_f32 v[4:5], v[20:21], v[4:5] op_sel_hi:[0,1]
    dd 0xbfc00004    ; 04310: s_wait_loadcnt 0x4
    dd 0xcc284002, 0x12020518    ; 04314: v_pk_mul_f32 v[2:3], v[24:25], v[2:3] op_sel_hi:[0,1]
    dd 0xca10011a, 0x393a011b    ; 0431c: v_dual_mov_b32 v57, v26 :: v_dual_mov_b32 v58, v27
    dd 0xbfc00003    ; 04324: s_wait_loadcnt 0x3
    dd 0xca10011a, 0x183c011e    ; 04328: v_dual_mov_b32 v24, v26 :: v_dual_mov_b32 v61, v30
    dd 0xca10011c, 0x3b3c011d    ; 04330: v_dual_mov_b32 v59, v28 :: v_dual_mov_b32 v60, v29
    dd 0xca10011c, 0x1a1e011d    ; 04338: v_dual_mov_b32 v26, v28 :: v_dual_mov_b32 v31, v29
    dd 0x7e700319    ; 04340: v_mov_b32_e32 v56, v25
    dd 0xcc29421c, 0x5a020504    ; 04344: v_pk_add_f32 v[28:29], v[4:5], v[2:3] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294002, 0x1a020504    ; 0434c: v_pk_add_f32 v[2:3], v[4:5], v[2:3]
    dd 0xbfc00001    ; 04354: s_wait_loadcnt 0x1
    dd 0xca100121, 0x04040122    ; 04358: v_dual_mov_b32 v4, v33 :: v_dual_mov_b32 v5, v34
    dd 0xcc28402a, 0x12025520    ; 04360: v_pk_mul_f32 v[42:43], v[32:33], v[42:43] op_sel_hi:[0,1]
    dd 0xbfc00000    ; 04368: s_wait_loadcnt 0x0
    dd 0xcf208122, 0x00000124, 0x22000020    ; 0436c: v_dual_mov_b32 v32, v34 :: v_dual_mov_b32 v34, v36
    dd 0xcc284012, 0x0a02253c    ; 04378: v_pk_mul_f32 v[18:19], v[60:61], v[18:19] op_sel_hi:[1,0]
    dd 0xcc28401e, 0x0a02691e    ; 04380: v_pk_mul_f32 v[30:31], v[30:31], v[52:53] op_sel_hi:[1,0]
    dd 0xcc28400e, 0x12021d28    ; 04388: v_pk_mul_f32 v[14:15], v[40:41], v[14:15] op_sel_hi:[0,1]
    dd 0xcc284006, 0x0a020d38    ; 04390: v_pk_mul_f32 v[6:7], v[56:57], v[6:7] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a025918    ; 04398: v_pk_mul_f32 v[24:25], v[24:25], v[44:45] op_sel_hi:[1,0]
    dd 0xcc28400a, 0x0a02153a    ; 043a0: v_pk_mul_f32 v[10:11], v[58:59], v[10:11] op_sel_hi:[1,0]
    dd 0xcc28401a, 0x0a02611a    ; 043a8: v_pk_mul_f32 v[26:27], v[26:27], v[48:49] op_sel_hi:[1,0]
    dd 0xd6100002, 0x02052103    ; 043b0: v_bfe_u32 v2, v3, 16, 1
    dd 0xcc284004, 0x0a021104    ; 043b8: v_pk_mul_f32 v[4:5], v[4:5], v[8:9] op_sel_hi:[1,0]
    dd 0xcc284008, 0x0a025d20    ; 043c0: v_pk_mul_f32 v[8:9], v[32:33], v[46:47] op_sel_hi:[1,0]
    dd 0xcc294220, 0x5a023d12    ; 043c8: v_pk_add_f32 v[32:33], v[18:19], v[30:31] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294012, 0x1a023d12    ; 043d0: v_pk_add_f32 v[18:19], v[18:19], v[30:31]
    dd 0xca100123, 0x28280124    ; 043d8: v_dual_mov_b32 v40, v35 :: v_dual_mov_b32 v41, v36
    dd 0xca100125, 0x3e3e0126    ; 043e0: v_dual_mov_b32 v62, v37 :: v_dual_mov_b32 v63, v38
    dd 0xd6550012, 0x03fe0503, 0x00007fff    ; 043e8: v_add3_u32 v18, v3, v2, 0x7fff
    dd 0x7e4e0325    ; 043f4: v_mov_b32_e32 v39, v37
    dd 0xcc294224, 0x5a02550e    ; 043f8: v_pk_add_f32 v[36:37], v[14:15], v[42:43] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400e, 0x1a02550e    ; 04400: v_pk_add_f32 v[14:15], v[14:15], v[42:43]
    dd 0xcc29422a, 0x5a023106    ; 04408: v_pk_add_f32 v[42:43], v[6:7], v[24:25] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294006, 0x1a023106    ; 04410: v_pk_add_f32 v[6:7], v[6:7], v[24:25]
    dd 0xcc294218, 0x5a02350a    ; 04418: v_pk_add_f32 v[24:25], v[10:11], v[26:27] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400a, 0x1a02350a    ; 04420: v_pk_add_f32 v[10:11], v[10:11], v[26:27]
    dd 0xcc28401a, 0x0a026522    ; 04428: v_pk_mul_f32 v[26:27], v[34:35], v[50:51] op_sel_hi:[1,0]
    dd 0xcc294222, 0x5a021104    ; 04430: v_pk_add_f32 v[34:35], v[4:5], v[8:9] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294008, 0x1a021104    ; 04438: v_pk_add_f32 v[8:9], v[4:5], v[8:9]
    dd 0xd6100005, 0x02052120    ; 04440: v_bfe_u32 v5, v32, 16, 1
    dd 0xd6100008, 0x0205210b    ; 04448: v_bfe_u32 v8, v11, 16, 1
    dd 0xcc28400c, 0x0a021928    ; 04450: v_pk_mul_f32 v[12:13], v[40:41], v[12:13] op_sel_hi:[1,0]
    dd 0xcc284010, 0x0a02213e    ; 04458: v_pk_mul_f32 v[16:17], v[62:63], v[16:17] op_sel_hi:[1,0]
    dd 0xd6100006, 0x0205211c    ; 04460: v_bfe_u32 v6, v28, 16, 1
    dd 0xd6100004, 0x02052113    ; 04468: v_bfe_u32 v4, v19, 16, 1
    dd 0xd6550008, 0x03fe110b, 0x00007fff    ; 04470: v_add3_u32 v8, v11, v8, 0x7fff
    dd 0xd655000b, 0x03fe0b20, 0x00007fff    ; 0447c: v_add3_u32 v11, v32, v5, 0x7fff
    dd 0x360a24ff, 0xffff0000    ; 04488: v_and_b32_e32 v5, 0xffff0000, v18
    dd 0xcc28401e, 0x0a026d26    ; 04490: v_pk_mul_f32 v[30:31], v[38:39], v[54:55] op_sel_hi:[1,0]
    dd 0xcc294226, 0x5a02350c    ; 04498: v_pk_add_f32 v[38:39], v[12:13], v[26:27] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400c, 0x1a02350c    ; 044a0: v_pk_add_f32 v[12:13], v[12:13], v[26:27]
    dd 0xd610000a, 0x02052118    ; 044a8: v_bfe_u32 v10, v24, 16, 1
    dd 0xd610000c, 0x02052107    ; 044b0: v_bfe_u32 v12, v7, 16, 1
    dd 0xd610000e, 0x0205212a    ; 044b8: v_bfe_u32 v14, v42, 16, 1
    dd 0xcc294202, 0x5a023d10    ; 044c0: v_pk_add_f32 v[2:3], v[16:17], v[30:31] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294010, 0x1a023d10    ; 044c8: v_pk_add_f32 v[16:17], v[16:17], v[30:31]
    dd 0xd6550006, 0x03fe0d1c, 0x00007fff    ; 044d0: v_add3_u32 v6, v28, v6, 0x7fff
    dd 0xd6100003, 0x0205210f    ; 044dc: v_bfe_u32 v3, v15, 16, 1
    dd 0xd6100010, 0x02052124    ; 044e4: v_bfe_u32 v16, v36, 16, 1
    dd 0xd655000e, 0x03fe1d2a, 0x00007fff    ; 044ec: v_add3_u32 v14, v42, v14, 0x7fff
    dd 0xd6550007, 0x03fe1907, 0x00007fff    ; 044f8: v_add3_u32 v7, v7, v12, 0x7fff
    dd 0xd655000a, 0x03fe1518, 0x00007fff    ; 04504: v_add3_u32 v10, v24, v10, 0x7fff
    dd 0xd655000c, 0x03fe0913, 0x00007fff    ; 04510: v_add3_u32 v12, v19, v4, 0x7fff
    dd 0xd6100014, 0x02052111    ; 0451c: v_bfe_u32 v20, v17, 16, 1
    dd 0xd6100017, 0x02052102    ; 04524: v_bfe_u32 v23, v2, 16, 1
    dd 0xd6100018, 0x0205210d    ; 0452c: v_bfe_u32 v24, v13, 16, 1
    dd 0xd6100019, 0x02052126    ; 04534: v_bfe_u32 v25, v38, 16, 1
    dd 0xd610001a, 0x02052109    ; 0453c: v_bfe_u32 v26, v9, 16, 1
    dd 0xd610001b, 0x02052122    ; 04544: v_bfe_u32 v27, v34, 16, 1
    dd 0x36080cff, 0xffff0000    ; 0454c: v_and_b32_e32 v4, 0xffff0000, v6
    dd 0xd655001c, 0x03fe2124, 0x00007fff    ; 04554: v_add3_u32 v28, v36, v16, 0x7fff
    dd 0xd6550003, 0x03fe070f, 0x00007fff    ; 04560: v_add3_u32 v3, v15, v3, 0x7fff
    dd 0x362618ff, 0xffff0000    ; 0456c: v_and_b32_e32 v19, 0xffff0000, v12
    dd 0x362416ff, 0xffff0000    ; 04574: v_and_b32_e32 v18, 0xffff0000, v11
    dd 0x361610ff, 0xffff0000    ; 0457c: v_and_b32_e32 v11, 0xffff0000, v8
    dd 0x360c1cff, 0xffff0000    ; 04584: v_and_b32_e32 v6, 0xffff0000, v14
    dd 0xd6550008, 0x03fe3722, 0x00007fff    ; 0458c: v_add3_u32 v8, v34, v27, 0x7fff
    dd 0xd6550009, 0x03fe3509, 0x00007fff    ; 04598: v_add3_u32 v9, v9, v26, 0x7fff
    dd 0xd655000c, 0x03fe2911, 0x00007fff    ; 045a4: v_add3_u32 v12, v17, v20, 0x7fff
    dd 0xd6550002, 0x03fe2f02, 0x00007fff    ; 045b0: v_add3_u32 v2, v2, v23, 0x7fff
    dd 0xd655000d, 0x03fe310d, 0x00007fff    ; 045bc: v_add3_u32 v13, v13, v24, 0x7fff
    dd 0xd655000e, 0x03fe3326, 0x00007fff    ; 045c8: v_add3_u32 v14, v38, v25, 0x7fff
    dd 0x361414ff, 0xffff0000    ; 045d4: v_and_b32_e32 v10, 0xffff0000, v10
    dd 0x360e0eff, 0xffff0000    ; 045dc: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x361e06ff, 0xffff0000    ; 045e4: v_and_b32_e32 v15, 0xffff0000, v3
    dd 0x362218ff, 0xffff0000    ; 045ec: v_and_b32_e32 v17, 0xffff0000, v12
    dd 0x362004ff, 0xffff0000    ; 045f4: v_and_b32_e32 v16, 0xffff0000, v2
    dd 0x361a1aff, 0xffff0000    ; 045fc: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0x36181cff, 0xffff0000    ; 04604: v_and_b32_e32 v12, 0xffff0000, v14
    dd 0x361212ff, 0xffff0000    ; 0460c: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361010ff, 0xffff0000    ; 04614: v_and_b32_e32 v8, 0xffff0000, v8
    dd 0x361c38ff, 0xffff0000    ; 0461c: v_and_b32_e32 v14, 0xffff0000, v28
    dd 0xd62a0502, 0x04390104    ; 04624: v_max3_num_f32 v2, |v4|, 0, |v14|
    dd 0xca100104, 0x18180106    ; 0462c: v_dual_mov_b32 v24, v4 :: v_dual_mov_b32 v25, v6
    dd 0xca10010a, 0x1a1a0112    ; 04634: v_dual_mov_b32 v26, v10 :: v_dual_mov_b32 v27, v18
    dd 0xd62a0602, 0x043e0b02    ; 0463c: v_max3_num_f32 v2, v2, |v5|, |v15|
    dd 0xca100108, 0x1f20010c    ; 04644: v_dual_mov_b32 v31, v8 :: v_dual_mov_b32 v32, v12
    dd 0x7f3a3880    ; 0464c: v_mov_b16_e32 v29.h, 0
    dd 0xbe8200ff, 0xc3e00000    ; 04650: s_mov_b32 s2, 0xc3e00000
    dd 0xd62a0602, 0x04220d02    ; 04658: v_max3_num_f32 v2, v2, |v6|, |v8|
    dd 0xca10010e, 0x1e200110    ; 04660: v_dual_mov_b32 v30, v14 :: v_dual_mov_b32 v33, v16
    dd 0x7e44399d    ; 04668: v_mov_b16_e32 v34.l, v29.h
    dd 0x7f44399d    ; 0466c: v_mov_b16_e32 v34.h, v29.h
    dd 0xd62a0602, 0x04260f02    ; 04670: v_max3_num_f32 v2, v2, |v7|, |v9|
    dd 0x7e46399d    ; 04678: v_mov_b16_e32 v35.l, v29.h
    dd 0x7f46399d    ; 0467c: v_mov_b16_e32 v35.h, v29.h
    dd 0x7e38399d    ; 04680: v_mov_b16_e32 v28.l, v29.h
    dd 0x7f38399d    ; 04684: v_mov_b16_e32 v28.h, v29.h
    dd 0xd62a0602, 0x04321502    ; 04688: v_max3_num_f32 v2, v2, |v10|, |v12|
    dd 0x7e3a399d    ; 04690: v_mov_b16_e32 v29.l, v29.h
    dd 0xcf208105, 0x0000010f, 0x08000006    ; 04694: v_dual_mov_b32 v6, v5 :: v_dual_mov_b32 v8, v15
    dd 0xd62a0602, 0x04361702    ; 046a0: v_max3_num_f32 v2, v2, |v11|, |v13|
    dd 0xd62a0602, 0x04422502    ; 046a8: v_max3_num_f32 v2, v2, |v18|, |v16|
    dd 0xcf20810b, 0x0000010d, 0x10000012    ; 046b0: v_dual_mov_b32 v18, v11 :: v_dual_mov_b32 v16, v13
    dd 0xd62a0602, 0x04462702    ; 046bc: v_max3_num_f32 v2, v2, |v19|, |v17|
    dd 0xd6730003, 0x02812102    ; 046c4: v_permlane_xor_b32 v3, v2, 16, 32
    dd 0xd62a0002, 0x03fe0702, 0x38d1b717    ; 046cc: v_max3_num_f32 v2, v2, v3, 0x38d1b717
    dd 0x100404ff, 0x3b124925    ; 046d8: v_mul_f32_e32 v2, 0x3b124925, v2
    dd 0x4a0404ff, 0x007fffff    ; 046e0: v_add_nc_u32_e32 v2, 0x7fffff, v2
    dd 0x360604ff, 0xff800000    ; 046e8: v_and_b32_e32 v3, 0xff800000, v2
    dd 0x4c0806ff, 0x7f000000    ; 046f0: v_sub_nc_u32_e32 v4, 0x7f000000, v3
    dd 0xcc28400a, 0x0a020918    ; 046f8: v_pk_mul_f32 v[10:11], v[24:25], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284006, 0x0a020906    ; 04700: v_pk_mul_f32 v[6:7], v[6:7], v[4:5] op_sel_hi:[1,0]
    dd 0xcc28400c, 0x0a02091a    ; 04708: v_pk_mul_f32 v[12:13], v[26:27], v[4:5] op_sel_hi:[1,0]
    dd 0xcc28400e, 0x0a020912    ; 04710: v_pk_mul_f32 v[14:15], v[18:19], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284012, 0x0a02091e    ; 04718: v_pk_mul_f32 v[18:19], v[30:31], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284008, 0x0a020908    ; 04720: v_pk_mul_f32 v[8:9], v[8:9], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a020920    ; 04728: v_pk_mul_f32 v[24:25], v[32:33], v[4:5] op_sel_hi:[1,0]
    dd 0xcc284004, 0x0a020910    ; 04730: v_pk_mul_f32 v[4:5], v[16:17], v[4:5] op_sel_hi:[1,0]
    dd 0xd6310003, 0x03fc050b, 0x43e00000    ; 04738: v_med3_num_f32 v3, v11, s2, 0x43e00000
    dd 0xd631000a, 0x03fc050a, 0x43e00000    ; 04744: v_med3_num_f32 v10, v10, s2, 0x43e00000
    dd 0xd6310007, 0x03fc0507, 0x43e00000    ; 04750: v_med3_num_f32 v7, v7, s2, 0x43e00000
    dd 0xd6310006, 0x03fc0506, 0x43e00000    ; 0475c: v_med3_num_f32 v6, v6, s2, 0x43e00000
    dd 0xd631000b, 0x03fc050d, 0x43e00000    ; 04768: v_med3_num_f32 v11, v13, s2, 0x43e00000
    dd 0xd631000c, 0x03fc050c, 0x43e00000    ; 04774: v_med3_num_f32 v12, v12, s2, 0x43e00000
    dd 0xd631000d, 0x03fc050f, 0x43e00000    ; 04780: v_med3_num_f32 v13, v15, s2, 0x43e00000
    dd 0xd631000e, 0x03fc050e, 0x43e00000    ; 0478c: v_med3_num_f32 v14, v14, s2, 0x43e00000
    dd 0xd631000f, 0x03fc0513, 0x43e00000    ; 04798: v_med3_num_f32 v15, v19, s2, 0x43e00000
    dd 0xd6310010, 0x03fc0512, 0x43e00000    ; 047a4: v_med3_num_f32 v16, v18, s2, 0x43e00000
    dd 0xd6310009, 0x03fc0509, 0x43e00000    ; 047b0: v_med3_num_f32 v9, v9, s2, 0x43e00000
    dd 0xd6310008, 0x03fc0508, 0x43e00000    ; 047bc: v_med3_num_f32 v8, v8, s2, 0x43e00000
    dd 0xd6310011, 0x03fc0519, 0x43e00000    ; 047c8: v_med3_num_f32 v17, v25, s2, 0x43e00000
    dd 0xd6310012, 0x03fc0518, 0x43e00000    ; 047d4: v_med3_num_f32 v18, v24, s2, 0x43e00000
    dd 0xd6310005, 0x03fc0505, 0x43e00000    ; 047e0: v_med3_num_f32 v5, v5, s2, 0x43e00000
    dd 0xd6310004, 0x03fc0504, 0x43e00000    ; 047ec: v_med3_num_f32 v4, v4, s2, 0x43e00000
    dd 0xd7690022, 0x02020d0a    ; 047f8: v_cvt_pk_fp8_f32 v34.l, v10, v6
    dd 0xd7694022, 0x02020f03    ; 04800: v_cvt_pk_fp8_f32 v34.h, v3, v7 op_sel:[0,0,1]
    dd 0xd7690023, 0x02021d0c    ; 04808: v_cvt_pk_fp8_f32 v35.l, v12, v14
    dd 0xd7694023, 0x02021b0b    ; 04810: v_cvt_pk_fp8_f32 v35.h, v11, v13 op_sel:[0,0,1]
    dd 0xd769001c, 0x02021110    ; 04818: v_cvt_pk_fp8_f32 v28.l, v16, v8
    dd 0xd769401c, 0x0202130f    ; 04820: v_cvt_pk_fp8_f32 v28.h, v15, v9 op_sel:[0,0,1]
    dd 0xd769001d, 0x02020912    ; 04828: v_cvt_pk_fp8_f32 v29.l, v18, v4
    dd 0xd769401d, 0x02020b11    ; 04830: v_cvt_pk_fp8_f32 v29.h, v17, v5 op_sel:[0,0,1]
    dd 0x4a062aff, 0x00000800    ; 04838: v_add_nc_u32_e32 v3, 0x800, v21
    dd 0xd9382624, 0x001c2203    ; 04840: ds_store_2addr_b64 v3, v[34:35], v[28:29] offset0:36 offset1:38
    dd 0x8b7e6a7e    ; 04848: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0x32040497    ; 0484c: v_lshrrev_b32_e32 v2, 23, v2
    dd 0xd8782441, 0x00000216    ; 04850: ds_store_b8 v22, v2 offset:9281
    dd 0x8c7e007e    ; 04858: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 0485c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 04860: s_barrier_signal -1
    dd 0xcf551083, 0x00000084, 0x02000006    ; 04864: v_dual_lshrrev_b32 v6, 3, v0 :: v_dual_lshlrev_b32 v2, 4, v0
    dd 0x7e0a0280    ; 04870: v_mov_b32_e32 v5, 0
    dd 0x8100012e    ; 04874: s_add_co_i32 s0, s46, s1
    dd 0xbe810080    ; 04878: s_mov_b32 s1, 0
    dd 0xbe8200c1    ; 0487c: s_mov_b32 s2, -1
    dd 0x360804ff, 0x00000070    ; 04880: v_and_b32_e32 v4, 0x70, v2
    dd 0xa9860040    ; 04888: s_add_nc_u64 s[6:7], s[64:65], s[0:1]
    dd 0x85008500    ; 0488c: s_lshr_b32 s0, s0, 5
    dd 0x8b6a047e    ; 04890: s_and_b32 vcc_lo, exec_lo, s4
    dd 0xa9800042    ; 04894: s_add_nc_u64 s[0:1], s[66:67], s[0:1]
    dd 0x50040806    ; 04898: v_add_nc_u64_e32 v[2:3], s[6:7], v[4:5]
    dd 0xbf94ffff    ; 0489c: s_barrier_wait 0xffff
    dd 0xbfa30058    ; 048a0: s_cbranch_vccz 88
    dd 0xbe82007e    ; 048a4: s_mov_b32 s2, exec_lo
    dd 0x7d980c12    ; 048a8: v_cmpx_gt_u32_e32 s18, v6
    dd 0xbfa5000c    ; 048ac: s_cbranch_execz 12
    dd 0xd60b0005, 0x0411ff06, 0x00000090    ; 048b0: v_mad_u32_u24 v5, v6, 0x90, v4
    dd 0xdbfc0000, 0x08000005    ; 048bc: ds_load_b128 v[8:11], v5
    dd 0x4a0a0c22    ; 048c4: v_add_nc_u32_e32 v5, s34, v6
    dd 0xd6fa000c, 0x04083905    ; 048c8: v_mad_nc_u64_u32 v[12:13], v5, s28, v[2:3]
    dd 0xbfc60000    ; 048d0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 048d4: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 048e0: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 048e4: s_or_b32 exec_lo, exec_lo, s2
    dd 0x380a0c90    ; 048e8: v_or_b32_e32 v5, 16, v6
    dd 0xbe82007e    ; 048ec: s_mov_b32 s2, exec_lo
    dd 0x7d980a12    ; 048f0: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000c    ; 048f4: s_cbranch_execz 12
    dd 0xd60b0007, 0x0411ff06, 0x00000090    ; 048f8: v_mad_u32_u24 v7, v6, 0x90, v4
    dd 0x4a0a0a22    ; 04904: v_add_nc_u32_e32 v5, s34, v5
    dd 0xdbfc0900, 0x08000007    ; 04908: ds_load_b128 v[8:11], v7 offset:2304
    dd 0xd6fa000c, 0x04083905    ; 04910: v_mad_nc_u64_u32 v[12:13], v5, s28, v[2:3]
    dd 0xbfc60000    ; 04918: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 0491c: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 04928: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 0492c: s_or_b32 exec_lo, exec_lo, s2
    dd 0x380a0ca0    ; 04930: v_or_b32_e32 v5, 32, v6
    dd 0xbe82007e    ; 04934: s_mov_b32 s2, exec_lo
    dd 0x7d980a12    ; 04938: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000c    ; 0493c: s_cbranch_execz 12
    dd 0xd60b0007, 0x0411ff06, 0x00000090    ; 04940: v_mad_u32_u24 v7, v6, 0x90, v4
    dd 0x4a0a0a22    ; 0494c: v_add_nc_u32_e32 v5, s34, v5
    dd 0xdbfc1200, 0x08000007    ; 04950: ds_load_b128 v[8:11], v7 offset:4608
    dd 0xd6fa000c, 0x04083905    ; 04958: v_mad_nc_u64_u32 v[12:13], v5, s28, v[2:3]
    dd 0xbfc60000    ; 04960: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 04964: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 04970: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 04974: s_or_b32 exec_lo, exec_lo, s2
    dd 0x380a0cb0    ; 04978: v_or_b32_e32 v5, 48, v6
    dd 0xbe82007e    ; 0497c: s_mov_b32 s2, exec_lo
    dd 0x7d980a12    ; 04980: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000c    ; 04984: s_cbranch_execz 12
    dd 0xd60b0007, 0x0411ff06, 0x00000090    ; 04988: v_mad_u32_u24 v7, v6, 0x90, v4
    dd 0x4a0a0a22    ; 04994: v_add_nc_u32_e32 v5, s34, v5
    dd 0xdbfc1b00, 0x08000007    ; 04998: ds_load_b128 v[8:11], v7 offset:6912
    dd 0xd6fa000c, 0x04083905    ; 049a0: v_mad_nc_u64_u32 v[12:13], v5, s28, v[2:3]
    dd 0xbfc60000    ; 049a8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 049ac: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 049b8: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 049bc: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbe82007e    ; 049c0: s_mov_b32 s2, exec_lo
    dd 0x7d980012    ; 049c4: v_cmpx_gt_u32_e32 s18, v0
    dd 0xbfa5000b    ; 049c8: s_cbranch_execz 11
    dd 0xcf452082, 0x00000022, 0x07540005    ; 049cc: v_dual_lshlrev_b32 v5, 2, v0 :: v_dual_bitop2_b32 v7, s34, v0 bitop3:0x54
    dd 0xd8d82400, 0x05000005    ; 049d8: ds_load_b32 v5, v5 offset:9216
    dd 0xd6fa0008, 0x00003b07    ; 049e0: v_mad_nc_u64_u32 v[8:9], v7, s29, s[0:1]
    dd 0xbfc60000    ; 049e8: s_wait_dscnt 0x0
    dd 0xee06807c, 0x02800000, 0x00000008    ; 049ec: global_store_b32 v[8:9], v5, off
    dd 0xbfc50000    ; 049f8: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 049fc: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbe820080    ; 04a00: s_mov_b32 s2, 0
    dd 0x8b6a027e    ; 04a04: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa3003a    ; 04a08: s_cbranch_vccz 58
    dd 0xd60b0004, 0x0411ff06, 0x00000090    ; 04a0c: v_mad_u32_u24 v4, v6, 0x90, v4
    dd 0x8b6a237e    ; 04a18: s_and_b32 vcc_lo, exec_lo, s35
    dd 0xdbfc0000, 0x08000004    ; 04a1c: ds_load_b128 v[8:11], v4
    dd 0xdbfc0900, 0x0c000004    ; 04a24: ds_load_b128 v[12:15], v4 offset:2304
    dd 0xdbfc1200, 0x10000004    ; 04a2c: ds_load_b128 v[16:19], v4 offset:4608
    dd 0xdbfc1b00, 0x14000004    ; 04a34: ds_load_b128 v[20:23], v4 offset:6912
    dd 0x4a080c22    ; 04a3c: v_add_nc_u32_e32 v4, s34, v6
    dd 0xcf410090, 0x000400a0, 0x18000406    ; 04a40: v_dual_add_nc_u32 v6, 16, v4 :: v_dual_add_nc_u32 v24, 32, v4
    dd 0x4a3408b0    ; 04a4c: v_add_nc_u32_e32 v26, 48, v4
    dd 0xd6fa0004, 0x04083904    ; 04a50: v_mad_nc_u64_u32 v[4:5], v4, s28, v[2:3]
    dd 0xd6fa0006, 0x04083906    ; 04a58: v_mad_nc_u64_u32 v[6:7], v6, s28, v[2:3]
    dd 0xd6fa0018, 0x04083918    ; 04a60: v_mad_nc_u64_u32 v[24:25], v24, s28, v[2:3]
    dd 0xd6fa0002, 0x0408391a    ; 04a68: v_mad_nc_u64_u32 v[2:3], v26, s28, v[2:3]
    dd 0xbfc60003    ; 04a70: s_wait_dscnt 0x3
    dd 0xee07407c, 0x04000000, 0x00000004    ; 04a74: global_store_b128 v[4:5], v[8:11], off
    dd 0xbfc60002    ; 04a80: s_wait_dscnt 0x2
    dd 0xee07407c, 0x06000000, 0x00000006    ; 04a84: global_store_b128 v[6:7], v[12:15], off
    dd 0xbfc60001    ; 04a90: s_wait_dscnt 0x1
    dd 0xee07407c, 0x08000000, 0x00000018    ; 04a94: global_store_b128 v[24:25], v[16:19], off
    dd 0xbfc60000    ; 04aa0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x0a000000, 0x00000002    ; 04aa4: global_store_b128 v[2:3], v[20:23], off
    dd 0xbfa30010    ; 04ab0: s_cbranch_vccz 16
    dd 0x30040082    ; 04ab4: v_lshlrev_b32_e32 v2, 2, v0
    dd 0xd8d82400, 0x04000002    ; 04ab8: ds_load_b32 v4, v2 offset:9216
    dd 0x4a040022    ; 04ac0: v_add_nc_u32_e32 v2, s34, v0
    dd 0xd6fa0002, 0x00003b02    ; 04ac4: v_mad_nc_u64_u32 v[2:3], v2, s29, s[0:1]
    dd 0xbe800080    ; 04acc: s_mov_b32 s0, 0
    dd 0xbfc60000    ; 04ad0: s_wait_dscnt 0x0
    dd 0xee06807c, 0x02000000, 0x00000002    ; 04ad4: global_store_b32 v[2:3], v4, off
    dd 0x8b007e00    ; 04ae0: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 04ae4: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 04ae8: s_cmp_lg_u32 s0, 1
    dd 0xbfa20006    ; 04aec: s_cbranch_scc1 6
    dd 0xbfa0000c    ; 04af0: s_branch 12
    dd 0xbe800080    ; 04af4: s_mov_b32 s0, 0
    dd 0x8b007e00    ; 04af8: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 04afc: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 04b00: s_cmp_lg_u32 s0, 1
    dd 0xbfa10007    ; 04b04: s_cbranch_scc0 7
    dd 0xbfb60003    ; 04b08: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 04b0c: s_endpgm
    dd 0xbe8000c1    ; 04b10: s_mov_b32 s0, -1
    dd 0x8b007e00    ; 04b14: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 04b18: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 04b1c: s_cmp_lg_u32 s0, 1
    dd 0xbfa2fff9    ; 04b20: s_cbranch_scc1 65529
    dd 0xbf068013    ; 04b24: s_cmp_eq_u32 s19, 0
    dd 0xbeaf0080    ; 04b28: s_mov_b32 s47, 0
    dd 0xbfa20173    ; 04b2c: s_cbranch_scc1 371
    dd 0xbfc60000    ; 04b30: s_wait_dscnt 0x0
    dd 0x160726ff, 0x00000110    ; 04b34: v_mul_u32_u24_e32 v3, 0x110, v147
    dd 0x9600ff21, 0x00000110    ; 04b3c: s_mul_i32 s0, s33, 0x110
    dd 0x84018708    ; 04b44: s_lshl_b32 s1, s8, 7
    dd 0xd76d0002, 0x0202d76a    ; 04b48: v_cvt_pk_bf16_f32 v2, v106, v107
    dd 0x81010001    ; 04b50: s_add_co_i32 s1, s1, s0
    dd 0xd76d0004, 0x0202df6e    ; 04b54: v_cvt_pk_bf16_f32 v4, v110, v111
    dd 0x7e000000    ; 04b5c: v_nop
    dd 0x7e000000    ; 04b60: v_nop
    dd 0xd655000a, 0x065a0601    ; 04b64: v_add3_u32 v10, s1, v3, v150
    dd 0xd76d0003, 0x0202db6c    ; 04b6c: v_cvt_pk_bf16_f32 v3, v108, v109
    dd 0xd76d0005, 0x0202e370    ; 04b74: v_cvt_pk_bf16_f32 v5, v112, v113
    dd 0xd76d0006, 0x0203178a    ; 04b7c: v_cvt_pk_bf16_f32 v6, v138, v139
    dd 0xd76d0007, 0x02031b8c    ; 04b84: v_cvt_pk_bf16_f32 v7, v140, v141
    dd 0xd76d0008, 0x02031f8e    ; 04b8c: v_cvt_pk_bf16_f32 v8, v142, v143
    dd 0xd76d0009, 0x02032390    ; 04b94: v_cvt_pk_bf16_f32 v9, v144, v145
    dd 0xdb7c0000, 0x0000020a    ; 04b9c: ds_store_b128 v10, v[2:5]
    dd 0xdb7c0020, 0x0000060a    ; 04ba4: ds_store_b128 v10, v[6:9] offset:32
    dd 0xd76d0002, 0x02030782    ; 04bac: v_cvt_pk_bf16_f32 v2, v130, v131
    dd 0xd76d0003, 0x02030b84    ; 04bb4: v_cvt_pk_bf16_f32 v3, v132, v133
    dd 0xd76d0004, 0x02030f86    ; 04bbc: v_cvt_pk_bf16_f32 v4, v134, v135
    dd 0xd76d0005, 0x02031388    ; 04bc4: v_cvt_pk_bf16_f32 v5, v136, v137
    dd 0xd76d0006, 0x0202f77a    ; 04bcc: v_cvt_pk_bf16_f32 v6, v122, v123
    dd 0xd76d0007, 0x0202fb7c    ; 04bd4: v_cvt_pk_bf16_f32 v7, v124, v125
    dd 0xd76d0008, 0x0202ff7e    ; 04bdc: v_cvt_pk_bf16_f32 v8, v126, v127
    dd 0xd76d0009, 0x02030380    ; 04be4: v_cvt_pk_bf16_f32 v9, v128, v129
    dd 0xdb7c0040, 0x0000020a    ; 04bec: ds_store_b128 v10, v[2:5] offset:64
    dd 0xdb7c0060, 0x0000060a    ; 04bf4: ds_store_b128 v10, v[6:9] offset:96
    dd 0xd76d0002, 0x0202e772    ; 04bfc: v_cvt_pk_bf16_f32 v2, v114, v115
    dd 0xd76d0003, 0x0202eb74    ; 04c04: v_cvt_pk_bf16_f32 v3, v116, v117
    dd 0xd76d0004, 0x0202ef76    ; 04c0c: v_cvt_pk_bf16_f32 v4, v118, v119
    dd 0xd76d0005, 0x0202f378    ; 04c14: v_cvt_pk_bf16_f32 v5, v120, v121
    dd 0xd76d0006, 0x0202c762    ; 04c1c: v_cvt_pk_bf16_f32 v6, v98, v99
    dd 0xd76d0007, 0x0202cb64    ; 04c24: v_cvt_pk_bf16_f32 v7, v100, v101
    dd 0xd76d0008, 0x0202cf66    ; 04c2c: v_cvt_pk_bf16_f32 v8, v102, v103
    dd 0xd76d0009, 0x0202d368    ; 04c34: v_cvt_pk_bf16_f32 v9, v104, v105
    dd 0xdb7c1100, 0x0000020a    ; 04c3c: ds_store_b128 v10, v[2:5] offset:4352
    dd 0xdb7c1120, 0x0000060a    ; 04c44: ds_store_b128 v10, v[6:9] offset:4384
    dd 0xd76d0002, 0x0202b75a    ; 04c4c: v_cvt_pk_bf16_f32 v2, v90, v91
    dd 0xd76d0003, 0x0202bb5c    ; 04c54: v_cvt_pk_bf16_f32 v3, v92, v93
    dd 0xd76d0004, 0x0202bf5e    ; 04c5c: v_cvt_pk_bf16_f32 v4, v94, v95
    dd 0xd76d0005, 0x0202c360    ; 04c64: v_cvt_pk_bf16_f32 v5, v96, v97
    dd 0xd76d0006, 0x0202a752    ; 04c6c: v_cvt_pk_bf16_f32 v6, v82, v83
    dd 0xd76d0007, 0x0202ab54    ; 04c74: v_cvt_pk_bf16_f32 v7, v84, v85
    dd 0xd76d0008, 0x0202af56    ; 04c7c: v_cvt_pk_bf16_f32 v8, v86, v87
    dd 0xd76d0009, 0x0202b358    ; 04c84: v_cvt_pk_bf16_f32 v9, v88, v89
    dd 0xdb7c1140, 0x0000020a    ; 04c8c: ds_store_b128 v10, v[2:5] offset:4416
    dd 0xdb7c1160, 0x0000060a    ; 04c94: ds_store_b128 v10, v[6:9] offset:4448
    dd 0xbfc90000    ; 04c9c: s_wait_storecnt_dscnt 0x0
    dd 0xbe804ec1    ; 04ca0: s_barrier_signal -1
    dd 0xaa80322c    ; 04ca4: s_mul_u64 s[0:1], s[44:45], s[50:51]
    dd 0xca220080, 0x05052684    ; 04ca8: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v4, 4, v147
    dd 0x84808100    ; 04cb0: s_lshl_b64 s[0:1], s[0:1], 1
    dd 0x8482812e    ; 04cb4: s_lshl_b64 s[2:3], s[46:47], 1
    dd 0xa980000c    ; 04cb8: s_add_nc_u64 s[0:1], s[12:13], s[0:1]
    dd 0x320c0084    ; 04cbc: v_lshrrev_b32_e32 v6, 4, v0
    dd 0xa9800200    ; 04cc0: s_add_nc_u64 s[0:1], s[0:1], s[2:3]
    dd 0x8b6a047e    ; 04cc4: s_and_b32 vcc_lo, exec_lo, s4
    dd 0x50040800    ; 04cc8: v_add_nc_u64_e32 v[2:3], s[0:1], v[4:5]
    dd 0xbe8000c1    ; 04ccc: s_mov_b32 s0, -1
    dd 0xbf94ffff    ; 04cd0: s_barrier_wait 0xffff
    dd 0xbfa300a0    ; 04cd4: s_cbranch_vccz 160
    dd 0xbe80007e    ; 04cd8: s_mov_b32 s0, exec_lo
    dd 0x7d980c12    ; 04cdc: v_cmpx_gt_u32_e32 s18, v6
    dd 0xbfa5000e    ; 04ce0: s_cbranch_execz 14
    dd 0xd60b0005, 0x0411ff06, 0x00000110    ; 04ce4: v_mad_u32_u24 v5, v6, 0x110, v4
    dd 0xdbfc0000, 0x08000005    ; 04cf0: ds_load_b128 v[8:11], v5
    dd 0x380a0c22    ; 04cf8: v_or_b32_e32 v5, s34, v6
    dd 0xd6fa000c, 0x02002305    ; 04cfc: v_mad_nc_u64_u32 v[12:13], v5, s17, 0
    dd 0xd652000c, 0x0409030c    ; 04d04: v_lshl_add_u64 v[12:13], v[12:13], 1, v[2:3]
    dd 0xbfc60000    ; 04d0c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 04d10: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 04d1c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04d20: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380a0c88    ; 04d24: v_or_b32_e32 v5, 8, v6
    dd 0xbe80007e    ; 04d28: s_mov_b32 s0, exec_lo
    dd 0x7d980a12    ; 04d2c: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000e    ; 04d30: s_cbranch_execz 14
    dd 0xd60b0007, 0x0411ff06, 0x00000110    ; 04d34: v_mad_u32_u24 v7, v6, 0x110, v4
    dd 0x4a0a0a22    ; 04d40: v_add_nc_u32_e32 v5, s34, v5
    dd 0xdbfc0880, 0x08000007    ; 04d44: ds_load_b128 v[8:11], v7 offset:2176
    dd 0xd6fa000c, 0x02002305    ; 04d4c: v_mad_nc_u64_u32 v[12:13], v5, s17, 0
    dd 0xd652000c, 0x0409030c    ; 04d54: v_lshl_add_u64 v[12:13], v[12:13], 1, v[2:3]
    dd 0xbfc60000    ; 04d5c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 04d60: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 04d6c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04d70: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380a0c90    ; 04d74: v_or_b32_e32 v5, 16, v6
    dd 0xbe80007e    ; 04d78: s_mov_b32 s0, exec_lo
    dd 0x7d980a12    ; 04d7c: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000e    ; 04d80: s_cbranch_execz 14
    dd 0xd60b0007, 0x0411ff06, 0x00000110    ; 04d84: v_mad_u32_u24 v7, v6, 0x110, v4
    dd 0x4a0a0a22    ; 04d90: v_add_nc_u32_e32 v5, s34, v5
    dd 0xdbfc1100, 0x08000007    ; 04d94: ds_load_b128 v[8:11], v7 offset:4352
    dd 0xd6fa000c, 0x02002305    ; 04d9c: v_mad_nc_u64_u32 v[12:13], v5, s17, 0
    dd 0xd652000c, 0x0409030c    ; 04da4: v_lshl_add_u64 v[12:13], v[12:13], 1, v[2:3]
    dd 0xbfc60000    ; 04dac: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 04db0: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 04dbc: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04dc0: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380a0c98    ; 04dc4: v_or_b32_e32 v5, 24, v6
    dd 0xbe80007e    ; 04dc8: s_mov_b32 s0, exec_lo
    dd 0x7d980a12    ; 04dcc: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000e    ; 04dd0: s_cbranch_execz 14
    dd 0xd60b0007, 0x0411ff06, 0x00000110    ; 04dd4: v_mad_u32_u24 v7, v6, 0x110, v4
    dd 0x4a0a0a22    ; 04de0: v_add_nc_u32_e32 v5, s34, v5
    dd 0xdbfc1980, 0x08000007    ; 04de4: ds_load_b128 v[8:11], v7 offset:6528
    dd 0xd6fa000c, 0x02002305    ; 04dec: v_mad_nc_u64_u32 v[12:13], v5, s17, 0
    dd 0xd652000c, 0x0409030c    ; 04df4: v_lshl_add_u64 v[12:13], v[12:13], 1, v[2:3]
    dd 0xbfc60000    ; 04dfc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 04e00: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 04e0c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04e10: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380a0ca0    ; 04e14: v_or_b32_e32 v5, 32, v6
    dd 0xbe80007e    ; 04e18: s_mov_b32 s0, exec_lo
    dd 0x7d980a12    ; 04e1c: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000e    ; 04e20: s_cbranch_execz 14
    dd 0xd60b0007, 0x0411ff06, 0x00000110    ; 04e24: v_mad_u32_u24 v7, v6, 0x110, v4
    dd 0x4a0a0a22    ; 04e30: v_add_nc_u32_e32 v5, s34, v5
    dd 0xdbfc2200, 0x08000007    ; 04e34: ds_load_b128 v[8:11], v7 offset:8704
    dd 0xd6fa000c, 0x02002305    ; 04e3c: v_mad_nc_u64_u32 v[12:13], v5, s17, 0
    dd 0xd652000c, 0x0409030c    ; 04e44: v_lshl_add_u64 v[12:13], v[12:13], 1, v[2:3]
    dd 0xbfc60000    ; 04e4c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 04e50: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 04e5c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04e60: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380a0ca8    ; 04e64: v_or_b32_e32 v5, 40, v6
    dd 0xbe80007e    ; 04e68: s_mov_b32 s0, exec_lo
    dd 0x7d980a12    ; 04e6c: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000e    ; 04e70: s_cbranch_execz 14
    dd 0xd60b0007, 0x0411ff06, 0x00000110    ; 04e74: v_mad_u32_u24 v7, v6, 0x110, v4
    dd 0x4a0a0a22    ; 04e80: v_add_nc_u32_e32 v5, s34, v5
    dd 0xdbfc2a80, 0x08000007    ; 04e84: ds_load_b128 v[8:11], v7 offset:10880
    dd 0xd6fa000c, 0x02002305    ; 04e8c: v_mad_nc_u64_u32 v[12:13], v5, s17, 0
    dd 0xd652000c, 0x0409030c    ; 04e94: v_lshl_add_u64 v[12:13], v[12:13], 1, v[2:3]
    dd 0xbfc60000    ; 04e9c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 04ea0: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 04eac: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04eb0: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380a0cb0    ; 04eb4: v_or_b32_e32 v5, 48, v6
    dd 0xbe80007e    ; 04eb8: s_mov_b32 s0, exec_lo
    dd 0x7d980a12    ; 04ebc: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000e    ; 04ec0: s_cbranch_execz 14
    dd 0xd60b0007, 0x0411ff06, 0x00000110    ; 04ec4: v_mad_u32_u24 v7, v6, 0x110, v4
    dd 0x4a0a0a22    ; 04ed0: v_add_nc_u32_e32 v5, s34, v5
    dd 0xdbfc3300, 0x08000007    ; 04ed4: ds_load_b128 v[8:11], v7 offset:13056
    dd 0xd6fa000c, 0x02002305    ; 04edc: v_mad_nc_u64_u32 v[12:13], v5, s17, 0
    dd 0xd652000c, 0x0409030c    ; 04ee4: v_lshl_add_u64 v[12:13], v[12:13], 1, v[2:3]
    dd 0xbfc60000    ; 04eec: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 04ef0: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 04efc: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04f00: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380a0cb8    ; 04f04: v_or_b32_e32 v5, 56, v6
    dd 0xbe80007e    ; 04f08: s_mov_b32 s0, exec_lo
    dd 0x7d980a12    ; 04f0c: v_cmpx_gt_u32_e32 s18, v5
    dd 0xbfa5000e    ; 04f10: s_cbranch_execz 14
    dd 0xd60b0007, 0x0411ff06, 0x00000110    ; 04f14: v_mad_u32_u24 v7, v6, 0x110, v4
    dd 0x4a0a0a22    ; 04f20: v_add_nc_u32_e32 v5, s34, v5
    dd 0xdbfc3b80, 0x08000007    ; 04f24: ds_load_b128 v[8:11], v7 offset:15232
    dd 0xd6fa000c, 0x02002305    ; 04f2c: v_mad_nc_u64_u32 v[12:13], v5, s17, 0
    dd 0xd652000c, 0x0409030c    ; 04f34: v_lshl_add_u64 v[12:13], v[12:13], 1, v[2:3]
    dd 0xbfc60000    ; 04f3c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x0000000c    ; 04f40: global_store_b128 v[12:13], v[8:11], off
    dd 0xbfc50000    ; 04f4c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04f50: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbe800080    ; 04f54: s_mov_b32 s0, 0
    dd 0x8b6a007e    ; 04f58: s_and_b32 vcc_lo, exec_lo, s0
    dd 0xbfa30061    ; 04f5c: s_cbranch_vccz 97
    dd 0xcf412022, 0x00060022, 0x0554062a    ; 04f60: v_dual_add_nc_u32 v42, s34, v6 :: v_dual_bitop2_b32 v5, s34, v6 bitop3:0x54
    dd 0xd60b0022, 0x0411ff06, 0x00000110    ; 04f6c: v_mad_u32_u24 v34, v6, 0x110, v4
    dd 0xdbfc2200, 0x14000022    ; 04f78: ds_load_b128 v[20:23], v34 offset:8704
    dd 0xdbfc2a80, 0x18000022    ; 04f80: ds_load_b128 v[24:27], v34 offset:10880
    dd 0xcf410088, 0x002a0090, 0x0d002a0c    ; 04f88: v_dual_add_nc_u32 v12, 8, v42 :: v_dual_add_nc_u32 v13, 16, v42
    dd 0xd6fa001c, 0x02002305    ; 04f94: v_mad_nc_u64_u32 v[28:29], v5, s17, 0
    dd 0xdbfc0000, 0x04000022    ; 04f9c: ds_load_b128 v[4:7], v34
    dd 0xdbfc0880, 0x08000022    ; 04fa4: ds_load_b128 v[8:11], v34 offset:2176
    dd 0xcf410098, 0x002a00a0, 0x2c002a2b    ; 04fac: v_dual_add_nc_u32 v43, 24, v42 :: v_dual_add_nc_u32 v44, 32, v42
    dd 0xd6fa001e, 0x0200230c    ; 04fb8: v_mad_nc_u64_u32 v[30:31], v12, s17, 0
    dd 0xd6fa0020, 0x0200230d    ; 04fc0: v_mad_nc_u64_u32 v[32:33], v13, s17, 0
    dd 0xdbfc1100, 0x0c000022    ; 04fc8: ds_load_b128 v[12:15], v34 offset:4352
    dd 0xdbfc1980, 0x10000022    ; 04fd0: ds_load_b128 v[16:19], v34 offset:6528
    dd 0xcf4100a8, 0x002a00b0, 0x30002a2e    ; 04fd8: v_dual_add_nc_u32 v46, 40, v42 :: v_dual_add_nc_u32 v48, 48, v42
    dd 0xd6520024, 0x0409031c    ; 04fe4: v_lshl_add_u64 v[36:37], v[28:29], 1, v[2:3]
    dd 0x4a6454b8    ; 04fec: v_add_nc_u32_e32 v50, 56, v42
    dd 0xd6fa002a, 0x0200232b    ; 04ff0: v_mad_nc_u64_u32 v[42:43], v43, s17, 0
    dd 0xd6520026, 0x0409031e    ; 04ff8: v_lshl_add_u64 v[38:39], v[30:31], 1, v[2:3]
    dd 0xd6520028, 0x04090320    ; 05000: v_lshl_add_u64 v[40:41], v[32:33], 1, v[2:3]
    dd 0xdbfc3300, 0x1c000022    ; 05008: ds_load_b128 v[28:31], v34 offset:13056
    dd 0xdbfc3b80, 0x20000022    ; 05010: ds_load_b128 v[32:35], v34 offset:15232
    dd 0xd6fa002c, 0x0200232c    ; 05018: v_mad_nc_u64_u32 v[44:45], v44, s17, 0
    dd 0xd6fa002e, 0x0200232e    ; 05020: v_mad_nc_u64_u32 v[46:47], v46, s17, 0
    dd 0xd6fa0030, 0x02002330    ; 05028: v_mad_nc_u64_u32 v[48:49], v48, s17, 0
    dd 0xd6fa0032, 0x02002332    ; 05030: v_mad_nc_u64_u32 v[50:51], v50, s17, 0
    dd 0xbfc60005    ; 05038: s_wait_dscnt 0x5
    dd 0xee07407c, 0x02000000, 0x00000024    ; 0503c: global_store_b128 v[36:37], v[4:7], off
    dd 0xbfc60004    ; 05048: s_wait_dscnt 0x4
    dd 0xee07407c, 0x04000000, 0x00000026    ; 0504c: global_store_b128 v[38:39], v[8:11], off
    dd 0xbfc60003    ; 05058: s_wait_dscnt 0x3
    dd 0xee07407c, 0x06000000, 0x00000028    ; 0505c: global_store_b128 v[40:41], v[12:15], off
    dd 0xbfc50002    ; 05068: s_wait_xcnt 0x2
    dd 0xd6520004, 0x0409032a    ; 0506c: v_lshl_add_u64 v[4:5], v[42:43], 1, v[2:3]
    dd 0xd6520006, 0x0409032c    ; 05074: v_lshl_add_u64 v[6:7], v[44:45], 1, v[2:3]
    dd 0xbfc50001    ; 0507c: s_wait_xcnt 0x1
    dd 0xd6520008, 0x0409032e    ; 05080: v_lshl_add_u64 v[8:9], v[46:47], 1, v[2:3]
    dd 0xd652000a, 0x04090330    ; 05088: v_lshl_add_u64 v[10:11], v[48:49], 1, v[2:3]
    dd 0xd6520002, 0x04090332    ; 05090: v_lshl_add_u64 v[2:3], v[50:51], 1, v[2:3]
    dd 0xbfc60002    ; 05098: s_wait_dscnt 0x2
    dd 0xbf850002    ; 0509c: s_clause 0x2
    dd 0xee07407c, 0x08000000, 0x00000004    ; 050a0: global_store_b128 v[4:5], v[16:19], off
    dd 0xee07407c, 0x0a000000, 0x00000006    ; 050ac: global_store_b128 v[6:7], v[20:23], off
    dd 0xee07407c, 0x0c000000, 0x00000008    ; 050b8: global_store_b128 v[8:9], v[24:27], off
    dd 0xbfc60001    ; 050c4: s_wait_dscnt 0x1
    dd 0xee07407c, 0x0e000000, 0x0000000a    ; 050c8: global_store_b128 v[10:11], v[28:31], off
    dd 0xbfc60000    ; 050d4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x10000000, 0x00000002    ; 050d8: global_store_b128 v[2:3], v[32:35], off
    dd 0xbe800080    ; 050e4: s_mov_b32 s0, 0
    dd 0x8b007e00    ; 050e8: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 050ec: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 050f0: s_cmp_lg_u32 s0, 1
    dd 0xbfa2fe84    ; 050f4: s_cbranch_scc1 65156
    dd 0xbfa00005    ; 050f8: s_branch 5
    dd 0xbe8000c1    ; 050fc: s_mov_b32 s0, -1
    dd 0x8b007e00    ; 05100: s_and_b32 s0, s0, exec_lo
    dd 0x98008081    ; 05104: s_cselect_b32 s0, 1, 0
    dd 0xbf078100    ; 05108: s_cmp_lg_u32 s0, 1
    dd 0xbfa2fe7e    ; 0510c: s_cbranch_scc1 65150
    dd 0xbfc60000    ; 05110: s_wait_dscnt 0x0
    dd 0x160526ff, 0x00000210    ; 05114: v_mul_u32_u24_e32 v2, 0x210, v147
    dd 0xcf448085, 0x00010080, 0x93000001    ; 0511c: v_dual_lshlrev_b32 v1, 5, v1 :: v_dual_mov_b32 v147, 0
    dd 0xb8210210    ; 05128: s_mulk_i32 s33, 0x210
    dd 0x8482822e    ; 0512c: s_lshl_b64 s[2:3], s[46:47], 2
    dd 0x87802105    ; 05130: s_lshl2_add_u32 s0, s5, s33
    dd 0x8b6a047e    ; 05134: s_and_b32 vcc_lo, exec_lo, s4
    dd 0xd6550001, 0x04060400    ; 05138: v_add3_u32 v1, s0, v2, v1
    dd 0xaa80322c    ; 05140: s_mul_u64 s[0:1], s[44:45], s[50:51]
    dd 0x32040085    ; 05144: v_lshrrev_b32_e32 v2, 5, v0
    dd 0xdb7c0000, 0x00006a01    ; 05148: ds_store_b128 v1, v[106:109]
    dd 0xdb7c0010, 0x00006e01    ; 05150: ds_store_b128 v1, v[110:113] offset:16
    dd 0xdb7c0040, 0x00008a01    ; 05158: ds_store_b128 v1, v[138:141] offset:64
    dd 0xdb7c0050, 0x00008e01    ; 05160: ds_store_b128 v1, v[142:145] offset:80
    dd 0xdb7c0080, 0x00008201    ; 05168: ds_store_b128 v1, v[130:133] offset:128
    dd 0xdb7c0090, 0x00008601    ; 05170: ds_store_b128 v1, v[134:137] offset:144
    dd 0xdb7c00c0, 0x00007a01    ; 05178: ds_store_b128 v1, v[122:125] offset:192
    dd 0xdb7c00d0, 0x00007e01    ; 05180: ds_store_b128 v1, v[126:129] offset:208
    dd 0xdb7c2100, 0x00007201    ; 05188: ds_store_b128 v1, v[114:117] offset:8448
    dd 0xdb7c2110, 0x00007601    ; 05190: ds_store_b128 v1, v[118:121] offset:8464
    dd 0xdb7c2140, 0x00006201    ; 05198: ds_store_b128 v1, v[98:101] offset:8512
    dd 0xdb7c2150, 0x00006601    ; 051a0: ds_store_b128 v1, v[102:105] offset:8528
    dd 0xdb7c2180, 0x00005a01    ; 051a8: ds_store_b128 v1, v[90:93] offset:8576
    dd 0xdb7c2190, 0x00005e01    ; 051b0: ds_store_b128 v1, v[94:97] offset:8592
    dd 0xdb7c21c0, 0x00005201    ; 051b8: ds_store_b128 v1, v[82:85] offset:8640
    dd 0xdb7c21d0, 0x00005601    ; 051c0: ds_store_b128 v1, v[86:89] offset:8656
    dd 0xbfc90000    ; 051c8: s_wait_storecnt_dscnt 0x0
    dd 0xbe804ec1    ; 051cc: s_barrier_signal -1
    dd 0x84808200    ; 051d0: s_lshl_b64 s[0:1], s[0:1], 2
    dd 0xa980000c    ; 051d4: s_add_nc_u64 s[0:1], s[12:13], s[0:1]
    dd 0xa9800200    ; 051d8: s_add_nc_u64 s[0:1], s[0:1], s[2:3]
    dd 0x50012400    ; 051dc: v_add_nc_u64_e32 v[0:1], s[0:1], v[146:147]
    dd 0xbe8000c1    ; 051e0: s_mov_b32 s0, -1
    dd 0xbf94ffff    ; 051e4: s_barrier_wait 0xffff
    dd 0xbfa30140    ; 051e8: s_cbranch_vccz 320
    dd 0xbe80007e    ; 051ec: s_mov_b32 s0, exec_lo
    dd 0x7d980412    ; 051f0: v_cmpx_gt_u32_e32 s18, v2
    dd 0xbfa5000e    ; 051f4: s_cbranch_execz 14
    dd 0xd60b0003, 0x0649ff02, 0x00000210    ; 051f8: v_mad_u32_u24 v3, v2, 0x210, v146
    dd 0xdbfc0000, 0x04000003    ; 05204: ds_load_b128 v[4:7], v3
    dd 0x38060422    ; 0520c: v_or_b32_e32 v3, s34, v2
    dd 0xd6fa0008, 0x02002303    ; 05210: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 05218: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 05220: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 05224: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 05230: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05234: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060484    ; 05238: v_or_b32_e32 v3, 4, v2
    dd 0xbe80007e    ; 0523c: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 05240: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 05244: s_cbranch_execz 14
    dd 0xd60b0004, 0x0649ff02, 0x00000210    ; 05248: v_mad_u32_u24 v4, v2, 0x210, v146
    dd 0x38060622    ; 05254: v_or_b32_e32 v3, s34, v3
    dd 0xdbfc0840, 0x04000004    ; 05258: ds_load_b128 v[4:7], v4 offset:2112
    dd 0xd6fa0008, 0x02002303    ; 05260: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 05268: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 05270: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 05274: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 05280: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05284: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060488    ; 05288: v_or_b32_e32 v3, 8, v2
    dd 0xbe80007e    ; 0528c: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 05290: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 05294: s_cbranch_execz 14
    dd 0xd60b0004, 0x0649ff02, 0x00000210    ; 05298: v_mad_u32_u24 v4, v2, 0x210, v146
    dd 0x38060622    ; 052a4: v_or_b32_e32 v3, s34, v3
    dd 0xdbfc1080, 0x04000004    ; 052a8: ds_load_b128 v[4:7], v4 offset:4224
    dd 0xd6fa0008, 0x02002303    ; 052b0: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 052b8: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 052c0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 052c4: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 052d0: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 052d4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x3806048c    ; 052d8: v_or_b32_e32 v3, 12, v2
    dd 0xbe80007e    ; 052dc: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 052e0: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 052e4: s_cbranch_execz 14
    dd 0xd60b0004, 0x0649ff02, 0x00000210    ; 052e8: v_mad_u32_u24 v4, v2, 0x210, v146
    dd 0x38060622    ; 052f4: v_or_b32_e32 v3, s34, v3
    dd 0xdbfc18c0, 0x04000004    ; 052f8: ds_load_b128 v[4:7], v4 offset:6336
    dd 0xd6fa0008, 0x02002303    ; 05300: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 05308: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 05310: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 05314: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 05320: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05324: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060490    ; 05328: v_or_b32_e32 v3, 16, v2
    dd 0xbe80007e    ; 0532c: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 05330: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 05334: s_cbranch_execz 14
    dd 0xd60b0004, 0x0649ff02, 0x00000210    ; 05338: v_mad_u32_u24 v4, v2, 0x210, v146
    dd 0x38060622    ; 05344: v_or_b32_e32 v3, s34, v3
    dd 0xdbfc2100, 0x04000004    ; 05348: ds_load_b128 v[4:7], v4 offset:8448
    dd 0xd6fa0008, 0x02002303    ; 05350: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 05358: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 05360: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 05364: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 05370: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05374: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060494    ; 05378: v_or_b32_e32 v3, 20, v2
    dd 0xbe80007e    ; 0537c: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 05380: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 05384: s_cbranch_execz 14
    dd 0xd60b0004, 0x0649ff02, 0x00000210    ; 05388: v_mad_u32_u24 v4, v2, 0x210, v146
    dd 0x38060622    ; 05394: v_or_b32_e32 v3, s34, v3
    dd 0xdbfc2940, 0x04000004    ; 05398: ds_load_b128 v[4:7], v4 offset:10560
    dd 0xd6fa0008, 0x02002303    ; 053a0: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 053a8: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 053b0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 053b4: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 053c0: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 053c4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060498    ; 053c8: v_or_b32_e32 v3, 24, v2
    dd 0xbe80007e    ; 053cc: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 053d0: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 053d4: s_cbranch_execz 14
    dd 0xd60b0004, 0x0649ff02, 0x00000210    ; 053d8: v_mad_u32_u24 v4, v2, 0x210, v146
    dd 0x38060622    ; 053e4: v_or_b32_e32 v3, s34, v3
    dd 0xdbfc3180, 0x04000004    ; 053e8: ds_load_b128 v[4:7], v4 offset:12672
    dd 0xd6fa0008, 0x02002303    ; 053f0: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 053f8: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 05400: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 05404: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 05410: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05414: s_or_b32 exec_lo, exec_lo, s0
    dd 0x3806049c    ; 05418: v_or_b32_e32 v3, 28, v2
    dd 0xbe80007e    ; 0541c: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 05420: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 05424: s_cbranch_execz 14
    dd 0xd60b0004, 0x0649ff02, 0x00000210    ; 05428: v_mad_u32_u24 v4, v2, 0x210, v146
    dd 0x38060622    ; 05434: v_or_b32_e32 v3, s34, v3
    dd 0xdbfc39c0, 0x04000004    ; 05438: ds_load_b128 v[4:7], v4 offset:14784
    dd 0xd6fa0008, 0x02002303    ; 05440: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 05448: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 05450: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 05454: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 05460: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05464: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604a0    ; 05468: v_or_b32_e32 v3, 32, v2
    dd 0xbe80007e    ; 0546c: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 05470: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 05474: s_cbranch_execz 14
    dd 0xd60b0004, 0x0649ff02, 0x00000210    ; 05478: v_mad_u32_u24 v4, v2, 0x210, v146
    dd 0x38060622    ; 05484: v_or_b32_e32 v3, s34, v3
    dd 0xdbfc4200, 0x04000004    ; 05488: ds_load_b128 v[4:7], v4 offset:16896
    dd 0xd6fa0008, 0x02002303    ; 05490: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 05498: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 054a0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 054a4: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 054b0: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 054b4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604a4    ; 054b8: v_or_b32_e32 v3, 36, v2
    dd 0xbe80007e    ; 054bc: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 054c0: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 054c4: s_cbranch_execz 14
    dd 0xd60b0004, 0x0649ff02, 0x00000210    ; 054c8: v_mad_u32_u24 v4, v2, 0x210, v146
    dd 0x4a060622    ; 054d4: v_add_nc_u32_e32 v3, s34, v3
    dd 0xdbfc4a40, 0x04000004    ; 054d8: ds_load_b128 v[4:7], v4 offset:19008
    dd 0xd6fa0008, 0x02002303    ; 054e0: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 054e8: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 054f0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 054f4: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 05500: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05504: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604a8    ; 05508: v_or_b32_e32 v3, 40, v2
    dd 0xbe80007e    ; 0550c: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 05510: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 05514: s_cbranch_execz 14
    dd 0xd60b0004, 0x0649ff02, 0x00000210    ; 05518: v_mad_u32_u24 v4, v2, 0x210, v146
    dd 0x4a060622    ; 05524: v_add_nc_u32_e32 v3, s34, v3
    dd 0xdbfc5280, 0x04000004    ; 05528: ds_load_b128 v[4:7], v4 offset:21120
    dd 0xd6fa0008, 0x02002303    ; 05530: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 05538: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 05540: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 05544: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 05550: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05554: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604ac    ; 05558: v_or_b32_e32 v3, 44, v2
    dd 0xbe80007e    ; 0555c: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 05560: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 05564: s_cbranch_execz 14
    dd 0xd60b0004, 0x0649ff02, 0x00000210    ; 05568: v_mad_u32_u24 v4, v2, 0x210, v146
    dd 0x4a060622    ; 05574: v_add_nc_u32_e32 v3, s34, v3
    dd 0xdbfc5ac0, 0x04000004    ; 05578: ds_load_b128 v[4:7], v4 offset:23232
    dd 0xd6fa0008, 0x02002303    ; 05580: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 05588: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 05590: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 05594: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 055a0: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 055a4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604b0    ; 055a8: v_or_b32_e32 v3, 48, v2
    dd 0xbe80007e    ; 055ac: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 055b0: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 055b4: s_cbranch_execz 14
    dd 0xd60b0004, 0x0649ff02, 0x00000210    ; 055b8: v_mad_u32_u24 v4, v2, 0x210, v146
    dd 0x4a060622    ; 055c4: v_add_nc_u32_e32 v3, s34, v3
    dd 0xdbfc6300, 0x04000004    ; 055c8: ds_load_b128 v[4:7], v4 offset:25344
    dd 0xd6fa0008, 0x02002303    ; 055d0: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 055d8: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 055e0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 055e4: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 055f0: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 055f4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604b4    ; 055f8: v_or_b32_e32 v3, 52, v2
    dd 0xbe80007e    ; 055fc: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 05600: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 05604: s_cbranch_execz 14
    dd 0xd60b0004, 0x0649ff02, 0x00000210    ; 05608: v_mad_u32_u24 v4, v2, 0x210, v146
    dd 0x4a060622    ; 05614: v_add_nc_u32_e32 v3, s34, v3
    dd 0xdbfc6b40, 0x04000004    ; 05618: ds_load_b128 v[4:7], v4 offset:27456
    dd 0xd6fa0008, 0x02002303    ; 05620: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 05628: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 05630: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 05634: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 05640: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05644: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604b8    ; 05648: v_or_b32_e32 v3, 56, v2
    dd 0xbe80007e    ; 0564c: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 05650: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 05654: s_cbranch_execz 14
    dd 0xd60b0004, 0x0649ff02, 0x00000210    ; 05658: v_mad_u32_u24 v4, v2, 0x210, v146
    dd 0x4a060622    ; 05664: v_add_nc_u32_e32 v3, s34, v3
    dd 0xdbfc7380, 0x04000004    ; 05668: ds_load_b128 v[4:7], v4 offset:29568
    dd 0xd6fa0008, 0x02002303    ; 05670: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 05678: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 05680: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 05684: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 05690: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05694: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380604bc    ; 05698: v_or_b32_e32 v3, 60, v2
    dd 0xbe80007e    ; 0569c: s_mov_b32 s0, exec_lo
    dd 0x7d980612    ; 056a0: v_cmpx_gt_u32_e32 s18, v3
    dd 0xbfa5000e    ; 056a4: s_cbranch_execz 14
    dd 0xd60b0004, 0x0649ff02, 0x00000210    ; 056a8: v_mad_u32_u24 v4, v2, 0x210, v146
    dd 0x4a060622    ; 056b4: v_add_nc_u32_e32 v3, s34, v3
    dd 0xdbfc7bc0, 0x04000004    ; 056b8: ds_load_b128 v[4:7], v4 offset:31680
    dd 0xd6fa0008, 0x02002303    ; 056c0: v_mad_nc_u64_u32 v[8:9], v3, s17, 0
    dd 0xd6520008, 0x04010508    ; 056c8: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 056d0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 056d4: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 056e0: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 056e4: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbe800080    ; 056e8: s_mov_b32 s0, 0
    dd 0x8b6a007e    ; 056ec: s_and_b32 vcc_lo, exec_lo, s0
    dd 0xbfa3fd05    ; 056f0: s_cbranch_vccz 64773
    dd 0xd60b0028, 0x0649ff02, 0x00000210    ; 056f4: v_mad_u32_u24 v40, v2, 0x210, v146
    dd 0xcf412022, 0x00020022, 0x24540229    ; 05700: v_dual_add_nc_u32 v41, s34, v2 :: v_dual_bitop2_b32 v36, s34, v2 bitop3:0x54
    dd 0xdbfc0000, 0x02000028    ; 0570c: ds_load_b128 v[2:5], v40
    dd 0xdbfc0840, 0x06000028    ; 05714: ds_load_b128 v[6:9], v40 offset:2112
    dd 0xdbfc1080, 0x0a000028    ; 0571c: ds_load_b128 v[10:13], v40 offset:4224
    dd 0xcf410084, 0x00290088, 0x13002912    ; 05724: v_dual_add_nc_u32 v18, 4, v41 :: v_dual_add_nc_u32 v19, 8, v41
    dd 0xd6fa001a, 0x02002324    ; 05730: v_mad_nc_u64_u32 v[26:27], v36, s17, 0
    dd 0xdbfc18c0, 0x0e000028    ; 05738: ds_load_b128 v[14:17], v40 offset:6336
    dd 0xcf41008c, 0x00290090, 0x22002920    ; 05740: v_dual_add_nc_u32 v32, 12, v41 :: v_dual_add_nc_u32 v34, 16, v41
    dd 0xd6fa001c, 0x02002312    ; 0574c: v_mad_nc_u64_u32 v[28:29], v18, s17, 0
    dd 0xd6fa001e, 0x02002313    ; 05754: v_mad_nc_u64_u32 v[30:31], v19, s17, 0
    dd 0xdbfc2100, 0x12000028    ; 0575c: ds_load_b128 v[18:21], v40 offset:8448
    dd 0xdbfc2940, 0x16000028    ; 05764: ds_load_b128 v[22:25], v40 offset:10560
    dd 0xd6fa0020, 0x02002320    ; 0576c: v_mad_nc_u64_u32 v[32:33], v32, s17, 0
    dd 0xd652001a, 0x0401051a    ; 05774: v_lshl_add_u64 v[26:27], v[26:27], 2, v[0:1]
    dd 0xd6fa0022, 0x02002322    ; 0577c: v_mad_nc_u64_u32 v[34:35], v34, s17, 0
    dd 0xcf410094, 0x00290098, 0x26002925    ; 05784: v_dual_add_nc_u32 v37, 20, v41 :: v_dual_add_nc_u32 v38, 24, v41
    dd 0xd652001c, 0x0401051c    ; 05790: v_lshl_add_u64 v[28:29], v[28:29], 2, v[0:1]
    dd 0xd652001e, 0x0401051e    ; 05798: v_lshl_add_u64 v[30:31], v[30:31], 2, v[0:1]
    dd 0xcf4100ac, 0x002900b0, 0x2b00292a    ; 057a0: v_dual_add_nc_u32 v42, 44, v41 :: v_dual_add_nc_u32 v43, 48, v41
    dd 0xcf4100b4, 0x002900b8, 0x2e00292c    ; 057ac: v_dual_add_nc_u32 v44, 52, v41 :: v_dual_add_nc_u32 v46, 56, v41
    dd 0xbfc60005    ; 057b8: s_wait_dscnt 0x5
    dd 0xee07407c, 0x01000000, 0x0000001a    ; 057bc: global_store_b128 v[26:27], v[2:5], off
    dd 0xbfc60004    ; 057c8: s_wait_dscnt 0x4
    dd 0xee07407c, 0x03000000, 0x0000001c    ; 057cc: global_store_b128 v[28:29], v[6:9], off
    dd 0xbfc60003    ; 057d8: s_wait_dscnt 0x3
    dd 0xee07407c, 0x05000000, 0x0000001e    ; 057dc: global_store_b128 v[30:31], v[10:13], off
    dd 0xbfc50002    ; 057e8: s_wait_xcnt 0x2
    dd 0xdbfc3180, 0x02000028    ; 057ec: ds_load_b128 v[2:5], v40 offset:12672
    dd 0xbfc50001    ; 057f4: s_wait_xcnt 0x1
    dd 0xdbfc39c0, 0x06000028    ; 057f8: ds_load_b128 v[6:9], v40 offset:14784
    dd 0xbfc50000    ; 05800: s_wait_xcnt 0x0
    dd 0x4a3c529c    ; 05804: v_add_nc_u32_e32 v30, 28, v41
    dd 0xd6fa000a, 0x02002325    ; 05808: v_mad_nc_u64_u32 v[10:11], v37, s17, 0
    dd 0xd652000c, 0x04010520    ; 05810: v_lshl_add_u64 v[12:13], v[32:33], 2, v[0:1]
    dd 0xd6fa001c, 0x02002326    ; 05818: v_mad_nc_u64_u32 v[28:29], v38, s17, 0
    dd 0x384048a0    ; 05820: v_or_b32_e32 v32, 32, v36
    dd 0xd652001a, 0x04010522    ; 05824: v_lshl_add_u64 v[26:27], v[34:35], 2, v[0:1]
    dd 0xd6fa001e, 0x0200231e    ; 0582c: v_mad_nc_u64_u32 v[30:31], v30, s17, 0
    dd 0xbfc60004    ; 05834: s_wait_dscnt 0x4
    dd 0xee07407c, 0x07000000, 0x0000000c    ; 05838: global_store_b128 v[12:13], v[14:17], off
    dd 0xbfc60003    ; 05844: s_wait_dscnt 0x3
    dd 0xee07407c, 0x09000000, 0x0000001a    ; 05848: global_store_b128 v[26:27], v[18:21], off
    dd 0xbfc50001    ; 05854: s_wait_xcnt 0x1
    dd 0xd6fa000c, 0x02002320    ; 05858: v_mad_nc_u64_u32 v[12:13], v32, s17, 0
    dd 0xbfc50000    ; 05860: s_wait_xcnt 0x0
    dd 0xcf4100a4, 0x002900a8, 0x14002912    ; 05864: v_dual_add_nc_u32 v18, 36, v41 :: v_dual_add_nc_u32 v20, 40, v41
    dd 0xd652000a, 0x0401050a    ; 05870: v_lshl_add_u64 v[10:11], v[10:11], 2, v[0:1]
    dd 0xd652000e, 0x0401051c    ; 05878: v_lshl_add_u64 v[14:15], v[28:29], 2, v[0:1]
    dd 0xd6520010, 0x0401051e    ; 05880: v_lshl_add_u64 v[16:17], v[30:31], 2, v[0:1]
    dd 0xd6fa0012, 0x02002312    ; 05888: v_mad_nc_u64_u32 v[18:19], v18, s17, 0
    dd 0xd6fa0014, 0x02002314    ; 05890: v_mad_nc_u64_u32 v[20:21], v20, s17, 0
    dd 0xbfc60002    ; 05898: s_wait_dscnt 0x2
    dd 0xee07407c, 0x0b000000, 0x0000000a    ; 0589c: global_store_b128 v[10:11], v[22:25], off
    dd 0xbfc60001    ; 058a8: s_wait_dscnt 0x1
    dd 0xee07407c, 0x01000000, 0x0000000e    ; 058ac: global_store_b128 v[14:15], v[2:5], off
    dd 0xbfc60000    ; 058b8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000010    ; 058bc: global_store_b128 v[16:17], v[6:9], off
    dd 0xd6520022, 0x0401050c    ; 058c8: v_lshl_add_u64 v[34:35], v[12:13], 2, v[0:1]
    dd 0xbfc50001    ; 058d0: s_wait_xcnt 0x1
    dd 0xdbfc4200, 0x02000028    ; 058d4: ds_load_b128 v[2:5], v40 offset:16896
    dd 0xbfc50000    ; 058dc: s_wait_xcnt 0x0
    dd 0xdbfc4a40, 0x06000028    ; 058e0: ds_load_b128 v[6:9], v40 offset:19008
    dd 0xdbfc5280, 0x0a000028    ; 058e8: ds_load_b128 v[10:13], v40 offset:21120
    dd 0xdbfc5ac0, 0x0e000028    ; 058f0: ds_load_b128 v[14:17], v40 offset:23232
    dd 0xdbfc7380, 0x1a000028    ; 058f8: ds_load_b128 v[26:29], v40 offset:29568
    dd 0xdbfc7bc0, 0x1e000028    ; 05900: ds_load_b128 v[30:33], v40 offset:31680
    dd 0xd6520024, 0x04010512    ; 05908: v_lshl_add_u64 v[36:37], v[18:19], 2, v[0:1]
    dd 0xd6520026, 0x04010514    ; 05910: v_lshl_add_u64 v[38:39], v[20:21], 2, v[0:1]
    dd 0xdbfc6300, 0x12000028    ; 05918: ds_load_b128 v[18:21], v40 offset:25344
    dd 0xdbfc6b40, 0x16000028    ; 05920: ds_load_b128 v[22:25], v40 offset:27456
    dd 0x4a6052bc    ; 05928: v_add_nc_u32_e32 v48, 60, v41
    dd 0xd6fa0028, 0x0200232a    ; 0592c: v_mad_nc_u64_u32 v[40:41], v42, s17, 0
    dd 0xd6fa002a, 0x0200232b    ; 05934: v_mad_nc_u64_u32 v[42:43], v43, s17, 0
    dd 0xd6fa002c, 0x0200232c    ; 0593c: v_mad_nc_u64_u32 v[44:45], v44, s17, 0
    dd 0xd6fa002e, 0x0200232e    ; 05944: v_mad_nc_u64_u32 v[46:47], v46, s17, 0
    dd 0xd6fa0030, 0x02002330    ; 0594c: v_mad_nc_u64_u32 v[48:49], v48, s17, 0
    dd 0xbfc60007    ; 05954: s_wait_dscnt 0x7
    dd 0xee07407c, 0x01000000, 0x00000022    ; 05958: global_store_b128 v[34:35], v[2:5], off
    dd 0xbfc60006    ; 05964: s_wait_dscnt 0x6
    dd 0xee07407c, 0x03000000, 0x00000024    ; 05968: global_store_b128 v[36:37], v[6:9], off
    dd 0xbfc60005    ; 05974: s_wait_dscnt 0x5
    dd 0xee07407c, 0x05000000, 0x00000026    ; 05978: global_store_b128 v[38:39], v[10:13], off
    dd 0xbfc50002    ; 05984: s_wait_xcnt 0x2
    dd 0xd6520002, 0x04010528    ; 05988: v_lshl_add_u64 v[2:3], v[40:41], 2, v[0:1]
    dd 0xd6520004, 0x0401052a    ; 05990: v_lshl_add_u64 v[4:5], v[42:43], 2, v[0:1]
    dd 0xbfc50001    ; 05998: s_wait_xcnt 0x1
    dd 0xd6520006, 0x0401052c    ; 0599c: v_lshl_add_u64 v[6:7], v[44:45], 2, v[0:1]
    dd 0xd6520008, 0x0401052e    ; 059a4: v_lshl_add_u64 v[8:9], v[46:47], 2, v[0:1]
    dd 0xd6520000, 0x04010530    ; 059ac: v_lshl_add_u64 v[0:1], v[48:49], 2, v[0:1]
    dd 0xbfc60004    ; 059b4: s_wait_dscnt 0x4
    dd 0xee07407c, 0x07000000, 0x00000002    ; 059b8: global_store_b128 v[2:3], v[14:17], off
    dd 0xbfc60001    ; 059c4: s_wait_dscnt 0x1
    dd 0xee07407c, 0x09000000, 0x00000004    ; 059c8: global_store_b128 v[4:5], v[18:21], off
    dd 0xbfc60000    ; 059d4: s_wait_dscnt 0x0
    dd 0xbf850002    ; 059d8: s_clause 0x2
    dd 0xee07407c, 0x0b000000, 0x00000006    ; 059dc: global_store_b128 v[6:7], v[22:25], off
    dd 0xee07407c, 0x0d000000, 0x00000008    ; 059e8: global_store_b128 v[8:9], v[26:29], off
    dd 0xee07407c, 0x0f000000, 0x00000000    ; 059f4: global_store_b128 v[0:1], v[30:33], off
    dd 0xbfb60003    ; 05a00: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 05a04: s_endpgm
    dd 0x5024150e    ; 05a08: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 05a0c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05a10: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b0b7e07    ; 05a1c: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 05a20: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 05a24: s_cmp_lg_u32 s11, 1
    dd 0xbfa2f23e    ; 05a28: s_cbranch_scc1 62014
    dd 0x5024110e    ; 05a2c: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 05a30: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05a34: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b0b7e01    ; 05a40: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 05a44: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 05a48: s_cmp_lg_u32 s11, 1
    dd 0xbfa1f239    ; 05a4c: s_cbranch_scc0 62009
    dd 0xbfa0f23d    ; 05a50: s_branch 62013
    dd 0x5024150e    ; 05a54: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 05a58: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05a5c: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b0b7e07    ; 05a68: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 05a6c: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 05a70: s_cmp_lg_u32 s11, 1
    dd 0xbfa2f24e    ; 05a74: s_cbranch_scc1 62030
    dd 0x5024110e    ; 05a78: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 05a7c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05a80: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b0b7e01    ; 05a8c: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 05a90: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 05a94: s_cmp_lg_u32 s11, 1
    dd 0xbfa1f249    ; 05a98: s_cbranch_scc0 62025
    dd 0xbfa0f24d    ; 05a9c: s_branch 62029
    dd 0x5024150e    ; 05aa0: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 05aa4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05aa8: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b0b7e07    ; 05ab4: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 05ab8: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 05abc: s_cmp_lg_u32 s11, 1
    dd 0xbfa2f25e    ; 05ac0: s_cbranch_scc1 62046
    dd 0x5024110e    ; 05ac4: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 05ac8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05acc: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b0b7e01    ; 05ad8: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 05adc: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 05ae0: s_cmp_lg_u32 s11, 1
    dd 0xbfa1f259    ; 05ae4: s_cbranch_scc0 62041
    dd 0xbfa0f25d    ; 05ae8: s_branch 62045
    dd 0x5024150e    ; 05aec: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 05af0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05af4: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b0b7e07    ; 05b00: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 05b04: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 05b08: s_cmp_lg_u32 s11, 1
    dd 0xbfa2f26e    ; 05b0c: s_cbranch_scc1 62062
    dd 0x5024110e    ; 05b10: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 05b14: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05b18: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b0b7e01    ; 05b24: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 05b28: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 05b2c: s_cmp_lg_u32 s11, 1
    dd 0xbfa1f269    ; 05b30: s_cbranch_scc0 62057
    dd 0xbfa0f26d    ; 05b34: s_branch 62061
    dd 0x5024150e    ; 05b38: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 05b3c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05b40: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b0b7e07    ; 05b4c: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 05b50: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 05b54: s_cmp_lg_u32 s11, 1
    dd 0xbfa2f27e    ; 05b58: s_cbranch_scc1 62078
    dd 0x5024110e    ; 05b5c: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 05b60: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05b64: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b0b7e01    ; 05b70: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 05b74: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 05b78: s_cmp_lg_u32 s11, 1
    dd 0xbfa1f279    ; 05b7c: s_cbranch_scc0 62073
    dd 0xbfa0f27d    ; 05b80: s_branch 62077
    dd 0x5024150e    ; 05b84: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 05b88: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05b8c: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b0b7e07    ; 05b98: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 05b9c: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 05ba0: s_cmp_lg_u32 s11, 1
    dd 0xbfa2f28e    ; 05ba4: s_cbranch_scc1 62094
    dd 0x5024110e    ; 05ba8: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 05bac: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05bb0: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b0b7e01    ; 05bbc: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 05bc0: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 05bc4: s_cmp_lg_u32 s11, 1
    dd 0xbfa1f289    ; 05bc8: s_cbranch_scc0 62089
    dd 0xbfa0f28d    ; 05bcc: s_branch 62093
    dd 0x5024150e    ; 05bd0: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 05bd4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05bd8: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b0b7e07    ; 05be4: s_and_b32 s11, s7, exec_lo
    dd 0x980b8081    ; 05be8: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 05bec: s_cmp_lg_u32 s11, 1
    dd 0xbfa2f29e    ; 05bf0: s_cbranch_scc1 62110
    dd 0x5024110e    ; 05bf4: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 05bf8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05bfc: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b0b7e01    ; 05c08: s_and_b32 s11, s1, exec_lo
    dd 0x980b8081    ; 05c0c: s_cselect_b32 s11, 1, 0
    dd 0xbf07810b    ; 05c10: s_cmp_lg_u32 s11, 1
    dd 0xbfa1f299    ; 05c14: s_cbranch_scc0 62105
    dd 0xbfa0f29d    ; 05c18: s_branch 62109
    dd 0x5014150e    ; 05c1c: v_add_nc_u64_e32 v[10:11], v[14:15], v[10:11]
    dd 0xbfc60000    ; 05c20: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x0000000a    ; 05c24: global_store_b128 v[10:11], v[2:5], off scope:SCOPE_SYS
    dd 0x8b027e07    ; 05c30: s_and_b32 s2, s7, exec_lo
    dd 0x98028081    ; 05c34: s_cselect_b32 s2, 1, 0
    dd 0xbf078102    ; 05c38: s_cmp_lg_u32 s2, 1
    dd 0xbfa2f2ae    ; 05c3c: s_cbranch_scc1 62126
    dd 0x5010110e    ; 05c40: v_add_nc_u64_e32 v[8:9], v[14:15], v[8:9]
    dd 0xbfc60000    ; 05c44: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000008    ; 05c48: global_store_b128 v[8:9], v[2:5], off scope:SCOPE_SYS
    dd 0x8b017e01    ; 05c54: s_and_b32 s1, s1, exec_lo
    dd 0x98018081    ; 05c58: s_cselect_b32 s1, 1, 0
    dd 0xbf078101    ; 05c5c: s_cmp_lg_u32 s1, 1
    dd 0xbfa1f2a9    ; 05c60: s_cbranch_scc0 62121
    dd 0xbfa0f2ad    ; 05c64: s_branch 62125
    dd 0x5024150e    ; 05c68: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 05c6c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05c70: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b107e07    ; 05c7c: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 05c80: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 05c84: s_cmp_lg_u32 s16, 1
    dd 0xbfa2f051    ; 05c88: s_cbranch_scc1 61521
    dd 0x5024110e    ; 05c8c: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 05c90: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05c94: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b107e01    ; 05ca0: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 05ca4: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 05ca8: s_cmp_lg_u32 s16, 1
    dd 0xbfa1f04c    ; 05cac: s_cbranch_scc0 61516
    dd 0xbfa0f050    ; 05cb0: s_branch 61520
    dd 0x5024150e    ; 05cb4: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 05cb8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05cbc: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b107e07    ; 05cc8: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 05ccc: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 05cd0: s_cmp_lg_u32 s16, 1
    dd 0xbfa2f069    ; 05cd4: s_cbranch_scc1 61545
    dd 0x5024110e    ; 05cd8: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 05cdc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05ce0: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b107e01    ; 05cec: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 05cf0: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 05cf4: s_cmp_lg_u32 s16, 1
    dd 0xbfa1f064    ; 05cf8: s_cbranch_scc0 61540
    dd 0xbfa0f068    ; 05cfc: s_branch 61544
    dd 0x5024150e    ; 05d00: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 05d04: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05d08: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b107e07    ; 05d14: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 05d18: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 05d1c: s_cmp_lg_u32 s16, 1
    dd 0xbfa2f081    ; 05d20: s_cbranch_scc1 61569
    dd 0x5024110e    ; 05d24: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 05d28: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05d2c: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b107e01    ; 05d38: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 05d3c: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 05d40: s_cmp_lg_u32 s16, 1
    dd 0xbfa1f07c    ; 05d44: s_cbranch_scc0 61564
    dd 0xbfa0f080    ; 05d48: s_branch 61568
    dd 0x5024150e    ; 05d4c: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 05d50: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05d54: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b107e07    ; 05d60: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 05d64: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 05d68: s_cmp_lg_u32 s16, 1
    dd 0xbfa2f099    ; 05d6c: s_cbranch_scc1 61593
    dd 0x5024110e    ; 05d70: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 05d74: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05d78: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b107e01    ; 05d84: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 05d88: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 05d8c: s_cmp_lg_u32 s16, 1
    dd 0xbfa1f094    ; 05d90: s_cbranch_scc0 61588
    dd 0xbfa0f098    ; 05d94: s_branch 61592
    dd 0x5024150e    ; 05d98: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 05d9c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05da0: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b107e07    ; 05dac: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 05db0: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 05db4: s_cmp_lg_u32 s16, 1
    dd 0xbfa2f0b1    ; 05db8: s_cbranch_scc1 61617
    dd 0x5024110e    ; 05dbc: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 05dc0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05dc4: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b107e01    ; 05dd0: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 05dd4: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 05dd8: s_cmp_lg_u32 s16, 1
    dd 0xbfa1f0ac    ; 05ddc: s_cbranch_scc0 61612
    dd 0xbfa0f0b0    ; 05de0: s_branch 61616
    dd 0x5024150e    ; 05de4: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 05de8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05dec: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b107e07    ; 05df8: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 05dfc: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 05e00: s_cmp_lg_u32 s16, 1
    dd 0xbfa2f0c9    ; 05e04: s_cbranch_scc1 61641
    dd 0x5024110e    ; 05e08: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 05e0c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05e10: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b107e01    ; 05e1c: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 05e20: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 05e24: s_cmp_lg_u32 s16, 1
    dd 0xbfa1f0c4    ; 05e28: s_cbranch_scc0 61636
    dd 0xbfa0f0c8    ; 05e2c: s_branch 61640
    dd 0x5024150e    ; 05e30: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 05e34: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05e38: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b107e07    ; 05e44: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 05e48: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 05e4c: s_cmp_lg_u32 s16, 1
    dd 0xbfa2f0e1    ; 05e50: s_cbranch_scc1 61665
    dd 0x5024110e    ; 05e54: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 05e58: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05e5c: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b107e01    ; 05e68: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 05e6c: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 05e70: s_cmp_lg_u32 s16, 1
    dd 0xbfa1f0dc    ; 05e74: s_cbranch_scc0 61660
    dd 0xbfa0f0e0    ; 05e78: s_branch 61664
    dd 0x5024150e    ; 05e7c: v_add_nc_u64_e32 v[18:19], v[14:15], v[10:11]
    dd 0xbfc60000    ; 05e80: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05e84: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b107e07    ; 05e90: s_and_b32 s16, s7, exec_lo
    dd 0x98108081    ; 05e94: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 05e98: s_cmp_lg_u32 s16, 1
    dd 0xbfa2f0f9    ; 05e9c: s_cbranch_scc1 61689
    dd 0x5024110e    ; 05ea0: v_add_nc_u64_e32 v[18:19], v[14:15], v[8:9]
    dd 0xbfc60000    ; 05ea4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x010c0000, 0x00000012    ; 05ea8: global_store_b128 v[18:19], v[2:5], off scope:SCOPE_SYS
    dd 0x8b107e01    ; 05eb4: s_and_b32 s16, s1, exec_lo
    dd 0x98108081    ; 05eb8: s_cselect_b32 s16, 1, 0
    dd 0xbf078110    ; 05ebc: s_cmp_lg_u32 s16, 1
    dd 0xbfa1f0f4    ; 05ec0: s_cbranch_scc0 61684
    dd 0xbfa0f0f8    ; 05ec4: s_branch 61688
