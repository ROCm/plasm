; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; MXFP8 GEMM, cluster tensor loads, 128 x 128 tile, K 128, four buffers.
; LDS 144544 B, kernarg 216 B, code 41612 B.
bits 64

    db 0xa0, 0x34, 0x02, 0x00, 0x00, 0x00, 0x00, 0x00, 0xd8, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xf0, 0x0f, 0x00, 0x00
    db 0x15, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xbf850004    ; 0001c: s_clause 0x4
    dd 0xf4108100, 0xf8000000    ; 00020: s_load_b512 s[4:19], s[0:1], 0x0 nv
    dd 0xf4108d00, 0xf8000040    ; 00028: s_load_b512 s[52:67], s[0:1], 0x40 nv
    dd 0xf4108900, 0xf8000080    ; 00030: s_load_b512 s[36:51], s[0:1], 0x80 nv
    dd 0xf4103300, 0xf80000d0    ; 00038: s_load_b64 s[76:77], s[0:1], 0xd0 nv
    dd 0xf4104700, 0xf80000c0    ; 00040: s_load_b128 s[28:31], s[0:1], 0xc0 nv
    dd 0xbfc70000    ; 00048: s_wait_kmcnt 0x0
    dd 0xbf04810e    ; 0004c: s_cmp_lt_i32 s14, 1
    dd 0xbec20080    ; 00050: s_mov_b32 s66, 0
    dd 0x980080c1    ; 00054: s_cselect_b32 s0, -1, 0
    dd 0x8101c312    ; 00058: s_add_co_i32 s1, s18, -3
    dd 0xbf8704a9    ; 0005c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xbf0ac201    ; 00060: s_cmp_lt_u32 s1, -2
    dd 0x980180c1    ; 00064: s_cselect_b32 s1, -1, 0
    dd 0x8c000100    ; 00068: s_or_b32 s0, s0, s1
    dd 0xbf02813e    ; 0006c: s_cmp_gt_i32 s62, 1
    dd 0x980180c1    ; 00070: s_cselect_b32 s1, -1, 0
    dd 0x8102ff10, 0xfffffaff    ; 00074: s_add_co_i32 s2, s16, 0xfffffaff
    dd 0x8c000001    ; 0007c: s_or_b32 s0, s1, s0
    dd 0xbf0aff02, 0xfffffcff    ; 00080: s_cmp_lt_u32 s2, 0xfffffcff
    dd 0x980180c1    ; 00088: s_cselect_b32 s1, -1, 0
    dd 0x8b02ff10, 0x0000007f    ; 0008c: s_and_b32 s2, s16, 0x7f
    dd 0x8b03ff0f, 0x000000ff    ; 00094: s_and_b32 s3, s15, 0xff
    dd 0x8c000100    ; 0009c: s_or_b32 s0, s0, s1
    dd 0x8c010203    ; 000a0: s_or_b32 s1, s3, s2
    dd 0x980180c1    ; 000a4: s_cselect_b32 s1, -1, 0
    dd 0xb882199c    ; 000a8: s_getreg_b32 s2, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x8c000100    ; 000ac: s_or_b32 s0, s0, s1
    dd 0xbf068002    ; 000b0: s_cmp_eq_u32 s2, 0
    dd 0x980180c1    ; 000b4: s_cselect_b32 s1, -1, 0
    dd 0x9302ff72, 0x0004000c    ; 000b8: s_bfe_u32 s2, ttmp6, 0x4000c
    dd 0xbf8704a9    ; 000c0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xbf078702    ; 000c4: s_cmp_lg_u32 s2, 7
    dd 0x980280c1    ; 000c8: s_cselect_b32 s2, -1, 0
    dd 0x8c010102    ; 000cc: s_or_b32 s1, s2, s1
    dd 0xbf870499    ; 000d0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000001    ; 000d4: s_or_b32 s0, s1, s0
    dd 0x8b6a007e    ; 000d8: s_and_b32 vcc_lo, exec_lo, s0
    dd 0xbfa42759    ; 000dc: s_cbranch_vccnz 10073
    dd 0x8100ff0e, 0x000001ff    ; 000e0: s_add_co_i32 s0, s14, 0x1ff
    dd 0x7e820500    ; 000e8: v_readfirstlane_b32 s65, v0
    dd 0x85008900    ; 000ec: s_lshr_b32 s0, s0, 9
    dd 0x8515880f    ; 000f0: s_lshr_b32 s21, s15, 8
    dd 0xbf0a8212    ; 000f4: s_cmp_lt_u32 s18, 2
    dd 0x96001500    ; 000f8: s_mul_i32 s0, s0, s21
    dd 0xbfa2001a    ; 000fc: s_cbranch_scc1 26
    dd 0xbe816500    ; 00100: s_cvt_f32_u32 s1, s0
    dd 0x81820080    ; 00104: s_sub_co_i32 s2, 0, s0
    dd 0xbf87029a    ; 00108: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd6840001, 0x02010001    ; 0010c: v_s_rcp_f32 s1, s1
    dd 0xa201ff01, 0x4f7ffffe    ; 00114: s_mul_f32 s1, s1, 0x4f7ffffe
    dd 0xbf87059b    ; 0011c: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe816701    ; 00120: s_cvt_u32_f32 s1, s1
    dd 0x96020102    ; 00124: s_mul_i32 s2, s2, s1
    dd 0xbf870499    ; 00128: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96820201    ; 0012c: s_mul_hi_u32 s2, s1, s2
    dd 0x81010201    ; 00130: s_add_co_i32 s1, s1, s2
    dd 0xbf870499    ; 00134: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96810175    ; 00138: s_mul_hi_u32 s1, ttmp9, s1
    dd 0x96020001    ; 0013c: s_mul_i32 s2, s1, s0
    dd 0x81038101    ; 00140: s_add_co_i32 s3, s1, 1
    dd 0x81820275    ; 00144: s_sub_co_i32 s2, ttmp9, s2
    dd 0xbf870009    ; 00148: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81920002    ; 0014c: s_sub_co_i32 s18, s2, s0
    dd 0xbf090002    ; 00150: s_cmp_ge_u32 s2, s0
    dd 0x98010103    ; 00154: s_cselect_b32 s1, s3, s1
    dd 0x98020212    ; 00158: s_cselect_b32 s2, s18, s2
    dd 0x81038101    ; 0015c: s_add_co_i32 s3, s1, 1
    dd 0xbf090002    ; 00160: s_cmp_ge_u32 s2, s0
    dd 0x98420103    ; 00164: s_cselect_b32 s66, s3, s1
    dd 0xbe816515    ; 00168: s_cvt_f32_u32 s1, s21
    dd 0x81821580    ; 0016c: s_sub_co_i32 s2, 0, s21
    dd 0x96000042    ; 00170: s_mul_i32 s0, s66, s0
    dd 0xbec30080    ; 00174: s_mov_b32 s67, 0
    dd 0xd6840001, 0x02010001    ; 00178: v_s_rcp_f32 s1, s1
    dd 0x81800075    ; 00180: s_sub_co_i32 s0, ttmp9, s0
    dd 0xbe830043    ; 00184: s_mov_b32 s3, s67
    dd 0xbf870595    ; 00188: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa201ff01, 0x4f7ffffe    ; 0018c: s_mul_f32 s1, s1, 0x4f7ffffe
    dd 0xbe816701    ; 00194: s_cvt_u32_f32 s1, s1
    dd 0xbf87049b    ; 00198: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96020102    ; 0019c: s_mul_i32 s2, s2, s1
    dd 0x96820201    ; 001a0: s_mul_hi_u32 s2, s1, s2
    dd 0xbf870009    ; 001a4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81020201    ; 001a8: s_add_co_i32 s2, s1, s2
    dd 0xbf068080    ; 001ac: s_cmp_eq_u32 0, 0
    dd 0xbe810043    ; 001b0: s_mov_b32 s1, s67
    dd 0xbe804fc1    ; 001b4: s_barrier_signal_isfirst -1
    dd 0xaa820200    ; 001b8: s_mul_u64 s[2:3], s[0:1], s[2:3]
    dd 0xbf94ffff    ; 001bc: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 001c0: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 001c4: s_barrier_signal -3
    dd 0x96011503    ; 001c8: s_mul_i32 s1, s3, s21
    dd 0x85148541    ; 001cc: s_lshr_b32 s20, s65, 5
    dd 0x81810100    ; 001d0: s_sub_co_i32 s1, s0, s1
    dd 0x81028103    ; 001d4: s_add_co_i32 s2, s3, 1
    dd 0x81921501    ; 001d8: s_sub_co_i32 s18, s1, s21
    dd 0xbf091501    ; 001dc: s_cmp_ge_u32 s1, s21
    dd 0xbf94fffd    ; 001e0: s_barrier_wait 0xfffd
    dd 0x98020302    ; 001e4: s_cselect_b32 s2, s2, s3
    dd 0x98010112    ; 001e8: s_cselect_b32 s1, s18, s1
    dd 0x81038102    ; 001ec: s_add_co_i32 s3, s2, 1
    dd 0xbf091501    ; 001f0: s_cmp_ge_u32 s1, s21
    dd 0x98010203    ; 001f4: s_cselect_b32 s1, s3, s2
    dd 0x8b028372    ; 001f8: s_and_b32 s2, ttmp6, 3
    dd 0x84128901    ; 001fc: s_lshl_b32 s18, s1, 9
    dd 0x96011501    ; 00200: s_mul_i32 s1, s1, s21
    dd 0x84038572    ; 00204: s_lshl_b32 s3, ttmp6, 5
    dd 0x81800100    ; 00208: s_sub_co_i32 s0, s0, s1
    dd 0x84168702    ; 0020c: s_lshl_b32 s22, s2, 7
    dd 0x8b03ff03, 0x00000180    ; 00210: s_and_b32 s3, s3, 0x180
    dd 0x84008800    ; 00218: s_lshl_b32 s0, s0, 8
    dd 0x8b018c72    ; 0021c: s_and_b32 s1, ttmp6, 12
    dd 0x8c221612    ; 00220: s_or_b32 s34, s18, s22
    dd 0x84020291    ; 00224: s_lshl_b32 s2, 17, s2
    dd 0x81120300    ; 00228: s_add_co_i32 s18, s0, s3
    dd 0x8403018f    ; 0022c: s_lshl_b32 s3, 15, s1
    dd 0xbf06803f    ; 00230: s_cmp_eq_u32 s63, 0
    dd 0x98193f10    ; 00234: s_cselect_b32 s25, s16, s63
    dd 0x8a81220e    ; 00238: s_max_u32 s1, s14, s34
    dd 0x85008510    ; 0023c: s_lshr_b32 s0, s16, 5
    dd 0x81a12201    ; 00240: s_sub_co_i32 s33, s1, s34
    dd 0xbf068014    ; 00244: s_cmp_eq_u32 s20, 0
    dd 0x985180c1    ; 00248: s_cselect_b32 s81, -1, 0
    dd 0xbf08220e    ; 0024c: s_cmp_gt_u32 s14, s34
    dd 0x985080c1    ; 00250: s_cselect_b32 s80, -1, 0
    dd 0xbf870499    ; 00254: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b015051    ; 00258: s_and_b32 s1, s81, s80
    dd 0x8b017e01    ; 0025c: s_and_b32 s1, s1, exec_lo
    dd 0xbfa1001f    ; 00260: s_cbranch_scc0 31
    dd 0xbea30080    ; 00264: s_mov_b32 s35, 0
    dd 0x850a8519    ; 00268: s_lshr_b32 s10, s25, 5
    dd 0xbe8b0023    ; 0026c: s_mov_b32 s11, s35
    dd 0xaa964236    ; 00270: s_mul_u64 s[22:23], s[54:55], s[66:67]
    dd 0xaa9a220a    ; 00274: s_mul_u64 s[26:27], s[10:11], s[34:35]
    dd 0x84459000    ; 00278: s_lshl_b32 s69, s0, 16
    dd 0xa980061a    ; 0027c: s_add_nc_u64 s[0:1], s[26:27], s[6:7]
    dd 0xbed500ff, 0x00022000    ; 00280: s_mov_b32 s85, 0x22000
    dd 0xa9d61600    ; 00288: s_add_nc_u64 s[86:87], s[0:1], s[22:23]
    dd 0xbed40081    ; 0028c: s_mov_b32 s84, 1
    dd 0x8b00ff57, 0x01ffffff    ; 00290: s_and_b32 s0, s87, 0x1ffffff
    dd 0x8c44ff02, 0x00200000    ; 00298: s_or_b32 s68, s2, 0x200000
    dd 0x84469021    ; 002a0: s_lshl_b32 s70, s33, 16
    dd 0xbeca00ff, 0x00010000    ; 002a4: s_mov_b32 s74, 0x10000
    dd 0xb0480080    ; 002ac: s_movk_i32 s72, 0x80
    dd 0x8c57ff00, 0x80000000    ; 002b0: s_or_b32 s87, s0, 0x80000000
    dd 0xbec700ff, 0x00280000    ; 002b8: s_mov_b32 s71, 0x280000
    dd 0xbec9000a    ; 002c0: s_mov_b32 s73, s10
    dd 0xbecb0023    ; 002c4: s_mov_b32 s75, s35
    dd 0xbf870009    ; 002c8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c000000, 0x7c7c4454    ; 002cc: tensor_load_to_lds s[84:87], s[68:75]
    dd 0x7e000000    ; 002d8: v_nop
    dd 0xbfa00020    ; 002dc: s_branch 32
    dd 0xbf078214    ; 002e0: s_cmp_lg_u32 s20, 2
    dd 0xbfa2001e    ; 002e4: s_cbranch_scc1 30
    dd 0xbecb0080    ; 002e8: s_mov_b32 s75, 0
    dd 0x854a8512    ; 002ec: s_lshr_b32 s74, s18, 5
    dd 0xbe81004b    ; 002f0: s_mov_b32 s1, s75
    dd 0xaa86423a    ; 002f4: s_mul_u64 s[6:7], s[58:59], s[66:67]
    dd 0xaa964a00    ; 002f8: s_mul_u64 s[22:23], s[0:1], s[74:75]
    dd 0xbed500ff, 0x00023400    ; 002fc: s_mov_b32 s85, 0x23400
    dd 0xa98a0a16    ; 00304: s_add_nc_u64 s[10:11], s[22:23], s[10:11]
    dd 0xbed40081    ; 00308: s_mov_b32 s84, 1
    dd 0xa9d6060a    ; 0030c: s_add_nc_u64 s[86:87], s[10:11], s[6:7]
    dd 0x8c44ff03, 0x00200000    ; 00310: s_or_b32 s68, s3, 0x200000
    dd 0x8b01ff57, 0x01ffffff    ; 00318: s_and_b32 s1, s87, 0x1ffffff
    dd 0x84459000    ; 00320: s_lshl_b32 s69, s0, 16
    dd 0xbec80084    ; 00324: s_mov_b32 s72, 4
    dd 0xbec700ff, 0x00280000    ; 00328: s_mov_b32 s71, 0x280000
    dd 0xbeca00ff, 0x00010000    ; 00330: s_mov_b32 s74, 0x10000
    dd 0x8c57ff01, 0x80000000    ; 00338: s_or_b32 s87, s1, 0x80000000
    dd 0xbec600ff, 0x00040000    ; 00340: s_mov_b32 s70, 0x40000
    dd 0xbec90000    ; 00348: s_mov_b32 s73, s0
    dd 0xbf870009    ; 0034c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c400000, 0x7c7c4454    ; 00350: tensor_load_to_lds s[84:87], s[68:75] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 0035c: v_nop
    dd 0x8b448114    ; 00360: s_and_b32 s68, s20, 1
    dd 0xbe870080    ; 00364: s_mov_b32 s7, 0
    dd 0x84238644    ; 00368: s_lshl_b32 s35, s68, 6
    dd 0xbe800019    ; 0036c: s_mov_b32 s0, s25
    dd 0x8c062322    ; 00370: s_or_b32 s6, s34, s35
    dd 0xbe810007    ; 00374: s_mov_b32 s1, s7
    dd 0x84148244    ; 00378: s_lshl_b32 s20, s68, 2
    dd 0xaa800600    ; 0037c: s_mul_u64 s[0:1], s[0:1], s[6:7]
    dd 0x85068412    ; 00380: s_lshr_b32 s6, s18, 4
    dd 0x841a8410    ; 00384: s_lshl_b32 s26, s16, 4
    dd 0x8c061406    ; 00388: s_or_b32 s6, s6, s20
    dd 0xbe9b0007    ; 0038c: s_mov_b32 s27, s7
    dd 0xaa8a4234    ; 00390: s_mul_u64 s[10:11], s[52:53], s[66:67]
    dd 0xa9800400    ; 00394: s_add_nc_u64 s[0:1], s[0:1], s[4:5]
    dd 0xaa94061a    ; 00398: s_mul_u64 s[20:21], s[26:27], s[6:7]
    dd 0xa9be0a00    ; 0039c: s_add_nc_u64 s[62:63], s[0:1], s[10:11]
    dd 0xaa804238    ; 003a0: s_mul_u64 s[0:1], s[56:57], s[66:67]
    dd 0xa9880814    ; 003a4: s_add_nc_u64 s[8:9], s[20:21], s[8:9]
    dd 0xbf0ac041    ; 003a8: s_cmp_lt_u32 s65, 64
    dd 0xa9ce0008    ; 003ac: s_add_nc_u64 s[78:79], s[8:9], s[0:1]
    dd 0x985280c1    ; 003b0: s_cselect_b32 s82, -1, 0
    dd 0x84358d44    ; 003b4: s_lshl_b32 s53, s68, 13
    dd 0x8c00ff03, 0x00200000    ; 003b8: s_or_b32 s0, s3, 0x200000
    dd 0xbf082321    ; 003c0: s_cmp_gt_u32 s33, s35
    dd 0xb8442400    ; 003c4: s_mulk_i32 s68, 0x2400
    dd 0x985380c1    ; 003c8: s_cselect_b32 s83, -1, 0
    dd 0x81812321    ; 003cc: s_sub_co_i32 s1, s33, s35
    dd 0xbe8600ff, 0x00010000    ; 003d0: s_mov_b32 s6, 0x10000
    dd 0x84169001    ; 003d8: s_lshl_b32 s22, s1, 16
    dd 0xbe810490    ; 003dc: s_brev_b32 s1, 16
    dd 0xbe9500ff, 0x00800000    ; 003e0: s_mov_b32 s21, 0x800000
    dd 0x8c09ff44, 0x00010000    ; 003e8: s_or_b32 s9, s68, 0x10000
    dd 0x8c14ff02, 0x07300000    ; 003f0: s_or_b32 s20, s2, 0x7300000
    dd 0xbeb40081    ; 003f8: s_mov_b32 s52, 1
    dd 0xbe840084    ; 003fc: s_mov_b32 s4, 4
    dd 0xbe9800c0    ; 00400: s_mov_b32 s24, 64
    dd 0xbf08bf41    ; 00404: s_cmp_gt_u32 s65, 63
    dd 0xbe8200ff, 0x00040000    ; 00408: s_mov_b32 s2, 0x40000
    dd 0xbe830001    ; 00410: s_mov_b32 s3, s1
    dd 0xbe85001a    ; 00414: s_mov_b32 s5, s26
    dd 0xbe970015    ; 00418: s_mov_b32 s23, s21
    dd 0xbe9a0006    ; 0041c: s_mov_b32 s26, s6
    dd 0xbfa20033    ; 00420: s_cbranch_scc1 51
    dd 0x8b087e53    ; 00424: s_and_b32 s8, s83, exec_lo
    dd 0xbfa1000b    ; 00428: s_cbranch_scc0 11
    dd 0x8b0aff3f, 0x01ffffff    ; 0042c: s_and_b32 s10, s63, 0x1ffffff
    dd 0xbe880081    ; 00434: s_mov_b32 s8, 1
    dd 0x8c0bff0a, 0x80000000    ; 00438: s_or_b32 s11, s10, 0x80000000
    dd 0xbe8a003e    ; 00440: s_mov_b32 s10, s62
    dd 0xbfcb000a    ; 00444: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1408    ; 00448: tensor_load_to_lds s[8:11], s[20:27]
    dd 0x7e000000    ; 00454: v_nop
    dd 0x8b6a527e    ; 00458: s_and_b32 vcc_lo, exec_lo, s82
    dd 0xbfa30031    ; 0045c: s_cbranch_vccz 49
    dd 0xbeb80081    ; 00460: s_mov_b32 s56, 1
    dd 0x8b087e53    ; 00464: s_and_b32 s8, s83, exec_lo
    dd 0xbfa1000e    ; 00468: s_cbranch_scc0 14
    dd 0xa9baff3e, 0x00000080    ; 0046c: s_add_nc_u64 s[58:59], s[62:63], 0x80
    dd 0x8139ff44, 0x00014800    ; 00474: s_add_co_i32 s57, s68, 0x14800
    dd 0x8b08ff3b, 0x01ffffff    ; 0047c: s_and_b32 s8, s59, 0x1ffffff
    dd 0xbf870009    ; 00484: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c3bff08, 0x80000000    ; 00488: s_or_b32 s59, s8, 0x80000000
    dd 0xbfcb000a    ; 00490: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1438    ; 00494: tensor_load_to_lds s[56:59], s[20:27]
    dd 0x7e000000    ; 004a0: v_nop
    dd 0x8b6a527e    ; 004a4: s_and_b32 vcc_lo, exec_lo, s82
    dd 0xbfa3002f    ; 004a8: s_cbranch_vccz 47
    dd 0x8b087e53    ; 004ac: s_and_b32 s8, s83, exec_lo
    dd 0xbfa1003c    ; 004b0: s_cbranch_scc0 60
    dd 0xa9baff3e, 0x00000100    ; 004b4: s_add_nc_u64 s[58:59], s[62:63], 0x100
    dd 0x8139ff44, 0x00019000    ; 004bc: s_add_co_i32 s57, s68, 0x19000
    dd 0x8b08ff3b, 0x01ffffff    ; 004c4: s_and_b32 s8, s59, 0x1ffffff
    dd 0xbf870009    ; 004cc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c3bff08, 0x80000000    ; 004d0: s_or_b32 s59, s8, 0x80000000
    dd 0xbfcb000a    ; 004d8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1438    ; 004dc: tensor_load_to_lds s[56:59], s[20:27]
    dd 0x7e000000    ; 004e8: v_nop
    dd 0xbfa0002d    ; 004ec: s_branch 45
    dd 0x8b08ff4f, 0x01ffffff    ; 004f0: s_and_b32 s8, s79, 0x1ffffff
    dd 0xbeb6004e    ; 004f8: s_mov_b32 s54, s78
    dd 0x8c37ff08, 0x80000000    ; 004fc: s_or_b32 s55, s8, 0x80000000
    dd 0x7e000000    ; 00504: v_nop
    dd 0xbfcb000a    ; 00508: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c0034    ; 0050c: tensor_load_to_lds s[52:55], s[0:7] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 00518: v_nop
    dd 0x8b6a527e    ; 0051c: s_and_b32 vcc_lo, exec_lo, s82
    dd 0xbfa4ffcf    ; 00520: s_cbranch_vccnz 65487
    dd 0xa9baff4e, 0x00000800    ; 00524: s_add_nc_u64 s[58:59], s[78:79], 0x800
    dd 0x8c39ff35, 0x00004000    ; 0052c: s_or_b32 s57, s53, 0x4000
    dd 0x8b08ff3b, 0x01ffffff    ; 00534: s_and_b32 s8, s59, 0x1ffffff
    dd 0xbeb80081    ; 0053c: s_mov_b32 s56, 1
    dd 0x8c3bff08, 0x80000000    ; 00540: s_or_b32 s59, s8, 0x80000000
    dd 0x7e000000    ; 00548: v_nop
    dd 0xbfcb000a    ; 0054c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c0038    ; 00550: tensor_load_to_lds s[56:59], s[0:7] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 0055c: v_nop
    dd 0x8b6a527e    ; 00560: s_and_b32 vcc_lo, exec_lo, s82
    dd 0xbfa4ffd1    ; 00564: s_cbranch_vccnz 65489
    dd 0xa9baff4e, 0x00001000    ; 00568: s_add_nc_u64 s[58:59], s[78:79], 0x1000
    dd 0x8c39ff35, 0x00008000    ; 00570: s_or_b32 s57, s53, 0x8000
    dd 0x8b08ff3b, 0x01ffffff    ; 00578: s_and_b32 s8, s59, 0x1ffffff
    dd 0xbf870009    ; 00580: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c3bff08, 0x80000000    ; 00584: s_or_b32 s59, s8, 0x80000000
    dd 0x7e000000    ; 0058c: v_nop
    dd 0xbfcb000a    ; 00590: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c0038    ; 00594: tensor_load_to_lds s[56:59], s[0:7] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 005a0: v_nop
    dd 0xcf212080, 0x0000009f, 0xea4000da    ; 005a4: v_dual_mov_b32 v218, 0 :: v_dual_bitop2_b32 v234, 31, v0 bitop3:0x40
    dd 0x37d0008f    ; 005b0: v_and_b32_e32 v232, 15, v0
    dd 0xcf212080, 0x00000090, 0xe94000dc    ; 005b4: v_dual_mov_b32 v220, 0 :: v_dual_bitop2_b32 v233, 16, v0 bitop3:0x40
    dd 0xbf870193    ; 005c0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca220080, 0xdbe3d484    ; 005c4: v_dual_mov_b32 v219, 0 :: v_dual_lshlrev_b32 v226, 4, v234
    dd 0x39c7d023    ; 005cc: v_or_b32_e32 v227, s35, v232
    dd 0x85088641    ; 005d0: s_lshr_b32 s8, s65, 6
    dd 0xa9baff4e, 0x00001800    ; 005d4: s_add_nc_u64 s[58:59], s[78:79], 0x1800
    dd 0xa9c6ff3e, 0x00000180    ; 005dc: s_add_nc_u64 s[70:71], s[62:63], 0x180
    dd 0xd65600ec, 0x07891a08    ; 005e4: v_lshl_or_b32 v236, s8, 13, v226
    dd 0xd60b0001, 0x07a5ffe3, 0x00000090    ; 005ec: v_mad_u32_u24 v1, v227, 0x90, v233
    dd 0x1605c6a8    ; 005f8: v_mul_u32_u24_e32 v2, 40, v227
    dd 0xca100080, 0xdfe00080    ; 005fc: v_dual_mov_b32 v223, 0 :: v_dual_mov_b32 v224, 0
    dd 0xbe8a00ff, 0x00010000    ; 00604: s_mov_b32 s10, 0x10000
    dd 0xbf870483    ; 0060c: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf212080, 0x0000000a, 0xeb5401dd    ; 00610: v_dual_mov_b32 v221, 0 :: v_dual_bitop2_b32 v235, s10, v1 bitop3:0x54
    dd 0xbf870003    ; 0061c: s_delay_alu instid0(VALU_DEP_3)
    dd 0x39da04ff, 0x00022000    ; 00620: v_or_b32_e32 v237, 0x22000, v2
    dd 0xca100080, 0xdee00080    ; 00628: v_dual_mov_b32 v222, 0 :: v_dual_mov_b32 v225, 0
    dd 0xca100080, 0xd2d20080    ; 00630: v_dual_mov_b32 v210, 0 :: v_dual_mov_b32 v211, 0
    dd 0xca100080, 0xd4d40080    ; 00638: v_dual_mov_b32 v212, 0 :: v_dual_mov_b32 v213, 0
    dd 0xca100080, 0xd6d60080    ; 00640: v_dual_mov_b32 v214, 0 :: v_dual_mov_b32 v215, 0
    dd 0xca100080, 0xd8d80080    ; 00648: v_dual_mov_b32 v216, 0 :: v_dual_mov_b32 v217, 0
    dd 0xca100080, 0xcaca0080    ; 00650: v_dual_mov_b32 v202, 0 :: v_dual_mov_b32 v203, 0
    dd 0xca100080, 0xcccc0080    ; 00658: v_dual_mov_b32 v204, 0 :: v_dual_mov_b32 v205, 0
    dd 0xca100080, 0xcece0080    ; 00660: v_dual_mov_b32 v206, 0 :: v_dual_mov_b32 v207, 0
    dd 0xca100080, 0xd0d00080    ; 00668: v_dual_mov_b32 v208, 0 :: v_dual_mov_b32 v209, 0
    dd 0xca100080, 0xc2c20080    ; 00670: v_dual_mov_b32 v194, 0 :: v_dual_mov_b32 v195, 0
    dd 0xca100080, 0xc4c40080    ; 00678: v_dual_mov_b32 v196, 0 :: v_dual_mov_b32 v197, 0
    dd 0xca100080, 0xc6c60080    ; 00680: v_dual_mov_b32 v198, 0 :: v_dual_mov_b32 v199, 0
    dd 0xca100080, 0xc8c80080    ; 00688: v_dual_mov_b32 v200, 0 :: v_dual_mov_b32 v201, 0
    dd 0xca100080, 0xbaba0080    ; 00690: v_dual_mov_b32 v186, 0 :: v_dual_mov_b32 v187, 0
    dd 0xca100080, 0xbcbc0080    ; 00698: v_dual_mov_b32 v188, 0 :: v_dual_mov_b32 v189, 0
    dd 0xca100080, 0xbebe0080    ; 006a0: v_dual_mov_b32 v190, 0 :: v_dual_mov_b32 v191, 0
    dd 0xca100080, 0xc0c00080    ; 006a8: v_dual_mov_b32 v192, 0 :: v_dual_mov_b32 v193, 0
    dd 0xca100080, 0xb2b20080    ; 006b0: v_dual_mov_b32 v178, 0 :: v_dual_mov_b32 v179, 0
    dd 0xca100080, 0xb4b40080    ; 006b8: v_dual_mov_b32 v180, 0 :: v_dual_mov_b32 v181, 0
    dd 0xca100080, 0xb6b60080    ; 006c0: v_dual_mov_b32 v182, 0 :: v_dual_mov_b32 v183, 0
    dd 0xca100080, 0xb8b80080    ; 006c8: v_dual_mov_b32 v184, 0 :: v_dual_mov_b32 v185, 0
    dd 0xca100080, 0xaaaa0080    ; 006d0: v_dual_mov_b32 v170, 0 :: v_dual_mov_b32 v171, 0
    dd 0xca100080, 0xacac0080    ; 006d8: v_dual_mov_b32 v172, 0 :: v_dual_mov_b32 v173, 0
    dd 0xca100080, 0xaeae0080    ; 006e0: v_dual_mov_b32 v174, 0 :: v_dual_mov_b32 v175, 0
    dd 0xca100080, 0xb0b00080    ; 006e8: v_dual_mov_b32 v176, 0 :: v_dual_mov_b32 v177, 0
    dd 0xca100080, 0xa2a20080    ; 006f0: v_dual_mov_b32 v162, 0 :: v_dual_mov_b32 v163, 0
    dd 0xca100080, 0xa4a40080    ; 006f8: v_dual_mov_b32 v164, 0 :: v_dual_mov_b32 v165, 0
    dd 0xca100080, 0xa6a60080    ; 00700: v_dual_mov_b32 v166, 0 :: v_dual_mov_b32 v167, 0
    dd 0xca100080, 0xa8a80080    ; 00708: v_dual_mov_b32 v168, 0 :: v_dual_mov_b32 v169, 0
    dd 0xca100080, 0x9a9a0080    ; 00710: v_dual_mov_b32 v154, 0 :: v_dual_mov_b32 v155, 0
    dd 0xca100080, 0x9c9c0080    ; 00718: v_dual_mov_b32 v156, 0 :: v_dual_mov_b32 v157, 0
    dd 0xca100080, 0x9e9e0080    ; 00720: v_dual_mov_b32 v158, 0 :: v_dual_mov_b32 v159, 0
    dd 0xca100080, 0xa0a00080    ; 00728: v_dual_mov_b32 v160, 0 :: v_dual_mov_b32 v161, 0
    dd 0xca100080, 0x92920080    ; 00730: v_dual_mov_b32 v146, 0 :: v_dual_mov_b32 v147, 0
    dd 0xca100080, 0x94940080    ; 00738: v_dual_mov_b32 v148, 0 :: v_dual_mov_b32 v149, 0
    dd 0xca100080, 0x96960080    ; 00740: v_dual_mov_b32 v150, 0 :: v_dual_mov_b32 v151, 0
    dd 0xca100080, 0x98980080    ; 00748: v_dual_mov_b32 v152, 0 :: v_dual_mov_b32 v153, 0
    dd 0xca100080, 0x8a8a0080    ; 00750: v_dual_mov_b32 v138, 0 :: v_dual_mov_b32 v139, 0
    dd 0xca100080, 0x8c8c0080    ; 00758: v_dual_mov_b32 v140, 0 :: v_dual_mov_b32 v141, 0
    dd 0xca100080, 0x8e8e0080    ; 00760: v_dual_mov_b32 v142, 0 :: v_dual_mov_b32 v143, 0
    dd 0xca100080, 0x90900080    ; 00768: v_dual_mov_b32 v144, 0 :: v_dual_mov_b32 v145, 0
    dd 0xca100080, 0x82820080    ; 00770: v_dual_mov_b32 v130, 0 :: v_dual_mov_b32 v131, 0
    dd 0xca100080, 0x84840080    ; 00778: v_dual_mov_b32 v132, 0 :: v_dual_mov_b32 v133, 0
    dd 0xca100080, 0x86860080    ; 00780: v_dual_mov_b32 v134, 0 :: v_dual_mov_b32 v135, 0
    dd 0xca100080, 0x88880080    ; 00788: v_dual_mov_b32 v136, 0 :: v_dual_mov_b32 v137, 0
    dd 0xca100080, 0x7a7a0080    ; 00790: v_dual_mov_b32 v122, 0 :: v_dual_mov_b32 v123, 0
    dd 0xca100080, 0x7c7c0080    ; 00798: v_dual_mov_b32 v124, 0 :: v_dual_mov_b32 v125, 0
    dd 0xca100080, 0x7e7e0080    ; 007a0: v_dual_mov_b32 v126, 0 :: v_dual_mov_b32 v127, 0
    dd 0xca100080, 0x80800080    ; 007a8: v_dual_mov_b32 v128, 0 :: v_dual_mov_b32 v129, 0
    dd 0xca100080, 0x72720080    ; 007b0: v_dual_mov_b32 v114, 0 :: v_dual_mov_b32 v115, 0
    dd 0xca100080, 0x74740080    ; 007b8: v_dual_mov_b32 v116, 0 :: v_dual_mov_b32 v117, 0
    dd 0xca100080, 0x76760080    ; 007c0: v_dual_mov_b32 v118, 0 :: v_dual_mov_b32 v119, 0
    dd 0xca100080, 0x78780080    ; 007c8: v_dual_mov_b32 v120, 0 :: v_dual_mov_b32 v121, 0
    dd 0xca100080, 0x6a6a0080    ; 007d0: v_dual_mov_b32 v106, 0 :: v_dual_mov_b32 v107, 0
    dd 0xca100080, 0x6c6c0080    ; 007d8: v_dual_mov_b32 v108, 0 :: v_dual_mov_b32 v109, 0
    dd 0xca100080, 0x6e6e0080    ; 007e0: v_dual_mov_b32 v110, 0 :: v_dual_mov_b32 v111, 0
    dd 0xca100080, 0x70700080    ; 007e8: v_dual_mov_b32 v112, 0 :: v_dual_mov_b32 v113, 0
    dd 0xca100080, 0x62620080    ; 007f0: v_dual_mov_b32 v98, 0 :: v_dual_mov_b32 v99, 0
    dd 0xca100080, 0x64640080    ; 007f8: v_dual_mov_b32 v100, 0 :: v_dual_mov_b32 v101, 0
    dd 0xca100080, 0x66660080    ; 00800: v_dual_mov_b32 v102, 0 :: v_dual_mov_b32 v103, 0
    dd 0xca100080, 0x68680080    ; 00808: v_dual_mov_b32 v104, 0 :: v_dual_mov_b32 v105, 0
    dd 0x85108710    ; 00810: s_lshr_b32 s16, s16, 7
    dd 0xbfcb0002    ; 00814: s_wait_tensorcnt 0x2
    dd 0x8b0aff3b, 0x01ffffff    ; 00818: s_and_b32 s10, s59, 0x1ffffff
    dd 0x8b0bff47, 0x01ffffff    ; 00820: s_and_b32 s11, s71, 0x1ffffff
    dd 0x9636ff08, 0x00000050    ; 00828: s_mul_i32 s54, s8, 0x50
    dd 0x8c3bff0a, 0x80000000    ; 00830: s_or_b32 s59, s10, 0x80000000
    dd 0x8c47ff0b, 0x80000000    ; 00838: s_or_b32 s71, s11, 0x80000000
    dd 0x8134c110    ; 00840: s_add_co_i32 s52, s16, -1
    dd 0xbec80081    ; 00844: s_mov_b32 s72, 1
    dd 0xbec40081    ; 00848: s_mov_b32 s68, 1
    dd 0x8c36ff36, 0x00023400    ; 0084c: s_or_b32 s54, s54, 0x23400
    dd 0xbeb70083    ; 00854: s_mov_b32 s55, 3
    dd 0xbe8b0080    ; 00858: s_mov_b32 s11, 0
    dd 0xbed40080    ; 0085c: s_mov_b32 s84, 0
    dd 0xbed50080    ; 00860: s_mov_b32 s85, 0
    dd 0xbe804ec1    ; 00864: s_barrier_signal -1
    dd 0xbfa0001a    ; 00868: s_branch 26
    dd 0xbfcb0002    ; 0086c: s_wait_tensorcnt 0x2
    dd 0xbe804ec1    ; 00870: s_barrier_signal -1
    dd 0xbfc60000    ; 00874: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0203c901, 0xcc3300c2, 0x070a0542    ; 00878: v_wmma_scale_f32_16x16x128_f8f6f4 v[194:201], v[66:81], v[2:17], v[194:201], v1, v228
    dd 0x810a8155    ; 00888: s_add_co_i32 s10, s85, 1
    dd 0xbeb70055    ; 0088c: s_mov_b32 s55, s85
    dd 0xbf07840a    ; 00890: s_cmp_lg_u32 s10, 4
    dd 0x980a800a    ; 00894: s_cselect_b32 s10, s10, 0
    dd 0xbf061054    ; 00898: s_cmp_eq_u32 s84, s16
    dd 0xbed5000a    ; 0089c: s_mov_b32 s85, s10
    dd 0xcc350000, 0x0203cb01, 0xcc3300a2, 0x068a2542    ; 008a0: v_wmma_scale_f32_16x16x128_f8f6f4 v[162:169], v[66:81], v[18:33], v[162:169], v1, v229
    dd 0xcc350000, 0x0203cd01, 0xcc330082, 0x060a6542    ; 008b0: v_wmma_scale_f32_16x16x128_f8f6f4 v[130:137], v[66:81], v[50:65], v[130:137], v1, v230
    dd 0xcc350000, 0x0203cf01, 0xcc330062, 0x058a4542    ; 008c0: v_wmma_scale_f32_16x16x128_f8f6f4 v[98:105], v[66:81], v[34:49], v[98:105], v1, v231
    dd 0xbfa200e8    ; 008d0: s_cbranch_scc1 232
    dd 0x810a8354    ; 008d4: s_add_co_i32 s10, s84, 3
    dd 0xbf068054    ; 008d8: s_cmp_eq_u32 s84, 0
    dd 0xbf94ffff    ; 008dc: s_barrier_wait 0xffff
    dd 0x984980c1    ; 008e0: s_cselect_b32 s73, -1, 0
    dd 0xbf078054    ; 008e4: s_cmp_lg_u32 s84, 0
    dd 0xbfa10004    ; 008e8: s_cbranch_scc0 4
    dd 0x8b397e51    ; 008ec: s_and_b32 s57, s81, exec_lo
    dd 0xbfa1001a    ; 008f0: s_cbranch_scc0 26
    dd 0xbe804ec3    ; 008f4: s_barrier_signal -3
    dd 0xbfa00018    ; 008f8: s_branch 24
    dd 0xbf09100a    ; 008fc: s_cmp_ge_u32 s10, s16
    dd 0xbfa20016    ; 00900: s_cbranch_scc1 22
    dd 0x8b39527e    ; 00904: s_and_b32 s57, exec_lo, s82
    dd 0xbfa1000c    ; 00908: s_cbranch_scc0 12
    dd 0x8b397e53    ; 0090c: s_and_b32 s57, s83, exec_lo
    dd 0xbfa10012    ; 00910: s_cbranch_scc0 18
    dd 0x9639ff37, 0x00004800    ; 00914: s_mul_i32 s57, s55, 0x4800
    dd 0xbf870009    ; 0091c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81450939    ; 00920: s_add_co_i32 s69, s57, s9
    dd 0xbfcb000a    ; 00924: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1444    ; 00928: tensor_load_to_lds s[68:71], s[20:27]
    dd 0x7e000000    ; 00934: v_nop
    dd 0xbfa00008    ; 00938: s_branch 8
    dd 0x84398e37    ; 0093c: s_lshl_b32 s57, s55, 14
    dd 0xbf870009    ; 00940: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c393539    ; 00944: s_or_b32 s57, s57, s53
    dd 0xbfcb000a    ; 00948: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c0038    ; 0094c: tensor_load_to_lds s[56:59], s[0:7] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 00958: v_nop
    dd 0xd6350001, 0x07adfe55, 0x00004800    ; 0095c: v_mad_u32 v1, s85, 0x4800, v235
    dd 0x84458254    ; 00968: s_lshl_b32 s69, s84, 2
    dd 0xd65600ee, 0x07b11c55    ; 0096c: v_lshl_or_b32 v238, s85, 14, v236
    dd 0x81394536    ; 00974: s_add_co_i32 s57, s54, s69
    dd 0x7e000000    ; 00978: v_nop
    dd 0x7e000000    ; 0097c: v_nop
    dd 0xcf408045, 0x00ed0039, 0x42000022    ; 00980: v_dual_add_nc_u32 v34, s69, v237 :: v_dual_mov_b32 v66, s57
    dd 0x8b6a497e    ; 0098c: s_and_b32 vcc_lo, exec_lo, s73
    dd 0xdbfc0000, 0x02000001    ; 00990: ds_load_b128 v[2:5], v1
    dd 0xdbfc0020, 0x06000001    ; 00998: ds_load_b128 v[6:9], v1 offset:32
    dd 0xdbfc0040, 0x0a000001    ; 009a0: ds_load_b128 v[10:13], v1 offset:64
    dd 0xdbfc0060, 0x0e000001    ; 009a8: ds_load_b128 v[14:17], v1 offset:96
    dd 0xd8dca000, 0xe4000022    ; 009b0: ds_load_2addr_b32 v[228:229], v34 offset1:160
    dd 0xdbfc0000, 0x520000ee    ; 009b8: ds_load_b128 v[82:85], v238
    dd 0xdbfc0200, 0x560000ee    ; 009c0: ds_load_b128 v[86:89], v238 offset:512
    dd 0xd8d80000, 0xef000042    ; 009c8: ds_load_b32 v239, v66
    dd 0xdbfc0400, 0x5a0000ee    ; 009d0: ds_load_b128 v[90:93], v238 offset:1024
    dd 0xdbfc0600, 0x5e0000ee    ; 009d8: ds_load_b128 v[94:97], v238 offset:1536
    dd 0xdbfc0900, 0x12000001    ; 009e0: ds_load_b128 v[18:21], v1 offset:2304
    dd 0xdbfc0920, 0x16000001    ; 009e8: ds_load_b128 v[22:25], v1 offset:2336
    dd 0xdbfc0940, 0x1a000001    ; 009f0: ds_load_b128 v[26:29], v1 offset:2368
    dd 0xdbfc0960, 0x1e000001    ; 009f8: ds_load_b128 v[30:33], v1 offset:2400
    dd 0x4a4444ff, 0x00000400    ; 00a00: v_add_nc_u32_e32 v34, 0x400, v34
    dd 0xdbfc1200, 0x32000001    ; 00a08: ds_load_b128 v[50:53], v1 offset:4608
    dd 0xdbfc1220, 0x36000001    ; 00a10: ds_load_b128 v[54:57], v1 offset:4640
    dd 0xdbfc1240, 0x3a000001    ; 00a18: ds_load_b128 v[58:61], v1 offset:4672
    dd 0xdbfc1260, 0x3e000001    ; 00a20: ds_load_b128 v[62:65], v1 offset:4704
    dd 0xd8dce040, 0xe6000022    ; 00a28: ds_load_2addr_b32 v[230:231], v34 offset0:64 offset1:224
    dd 0xdbfc1b00, 0x22000001    ; 00a30: ds_load_b128 v[34:37], v1 offset:6912
    dd 0xdbfc1b20, 0x26000001    ; 00a38: ds_load_b128 v[38:41], v1 offset:6944
    dd 0xdbfc1b40, 0x2a000001    ; 00a40: ds_load_b128 v[42:45], v1 offset:6976
    dd 0xdbfc1b60, 0x2e000001    ; 00a48: ds_load_b128 v[46:49], v1 offset:7008
    dd 0xbfc6000f    ; 00a50: s_wait_dscnt 0xf
    dd 0xd8d80000, 0x01000042    ; 00a54: ds_load_b32 v1, v66
    dd 0xdbfc0e00, 0x4e0000ee    ; 00a5c: ds_load_b128 v[78:81], v238 offset:3584
    dd 0xdbfc0c00, 0x4a0000ee    ; 00a64: ds_load_b128 v[74:77], v238 offset:3072
    dd 0xdbfc0a00, 0x460000ee    ; 00a6c: ds_load_b128 v[70:73], v238 offset:2560
    dd 0xdbfc0800, 0x420000ee    ; 00a74: ds_load_b128 v[66:69], v238 offset:2048
    dd 0xbfc60012    ; 00a7c: s_wait_dscnt 0x12
    dd 0xcc350000, 0x0203c9ef, 0xcc3300da, 0x076a0552    ; 00a80: v_wmma_scale_f32_16x16x128_f8f6f4 v[218:225], v[82:97], v[2:17], v[218:225], v239, v228
    dd 0xbfc60004    ; 00a90: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0203cbef, 0xcc3300ba, 0x06ea2552    ; 00a94: v_wmma_scale_f32_16x16x128_f8f6f4 v[186:193], v[82:97], v[18:33], v[186:193], v239, v229
    dd 0xcc350000, 0x0203cdef, 0xcc33009a, 0x066a6552    ; 00aa4: v_wmma_scale_f32_16x16x128_f8f6f4 v[154:161], v[82:97], v[50:65], v[154:161], v239, v230
    dd 0xcc350000, 0x0203cfef, 0xcc33007a, 0x05ea4552    ; 00ab4: v_wmma_scale_f32_16x16x128_f8f6f4 v[122:129], v[82:97], v[34:49], v[122:129], v239, v231
    dd 0xbfa40024    ; 00ac4: s_cbranch_vccnz 36
    dd 0xbf94fffd    ; 00ac8: s_barrier_wait 0xfffd
    dd 0xbf09100a    ; 00acc: s_cmp_ge_u32 s10, s16
    dd 0xbfa20021    ; 00ad0: s_cbranch_scc1 33
    dd 0x8b6a527e    ; 00ad4: s_and_b32 vcc_lo, exec_lo, s82
    dd 0xbfa30011    ; 00ad8: s_cbranch_vccz 17
    dd 0x8b457e53    ; 00adc: s_and_b32 s69, s83, exec_lo
    dd 0xbfa1001d    ; 00ae0: s_cbranch_scc0 29
    dd 0x84ca870a    ; 00ae4: s_lshl_b64 s[74:75], s[10:11], 7
    dd 0xb8374800    ; 00ae8: s_mulk_i32 s55, 0x4800
    dd 0xa9ca4a3e    ; 00aec: s_add_nc_u64 s[74:75], s[62:63], s[74:75]
    dd 0x81490937    ; 00af0: s_add_co_i32 s73, s55, s9
    dd 0x8b45ff4b, 0x01ffffff    ; 00af4: s_and_b32 s69, s75, 0x1ffffff
    dd 0xbf870009    ; 00afc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c4bff45, 0x80000000    ; 00b00: s_or_b32 s75, s69, 0x80000000
    dd 0xbfcb000a    ; 00b08: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1448    ; 00b0c: tensor_load_to_lds s[72:75], s[20:27]
    dd 0x7e000000    ; 00b18: v_nop
    dd 0xbfa0000e    ; 00b1c: s_branch 14
    dd 0x84ca8b0a    ; 00b20: s_lshl_b64 s[74:75], s[10:11], 11
    dd 0x84378e37    ; 00b24: s_lshl_b32 s55, s55, 14
    dd 0xa9ca4a4e    ; 00b28: s_add_nc_u64 s[74:75], s[78:79], s[74:75]
    dd 0x8c493537    ; 00b2c: s_or_b32 s73, s55, s53
    dd 0x8b45ff4b, 0x01ffffff    ; 00b30: s_and_b32 s69, s75, 0x1ffffff
    dd 0xbf870009    ; 00b38: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c4bff45, 0x80000000    ; 00b3c: s_or_b32 s75, s69, 0x80000000
    dd 0xbfcb000a    ; 00b44: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c0048    ; 00b48: tensor_load_to_lds s[72:75], s[0:7] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 00b54: v_nop
    dd 0x7fe00239    ; 00b58: v_mov_b32_e32 v240, s57
    dd 0xdbfc1600, 0x5e0000ee    ; 00b5c: ds_load_b128 v[94:97], v238 offset:5632
    dd 0xdbfc1400, 0x5a0000ee    ; 00b64: ds_load_b128 v[90:93], v238 offset:5120
    dd 0xbfc60002    ; 00b6c: s_wait_dscnt 0x2
    dd 0xcc350000, 0x0203c901, 0xcc3300d2, 0x074a0542    ; 00b70: v_wmma_scale_f32_16x16x128_f8f6f4 v[210:217], v[66:81], v[2:17], v[210:217], v1, v228
    dd 0x81548154    ; 00b80: s_add_co_i32 s84, s84, 1
    dd 0xd8d80028, 0xef0000f0    ; 00b84: ds_load_b32 v239, v240 offset:40
    dd 0xdbfc1200, 0x560000ee    ; 00b8c: ds_load_b128 v[86:89], v238 offset:4608
    dd 0xdbfc1000, 0x520000ee    ; 00b94: ds_load_b128 v[82:85], v238 offset:4096
    dd 0xbf091054    ; 00b9c: s_cmp_ge_u32 s84, s16
    dd 0xbfc60002    ; 00ba0: s_wait_dscnt 0x2
    dd 0xcc350000, 0x0203cb01, 0xcc3300b2, 0x06ca2542    ; 00ba4: v_wmma_scale_f32_16x16x128_f8f6f4 v[178:185], v[66:81], v[18:33], v[178:185], v1, v229
    dd 0xcc350000, 0x0203cd01, 0xcc330092, 0x064a6542    ; 00bb4: v_wmma_scale_f32_16x16x128_f8f6f4 v[146:153], v[66:81], v[50:65], v[146:153], v1, v230
    dd 0xcc350000, 0x0203cf01, 0xcc330072, 0x05ca4542    ; 00bc4: v_wmma_scale_f32_16x16x128_f8f6f4 v[114:121], v[66:81], v[34:49], v[114:121], v1, v231
    dd 0xd8d80028, 0x010000f0    ; 00bd4: ds_load_b32 v1, v240 offset:40
    dd 0xdbfc1e00, 0x4e0000ee    ; 00bdc: ds_load_b128 v[78:81], v238 offset:7680
    dd 0xdbfc1c00, 0x4a0000ee    ; 00be4: ds_load_b128 v[74:77], v238 offset:7168
    dd 0xdbfc1a00, 0x460000ee    ; 00bec: ds_load_b128 v[70:73], v238 offset:6656
    dd 0xdbfc1800, 0x420000ee    ; 00bf4: ds_load_b128 v[66:69], v238 offset:6144
    dd 0xbfc60004    ; 00bfc: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0203c9ef, 0xcc3300ca, 0x072a0552    ; 00c00: v_wmma_scale_f32_16x16x128_f8f6f4 v[202:209], v[82:97], v[2:17], v[202:209], v239, v228
    dd 0xbfc60000    ; 00c10: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0203cbef, 0xcc3300aa, 0x06aa2552    ; 00c14: v_wmma_scale_f32_16x16x128_f8f6f4 v[170:177], v[82:97], v[18:33], v[170:177], v239, v229
    dd 0xcc350000, 0x0203cdef, 0xcc33008a, 0x062a6552    ; 00c24: v_wmma_scale_f32_16x16x128_f8f6f4 v[138:145], v[82:97], v[50:65], v[138:145], v239, v230
    dd 0xcc350000, 0x0203cfef, 0xcc33006a, 0x05aa4552    ; 00c34: v_wmma_scale_f32_16x16x128_f8f6f4 v[106:113], v[82:97], v[34:49], v[106:113], v239, v231
    dd 0xbfa2ff0b    ; 00c44: s_cbranch_scc1 65291
    dd 0x898a340a    ; 00c48: s_min_u32 s10, s10, s52
    dd 0xbf870499    ; 00c4c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x818a540a    ; 00c50: s_sub_co_i32 s10, s10, s84
    dd 0xbf08810a    ; 00c54: s_cmp_gt_u32 s10, 1
    dd 0xbfa2ff04    ; 00c58: s_cbranch_scc1 65284
    dd 0xbf06810a    ; 00c5c: s_cmp_eq_u32 s10, 1
    dd 0xbfa10002    ; 00c60: s_cbranch_scc0 2
    dd 0xbfcb0001    ; 00c64: s_wait_tensorcnt 0x1
    dd 0xbfa0ff01    ; 00c68: s_branch 65281
    dd 0xbfcb0000    ; 00c6c: s_wait_tensorcnt 0x0
    dd 0xbfa0feff    ; 00c70: s_branch 65279
    dd 0xbf068080    ; 00c74: s_cmp_eq_u32 0, 0
    dd 0xbfcb0000    ; 00c78: s_wait_tensorcnt 0x0
    dd 0xbe804fc1    ; 00c7c: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 00c80: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 00c84: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 00c88: s_barrier_signal -3
    dd 0xbf94fffd    ; 00c8c: s_barrier_wait 0xfffd
    dd 0xbe804ec1    ; 00c90: s_barrier_signal -1
    dd 0x8b6a507e    ; 00c94: s_and_b32 vcc_lo, exec_lo, s80
    dd 0xbf94ffff    ; 00c98: s_barrier_wait 0xffff
    dd 0xbfa32469    ; 00c9c: s_cbranch_vccz 9321
    dd 0xbf08ff21, 0x0000007f    ; 00ca0: s_cmp_gt_u32 s33, 0x7f
    dd 0x3203d484    ; 00ca8: v_lshrrev_b32_e32 v1, 4, v234
    dd 0x980480c1    ; 00cac: s_cselect_b32 s4, -1, 0
    dd 0x8b06c041    ; 00cb0: s_and_b32 s6, s65, 64
    dd 0xbf078040    ; 00cb4: s_cmp_lg_u32 s64, 0
    dd 0xbfa10f98    ; 00cb8: s_cbranch_scc0 3992
    dd 0x8b01c240    ; 00cbc: s_and_b32 s1, s64, -2
    dd 0x81000612    ; 00cc0: s_add_co_i32 s0, s18, s6
    dd 0xbf078201    ; 00cc4: s_cmp_lg_u32 s1, 2
    dd 0xbfa2110f    ; 00cc8: s_cbranch_scc1 4367
    dd 0x7e000000    ; 00ccc: v_nop
    dd 0xcf452083, 0x00010022, 0x0254e314    ; 00cd0: v_dual_lshlrev_b32 v20, 3, v1 :: v_dual_bitop2_b32 v2, s34, v227 bitop3:0x54
    dd 0x9601420f    ; 00cdc: s_mul_i32 s1, s15, s66
    dd 0x7c940280    ; 00ce0: v_cmp_eq_u32_e32 vcc_lo, 0, v1
    dd 0x81020001    ; 00ce4: s_add_co_i32 s2, s1, s0
    dd 0xbf870002    ; 00ce8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd44c0000, 0x0202040e    ; 00cec: v_cmp_gt_u32_e64 s0, s14, v2
    dd 0xd6560001, 0x03fd0501, 0x7fffff20    ; 00cf4: v_lshl_or_b32 v1, v1, 2, 0x7fffff20
    dd 0xbf068340    ; 00d00: s_cmp_eq_u32 s64, 3
    dd 0x980380c1    ; 00d04: s_cselect_b32 s3, -1, 0
    dd 0x84058108    ; 00d08: s_lshl_b32 s5, s8, 1
    dd 0x8c070004    ; 00d0c: s_or_b32 s7, s4, s0
    dd 0xbf870009    ; 00d10: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe802007    ; 00d14: s_and_saveexec_b32 s0, s7
    dd 0xbfa503b9    ; 00d18: s_cbranch_execz 953
    dd 0x7e243a80    ; 00d1c: v_mov_b64_e32 v[18:19], 0
    dd 0x8b077e03    ; 00d20: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1000a    ; 00d24: s_cbranch_scc0 10
    dd 0x7e060280    ; 00d28: v_mov_b32_e32 v3, 0
    dd 0xbf8700c1    ; 00d2c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xd6520004, 0x01310502    ; 00d30: v_lshl_add_u64 v[4:5], v[2:3], 2, s[76:77]
    dd 0xee05007c, 0x00000002, 0x00000004    ; 00d38: global_load_b32 v2, v[4:5], off
    dd 0xbfc00000    ; 00d44: s_wait_loadcnt 0x0
    dd 0x3e040488    ; 00d48: v_lshlrev_b64_e32 v[2:3], 8, v[2:3]
    dd 0x5024041e    ; 00d4c: v_add_nc_u64_e32 v[18:19], s[30:31], v[2:3]
    dd 0xd6100002, 0x020521da    ; 00d50: v_bfe_u32 v2, v218, 16, 1
    dd 0xd6100003, 0x020521d2    ; 00d58: v_bfe_u32 v3, v210, 16, 1
    dd 0xd6100004, 0x020521db    ; 00d60: v_bfe_u32 v4, v219, 16, 1
    dd 0xd6100005, 0x020521d3    ; 00d68: v_bfe_u32 v5, v211, 16, 1
    dd 0xd6100006, 0x020521dc    ; 00d70: v_bfe_u32 v6, v220, 16, 1
    dd 0xd6100007, 0x020521d4    ; 00d78: v_bfe_u32 v7, v212, 16, 1
    dd 0xd6550002, 0x03fe05da, 0x00007fff    ; 00d80: v_add3_u32 v2, v218, v2, 0x7fff
    dd 0xd6550003, 0x03fe07d2, 0x00007fff    ; 00d8c: v_add3_u32 v3, v210, v3, 0x7fff
    dd 0xd6550004, 0x03fe09db, 0x00007fff    ; 00d98: v_add3_u32 v4, v219, v4, 0x7fff
    dd 0xd6550005, 0x03fe0bd3, 0x00007fff    ; 00da4: v_add3_u32 v5, v211, v5, 0x7fff
    dd 0xd6550006, 0x03fe0ddc, 0x00007fff    ; 00db0: v_add3_u32 v6, v220, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fd4, 0x00007fff    ; 00dbc: v_add3_u32 v7, v212, v7, 0x7fff
    dd 0x361404ff, 0xffff0000    ; 00dc8: v_and_b32_e32 v10, 0xffff0000, v2
    dd 0x360406ff, 0xffff0000    ; 00dd0: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x361608ff, 0xffff0000    ; 00dd8: v_and_b32_e32 v11, 0xffff0000, v4
    dd 0x36060aff, 0xffff0000    ; 00de0: v_and_b32_e32 v3, 0xffff0000, v5
    dd 0x36180cff, 0xffff0000    ; 00de8: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0x36080eff, 0xffff0000    ; 00df0: v_and_b32_e32 v4, 0xffff0000, v7
    dd 0xd6100005, 0x020521dd    ; 00df8: v_bfe_u32 v5, v221, 16, 1
    dd 0xd6100006, 0x020521d5    ; 00e00: v_bfe_u32 v6, v213, 16, 1
    dd 0xd6100007, 0x020521de    ; 00e08: v_bfe_u32 v7, v222, 16, 1
    dd 0xd6100008, 0x020521d6    ; 00e10: v_bfe_u32 v8, v214, 16, 1
    dd 0xd6100009, 0x020521df    ; 00e18: v_bfe_u32 v9, v223, 16, 1
    dd 0xd6550005, 0x03fe0bdd, 0x00007fff    ; 00e20: v_add3_u32 v5, v221, v5, 0x7fff
    dd 0xd6550006, 0x03fe0dd5, 0x00007fff    ; 00e2c: v_add3_u32 v6, v213, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fde, 0x00007fff    ; 00e38: v_add3_u32 v7, v222, v7, 0x7fff
    dd 0xd6550008, 0x03fe11d6, 0x00007fff    ; 00e44: v_add3_u32 v8, v214, v8, 0x7fff
    dd 0xd6550009, 0x03fe13df, 0x00007fff    ; 00e50: v_add3_u32 v9, v223, v9, 0x7fff
    dd 0x361a0aff, 0xffff0000    ; 00e5c: v_and_b32_e32 v13, 0xffff0000, v5
    dd 0x360a0cff, 0xffff0000    ; 00e64: v_and_b32_e32 v5, 0xffff0000, v6
    dd 0x361c0eff, 0xffff0000    ; 00e6c: v_and_b32_e32 v14, 0xffff0000, v7
    dd 0x360c10ff, 0xffff0000    ; 00e74: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0x361e12ff, 0xffff0000    ; 00e7c: v_and_b32_e32 v15, 0xffff0000, v9
    dd 0xd6100007, 0x020521d7    ; 00e84: v_bfe_u32 v7, v215, 16, 1
    dd 0xd6100008, 0x020521e0    ; 00e8c: v_bfe_u32 v8, v224, 16, 1
    dd 0xd6100009, 0x020521d8    ; 00e94: v_bfe_u32 v9, v216, 16, 1
    dd 0xd6100010, 0x020521e1    ; 00e9c: v_bfe_u32 v16, v225, 16, 1
    dd 0xd6100011, 0x020521d9    ; 00ea4: v_bfe_u32 v17, v217, 16, 1
    dd 0xd6550007, 0x03fe0fd7, 0x00007fff    ; 00eac: v_add3_u32 v7, v215, v7, 0x7fff
    dd 0xd6550008, 0x03fe11e0, 0x00007fff    ; 00eb8: v_add3_u32 v8, v224, v8, 0x7fff
    dd 0xd6550009, 0x03fe13d8, 0x00007fff    ; 00ec4: v_add3_u32 v9, v216, v9, 0x7fff
    dd 0xd6550015, 0x03fe21e1, 0x00007fff    ; 00ed0: v_add3_u32 v21, v225, v16, 0x7fff
    dd 0xd6550016, 0x03fe23d9, 0x00007fff    ; 00edc: v_add3_u32 v22, v217, v17, 0x7fff
    dd 0x360e0eff, 0xffff0000    ; 00ee8: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x362010ff, 0xffff0000    ; 00ef0: v_and_b32_e32 v16, 0xffff0000, v8
    dd 0x361012ff, 0xffff0000    ; 00ef8: v_and_b32_e32 v8, 0xffff0000, v9
    dd 0x36222aff, 0xffff0000    ; 00f00: v_and_b32_e32 v17, 0xffff0000, v21
    dd 0x36122cff, 0xffff0000    ; 00f08: v_and_b32_e32 v9, 0xffff0000, v22
    dd 0x8b077e03    ; 00f10: s_and_b32 s7, s3, exec_lo
    dd 0xbfa100d6    ; 00f14: s_cbranch_scc0 214
    dd 0x9307ff02, 0x00040005    ; 00f18: s_bfe_u32 s7, s2, 0x40005
    dd 0xbf870009    ; 00f20: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0a8e07    ; 00f24: s_cmp_lt_u32 s7, 14
    dd 0xbfa200d1    ; 00f28: s_cbranch_scc1 209
    dd 0x84078407    ; 00f2c: s_lshl_b32 s7, s7, 4
    dd 0xbf870099    ; 00f30: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd647001a, 0x02060207    ; 00f34: v_add_lshl_u32 v26, s7, v1, 1
    dd 0xcf216080, 0x0000009f, 0x17001a1b    ; 00f3c: v_dual_mov_b32 v27, 0 :: v_dual_ashrrev_i32 v23, 31, v26
    dd 0x7e2c031a    ; 00f48: v_mov_b32_e32 v22, v26
    dd 0xbf8701a2    ; 00f4c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6520026, 0x0449051a    ; 00f50: v_lshl_add_u64 v[38:39], v[26:27], 2, v[18:19]
    dd 0x4a343490    ; 00f58: v_add_nc_u32_e32 v26, 16, v26
    dd 0xd6520028, 0x04490516    ; 00f5c: v_lshl_add_u64 v[40:41], v[22:23], 2, v[18:19]
    dd 0xbf870002    ; 00f64: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd652002a, 0x0449051a    ; 00f68: v_lshl_add_u64 v[42:43], v[26:27], 2, v[18:19]
    dd 0x3436349f    ; 00f70: v_ashrrev_i32_e32 v27, 31, v26
    dd 0xbf850003    ; 00f74: s_clause 0x3
    dd 0xee05007c, 0x00000015, 0x00000026    ; 00f78: global_load_b32 v21, v[38:39], off
    dd 0xee05c07c, 0x00000016, 0x00000428    ; 00f84: global_load_b128 v[22:25], v[40:41], off offset:4
    dd 0xee05007c, 0x00000021, 0x0000002a    ; 00f90: global_load_b32 v33, v[42:43], off
    dd 0xee05807c, 0x0000001e, 0x00001428    ; 00f9c: global_load_b96 v[30:32], v[40:41], off offset:20
    dd 0xd652002c, 0x0449051a    ; 00fa8: v_lshl_add_u64 v[44:45], v[26:27], 2, v[18:19]
    dd 0xbf850001    ; 00fb0: s_clause 0x1
    dd 0xee05c07c, 0x0000001a, 0x0000042c    ; 00fb4: global_load_b128 v[26:29], v[44:45], off offset:4
    dd 0xee05807c, 0x00000022, 0x0000142c    ; 00fc0: global_load_b96 v[34:36], v[44:45], off offset:20
    dd 0xbfc00005    ; 00fcc: s_wait_loadcnt 0x5
    dd 0xcf0c3115, 0x000a0115, 0x15000b25    ; 00fd0: v_dual_mul_f32 v37, v21, v10 :: v_dual_mul_f32 v21, v21, v11
    dd 0xbfc00004    ; 00fdc: s_wait_loadcnt 0x4
    dd 0xc8c61716, 0x0b0a1516    ; 00fe0: v_dual_mul_f32 v11, v22, v11 :: v_dual_mul_f32 v10, v22, v10
    dd 0xc8c61917, 0x2e2e1b18    ; 00fe8: v_dual_mul_f32 v46, v23, v12 :: v_dual_mul_f32 v47, v24, v13
    dd 0xc8c61918, 0x0c0c1b17    ; 00ff0: v_dual_mul_f32 v12, v24, v12 :: v_dual_mul_f32 v13, v23, v13
    dd 0xbfc00002    ; 00ff8: s_wait_loadcnt 0x2
    dd 0xc8c61d19, 0x17181f1e    ; 00ffc: v_dual_mul_f32 v23, v25, v14 :: v_dual_mul_f32 v24, v30, v15
    dd 0xc8c61d1e, 0x0e0e1f19    ; 01004: v_dual_mul_f32 v14, v30, v14 :: v_dual_mul_f32 v15, v25, v15
    dd 0xc8c6211f, 0x191e2320    ; 0100c: v_dual_mul_f32 v25, v31, v16 :: v_dual_mul_f32 v30, v32, v17
    dd 0xc8c62120, 0x1010231f    ; 01014: v_dual_mul_f32 v16, v32, v16 :: v_dual_mul_f32 v17, v31, v17
    dd 0x08161725    ; 0101c: v_sub_f32_e32 v11, v37, v11
    dd 0x06141515    ; 01020: v_add_f32_e32 v10, v21, v10
    dd 0xc8c60521, 0x16200721    ; 01024: v_dual_mul_f32 v22, v33, v2 :: v_dual_mul_f32 v33, v33, v3
    dd 0xbfc00001    ; 0102c: s_wait_loadcnt 0x1
    dd 0xc8c6071a, 0x0302051a    ; 01030: v_dual_mul_f32 v3, v26, v3 :: v_dual_mul_f32 v2, v26, v2
    dd 0xc9485f2e, 0x150c190d    ; 01038: v_dual_sub_f32 v21, v46, v47 :: v_dual_add_f32 v12, v13, v12
    dd 0xc8c6091b, 0x0d1a0b1c    ; 01040: v_dual_mul_f32 v13, v27, v4 :: v_dual_mul_f32 v26, v28, v5
    dd 0xc8c6091c, 0x04040b1b    ; 01048: v_dual_mul_f32 v4, v28, v4 :: v_dual_mul_f32 v5, v27, v5
    dd 0x082e3117    ; 01050: v_sub_f32_e32 v23, v23, v24
    dd 0xbfc00000    ; 01054: s_wait_loadcnt 0x0
    dd 0xcf10310f, 0x000e0122, 0x1800070e    ; 01058: v_dual_add_f32 v14, v15, v14 :: v_dual_mul_f32 v24, v34, v7
    dd 0xc8c60d1d, 0x0f060d22    ; 01064: v_dual_mul_f32 v15, v29, v6 :: v_dual_mul_f32 v6, v34, v6
    dd 0x100e0f1d    ; 0106c: v_mul_f32_e32 v7, v29, v7
    dd 0x08323d19    ; 01070: v_sub_f32_e32 v25, v25, v30
    dd 0xc9062111, 0x101a1324    ; 01074: v_dual_add_f32 v16, v17, v16 :: v_dual_mul_f32 v27, v36, v9
    dd 0xc8c61123, 0x11081124    ; 0107c: v_dual_mul_f32 v17, v35, v8 :: v_dual_mul_f32 v8, v36, v8
    dd 0x10121323    ; 01084: v_mul_f32_e32 v9, v35, v9
    dd 0xd610001c, 0x0205210b    ; 01088: v_bfe_u32 v28, v11, 16, 1
    dd 0xd610001d, 0x0205210a    ; 01090: v_bfe_u32 v29, v10, 16, 1
    dd 0xc9480716, 0x03020521    ; 01098: v_dual_sub_f32 v3, v22, v3 :: v_dual_add_f32 v2, v33, v2
    dd 0xd6100016, 0x02052115    ; 010a0: v_bfe_u32 v22, v21, 16, 1
    dd 0xd610001e, 0x0205210c    ; 010a8: v_bfe_u32 v30, v12, 16, 1
    dd 0xcf14510d, 0x001a010f, 0x1800181a    ; 010b0: v_dual_sub_f32 v26, v13, v26 :: v_dual_sub_f32 v24, v15, v24
    dd 0xcf104105, 0x00040107, 0x06000604    ; 010bc: v_dual_add_f32 v4, v5, v4 :: v_dual_add_f32 v6, v7, v6
    dd 0xd6100005, 0x02052117    ; 010c8: v_bfe_u32 v5, v23, 16, 1
    dd 0xd610000d, 0x0205210e    ; 010d0: v_bfe_u32 v13, v14, 16, 1
    dd 0x06101109    ; 010d8: v_add_f32_e32 v8, v9, v8
    dd 0xd6550009, 0x03fe390b, 0x00007fff    ; 010dc: v_add3_u32 v9, v11, v28, 0x7fff
    dd 0x08223711    ; 010e8: v_sub_f32_e32 v17, v17, v27
    dd 0xd655000b, 0x03fe3b0a, 0x00007fff    ; 010ec: v_add3_u32 v11, v10, v29, 0x7fff
    dd 0xd6100007, 0x02052119    ; 010f8: v_bfe_u32 v7, v25, 16, 1
    dd 0xd610000f, 0x02052110    ; 01100: v_bfe_u32 v15, v16, 16, 1
    dd 0xd610001b, 0x02052103    ; 01108: v_bfe_u32 v27, v3, 16, 1
    dd 0xd610001c, 0x02052102    ; 01110: v_bfe_u32 v28, v2, 16, 1
    dd 0xd6550015, 0x03fe2d15, 0x00007fff    ; 01118: v_add3_u32 v21, v21, v22, 0x7fff
    dd 0xd6550016, 0x03fe3d0c, 0x00007fff    ; 01124: v_add3_u32 v22, v12, v30, 0x7fff
    dd 0xd610001d, 0x0205211a    ; 01130: v_bfe_u32 v29, v26, 16, 1
    dd 0xd610001e, 0x02052104    ; 01138: v_bfe_u32 v30, v4, 16, 1
    dd 0xd6550005, 0x03fe0b17, 0x00007fff    ; 01140: v_add3_u32 v5, v23, v5, 0x7fff
    dd 0xd6550017, 0x03fe1b0e, 0x00007fff    ; 0114c: v_add3_u32 v23, v14, v13, 0x7fff
    dd 0xd610001f, 0x02052118    ; 01158: v_bfe_u32 v31, v24, 16, 1
    dd 0xd6100020, 0x02052106    ; 01160: v_bfe_u32 v32, v6, 16, 1
    dd 0x361412ff, 0xffff0000    ; 01168: v_and_b32_e32 v10, 0xffff0000, v9
    dd 0xd6100021, 0x02052111    ; 01170: v_bfe_u32 v33, v17, 16, 1
    dd 0x361616ff, 0xffff0000    ; 01178: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0xd6100022, 0x02052108    ; 01180: v_bfe_u32 v34, v8, 16, 1
    dd 0xd6550007, 0x03fe0f19, 0x00007fff    ; 01188: v_add3_u32 v7, v25, v7, 0x7fff
    dd 0xd6550019, 0x03fe1f10, 0x00007fff    ; 01194: v_add3_u32 v25, v16, v15, 0x7fff
    dd 0xd6550003, 0x03fe3703, 0x00007fff    ; 011a0: v_add3_u32 v3, v3, v27, 0x7fff
    dd 0xd6550009, 0x03fe3902, 0x00007fff    ; 011ac: v_add3_u32 v9, v2, v28, 0x7fff
    dd 0x36182aff, 0xffff0000    ; 011b8: v_and_b32_e32 v12, 0xffff0000, v21
    dd 0x361a2cff, 0xffff0000    ; 011c0: v_and_b32_e32 v13, 0xffff0000, v22
    dd 0xd6550015, 0x03fe3b1a, 0x00007fff    ; 011c8: v_add3_u32 v21, v26, v29, 0x7fff
    dd 0xd6550016, 0x03fe3d04, 0x00007fff    ; 011d4: v_add3_u32 v22, v4, v30, 0x7fff
    dd 0x361e2eff, 0xffff0000    ; 011e0: v_and_b32_e32 v15, 0xffff0000, v23
    dd 0xd6550017, 0x03fe3f18, 0x00007fff    ; 011e8: v_add3_u32 v23, v24, v31, 0x7fff
    dd 0xd6550018, 0x03fe4106, 0x00007fff    ; 011f4: v_add3_u32 v24, v6, v32, 0x7fff
    dd 0xd6550011, 0x03fe4311, 0x00007fff    ; 01200: v_add3_u32 v17, v17, v33, 0x7fff
    dd 0xd655001a, 0x03fe4508, 0x00007fff    ; 0120c: v_add3_u32 v26, v8, v34, 0x7fff
    dd 0x361c0aff, 0xffff0000    ; 01218: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x36200eff, 0xffff0000    ; 01220: v_and_b32_e32 v16, 0xffff0000, v7
    dd 0x360406ff, 0xffff0000    ; 01228: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x360612ff, 0xffff0000    ; 01230: v_and_b32_e32 v3, 0xffff0000, v9
    dd 0x36082aff, 0xffff0000    ; 01238: v_and_b32_e32 v4, 0xffff0000, v21
    dd 0x360a2cff, 0xffff0000    ; 01240: v_and_b32_e32 v5, 0xffff0000, v22
    dd 0x360c2eff, 0xffff0000    ; 01248: v_and_b32_e32 v6, 0xffff0000, v23
    dd 0x360e30ff, 0xffff0000    ; 01250: v_and_b32_e32 v7, 0xffff0000, v24
    dd 0x361022ff, 0xffff0000    ; 01258: v_and_b32_e32 v8, 0xffff0000, v17
    dd 0x361234ff, 0xffff0000    ; 01260: v_and_b32_e32 v9, 0xffff0000, v26
    dd 0x362232ff, 0xffff0000    ; 01268: v_and_b32_e32 v17, 0xffff0000, v25
    dd 0xd62a0515, 0x0409010a    ; 01270: v_max3_num_f32 v21, |v10|, 0, |v2|
    dd 0x7f323880    ; 01278: v_mov_b16_e32 v25.h, 0
    dd 0xbe8700ff, 0xc3e00000    ; 0127c: s_mov_b32 s7, 0xc3e00000
    dd 0xbf870112    ; 01284: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0615, 0x040e1715    ; 01288: v_max3_num_f32 v21, v21, |v11|, |v3|
    dd 0xd644001a, 0x03fe3319, 0x07060302    ; 01290: v_perm_b32 v26, v25, v25, 0x7060302
    dd 0xd644001b, 0x03fe3319, 0x07060302    ; 0129c: v_perm_b32 v27, v25, v25, 0x7060302
    dd 0xbf8701b3    ; 012a8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd62a0615, 0x04121915    ; 012ac: v_max3_num_f32 v21, v21, |v12|, |v4|
    dd 0xd6440018, 0x03fe3319, 0x07060302    ; 012b4: v_perm_b32 v24, v25, v25, 0x7060302
    dd 0x7e323999    ; 012c0: v_mov_b16_e32 v25.l, v25.h
    dd 0xd62a0615, 0x04161b15    ; 012c4: v_max3_num_f32 v21, v21, |v13|, |v5|
    dd 0xbf870091    ; 012cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0615, 0x041a1d15    ; 012d0: v_max3_num_f32 v21, v21, |v14|, |v6|
    dd 0xd62a0615, 0x041e1f15    ; 012d8: v_max3_num_f32 v21, v21, |v15|, |v7|
    dd 0xbf870091    ; 012e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0615, 0x04222115    ; 012e4: v_max3_num_f32 v21, v21, |v16|, |v8|
    dd 0xd62a0615, 0x04262315    ; 012ec: v_max3_num_f32 v21, v21, |v17|, |v9|
    dd 0xbf870091    ; 012f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6730016, 0x02812115    ; 012f8: v_permlane_xor_b32 v22, v21, 16, 32
    dd 0xd62a0015, 0x03fe2d15, 0x38d1b717    ; 01300: v_max3_num_f32 v21, v21, v22, 0x38d1b717
    dd 0xbf870091    ; 0130c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x102a2aff, 0x3b124925    ; 01310: v_mul_f32_e32 v21, 0x3b124925, v21
    dd 0x4a2e2aff, 0x007fffff    ; 01318: v_add_nc_u32_e32 v23, 0x7fffff, v21
    dd 0xd60b0015, 0x0019ffe3, 0x00000090    ; 01320: v_mad_u32_u24 v21, v227, 0x90, s6
    dd 0xbe8800ff, 0xff800000    ; 0132c: s_mov_b32 s8, 0xff800000
    dd 0xbf870481    ; 01334: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf412115, 0x00140008, 0x16401715    ; 01338: v_dual_add_nc_u32 v21, v21, v20 :: v_dual_bitop2_b32 v22, s8, v23 bitop3:0x40
    dd 0xbf870091    ; 01344: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c2c2cff, 0x7f000000    ; 01348: v_sub_nc_u32_e32 v22, 0x7f000000, v22
    dd 0xc8c62d0a, 0x0a0a2d0b    ; 01350: v_dual_mul_f32 v10, v10, v22 :: v_dual_mul_f32 v11, v11, v22
    dd 0xc8c62d0c, 0x0c0c2d0d    ; 01358: v_dual_mul_f32 v12, v12, v22 :: v_dual_mul_f32 v13, v13, v22
    dd 0xc8c62d0e, 0x0e0e2d0f    ; 01360: v_dual_mul_f32 v14, v14, v22 :: v_dual_mul_f32 v15, v15, v22
    dd 0xc8c62d10, 0x10102d11    ; 01368: v_dual_mul_f32 v16, v16, v22 :: v_dual_mul_f32 v17, v17, v22
    dd 0xc8c62d02, 0x02022d03    ; 01370: v_dual_mul_f32 v2, v2, v22 :: v_dual_mul_f32 v3, v3, v22
    dd 0xc8c62d04, 0x04042d05    ; 01378: v_dual_mul_f32 v4, v4, v22 :: v_dual_mul_f32 v5, v5, v22
    dd 0xc8c62d06, 0x06062d07    ; 01380: v_dual_mul_f32 v6, v6, v22 :: v_dual_mul_f32 v7, v7, v22
    dd 0xc8c62d08, 0x08082d09    ; 01388: v_dual_mul_f32 v8, v8, v22 :: v_dual_mul_f32 v9, v9, v22
    dd 0xd631000a, 0x03fc0f0a, 0x43e00000    ; 01390: v_med3_num_f32 v10, v10, s7, 0x43e00000
    dd 0xd631000b, 0x03fc0f0b, 0x43e00000    ; 0139c: v_med3_num_f32 v11, v11, s7, 0x43e00000
    dd 0xd631000c, 0x03fc0f0c, 0x43e00000    ; 013a8: v_med3_num_f32 v12, v12, s7, 0x43e00000
    dd 0xd631000d, 0x03fc0f0d, 0x43e00000    ; 013b4: v_med3_num_f32 v13, v13, s7, 0x43e00000
    dd 0xd631000e, 0x03fc0f0e, 0x43e00000    ; 013c0: v_med3_num_f32 v14, v14, s7, 0x43e00000
    dd 0xd631000f, 0x03fc0f0f, 0x43e00000    ; 013cc: v_med3_num_f32 v15, v15, s7, 0x43e00000
    dd 0xd6310010, 0x03fc0f10, 0x43e00000    ; 013d8: v_med3_num_f32 v16, v16, s7, 0x43e00000
    dd 0xd6310011, 0x03fc0f11, 0x43e00000    ; 013e4: v_med3_num_f32 v17, v17, s7, 0x43e00000
    dd 0xd6310002, 0x03fc0f02, 0x43e00000    ; 013f0: v_med3_num_f32 v2, v2, s7, 0x43e00000
    dd 0xd6310003, 0x03fc0f03, 0x43e00000    ; 013fc: v_med3_num_f32 v3, v3, s7, 0x43e00000
    dd 0xd6310004, 0x03fc0f04, 0x43e00000    ; 01408: v_med3_num_f32 v4, v4, s7, 0x43e00000
    dd 0xd6310005, 0x03fc0f05, 0x43e00000    ; 01414: v_med3_num_f32 v5, v5, s7, 0x43e00000
    dd 0xd6310006, 0x03fc0f06, 0x43e00000    ; 01420: v_med3_num_f32 v6, v6, s7, 0x43e00000
    dd 0xd6310007, 0x03fc0f07, 0x43e00000    ; 0142c: v_med3_num_f32 v7, v7, s7, 0x43e00000
    dd 0xd6310008, 0x03fc0f08, 0x43e00000    ; 01438: v_med3_num_f32 v8, v8, s7, 0x43e00000
    dd 0xd6310009, 0x03fc0f09, 0x43e00000    ; 01444: v_med3_num_f32 v9, v9, s7, 0x43e00000
    dd 0xd769001a, 0x0202170a    ; 01450: v_cvt_pk_fp8_f32 v26.l, v10, v11
    dd 0xd769401a, 0x02021b0c    ; 01458: v_cvt_pk_fp8_f32 v26.h, v12, v13 op_sel:[0,0,1]
    dd 0xd769001b, 0x02021f0e    ; 01460: v_cvt_pk_fp8_f32 v27.l, v14, v15
    dd 0xd769401b, 0x02022310    ; 01468: v_cvt_pk_fp8_f32 v27.h, v16, v17 op_sel:[0,0,1]
    dd 0xd7690018, 0x02020702    ; 01470: v_cvt_pk_fp8_f32 v24.l, v2, v3
    dd 0xd7694018, 0x02020b04    ; 01478: v_cvt_pk_fp8_f32 v24.h, v4, v5 op_sel:[0,0,1]
    dd 0xd7690019, 0x02020f06    ; 01480: v_cvt_pk_fp8_f32 v25.l, v6, v7
    dd 0xd7694019, 0x02021308    ; 01488: v_cvt_pk_fp8_f32 v25.h, v8, v9 op_sel:[0,0,1]
    dd 0xd6560016, 0x001505e3    ; 01490: v_lshl_or_b32 v22, v227, 2, s5
    dd 0xd9380200, 0x00181a15    ; 01498: ds_store_2addr_b64 v21, v[26:27], v[24:25] offset1:2
    dd 0xbe87206a    ; 014a0: s_and_saveexec_b32 s7, vcc_lo
    dd 0x32042e97    ; 014a4: v_lshrrev_b32_e32 v2, 23, v23
    dd 0xd8784800, 0x00000216    ; 014a8: ds_store_b8 v22, v2 offset:18432
    dd 0x8c7e077e    ; 014b0: s_or_b32 exec_lo, exec_lo, s7
    dd 0xd6100002, 0x020521ca    ; 014b4: v_bfe_u32 v2, v202, 16, 1
    dd 0xd6100003, 0x020521c2    ; 014bc: v_bfe_u32 v3, v194, 16, 1
    dd 0xd6100004, 0x020521cb    ; 014c4: v_bfe_u32 v4, v203, 16, 1
    dd 0xd6100005, 0x020521c3    ; 014cc: v_bfe_u32 v5, v195, 16, 1
    dd 0xd6100006, 0x020521cc    ; 014d4: v_bfe_u32 v6, v204, 16, 1
    dd 0xd6100007, 0x020521c4    ; 014dc: v_bfe_u32 v7, v196, 16, 1
    dd 0xd6550002, 0x03fe05ca, 0x00007fff    ; 014e4: v_add3_u32 v2, v202, v2, 0x7fff
    dd 0xd6550003, 0x03fe07c2, 0x00007fff    ; 014f0: v_add3_u32 v3, v194, v3, 0x7fff
    dd 0xd6550004, 0x03fe09cb, 0x00007fff    ; 014fc: v_add3_u32 v4, v203, v4, 0x7fff
    dd 0xd6550005, 0x03fe0bc3, 0x00007fff    ; 01508: v_add3_u32 v5, v195, v5, 0x7fff
    dd 0xd6550006, 0x03fe0dcc, 0x00007fff    ; 01514: v_add3_u32 v6, v204, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fc4, 0x00007fff    ; 01520: v_add3_u32 v7, v196, v7, 0x7fff
    dd 0x361404ff, 0xffff0000    ; 0152c: v_and_b32_e32 v10, 0xffff0000, v2
    dd 0x360406ff, 0xffff0000    ; 01534: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x361608ff, 0xffff0000    ; 0153c: v_and_b32_e32 v11, 0xffff0000, v4
    dd 0x36060aff, 0xffff0000    ; 01544: v_and_b32_e32 v3, 0xffff0000, v5
    dd 0x36180cff, 0xffff0000    ; 0154c: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0x36080eff, 0xffff0000    ; 01554: v_and_b32_e32 v4, 0xffff0000, v7
    dd 0xd6100005, 0x020521cd    ; 0155c: v_bfe_u32 v5, v205, 16, 1
    dd 0xd6100006, 0x020521c5    ; 01564: v_bfe_u32 v6, v197, 16, 1
    dd 0xd6100007, 0x020521ce    ; 0156c: v_bfe_u32 v7, v206, 16, 1
    dd 0xd6100008, 0x020521c6    ; 01574: v_bfe_u32 v8, v198, 16, 1
    dd 0xd6100009, 0x020521cf    ; 0157c: v_bfe_u32 v9, v207, 16, 1
    dd 0xd6550005, 0x03fe0bcd, 0x00007fff    ; 01584: v_add3_u32 v5, v205, v5, 0x7fff
    dd 0xd6550006, 0x03fe0dc5, 0x00007fff    ; 01590: v_add3_u32 v6, v197, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fce, 0x00007fff    ; 0159c: v_add3_u32 v7, v206, v7, 0x7fff
    dd 0xd6550008, 0x03fe11c6, 0x00007fff    ; 015a8: v_add3_u32 v8, v198, v8, 0x7fff
    dd 0xd6550009, 0x03fe13cf, 0x00007fff    ; 015b4: v_add3_u32 v9, v207, v9, 0x7fff
    dd 0x361a0aff, 0xffff0000    ; 015c0: v_and_b32_e32 v13, 0xffff0000, v5
    dd 0x360a0cff, 0xffff0000    ; 015c8: v_and_b32_e32 v5, 0xffff0000, v6
    dd 0x361c0eff, 0xffff0000    ; 015d0: v_and_b32_e32 v14, 0xffff0000, v7
    dd 0x360c10ff, 0xffff0000    ; 015d8: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0x361e12ff, 0xffff0000    ; 015e0: v_and_b32_e32 v15, 0xffff0000, v9
    dd 0xd6100007, 0x020521c7    ; 015e8: v_bfe_u32 v7, v199, 16, 1
    dd 0xd6100008, 0x020521d0    ; 015f0: v_bfe_u32 v8, v208, 16, 1
    dd 0xd6100009, 0x020521c8    ; 015f8: v_bfe_u32 v9, v200, 16, 1
    dd 0xd6100010, 0x020521d1    ; 01600: v_bfe_u32 v16, v209, 16, 1
    dd 0xd6100011, 0x020521c9    ; 01608: v_bfe_u32 v17, v201, 16, 1
    dd 0xd6550007, 0x03fe0fc7, 0x00007fff    ; 01610: v_add3_u32 v7, v199, v7, 0x7fff
    dd 0xd6550008, 0x03fe11d0, 0x00007fff    ; 0161c: v_add3_u32 v8, v208, v8, 0x7fff
    dd 0xd6550009, 0x03fe13c8, 0x00007fff    ; 01628: v_add3_u32 v9, v200, v9, 0x7fff
    dd 0xd6550017, 0x03fe21d1, 0x00007fff    ; 01634: v_add3_u32 v23, v209, v16, 0x7fff
    dd 0xd6550018, 0x03fe23c9, 0x00007fff    ; 01640: v_add3_u32 v24, v201, v17, 0x7fff
    dd 0x360e0eff, 0xffff0000    ; 0164c: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x362010ff, 0xffff0000    ; 01654: v_and_b32_e32 v16, 0xffff0000, v8
    dd 0x361012ff, 0xffff0000    ; 0165c: v_and_b32_e32 v8, 0xffff0000, v9
    dd 0x36222eff, 0xffff0000    ; 01664: v_and_b32_e32 v17, 0xffff0000, v23
    dd 0x361230ff, 0xffff0000    ; 0166c: v_and_b32_e32 v9, 0xffff0000, v24
    dd 0x8b077e03    ; 01674: s_and_b32 s7, s3, exec_lo
    dd 0xbfa100d9    ; 01678: s_cbranch_scc0 217
    dd 0x8107a002    ; 0167c: s_add_co_i32 s7, s2, 32
    dd 0xbf870499    ; 01680: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x9307ff07, 0x00040005    ; 01684: s_bfe_u32 s7, s7, 0x40005
    dd 0xbf0a8e07    ; 0168c: s_cmp_lt_u32 s7, 14
    dd 0xbfa200d3    ; 01690: s_cbranch_scc1 211
    dd 0x84078407    ; 01694: s_lshl_b32 s7, s7, 4
    dd 0xbf870099    ; 01698: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd647001c, 0x02060207    ; 0169c: v_add_lshl_u32 v28, s7, v1, 1
    dd 0xcf216080, 0x0000009f, 0x19001c1d    ; 016a4: v_dual_mov_b32 v29, 0 :: v_dual_ashrrev_i32 v25, 31, v28
    dd 0x7e30031c    ; 016b0: v_mov_b32_e32 v24, v28
    dd 0xbf8701a2    ; 016b4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6520028, 0x0449051c    ; 016b8: v_lshl_add_u64 v[40:41], v[28:29], 2, v[18:19]
    dd 0x4a383890    ; 016c0: v_add_nc_u32_e32 v28, 16, v28
    dd 0xd652002a, 0x04490518    ; 016c4: v_lshl_add_u64 v[42:43], v[24:25], 2, v[18:19]
    dd 0xbf870002    ; 016cc: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd652002c, 0x0449051c    ; 016d0: v_lshl_add_u64 v[44:45], v[28:29], 2, v[18:19]
    dd 0x343a389f    ; 016d8: v_ashrrev_i32_e32 v29, 31, v28
    dd 0xbf850003    ; 016dc: s_clause 0x3
    dd 0xee05007c, 0x00000017, 0x00000028    ; 016e0: global_load_b32 v23, v[40:41], off
    dd 0xee05c07c, 0x00000018, 0x0000042a    ; 016ec: global_load_b128 v[24:27], v[42:43], off offset:4
    dd 0xee05007c, 0x00000023, 0x0000002c    ; 016f8: global_load_b32 v35, v[44:45], off
    dd 0xee05807c, 0x00000020, 0x0000142a    ; 01704: global_load_b96 v[32:34], v[42:43], off offset:20
    dd 0xd6520012, 0x0449051c    ; 01710: v_lshl_add_u64 v[18:19], v[28:29], 2, v[18:19]
    dd 0xbf850001    ; 01718: s_clause 0x1
    dd 0xee05c07c, 0x0000001c, 0x00000412    ; 0171c: global_load_b128 v[28:31], v[18:19], off offset:4
    dd 0xee05807c, 0x00000024, 0x00001412    ; 01728: global_load_b96 v[36:38], v[18:19], off offset:20
    dd 0xbfc00005    ; 01734: s_wait_loadcnt 0x5
    dd 0xcf0c3117, 0x000a0117, 0x17000b27    ; 01738: v_dual_mul_f32 v39, v23, v10 :: v_dual_mul_f32 v23, v23, v11
    dd 0xbfc00004    ; 01744: s_wait_loadcnt 0x4
    dd 0xc8c61718, 0x0b0a1518    ; 01748: v_dual_mul_f32 v11, v24, v11 :: v_dual_mul_f32 v10, v24, v10
    dd 0xc8c61919, 0x2e2e1b1a    ; 01750: v_dual_mul_f32 v46, v25, v12 :: v_dual_mul_f32 v47, v26, v13
    dd 0xc8c6191a, 0x0c0c1b19    ; 01758: v_dual_mul_f32 v12, v26, v12 :: v_dual_mul_f32 v13, v25, v13
    dd 0xbfc00002    ; 01760: s_wait_loadcnt 0x2
    dd 0xc8c61d1b, 0x191a1f20    ; 01764: v_dual_mul_f32 v25, v27, v14 :: v_dual_mul_f32 v26, v32, v15
    dd 0xc8c61d20, 0x0e0e1f1b    ; 0176c: v_dual_mul_f32 v14, v32, v14 :: v_dual_mul_f32 v15, v27, v15
    dd 0xc8c62121, 0x1b202322    ; 01774: v_dual_mul_f32 v27, v33, v16 :: v_dual_mul_f32 v32, v34, v17
    dd 0xc8c62122, 0x10102321    ; 0177c: v_dual_mul_f32 v16, v34, v16 :: v_dual_mul_f32 v17, v33, v17
    dd 0x08161727    ; 01784: v_sub_f32_e32 v11, v39, v11
    dd 0x06141517    ; 01788: v_add_f32_e32 v10, v23, v10
    dd 0xc8c60523, 0x18220723    ; 0178c: v_dual_mul_f32 v24, v35, v2 :: v_dual_mul_f32 v35, v35, v3
    dd 0xbfc00001    ; 01794: s_wait_loadcnt 0x1
    dd 0xc8c6071c, 0x0302051c    ; 01798: v_dual_mul_f32 v3, v28, v3 :: v_dual_mul_f32 v2, v28, v2
    dd 0xc9485f2e, 0x170c190d    ; 017a0: v_dual_sub_f32 v23, v46, v47 :: v_dual_add_f32 v12, v13, v12
    dd 0xc8c6091d, 0x0d1c0b1e    ; 017a8: v_dual_mul_f32 v13, v29, v4 :: v_dual_mul_f32 v28, v30, v5
    dd 0xc8c6091e, 0x04040b1d    ; 017b0: v_dual_mul_f32 v4, v30, v4 :: v_dual_mul_f32 v5, v29, v5
    dd 0xbfc00000    ; 017b8: s_wait_loadcnt 0x0
    dd 0xc9463519, 0x191a0f24    ; 017bc: v_dual_sub_f32 v25, v25, v26 :: v_dual_mul_f32 v26, v36, v7
    dd 0xcf10410f, 0x000e0111, 0x1000100e    ; 017c4: v_dual_add_f32 v14, v15, v14 :: v_dual_add_f32 v16, v17, v16
    dd 0xc8c60d1f, 0x0f060d24    ; 017d0: v_dual_mul_f32 v15, v31, v6 :: v_dual_mul_f32 v6, v36, v6
    dd 0xcf0c311f, 0x00070125, 0x11000807    ; 017d8: v_dual_mul_f32 v7, v31, v7 :: v_dual_mul_f32 v17, v37, v8
    dd 0xcf14311b, 0x00200126, 0x1d00091b    ; 017e4: v_dual_sub_f32 v27, v27, v32 :: v_dual_mul_f32 v29, v38, v9
    dd 0xc8c61126, 0x08081325    ; 017f0: v_dual_mul_f32 v8, v38, v8 :: v_dual_mul_f32 v9, v37, v9
    dd 0xd610001e, 0x0205210b    ; 017f8: v_bfe_u32 v30, v11, 16, 1
    dd 0xd610001f, 0x0205210a    ; 01800: v_bfe_u32 v31, v10, 16, 1
    dd 0xc9480718, 0x03020523    ; 01808: v_dual_sub_f32 v3, v24, v3 :: v_dual_add_f32 v2, v35, v2
    dd 0xd6100018, 0x02052117    ; 01810: v_bfe_u32 v24, v23, 16, 1
    dd 0xd6100020, 0x0205210c    ; 01818: v_bfe_u32 v32, v12, 16, 1
    dd 0xcf14510d, 0x001c010f, 0x1a001a1c    ; 01820: v_dual_sub_f32 v28, v13, v28 :: v_dual_sub_f32 v26, v15, v26
    dd 0xcf104105, 0x00040107, 0x06000604    ; 0182c: v_dual_add_f32 v4, v5, v4 :: v_dual_add_f32 v6, v7, v6
    dd 0xd6100005, 0x02052119    ; 01838: v_bfe_u32 v5, v25, 16, 1
    dd 0xd610000d, 0x0205210e    ; 01840: v_bfe_u32 v13, v14, 16, 1
    dd 0x06101109    ; 01848: v_add_f32_e32 v8, v9, v8
    dd 0xd6550009, 0x03fe3d0b, 0x00007fff    ; 0184c: v_add3_u32 v9, v11, v30, 0x7fff
    dd 0xd655000b, 0x03fe3f0a, 0x00007fff    ; 01858: v_add3_u32 v11, v10, v31, 0x7fff
    dd 0x08223b11    ; 01864: v_sub_f32_e32 v17, v17, v29
    dd 0xd6100007, 0x0205211b    ; 01868: v_bfe_u32 v7, v27, 16, 1
    dd 0xd610000f, 0x02052110    ; 01870: v_bfe_u32 v15, v16, 16, 1
    dd 0xd610001d, 0x02052103    ; 01878: v_bfe_u32 v29, v3, 16, 1
    dd 0xd610001e, 0x02052102    ; 01880: v_bfe_u32 v30, v2, 16, 1
    dd 0xd6550017, 0x03fe3117, 0x00007fff    ; 01888: v_add3_u32 v23, v23, v24, 0x7fff
    dd 0xd6550018, 0x03fe410c, 0x00007fff    ; 01894: v_add3_u32 v24, v12, v32, 0x7fff
    dd 0xd610001f, 0x0205211c    ; 018a0: v_bfe_u32 v31, v28, 16, 1
    dd 0xd6100020, 0x02052104    ; 018a8: v_bfe_u32 v32, v4, 16, 1
    dd 0xd6550005, 0x03fe0b19, 0x00007fff    ; 018b0: v_add3_u32 v5, v25, v5, 0x7fff
    dd 0xd6550019, 0x03fe1b0e, 0x00007fff    ; 018bc: v_add3_u32 v25, v14, v13, 0x7fff
    dd 0xd6100021, 0x0205211a    ; 018c8: v_bfe_u32 v33, v26, 16, 1
    dd 0xd6100022, 0x02052106    ; 018d0: v_bfe_u32 v34, v6, 16, 1
    dd 0x361412ff, 0xffff0000    ; 018d8: v_and_b32_e32 v10, 0xffff0000, v9
    dd 0xd6100024, 0x02052108    ; 018e0: v_bfe_u32 v36, v8, 16, 1
    dd 0x361616ff, 0xffff0000    ; 018e8: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0xd6100023, 0x02052111    ; 018f0: v_bfe_u32 v35, v17, 16, 1
    dd 0xd6550007, 0x03fe0f1b, 0x00007fff    ; 018f8: v_add3_u32 v7, v27, v7, 0x7fff
    dd 0xd655001b, 0x03fe1f10, 0x00007fff    ; 01904: v_add3_u32 v27, v16, v15, 0x7fff
    dd 0xd6550003, 0x03fe3b03, 0x00007fff    ; 01910: v_add3_u32 v3, v3, v29, 0x7fff
    dd 0xd6550009, 0x03fe3d02, 0x00007fff    ; 0191c: v_add3_u32 v9, v2, v30, 0x7fff
    dd 0x36182eff, 0xffff0000    ; 01928: v_and_b32_e32 v12, 0xffff0000, v23
    dd 0x361a30ff, 0xffff0000    ; 01930: v_and_b32_e32 v13, 0xffff0000, v24
    dd 0xd6550017, 0x03fe3f1c, 0x00007fff    ; 01938: v_add3_u32 v23, v28, v31, 0x7fff
    dd 0xd6550018, 0x03fe4104, 0x00007fff    ; 01944: v_add3_u32 v24, v4, v32, 0x7fff
    dd 0x361e32ff, 0xffff0000    ; 01950: v_and_b32_e32 v15, 0xffff0000, v25
    dd 0xd6550019, 0x03fe431a, 0x00007fff    ; 01958: v_add3_u32 v25, v26, v33, 0x7fff
    dd 0xd655001a, 0x03fe4506, 0x00007fff    ; 01964: v_add3_u32 v26, v6, v34, 0x7fff
    dd 0xd6550011, 0x03fe4711, 0x00007fff    ; 01970: v_add3_u32 v17, v17, v35, 0x7fff
    dd 0xd655001c, 0x03fe4908, 0x00007fff    ; 0197c: v_add3_u32 v28, v8, v36, 0x7fff
    dd 0x361c0aff, 0xffff0000    ; 01988: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x36200eff, 0xffff0000    ; 01990: v_and_b32_e32 v16, 0xffff0000, v7
    dd 0x360406ff, 0xffff0000    ; 01998: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x360612ff, 0xffff0000    ; 019a0: v_and_b32_e32 v3, 0xffff0000, v9
    dd 0x36082eff, 0xffff0000    ; 019a8: v_and_b32_e32 v4, 0xffff0000, v23
    dd 0x360a30ff, 0xffff0000    ; 019b0: v_and_b32_e32 v5, 0xffff0000, v24
    dd 0x360c32ff, 0xffff0000    ; 019b8: v_and_b32_e32 v6, 0xffff0000, v25
    dd 0x360e34ff, 0xffff0000    ; 019c0: v_and_b32_e32 v7, 0xffff0000, v26
    dd 0x361022ff, 0xffff0000    ; 019c8: v_and_b32_e32 v8, 0xffff0000, v17
    dd 0x361238ff, 0xffff0000    ; 019d0: v_and_b32_e32 v9, 0xffff0000, v28
    dd 0x362236ff, 0xffff0000    ; 019d8: v_and_b32_e32 v17, 0xffff0000, v27
    dd 0xd62a0512, 0x0409010a    ; 019e0: v_max3_num_f32 v18, |v10|, 0, |v2|
    dd 0x7f323880    ; 019e8: v_mov_b16_e32 v25.h, 0
    dd 0xbe8700ff, 0xc3e00000    ; 019ec: s_mov_b32 s7, 0xc3e00000
    dd 0xbf870112    ; 019f4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0612, 0x040e1712    ; 019f8: v_max3_num_f32 v18, v18, |v11|, |v3|
    dd 0xd644001a, 0x03fe3319, 0x07060302    ; 01a00: v_perm_b32 v26, v25, v25, 0x7060302
    dd 0xd644001b, 0x03fe3319, 0x07060302    ; 01a0c: v_perm_b32 v27, v25, v25, 0x7060302
    dd 0xbf8701b3    ; 01a18: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd62a0612, 0x04121912    ; 01a1c: v_max3_num_f32 v18, v18, |v12|, |v4|
    dd 0xd6440018, 0x03fe3319, 0x07060302    ; 01a24: v_perm_b32 v24, v25, v25, 0x7060302
    dd 0x7e323999    ; 01a30: v_mov_b16_e32 v25.l, v25.h
    dd 0xd62a0612, 0x04161b12    ; 01a34: v_max3_num_f32 v18, v18, |v13|, |v5|
    dd 0xbf870091    ; 01a3c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0612, 0x041a1d12    ; 01a40: v_max3_num_f32 v18, v18, |v14|, |v6|
    dd 0xd62a0612, 0x041e1f12    ; 01a48: v_max3_num_f32 v18, v18, |v15|, |v7|
    dd 0xbf870091    ; 01a50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0612, 0x04222112    ; 01a54: v_max3_num_f32 v18, v18, |v16|, |v8|
    dd 0xd62a0612, 0x04262312    ; 01a5c: v_max3_num_f32 v18, v18, |v17|, |v9|
    dd 0xbf870091    ; 01a64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6730013, 0x02812112    ; 01a68: v_permlane_xor_b32 v19, v18, 16, 32
    dd 0xd62a0012, 0x03fe2712, 0x38d1b717    ; 01a70: v_max3_num_f32 v18, v18, v19, 0x38d1b717
    dd 0xbf870091    ; 01a7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x102424ff, 0x3b124925    ; 01a80: v_mul_f32_e32 v18, 0x3b124925, v18
    dd 0x4a2424ff, 0x007fffff    ; 01a88: v_add_nc_u32_e32 v18, 0x7fffff, v18
    dd 0xbf870091    ; 01a90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362624ff, 0xff800000    ; 01a94: v_and_b32_e32 v19, 0xff800000, v18
    dd 0x4c2626ff, 0x7f000000    ; 01a9c: v_sub_nc_u32_e32 v19, 0x7f000000, v19
    dd 0xbf870001    ; 01aa4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xc8c6270a, 0x0a0a270b    ; 01aa8: v_dual_mul_f32 v10, v10, v19 :: v_dual_mul_f32 v11, v11, v19
    dd 0xc8c6270c, 0x0c0c270d    ; 01ab0: v_dual_mul_f32 v12, v12, v19 :: v_dual_mul_f32 v13, v13, v19
    dd 0xc8c6270e, 0x0e0e270f    ; 01ab8: v_dual_mul_f32 v14, v14, v19 :: v_dual_mul_f32 v15, v15, v19
    dd 0xc8c62710, 0x10102711    ; 01ac0: v_dual_mul_f32 v16, v16, v19 :: v_dual_mul_f32 v17, v17, v19
    dd 0xc8c62702, 0x02022703    ; 01ac8: v_dual_mul_f32 v2, v2, v19 :: v_dual_mul_f32 v3, v3, v19
    dd 0xc8c62704, 0x04042705    ; 01ad0: v_dual_mul_f32 v4, v4, v19 :: v_dual_mul_f32 v5, v5, v19
    dd 0xc8c62706, 0x06062707    ; 01ad8: v_dual_mul_f32 v6, v6, v19 :: v_dual_mul_f32 v7, v7, v19
    dd 0xc8c62708, 0x08082709    ; 01ae0: v_dual_mul_f32 v8, v8, v19 :: v_dual_mul_f32 v9, v9, v19
    dd 0xd631000a, 0x03fc0f0a, 0x43e00000    ; 01ae8: v_med3_num_f32 v10, v10, s7, 0x43e00000
    dd 0xd631000b, 0x03fc0f0b, 0x43e00000    ; 01af4: v_med3_num_f32 v11, v11, s7, 0x43e00000
    dd 0xd631000c, 0x03fc0f0c, 0x43e00000    ; 01b00: v_med3_num_f32 v12, v12, s7, 0x43e00000
    dd 0xd631000d, 0x03fc0f0d, 0x43e00000    ; 01b0c: v_med3_num_f32 v13, v13, s7, 0x43e00000
    dd 0xd631000e, 0x03fc0f0e, 0x43e00000    ; 01b18: v_med3_num_f32 v14, v14, s7, 0x43e00000
    dd 0xd631000f, 0x03fc0f0f, 0x43e00000    ; 01b24: v_med3_num_f32 v15, v15, s7, 0x43e00000
    dd 0xd6310010, 0x03fc0f10, 0x43e00000    ; 01b30: v_med3_num_f32 v16, v16, s7, 0x43e00000
    dd 0xd6310011, 0x03fc0f11, 0x43e00000    ; 01b3c: v_med3_num_f32 v17, v17, s7, 0x43e00000
    dd 0xd6310002, 0x03fc0f02, 0x43e00000    ; 01b48: v_med3_num_f32 v2, v2, s7, 0x43e00000
    dd 0xd6310003, 0x03fc0f03, 0x43e00000    ; 01b54: v_med3_num_f32 v3, v3, s7, 0x43e00000
    dd 0xd6310004, 0x03fc0f04, 0x43e00000    ; 01b60: v_med3_num_f32 v4, v4, s7, 0x43e00000
    dd 0xd6310005, 0x03fc0f05, 0x43e00000    ; 01b6c: v_med3_num_f32 v5, v5, s7, 0x43e00000
    dd 0xd6310006, 0x03fc0f06, 0x43e00000    ; 01b78: v_med3_num_f32 v6, v6, s7, 0x43e00000
    dd 0xd6310007, 0x03fc0f07, 0x43e00000    ; 01b84: v_med3_num_f32 v7, v7, s7, 0x43e00000
    dd 0xd6310008, 0x03fc0f08, 0x43e00000    ; 01b90: v_med3_num_f32 v8, v8, s7, 0x43e00000
    dd 0xd6310009, 0x03fc0f09, 0x43e00000    ; 01b9c: v_med3_num_f32 v9, v9, s7, 0x43e00000
    dd 0xd769001a, 0x0202170a    ; 01ba8: v_cvt_pk_fp8_f32 v26.l, v10, v11
    dd 0xd769401a, 0x02021b0c    ; 01bb0: v_cvt_pk_fp8_f32 v26.h, v12, v13 op_sel:[0,0,1]
    dd 0xd769001b, 0x02021f0e    ; 01bb8: v_cvt_pk_fp8_f32 v27.l, v14, v15
    dd 0xd769401b, 0x02022310    ; 01bc0: v_cvt_pk_fp8_f32 v27.h, v16, v17 op_sel:[0,0,1]
    dd 0xd7690018, 0x02020702    ; 01bc8: v_cvt_pk_fp8_f32 v24.l, v2, v3
    dd 0xd7694018, 0x02020b04    ; 01bd0: v_cvt_pk_fp8_f32 v24.h, v4, v5 op_sel:[0,0,1]
    dd 0xd7690019, 0x02020f06    ; 01bd8: v_cvt_pk_fp8_f32 v25.l, v6, v7
    dd 0xd7694019, 0x02021308    ; 01be0: v_cvt_pk_fp8_f32 v25.h, v8, v9 op_sel:[0,0,1]
    dd 0xd9380604, 0x00181a15    ; 01be8: ds_store_2addr_b64 v21, v[26:27], v[24:25] offset0:4 offset1:6
    dd 0x8b7e6a7e    ; 01bf0: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0x32042497    ; 01bf4: v_lshrrev_b32_e32 v2, 23, v18
    dd 0xd8784801, 0x00000216    ; 01bf8: ds_store_b8 v22, v2 offset:18433
    dd 0x8c7e007e    ; 01c00: s_or_b32 exec_lo, exec_lo, s0
    dd 0xd6580002, 0x024045e3    ; 01c04: v_or3_b32 v2, v227, s34, 16
    dd 0xbf8704a1    ; 01c0c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44c0000, 0x0202040e    ; 01c10: v_cmp_gt_u32_e64 s0, s14, v2
    dd 0x8c070004    ; 01c18: s_or_b32 s7, s4, s0
    dd 0xbe802007    ; 01c1c: s_and_saveexec_b32 s0, s7
    dd 0xbfa503be    ; 01c20: s_cbranch_execz 958
    dd 0x7e243a80    ; 01c24: v_mov_b64_e32 v[18:19], 0
    dd 0x8b077e03    ; 01c28: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1000b    ; 01c2c: s_cbranch_scc0 11
    dd 0xca200080, 0x0303c622    ; 01c30: v_dual_mov_b32 v3, 0 :: v_dual_add_nc_u32 v2, s34, v227
    dd 0xbf8700c1    ; 01c38: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xd6520004, 0x01310502    ; 01c3c: v_lshl_add_u64 v[4:5], v[2:3], 2, s[76:77]
    dd 0xee05007c, 0x00000002, 0x00004004    ; 01c44: global_load_b32 v2, v[4:5], off offset:64
    dd 0xbfc00000    ; 01c50: s_wait_loadcnt 0x0
    dd 0x3e040488    ; 01c54: v_lshlrev_b64_e32 v[2:3], 8, v[2:3]
    dd 0x5024041e    ; 01c58: v_add_nc_u64_e32 v[18:19], s[30:31], v[2:3]
    dd 0xd6100002, 0x020521ba    ; 01c5c: v_bfe_u32 v2, v186, 16, 1
    dd 0xd6100003, 0x020521b2    ; 01c64: v_bfe_u32 v3, v178, 16, 1
    dd 0xd6100004, 0x020521bb    ; 01c6c: v_bfe_u32 v4, v187, 16, 1
    dd 0xd6100005, 0x020521b3    ; 01c74: v_bfe_u32 v5, v179, 16, 1
    dd 0xd6100006, 0x020521bc    ; 01c7c: v_bfe_u32 v6, v188, 16, 1
    dd 0xd6100007, 0x020521b4    ; 01c84: v_bfe_u32 v7, v180, 16, 1
    dd 0xd6550002, 0x03fe05ba, 0x00007fff    ; 01c8c: v_add3_u32 v2, v186, v2, 0x7fff
    dd 0xd6550003, 0x03fe07b2, 0x00007fff    ; 01c98: v_add3_u32 v3, v178, v3, 0x7fff
    dd 0xd6550004, 0x03fe09bb, 0x00007fff    ; 01ca4: v_add3_u32 v4, v187, v4, 0x7fff
    dd 0xd6550005, 0x03fe0bb3, 0x00007fff    ; 01cb0: v_add3_u32 v5, v179, v5, 0x7fff
    dd 0xd6550006, 0x03fe0dbc, 0x00007fff    ; 01cbc: v_add3_u32 v6, v188, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fb4, 0x00007fff    ; 01cc8: v_add3_u32 v7, v180, v7, 0x7fff
    dd 0x361404ff, 0xffff0000    ; 01cd4: v_and_b32_e32 v10, 0xffff0000, v2
    dd 0x360406ff, 0xffff0000    ; 01cdc: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x361608ff, 0xffff0000    ; 01ce4: v_and_b32_e32 v11, 0xffff0000, v4
    dd 0x36060aff, 0xffff0000    ; 01cec: v_and_b32_e32 v3, 0xffff0000, v5
    dd 0x36180cff, 0xffff0000    ; 01cf4: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0x36080eff, 0xffff0000    ; 01cfc: v_and_b32_e32 v4, 0xffff0000, v7
    dd 0xd6100005, 0x020521bd    ; 01d04: v_bfe_u32 v5, v189, 16, 1
    dd 0xd6100006, 0x020521b5    ; 01d0c: v_bfe_u32 v6, v181, 16, 1
    dd 0xd6100007, 0x020521be    ; 01d14: v_bfe_u32 v7, v190, 16, 1
    dd 0xd6100008, 0x020521b6    ; 01d1c: v_bfe_u32 v8, v182, 16, 1
    dd 0xd6100009, 0x020521bf    ; 01d24: v_bfe_u32 v9, v191, 16, 1
    dd 0xd6550005, 0x03fe0bbd, 0x00007fff    ; 01d2c: v_add3_u32 v5, v189, v5, 0x7fff
    dd 0xd6550006, 0x03fe0db5, 0x00007fff    ; 01d38: v_add3_u32 v6, v181, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fbe, 0x00007fff    ; 01d44: v_add3_u32 v7, v190, v7, 0x7fff
    dd 0xd6550008, 0x03fe11b6, 0x00007fff    ; 01d50: v_add3_u32 v8, v182, v8, 0x7fff
    dd 0xd6550009, 0x03fe13bf, 0x00007fff    ; 01d5c: v_add3_u32 v9, v191, v9, 0x7fff
    dd 0x361a0aff, 0xffff0000    ; 01d68: v_and_b32_e32 v13, 0xffff0000, v5
    dd 0x360a0cff, 0xffff0000    ; 01d70: v_and_b32_e32 v5, 0xffff0000, v6
    dd 0x361c0eff, 0xffff0000    ; 01d78: v_and_b32_e32 v14, 0xffff0000, v7
    dd 0x360c10ff, 0xffff0000    ; 01d80: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0x361e12ff, 0xffff0000    ; 01d88: v_and_b32_e32 v15, 0xffff0000, v9
    dd 0xd6100007, 0x020521b7    ; 01d90: v_bfe_u32 v7, v183, 16, 1
    dd 0xd6100008, 0x020521c0    ; 01d98: v_bfe_u32 v8, v192, 16, 1
    dd 0xd6100009, 0x020521b8    ; 01da0: v_bfe_u32 v9, v184, 16, 1
    dd 0xd6100010, 0x020521c1    ; 01da8: v_bfe_u32 v16, v193, 16, 1
    dd 0xd6100011, 0x020521b9    ; 01db0: v_bfe_u32 v17, v185, 16, 1
    dd 0xd6550007, 0x03fe0fb7, 0x00007fff    ; 01db8: v_add3_u32 v7, v183, v7, 0x7fff
    dd 0xd6550008, 0x03fe11c0, 0x00007fff    ; 01dc4: v_add3_u32 v8, v192, v8, 0x7fff
    dd 0xd6550009, 0x03fe13b8, 0x00007fff    ; 01dd0: v_add3_u32 v9, v184, v9, 0x7fff
    dd 0xd6550015, 0x03fe21c1, 0x00007fff    ; 01ddc: v_add3_u32 v21, v193, v16, 0x7fff
    dd 0xd6550016, 0x03fe23b9, 0x00007fff    ; 01de8: v_add3_u32 v22, v185, v17, 0x7fff
    dd 0x360e0eff, 0xffff0000    ; 01df4: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x362010ff, 0xffff0000    ; 01dfc: v_and_b32_e32 v16, 0xffff0000, v8
    dd 0x361012ff, 0xffff0000    ; 01e04: v_and_b32_e32 v8, 0xffff0000, v9
    dd 0x36222aff, 0xffff0000    ; 01e0c: v_and_b32_e32 v17, 0xffff0000, v21
    dd 0x36122cff, 0xffff0000    ; 01e14: v_and_b32_e32 v9, 0xffff0000, v22
    dd 0x8b077e03    ; 01e1c: s_and_b32 s7, s3, exec_lo
    dd 0xbfa100d6    ; 01e20: s_cbranch_scc0 214
    dd 0x9307ff02, 0x00040005    ; 01e24: s_bfe_u32 s7, s2, 0x40005
    dd 0xbf870009    ; 01e2c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0a8e07    ; 01e30: s_cmp_lt_u32 s7, 14
    dd 0xbfa200d1    ; 01e34: s_cbranch_scc1 209
    dd 0x84078407    ; 01e38: s_lshl_b32 s7, s7, 4
    dd 0xbf870099    ; 01e3c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd647001a, 0x02060207    ; 01e40: v_add_lshl_u32 v26, s7, v1, 1
    dd 0xcf216080, 0x0000009f, 0x17001a1b    ; 01e48: v_dual_mov_b32 v27, 0 :: v_dual_ashrrev_i32 v23, 31, v26
    dd 0x7e2c031a    ; 01e54: v_mov_b32_e32 v22, v26
    dd 0xbf8701a2    ; 01e58: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6520026, 0x0449051a    ; 01e5c: v_lshl_add_u64 v[38:39], v[26:27], 2, v[18:19]
    dd 0x4a343490    ; 01e64: v_add_nc_u32_e32 v26, 16, v26
    dd 0xd6520028, 0x04490516    ; 01e68: v_lshl_add_u64 v[40:41], v[22:23], 2, v[18:19]
    dd 0xbf870002    ; 01e70: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd652002a, 0x0449051a    ; 01e74: v_lshl_add_u64 v[42:43], v[26:27], 2, v[18:19]
    dd 0x3436349f    ; 01e7c: v_ashrrev_i32_e32 v27, 31, v26
    dd 0xbf850003    ; 01e80: s_clause 0x3
    dd 0xee05007c, 0x00000015, 0x00000026    ; 01e84: global_load_b32 v21, v[38:39], off
    dd 0xee05c07c, 0x00000016, 0x00000428    ; 01e90: global_load_b128 v[22:25], v[40:41], off offset:4
    dd 0xee05007c, 0x00000021, 0x0000002a    ; 01e9c: global_load_b32 v33, v[42:43], off
    dd 0xee05807c, 0x0000001e, 0x00001428    ; 01ea8: global_load_b96 v[30:32], v[40:41], off offset:20
    dd 0xd652002c, 0x0449051a    ; 01eb4: v_lshl_add_u64 v[44:45], v[26:27], 2, v[18:19]
    dd 0xbf850001    ; 01ebc: s_clause 0x1
    dd 0xee05c07c, 0x0000001a, 0x0000042c    ; 01ec0: global_load_b128 v[26:29], v[44:45], off offset:4
    dd 0xee05807c, 0x00000022, 0x0000142c    ; 01ecc: global_load_b96 v[34:36], v[44:45], off offset:20
    dd 0xbfc00005    ; 01ed8: s_wait_loadcnt 0x5
    dd 0xcf0c3115, 0x000a0115, 0x15000b25    ; 01edc: v_dual_mul_f32 v37, v21, v10 :: v_dual_mul_f32 v21, v21, v11
    dd 0xbfc00004    ; 01ee8: s_wait_loadcnt 0x4
    dd 0xc8c61716, 0x0b0a1516    ; 01eec: v_dual_mul_f32 v11, v22, v11 :: v_dual_mul_f32 v10, v22, v10
    dd 0xc8c61917, 0x2e2e1b18    ; 01ef4: v_dual_mul_f32 v46, v23, v12 :: v_dual_mul_f32 v47, v24, v13
    dd 0xc8c61918, 0x0c0c1b17    ; 01efc: v_dual_mul_f32 v12, v24, v12 :: v_dual_mul_f32 v13, v23, v13
    dd 0xbfc00002    ; 01f04: s_wait_loadcnt 0x2
    dd 0xc8c61d19, 0x17181f1e    ; 01f08: v_dual_mul_f32 v23, v25, v14 :: v_dual_mul_f32 v24, v30, v15
    dd 0xc8c61d1e, 0x0e0e1f19    ; 01f10: v_dual_mul_f32 v14, v30, v14 :: v_dual_mul_f32 v15, v25, v15
    dd 0xc8c6211f, 0x191e2320    ; 01f18: v_dual_mul_f32 v25, v31, v16 :: v_dual_mul_f32 v30, v32, v17
    dd 0xc8c62120, 0x1010231f    ; 01f20: v_dual_mul_f32 v16, v32, v16 :: v_dual_mul_f32 v17, v31, v17
    dd 0x08161725    ; 01f28: v_sub_f32_e32 v11, v37, v11
    dd 0x06141515    ; 01f2c: v_add_f32_e32 v10, v21, v10
    dd 0xc8c60521, 0x16200721    ; 01f30: v_dual_mul_f32 v22, v33, v2 :: v_dual_mul_f32 v33, v33, v3
    dd 0xbfc00001    ; 01f38: s_wait_loadcnt 0x1
    dd 0xc8c6071a, 0x0302051a    ; 01f3c: v_dual_mul_f32 v3, v26, v3 :: v_dual_mul_f32 v2, v26, v2
    dd 0xc9485f2e, 0x150c190d    ; 01f44: v_dual_sub_f32 v21, v46, v47 :: v_dual_add_f32 v12, v13, v12
    dd 0xc8c6091b, 0x0d1a0b1c    ; 01f4c: v_dual_mul_f32 v13, v27, v4 :: v_dual_mul_f32 v26, v28, v5
    dd 0xc8c6091c, 0x04040b1b    ; 01f54: v_dual_mul_f32 v4, v28, v4 :: v_dual_mul_f32 v5, v27, v5
    dd 0x082e3117    ; 01f5c: v_sub_f32_e32 v23, v23, v24
    dd 0xbfc00000    ; 01f60: s_wait_loadcnt 0x0
    dd 0xcf10310f, 0x000e0122, 0x1800070e    ; 01f64: v_dual_add_f32 v14, v15, v14 :: v_dual_mul_f32 v24, v34, v7
    dd 0xc8c60d1d, 0x0f060d22    ; 01f70: v_dual_mul_f32 v15, v29, v6 :: v_dual_mul_f32 v6, v34, v6
    dd 0x100e0f1d    ; 01f78: v_mul_f32_e32 v7, v29, v7
    dd 0x08323d19    ; 01f7c: v_sub_f32_e32 v25, v25, v30
    dd 0xc9062111, 0x101a1324    ; 01f80: v_dual_add_f32 v16, v17, v16 :: v_dual_mul_f32 v27, v36, v9
    dd 0xc8c61123, 0x11081124    ; 01f88: v_dual_mul_f32 v17, v35, v8 :: v_dual_mul_f32 v8, v36, v8
    dd 0x10121323    ; 01f90: v_mul_f32_e32 v9, v35, v9
    dd 0xd610001c, 0x0205210b    ; 01f94: v_bfe_u32 v28, v11, 16, 1
    dd 0xd610001d, 0x0205210a    ; 01f9c: v_bfe_u32 v29, v10, 16, 1
    dd 0xc9480716, 0x03020521    ; 01fa4: v_dual_sub_f32 v3, v22, v3 :: v_dual_add_f32 v2, v33, v2
    dd 0xd6100016, 0x02052115    ; 01fac: v_bfe_u32 v22, v21, 16, 1
    dd 0xd610001e, 0x0205210c    ; 01fb4: v_bfe_u32 v30, v12, 16, 1
    dd 0xcf14510d, 0x001a010f, 0x1800181a    ; 01fbc: v_dual_sub_f32 v26, v13, v26 :: v_dual_sub_f32 v24, v15, v24
    dd 0xcf104105, 0x00040107, 0x06000604    ; 01fc8: v_dual_add_f32 v4, v5, v4 :: v_dual_add_f32 v6, v7, v6
    dd 0xd6100005, 0x02052117    ; 01fd4: v_bfe_u32 v5, v23, 16, 1
    dd 0xd610000d, 0x0205210e    ; 01fdc: v_bfe_u32 v13, v14, 16, 1
    dd 0x06101109    ; 01fe4: v_add_f32_e32 v8, v9, v8
    dd 0xd6550009, 0x03fe390b, 0x00007fff    ; 01fe8: v_add3_u32 v9, v11, v28, 0x7fff
    dd 0x08223711    ; 01ff4: v_sub_f32_e32 v17, v17, v27
    dd 0xd655000b, 0x03fe3b0a, 0x00007fff    ; 01ff8: v_add3_u32 v11, v10, v29, 0x7fff
    dd 0xd6100007, 0x02052119    ; 02004: v_bfe_u32 v7, v25, 16, 1
    dd 0xd610000f, 0x02052110    ; 0200c: v_bfe_u32 v15, v16, 16, 1
    dd 0xd610001b, 0x02052103    ; 02014: v_bfe_u32 v27, v3, 16, 1
    dd 0xd610001c, 0x02052102    ; 0201c: v_bfe_u32 v28, v2, 16, 1
    dd 0xd6550015, 0x03fe2d15, 0x00007fff    ; 02024: v_add3_u32 v21, v21, v22, 0x7fff
    dd 0xd6550016, 0x03fe3d0c, 0x00007fff    ; 02030: v_add3_u32 v22, v12, v30, 0x7fff
    dd 0xd610001d, 0x0205211a    ; 0203c: v_bfe_u32 v29, v26, 16, 1
    dd 0xd610001e, 0x02052104    ; 02044: v_bfe_u32 v30, v4, 16, 1
    dd 0xd6550005, 0x03fe0b17, 0x00007fff    ; 0204c: v_add3_u32 v5, v23, v5, 0x7fff
    dd 0xd6550017, 0x03fe1b0e, 0x00007fff    ; 02058: v_add3_u32 v23, v14, v13, 0x7fff
    dd 0xd610001f, 0x02052118    ; 02064: v_bfe_u32 v31, v24, 16, 1
    dd 0xd6100020, 0x02052106    ; 0206c: v_bfe_u32 v32, v6, 16, 1
    dd 0x361412ff, 0xffff0000    ; 02074: v_and_b32_e32 v10, 0xffff0000, v9
    dd 0xd6100021, 0x02052111    ; 0207c: v_bfe_u32 v33, v17, 16, 1
    dd 0x361616ff, 0xffff0000    ; 02084: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0xd6100022, 0x02052108    ; 0208c: v_bfe_u32 v34, v8, 16, 1
    dd 0xd6550007, 0x03fe0f19, 0x00007fff    ; 02094: v_add3_u32 v7, v25, v7, 0x7fff
    dd 0xd6550019, 0x03fe1f10, 0x00007fff    ; 020a0: v_add3_u32 v25, v16, v15, 0x7fff
    dd 0xd6550003, 0x03fe3703, 0x00007fff    ; 020ac: v_add3_u32 v3, v3, v27, 0x7fff
    dd 0xd6550009, 0x03fe3902, 0x00007fff    ; 020b8: v_add3_u32 v9, v2, v28, 0x7fff
    dd 0x36182aff, 0xffff0000    ; 020c4: v_and_b32_e32 v12, 0xffff0000, v21
    dd 0x361a2cff, 0xffff0000    ; 020cc: v_and_b32_e32 v13, 0xffff0000, v22
    dd 0xd6550015, 0x03fe3b1a, 0x00007fff    ; 020d4: v_add3_u32 v21, v26, v29, 0x7fff
    dd 0xd6550016, 0x03fe3d04, 0x00007fff    ; 020e0: v_add3_u32 v22, v4, v30, 0x7fff
    dd 0x361e2eff, 0xffff0000    ; 020ec: v_and_b32_e32 v15, 0xffff0000, v23
    dd 0xd6550017, 0x03fe3f18, 0x00007fff    ; 020f4: v_add3_u32 v23, v24, v31, 0x7fff
    dd 0xd6550018, 0x03fe4106, 0x00007fff    ; 02100: v_add3_u32 v24, v6, v32, 0x7fff
    dd 0xd6550011, 0x03fe4311, 0x00007fff    ; 0210c: v_add3_u32 v17, v17, v33, 0x7fff
    dd 0xd655001a, 0x03fe4508, 0x00007fff    ; 02118: v_add3_u32 v26, v8, v34, 0x7fff
    dd 0x361c0aff, 0xffff0000    ; 02124: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x36200eff, 0xffff0000    ; 0212c: v_and_b32_e32 v16, 0xffff0000, v7
    dd 0x360406ff, 0xffff0000    ; 02134: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x360612ff, 0xffff0000    ; 0213c: v_and_b32_e32 v3, 0xffff0000, v9
    dd 0x36082aff, 0xffff0000    ; 02144: v_and_b32_e32 v4, 0xffff0000, v21
    dd 0x360a2cff, 0xffff0000    ; 0214c: v_and_b32_e32 v5, 0xffff0000, v22
    dd 0x360c2eff, 0xffff0000    ; 02154: v_and_b32_e32 v6, 0xffff0000, v23
    dd 0x360e30ff, 0xffff0000    ; 0215c: v_and_b32_e32 v7, 0xffff0000, v24
    dd 0x361022ff, 0xffff0000    ; 02164: v_and_b32_e32 v8, 0xffff0000, v17
    dd 0x361234ff, 0xffff0000    ; 0216c: v_and_b32_e32 v9, 0xffff0000, v26
    dd 0x362232ff, 0xffff0000    ; 02174: v_and_b32_e32 v17, 0xffff0000, v25
    dd 0xd62a0515, 0x0409010a    ; 0217c: v_max3_num_f32 v21, |v10|, 0, |v2|
    dd 0x7f323880    ; 02184: v_mov_b16_e32 v25.h, 0
    dd 0xbe8700ff, 0xc3e00000    ; 02188: s_mov_b32 s7, 0xc3e00000
    dd 0xbf870112    ; 02190: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0615, 0x040e1715    ; 02194: v_max3_num_f32 v21, v21, |v11|, |v3|
    dd 0xd644001a, 0x03fe3319, 0x07060302    ; 0219c: v_perm_b32 v26, v25, v25, 0x7060302
    dd 0xbf870242    ; 021a8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xd62a0615, 0x04121915    ; 021ac: v_max3_num_f32 v21, v21, |v12|, |v4|
    dd 0xd644001b, 0x03fe3319, 0x07060302    ; 021b4: v_perm_b32 v27, v25, v25, 0x7060302
    dd 0xd6440018, 0x03fe3319, 0x07060302    ; 021c0: v_perm_b32 v24, v25, v25, 0x7060302
    dd 0x7e323999    ; 021cc: v_mov_b16_e32 v25.l, v25.h
    dd 0xd62a0615, 0x04161b15    ; 021d0: v_max3_num_f32 v21, v21, |v13|, |v5|
    dd 0xbf870091    ; 021d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0615, 0x041a1d15    ; 021dc: v_max3_num_f32 v21, v21, |v14|, |v6|
    dd 0xd62a0615, 0x041e1f15    ; 021e4: v_max3_num_f32 v21, v21, |v15|, |v7|
    dd 0xbf870091    ; 021ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0615, 0x04222115    ; 021f0: v_max3_num_f32 v21, v21, |v16|, |v8|
    dd 0xd62a0615, 0x04262315    ; 021f8: v_max3_num_f32 v21, v21, |v17|, |v9|
    dd 0xbf870091    ; 02200: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6730016, 0x02812115    ; 02204: v_permlane_xor_b32 v22, v21, 16, 32
    dd 0xd62a0015, 0x03fe2d15, 0x38d1b717    ; 0220c: v_max3_num_f32 v21, v21, v22, 0x38d1b717
    dd 0xbf870091    ; 02218: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x102a2aff, 0x3b124925    ; 0221c: v_mul_f32_e32 v21, 0x3b124925, v21
    dd 0x4a2e2aff, 0x007fffff    ; 02224: v_add_nc_u32_e32 v23, 0x7fffff, v21
    dd 0xd60b0015, 0x0019ffe3, 0x00000090    ; 0222c: v_mad_u32_u24 v21, v227, 0x90, s6
    dd 0xbe8800ff, 0xff800000    ; 02238: s_mov_b32 s8, 0xff800000
    dd 0xbf870481    ; 02240: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf412115, 0x00140008, 0x16401715    ; 02244: v_dual_add_nc_u32 v21, v21, v20 :: v_dual_bitop2_b32 v22, s8, v23 bitop3:0x40
    dd 0xbf870091    ; 02250: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c2c2cff, 0x7f000000    ; 02254: v_sub_nc_u32_e32 v22, 0x7f000000, v22
    dd 0xc8c62d11, 0x11022d02    ; 0225c: v_dual_mul_f32 v17, v17, v22 :: v_dual_mul_f32 v2, v2, v22
    dd 0xc8c62d03, 0x03042d04    ; 02264: v_dual_mul_f32 v3, v3, v22 :: v_dual_mul_f32 v4, v4, v22
    dd 0xc8c62d0a, 0x0a0a2d0b    ; 0226c: v_dual_mul_f32 v10, v10, v22 :: v_dual_mul_f32 v11, v11, v22
    dd 0xc8c62d0c, 0x0c0c2d0d    ; 02274: v_dual_mul_f32 v12, v12, v22 :: v_dual_mul_f32 v13, v13, v22
    dd 0xc8c62d0e, 0x0e0e2d0f    ; 0227c: v_dual_mul_f32 v14, v14, v22 :: v_dual_mul_f32 v15, v15, v22
    dd 0xc8c62d10, 0x10042d05    ; 02284: v_dual_mul_f32 v16, v16, v22 :: v_dual_mul_f32 v5, v5, v22
    dd 0xc8c62d06, 0x06062d07    ; 0228c: v_dual_mul_f32 v6, v6, v22 :: v_dual_mul_f32 v7, v7, v22
    dd 0xc8c62d08, 0x08082d09    ; 02294: v_dual_mul_f32 v8, v8, v22 :: v_dual_mul_f32 v9, v9, v22
    dd 0xd6310002, 0x03fc0f02, 0x43e00000    ; 0229c: v_med3_num_f32 v2, v2, s7, 0x43e00000
    dd 0xd6310003, 0x03fc0f03, 0x43e00000    ; 022a8: v_med3_num_f32 v3, v3, s7, 0x43e00000
    dd 0xd631000a, 0x03fc0f0a, 0x43e00000    ; 022b4: v_med3_num_f32 v10, v10, s7, 0x43e00000
    dd 0xd631000b, 0x03fc0f0b, 0x43e00000    ; 022c0: v_med3_num_f32 v11, v11, s7, 0x43e00000
    dd 0xd631000c, 0x03fc0f0c, 0x43e00000    ; 022cc: v_med3_num_f32 v12, v12, s7, 0x43e00000
    dd 0xd631000d, 0x03fc0f0d, 0x43e00000    ; 022d8: v_med3_num_f32 v13, v13, s7, 0x43e00000
    dd 0xd631000e, 0x03fc0f0e, 0x43e00000    ; 022e4: v_med3_num_f32 v14, v14, s7, 0x43e00000
    dd 0xd631000f, 0x03fc0f0f, 0x43e00000    ; 022f0: v_med3_num_f32 v15, v15, s7, 0x43e00000
    dd 0xd6310010, 0x03fc0f10, 0x43e00000    ; 022fc: v_med3_num_f32 v16, v16, s7, 0x43e00000
    dd 0xd6310011, 0x03fc0f11, 0x43e00000    ; 02308: v_med3_num_f32 v17, v17, s7, 0x43e00000
    dd 0xd6310004, 0x03fc0f04, 0x43e00000    ; 02314: v_med3_num_f32 v4, v4, s7, 0x43e00000
    dd 0xd6310005, 0x03fc0f05, 0x43e00000    ; 02320: v_med3_num_f32 v5, v5, s7, 0x43e00000
    dd 0xd6310006, 0x03fc0f06, 0x43e00000    ; 0232c: v_med3_num_f32 v6, v6, s7, 0x43e00000
    dd 0xd6310007, 0x03fc0f07, 0x43e00000    ; 02338: v_med3_num_f32 v7, v7, s7, 0x43e00000
    dd 0xd6310008, 0x03fc0f08, 0x43e00000    ; 02344: v_med3_num_f32 v8, v8, s7, 0x43e00000
    dd 0xd7690018, 0x02020702    ; 02350: v_cvt_pk_fp8_f32 v24.l, v2, v3
    dd 0x4a042aff, 0x00000800    ; 02358: v_add_nc_u32_e32 v2, 0x800, v21
    dd 0xd6310009, 0x03fc0f09, 0x43e00000    ; 02360: v_med3_num_f32 v9, v9, s7, 0x43e00000
    dd 0xd769001a, 0x0202170a    ; 0236c: v_cvt_pk_fp8_f32 v26.l, v10, v11
    dd 0xd769401a, 0x02021b0c    ; 02374: v_cvt_pk_fp8_f32 v26.h, v12, v13 op_sel:[0,0,1]
    dd 0xd769001b, 0x02021f0e    ; 0237c: v_cvt_pk_fp8_f32 v27.l, v14, v15
    dd 0xd769401b, 0x02022310    ; 02384: v_cvt_pk_fp8_f32 v27.h, v16, v17 op_sel:[0,0,1]
    dd 0xd7694018, 0x02020b04    ; 0238c: v_cvt_pk_fp8_f32 v24.h, v4, v5 op_sel:[0,0,1]
    dd 0xd7690019, 0x02020f06    ; 02394: v_cvt_pk_fp8_f32 v25.l, v6, v7
    dd 0xd7694019, 0x02021308    ; 0239c: v_cvt_pk_fp8_f32 v25.h, v8, v9 op_sel:[0,0,1]
    dd 0xd6560016, 0x001505e3    ; 023a4: v_lshl_or_b32 v22, v227, 2, s5
    dd 0xd9382220, 0x00181a02    ; 023ac: ds_store_2addr_b64 v2, v[26:27], v[24:25] offset0:32 offset1:34
    dd 0xbe87206a    ; 023b4: s_and_saveexec_b32 s7, vcc_lo
    dd 0x32042e97    ; 023b8: v_lshrrev_b32_e32 v2, 23, v23
    dd 0xd8784840, 0x00000216    ; 023bc: ds_store_b8 v22, v2 offset:18496
    dd 0x8c7e077e    ; 023c4: s_or_b32 exec_lo, exec_lo, s7
    dd 0xd6100002, 0x020521aa    ; 023c8: v_bfe_u32 v2, v170, 16, 1
    dd 0xd6100003, 0x020521a2    ; 023d0: v_bfe_u32 v3, v162, 16, 1
    dd 0xd6100004, 0x020521ab    ; 023d8: v_bfe_u32 v4, v171, 16, 1
    dd 0xd6100005, 0x020521a3    ; 023e0: v_bfe_u32 v5, v163, 16, 1
    dd 0xd6100006, 0x020521ac    ; 023e8: v_bfe_u32 v6, v172, 16, 1
    dd 0xd6100007, 0x020521a4    ; 023f0: v_bfe_u32 v7, v164, 16, 1
    dd 0xd6550002, 0x03fe05aa, 0x00007fff    ; 023f8: v_add3_u32 v2, v170, v2, 0x7fff
    dd 0xd6550003, 0x03fe07a2, 0x00007fff    ; 02404: v_add3_u32 v3, v162, v3, 0x7fff
    dd 0xd6550004, 0x03fe09ab, 0x00007fff    ; 02410: v_add3_u32 v4, v171, v4, 0x7fff
    dd 0xd6550005, 0x03fe0ba3, 0x00007fff    ; 0241c: v_add3_u32 v5, v163, v5, 0x7fff
    dd 0xd6550006, 0x03fe0dac, 0x00007fff    ; 02428: v_add3_u32 v6, v172, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fa4, 0x00007fff    ; 02434: v_add3_u32 v7, v164, v7, 0x7fff
    dd 0x361404ff, 0xffff0000    ; 02440: v_and_b32_e32 v10, 0xffff0000, v2
    dd 0x360406ff, 0xffff0000    ; 02448: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x361608ff, 0xffff0000    ; 02450: v_and_b32_e32 v11, 0xffff0000, v4
    dd 0x36060aff, 0xffff0000    ; 02458: v_and_b32_e32 v3, 0xffff0000, v5
    dd 0x36180cff, 0xffff0000    ; 02460: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0x36080eff, 0xffff0000    ; 02468: v_and_b32_e32 v4, 0xffff0000, v7
    dd 0xd6100005, 0x020521ad    ; 02470: v_bfe_u32 v5, v173, 16, 1
    dd 0xd6100006, 0x020521a5    ; 02478: v_bfe_u32 v6, v165, 16, 1
    dd 0xd6100007, 0x020521ae    ; 02480: v_bfe_u32 v7, v174, 16, 1
    dd 0xd6100008, 0x020521a6    ; 02488: v_bfe_u32 v8, v166, 16, 1
    dd 0xd6100009, 0x020521af    ; 02490: v_bfe_u32 v9, v175, 16, 1
    dd 0xd6550005, 0x03fe0bad, 0x00007fff    ; 02498: v_add3_u32 v5, v173, v5, 0x7fff
    dd 0xd6550006, 0x03fe0da5, 0x00007fff    ; 024a4: v_add3_u32 v6, v165, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fae, 0x00007fff    ; 024b0: v_add3_u32 v7, v174, v7, 0x7fff
    dd 0xd6550008, 0x03fe11a6, 0x00007fff    ; 024bc: v_add3_u32 v8, v166, v8, 0x7fff
    dd 0xd6550009, 0x03fe13af, 0x00007fff    ; 024c8: v_add3_u32 v9, v175, v9, 0x7fff
    dd 0x361a0aff, 0xffff0000    ; 024d4: v_and_b32_e32 v13, 0xffff0000, v5
    dd 0x360a0cff, 0xffff0000    ; 024dc: v_and_b32_e32 v5, 0xffff0000, v6
    dd 0x361c0eff, 0xffff0000    ; 024e4: v_and_b32_e32 v14, 0xffff0000, v7
    dd 0x360c10ff, 0xffff0000    ; 024ec: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0x361e12ff, 0xffff0000    ; 024f4: v_and_b32_e32 v15, 0xffff0000, v9
    dd 0xd6100007, 0x020521a7    ; 024fc: v_bfe_u32 v7, v167, 16, 1
    dd 0xd6100008, 0x020521b0    ; 02504: v_bfe_u32 v8, v176, 16, 1
    dd 0xd6100009, 0x020521a8    ; 0250c: v_bfe_u32 v9, v168, 16, 1
    dd 0xd6100010, 0x020521b1    ; 02514: v_bfe_u32 v16, v177, 16, 1
    dd 0xd6100011, 0x020521a9    ; 0251c: v_bfe_u32 v17, v169, 16, 1
    dd 0xd6550007, 0x03fe0fa7, 0x00007fff    ; 02524: v_add3_u32 v7, v167, v7, 0x7fff
    dd 0xd6550008, 0x03fe11b0, 0x00007fff    ; 02530: v_add3_u32 v8, v176, v8, 0x7fff
    dd 0xd6550009, 0x03fe13a8, 0x00007fff    ; 0253c: v_add3_u32 v9, v168, v9, 0x7fff
    dd 0xd6550017, 0x03fe21b1, 0x00007fff    ; 02548: v_add3_u32 v23, v177, v16, 0x7fff
    dd 0xd6550018, 0x03fe23a9, 0x00007fff    ; 02554: v_add3_u32 v24, v169, v17, 0x7fff
    dd 0x360e0eff, 0xffff0000    ; 02560: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x362010ff, 0xffff0000    ; 02568: v_and_b32_e32 v16, 0xffff0000, v8
    dd 0x361012ff, 0xffff0000    ; 02570: v_and_b32_e32 v8, 0xffff0000, v9
    dd 0x36222eff, 0xffff0000    ; 02578: v_and_b32_e32 v17, 0xffff0000, v23
    dd 0x361230ff, 0xffff0000    ; 02580: v_and_b32_e32 v9, 0xffff0000, v24
    dd 0x8b077e03    ; 02588: s_and_b32 s7, s3, exec_lo
    dd 0xbfa100d9    ; 0258c: s_cbranch_scc0 217
    dd 0x8107a002    ; 02590: s_add_co_i32 s7, s2, 32
    dd 0xbf870499    ; 02594: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x9307ff07, 0x00040005    ; 02598: s_bfe_u32 s7, s7, 0x40005
    dd 0xbf0a8e07    ; 025a0: s_cmp_lt_u32 s7, 14
    dd 0xbfa200d3    ; 025a4: s_cbranch_scc1 211
    dd 0x84078407    ; 025a8: s_lshl_b32 s7, s7, 4
    dd 0xbf870099    ; 025ac: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd647001c, 0x02060207    ; 025b0: v_add_lshl_u32 v28, s7, v1, 1
    dd 0xcf216080, 0x0000009f, 0x19001c1d    ; 025b8: v_dual_mov_b32 v29, 0 :: v_dual_ashrrev_i32 v25, 31, v28
    dd 0x7e30031c    ; 025c4: v_mov_b32_e32 v24, v28
    dd 0xbf8701a2    ; 025c8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6520028, 0x0449051c    ; 025cc: v_lshl_add_u64 v[40:41], v[28:29], 2, v[18:19]
    dd 0x4a383890    ; 025d4: v_add_nc_u32_e32 v28, 16, v28
    dd 0xd652002a, 0x04490518    ; 025d8: v_lshl_add_u64 v[42:43], v[24:25], 2, v[18:19]
    dd 0xbf870002    ; 025e0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd652002c, 0x0449051c    ; 025e4: v_lshl_add_u64 v[44:45], v[28:29], 2, v[18:19]
    dd 0x343a389f    ; 025ec: v_ashrrev_i32_e32 v29, 31, v28
    dd 0xbf850003    ; 025f0: s_clause 0x3
    dd 0xee05007c, 0x00000017, 0x00000028    ; 025f4: global_load_b32 v23, v[40:41], off
    dd 0xee05c07c, 0x00000018, 0x0000042a    ; 02600: global_load_b128 v[24:27], v[42:43], off offset:4
    dd 0xee05007c, 0x00000023, 0x0000002c    ; 0260c: global_load_b32 v35, v[44:45], off
    dd 0xee05807c, 0x00000020, 0x0000142a    ; 02618: global_load_b96 v[32:34], v[42:43], off offset:20
    dd 0xd6520012, 0x0449051c    ; 02624: v_lshl_add_u64 v[18:19], v[28:29], 2, v[18:19]
    dd 0xbf850001    ; 0262c: s_clause 0x1
    dd 0xee05c07c, 0x0000001c, 0x00000412    ; 02630: global_load_b128 v[28:31], v[18:19], off offset:4
    dd 0xee05807c, 0x00000024, 0x00001412    ; 0263c: global_load_b96 v[36:38], v[18:19], off offset:20
    dd 0xbfc00005    ; 02648: s_wait_loadcnt 0x5
    dd 0xcf0c3117, 0x000a0117, 0x17000b27    ; 0264c: v_dual_mul_f32 v39, v23, v10 :: v_dual_mul_f32 v23, v23, v11
    dd 0xbfc00004    ; 02658: s_wait_loadcnt 0x4
    dd 0xc8c61718, 0x0b0a1518    ; 0265c: v_dual_mul_f32 v11, v24, v11 :: v_dual_mul_f32 v10, v24, v10
    dd 0xc8c61919, 0x2e2e1b1a    ; 02664: v_dual_mul_f32 v46, v25, v12 :: v_dual_mul_f32 v47, v26, v13
    dd 0xc8c6191a, 0x0c0c1b19    ; 0266c: v_dual_mul_f32 v12, v26, v12 :: v_dual_mul_f32 v13, v25, v13
    dd 0xbfc00002    ; 02674: s_wait_loadcnt 0x2
    dd 0xc8c61d1b, 0x191a1f20    ; 02678: v_dual_mul_f32 v25, v27, v14 :: v_dual_mul_f32 v26, v32, v15
    dd 0xc8c61d20, 0x0e0e1f1b    ; 02680: v_dual_mul_f32 v14, v32, v14 :: v_dual_mul_f32 v15, v27, v15
    dd 0xc8c62121, 0x1b202322    ; 02688: v_dual_mul_f32 v27, v33, v16 :: v_dual_mul_f32 v32, v34, v17
    dd 0xc8c62122, 0x10102321    ; 02690: v_dual_mul_f32 v16, v34, v16 :: v_dual_mul_f32 v17, v33, v17
    dd 0x08161727    ; 02698: v_sub_f32_e32 v11, v39, v11
    dd 0x06141517    ; 0269c: v_add_f32_e32 v10, v23, v10
    dd 0xc8c60523, 0x18220723    ; 026a0: v_dual_mul_f32 v24, v35, v2 :: v_dual_mul_f32 v35, v35, v3
    dd 0xbfc00001    ; 026a8: s_wait_loadcnt 0x1
    dd 0xc8c6071c, 0x0302051c    ; 026ac: v_dual_mul_f32 v3, v28, v3 :: v_dual_mul_f32 v2, v28, v2
    dd 0xc9485f2e, 0x170c190d    ; 026b4: v_dual_sub_f32 v23, v46, v47 :: v_dual_add_f32 v12, v13, v12
    dd 0xc8c6091d, 0x0d1c0b1e    ; 026bc: v_dual_mul_f32 v13, v29, v4 :: v_dual_mul_f32 v28, v30, v5
    dd 0xc8c6091e, 0x04040b1d    ; 026c4: v_dual_mul_f32 v4, v30, v4 :: v_dual_mul_f32 v5, v29, v5
    dd 0xbfc00000    ; 026cc: s_wait_loadcnt 0x0
    dd 0xc9463519, 0x191a0f24    ; 026d0: v_dual_sub_f32 v25, v25, v26 :: v_dual_mul_f32 v26, v36, v7
    dd 0xcf10410f, 0x000e0111, 0x1000100e    ; 026d8: v_dual_add_f32 v14, v15, v14 :: v_dual_add_f32 v16, v17, v16
    dd 0xc8c60d1f, 0x0f060d24    ; 026e4: v_dual_mul_f32 v15, v31, v6 :: v_dual_mul_f32 v6, v36, v6
    dd 0xcf0c311f, 0x00070125, 0x11000807    ; 026ec: v_dual_mul_f32 v7, v31, v7 :: v_dual_mul_f32 v17, v37, v8
    dd 0xcf14311b, 0x00200126, 0x1d00091b    ; 026f8: v_dual_sub_f32 v27, v27, v32 :: v_dual_mul_f32 v29, v38, v9
    dd 0xc8c61126, 0x08081325    ; 02704: v_dual_mul_f32 v8, v38, v8 :: v_dual_mul_f32 v9, v37, v9
    dd 0xd610001e, 0x0205210b    ; 0270c: v_bfe_u32 v30, v11, 16, 1
    dd 0xd610001f, 0x0205210a    ; 02714: v_bfe_u32 v31, v10, 16, 1
    dd 0xc9480718, 0x03020523    ; 0271c: v_dual_sub_f32 v3, v24, v3 :: v_dual_add_f32 v2, v35, v2
    dd 0xd6100018, 0x02052117    ; 02724: v_bfe_u32 v24, v23, 16, 1
    dd 0xd6100020, 0x0205210c    ; 0272c: v_bfe_u32 v32, v12, 16, 1
    dd 0xcf14510d, 0x001c010f, 0x1a001a1c    ; 02734: v_dual_sub_f32 v28, v13, v28 :: v_dual_sub_f32 v26, v15, v26
    dd 0xcf104105, 0x00040107, 0x06000604    ; 02740: v_dual_add_f32 v4, v5, v4 :: v_dual_add_f32 v6, v7, v6
    dd 0xd6100005, 0x02052119    ; 0274c: v_bfe_u32 v5, v25, 16, 1
    dd 0xd610000d, 0x0205210e    ; 02754: v_bfe_u32 v13, v14, 16, 1
    dd 0x06101109    ; 0275c: v_add_f32_e32 v8, v9, v8
    dd 0xd6550009, 0x03fe3d0b, 0x00007fff    ; 02760: v_add3_u32 v9, v11, v30, 0x7fff
    dd 0xd655000b, 0x03fe3f0a, 0x00007fff    ; 0276c: v_add3_u32 v11, v10, v31, 0x7fff
    dd 0x08223b11    ; 02778: v_sub_f32_e32 v17, v17, v29
    dd 0xd6100007, 0x0205211b    ; 0277c: v_bfe_u32 v7, v27, 16, 1
    dd 0xd610000f, 0x02052110    ; 02784: v_bfe_u32 v15, v16, 16, 1
    dd 0xd610001d, 0x02052103    ; 0278c: v_bfe_u32 v29, v3, 16, 1
    dd 0xd610001e, 0x02052102    ; 02794: v_bfe_u32 v30, v2, 16, 1
    dd 0xd6550017, 0x03fe3117, 0x00007fff    ; 0279c: v_add3_u32 v23, v23, v24, 0x7fff
    dd 0xd6550018, 0x03fe410c, 0x00007fff    ; 027a8: v_add3_u32 v24, v12, v32, 0x7fff
    dd 0xd610001f, 0x0205211c    ; 027b4: v_bfe_u32 v31, v28, 16, 1
    dd 0xd6100020, 0x02052104    ; 027bc: v_bfe_u32 v32, v4, 16, 1
    dd 0xd6550005, 0x03fe0b19, 0x00007fff    ; 027c4: v_add3_u32 v5, v25, v5, 0x7fff
    dd 0xd6550019, 0x03fe1b0e, 0x00007fff    ; 027d0: v_add3_u32 v25, v14, v13, 0x7fff
    dd 0xd6100021, 0x0205211a    ; 027dc: v_bfe_u32 v33, v26, 16, 1
    dd 0xd6100022, 0x02052106    ; 027e4: v_bfe_u32 v34, v6, 16, 1
    dd 0x361412ff, 0xffff0000    ; 027ec: v_and_b32_e32 v10, 0xffff0000, v9
    dd 0xd6100024, 0x02052108    ; 027f4: v_bfe_u32 v36, v8, 16, 1
    dd 0x361616ff, 0xffff0000    ; 027fc: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0xd6100023, 0x02052111    ; 02804: v_bfe_u32 v35, v17, 16, 1
    dd 0xd6550007, 0x03fe0f1b, 0x00007fff    ; 0280c: v_add3_u32 v7, v27, v7, 0x7fff
    dd 0xd655001b, 0x03fe1f10, 0x00007fff    ; 02818: v_add3_u32 v27, v16, v15, 0x7fff
    dd 0xd6550003, 0x03fe3b03, 0x00007fff    ; 02824: v_add3_u32 v3, v3, v29, 0x7fff
    dd 0xd6550009, 0x03fe3d02, 0x00007fff    ; 02830: v_add3_u32 v9, v2, v30, 0x7fff
    dd 0x36182eff, 0xffff0000    ; 0283c: v_and_b32_e32 v12, 0xffff0000, v23
    dd 0x361a30ff, 0xffff0000    ; 02844: v_and_b32_e32 v13, 0xffff0000, v24
    dd 0xd6550017, 0x03fe3f1c, 0x00007fff    ; 0284c: v_add3_u32 v23, v28, v31, 0x7fff
    dd 0xd6550018, 0x03fe4104, 0x00007fff    ; 02858: v_add3_u32 v24, v4, v32, 0x7fff
    dd 0x361e32ff, 0xffff0000    ; 02864: v_and_b32_e32 v15, 0xffff0000, v25
    dd 0xd6550019, 0x03fe431a, 0x00007fff    ; 0286c: v_add3_u32 v25, v26, v33, 0x7fff
    dd 0xd655001a, 0x03fe4506, 0x00007fff    ; 02878: v_add3_u32 v26, v6, v34, 0x7fff
    dd 0xd6550011, 0x03fe4711, 0x00007fff    ; 02884: v_add3_u32 v17, v17, v35, 0x7fff
    dd 0xd655001c, 0x03fe4908, 0x00007fff    ; 02890: v_add3_u32 v28, v8, v36, 0x7fff
    dd 0x361c0aff, 0xffff0000    ; 0289c: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x36200eff, 0xffff0000    ; 028a4: v_and_b32_e32 v16, 0xffff0000, v7
    dd 0x360406ff, 0xffff0000    ; 028ac: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x360612ff, 0xffff0000    ; 028b4: v_and_b32_e32 v3, 0xffff0000, v9
    dd 0x36082eff, 0xffff0000    ; 028bc: v_and_b32_e32 v4, 0xffff0000, v23
    dd 0x360a30ff, 0xffff0000    ; 028c4: v_and_b32_e32 v5, 0xffff0000, v24
    dd 0x360c32ff, 0xffff0000    ; 028cc: v_and_b32_e32 v6, 0xffff0000, v25
    dd 0x360e34ff, 0xffff0000    ; 028d4: v_and_b32_e32 v7, 0xffff0000, v26
    dd 0x361022ff, 0xffff0000    ; 028dc: v_and_b32_e32 v8, 0xffff0000, v17
    dd 0x361238ff, 0xffff0000    ; 028e4: v_and_b32_e32 v9, 0xffff0000, v28
    dd 0x362236ff, 0xffff0000    ; 028ec: v_and_b32_e32 v17, 0xffff0000, v27
    dd 0xd62a0512, 0x0409010a    ; 028f4: v_max3_num_f32 v18, |v10|, 0, |v2|
    dd 0x7f323880    ; 028fc: v_mov_b16_e32 v25.h, 0
    dd 0xbe8700ff, 0xc3e00000    ; 02900: s_mov_b32 s7, 0xc3e00000
    dd 0xbf870112    ; 02908: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0612, 0x040e1712    ; 0290c: v_max3_num_f32 v18, v18, |v11|, |v3|
    dd 0xd644001a, 0x03fe3319, 0x07060302    ; 02914: v_perm_b32 v26, v25, v25, 0x7060302
    dd 0xd644001b, 0x03fe3319, 0x07060302    ; 02920: v_perm_b32 v27, v25, v25, 0x7060302
    dd 0xbf8701b3    ; 0292c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd62a0612, 0x04121912    ; 02930: v_max3_num_f32 v18, v18, |v12|, |v4|
    dd 0xd6440018, 0x03fe3319, 0x07060302    ; 02938: v_perm_b32 v24, v25, v25, 0x7060302
    dd 0x7e323999    ; 02944: v_mov_b16_e32 v25.l, v25.h
    dd 0xd62a0612, 0x04161b12    ; 02948: v_max3_num_f32 v18, v18, |v13|, |v5|
    dd 0xbf870091    ; 02950: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0612, 0x041a1d12    ; 02954: v_max3_num_f32 v18, v18, |v14|, |v6|
    dd 0xd62a0612, 0x041e1f12    ; 0295c: v_max3_num_f32 v18, v18, |v15|, |v7|
    dd 0xbf870091    ; 02964: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0612, 0x04222112    ; 02968: v_max3_num_f32 v18, v18, |v16|, |v8|
    dd 0xd62a0612, 0x04262312    ; 02970: v_max3_num_f32 v18, v18, |v17|, |v9|
    dd 0xbf870091    ; 02978: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6730013, 0x02812112    ; 0297c: v_permlane_xor_b32 v19, v18, 16, 32
    dd 0xd62a0012, 0x03fe2712, 0x38d1b717    ; 02984: v_max3_num_f32 v18, v18, v19, 0x38d1b717
    dd 0xbf870091    ; 02990: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x102424ff, 0x3b124925    ; 02994: v_mul_f32_e32 v18, 0x3b124925, v18
    dd 0x4a2424ff, 0x007fffff    ; 0299c: v_add_nc_u32_e32 v18, 0x7fffff, v18
    dd 0xbf870091    ; 029a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362624ff, 0xff800000    ; 029a8: v_and_b32_e32 v19, 0xff800000, v18
    dd 0x4c2626ff, 0x7f000000    ; 029b0: v_sub_nc_u32_e32 v19, 0x7f000000, v19
    dd 0xbf870001    ; 029b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xc8c6270a, 0x0a0a270b    ; 029bc: v_dual_mul_f32 v10, v10, v19 :: v_dual_mul_f32 v11, v11, v19
    dd 0xc8c6270c, 0x0c0c270d    ; 029c4: v_dual_mul_f32 v12, v12, v19 :: v_dual_mul_f32 v13, v13, v19
    dd 0xc8c6270e, 0x0e0e270f    ; 029cc: v_dual_mul_f32 v14, v14, v19 :: v_dual_mul_f32 v15, v15, v19
    dd 0xc8c62710, 0x10102711    ; 029d4: v_dual_mul_f32 v16, v16, v19 :: v_dual_mul_f32 v17, v17, v19
    dd 0xc8c62702, 0x02022703    ; 029dc: v_dual_mul_f32 v2, v2, v19 :: v_dual_mul_f32 v3, v3, v19
    dd 0xc8c62704, 0x04042705    ; 029e4: v_dual_mul_f32 v4, v4, v19 :: v_dual_mul_f32 v5, v5, v19
    dd 0xc8c62706, 0x06062707    ; 029ec: v_dual_mul_f32 v6, v6, v19 :: v_dual_mul_f32 v7, v7, v19
    dd 0xc8c62708, 0x08082709    ; 029f4: v_dual_mul_f32 v8, v8, v19 :: v_dual_mul_f32 v9, v9, v19
    dd 0xd631000a, 0x03fc0f0a, 0x43e00000    ; 029fc: v_med3_num_f32 v10, v10, s7, 0x43e00000
    dd 0xd631000b, 0x03fc0f0b, 0x43e00000    ; 02a08: v_med3_num_f32 v11, v11, s7, 0x43e00000
    dd 0xd631000c, 0x03fc0f0c, 0x43e00000    ; 02a14: v_med3_num_f32 v12, v12, s7, 0x43e00000
    dd 0xd631000d, 0x03fc0f0d, 0x43e00000    ; 02a20: v_med3_num_f32 v13, v13, s7, 0x43e00000
    dd 0xd631000e, 0x03fc0f0e, 0x43e00000    ; 02a2c: v_med3_num_f32 v14, v14, s7, 0x43e00000
    dd 0xd631000f, 0x03fc0f0f, 0x43e00000    ; 02a38: v_med3_num_f32 v15, v15, s7, 0x43e00000
    dd 0xd6310010, 0x03fc0f10, 0x43e00000    ; 02a44: v_med3_num_f32 v16, v16, s7, 0x43e00000
    dd 0xd6310011, 0x03fc0f11, 0x43e00000    ; 02a50: v_med3_num_f32 v17, v17, s7, 0x43e00000
    dd 0xd6310002, 0x03fc0f02, 0x43e00000    ; 02a5c: v_med3_num_f32 v2, v2, s7, 0x43e00000
    dd 0xd6310003, 0x03fc0f03, 0x43e00000    ; 02a68: v_med3_num_f32 v3, v3, s7, 0x43e00000
    dd 0xd6310004, 0x03fc0f04, 0x43e00000    ; 02a74: v_med3_num_f32 v4, v4, s7, 0x43e00000
    dd 0xd6310005, 0x03fc0f05, 0x43e00000    ; 02a80: v_med3_num_f32 v5, v5, s7, 0x43e00000
    dd 0xd6310006, 0x03fc0f06, 0x43e00000    ; 02a8c: v_med3_num_f32 v6, v6, s7, 0x43e00000
    dd 0xd6310007, 0x03fc0f07, 0x43e00000    ; 02a98: v_med3_num_f32 v7, v7, s7, 0x43e00000
    dd 0xd6310008, 0x03fc0f08, 0x43e00000    ; 02aa4: v_med3_num_f32 v8, v8, s7, 0x43e00000
    dd 0xd6310009, 0x03fc0f09, 0x43e00000    ; 02ab0: v_med3_num_f32 v9, v9, s7, 0x43e00000
    dd 0xd769001a, 0x0202170a    ; 02abc: v_cvt_pk_fp8_f32 v26.l, v10, v11
    dd 0xd769401a, 0x02021b0c    ; 02ac4: v_cvt_pk_fp8_f32 v26.h, v12, v13 op_sel:[0,0,1]
    dd 0xd769001b, 0x02021f0e    ; 02acc: v_cvt_pk_fp8_f32 v27.l, v14, v15
    dd 0xd769401b, 0x02022310    ; 02ad4: v_cvt_pk_fp8_f32 v27.h, v16, v17 op_sel:[0,0,1]
    dd 0xd7690018, 0x02020702    ; 02adc: v_cvt_pk_fp8_f32 v24.l, v2, v3
    dd 0xd7694018, 0x02020b04    ; 02ae4: v_cvt_pk_fp8_f32 v24.h, v4, v5 op_sel:[0,0,1]
    dd 0xd7690019, 0x02020f06    ; 02aec: v_cvt_pk_fp8_f32 v25.l, v6, v7
    dd 0xd7694019, 0x02021308    ; 02af4: v_cvt_pk_fp8_f32 v25.h, v8, v9 op_sel:[0,0,1]
    dd 0x4a042aff, 0x00000800    ; 02afc: v_add_nc_u32_e32 v2, 0x800, v21
    dd 0xd9382624, 0x00181a02    ; 02b04: ds_store_2addr_b64 v2, v[26:27], v[24:25] offset0:36 offset1:38
    dd 0x8b7e6a7e    ; 02b0c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0x32042497    ; 02b10: v_lshrrev_b32_e32 v2, 23, v18
    dd 0xd8784841, 0x00000216    ; 02b14: ds_store_b8 v22, v2 offset:18497
    dd 0x8c7e007e    ; 02b1c: s_or_b32 exec_lo, exec_lo, s0
    dd 0xd6580002, 0x028045e3    ; 02b20: v_or3_b32 v2, v227, s34, 32
    dd 0xbf8704a1    ; 02b28: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44c0000, 0x0202040e    ; 02b2c: v_cmp_gt_u32_e64 s0, s14, v2
    dd 0x8c070004    ; 02b34: s_or_b32 s7, s4, s0
    dd 0xbe802007    ; 02b38: s_and_saveexec_b32 s0, s7
    dd 0xbfa503be    ; 02b3c: s_cbranch_execz 958
    dd 0x7e243a80    ; 02b40: v_mov_b64_e32 v[18:19], 0
    dd 0x8b077e03    ; 02b44: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1000b    ; 02b48: s_cbranch_scc0 11
    dd 0xca200080, 0x0303c622    ; 02b4c: v_dual_mov_b32 v3, 0 :: v_dual_add_nc_u32 v2, s34, v227
    dd 0xbf8700c1    ; 02b54: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xd6520004, 0x01310502    ; 02b58: v_lshl_add_u64 v[4:5], v[2:3], 2, s[76:77]
    dd 0xee05007c, 0x00000002, 0x00008004    ; 02b60: global_load_b32 v2, v[4:5], off offset:128
    dd 0xbfc00000    ; 02b6c: s_wait_loadcnt 0x0
    dd 0x3e040488    ; 02b70: v_lshlrev_b64_e32 v[2:3], 8, v[2:3]
    dd 0x5024041e    ; 02b74: v_add_nc_u64_e32 v[18:19], s[30:31], v[2:3]
    dd 0xd6100002, 0x0205219a    ; 02b78: v_bfe_u32 v2, v154, 16, 1
    dd 0xd6100003, 0x02052192    ; 02b80: v_bfe_u32 v3, v146, 16, 1
    dd 0xd6100004, 0x0205219b    ; 02b88: v_bfe_u32 v4, v155, 16, 1
    dd 0xd6100005, 0x02052193    ; 02b90: v_bfe_u32 v5, v147, 16, 1
    dd 0xd6100006, 0x0205219c    ; 02b98: v_bfe_u32 v6, v156, 16, 1
    dd 0xd6100007, 0x02052194    ; 02ba0: v_bfe_u32 v7, v148, 16, 1
    dd 0xd6550002, 0x03fe059a, 0x00007fff    ; 02ba8: v_add3_u32 v2, v154, v2, 0x7fff
    dd 0xd6550003, 0x03fe0792, 0x00007fff    ; 02bb4: v_add3_u32 v3, v146, v3, 0x7fff
    dd 0xd6550004, 0x03fe099b, 0x00007fff    ; 02bc0: v_add3_u32 v4, v155, v4, 0x7fff
    dd 0xd6550005, 0x03fe0b93, 0x00007fff    ; 02bcc: v_add3_u32 v5, v147, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d9c, 0x00007fff    ; 02bd8: v_add3_u32 v6, v156, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f94, 0x00007fff    ; 02be4: v_add3_u32 v7, v148, v7, 0x7fff
    dd 0x361404ff, 0xffff0000    ; 02bf0: v_and_b32_e32 v10, 0xffff0000, v2
    dd 0x360406ff, 0xffff0000    ; 02bf8: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x361608ff, 0xffff0000    ; 02c00: v_and_b32_e32 v11, 0xffff0000, v4
    dd 0x36060aff, 0xffff0000    ; 02c08: v_and_b32_e32 v3, 0xffff0000, v5
    dd 0x36180cff, 0xffff0000    ; 02c10: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0x36080eff, 0xffff0000    ; 02c18: v_and_b32_e32 v4, 0xffff0000, v7
    dd 0xd6100005, 0x0205219d    ; 02c20: v_bfe_u32 v5, v157, 16, 1
    dd 0xd6100006, 0x02052195    ; 02c28: v_bfe_u32 v6, v149, 16, 1
    dd 0xd6100007, 0x0205219e    ; 02c30: v_bfe_u32 v7, v158, 16, 1
    dd 0xd6100008, 0x02052196    ; 02c38: v_bfe_u32 v8, v150, 16, 1
    dd 0xd6100009, 0x0205219f    ; 02c40: v_bfe_u32 v9, v159, 16, 1
    dd 0xd6550005, 0x03fe0b9d, 0x00007fff    ; 02c48: v_add3_u32 v5, v157, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d95, 0x00007fff    ; 02c54: v_add3_u32 v6, v149, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f9e, 0x00007fff    ; 02c60: v_add3_u32 v7, v158, v7, 0x7fff
    dd 0xd6550008, 0x03fe1196, 0x00007fff    ; 02c6c: v_add3_u32 v8, v150, v8, 0x7fff
    dd 0xd6550009, 0x03fe139f, 0x00007fff    ; 02c78: v_add3_u32 v9, v159, v9, 0x7fff
    dd 0x361a0aff, 0xffff0000    ; 02c84: v_and_b32_e32 v13, 0xffff0000, v5
    dd 0x360a0cff, 0xffff0000    ; 02c8c: v_and_b32_e32 v5, 0xffff0000, v6
    dd 0x361c0eff, 0xffff0000    ; 02c94: v_and_b32_e32 v14, 0xffff0000, v7
    dd 0x360c10ff, 0xffff0000    ; 02c9c: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0x361e12ff, 0xffff0000    ; 02ca4: v_and_b32_e32 v15, 0xffff0000, v9
    dd 0xd6100007, 0x02052197    ; 02cac: v_bfe_u32 v7, v151, 16, 1
    dd 0xd6100008, 0x020521a0    ; 02cb4: v_bfe_u32 v8, v160, 16, 1
    dd 0xd6100009, 0x02052198    ; 02cbc: v_bfe_u32 v9, v152, 16, 1
    dd 0xd6100010, 0x020521a1    ; 02cc4: v_bfe_u32 v16, v161, 16, 1
    dd 0xd6100011, 0x02052199    ; 02ccc: v_bfe_u32 v17, v153, 16, 1
    dd 0xd6550007, 0x03fe0f97, 0x00007fff    ; 02cd4: v_add3_u32 v7, v151, v7, 0x7fff
    dd 0xd6550008, 0x03fe11a0, 0x00007fff    ; 02ce0: v_add3_u32 v8, v160, v8, 0x7fff
    dd 0xd6550009, 0x03fe1398, 0x00007fff    ; 02cec: v_add3_u32 v9, v152, v9, 0x7fff
    dd 0xd6550015, 0x03fe21a1, 0x00007fff    ; 02cf8: v_add3_u32 v21, v161, v16, 0x7fff
    dd 0xd6550016, 0x03fe2399, 0x00007fff    ; 02d04: v_add3_u32 v22, v153, v17, 0x7fff
    dd 0x360e0eff, 0xffff0000    ; 02d10: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x362010ff, 0xffff0000    ; 02d18: v_and_b32_e32 v16, 0xffff0000, v8
    dd 0x361012ff, 0xffff0000    ; 02d20: v_and_b32_e32 v8, 0xffff0000, v9
    dd 0x36222aff, 0xffff0000    ; 02d28: v_and_b32_e32 v17, 0xffff0000, v21
    dd 0x36122cff, 0xffff0000    ; 02d30: v_and_b32_e32 v9, 0xffff0000, v22
    dd 0x8b077e03    ; 02d38: s_and_b32 s7, s3, exec_lo
    dd 0xbfa100d6    ; 02d3c: s_cbranch_scc0 214
    dd 0x9307ff02, 0x00040005    ; 02d40: s_bfe_u32 s7, s2, 0x40005
    dd 0xbf870009    ; 02d48: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0a8e07    ; 02d4c: s_cmp_lt_u32 s7, 14
    dd 0xbfa200d1    ; 02d50: s_cbranch_scc1 209
    dd 0x84078407    ; 02d54: s_lshl_b32 s7, s7, 4
    dd 0xbf870099    ; 02d58: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd647001a, 0x02060207    ; 02d5c: v_add_lshl_u32 v26, s7, v1, 1
    dd 0xcf216080, 0x0000009f, 0x17001a1b    ; 02d64: v_dual_mov_b32 v27, 0 :: v_dual_ashrrev_i32 v23, 31, v26
    dd 0x7e2c031a    ; 02d70: v_mov_b32_e32 v22, v26
    dd 0xbf8701a2    ; 02d74: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6520026, 0x0449051a    ; 02d78: v_lshl_add_u64 v[38:39], v[26:27], 2, v[18:19]
    dd 0x4a343490    ; 02d80: v_add_nc_u32_e32 v26, 16, v26
    dd 0xd6520028, 0x04490516    ; 02d84: v_lshl_add_u64 v[40:41], v[22:23], 2, v[18:19]
    dd 0xbf870002    ; 02d8c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd652002a, 0x0449051a    ; 02d90: v_lshl_add_u64 v[42:43], v[26:27], 2, v[18:19]
    dd 0x3436349f    ; 02d98: v_ashrrev_i32_e32 v27, 31, v26
    dd 0xbf850003    ; 02d9c: s_clause 0x3
    dd 0xee05007c, 0x00000015, 0x00000026    ; 02da0: global_load_b32 v21, v[38:39], off
    dd 0xee05c07c, 0x00000016, 0x00000428    ; 02dac: global_load_b128 v[22:25], v[40:41], off offset:4
    dd 0xee05007c, 0x00000021, 0x0000002a    ; 02db8: global_load_b32 v33, v[42:43], off
    dd 0xee05807c, 0x0000001e, 0x00001428    ; 02dc4: global_load_b96 v[30:32], v[40:41], off offset:20
    dd 0xd652002c, 0x0449051a    ; 02dd0: v_lshl_add_u64 v[44:45], v[26:27], 2, v[18:19]
    dd 0xbf850001    ; 02dd8: s_clause 0x1
    dd 0xee05c07c, 0x0000001a, 0x0000042c    ; 02ddc: global_load_b128 v[26:29], v[44:45], off offset:4
    dd 0xee05807c, 0x00000022, 0x0000142c    ; 02de8: global_load_b96 v[34:36], v[44:45], off offset:20
    dd 0xbfc00005    ; 02df4: s_wait_loadcnt 0x5
    dd 0xcf0c3115, 0x000a0115, 0x15000b25    ; 02df8: v_dual_mul_f32 v37, v21, v10 :: v_dual_mul_f32 v21, v21, v11
    dd 0xbfc00004    ; 02e04: s_wait_loadcnt 0x4
    dd 0xc8c61716, 0x0b0a1516    ; 02e08: v_dual_mul_f32 v11, v22, v11 :: v_dual_mul_f32 v10, v22, v10
    dd 0xc8c61917, 0x2e2e1b18    ; 02e10: v_dual_mul_f32 v46, v23, v12 :: v_dual_mul_f32 v47, v24, v13
    dd 0xc8c61918, 0x0c0c1b17    ; 02e18: v_dual_mul_f32 v12, v24, v12 :: v_dual_mul_f32 v13, v23, v13
    dd 0xbfc00002    ; 02e20: s_wait_loadcnt 0x2
    dd 0xc8c61d19, 0x17181f1e    ; 02e24: v_dual_mul_f32 v23, v25, v14 :: v_dual_mul_f32 v24, v30, v15
    dd 0xc8c61d1e, 0x0e0e1f19    ; 02e2c: v_dual_mul_f32 v14, v30, v14 :: v_dual_mul_f32 v15, v25, v15
    dd 0xc8c6211f, 0x191e2320    ; 02e34: v_dual_mul_f32 v25, v31, v16 :: v_dual_mul_f32 v30, v32, v17
    dd 0xc8c62120, 0x1010231f    ; 02e3c: v_dual_mul_f32 v16, v32, v16 :: v_dual_mul_f32 v17, v31, v17
    dd 0x08161725    ; 02e44: v_sub_f32_e32 v11, v37, v11
    dd 0x06141515    ; 02e48: v_add_f32_e32 v10, v21, v10
    dd 0xc8c60521, 0x16200721    ; 02e4c: v_dual_mul_f32 v22, v33, v2 :: v_dual_mul_f32 v33, v33, v3
    dd 0xbfc00001    ; 02e54: s_wait_loadcnt 0x1
    dd 0xc8c6071a, 0x0302051a    ; 02e58: v_dual_mul_f32 v3, v26, v3 :: v_dual_mul_f32 v2, v26, v2
    dd 0xc9485f2e, 0x150c190d    ; 02e60: v_dual_sub_f32 v21, v46, v47 :: v_dual_add_f32 v12, v13, v12
    dd 0xc8c6091b, 0x0d1a0b1c    ; 02e68: v_dual_mul_f32 v13, v27, v4 :: v_dual_mul_f32 v26, v28, v5
    dd 0xc8c6091c, 0x04040b1b    ; 02e70: v_dual_mul_f32 v4, v28, v4 :: v_dual_mul_f32 v5, v27, v5
    dd 0x082e3117    ; 02e78: v_sub_f32_e32 v23, v23, v24
    dd 0xbfc00000    ; 02e7c: s_wait_loadcnt 0x0
    dd 0xcf10310f, 0x000e0122, 0x1800070e    ; 02e80: v_dual_add_f32 v14, v15, v14 :: v_dual_mul_f32 v24, v34, v7
    dd 0xc8c60d1d, 0x0f060d22    ; 02e8c: v_dual_mul_f32 v15, v29, v6 :: v_dual_mul_f32 v6, v34, v6
    dd 0x100e0f1d    ; 02e94: v_mul_f32_e32 v7, v29, v7
    dd 0x08323d19    ; 02e98: v_sub_f32_e32 v25, v25, v30
    dd 0xc9062111, 0x101a1324    ; 02e9c: v_dual_add_f32 v16, v17, v16 :: v_dual_mul_f32 v27, v36, v9
    dd 0xc8c61123, 0x11081124    ; 02ea4: v_dual_mul_f32 v17, v35, v8 :: v_dual_mul_f32 v8, v36, v8
    dd 0x10121323    ; 02eac: v_mul_f32_e32 v9, v35, v9
    dd 0xd610001c, 0x0205210b    ; 02eb0: v_bfe_u32 v28, v11, 16, 1
    dd 0xd610001d, 0x0205210a    ; 02eb8: v_bfe_u32 v29, v10, 16, 1
    dd 0xc9480716, 0x03020521    ; 02ec0: v_dual_sub_f32 v3, v22, v3 :: v_dual_add_f32 v2, v33, v2
    dd 0xd6100016, 0x02052115    ; 02ec8: v_bfe_u32 v22, v21, 16, 1
    dd 0xd610001e, 0x0205210c    ; 02ed0: v_bfe_u32 v30, v12, 16, 1
    dd 0xcf14510d, 0x001a010f, 0x1800181a    ; 02ed8: v_dual_sub_f32 v26, v13, v26 :: v_dual_sub_f32 v24, v15, v24
    dd 0xcf104105, 0x00040107, 0x06000604    ; 02ee4: v_dual_add_f32 v4, v5, v4 :: v_dual_add_f32 v6, v7, v6
    dd 0xd6100005, 0x02052117    ; 02ef0: v_bfe_u32 v5, v23, 16, 1
    dd 0xd610000d, 0x0205210e    ; 02ef8: v_bfe_u32 v13, v14, 16, 1
    dd 0x06101109    ; 02f00: v_add_f32_e32 v8, v9, v8
    dd 0xd6550009, 0x03fe390b, 0x00007fff    ; 02f04: v_add3_u32 v9, v11, v28, 0x7fff
    dd 0x08223711    ; 02f10: v_sub_f32_e32 v17, v17, v27
    dd 0xd655000b, 0x03fe3b0a, 0x00007fff    ; 02f14: v_add3_u32 v11, v10, v29, 0x7fff
    dd 0xd6100007, 0x02052119    ; 02f20: v_bfe_u32 v7, v25, 16, 1
    dd 0xd610000f, 0x02052110    ; 02f28: v_bfe_u32 v15, v16, 16, 1
    dd 0xd610001b, 0x02052103    ; 02f30: v_bfe_u32 v27, v3, 16, 1
    dd 0xd610001c, 0x02052102    ; 02f38: v_bfe_u32 v28, v2, 16, 1
    dd 0xd6550015, 0x03fe2d15, 0x00007fff    ; 02f40: v_add3_u32 v21, v21, v22, 0x7fff
    dd 0xd6550016, 0x03fe3d0c, 0x00007fff    ; 02f4c: v_add3_u32 v22, v12, v30, 0x7fff
    dd 0xd610001d, 0x0205211a    ; 02f58: v_bfe_u32 v29, v26, 16, 1
    dd 0xd610001e, 0x02052104    ; 02f60: v_bfe_u32 v30, v4, 16, 1
    dd 0xd6550005, 0x03fe0b17, 0x00007fff    ; 02f68: v_add3_u32 v5, v23, v5, 0x7fff
    dd 0xd6550017, 0x03fe1b0e, 0x00007fff    ; 02f74: v_add3_u32 v23, v14, v13, 0x7fff
    dd 0xd610001f, 0x02052118    ; 02f80: v_bfe_u32 v31, v24, 16, 1
    dd 0xd6100020, 0x02052106    ; 02f88: v_bfe_u32 v32, v6, 16, 1
    dd 0x361412ff, 0xffff0000    ; 02f90: v_and_b32_e32 v10, 0xffff0000, v9
    dd 0xd6100021, 0x02052111    ; 02f98: v_bfe_u32 v33, v17, 16, 1
    dd 0x361616ff, 0xffff0000    ; 02fa0: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0xd6100022, 0x02052108    ; 02fa8: v_bfe_u32 v34, v8, 16, 1
    dd 0xd6550007, 0x03fe0f19, 0x00007fff    ; 02fb0: v_add3_u32 v7, v25, v7, 0x7fff
    dd 0xd6550019, 0x03fe1f10, 0x00007fff    ; 02fbc: v_add3_u32 v25, v16, v15, 0x7fff
    dd 0xd6550003, 0x03fe3703, 0x00007fff    ; 02fc8: v_add3_u32 v3, v3, v27, 0x7fff
    dd 0xd6550009, 0x03fe3902, 0x00007fff    ; 02fd4: v_add3_u32 v9, v2, v28, 0x7fff
    dd 0x36182aff, 0xffff0000    ; 02fe0: v_and_b32_e32 v12, 0xffff0000, v21
    dd 0x361a2cff, 0xffff0000    ; 02fe8: v_and_b32_e32 v13, 0xffff0000, v22
    dd 0xd6550015, 0x03fe3b1a, 0x00007fff    ; 02ff0: v_add3_u32 v21, v26, v29, 0x7fff
    dd 0xd6550016, 0x03fe3d04, 0x00007fff    ; 02ffc: v_add3_u32 v22, v4, v30, 0x7fff
    dd 0x361e2eff, 0xffff0000    ; 03008: v_and_b32_e32 v15, 0xffff0000, v23
    dd 0xd6550017, 0x03fe3f18, 0x00007fff    ; 03010: v_add3_u32 v23, v24, v31, 0x7fff
    dd 0xd6550018, 0x03fe4106, 0x00007fff    ; 0301c: v_add3_u32 v24, v6, v32, 0x7fff
    dd 0xd6550011, 0x03fe4311, 0x00007fff    ; 03028: v_add3_u32 v17, v17, v33, 0x7fff
    dd 0xd655001a, 0x03fe4508, 0x00007fff    ; 03034: v_add3_u32 v26, v8, v34, 0x7fff
    dd 0x361c0aff, 0xffff0000    ; 03040: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x36200eff, 0xffff0000    ; 03048: v_and_b32_e32 v16, 0xffff0000, v7
    dd 0x360406ff, 0xffff0000    ; 03050: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x360612ff, 0xffff0000    ; 03058: v_and_b32_e32 v3, 0xffff0000, v9
    dd 0x36082aff, 0xffff0000    ; 03060: v_and_b32_e32 v4, 0xffff0000, v21
    dd 0x360a2cff, 0xffff0000    ; 03068: v_and_b32_e32 v5, 0xffff0000, v22
    dd 0x360c2eff, 0xffff0000    ; 03070: v_and_b32_e32 v6, 0xffff0000, v23
    dd 0x360e30ff, 0xffff0000    ; 03078: v_and_b32_e32 v7, 0xffff0000, v24
    dd 0x361022ff, 0xffff0000    ; 03080: v_and_b32_e32 v8, 0xffff0000, v17
    dd 0x361234ff, 0xffff0000    ; 03088: v_and_b32_e32 v9, 0xffff0000, v26
    dd 0x362232ff, 0xffff0000    ; 03090: v_and_b32_e32 v17, 0xffff0000, v25
    dd 0xd62a0515, 0x0409010a    ; 03098: v_max3_num_f32 v21, |v10|, 0, |v2|
    dd 0x7f323880    ; 030a0: v_mov_b16_e32 v25.h, 0
    dd 0xbe8700ff, 0xc3e00000    ; 030a4: s_mov_b32 s7, 0xc3e00000
    dd 0xbf870112    ; 030ac: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0615, 0x040e1715    ; 030b0: v_max3_num_f32 v21, v21, |v11|, |v3|
    dd 0xd644001a, 0x03fe3319, 0x07060302    ; 030b8: v_perm_b32 v26, v25, v25, 0x7060302
    dd 0xbf870242    ; 030c4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xd62a0615, 0x04121915    ; 030c8: v_max3_num_f32 v21, v21, |v12|, |v4|
    dd 0xd644001b, 0x03fe3319, 0x07060302    ; 030d0: v_perm_b32 v27, v25, v25, 0x7060302
    dd 0xd6440018, 0x03fe3319, 0x07060302    ; 030dc: v_perm_b32 v24, v25, v25, 0x7060302
    dd 0x7e323999    ; 030e8: v_mov_b16_e32 v25.l, v25.h
    dd 0xd62a0615, 0x04161b15    ; 030ec: v_max3_num_f32 v21, v21, |v13|, |v5|
    dd 0xbf870091    ; 030f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0615, 0x041a1d15    ; 030f8: v_max3_num_f32 v21, v21, |v14|, |v6|
    dd 0xd62a0615, 0x041e1f15    ; 03100: v_max3_num_f32 v21, v21, |v15|, |v7|
    dd 0xbf870091    ; 03108: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0615, 0x04222115    ; 0310c: v_max3_num_f32 v21, v21, |v16|, |v8|
    dd 0xd62a0615, 0x04262315    ; 03114: v_max3_num_f32 v21, v21, |v17|, |v9|
    dd 0xbf870091    ; 0311c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6730016, 0x02812115    ; 03120: v_permlane_xor_b32 v22, v21, 16, 32
    dd 0xd62a0015, 0x03fe2d15, 0x38d1b717    ; 03128: v_max3_num_f32 v21, v21, v22, 0x38d1b717
    dd 0xbf870091    ; 03134: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x102a2aff, 0x3b124925    ; 03138: v_mul_f32_e32 v21, 0x3b124925, v21
    dd 0x4a2e2aff, 0x007fffff    ; 03140: v_add_nc_u32_e32 v23, 0x7fffff, v21
    dd 0xd60b0015, 0x0019ffe3, 0x00000090    ; 03148: v_mad_u32_u24 v21, v227, 0x90, s6
    dd 0xbe8800ff, 0xff800000    ; 03154: s_mov_b32 s8, 0xff800000
    dd 0xbf870481    ; 0315c: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf412115, 0x00140008, 0x16401715    ; 03160: v_dual_add_nc_u32 v21, v21, v20 :: v_dual_bitop2_b32 v22, s8, v23 bitop3:0x40
    dd 0xbf870091    ; 0316c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c2c2cff, 0x7f000000    ; 03170: v_sub_nc_u32_e32 v22, 0x7f000000, v22
    dd 0xc8c62d11, 0x11022d02    ; 03178: v_dual_mul_f32 v17, v17, v22 :: v_dual_mul_f32 v2, v2, v22
    dd 0xc8c62d03, 0x03042d04    ; 03180: v_dual_mul_f32 v3, v3, v22 :: v_dual_mul_f32 v4, v4, v22
    dd 0xc8c62d0a, 0x0a0a2d0b    ; 03188: v_dual_mul_f32 v10, v10, v22 :: v_dual_mul_f32 v11, v11, v22
    dd 0xc8c62d0c, 0x0c0c2d0d    ; 03190: v_dual_mul_f32 v12, v12, v22 :: v_dual_mul_f32 v13, v13, v22
    dd 0xc8c62d0e, 0x0e0e2d0f    ; 03198: v_dual_mul_f32 v14, v14, v22 :: v_dual_mul_f32 v15, v15, v22
    dd 0xc8c62d10, 0x10042d05    ; 031a0: v_dual_mul_f32 v16, v16, v22 :: v_dual_mul_f32 v5, v5, v22
    dd 0xc8c62d06, 0x06062d07    ; 031a8: v_dual_mul_f32 v6, v6, v22 :: v_dual_mul_f32 v7, v7, v22
    dd 0xc8c62d08, 0x08082d09    ; 031b0: v_dual_mul_f32 v8, v8, v22 :: v_dual_mul_f32 v9, v9, v22
    dd 0xd6310002, 0x03fc0f02, 0x43e00000    ; 031b8: v_med3_num_f32 v2, v2, s7, 0x43e00000
    dd 0xd6310003, 0x03fc0f03, 0x43e00000    ; 031c4: v_med3_num_f32 v3, v3, s7, 0x43e00000
    dd 0xd631000a, 0x03fc0f0a, 0x43e00000    ; 031d0: v_med3_num_f32 v10, v10, s7, 0x43e00000
    dd 0xd631000b, 0x03fc0f0b, 0x43e00000    ; 031dc: v_med3_num_f32 v11, v11, s7, 0x43e00000
    dd 0xd631000c, 0x03fc0f0c, 0x43e00000    ; 031e8: v_med3_num_f32 v12, v12, s7, 0x43e00000
    dd 0xd631000d, 0x03fc0f0d, 0x43e00000    ; 031f4: v_med3_num_f32 v13, v13, s7, 0x43e00000
    dd 0xd631000e, 0x03fc0f0e, 0x43e00000    ; 03200: v_med3_num_f32 v14, v14, s7, 0x43e00000
    dd 0xd631000f, 0x03fc0f0f, 0x43e00000    ; 0320c: v_med3_num_f32 v15, v15, s7, 0x43e00000
    dd 0xd6310010, 0x03fc0f10, 0x43e00000    ; 03218: v_med3_num_f32 v16, v16, s7, 0x43e00000
    dd 0xd6310011, 0x03fc0f11, 0x43e00000    ; 03224: v_med3_num_f32 v17, v17, s7, 0x43e00000
    dd 0xd6310004, 0x03fc0f04, 0x43e00000    ; 03230: v_med3_num_f32 v4, v4, s7, 0x43e00000
    dd 0xd6310005, 0x03fc0f05, 0x43e00000    ; 0323c: v_med3_num_f32 v5, v5, s7, 0x43e00000
    dd 0xd6310006, 0x03fc0f06, 0x43e00000    ; 03248: v_med3_num_f32 v6, v6, s7, 0x43e00000
    dd 0xd6310007, 0x03fc0f07, 0x43e00000    ; 03254: v_med3_num_f32 v7, v7, s7, 0x43e00000
    dd 0xd6310008, 0x03fc0f08, 0x43e00000    ; 03260: v_med3_num_f32 v8, v8, s7, 0x43e00000
    dd 0xd7690018, 0x02020702    ; 0326c: v_cvt_pk_fp8_f32 v24.l, v2, v3
    dd 0x4a042aff, 0x00001000    ; 03274: v_add_nc_u32_e32 v2, 0x1000, v21
    dd 0xd6310009, 0x03fc0f09, 0x43e00000    ; 0327c: v_med3_num_f32 v9, v9, s7, 0x43e00000
    dd 0xd769001a, 0x0202170a    ; 03288: v_cvt_pk_fp8_f32 v26.l, v10, v11
    dd 0xd769401a, 0x02021b0c    ; 03290: v_cvt_pk_fp8_f32 v26.h, v12, v13 op_sel:[0,0,1]
    dd 0xd769001b, 0x02021f0e    ; 03298: v_cvt_pk_fp8_f32 v27.l, v14, v15
    dd 0xd769401b, 0x02022310    ; 032a0: v_cvt_pk_fp8_f32 v27.h, v16, v17 op_sel:[0,0,1]
    dd 0xd7694018, 0x02020b04    ; 032a8: v_cvt_pk_fp8_f32 v24.h, v4, v5 op_sel:[0,0,1]
    dd 0xd7690019, 0x02020f06    ; 032b0: v_cvt_pk_fp8_f32 v25.l, v6, v7
    dd 0xd7694019, 0x02021308    ; 032b8: v_cvt_pk_fp8_f32 v25.h, v8, v9 op_sel:[0,0,1]
    dd 0xd6560016, 0x001505e3    ; 032c0: v_lshl_or_b32 v22, v227, 2, s5
    dd 0xd9384240, 0x00181a02    ; 032c8: ds_store_2addr_b64 v2, v[26:27], v[24:25] offset0:64 offset1:66
    dd 0xbe87206a    ; 032d0: s_and_saveexec_b32 s7, vcc_lo
    dd 0x32042e97    ; 032d4: v_lshrrev_b32_e32 v2, 23, v23
    dd 0xd8784880, 0x00000216    ; 032d8: ds_store_b8 v22, v2 offset:18560
    dd 0x8c7e077e    ; 032e0: s_or_b32 exec_lo, exec_lo, s7
    dd 0xd6100002, 0x0205218a    ; 032e4: v_bfe_u32 v2, v138, 16, 1
    dd 0xd6100003, 0x02052182    ; 032ec: v_bfe_u32 v3, v130, 16, 1
    dd 0xd6100004, 0x0205218b    ; 032f4: v_bfe_u32 v4, v139, 16, 1
    dd 0xd6100005, 0x02052183    ; 032fc: v_bfe_u32 v5, v131, 16, 1
    dd 0xd6100006, 0x0205218c    ; 03304: v_bfe_u32 v6, v140, 16, 1
    dd 0xd6100007, 0x02052184    ; 0330c: v_bfe_u32 v7, v132, 16, 1
    dd 0xd6550002, 0x03fe058a, 0x00007fff    ; 03314: v_add3_u32 v2, v138, v2, 0x7fff
    dd 0xd6550003, 0x03fe0782, 0x00007fff    ; 03320: v_add3_u32 v3, v130, v3, 0x7fff
    dd 0xd6550004, 0x03fe098b, 0x00007fff    ; 0332c: v_add3_u32 v4, v139, v4, 0x7fff
    dd 0xd6550005, 0x03fe0b83, 0x00007fff    ; 03338: v_add3_u32 v5, v131, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d8c, 0x00007fff    ; 03344: v_add3_u32 v6, v140, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f84, 0x00007fff    ; 03350: v_add3_u32 v7, v132, v7, 0x7fff
    dd 0x361404ff, 0xffff0000    ; 0335c: v_and_b32_e32 v10, 0xffff0000, v2
    dd 0x360406ff, 0xffff0000    ; 03364: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x361608ff, 0xffff0000    ; 0336c: v_and_b32_e32 v11, 0xffff0000, v4
    dd 0x36060aff, 0xffff0000    ; 03374: v_and_b32_e32 v3, 0xffff0000, v5
    dd 0x36180cff, 0xffff0000    ; 0337c: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0x36080eff, 0xffff0000    ; 03384: v_and_b32_e32 v4, 0xffff0000, v7
    dd 0xd6100005, 0x0205218d    ; 0338c: v_bfe_u32 v5, v141, 16, 1
    dd 0xd6100006, 0x02052185    ; 03394: v_bfe_u32 v6, v133, 16, 1
    dd 0xd6100007, 0x0205218e    ; 0339c: v_bfe_u32 v7, v142, 16, 1
    dd 0xd6100008, 0x02052186    ; 033a4: v_bfe_u32 v8, v134, 16, 1
    dd 0xd6100009, 0x0205218f    ; 033ac: v_bfe_u32 v9, v143, 16, 1
    dd 0xd6550005, 0x03fe0b8d, 0x00007fff    ; 033b4: v_add3_u32 v5, v141, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d85, 0x00007fff    ; 033c0: v_add3_u32 v6, v133, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f8e, 0x00007fff    ; 033cc: v_add3_u32 v7, v142, v7, 0x7fff
    dd 0xd6550008, 0x03fe1186, 0x00007fff    ; 033d8: v_add3_u32 v8, v134, v8, 0x7fff
    dd 0xd6550009, 0x03fe138f, 0x00007fff    ; 033e4: v_add3_u32 v9, v143, v9, 0x7fff
    dd 0x361a0aff, 0xffff0000    ; 033f0: v_and_b32_e32 v13, 0xffff0000, v5
    dd 0x360a0cff, 0xffff0000    ; 033f8: v_and_b32_e32 v5, 0xffff0000, v6
    dd 0x361c0eff, 0xffff0000    ; 03400: v_and_b32_e32 v14, 0xffff0000, v7
    dd 0x360c10ff, 0xffff0000    ; 03408: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0x361e12ff, 0xffff0000    ; 03410: v_and_b32_e32 v15, 0xffff0000, v9
    dd 0xd6100007, 0x02052187    ; 03418: v_bfe_u32 v7, v135, 16, 1
    dd 0xd6100008, 0x02052190    ; 03420: v_bfe_u32 v8, v144, 16, 1
    dd 0xd6100009, 0x02052188    ; 03428: v_bfe_u32 v9, v136, 16, 1
    dd 0xd6100010, 0x02052191    ; 03430: v_bfe_u32 v16, v145, 16, 1
    dd 0xd6100011, 0x02052189    ; 03438: v_bfe_u32 v17, v137, 16, 1
    dd 0xd6550007, 0x03fe0f87, 0x00007fff    ; 03440: v_add3_u32 v7, v135, v7, 0x7fff
    dd 0xd6550008, 0x03fe1190, 0x00007fff    ; 0344c: v_add3_u32 v8, v144, v8, 0x7fff
    dd 0xd6550009, 0x03fe1388, 0x00007fff    ; 03458: v_add3_u32 v9, v136, v9, 0x7fff
    dd 0xd6550017, 0x03fe2191, 0x00007fff    ; 03464: v_add3_u32 v23, v145, v16, 0x7fff
    dd 0xd6550018, 0x03fe2389, 0x00007fff    ; 03470: v_add3_u32 v24, v137, v17, 0x7fff
    dd 0x360e0eff, 0xffff0000    ; 0347c: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x362010ff, 0xffff0000    ; 03484: v_and_b32_e32 v16, 0xffff0000, v8
    dd 0x361012ff, 0xffff0000    ; 0348c: v_and_b32_e32 v8, 0xffff0000, v9
    dd 0x36222eff, 0xffff0000    ; 03494: v_and_b32_e32 v17, 0xffff0000, v23
    dd 0x361230ff, 0xffff0000    ; 0349c: v_and_b32_e32 v9, 0xffff0000, v24
    dd 0x8b077e03    ; 034a4: s_and_b32 s7, s3, exec_lo
    dd 0xbfa100d9    ; 034a8: s_cbranch_scc0 217
    dd 0x8107a002    ; 034ac: s_add_co_i32 s7, s2, 32
    dd 0xbf870499    ; 034b0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x9307ff07, 0x00040005    ; 034b4: s_bfe_u32 s7, s7, 0x40005
    dd 0xbf0a8e07    ; 034bc: s_cmp_lt_u32 s7, 14
    dd 0xbfa200d3    ; 034c0: s_cbranch_scc1 211
    dd 0x84078407    ; 034c4: s_lshl_b32 s7, s7, 4
    dd 0xbf870099    ; 034c8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd647001c, 0x02060207    ; 034cc: v_add_lshl_u32 v28, s7, v1, 1
    dd 0xcf216080, 0x0000009f, 0x19001c1d    ; 034d4: v_dual_mov_b32 v29, 0 :: v_dual_ashrrev_i32 v25, 31, v28
    dd 0x7e30031c    ; 034e0: v_mov_b32_e32 v24, v28
    dd 0xbf8701a2    ; 034e4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6520028, 0x0449051c    ; 034e8: v_lshl_add_u64 v[40:41], v[28:29], 2, v[18:19]
    dd 0x4a383890    ; 034f0: v_add_nc_u32_e32 v28, 16, v28
    dd 0xd652002a, 0x04490518    ; 034f4: v_lshl_add_u64 v[42:43], v[24:25], 2, v[18:19]
    dd 0xbf870002    ; 034fc: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd652002c, 0x0449051c    ; 03500: v_lshl_add_u64 v[44:45], v[28:29], 2, v[18:19]
    dd 0x343a389f    ; 03508: v_ashrrev_i32_e32 v29, 31, v28
    dd 0xbf850003    ; 0350c: s_clause 0x3
    dd 0xee05007c, 0x00000017, 0x00000028    ; 03510: global_load_b32 v23, v[40:41], off
    dd 0xee05c07c, 0x00000018, 0x0000042a    ; 0351c: global_load_b128 v[24:27], v[42:43], off offset:4
    dd 0xee05007c, 0x00000023, 0x0000002c    ; 03528: global_load_b32 v35, v[44:45], off
    dd 0xee05807c, 0x00000020, 0x0000142a    ; 03534: global_load_b96 v[32:34], v[42:43], off offset:20
    dd 0xd6520012, 0x0449051c    ; 03540: v_lshl_add_u64 v[18:19], v[28:29], 2, v[18:19]
    dd 0xbf850001    ; 03548: s_clause 0x1
    dd 0xee05c07c, 0x0000001c, 0x00000412    ; 0354c: global_load_b128 v[28:31], v[18:19], off offset:4
    dd 0xee05807c, 0x00000024, 0x00001412    ; 03558: global_load_b96 v[36:38], v[18:19], off offset:20
    dd 0xbfc00005    ; 03564: s_wait_loadcnt 0x5
    dd 0xcf0c3117, 0x000a0117, 0x17000b27    ; 03568: v_dual_mul_f32 v39, v23, v10 :: v_dual_mul_f32 v23, v23, v11
    dd 0xbfc00004    ; 03574: s_wait_loadcnt 0x4
    dd 0xc8c61718, 0x0b0a1518    ; 03578: v_dual_mul_f32 v11, v24, v11 :: v_dual_mul_f32 v10, v24, v10
    dd 0xc8c61919, 0x2e2e1b1a    ; 03580: v_dual_mul_f32 v46, v25, v12 :: v_dual_mul_f32 v47, v26, v13
    dd 0xc8c6191a, 0x0c0c1b19    ; 03588: v_dual_mul_f32 v12, v26, v12 :: v_dual_mul_f32 v13, v25, v13
    dd 0xbfc00002    ; 03590: s_wait_loadcnt 0x2
    dd 0xc8c61d1b, 0x191a1f20    ; 03594: v_dual_mul_f32 v25, v27, v14 :: v_dual_mul_f32 v26, v32, v15
    dd 0xc8c61d20, 0x0e0e1f1b    ; 0359c: v_dual_mul_f32 v14, v32, v14 :: v_dual_mul_f32 v15, v27, v15
    dd 0xc8c62121, 0x1b202322    ; 035a4: v_dual_mul_f32 v27, v33, v16 :: v_dual_mul_f32 v32, v34, v17
    dd 0xc8c62122, 0x10102321    ; 035ac: v_dual_mul_f32 v16, v34, v16 :: v_dual_mul_f32 v17, v33, v17
    dd 0x08161727    ; 035b4: v_sub_f32_e32 v11, v39, v11
    dd 0x06141517    ; 035b8: v_add_f32_e32 v10, v23, v10
    dd 0xc8c60523, 0x18220723    ; 035bc: v_dual_mul_f32 v24, v35, v2 :: v_dual_mul_f32 v35, v35, v3
    dd 0xbfc00001    ; 035c4: s_wait_loadcnt 0x1
    dd 0xc8c6071c, 0x0302051c    ; 035c8: v_dual_mul_f32 v3, v28, v3 :: v_dual_mul_f32 v2, v28, v2
    dd 0xc9485f2e, 0x170c190d    ; 035d0: v_dual_sub_f32 v23, v46, v47 :: v_dual_add_f32 v12, v13, v12
    dd 0xc8c6091d, 0x0d1c0b1e    ; 035d8: v_dual_mul_f32 v13, v29, v4 :: v_dual_mul_f32 v28, v30, v5
    dd 0xc8c6091e, 0x04040b1d    ; 035e0: v_dual_mul_f32 v4, v30, v4 :: v_dual_mul_f32 v5, v29, v5
    dd 0xbfc00000    ; 035e8: s_wait_loadcnt 0x0
    dd 0xc9463519, 0x191a0f24    ; 035ec: v_dual_sub_f32 v25, v25, v26 :: v_dual_mul_f32 v26, v36, v7
    dd 0xcf10410f, 0x000e0111, 0x1000100e    ; 035f4: v_dual_add_f32 v14, v15, v14 :: v_dual_add_f32 v16, v17, v16
    dd 0xc8c60d1f, 0x0f060d24    ; 03600: v_dual_mul_f32 v15, v31, v6 :: v_dual_mul_f32 v6, v36, v6
    dd 0xcf0c311f, 0x00070125, 0x11000807    ; 03608: v_dual_mul_f32 v7, v31, v7 :: v_dual_mul_f32 v17, v37, v8
    dd 0xcf14311b, 0x00200126, 0x1d00091b    ; 03614: v_dual_sub_f32 v27, v27, v32 :: v_dual_mul_f32 v29, v38, v9
    dd 0xc8c61126, 0x08081325    ; 03620: v_dual_mul_f32 v8, v38, v8 :: v_dual_mul_f32 v9, v37, v9
    dd 0xd610001e, 0x0205210b    ; 03628: v_bfe_u32 v30, v11, 16, 1
    dd 0xd610001f, 0x0205210a    ; 03630: v_bfe_u32 v31, v10, 16, 1
    dd 0xc9480718, 0x03020523    ; 03638: v_dual_sub_f32 v3, v24, v3 :: v_dual_add_f32 v2, v35, v2
    dd 0xd6100018, 0x02052117    ; 03640: v_bfe_u32 v24, v23, 16, 1
    dd 0xd6100020, 0x0205210c    ; 03648: v_bfe_u32 v32, v12, 16, 1
    dd 0xcf14510d, 0x001c010f, 0x1a001a1c    ; 03650: v_dual_sub_f32 v28, v13, v28 :: v_dual_sub_f32 v26, v15, v26
    dd 0xcf104105, 0x00040107, 0x06000604    ; 0365c: v_dual_add_f32 v4, v5, v4 :: v_dual_add_f32 v6, v7, v6
    dd 0xd6100005, 0x02052119    ; 03668: v_bfe_u32 v5, v25, 16, 1
    dd 0xd610000d, 0x0205210e    ; 03670: v_bfe_u32 v13, v14, 16, 1
    dd 0x06101109    ; 03678: v_add_f32_e32 v8, v9, v8
    dd 0xd6550009, 0x03fe3d0b, 0x00007fff    ; 0367c: v_add3_u32 v9, v11, v30, 0x7fff
    dd 0xd655000b, 0x03fe3f0a, 0x00007fff    ; 03688: v_add3_u32 v11, v10, v31, 0x7fff
    dd 0x08223b11    ; 03694: v_sub_f32_e32 v17, v17, v29
    dd 0xd6100007, 0x0205211b    ; 03698: v_bfe_u32 v7, v27, 16, 1
    dd 0xd610000f, 0x02052110    ; 036a0: v_bfe_u32 v15, v16, 16, 1
    dd 0xd610001d, 0x02052103    ; 036a8: v_bfe_u32 v29, v3, 16, 1
    dd 0xd610001e, 0x02052102    ; 036b0: v_bfe_u32 v30, v2, 16, 1
    dd 0xd6550017, 0x03fe3117, 0x00007fff    ; 036b8: v_add3_u32 v23, v23, v24, 0x7fff
    dd 0xd6550018, 0x03fe410c, 0x00007fff    ; 036c4: v_add3_u32 v24, v12, v32, 0x7fff
    dd 0xd610001f, 0x0205211c    ; 036d0: v_bfe_u32 v31, v28, 16, 1
    dd 0xd6100020, 0x02052104    ; 036d8: v_bfe_u32 v32, v4, 16, 1
    dd 0xd6550005, 0x03fe0b19, 0x00007fff    ; 036e0: v_add3_u32 v5, v25, v5, 0x7fff
    dd 0xd6550019, 0x03fe1b0e, 0x00007fff    ; 036ec: v_add3_u32 v25, v14, v13, 0x7fff
    dd 0xd6100021, 0x0205211a    ; 036f8: v_bfe_u32 v33, v26, 16, 1
    dd 0xd6100022, 0x02052106    ; 03700: v_bfe_u32 v34, v6, 16, 1
    dd 0x361412ff, 0xffff0000    ; 03708: v_and_b32_e32 v10, 0xffff0000, v9
    dd 0xd6100024, 0x02052108    ; 03710: v_bfe_u32 v36, v8, 16, 1
    dd 0x361616ff, 0xffff0000    ; 03718: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0xd6100023, 0x02052111    ; 03720: v_bfe_u32 v35, v17, 16, 1
    dd 0xd6550007, 0x03fe0f1b, 0x00007fff    ; 03728: v_add3_u32 v7, v27, v7, 0x7fff
    dd 0xd655001b, 0x03fe1f10, 0x00007fff    ; 03734: v_add3_u32 v27, v16, v15, 0x7fff
    dd 0xd6550003, 0x03fe3b03, 0x00007fff    ; 03740: v_add3_u32 v3, v3, v29, 0x7fff
    dd 0xd6550009, 0x03fe3d02, 0x00007fff    ; 0374c: v_add3_u32 v9, v2, v30, 0x7fff
    dd 0x36182eff, 0xffff0000    ; 03758: v_and_b32_e32 v12, 0xffff0000, v23
    dd 0x361a30ff, 0xffff0000    ; 03760: v_and_b32_e32 v13, 0xffff0000, v24
    dd 0xd6550017, 0x03fe3f1c, 0x00007fff    ; 03768: v_add3_u32 v23, v28, v31, 0x7fff
    dd 0xd6550018, 0x03fe4104, 0x00007fff    ; 03774: v_add3_u32 v24, v4, v32, 0x7fff
    dd 0x361e32ff, 0xffff0000    ; 03780: v_and_b32_e32 v15, 0xffff0000, v25
    dd 0xd6550019, 0x03fe431a, 0x00007fff    ; 03788: v_add3_u32 v25, v26, v33, 0x7fff
    dd 0xd655001a, 0x03fe4506, 0x00007fff    ; 03794: v_add3_u32 v26, v6, v34, 0x7fff
    dd 0xd6550011, 0x03fe4711, 0x00007fff    ; 037a0: v_add3_u32 v17, v17, v35, 0x7fff
    dd 0xd655001c, 0x03fe4908, 0x00007fff    ; 037ac: v_add3_u32 v28, v8, v36, 0x7fff
    dd 0x361c0aff, 0xffff0000    ; 037b8: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x36200eff, 0xffff0000    ; 037c0: v_and_b32_e32 v16, 0xffff0000, v7
    dd 0x360406ff, 0xffff0000    ; 037c8: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x360612ff, 0xffff0000    ; 037d0: v_and_b32_e32 v3, 0xffff0000, v9
    dd 0x36082eff, 0xffff0000    ; 037d8: v_and_b32_e32 v4, 0xffff0000, v23
    dd 0x360a30ff, 0xffff0000    ; 037e0: v_and_b32_e32 v5, 0xffff0000, v24
    dd 0x360c32ff, 0xffff0000    ; 037e8: v_and_b32_e32 v6, 0xffff0000, v25
    dd 0x360e34ff, 0xffff0000    ; 037f0: v_and_b32_e32 v7, 0xffff0000, v26
    dd 0x361022ff, 0xffff0000    ; 037f8: v_and_b32_e32 v8, 0xffff0000, v17
    dd 0x361238ff, 0xffff0000    ; 03800: v_and_b32_e32 v9, 0xffff0000, v28
    dd 0x362236ff, 0xffff0000    ; 03808: v_and_b32_e32 v17, 0xffff0000, v27
    dd 0xd62a0512, 0x0409010a    ; 03810: v_max3_num_f32 v18, |v10|, 0, |v2|
    dd 0x7f323880    ; 03818: v_mov_b16_e32 v25.h, 0
    dd 0xbe8700ff, 0xc3e00000    ; 0381c: s_mov_b32 s7, 0xc3e00000
    dd 0xbf870112    ; 03824: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0612, 0x040e1712    ; 03828: v_max3_num_f32 v18, v18, |v11|, |v3|
    dd 0xd644001a, 0x03fe3319, 0x07060302    ; 03830: v_perm_b32 v26, v25, v25, 0x7060302
    dd 0xd644001b, 0x03fe3319, 0x07060302    ; 0383c: v_perm_b32 v27, v25, v25, 0x7060302
    dd 0xbf8701b3    ; 03848: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd62a0612, 0x04121912    ; 0384c: v_max3_num_f32 v18, v18, |v12|, |v4|
    dd 0xd6440018, 0x03fe3319, 0x07060302    ; 03854: v_perm_b32 v24, v25, v25, 0x7060302
    dd 0x7e323999    ; 03860: v_mov_b16_e32 v25.l, v25.h
    dd 0xd62a0612, 0x04161b12    ; 03864: v_max3_num_f32 v18, v18, |v13|, |v5|
    dd 0xbf870091    ; 0386c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0612, 0x041a1d12    ; 03870: v_max3_num_f32 v18, v18, |v14|, |v6|
    dd 0xd62a0612, 0x041e1f12    ; 03878: v_max3_num_f32 v18, v18, |v15|, |v7|
    dd 0xbf870091    ; 03880: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0612, 0x04222112    ; 03884: v_max3_num_f32 v18, v18, |v16|, |v8|
    dd 0xd62a0612, 0x04262312    ; 0388c: v_max3_num_f32 v18, v18, |v17|, |v9|
    dd 0xbf870091    ; 03894: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6730013, 0x02812112    ; 03898: v_permlane_xor_b32 v19, v18, 16, 32
    dd 0xd62a0012, 0x03fe2712, 0x38d1b717    ; 038a0: v_max3_num_f32 v18, v18, v19, 0x38d1b717
    dd 0xbf870091    ; 038ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x102424ff, 0x3b124925    ; 038b0: v_mul_f32_e32 v18, 0x3b124925, v18
    dd 0x4a2424ff, 0x007fffff    ; 038b8: v_add_nc_u32_e32 v18, 0x7fffff, v18
    dd 0xbf870091    ; 038c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362624ff, 0xff800000    ; 038c4: v_and_b32_e32 v19, 0xff800000, v18
    dd 0x4c2626ff, 0x7f000000    ; 038cc: v_sub_nc_u32_e32 v19, 0x7f000000, v19
    dd 0xbf870001    ; 038d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xc8c6270a, 0x0a0a270b    ; 038d8: v_dual_mul_f32 v10, v10, v19 :: v_dual_mul_f32 v11, v11, v19
    dd 0xc8c6270c, 0x0c0c270d    ; 038e0: v_dual_mul_f32 v12, v12, v19 :: v_dual_mul_f32 v13, v13, v19
    dd 0xc8c6270e, 0x0e0e270f    ; 038e8: v_dual_mul_f32 v14, v14, v19 :: v_dual_mul_f32 v15, v15, v19
    dd 0xc8c62710, 0x10102711    ; 038f0: v_dual_mul_f32 v16, v16, v19 :: v_dual_mul_f32 v17, v17, v19
    dd 0xc8c62702, 0x02022703    ; 038f8: v_dual_mul_f32 v2, v2, v19 :: v_dual_mul_f32 v3, v3, v19
    dd 0xc8c62704, 0x04042705    ; 03900: v_dual_mul_f32 v4, v4, v19 :: v_dual_mul_f32 v5, v5, v19
    dd 0xc8c62706, 0x06062707    ; 03908: v_dual_mul_f32 v6, v6, v19 :: v_dual_mul_f32 v7, v7, v19
    dd 0xc8c62708, 0x08082709    ; 03910: v_dual_mul_f32 v8, v8, v19 :: v_dual_mul_f32 v9, v9, v19
    dd 0xd631000a, 0x03fc0f0a, 0x43e00000    ; 03918: v_med3_num_f32 v10, v10, s7, 0x43e00000
    dd 0xd631000b, 0x03fc0f0b, 0x43e00000    ; 03924: v_med3_num_f32 v11, v11, s7, 0x43e00000
    dd 0xd631000c, 0x03fc0f0c, 0x43e00000    ; 03930: v_med3_num_f32 v12, v12, s7, 0x43e00000
    dd 0xd631000d, 0x03fc0f0d, 0x43e00000    ; 0393c: v_med3_num_f32 v13, v13, s7, 0x43e00000
    dd 0xd631000e, 0x03fc0f0e, 0x43e00000    ; 03948: v_med3_num_f32 v14, v14, s7, 0x43e00000
    dd 0xd631000f, 0x03fc0f0f, 0x43e00000    ; 03954: v_med3_num_f32 v15, v15, s7, 0x43e00000
    dd 0xd6310010, 0x03fc0f10, 0x43e00000    ; 03960: v_med3_num_f32 v16, v16, s7, 0x43e00000
    dd 0xd6310011, 0x03fc0f11, 0x43e00000    ; 0396c: v_med3_num_f32 v17, v17, s7, 0x43e00000
    dd 0xd6310002, 0x03fc0f02, 0x43e00000    ; 03978: v_med3_num_f32 v2, v2, s7, 0x43e00000
    dd 0xd6310003, 0x03fc0f03, 0x43e00000    ; 03984: v_med3_num_f32 v3, v3, s7, 0x43e00000
    dd 0xd6310004, 0x03fc0f04, 0x43e00000    ; 03990: v_med3_num_f32 v4, v4, s7, 0x43e00000
    dd 0xd6310005, 0x03fc0f05, 0x43e00000    ; 0399c: v_med3_num_f32 v5, v5, s7, 0x43e00000
    dd 0xd6310006, 0x03fc0f06, 0x43e00000    ; 039a8: v_med3_num_f32 v6, v6, s7, 0x43e00000
    dd 0xd6310007, 0x03fc0f07, 0x43e00000    ; 039b4: v_med3_num_f32 v7, v7, s7, 0x43e00000
    dd 0xd6310008, 0x03fc0f08, 0x43e00000    ; 039c0: v_med3_num_f32 v8, v8, s7, 0x43e00000
    dd 0xd6310009, 0x03fc0f09, 0x43e00000    ; 039cc: v_med3_num_f32 v9, v9, s7, 0x43e00000
    dd 0xd769001a, 0x0202170a    ; 039d8: v_cvt_pk_fp8_f32 v26.l, v10, v11
    dd 0xd769401a, 0x02021b0c    ; 039e0: v_cvt_pk_fp8_f32 v26.h, v12, v13 op_sel:[0,0,1]
    dd 0xd769001b, 0x02021f0e    ; 039e8: v_cvt_pk_fp8_f32 v27.l, v14, v15
    dd 0xd769401b, 0x02022310    ; 039f0: v_cvt_pk_fp8_f32 v27.h, v16, v17 op_sel:[0,0,1]
    dd 0xd7690018, 0x02020702    ; 039f8: v_cvt_pk_fp8_f32 v24.l, v2, v3
    dd 0xd7694018, 0x02020b04    ; 03a00: v_cvt_pk_fp8_f32 v24.h, v4, v5 op_sel:[0,0,1]
    dd 0xd7690019, 0x02020f06    ; 03a08: v_cvt_pk_fp8_f32 v25.l, v6, v7
    dd 0xd7694019, 0x02021308    ; 03a10: v_cvt_pk_fp8_f32 v25.h, v8, v9 op_sel:[0,0,1]
    dd 0x4a042aff, 0x00001000    ; 03a18: v_add_nc_u32_e32 v2, 0x1000, v21
    dd 0xd9384644, 0x00181a02    ; 03a20: ds_store_2addr_b64 v2, v[26:27], v[24:25] offset0:68 offset1:70
    dd 0x8b7e6a7e    ; 03a28: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0x32042497    ; 03a2c: v_lshrrev_b32_e32 v2, 23, v18
    dd 0xd8784881, 0x00000216    ; 03a30: ds_store_b8 v22, v2 offset:18561
    dd 0x8c7e007e    ; 03a38: s_or_b32 exec_lo, exec_lo, s0
    dd 0xd6580002, 0x02c045e3    ; 03a3c: v_or3_b32 v2, v227, s34, 48
    dd 0xbf8704a1    ; 03a44: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44c0000, 0x0202040e    ; 03a48: v_cmp_gt_u32_e64 s0, s14, v2
    dd 0x8c070004    ; 03a50: s_or_b32 s7, s4, s0
    dd 0xbe802007    ; 03a54: s_and_saveexec_b32 s0, s7
    dd 0xbfa503bd    ; 03a58: s_cbranch_execz 957
    dd 0x7e243a80    ; 03a5c: v_mov_b64_e32 v[18:19], 0
    dd 0x8b077e03    ; 03a60: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1000b    ; 03a64: s_cbranch_scc0 11
    dd 0xca200080, 0x0303c622    ; 03a68: v_dual_mov_b32 v3, 0 :: v_dual_add_nc_u32 v2, s34, v227
    dd 0xbf8700c1    ; 03a70: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xd6520004, 0x01310502    ; 03a74: v_lshl_add_u64 v[4:5], v[2:3], 2, s[76:77]
    dd 0xee05007c, 0x00000002, 0x0000c004    ; 03a7c: global_load_b32 v2, v[4:5], off offset:192
    dd 0xbfc00000    ; 03a88: s_wait_loadcnt 0x0
    dd 0x3e040488    ; 03a8c: v_lshlrev_b64_e32 v[2:3], 8, v[2:3]
    dd 0x5024041e    ; 03a90: v_add_nc_u64_e32 v[18:19], s[30:31], v[2:3]
    dd 0xd6100002, 0x0205217a    ; 03a94: v_bfe_u32 v2, v122, 16, 1
    dd 0xd6100003, 0x02052172    ; 03a9c: v_bfe_u32 v3, v114, 16, 1
    dd 0xd6100004, 0x0205217b    ; 03aa4: v_bfe_u32 v4, v123, 16, 1
    dd 0xd6100005, 0x02052173    ; 03aac: v_bfe_u32 v5, v115, 16, 1
    dd 0xd6100006, 0x0205217c    ; 03ab4: v_bfe_u32 v6, v124, 16, 1
    dd 0xd6100007, 0x02052174    ; 03abc: v_bfe_u32 v7, v116, 16, 1
    dd 0xd6550002, 0x03fe057a, 0x00007fff    ; 03ac4: v_add3_u32 v2, v122, v2, 0x7fff
    dd 0xd6550003, 0x03fe0772, 0x00007fff    ; 03ad0: v_add3_u32 v3, v114, v3, 0x7fff
    dd 0xd6550004, 0x03fe097b, 0x00007fff    ; 03adc: v_add3_u32 v4, v123, v4, 0x7fff
    dd 0xd6550005, 0x03fe0b73, 0x00007fff    ; 03ae8: v_add3_u32 v5, v115, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d7c, 0x00007fff    ; 03af4: v_add3_u32 v6, v124, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f74, 0x00007fff    ; 03b00: v_add3_u32 v7, v116, v7, 0x7fff
    dd 0x361404ff, 0xffff0000    ; 03b0c: v_and_b32_e32 v10, 0xffff0000, v2
    dd 0x360406ff, 0xffff0000    ; 03b14: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x361608ff, 0xffff0000    ; 03b1c: v_and_b32_e32 v11, 0xffff0000, v4
    dd 0x36060aff, 0xffff0000    ; 03b24: v_and_b32_e32 v3, 0xffff0000, v5
    dd 0x36180cff, 0xffff0000    ; 03b2c: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0x36080eff, 0xffff0000    ; 03b34: v_and_b32_e32 v4, 0xffff0000, v7
    dd 0xd6100005, 0x0205217d    ; 03b3c: v_bfe_u32 v5, v125, 16, 1
    dd 0xd6100006, 0x02052175    ; 03b44: v_bfe_u32 v6, v117, 16, 1
    dd 0xd6100007, 0x0205217e    ; 03b4c: v_bfe_u32 v7, v126, 16, 1
    dd 0xd6100008, 0x02052176    ; 03b54: v_bfe_u32 v8, v118, 16, 1
    dd 0xd6100009, 0x0205217f    ; 03b5c: v_bfe_u32 v9, v127, 16, 1
    dd 0xd6550005, 0x03fe0b7d, 0x00007fff    ; 03b64: v_add3_u32 v5, v125, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d75, 0x00007fff    ; 03b70: v_add3_u32 v6, v117, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f7e, 0x00007fff    ; 03b7c: v_add3_u32 v7, v126, v7, 0x7fff
    dd 0xd6550008, 0x03fe1176, 0x00007fff    ; 03b88: v_add3_u32 v8, v118, v8, 0x7fff
    dd 0xd6550009, 0x03fe137f, 0x00007fff    ; 03b94: v_add3_u32 v9, v127, v9, 0x7fff
    dd 0x361a0aff, 0xffff0000    ; 03ba0: v_and_b32_e32 v13, 0xffff0000, v5
    dd 0x360a0cff, 0xffff0000    ; 03ba8: v_and_b32_e32 v5, 0xffff0000, v6
    dd 0x361c0eff, 0xffff0000    ; 03bb0: v_and_b32_e32 v14, 0xffff0000, v7
    dd 0x360c10ff, 0xffff0000    ; 03bb8: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0x361e12ff, 0xffff0000    ; 03bc0: v_and_b32_e32 v15, 0xffff0000, v9
    dd 0xd6100007, 0x02052177    ; 03bc8: v_bfe_u32 v7, v119, 16, 1
    dd 0xd6100008, 0x02052180    ; 03bd0: v_bfe_u32 v8, v128, 16, 1
    dd 0xd6100009, 0x02052178    ; 03bd8: v_bfe_u32 v9, v120, 16, 1
    dd 0xd6100010, 0x02052181    ; 03be0: v_bfe_u32 v16, v129, 16, 1
    dd 0xd6100011, 0x02052179    ; 03be8: v_bfe_u32 v17, v121, 16, 1
    dd 0xd6550007, 0x03fe0f77, 0x00007fff    ; 03bf0: v_add3_u32 v7, v119, v7, 0x7fff
    dd 0xd6550008, 0x03fe1180, 0x00007fff    ; 03bfc: v_add3_u32 v8, v128, v8, 0x7fff
    dd 0xd6550009, 0x03fe1378, 0x00007fff    ; 03c08: v_add3_u32 v9, v120, v9, 0x7fff
    dd 0xd6550015, 0x03fe2181, 0x00007fff    ; 03c14: v_add3_u32 v21, v129, v16, 0x7fff
    dd 0xd6550016, 0x03fe2379, 0x00007fff    ; 03c20: v_add3_u32 v22, v121, v17, 0x7fff
    dd 0x360e0eff, 0xffff0000    ; 03c2c: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x362010ff, 0xffff0000    ; 03c34: v_and_b32_e32 v16, 0xffff0000, v8
    dd 0x361012ff, 0xffff0000    ; 03c3c: v_and_b32_e32 v8, 0xffff0000, v9
    dd 0x36222aff, 0xffff0000    ; 03c44: v_and_b32_e32 v17, 0xffff0000, v21
    dd 0x36122cff, 0xffff0000    ; 03c4c: v_and_b32_e32 v9, 0xffff0000, v22
    dd 0x8b077e03    ; 03c54: s_and_b32 s7, s3, exec_lo
    dd 0xbfa100d6    ; 03c58: s_cbranch_scc0 214
    dd 0x9307ff02, 0x00040005    ; 03c5c: s_bfe_u32 s7, s2, 0x40005
    dd 0xbf870009    ; 03c64: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0a8e07    ; 03c68: s_cmp_lt_u32 s7, 14
    dd 0xbfa200d1    ; 03c6c: s_cbranch_scc1 209
    dd 0x84078407    ; 03c70: s_lshl_b32 s7, s7, 4
    dd 0xbf870099    ; 03c74: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd647001a, 0x02060207    ; 03c78: v_add_lshl_u32 v26, s7, v1, 1
    dd 0xcf216080, 0x0000009f, 0x17001a1b    ; 03c80: v_dual_mov_b32 v27, 0 :: v_dual_ashrrev_i32 v23, 31, v26
    dd 0x7e2c031a    ; 03c8c: v_mov_b32_e32 v22, v26
    dd 0xbf8701a2    ; 03c90: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6520026, 0x0449051a    ; 03c94: v_lshl_add_u64 v[38:39], v[26:27], 2, v[18:19]
    dd 0x4a343490    ; 03c9c: v_add_nc_u32_e32 v26, 16, v26
    dd 0xd6520028, 0x04490516    ; 03ca0: v_lshl_add_u64 v[40:41], v[22:23], 2, v[18:19]
    dd 0xbf870002    ; 03ca8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd652002a, 0x0449051a    ; 03cac: v_lshl_add_u64 v[42:43], v[26:27], 2, v[18:19]
    dd 0x3436349f    ; 03cb4: v_ashrrev_i32_e32 v27, 31, v26
    dd 0xbf850003    ; 03cb8: s_clause 0x3
    dd 0xee05007c, 0x00000015, 0x00000026    ; 03cbc: global_load_b32 v21, v[38:39], off
    dd 0xee05c07c, 0x00000016, 0x00000428    ; 03cc8: global_load_b128 v[22:25], v[40:41], off offset:4
    dd 0xee05007c, 0x00000021, 0x0000002a    ; 03cd4: global_load_b32 v33, v[42:43], off
    dd 0xee05807c, 0x0000001e, 0x00001428    ; 03ce0: global_load_b96 v[30:32], v[40:41], off offset:20
    dd 0xd652002c, 0x0449051a    ; 03cec: v_lshl_add_u64 v[44:45], v[26:27], 2, v[18:19]
    dd 0xbf850001    ; 03cf4: s_clause 0x1
    dd 0xee05c07c, 0x0000001a, 0x0000042c    ; 03cf8: global_load_b128 v[26:29], v[44:45], off offset:4
    dd 0xee05807c, 0x00000022, 0x0000142c    ; 03d04: global_load_b96 v[34:36], v[44:45], off offset:20
    dd 0xbfc00005    ; 03d10: s_wait_loadcnt 0x5
    dd 0xcf0c3115, 0x000a0115, 0x15000b25    ; 03d14: v_dual_mul_f32 v37, v21, v10 :: v_dual_mul_f32 v21, v21, v11
    dd 0xbfc00004    ; 03d20: s_wait_loadcnt 0x4
    dd 0xc8c61716, 0x0b0a1516    ; 03d24: v_dual_mul_f32 v11, v22, v11 :: v_dual_mul_f32 v10, v22, v10
    dd 0xc8c61917, 0x2e2e1b18    ; 03d2c: v_dual_mul_f32 v46, v23, v12 :: v_dual_mul_f32 v47, v24, v13
    dd 0xc8c61918, 0x0c0c1b17    ; 03d34: v_dual_mul_f32 v12, v24, v12 :: v_dual_mul_f32 v13, v23, v13
    dd 0xbfc00002    ; 03d3c: s_wait_loadcnt 0x2
    dd 0xc8c61d19, 0x17181f1e    ; 03d40: v_dual_mul_f32 v23, v25, v14 :: v_dual_mul_f32 v24, v30, v15
    dd 0xc8c61d1e, 0x0e0e1f19    ; 03d48: v_dual_mul_f32 v14, v30, v14 :: v_dual_mul_f32 v15, v25, v15
    dd 0xc8c6211f, 0x191e2320    ; 03d50: v_dual_mul_f32 v25, v31, v16 :: v_dual_mul_f32 v30, v32, v17
    dd 0xc8c62120, 0x1010231f    ; 03d58: v_dual_mul_f32 v16, v32, v16 :: v_dual_mul_f32 v17, v31, v17
    dd 0x08161725    ; 03d60: v_sub_f32_e32 v11, v37, v11
    dd 0x06141515    ; 03d64: v_add_f32_e32 v10, v21, v10
    dd 0xc8c60521, 0x16200721    ; 03d68: v_dual_mul_f32 v22, v33, v2 :: v_dual_mul_f32 v33, v33, v3
    dd 0xbfc00001    ; 03d70: s_wait_loadcnt 0x1
    dd 0xc8c6071a, 0x0302051a    ; 03d74: v_dual_mul_f32 v3, v26, v3 :: v_dual_mul_f32 v2, v26, v2
    dd 0xc9485f2e, 0x150c190d    ; 03d7c: v_dual_sub_f32 v21, v46, v47 :: v_dual_add_f32 v12, v13, v12
    dd 0xc8c6091b, 0x0d1a0b1c    ; 03d84: v_dual_mul_f32 v13, v27, v4 :: v_dual_mul_f32 v26, v28, v5
    dd 0xc8c6091c, 0x04040b1b    ; 03d8c: v_dual_mul_f32 v4, v28, v4 :: v_dual_mul_f32 v5, v27, v5
    dd 0x082e3117    ; 03d94: v_sub_f32_e32 v23, v23, v24
    dd 0xbfc00000    ; 03d98: s_wait_loadcnt 0x0
    dd 0xcf10310f, 0x000e0122, 0x1800070e    ; 03d9c: v_dual_add_f32 v14, v15, v14 :: v_dual_mul_f32 v24, v34, v7
    dd 0xc8c60d1d, 0x0f060d22    ; 03da8: v_dual_mul_f32 v15, v29, v6 :: v_dual_mul_f32 v6, v34, v6
    dd 0x100e0f1d    ; 03db0: v_mul_f32_e32 v7, v29, v7
    dd 0x08323d19    ; 03db4: v_sub_f32_e32 v25, v25, v30
    dd 0xc9062111, 0x101a1324    ; 03db8: v_dual_add_f32 v16, v17, v16 :: v_dual_mul_f32 v27, v36, v9
    dd 0xc8c61123, 0x11081124    ; 03dc0: v_dual_mul_f32 v17, v35, v8 :: v_dual_mul_f32 v8, v36, v8
    dd 0x10121323    ; 03dc8: v_mul_f32_e32 v9, v35, v9
    dd 0xd610001c, 0x0205210b    ; 03dcc: v_bfe_u32 v28, v11, 16, 1
    dd 0xd610001d, 0x0205210a    ; 03dd4: v_bfe_u32 v29, v10, 16, 1
    dd 0xc9480716, 0x03020521    ; 03ddc: v_dual_sub_f32 v3, v22, v3 :: v_dual_add_f32 v2, v33, v2
    dd 0xd6100016, 0x02052115    ; 03de4: v_bfe_u32 v22, v21, 16, 1
    dd 0xd610001e, 0x0205210c    ; 03dec: v_bfe_u32 v30, v12, 16, 1
    dd 0xcf14510d, 0x001a010f, 0x1800181a    ; 03df4: v_dual_sub_f32 v26, v13, v26 :: v_dual_sub_f32 v24, v15, v24
    dd 0xcf104105, 0x00040107, 0x06000604    ; 03e00: v_dual_add_f32 v4, v5, v4 :: v_dual_add_f32 v6, v7, v6
    dd 0xd6100005, 0x02052117    ; 03e0c: v_bfe_u32 v5, v23, 16, 1
    dd 0xd610000d, 0x0205210e    ; 03e14: v_bfe_u32 v13, v14, 16, 1
    dd 0x06101109    ; 03e1c: v_add_f32_e32 v8, v9, v8
    dd 0xd6550009, 0x03fe390b, 0x00007fff    ; 03e20: v_add3_u32 v9, v11, v28, 0x7fff
    dd 0x08223711    ; 03e2c: v_sub_f32_e32 v17, v17, v27
    dd 0xd655000b, 0x03fe3b0a, 0x00007fff    ; 03e30: v_add3_u32 v11, v10, v29, 0x7fff
    dd 0xd6100007, 0x02052119    ; 03e3c: v_bfe_u32 v7, v25, 16, 1
    dd 0xd610000f, 0x02052110    ; 03e44: v_bfe_u32 v15, v16, 16, 1
    dd 0xd610001b, 0x02052103    ; 03e4c: v_bfe_u32 v27, v3, 16, 1
    dd 0xd610001c, 0x02052102    ; 03e54: v_bfe_u32 v28, v2, 16, 1
    dd 0xd6550015, 0x03fe2d15, 0x00007fff    ; 03e5c: v_add3_u32 v21, v21, v22, 0x7fff
    dd 0xd6550016, 0x03fe3d0c, 0x00007fff    ; 03e68: v_add3_u32 v22, v12, v30, 0x7fff
    dd 0xd610001d, 0x0205211a    ; 03e74: v_bfe_u32 v29, v26, 16, 1
    dd 0xd610001e, 0x02052104    ; 03e7c: v_bfe_u32 v30, v4, 16, 1
    dd 0xd6550005, 0x03fe0b17, 0x00007fff    ; 03e84: v_add3_u32 v5, v23, v5, 0x7fff
    dd 0xd6550017, 0x03fe1b0e, 0x00007fff    ; 03e90: v_add3_u32 v23, v14, v13, 0x7fff
    dd 0xd610001f, 0x02052118    ; 03e9c: v_bfe_u32 v31, v24, 16, 1
    dd 0xd6100020, 0x02052106    ; 03ea4: v_bfe_u32 v32, v6, 16, 1
    dd 0x361412ff, 0xffff0000    ; 03eac: v_and_b32_e32 v10, 0xffff0000, v9
    dd 0xd6100021, 0x02052111    ; 03eb4: v_bfe_u32 v33, v17, 16, 1
    dd 0x361616ff, 0xffff0000    ; 03ebc: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0xd6100022, 0x02052108    ; 03ec4: v_bfe_u32 v34, v8, 16, 1
    dd 0xd6550007, 0x03fe0f19, 0x00007fff    ; 03ecc: v_add3_u32 v7, v25, v7, 0x7fff
    dd 0xd6550019, 0x03fe1f10, 0x00007fff    ; 03ed8: v_add3_u32 v25, v16, v15, 0x7fff
    dd 0xd6550003, 0x03fe3703, 0x00007fff    ; 03ee4: v_add3_u32 v3, v3, v27, 0x7fff
    dd 0xd6550009, 0x03fe3902, 0x00007fff    ; 03ef0: v_add3_u32 v9, v2, v28, 0x7fff
    dd 0x36182aff, 0xffff0000    ; 03efc: v_and_b32_e32 v12, 0xffff0000, v21
    dd 0x361a2cff, 0xffff0000    ; 03f04: v_and_b32_e32 v13, 0xffff0000, v22
    dd 0xd6550015, 0x03fe3b1a, 0x00007fff    ; 03f0c: v_add3_u32 v21, v26, v29, 0x7fff
    dd 0xd6550016, 0x03fe3d04, 0x00007fff    ; 03f18: v_add3_u32 v22, v4, v30, 0x7fff
    dd 0x361e2eff, 0xffff0000    ; 03f24: v_and_b32_e32 v15, 0xffff0000, v23
    dd 0xd6550017, 0x03fe3f18, 0x00007fff    ; 03f2c: v_add3_u32 v23, v24, v31, 0x7fff
    dd 0xd6550018, 0x03fe4106, 0x00007fff    ; 03f38: v_add3_u32 v24, v6, v32, 0x7fff
    dd 0xd6550011, 0x03fe4311, 0x00007fff    ; 03f44: v_add3_u32 v17, v17, v33, 0x7fff
    dd 0xd655001a, 0x03fe4508, 0x00007fff    ; 03f50: v_add3_u32 v26, v8, v34, 0x7fff
    dd 0x361c0aff, 0xffff0000    ; 03f5c: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x36200eff, 0xffff0000    ; 03f64: v_and_b32_e32 v16, 0xffff0000, v7
    dd 0x360406ff, 0xffff0000    ; 03f6c: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x360612ff, 0xffff0000    ; 03f74: v_and_b32_e32 v3, 0xffff0000, v9
    dd 0x36082aff, 0xffff0000    ; 03f7c: v_and_b32_e32 v4, 0xffff0000, v21
    dd 0x360a2cff, 0xffff0000    ; 03f84: v_and_b32_e32 v5, 0xffff0000, v22
    dd 0x360c2eff, 0xffff0000    ; 03f8c: v_and_b32_e32 v6, 0xffff0000, v23
    dd 0x360e30ff, 0xffff0000    ; 03f94: v_and_b32_e32 v7, 0xffff0000, v24
    dd 0x361022ff, 0xffff0000    ; 03f9c: v_and_b32_e32 v8, 0xffff0000, v17
    dd 0x361234ff, 0xffff0000    ; 03fa4: v_and_b32_e32 v9, 0xffff0000, v26
    dd 0x362232ff, 0xffff0000    ; 03fac: v_and_b32_e32 v17, 0xffff0000, v25
    dd 0xd62a0515, 0x0409010a    ; 03fb4: v_max3_num_f32 v21, |v10|, 0, |v2|
    dd 0x7f323880    ; 03fbc: v_mov_b16_e32 v25.h, 0
    dd 0xbf870112    ; 03fc0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0615, 0x040e1715    ; 03fc4: v_max3_num_f32 v21, v21, |v11|, |v3|
    dd 0xd644001a, 0x03fe3319, 0x07060302    ; 03fcc: v_perm_b32 v26, v25, v25, 0x7060302
    dd 0xbf870242    ; 03fd8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xd62a0615, 0x04121915    ; 03fdc: v_max3_num_f32 v21, v21, |v12|, |v4|
    dd 0xd644001b, 0x03fe3319, 0x07060302    ; 03fe4: v_perm_b32 v27, v25, v25, 0x7060302
    dd 0xd6440018, 0x03fe3319, 0x07060302    ; 03ff0: v_perm_b32 v24, v25, v25, 0x7060302
    dd 0x7e323999    ; 03ffc: v_mov_b16_e32 v25.l, v25.h
    dd 0xd62a0615, 0x04161b15    ; 04000: v_max3_num_f32 v21, v21, |v13|, |v5|
    dd 0xbf870091    ; 04008: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0615, 0x041a1d15    ; 0400c: v_max3_num_f32 v21, v21, |v14|, |v6|
    dd 0xd62a0615, 0x041e1f15    ; 04014: v_max3_num_f32 v21, v21, |v15|, |v7|
    dd 0xbf870091    ; 0401c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0615, 0x04222115    ; 04020: v_max3_num_f32 v21, v21, |v16|, |v8|
    dd 0xd62a0615, 0x04262315    ; 04028: v_max3_num_f32 v21, v21, |v17|, |v9|
    dd 0xbf870091    ; 04030: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6730016, 0x02812115    ; 04034: v_permlane_xor_b32 v22, v21, 16, 32
    dd 0xd62a0015, 0x03fe2d15, 0x38d1b717    ; 0403c: v_max3_num_f32 v21, v21, v22, 0x38d1b717
    dd 0xbf870091    ; 04048: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x102a2aff, 0x3b124925    ; 0404c: v_mul_f32_e32 v21, 0x3b124925, v21
    dd 0x4a2c2aff, 0x007fffff    ; 04054: v_add_nc_u32_e32 v22, 0x7fffff, v21
    dd 0xd60b0015, 0x0019ffe3, 0x00000090    ; 0405c: v_mad_u32_u24 v21, v227, 0x90, s6
    dd 0xbe8600ff, 0xc3e00000    ; 04068: s_mov_b32 s6, 0xc3e00000
    dd 0xbe8700ff, 0xff800000    ; 04070: s_mov_b32 s7, 0xff800000
    dd 0xbf870481    ; 04078: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf412115, 0x00140007, 0x17401614    ; 0407c: v_dual_add_nc_u32 v20, v21, v20 :: v_dual_bitop2_b32 v23, s7, v22 bitop3:0x40
    dd 0xd6560015, 0x001505e3    ; 04088: v_lshl_or_b32 v21, v227, 2, s5
    dd 0xbf870092    ; 04090: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c2e2eff, 0x7f000000    ; 04094: v_sub_nc_u32_e32 v23, 0x7f000000, v23
    dd 0xc8c62f11, 0x11022f02    ; 0409c: v_dual_mul_f32 v17, v17, v23 :: v_dual_mul_f32 v2, v2, v23
    dd 0xc8c62f03, 0x03042f04    ; 040a4: v_dual_mul_f32 v3, v3, v23 :: v_dual_mul_f32 v4, v4, v23
    dd 0xc8c62f0a, 0x0a0a2f0b    ; 040ac: v_dual_mul_f32 v10, v10, v23 :: v_dual_mul_f32 v11, v11, v23
    dd 0xc8c62f0c, 0x0c0c2f0d    ; 040b4: v_dual_mul_f32 v12, v12, v23 :: v_dual_mul_f32 v13, v13, v23
    dd 0xc8c62f0e, 0x0e0e2f0f    ; 040bc: v_dual_mul_f32 v14, v14, v23 :: v_dual_mul_f32 v15, v15, v23
    dd 0xc8c62f10, 0x10042f05    ; 040c4: v_dual_mul_f32 v16, v16, v23 :: v_dual_mul_f32 v5, v5, v23
    dd 0xc8c62f06, 0x06062f07    ; 040cc: v_dual_mul_f32 v6, v6, v23 :: v_dual_mul_f32 v7, v7, v23
    dd 0xc8c62f08, 0x08082f09    ; 040d4: v_dual_mul_f32 v8, v8, v23 :: v_dual_mul_f32 v9, v9, v23
    dd 0xd6310002, 0x03fc0d02, 0x43e00000    ; 040dc: v_med3_num_f32 v2, v2, s6, 0x43e00000
    dd 0xd6310003, 0x03fc0d03, 0x43e00000    ; 040e8: v_med3_num_f32 v3, v3, s6, 0x43e00000
    dd 0xd631000a, 0x03fc0d0a, 0x43e00000    ; 040f4: v_med3_num_f32 v10, v10, s6, 0x43e00000
    dd 0xd631000b, 0x03fc0d0b, 0x43e00000    ; 04100: v_med3_num_f32 v11, v11, s6, 0x43e00000
    dd 0xd631000c, 0x03fc0d0c, 0x43e00000    ; 0410c: v_med3_num_f32 v12, v12, s6, 0x43e00000
    dd 0xd631000d, 0x03fc0d0d, 0x43e00000    ; 04118: v_med3_num_f32 v13, v13, s6, 0x43e00000
    dd 0xd631000e, 0x03fc0d0e, 0x43e00000    ; 04124: v_med3_num_f32 v14, v14, s6, 0x43e00000
    dd 0xd631000f, 0x03fc0d0f, 0x43e00000    ; 04130: v_med3_num_f32 v15, v15, s6, 0x43e00000
    dd 0xd6310010, 0x03fc0d10, 0x43e00000    ; 0413c: v_med3_num_f32 v16, v16, s6, 0x43e00000
    dd 0xd6310011, 0x03fc0d11, 0x43e00000    ; 04148: v_med3_num_f32 v17, v17, s6, 0x43e00000
    dd 0xd6310004, 0x03fc0d04, 0x43e00000    ; 04154: v_med3_num_f32 v4, v4, s6, 0x43e00000
    dd 0xd6310005, 0x03fc0d05, 0x43e00000    ; 04160: v_med3_num_f32 v5, v5, s6, 0x43e00000
    dd 0xd6310006, 0x03fc0d06, 0x43e00000    ; 0416c: v_med3_num_f32 v6, v6, s6, 0x43e00000
    dd 0xd6310007, 0x03fc0d07, 0x43e00000    ; 04178: v_med3_num_f32 v7, v7, s6, 0x43e00000
    dd 0xd6310008, 0x03fc0d08, 0x43e00000    ; 04184: v_med3_num_f32 v8, v8, s6, 0x43e00000
    dd 0xd7690018, 0x02020702    ; 04190: v_cvt_pk_fp8_f32 v24.l, v2, v3
    dd 0x4a0428ff, 0x00001800    ; 04198: v_add_nc_u32_e32 v2, 0x1800, v20
    dd 0xd6310009, 0x03fc0d09, 0x43e00000    ; 041a0: v_med3_num_f32 v9, v9, s6, 0x43e00000
    dd 0xd769001a, 0x0202170a    ; 041ac: v_cvt_pk_fp8_f32 v26.l, v10, v11
    dd 0xd769401a, 0x02021b0c    ; 041b4: v_cvt_pk_fp8_f32 v26.h, v12, v13 op_sel:[0,0,1]
    dd 0xd769001b, 0x02021f0e    ; 041bc: v_cvt_pk_fp8_f32 v27.l, v14, v15
    dd 0xd769401b, 0x02022310    ; 041c4: v_cvt_pk_fp8_f32 v27.h, v16, v17 op_sel:[0,0,1]
    dd 0xd7694018, 0x02020b04    ; 041cc: v_cvt_pk_fp8_f32 v24.h, v4, v5 op_sel:[0,0,1]
    dd 0xd7690019, 0x02020f06    ; 041d4: v_cvt_pk_fp8_f32 v25.l, v6, v7
    dd 0xd7694019, 0x02021308    ; 041dc: v_cvt_pk_fp8_f32 v25.h, v8, v9 op_sel:[0,0,1]
    dd 0xd9386260, 0x00181a02    ; 041e4: ds_store_2addr_b64 v2, v[26:27], v[24:25] offset0:96 offset1:98
    dd 0xbe85206a    ; 041ec: s_and_saveexec_b32 s5, vcc_lo
    dd 0x32042c97    ; 041f0: v_lshrrev_b32_e32 v2, 23, v22
    dd 0xd87848c0, 0x00000215    ; 041f4: ds_store_b8 v21, v2 offset:18624
    dd 0x8c7e057e    ; 041fc: s_or_b32 exec_lo, exec_lo, s5
    dd 0xd6100002, 0x0205216a    ; 04200: v_bfe_u32 v2, v106, 16, 1
    dd 0xd6100003, 0x02052162    ; 04208: v_bfe_u32 v3, v98, 16, 1
    dd 0xd6100004, 0x0205216b    ; 04210: v_bfe_u32 v4, v107, 16, 1
    dd 0xd6100005, 0x02052163    ; 04218: v_bfe_u32 v5, v99, 16, 1
    dd 0xd6100006, 0x0205216c    ; 04220: v_bfe_u32 v6, v108, 16, 1
    dd 0xd6100007, 0x02052164    ; 04228: v_bfe_u32 v7, v100, 16, 1
    dd 0xd6550002, 0x03fe056a, 0x00007fff    ; 04230: v_add3_u32 v2, v106, v2, 0x7fff
    dd 0xd6550003, 0x03fe0762, 0x00007fff    ; 0423c: v_add3_u32 v3, v98, v3, 0x7fff
    dd 0xd6550004, 0x03fe096b, 0x00007fff    ; 04248: v_add3_u32 v4, v107, v4, 0x7fff
    dd 0xd6550005, 0x03fe0b63, 0x00007fff    ; 04254: v_add3_u32 v5, v99, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d6c, 0x00007fff    ; 04260: v_add3_u32 v6, v108, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f64, 0x00007fff    ; 0426c: v_add3_u32 v7, v100, v7, 0x7fff
    dd 0x361404ff, 0xffff0000    ; 04278: v_and_b32_e32 v10, 0xffff0000, v2
    dd 0x360406ff, 0xffff0000    ; 04280: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x361608ff, 0xffff0000    ; 04288: v_and_b32_e32 v11, 0xffff0000, v4
    dd 0x36060aff, 0xffff0000    ; 04290: v_and_b32_e32 v3, 0xffff0000, v5
    dd 0x36180cff, 0xffff0000    ; 04298: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0x36080eff, 0xffff0000    ; 042a0: v_and_b32_e32 v4, 0xffff0000, v7
    dd 0xd6100005, 0x0205216d    ; 042a8: v_bfe_u32 v5, v109, 16, 1
    dd 0xd6100006, 0x02052165    ; 042b0: v_bfe_u32 v6, v101, 16, 1
    dd 0xd6100007, 0x0205216e    ; 042b8: v_bfe_u32 v7, v110, 16, 1
    dd 0xd6100008, 0x02052166    ; 042c0: v_bfe_u32 v8, v102, 16, 1
    dd 0xd6100009, 0x0205216f    ; 042c8: v_bfe_u32 v9, v111, 16, 1
    dd 0xd6550005, 0x03fe0b6d, 0x00007fff    ; 042d0: v_add3_u32 v5, v109, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d65, 0x00007fff    ; 042dc: v_add3_u32 v6, v101, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f6e, 0x00007fff    ; 042e8: v_add3_u32 v7, v110, v7, 0x7fff
    dd 0xd6550008, 0x03fe1166, 0x00007fff    ; 042f4: v_add3_u32 v8, v102, v8, 0x7fff
    dd 0xd6550009, 0x03fe136f, 0x00007fff    ; 04300: v_add3_u32 v9, v111, v9, 0x7fff
    dd 0x361a0aff, 0xffff0000    ; 0430c: v_and_b32_e32 v13, 0xffff0000, v5
    dd 0x360a0cff, 0xffff0000    ; 04314: v_and_b32_e32 v5, 0xffff0000, v6
    dd 0x361c0eff, 0xffff0000    ; 0431c: v_and_b32_e32 v14, 0xffff0000, v7
    dd 0x360c10ff, 0xffff0000    ; 04324: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0x361e12ff, 0xffff0000    ; 0432c: v_and_b32_e32 v15, 0xffff0000, v9
    dd 0xd6100007, 0x02052167    ; 04334: v_bfe_u32 v7, v103, 16, 1
    dd 0xd6100008, 0x02052170    ; 0433c: v_bfe_u32 v8, v112, 16, 1
    dd 0xd6100009, 0x02052168    ; 04344: v_bfe_u32 v9, v104, 16, 1
    dd 0xd6100010, 0x02052171    ; 0434c: v_bfe_u32 v16, v113, 16, 1
    dd 0xd6100011, 0x02052169    ; 04354: v_bfe_u32 v17, v105, 16, 1
    dd 0xd6550007, 0x03fe0f67, 0x00007fff    ; 0435c: v_add3_u32 v7, v103, v7, 0x7fff
    dd 0xd6550008, 0x03fe1170, 0x00007fff    ; 04368: v_add3_u32 v8, v112, v8, 0x7fff
    dd 0xd6550009, 0x03fe1368, 0x00007fff    ; 04374: v_add3_u32 v9, v104, v9, 0x7fff
    dd 0xd6550016, 0x03fe2171, 0x00007fff    ; 04380: v_add3_u32 v22, v113, v16, 0x7fff
    dd 0xd6550017, 0x03fe2369, 0x00007fff    ; 0438c: v_add3_u32 v23, v105, v17, 0x7fff
    dd 0x360e0eff, 0xffff0000    ; 04398: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x362010ff, 0xffff0000    ; 043a0: v_and_b32_e32 v16, 0xffff0000, v8
    dd 0x361012ff, 0xffff0000    ; 043a8: v_and_b32_e32 v8, 0xffff0000, v9
    dd 0x36222cff, 0xffff0000    ; 043b0: v_and_b32_e32 v17, 0xffff0000, v22
    dd 0x36122eff, 0xffff0000    ; 043b8: v_and_b32_e32 v9, 0xffff0000, v23
    dd 0x8b037e03    ; 043c0: s_and_b32 s3, s3, exec_lo
    dd 0xbfa100d8    ; 043c4: s_cbranch_scc0 216
    dd 0x8102a002    ; 043c8: s_add_co_i32 s2, s2, 32
    dd 0xbf870499    ; 043cc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x9302ff02, 0x00040005    ; 043d0: s_bfe_u32 s2, s2, 0x40005
    dd 0xbf0a8e02    ; 043d8: s_cmp_lt_u32 s2, 14
    dd 0xbfa200d2    ; 043dc: s_cbranch_scc1 210
    dd 0x84028402    ; 043e0: s_lshl_b32 s2, s2, 4
    dd 0xbf870099    ; 043e4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd647001a, 0x02060202    ; 043e8: v_add_lshl_u32 v26, s2, v1, 1
    dd 0xcf216080, 0x0000009f, 0x17001a1b    ; 043f0: v_dual_mov_b32 v27, 0 :: v_dual_ashrrev_i32 v23, 31, v26
    dd 0x7e2c031a    ; 043fc: v_mov_b32_e32 v22, v26
    dd 0xbf8701a2    ; 04400: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6520026, 0x0449051a    ; 04404: v_lshl_add_u64 v[38:39], v[26:27], 2, v[18:19]
    dd 0x4a343490    ; 0440c: v_add_nc_u32_e32 v26, 16, v26
    dd 0xd6520028, 0x04490516    ; 04410: v_lshl_add_u64 v[40:41], v[22:23], 2, v[18:19]
    dd 0xbf870002    ; 04418: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd652002a, 0x0449051a    ; 0441c: v_lshl_add_u64 v[42:43], v[26:27], 2, v[18:19]
    dd 0x3436349f    ; 04424: v_ashrrev_i32_e32 v27, 31, v26
    dd 0xbf850003    ; 04428: s_clause 0x3
    dd 0xee05007c, 0x00000001, 0x00000026    ; 0442c: global_load_b32 v1, v[38:39], off
    dd 0xee05c07c, 0x00000016, 0x00000428    ; 04438: global_load_b128 v[22:25], v[40:41], off offset:4
    dd 0xee05007c, 0x00000021, 0x0000002a    ; 04444: global_load_b32 v33, v[42:43], off
    dd 0xee05807c, 0x0000001e, 0x00001428    ; 04450: global_load_b96 v[30:32], v[40:41], off offset:20
    dd 0xd6520012, 0x0449051a    ; 0445c: v_lshl_add_u64 v[18:19], v[26:27], 2, v[18:19]
    dd 0xbf850001    ; 04464: s_clause 0x1
    dd 0xee05c07c, 0x0000001a, 0x00000412    ; 04468: global_load_b128 v[26:29], v[18:19], off offset:4
    dd 0xee05807c, 0x00000022, 0x00001412    ; 04474: global_load_b96 v[34:36], v[18:19], off offset:20
    dd 0xbfc00005    ; 04480: s_wait_loadcnt 0x5
    dd 0xcf0c3101, 0x000a0101, 0x01000b25    ; 04484: v_dual_mul_f32 v37, v1, v10 :: v_dual_mul_f32 v1, v1, v11
    dd 0xbfc00004    ; 04490: s_wait_loadcnt 0x4
    dd 0xc8c61716, 0x0b0a1516    ; 04494: v_dual_mul_f32 v11, v22, v11 :: v_dual_mul_f32 v10, v22, v10
    dd 0xc8c61917, 0x2c2c1b18    ; 0449c: v_dual_mul_f32 v44, v23, v12 :: v_dual_mul_f32 v45, v24, v13
    dd 0xc8c61918, 0x0c0c1b17    ; 044a4: v_dual_mul_f32 v12, v24, v12 :: v_dual_mul_f32 v13, v23, v13
    dd 0xbfc00002    ; 044ac: s_wait_loadcnt 0x2
    dd 0xc8c61d19, 0x17181f1e    ; 044b0: v_dual_mul_f32 v23, v25, v14 :: v_dual_mul_f32 v24, v30, v15
    dd 0xc8c61d1e, 0x0e0e1f19    ; 044b8: v_dual_mul_f32 v14, v30, v14 :: v_dual_mul_f32 v15, v25, v15
    dd 0xc8c6211f, 0x191e2320    ; 044c0: v_dual_mul_f32 v25, v31, v16 :: v_dual_mul_f32 v30, v32, v17
    dd 0xc8c62120, 0x1010231f    ; 044c8: v_dual_mul_f32 v16, v32, v16 :: v_dual_mul_f32 v17, v31, v17
    dd 0x08161725    ; 044d0: v_sub_f32_e32 v11, v37, v11
    dd 0x06021501    ; 044d4: v_add_f32_e32 v1, v1, v10
    dd 0xc8c60521, 0x16200721    ; 044d8: v_dual_mul_f32 v22, v33, v2 :: v_dual_mul_f32 v33, v33, v3
    dd 0xbfc00001    ; 044e0: s_wait_loadcnt 0x1
    dd 0xc8c6071a, 0x0302051a    ; 044e4: v_dual_mul_f32 v3, v26, v3 :: v_dual_mul_f32 v2, v26, v2
    dd 0xcf14412c, 0x002d010d, 0x0c000c0a    ; 044ec: v_dual_sub_f32 v10, v44, v45 :: v_dual_add_f32 v12, v13, v12
    dd 0xc8c6091b, 0x0d1a0b1c    ; 044f8: v_dual_mul_f32 v13, v27, v4 :: v_dual_mul_f32 v26, v28, v5
    dd 0xc8c6091c, 0x04040b1b    ; 04500: v_dual_mul_f32 v4, v28, v4 :: v_dual_mul_f32 v5, v27, v5
    dd 0x082e3117    ; 04508: v_sub_f32_e32 v23, v23, v24
    dd 0xbfc00000    ; 0450c: s_wait_loadcnt 0x0
    dd 0xcf10310f, 0x000e0122, 0x1800070e    ; 04510: v_dual_add_f32 v14, v15, v14 :: v_dual_mul_f32 v24, v34, v7
    dd 0xc8c60d1d, 0x0f060d22    ; 0451c: v_dual_mul_f32 v15, v29, v6 :: v_dual_mul_f32 v6, v34, v6
    dd 0x100e0f1d    ; 04524: v_mul_f32_e32 v7, v29, v7
    dd 0x08323d19    ; 04528: v_sub_f32_e32 v25, v25, v30
    dd 0xc9062111, 0x101a1324    ; 0452c: v_dual_add_f32 v16, v17, v16 :: v_dual_mul_f32 v27, v36, v9
    dd 0xc8c61123, 0x11081124    ; 04534: v_dual_mul_f32 v17, v35, v8 :: v_dual_mul_f32 v8, v36, v8
    dd 0x10121323    ; 0453c: v_mul_f32_e32 v9, v35, v9
    dd 0xd610001c, 0x0205210b    ; 04540: v_bfe_u32 v28, v11, 16, 1
    dd 0xd610001d, 0x02052101    ; 04548: v_bfe_u32 v29, v1, 16, 1
    dd 0xc9480716, 0x03020521    ; 04550: v_dual_sub_f32 v3, v22, v3 :: v_dual_add_f32 v2, v33, v2
    dd 0xd6100016, 0x0205210a    ; 04558: v_bfe_u32 v22, v10, 16, 1
    dd 0xd610001e, 0x0205210c    ; 04560: v_bfe_u32 v30, v12, 16, 1
    dd 0xcf14510d, 0x001a010f, 0x1800181a    ; 04568: v_dual_sub_f32 v26, v13, v26 :: v_dual_sub_f32 v24, v15, v24
    dd 0xcf104105, 0x00040107, 0x06000604    ; 04574: v_dual_add_f32 v4, v5, v4 :: v_dual_add_f32 v6, v7, v6
    dd 0xd6100005, 0x02052117    ; 04580: v_bfe_u32 v5, v23, 16, 1
    dd 0xd610000d, 0x0205210e    ; 04588: v_bfe_u32 v13, v14, 16, 1
    dd 0xd6550001, 0x03fe3b01, 0x00007fff    ; 04590: v_add3_u32 v1, v1, v29, 0x7fff
    dd 0x06101109    ; 0459c: v_add_f32_e32 v8, v9, v8
    dd 0xd6550009, 0x03fe390b, 0x00007fff    ; 045a0: v_add3_u32 v9, v11, v28, 0x7fff
    dd 0x08223711    ; 045ac: v_sub_f32_e32 v17, v17, v27
    dd 0xd6100007, 0x02052119    ; 045b0: v_bfe_u32 v7, v25, 16, 1
    dd 0xd610000f, 0x02052110    ; 045b8: v_bfe_u32 v15, v16, 16, 1
    dd 0xd610001b, 0x02052103    ; 045c0: v_bfe_u32 v27, v3, 16, 1
    dd 0xd610001c, 0x02052102    ; 045c8: v_bfe_u32 v28, v2, 16, 1
    dd 0xd6550016, 0x03fe2d0a, 0x00007fff    ; 045d0: v_add3_u32 v22, v10, v22, 0x7fff
    dd 0xd655001d, 0x03fe3d0c, 0x00007fff    ; 045dc: v_add3_u32 v29, v12, v30, 0x7fff
    dd 0xd610001e, 0x0205211a    ; 045e8: v_bfe_u32 v30, v26, 16, 1
    dd 0xd610001f, 0x02052104    ; 045f0: v_bfe_u32 v31, v4, 16, 1
    dd 0xd6550005, 0x03fe0b17, 0x00007fff    ; 045f8: v_add3_u32 v5, v23, v5, 0x7fff
    dd 0xd6550017, 0x03fe1b0e, 0x00007fff    ; 04604: v_add3_u32 v23, v14, v13, 0x7fff
    dd 0xd6100020, 0x02052118    ; 04610: v_bfe_u32 v32, v24, 16, 1
    dd 0xd6100021, 0x02052106    ; 04618: v_bfe_u32 v33, v6, 16, 1
    dd 0x361412ff, 0xffff0000    ; 04620: v_and_b32_e32 v10, 0xffff0000, v9
    dd 0xd6100022, 0x02052111    ; 04628: v_bfe_u32 v34, v17, 16, 1
    dd 0x361602ff, 0xffff0000    ; 04630: v_and_b32_e32 v11, 0xffff0000, v1
    dd 0xd6100023, 0x02052108    ; 04638: v_bfe_u32 v35, v8, 16, 1
    dd 0xd6550007, 0x03fe0f19, 0x00007fff    ; 04640: v_add3_u32 v7, v25, v7, 0x7fff
    dd 0xd6550019, 0x03fe1f10, 0x00007fff    ; 0464c: v_add3_u32 v25, v16, v15, 0x7fff
    dd 0xd6550001, 0x03fe3703, 0x00007fff    ; 04658: v_add3_u32 v1, v3, v27, 0x7fff
    dd 0xd6550003, 0x03fe3902, 0x00007fff    ; 04664: v_add3_u32 v3, v2, v28, 0x7fff
    dd 0x36182cff, 0xffff0000    ; 04670: v_and_b32_e32 v12, 0xffff0000, v22
    dd 0xd6550009, 0x03fe3d1a, 0x00007fff    ; 04678: v_add3_u32 v9, v26, v30, 0x7fff
    dd 0xd6550016, 0x03fe3f04, 0x00007fff    ; 04684: v_add3_u32 v22, v4, v31, 0x7fff
    dd 0x361e2eff, 0xffff0000    ; 04690: v_and_b32_e32 v15, 0xffff0000, v23
    dd 0xd6550017, 0x03fe4118, 0x00007fff    ; 04698: v_add3_u32 v23, v24, v32, 0x7fff
    dd 0xd6550018, 0x03fe4306, 0x00007fff    ; 046a4: v_add3_u32 v24, v6, v33, 0x7fff
    dd 0xd6550011, 0x03fe4511, 0x00007fff    ; 046b0: v_add3_u32 v17, v17, v34, 0x7fff
    dd 0xd655001a, 0x03fe4708, 0x00007fff    ; 046bc: v_add3_u32 v26, v8, v35, 0x7fff
    dd 0x361a3aff, 0xffff0000    ; 046c8: v_and_b32_e32 v13, 0xffff0000, v29
    dd 0x361c0aff, 0xffff0000    ; 046d0: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x36200eff, 0xffff0000    ; 046d8: v_and_b32_e32 v16, 0xffff0000, v7
    dd 0x360402ff, 0xffff0000    ; 046e0: v_and_b32_e32 v2, 0xffff0000, v1
    dd 0x360606ff, 0xffff0000    ; 046e8: v_and_b32_e32 v3, 0xffff0000, v3
    dd 0x360812ff, 0xffff0000    ; 046f0: v_and_b32_e32 v4, 0xffff0000, v9
    dd 0x360a2cff, 0xffff0000    ; 046f8: v_and_b32_e32 v5, 0xffff0000, v22
    dd 0x360c2eff, 0xffff0000    ; 04700: v_and_b32_e32 v6, 0xffff0000, v23
    dd 0x360e30ff, 0xffff0000    ; 04708: v_and_b32_e32 v7, 0xffff0000, v24
    dd 0x361022ff, 0xffff0000    ; 04710: v_and_b32_e32 v8, 0xffff0000, v17
    dd 0x361234ff, 0xffff0000    ; 04718: v_and_b32_e32 v9, 0xffff0000, v26
    dd 0x362232ff, 0xffff0000    ; 04720: v_and_b32_e32 v17, 0xffff0000, v25
    dd 0xd62a0501, 0x0409010a    ; 04728: v_max3_num_f32 v1, |v10|, 0, |v2|
    dd 0x7f263880    ; 04730: v_mov_b16_e32 v19.h, 0
    dd 0xbe8200ff, 0xc3e00000    ; 04734: s_mov_b32 s2, 0xc3e00000
    dd 0xbf870112    ; 0473c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0601, 0x040e1701    ; 04740: v_max3_num_f32 v1, v1, |v11|, |v3|
    dd 0xd6440016, 0x03fe2713, 0x07060302    ; 04748: v_perm_b32 v22, v19, v19, 0x7060302
    dd 0xd6440017, 0x03fe2713, 0x07060302    ; 04754: v_perm_b32 v23, v19, v19, 0x7060302
    dd 0xbf870123    ; 04760: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd62a0601, 0x04121901    ; 04764: v_max3_num_f32 v1, v1, |v12|, |v4|
    dd 0x7e263993    ; 0476c: v_mov_b16_e32 v19.l, v19.h
    dd 0xd62a0601, 0x04161b01    ; 04770: v_max3_num_f32 v1, v1, |v13|, |v5|
    dd 0xbf870091    ; 04778: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0601, 0x041a1d01    ; 0477c: v_max3_num_f32 v1, v1, |v14|, |v6|
    dd 0xd62a0601, 0x041e1f01    ; 04784: v_max3_num_f32 v1, v1, |v15|, |v7|
    dd 0xbf870091    ; 0478c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0601, 0x04222101    ; 04790: v_max3_num_f32 v1, v1, |v16|, |v8|
    dd 0xd62a0601, 0x04262301    ; 04798: v_max3_num_f32 v1, v1, |v17|, |v9|
    dd 0xbf870091    ; 047a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6730012, 0x02812101    ; 047a4: v_permlane_xor_b32 v18, v1, 16, 32
    dd 0xd62a0001, 0x03fe2501, 0x38d1b717    ; 047ac: v_max3_num_f32 v1, v1, v18, 0x38d1b717
    dd 0xbf870091    ; 047b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100202ff, 0x3b124925    ; 047bc: v_mul_f32_e32 v1, 0x3b124925, v1
    dd 0x4a0202ff, 0x007fffff    ; 047c4: v_add_nc_u32_e32 v1, 0x7fffff, v1
    dd 0xbf870091    ; 047cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362402ff, 0xff800000    ; 047d0: v_and_b32_e32 v18, 0xff800000, v1
    dd 0x4c3024ff, 0x7f000000    ; 047d8: v_sub_nc_u32_e32 v24, 0x7f000000, v18
    dd 0xd6440012, 0x03fe2713, 0x07060302    ; 047e0: v_perm_b32 v18, v19, v19, 0x7060302
    dd 0xbf870002    ; 047ec: s_delay_alu instid0(VALU_DEP_2)
    dd 0xc8c6310a, 0x0a0a310b    ; 047f0: v_dual_mul_f32 v10, v10, v24 :: v_dual_mul_f32 v11, v11, v24
    dd 0xc8c6310c, 0x0c0c310d    ; 047f8: v_dual_mul_f32 v12, v12, v24 :: v_dual_mul_f32 v13, v13, v24
    dd 0xc8c6310e, 0x0e0e310f    ; 04800: v_dual_mul_f32 v14, v14, v24 :: v_dual_mul_f32 v15, v15, v24
    dd 0xc8c63110, 0x10103111    ; 04808: v_dual_mul_f32 v16, v16, v24 :: v_dual_mul_f32 v17, v17, v24
    dd 0xc8c63102, 0x02023103    ; 04810: v_dual_mul_f32 v2, v2, v24 :: v_dual_mul_f32 v3, v3, v24
    dd 0xc8c63104, 0x04043105    ; 04818: v_dual_mul_f32 v4, v4, v24 :: v_dual_mul_f32 v5, v5, v24
    dd 0xc8c63106, 0x06063107    ; 04820: v_dual_mul_f32 v6, v6, v24 :: v_dual_mul_f32 v7, v7, v24
    dd 0xc8c63108, 0x08083109    ; 04828: v_dual_mul_f32 v8, v8, v24 :: v_dual_mul_f32 v9, v9, v24
    dd 0xd631000a, 0x03fc050a, 0x43e00000    ; 04830: v_med3_num_f32 v10, v10, s2, 0x43e00000
    dd 0xd631000b, 0x03fc050b, 0x43e00000    ; 0483c: v_med3_num_f32 v11, v11, s2, 0x43e00000
    dd 0xd631000c, 0x03fc050c, 0x43e00000    ; 04848: v_med3_num_f32 v12, v12, s2, 0x43e00000
    dd 0xd631000d, 0x03fc050d, 0x43e00000    ; 04854: v_med3_num_f32 v13, v13, s2, 0x43e00000
    dd 0xd631000e, 0x03fc050e, 0x43e00000    ; 04860: v_med3_num_f32 v14, v14, s2, 0x43e00000
    dd 0xd631000f, 0x03fc050f, 0x43e00000    ; 0486c: v_med3_num_f32 v15, v15, s2, 0x43e00000
    dd 0xd6310010, 0x03fc0510, 0x43e00000    ; 04878: v_med3_num_f32 v16, v16, s2, 0x43e00000
    dd 0xd6310011, 0x03fc0511, 0x43e00000    ; 04884: v_med3_num_f32 v17, v17, s2, 0x43e00000
    dd 0xd6310002, 0x03fc0502, 0x43e00000    ; 04890: v_med3_num_f32 v2, v2, s2, 0x43e00000
    dd 0xd6310003, 0x03fc0503, 0x43e00000    ; 0489c: v_med3_num_f32 v3, v3, s2, 0x43e00000
    dd 0xd6310004, 0x03fc0504, 0x43e00000    ; 048a8: v_med3_num_f32 v4, v4, s2, 0x43e00000
    dd 0xd6310005, 0x03fc0505, 0x43e00000    ; 048b4: v_med3_num_f32 v5, v5, s2, 0x43e00000
    dd 0xd6310006, 0x03fc0506, 0x43e00000    ; 048c0: v_med3_num_f32 v6, v6, s2, 0x43e00000
    dd 0xd6310007, 0x03fc0507, 0x43e00000    ; 048cc: v_med3_num_f32 v7, v7, s2, 0x43e00000
    dd 0xd6310008, 0x03fc0508, 0x43e00000    ; 048d8: v_med3_num_f32 v8, v8, s2, 0x43e00000
    dd 0xd6310009, 0x03fc0509, 0x43e00000    ; 048e4: v_med3_num_f32 v9, v9, s2, 0x43e00000
    dd 0xd7690016, 0x0202170a    ; 048f0: v_cvt_pk_fp8_f32 v22.l, v10, v11
    dd 0xd7694016, 0x02021b0c    ; 048f8: v_cvt_pk_fp8_f32 v22.h, v12, v13 op_sel:[0,0,1]
    dd 0xd7690017, 0x02021f0e    ; 04900: v_cvt_pk_fp8_f32 v23.l, v14, v15
    dd 0xd7694017, 0x02022310    ; 04908: v_cvt_pk_fp8_f32 v23.h, v16, v17 op_sel:[0,0,1]
    dd 0xd7690012, 0x02020702    ; 04910: v_cvt_pk_fp8_f32 v18.l, v2, v3
    dd 0xd7694012, 0x02020b04    ; 04918: v_cvt_pk_fp8_f32 v18.h, v4, v5 op_sel:[0,0,1]
    dd 0xd7690013, 0x02020f06    ; 04920: v_cvt_pk_fp8_f32 v19.l, v6, v7
    dd 0xd7694013, 0x02021308    ; 04928: v_cvt_pk_fp8_f32 v19.h, v8, v9 op_sel:[0,0,1]
    dd 0x4a0428ff, 0x00001800    ; 04930: v_add_nc_u32_e32 v2, 0x1800, v20
    dd 0xd9386664, 0x00121602    ; 04938: ds_store_2addr_b64 v2, v[22:23], v[18:19] offset0:100 offset1:102
    dd 0x8b7e6a7e    ; 04940: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0x32020297    ; 04944: v_lshrrev_b32_e32 v1, 23, v1
    dd 0xd87848c1, 0x00000115    ; 04948: ds_store_b8 v21, v1 offset:18625
    dd 0x8c7e007e    ; 04950: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 04954: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 04958: s_barrier_signal -1
    dd 0xcf455084, 0x00000083, 0x01000002    ; 0495c: v_dual_lshlrev_b32 v2, 4, v0 :: v_dual_lshrrev_b32 v1, 3, v0
    dd 0x7e0a0280    ; 04968: v_mov_b32_e32 v5, 0
    dd 0x81001201    ; 0496c: s_add_co_i32 s0, s1, s18
    dd 0xbe810080    ; 04970: s_mov_b32 s1, 0
    dd 0xbf870002    ; 04974: s_delay_alu instid0(VALU_DEP_2)
    dd 0x360804ff, 0x00000070    ; 04978: v_and_b32_e32 v4, 0x70, v2
    dd 0xa9820030    ; 04980: s_add_nc_u64 s[2:3], s[48:49], s[0:1]
    dd 0x85008500    ; 04984: s_lshr_b32 s0, s0, 5
    dd 0x8b6a047e    ; 04988: s_and_b32 vcc_lo, exec_lo, s4
    dd 0xa9800032    ; 0498c: s_add_nc_u64 s[0:1], s[50:51], s[0:1]
    dd 0x50040802    ; 04990: v_add_nc_u64_e32 v[2:3], s[2:3], v[4:5]
    dd 0xbf94ffff    ; 04994: s_barrier_wait 0xffff
    dd 0xbfa30bc1    ; 04998: s_cbranch_vccz 3009
    dd 0x380a0222    ; 0499c: v_or_b32_e32 v5, s34, v1
    dd 0xd60b0020, 0x0411ff01, 0x00000090    ; 049a0: v_mad_u32_u24 v32, v1, 0x90, v4
    dd 0x4a020222    ; 049ac: v_add_nc_u32_e32 v1, s34, v1
    dd 0xbf0aff41, 0x00000080    ; 049b0: s_cmp_lt_u32 s65, 0x80
    dd 0xdbfc1200, 0x0c000020    ; 049b8: ds_load_b128 v[12:15], v32 offset:4608
    dd 0xdbfc1b00, 0x10000020    ; 049c0: ds_load_b128 v[16:19], v32 offset:6912
    dd 0xdbfc2400, 0x14000020    ; 049c8: ds_load_b128 v[20:23], v32 offset:9216
    dd 0xdbfc2d00, 0x18000020    ; 049d0: ds_load_b128 v[24:27], v32 offset:11520
    dd 0x4a4c0290    ; 049d8: v_add_nc_u32_e32 v38, 16, v1
    dd 0xd6fa0024, 0x040a0a1c    ; 049dc: v_mad_nc_u64_u32 v[36:37], s28, v5, v[2:3]
    dd 0xdbfc0000, 0x04000020    ; 049e4: ds_load_b128 v[4:7], v32
    dd 0xdbfc0900, 0x08000020    ; 049ec: ds_load_b128 v[8:11], v32 offset:2304
    dd 0xdbfc3600, 0x1c000020    ; 049f4: ds_load_b128 v[28:31], v32 offset:13824
    dd 0xdbfc3f00, 0x20000020    ; 049fc: ds_load_b128 v[32:35], v32 offset:16128
    dd 0xbe8200ff, 0x00000060    ; 04a04: s_mov_b32 s2, 0x60
    dd 0xbf870009    ; 04a0c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf410002, 0x000100a0, 0x28000130    ; 04a10: v_dual_add_nc_u32 v48, s2, v1 :: v_dual_add_nc_u32 v40, 32, v1
    dd 0xcf4100b0, 0x000100c0, 0x2c00012a    ; 04a1c: v_dual_add_nc_u32 v42, 48, v1 :: v_dual_add_nc_u32 v44, 64, v1
    dd 0x4a5c02ff, 0x00000050    ; 04a28: v_add_nc_u32_e32 v46, 0x50, v1
    dd 0x4a0202ff, 0x00000070    ; 04a30: v_add_nc_u32_e32 v1, 0x70, v1
    dd 0xd6fa0026, 0x040a4c1c    ; 04a38: v_mad_nc_u64_u32 v[38:39], s28, v38, v[2:3]
    dd 0xd6fa0030, 0x040a601c    ; 04a40: v_mad_nc_u64_u32 v[48:49], s28, v48, v[2:3]
    dd 0xd6fa0028, 0x040a501c    ; 04a48: v_mad_nc_u64_u32 v[40:41], s28, v40, v[2:3]
    dd 0xd6fa002a, 0x040a541c    ; 04a50: v_mad_nc_u64_u32 v[42:43], s28, v42, v[2:3]
    dd 0xd6fa002c, 0x040a581c    ; 04a58: v_mad_nc_u64_u32 v[44:45], s28, v44, v[2:3]
    dd 0xd6fa002e, 0x040a5c1c    ; 04a60: v_mad_nc_u64_u32 v[46:47], s28, v46, v[2:3]
    dd 0xd6fa0002, 0x040a021c    ; 04a68: v_mad_nc_u64_u32 v[2:3], s28, v1, v[2:3]
    dd 0xbfc60003    ; 04a70: s_wait_dscnt 0x3
    dd 0xee07407c, 0x02000000, 0x00000024    ; 04a74: global_store_b128 v[36:37], v[4:7], off
    dd 0xbfc60002    ; 04a80: s_wait_dscnt 0x2
    dd 0xbf850004    ; 04a84: s_clause 0x4
    dd 0xee07407c, 0x04000000, 0x00000026    ; 04a88: global_store_b128 v[38:39], v[8:11], off
    dd 0xee07407c, 0x06000000, 0x00000028    ; 04a94: global_store_b128 v[40:41], v[12:15], off
    dd 0xee07407c, 0x08000000, 0x0000002a    ; 04aa0: global_store_b128 v[42:43], v[16:19], off
    dd 0xee07407c, 0x0a000000, 0x0000002c    ; 04aac: global_store_b128 v[44:45], v[20:23], off
    dd 0xee07407c, 0x0c000000, 0x0000002e    ; 04ab8: global_store_b128 v[46:47], v[24:27], off
    dd 0xbfc60001    ; 04ac4: s_wait_dscnt 0x1
    dd 0xee07407c, 0x0e000000, 0x00000030    ; 04ac8: global_store_b128 v[48:49], v[28:31], off
    dd 0xbfc60000    ; 04ad4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x10000000, 0x00000002    ; 04ad8: global_store_b128 v[2:3], v[32:35], off
    dd 0xbfa114d7    ; 04ae4: s_cbranch_scc0 5335
    dd 0xcf450082, 0x00000022, 0x00000001    ; 04ae8: v_dual_lshlrev_b32 v1, 2, v0 :: v_dual_add_nc_u32 v0, s34, v0
    dd 0xd8d84800, 0x02000001    ; 04af4: ds_load_b32 v2, v1 offset:18432
    dd 0xd6fa0000, 0x0002001d    ; 04afc: v_mad_nc_u64_u32 v[0:1], s29, v0, s[0:1]
    dd 0xbfc60000    ; 04b04: s_wait_dscnt 0x0
    dd 0xee06807c, 0x01000000, 0x00000000    ; 04b08: global_store_b32 v[0:1], v2, off
    dd 0xbfb60003    ; 04b14: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 04b18: s_endpgm
    dd 0xbf068013    ; 04b1c: s_cmp_eq_u32 s19, 0
    dd 0xbfa20bfe    ; 04b20: s_cbranch_scc1 3070
    dd 0x1603d0ff, 0x00000110    ; 04b24: v_mul_u32_u24_e32 v1, 0x110, v232
    dd 0xb8230110    ; 04b2c: s_mulk_i32 s35, 0x110
    dd 0x84008708    ; 04b30: s_lshl_b32 s0, s8, 7
    dd 0xd76d0002, 0x0203b7da    ; 04b34: v_cvt_pk_bf16_f32 v2, v218, v219
    dd 0x81002300    ; 04b3c: s_add_co_i32 s0, s0, s35
    dd 0xd76d0003, 0x0203bbdc    ; 04b40: v_cvt_pk_bf16_f32 v3, v220, v221
    dd 0xd6550001, 0x07a60200    ; 04b48: v_add3_u32 v1, s0, v1, v233
    dd 0xd76d0004, 0x0203bfde    ; 04b50: v_cvt_pk_bf16_f32 v4, v222, v223
    dd 0xd76d0005, 0x0203c3e0    ; 04b58: v_cvt_pk_bf16_f32 v5, v224, v225
    dd 0xd76d0006, 0x0203a7d2    ; 04b60: v_cvt_pk_bf16_f32 v6, v210, v211
    dd 0xd76d0007, 0x0203abd4    ; 04b68: v_cvt_pk_bf16_f32 v7, v212, v213
    dd 0xd76d0008, 0x0203afd6    ; 04b70: v_cvt_pk_bf16_f32 v8, v214, v215
    dd 0xd76d0009, 0x0203b3d8    ; 04b78: v_cvt_pk_bf16_f32 v9, v216, v217
    dd 0xdb7c0000, 0x00000201    ; 04b80: ds_store_b128 v1, v[2:5]
    dd 0xdb7c0020, 0x00000601    ; 04b88: ds_store_b128 v1, v[6:9] offset:32
    dd 0xd76d0002, 0x020397ca    ; 04b90: v_cvt_pk_bf16_f32 v2, v202, v203
    dd 0xd76d0003, 0x02039bcc    ; 04b98: v_cvt_pk_bf16_f32 v3, v204, v205
    dd 0xd76d0004, 0x02039fce    ; 04ba0: v_cvt_pk_bf16_f32 v4, v206, v207
    dd 0xd76d0005, 0x0203a3d0    ; 04ba8: v_cvt_pk_bf16_f32 v5, v208, v209
    dd 0xd76d0006, 0x020387c2    ; 04bb0: v_cvt_pk_bf16_f32 v6, v194, v195
    dd 0xd76d0007, 0x02038bc4    ; 04bb8: v_cvt_pk_bf16_f32 v7, v196, v197
    dd 0xd76d0008, 0x02038fc6    ; 04bc0: v_cvt_pk_bf16_f32 v8, v198, v199
    dd 0xd76d0009, 0x020393c8    ; 04bc8: v_cvt_pk_bf16_f32 v9, v200, v201
    dd 0xdb7c0040, 0x00000201    ; 04bd0: ds_store_b128 v1, v[2:5] offset:64
    dd 0xdb7c0060, 0x00000601    ; 04bd8: ds_store_b128 v1, v[6:9] offset:96
    dd 0xd76d0002, 0x020377ba    ; 04be0: v_cvt_pk_bf16_f32 v2, v186, v187
    dd 0xd76d0003, 0x02037bbc    ; 04be8: v_cvt_pk_bf16_f32 v3, v188, v189
    dd 0xd76d0004, 0x02037fbe    ; 04bf0: v_cvt_pk_bf16_f32 v4, v190, v191
    dd 0xd76d0005, 0x020383c0    ; 04bf8: v_cvt_pk_bf16_f32 v5, v192, v193
    dd 0xd76d0006, 0x020367b2    ; 04c00: v_cvt_pk_bf16_f32 v6, v178, v179
    dd 0xd76d0007, 0x02036bb4    ; 04c08: v_cvt_pk_bf16_f32 v7, v180, v181
    dd 0xd76d0008, 0x02036fb6    ; 04c10: v_cvt_pk_bf16_f32 v8, v182, v183
    dd 0xd76d0009, 0x020373b8    ; 04c18: v_cvt_pk_bf16_f32 v9, v184, v185
    dd 0xdb7c1100, 0x00000201    ; 04c20: ds_store_b128 v1, v[2:5] offset:4352
    dd 0xdb7c1120, 0x00000601    ; 04c28: ds_store_b128 v1, v[6:9] offset:4384
    dd 0xd76d0002, 0x020357aa    ; 04c30: v_cvt_pk_bf16_f32 v2, v170, v171
    dd 0xd76d0003, 0x02035bac    ; 04c38: v_cvt_pk_bf16_f32 v3, v172, v173
    dd 0xd76d0004, 0x02035fae    ; 04c40: v_cvt_pk_bf16_f32 v4, v174, v175
    dd 0xd76d0005, 0x020363b0    ; 04c48: v_cvt_pk_bf16_f32 v5, v176, v177
    dd 0xd76d0006, 0x020347a2    ; 04c50: v_cvt_pk_bf16_f32 v6, v162, v163
    dd 0xd76d0007, 0x02034ba4    ; 04c58: v_cvt_pk_bf16_f32 v7, v164, v165
    dd 0xd76d0008, 0x02034fa6    ; 04c60: v_cvt_pk_bf16_f32 v8, v166, v167
    dd 0xd76d0009, 0x020353a8    ; 04c68: v_cvt_pk_bf16_f32 v9, v168, v169
    dd 0xdb7c1140, 0x00000201    ; 04c70: ds_store_b128 v1, v[2:5] offset:4416
    dd 0xdb7c1160, 0x00000601    ; 04c78: ds_store_b128 v1, v[6:9] offset:4448
    dd 0xd76d0002, 0x0203379a    ; 04c80: v_cvt_pk_bf16_f32 v2, v154, v155
    dd 0xd76d0003, 0x02033b9c    ; 04c88: v_cvt_pk_bf16_f32 v3, v156, v157
    dd 0xd76d0004, 0x02033f9e    ; 04c90: v_cvt_pk_bf16_f32 v4, v158, v159
    dd 0xd76d0005, 0x020343a0    ; 04c98: v_cvt_pk_bf16_f32 v5, v160, v161
    dd 0xd76d0006, 0x02032792    ; 04ca0: v_cvt_pk_bf16_f32 v6, v146, v147
    dd 0xd76d0007, 0x02032b94    ; 04ca8: v_cvt_pk_bf16_f32 v7, v148, v149
    dd 0xd76d0008, 0x02032f96    ; 04cb0: v_cvt_pk_bf16_f32 v8, v150, v151
    dd 0xd76d0009, 0x02033398    ; 04cb8: v_cvt_pk_bf16_f32 v9, v152, v153
    dd 0xdb7c2200, 0x00000201    ; 04cc0: ds_store_b128 v1, v[2:5] offset:8704
    dd 0xdb7c2220, 0x00000601    ; 04cc8: ds_store_b128 v1, v[6:9] offset:8736
    dd 0xd76d0002, 0x0203178a    ; 04cd0: v_cvt_pk_bf16_f32 v2, v138, v139
    dd 0xd76d0003, 0x02031b8c    ; 04cd8: v_cvt_pk_bf16_f32 v3, v140, v141
    dd 0xd76d0004, 0x02031f8e    ; 04ce0: v_cvt_pk_bf16_f32 v4, v142, v143
    dd 0xd76d0005, 0x02032390    ; 04ce8: v_cvt_pk_bf16_f32 v5, v144, v145
    dd 0xd76d0006, 0x02030782    ; 04cf0: v_cvt_pk_bf16_f32 v6, v130, v131
    dd 0xd76d0007, 0x02030b84    ; 04cf8: v_cvt_pk_bf16_f32 v7, v132, v133
    dd 0xd76d0008, 0x02030f86    ; 04d00: v_cvt_pk_bf16_f32 v8, v134, v135
    dd 0xd76d0009, 0x02031388    ; 04d08: v_cvt_pk_bf16_f32 v9, v136, v137
    dd 0xdb7c2240, 0x00000201    ; 04d10: ds_store_b128 v1, v[2:5] offset:8768
    dd 0xdb7c2260, 0x00000601    ; 04d18: ds_store_b128 v1, v[6:9] offset:8800
    dd 0xd76d0002, 0x0202f77a    ; 04d20: v_cvt_pk_bf16_f32 v2, v122, v123
    dd 0xd76d0003, 0x0202fb7c    ; 04d28: v_cvt_pk_bf16_f32 v3, v124, v125
    dd 0xd76d0004, 0x0202ff7e    ; 04d30: v_cvt_pk_bf16_f32 v4, v126, v127
    dd 0xd76d0005, 0x02030380    ; 04d38: v_cvt_pk_bf16_f32 v5, v128, v129
    dd 0xd76d0006, 0x0202e772    ; 04d40: v_cvt_pk_bf16_f32 v6, v114, v115
    dd 0xd76d0007, 0x0202eb74    ; 04d48: v_cvt_pk_bf16_f32 v7, v116, v117
    dd 0xd76d0008, 0x0202ef76    ; 04d50: v_cvt_pk_bf16_f32 v8, v118, v119
    dd 0xd76d0009, 0x0202f378    ; 04d58: v_cvt_pk_bf16_f32 v9, v120, v121
    dd 0xdb7c3300, 0x00000201    ; 04d60: ds_store_b128 v1, v[2:5] offset:13056
    dd 0xdb7c3320, 0x00000601    ; 04d68: ds_store_b128 v1, v[6:9] offset:13088
    dd 0xd76d0002, 0x0202d76a    ; 04d70: v_cvt_pk_bf16_f32 v2, v106, v107
    dd 0xd76d0003, 0x0202db6c    ; 04d78: v_cvt_pk_bf16_f32 v3, v108, v109
    dd 0xd76d0004, 0x0202df6e    ; 04d80: v_cvt_pk_bf16_f32 v4, v110, v111
    dd 0xd76d0005, 0x0202e370    ; 04d88: v_cvt_pk_bf16_f32 v5, v112, v113
    dd 0xd76d0006, 0x0202c762    ; 04d90: v_cvt_pk_bf16_f32 v6, v98, v99
    dd 0xd76d0007, 0x0202cb64    ; 04d98: v_cvt_pk_bf16_f32 v7, v100, v101
    dd 0xd76d0008, 0x0202cf66    ; 04da0: v_cvt_pk_bf16_f32 v8, v102, v103
    dd 0xd76d0009, 0x0202d368    ; 04da8: v_cvt_pk_bf16_f32 v9, v104, v105
    dd 0xdb7c3340, 0x00000201    ; 04db0: ds_store_b128 v1, v[2:5] offset:13120
    dd 0xdb7c3360, 0x00000601    ; 04db8: ds_store_b128 v1, v[6:9] offset:13152
    dd 0xbfc60000    ; 04dc0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 04dc4: s_barrier_signal -1
    dd 0xaa80423c    ; 04dc8: s_mul_u64 s[0:1], s[60:61], s[66:67]
    dd 0xbe930080    ; 04dcc: s_mov_b32 s19, 0
    dd 0x84808100    ; 04dd0: s_lshl_b64 s[0:1], s[0:1], 1
    dd 0xca220080, 0x0505d084    ; 04dd4: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v4, 4, v232
    dd 0xa980000c    ; 04ddc: s_add_nc_u64 s[0:1], s[12:13], s[0:1]
    dd 0x84828112    ; 04de0: s_lshl_b64 s[2:3], s[18:19], 1
    dd 0x32060084    ; 04de4: v_lshrrev_b32_e32 v3, 4, v0
    dd 0xa9800200    ; 04de8: s_add_nc_u64 s[0:1], s[0:1], s[2:3]
    dd 0x8b6a047e    ; 04dec: s_and_b32 vcc_lo, exec_lo, s4
    dd 0x50000800    ; 04df0: v_add_nc_u64_e32 v[0:1], s[0:1], v[4:5]
    dd 0xbf870002    ; 04df4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd60b0002, 0x0411ff03, 0x00000110    ; 04df8: v_mad_u32_u24 v2, v3, 0x110, v4
    dd 0xbf94ffff    ; 04e04: s_barrier_wait 0xffff
    dd 0xbfa30d24    ; 04e08: s_cbranch_vccz 3364
    dd 0xcf412022, 0x00030022, 0x0354035a    ; 04e0c: v_dual_add_nc_u32 v90, s34, v3 :: v_dual_bitop2_b32 v3, s34, v3 bitop3:0x54
    dd 0xdbfc0000, 0x04000002    ; 04e18: ds_load_b128 v[4:7], v2
    dd 0xdbfc0880, 0x08000002    ; 04e20: ds_load_b128 v[8:11], v2 offset:2176
    dd 0xdbfc1100, 0x0c000002    ; 04e28: ds_load_b128 v[12:15], v2 offset:4352
    dd 0xdbfc1980, 0x10000002    ; 04e30: ds_load_b128 v[16:19], v2 offset:6528
    dd 0xdbfc6600, 0x34000002    ; 04e38: ds_load_b128 v[52:55], v2 offset:26112
    dd 0xdbfc6e80, 0x38000002    ; 04e40: ds_load_b128 v[56:59], v2 offset:28288
    dd 0xcf410098, 0x005a00a0, 0x23005a22    ; 04e48: v_dual_add_nc_u32 v34, 24, v90 :: v_dual_add_nc_u32 v35, 32, v90
    dd 0xcf4100a8, 0x005a00b0, 0x2a005a28    ; 04e54: v_dual_add_nc_u32 v40, 40, v90 :: v_dual_add_nc_u32 v42, 48, v90
    dd 0xd6fa001c, 0x02020611    ; 04e60: v_mad_nc_u64_u32 v[28:29], s17, v3, 0
    dd 0xbf870223    ; 04e68: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd6fa0024, 0x02024411    ; 04e6c: v_mad_nc_u64_u32 v[36:37], s17, v34, 0
    dd 0xcf4120b8, 0x005a00c0, 0x0354032b    ; 04e74: v_dual_add_nc_u32 v43, 56, v90 :: v_dual_bitop2_b32 v3, 64, v3 bitop3:0x54
    dd 0xd6fa0028, 0x02025011    ; 04e80: v_mad_nc_u64_u32 v[40:41], s17, v40, 0
    dd 0xd6fa0026, 0x02024611    ; 04e88: v_mad_nc_u64_u32 v[38:39], s17, v35, 0
    dd 0xcf410088, 0x005a0090, 0x15005a14    ; 04e90: v_dual_add_nc_u32 v20, 8, v90 :: v_dual_add_nc_u32 v21, 16, v90
    dd 0xd6520044, 0x0401031c    ; 04e9c: v_lshl_add_u64 v[68:69], v[28:29], 1, v[0:1]
    dd 0xd652004a, 0x04010324    ; 04ea4: v_lshl_add_u64 v[74:75], v[36:37], 1, v[0:1]
    dd 0xd6fa0024, 0x02025411    ; 04eac: v_mad_nc_u64_u32 v[36:37], s17, v42, 0
    dd 0x4a54b4ff, 0x00000050    ; 04eb4: v_add_nc_u32_e32 v42, 0x50, v90
    dd 0xd652004e, 0x04010328    ; 04ebc: v_lshl_add_u64 v[78:79], v[40:41], 1, v[0:1]
    dd 0xd6fa0028, 0x02020611    ; 04ec4: v_mad_nc_u64_u32 v[40:41], s17, v3, 0
    dd 0x4a06b4ff, 0x00000048    ; 04ecc: v_add_nc_u32_e32 v3, 0x48, v90
    dd 0xd6fa001e, 0x02022811    ; 04ed4: v_mad_nc_u64_u32 v[30:31], s17, v20, 0
    dd 0xd6fa0020, 0x02022a11    ; 04edc: v_mad_nc_u64_u32 v[32:33], s17, v21, 0
    dd 0xd652004c, 0x04010326    ; 04ee4: v_lshl_add_u64 v[76:77], v[38:39], 1, v[0:1]
    dd 0xd6fa0026, 0x02025611    ; 04eec: v_mad_nc_u64_u32 v[38:39], s17, v43, 0
    dd 0xd6fa0030, 0x02020611    ; 04ef4: v_mad_nc_u64_u32 v[48:49], s17, v3, 0
    dd 0xd6fa0032, 0x02025411    ; 04efc: v_mad_nc_u64_u32 v[50:51], s17, v42, 0
    dd 0xdbfc2200, 0x14000002    ; 04f04: ds_load_b128 v[20:23], v2 offset:8704
    dd 0xdbfc2a80, 0x18000002    ; 04f0c: ds_load_b128 v[24:27], v2 offset:10880
    dd 0xd6520050, 0x04010324    ; 04f14: v_lshl_add_u64 v[80:81], v[36:37], 1, v[0:1]
    dd 0xd6520046, 0x0401031e    ; 04f1c: v_lshl_add_u64 v[70:71], v[30:31], 1, v[0:1]
    dd 0xd6520048, 0x04010320    ; 04f24: v_lshl_add_u64 v[72:73], v[32:33], 1, v[0:1]
    dd 0xdbfc3300, 0x1c000002    ; 04f2c: ds_load_b128 v[28:31], v2 offset:13056
    dd 0xdbfc3b80, 0x20000002    ; 04f34: ds_load_b128 v[32:35], v2 offset:15232
    dd 0xd6520052, 0x04010326    ; 04f3c: v_lshl_add_u64 v[82:83], v[38:39], 1, v[0:1]
    dd 0xd6520054, 0x04010328    ; 04f44: v_lshl_add_u64 v[84:85], v[40:41], 1, v[0:1]
    dd 0xdbfc4400, 0x24000002    ; 04f4c: ds_load_b128 v[36:39], v2 offset:17408
    dd 0xdbfc4c80, 0x28000002    ; 04f54: ds_load_b128 v[40:43], v2 offset:19584
    dd 0xdbfc5500, 0x2c000002    ; 04f5c: ds_load_b128 v[44:47], v2 offset:21760
    dd 0xd6520056, 0x04010330    ; 04f64: v_lshl_add_u64 v[86:87], v[48:49], 1, v[0:1]
    dd 0xd6520058, 0x04010332    ; 04f6c: v_lshl_add_u64 v[88:89], v[50:51], 1, v[0:1]
    dd 0xdbfc5d80, 0x30000002    ; 04f74: ds_load_b128 v[48:51], v2 offset:23936
    dd 0xdbfc7700, 0x3c000002    ; 04f7c: ds_load_b128 v[60:63], v2 offset:30464
    dd 0xdbfc7f80, 0x40000002    ; 04f84: ds_load_b128 v[64:67], v2 offset:32640
    dd 0x4a06b4ff, 0x00000058    ; 04f8c: v_add_nc_u32_e32 v3, 0x58, v90
    dd 0x4ab6b4ff, 0x00000060    ; 04f94: v_add_nc_u32_e32 v91, 0x60, v90
    dd 0x4ab8b4ff, 0x00000068    ; 04f9c: v_add_nc_u32_e32 v92, 0x68, v90
    dd 0x4abcb4ff, 0x00000070    ; 04fa4: v_add_nc_u32_e32 v94, 0x70, v90
    dd 0x4ac0b4ff, 0x00000078    ; 04fac: v_add_nc_u32_e32 v96, 0x78, v90
    dd 0xd6fa0002, 0x02020611    ; 04fb4: v_mad_nc_u64_u32 v[2:3], s17, v3, 0
    dd 0xd6fa005a, 0x0202b611    ; 04fbc: v_mad_nc_u64_u32 v[90:91], s17, v91, 0
    dd 0xd6fa005c, 0x0202b811    ; 04fc4: v_mad_nc_u64_u32 v[92:93], s17, v92, 0
    dd 0xd6fa005e, 0x0202bc11    ; 04fcc: v_mad_nc_u64_u32 v[94:95], s17, v94, 0
    dd 0xd6fa0060, 0x0202c011    ; 04fd4: v_mad_nc_u64_u32 v[96:97], s17, v96, 0
    dd 0xbfc6000f    ; 04fdc: s_wait_dscnt 0xf
    dd 0xee07407c, 0x02000000, 0x00000044    ; 04fe0: global_store_b128 v[68:69], v[4:7], off
    dd 0xbfc6000e    ; 04fec: s_wait_dscnt 0xe
    dd 0xee07407c, 0x04000000, 0x00000046    ; 04ff0: global_store_b128 v[70:71], v[8:11], off
    dd 0xbfc6000d    ; 04ffc: s_wait_dscnt 0xd
    dd 0xee07407c, 0x06000000, 0x00000048    ; 05000: global_store_b128 v[72:73], v[12:15], off
    dd 0xbfc6000c    ; 0500c: s_wait_dscnt 0xc
    dd 0xee07407c, 0x08000000, 0x0000004a    ; 05010: global_store_b128 v[74:75], v[16:19], off
    dd 0xbfc60009    ; 0501c: s_wait_dscnt 0x9
    dd 0xee07407c, 0x0a000000, 0x0000004c    ; 05020: global_store_b128 v[76:77], v[20:23], off
    dd 0xbfc60008    ; 0502c: s_wait_dscnt 0x8
    dd 0xee07407c, 0x0c000000, 0x0000004e    ; 05030: global_store_b128 v[78:79], v[24:27], off
    dd 0xd6520002, 0x04010302    ; 0503c: v_lshl_add_u64 v[2:3], v[2:3], 1, v[0:1]
    dd 0xd652005a, 0x0401035a    ; 05044: v_lshl_add_u64 v[90:91], v[90:91], 1, v[0:1]
    dd 0xd652005c, 0x0401035c    ; 0504c: v_lshl_add_u64 v[92:93], v[92:93], 1, v[0:1]
    dd 0xd652005e, 0x0401035e    ; 05054: v_lshl_add_u64 v[94:95], v[94:95], 1, v[0:1]
    dd 0xd6520000, 0x04010360    ; 0505c: v_lshl_add_u64 v[0:1], v[96:97], 1, v[0:1]
    dd 0xbfc60007    ; 05064: s_wait_dscnt 0x7
    dd 0xee07407c, 0x0e000000, 0x00000050    ; 05068: global_store_b128 v[80:81], v[28:31], off
    dd 0xbfc60006    ; 05074: s_wait_dscnt 0x6
    dd 0xee07407c, 0x10000000, 0x00000052    ; 05078: global_store_b128 v[82:83], v[32:35], off
    dd 0xbfc60005    ; 05084: s_wait_dscnt 0x5
    dd 0xee07407c, 0x12000000, 0x00000054    ; 05088: global_store_b128 v[84:85], v[36:39], off
    dd 0xbfc60004    ; 05094: s_wait_dscnt 0x4
    dd 0xee07407c, 0x14000000, 0x00000056    ; 05098: global_store_b128 v[86:87], v[40:43], off
    dd 0xbfc60003    ; 050a4: s_wait_dscnt 0x3
    dd 0xee07407c, 0x16000000, 0x00000058    ; 050a8: global_store_b128 v[88:89], v[44:47], off
    dd 0xbfc60002    ; 050b4: s_wait_dscnt 0x2
    dd 0xbf850002    ; 050b8: s_clause 0x2
    dd 0xee07407c, 0x18000000, 0x00000002    ; 050bc: global_store_b128 v[2:3], v[48:51], off
    dd 0xee07407c, 0x1a000000, 0x0000005a    ; 050c8: global_store_b128 v[90:91], v[52:55], off
    dd 0xee07407c, 0x1c000000, 0x0000005c    ; 050d4: global_store_b128 v[92:93], v[56:59], off
    dd 0xbfc60001    ; 050e0: s_wait_dscnt 0x1
    dd 0xee07407c, 0x1e000000, 0x0000005e    ; 050e4: global_store_b128 v[94:95], v[60:63], off
    dd 0xbfc60000    ; 050f0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x20000000, 0x00000000    ; 050f4: global_store_b128 v[0:1], v[64:67], off
    dd 0xbfb60003    ; 05100: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 05104: s_endpgm
    dd 0xbf078140    ; 05108: s_cmp_lg_u32 s64, 1
    dd 0xbfa2134d    ; 0510c: s_cbranch_scc1 4941
    dd 0xbf10802c    ; 05110: s_cmp_eq_u64 s[44:45], 0
    dd 0xbe820180    ; 05114: s_mov_b64 s[2:3], 0
    dd 0xbfa20004    ; 05118: s_cbranch_scc1 4
    dd 0xaa82423c    ; 0511c: s_mul_u64 s[2:3], s[60:61], s[66:67]
    dd 0xbf870499    ; 05120: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x84828202    ; 05124: s_lshl_b64 s[2:3], s[2:3], 2
    dd 0xa982022c    ; 05128: s_add_nc_u64 s[2:3], s[44:45], s[2:3]
    dd 0xcf452083, 0x00010022, 0x0254e301    ; 0512c: v_dual_lshlrev_b32 v1, 3, v1 :: v_dual_bitop2_b32 v2, s34, v227 bitop3:0x54
    dd 0xbf108002    ; 05138: s_cmp_eq_u64 s[2:3], 0
    dd 0xbe810080    ; 0513c: s_mov_b32 s1, 0
    dd 0xd6560004, 0x07a50e08    ; 05140: v_lshl_or_b32 v4, s8, 7, v233
    dd 0xbf8704b2    ; 05148: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c98040e    ; 0514c: v_cmp_gt_u32_e32 vcc_lo, s14, v2
    dd 0x980580c1    ; 05150: s_cselect_b32 s5, -1, 0
    dd 0x84808200    ; 05154: s_lshl_b64 s[0:1], s[0:1], 2
    dd 0xa9800002    ; 05158: s_add_nc_u64 s[0:1], s[2:3], s[0:1]
    dd 0x8c036a04    ; 0515c: s_or_b32 s3, s4, vcc_lo
    dd 0xbf870009    ; 05160: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe822003    ; 05164: s_and_saveexec_b32 s2, s3
    dd 0xbfa501f1    ; 05168: s_cbranch_execz 497
    dd 0xd6fa0002, 0x02020411    ; 0516c: v_mad_nc_u64_u32 v[2:3], s17, v2, 0
    dd 0x8b6a057e    ; 05174: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbf870001    ; 05178: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x00010502    ; 0517c: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0xbfa40015    ; 05184: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 05188: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 05190: s_delay_alu instid0(VALU_DEP_1)
    dd 0x501c0d02    ; 05194: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 05198: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000100e    ; 0519c: global_load_b128 v[6:9], v[14:15], off offset:16
    dd 0xee05c07c, 0x0000000a, 0x0000000e    ; 051a8: global_load_b128 v[10:13], v[14:15], off
    dd 0xbfc00001    ; 051b4: s_wait_loadcnt 0x1
    dd 0xcc2940de, 0x1a020dde    ; 051b8: v_pk_add_f32 v[222:223], v[222:223], v[6:7]
    dd 0xcc2940e0, 0x1a0211e0    ; 051c0: v_pk_add_f32 v[224:225], v[224:225], v[8:9]
    dd 0xbfc00000    ; 051c8: s_wait_loadcnt 0x0
    dd 0xcc2940dc, 0x1a0219dc    ; 051cc: v_pk_add_f32 v[220:221], v[220:221], v[12:13]
    dd 0xcc2940da, 0x1a0215da    ; 051d4: v_pk_add_f32 v[218:219], v[218:219], v[10:11]
    dd 0xbf870111    ; 051dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100005, 0x020521da    ; 051e0: v_bfe_u32 v5, v218, 16, 1
    dd 0xd6100006, 0x020521db    ; 051e8: v_bfe_u32 v6, v219, 16, 1
    dd 0xbf870004    ; 051f0: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100007, 0x020521dc    ; 051f4: v_bfe_u32 v7, v220, 16, 1
    dd 0xd6100008, 0x020521dd    ; 051fc: v_bfe_u32 v8, v221, 16, 1
    dd 0xd6100009, 0x020521de    ; 05204: v_bfe_u32 v9, v222, 16, 1
    dd 0xd6550005, 0x03fe0bda, 0x00007fff    ; 0520c: v_add3_u32 v5, v218, v5, 0x7fff
    dd 0xd6550006, 0x03fe0ddb, 0x00007fff    ; 05218: v_add3_u32 v6, v219, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fdc, 0x00007fff    ; 05224: v_add3_u32 v7, v220, v7, 0x7fff
    dd 0xd6550008, 0x03fe11dd, 0x00007fff    ; 05230: v_add3_u32 v8, v221, v8, 0x7fff
    dd 0xd610000d, 0x020521e1    ; 0523c: v_bfe_u32 v13, v225, 16, 1
    dd 0xbe8300ff, 0xffff0000    ; 05244: s_mov_b32 s3, 0xffff0000
    dd 0xbf870099    ; 0524c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552090, 0x00050003, 0x0a400605    ; 05250: v_dual_lshrrev_b32 v5, 16, v5 :: v_dual_bitop2_b32 v10, s3, v6 bitop3:0x40
    dd 0x7c9a0aff, 0x00008000    ; 0525c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0xcf549090, 0x00070080, 0x0b6a0507    ; 05264: v_dual_lshrrev_b32 v7, 16, v7 :: v_dual_cndmask_b32 v11, 0, v5, vcc_lo
    dd 0x7c820cff, 0x8000ffff    ; 05270: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0xd6550005, 0x03fe13de, 0x00007fff    ; 05278: v_add3_u32 v5, v222, v9, 0x7fff
    dd 0xd6100009, 0x020521df    ; 05284: v_bfe_u32 v9, v223, 16, 1
    dd 0xbe8300ff, 0xffff0000    ; 0528c: s_mov_b32 s3, 0xffff0000
    dd 0xbf870009    ; 05294: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a0a0003, 0x0c400806    ; 05298: v_dual_cndmask_b32 v6, 0, v10, vcc_lo :: v_dual_bitop2_b32 v12, s3, v8 bitop3:0x40
    dd 0x7c9a0eff, 0x00008000    ; 052a4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v7
    dd 0xd610000a, 0x020521e0    ; 052ac: v_bfe_u32 v10, v224, 16, 1
    dd 0x320a0a90    ; 052b4: v_lshrrev_b32_e32 v5, 16, v5
    dd 0xd6550009, 0x03fe13df, 0x00007fff    ; 052b8: v_add3_u32 v9, v223, v9, 0x7fff
    dd 0x020e0e80    ; 052c4: v_cndmask_b32_e32 v7, 0, v7, vcc_lo
    dd 0x7c8210ff, 0x8000ffff    ; 052c8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v8
    dd 0xd655000a, 0x03fe15e0, 0x00007fff    ; 052d0: v_add3_u32 v10, v224, v10, 0x7fff
    dd 0xcf252080, 0x6a0c010b, 0x06540608    ; 052dc: v_dual_cndmask_b32 v8, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v11, v6 bitop3:0x54
    dd 0x7c9a0aff, 0x00008000    ; 052e8: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0xd655000c, 0x03fe1be1, 0x00007fff    ; 052f0: v_add3_u32 v12, v225, v13, 0x7fff
    dd 0xbe8300ff, 0xffff0000    ; 052fc: s_mov_b32 s3, 0xffff0000
    dd 0xbf870009    ; 05304: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x000a0003, 0x0d40090a    ; 05308: v_dual_lshrrev_b32 v10, 16, v10 :: v_dual_bitop2_b32 v13, s3, v9 bitop3:0x40
    dd 0xcf252080, 0x6a050107, 0x0754080e    ; 05314: v_dual_cndmask_b32 v14, 0, v5, vcc_lo :: v_dual_bitop2_b32 v7, v7, v8 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 05320: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0xbe8300ff, 0xffff0000    ; 05328: s_mov_b32 s3, 0xffff0000
    dd 0xbf870483    ; 05330: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a0d0003, 0x05400c09    ; 05334: v_dual_cndmask_b32 v9, 0, v13, vcc_lo :: v_dual_bitop2_b32 v5, s3, v12 bitop3:0x40
    dd 0x7c9a14ff, 0x00008000    ; 05340: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xbf870222    ; 05348: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf252080, 0x6a0a010e, 0x0854090a    ; 0534c: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v8, v14, v9 bitop3:0x54
    dd 0x7c8218ff, 0x8000ffff    ; 05358: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v12
    dd 0x02180a80    ; 05360: v_cndmask_b32_e32 v12, 0, v5, vcc_lo
    dd 0xd60b0005, 0x0411ffe3, 0x00000110    ; 05364: v_mad_u32_u24 v5, v227, 0x110, v4
    dd 0x8b6a057e    ; 05370: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbf870002    ; 05374: s_delay_alu instid0(VALU_DEP_2)
    dd 0x3812190a    ; 05378: v_or_b32_e32 v9, v10, v12
    dd 0xdb7c0000, 0x00000605    ; 0537c: ds_store_b128 v5, v[6:9]
    dd 0xbfa40015    ; 05384: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 05388: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 05390: s_delay_alu instid0(VALU_DEP_1)
    dd 0x501c0d02    ; 05394: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 05398: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000500e    ; 0539c: global_load_b128 v[6:9], v[14:15], off offset:80
    dd 0xee05c07c, 0x0000000a, 0x0000400e    ; 053a8: global_load_b128 v[10:13], v[14:15], off offset:64
    dd 0xbfc00001    ; 053b4: s_wait_loadcnt 0x1
    dd 0xcc2940d6, 0x1a020dd6    ; 053b8: v_pk_add_f32 v[214:215], v[214:215], v[6:7]
    dd 0xcc2940d8, 0x1a0211d8    ; 053c0: v_pk_add_f32 v[216:217], v[216:217], v[8:9]
    dd 0xbfc00000    ; 053c8: s_wait_loadcnt 0x0
    dd 0xcc2940d4, 0x1a0219d4    ; 053cc: v_pk_add_f32 v[212:213], v[212:213], v[12:13]
    dd 0xcc2940d2, 0x1a0215d2    ; 053d4: v_pk_add_f32 v[210:211], v[210:211], v[10:11]
    dd 0xbf870111    ; 053dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100006, 0x020521d2    ; 053e0: v_bfe_u32 v6, v210, 16, 1
    dd 0xd6100007, 0x020521d3    ; 053e8: v_bfe_u32 v7, v211, 16, 1
    dd 0xbf870004    ; 053f0: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100008, 0x020521d4    ; 053f4: v_bfe_u32 v8, v212, 16, 1
    dd 0xd6100009, 0x020521d5    ; 053fc: v_bfe_u32 v9, v213, 16, 1
    dd 0xd610000a, 0x020521d6    ; 05404: v_bfe_u32 v10, v214, 16, 1
    dd 0xd6550006, 0x03fe0dd2, 0x00007fff    ; 0540c: v_add3_u32 v6, v210, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fd3, 0x00007fff    ; 05418: v_add3_u32 v7, v211, v7, 0x7fff
    dd 0xd6550008, 0x03fe11d4, 0x00007fff    ; 05424: v_add3_u32 v8, v212, v8, 0x7fff
    dd 0xd6550009, 0x03fe13d5, 0x00007fff    ; 05430: v_add3_u32 v9, v213, v9, 0x7fff
    dd 0xd655000a, 0x03fe15d6, 0x00007fff    ; 0543c: v_add3_u32 v10, v214, v10, 0x7fff
    dd 0xbe8300ff, 0xffff0000    ; 05448: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704b9    ; 05450: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00060003, 0x0b400706    ; 05454: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v11, s3, v7 bitop3:0x40
    dd 0xd610000c, 0x020521d8    ; 05460: v_bfe_u32 v12, v216, 16, 1
    dd 0xbe8300ff, 0xffff0000    ; 05468: s_mov_b32 s3, 0xffff0000
    dd 0xcf552090, 0x000a0003, 0x0d40090a    ; 05470: v_dual_lshrrev_b32 v10, 16, v10 :: v_dual_bitop2_b32 v13, s3, v9 bitop3:0x40
    dd 0xbf870003    ; 0547c: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7c9a0cff, 0x00008000    ; 05480: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x32101090    ; 05488: v_lshrrev_b32_e32 v8, 16, v8
    dd 0xd610000e, 0x020521d9    ; 0548c: v_bfe_u32 v14, v217, 16, 1
    dd 0xd655000c, 0x03fe19d8, 0x00007fff    ; 05494: v_add3_u32 v12, v216, v12, 0x7fff
    dd 0x020c0c80    ; 054a0: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 054a4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x020e1680    ; 054ac: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 054b0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xd610000b, 0x020521d7    ; 054b8: v_bfe_u32 v11, v215, 16, 1
    dd 0x02101080    ; 054c0: v_cndmask_b32_e32 v8, 0, v8, vcc_lo
    dd 0x7c8212ff, 0x8000ffff    ; 054c4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0xbf8704d3    ; 054cc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xd655000b, 0x03fe17d7, 0x00007fff    ; 054d0: v_add3_u32 v11, v215, v11, 0x7fff
    dd 0xcf252080, 0x6a0d0106, 0x06540709    ; 054dc: v_dual_cndmask_b32 v9, 0, v13, vcc_lo :: v_dual_bitop2_b32 v6, v6, v7 bitop3:0x54
    dd 0x7c9a14ff, 0x00008000    ; 054e8: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xd655000d, 0x03fe1dd9, 0x00007fff    ; 054f0: v_add3_u32 v13, v217, v14, 0x7fff
    dd 0xbe8300ff, 0xffff0000    ; 054fc: s_mov_b32 s3, 0xffff0000
    dd 0xcf552090, 0x000c0003, 0x0e400b0c    ; 05504: v_dual_lshrrev_b32 v12, 16, v12 :: v_dual_bitop2_b32 v14, s3, v11 bitop3:0x40
    dd 0xcf252080, 0x6a0a0108, 0x0754090a    ; 05510: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v7, v8, v9 bitop3:0x54
    dd 0x7c8216ff, 0x8000ffff    ; 0551c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v11
    dd 0xbe8300ff, 0xffff0000    ; 05524: s_mov_b32 s3, 0xffff0000
    dd 0xbf870483    ; 0552c: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a0e0003, 0x0f400d0b    ; 05530: v_dual_cndmask_b32 v11, 0, v14, vcc_lo :: v_dual_bitop2_b32 v15, s3, v13 bitop3:0x40
    dd 0x7c9a18ff, 0x00008000    ; 0553c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v12
    dd 0xbf870222    ; 05544: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf252080, 0x6a0c010a, 0x08540b0c    ; 05548: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v8, v10, v11 bitop3:0x54
    dd 0x7c821aff, 0x8000ffff    ; 05554: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v13
    dd 0x021a1e80    ; 0555c: v_cndmask_b32_e32 v13, 0, v15, vcc_lo
    dd 0x8b6a057e    ; 05560: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbf870001    ; 05564: s_delay_alu instid0(VALU_DEP_1)
    dd 0x38121b0c    ; 05568: v_or_b32_e32 v9, v12, v13
    dd 0xdb7c0020, 0x00000605    ; 0556c: ds_store_b128 v5, v[6:9] offset:32
    dd 0xbfa40015    ; 05574: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 05578: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 05580: s_delay_alu instid0(VALU_DEP_1)
    dd 0x501c0d02    ; 05584: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 05588: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000900e    ; 0558c: global_load_b128 v[6:9], v[14:15], off offset:144
    dd 0xee05c07c, 0x0000000a, 0x0000800e    ; 05598: global_load_b128 v[10:13], v[14:15], off offset:128
    dd 0xbfc00001    ; 055a4: s_wait_loadcnt 0x1
    dd 0xcc2940ce, 0x1a020dce    ; 055a8: v_pk_add_f32 v[206:207], v[206:207], v[6:7]
    dd 0xcc2940d0, 0x1a0211d0    ; 055b0: v_pk_add_f32 v[208:209], v[208:209], v[8:9]
    dd 0xbfc00000    ; 055b8: s_wait_loadcnt 0x0
    dd 0xcc2940cc, 0x1a0219cc    ; 055bc: v_pk_add_f32 v[204:205], v[204:205], v[12:13]
    dd 0xcc2940ca, 0x1a0215ca    ; 055c4: v_pk_add_f32 v[202:203], v[202:203], v[10:11]
    dd 0xbf870111    ; 055cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100006, 0x020521ca    ; 055d0: v_bfe_u32 v6, v202, 16, 1
    dd 0xd6100007, 0x020521cb    ; 055d8: v_bfe_u32 v7, v203, 16, 1
    dd 0xbf870004    ; 055e0: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100008, 0x020521cc    ; 055e4: v_bfe_u32 v8, v204, 16, 1
    dd 0xd6100009, 0x020521cd    ; 055ec: v_bfe_u32 v9, v205, 16, 1
    dd 0xd610000a, 0x020521ce    ; 055f4: v_bfe_u32 v10, v206, 16, 1
    dd 0xd6550006, 0x03fe0dca, 0x00007fff    ; 055fc: v_add3_u32 v6, v202, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fcb, 0x00007fff    ; 05608: v_add3_u32 v7, v203, v7, 0x7fff
    dd 0xd6550008, 0x03fe11cc, 0x00007fff    ; 05614: v_add3_u32 v8, v204, v8, 0x7fff
    dd 0xd6550009, 0x03fe13cd, 0x00007fff    ; 05620: v_add3_u32 v9, v205, v9, 0x7fff
    dd 0xd655000a, 0x03fe15ce, 0x00007fff    ; 0562c: v_add3_u32 v10, v206, v10, 0x7fff
    dd 0xbe8300ff, 0xffff0000    ; 05638: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704b9    ; 05640: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00060003, 0x0b400706    ; 05644: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v11, s3, v7 bitop3:0x40
    dd 0xd610000c, 0x020521d0    ; 05650: v_bfe_u32 v12, v208, 16, 1
    dd 0xbe8300ff, 0xffff0000    ; 05658: s_mov_b32 s3, 0xffff0000
    dd 0xcf552090, 0x000a0003, 0x0d40090a    ; 05660: v_dual_lshrrev_b32 v10, 16, v10 :: v_dual_bitop2_b32 v13, s3, v9 bitop3:0x40
    dd 0xbf870003    ; 0566c: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7c9a0cff, 0x00008000    ; 05670: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x32101090    ; 05678: v_lshrrev_b32_e32 v8, 16, v8
    dd 0xd610000e, 0x020521d1    ; 0567c: v_bfe_u32 v14, v209, 16, 1
    dd 0xd655000c, 0x03fe19d0, 0x00007fff    ; 05684: v_add3_u32 v12, v208, v12, 0x7fff
    dd 0x020c0c80    ; 05690: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 05694: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x020e1680    ; 0569c: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 056a0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xd610000b, 0x020521cf    ; 056a8: v_bfe_u32 v11, v207, 16, 1
    dd 0x02101080    ; 056b0: v_cndmask_b32_e32 v8, 0, v8, vcc_lo
    dd 0x7c8212ff, 0x8000ffff    ; 056b4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0xbf8704d3    ; 056bc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xd655000b, 0x03fe17cf, 0x00007fff    ; 056c0: v_add3_u32 v11, v207, v11, 0x7fff
    dd 0xcf252080, 0x6a0d0106, 0x06540709    ; 056cc: v_dual_cndmask_b32 v9, 0, v13, vcc_lo :: v_dual_bitop2_b32 v6, v6, v7 bitop3:0x54
    dd 0x7c9a14ff, 0x00008000    ; 056d8: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xd655000d, 0x03fe1dd1, 0x00007fff    ; 056e0: v_add3_u32 v13, v209, v14, 0x7fff
    dd 0xbe8300ff, 0xffff0000    ; 056ec: s_mov_b32 s3, 0xffff0000
    dd 0xcf552090, 0x000c0003, 0x0e400b0c    ; 056f4: v_dual_lshrrev_b32 v12, 16, v12 :: v_dual_bitop2_b32 v14, s3, v11 bitop3:0x40
    dd 0xcf252080, 0x6a0a0108, 0x0754090a    ; 05700: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v7, v8, v9 bitop3:0x54
    dd 0x7c8216ff, 0x8000ffff    ; 0570c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v11
    dd 0xbe8300ff, 0xffff0000    ; 05714: s_mov_b32 s3, 0xffff0000
    dd 0xbf870483    ; 0571c: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a0e0003, 0x0f400d0b    ; 05720: v_dual_cndmask_b32 v11, 0, v14, vcc_lo :: v_dual_bitop2_b32 v15, s3, v13 bitop3:0x40
    dd 0x7c9a18ff, 0x00008000    ; 0572c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v12
    dd 0xbf870222    ; 05734: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf252080, 0x6a0c010a, 0x08540b0c    ; 05738: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v8, v10, v11 bitop3:0x54
    dd 0x7c821aff, 0x8000ffff    ; 05744: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v13
    dd 0x021a1e80    ; 0574c: v_cndmask_b32_e32 v13, 0, v15, vcc_lo
    dd 0x8b6a057e    ; 05750: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbf870001    ; 05754: s_delay_alu instid0(VALU_DEP_1)
    dd 0x38121b0c    ; 05758: v_or_b32_e32 v9, v12, v13
    dd 0xdb7c0040, 0x00000605    ; 0575c: ds_store_b128 v5, v[6:9] offset:64
    dd 0xbfa40015    ; 05764: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 05768: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 05770: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040d02    ; 05774: v_add_nc_u64_e32 v[2:3], v[2:3], v[6:7]
    dd 0xbf850001    ; 05778: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000d002    ; 0577c: global_load_b128 v[6:9], v[2:3], off offset:208
    dd 0xee05c07c, 0x0000000a, 0x0000c002    ; 05788: global_load_b128 v[10:13], v[2:3], off offset:192
    dd 0xbfc00001    ; 05794: s_wait_loadcnt 0x1
    dd 0xcc2940c6, 0x1a020dc6    ; 05798: v_pk_add_f32 v[198:199], v[198:199], v[6:7]
    dd 0xcc2940c8, 0x1a0211c8    ; 057a0: v_pk_add_f32 v[200:201], v[200:201], v[8:9]
    dd 0xbfc00000    ; 057a8: s_wait_loadcnt 0x0
    dd 0xcc2940c4, 0x1a0219c4    ; 057ac: v_pk_add_f32 v[196:197], v[196:197], v[12:13]
    dd 0xcc2940c2, 0x1a0215c2    ; 057b4: v_pk_add_f32 v[194:195], v[194:195], v[10:11]
    dd 0xbf870111    ; 057bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100002, 0x020521c2    ; 057c0: v_bfe_u32 v2, v194, 16, 1
    dd 0xd6100003, 0x020521c3    ; 057c8: v_bfe_u32 v3, v195, 16, 1
    dd 0xbf870004    ; 057d0: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100006, 0x020521c4    ; 057d4: v_bfe_u32 v6, v196, 16, 1
    dd 0xd6100007, 0x020521c5    ; 057dc: v_bfe_u32 v7, v197, 16, 1
    dd 0xd6100008, 0x020521c6    ; 057e4: v_bfe_u32 v8, v198, 16, 1
    dd 0xd6550002, 0x03fe05c2, 0x00007fff    ; 057ec: v_add3_u32 v2, v194, v2, 0x7fff
    dd 0xd6550003, 0x03fe07c3, 0x00007fff    ; 057f8: v_add3_u32 v3, v195, v3, 0x7fff
    dd 0xd6550006, 0x03fe0dc4, 0x00007fff    ; 05804: v_add3_u32 v6, v196, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fc5, 0x00007fff    ; 05810: v_add3_u32 v7, v197, v7, 0x7fff
    dd 0xd6550008, 0x03fe11c6, 0x00007fff    ; 0581c: v_add3_u32 v8, v198, v8, 0x7fff
    dd 0xbe8300ff, 0xffff0000    ; 05828: s_mov_b32 s3, 0xffff0000
    dd 0xbf870249    ; 05830: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf552090, 0x00020003, 0x09400302    ; 05834: v_dual_lshrrev_b32 v2, 16, v2 :: v_dual_bitop2_b32 v9, s3, v3 bitop3:0x40
    dd 0xd610000a, 0x020521c8    ; 05840: v_bfe_u32 v10, v200, 16, 1
    dd 0xd610000c, 0x020521c9    ; 05848: v_bfe_u32 v12, v201, 16, 1
    dd 0x36160eff, 0xffff0000    ; 05850: v_and_b32_e32 v11, 0xffff0000, v7
    dd 0x7c9a04ff, 0x00008000    ; 05858: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32101090    ; 05860: v_lshrrev_b32_e32 v8, 16, v8
    dd 0xd655000a, 0x03fe15c8, 0x00007fff    ; 05864: v_add3_u32 v10, v200, v10, 0x7fff
    dd 0x02040480    ; 05870: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 05874: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xca6a1280, 0x03060c90    ; 0587c: v_dual_cndmask_b32 v3, 0, v9 :: v_dual_lshrrev_b32 v6, 16, v6
    dd 0xbf870141    ; 05884: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0x7c9a0cff, 0x00008000    ; 05888: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x02120c80    ; 05890: v_cndmask_b32_e32 v9, 0, v6, vcc_lo
    dd 0xd6100006, 0x020521c7    ; 05894: v_bfe_u32 v6, v199, 16, 1
    dd 0x7c820eff, 0x8000ffff    ; 0589c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xd6550006, 0x03fe0dc7, 0x00007fff    ; 058a4: v_add3_u32 v6, v199, v6, 0x7fff
    dd 0x020e1680    ; 058b0: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 058b4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xd655000b, 0x03fe19c9, 0x00007fff    ; 058bc: v_add3_u32 v11, v201, v12, 0x7fff
    dd 0x32141490    ; 058c8: v_lshrrev_b32_e32 v10, 16, v10
    dd 0x36180cff, 0xffff0000    ; 058cc: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0xcf252080, 0x6a080109, 0x07540708    ; 058d4: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v7, v9, v7 bitop3:0x54
    dd 0x7c820cff, 0x8000ffff    ; 058e0: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0x361a16ff, 0xffff0000    ; 058e8: v_and_b32_e32 v13, 0xffff0000, v11
    dd 0xbf870124    ; 058f0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x6a0c0102, 0x0654030c    ; 058f4: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v2, v3 bitop3:0x54
    dd 0x7c9a14ff, 0x00008000    ; 05900: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xcf252080, 0x6a0a0108, 0x08540c0a    ; 05908: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v8, v8, v12 bitop3:0x54
    dd 0x7c8216ff, 0x8000ffff    ; 05914: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v11
    dd 0x02161a80    ; 0591c: v_cndmask_b32_e32 v11, 0, v13, vcc_lo
    dd 0xbf870001    ; 05920: s_delay_alu instid0(VALU_DEP_1)
    dd 0x3812170a    ; 05924: v_or_b32_e32 v9, v10, v11
    dd 0xdb7c0060, 0x00000605    ; 05928: ds_store_b128 v5, v[6:9] offset:96
    dd 0x8c7e027e    ; 05930: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6580002, 0x024045e3    ; 05934: v_or3_b32 v2, v227, s34, 16
    dd 0xbf8704a1    ; 0593c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c98040e    ; 05940: v_cmp_gt_u32_e32 vcc_lo, s14, v2
    dd 0x8c036a04    ; 05944: s_or_b32 s3, s4, vcc_lo
    dd 0xbe822003    ; 05948: s_and_saveexec_b32 s2, s3
    dd 0xbfa501f1    ; 0594c: s_cbranch_execz 497
    dd 0xd6fa0002, 0x02020411    ; 05950: v_mad_nc_u64_u32 v[2:3], s17, v2, 0
    dd 0x8b6a057e    ; 05958: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbf870001    ; 0595c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x00010502    ; 05960: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0xbfa40015    ; 05968: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 0596c: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 05974: s_delay_alu instid0(VALU_DEP_1)
    dd 0x501c0d02    ; 05978: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 0597c: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000100e    ; 05980: global_load_b128 v[6:9], v[14:15], off offset:16
    dd 0xee05c07c, 0x0000000a, 0x0000000e    ; 0598c: global_load_b128 v[10:13], v[14:15], off
    dd 0xbfc00001    ; 05998: s_wait_loadcnt 0x1
    dd 0xcc2940be, 0x1a020dbe    ; 0599c: v_pk_add_f32 v[190:191], v[190:191], v[6:7]
    dd 0xcc2940c0, 0x1a0211c0    ; 059a4: v_pk_add_f32 v[192:193], v[192:193], v[8:9]
    dd 0xbfc00000    ; 059ac: s_wait_loadcnt 0x0
    dd 0xcc2940bc, 0x1a0219bc    ; 059b0: v_pk_add_f32 v[188:189], v[188:189], v[12:13]
    dd 0xcc2940ba, 0x1a0215ba    ; 059b8: v_pk_add_f32 v[186:187], v[186:187], v[10:11]
    dd 0xbf870111    ; 059c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100005, 0x020521ba    ; 059c4: v_bfe_u32 v5, v186, 16, 1
    dd 0xd6100006, 0x020521bb    ; 059cc: v_bfe_u32 v6, v187, 16, 1
    dd 0xbf870004    ; 059d4: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100007, 0x020521bc    ; 059d8: v_bfe_u32 v7, v188, 16, 1
    dd 0xd6100008, 0x020521bd    ; 059e0: v_bfe_u32 v8, v189, 16, 1
    dd 0xd6100009, 0x020521be    ; 059e8: v_bfe_u32 v9, v190, 16, 1
    dd 0xd6550005, 0x03fe0bba, 0x00007fff    ; 059f0: v_add3_u32 v5, v186, v5, 0x7fff
    dd 0xd6550006, 0x03fe0dbb, 0x00007fff    ; 059fc: v_add3_u32 v6, v187, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fbc, 0x00007fff    ; 05a08: v_add3_u32 v7, v188, v7, 0x7fff
    dd 0xd6550008, 0x03fe11bd, 0x00007fff    ; 05a14: v_add3_u32 v8, v189, v8, 0x7fff
    dd 0xd610000d, 0x020521c1    ; 05a20: v_bfe_u32 v13, v193, 16, 1
    dd 0xbe8300ff, 0xffff0000    ; 05a28: s_mov_b32 s3, 0xffff0000
    dd 0xbf870099    ; 05a30: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552090, 0x00050003, 0x0a400605    ; 05a34: v_dual_lshrrev_b32 v5, 16, v5 :: v_dual_bitop2_b32 v10, s3, v6 bitop3:0x40
    dd 0x7c9a0aff, 0x00008000    ; 05a40: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0xcf549090, 0x00070080, 0x0b6a0507    ; 05a48: v_dual_lshrrev_b32 v7, 16, v7 :: v_dual_cndmask_b32 v11, 0, v5, vcc_lo
    dd 0x7c820cff, 0x8000ffff    ; 05a54: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0xd6550005, 0x03fe13be, 0x00007fff    ; 05a5c: v_add3_u32 v5, v190, v9, 0x7fff
    dd 0xd6100009, 0x020521bf    ; 05a68: v_bfe_u32 v9, v191, 16, 1
    dd 0xbe8300ff, 0xffff0000    ; 05a70: s_mov_b32 s3, 0xffff0000
    dd 0xbf870009    ; 05a78: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a0a0003, 0x0c400806    ; 05a7c: v_dual_cndmask_b32 v6, 0, v10, vcc_lo :: v_dual_bitop2_b32 v12, s3, v8 bitop3:0x40
    dd 0x7c9a0eff, 0x00008000    ; 05a88: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v7
    dd 0xd610000a, 0x020521c0    ; 05a90: v_bfe_u32 v10, v192, 16, 1
    dd 0x320a0a90    ; 05a98: v_lshrrev_b32_e32 v5, 16, v5
    dd 0xd6550009, 0x03fe13bf, 0x00007fff    ; 05a9c: v_add3_u32 v9, v191, v9, 0x7fff
    dd 0x020e0e80    ; 05aa8: v_cndmask_b32_e32 v7, 0, v7, vcc_lo
    dd 0x7c8210ff, 0x8000ffff    ; 05aac: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v8
    dd 0xd655000a, 0x03fe15c0, 0x00007fff    ; 05ab4: v_add3_u32 v10, v192, v10, 0x7fff
    dd 0xcf252080, 0x6a0c010b, 0x06540608    ; 05ac0: v_dual_cndmask_b32 v8, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v11, v6 bitop3:0x54
    dd 0x7c9a0aff, 0x00008000    ; 05acc: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0xd655000c, 0x03fe1bc1, 0x00007fff    ; 05ad4: v_add3_u32 v12, v193, v13, 0x7fff
    dd 0xbe8300ff, 0xffff0000    ; 05ae0: s_mov_b32 s3, 0xffff0000
    dd 0xbf870009    ; 05ae8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x000a0003, 0x0d40090a    ; 05aec: v_dual_lshrrev_b32 v10, 16, v10 :: v_dual_bitop2_b32 v13, s3, v9 bitop3:0x40
    dd 0xcf252080, 0x6a050107, 0x0754080e    ; 05af8: v_dual_cndmask_b32 v14, 0, v5, vcc_lo :: v_dual_bitop2_b32 v7, v7, v8 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 05b04: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0xbe8300ff, 0xffff0000    ; 05b0c: s_mov_b32 s3, 0xffff0000
    dd 0xbf870483    ; 05b14: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a0d0003, 0x05400c09    ; 05b18: v_dual_cndmask_b32 v9, 0, v13, vcc_lo :: v_dual_bitop2_b32 v5, s3, v12 bitop3:0x40
    dd 0x7c9a14ff, 0x00008000    ; 05b24: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xbf870222    ; 05b2c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf252080, 0x6a0a010e, 0x0854090a    ; 05b30: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v8, v14, v9 bitop3:0x54
    dd 0x7c8218ff, 0x8000ffff    ; 05b3c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v12
    dd 0x02180a80    ; 05b44: v_cndmask_b32_e32 v12, 0, v5, vcc_lo
    dd 0xd60b0005, 0x0411ffe3, 0x00000110    ; 05b48: v_mad_u32_u24 v5, v227, 0x110, v4
    dd 0x8b6a057e    ; 05b54: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbf870002    ; 05b58: s_delay_alu instid0(VALU_DEP_2)
    dd 0x3812190a    ; 05b5c: v_or_b32_e32 v9, v10, v12
    dd 0xdb7c1100, 0x00000605    ; 05b60: ds_store_b128 v5, v[6:9] offset:4352
    dd 0xbfa40015    ; 05b68: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 05b6c: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 05b74: s_delay_alu instid0(VALU_DEP_1)
    dd 0x501c0d02    ; 05b78: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 05b7c: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000500e    ; 05b80: global_load_b128 v[6:9], v[14:15], off offset:80
    dd 0xee05c07c, 0x0000000a, 0x0000400e    ; 05b8c: global_load_b128 v[10:13], v[14:15], off offset:64
    dd 0xbfc00001    ; 05b98: s_wait_loadcnt 0x1
    dd 0xcc2940b6, 0x1a020db6    ; 05b9c: v_pk_add_f32 v[182:183], v[182:183], v[6:7]
    dd 0xcc2940b8, 0x1a0211b8    ; 05ba4: v_pk_add_f32 v[184:185], v[184:185], v[8:9]
    dd 0xbfc00000    ; 05bac: s_wait_loadcnt 0x0
    dd 0xcc2940b4, 0x1a0219b4    ; 05bb0: v_pk_add_f32 v[180:181], v[180:181], v[12:13]
    dd 0xcc2940b2, 0x1a0215b2    ; 05bb8: v_pk_add_f32 v[178:179], v[178:179], v[10:11]
    dd 0xbf870111    ; 05bc0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100006, 0x020521b2    ; 05bc4: v_bfe_u32 v6, v178, 16, 1
    dd 0xd6100007, 0x020521b3    ; 05bcc: v_bfe_u32 v7, v179, 16, 1
    dd 0xbf870004    ; 05bd4: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100008, 0x020521b4    ; 05bd8: v_bfe_u32 v8, v180, 16, 1
    dd 0xd6100009, 0x020521b5    ; 05be0: v_bfe_u32 v9, v181, 16, 1
    dd 0xd610000a, 0x020521b6    ; 05be8: v_bfe_u32 v10, v182, 16, 1
    dd 0xd6550006, 0x03fe0db2, 0x00007fff    ; 05bf0: v_add3_u32 v6, v178, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fb3, 0x00007fff    ; 05bfc: v_add3_u32 v7, v179, v7, 0x7fff
    dd 0xd6550008, 0x03fe11b4, 0x00007fff    ; 05c08: v_add3_u32 v8, v180, v8, 0x7fff
    dd 0xd6550009, 0x03fe13b5, 0x00007fff    ; 05c14: v_add3_u32 v9, v181, v9, 0x7fff
    dd 0xd655000a, 0x03fe15b6, 0x00007fff    ; 05c20: v_add3_u32 v10, v182, v10, 0x7fff
    dd 0xbe8300ff, 0xffff0000    ; 05c2c: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704b9    ; 05c34: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00060003, 0x0b400706    ; 05c38: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v11, s3, v7 bitop3:0x40
    dd 0xd610000c, 0x020521b8    ; 05c44: v_bfe_u32 v12, v184, 16, 1
    dd 0xbe8300ff, 0xffff0000    ; 05c4c: s_mov_b32 s3, 0xffff0000
    dd 0xcf552090, 0x000a0003, 0x0d40090a    ; 05c54: v_dual_lshrrev_b32 v10, 16, v10 :: v_dual_bitop2_b32 v13, s3, v9 bitop3:0x40
    dd 0xbf870003    ; 05c60: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7c9a0cff, 0x00008000    ; 05c64: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x32101090    ; 05c6c: v_lshrrev_b32_e32 v8, 16, v8
    dd 0xd610000e, 0x020521b9    ; 05c70: v_bfe_u32 v14, v185, 16, 1
    dd 0xd655000c, 0x03fe19b8, 0x00007fff    ; 05c78: v_add3_u32 v12, v184, v12, 0x7fff
    dd 0x020c0c80    ; 05c84: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 05c88: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x020e1680    ; 05c90: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 05c94: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xd610000b, 0x020521b7    ; 05c9c: v_bfe_u32 v11, v183, 16, 1
    dd 0x02101080    ; 05ca4: v_cndmask_b32_e32 v8, 0, v8, vcc_lo
    dd 0x7c8212ff, 0x8000ffff    ; 05ca8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0xbf8704d3    ; 05cb0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xd655000b, 0x03fe17b7, 0x00007fff    ; 05cb4: v_add3_u32 v11, v183, v11, 0x7fff
    dd 0xcf252080, 0x6a0d0106, 0x06540709    ; 05cc0: v_dual_cndmask_b32 v9, 0, v13, vcc_lo :: v_dual_bitop2_b32 v6, v6, v7 bitop3:0x54
    dd 0x7c9a14ff, 0x00008000    ; 05ccc: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xd655000d, 0x03fe1db9, 0x00007fff    ; 05cd4: v_add3_u32 v13, v185, v14, 0x7fff
    dd 0xbe8300ff, 0xffff0000    ; 05ce0: s_mov_b32 s3, 0xffff0000
    dd 0xcf552090, 0x000c0003, 0x0e400b0c    ; 05ce8: v_dual_lshrrev_b32 v12, 16, v12 :: v_dual_bitop2_b32 v14, s3, v11 bitop3:0x40
    dd 0xcf252080, 0x6a0a0108, 0x0754090a    ; 05cf4: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v7, v8, v9 bitop3:0x54
    dd 0x7c8216ff, 0x8000ffff    ; 05d00: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v11
    dd 0xbe8300ff, 0xffff0000    ; 05d08: s_mov_b32 s3, 0xffff0000
    dd 0xbf870483    ; 05d10: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a0e0003, 0x0f400d0b    ; 05d14: v_dual_cndmask_b32 v11, 0, v14, vcc_lo :: v_dual_bitop2_b32 v15, s3, v13 bitop3:0x40
    dd 0x7c9a18ff, 0x00008000    ; 05d20: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v12
    dd 0xbf870222    ; 05d28: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf252080, 0x6a0c010a, 0x08540b0c    ; 05d2c: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v8, v10, v11 bitop3:0x54
    dd 0x7c821aff, 0x8000ffff    ; 05d38: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v13
    dd 0x021a1e80    ; 05d40: v_cndmask_b32_e32 v13, 0, v15, vcc_lo
    dd 0x8b6a057e    ; 05d44: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbf870001    ; 05d48: s_delay_alu instid0(VALU_DEP_1)
    dd 0x38121b0c    ; 05d4c: v_or_b32_e32 v9, v12, v13
    dd 0xdb7c1120, 0x00000605    ; 05d50: ds_store_b128 v5, v[6:9] offset:4384
    dd 0xbfa40015    ; 05d58: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 05d5c: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 05d64: s_delay_alu instid0(VALU_DEP_1)
    dd 0x501c0d02    ; 05d68: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 05d6c: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000900e    ; 05d70: global_load_b128 v[6:9], v[14:15], off offset:144
    dd 0xee05c07c, 0x0000000a, 0x0000800e    ; 05d7c: global_load_b128 v[10:13], v[14:15], off offset:128
    dd 0xbfc00001    ; 05d88: s_wait_loadcnt 0x1
    dd 0xcc2940ae, 0x1a020dae    ; 05d8c: v_pk_add_f32 v[174:175], v[174:175], v[6:7]
    dd 0xcc2940b0, 0x1a0211b0    ; 05d94: v_pk_add_f32 v[176:177], v[176:177], v[8:9]
    dd 0xbfc00000    ; 05d9c: s_wait_loadcnt 0x0
    dd 0xcc2940ac, 0x1a0219ac    ; 05da0: v_pk_add_f32 v[172:173], v[172:173], v[12:13]
    dd 0xcc2940aa, 0x1a0215aa    ; 05da8: v_pk_add_f32 v[170:171], v[170:171], v[10:11]
    dd 0xbf870111    ; 05db0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100006, 0x020521aa    ; 05db4: v_bfe_u32 v6, v170, 16, 1
    dd 0xd6100007, 0x020521ab    ; 05dbc: v_bfe_u32 v7, v171, 16, 1
    dd 0xbf870004    ; 05dc4: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100008, 0x020521ac    ; 05dc8: v_bfe_u32 v8, v172, 16, 1
    dd 0xd6100009, 0x020521ad    ; 05dd0: v_bfe_u32 v9, v173, 16, 1
    dd 0xd610000a, 0x020521ae    ; 05dd8: v_bfe_u32 v10, v174, 16, 1
    dd 0xd6550006, 0x03fe0daa, 0x00007fff    ; 05de0: v_add3_u32 v6, v170, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fab, 0x00007fff    ; 05dec: v_add3_u32 v7, v171, v7, 0x7fff
    dd 0xd6550008, 0x03fe11ac, 0x00007fff    ; 05df8: v_add3_u32 v8, v172, v8, 0x7fff
    dd 0xd6550009, 0x03fe13ad, 0x00007fff    ; 05e04: v_add3_u32 v9, v173, v9, 0x7fff
    dd 0xd655000a, 0x03fe15ae, 0x00007fff    ; 05e10: v_add3_u32 v10, v174, v10, 0x7fff
    dd 0xbe8300ff, 0xffff0000    ; 05e1c: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704b9    ; 05e24: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00060003, 0x0b400706    ; 05e28: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v11, s3, v7 bitop3:0x40
    dd 0xd610000c, 0x020521b0    ; 05e34: v_bfe_u32 v12, v176, 16, 1
    dd 0xbe8300ff, 0xffff0000    ; 05e3c: s_mov_b32 s3, 0xffff0000
    dd 0xcf552090, 0x000a0003, 0x0d40090a    ; 05e44: v_dual_lshrrev_b32 v10, 16, v10 :: v_dual_bitop2_b32 v13, s3, v9 bitop3:0x40
    dd 0xbf870003    ; 05e50: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7c9a0cff, 0x00008000    ; 05e54: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x32101090    ; 05e5c: v_lshrrev_b32_e32 v8, 16, v8
    dd 0xd610000e, 0x020521b1    ; 05e60: v_bfe_u32 v14, v177, 16, 1
    dd 0xd655000c, 0x03fe19b0, 0x00007fff    ; 05e68: v_add3_u32 v12, v176, v12, 0x7fff
    dd 0x020c0c80    ; 05e74: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 05e78: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x020e1680    ; 05e80: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 05e84: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xd610000b, 0x020521af    ; 05e8c: v_bfe_u32 v11, v175, 16, 1
    dd 0x02101080    ; 05e94: v_cndmask_b32_e32 v8, 0, v8, vcc_lo
    dd 0x7c8212ff, 0x8000ffff    ; 05e98: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0xbf8704d3    ; 05ea0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xd655000b, 0x03fe17af, 0x00007fff    ; 05ea4: v_add3_u32 v11, v175, v11, 0x7fff
    dd 0xcf252080, 0x6a0d0106, 0x06540709    ; 05eb0: v_dual_cndmask_b32 v9, 0, v13, vcc_lo :: v_dual_bitop2_b32 v6, v6, v7 bitop3:0x54
    dd 0x7c9a14ff, 0x00008000    ; 05ebc: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xd655000d, 0x03fe1db1, 0x00007fff    ; 05ec4: v_add3_u32 v13, v177, v14, 0x7fff
    dd 0xbe8300ff, 0xffff0000    ; 05ed0: s_mov_b32 s3, 0xffff0000
    dd 0xcf552090, 0x000c0003, 0x0e400b0c    ; 05ed8: v_dual_lshrrev_b32 v12, 16, v12 :: v_dual_bitop2_b32 v14, s3, v11 bitop3:0x40
    dd 0xcf252080, 0x6a0a0108, 0x0754090a    ; 05ee4: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v7, v8, v9 bitop3:0x54
    dd 0x7c8216ff, 0x8000ffff    ; 05ef0: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v11
    dd 0xbe8300ff, 0xffff0000    ; 05ef8: s_mov_b32 s3, 0xffff0000
    dd 0xbf870483    ; 05f00: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a0e0003, 0x0f400d0b    ; 05f04: v_dual_cndmask_b32 v11, 0, v14, vcc_lo :: v_dual_bitop2_b32 v15, s3, v13 bitop3:0x40
    dd 0x7c9a18ff, 0x00008000    ; 05f10: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v12
    dd 0xbf870222    ; 05f18: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf252080, 0x6a0c010a, 0x08540b0c    ; 05f1c: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v8, v10, v11 bitop3:0x54
    dd 0x7c821aff, 0x8000ffff    ; 05f28: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v13
    dd 0x021a1e80    ; 05f30: v_cndmask_b32_e32 v13, 0, v15, vcc_lo
    dd 0x8b6a057e    ; 05f34: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbf870001    ; 05f38: s_delay_alu instid0(VALU_DEP_1)
    dd 0x38121b0c    ; 05f3c: v_or_b32_e32 v9, v12, v13
    dd 0xdb7c1140, 0x00000605    ; 05f40: ds_store_b128 v5, v[6:9] offset:4416
    dd 0xbfa40015    ; 05f48: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 05f4c: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 05f54: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040d02    ; 05f58: v_add_nc_u64_e32 v[2:3], v[2:3], v[6:7]
    dd 0xbf850001    ; 05f5c: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000d002    ; 05f60: global_load_b128 v[6:9], v[2:3], off offset:208
    dd 0xee05c07c, 0x0000000a, 0x0000c002    ; 05f6c: global_load_b128 v[10:13], v[2:3], off offset:192
    dd 0xbfc00001    ; 05f78: s_wait_loadcnt 0x1
    dd 0xcc2940a6, 0x1a020da6    ; 05f7c: v_pk_add_f32 v[166:167], v[166:167], v[6:7]
    dd 0xcc2940a8, 0x1a0211a8    ; 05f84: v_pk_add_f32 v[168:169], v[168:169], v[8:9]
    dd 0xbfc00000    ; 05f8c: s_wait_loadcnt 0x0
    dd 0xcc2940a4, 0x1a0219a4    ; 05f90: v_pk_add_f32 v[164:165], v[164:165], v[12:13]
    dd 0xcc2940a2, 0x1a0215a2    ; 05f98: v_pk_add_f32 v[162:163], v[162:163], v[10:11]
    dd 0xbf870111    ; 05fa0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100002, 0x020521a2    ; 05fa4: v_bfe_u32 v2, v162, 16, 1
    dd 0xd6100003, 0x020521a3    ; 05fac: v_bfe_u32 v3, v163, 16, 1
    dd 0xbf870004    ; 05fb4: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100006, 0x020521a4    ; 05fb8: v_bfe_u32 v6, v164, 16, 1
    dd 0xd6100007, 0x020521a5    ; 05fc0: v_bfe_u32 v7, v165, 16, 1
    dd 0xd6100008, 0x020521a6    ; 05fc8: v_bfe_u32 v8, v166, 16, 1
    dd 0xd6550002, 0x03fe05a2, 0x00007fff    ; 05fd0: v_add3_u32 v2, v162, v2, 0x7fff
    dd 0xd6550003, 0x03fe07a3, 0x00007fff    ; 05fdc: v_add3_u32 v3, v163, v3, 0x7fff
    dd 0xd6550006, 0x03fe0da4, 0x00007fff    ; 05fe8: v_add3_u32 v6, v164, v6, 0x7fff
    dd 0xd6550007, 0x03fe0fa5, 0x00007fff    ; 05ff4: v_add3_u32 v7, v165, v7, 0x7fff
    dd 0xd6550008, 0x03fe11a6, 0x00007fff    ; 06000: v_add3_u32 v8, v166, v8, 0x7fff
    dd 0xbe8300ff, 0xffff0000    ; 0600c: s_mov_b32 s3, 0xffff0000
    dd 0xbf870249    ; 06014: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf552090, 0x00020003, 0x09400302    ; 06018: v_dual_lshrrev_b32 v2, 16, v2 :: v_dual_bitop2_b32 v9, s3, v3 bitop3:0x40
    dd 0xd610000a, 0x020521a8    ; 06024: v_bfe_u32 v10, v168, 16, 1
    dd 0xd610000c, 0x020521a9    ; 0602c: v_bfe_u32 v12, v169, 16, 1
    dd 0x36160eff, 0xffff0000    ; 06034: v_and_b32_e32 v11, 0xffff0000, v7
    dd 0x7c9a04ff, 0x00008000    ; 0603c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32101090    ; 06044: v_lshrrev_b32_e32 v8, 16, v8
    dd 0xd655000a, 0x03fe15a8, 0x00007fff    ; 06048: v_add3_u32 v10, v168, v10, 0x7fff
    dd 0x02040480    ; 06054: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 06058: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xca6a1280, 0x03060c90    ; 06060: v_dual_cndmask_b32 v3, 0, v9 :: v_dual_lshrrev_b32 v6, 16, v6
    dd 0xbf870141    ; 06068: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0x7c9a0cff, 0x00008000    ; 0606c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x02120c80    ; 06074: v_cndmask_b32_e32 v9, 0, v6, vcc_lo
    dd 0xd6100006, 0x020521a7    ; 06078: v_bfe_u32 v6, v167, 16, 1
    dd 0x7c820eff, 0x8000ffff    ; 06080: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xd6550006, 0x03fe0da7, 0x00007fff    ; 06088: v_add3_u32 v6, v167, v6, 0x7fff
    dd 0x020e1680    ; 06094: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 06098: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xd655000b, 0x03fe19a9, 0x00007fff    ; 060a0: v_add3_u32 v11, v169, v12, 0x7fff
    dd 0x32141490    ; 060ac: v_lshrrev_b32_e32 v10, 16, v10
    dd 0x36180cff, 0xffff0000    ; 060b0: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0xcf252080, 0x6a080109, 0x07540708    ; 060b8: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v7, v9, v7 bitop3:0x54
    dd 0x7c820cff, 0x8000ffff    ; 060c4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0x361a16ff, 0xffff0000    ; 060cc: v_and_b32_e32 v13, 0xffff0000, v11
    dd 0xbf870124    ; 060d4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x6a0c0102, 0x0654030c    ; 060d8: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v2, v3 bitop3:0x54
    dd 0x7c9a14ff, 0x00008000    ; 060e4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xcf252080, 0x6a0a0108, 0x08540c0a    ; 060ec: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v8, v8, v12 bitop3:0x54
    dd 0x7c8216ff, 0x8000ffff    ; 060f8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v11
    dd 0x02161a80    ; 06100: v_cndmask_b32_e32 v11, 0, v13, vcc_lo
    dd 0xbf870001    ; 06104: s_delay_alu instid0(VALU_DEP_1)
    dd 0x3812170a    ; 06108: v_or_b32_e32 v9, v10, v11
    dd 0xdb7c1160, 0x00000605    ; 0610c: ds_store_b128 v5, v[6:9] offset:4448
    dd 0x8c7e027e    ; 06114: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6580002, 0x028045e3    ; 06118: v_or3_b32 v2, v227, s34, 32
    dd 0xbf8704a1    ; 06120: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c98040e    ; 06124: v_cmp_gt_u32_e32 vcc_lo, s14, v2
    dd 0x8c036a04    ; 06128: s_or_b32 s3, s4, vcc_lo
    dd 0xbe822003    ; 0612c: s_and_saveexec_b32 s2, s3
    dd 0xbfa501f1    ; 06130: s_cbranch_execz 497
    dd 0xd6fa0002, 0x02020411    ; 06134: v_mad_nc_u64_u32 v[2:3], s17, v2, 0
    dd 0x8b6a057e    ; 0613c: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbf870001    ; 06140: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x00010502    ; 06144: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0xbfa40015    ; 0614c: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 06150: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 06158: s_delay_alu instid0(VALU_DEP_1)
    dd 0x501c0d02    ; 0615c: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 06160: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000100e    ; 06164: global_load_b128 v[6:9], v[14:15], off offset:16
    dd 0xee05c07c, 0x0000000a, 0x0000000e    ; 06170: global_load_b128 v[10:13], v[14:15], off
    dd 0xbfc00001    ; 0617c: s_wait_loadcnt 0x1
    dd 0xcc29409e, 0x1a020d9e    ; 06180: v_pk_add_f32 v[158:159], v[158:159], v[6:7]
    dd 0xcc2940a0, 0x1a0211a0    ; 06188: v_pk_add_f32 v[160:161], v[160:161], v[8:9]
    dd 0xbfc00000    ; 06190: s_wait_loadcnt 0x0
    dd 0xcc29409c, 0x1a02199c    ; 06194: v_pk_add_f32 v[156:157], v[156:157], v[12:13]
    dd 0xcc29409a, 0x1a02159a    ; 0619c: v_pk_add_f32 v[154:155], v[154:155], v[10:11]
    dd 0xbf870111    ; 061a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100005, 0x0205219a    ; 061a8: v_bfe_u32 v5, v154, 16, 1
    dd 0xd6100006, 0x0205219b    ; 061b0: v_bfe_u32 v6, v155, 16, 1
    dd 0xbf870004    ; 061b8: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100007, 0x0205219c    ; 061bc: v_bfe_u32 v7, v156, 16, 1
    dd 0xd6100008, 0x0205219d    ; 061c4: v_bfe_u32 v8, v157, 16, 1
    dd 0xd6100009, 0x0205219e    ; 061cc: v_bfe_u32 v9, v158, 16, 1
    dd 0xd6550005, 0x03fe0b9a, 0x00007fff    ; 061d4: v_add3_u32 v5, v154, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d9b, 0x00007fff    ; 061e0: v_add3_u32 v6, v155, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f9c, 0x00007fff    ; 061ec: v_add3_u32 v7, v156, v7, 0x7fff
    dd 0xd6550008, 0x03fe119d, 0x00007fff    ; 061f8: v_add3_u32 v8, v157, v8, 0x7fff
    dd 0xd610000d, 0x020521a1    ; 06204: v_bfe_u32 v13, v161, 16, 1
    dd 0xbe8300ff, 0xffff0000    ; 0620c: s_mov_b32 s3, 0xffff0000
    dd 0xbf870099    ; 06214: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552090, 0x00050003, 0x0a400605    ; 06218: v_dual_lshrrev_b32 v5, 16, v5 :: v_dual_bitop2_b32 v10, s3, v6 bitop3:0x40
    dd 0x7c9a0aff, 0x00008000    ; 06224: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0xcf549090, 0x00070080, 0x0b6a0507    ; 0622c: v_dual_lshrrev_b32 v7, 16, v7 :: v_dual_cndmask_b32 v11, 0, v5, vcc_lo
    dd 0x7c820cff, 0x8000ffff    ; 06238: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0xd6550005, 0x03fe139e, 0x00007fff    ; 06240: v_add3_u32 v5, v158, v9, 0x7fff
    dd 0xd6100009, 0x0205219f    ; 0624c: v_bfe_u32 v9, v159, 16, 1
    dd 0xbe8300ff, 0xffff0000    ; 06254: s_mov_b32 s3, 0xffff0000
    dd 0xbf870009    ; 0625c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a0a0003, 0x0c400806    ; 06260: v_dual_cndmask_b32 v6, 0, v10, vcc_lo :: v_dual_bitop2_b32 v12, s3, v8 bitop3:0x40
    dd 0x7c9a0eff, 0x00008000    ; 0626c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v7
    dd 0xd610000a, 0x020521a0    ; 06274: v_bfe_u32 v10, v160, 16, 1
    dd 0x320a0a90    ; 0627c: v_lshrrev_b32_e32 v5, 16, v5
    dd 0xd6550009, 0x03fe139f, 0x00007fff    ; 06280: v_add3_u32 v9, v159, v9, 0x7fff
    dd 0x020e0e80    ; 0628c: v_cndmask_b32_e32 v7, 0, v7, vcc_lo
    dd 0x7c8210ff, 0x8000ffff    ; 06290: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v8
    dd 0xd655000a, 0x03fe15a0, 0x00007fff    ; 06298: v_add3_u32 v10, v160, v10, 0x7fff
    dd 0xcf252080, 0x6a0c010b, 0x06540608    ; 062a4: v_dual_cndmask_b32 v8, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v11, v6 bitop3:0x54
    dd 0x7c9a0aff, 0x00008000    ; 062b0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0xd655000c, 0x03fe1ba1, 0x00007fff    ; 062b8: v_add3_u32 v12, v161, v13, 0x7fff
    dd 0xbe8300ff, 0xffff0000    ; 062c4: s_mov_b32 s3, 0xffff0000
    dd 0xbf870009    ; 062cc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x000a0003, 0x0d40090a    ; 062d0: v_dual_lshrrev_b32 v10, 16, v10 :: v_dual_bitop2_b32 v13, s3, v9 bitop3:0x40
    dd 0xcf252080, 0x6a050107, 0x0754080e    ; 062dc: v_dual_cndmask_b32 v14, 0, v5, vcc_lo :: v_dual_bitop2_b32 v7, v7, v8 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 062e8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0xbe8300ff, 0xffff0000    ; 062f0: s_mov_b32 s3, 0xffff0000
    dd 0xbf870483    ; 062f8: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a0d0003, 0x05400c09    ; 062fc: v_dual_cndmask_b32 v9, 0, v13, vcc_lo :: v_dual_bitop2_b32 v5, s3, v12 bitop3:0x40
    dd 0x7c9a14ff, 0x00008000    ; 06308: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xbf870222    ; 06310: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf252080, 0x6a0a010e, 0x0854090a    ; 06314: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v8, v14, v9 bitop3:0x54
    dd 0x7c8218ff, 0x8000ffff    ; 06320: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v12
    dd 0x02180a80    ; 06328: v_cndmask_b32_e32 v12, 0, v5, vcc_lo
    dd 0xd60b0005, 0x0411ffe3, 0x00000110    ; 0632c: v_mad_u32_u24 v5, v227, 0x110, v4
    dd 0x8b6a057e    ; 06338: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbf870002    ; 0633c: s_delay_alu instid0(VALU_DEP_2)
    dd 0x3812190a    ; 06340: v_or_b32_e32 v9, v10, v12
    dd 0xdb7c2200, 0x00000605    ; 06344: ds_store_b128 v5, v[6:9] offset:8704
    dd 0xbfa40015    ; 0634c: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 06350: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 06358: s_delay_alu instid0(VALU_DEP_1)
    dd 0x501c0d02    ; 0635c: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 06360: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000500e    ; 06364: global_load_b128 v[6:9], v[14:15], off offset:80
    dd 0xee05c07c, 0x0000000a, 0x0000400e    ; 06370: global_load_b128 v[10:13], v[14:15], off offset:64
    dd 0xbfc00001    ; 0637c: s_wait_loadcnt 0x1
    dd 0xcc294096, 0x1a020d96    ; 06380: v_pk_add_f32 v[150:151], v[150:151], v[6:7]
    dd 0xcc294098, 0x1a021198    ; 06388: v_pk_add_f32 v[152:153], v[152:153], v[8:9]
    dd 0xbfc00000    ; 06390: s_wait_loadcnt 0x0
    dd 0xcc294094, 0x1a021994    ; 06394: v_pk_add_f32 v[148:149], v[148:149], v[12:13]
    dd 0xcc294092, 0x1a021592    ; 0639c: v_pk_add_f32 v[146:147], v[146:147], v[10:11]
    dd 0xbf870111    ; 063a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100006, 0x02052192    ; 063a8: v_bfe_u32 v6, v146, 16, 1
    dd 0xd6100007, 0x02052193    ; 063b0: v_bfe_u32 v7, v147, 16, 1
    dd 0xbf870004    ; 063b8: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100008, 0x02052194    ; 063bc: v_bfe_u32 v8, v148, 16, 1
    dd 0xd6100009, 0x02052195    ; 063c4: v_bfe_u32 v9, v149, 16, 1
    dd 0xd610000a, 0x02052196    ; 063cc: v_bfe_u32 v10, v150, 16, 1
    dd 0xd6550006, 0x03fe0d92, 0x00007fff    ; 063d4: v_add3_u32 v6, v146, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f93, 0x00007fff    ; 063e0: v_add3_u32 v7, v147, v7, 0x7fff
    dd 0xd6550008, 0x03fe1194, 0x00007fff    ; 063ec: v_add3_u32 v8, v148, v8, 0x7fff
    dd 0xd6550009, 0x03fe1395, 0x00007fff    ; 063f8: v_add3_u32 v9, v149, v9, 0x7fff
    dd 0xd655000a, 0x03fe1596, 0x00007fff    ; 06404: v_add3_u32 v10, v150, v10, 0x7fff
    dd 0xbe8300ff, 0xffff0000    ; 06410: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704b9    ; 06418: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00060003, 0x0b400706    ; 0641c: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v11, s3, v7 bitop3:0x40
    dd 0xd610000c, 0x02052198    ; 06428: v_bfe_u32 v12, v152, 16, 1
    dd 0xbe8300ff, 0xffff0000    ; 06430: s_mov_b32 s3, 0xffff0000
    dd 0xcf552090, 0x000a0003, 0x0d40090a    ; 06438: v_dual_lshrrev_b32 v10, 16, v10 :: v_dual_bitop2_b32 v13, s3, v9 bitop3:0x40
    dd 0xbf870003    ; 06444: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7c9a0cff, 0x00008000    ; 06448: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x32101090    ; 06450: v_lshrrev_b32_e32 v8, 16, v8
    dd 0xd610000e, 0x02052199    ; 06454: v_bfe_u32 v14, v153, 16, 1
    dd 0xd655000c, 0x03fe1998, 0x00007fff    ; 0645c: v_add3_u32 v12, v152, v12, 0x7fff
    dd 0x020c0c80    ; 06468: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 0646c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x020e1680    ; 06474: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 06478: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xd610000b, 0x02052197    ; 06480: v_bfe_u32 v11, v151, 16, 1
    dd 0x02101080    ; 06488: v_cndmask_b32_e32 v8, 0, v8, vcc_lo
    dd 0x7c8212ff, 0x8000ffff    ; 0648c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0xbf8704d3    ; 06494: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xd655000b, 0x03fe1797, 0x00007fff    ; 06498: v_add3_u32 v11, v151, v11, 0x7fff
    dd 0xcf252080, 0x6a0d0106, 0x06540709    ; 064a4: v_dual_cndmask_b32 v9, 0, v13, vcc_lo :: v_dual_bitop2_b32 v6, v6, v7 bitop3:0x54
    dd 0x7c9a14ff, 0x00008000    ; 064b0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xd655000d, 0x03fe1d99, 0x00007fff    ; 064b8: v_add3_u32 v13, v153, v14, 0x7fff
    dd 0xbe8300ff, 0xffff0000    ; 064c4: s_mov_b32 s3, 0xffff0000
    dd 0xcf552090, 0x000c0003, 0x0e400b0c    ; 064cc: v_dual_lshrrev_b32 v12, 16, v12 :: v_dual_bitop2_b32 v14, s3, v11 bitop3:0x40
    dd 0xcf252080, 0x6a0a0108, 0x0754090a    ; 064d8: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v7, v8, v9 bitop3:0x54
    dd 0x7c8216ff, 0x8000ffff    ; 064e4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v11
    dd 0xbe8300ff, 0xffff0000    ; 064ec: s_mov_b32 s3, 0xffff0000
    dd 0xbf870483    ; 064f4: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a0e0003, 0x0f400d0b    ; 064f8: v_dual_cndmask_b32 v11, 0, v14, vcc_lo :: v_dual_bitop2_b32 v15, s3, v13 bitop3:0x40
    dd 0x7c9a18ff, 0x00008000    ; 06504: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v12
    dd 0xbf870222    ; 0650c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf252080, 0x6a0c010a, 0x08540b0c    ; 06510: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v8, v10, v11 bitop3:0x54
    dd 0x7c821aff, 0x8000ffff    ; 0651c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v13
    dd 0x021a1e80    ; 06524: v_cndmask_b32_e32 v13, 0, v15, vcc_lo
    dd 0x8b6a057e    ; 06528: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbf870001    ; 0652c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x38121b0c    ; 06530: v_or_b32_e32 v9, v12, v13
    dd 0xdb7c2220, 0x00000605    ; 06534: ds_store_b128 v5, v[6:9] offset:8736
    dd 0xbfa40015    ; 0653c: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 06540: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 06548: s_delay_alu instid0(VALU_DEP_1)
    dd 0x501c0d02    ; 0654c: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 06550: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000900e    ; 06554: global_load_b128 v[6:9], v[14:15], off offset:144
    dd 0xee05c07c, 0x0000000a, 0x0000800e    ; 06560: global_load_b128 v[10:13], v[14:15], off offset:128
    dd 0xbfc00001    ; 0656c: s_wait_loadcnt 0x1
    dd 0xcc29408e, 0x1a020d8e    ; 06570: v_pk_add_f32 v[142:143], v[142:143], v[6:7]
    dd 0xcc294090, 0x1a021190    ; 06578: v_pk_add_f32 v[144:145], v[144:145], v[8:9]
    dd 0xbfc00000    ; 06580: s_wait_loadcnt 0x0
    dd 0xcc29408c, 0x1a02198c    ; 06584: v_pk_add_f32 v[140:141], v[140:141], v[12:13]
    dd 0xcc29408a, 0x1a02158a    ; 0658c: v_pk_add_f32 v[138:139], v[138:139], v[10:11]
    dd 0xbf870111    ; 06594: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100006, 0x0205218a    ; 06598: v_bfe_u32 v6, v138, 16, 1
    dd 0xd6100007, 0x0205218b    ; 065a0: v_bfe_u32 v7, v139, 16, 1
    dd 0xbf870004    ; 065a8: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100008, 0x0205218c    ; 065ac: v_bfe_u32 v8, v140, 16, 1
    dd 0xd6100009, 0x0205218d    ; 065b4: v_bfe_u32 v9, v141, 16, 1
    dd 0xd610000a, 0x0205218e    ; 065bc: v_bfe_u32 v10, v142, 16, 1
    dd 0xd6550006, 0x03fe0d8a, 0x00007fff    ; 065c4: v_add3_u32 v6, v138, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f8b, 0x00007fff    ; 065d0: v_add3_u32 v7, v139, v7, 0x7fff
    dd 0xd6550008, 0x03fe118c, 0x00007fff    ; 065dc: v_add3_u32 v8, v140, v8, 0x7fff
    dd 0xd6550009, 0x03fe138d, 0x00007fff    ; 065e8: v_add3_u32 v9, v141, v9, 0x7fff
    dd 0xd655000a, 0x03fe158e, 0x00007fff    ; 065f4: v_add3_u32 v10, v142, v10, 0x7fff
    dd 0xbe8300ff, 0xffff0000    ; 06600: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704b9    ; 06608: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00060003, 0x0b400706    ; 0660c: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v11, s3, v7 bitop3:0x40
    dd 0xd610000c, 0x02052190    ; 06618: v_bfe_u32 v12, v144, 16, 1
    dd 0xbe8300ff, 0xffff0000    ; 06620: s_mov_b32 s3, 0xffff0000
    dd 0xcf552090, 0x000a0003, 0x0d40090a    ; 06628: v_dual_lshrrev_b32 v10, 16, v10 :: v_dual_bitop2_b32 v13, s3, v9 bitop3:0x40
    dd 0xbf870003    ; 06634: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7c9a0cff, 0x00008000    ; 06638: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x32101090    ; 06640: v_lshrrev_b32_e32 v8, 16, v8
    dd 0xd610000e, 0x02052191    ; 06644: v_bfe_u32 v14, v145, 16, 1
    dd 0xd655000c, 0x03fe1990, 0x00007fff    ; 0664c: v_add3_u32 v12, v144, v12, 0x7fff
    dd 0x020c0c80    ; 06658: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 0665c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x020e1680    ; 06664: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 06668: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xd610000b, 0x0205218f    ; 06670: v_bfe_u32 v11, v143, 16, 1
    dd 0x02101080    ; 06678: v_cndmask_b32_e32 v8, 0, v8, vcc_lo
    dd 0x7c8212ff, 0x8000ffff    ; 0667c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0xbf8704d3    ; 06684: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xd655000b, 0x03fe178f, 0x00007fff    ; 06688: v_add3_u32 v11, v143, v11, 0x7fff
    dd 0xcf252080, 0x6a0d0106, 0x06540709    ; 06694: v_dual_cndmask_b32 v9, 0, v13, vcc_lo :: v_dual_bitop2_b32 v6, v6, v7 bitop3:0x54
    dd 0x7c9a14ff, 0x00008000    ; 066a0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xd655000d, 0x03fe1d91, 0x00007fff    ; 066a8: v_add3_u32 v13, v145, v14, 0x7fff
    dd 0xbe8300ff, 0xffff0000    ; 066b4: s_mov_b32 s3, 0xffff0000
    dd 0xcf552090, 0x000c0003, 0x0e400b0c    ; 066bc: v_dual_lshrrev_b32 v12, 16, v12 :: v_dual_bitop2_b32 v14, s3, v11 bitop3:0x40
    dd 0xcf252080, 0x6a0a0108, 0x0754090a    ; 066c8: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v7, v8, v9 bitop3:0x54
    dd 0x7c8216ff, 0x8000ffff    ; 066d4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v11
    dd 0xbe8300ff, 0xffff0000    ; 066dc: s_mov_b32 s3, 0xffff0000
    dd 0xbf870483    ; 066e4: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a0e0003, 0x0f400d0b    ; 066e8: v_dual_cndmask_b32 v11, 0, v14, vcc_lo :: v_dual_bitop2_b32 v15, s3, v13 bitop3:0x40
    dd 0x7c9a18ff, 0x00008000    ; 066f4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v12
    dd 0xbf870222    ; 066fc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf252080, 0x6a0c010a, 0x08540b0c    ; 06700: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v8, v10, v11 bitop3:0x54
    dd 0x7c821aff, 0x8000ffff    ; 0670c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v13
    dd 0x021a1e80    ; 06714: v_cndmask_b32_e32 v13, 0, v15, vcc_lo
    dd 0x8b6a057e    ; 06718: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbf870001    ; 0671c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x38121b0c    ; 06720: v_or_b32_e32 v9, v12, v13
    dd 0xdb7c2240, 0x00000605    ; 06724: ds_store_b128 v5, v[6:9] offset:8768
    dd 0xbfa40015    ; 0672c: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 06730: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 06738: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040d02    ; 0673c: v_add_nc_u64_e32 v[2:3], v[2:3], v[6:7]
    dd 0xbf850001    ; 06740: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000d002    ; 06744: global_load_b128 v[6:9], v[2:3], off offset:208
    dd 0xee05c07c, 0x0000000a, 0x0000c002    ; 06750: global_load_b128 v[10:13], v[2:3], off offset:192
    dd 0xbfc00001    ; 0675c: s_wait_loadcnt 0x1
    dd 0xcc294086, 0x1a020d86    ; 06760: v_pk_add_f32 v[134:135], v[134:135], v[6:7]
    dd 0xcc294088, 0x1a021188    ; 06768: v_pk_add_f32 v[136:137], v[136:137], v[8:9]
    dd 0xbfc00000    ; 06770: s_wait_loadcnt 0x0
    dd 0xcc294084, 0x1a021984    ; 06774: v_pk_add_f32 v[132:133], v[132:133], v[12:13]
    dd 0xcc294082, 0x1a021582    ; 0677c: v_pk_add_f32 v[130:131], v[130:131], v[10:11]
    dd 0xbf870111    ; 06784: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100002, 0x02052182    ; 06788: v_bfe_u32 v2, v130, 16, 1
    dd 0xd6100003, 0x02052183    ; 06790: v_bfe_u32 v3, v131, 16, 1
    dd 0xbf870004    ; 06798: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100006, 0x02052184    ; 0679c: v_bfe_u32 v6, v132, 16, 1
    dd 0xd6100007, 0x02052185    ; 067a4: v_bfe_u32 v7, v133, 16, 1
    dd 0xd6100008, 0x02052186    ; 067ac: v_bfe_u32 v8, v134, 16, 1
    dd 0xd6550002, 0x03fe0582, 0x00007fff    ; 067b4: v_add3_u32 v2, v130, v2, 0x7fff
    dd 0xd6550003, 0x03fe0783, 0x00007fff    ; 067c0: v_add3_u32 v3, v131, v3, 0x7fff
    dd 0xd6550006, 0x03fe0d84, 0x00007fff    ; 067cc: v_add3_u32 v6, v132, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f85, 0x00007fff    ; 067d8: v_add3_u32 v7, v133, v7, 0x7fff
    dd 0xd6550008, 0x03fe1186, 0x00007fff    ; 067e4: v_add3_u32 v8, v134, v8, 0x7fff
    dd 0xbe8300ff, 0xffff0000    ; 067f0: s_mov_b32 s3, 0xffff0000
    dd 0xbf870249    ; 067f8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf552090, 0x00020003, 0x09400302    ; 067fc: v_dual_lshrrev_b32 v2, 16, v2 :: v_dual_bitop2_b32 v9, s3, v3 bitop3:0x40
    dd 0xd610000a, 0x02052188    ; 06808: v_bfe_u32 v10, v136, 16, 1
    dd 0xd610000c, 0x02052189    ; 06810: v_bfe_u32 v12, v137, 16, 1
    dd 0x36160eff, 0xffff0000    ; 06818: v_and_b32_e32 v11, 0xffff0000, v7
    dd 0x7c9a04ff, 0x00008000    ; 06820: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32101090    ; 06828: v_lshrrev_b32_e32 v8, 16, v8
    dd 0xd655000a, 0x03fe1588, 0x00007fff    ; 0682c: v_add3_u32 v10, v136, v10, 0x7fff
    dd 0x02040480    ; 06838: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 0683c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xca6a1280, 0x03060c90    ; 06844: v_dual_cndmask_b32 v3, 0, v9 :: v_dual_lshrrev_b32 v6, 16, v6
    dd 0xbf870141    ; 0684c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0x7c9a0cff, 0x00008000    ; 06850: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x02120c80    ; 06858: v_cndmask_b32_e32 v9, 0, v6, vcc_lo
    dd 0xd6100006, 0x02052187    ; 0685c: v_bfe_u32 v6, v135, 16, 1
    dd 0x7c820eff, 0x8000ffff    ; 06864: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xd6550006, 0x03fe0d87, 0x00007fff    ; 0686c: v_add3_u32 v6, v135, v6, 0x7fff
    dd 0x020e1680    ; 06878: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 0687c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xd655000b, 0x03fe1989, 0x00007fff    ; 06884: v_add3_u32 v11, v137, v12, 0x7fff
    dd 0x32141490    ; 06890: v_lshrrev_b32_e32 v10, 16, v10
    dd 0x36180cff, 0xffff0000    ; 06894: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0xcf252080, 0x6a080109, 0x07540708    ; 0689c: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v7, v9, v7 bitop3:0x54
    dd 0x7c820cff, 0x8000ffff    ; 068a8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0x361a16ff, 0xffff0000    ; 068b0: v_and_b32_e32 v13, 0xffff0000, v11
    dd 0xbf870124    ; 068b8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x6a0c0102, 0x0654030c    ; 068bc: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v2, v3 bitop3:0x54
    dd 0x7c9a14ff, 0x00008000    ; 068c8: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xcf252080, 0x6a0a0108, 0x08540c0a    ; 068d0: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v8, v8, v12 bitop3:0x54
    dd 0x7c8216ff, 0x8000ffff    ; 068dc: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v11
    dd 0x02161a80    ; 068e4: v_cndmask_b32_e32 v11, 0, v13, vcc_lo
    dd 0xbf870001    ; 068e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x3812170a    ; 068ec: v_or_b32_e32 v9, v10, v11
    dd 0xdb7c2260, 0x00000605    ; 068f0: ds_store_b128 v5, v[6:9] offset:8800
    dd 0x8c7e027e    ; 068f8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6580002, 0x02c045e3    ; 068fc: v_or3_b32 v2, v227, s34, 48
    dd 0xbf8704a1    ; 06904: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c98040e    ; 06908: v_cmp_gt_u32_e32 vcc_lo, s14, v2
    dd 0x8c036a04    ; 0690c: s_or_b32 s3, s4, vcc_lo
    dd 0xbe822003    ; 06910: s_and_saveexec_b32 s2, s3
    dd 0xbfa501ef    ; 06914: s_cbranch_execz 495
    dd 0xd6fa0002, 0x02020411    ; 06918: v_mad_nc_u64_u32 v[2:3], s17, v2, 0
    dd 0x8b6a057e    ; 06920: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbf870001    ; 06924: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x00010502    ; 06928: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0xbfa40015    ; 06930: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 06934: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 0693c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x501c0d02    ; 06940: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 06944: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000100e    ; 06948: global_load_b128 v[6:9], v[14:15], off offset:16
    dd 0xee05c07c, 0x0000000a, 0x0000000e    ; 06954: global_load_b128 v[10:13], v[14:15], off
    dd 0xbfc00001    ; 06960: s_wait_loadcnt 0x1
    dd 0xcc29407e, 0x1a020d7e    ; 06964: v_pk_add_f32 v[126:127], v[126:127], v[6:7]
    dd 0xcc294080, 0x1a021180    ; 0696c: v_pk_add_f32 v[128:129], v[128:129], v[8:9]
    dd 0xbfc00000    ; 06974: s_wait_loadcnt 0x0
    dd 0xcc29407c, 0x1a02197c    ; 06978: v_pk_add_f32 v[124:125], v[124:125], v[12:13]
    dd 0xcc29407a, 0x1a02157a    ; 06980: v_pk_add_f32 v[122:123], v[122:123], v[10:11]
    dd 0xbf870111    ; 06988: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100005, 0x0205217a    ; 0698c: v_bfe_u32 v5, v122, 16, 1
    dd 0xd6100006, 0x0205217b    ; 06994: v_bfe_u32 v6, v123, 16, 1
    dd 0xbf870004    ; 0699c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100007, 0x0205217c    ; 069a0: v_bfe_u32 v7, v124, 16, 1
    dd 0xd6100008, 0x0205217d    ; 069a8: v_bfe_u32 v8, v125, 16, 1
    dd 0xd6100009, 0x0205217e    ; 069b0: v_bfe_u32 v9, v126, 16, 1
    dd 0xd6550005, 0x03fe0b7a, 0x00007fff    ; 069b8: v_add3_u32 v5, v122, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d7b, 0x00007fff    ; 069c4: v_add3_u32 v6, v123, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f7c, 0x00007fff    ; 069d0: v_add3_u32 v7, v124, v7, 0x7fff
    dd 0xd6550008, 0x03fe117d, 0x00007fff    ; 069dc: v_add3_u32 v8, v125, v8, 0x7fff
    dd 0xd6550009, 0x03fe137e, 0x00007fff    ; 069e8: v_add3_u32 v9, v126, v9, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 069f4: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704b9    ; 069fc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00050000, 0x0a400605    ; 06a00: v_dual_lshrrev_b32 v5, 16, v5 :: v_dual_bitop2_b32 v10, s0, v6 bitop3:0x40
    dd 0xd610000b, 0x02052180    ; 06a0c: v_bfe_u32 v11, v128, 16, 1
    dd 0xbe8000ff, 0xffff0000    ; 06a14: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00090000, 0x0c400809    ; 06a1c: v_dual_lshrrev_b32 v9, 16, v9 :: v_dual_bitop2_b32 v12, s0, v8 bitop3:0x40
    dd 0xbf870003    ; 06a28: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7c9a0aff, 0x00008000    ; 06a2c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0x320e0e90    ; 06a34: v_lshrrev_b32_e32 v7, 16, v7
    dd 0xd610000d, 0x02052181    ; 06a38: v_bfe_u32 v13, v129, 16, 1
    dd 0xd655000b, 0x03fe1780, 0x00007fff    ; 06a40: v_add3_u32 v11, v128, v11, 0x7fff
    dd 0xd60b0004, 0x0411ffe3, 0x00000110    ; 06a4c: v_mad_u32_u24 v4, v227, 0x110, v4
    dd 0x020a0a80    ; 06a58: v_cndmask_b32_e32 v5, 0, v5, vcc_lo
    dd 0x7c820cff, 0x8000ffff    ; 06a5c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0x020c1480    ; 06a64: v_cndmask_b32_e32 v6, 0, v10, vcc_lo
    dd 0x7c9a0eff, 0x00008000    ; 06a68: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v7
    dd 0xd610000a, 0x0205217f    ; 06a70: v_bfe_u32 v10, v127, 16, 1
    dd 0x020e0e80    ; 06a78: v_cndmask_b32_e32 v7, 0, v7, vcc_lo
    dd 0x7c8210ff, 0x8000ffff    ; 06a7c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v8
    dd 0xbf8704d3    ; 06a84: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xd655000a, 0x03fe157f, 0x00007fff    ; 06a88: v_add3_u32 v10, v127, v10, 0x7fff
    dd 0xcf252080, 0x6a0c0105, 0x06540608    ; 06a94: v_dual_cndmask_b32 v8, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v5, v6 bitop3:0x54
    dd 0x7c9a12ff, 0x00008000    ; 06aa0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v9
    dd 0xd655000c, 0x03fe1b81, 0x00007fff    ; 06aa8: v_add3_u32 v12, v129, v13, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 06ab4: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x000b0000, 0x0d400a0b    ; 06abc: v_dual_lshrrev_b32 v11, 16, v11 :: v_dual_bitop2_b32 v13, s0, v10 bitop3:0x40
    dd 0xcf252080, 0x6a090107, 0x07540809    ; 06ac8: v_dual_cndmask_b32 v9, 0, v9, vcc_lo :: v_dual_bitop2_b32 v7, v7, v8 bitop3:0x54
    dd 0x7c8214ff, 0x8000ffff    ; 06ad4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v10
    dd 0xbe8000ff, 0xffff0000    ; 06adc: s_mov_b32 s0, 0xffff0000
    dd 0xbf870483    ; 06ae4: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a0d0000, 0x0e400c0a    ; 06ae8: v_dual_cndmask_b32 v10, 0, v13, vcc_lo :: v_dual_bitop2_b32 v14, s0, v12 bitop3:0x40
    dd 0x7c9a16ff, 0x00008000    ; 06af4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v11
    dd 0xbf870222    ; 06afc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf252080, 0x6a0b0109, 0x08540a0b    ; 06b00: v_dual_cndmask_b32 v11, 0, v11, vcc_lo :: v_dual_bitop2_b32 v8, v9, v10 bitop3:0x54
    dd 0x7c8218ff, 0x8000ffff    ; 06b0c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v12
    dd 0x02181c80    ; 06b14: v_cndmask_b32_e32 v12, 0, v14, vcc_lo
    dd 0x8b6a057e    ; 06b18: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbf870001    ; 06b1c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x3812190b    ; 06b20: v_or_b32_e32 v9, v11, v12
    dd 0xdb7c3300, 0x00000604    ; 06b24: ds_store_b128 v4, v[6:9] offset:13056
    dd 0xbfa40015    ; 06b2c: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 06b30: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 06b38: s_delay_alu instid0(VALU_DEP_1)
    dd 0x501c0d02    ; 06b3c: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 06b40: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000500e    ; 06b44: global_load_b128 v[6:9], v[14:15], off offset:80
    dd 0xee05c07c, 0x0000000a, 0x0000400e    ; 06b50: global_load_b128 v[10:13], v[14:15], off offset:64
    dd 0xbfc00001    ; 06b5c: s_wait_loadcnt 0x1
    dd 0xcc294076, 0x1a020d76    ; 06b60: v_pk_add_f32 v[118:119], v[118:119], v[6:7]
    dd 0xcc294078, 0x1a021178    ; 06b68: v_pk_add_f32 v[120:121], v[120:121], v[8:9]
    dd 0xbfc00000    ; 06b70: s_wait_loadcnt 0x0
    dd 0xcc294074, 0x1a021974    ; 06b74: v_pk_add_f32 v[116:117], v[116:117], v[12:13]
    dd 0xcc294072, 0x1a021572    ; 06b7c: v_pk_add_f32 v[114:115], v[114:115], v[10:11]
    dd 0xbf870111    ; 06b84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100005, 0x02052172    ; 06b88: v_bfe_u32 v5, v114, 16, 1
    dd 0xd6100006, 0x02052173    ; 06b90: v_bfe_u32 v6, v115, 16, 1
    dd 0xbf870004    ; 06b98: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100007, 0x02052174    ; 06b9c: v_bfe_u32 v7, v116, 16, 1
    dd 0xd6100008, 0x02052175    ; 06ba4: v_bfe_u32 v8, v117, 16, 1
    dd 0xd6100009, 0x02052176    ; 06bac: v_bfe_u32 v9, v118, 16, 1
    dd 0xd6550005, 0x03fe0b72, 0x00007fff    ; 06bb4: v_add3_u32 v5, v114, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d73, 0x00007fff    ; 06bc0: v_add3_u32 v6, v115, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f74, 0x00007fff    ; 06bcc: v_add3_u32 v7, v116, v7, 0x7fff
    dd 0xd6550008, 0x03fe1175, 0x00007fff    ; 06bd8: v_add3_u32 v8, v117, v8, 0x7fff
    dd 0xd6550009, 0x03fe1376, 0x00007fff    ; 06be4: v_add3_u32 v9, v118, v9, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 06bf0: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704b9    ; 06bf8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00050000, 0x0a400605    ; 06bfc: v_dual_lshrrev_b32 v5, 16, v5 :: v_dual_bitop2_b32 v10, s0, v6 bitop3:0x40
    dd 0xd610000b, 0x02052178    ; 06c08: v_bfe_u32 v11, v120, 16, 1
    dd 0xbe8000ff, 0xffff0000    ; 06c10: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00090000, 0x0c400809    ; 06c18: v_dual_lshrrev_b32 v9, 16, v9 :: v_dual_bitop2_b32 v12, s0, v8 bitop3:0x40
    dd 0xbf870003    ; 06c24: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7c9a0aff, 0x00008000    ; 06c28: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0x320e0e90    ; 06c30: v_lshrrev_b32_e32 v7, 16, v7
    dd 0xd610000d, 0x02052179    ; 06c34: v_bfe_u32 v13, v121, 16, 1
    dd 0xd655000b, 0x03fe1778, 0x00007fff    ; 06c3c: v_add3_u32 v11, v120, v11, 0x7fff
    dd 0x020a0a80    ; 06c48: v_cndmask_b32_e32 v5, 0, v5, vcc_lo
    dd 0x7c820cff, 0x8000ffff    ; 06c4c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0x020c1480    ; 06c54: v_cndmask_b32_e32 v6, 0, v10, vcc_lo
    dd 0x7c9a0eff, 0x00008000    ; 06c58: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v7
    dd 0xd610000a, 0x02052177    ; 06c60: v_bfe_u32 v10, v119, 16, 1
    dd 0x020e0e80    ; 06c68: v_cndmask_b32_e32 v7, 0, v7, vcc_lo
    dd 0x7c8210ff, 0x8000ffff    ; 06c6c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v8
    dd 0xbf8704d3    ; 06c74: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xd655000a, 0x03fe1577, 0x00007fff    ; 06c78: v_add3_u32 v10, v119, v10, 0x7fff
    dd 0xcf252080, 0x6a0c0105, 0x06540608    ; 06c84: v_dual_cndmask_b32 v8, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v5, v6 bitop3:0x54
    dd 0x7c9a12ff, 0x00008000    ; 06c90: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v9
    dd 0xd655000c, 0x03fe1b79, 0x00007fff    ; 06c98: v_add3_u32 v12, v121, v13, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 06ca4: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x000b0000, 0x0d400a0b    ; 06cac: v_dual_lshrrev_b32 v11, 16, v11 :: v_dual_bitop2_b32 v13, s0, v10 bitop3:0x40
    dd 0xcf252080, 0x6a090107, 0x07540809    ; 06cb8: v_dual_cndmask_b32 v9, 0, v9, vcc_lo :: v_dual_bitop2_b32 v7, v7, v8 bitop3:0x54
    dd 0x7c8214ff, 0x8000ffff    ; 06cc4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v10
    dd 0xbe8000ff, 0xffff0000    ; 06ccc: s_mov_b32 s0, 0xffff0000
    dd 0xbf870483    ; 06cd4: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a0d0000, 0x0e400c0a    ; 06cd8: v_dual_cndmask_b32 v10, 0, v13, vcc_lo :: v_dual_bitop2_b32 v14, s0, v12 bitop3:0x40
    dd 0x7c9a16ff, 0x00008000    ; 06ce4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v11
    dd 0xbf870222    ; 06cec: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf252080, 0x6a0b0109, 0x08540a0b    ; 06cf0: v_dual_cndmask_b32 v11, 0, v11, vcc_lo :: v_dual_bitop2_b32 v8, v9, v10 bitop3:0x54
    dd 0x7c8218ff, 0x8000ffff    ; 06cfc: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v12
    dd 0x02181c80    ; 06d04: v_cndmask_b32_e32 v12, 0, v14, vcc_lo
    dd 0x8b6a057e    ; 06d08: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbf870001    ; 06d0c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x3812190b    ; 06d10: v_or_b32_e32 v9, v11, v12
    dd 0xdb7c3320, 0x00000604    ; 06d14: ds_store_b128 v4, v[6:9] offset:13088
    dd 0xbfa40015    ; 06d1c: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 06d20: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 06d28: s_delay_alu instid0(VALU_DEP_1)
    dd 0x501c0d02    ; 06d2c: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 06d30: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000900e    ; 06d34: global_load_b128 v[6:9], v[14:15], off offset:144
    dd 0xee05c07c, 0x0000000a, 0x0000800e    ; 06d40: global_load_b128 v[10:13], v[14:15], off offset:128
    dd 0xbfc00001    ; 06d4c: s_wait_loadcnt 0x1
    dd 0xcc29406e, 0x1a020d6e    ; 06d50: v_pk_add_f32 v[110:111], v[110:111], v[6:7]
    dd 0xcc294070, 0x1a021170    ; 06d58: v_pk_add_f32 v[112:113], v[112:113], v[8:9]
    dd 0xbfc00000    ; 06d60: s_wait_loadcnt 0x0
    dd 0xcc29406c, 0x1a02196c    ; 06d64: v_pk_add_f32 v[108:109], v[108:109], v[12:13]
    dd 0xcc29406a, 0x1a02156a    ; 06d6c: v_pk_add_f32 v[106:107], v[106:107], v[10:11]
    dd 0xbf870111    ; 06d74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100005, 0x0205216a    ; 06d78: v_bfe_u32 v5, v106, 16, 1
    dd 0xd6100006, 0x0205216b    ; 06d80: v_bfe_u32 v6, v107, 16, 1
    dd 0xbf870004    ; 06d88: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100007, 0x0205216c    ; 06d8c: v_bfe_u32 v7, v108, 16, 1
    dd 0xd6100008, 0x0205216d    ; 06d94: v_bfe_u32 v8, v109, 16, 1
    dd 0xd6100009, 0x0205216e    ; 06d9c: v_bfe_u32 v9, v110, 16, 1
    dd 0xd6550005, 0x03fe0b6a, 0x00007fff    ; 06da4: v_add3_u32 v5, v106, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d6b, 0x00007fff    ; 06db0: v_add3_u32 v6, v107, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f6c, 0x00007fff    ; 06dbc: v_add3_u32 v7, v108, v7, 0x7fff
    dd 0xd6550008, 0x03fe116d, 0x00007fff    ; 06dc8: v_add3_u32 v8, v109, v8, 0x7fff
    dd 0xd6550009, 0x03fe136e, 0x00007fff    ; 06dd4: v_add3_u32 v9, v110, v9, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 06de0: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704b9    ; 06de8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00050000, 0x0a400605    ; 06dec: v_dual_lshrrev_b32 v5, 16, v5 :: v_dual_bitop2_b32 v10, s0, v6 bitop3:0x40
    dd 0xd610000b, 0x02052170    ; 06df8: v_bfe_u32 v11, v112, 16, 1
    dd 0xbe8000ff, 0xffff0000    ; 06e00: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00090000, 0x0c400809    ; 06e08: v_dual_lshrrev_b32 v9, 16, v9 :: v_dual_bitop2_b32 v12, s0, v8 bitop3:0x40
    dd 0xbf870003    ; 06e14: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7c9a0aff, 0x00008000    ; 06e18: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0x320e0e90    ; 06e20: v_lshrrev_b32_e32 v7, 16, v7
    dd 0xd610000d, 0x02052171    ; 06e24: v_bfe_u32 v13, v113, 16, 1
    dd 0xd655000b, 0x03fe1770, 0x00007fff    ; 06e2c: v_add3_u32 v11, v112, v11, 0x7fff
    dd 0x020a0a80    ; 06e38: v_cndmask_b32_e32 v5, 0, v5, vcc_lo
    dd 0x7c820cff, 0x8000ffff    ; 06e3c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0x020c1480    ; 06e44: v_cndmask_b32_e32 v6, 0, v10, vcc_lo
    dd 0x7c9a0eff, 0x00008000    ; 06e48: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v7
    dd 0xd610000a, 0x0205216f    ; 06e50: v_bfe_u32 v10, v111, 16, 1
    dd 0x020e0e80    ; 06e58: v_cndmask_b32_e32 v7, 0, v7, vcc_lo
    dd 0x7c8210ff, 0x8000ffff    ; 06e5c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v8
    dd 0xbf8704d3    ; 06e64: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xd655000a, 0x03fe156f, 0x00007fff    ; 06e68: v_add3_u32 v10, v111, v10, 0x7fff
    dd 0xcf252080, 0x6a0c0105, 0x06540608    ; 06e74: v_dual_cndmask_b32 v8, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v5, v6 bitop3:0x54
    dd 0x7c9a12ff, 0x00008000    ; 06e80: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v9
    dd 0xd655000c, 0x03fe1b71, 0x00007fff    ; 06e88: v_add3_u32 v12, v113, v13, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 06e94: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x000b0000, 0x0d400a0b    ; 06e9c: v_dual_lshrrev_b32 v11, 16, v11 :: v_dual_bitop2_b32 v13, s0, v10 bitop3:0x40
    dd 0xcf252080, 0x6a090107, 0x07540809    ; 06ea8: v_dual_cndmask_b32 v9, 0, v9, vcc_lo :: v_dual_bitop2_b32 v7, v7, v8 bitop3:0x54
    dd 0x7c8214ff, 0x8000ffff    ; 06eb4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v10
    dd 0xbe8000ff, 0xffff0000    ; 06ebc: s_mov_b32 s0, 0xffff0000
    dd 0xbf870483    ; 06ec4: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a0d0000, 0x0e400c0a    ; 06ec8: v_dual_cndmask_b32 v10, 0, v13, vcc_lo :: v_dual_bitop2_b32 v14, s0, v12 bitop3:0x40
    dd 0x7c9a16ff, 0x00008000    ; 06ed4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v11
    dd 0xbf870222    ; 06edc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf252080, 0x6a0b0109, 0x08540a0b    ; 06ee0: v_dual_cndmask_b32 v11, 0, v11, vcc_lo :: v_dual_bitop2_b32 v8, v9, v10 bitop3:0x54
    dd 0x7c8218ff, 0x8000ffff    ; 06eec: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v12
    dd 0x02181c80    ; 06ef4: v_cndmask_b32_e32 v12, 0, v14, vcc_lo
    dd 0x8b6a057e    ; 06ef8: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbf870001    ; 06efc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x3812190b    ; 06f00: v_or_b32_e32 v9, v11, v12
    dd 0xdb7c3340, 0x00000604    ; 06f04: ds_store_b128 v4, v[6:9] offset:13120
    dd 0xbfa40015    ; 06f0c: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 06f10: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 06f18: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040d02    ; 06f1c: v_add_nc_u64_e32 v[2:3], v[2:3], v[6:7]
    dd 0xbf850001    ; 06f20: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000d002    ; 06f24: global_load_b128 v[6:9], v[2:3], off offset:208
    dd 0xee05c07c, 0x0000000a, 0x0000c002    ; 06f30: global_load_b128 v[10:13], v[2:3], off offset:192
    dd 0xbfc00001    ; 06f3c: s_wait_loadcnt 0x1
    dd 0xcc294066, 0x1a020d66    ; 06f40: v_pk_add_f32 v[102:103], v[102:103], v[6:7]
    dd 0xcc294068, 0x1a021168    ; 06f48: v_pk_add_f32 v[104:105], v[104:105], v[8:9]
    dd 0xbfc00000    ; 06f50: s_wait_loadcnt 0x0
    dd 0xcc294064, 0x1a021964    ; 06f54: v_pk_add_f32 v[100:101], v[100:101], v[12:13]
    dd 0xcc294062, 0x1a021562    ; 06f5c: v_pk_add_f32 v[98:99], v[98:99], v[10:11]
    dd 0xbf870111    ; 06f64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100001, 0x02052162    ; 06f68: v_bfe_u32 v1, v98, 16, 1
    dd 0xd6100002, 0x02052163    ; 06f70: v_bfe_u32 v2, v99, 16, 1
    dd 0xbf870004    ; 06f78: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100003, 0x02052164    ; 06f7c: v_bfe_u32 v3, v100, 16, 1
    dd 0xd6100005, 0x02052165    ; 06f84: v_bfe_u32 v5, v101, 16, 1
    dd 0xd6100006, 0x02052166    ; 06f8c: v_bfe_u32 v6, v102, 16, 1
    dd 0xd6550001, 0x03fe0362, 0x00007fff    ; 06f94: v_add3_u32 v1, v98, v1, 0x7fff
    dd 0xd6550002, 0x03fe0563, 0x00007fff    ; 06fa0: v_add3_u32 v2, v99, v2, 0x7fff
    dd 0xd6550003, 0x03fe0764, 0x00007fff    ; 06fac: v_add3_u32 v3, v100, v3, 0x7fff
    dd 0xd6550005, 0x03fe0b65, 0x00007fff    ; 06fb8: v_add3_u32 v5, v101, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d66, 0x00007fff    ; 06fc4: v_add3_u32 v6, v102, v6, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 06fd0: s_mov_b32 s0, 0xffff0000
    dd 0xbf870249    ; 06fd8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf552090, 0x00010000, 0x07400201    ; 06fdc: v_dual_lshrrev_b32 v1, 16, v1 :: v_dual_bitop2_b32 v7, s0, v2 bitop3:0x40
    dd 0xd6100008, 0x02052168    ; 06fe8: v_bfe_u32 v8, v104, 16, 1
    dd 0xd610000a, 0x02052169    ; 06ff0: v_bfe_u32 v10, v105, 16, 1
    dd 0x36120aff, 0xffff0000    ; 06ff8: v_and_b32_e32 v9, 0xffff0000, v5
    dd 0x7c9a02ff, 0x00008000    ; 07000: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v1
    dd 0x32060690    ; 07008: v_lshrrev_b32_e32 v3, 16, v3
    dd 0xd6550008, 0x03fe1168, 0x00007fff    ; 0700c: v_add3_u32 v8, v104, v8, 0x7fff
    dd 0xca6a0280, 0x01060c90    ; 07018: v_dual_cndmask_b32 v1, 0, v1 :: v_dual_lshrrev_b32 v6, 16, v6
    dd 0x7c8204ff, 0x8000ffff    ; 07020: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v2
    dd 0x02040e80    ; 07028: v_cndmask_b32_e32 v2, 0, v7, vcc_lo
    dd 0x7c9a06ff, 0x00008000    ; 0702c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v3
    dd 0xd6100007, 0x02052167    ; 07034: v_bfe_u32 v7, v103, 16, 1
    dd 0x02060680    ; 0703c: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 07040: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xbf870243    ; 07048: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xd6550007, 0x03fe0f67, 0x00007fff    ; 0704c: v_add3_u32 v7, v103, v7, 0x7fff
    dd 0x020a1280    ; 07058: v_cndmask_b32_e32 v5, 0, v9, vcc_lo
    dd 0x7c9a0cff, 0x00008000    ; 0705c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xd6550009, 0x03fe1569, 0x00007fff    ; 07064: v_add3_u32 v9, v105, v10, 0x7fff
    dd 0x36140eff, 0xffff0000    ; 07070: v_and_b32_e32 v10, 0xffff0000, v7
    dd 0xca6a0c80, 0x0b081090    ; 07078: v_dual_cndmask_b32 v11, 0, v6 :: v_dual_lshrrev_b32 v8, 16, v8
    dd 0x7c820eff, 0x8000ffff    ; 07080: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xbf870214    ; 07088: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x360c12ff, 0xffff0000    ; 0708c: v_and_b32_e32 v6, 0xffff0000, v9
    dd 0xcf252080, 0x6a0a0103, 0x0754050a    ; 07094: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v7, v3, v5 bitop3:0x54
    dd 0xbf870234    ; 070a0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x7c9a10ff, 0x00008000    ; 070a4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0x02181080    ; 070ac: v_cndmask_b32_e32 v12, 0, v8, vcc_lo
    dd 0x7c8212ff, 0x8000ffff    ; 070b0: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x3810150b    ; 070b8: v_or_b32_e32 v8, v11, v10
    dd 0x02120c80    ; 070bc: v_cndmask_b32_e32 v9, 0, v6, vcc_lo
    dd 0x380c0501    ; 070c0: v_or_b32_e32 v6, v1, v2
    dd 0xbf870002    ; 070c4: s_delay_alu instid0(VALU_DEP_2)
    dd 0x3812130c    ; 070c8: v_or_b32_e32 v9, v12, v9
    dd 0xdb7c3360, 0x00000604    ; 070cc: ds_store_b128 v4, v[6:9] offset:13152
    dd 0x8c7e027e    ; 070d4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6560002, 0x004907e8    ; 070d8: v_lshl_or_b32 v2, v232, 3, s18
    dd 0xca2a0080, 0x030e0084    ; 070e0: v_dual_mov_b32 v3, 0 :: v_dual_lshrrev_b32 v14, 4, v0
    dd 0xbfc60000    ; 070e8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 070ec: s_barrier_signal -1
    dd 0xbe810080    ; 070f0: s_mov_b32 s1, 0
    dd 0xbf8704a1    ; 070f4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd6fa0002, 0x0408840f    ; 070f8: v_mad_nc_u64_u32 v[2:3], s15, s66, v[2:3]
    dd 0xbe80002f    ; 07100: s_mov_b32 s0, s47
    dd 0x84808100    ; 07104: s_lshl_b64 s[0:1], s[0:1], 1
    dd 0xbf02802e    ; 07108: s_cmp_gt_i32 s46, 0
    dd 0x980680c1    ; 0710c: s_cselect_b32 s6, -1, 0
    dd 0xbf02812e    ; 07110: s_cmp_gt_i32 s46, 1
    dd 0xbf870151    ; 07114: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_2)
    dd 0x3e000481    ; 07118: v_lshlrev_b64_e32 v[0:1], 1, v[2:3]
    dd 0x3005d084    ; 0711c: v_lshlrev_b32_e32 v2, 4, v232
    dd 0x980580c1    ; 07120: s_cselect_b32 s5, -1, 0
    dd 0xbf02822e    ; 07124: s_cmp_gt_i32 s46, 2
    dd 0x980380c1    ; 07128: s_cselect_b32 s3, -1, 0
    dd 0x50140024    ; 0712c: v_add_nc_u64_e32 v[10:11], s[36:37], v[0:1]
    dd 0x50100026    ; 07130: v_add_nc_u64_e32 v[8:9], s[38:39], v[0:1]
    dd 0x500c0028    ; 07134: v_add_nc_u64_e32 v[6:7], s[40:41], v[0:1]
    dd 0x5008002a    ; 07138: v_add_nc_u64_e32 v[4:5], s[42:43], v[0:1]
    dd 0xd60b000f, 0x0409ff0e, 0x00000110    ; 0713c: v_mad_u32_u24 v15, v14, 0x110, v2
    dd 0xbf02832e    ; 07148: s_cmp_gt_i32 s46, 3
    dd 0xbf94ffff    ; 0714c: s_barrier_wait 0xffff
    dd 0x980280c1    ; 07150: s_cselect_b32 s2, -1, 0
    dd 0x8b6a047e    ; 07154: s_and_b32 vcc_lo, exec_lo, s4
    dd 0xbfa30585    ; 07158: s_cbranch_vccz 1413
    dd 0x38201c22    ; 0715c: v_or_b32_e32 v16, s34, v14
    dd 0xdbfc0000, 0x0000000f    ; 07160: ds_load_b128 v[0:3], v15
    dd 0x8b6a067e    ; 07168: s_and_b32 vcc_lo, exec_lo, s6
    dd 0xd6fa000c, 0x02022000    ; 0716c: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 07174: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 07178: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa30006    ; 07180: s_cbranch_vccz 6
    dd 0xbf870001    ; 07184: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 07188: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 0718c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 07190: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e05    ; 0719c: s_and_b32 s4, s5, exec_lo
    dd 0xbfa20a14    ; 071a0: s_cbranch_scc1 2580
    dd 0x8b047e03    ; 071a4: s_and_b32 s4, s3, exec_lo
    dd 0xbfa20a1a    ; 071a8: s_cbranch_scc1 2586
    dd 0x8b047e02    ; 071ac: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 071b0: s_cbranch_scc0 5
    dd 0x5018090c    ; 071b4: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 071b8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 071bc: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xd6550010, 0x0220450e    ; 071c8: v_add3_u32 v16, v14, s34, 8
    dd 0xbfc60000    ; 071d0: s_wait_dscnt 0x0
    dd 0xdbfc0880, 0x0000000f    ; 071d4: ds_load_b128 v[0:3], v15 offset:2176
    dd 0x8b04067e    ; 071dc: s_and_b32 s4, exec_lo, s6
    dd 0xd6fa000c, 0x02022000    ; 071e0: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 071e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 071ec: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 071f4: s_cbranch_scc0 6
    dd 0xbf870001    ; 071f8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 071fc: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 07200: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 07204: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e05    ; 07210: s_and_b32 s4, s5, exec_lo
    dd 0xbfa20a08    ; 07214: s_cbranch_scc1 2568
    dd 0x8b047e03    ; 07218: s_and_b32 s4, s3, exec_lo
    dd 0xbfa20a0e    ; 0721c: s_cbranch_scc1 2574
    dd 0x8b047e02    ; 07220: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 07224: s_cbranch_scc0 5
    dd 0x5018090c    ; 07228: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 0722c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 07230: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xd6550010, 0x0240450e    ; 0723c: v_add3_u32 v16, v14, s34, 16
    dd 0xbfc60000    ; 07244: s_wait_dscnt 0x0
    dd 0xdbfc1100, 0x0000000f    ; 07248: ds_load_b128 v[0:3], v15 offset:4352
    dd 0x8b04067e    ; 07250: s_and_b32 s4, exec_lo, s6
    dd 0xd6fa000c, 0x02022000    ; 07254: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 0725c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 07260: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 07268: s_cbranch_scc0 6
    dd 0xbf870001    ; 0726c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 07270: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 07274: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 07278: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e05    ; 07284: s_and_b32 s4, s5, exec_lo
    dd 0xbfa209fc    ; 07288: s_cbranch_scc1 2556
    dd 0x8b047e03    ; 0728c: s_and_b32 s4, s3, exec_lo
    dd 0xbfa20a02    ; 07290: s_cbranch_scc1 2562
    dd 0x8b047e02    ; 07294: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 07298: s_cbranch_scc0 5
    dd 0x5018090c    ; 0729c: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 072a0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 072a4: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xd6550010, 0x0260450e    ; 072b0: v_add3_u32 v16, v14, s34, 24
    dd 0xbfc60000    ; 072b8: s_wait_dscnt 0x0
    dd 0xdbfc1980, 0x0000000f    ; 072bc: ds_load_b128 v[0:3], v15 offset:6528
    dd 0x8b04067e    ; 072c4: s_and_b32 s4, exec_lo, s6
    dd 0xd6fa000c, 0x02022000    ; 072c8: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 072d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 072d4: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 072dc: s_cbranch_scc0 6
    dd 0xbf870001    ; 072e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 072e4: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 072e8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 072ec: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e05    ; 072f8: s_and_b32 s4, s5, exec_lo
    dd 0xbfa209f0    ; 072fc: s_cbranch_scc1 2544
    dd 0x8b047e03    ; 07300: s_and_b32 s4, s3, exec_lo
    dd 0xbfa209f6    ; 07304: s_cbranch_scc1 2550
    dd 0x8b047e02    ; 07308: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 0730c: s_cbranch_scc0 5
    dd 0x5018090c    ; 07310: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 07314: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 07318: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xd6550010, 0x0280450e    ; 07324: v_add3_u32 v16, v14, s34, 32
    dd 0xbfc60000    ; 0732c: s_wait_dscnt 0x0
    dd 0xdbfc2200, 0x0000000f    ; 07330: ds_load_b128 v[0:3], v15 offset:8704
    dd 0x8b04067e    ; 07338: s_and_b32 s4, exec_lo, s6
    dd 0xd6fa000c, 0x02022000    ; 0733c: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 07344: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 07348: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 07350: s_cbranch_scc0 6
    dd 0xbf870001    ; 07354: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 07358: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 0735c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 07360: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e05    ; 0736c: s_and_b32 s4, s5, exec_lo
    dd 0xbfa209e4    ; 07370: s_cbranch_scc1 2532
    dd 0x8b047e03    ; 07374: s_and_b32 s4, s3, exec_lo
    dd 0xbfa209ea    ; 07378: s_cbranch_scc1 2538
    dd 0x8b047e02    ; 0737c: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 07380: s_cbranch_scc0 5
    dd 0x5018090c    ; 07384: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 07388: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 0738c: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xd6550010, 0x02a0450e    ; 07398: v_add3_u32 v16, v14, s34, 40
    dd 0xbfc60000    ; 073a0: s_wait_dscnt 0x0
    dd 0xdbfc2a80, 0x0000000f    ; 073a4: ds_load_b128 v[0:3], v15 offset:10880
    dd 0x8b04067e    ; 073ac: s_and_b32 s4, exec_lo, s6
    dd 0xd6fa000c, 0x02022000    ; 073b0: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 073b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 073bc: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 073c4: s_cbranch_scc0 6
    dd 0xbf870001    ; 073c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 073cc: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 073d0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 073d4: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e05    ; 073e0: s_and_b32 s4, s5, exec_lo
    dd 0xbfa209d8    ; 073e4: s_cbranch_scc1 2520
    dd 0x8b047e03    ; 073e8: s_and_b32 s4, s3, exec_lo
    dd 0xbfa209de    ; 073ec: s_cbranch_scc1 2526
    dd 0x8b047e02    ; 073f0: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 073f4: s_cbranch_scc0 5
    dd 0x5018090c    ; 073f8: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 073fc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 07400: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xd6550010, 0x02c0450e    ; 0740c: v_add3_u32 v16, v14, s34, 48
    dd 0xbfc60000    ; 07414: s_wait_dscnt 0x0
    dd 0xdbfc3300, 0x0000000f    ; 07418: ds_load_b128 v[0:3], v15 offset:13056
    dd 0x8b04067e    ; 07420: s_and_b32 s4, exec_lo, s6
    dd 0xd6fa000c, 0x02022000    ; 07424: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 0742c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 07430: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 07438: s_cbranch_scc0 6
    dd 0xbf870001    ; 0743c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 07440: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 07444: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 07448: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e05    ; 07454: s_and_b32 s4, s5, exec_lo
    dd 0xbfa209cc    ; 07458: s_cbranch_scc1 2508
    dd 0x8b047e03    ; 0745c: s_and_b32 s4, s3, exec_lo
    dd 0xbfa209d2    ; 07460: s_cbranch_scc1 2514
    dd 0x8b047e02    ; 07464: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 07468: s_cbranch_scc0 5
    dd 0x5018090c    ; 0746c: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 07470: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 07474: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xd6550010, 0x02e0450e    ; 07480: v_add3_u32 v16, v14, s34, 56
    dd 0xbfc60000    ; 07488: s_wait_dscnt 0x0
    dd 0xdbfc3b80, 0x0000000f    ; 0748c: ds_load_b128 v[0:3], v15 offset:15232
    dd 0x8b04067e    ; 07494: s_and_b32 s4, exec_lo, s6
    dd 0xd6fa000c, 0x02022000    ; 07498: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 074a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 074a4: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 074ac: s_cbranch_scc0 6
    dd 0xbf870001    ; 074b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 074b4: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 074b8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 074bc: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e05    ; 074c8: s_and_b32 s4, s5, exec_lo
    dd 0xbfa209c0    ; 074cc: s_cbranch_scc1 2496
    dd 0x8b047e03    ; 074d0: s_and_b32 s4, s3, exec_lo
    dd 0xbfa209c6    ; 074d4: s_cbranch_scc1 2502
    dd 0x8b047e02    ; 074d8: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 074dc: s_cbranch_scc0 5
    dd 0x5018090c    ; 074e0: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 074e4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 074e8: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xd6580010, 0x0300450e    ; 074f4: v_or3_b32 v16, v14, s34, 64
    dd 0xbfc60000    ; 074fc: s_wait_dscnt 0x0
    dd 0xdbfc4400, 0x0000000f    ; 07500: ds_load_b128 v[0:3], v15 offset:17408
    dd 0x8b04067e    ; 07508: s_and_b32 s4, exec_lo, s6
    dd 0xd6fa000c, 0x02022000    ; 0750c: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 07514: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 07518: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 07520: s_cbranch_scc0 6
    dd 0xbf870001    ; 07524: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 07528: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 0752c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 07530: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e05    ; 0753c: s_and_b32 s4, s5, exec_lo
    dd 0xbfa209b4    ; 07540: s_cbranch_scc1 2484
    dd 0x8b047e03    ; 07544: s_and_b32 s4, s3, exec_lo
    dd 0xbfa209ba    ; 07548: s_cbranch_scc1 2490
    dd 0x8b047e02    ; 0754c: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 07550: s_cbranch_scc0 5
    dd 0x5018090c    ; 07554: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 07558: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 0755c: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xd6550010, 0x03fc450e, 0x00000048    ; 07568: v_add3_u32 v16, v14, s34, 0x48
    dd 0xbfc60000    ; 07574: s_wait_dscnt 0x0
    dd 0xdbfc4c80, 0x0000000f    ; 07578: ds_load_b128 v[0:3], v15 offset:19584
    dd 0x8b04067e    ; 07580: s_and_b32 s4, exec_lo, s6
    dd 0xd6fa000c, 0x02022000    ; 07584: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 0758c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 07590: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 07598: s_cbranch_scc0 6
    dd 0xbf870001    ; 0759c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 075a0: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 075a4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 075a8: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e05    ; 075b4: s_and_b32 s4, s5, exec_lo
    dd 0xbfa209a7    ; 075b8: s_cbranch_scc1 2471
    dd 0x8b047e03    ; 075bc: s_and_b32 s4, s3, exec_lo
    dd 0xbfa209ad    ; 075c0: s_cbranch_scc1 2477
    dd 0x8b047e02    ; 075c4: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 075c8: s_cbranch_scc0 5
    dd 0x5018090c    ; 075cc: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 075d0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 075d4: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xd6550010, 0x03fc450e, 0x00000050    ; 075e0: v_add3_u32 v16, v14, s34, 0x50
    dd 0xbfc60000    ; 075ec: s_wait_dscnt 0x0
    dd 0xdbfc5500, 0x0000000f    ; 075f0: ds_load_b128 v[0:3], v15 offset:21760
    dd 0x8b04067e    ; 075f8: s_and_b32 s4, exec_lo, s6
    dd 0xd6fa000c, 0x02022000    ; 075fc: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 07604: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 07608: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 07610: s_cbranch_scc0 6
    dd 0xbf870001    ; 07614: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 07618: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 0761c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 07620: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e05    ; 0762c: s_and_b32 s4, s5, exec_lo
    dd 0xbfa2099a    ; 07630: s_cbranch_scc1 2458
    dd 0x8b047e03    ; 07634: s_and_b32 s4, s3, exec_lo
    dd 0xbfa209a0    ; 07638: s_cbranch_scc1 2464
    dd 0x8b047e02    ; 0763c: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 07640: s_cbranch_scc0 5
    dd 0x5018090c    ; 07644: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 07648: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 0764c: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xd6550010, 0x03fc450e, 0x00000058    ; 07658: v_add3_u32 v16, v14, s34, 0x58
    dd 0xbfc60000    ; 07664: s_wait_dscnt 0x0
    dd 0xdbfc5d80, 0x0000000f    ; 07668: ds_load_b128 v[0:3], v15 offset:23936
    dd 0x8b04067e    ; 07670: s_and_b32 s4, exec_lo, s6
    dd 0xd6fa000c, 0x02022000    ; 07674: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 0767c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 07680: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 07688: s_cbranch_scc0 6
    dd 0xbf870001    ; 0768c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 07690: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 07694: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 07698: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e05    ; 076a4: s_and_b32 s4, s5, exec_lo
    dd 0xbfa2098d    ; 076a8: s_cbranch_scc1 2445
    dd 0x8b047e03    ; 076ac: s_and_b32 s4, s3, exec_lo
    dd 0xbfa20993    ; 076b0: s_cbranch_scc1 2451
    dd 0x8b047e02    ; 076b4: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 076b8: s_cbranch_scc0 5
    dd 0x5018090c    ; 076bc: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 076c0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 076c4: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xd6550010, 0x03fc450e, 0x00000060    ; 076d0: v_add3_u32 v16, v14, s34, 0x60
    dd 0xbfc60000    ; 076dc: s_wait_dscnt 0x0
    dd 0xdbfc6600, 0x0000000f    ; 076e0: ds_load_b128 v[0:3], v15 offset:26112
    dd 0x8b04067e    ; 076e8: s_and_b32 s4, exec_lo, s6
    dd 0xd6fa000c, 0x02022000    ; 076ec: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 076f4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 076f8: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 07700: s_cbranch_scc0 6
    dd 0xbf870001    ; 07704: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 07708: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 0770c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 07710: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e05    ; 0771c: s_and_b32 s4, s5, exec_lo
    dd 0xbfa20980    ; 07720: s_cbranch_scc1 2432
    dd 0x8b047e03    ; 07724: s_and_b32 s4, s3, exec_lo
    dd 0xbfa20986    ; 07728: s_cbranch_scc1 2438
    dd 0x8b047e02    ; 0772c: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 07730: s_cbranch_scc0 5
    dd 0x5018090c    ; 07734: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 07738: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 0773c: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xd6550010, 0x03fc450e, 0x00000068    ; 07748: v_add3_u32 v16, v14, s34, 0x68
    dd 0xbfc60000    ; 07754: s_wait_dscnt 0x0
    dd 0xdbfc6e80, 0x0000000f    ; 07758: ds_load_b128 v[0:3], v15 offset:28288
    dd 0x8b04067e    ; 07760: s_and_b32 s4, exec_lo, s6
    dd 0xd6fa000c, 0x02022000    ; 07764: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 0776c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 07770: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 07778: s_cbranch_scc0 6
    dd 0xbf870001    ; 0777c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 07780: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 07784: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 07788: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e05    ; 07794: s_and_b32 s4, s5, exec_lo
    dd 0xbfa20973    ; 07798: s_cbranch_scc1 2419
    dd 0x8b047e03    ; 0779c: s_and_b32 s4, s3, exec_lo
    dd 0xbfa20979    ; 077a0: s_cbranch_scc1 2425
    dd 0x8b047e02    ; 077a4: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 077a8: s_cbranch_scc0 5
    dd 0x5018090c    ; 077ac: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 077b0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 077b4: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xd6550010, 0x03fc450e, 0x00000070    ; 077c0: v_add3_u32 v16, v14, s34, 0x70
    dd 0xbfc60000    ; 077cc: s_wait_dscnt 0x0
    dd 0xdbfc7700, 0x0000000f    ; 077d0: ds_load_b128 v[0:3], v15 offset:30464
    dd 0x8b04067e    ; 077d8: s_and_b32 s4, exec_lo, s6
    dd 0xd6fa000c, 0x02022000    ; 077dc: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 077e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 077e8: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 077f0: s_cbranch_scc0 6
    dd 0xbf870001    ; 077f4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 077f8: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 077fc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 07800: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e05    ; 0780c: s_and_b32 s4, s5, exec_lo
    dd 0xbfa20966    ; 07810: s_cbranch_scc1 2406
    dd 0x8b047e03    ; 07814: s_and_b32 s4, s3, exec_lo
    dd 0xbfa2096c    ; 07818: s_cbranch_scc1 2412
    dd 0x8b047e02    ; 0781c: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 07820: s_cbranch_scc0 5
    dd 0x5018090c    ; 07824: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 07828: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 0782c: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xd655000e, 0x03fc450e, 0x00000078    ; 07838: v_add3_u32 v14, v14, s34, 0x78
    dd 0xbfc60000    ; 07844: s_wait_dscnt 0x0
    dd 0xdbfc7f80, 0x0000000f    ; 07848: ds_load_b128 v[0:3], v15 offset:32640
    dd 0xd6fa000c, 0x02021c00    ; 07850: v_mad_nc_u64_u32 v[12:13], s0, v14, 0
    dd 0x8b00067e    ; 07858: s_and_b32 s0, exec_lo, s6
    dd 0xbf870001    ; 0785c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04361c01    ; 07860: v_mad_u32 v13, s1, v14, v13
    dd 0xbfa10006    ; 07868: s_cbranch_scc0 6
    dd 0xbf870001    ; 0786c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5014150c    ; 07870: v_add_nc_u64_e32 v[10:11], v[12:13], v[10:11]
    dd 0xbfc60000    ; 07874: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000a    ; 07878: global_store_b128 v[10:11], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e05    ; 07884: s_and_b32 s0, s5, exec_lo
    dd 0xbfa20959    ; 07888: s_cbranch_scc1 2393
    dd 0x8b007e03    ; 0788c: s_and_b32 s0, s3, exec_lo
    dd 0xbfa2095f    ; 07890: s_cbranch_scc1 2399
    dd 0x8b007e02    ; 07894: s_and_b32 s0, s2, exec_lo
    dd 0xbfa20965    ; 07898: s_cbranch_scc1 2405
    dd 0xbfa00969    ; 0789c: s_branch 2409
    dd 0xd60b0004, 0x0411ff01, 0x00000090    ; 078a0: v_mad_u32_u24 v4, v1, 0x90, v4
    dd 0xbe82007e    ; 078ac: s_mov_b32 s2, exec_lo
    dd 0x7d980221    ; 078b0: v_cmpx_gt_u32_e32 s33, v1
    dd 0xbfa5000a    ; 078b4: s_cbranch_execz 10
    dd 0xdbfc0000, 0x06000004    ; 078b8: ds_load_b128 v[6:9], v4
    dd 0x380a0222    ; 078c0: v_or_b32_e32 v5, s34, v1
    dd 0xbf870001    ; 078c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fa000a, 0x040a0a1c    ; 078c8: v_mad_nc_u64_u32 v[10:11], s28, v5, v[2:3]
    dd 0xbfc60000    ; 078d0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 078d4: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 078e0: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 078e4: s_or_b32 exec_lo, exec_lo, s2
    dd 0x380a0290    ; 078e8: v_or_b32_e32 v5, 16, v1
    dd 0xbe82007e    ; 078ec: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 078f0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980a21    ; 078f4: v_cmpx_gt_u32_e32 s33, v5
    dd 0xbfa5000a    ; 078f8: s_cbranch_execz 10
    dd 0xdbfc0900, 0x06000004    ; 078fc: ds_load_b128 v[6:9], v4 offset:2304
    dd 0x4a0a0a22    ; 07904: v_add_nc_u32_e32 v5, s34, v5
    dd 0xbf870001    ; 07908: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fa000a, 0x040a0a1c    ; 0790c: v_mad_nc_u64_u32 v[10:11], s28, v5, v[2:3]
    dd 0xbfc60000    ; 07914: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 07918: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 07924: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 07928: s_or_b32 exec_lo, exec_lo, s2
    dd 0x380a02a0    ; 0792c: v_or_b32_e32 v5, 32, v1
    dd 0xbe82007e    ; 07930: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07934: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980a21    ; 07938: v_cmpx_gt_u32_e32 s33, v5
    dd 0xbfa5000a    ; 0793c: s_cbranch_execz 10
    dd 0xdbfc1200, 0x06000004    ; 07940: ds_load_b128 v[6:9], v4 offset:4608
    dd 0x4a0a0a22    ; 07948: v_add_nc_u32_e32 v5, s34, v5
    dd 0xbf870001    ; 0794c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fa000a, 0x040a0a1c    ; 07950: v_mad_nc_u64_u32 v[10:11], s28, v5, v[2:3]
    dd 0xbfc60000    ; 07958: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 0795c: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 07968: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 0796c: s_or_b32 exec_lo, exec_lo, s2
    dd 0x380a02b0    ; 07970: v_or_b32_e32 v5, 48, v1
    dd 0xbe82007e    ; 07974: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07978: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980a21    ; 0797c: v_cmpx_gt_u32_e32 s33, v5
    dd 0xbfa5000a    ; 07980: s_cbranch_execz 10
    dd 0xdbfc1b00, 0x06000004    ; 07984: ds_load_b128 v[6:9], v4 offset:6912
    dd 0x4a0a0a22    ; 0798c: v_add_nc_u32_e32 v5, s34, v5
    dd 0xbf870001    ; 07990: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fa000a, 0x040a0a1c    ; 07994: v_mad_nc_u64_u32 v[10:11], s28, v5, v[2:3]
    dd 0xbfc60000    ; 0799c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 079a0: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 079ac: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 079b0: s_or_b32 exec_lo, exec_lo, s2
    dd 0x380a02c0    ; 079b4: v_or_b32_e32 v5, 64, v1
    dd 0xbe82007e    ; 079b8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 079bc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980a21    ; 079c0: v_cmpx_gt_u32_e32 s33, v5
    dd 0xbfa5000a    ; 079c4: s_cbranch_execz 10
    dd 0xdbfc2400, 0x06000004    ; 079c8: ds_load_b128 v[6:9], v4 offset:9216
    dd 0x4a0a0a22    ; 079d0: v_add_nc_u32_e32 v5, s34, v5
    dd 0xbf870001    ; 079d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fa000a, 0x040a0a1c    ; 079d8: v_mad_nc_u64_u32 v[10:11], s28, v5, v[2:3]
    dd 0xbfc60000    ; 079e0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 079e4: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 079f0: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 079f4: s_or_b32 exec_lo, exec_lo, s2
    dd 0x380a02ff, 0x00000050    ; 079f8: v_or_b32_e32 v5, 0x50, v1
    dd 0xbe82007e    ; 07a00: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07a04: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980a21    ; 07a08: v_cmpx_gt_u32_e32 s33, v5
    dd 0xbfa5000a    ; 07a0c: s_cbranch_execz 10
    dd 0xdbfc2d00, 0x06000004    ; 07a10: ds_load_b128 v[6:9], v4 offset:11520
    dd 0x4a0a0a22    ; 07a18: v_add_nc_u32_e32 v5, s34, v5
    dd 0xbf870001    ; 07a1c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fa000a, 0x040a0a1c    ; 07a20: v_mad_nc_u64_u32 v[10:11], s28, v5, v[2:3]
    dd 0xbfc60000    ; 07a28: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 07a2c: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 07a38: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 07a3c: s_or_b32 exec_lo, exec_lo, s2
    dd 0x380a02ff, 0x00000060    ; 07a40: v_or_b32_e32 v5, 0x60, v1
    dd 0xbe82007e    ; 07a48: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07a4c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980a21    ; 07a50: v_cmpx_gt_u32_e32 s33, v5
    dd 0xbfa5000a    ; 07a54: s_cbranch_execz 10
    dd 0xdbfc3600, 0x06000004    ; 07a58: ds_load_b128 v[6:9], v4 offset:13824
    dd 0x4a0a0a22    ; 07a60: v_add_nc_u32_e32 v5, s34, v5
    dd 0xbf870001    ; 07a64: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fa000a, 0x040a0a1c    ; 07a68: v_mad_nc_u64_u32 v[10:11], s28, v5, v[2:3]
    dd 0xbfc60000    ; 07a70: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 07a74: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 07a80: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 07a84: s_or_b32 exec_lo, exec_lo, s2
    dd 0x380202ff, 0x00000070    ; 07a88: v_or_b32_e32 v1, 0x70, v1
    dd 0xbe82007e    ; 07a90: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07a94: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980221    ; 07a98: v_cmpx_gt_u32_e32 s33, v1
    dd 0xbfa5000a    ; 07a9c: s_cbranch_execz 10
    dd 0xdbfc3f00, 0x04000004    ; 07aa0: ds_load_b128 v[4:7], v4 offset:16128
    dd 0x4a020222    ; 07aa8: v_add_nc_u32_e32 v1, s34, v1
    dd 0xbf870001    ; 07aac: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fa0002, 0x040a021c    ; 07ab0: v_mad_nc_u64_u32 v[2:3], s28, v1, v[2:3]
    dd 0xbfc60000    ; 07ab8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000002    ; 07abc: global_store_b128 v[2:3], v[4:7], off
    dd 0xbfc50000    ; 07ac8: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 07acc: s_or_b32 exec_lo, exec_lo, s2
    dd 0x8982ff21, 0x00000080    ; 07ad0: s_min_u32 s2, s33, 0x80
    dd 0xbf870009    ; 07ad8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7c980002    ; 07adc: v_cmp_gt_u32_e32 vcc_lo, s2, v0
    dd 0xbe82206a    ; 07ae0: s_and_saveexec_b32 s2, vcc_lo
    dd 0xbfa508d7    ; 07ae4: s_cbranch_execz 2263
    dd 0xcf452082, 0x00000022, 0x00540001    ; 07ae8: v_dual_lshlrev_b32 v1, 2, v0 :: v_dual_bitop2_b32 v0, s34, v0 bitop3:0x54
    dd 0xd8d84800, 0x02000001    ; 07af4: ds_load_b32 v2, v1 offset:18432
    dd 0xd6fa0000, 0x0002001d    ; 07afc: v_mad_nc_u64_u32 v[0:1], s29, v0, s[0:1]
    dd 0xbfc60000    ; 07b04: s_wait_dscnt 0x0
    dd 0xee06807c, 0x01000000, 0x00000000    ; 07b08: global_store_b32 v[0:1], v2, off
    dd 0xbfb60003    ; 07b14: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 07b18: s_endpgm
    dd 0x1605d0ff, 0x00000210    ; 07b1c: v_mul_u32_u24_e32 v2, 0x210, v232
    dd 0xcf448085, 0x00010080, 0xe3000001    ; 07b24: v_dual_lshlrev_b32 v1, 5, v1 :: v_dual_mov_b32 v227, 0
    dd 0xb8230210    ; 07b30: s_mulk_i32 s35, 0x210
    dd 0xbe930080    ; 07b34: s_mov_b32 s19, 0
    dd 0x87802306    ; 07b38: s_lshl2_add_u32 s0, s6, s35
    dd 0x84828212    ; 07b3c: s_lshl_b64 s[2:3], s[18:19], 2
    dd 0xd6550001, 0x04060400    ; 07b40: v_add3_u32 v1, s0, v2, v1
    dd 0xaa80423c    ; 07b48: s_mul_u64 s[0:1], s[60:61], s[66:67]
    dd 0x32060085    ; 07b4c: v_lshrrev_b32_e32 v3, 5, v0
    dd 0xdb7c0000, 0x0000da01    ; 07b50: ds_store_b128 v1, v[218:221]
    dd 0xdb7c0010, 0x0000de01    ; 07b58: ds_store_b128 v1, v[222:225] offset:16
    dd 0xdb7c0040, 0x0000d201    ; 07b60: ds_store_b128 v1, v[210:213] offset:64
    dd 0xdb7c0050, 0x0000d601    ; 07b68: ds_store_b128 v1, v[214:217] offset:80
    dd 0xdb7c0080, 0x0000ca01    ; 07b70: ds_store_b128 v1, v[202:205] offset:128
    dd 0xdb7c0090, 0x0000ce01    ; 07b78: ds_store_b128 v1, v[206:209] offset:144
    dd 0xdb7c00c0, 0x0000c201    ; 07b80: ds_store_b128 v1, v[194:197] offset:192
    dd 0xdb7c00d0, 0x0000c601    ; 07b88: ds_store_b128 v1, v[198:201] offset:208
    dd 0xdb7c2100, 0x0000ba01    ; 07b90: ds_store_b128 v1, v[186:189] offset:8448
    dd 0xdb7c2110, 0x0000be01    ; 07b98: ds_store_b128 v1, v[190:193] offset:8464
    dd 0xdb7c2140, 0x0000b201    ; 07ba0: ds_store_b128 v1, v[178:181] offset:8512
    dd 0xdb7c2150, 0x0000b601    ; 07ba8: ds_store_b128 v1, v[182:185] offset:8528
    dd 0xdb7c2180, 0x0000aa01    ; 07bb0: ds_store_b128 v1, v[170:173] offset:8576
    dd 0xdb7c2190, 0x0000ae01    ; 07bb8: ds_store_b128 v1, v[174:177] offset:8592
    dd 0xdb7c21c0, 0x0000a201    ; 07bc0: ds_store_b128 v1, v[162:165] offset:8640
    dd 0xdb7c21d0, 0x0000a601    ; 07bc8: ds_store_b128 v1, v[166:169] offset:8656
    dd 0xdb7c4200, 0x00009a01    ; 07bd0: ds_store_b128 v1, v[154:157] offset:16896
    dd 0xdb7c4210, 0x00009e01    ; 07bd8: ds_store_b128 v1, v[158:161] offset:16912
    dd 0xdb7c4240, 0x00009201    ; 07be0: ds_store_b128 v1, v[146:149] offset:16960
    dd 0xdb7c4250, 0x00009601    ; 07be8: ds_store_b128 v1, v[150:153] offset:16976
    dd 0xdb7c4280, 0x00008a01    ; 07bf0: ds_store_b128 v1, v[138:141] offset:17024
    dd 0xdb7c4290, 0x00008e01    ; 07bf8: ds_store_b128 v1, v[142:145] offset:17040
    dd 0xdb7c42c0, 0x00008201    ; 07c00: ds_store_b128 v1, v[130:133] offset:17088
    dd 0xdb7c42d0, 0x00008601    ; 07c08: ds_store_b128 v1, v[134:137] offset:17104
    dd 0xdb7c6300, 0x00007a01    ; 07c10: ds_store_b128 v1, v[122:125] offset:25344
    dd 0xdb7c6310, 0x00007e01    ; 07c18: ds_store_b128 v1, v[126:129] offset:25360
    dd 0xdb7c6340, 0x00007201    ; 07c20: ds_store_b128 v1, v[114:117] offset:25408
    dd 0xdb7c6350, 0x00007601    ; 07c28: ds_store_b128 v1, v[118:121] offset:25424
    dd 0xdb7c6380, 0x00006a01    ; 07c30: ds_store_b128 v1, v[106:109] offset:25472
    dd 0xdb7c6390, 0x00006e01    ; 07c38: ds_store_b128 v1, v[110:113] offset:25488
    dd 0xdb7c63c0, 0x00006201    ; 07c40: ds_store_b128 v1, v[98:101] offset:25536
    dd 0xdb7c63d0, 0x00006601    ; 07c48: ds_store_b128 v1, v[102:105] offset:25552
    dd 0xbfc60000    ; 07c50: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 07c54: s_barrier_signal -1
    dd 0x84808200    ; 07c58: s_lshl_b64 s[0:1], s[0:1], 2
    dd 0xd60b0002, 0x0789ff03, 0x00000210    ; 07c5c: v_mad_u32_u24 v2, v3, 0x210, v226
    dd 0xa980000c    ; 07c68: s_add_nc_u64 s[0:1], s[12:13], s[0:1]
    dd 0x8b6a047e    ; 07c6c: s_and_b32 vcc_lo, exec_lo, s4
    dd 0xa9800200    ; 07c70: s_add_nc_u64 s[0:1], s[0:1], s[2:3]
    dd 0xbf870009    ; 07c74: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x5001c400    ; 07c78: v_add_nc_u64_e32 v[0:1], s[0:1], v[226:227]
    dd 0xbf94ffff    ; 07c7c: s_barrier_wait 0xffff
    dd 0xbfa304ef    ; 07c80: s_cbranch_vccz 1263
    dd 0xcf412022, 0x00030022, 0x0354038a    ; 07c84: v_dual_add_nc_u32 v138, s34, v3 :: v_dual_bitop2_b32 v3, s34, v3 bitop3:0x54
    dd 0xdbfc0000, 0x04000002    ; 07c90: ds_load_b128 v[4:7], v2
    dd 0xdbfc2100, 0x14000002    ; 07c98: ds_load_b128 v[20:23], v2 offset:8448
    dd 0xdbfc0840, 0x08000002    ; 07ca0: ds_load_b128 v[8:11], v2 offset:2112
    dd 0xdbfc1080, 0x0c000002    ; 07ca8: ds_load_b128 v[12:15], v2 offset:4224
    dd 0xdbfc18c0, 0x10000002    ; 07cb0: ds_load_b128 v[16:19], v2 offset:6336
    dd 0xcf410084, 0x008a0088, 0x1c008a1a    ; 07cb8: v_dual_add_nc_u32 v26, 4, v138 :: v_dual_add_nc_u32 v28, 8, v138
    dd 0xd6fa0018, 0x02020611    ; 07cc4: v_mad_nc_u64_u32 v[24:25], s17, v3, 0
    dd 0xcf41008c, 0x008a0090, 0x20008a1e    ; 07ccc: v_dual_add_nc_u32 v30, 12, v138 :: v_dual_add_nc_u32 v32, 16, v138
    dd 0xbf870003    ; 07cd8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6fa001a, 0x02023411    ; 07cdc: v_mad_nc_u64_u32 v[26:27], s17, v26, 0
    dd 0xcf410094, 0x008a0098, 0x24008a22    ; 07ce4: v_dual_add_nc_u32 v34, 20, v138 :: v_dual_add_nc_u32 v36, 24, v138
    dd 0xd6fa001c, 0x02023811    ; 07cf0: v_mad_nc_u64_u32 v[28:29], s17, v28, 0
    dd 0x4afd14ff, 0x0000004c    ; 07cf8: v_add_nc_u32_e32 v126, 0x4c, v138
    dd 0xd6520058, 0x04010518    ; 07d00: v_lshl_add_u64 v[88:89], v[24:25], 2, v[0:1]
    dd 0x4aff14ff, 0x00000050    ; 07d08: v_add_nc_u32_e32 v127, 0x50, v138
    dd 0xd6fa001e, 0x02023c11    ; 07d10: v_mad_nc_u64_u32 v[30:31], s17, v30, 0
    dd 0xd652005a, 0x0401051a    ; 07d18: v_lshl_add_u64 v[90:91], v[26:27], 2, v[0:1]
    dd 0xd6fa0020, 0x02024011    ; 07d20: v_mad_nc_u64_u32 v[32:33], s17, v32, 0
    dd 0xd6fa0022, 0x02024411    ; 07d28: v_mad_nc_u64_u32 v[34:35], s17, v34, 0
    dd 0xcf41209c, 0x008a00a0, 0x31540330    ; 07d30: v_dual_add_nc_u32 v48, 28, v138 :: v_dual_bitop2_b32 v49, 32, v3 bitop3:0x54
    dd 0xbfc60004    ; 07d3c: s_wait_dscnt 0x4
    dd 0xee07407c, 0x02000000, 0x00000058    ; 07d40: global_store_b128 v[88:89], v[4:7], off
    dd 0xbfc60002    ; 07d4c: s_wait_dscnt 0x2
    dd 0xee07407c, 0x04000000, 0x0000005a    ; 07d50: global_store_b128 v[90:91], v[8:11], off
    dd 0xbfc50001    ; 07d5c: s_wait_xcnt 0x1
    dd 0xd6fa0058, 0x0202fc11    ; 07d60: v_mad_nc_u64_u32 v[88:89], s17, v126, 0
    dd 0xbfc50000    ; 07d68: s_wait_xcnt 0x0
    dd 0xd6fa005a, 0x0202fe11    ; 07d6c: v_mad_nc_u64_u32 v[90:91], s17, v127, 0
    dd 0xd652005c, 0x0401051c    ; 07d74: v_lshl_add_u64 v[92:93], v[28:29], 2, v[0:1]
    dd 0xd6fa0036, 0x02026211    ; 07d7c: v_mad_nc_u64_u32 v[54:55], s17, v49, 0
    dd 0xcf4120bc, 0x008a00c0, 0x52540348    ; 07d84: v_dual_add_nc_u32 v72, 60, v138 :: v_dual_bitop2_b32 v82, 64, v3 bitop3:0x54
    dd 0x4afd14ff, 0x00000054    ; 07d90: v_add_nc_u32_e32 v126, 0x54, v138
    dd 0x4b0514ff, 0x00000058    ; 07d98: v_add_nc_u32_e32 v130, 0x58, v138
    dd 0x4b0714ff, 0x0000005c    ; 07da0: v_add_nc_u32_e32 v131, 0x5c, v138
    dd 0xd652005e, 0x0401051e    ; 07da8: v_lshl_add_u64 v[94:95], v[30:31], 2, v[0:1]
    dd 0xdbfc2940, 0x18000002    ; 07db0: ds_load_b128 v[24:27], v2 offset:10560
    dd 0xdbfc3180, 0x1c000002    ; 07db8: ds_load_b128 v[28:31], v2 offset:12672
    dd 0xd6520060, 0x04010520    ; 07dc0: v_lshl_add_u64 v[96:97], v[32:33], 2, v[0:1]
    dd 0xd6520062, 0x04010522    ; 07dc8: v_lshl_add_u64 v[98:99], v[34:35], 2, v[0:1]
    dd 0xdbfc39c0, 0x20000002    ; 07dd0: ds_load_b128 v[32:35], v2 offset:14784
    dd 0x380606ff, 0x00000060    ; 07dd8: v_or_b32_e32 v3, 0x60, v3
    dd 0xbfc60004    ; 07de0: s_wait_dscnt 0x4
    dd 0xee07407c, 0x06000000, 0x0000005c    ; 07de4: global_store_b128 v[92:93], v[12:15], off
    dd 0xbfc60003    ; 07df0: s_wait_dscnt 0x3
    dd 0xbf850001    ; 07df4: s_clause 0x1
    dd 0xee07407c, 0x08000000, 0x0000005e    ; 07df8: global_store_b128 v[94:95], v[16:19], off
    dd 0xee07407c, 0x0a000000, 0x00000060    ; 07e04: global_store_b128 v[96:97], v[20:23], off
    dd 0xd6fa0034, 0x02026011    ; 07e10: v_mad_nc_u64_u32 v[52:53], s17, v48, 0
    dd 0xd6fa0050, 0x02029011    ; 07e18: v_mad_nc_u64_u32 v[80:81], s17, v72, 0
    dd 0xbfc50002    ; 07e20: s_wait_xcnt 0x2
    dd 0xd6fa005c, 0x0202fc11    ; 07e24: v_mad_nc_u64_u32 v[92:93], s17, v126, 0
    dd 0xd652007e, 0x04010558    ; 07e2c: v_lshl_add_u64 v[126:127], v[88:89], 2, v[0:1]
    dd 0xd6520080, 0x0401055a    ; 07e34: v_lshl_add_u64 v[128:129], v[90:91], 2, v[0:1]
    dd 0xd6fa0058, 0x02030411    ; 07e3c: v_mad_nc_u64_u32 v[88:89], s17, v130, 0
    dd 0xd6fa005a, 0x02030611    ; 07e44: v_mad_nc_u64_u32 v[90:91], s17, v131, 0
    dd 0xd6fa0024, 0x02024811    ; 07e4c: v_mad_nc_u64_u32 v[36:37], s17, v36, 0
    dd 0xcf4100a4, 0x008a00a8, 0x33008a32    ; 07e54: v_dual_add_nc_u32 v50, 36, v138 :: v_dual_add_nc_u32 v51, 40, v138
    dd 0x4a7914ac    ; 07e60: v_add_nc_u32_e32 v60, 44, v138
    dd 0xd6520068, 0x04010536    ; 07e64: v_lshl_add_u64 v[104:105], v[54:55], 2, v[0:1]
    dd 0xcf4100b0, 0x008a00b4, 0x46008a36    ; 07e6c: v_dual_add_nc_u32 v54, 48, v138 :: v_dual_add_nc_u32 v70, 52, v138
    dd 0xbe8000ff, 0x00000044    ; 07e78: s_mov_b32 s0, 0x44
    dd 0xbf870009    ; 07e80: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf4100b8, 0x008a0000, 0x53008a47    ; 07e84: v_dual_add_nc_u32 v71, 56, v138 :: v_dual_add_nc_u32 v83, s0, v138
    dd 0xbfc50001    ; 07e90: s_wait_xcnt 0x1
    dd 0xd6fa0010, 0x02020611    ; 07e94: v_mad_nc_u64_u32 v[16:17], s17, v3, 0
    dd 0x4a0714ff, 0x00000064    ; 07e9c: v_add_nc_u32_e32 v3, 0x64, v138
    dd 0x4a2514ff, 0x00000068    ; 07ea4: v_add_nc_u32_e32 v18, 0x68, v138
    dd 0xd6fa0038, 0x02026411    ; 07eac: v_mad_nc_u64_u32 v[56:57], s17, v50, 0
    dd 0xd6fa003a, 0x02026611    ; 07eb4: v_mad_nc_u64_u32 v[58:59], s17, v51, 0
    dd 0xd6520066, 0x04010534    ; 07ebc: v_lshl_add_u64 v[102:103], v[52:53], 2, v[0:1]
    dd 0xd6fa0034, 0x02027811    ; 07ec4: v_mad_nc_u64_u32 v[52:53], s17, v60, 0
    dd 0xd6fa0044, 0x02026c11    ; 07ecc: v_mad_nc_u64_u32 v[68:69], s17, v54, 0
    dd 0xd6fa004c, 0x02028c11    ; 07ed4: v_mad_nc_u64_u32 v[76:77], s17, v70, 0
    dd 0xd6fa004e, 0x02028e11    ; 07edc: v_mad_nc_u64_u32 v[78:79], s17, v71, 0
    dd 0xd6520076, 0x04010550    ; 07ee4: v_lshl_add_u64 v[118:119], v[80:81], 2, v[0:1]
    dd 0xd6fa0050, 0x0202a411    ; 07eec: v_mad_nc_u64_u32 v[80:81], s17, v82, 0
    dd 0xd6fa0052, 0x0202a611    ; 07ef4: v_mad_nc_u64_u32 v[82:83], s17, v83, 0
    dd 0xd6520084, 0x04010558    ; 07efc: v_lshl_add_u64 v[132:133], v[88:89], 2, v[0:1]
    dd 0xd6520086, 0x0401055a    ; 07f04: v_lshl_add_u64 v[134:135], v[90:91], 2, v[0:1]
    dd 0xd6fa0058, 0x02020611    ; 07f0c: v_mad_nc_u64_u32 v[88:89], s17, v3, 0
    dd 0xd6fa005a, 0x02022411    ; 07f14: v_mad_nc_u64_u32 v[90:91], s17, v18, 0
    dd 0xd6520064, 0x04010524    ; 07f1c: v_lshl_add_u64 v[100:101], v[36:37], 2, v[0:1]
    dd 0x4aa914ff, 0x00000048    ; 07f24: v_add_nc_u32_e32 v84, 0x48, v138
    dd 0xdbfc4200, 0x24000002    ; 07f2c: ds_load_b128 v[36:39], v2 offset:16896
    dd 0xdbfc4a40, 0x28000002    ; 07f34: ds_load_b128 v[40:43], v2 offset:19008
    dd 0xdbfc5280, 0x2c000002    ; 07f3c: ds_load_b128 v[44:47], v2 offset:21120
    dd 0xbfc60005    ; 07f44: s_wait_dscnt 0x5
    dd 0xee07407c, 0x0c000000, 0x00000062    ; 07f48: global_store_b128 v[98:99], v[24:27], off
    dd 0xdbfc5ac0, 0x30000002    ; 07f54: ds_load_b128 v[48:51], v2 offset:23232
    dd 0xbfc60005    ; 07f5c: s_wait_dscnt 0x5
    dd 0xee07407c, 0x0e000000, 0x00000064    ; 07f60: global_store_b128 v[100:101], v[28:31], off
    dd 0xd652006a, 0x04010538    ; 07f6c: v_lshl_add_u64 v[106:107], v[56:57], 2, v[0:1]
    dd 0xd652006c, 0x0401053a    ; 07f74: v_lshl_add_u64 v[108:109], v[58:59], 2, v[0:1]
    dd 0xd652006e, 0x04010534    ; 07f7c: v_lshl_add_u64 v[110:111], v[52:53], 2, v[0:1]
    dd 0xdbfc6300, 0x34000002    ; 07f84: ds_load_b128 v[52:55], v2 offset:25344
    dd 0xdbfc6b40, 0x38000002    ; 07f8c: ds_load_b128 v[56:59], v2 offset:27456
    dd 0xdbfc7380, 0x3c000002    ; 07f94: ds_load_b128 v[60:63], v2 offset:29568
    dd 0xdbfc7bc0, 0x40000002    ; 07f9c: ds_load_b128 v[64:67], v2 offset:31680
    dd 0xd6520070, 0x04010544    ; 07fa4: v_lshl_add_u64 v[112:113], v[68:69], 2, v[0:1]
    dd 0xdbfc8400, 0x44000002    ; 07fac: ds_load_b128 v[68:71], v2 offset:33792
    dd 0xdbfc8c40, 0x48000002    ; 07fb4: ds_load_b128 v[72:75], v2 offset:35904
    dd 0xd6520072, 0x0401054c    ; 07fbc: v_lshl_add_u64 v[114:115], v[76:77], 2, v[0:1]
    dd 0xd6520074, 0x0401054e    ; 07fc4: v_lshl_add_u64 v[116:117], v[78:79], 2, v[0:1]
    dd 0xdbfc9480, 0x4c000002    ; 07fcc: ds_load_b128 v[76:79], v2 offset:38016
    dd 0xd6520078, 0x04010550    ; 07fd4: v_lshl_add_u64 v[120:121], v[80:81], 2, v[0:1]
    dd 0xd6fa007a, 0x0202a811    ; 07fdc: v_mad_nc_u64_u32 v[122:123], s17, v84, 0
    dd 0xd652007c, 0x04010552    ; 07fe4: v_lshl_add_u64 v[124:125], v[82:83], 2, v[0:1]
    dd 0xdbfc9cc0, 0x50000002    ; 07fec: ds_load_b128 v[80:83], v2 offset:40128
    dd 0xdbfca500, 0x54000002    ; 07ff4: ds_load_b128 v[84:87], v2 offset:42240
    dd 0xdbfcad40, 0x04000002    ; 07ffc: ds_load_b128 v[4:7], v2 offset:44352
    dd 0xdbfcb580, 0x08000002    ; 08004: ds_load_b128 v[8:11], v2 offset:46464
    dd 0xdbfcbdc0, 0x0c000002    ; 0800c: ds_load_b128 v[12:15], v2 offset:48576
    dd 0xd6520082, 0x0401055c    ; 08014: v_lshl_add_u64 v[130:131], v[92:93], 2, v[0:1]
    dd 0xbfc50000    ; 0801c: s_wait_xcnt 0x0
    dd 0xd6520064, 0x04010510    ; 08020: v_lshl_add_u64 v[100:101], v[16:17], 2, v[0:1]
    dd 0xdbfcc600, 0x10000002    ; 08028: ds_load_b128 v[16:19], v2 offset:50688
    dd 0xdbfcce40, 0x14000002    ; 08030: ds_load_b128 v[20:23], v2 offset:52800
    dd 0xdbfcd680, 0x18000002    ; 08038: ds_load_b128 v[24:27], v2 offset:54912
    dd 0xd6520088, 0x0401055a    ; 08040: v_lshl_add_u64 v[136:137], v[90:91], 2, v[0:1]
    dd 0xdbfcdec0, 0x1c000002    ; 08048: ds_load_b128 v[28:31], v2 offset:57024
    dd 0xbfc60014    ; 08050: s_wait_dscnt 0x14
    dd 0xee07407c, 0x10000000, 0x00000066    ; 08054: global_store_b128 v[102:103], v[32:35], off
    dd 0xbfc50000    ; 08060: s_wait_xcnt 0x0
    dd 0xd6520066, 0x04010558    ; 08064: v_lshl_add_u64 v[102:103], v[88:89], 2, v[0:1]
    dd 0xdbfce700, 0x20000002    ; 0806c: ds_load_b128 v[32:35], v2 offset:59136
    dd 0xdbfcef40, 0x58000002    ; 08074: ds_load_b128 v[88:91], v2 offset:61248
    dd 0xdbfcf780, 0x5c000002    ; 0807c: ds_load_b128 v[92:95], v2 offset:63360
    dd 0xdbfcffc0, 0x60000002    ; 08084: ds_load_b128 v[96:99], v2 offset:65472
    dd 0x4a0714ff, 0x0000006c    ; 0808c: v_add_nc_u32_e32 v3, 0x6c, v138
    dd 0x4b1714ff, 0x00000070    ; 08094: v_add_nc_u32_e32 v139, 0x70, v138
    dd 0x4b1914ff, 0x00000074    ; 0809c: v_add_nc_u32_e32 v140, 0x74, v138
    dd 0x4b1d14ff, 0x00000078    ; 080a4: v_add_nc_u32_e32 v142, 0x78, v138
    dd 0x4b2114ff, 0x0000007c    ; 080ac: v_add_nc_u32_e32 v144, 0x7c, v138
    dd 0xd6fa0002, 0x02020611    ; 080b4: v_mad_nc_u64_u32 v[2:3], s17, v3, 0
    dd 0xd6fa008a, 0x02031611    ; 080bc: v_mad_nc_u64_u32 v[138:139], s17, v139, 0
    dd 0xd6fa008c, 0x02031811    ; 080c4: v_mad_nc_u64_u32 v[140:141], s17, v140, 0
    dd 0xd6fa008e, 0x02031c11    ; 080cc: v_mad_nc_u64_u32 v[142:143], s17, v142, 0
    dd 0xd6fa0090, 0x02032011    ; 080d4: v_mad_nc_u64_u32 v[144:145], s17, v144, 0
    dd 0xd652007a, 0x0401057a    ; 080dc: v_lshl_add_u64 v[122:123], v[122:123], 2, v[0:1]
    dd 0xbfc60017    ; 080e4: s_wait_dscnt 0x17
    dd 0xee07407c, 0x12000000, 0x00000068    ; 080e8: global_store_b128 v[104:105], v[36:39], off
    dd 0xbfc60016    ; 080f4: s_wait_dscnt 0x16
    dd 0xee07407c, 0x14000000, 0x0000006a    ; 080f8: global_store_b128 v[106:107], v[40:43], off
    dd 0xbfc60015    ; 08104: s_wait_dscnt 0x15
    dd 0xee07407c, 0x16000000, 0x0000006c    ; 08108: global_store_b128 v[108:109], v[44:47], off
    dd 0xbfc60014    ; 08114: s_wait_dscnt 0x14
    dd 0xee07407c, 0x18000000, 0x0000006e    ; 08118: global_store_b128 v[110:111], v[48:51], off
    dd 0xd6520002, 0x04010502    ; 08124: v_lshl_add_u64 v[2:3], v[2:3], 2, v[0:1]
    dd 0xbfc50003    ; 0812c: s_wait_xcnt 0x3
    dd 0xd6520024, 0x0401058a    ; 08130: v_lshl_add_u64 v[36:37], v[138:139], 2, v[0:1]
    dd 0xd6520026, 0x0401058c    ; 08138: v_lshl_add_u64 v[38:39], v[140:141], 2, v[0:1]
    dd 0xbfc50002    ; 08140: s_wait_xcnt 0x2
    dd 0xd6520028, 0x0401058e    ; 08144: v_lshl_add_u64 v[40:41], v[142:143], 2, v[0:1]
    dd 0xd6520000, 0x04010590    ; 0814c: v_lshl_add_u64 v[0:1], v[144:145], 2, v[0:1]
    dd 0xbfc60013    ; 08154: s_wait_dscnt 0x13
    dd 0xee07407c, 0x1a000000, 0x00000070    ; 08158: global_store_b128 v[112:113], v[52:55], off
    dd 0xbfc60012    ; 08164: s_wait_dscnt 0x12
    dd 0xee07407c, 0x1c000000, 0x00000072    ; 08168: global_store_b128 v[114:115], v[56:59], off
    dd 0xbfc60011    ; 08174: s_wait_dscnt 0x11
    dd 0xee07407c, 0x1e000000, 0x00000074    ; 08178: global_store_b128 v[116:117], v[60:63], off
    dd 0xbfc60010    ; 08184: s_wait_dscnt 0x10
    dd 0xee07407c, 0x20000000, 0x00000076    ; 08188: global_store_b128 v[118:119], v[64:67], off
    dd 0xbfc6000f    ; 08194: s_wait_dscnt 0xf
    dd 0xee07407c, 0x22000000, 0x00000078    ; 08198: global_store_b128 v[120:121], v[68:71], off
    dd 0xbfc6000e    ; 081a4: s_wait_dscnt 0xe
    dd 0xee07407c, 0x24000000, 0x0000007c    ; 081a8: global_store_b128 v[124:125], v[72:75], off
    dd 0xbfc6000d    ; 081b4: s_wait_dscnt 0xd
    dd 0xee07407c, 0x26000000, 0x0000007a    ; 081b8: global_store_b128 v[122:123], v[76:79], off
    dd 0xbfc6000c    ; 081c4: s_wait_dscnt 0xc
    dd 0xee07407c, 0x28000000, 0x0000007e    ; 081c8: global_store_b128 v[126:127], v[80:83], off
    dd 0xbfc6000b    ; 081d4: s_wait_dscnt 0xb
    dd 0xee07407c, 0x2a000000, 0x00000080    ; 081d8: global_store_b128 v[128:129], v[84:87], off
    dd 0xbfc6000a    ; 081e4: s_wait_dscnt 0xa
    dd 0xee07407c, 0x02000000, 0x00000082    ; 081e8: global_store_b128 v[130:131], v[4:7], off
    dd 0xbfc60009    ; 081f4: s_wait_dscnt 0x9
    dd 0xee07407c, 0x04000000, 0x00000084    ; 081f8: global_store_b128 v[132:133], v[8:11], off
    dd 0xbfc60008    ; 08204: s_wait_dscnt 0x8
    dd 0xee07407c, 0x06000000, 0x00000086    ; 08208: global_store_b128 v[134:135], v[12:15], off
    dd 0xbfc60007    ; 08214: s_wait_dscnt 0x7
    dd 0xee07407c, 0x08000000, 0x00000064    ; 08218: global_store_b128 v[100:101], v[16:19], off
    dd 0xbfc60006    ; 08224: s_wait_dscnt 0x6
    dd 0xee07407c, 0x0a000000, 0x00000066    ; 08228: global_store_b128 v[102:103], v[20:23], off
    dd 0xbfc60005    ; 08234: s_wait_dscnt 0x5
    dd 0xee07407c, 0x0c000000, 0x00000088    ; 08238: global_store_b128 v[136:137], v[24:27], off
    dd 0xbfc60004    ; 08244: s_wait_dscnt 0x4
    dd 0xee07407c, 0x0e000000, 0x00000002    ; 08248: global_store_b128 v[2:3], v[28:31], off
    dd 0xbfc60003    ; 08254: s_wait_dscnt 0x3
    dd 0xee07407c, 0x10000000, 0x00000024    ; 08258: global_store_b128 v[36:37], v[32:35], off
    dd 0xbfc60002    ; 08264: s_wait_dscnt 0x2
    dd 0xee07407c, 0x2c000000, 0x00000026    ; 08268: global_store_b128 v[38:39], v[88:91], off
    dd 0xbfc60001    ; 08274: s_wait_dscnt 0x1
    dd 0xee07407c, 0x2e000000, 0x00000028    ; 08278: global_store_b128 v[40:41], v[92:95], off
    dd 0xbfc60000    ; 08284: s_wait_dscnt 0x0
    dd 0xee07407c, 0x30000000, 0x00000000    ; 08288: global_store_b128 v[0:1], v[96:99], off
    dd 0xbfb60003    ; 08294: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 08298: s_endpgm
    dd 0xbe80007e    ; 0829c: s_mov_b32 s0, exec_lo
    dd 0x7d980621    ; 082a0: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000c    ; 082a4: s_cbranch_execz 12
    dd 0xdbfc0000, 0x04000002    ; 082a8: ds_load_b128 v[4:7], v2
    dd 0x38100622    ; 082b0: v_or_b32_e32 v8, s34, v3
    dd 0xbf870091    ; 082b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0008, 0x02021011    ; 082b8: v_mad_nc_u64_u32 v[8:9], s17, v8, 0
    dd 0xd6520008, 0x04010308    ; 082c0: v_lshl_add_u64 v[8:9], v[8:9], 1, v[0:1]
    dd 0xbfc60000    ; 082c8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 082cc: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 082d8: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 082dc: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38080688    ; 082e0: v_or_b32_e32 v4, 8, v3
    dd 0xbe80007e    ; 082e4: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 082e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 082ec: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 082f0: s_cbranch_execz 12
    dd 0xdbfc0880, 0x06000002    ; 082f4: ds_load_b128 v[6:9], v2 offset:2176
    dd 0x38080822    ; 082fc: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 08300: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 08304: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010304    ; 0830c: v_lshl_add_u64 v[4:5], v[4:5], 1, v[0:1]
    dd 0xbfc60000    ; 08314: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 08318: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 08324: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 08328: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38080690    ; 0832c: v_or_b32_e32 v4, 16, v3
    dd 0xbe80007e    ; 08330: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 08334: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 08338: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 0833c: s_cbranch_execz 12
    dd 0xdbfc1100, 0x06000002    ; 08340: ds_load_b128 v[6:9], v2 offset:4352
    dd 0x38080822    ; 08348: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 0834c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 08350: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010304    ; 08358: v_lshl_add_u64 v[4:5], v[4:5], 1, v[0:1]
    dd 0xbfc60000    ; 08360: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 08364: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 08370: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 08374: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38080698    ; 08378: v_or_b32_e32 v4, 24, v3
    dd 0xbe80007e    ; 0837c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 08380: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 08384: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 08388: s_cbranch_execz 12
    dd 0xdbfc1980, 0x06000002    ; 0838c: ds_load_b128 v[6:9], v2 offset:6528
    dd 0x38080822    ; 08394: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 08398: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 0839c: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010304    ; 083a4: v_lshl_add_u64 v[4:5], v[4:5], 1, v[0:1]
    dd 0xbfc60000    ; 083ac: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 083b0: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 083bc: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 083c0: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806a0    ; 083c4: v_or_b32_e32 v4, 32, v3
    dd 0xbe80007e    ; 083c8: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 083cc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 083d0: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 083d4: s_cbranch_execz 12
    dd 0xdbfc2200, 0x06000002    ; 083d8: ds_load_b128 v[6:9], v2 offset:8704
    dd 0x38080822    ; 083e0: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 083e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 083e8: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010304    ; 083f0: v_lshl_add_u64 v[4:5], v[4:5], 1, v[0:1]
    dd 0xbfc60000    ; 083f8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 083fc: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 08408: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 0840c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806a8    ; 08410: v_or_b32_e32 v4, 40, v3
    dd 0xbe80007e    ; 08414: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 08418: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 0841c: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 08420: s_cbranch_execz 12
    dd 0xdbfc2a80, 0x06000002    ; 08424: ds_load_b128 v[6:9], v2 offset:10880
    dd 0x38080822    ; 0842c: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 08430: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 08434: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010304    ; 0843c: v_lshl_add_u64 v[4:5], v[4:5], 1, v[0:1]
    dd 0xbfc60000    ; 08444: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 08448: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 08454: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 08458: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806b0    ; 0845c: v_or_b32_e32 v4, 48, v3
    dd 0xbe80007e    ; 08460: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 08464: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 08468: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 0846c: s_cbranch_execz 12
    dd 0xdbfc3300, 0x06000002    ; 08470: ds_load_b128 v[6:9], v2 offset:13056
    dd 0x38080822    ; 08478: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 0847c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 08480: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010304    ; 08488: v_lshl_add_u64 v[4:5], v[4:5], 1, v[0:1]
    dd 0xbfc60000    ; 08490: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 08494: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 084a0: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 084a4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806b8    ; 084a8: v_or_b32_e32 v4, 56, v3
    dd 0xbe80007e    ; 084ac: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 084b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 084b4: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 084b8: s_cbranch_execz 12
    dd 0xdbfc3b80, 0x06000002    ; 084bc: ds_load_b128 v[6:9], v2 offset:15232
    dd 0x38080822    ; 084c4: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 084c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 084cc: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010304    ; 084d4: v_lshl_add_u64 v[4:5], v[4:5], 1, v[0:1]
    dd 0xbfc60000    ; 084dc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 084e0: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 084ec: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 084f0: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806c0    ; 084f4: v_or_b32_e32 v4, 64, v3
    dd 0xbe80007e    ; 084f8: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 084fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 08500: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 08504: s_cbranch_execz 12
    dd 0xdbfc4400, 0x06000002    ; 08508: ds_load_b128 v[6:9], v2 offset:17408
    dd 0x38080822    ; 08510: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 08514: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 08518: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010304    ; 08520: v_lshl_add_u64 v[4:5], v[4:5], 1, v[0:1]
    dd 0xbfc60000    ; 08528: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 0852c: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 08538: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 0853c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806ff, 0x00000048    ; 08540: v_or_b32_e32 v4, 0x48, v3
    dd 0xbe80007e    ; 08548: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 0854c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 08550: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 08554: s_cbranch_execz 12
    dd 0xdbfc4c80, 0x06000002    ; 08558: ds_load_b128 v[6:9], v2 offset:19584
    dd 0x4a080822    ; 08560: v_add_nc_u32_e32 v4, s34, v4
    dd 0xbf870091    ; 08564: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 08568: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010304    ; 08570: v_lshl_add_u64 v[4:5], v[4:5], 1, v[0:1]
    dd 0xbfc60000    ; 08578: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 0857c: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 08588: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 0858c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806ff, 0x00000050    ; 08590: v_or_b32_e32 v4, 0x50, v3
    dd 0xbe80007e    ; 08598: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 0859c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 085a0: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 085a4: s_cbranch_execz 12
    dd 0xdbfc5500, 0x06000002    ; 085a8: ds_load_b128 v[6:9], v2 offset:21760
    dd 0x4a080822    ; 085b0: v_add_nc_u32_e32 v4, s34, v4
    dd 0xbf870091    ; 085b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 085b8: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010304    ; 085c0: v_lshl_add_u64 v[4:5], v[4:5], 1, v[0:1]
    dd 0xbfc60000    ; 085c8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 085cc: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 085d8: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 085dc: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806ff, 0x00000058    ; 085e0: v_or_b32_e32 v4, 0x58, v3
    dd 0xbe80007e    ; 085e8: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 085ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 085f0: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 085f4: s_cbranch_execz 12
    dd 0xdbfc5d80, 0x06000002    ; 085f8: ds_load_b128 v[6:9], v2 offset:23936
    dd 0x4a080822    ; 08600: v_add_nc_u32_e32 v4, s34, v4
    dd 0xbf870091    ; 08604: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 08608: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010304    ; 08610: v_lshl_add_u64 v[4:5], v[4:5], 1, v[0:1]
    dd 0xbfc60000    ; 08618: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 0861c: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 08628: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 0862c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806ff, 0x00000060    ; 08630: v_or_b32_e32 v4, 0x60, v3
    dd 0xbe80007e    ; 08638: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 0863c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 08640: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 08644: s_cbranch_execz 12
    dd 0xdbfc6600, 0x06000002    ; 08648: ds_load_b128 v[6:9], v2 offset:26112
    dd 0x4a080822    ; 08650: v_add_nc_u32_e32 v4, s34, v4
    dd 0xbf870091    ; 08654: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 08658: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010304    ; 08660: v_lshl_add_u64 v[4:5], v[4:5], 1, v[0:1]
    dd 0xbfc60000    ; 08668: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 0866c: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 08678: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 0867c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806ff, 0x00000068    ; 08680: v_or_b32_e32 v4, 0x68, v3
    dd 0xbe80007e    ; 08688: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 0868c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 08690: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 08694: s_cbranch_execz 12
    dd 0xdbfc6e80, 0x06000002    ; 08698: ds_load_b128 v[6:9], v2 offset:28288
    dd 0x4a080822    ; 086a0: v_add_nc_u32_e32 v4, s34, v4
    dd 0xbf870091    ; 086a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 086a8: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010304    ; 086b0: v_lshl_add_u64 v[4:5], v[4:5], 1, v[0:1]
    dd 0xbfc60000    ; 086b8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 086bc: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 086c8: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 086cc: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806ff, 0x00000070    ; 086d0: v_or_b32_e32 v4, 0x70, v3
    dd 0xbe80007e    ; 086d8: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 086dc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 086e0: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 086e4: s_cbranch_execz 12
    dd 0xdbfc7700, 0x06000002    ; 086e8: ds_load_b128 v[6:9], v2 offset:30464
    dd 0x4a080822    ; 086f0: v_add_nc_u32_e32 v4, s34, v4
    dd 0xbf870091    ; 086f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 086f8: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010304    ; 08700: v_lshl_add_u64 v[4:5], v[4:5], 1, v[0:1]
    dd 0xbfc60000    ; 08708: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 0870c: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 08718: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 0871c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380606ff, 0x00000078    ; 08720: v_or_b32_e32 v3, 0x78, v3
    dd 0xbe80007e    ; 08728: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 0872c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 08730: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa505c3    ; 08734: s_cbranch_execz 1475
    dd 0xdbfc7f80, 0x04000002    ; 08738: ds_load_b128 v[4:7], v2 offset:32640
    dd 0x4a040622    ; 08740: v_add_nc_u32_e32 v2, s34, v3
    dd 0xbf870091    ; 08744: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0002, 0x02020411    ; 08748: v_mad_nc_u64_u32 v[2:3], s17, v2, 0
    dd 0xd6520000, 0x04010302    ; 08750: v_lshl_add_u64 v[0:1], v[2:3], 1, v[0:1]
    dd 0xbfc60000    ; 08758: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000000    ; 0875c: global_store_b128 v[0:1], v[4:7], off
    dd 0xbfb60003    ; 08768: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 0876c: s_endpgm
    dd 0xbe84007e    ; 08770: s_mov_b32 s4, exec_lo
    dd 0x7d981c21    ; 08774: v_cmpx_gt_u32_e32 s33, v14
    dd 0xbfa5001c    ; 08778: s_cbranch_execz 28
    dd 0x38201c22    ; 0877c: v_or_b32_e32 v16, s34, v14
    dd 0xdbfc0000, 0x0000000f    ; 08780: ds_load_b128 v[0:3], v15
    dd 0x8b077e06    ; 08788: s_and_b32 s7, s6, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 0878c: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 08794: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 08798: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 087a0: s_cbranch_scc0 6
    dd 0xbf870001    ; 087a4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 087a8: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 087ac: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 087b0: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e05    ; 087bc: s_and_b32 s7, s5, exec_lo
    dd 0xbfa205a2    ; 087c0: s_cbranch_scc1 1442
    dd 0x8b077e03    ; 087c4: s_and_b32 s7, s3, exec_lo
    dd 0xbfa205a8    ; 087c8: s_cbranch_scc1 1448
    dd 0x8b077e02    ; 087cc: s_and_b32 s7, s2, exec_lo
    dd 0xbfa10005    ; 087d0: s_cbranch_scc0 5
    dd 0x5018090c    ; 087d4: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 087d8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 087dc: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 087e8: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 087ec: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 087f0: s_wait_dscnt 0x0
    dd 0x38001c88    ; 087f4: v_or_b32_e32 v0, 8, v14
    dd 0xbe84007e    ; 087f8: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 087fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 08800: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa5001c    ; 08804: s_cbranch_execz 28
    dd 0x38200022    ; 08808: v_or_b32_e32 v16, s34, v0
    dd 0xdbfc0880, 0x0000000f    ; 0880c: ds_load_b128 v[0:3], v15 offset:2176
    dd 0x8b077e06    ; 08814: s_and_b32 s7, s6, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 08818: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 08820: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 08824: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 0882c: s_cbranch_scc0 6
    dd 0xbf870001    ; 08830: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 08834: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 08838: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0883c: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e05    ; 08848: s_and_b32 s7, s5, exec_lo
    dd 0xbfa20590    ; 0884c: s_cbranch_scc1 1424
    dd 0x8b077e03    ; 08850: s_and_b32 s7, s3, exec_lo
    dd 0xbfa20596    ; 08854: s_cbranch_scc1 1430
    dd 0x8b077e02    ; 08858: s_and_b32 s7, s2, exec_lo
    dd 0xbfa10005    ; 0885c: s_cbranch_scc0 5
    dd 0x5018090c    ; 08860: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 08864: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 08868: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 08874: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 08878: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 0887c: s_wait_dscnt 0x0
    dd 0x38001c90    ; 08880: v_or_b32_e32 v0, 16, v14
    dd 0xbe84007e    ; 08884: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 08888: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 0888c: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa5001c    ; 08890: s_cbranch_execz 28
    dd 0x38200022    ; 08894: v_or_b32_e32 v16, s34, v0
    dd 0xdbfc1100, 0x0000000f    ; 08898: ds_load_b128 v[0:3], v15 offset:4352
    dd 0x8b077e06    ; 088a0: s_and_b32 s7, s6, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 088a4: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 088ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 088b0: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 088b8: s_cbranch_scc0 6
    dd 0xbf870001    ; 088bc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 088c0: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 088c4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 088c8: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e05    ; 088d4: s_and_b32 s7, s5, exec_lo
    dd 0xbfa2057e    ; 088d8: s_cbranch_scc1 1406
    dd 0x8b077e03    ; 088dc: s_and_b32 s7, s3, exec_lo
    dd 0xbfa20584    ; 088e0: s_cbranch_scc1 1412
    dd 0x8b077e02    ; 088e4: s_and_b32 s7, s2, exec_lo
    dd 0xbfa10005    ; 088e8: s_cbranch_scc0 5
    dd 0x5018090c    ; 088ec: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 088f0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 088f4: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 08900: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 08904: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 08908: s_wait_dscnt 0x0
    dd 0x38001c98    ; 0890c: v_or_b32_e32 v0, 24, v14
    dd 0xbe84007e    ; 08910: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 08914: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 08918: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa5001c    ; 0891c: s_cbranch_execz 28
    dd 0x38200022    ; 08920: v_or_b32_e32 v16, s34, v0
    dd 0xdbfc1980, 0x0000000f    ; 08924: ds_load_b128 v[0:3], v15 offset:6528
    dd 0x8b077e06    ; 0892c: s_and_b32 s7, s6, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 08930: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 08938: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 0893c: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 08944: s_cbranch_scc0 6
    dd 0xbf870001    ; 08948: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 0894c: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 08950: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 08954: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e05    ; 08960: s_and_b32 s7, s5, exec_lo
    dd 0xbfa2056c    ; 08964: s_cbranch_scc1 1388
    dd 0x8b077e03    ; 08968: s_and_b32 s7, s3, exec_lo
    dd 0xbfa20572    ; 0896c: s_cbranch_scc1 1394
    dd 0x8b077e02    ; 08970: s_and_b32 s7, s2, exec_lo
    dd 0xbfa10005    ; 08974: s_cbranch_scc0 5
    dd 0x5018090c    ; 08978: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 0897c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 08980: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 0898c: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 08990: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 08994: s_wait_dscnt 0x0
    dd 0x38001ca0    ; 08998: v_or_b32_e32 v0, 32, v14
    dd 0xbe84007e    ; 0899c: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 089a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 089a4: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa5001c    ; 089a8: s_cbranch_execz 28
    dd 0x38200022    ; 089ac: v_or_b32_e32 v16, s34, v0
    dd 0xdbfc2200, 0x0000000f    ; 089b0: ds_load_b128 v[0:3], v15 offset:8704
    dd 0x8b077e06    ; 089b8: s_and_b32 s7, s6, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 089bc: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 089c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 089c8: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 089d0: s_cbranch_scc0 6
    dd 0xbf870001    ; 089d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 089d8: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 089dc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 089e0: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e05    ; 089ec: s_and_b32 s7, s5, exec_lo
    dd 0xbfa2055a    ; 089f0: s_cbranch_scc1 1370
    dd 0x8b077e03    ; 089f4: s_and_b32 s7, s3, exec_lo
    dd 0xbfa20560    ; 089f8: s_cbranch_scc1 1376
    dd 0x8b077e02    ; 089fc: s_and_b32 s7, s2, exec_lo
    dd 0xbfa10005    ; 08a00: s_cbranch_scc0 5
    dd 0x5018090c    ; 08a04: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 08a08: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 08a0c: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 08a18: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 08a1c: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 08a20: s_wait_dscnt 0x0
    dd 0x38001ca8    ; 08a24: v_or_b32_e32 v0, 40, v14
    dd 0xbe84007e    ; 08a28: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 08a2c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 08a30: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa5001c    ; 08a34: s_cbranch_execz 28
    dd 0x38200022    ; 08a38: v_or_b32_e32 v16, s34, v0
    dd 0xdbfc2a80, 0x0000000f    ; 08a3c: ds_load_b128 v[0:3], v15 offset:10880
    dd 0x8b077e06    ; 08a44: s_and_b32 s7, s6, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 08a48: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 08a50: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 08a54: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 08a5c: s_cbranch_scc0 6
    dd 0xbf870001    ; 08a60: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 08a64: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 08a68: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 08a6c: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e05    ; 08a78: s_and_b32 s7, s5, exec_lo
    dd 0xbfa20548    ; 08a7c: s_cbranch_scc1 1352
    dd 0x8b077e03    ; 08a80: s_and_b32 s7, s3, exec_lo
    dd 0xbfa2054e    ; 08a84: s_cbranch_scc1 1358
    dd 0x8b077e02    ; 08a88: s_and_b32 s7, s2, exec_lo
    dd 0xbfa10005    ; 08a8c: s_cbranch_scc0 5
    dd 0x5018090c    ; 08a90: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 08a94: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 08a98: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 08aa4: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 08aa8: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 08aac: s_wait_dscnt 0x0
    dd 0x38001cb0    ; 08ab0: v_or_b32_e32 v0, 48, v14
    dd 0xbe84007e    ; 08ab4: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 08ab8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 08abc: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa5001c    ; 08ac0: s_cbranch_execz 28
    dd 0x38200022    ; 08ac4: v_or_b32_e32 v16, s34, v0
    dd 0xdbfc3300, 0x0000000f    ; 08ac8: ds_load_b128 v[0:3], v15 offset:13056
    dd 0x8b077e06    ; 08ad0: s_and_b32 s7, s6, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 08ad4: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 08adc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 08ae0: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 08ae8: s_cbranch_scc0 6
    dd 0xbf870001    ; 08aec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 08af0: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 08af4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 08af8: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e05    ; 08b04: s_and_b32 s7, s5, exec_lo
    dd 0xbfa20536    ; 08b08: s_cbranch_scc1 1334
    dd 0x8b077e03    ; 08b0c: s_and_b32 s7, s3, exec_lo
    dd 0xbfa2053c    ; 08b10: s_cbranch_scc1 1340
    dd 0x8b077e02    ; 08b14: s_and_b32 s7, s2, exec_lo
    dd 0xbfa10005    ; 08b18: s_cbranch_scc0 5
    dd 0x5018090c    ; 08b1c: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 08b20: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 08b24: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 08b30: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 08b34: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 08b38: s_wait_dscnt 0x0
    dd 0x38001cb8    ; 08b3c: v_or_b32_e32 v0, 56, v14
    dd 0xbe84007e    ; 08b40: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 08b44: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 08b48: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa5001c    ; 08b4c: s_cbranch_execz 28
    dd 0x38200022    ; 08b50: v_or_b32_e32 v16, s34, v0
    dd 0xdbfc3b80, 0x0000000f    ; 08b54: ds_load_b128 v[0:3], v15 offset:15232
    dd 0x8b077e06    ; 08b5c: s_and_b32 s7, s6, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 08b60: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 08b68: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 08b6c: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 08b74: s_cbranch_scc0 6
    dd 0xbf870001    ; 08b78: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 08b7c: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 08b80: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 08b84: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e05    ; 08b90: s_and_b32 s7, s5, exec_lo
    dd 0xbfa20524    ; 08b94: s_cbranch_scc1 1316
    dd 0x8b077e03    ; 08b98: s_and_b32 s7, s3, exec_lo
    dd 0xbfa2052a    ; 08b9c: s_cbranch_scc1 1322
    dd 0x8b077e02    ; 08ba0: s_and_b32 s7, s2, exec_lo
    dd 0xbfa10005    ; 08ba4: s_cbranch_scc0 5
    dd 0x5018090c    ; 08ba8: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 08bac: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 08bb0: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 08bbc: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 08bc0: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 08bc4: s_wait_dscnt 0x0
    dd 0x38001cc0    ; 08bc8: v_or_b32_e32 v0, 64, v14
    dd 0xbe84007e    ; 08bcc: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 08bd0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 08bd4: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa5001c    ; 08bd8: s_cbranch_execz 28
    dd 0x38200022    ; 08bdc: v_or_b32_e32 v16, s34, v0
    dd 0xdbfc4400, 0x0000000f    ; 08be0: ds_load_b128 v[0:3], v15 offset:17408
    dd 0x8b077e06    ; 08be8: s_and_b32 s7, s6, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 08bec: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 08bf4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 08bf8: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 08c00: s_cbranch_scc0 6
    dd 0xbf870001    ; 08c04: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 08c08: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 08c0c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 08c10: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e05    ; 08c1c: s_and_b32 s7, s5, exec_lo
    dd 0xbfa20512    ; 08c20: s_cbranch_scc1 1298
    dd 0x8b077e03    ; 08c24: s_and_b32 s7, s3, exec_lo
    dd 0xbfa20518    ; 08c28: s_cbranch_scc1 1304
    dd 0x8b077e02    ; 08c2c: s_and_b32 s7, s2, exec_lo
    dd 0xbfa10005    ; 08c30: s_cbranch_scc0 5
    dd 0x5018090c    ; 08c34: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 08c38: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 08c3c: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 08c48: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 08c4c: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 08c50: s_wait_dscnt 0x0
    dd 0x38001cff, 0x00000048    ; 08c54: v_or_b32_e32 v0, 0x48, v14
    dd 0xbe84007e    ; 08c5c: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 08c60: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 08c64: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa5001c    ; 08c68: s_cbranch_execz 28
    dd 0x4a200022    ; 08c6c: v_add_nc_u32_e32 v16, s34, v0
    dd 0xdbfc4c80, 0x0000000f    ; 08c70: ds_load_b128 v[0:3], v15 offset:19584
    dd 0x8b077e06    ; 08c78: s_and_b32 s7, s6, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 08c7c: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 08c84: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 08c88: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 08c90: s_cbranch_scc0 6
    dd 0xbf870001    ; 08c94: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 08c98: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 08c9c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 08ca0: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e05    ; 08cac: s_and_b32 s7, s5, exec_lo
    dd 0xbfa204ff    ; 08cb0: s_cbranch_scc1 1279
    dd 0x8b077e03    ; 08cb4: s_and_b32 s7, s3, exec_lo
    dd 0xbfa20505    ; 08cb8: s_cbranch_scc1 1285
    dd 0x8b077e02    ; 08cbc: s_and_b32 s7, s2, exec_lo
    dd 0xbfa10005    ; 08cc0: s_cbranch_scc0 5
    dd 0x5018090c    ; 08cc4: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 08cc8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 08ccc: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 08cd8: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 08cdc: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 08ce0: s_wait_dscnt 0x0
    dd 0x38001cff, 0x00000050    ; 08ce4: v_or_b32_e32 v0, 0x50, v14
    dd 0xbe84007e    ; 08cec: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 08cf0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 08cf4: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa5001c    ; 08cf8: s_cbranch_execz 28
    dd 0x4a200022    ; 08cfc: v_add_nc_u32_e32 v16, s34, v0
    dd 0xdbfc5500, 0x0000000f    ; 08d00: ds_load_b128 v[0:3], v15 offset:21760
    dd 0x8b077e06    ; 08d08: s_and_b32 s7, s6, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 08d0c: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 08d14: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 08d18: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 08d20: s_cbranch_scc0 6
    dd 0xbf870001    ; 08d24: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 08d28: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 08d2c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 08d30: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e05    ; 08d3c: s_and_b32 s7, s5, exec_lo
    dd 0xbfa204ec    ; 08d40: s_cbranch_scc1 1260
    dd 0x8b077e03    ; 08d44: s_and_b32 s7, s3, exec_lo
    dd 0xbfa204f2    ; 08d48: s_cbranch_scc1 1266
    dd 0x8b077e02    ; 08d4c: s_and_b32 s7, s2, exec_lo
    dd 0xbfa10005    ; 08d50: s_cbranch_scc0 5
    dd 0x5018090c    ; 08d54: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 08d58: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 08d5c: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 08d68: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 08d6c: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 08d70: s_wait_dscnt 0x0
    dd 0x38001cff, 0x00000058    ; 08d74: v_or_b32_e32 v0, 0x58, v14
    dd 0xbe84007e    ; 08d7c: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 08d80: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 08d84: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa5001c    ; 08d88: s_cbranch_execz 28
    dd 0x4a200022    ; 08d8c: v_add_nc_u32_e32 v16, s34, v0
    dd 0xdbfc5d80, 0x0000000f    ; 08d90: ds_load_b128 v[0:3], v15 offset:23936
    dd 0x8b077e06    ; 08d98: s_and_b32 s7, s6, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 08d9c: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 08da4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 08da8: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 08db0: s_cbranch_scc0 6
    dd 0xbf870001    ; 08db4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 08db8: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 08dbc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 08dc0: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e05    ; 08dcc: s_and_b32 s7, s5, exec_lo
    dd 0xbfa204d9    ; 08dd0: s_cbranch_scc1 1241
    dd 0x8b077e03    ; 08dd4: s_and_b32 s7, s3, exec_lo
    dd 0xbfa204df    ; 08dd8: s_cbranch_scc1 1247
    dd 0x8b077e02    ; 08ddc: s_and_b32 s7, s2, exec_lo
    dd 0xbfa10005    ; 08de0: s_cbranch_scc0 5
    dd 0x5018090c    ; 08de4: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 08de8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 08dec: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 08df8: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 08dfc: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 08e00: s_wait_dscnt 0x0
    dd 0x38001cff, 0x00000060    ; 08e04: v_or_b32_e32 v0, 0x60, v14
    dd 0xbe84007e    ; 08e0c: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 08e10: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 08e14: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa5001c    ; 08e18: s_cbranch_execz 28
    dd 0x4a200022    ; 08e1c: v_add_nc_u32_e32 v16, s34, v0
    dd 0xdbfc6600, 0x0000000f    ; 08e20: ds_load_b128 v[0:3], v15 offset:26112
    dd 0x8b077e06    ; 08e28: s_and_b32 s7, s6, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 08e2c: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 08e34: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 08e38: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 08e40: s_cbranch_scc0 6
    dd 0xbf870001    ; 08e44: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 08e48: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 08e4c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 08e50: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e05    ; 08e5c: s_and_b32 s7, s5, exec_lo
    dd 0xbfa204c6    ; 08e60: s_cbranch_scc1 1222
    dd 0x8b077e03    ; 08e64: s_and_b32 s7, s3, exec_lo
    dd 0xbfa204cc    ; 08e68: s_cbranch_scc1 1228
    dd 0x8b077e02    ; 08e6c: s_and_b32 s7, s2, exec_lo
    dd 0xbfa10005    ; 08e70: s_cbranch_scc0 5
    dd 0x5018090c    ; 08e74: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 08e78: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 08e7c: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 08e88: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 08e8c: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 08e90: s_wait_dscnt 0x0
    dd 0x38001cff, 0x00000068    ; 08e94: v_or_b32_e32 v0, 0x68, v14
    dd 0xbe84007e    ; 08e9c: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 08ea0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 08ea4: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa5001c    ; 08ea8: s_cbranch_execz 28
    dd 0x4a200022    ; 08eac: v_add_nc_u32_e32 v16, s34, v0
    dd 0xdbfc6e80, 0x0000000f    ; 08eb0: ds_load_b128 v[0:3], v15 offset:28288
    dd 0x8b077e06    ; 08eb8: s_and_b32 s7, s6, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 08ebc: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 08ec4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 08ec8: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 08ed0: s_cbranch_scc0 6
    dd 0xbf870001    ; 08ed4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 08ed8: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 08edc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 08ee0: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e05    ; 08eec: s_and_b32 s7, s5, exec_lo
    dd 0xbfa204b3    ; 08ef0: s_cbranch_scc1 1203
    dd 0x8b077e03    ; 08ef4: s_and_b32 s7, s3, exec_lo
    dd 0xbfa204b9    ; 08ef8: s_cbranch_scc1 1209
    dd 0x8b077e02    ; 08efc: s_and_b32 s7, s2, exec_lo
    dd 0xbfa10005    ; 08f00: s_cbranch_scc0 5
    dd 0x5018090c    ; 08f04: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 08f08: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 08f0c: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 08f18: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 08f1c: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 08f20: s_wait_dscnt 0x0
    dd 0x38001cff, 0x00000070    ; 08f24: v_or_b32_e32 v0, 0x70, v14
    dd 0xbe84007e    ; 08f2c: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 08f30: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 08f34: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa5001c    ; 08f38: s_cbranch_execz 28
    dd 0x4a200022    ; 08f3c: v_add_nc_u32_e32 v16, s34, v0
    dd 0xdbfc7700, 0x0000000f    ; 08f40: ds_load_b128 v[0:3], v15 offset:30464
    dd 0x8b077e06    ; 08f48: s_and_b32 s7, s6, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 08f4c: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 08f54: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 08f58: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 08f60: s_cbranch_scc0 6
    dd 0xbf870001    ; 08f64: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 08f68: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 08f6c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 08f70: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e05    ; 08f7c: s_and_b32 s7, s5, exec_lo
    dd 0xbfa204a0    ; 08f80: s_cbranch_scc1 1184
    dd 0x8b077e03    ; 08f84: s_and_b32 s7, s3, exec_lo
    dd 0xbfa204a6    ; 08f88: s_cbranch_scc1 1190
    dd 0x8b077e02    ; 08f8c: s_and_b32 s7, s2, exec_lo
    dd 0xbfa10005    ; 08f90: s_cbranch_scc0 5
    dd 0x5018090c    ; 08f94: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 08f98: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 08f9c: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 08fa8: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 08fac: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 08fb0: s_wait_dscnt 0x0
    dd 0x38001cff, 0x00000078    ; 08fb4: v_or_b32_e32 v0, 0x78, v14
    dd 0xbe84007e    ; 08fbc: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 08fc0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 08fc4: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa5039e    ; 08fc8: s_cbranch_execz 926
    dd 0x4a1c0022    ; 08fcc: v_add_nc_u32_e32 v14, s34, v0
    dd 0xdbfc7f80, 0x0000000f    ; 08fd0: ds_load_b128 v[0:3], v15 offset:32640
    dd 0xd6fa000c, 0x02021c00    ; 08fd8: v_mad_nc_u64_u32 v[12:13], s0, v14, 0
    dd 0x8b007e06    ; 08fe0: s_and_b32 s0, s6, exec_lo
    dd 0xbf870001    ; 08fe4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04361c01    ; 08fe8: v_mad_u32 v13, s1, v14, v13
    dd 0xbfa10006    ; 08ff0: s_cbranch_scc0 6
    dd 0xbf870001    ; 08ff4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5014150c    ; 08ff8: v_add_nc_u64_e32 v[10:11], v[12:13], v[10:11]
    dd 0xbfc60000    ; 08ffc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000a    ; 09000: global_store_b128 v[10:11], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e05    ; 0900c: s_and_b32 s0, s5, exec_lo
    dd 0xbfa2048d    ; 09010: s_cbranch_scc1 1165
    dd 0x8b007e03    ; 09014: s_and_b32 s0, s3, exec_lo
    dd 0xbfa20493    ; 09018: s_cbranch_scc1 1171
    dd 0x8b007e02    ; 0901c: s_and_b32 s0, s2, exec_lo
    dd 0xbfa10005    ; 09020: s_cbranch_scc0 5
    dd 0x5008090c    ; 09024: v_add_nc_u64_e32 v[4:5], v[12:13], v[4:5]
    dd 0xbfc60000    ; 09028: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000004    ; 0902c: global_store_b128 v[4:5], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 09038: s_wait_xcnt 0x0
    dd 0xbfb00000    ; 0903c: s_endpgm
    dd 0xbe80007e    ; 09040: s_mov_b32 s0, exec_lo
    dd 0x7d980621    ; 09044: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000c    ; 09048: s_cbranch_execz 12
    dd 0xdbfc0000, 0x04000002    ; 0904c: ds_load_b128 v[4:7], v2
    dd 0x38100622    ; 09054: v_or_b32_e32 v8, s34, v3
    dd 0xbf870091    ; 09058: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0008, 0x02021011    ; 0905c: v_mad_nc_u64_u32 v[8:9], s17, v8, 0
    dd 0xd6520008, 0x04010508    ; 09064: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 0906c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 09070: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 0907c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09080: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38080684    ; 09084: v_or_b32_e32 v4, 4, v3
    dd 0xbe80007e    ; 09088: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 0908c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 09090: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 09094: s_cbranch_execz 12
    dd 0xdbfc0840, 0x06000002    ; 09098: ds_load_b128 v[6:9], v2 offset:2112
    dd 0x38080822    ; 090a0: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 090a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 090a8: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 090b0: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 090b8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 090bc: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 090c8: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 090cc: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38080688    ; 090d0: v_or_b32_e32 v4, 8, v3
    dd 0xbe80007e    ; 090d4: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 090d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 090dc: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 090e0: s_cbranch_execz 12
    dd 0xdbfc1080, 0x06000002    ; 090e4: ds_load_b128 v[6:9], v2 offset:4224
    dd 0x38080822    ; 090ec: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 090f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 090f4: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 090fc: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 09104: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 09108: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 09114: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09118: s_or_b32 exec_lo, exec_lo, s0
    dd 0x3808068c    ; 0911c: v_or_b32_e32 v4, 12, v3
    dd 0xbe80007e    ; 09120: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 09124: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 09128: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 0912c: s_cbranch_execz 12
    dd 0xdbfc18c0, 0x06000002    ; 09130: ds_load_b128 v[6:9], v2 offset:6336
    dd 0x38080822    ; 09138: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 0913c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 09140: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 09148: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 09150: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 09154: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 09160: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09164: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38080690    ; 09168: v_or_b32_e32 v4, 16, v3
    dd 0xbe80007e    ; 0916c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 09170: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 09174: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 09178: s_cbranch_execz 12
    dd 0xdbfc2100, 0x06000002    ; 0917c: ds_load_b128 v[6:9], v2 offset:8448
    dd 0x38080822    ; 09184: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 09188: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 0918c: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 09194: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 0919c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 091a0: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 091ac: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 091b0: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38080694    ; 091b4: v_or_b32_e32 v4, 20, v3
    dd 0xbe80007e    ; 091b8: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 091bc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 091c0: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 091c4: s_cbranch_execz 12
    dd 0xdbfc2940, 0x06000002    ; 091c8: ds_load_b128 v[6:9], v2 offset:10560
    dd 0x38080822    ; 091d0: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 091d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 091d8: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 091e0: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 091e8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 091ec: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 091f8: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 091fc: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38080698    ; 09200: v_or_b32_e32 v4, 24, v3
    dd 0xbe80007e    ; 09204: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 09208: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 0920c: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 09210: s_cbranch_execz 12
    dd 0xdbfc3180, 0x06000002    ; 09214: ds_load_b128 v[6:9], v2 offset:12672
    dd 0x38080822    ; 0921c: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 09220: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 09224: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 0922c: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 09234: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 09238: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 09244: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09248: s_or_b32 exec_lo, exec_lo, s0
    dd 0x3808069c    ; 0924c: v_or_b32_e32 v4, 28, v3
    dd 0xbe80007e    ; 09250: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 09254: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 09258: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 0925c: s_cbranch_execz 12
    dd 0xdbfc39c0, 0x06000002    ; 09260: ds_load_b128 v[6:9], v2 offset:14784
    dd 0x38080822    ; 09268: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 0926c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 09270: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 09278: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 09280: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 09284: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 09290: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09294: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806a0    ; 09298: v_or_b32_e32 v4, 32, v3
    dd 0xbe80007e    ; 0929c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 092a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 092a4: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 092a8: s_cbranch_execz 12
    dd 0xdbfc4200, 0x06000002    ; 092ac: ds_load_b128 v[6:9], v2 offset:16896
    dd 0x38080822    ; 092b4: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 092b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 092bc: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 092c4: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 092cc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 092d0: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 092dc: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 092e0: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806a4    ; 092e4: v_or_b32_e32 v4, 36, v3
    dd 0xbe80007e    ; 092e8: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 092ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 092f0: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 092f4: s_cbranch_execz 12
    dd 0xdbfc4a40, 0x06000002    ; 092f8: ds_load_b128 v[6:9], v2 offset:19008
    dd 0x38080822    ; 09300: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 09304: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 09308: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 09310: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 09318: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 0931c: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 09328: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 0932c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806a8    ; 09330: v_or_b32_e32 v4, 40, v3
    dd 0xbe80007e    ; 09334: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 09338: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 0933c: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 09340: s_cbranch_execz 12
    dd 0xdbfc5280, 0x06000002    ; 09344: ds_load_b128 v[6:9], v2 offset:21120
    dd 0x38080822    ; 0934c: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 09350: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 09354: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 0935c: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 09364: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 09368: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 09374: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09378: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806ac    ; 0937c: v_or_b32_e32 v4, 44, v3
    dd 0xbe80007e    ; 09380: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 09384: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 09388: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 0938c: s_cbranch_execz 12
    dd 0xdbfc5ac0, 0x06000002    ; 09390: ds_load_b128 v[6:9], v2 offset:23232
    dd 0x38080822    ; 09398: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 0939c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 093a0: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 093a8: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 093b0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 093b4: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 093c0: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 093c4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806b0    ; 093c8: v_or_b32_e32 v4, 48, v3
    dd 0xbe80007e    ; 093cc: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 093d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 093d4: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 093d8: s_cbranch_execz 12
    dd 0xdbfc6300, 0x06000002    ; 093dc: ds_load_b128 v[6:9], v2 offset:25344
    dd 0x38080822    ; 093e4: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 093e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 093ec: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 093f4: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 093fc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 09400: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 0940c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09410: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806b4    ; 09414: v_or_b32_e32 v4, 52, v3
    dd 0xbe80007e    ; 09418: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 0941c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 09420: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 09424: s_cbranch_execz 12
    dd 0xdbfc6b40, 0x06000002    ; 09428: ds_load_b128 v[6:9], v2 offset:27456
    dd 0x38080822    ; 09430: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 09434: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 09438: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 09440: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 09448: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 0944c: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 09458: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 0945c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806b8    ; 09460: v_or_b32_e32 v4, 56, v3
    dd 0xbe80007e    ; 09464: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 09468: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 0946c: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 09470: s_cbranch_execz 12
    dd 0xdbfc7380, 0x06000002    ; 09474: ds_load_b128 v[6:9], v2 offset:29568
    dd 0x38080822    ; 0947c: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 09480: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 09484: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 0948c: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 09494: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 09498: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 094a4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 094a8: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806bc    ; 094ac: v_or_b32_e32 v4, 60, v3
    dd 0xbe80007e    ; 094b0: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 094b4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 094b8: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 094bc: s_cbranch_execz 12
    dd 0xdbfc7bc0, 0x06000002    ; 094c0: ds_load_b128 v[6:9], v2 offset:31680
    dd 0x38080822    ; 094c8: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 094cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 094d0: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 094d8: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 094e0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 094e4: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 094f0: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 094f4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806c0    ; 094f8: v_or_b32_e32 v4, 64, v3
    dd 0xbe80007e    ; 094fc: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 09500: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 09504: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 09508: s_cbranch_execz 12
    dd 0xdbfc8400, 0x06000002    ; 0950c: ds_load_b128 v[6:9], v2 offset:33792
    dd 0x38080822    ; 09514: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 09518: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 0951c: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 09524: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 0952c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 09530: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 0953c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09540: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806ff, 0x00000044    ; 09544: v_or_b32_e32 v4, 0x44, v3
    dd 0xbe80007e    ; 0954c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 09550: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 09554: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 09558: s_cbranch_execz 12
    dd 0xdbfc8c40, 0x06000002    ; 0955c: ds_load_b128 v[6:9], v2 offset:35904
    dd 0x38080822    ; 09564: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 09568: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 0956c: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 09574: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 0957c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 09580: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 0958c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09590: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806ff, 0x00000048    ; 09594: v_or_b32_e32 v4, 0x48, v3
    dd 0xbe80007e    ; 0959c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 095a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 095a4: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 095a8: s_cbranch_execz 12
    dd 0xdbfc9480, 0x06000002    ; 095ac: ds_load_b128 v[6:9], v2 offset:38016
    dd 0x38080822    ; 095b4: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 095b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 095bc: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 095c4: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 095cc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 095d0: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 095dc: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 095e0: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806ff, 0x0000004c    ; 095e4: v_or_b32_e32 v4, 0x4c, v3
    dd 0xbe80007e    ; 095ec: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 095f0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 095f4: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 095f8: s_cbranch_execz 12
    dd 0xdbfc9cc0, 0x06000002    ; 095fc: ds_load_b128 v[6:9], v2 offset:40128
    dd 0x38080822    ; 09604: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 09608: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 0960c: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 09614: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 0961c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 09620: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 0962c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09630: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806ff, 0x00000050    ; 09634: v_or_b32_e32 v4, 0x50, v3
    dd 0xbe80007e    ; 0963c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 09640: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 09644: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 09648: s_cbranch_execz 12
    dd 0xdbfca500, 0x06000002    ; 0964c: ds_load_b128 v[6:9], v2 offset:42240
    dd 0x38080822    ; 09654: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 09658: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 0965c: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 09664: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 0966c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 09670: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 0967c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09680: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806ff, 0x00000054    ; 09684: v_or_b32_e32 v4, 0x54, v3
    dd 0xbe80007e    ; 0968c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 09690: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 09694: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 09698: s_cbranch_execz 12
    dd 0xdbfcad40, 0x06000002    ; 0969c: ds_load_b128 v[6:9], v2 offset:44352
    dd 0x38080822    ; 096a4: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 096a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 096ac: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 096b4: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 096bc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 096c0: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 096cc: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 096d0: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806ff, 0x00000058    ; 096d4: v_or_b32_e32 v4, 0x58, v3
    dd 0xbe80007e    ; 096dc: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 096e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 096e4: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 096e8: s_cbranch_execz 12
    dd 0xdbfcb580, 0x06000002    ; 096ec: ds_load_b128 v[6:9], v2 offset:46464
    dd 0x38080822    ; 096f4: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 096f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 096fc: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 09704: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 0970c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 09710: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 0971c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09720: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806ff, 0x0000005c    ; 09724: v_or_b32_e32 v4, 0x5c, v3
    dd 0xbe80007e    ; 0972c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 09730: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 09734: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 09738: s_cbranch_execz 12
    dd 0xdbfcbdc0, 0x06000002    ; 0973c: ds_load_b128 v[6:9], v2 offset:48576
    dd 0x38080822    ; 09744: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 09748: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 0974c: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 09754: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 0975c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 09760: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 0976c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09770: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806ff, 0x00000060    ; 09774: v_or_b32_e32 v4, 0x60, v3
    dd 0xbe80007e    ; 0977c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 09780: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 09784: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 09788: s_cbranch_execz 12
    dd 0xdbfcc600, 0x06000002    ; 0978c: ds_load_b128 v[6:9], v2 offset:50688
    dd 0x38080822    ; 09794: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 09798: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 0979c: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 097a4: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 097ac: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 097b0: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 097bc: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 097c0: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806ff, 0x00000064    ; 097c4: v_or_b32_e32 v4, 0x64, v3
    dd 0xbe80007e    ; 097cc: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 097d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 097d4: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 097d8: s_cbranch_execz 12
    dd 0xdbfcce40, 0x06000002    ; 097dc: ds_load_b128 v[6:9], v2 offset:52800
    dd 0x4a080822    ; 097e4: v_add_nc_u32_e32 v4, s34, v4
    dd 0xbf870091    ; 097e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 097ec: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 097f4: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 097fc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 09800: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 0980c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09810: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806ff, 0x00000068    ; 09814: v_or_b32_e32 v4, 0x68, v3
    dd 0xbe80007e    ; 0981c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 09820: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 09824: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 09828: s_cbranch_execz 12
    dd 0xdbfcd680, 0x06000002    ; 0982c: ds_load_b128 v[6:9], v2 offset:54912
    dd 0x4a080822    ; 09834: v_add_nc_u32_e32 v4, s34, v4
    dd 0xbf870091    ; 09838: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 0983c: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 09844: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 0984c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 09850: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 0985c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09860: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806ff, 0x0000006c    ; 09864: v_or_b32_e32 v4, 0x6c, v3
    dd 0xbe80007e    ; 0986c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 09870: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 09874: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 09878: s_cbranch_execz 12
    dd 0xdbfcdec0, 0x06000002    ; 0987c: ds_load_b128 v[6:9], v2 offset:57024
    dd 0x4a080822    ; 09884: v_add_nc_u32_e32 v4, s34, v4
    dd 0xbf870091    ; 09888: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 0988c: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 09894: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 0989c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 098a0: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 098ac: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 098b0: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806ff, 0x00000070    ; 098b4: v_or_b32_e32 v4, 0x70, v3
    dd 0xbe80007e    ; 098bc: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 098c0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 098c4: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 098c8: s_cbranch_execz 12
    dd 0xdbfce700, 0x06000002    ; 098cc: ds_load_b128 v[6:9], v2 offset:59136
    dd 0x4a080822    ; 098d4: v_add_nc_u32_e32 v4, s34, v4
    dd 0xbf870091    ; 098d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 098dc: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 098e4: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 098ec: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 098f0: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 098fc: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09900: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806ff, 0x00000074    ; 09904: v_or_b32_e32 v4, 0x74, v3
    dd 0xbe80007e    ; 0990c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 09910: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 09914: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 09918: s_cbranch_execz 12
    dd 0xdbfcef40, 0x06000002    ; 0991c: ds_load_b128 v[6:9], v2 offset:61248
    dd 0x4a080822    ; 09924: v_add_nc_u32_e32 v4, s34, v4
    dd 0xbf870091    ; 09928: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 0992c: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 09934: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 0993c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 09940: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 0994c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 09950: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806ff, 0x00000078    ; 09954: v_or_b32_e32 v4, 0x78, v3
    dd 0xbe80007e    ; 0995c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 09960: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 09964: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 09968: s_cbranch_execz 12
    dd 0xdbfcf780, 0x06000002    ; 0996c: ds_load_b128 v[6:9], v2 offset:63360
    dd 0x4a080822    ; 09974: v_add_nc_u32_e32 v4, s34, v4
    dd 0xbf870091    ; 09978: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020811    ; 0997c: v_mad_nc_u64_u32 v[4:5], s17, v4, 0
    dd 0xd6520004, 0x04010504    ; 09984: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 0998c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 09990: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 0999c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 099a0: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380606ff, 0x0000007c    ; 099a4: v_or_b32_e32 v3, 0x7c, v3
    dd 0xbe80007e    ; 099ac: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 099b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 099b4: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa50122    ; 099b8: s_cbranch_execz 290
    dd 0xdbfcffc0, 0x04000002    ; 099bc: ds_load_b128 v[4:7], v2 offset:65472
    dd 0x4a040622    ; 099c4: v_add_nc_u32_e32 v2, s34, v3
    dd 0xbf870091    ; 099c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0002, 0x02020411    ; 099cc: v_mad_nc_u64_u32 v[2:3], s17, v2, 0
    dd 0xd6520000, 0x04010502    ; 099d4: v_lshl_add_u64 v[0:1], v[2:3], 2, v[0:1]
    dd 0xbfc60000    ; 099dc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000000    ; 099e0: global_store_b128 v[0:1], v[4:7], off
    dd 0xbfb60003    ; 099ec: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 099f0: s_endpgm
    dd 0xbf870001    ; 099f4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 099f8: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 099fc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09a00: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 09a0c: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1f5e6    ; 09a10: s_cbranch_scc0 62950
    dd 0xbf870001    ; 09a14: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 09a18: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 09a1c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09a20: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 09a2c: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2f5e0    ; 09a30: s_cbranch_scc1 62944
    dd 0xbfa0f5e4    ; 09a34: s_branch 62948
    dd 0xbf870001    ; 09a38: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 09a3c: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 09a40: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09a44: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 09a50: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1f5f2    ; 09a54: s_cbranch_scc0 62962
    dd 0xbf870001    ; 09a58: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 09a5c: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 09a60: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09a64: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 09a70: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2f5ec    ; 09a74: s_cbranch_scc1 62956
    dd 0xbfa0f5f0    ; 09a78: s_branch 62960
    dd 0xbf870001    ; 09a7c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 09a80: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 09a84: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09a88: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 09a94: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1f5fe    ; 09a98: s_cbranch_scc0 62974
    dd 0xbf870001    ; 09a9c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 09aa0: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 09aa4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09aa8: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 09ab4: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2f5f8    ; 09ab8: s_cbranch_scc1 62968
    dd 0xbfa0f5fc    ; 09abc: s_branch 62972
    dd 0xbf870001    ; 09ac0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 09ac4: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 09ac8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09acc: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 09ad8: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1f60a    ; 09adc: s_cbranch_scc0 62986
    dd 0xbf870001    ; 09ae0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 09ae4: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 09ae8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09aec: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 09af8: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2f604    ; 09afc: s_cbranch_scc1 62980
    dd 0xbfa0f608    ; 09b00: s_branch 62984
    dd 0xbf870001    ; 09b04: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 09b08: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 09b0c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09b10: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 09b1c: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1f616    ; 09b20: s_cbranch_scc0 62998
    dd 0xbf870001    ; 09b24: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 09b28: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 09b2c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09b30: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 09b3c: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2f610    ; 09b40: s_cbranch_scc1 62992
    dd 0xbfa0f614    ; 09b44: s_branch 62996
    dd 0xbf870001    ; 09b48: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 09b4c: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 09b50: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09b54: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 09b60: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1f622    ; 09b64: s_cbranch_scc0 63010
    dd 0xbf870001    ; 09b68: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 09b6c: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 09b70: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09b74: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 09b80: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2f61c    ; 09b84: s_cbranch_scc1 63004
    dd 0xbfa0f620    ; 09b88: s_branch 63008
    dd 0xbf870001    ; 09b8c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 09b90: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 09b94: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09b98: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 09ba4: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1f62e    ; 09ba8: s_cbranch_scc0 63022
    dd 0xbf870001    ; 09bac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 09bb0: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 09bb4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09bb8: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 09bc4: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2f628    ; 09bc8: s_cbranch_scc1 63016
    dd 0xbfa0f62c    ; 09bcc: s_branch 63020
    dd 0xbf870001    ; 09bd0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 09bd4: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 09bd8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09bdc: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 09be8: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1f63a    ; 09bec: s_cbranch_scc0 63034
    dd 0xbf870001    ; 09bf0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 09bf4: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 09bf8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09bfc: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 09c08: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2f634    ; 09c0c: s_cbranch_scc1 63028
    dd 0xbfa0f638    ; 09c10: s_branch 63032
    dd 0xbf870001    ; 09c14: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 09c18: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 09c1c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09c20: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 09c2c: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1f646    ; 09c30: s_cbranch_scc0 63046
    dd 0xbf870001    ; 09c34: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 09c38: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 09c3c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09c40: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 09c4c: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2f640    ; 09c50: s_cbranch_scc1 63040
    dd 0xbfa0f644    ; 09c54: s_branch 63044
    dd 0xbf870001    ; 09c58: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 09c5c: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 09c60: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09c64: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 09c70: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1f653    ; 09c74: s_cbranch_scc0 63059
    dd 0xbf870001    ; 09c78: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 09c7c: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 09c80: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09c84: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 09c90: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2f64d    ; 09c94: s_cbranch_scc1 63053
    dd 0xbfa0f651    ; 09c98: s_branch 63057
    dd 0xbf870001    ; 09c9c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 09ca0: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 09ca4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09ca8: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 09cb4: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1f660    ; 09cb8: s_cbranch_scc0 63072
    dd 0xbf870001    ; 09cbc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 09cc0: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 09cc4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09cc8: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 09cd4: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2f65a    ; 09cd8: s_cbranch_scc1 63066
    dd 0xbfa0f65e    ; 09cdc: s_branch 63070
    dd 0xbf870001    ; 09ce0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 09ce4: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 09ce8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09cec: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 09cf8: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1f66d    ; 09cfc: s_cbranch_scc0 63085
    dd 0xbf870001    ; 09d00: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 09d04: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 09d08: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09d0c: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 09d18: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2f667    ; 09d1c: s_cbranch_scc1 63079
    dd 0xbfa0f66b    ; 09d20: s_branch 63083
    dd 0xbf870001    ; 09d24: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 09d28: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 09d2c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09d30: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 09d3c: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1f67a    ; 09d40: s_cbranch_scc0 63098
    dd 0xbf870001    ; 09d44: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 09d48: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 09d4c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09d50: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 09d5c: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2f674    ; 09d60: s_cbranch_scc1 63092
    dd 0xbfa0f678    ; 09d64: s_branch 63096
    dd 0xbf870001    ; 09d68: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 09d6c: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 09d70: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09d74: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 09d80: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1f687    ; 09d84: s_cbranch_scc0 63111
    dd 0xbf870001    ; 09d88: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 09d8c: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 09d90: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09d94: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 09da0: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2f681    ; 09da4: s_cbranch_scc1 63105
    dd 0xbfa0f685    ; 09da8: s_branch 63109
    dd 0xbf870001    ; 09dac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 09db0: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 09db4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09db8: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 09dc4: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1f694    ; 09dc8: s_cbranch_scc0 63124
    dd 0xbf870001    ; 09dcc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 09dd0: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 09dd4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09dd8: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 09de4: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2f68e    ; 09de8: s_cbranch_scc1 63118
    dd 0xbfa0f692    ; 09dec: s_branch 63122
    dd 0xbf870001    ; 09df0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5010110c    ; 09df4: v_add_nc_u64_e32 v[8:9], v[12:13], v[8:9]
    dd 0xbfc60000    ; 09df8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000008    ; 09dfc: global_store_b128 v[8:9], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e03    ; 09e08: s_and_b32 s0, s3, exec_lo
    dd 0xbfa1f6a1    ; 09e0c: s_cbranch_scc0 63137
    dd 0xbf870001    ; 09e10: s_delay_alu instid0(VALU_DEP_1)
    dd 0x500c0d0c    ; 09e14: v_add_nc_u64_e32 v[6:7], v[12:13], v[6:7]
    dd 0xbfc60000    ; 09e18: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000006    ; 09e1c: global_store_b128 v[6:7], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e02    ; 09e28: s_and_b32 s0, s2, exec_lo
    dd 0xbfa10005    ; 09e2c: s_cbranch_scc0 5
    dd 0x5008090c    ; 09e30: v_add_nc_u64_e32 v[4:5], v[12:13], v[4:5]
    dd 0xbfc60000    ; 09e34: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000004    ; 09e38: global_store_b128 v[4:5], v[0:3], off scope:SCOPE_SYS
    dd 0xbfb60003    ; 09e44: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 09e48: s_endpgm
    dd 0xbf870001    ; 09e4c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 09e50: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 09e54: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09e58: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e03    ; 09e64: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1fa58    ; 09e68: s_cbranch_scc0 64088
    dd 0xbf870001    ; 09e6c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 09e70: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 09e74: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09e78: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e02    ; 09e84: s_and_b32 s7, s2, exec_lo
    dd 0xbfa2fa52    ; 09e88: s_cbranch_scc1 64082
    dd 0xbfa0fa56    ; 09e8c: s_branch 64086
    dd 0xbf870001    ; 09e90: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 09e94: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 09e98: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09e9c: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e03    ; 09ea8: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1fa6a    ; 09eac: s_cbranch_scc0 64106
    dd 0xbf870001    ; 09eb0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 09eb4: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 09eb8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09ebc: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e02    ; 09ec8: s_and_b32 s7, s2, exec_lo
    dd 0xbfa2fa64    ; 09ecc: s_cbranch_scc1 64100
    dd 0xbfa0fa68    ; 09ed0: s_branch 64104
    dd 0xbf870001    ; 09ed4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 09ed8: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 09edc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09ee0: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e03    ; 09eec: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1fa7c    ; 09ef0: s_cbranch_scc0 64124
    dd 0xbf870001    ; 09ef4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 09ef8: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 09efc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09f00: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e02    ; 09f0c: s_and_b32 s7, s2, exec_lo
    dd 0xbfa2fa76    ; 09f10: s_cbranch_scc1 64118
    dd 0xbfa0fa7a    ; 09f14: s_branch 64122
    dd 0xbf870001    ; 09f18: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 09f1c: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 09f20: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09f24: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e03    ; 09f30: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1fa8e    ; 09f34: s_cbranch_scc0 64142
    dd 0xbf870001    ; 09f38: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 09f3c: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 09f40: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09f44: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e02    ; 09f50: s_and_b32 s7, s2, exec_lo
    dd 0xbfa2fa88    ; 09f54: s_cbranch_scc1 64136
    dd 0xbfa0fa8c    ; 09f58: s_branch 64140
    dd 0xbf870001    ; 09f5c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 09f60: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 09f64: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09f68: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e03    ; 09f74: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1faa0    ; 09f78: s_cbranch_scc0 64160
    dd 0xbf870001    ; 09f7c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 09f80: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 09f84: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09f88: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e02    ; 09f94: s_and_b32 s7, s2, exec_lo
    dd 0xbfa2fa9a    ; 09f98: s_cbranch_scc1 64154
    dd 0xbfa0fa9e    ; 09f9c: s_branch 64158
    dd 0xbf870001    ; 09fa0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 09fa4: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 09fa8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09fac: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e03    ; 09fb8: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1fab2    ; 09fbc: s_cbranch_scc0 64178
    dd 0xbf870001    ; 09fc0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 09fc4: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 09fc8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09fcc: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e02    ; 09fd8: s_and_b32 s7, s2, exec_lo
    dd 0xbfa2faac    ; 09fdc: s_cbranch_scc1 64172
    dd 0xbfa0fab0    ; 09fe0: s_branch 64176
    dd 0xbf870001    ; 09fe4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 09fe8: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 09fec: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 09ff0: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e03    ; 09ffc: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1fac4    ; 0a000: s_cbranch_scc0 64196
    dd 0xbf870001    ; 0a004: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 0a008: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 0a00c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0a010: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e02    ; 0a01c: s_and_b32 s7, s2, exec_lo
    dd 0xbfa2fabe    ; 0a020: s_cbranch_scc1 64190
    dd 0xbfa0fac2    ; 0a024: s_branch 64194
    dd 0xbf870001    ; 0a028: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 0a02c: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 0a030: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0a034: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e03    ; 0a040: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1fad6    ; 0a044: s_cbranch_scc0 64214
    dd 0xbf870001    ; 0a048: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 0a04c: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 0a050: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0a054: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e02    ; 0a060: s_and_b32 s7, s2, exec_lo
    dd 0xbfa2fad0    ; 0a064: s_cbranch_scc1 64208
    dd 0xbfa0fad4    ; 0a068: s_branch 64212
    dd 0xbf870001    ; 0a06c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 0a070: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 0a074: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0a078: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e03    ; 0a084: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1fae8    ; 0a088: s_cbranch_scc0 64232
    dd 0xbf870001    ; 0a08c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 0a090: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 0a094: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0a098: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e02    ; 0a0a4: s_and_b32 s7, s2, exec_lo
    dd 0xbfa2fae2    ; 0a0a8: s_cbranch_scc1 64226
    dd 0xbfa0fae6    ; 0a0ac: s_branch 64230
    dd 0xbf870001    ; 0a0b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 0a0b4: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 0a0b8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0a0bc: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e03    ; 0a0c8: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1fafb    ; 0a0cc: s_cbranch_scc0 64251
    dd 0xbf870001    ; 0a0d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 0a0d4: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 0a0d8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0a0dc: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e02    ; 0a0e8: s_and_b32 s7, s2, exec_lo
    dd 0xbfa2faf5    ; 0a0ec: s_cbranch_scc1 64245
    dd 0xbfa0faf9    ; 0a0f0: s_branch 64249
    dd 0xbf870001    ; 0a0f4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 0a0f8: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 0a0fc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0a100: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e03    ; 0a10c: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1fb0e    ; 0a110: s_cbranch_scc0 64270
    dd 0xbf870001    ; 0a114: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 0a118: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 0a11c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0a120: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e02    ; 0a12c: s_and_b32 s7, s2, exec_lo
    dd 0xbfa2fb08    ; 0a130: s_cbranch_scc1 64264
    dd 0xbfa0fb0c    ; 0a134: s_branch 64268
    dd 0xbf870001    ; 0a138: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 0a13c: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 0a140: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0a144: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e03    ; 0a150: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1fb21    ; 0a154: s_cbranch_scc0 64289
    dd 0xbf870001    ; 0a158: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 0a15c: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 0a160: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0a164: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e02    ; 0a170: s_and_b32 s7, s2, exec_lo
    dd 0xbfa2fb1b    ; 0a174: s_cbranch_scc1 64283
    dd 0xbfa0fb1f    ; 0a178: s_branch 64287
    dd 0xbf870001    ; 0a17c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 0a180: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 0a184: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0a188: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e03    ; 0a194: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1fb34    ; 0a198: s_cbranch_scc0 64308
    dd 0xbf870001    ; 0a19c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 0a1a0: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 0a1a4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0a1a8: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e02    ; 0a1b4: s_and_b32 s7, s2, exec_lo
    dd 0xbfa2fb2e    ; 0a1b8: s_cbranch_scc1 64302
    dd 0xbfa0fb32    ; 0a1bc: s_branch 64306
    dd 0xbf870001    ; 0a1c0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 0a1c4: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 0a1c8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0a1cc: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e03    ; 0a1d8: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1fb47    ; 0a1dc: s_cbranch_scc0 64327
    dd 0xbf870001    ; 0a1e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 0a1e4: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 0a1e8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0a1ec: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e02    ; 0a1f8: s_and_b32 s7, s2, exec_lo
    dd 0xbfa2fb41    ; 0a1fc: s_cbranch_scc1 64321
    dd 0xbfa0fb45    ; 0a200: s_branch 64325
    dd 0xbf870001    ; 0a204: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 0a208: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 0a20c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0a210: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e03    ; 0a21c: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1fb5a    ; 0a220: s_cbranch_scc0 64346
    dd 0xbf870001    ; 0a224: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 0a228: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 0a22c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0a230: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e02    ; 0a23c: s_and_b32 s7, s2, exec_lo
    dd 0xbfa2fb54    ; 0a240: s_cbranch_scc1 64340
    dd 0xbfa0fb58    ; 0a244: s_branch 64344
    dd 0xbf870001    ; 0a248: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5010110c    ; 0a24c: v_add_nc_u64_e32 v[8:9], v[12:13], v[8:9]
    dd 0xbfc60000    ; 0a250: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000008    ; 0a254: global_store_b128 v[8:9], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e03    ; 0a260: s_and_b32 s0, s3, exec_lo
    dd 0xbfa1fb6d    ; 0a264: s_cbranch_scc0 64365
    dd 0xbf870001    ; 0a268: s_delay_alu instid0(VALU_DEP_1)
    dd 0x500c0d0c    ; 0a26c: v_add_nc_u64_e32 v[6:7], v[12:13], v[6:7]
    dd 0xbfc60000    ; 0a270: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000006    ; 0a274: global_store_b128 v[6:7], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e02    ; 0a280: s_and_b32 s0, s2, exec_lo
    dd 0xbfa2fb67    ; 0a284: s_cbranch_scc1 64359
    dd 0xbfa0fb6b    ; 0a288: s_branch 64363
