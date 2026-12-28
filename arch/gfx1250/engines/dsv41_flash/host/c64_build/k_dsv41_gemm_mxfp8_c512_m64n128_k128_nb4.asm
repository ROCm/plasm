; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; MXFP8 GEMM, cluster tensor loads, 64 x 128 tile, K 128, four buffers.
; LDS 105120 B, kernarg 216 B, code 22300 B.
bits 64

    db 0xa0, 0x9a, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0xd8, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xf0, 0x0a, 0x00, 0x00
    db 0x15, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xbf850004    ; 0001c: s_clause 0x4
    dd 0xf4108900, 0xf8000000    ; 00020: s_load_b512 s[36:51], s[0:1], 0x0 nv
    dd 0xf4108d00, 0xf8000040    ; 00028: s_load_b512 s[52:67], s[0:1], 0x40 nv
    dd 0xf4108100, 0xf8000080    ; 00030: s_load_b512 s[4:19], s[0:1], 0x80 nv
    dd 0xf4103300, 0xf80000d0    ; 00038: s_load_b64 s[76:77], s[0:1], 0xd0 nv
    dd 0xf4104700, 0xf80000c0    ; 00040: s_load_b128 s[28:31], s[0:1], 0xc0 nv
    dd 0xbfc70000    ; 00048: s_wait_kmcnt 0x0
    dd 0xbf04812e    ; 0004c: s_cmp_lt_i32 s46, 1
    dd 0xbec20080    ; 00050: s_mov_b32 s66, 0
    dd 0x980080c1    ; 00054: s_cselect_b32 s0, -1, 0
    dd 0x8101c332    ; 00058: s_add_co_i32 s1, s50, -3
    dd 0xbf8704a9    ; 0005c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xbf0ac201    ; 00060: s_cmp_lt_u32 s1, -2
    dd 0x980180c1    ; 00064: s_cselect_b32 s1, -1, 0
    dd 0x8c000100    ; 00068: s_or_b32 s0, s0, s1
    dd 0xbf02813e    ; 0006c: s_cmp_gt_i32 s62, 1
    dd 0x980180c1    ; 00070: s_cselect_b32 s1, -1, 0
    dd 0x8102ff30, 0xfffffaff    ; 00074: s_add_co_i32 s2, s48, 0xfffffaff
    dd 0x8c000001    ; 0007c: s_or_b32 s0, s1, s0
    dd 0xbf0aff02, 0xfffffcff    ; 00080: s_cmp_lt_u32 s2, 0xfffffcff
    dd 0x980180c1    ; 00088: s_cselect_b32 s1, -1, 0
    dd 0x8b02ff30, 0x0000007f    ; 0008c: s_and_b32 s2, s48, 0x7f
    dd 0x8b03ff2f, 0x000000ff    ; 00094: s_and_b32 s3, s47, 0xff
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
    dd 0xbfa41505    ; 000dc: s_cbranch_vccnz 5381
    dd 0x8100ff2e, 0x000000ff    ; 000e0: s_add_co_i32 s0, s46, 0xff
    dd 0x7e820500    ; 000e8: v_readfirstlane_b32 s65, v0
    dd 0x85008800    ; 000ec: s_lshr_b32 s0, s0, 8
    dd 0x8515882f    ; 000f0: s_lshr_b32 s21, s47, 8
    dd 0xbf0a8232    ; 000f4: s_cmp_lt_u32 s50, 2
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
    dd 0x81940002    ; 0014c: s_sub_co_i32 s20, s2, s0
    dd 0xbf090002    ; 00150: s_cmp_ge_u32 s2, s0
    dd 0x98010103    ; 00154: s_cselect_b32 s1, s3, s1
    dd 0x98020214    ; 00158: s_cselect_b32 s2, s20, s2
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
    dd 0x81961501    ; 001d8: s_sub_co_i32 s22, s1, s21
    dd 0xbf091501    ; 001dc: s_cmp_ge_u32 s1, s21
    dd 0xbf94fffd    ; 001e0: s_barrier_wait 0xfffd
    dd 0x98020302    ; 001e4: s_cselect_b32 s2, s2, s3
    dd 0x98010116    ; 001e8: s_cselect_b32 s1, s22, s1
    dd 0x81038102    ; 001ec: s_add_co_i32 s3, s2, 1
    dd 0xbf091501    ; 001f0: s_cmp_ge_u32 s1, s21
    dd 0x98010203    ; 001f4: s_cselect_b32 s1, s3, s2
    dd 0x8b028372    ; 001f8: s_and_b32 s2, ttmp6, 3
    dd 0x84168801    ; 001fc: s_lshl_b32 s22, s1, 8
    dd 0x96011501    ; 00200: s_mul_i32 s1, s1, s21
    dd 0x84038572    ; 00204: s_lshl_b32 s3, ttmp6, 5
    dd 0x81800100    ; 00208: s_sub_co_i32 s0, s0, s1
    dd 0x84178602    ; 0020c: s_lshl_b32 s23, s2, 6
    dd 0x8b03ff03, 0x00000180    ; 00210: s_and_b32 s3, s3, 0x180
    dd 0x84008800    ; 00218: s_lshl_b32 s0, s0, 8
    dd 0x8b018c72    ; 0021c: s_and_b32 s1, ttmp6, 12
    dd 0x8c221716    ; 00220: s_or_b32 s34, s22, s23
    dd 0x84020291    ; 00224: s_lshl_b32 s2, 17, s2
    dd 0x81320300    ; 00228: s_add_co_i32 s50, s0, s3
    dd 0x8403018f    ; 0022c: s_lshl_b32 s3, 15, s1
    dd 0xbf06803f    ; 00230: s_cmp_eq_u32 s63, 0
    dd 0x98193f30    ; 00234: s_cselect_b32 s25, s48, s63
    dd 0x8a81222e    ; 00238: s_max_u32 s1, s46, s34
    dd 0x85008530    ; 0023c: s_lshr_b32 s0, s48, 5
    dd 0x81a12201    ; 00240: s_sub_co_i32 s33, s1, s34
    dd 0xbf068014    ; 00244: s_cmp_eq_u32 s20, 0
    dd 0x985180c1    ; 00248: s_cselect_b32 s81, -1, 0
    dd 0xbf08222e    ; 0024c: s_cmp_gt_u32 s46, s34
    dd 0x985080c1    ; 00250: s_cselect_b32 s80, -1, 0
    dd 0xbf870499    ; 00254: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b015051    ; 00258: s_and_b32 s1, s81, s80
    dd 0x8b017e01    ; 0025c: s_and_b32 s1, s1, exec_lo
    dd 0xbfa1001f    ; 00260: s_cbranch_scc0 31
    dd 0xbea30080    ; 00264: s_mov_b32 s35, 0
    dd 0x85168519    ; 00268: s_lshr_b32 s22, s25, 5
    dd 0xbe970023    ; 0026c: s_mov_b32 s23, s35
    dd 0xaa9a4236    ; 00270: s_mul_u64 s[26:27], s[54:55], s[66:67]
    dd 0xaaaa2216    ; 00274: s_mul_u64 s[42:43], s[22:23], s[34:35]
    dd 0x84459000    ; 00278: s_lshl_b32 s69, s0, 16
    dd 0xa980262a    ; 0027c: s_add_nc_u64 s[0:1], s[42:43], s[38:39]
    dd 0xbed500ff, 0x00019000    ; 00280: s_mov_b32 s85, 0x19000
    dd 0xa9d61a00    ; 00288: s_add_nc_u64 s[86:87], s[0:1], s[26:27]
    dd 0xbed40081    ; 0028c: s_mov_b32 s84, 1
    dd 0x8b00ff57, 0x01ffffff    ; 00290: s_and_b32 s0, s87, 0x1ffffff
    dd 0x8c44ff02, 0x00200000    ; 00298: s_or_b32 s68, s2, 0x200000
    dd 0x84469021    ; 002a0: s_lshl_b32 s70, s33, 16
    dd 0xbeca00ff, 0x00010000    ; 002a4: s_mov_b32 s74, 0x10000
    dd 0xbec800c0    ; 002ac: s_mov_b32 s72, 64
    dd 0x8c57ff00, 0x80000000    ; 002b0: s_or_b32 s87, s0, 0x80000000
    dd 0xbec700ff, 0x00280000    ; 002b8: s_mov_b32 s71, 0x280000
    dd 0xbec90016    ; 002c0: s_mov_b32 s73, s22
    dd 0xbecb0023    ; 002c4: s_mov_b32 s75, s35
    dd 0xbf870009    ; 002c8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c000000, 0x7c7c4454    ; 002cc: tensor_load_to_lds s[84:87], s[68:75]
    dd 0x7e000000    ; 002d8: v_nop
    dd 0xbfa00020    ; 002dc: s_branch 32
    dd 0xbf078214    ; 002e0: s_cmp_lg_u32 s20, 2
    dd 0xbfa2001e    ; 002e4: s_cbranch_scc1 30
    dd 0xbecb0080    ; 002e8: s_mov_b32 s75, 0
    dd 0x854a8532    ; 002ec: s_lshr_b32 s74, s50, 5
    dd 0xbe81004b    ; 002f0: s_mov_b32 s1, s75
    dd 0xaa96423a    ; 002f4: s_mul_u64 s[22:23], s[58:59], s[66:67]
    dd 0xaa9a4a00    ; 002f8: s_mul_u64 s[26:27], s[0:1], s[74:75]
    dd 0xbed500ff, 0x00019a00    ; 002fc: s_mov_b32 s85, 0x19a00
    dd 0xa99a2a1a    ; 00304: s_add_nc_u64 s[26:27], s[26:27], s[42:43]
    dd 0xbed40081    ; 00308: s_mov_b32 s84, 1
    dd 0xa9d6161a    ; 0030c: s_add_nc_u64 s[86:87], s[26:27], s[22:23]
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
    dd 0xbebb0080    ; 00364: s_mov_b32 s59, 0
    dd 0x84528544    ; 00368: s_lshl_b32 s82, s68, 5
    dd 0xbe940019    ; 0036c: s_mov_b32 s20, s25
    dd 0x8c3a5222    ; 00370: s_or_b32 s58, s34, s82
    dd 0xbe95003b    ; 00374: s_mov_b32 s21, s59
    dd 0x84018244    ; 00378: s_lshl_b32 s1, s68, 2
    dd 0x85188432    ; 0037c: s_lshr_b32 s24, s50, 4
    dd 0xaa943a14    ; 00380: s_mul_u64 s[20:21], s[20:21], s[58:59]
    dd 0x8c3a0118    ; 00384: s_or_b32 s58, s24, s1
    dd 0x841a8430    ; 00388: s_lshl_b32 s26, s48, 4
    dd 0xbe9b003b    ; 0038c: s_mov_b32 s27, s59
    dd 0xbf0ac041    ; 00390: s_cmp_lt_u32 s65, 64
    dd 0xaa964234    ; 00394: s_mul_u64 s[22:23], s[52:53], s[66:67]
    dd 0xa9942414    ; 00398: s_add_nc_u64 s[20:21], s[20:21], s[36:37]
    dd 0xaaa43a1a    ; 0039c: s_mul_u64 s[36:37], s[26:27], s[58:59]
    dd 0x982380c1    ; 003a0: s_cselect_b32 s35, -1, 0
    dd 0x84018d44    ; 003a4: s_lshl_b32 s1, s68, 13
    dd 0x8c34ff03, 0x00200000    ; 003a8: s_or_b32 s52, s3, 0x200000
    dd 0xbf085221    ; 003b0: s_cmp_gt_u32 s33, s82
    dd 0xa9be1614    ; 003b4: s_add_nc_u64 s[62:63], s[20:21], s[22:23]
    dd 0xaa944238    ; 003b8: s_mul_u64 s[20:21], s[56:57], s[66:67]
    dd 0xa9962824    ; 003bc: s_add_nc_u64 s[22:23], s[36:37], s[40:41]
    dd 0x985380c1    ; 003c0: s_cselect_b32 s83, -1, 0
    dd 0xb8441200    ; 003c4: s_mulk_i32 s68, 0x1200
    dd 0x81835221    ; 003c8: s_sub_co_i32 s3, s33, s82
    dd 0xa9ce1416    ; 003cc: s_add_nc_u64 s[78:79], s[22:23], s[20:21]
    dd 0xbeba00ff, 0x00010000    ; 003d0: s_mov_b32 s58, 0x10000
    dd 0xbeb50490    ; 003d8: s_brev_b32 s53, 16
    dd 0xbe9500ff, 0x00800000    ; 003dc: s_mov_b32 s21, 0x800000
    dd 0x8c25ff44, 0x00010000    ; 003e4: s_or_b32 s37, s68, 0x10000
    dd 0x8c14ff02, 0x07300000    ; 003ec: s_or_b32 s20, s2, 0x7300000
    dd 0x84169003    ; 003f4: s_lshl_b32 s22, s3, 16
    dd 0xbe800081    ; 003f8: s_mov_b32 s0, 1
    dd 0xbeb80084    ; 003fc: s_mov_b32 s56, 4
    dd 0xbf08bf41    ; 00400: s_cmp_gt_u32 s65, 63
    dd 0xbeb600ff, 0x00040000    ; 00404: s_mov_b32 s54, 0x40000
    dd 0xbeb70035    ; 0040c: s_mov_b32 s55, s53
    dd 0xbeb9001a    ; 00410: s_mov_b32 s57, s26
    dd 0xbe9800a0    ; 00414: s_mov_b32 s24, 32
    dd 0xbe970015    ; 00418: s_mov_b32 s23, s21
    dd 0xbe9a003a    ; 0041c: s_mov_b32 s26, s58
    dd 0xbfa20033    ; 00420: s_cbranch_scc1 51
    dd 0x8b007e53    ; 00424: s_and_b32 s0, s83, exec_lo
    dd 0xbfa1000b    ; 00428: s_cbranch_scc0 11
    dd 0x8b00ff3f, 0x01ffffff    ; 0042c: s_and_b32 s0, s63, 0x1ffffff
    dd 0xbea40081    ; 00434: s_mov_b32 s36, 1
    dd 0x8c27ff00, 0x80000000    ; 00438: s_or_b32 s39, s0, 0x80000000
    dd 0xbea6003e    ; 00440: s_mov_b32 s38, s62
    dd 0xbfcb000a    ; 00444: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1424    ; 00448: tensor_load_to_lds s[36:39], s[20:27]
    dd 0x7e000000    ; 00454: v_nop
    dd 0x8b6a237e    ; 00458: s_and_b32 vcc_lo, exec_lo, s35
    dd 0xbfa30032    ; 0045c: s_cbranch_vccz 50
    dd 0xbea80081    ; 00460: s_mov_b32 s40, 1
    dd 0x8b007e53    ; 00464: s_and_b32 s0, s83, exec_lo
    dd 0xbfa1000e    ; 00468: s_cbranch_scc0 14
    dd 0xa9aaff3e, 0x00000080    ; 0046c: s_add_nc_u64 s[42:43], s[62:63], 0x80
    dd 0x8129ff44, 0x00012400    ; 00474: s_add_co_i32 s41, s68, 0x12400
    dd 0x8b00ff2b, 0x01ffffff    ; 0047c: s_and_b32 s0, s43, 0x1ffffff
    dd 0xbf870009    ; 00484: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c2bff00, 0x80000000    ; 00488: s_or_b32 s43, s0, 0x80000000
    dd 0xbfcb000a    ; 00490: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1428    ; 00494: tensor_load_to_lds s[40:43], s[20:27]
    dd 0x7e000000    ; 004a0: v_nop
    dd 0x8b6a237e    ; 004a4: s_and_b32 vcc_lo, exec_lo, s35
    dd 0xbfa3002f    ; 004a8: s_cbranch_vccz 47
    dd 0x8b007e53    ; 004ac: s_and_b32 s0, s83, exec_lo
    dd 0xbfa1003b    ; 004b0: s_cbranch_scc0 59
    dd 0xa9aaff3e, 0x00000100    ; 004b4: s_add_nc_u64 s[42:43], s[62:63], 0x100
    dd 0x8129ff44, 0x00014800    ; 004bc: s_add_co_i32 s41, s68, 0x14800
    dd 0x8b00ff2b, 0x01ffffff    ; 004c4: s_and_b32 s0, s43, 0x1ffffff
    dd 0xbf870009    ; 004cc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c2bff00, 0x80000000    ; 004d0: s_or_b32 s43, s0, 0x80000000
    dd 0xbfcb000a    ; 004d8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1428    ; 004dc: tensor_load_to_lds s[40:43], s[20:27]
    dd 0x7e000000    ; 004e8: v_nop
    dd 0xbfa0002c    ; 004ec: s_branch 44
    dd 0x8b02ff4f, 0x01ffffff    ; 004f0: s_and_b32 s2, s79, 0x1ffffff
    dd 0xbf870009    ; 004f8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c03ff02, 0x80000000    ; 004fc: s_or_b32 s3, s2, 0x80000000
    dd 0xbe82004e    ; 00504: s_mov_b32 s2, s78
    dd 0x7e000000    ; 00508: v_nop
    dd 0xbfcb000a    ; 0050c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c3400    ; 00510: tensor_load_to_lds s[0:3], s[52:59] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 0051c: v_nop
    dd 0x8b6a237e    ; 00520: s_and_b32 vcc_lo, exec_lo, s35
    dd 0xbfa4ffce    ; 00524: s_cbranch_vccnz 65486
    dd 0xa9aaff4e, 0x00000800    ; 00528: s_add_nc_u64 s[42:43], s[78:79], 0x800
    dd 0x8c29ff01, 0x00004000    ; 00530: s_or_b32 s41, s1, 0x4000
    dd 0x8b00ff2b, 0x01ffffff    ; 00538: s_and_b32 s0, s43, 0x1ffffff
    dd 0xbea80081    ; 00540: s_mov_b32 s40, 1
    dd 0x8c2bff00, 0x80000000    ; 00544: s_or_b32 s43, s0, 0x80000000
    dd 0xbfcb000a    ; 0054c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c3428    ; 00550: tensor_load_to_lds s[40:43], s[52:59] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 0055c: v_nop
    dd 0x8b6a237e    ; 00560: s_and_b32 vcc_lo, exec_lo, s35
    dd 0xbfa4ffd1    ; 00564: s_cbranch_vccnz 65489
    dd 0xa9aaff4e, 0x00001000    ; 00568: s_add_nc_u64 s[42:43], s[78:79], 0x1000
    dd 0x8c29ff01, 0x00008000    ; 00570: s_or_b32 s41, s1, 0x8000
    dd 0x8b00ff2b, 0x01ffffff    ; 00578: s_and_b32 s0, s43, 0x1ffffff
    dd 0xbf870009    ; 00580: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c2bff00, 0x80000000    ; 00584: s_or_b32 s43, s0, 0x80000000
    dd 0xbfcb000a    ; 0058c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c3428    ; 00590: tensor_load_to_lds s[40:43], s[52:59] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 0059c: v_nop
    dd 0xcf212080, 0x0000008f, 0x8640007a    ; 005a0: v_dual_mov_b32 v122, 0 :: v_dual_bitop2_b32 v134, 15, v0 bitop3:0x40
    dd 0xcf212080, 0x0000009f, 0x8840007b    ; 005ac: v_dual_mov_b32 v123, 0 :: v_dual_bitop2_b32 v136, 31, v0 bitop3:0x40
    dd 0xcf212080, 0x00000090, 0x8740007c    ; 005b8: v_dual_mov_b32 v124, 0 :: v_dual_bitop2_b32 v135, 16, v0 bitop3:0x40
    dd 0xbf8700c2    ; 005c4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcf452084, 0x00880052, 0x83548682    ; 005c8: v_dual_lshlrev_b32 v130, 4, v136 :: v_dual_bitop2_b32 v131, s82, v134 bitop3:0x54
    dd 0x85248641    ; 005d4: s_lshr_b32 s36, s65, 6
    dd 0xa9aaff4e, 0x00001800    ; 005d8: s_add_nc_u64 s[42:43], s[78:79], 0x1800
    dd 0xa9c6ff3e, 0x00000180    ; 005e0: s_add_nc_u64 s[70:71], s[62:63], 0x180
    dd 0xd60b0001, 0x061dff83, 0x00000090    ; 005e8: v_mad_u32_u24 v1, v131, 0x90, v135
    dd 0x160506a8    ; 005f4: v_mul_u32_u24_e32 v2, 40, v131
    dd 0xd656008a, 0x06091a24    ; 005f8: v_lshl_or_b32 v138, s36, 13, v130
    dd 0xca100080, 0x7f800080    ; 00600: v_dual_mov_b32 v127, 0 :: v_dual_mov_b32 v128, 0
    dd 0xbe8000ff, 0x00010000    ; 00608: s_mov_b32 s0, 0x10000
    dd 0xbf870009    ; 00610: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000000, 0x8954017d    ; 00614: v_dual_mov_b32 v125, 0 :: v_dual_bitop2_b32 v137, s0, v1 bitop3:0x54
    dd 0x391604ff, 0x00019000    ; 00620: v_or_b32_e32 v139, 0x19000, v2
    dd 0xca100080, 0x7e800080    ; 00628: v_dual_mov_b32 v126, 0 :: v_dual_mov_b32 v129, 0
    dd 0xca100080, 0x72720080    ; 00630: v_dual_mov_b32 v114, 0 :: v_dual_mov_b32 v115, 0
    dd 0xca100080, 0x74740080    ; 00638: v_dual_mov_b32 v116, 0 :: v_dual_mov_b32 v117, 0
    dd 0xca100080, 0x76760080    ; 00640: v_dual_mov_b32 v118, 0 :: v_dual_mov_b32 v119, 0
    dd 0xca100080, 0x78780080    ; 00648: v_dual_mov_b32 v120, 0 :: v_dual_mov_b32 v121, 0
    dd 0xca100080, 0x6a6a0080    ; 00650: v_dual_mov_b32 v106, 0 :: v_dual_mov_b32 v107, 0
    dd 0xca100080, 0x6c6c0080    ; 00658: v_dual_mov_b32 v108, 0 :: v_dual_mov_b32 v109, 0
    dd 0xca100080, 0x6e6e0080    ; 00660: v_dual_mov_b32 v110, 0 :: v_dual_mov_b32 v111, 0
    dd 0xca100080, 0x70700080    ; 00668: v_dual_mov_b32 v112, 0 :: v_dual_mov_b32 v113, 0
    dd 0xca100080, 0x62620080    ; 00670: v_dual_mov_b32 v98, 0 :: v_dual_mov_b32 v99, 0
    dd 0xca100080, 0x64640080    ; 00678: v_dual_mov_b32 v100, 0 :: v_dual_mov_b32 v101, 0
    dd 0xca100080, 0x66660080    ; 00680: v_dual_mov_b32 v102, 0 :: v_dual_mov_b32 v103, 0
    dd 0xca100080, 0x68680080    ; 00688: v_dual_mov_b32 v104, 0 :: v_dual_mov_b32 v105, 0
    dd 0xca100080, 0x5a5a0080    ; 00690: v_dual_mov_b32 v90, 0 :: v_dual_mov_b32 v91, 0
    dd 0xca100080, 0x5c5c0080    ; 00698: v_dual_mov_b32 v92, 0 :: v_dual_mov_b32 v93, 0
    dd 0xca100080, 0x5e5e0080    ; 006a0: v_dual_mov_b32 v94, 0 :: v_dual_mov_b32 v95, 0
    dd 0xca100080, 0x60600080    ; 006a8: v_dual_mov_b32 v96, 0 :: v_dual_mov_b32 v97, 0
    dd 0xca100080, 0x52520080    ; 006b0: v_dual_mov_b32 v82, 0 :: v_dual_mov_b32 v83, 0
    dd 0xca100080, 0x54540080    ; 006b8: v_dual_mov_b32 v84, 0 :: v_dual_mov_b32 v85, 0
    dd 0xca100080, 0x56560080    ; 006c0: v_dual_mov_b32 v86, 0 :: v_dual_mov_b32 v87, 0
    dd 0xca100080, 0x58580080    ; 006c8: v_dual_mov_b32 v88, 0 :: v_dual_mov_b32 v89, 0
    dd 0xca100080, 0x4a4a0080    ; 006d0: v_dual_mov_b32 v74, 0 :: v_dual_mov_b32 v75, 0
    dd 0xca100080, 0x4c4c0080    ; 006d8: v_dual_mov_b32 v76, 0 :: v_dual_mov_b32 v77, 0
    dd 0xca100080, 0x4e4e0080    ; 006e0: v_dual_mov_b32 v78, 0 :: v_dual_mov_b32 v79, 0
    dd 0xca100080, 0x50500080    ; 006e8: v_dual_mov_b32 v80, 0 :: v_dual_mov_b32 v81, 0
    dd 0xca100080, 0x42420080    ; 006f0: v_dual_mov_b32 v66, 0 :: v_dual_mov_b32 v67, 0
    dd 0xca100080, 0x44440080    ; 006f8: v_dual_mov_b32 v68, 0 :: v_dual_mov_b32 v69, 0
    dd 0xca100080, 0x46460080    ; 00700: v_dual_mov_b32 v70, 0 :: v_dual_mov_b32 v71, 0
    dd 0xca100080, 0x48480080    ; 00708: v_dual_mov_b32 v72, 0 :: v_dual_mov_b32 v73, 0
    dd 0x85008730    ; 00710: s_lshr_b32 s0, s48, 7
    dd 0xbfcb0002    ; 00714: s_wait_tensorcnt 0x2
    dd 0x8b02ff2b, 0x01ffffff    ; 00718: s_and_b32 s2, s43, 0x1ffffff
    dd 0x8b03ff47, 0x01ffffff    ; 00720: s_and_b32 s3, s71, 0x1ffffff
    dd 0x9627ff24, 0x00000050    ; 00728: s_mul_i32 s39, s36, 0x50
    dd 0x8c2bff02, 0x80000000    ; 00730: s_or_b32 s43, s2, 0x80000000
    dd 0x8c47ff03, 0x80000000    ; 00738: s_or_b32 s71, s3, 0x80000000
    dd 0x8126c100    ; 00740: s_add_co_i32 s38, s0, -1
    dd 0xbec80081    ; 00744: s_mov_b32 s72, 1
    dd 0xbec40081    ; 00748: s_mov_b32 s68, 1
    dd 0x8c27ff27, 0x00019a00    ; 0074c: s_or_b32 s39, s39, 0x19a00
    dd 0xbeb00083    ; 00754: s_mov_b32 s48, 3
    dd 0xbe830080    ; 00758: s_mov_b32 s3, 0
    dd 0xbed40080    ; 0075c: s_mov_b32 s84, 0
    dd 0xbed50080    ; 00760: s_mov_b32 s85, 0
    dd 0xbe804ec1    ; 00764: s_barrier_signal -1
    dd 0xbfa00012    ; 00768: s_branch 18
    dd 0xbfcb0002    ; 0076c: s_wait_tensorcnt 0x2
    dd 0xbe804ec1    ; 00770: s_barrier_signal -1
    dd 0xbfc60000    ; 00774: s_wait_dscnt 0x0
    dd 0xcc350000, 0x02030901, 0xcc330062, 0x058a0522    ; 00778: v_wmma_scale_f32_16x16x128_f8f6f4 v[98:105], v[34:49], v[2:17], v[98:105], v1, v132
    dd 0x81028155    ; 00788: s_add_co_i32 s2, s85, 1
    dd 0xbeb00055    ; 0078c: s_mov_b32 s48, s85
    dd 0xbf078402    ; 00790: s_cmp_lg_u32 s2, 4
    dd 0x98028002    ; 00794: s_cselect_b32 s2, s2, 0
    dd 0xbf060054    ; 00798: s_cmp_eq_u32 s84, s0
    dd 0xbed50002    ; 0079c: s_mov_b32 s85, s2
    dd 0xcc350000, 0x02030b01, 0xcc330042, 0x050a2522    ; 007a0: v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[34:49], v[18:33], v[66:73], v1, v133
    dd 0xbfa200ba    ; 007b0: s_cbranch_scc1 186
    dd 0x81028354    ; 007b4: s_add_co_i32 s2, s84, 3
    dd 0xbf068054    ; 007b8: s_cmp_eq_u32 s84, 0
    dd 0xbf94ffff    ; 007bc: s_barrier_wait 0xffff
    dd 0x984980c1    ; 007c0: s_cselect_b32 s73, -1, 0
    dd 0xbf078054    ; 007c4: s_cmp_lg_u32 s84, 0
    dd 0xbfa10004    ; 007c8: s_cbranch_scc0 4
    dd 0x8b297e51    ; 007cc: s_and_b32 s41, s81, exec_lo
    dd 0xbfa1001a    ; 007d0: s_cbranch_scc0 26
    dd 0xbe804ec3    ; 007d4: s_barrier_signal -3
    dd 0xbfa00018    ; 007d8: s_branch 24
    dd 0xbf090002    ; 007dc: s_cmp_ge_u32 s2, s0
    dd 0xbfa20016    ; 007e0: s_cbranch_scc1 22
    dd 0x8b29237e    ; 007e4: s_and_b32 s41, exec_lo, s35
    dd 0xbfa1000c    ; 007e8: s_cbranch_scc0 12
    dd 0x8b297e53    ; 007ec: s_and_b32 s41, s83, exec_lo
    dd 0xbfa10012    ; 007f0: s_cbranch_scc0 18
    dd 0x9629ff30, 0x00002400    ; 007f4: s_mul_i32 s41, s48, 0x2400
    dd 0xbf870009    ; 007fc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81452529    ; 00800: s_add_co_i32 s69, s41, s37
    dd 0xbfcb000a    ; 00804: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1444    ; 00808: tensor_load_to_lds s[68:71], s[20:27]
    dd 0x7e000000    ; 00814: v_nop
    dd 0xbfa00008    ; 00818: s_branch 8
    dd 0x84298e30    ; 0081c: s_lshl_b32 s41, s48, 14
    dd 0xbf870009    ; 00820: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c290129    ; 00824: s_or_b32 s41, s41, s1
    dd 0xbfcb000a    ; 00828: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c3428    ; 0082c: tensor_load_to_lds s[40:43], s[52:59] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 00838: v_nop
    dd 0xd6350001, 0x0625fe55, 0x00002400    ; 0083c: v_mad_u32 v1, s85, 0x2400, v137
    dd 0x84298254    ; 00848: s_lshl_b32 s41, s84, 2
    dd 0xd656008c, 0x06291c55    ; 0084c: v_lshl_or_b32 v140, s85, 14, v138
    dd 0x7e000000    ; 00854: v_nop
    dd 0x4a051629    ; 00858: v_add_nc_u32_e32 v2, s41, v139
    dd 0x81292927    ; 0085c: s_add_co_i32 s41, s39, s41
    dd 0x8b6a497e    ; 00860: s_and_b32 vcc_lo, exec_lo, s73
    dd 0x7e440229    ; 00864: v_mov_b32_e32 v34, s41
    dd 0xd8dca000, 0x84000002    ; 00868: ds_load_2addr_b32 v[132:133], v2 offset1:160
    dd 0xdbfc0000, 0x02000001    ; 00870: ds_load_b128 v[2:5], v1
    dd 0xdbfc0020, 0x06000001    ; 00878: ds_load_b128 v[6:9], v1 offset:32
    dd 0xdbfc0000, 0x3200008c    ; 00880: ds_load_b128 v[50:53], v140
    dd 0xdbfc0200, 0x3600008c    ; 00888: ds_load_b128 v[54:57], v140 offset:512
    dd 0xd8d80000, 0x8d000022    ; 00890: ds_load_b32 v141, v34
    dd 0xdbfc0400, 0x3a00008c    ; 00898: ds_load_b128 v[58:61], v140 offset:1024
    dd 0xdbfc0600, 0x3e00008c    ; 008a0: ds_load_b128 v[62:65], v140 offset:1536
    dd 0xdbfc0040, 0x0a000001    ; 008a8: ds_load_b128 v[10:13], v1 offset:64
    dd 0xdbfc0060, 0x0e000001    ; 008b0: ds_load_b128 v[14:17], v1 offset:96
    dd 0xdbfc0900, 0x12000001    ; 008b8: ds_load_b128 v[18:21], v1 offset:2304
    dd 0xdbfc0920, 0x16000001    ; 008c0: ds_load_b128 v[22:25], v1 offset:2336
    dd 0xdbfc0940, 0x1a000001    ; 008c8: ds_load_b128 v[26:29], v1 offset:2368
    dd 0xdbfc0960, 0x1e000001    ; 008d0: ds_load_b128 v[30:33], v1 offset:2400
    dd 0xbfc60008    ; 008d8: s_wait_dscnt 0x8
    dd 0xd8d80000, 0x01000022    ; 008dc: ds_load_b32 v1, v34
    dd 0xdbfc0e00, 0x2e00008c    ; 008e4: ds_load_b128 v[46:49], v140 offset:3584
    dd 0xdbfc0c00, 0x2a00008c    ; 008ec: ds_load_b128 v[42:45], v140 offset:3072
    dd 0xdbfc0a00, 0x2600008c    ; 008f4: ds_load_b128 v[38:41], v140 offset:2560
    dd 0xdbfc0800, 0x2200008c    ; 008fc: ds_load_b128 v[34:37], v140 offset:2048
    dd 0xbfc60009    ; 00904: s_wait_dscnt 0x9
    dd 0xcc350000, 0x0203098d, 0xcc33007a, 0x05ea0532    ; 00908: v_wmma_scale_f32_16x16x128_f8f6f4 v[122:129], v[50:65], v[2:17], v[122:129], v141, v132
    dd 0xbfc60004    ; 00918: s_wait_dscnt 0x4
    dd 0xcc350000, 0x02030b8d, 0xcc33005a, 0x056a2532    ; 0091c: v_wmma_scale_f32_16x16x128_f8f6f4 v[90:97], v[50:65], v[18:33], v[90:97], v141, v133
    dd 0xbfa40024    ; 0092c: s_cbranch_vccnz 36
    dd 0xbf94fffd    ; 00930: s_barrier_wait 0xfffd
    dd 0xbf090002    ; 00934: s_cmp_ge_u32 s2, s0
    dd 0xbfa20021    ; 00938: s_cbranch_scc1 33
    dd 0x8b6a237e    ; 0093c: s_and_b32 vcc_lo, exec_lo, s35
    dd 0xbfa30011    ; 00940: s_cbranch_vccz 17
    dd 0x8b457e53    ; 00944: s_and_b32 s69, s83, exec_lo
    dd 0xbfa1001d    ; 00948: s_cbranch_scc0 29
    dd 0x84ca8702    ; 0094c: s_lshl_b64 s[74:75], s[2:3], 7
    dd 0xb8302400    ; 00950: s_mulk_i32 s48, 0x2400
    dd 0xa9ca4a3e    ; 00954: s_add_nc_u64 s[74:75], s[62:63], s[74:75]
    dd 0x81492530    ; 00958: s_add_co_i32 s73, s48, s37
    dd 0x8b45ff4b, 0x01ffffff    ; 0095c: s_and_b32 s69, s75, 0x1ffffff
    dd 0xbf870009    ; 00964: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c4bff45, 0x80000000    ; 00968: s_or_b32 s75, s69, 0x80000000
    dd 0xbfcb000a    ; 00970: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1448    ; 00974: tensor_load_to_lds s[72:75], s[20:27]
    dd 0x7e000000    ; 00980: v_nop
    dd 0xbfa0000e    ; 00984: s_branch 14
    dd 0x84ca8b02    ; 00988: s_lshl_b64 s[74:75], s[2:3], 11
    dd 0x84308e30    ; 0098c: s_lshl_b32 s48, s48, 14
    dd 0xa9ca4a4e    ; 00990: s_add_nc_u64 s[74:75], s[78:79], s[74:75]
    dd 0x8c490130    ; 00994: s_or_b32 s73, s48, s1
    dd 0x8b45ff4b, 0x01ffffff    ; 00998: s_and_b32 s69, s75, 0x1ffffff
    dd 0xbf870009    ; 009a0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c4bff45, 0x80000000    ; 009a4: s_or_b32 s75, s69, 0x80000000
    dd 0xbfcb000a    ; 009ac: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c3448    ; 009b0: tensor_load_to_lds s[72:75], s[52:59] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 009bc: v_nop
    dd 0x7f1c0229    ; 009c0: v_mov_b32_e32 v142, s41
    dd 0xdbfc1200, 0x3600008c    ; 009c4: ds_load_b128 v[54:57], v140 offset:4608
    dd 0xdbfc1000, 0x3200008c    ; 009cc: ds_load_b128 v[50:53], v140 offset:4096
    dd 0xbfc60002    ; 009d4: s_wait_dscnt 0x2
    dd 0xcc350000, 0x02030901, 0xcc330072, 0x05ca0522    ; 009d8: v_wmma_scale_f32_16x16x128_f8f6f4 v[114:121], v[34:49], v[2:17], v[114:121], v1, v132
    dd 0x81548154    ; 009e8: s_add_co_i32 s84, s84, 1
    dd 0xd8d80028, 0x8d00008e    ; 009ec: ds_load_b32 v141, v142 offset:40
    dd 0xdbfc1600, 0x3e00008c    ; 009f4: ds_load_b128 v[62:65], v140 offset:5632
    dd 0xdbfc1400, 0x3a00008c    ; 009fc: ds_load_b128 v[58:61], v140 offset:5120
    dd 0xbf090054    ; 00a04: s_cmp_ge_u32 s84, s0
    dd 0xbfc60002    ; 00a08: s_wait_dscnt 0x2
    dd 0xcc350000, 0x02030b01, 0xcc330052, 0x054a2522    ; 00a0c: v_wmma_scale_f32_16x16x128_f8f6f4 v[82:89], v[34:49], v[18:33], v[82:89], v1, v133
    dd 0xd8d80028, 0x0100008e    ; 00a1c: ds_load_b32 v1, v142 offset:40
    dd 0xdbfc1e00, 0x2e00008c    ; 00a24: ds_load_b128 v[46:49], v140 offset:7680
    dd 0xdbfc1c00, 0x2a00008c    ; 00a2c: ds_load_b128 v[42:45], v140 offset:7168
    dd 0xdbfc1a00, 0x2600008c    ; 00a34: ds_load_b128 v[38:41], v140 offset:6656
    dd 0xdbfc1800, 0x2200008c    ; 00a3c: ds_load_b128 v[34:37], v140 offset:6144
    dd 0xbfc60004    ; 00a44: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0203098d, 0xcc33006a, 0x05aa0532    ; 00a48: v_wmma_scale_f32_16x16x128_f8f6f4 v[106:113], v[50:65], v[2:17], v[106:113], v141, v132
    dd 0xbfc60000    ; 00a58: s_wait_dscnt 0x0
    dd 0xcc350000, 0x02030b8d, 0xcc33004a, 0x052a2532    ; 00a5c: v_wmma_scale_f32_16x16x128_f8f6f4 v[74:81], v[50:65], v[18:33], v[74:81], v141, v133
    dd 0xbfa2ff41    ; 00a6c: s_cbranch_scc1 65345
    dd 0x89822602    ; 00a70: s_min_u32 s2, s2, s38
    dd 0xbf870499    ; 00a74: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81825402    ; 00a78: s_sub_co_i32 s2, s2, s84
    dd 0xbf088102    ; 00a7c: s_cmp_gt_u32 s2, 1
    dd 0xbfa2ff3a    ; 00a80: s_cbranch_scc1 65338
    dd 0xbf068102    ; 00a84: s_cmp_eq_u32 s2, 1
    dd 0xbfa10002    ; 00a88: s_cbranch_scc0 2
    dd 0xbfcb0001    ; 00a8c: s_wait_tensorcnt 0x1
    dd 0xbfa0ff37    ; 00a90: s_branch 65335
    dd 0xbfcb0000    ; 00a94: s_wait_tensorcnt 0x0
    dd 0xbfa0ff35    ; 00a98: s_branch 65333
    dd 0xbf068080    ; 00a9c: s_cmp_eq_u32 0, 0
    dd 0xbfcb0000    ; 00aa0: s_wait_tensorcnt 0x0
    dd 0xbe804fc1    ; 00aa4: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 00aa8: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 00aac: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 00ab0: s_barrier_signal -3
    dd 0xbf94fffd    ; 00ab4: s_barrier_wait 0xfffd
    dd 0xbe804ec1    ; 00ab8: s_barrier_signal -1
    dd 0x8b6a507e    ; 00abc: s_and_b32 vcc_lo, exec_lo, s80
    dd 0xbf94ffff    ; 00ac0: s_barrier_wait 0xffff
    dd 0xbfa3128b    ; 00ac4: s_cbranch_vccz 4747
    dd 0xbf08bf21    ; 00ac8: s_cmp_gt_u32 s33, 63
    dd 0x32031084    ; 00acc: v_lshrrev_b32_e32 v1, 4, v136
    dd 0x981480c1    ; 00ad0: s_cselect_b32 s20, -1, 0
    dd 0x8b15c041    ; 00ad4: s_and_b32 s21, s65, 64
    dd 0xbf078040    ; 00ad8: s_cmp_lg_u32 s64, 0
    dd 0xbfa107f3    ; 00adc: s_cbranch_scc0 2035
    dd 0x8b01c240    ; 00ae0: s_and_b32 s1, s64, -2
    dd 0x81001532    ; 00ae4: s_add_co_i32 s0, s50, s21
    dd 0xbf078201    ; 00ae8: s_cmp_lg_u32 s1, 2
    dd 0xbfa208ba    ; 00aec: s_cbranch_scc1 2234
    dd 0x7e000000    ; 00af0: v_nop
    dd 0x7e000000    ; 00af4: v_nop
    dd 0x7e000000    ; 00af8: v_nop
    dd 0xcf452083, 0x00010022, 0x02548314    ; 00afc: v_dual_lshlrev_b32 v20, 3, v1 :: v_dual_bitop2_b32 v2, s34, v131 bitop3:0x54
    dd 0x9601422f    ; 00b08: s_mul_i32 s1, s47, s66
    dd 0x7c940280    ; 00b0c: v_cmp_eq_u32_e32 vcc_lo, 0, v1
    dd 0x81020001    ; 00b10: s_add_co_i32 s2, s1, s0
    dd 0xbf870002    ; 00b14: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd44c0000, 0x0202042e    ; 00b18: v_cmp_gt_u32_e64 s0, s46, v2
    dd 0xd6560001, 0x03fd0501, 0x7fffff20    ; 00b20: v_lshl_or_b32 v1, v1, 2, 0x7fffff20
    dd 0xbf068340    ; 00b2c: s_cmp_eq_u32 s64, 3
    dd 0x980380c1    ; 00b30: s_cselect_b32 s3, -1, 0
    dd 0x84048124    ; 00b34: s_lshl_b32 s4, s36, 1
    dd 0x8c050014    ; 00b38: s_or_b32 s5, s20, s0
    dd 0xbf870009    ; 00b3c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe802005    ; 00b40: s_and_saveexec_b32 s0, s5
    dd 0xbfa503bf    ; 00b44: s_cbranch_execz 959
    dd 0x7e243a80    ; 00b48: v_mov_b64_e32 v[18:19], 0
    dd 0x8b057e03    ; 00b4c: s_and_b32 s5, s3, exec_lo
    dd 0xbfa1000a    ; 00b50: s_cbranch_scc0 10
    dd 0x7e060280    ; 00b54: v_mov_b32_e32 v3, 0
    dd 0xbf8700c1    ; 00b58: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xd6520004, 0x01310502    ; 00b5c: v_lshl_add_u64 v[4:5], v[2:3], 2, s[76:77]
    dd 0xee05007c, 0x00000002, 0x00000004    ; 00b64: global_load_b32 v2, v[4:5], off
    dd 0xbfc00000    ; 00b70: s_wait_loadcnt 0x0
    dd 0x3e040488    ; 00b74: v_lshlrev_b64_e32 v[2:3], 8, v[2:3]
    dd 0x5024041e    ; 00b78: v_add_nc_u64_e32 v[18:19], s[30:31], v[2:3]
    dd 0xd6100002, 0x0205217a    ; 00b7c: v_bfe_u32 v2, v122, 16, 1
    dd 0xd6100003, 0x02052172    ; 00b84: v_bfe_u32 v3, v114, 16, 1
    dd 0xd6100004, 0x0205217b    ; 00b8c: v_bfe_u32 v4, v123, 16, 1
    dd 0xd6100005, 0x02052173    ; 00b94: v_bfe_u32 v5, v115, 16, 1
    dd 0xd6100006, 0x0205217c    ; 00b9c: v_bfe_u32 v6, v124, 16, 1
    dd 0xd6100007, 0x02052174    ; 00ba4: v_bfe_u32 v7, v116, 16, 1
    dd 0xd6550002, 0x03fe057a, 0x00007fff    ; 00bac: v_add3_u32 v2, v122, v2, 0x7fff
    dd 0xd6550003, 0x03fe0772, 0x00007fff    ; 00bb8: v_add3_u32 v3, v114, v3, 0x7fff
    dd 0xd6550004, 0x03fe097b, 0x00007fff    ; 00bc4: v_add3_u32 v4, v123, v4, 0x7fff
    dd 0xd6550005, 0x03fe0b73, 0x00007fff    ; 00bd0: v_add3_u32 v5, v115, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d7c, 0x00007fff    ; 00bdc: v_add3_u32 v6, v124, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f74, 0x00007fff    ; 00be8: v_add3_u32 v7, v116, v7, 0x7fff
    dd 0x361404ff, 0xffff0000    ; 00bf4: v_and_b32_e32 v10, 0xffff0000, v2
    dd 0x360406ff, 0xffff0000    ; 00bfc: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x361608ff, 0xffff0000    ; 00c04: v_and_b32_e32 v11, 0xffff0000, v4
    dd 0x36060aff, 0xffff0000    ; 00c0c: v_and_b32_e32 v3, 0xffff0000, v5
    dd 0x36180cff, 0xffff0000    ; 00c14: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0x36080eff, 0xffff0000    ; 00c1c: v_and_b32_e32 v4, 0xffff0000, v7
    dd 0xd6100005, 0x0205217d    ; 00c24: v_bfe_u32 v5, v125, 16, 1
    dd 0xd6100006, 0x02052175    ; 00c2c: v_bfe_u32 v6, v117, 16, 1
    dd 0xd6100007, 0x0205217e    ; 00c34: v_bfe_u32 v7, v126, 16, 1
    dd 0xd6100008, 0x02052176    ; 00c3c: v_bfe_u32 v8, v118, 16, 1
    dd 0xd6100009, 0x0205217f    ; 00c44: v_bfe_u32 v9, v127, 16, 1
    dd 0xd6550005, 0x03fe0b7d, 0x00007fff    ; 00c4c: v_add3_u32 v5, v125, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d75, 0x00007fff    ; 00c58: v_add3_u32 v6, v117, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f7e, 0x00007fff    ; 00c64: v_add3_u32 v7, v126, v7, 0x7fff
    dd 0xd6550008, 0x03fe1176, 0x00007fff    ; 00c70: v_add3_u32 v8, v118, v8, 0x7fff
    dd 0xd6550009, 0x03fe137f, 0x00007fff    ; 00c7c: v_add3_u32 v9, v127, v9, 0x7fff
    dd 0x361a0aff, 0xffff0000    ; 00c88: v_and_b32_e32 v13, 0xffff0000, v5
    dd 0x360a0cff, 0xffff0000    ; 00c90: v_and_b32_e32 v5, 0xffff0000, v6
    dd 0x361c0eff, 0xffff0000    ; 00c98: v_and_b32_e32 v14, 0xffff0000, v7
    dd 0x360c10ff, 0xffff0000    ; 00ca0: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0x361e12ff, 0xffff0000    ; 00ca8: v_and_b32_e32 v15, 0xffff0000, v9
    dd 0xd6100007, 0x02052177    ; 00cb0: v_bfe_u32 v7, v119, 16, 1
    dd 0xd6100008, 0x02052180    ; 00cb8: v_bfe_u32 v8, v128, 16, 1
    dd 0xd6100009, 0x02052178    ; 00cc0: v_bfe_u32 v9, v120, 16, 1
    dd 0xd6100010, 0x02052181    ; 00cc8: v_bfe_u32 v16, v129, 16, 1
    dd 0xd6100011, 0x02052179    ; 00cd0: v_bfe_u32 v17, v121, 16, 1
    dd 0xd6550007, 0x03fe0f77, 0x00007fff    ; 00cd8: v_add3_u32 v7, v119, v7, 0x7fff
    dd 0xd6550008, 0x03fe1180, 0x00007fff    ; 00ce4: v_add3_u32 v8, v128, v8, 0x7fff
    dd 0xd6550009, 0x03fe1378, 0x00007fff    ; 00cf0: v_add3_u32 v9, v120, v9, 0x7fff
    dd 0xd6550015, 0x03fe2181, 0x00007fff    ; 00cfc: v_add3_u32 v21, v129, v16, 0x7fff
    dd 0xd6550016, 0x03fe2379, 0x00007fff    ; 00d08: v_add3_u32 v22, v121, v17, 0x7fff
    dd 0x360e0eff, 0xffff0000    ; 00d14: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x362010ff, 0xffff0000    ; 00d1c: v_and_b32_e32 v16, 0xffff0000, v8
    dd 0x361012ff, 0xffff0000    ; 00d24: v_and_b32_e32 v8, 0xffff0000, v9
    dd 0x36222aff, 0xffff0000    ; 00d2c: v_and_b32_e32 v17, 0xffff0000, v21
    dd 0x36122cff, 0xffff0000    ; 00d34: v_and_b32_e32 v9, 0xffff0000, v22
    dd 0x8b057e03    ; 00d3c: s_and_b32 s5, s3, exec_lo
    dd 0xbfa100db    ; 00d40: s_cbranch_scc0 219
    dd 0x9305ff02, 0x00040005    ; 00d44: s_bfe_u32 s5, s2, 0x40005
    dd 0xbf870009    ; 00d4c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0a8e05    ; 00d50: s_cmp_lt_u32 s5, 14
    dd 0xbfa200d6    ; 00d54: s_cbranch_scc1 214
    dd 0x84058405    ; 00d58: s_lshl_b32 s5, s5, 4
    dd 0xbf870099    ; 00d5c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd647001a, 0x02060205    ; 00d60: v_add_lshl_u32 v26, s5, v1, 1
    dd 0xcf216080, 0x0000009f, 0x17001a1b    ; 00d68: v_dual_mov_b32 v27, 0 :: v_dual_ashrrev_i32 v23, 31, v26
    dd 0x7e2c031a    ; 00d74: v_mov_b32_e32 v22, v26
    dd 0xbf8701a2    ; 00d78: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd652001c, 0x0449051a    ; 00d7c: v_lshl_add_u64 v[28:29], v[26:27], 2, v[18:19]
    dd 0x4a343490    ; 00d84: v_add_nc_u32_e32 v26, 16, v26
    dd 0xd652001e, 0x04490516    ; 00d88: v_lshl_add_u64 v[30:31], v[22:23], 2, v[18:19]
    dd 0xbf870002    ; 00d90: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6520020, 0x0449051a    ; 00d94: v_lshl_add_u64 v[32:33], v[26:27], 2, v[18:19]
    dd 0xbf850002    ; 00d9c: s_clause 0x2
    dd 0xee05007c, 0x00000015, 0x0000001c    ; 00da0: global_load_b32 v21, v[28:29], off
    dd 0xee05c07c, 0x00000016, 0x0000041e    ; 00dac: global_load_b128 v[22:25], v[30:31], off offset:4
    dd 0xee05007c, 0x00000025, 0x00000020    ; 00db8: global_load_b32 v37, v[32:33], off
    dd 0x3436349f    ; 00dc4: v_ashrrev_i32_e32 v27, 31, v26
    dd 0xee05807c, 0x0000001e, 0x0000141e    ; 00dc8: global_load_b96 v[30:32], v[30:31], off offset:20
    dd 0xbfc00003    ; 00dd4: s_wait_loadcnt 0x3
    dd 0xcf0c3115, 0x000a0115, 0x15000b21    ; 00dd8: v_dual_mul_f32 v33, v21, v10 :: v_dual_mul_f32 v21, v21, v11
    dd 0xd6520026, 0x0449051a    ; 00de4: v_lshl_add_u64 v[38:39], v[26:27], 2, v[18:19]
    dd 0xbf850001    ; 00dec: s_clause 0x1
    dd 0xee05c07c, 0x0000001a, 0x00000426    ; 00df0: global_load_b128 v[26:29], v[38:39], off offset:4
    dd 0xee05807c, 0x00000022, 0x00001426    ; 00dfc: global_load_b96 v[34:36], v[38:39], off offset:20
    dd 0xbfc00004    ; 00e08: s_wait_loadcnt 0x4
    dd 0xc8c61716, 0x0b0a1516    ; 00e0c: v_dual_mul_f32 v11, v22, v11 :: v_dual_mul_f32 v10, v22, v10
    dd 0xbfc00003    ; 00e14: s_wait_loadcnt 0x3
    dd 0xbfc50000    ; 00e18: s_wait_xcnt 0x0
    dd 0xcf0c3125, 0x00020117, 0x26000c16    ; 00e1c: v_dual_mul_f32 v22, v37, v2 :: v_dual_mul_f32 v38, v23, v12
    dd 0xc8c61b18, 0x270c1918    ; 00e28: v_dual_mul_f32 v39, v24, v13 :: v_dual_mul_f32 v12, v24, v12
    dd 0xcf0c3125, 0x00030117, 0x0d000d25    ; 00e30: v_dual_mul_f32 v37, v37, v3 :: v_dual_mul_f32 v13, v23, v13
    dd 0xbfc00002    ; 00e3c: s_wait_loadcnt 0x2
    dd 0xc8c61d19, 0x17181f1e    ; 00e40: v_dual_mul_f32 v23, v25, v14 :: v_dual_mul_f32 v24, v30, v15
    dd 0xc8c61d1e, 0x0e0e1f19    ; 00e48: v_dual_mul_f32 v14, v30, v14 :: v_dual_mul_f32 v15, v25, v15
    dd 0xc8c6211f, 0x191e2320    ; 00e50: v_dual_mul_f32 v25, v31, v16 :: v_dual_mul_f32 v30, v32, v17
    dd 0xc8c62120, 0x1010231f    ; 00e58: v_dual_mul_f32 v16, v32, v16 :: v_dual_mul_f32 v17, v31, v17
    dd 0x08161721    ; 00e60: v_sub_f32_e32 v11, v33, v11
    dd 0xc90a1515, 0x0a144f26    ; 00e64: v_dual_add_f32 v10, v21, v10 :: v_dual_sub_f32 v21, v38, v39
    dd 0x082e3117    ; 00e6c: v_sub_f32_e32 v23, v23, v24
    dd 0x061c1d0f    ; 00e70: v_add_f32_e32 v14, v15, v14
    dd 0x08323d19    ; 00e74: v_sub_f32_e32 v25, v25, v30
    dd 0x0618190d    ; 00e78: v_add_f32_e32 v12, v13, v12
    dd 0x06202111    ; 00e7c: v_add_f32_e32 v16, v17, v16
    dd 0xbf870002    ; 00e80: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd610001e, 0x0205210c    ; 00e84: v_bfe_u32 v30, v12, 16, 1
    dd 0xbfc00001    ; 00e8c: s_wait_loadcnt 0x1
    dd 0xc8c6071a, 0x0302051a    ; 00e90: v_dual_mul_f32 v3, v26, v3 :: v_dual_mul_f32 v2, v26, v2
    dd 0xc8c6091b, 0x0d1a0b1c    ; 00e98: v_dual_mul_f32 v13, v27, v4 :: v_dual_mul_f32 v26, v28, v5
    dd 0xc8c6091c, 0x04040b1b    ; 00ea0: v_dual_mul_f32 v4, v28, v4 :: v_dual_mul_f32 v5, v27, v5
    dd 0xbfc00000    ; 00ea8: s_wait_loadcnt 0x0
    dd 0xc8c60d1d, 0x0f180f22    ; 00eac: v_dual_mul_f32 v15, v29, v6 :: v_dual_mul_f32 v24, v34, v7
    dd 0xc8c60d22, 0x06060f1d    ; 00eb4: v_dual_mul_f32 v6, v34, v6 :: v_dual_mul_f32 v7, v29, v7
    dd 0xcf0c3123, 0x00080124, 0x1b000911    ; 00ebc: v_dual_mul_f32 v17, v35, v8 :: v_dual_mul_f32 v27, v36, v9
    dd 0xc8c61124, 0x08081323    ; 00ec8: v_dual_mul_f32 v8, v36, v8 :: v_dual_mul_f32 v9, v35, v9
    dd 0x08060716    ; 00ed0: v_sub_f32_e32 v3, v22, v3
    dd 0xd610001c, 0x0205210b    ; 00ed4: v_bfe_u32 v28, v11, 16, 1
    dd 0xd610001d, 0x0205210a    ; 00edc: v_bfe_u32 v29, v10, 16, 1
    dd 0xd6100016, 0x02052115    ; 00ee4: v_bfe_u32 v22, v21, 16, 1
    dd 0xcf105125, 0x0002010f, 0x18001802    ; 00eec: v_dual_add_f32 v2, v37, v2 :: v_dual_sub_f32 v24, v15, v24
    dd 0xcf104105, 0x00040107, 0x06000604    ; 00ef8: v_dual_add_f32 v4, v5, v4 :: v_dual_add_f32 v6, v7, v6
    dd 0xd6100005, 0x02052117    ; 00f04: v_bfe_u32 v5, v23, 16, 1
    dd 0x06101109    ; 00f0c: v_add_f32_e32 v8, v9, v8
    dd 0xd6550009, 0x03fe390b, 0x00007fff    ; 00f10: v_add3_u32 v9, v11, v28, 0x7fff
    dd 0x0834350d    ; 00f1c: v_sub_f32_e32 v26, v13, v26
    dd 0xd610000d, 0x0205210e    ; 00f20: v_bfe_u32 v13, v14, 16, 1
    dd 0xd655000b, 0x03fe3b0a, 0x00007fff    ; 00f28: v_add3_u32 v11, v10, v29, 0x7fff
    dd 0xd6550015, 0x03fe2d15, 0x00007fff    ; 00f34: v_add3_u32 v21, v21, v22, 0x7fff
    dd 0x08223711    ; 00f40: v_sub_f32_e32 v17, v17, v27
    dd 0xd6100007, 0x02052119    ; 00f44: v_bfe_u32 v7, v25, 16, 1
    dd 0xd610000f, 0x02052110    ; 00f4c: v_bfe_u32 v15, v16, 16, 1
    dd 0xd610001b, 0x02052103    ; 00f54: v_bfe_u32 v27, v3, 16, 1
    dd 0xd610001c, 0x02052102    ; 00f5c: v_bfe_u32 v28, v2, 16, 1
    dd 0xd6550016, 0x03fe3d0c, 0x00007fff    ; 00f64: v_add3_u32 v22, v12, v30, 0x7fff
    dd 0xd610001e, 0x02052104    ; 00f70: v_bfe_u32 v30, v4, 16, 1
    dd 0xd6550005, 0x03fe0b17, 0x00007fff    ; 00f78: v_add3_u32 v5, v23, v5, 0x7fff
    dd 0xd6550017, 0x03fe1b0e, 0x00007fff    ; 00f84: v_add3_u32 v23, v14, v13, 0x7fff
    dd 0xd610001f, 0x02052118    ; 00f90: v_bfe_u32 v31, v24, 16, 1
    dd 0xd6100020, 0x02052106    ; 00f98: v_bfe_u32 v32, v6, 16, 1
    dd 0x361412ff, 0xffff0000    ; 00fa0: v_and_b32_e32 v10, 0xffff0000, v9
    dd 0xd610001d, 0x0205211a    ; 00fa8: v_bfe_u32 v29, v26, 16, 1
    dd 0x361616ff, 0xffff0000    ; 00fb0: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0xd6100022, 0x02052108    ; 00fb8: v_bfe_u32 v34, v8, 16, 1
    dd 0x36182aff, 0xffff0000    ; 00fc0: v_and_b32_e32 v12, 0xffff0000, v21
    dd 0xd6100021, 0x02052111    ; 00fc8: v_bfe_u32 v33, v17, 16, 1
    dd 0xd6550007, 0x03fe0f19, 0x00007fff    ; 00fd0: v_add3_u32 v7, v25, v7, 0x7fff
    dd 0xd6550019, 0x03fe1f10, 0x00007fff    ; 00fdc: v_add3_u32 v25, v16, v15, 0x7fff
    dd 0xd6550003, 0x03fe3703, 0x00007fff    ; 00fe8: v_add3_u32 v3, v3, v27, 0x7fff
    dd 0xd6550009, 0x03fe3902, 0x00007fff    ; 00ff4: v_add3_u32 v9, v2, v28, 0x7fff
    dd 0x361a2cff, 0xffff0000    ; 01000: v_and_b32_e32 v13, 0xffff0000, v22
    dd 0xd6550015, 0x03fe3b1a, 0x00007fff    ; 01008: v_add3_u32 v21, v26, v29, 0x7fff
    dd 0xd6550016, 0x03fe3d04, 0x00007fff    ; 01014: v_add3_u32 v22, v4, v30, 0x7fff
    dd 0x361e2eff, 0xffff0000    ; 01020: v_and_b32_e32 v15, 0xffff0000, v23
    dd 0xd6550017, 0x03fe3f18, 0x00007fff    ; 01028: v_add3_u32 v23, v24, v31, 0x7fff
    dd 0xd6550018, 0x03fe4106, 0x00007fff    ; 01034: v_add3_u32 v24, v6, v32, 0x7fff
    dd 0xd6550011, 0x03fe4311, 0x00007fff    ; 01040: v_add3_u32 v17, v17, v33, 0x7fff
    dd 0xd655001a, 0x03fe4508, 0x00007fff    ; 0104c: v_add3_u32 v26, v8, v34, 0x7fff
    dd 0x361c0aff, 0xffff0000    ; 01058: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x36200eff, 0xffff0000    ; 01060: v_and_b32_e32 v16, 0xffff0000, v7
    dd 0x360406ff, 0xffff0000    ; 01068: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x360612ff, 0xffff0000    ; 01070: v_and_b32_e32 v3, 0xffff0000, v9
    dd 0x36082aff, 0xffff0000    ; 01078: v_and_b32_e32 v4, 0xffff0000, v21
    dd 0x360a2cff, 0xffff0000    ; 01080: v_and_b32_e32 v5, 0xffff0000, v22
    dd 0x360c2eff, 0xffff0000    ; 01088: v_and_b32_e32 v6, 0xffff0000, v23
    dd 0x360e30ff, 0xffff0000    ; 01090: v_and_b32_e32 v7, 0xffff0000, v24
    dd 0x361022ff, 0xffff0000    ; 01098: v_and_b32_e32 v8, 0xffff0000, v17
    dd 0x361234ff, 0xffff0000    ; 010a0: v_and_b32_e32 v9, 0xffff0000, v26
    dd 0x362232ff, 0xffff0000    ; 010a8: v_and_b32_e32 v17, 0xffff0000, v25
    dd 0xd62a0515, 0x0409010a    ; 010b0: v_max3_num_f32 v21, |v10|, 0, |v2|
    dd 0x7f323880    ; 010b8: v_mov_b16_e32 v25.h, 0
    dd 0xbe8500ff, 0xc3e00000    ; 010bc: s_mov_b32 s5, 0xc3e00000
    dd 0xbf870112    ; 010c4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0615, 0x040e1715    ; 010c8: v_max3_num_f32 v21, v21, |v11|, |v3|
    dd 0xd644001a, 0x03fe3319, 0x07060302    ; 010d0: v_perm_b32 v26, v25, v25, 0x7060302
    dd 0xd644001b, 0x03fe3319, 0x07060302    ; 010dc: v_perm_b32 v27, v25, v25, 0x7060302
    dd 0xbf8701b3    ; 010e8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd62a0615, 0x04121915    ; 010ec: v_max3_num_f32 v21, v21, |v12|, |v4|
    dd 0xd6440018, 0x03fe3319, 0x07060302    ; 010f4: v_perm_b32 v24, v25, v25, 0x7060302
    dd 0x7e323999    ; 01100: v_mov_b16_e32 v25.l, v25.h
    dd 0xd62a0615, 0x04161b15    ; 01104: v_max3_num_f32 v21, v21, |v13|, |v5|
    dd 0xbf870091    ; 0110c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0615, 0x041a1d15    ; 01110: v_max3_num_f32 v21, v21, |v14|, |v6|
    dd 0xd62a0615, 0x041e1f15    ; 01118: v_max3_num_f32 v21, v21, |v15|, |v7|
    dd 0xbf870091    ; 01120: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0615, 0x04222115    ; 01124: v_max3_num_f32 v21, v21, |v16|, |v8|
    dd 0xd62a0615, 0x04262315    ; 0112c: v_max3_num_f32 v21, v21, |v17|, |v9|
    dd 0xbf870091    ; 01134: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6730016, 0x02812115    ; 01138: v_permlane_xor_b32 v22, v21, 16, 32
    dd 0xd62a0015, 0x03fe2d15, 0x38d1b717    ; 01140: v_max3_num_f32 v21, v21, v22, 0x38d1b717
    dd 0xbf870091    ; 0114c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x102a2aff, 0x3b124925    ; 01150: v_mul_f32_e32 v21, 0x3b124925, v21
    dd 0x4a2e2aff, 0x007fffff    ; 01158: v_add_nc_u32_e32 v23, 0x7fffff, v21
    dd 0xd60b0015, 0x0055ff83, 0x00000090    ; 01160: v_mad_u32_u24 v21, v131, 0x90, s21
    dd 0xbe8600ff, 0xff800000    ; 0116c: s_mov_b32 s6, 0xff800000
    dd 0xbf870481    ; 01174: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf412115, 0x00140006, 0x16401715    ; 01178: v_dual_add_nc_u32 v21, v21, v20 :: v_dual_bitop2_b32 v22, s6, v23 bitop3:0x40
    dd 0xbf870091    ; 01184: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c2c2cff, 0x7f000000    ; 01188: v_sub_nc_u32_e32 v22, 0x7f000000, v22
    dd 0xc8c62d0a, 0x0a0a2d0b    ; 01190: v_dual_mul_f32 v10, v10, v22 :: v_dual_mul_f32 v11, v11, v22
    dd 0xc8c62d0c, 0x0c0c2d0d    ; 01198: v_dual_mul_f32 v12, v12, v22 :: v_dual_mul_f32 v13, v13, v22
    dd 0xc8c62d0e, 0x0e0e2d0f    ; 011a0: v_dual_mul_f32 v14, v14, v22 :: v_dual_mul_f32 v15, v15, v22
    dd 0xc8c62d10, 0x10102d11    ; 011a8: v_dual_mul_f32 v16, v16, v22 :: v_dual_mul_f32 v17, v17, v22
    dd 0xc8c62d02, 0x02022d03    ; 011b0: v_dual_mul_f32 v2, v2, v22 :: v_dual_mul_f32 v3, v3, v22
    dd 0xc8c62d04, 0x04042d05    ; 011b8: v_dual_mul_f32 v4, v4, v22 :: v_dual_mul_f32 v5, v5, v22
    dd 0xc8c62d06, 0x06062d07    ; 011c0: v_dual_mul_f32 v6, v6, v22 :: v_dual_mul_f32 v7, v7, v22
    dd 0xc8c62d08, 0x08082d09    ; 011c8: v_dual_mul_f32 v8, v8, v22 :: v_dual_mul_f32 v9, v9, v22
    dd 0xd631000a, 0x03fc0b0a, 0x43e00000    ; 011d0: v_med3_num_f32 v10, v10, s5, 0x43e00000
    dd 0xd631000b, 0x03fc0b0b, 0x43e00000    ; 011dc: v_med3_num_f32 v11, v11, s5, 0x43e00000
    dd 0xd631000c, 0x03fc0b0c, 0x43e00000    ; 011e8: v_med3_num_f32 v12, v12, s5, 0x43e00000
    dd 0xd631000d, 0x03fc0b0d, 0x43e00000    ; 011f4: v_med3_num_f32 v13, v13, s5, 0x43e00000
    dd 0xd631000e, 0x03fc0b0e, 0x43e00000    ; 01200: v_med3_num_f32 v14, v14, s5, 0x43e00000
    dd 0xd631000f, 0x03fc0b0f, 0x43e00000    ; 0120c: v_med3_num_f32 v15, v15, s5, 0x43e00000
    dd 0xd6310010, 0x03fc0b10, 0x43e00000    ; 01218: v_med3_num_f32 v16, v16, s5, 0x43e00000
    dd 0xd6310011, 0x03fc0b11, 0x43e00000    ; 01224: v_med3_num_f32 v17, v17, s5, 0x43e00000
    dd 0xd6310002, 0x03fc0b02, 0x43e00000    ; 01230: v_med3_num_f32 v2, v2, s5, 0x43e00000
    dd 0xd6310003, 0x03fc0b03, 0x43e00000    ; 0123c: v_med3_num_f32 v3, v3, s5, 0x43e00000
    dd 0xd6310004, 0x03fc0b04, 0x43e00000    ; 01248: v_med3_num_f32 v4, v4, s5, 0x43e00000
    dd 0xd6310005, 0x03fc0b05, 0x43e00000    ; 01254: v_med3_num_f32 v5, v5, s5, 0x43e00000
    dd 0xd6310006, 0x03fc0b06, 0x43e00000    ; 01260: v_med3_num_f32 v6, v6, s5, 0x43e00000
    dd 0xd6310007, 0x03fc0b07, 0x43e00000    ; 0126c: v_med3_num_f32 v7, v7, s5, 0x43e00000
    dd 0xd6310008, 0x03fc0b08, 0x43e00000    ; 01278: v_med3_num_f32 v8, v8, s5, 0x43e00000
    dd 0xd6310009, 0x03fc0b09, 0x43e00000    ; 01284: v_med3_num_f32 v9, v9, s5, 0x43e00000
    dd 0xd769001a, 0x0202170a    ; 01290: v_cvt_pk_fp8_f32 v26.l, v10, v11
    dd 0xd769401a, 0x02021b0c    ; 01298: v_cvt_pk_fp8_f32 v26.h, v12, v13 op_sel:[0,0,1]
    dd 0xd769001b, 0x02021f0e    ; 012a0: v_cvt_pk_fp8_f32 v27.l, v14, v15
    dd 0xd769401b, 0x02022310    ; 012a8: v_cvt_pk_fp8_f32 v27.h, v16, v17 op_sel:[0,0,1]
    dd 0xd7690018, 0x02020702    ; 012b0: v_cvt_pk_fp8_f32 v24.l, v2, v3
    dd 0xd7694018, 0x02020b04    ; 012b8: v_cvt_pk_fp8_f32 v24.h, v4, v5 op_sel:[0,0,1]
    dd 0xd7690019, 0x02020f06    ; 012c0: v_cvt_pk_fp8_f32 v25.l, v6, v7
    dd 0xd7694019, 0x02021308    ; 012c8: v_cvt_pk_fp8_f32 v25.h, v8, v9 op_sel:[0,0,1]
    dd 0xd6560016, 0x00110583    ; 012d0: v_lshl_or_b32 v22, v131, 2, s4
    dd 0xd9380200, 0x00181a15    ; 012d8: ds_store_2addr_b64 v21, v[26:27], v[24:25] offset1:2
    dd 0xbe85206a    ; 012e0: s_and_saveexec_b32 s5, vcc_lo
    dd 0x32042e97    ; 012e4: v_lshrrev_b32_e32 v2, 23, v23
    dd 0xd8782400, 0x00000216    ; 012e8: ds_store_b8 v22, v2 offset:9216
    dd 0x8c7e057e    ; 012f0: s_or_b32 exec_lo, exec_lo, s5
    dd 0xd6100002, 0x0205216a    ; 012f4: v_bfe_u32 v2, v106, 16, 1
    dd 0xd6100003, 0x02052162    ; 012fc: v_bfe_u32 v3, v98, 16, 1
    dd 0xd6100004, 0x0205216b    ; 01304: v_bfe_u32 v4, v107, 16, 1
    dd 0xd6100005, 0x02052163    ; 0130c: v_bfe_u32 v5, v99, 16, 1
    dd 0xd6100006, 0x0205216c    ; 01314: v_bfe_u32 v6, v108, 16, 1
    dd 0xd6100007, 0x02052164    ; 0131c: v_bfe_u32 v7, v100, 16, 1
    dd 0xd6550002, 0x03fe056a, 0x00007fff    ; 01324: v_add3_u32 v2, v106, v2, 0x7fff
    dd 0xd6550003, 0x03fe0762, 0x00007fff    ; 01330: v_add3_u32 v3, v98, v3, 0x7fff
    dd 0xd6550004, 0x03fe096b, 0x00007fff    ; 0133c: v_add3_u32 v4, v107, v4, 0x7fff
    dd 0xd6550005, 0x03fe0b63, 0x00007fff    ; 01348: v_add3_u32 v5, v99, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d6c, 0x00007fff    ; 01354: v_add3_u32 v6, v108, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f64, 0x00007fff    ; 01360: v_add3_u32 v7, v100, v7, 0x7fff
    dd 0x361404ff, 0xffff0000    ; 0136c: v_and_b32_e32 v10, 0xffff0000, v2
    dd 0x360406ff, 0xffff0000    ; 01374: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x361608ff, 0xffff0000    ; 0137c: v_and_b32_e32 v11, 0xffff0000, v4
    dd 0x36060aff, 0xffff0000    ; 01384: v_and_b32_e32 v3, 0xffff0000, v5
    dd 0x36180cff, 0xffff0000    ; 0138c: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0x36080eff, 0xffff0000    ; 01394: v_and_b32_e32 v4, 0xffff0000, v7
    dd 0xd6100005, 0x0205216d    ; 0139c: v_bfe_u32 v5, v109, 16, 1
    dd 0xd6100006, 0x02052165    ; 013a4: v_bfe_u32 v6, v101, 16, 1
    dd 0xd6100007, 0x0205216e    ; 013ac: v_bfe_u32 v7, v110, 16, 1
    dd 0xd6100008, 0x02052166    ; 013b4: v_bfe_u32 v8, v102, 16, 1
    dd 0xd6100009, 0x0205216f    ; 013bc: v_bfe_u32 v9, v111, 16, 1
    dd 0xd6550005, 0x03fe0b6d, 0x00007fff    ; 013c4: v_add3_u32 v5, v109, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d65, 0x00007fff    ; 013d0: v_add3_u32 v6, v101, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f6e, 0x00007fff    ; 013dc: v_add3_u32 v7, v110, v7, 0x7fff
    dd 0xd6550008, 0x03fe1166, 0x00007fff    ; 013e8: v_add3_u32 v8, v102, v8, 0x7fff
    dd 0xd6550009, 0x03fe136f, 0x00007fff    ; 013f4: v_add3_u32 v9, v111, v9, 0x7fff
    dd 0x361a0aff, 0xffff0000    ; 01400: v_and_b32_e32 v13, 0xffff0000, v5
    dd 0x360a0cff, 0xffff0000    ; 01408: v_and_b32_e32 v5, 0xffff0000, v6
    dd 0x361c0eff, 0xffff0000    ; 01410: v_and_b32_e32 v14, 0xffff0000, v7
    dd 0x360c10ff, 0xffff0000    ; 01418: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0x361e12ff, 0xffff0000    ; 01420: v_and_b32_e32 v15, 0xffff0000, v9
    dd 0xd6100007, 0x02052167    ; 01428: v_bfe_u32 v7, v103, 16, 1
    dd 0xd6100008, 0x02052170    ; 01430: v_bfe_u32 v8, v112, 16, 1
    dd 0xd6100009, 0x02052168    ; 01438: v_bfe_u32 v9, v104, 16, 1
    dd 0xd6100010, 0x02052171    ; 01440: v_bfe_u32 v16, v113, 16, 1
    dd 0xd6100011, 0x02052169    ; 01448: v_bfe_u32 v17, v105, 16, 1
    dd 0xd6550007, 0x03fe0f67, 0x00007fff    ; 01450: v_add3_u32 v7, v103, v7, 0x7fff
    dd 0xd6550008, 0x03fe1170, 0x00007fff    ; 0145c: v_add3_u32 v8, v112, v8, 0x7fff
    dd 0xd6550009, 0x03fe1368, 0x00007fff    ; 01468: v_add3_u32 v9, v104, v9, 0x7fff
    dd 0xd6550017, 0x03fe2171, 0x00007fff    ; 01474: v_add3_u32 v23, v113, v16, 0x7fff
    dd 0xd6550018, 0x03fe2369, 0x00007fff    ; 01480: v_add3_u32 v24, v105, v17, 0x7fff
    dd 0x360e0eff, 0xffff0000    ; 0148c: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x362010ff, 0xffff0000    ; 01494: v_and_b32_e32 v16, 0xffff0000, v8
    dd 0x361012ff, 0xffff0000    ; 0149c: v_and_b32_e32 v8, 0xffff0000, v9
    dd 0x36222eff, 0xffff0000    ; 014a4: v_and_b32_e32 v17, 0xffff0000, v23
    dd 0x361230ff, 0xffff0000    ; 014ac: v_and_b32_e32 v9, 0xffff0000, v24
    dd 0x8b057e03    ; 014b4: s_and_b32 s5, s3, exec_lo
    dd 0xbfa100da    ; 014b8: s_cbranch_scc0 218
    dd 0x8105a002    ; 014bc: s_add_co_i32 s5, s2, 32
    dd 0xbf870499    ; 014c0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x9305ff05, 0x00040005    ; 014c4: s_bfe_u32 s5, s5, 0x40005
    dd 0xbf0a8e05    ; 014cc: s_cmp_lt_u32 s5, 14
    dd 0xbfa200d4    ; 014d0: s_cbranch_scc1 212
    dd 0x84058405    ; 014d4: s_lshl_b32 s5, s5, 4
    dd 0xbf870099    ; 014d8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd647001c, 0x02060205    ; 014dc: v_add_lshl_u32 v28, s5, v1, 1
    dd 0xcf216080, 0x0000009f, 0x19001c1d    ; 014e4: v_dual_mov_b32 v29, 0 :: v_dual_ashrrev_i32 v25, 31, v28
    dd 0x7e30031c    ; 014f0: v_mov_b32_e32 v24, v28
    dd 0xbf8701a2    ; 014f4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd652001e, 0x0449051c    ; 014f8: v_lshl_add_u64 v[30:31], v[28:29], 2, v[18:19]
    dd 0x4a383890    ; 01500: v_add_nc_u32_e32 v28, 16, v28
    dd 0xd6520020, 0x04490518    ; 01504: v_lshl_add_u64 v[32:33], v[24:25], 2, v[18:19]
    dd 0xbf870002    ; 0150c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6520022, 0x0449051c    ; 01510: v_lshl_add_u64 v[34:35], v[28:29], 2, v[18:19]
    dd 0xbf850002    ; 01518: s_clause 0x2
    dd 0xee05007c, 0x00000017, 0x0000001e    ; 0151c: global_load_b32 v23, v[30:31], off
    dd 0xee05c07c, 0x00000018, 0x00000420    ; 01528: global_load_b128 v[24:27], v[32:33], off offset:4
    dd 0xee05007c, 0x00000027, 0x00000022    ; 01534: global_load_b32 v39, v[34:35], off
    dd 0x343a389f    ; 01540: v_ashrrev_i32_e32 v29, 31, v28
    dd 0xee05807c, 0x00000020, 0x00001420    ; 01544: global_load_b96 v[32:34], v[32:33], off offset:20
    dd 0xd6520012, 0x0449051c    ; 01550: v_lshl_add_u64 v[18:19], v[28:29], 2, v[18:19]
    dd 0xbf850001    ; 01558: s_clause 0x1
    dd 0xee05c07c, 0x0000001c, 0x00000412    ; 0155c: global_load_b128 v[28:31], v[18:19], off offset:4
    dd 0xee05807c, 0x00000024, 0x00001412    ; 01568: global_load_b96 v[36:38], v[18:19], off offset:20
    dd 0xbfc00005    ; 01574: s_wait_loadcnt 0x5
    dd 0xbfc50000    ; 01578: s_wait_xcnt 0x0
    dd 0xc8c61517, 0x12121717    ; 0157c: v_dual_mul_f32 v18, v23, v10 :: v_dual_mul_f32 v19, v23, v11
    dd 0xbfc00004    ; 01584: s_wait_loadcnt 0x4
    dd 0xc8c61718, 0x0b0a1518    ; 01588: v_dual_mul_f32 v11, v24, v11 :: v_dual_mul_f32 v10, v24, v10
    dd 0xbfc00003    ; 01590: s_wait_loadcnt 0x3
    dd 0xc8c60727, 0x18160527    ; 01594: v_dual_mul_f32 v24, v39, v3 :: v_dual_mul_f32 v23, v39, v2
    dd 0xcf0c3119, 0x000c011a, 0x27000d23    ; 0159c: v_dual_mul_f32 v35, v25, v12 :: v_dual_mul_f32 v39, v26, v13
    dd 0xc8c6191a, 0x0c0c1b19    ; 015a8: v_dual_mul_f32 v12, v26, v12 :: v_dual_mul_f32 v13, v25, v13
    dd 0xbfc00002    ; 015b0: s_wait_loadcnt 0x2
    dd 0xc8c61d1b, 0x191a1f20    ; 015b4: v_dual_mul_f32 v25, v27, v14 :: v_dual_mul_f32 v26, v32, v15
    dd 0xc8c61d20, 0x0e0e1f1b    ; 015bc: v_dual_mul_f32 v14, v32, v14 :: v_dual_mul_f32 v15, v27, v15
    dd 0xc8c62121, 0x1b202322    ; 015c4: v_dual_mul_f32 v27, v33, v16 :: v_dual_mul_f32 v32, v34, v17
    dd 0xc8c62122, 0x10102321    ; 015cc: v_dual_mul_f32 v16, v34, v16 :: v_dual_mul_f32 v17, v33, v17
    dd 0xc9481712, 0x0b0a1513    ; 015d4: v_dual_sub_f32 v11, v18, v11 :: v_dual_add_f32 v10, v19, v10
    dd 0xbfc00001    ; 015dc: s_wait_loadcnt 0x1
    dd 0xc8c6071c, 0x0302051c    ; 015e0: v_dual_mul_f32 v3, v28, v3 :: v_dual_mul_f32 v2, v28, v2
    dd 0xcf144123, 0x0027010d, 0x0c000c12    ; 015e8: v_dual_sub_f32 v18, v35, v39 :: v_dual_add_f32 v12, v13, v12
    dd 0xcf0c311e, 0x0005011d, 0x0d000413    ; 015f4: v_dual_mul_f32 v19, v30, v5 :: v_dual_mul_f32 v13, v29, v4
    dd 0xc8c6091e, 0x04040b1d    ; 01600: v_dual_mul_f32 v4, v30, v4 :: v_dual_mul_f32 v5, v29, v5
    dd 0x061c1d0f    ; 01608: v_add_f32_e32 v14, v15, v14
    dd 0xbfc00000    ; 0160c: s_wait_loadcnt 0x0
    dd 0xc9463519, 0x191a0f24    ; 01610: v_dual_sub_f32 v25, v25, v26 :: v_dual_mul_f32 v26, v36, v7
    dd 0xc8c60d1f, 0x0f060d24    ; 01618: v_dual_mul_f32 v15, v31, v6 :: v_dual_mul_f32 v6, v36, v6
    dd 0xc8c80f1f, 0x07102111    ; 01620: v_dual_mul_f32 v7, v31, v7 :: v_dual_add_f32 v16, v17, v16
    dd 0xc946411b, 0x1b1c1326    ; 01628: v_dual_sub_f32 v27, v27, v32 :: v_dual_mul_f32 v28, v38, v9
    dd 0xc8c61125, 0x11081126    ; 01630: v_dual_mul_f32 v17, v37, v8 :: v_dual_mul_f32 v8, v38, v8
    dd 0xcf0c5125, 0x00090117, 0x03000309    ; 01638: v_dual_mul_f32 v9, v37, v9 :: v_dual_sub_f32 v3, v23, v3
    dd 0xd610001d, 0x0205210b    ; 01644: v_bfe_u32 v29, v11, 16, 1
    dd 0xd610001e, 0x0205210a    ; 0164c: v_bfe_u32 v30, v10, 16, 1
    dd 0xc90a0518, 0x0212270d    ; 01654: v_dual_add_f32 v2, v24, v2 :: v_dual_sub_f32 v19, v13, v19
    dd 0xd6100017, 0x02052112    ; 0165c: v_bfe_u32 v23, v18, 16, 1
    dd 0xd6100018, 0x0205210c    ; 01664: v_bfe_u32 v24, v12, 16, 1
    dd 0xcf105105, 0x0004010f, 0x1a001a04    ; 0166c: v_dual_add_f32 v4, v5, v4 :: v_dual_sub_f32 v26, v15, v26
    dd 0xd6100005, 0x02052119    ; 01678: v_bfe_u32 v5, v25, 16, 1
    dd 0xd610000d, 0x0205210e    ; 01680: v_bfe_u32 v13, v14, 16, 1
    dd 0xc90a0d07, 0x06103911    ; 01688: v_dual_add_f32 v6, v7, v6 :: v_dual_sub_f32 v17, v17, v28
    dd 0x06101109    ; 01690: v_add_f32_e32 v8, v9, v8
    dd 0xd6550009, 0x03fe3b0b, 0x00007fff    ; 01694: v_add3_u32 v9, v11, v29, 0x7fff
    dd 0xd6100007, 0x0205211b    ; 016a0: v_bfe_u32 v7, v27, 16, 1
    dd 0xd610000f, 0x02052110    ; 016a8: v_bfe_u32 v15, v16, 16, 1
    dd 0xd655000b, 0x03fe3d0a, 0x00007fff    ; 016b0: v_add3_u32 v11, v10, v30, 0x7fff
    dd 0xd610001c, 0x02052103    ; 016bc: v_bfe_u32 v28, v3, 16, 1
    dd 0xd610001d, 0x02052102    ; 016c4: v_bfe_u32 v29, v2, 16, 1
    dd 0xd6550012, 0x03fe2f12, 0x00007fff    ; 016cc: v_add3_u32 v18, v18, v23, 0x7fff
    dd 0xd6550017, 0x03fe310c, 0x00007fff    ; 016d8: v_add3_u32 v23, v12, v24, 0x7fff
    dd 0xd6100018, 0x02052113    ; 016e4: v_bfe_u32 v24, v19, 16, 1
    dd 0xd610001e, 0x02052104    ; 016ec: v_bfe_u32 v30, v4, 16, 1
    dd 0xd6550005, 0x03fe0b19, 0x00007fff    ; 016f4: v_add3_u32 v5, v25, v5, 0x7fff
    dd 0xd6550019, 0x03fe1b0e, 0x00007fff    ; 01700: v_add3_u32 v25, v14, v13, 0x7fff
    dd 0xd610001f, 0x0205211a    ; 0170c: v_bfe_u32 v31, v26, 16, 1
    dd 0xd6100020, 0x02052106    ; 01714: v_bfe_u32 v32, v6, 16, 1
    dd 0xd6100021, 0x02052111    ; 0171c: v_bfe_u32 v33, v17, 16, 1
    dd 0x361412ff, 0xffff0000    ; 01724: v_and_b32_e32 v10, 0xffff0000, v9
    dd 0xd6100022, 0x02052108    ; 0172c: v_bfe_u32 v34, v8, 16, 1
    dd 0xd6550007, 0x03fe0f1b, 0x00007fff    ; 01734: v_add3_u32 v7, v27, v7, 0x7fff
    dd 0xd655001b, 0x03fe1f10, 0x00007fff    ; 01740: v_add3_u32 v27, v16, v15, 0x7fff
    dd 0xd6550003, 0x03fe3903, 0x00007fff    ; 0174c: v_add3_u32 v3, v3, v28, 0x7fff
    dd 0xd6550009, 0x03fe3b02, 0x00007fff    ; 01758: v_add3_u32 v9, v2, v29, 0x7fff
    dd 0x361824ff, 0xffff0000    ; 01764: v_and_b32_e32 v12, 0xffff0000, v18
    dd 0x361a2eff, 0xffff0000    ; 0176c: v_and_b32_e32 v13, 0xffff0000, v23
    dd 0xd6550012, 0x03fe3113, 0x00007fff    ; 01774: v_add3_u32 v18, v19, v24, 0x7fff
    dd 0xd6550013, 0x03fe3d04, 0x00007fff    ; 01780: v_add3_u32 v19, v4, v30, 0x7fff
    dd 0x361e32ff, 0xffff0000    ; 0178c: v_and_b32_e32 v15, 0xffff0000, v25
    dd 0xd6550017, 0x03fe3f1a, 0x00007fff    ; 01794: v_add3_u32 v23, v26, v31, 0x7fff
    dd 0xd6550018, 0x03fe4106, 0x00007fff    ; 017a0: v_add3_u32 v24, v6, v32, 0x7fff
    dd 0xd6550011, 0x03fe4311, 0x00007fff    ; 017ac: v_add3_u32 v17, v17, v33, 0x7fff
    dd 0xd6550019, 0x03fe4508, 0x00007fff    ; 017b8: v_add3_u32 v25, v8, v34, 0x7fff
    dd 0x361616ff, 0xffff0000    ; 017c4: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0x361c0aff, 0xffff0000    ; 017cc: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x36200eff, 0xffff0000    ; 017d4: v_and_b32_e32 v16, 0xffff0000, v7
    dd 0x360406ff, 0xffff0000    ; 017dc: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x360612ff, 0xffff0000    ; 017e4: v_and_b32_e32 v3, 0xffff0000, v9
    dd 0x360824ff, 0xffff0000    ; 017ec: v_and_b32_e32 v4, 0xffff0000, v18
    dd 0x360a26ff, 0xffff0000    ; 017f4: v_and_b32_e32 v5, 0xffff0000, v19
    dd 0x360c2eff, 0xffff0000    ; 017fc: v_and_b32_e32 v6, 0xffff0000, v23
    dd 0x360e30ff, 0xffff0000    ; 01804: v_and_b32_e32 v7, 0xffff0000, v24
    dd 0x361022ff, 0xffff0000    ; 0180c: v_and_b32_e32 v8, 0xffff0000, v17
    dd 0x361232ff, 0xffff0000    ; 01814: v_and_b32_e32 v9, 0xffff0000, v25
    dd 0x362236ff, 0xffff0000    ; 0181c: v_and_b32_e32 v17, 0xffff0000, v27
    dd 0xd62a0512, 0x0409010a    ; 01824: v_max3_num_f32 v18, |v10|, 0, |v2|
    dd 0x7f323880    ; 0182c: v_mov_b16_e32 v25.h, 0
    dd 0xbe8500ff, 0xc3e00000    ; 01830: s_mov_b32 s5, 0xc3e00000
    dd 0xbf870112    ; 01838: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0612, 0x040e1712    ; 0183c: v_max3_num_f32 v18, v18, |v11|, |v3|
    dd 0xd644001a, 0x03fe3319, 0x07060302    ; 01844: v_perm_b32 v26, v25, v25, 0x7060302
    dd 0xd644001b, 0x03fe3319, 0x07060302    ; 01850: v_perm_b32 v27, v25, v25, 0x7060302
    dd 0xbf8701b3    ; 0185c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd62a0612, 0x04121912    ; 01860: v_max3_num_f32 v18, v18, |v12|, |v4|
    dd 0xd6440018, 0x03fe3319, 0x07060302    ; 01868: v_perm_b32 v24, v25, v25, 0x7060302
    dd 0x7e323999    ; 01874: v_mov_b16_e32 v25.l, v25.h
    dd 0xd62a0612, 0x04161b12    ; 01878: v_max3_num_f32 v18, v18, |v13|, |v5|
    dd 0xbf870091    ; 01880: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0612, 0x041a1d12    ; 01884: v_max3_num_f32 v18, v18, |v14|, |v6|
    dd 0xd62a0612, 0x041e1f12    ; 0188c: v_max3_num_f32 v18, v18, |v15|, |v7|
    dd 0xbf870091    ; 01894: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0612, 0x04222112    ; 01898: v_max3_num_f32 v18, v18, |v16|, |v8|
    dd 0xd62a0612, 0x04262312    ; 018a0: v_max3_num_f32 v18, v18, |v17|, |v9|
    dd 0xbf870091    ; 018a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6730013, 0x02812112    ; 018ac: v_permlane_xor_b32 v19, v18, 16, 32
    dd 0xd62a0012, 0x03fe2712, 0x38d1b717    ; 018b4: v_max3_num_f32 v18, v18, v19, 0x38d1b717
    dd 0xbf870091    ; 018c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x102424ff, 0x3b124925    ; 018c4: v_mul_f32_e32 v18, 0x3b124925, v18
    dd 0x4a2424ff, 0x007fffff    ; 018cc: v_add_nc_u32_e32 v18, 0x7fffff, v18
    dd 0xbf870091    ; 018d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362624ff, 0xff800000    ; 018d8: v_and_b32_e32 v19, 0xff800000, v18
    dd 0x4c2626ff, 0x7f000000    ; 018e0: v_sub_nc_u32_e32 v19, 0x7f000000, v19
    dd 0xbf870001    ; 018e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xc8c6270a, 0x0a0a270b    ; 018ec: v_dual_mul_f32 v10, v10, v19 :: v_dual_mul_f32 v11, v11, v19
    dd 0xc8c6270c, 0x0c0c270d    ; 018f4: v_dual_mul_f32 v12, v12, v19 :: v_dual_mul_f32 v13, v13, v19
    dd 0xc8c6270e, 0x0e0e270f    ; 018fc: v_dual_mul_f32 v14, v14, v19 :: v_dual_mul_f32 v15, v15, v19
    dd 0xc8c62710, 0x10102711    ; 01904: v_dual_mul_f32 v16, v16, v19 :: v_dual_mul_f32 v17, v17, v19
    dd 0xc8c62702, 0x02022703    ; 0190c: v_dual_mul_f32 v2, v2, v19 :: v_dual_mul_f32 v3, v3, v19
    dd 0xc8c62704, 0x04042705    ; 01914: v_dual_mul_f32 v4, v4, v19 :: v_dual_mul_f32 v5, v5, v19
    dd 0xc8c62706, 0x06062707    ; 0191c: v_dual_mul_f32 v6, v6, v19 :: v_dual_mul_f32 v7, v7, v19
    dd 0xc8c62708, 0x08082709    ; 01924: v_dual_mul_f32 v8, v8, v19 :: v_dual_mul_f32 v9, v9, v19
    dd 0xd631000a, 0x03fc0b0a, 0x43e00000    ; 0192c: v_med3_num_f32 v10, v10, s5, 0x43e00000
    dd 0xd631000b, 0x03fc0b0b, 0x43e00000    ; 01938: v_med3_num_f32 v11, v11, s5, 0x43e00000
    dd 0xd631000c, 0x03fc0b0c, 0x43e00000    ; 01944: v_med3_num_f32 v12, v12, s5, 0x43e00000
    dd 0xd631000d, 0x03fc0b0d, 0x43e00000    ; 01950: v_med3_num_f32 v13, v13, s5, 0x43e00000
    dd 0xd631000e, 0x03fc0b0e, 0x43e00000    ; 0195c: v_med3_num_f32 v14, v14, s5, 0x43e00000
    dd 0xd631000f, 0x03fc0b0f, 0x43e00000    ; 01968: v_med3_num_f32 v15, v15, s5, 0x43e00000
    dd 0xd6310010, 0x03fc0b10, 0x43e00000    ; 01974: v_med3_num_f32 v16, v16, s5, 0x43e00000
    dd 0xd6310011, 0x03fc0b11, 0x43e00000    ; 01980: v_med3_num_f32 v17, v17, s5, 0x43e00000
    dd 0xd6310002, 0x03fc0b02, 0x43e00000    ; 0198c: v_med3_num_f32 v2, v2, s5, 0x43e00000
    dd 0xd6310003, 0x03fc0b03, 0x43e00000    ; 01998: v_med3_num_f32 v3, v3, s5, 0x43e00000
    dd 0xd6310004, 0x03fc0b04, 0x43e00000    ; 019a4: v_med3_num_f32 v4, v4, s5, 0x43e00000
    dd 0xd6310005, 0x03fc0b05, 0x43e00000    ; 019b0: v_med3_num_f32 v5, v5, s5, 0x43e00000
    dd 0xd6310006, 0x03fc0b06, 0x43e00000    ; 019bc: v_med3_num_f32 v6, v6, s5, 0x43e00000
    dd 0xd6310007, 0x03fc0b07, 0x43e00000    ; 019c8: v_med3_num_f32 v7, v7, s5, 0x43e00000
    dd 0xd6310008, 0x03fc0b08, 0x43e00000    ; 019d4: v_med3_num_f32 v8, v8, s5, 0x43e00000
    dd 0xd6310009, 0x03fc0b09, 0x43e00000    ; 019e0: v_med3_num_f32 v9, v9, s5, 0x43e00000
    dd 0xd769001a, 0x0202170a    ; 019ec: v_cvt_pk_fp8_f32 v26.l, v10, v11
    dd 0xd769401a, 0x02021b0c    ; 019f4: v_cvt_pk_fp8_f32 v26.h, v12, v13 op_sel:[0,0,1]
    dd 0xd769001b, 0x02021f0e    ; 019fc: v_cvt_pk_fp8_f32 v27.l, v14, v15
    dd 0xd769401b, 0x02022310    ; 01a04: v_cvt_pk_fp8_f32 v27.h, v16, v17 op_sel:[0,0,1]
    dd 0xd7690018, 0x02020702    ; 01a0c: v_cvt_pk_fp8_f32 v24.l, v2, v3
    dd 0xd7694018, 0x02020b04    ; 01a14: v_cvt_pk_fp8_f32 v24.h, v4, v5 op_sel:[0,0,1]
    dd 0xd7690019, 0x02020f06    ; 01a1c: v_cvt_pk_fp8_f32 v25.l, v6, v7
    dd 0xd7694019, 0x02021308    ; 01a24: v_cvt_pk_fp8_f32 v25.h, v8, v9 op_sel:[0,0,1]
    dd 0xd9380604, 0x00181a15    ; 01a2c: ds_store_2addr_b64 v21, v[26:27], v[24:25] offset0:4 offset1:6
    dd 0x8b7e6a7e    ; 01a34: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0x32042497    ; 01a38: v_lshrrev_b32_e32 v2, 23, v18
    dd 0xd8782401, 0x00000216    ; 01a3c: ds_store_b8 v22, v2 offset:9217
    dd 0x8c7e007e    ; 01a44: s_or_b32 exec_lo, exec_lo, s0
    dd 0xd6580002, 0x02404583    ; 01a48: v_or3_b32 v2, v131, s34, 16
    dd 0xbf8704a1    ; 01a50: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44c0000, 0x0202042e    ; 01a54: v_cmp_gt_u32_e64 s0, s46, v2
    dd 0x8c050014    ; 01a5c: s_or_b32 s5, s20, s0
    dd 0xbe802005    ; 01a60: s_and_saveexec_b32 s0, s5
    dd 0xbfa503c5    ; 01a64: s_cbranch_execz 965
    dd 0x7e243a80    ; 01a68: v_mov_b64_e32 v[18:19], 0
    dd 0x8b057e03    ; 01a6c: s_and_b32 s5, s3, exec_lo
    dd 0xbfa1000b    ; 01a70: s_cbranch_scc0 11
    dd 0xca200080, 0x03030622    ; 01a74: v_dual_mov_b32 v3, 0 :: v_dual_add_nc_u32 v2, s34, v131
    dd 0xbf8700c1    ; 01a7c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xd6520004, 0x01310502    ; 01a80: v_lshl_add_u64 v[4:5], v[2:3], 2, s[76:77]
    dd 0xee05007c, 0x00000002, 0x00004004    ; 01a88: global_load_b32 v2, v[4:5], off offset:64
    dd 0xbfc00000    ; 01a94: s_wait_loadcnt 0x0
    dd 0x3e040488    ; 01a98: v_lshlrev_b64_e32 v[2:3], 8, v[2:3]
    dd 0x5024041e    ; 01a9c: v_add_nc_u64_e32 v[18:19], s[30:31], v[2:3]
    dd 0xd6100002, 0x0205215a    ; 01aa0: v_bfe_u32 v2, v90, 16, 1
    dd 0xd6100003, 0x02052152    ; 01aa8: v_bfe_u32 v3, v82, 16, 1
    dd 0xd6100004, 0x0205215b    ; 01ab0: v_bfe_u32 v4, v91, 16, 1
    dd 0xd6100005, 0x02052153    ; 01ab8: v_bfe_u32 v5, v83, 16, 1
    dd 0xd6100006, 0x0205215c    ; 01ac0: v_bfe_u32 v6, v92, 16, 1
    dd 0xd6100007, 0x02052154    ; 01ac8: v_bfe_u32 v7, v84, 16, 1
    dd 0xd6550002, 0x03fe055a, 0x00007fff    ; 01ad0: v_add3_u32 v2, v90, v2, 0x7fff
    dd 0xd6550003, 0x03fe0752, 0x00007fff    ; 01adc: v_add3_u32 v3, v82, v3, 0x7fff
    dd 0xd6550004, 0x03fe095b, 0x00007fff    ; 01ae8: v_add3_u32 v4, v91, v4, 0x7fff
    dd 0xd6550005, 0x03fe0b53, 0x00007fff    ; 01af4: v_add3_u32 v5, v83, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d5c, 0x00007fff    ; 01b00: v_add3_u32 v6, v92, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f54, 0x00007fff    ; 01b0c: v_add3_u32 v7, v84, v7, 0x7fff
    dd 0x361404ff, 0xffff0000    ; 01b18: v_and_b32_e32 v10, 0xffff0000, v2
    dd 0x360406ff, 0xffff0000    ; 01b20: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x361608ff, 0xffff0000    ; 01b28: v_and_b32_e32 v11, 0xffff0000, v4
    dd 0x36060aff, 0xffff0000    ; 01b30: v_and_b32_e32 v3, 0xffff0000, v5
    dd 0x36180cff, 0xffff0000    ; 01b38: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0x36080eff, 0xffff0000    ; 01b40: v_and_b32_e32 v4, 0xffff0000, v7
    dd 0xd6100005, 0x0205215d    ; 01b48: v_bfe_u32 v5, v93, 16, 1
    dd 0xd6100006, 0x02052155    ; 01b50: v_bfe_u32 v6, v85, 16, 1
    dd 0xd6100007, 0x0205215e    ; 01b58: v_bfe_u32 v7, v94, 16, 1
    dd 0xd6100008, 0x02052156    ; 01b60: v_bfe_u32 v8, v86, 16, 1
    dd 0xd6100009, 0x0205215f    ; 01b68: v_bfe_u32 v9, v95, 16, 1
    dd 0xd6550005, 0x03fe0b5d, 0x00007fff    ; 01b70: v_add3_u32 v5, v93, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d55, 0x00007fff    ; 01b7c: v_add3_u32 v6, v85, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f5e, 0x00007fff    ; 01b88: v_add3_u32 v7, v94, v7, 0x7fff
    dd 0xd6550008, 0x03fe1156, 0x00007fff    ; 01b94: v_add3_u32 v8, v86, v8, 0x7fff
    dd 0xd6550009, 0x03fe135f, 0x00007fff    ; 01ba0: v_add3_u32 v9, v95, v9, 0x7fff
    dd 0x361a0aff, 0xffff0000    ; 01bac: v_and_b32_e32 v13, 0xffff0000, v5
    dd 0x360a0cff, 0xffff0000    ; 01bb4: v_and_b32_e32 v5, 0xffff0000, v6
    dd 0x361c0eff, 0xffff0000    ; 01bbc: v_and_b32_e32 v14, 0xffff0000, v7
    dd 0x360c10ff, 0xffff0000    ; 01bc4: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0x361e12ff, 0xffff0000    ; 01bcc: v_and_b32_e32 v15, 0xffff0000, v9
    dd 0xd6100007, 0x02052157    ; 01bd4: v_bfe_u32 v7, v87, 16, 1
    dd 0xd6100008, 0x02052160    ; 01bdc: v_bfe_u32 v8, v96, 16, 1
    dd 0xd6100009, 0x02052158    ; 01be4: v_bfe_u32 v9, v88, 16, 1
    dd 0xd6100010, 0x02052161    ; 01bec: v_bfe_u32 v16, v97, 16, 1
    dd 0xd6100011, 0x02052159    ; 01bf4: v_bfe_u32 v17, v89, 16, 1
    dd 0xd6550007, 0x03fe0f57, 0x00007fff    ; 01bfc: v_add3_u32 v7, v87, v7, 0x7fff
    dd 0xd6550008, 0x03fe1160, 0x00007fff    ; 01c08: v_add3_u32 v8, v96, v8, 0x7fff
    dd 0xd6550009, 0x03fe1358, 0x00007fff    ; 01c14: v_add3_u32 v9, v88, v9, 0x7fff
    dd 0xd6550015, 0x03fe2161, 0x00007fff    ; 01c20: v_add3_u32 v21, v97, v16, 0x7fff
    dd 0xd6550016, 0x03fe2359, 0x00007fff    ; 01c2c: v_add3_u32 v22, v89, v17, 0x7fff
    dd 0x360e0eff, 0xffff0000    ; 01c38: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x362010ff, 0xffff0000    ; 01c40: v_and_b32_e32 v16, 0xffff0000, v8
    dd 0x361012ff, 0xffff0000    ; 01c48: v_and_b32_e32 v8, 0xffff0000, v9
    dd 0x36222aff, 0xffff0000    ; 01c50: v_and_b32_e32 v17, 0xffff0000, v21
    dd 0x36122cff, 0xffff0000    ; 01c58: v_and_b32_e32 v9, 0xffff0000, v22
    dd 0x8b057e03    ; 01c60: s_and_b32 s5, s3, exec_lo
    dd 0xbfa100db    ; 01c64: s_cbranch_scc0 219
    dd 0x9305ff02, 0x00040005    ; 01c68: s_bfe_u32 s5, s2, 0x40005
    dd 0xbf870009    ; 01c70: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0a8e05    ; 01c74: s_cmp_lt_u32 s5, 14
    dd 0xbfa200d6    ; 01c78: s_cbranch_scc1 214
    dd 0x84058405    ; 01c7c: s_lshl_b32 s5, s5, 4
    dd 0xbf870099    ; 01c80: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd647001a, 0x02060205    ; 01c84: v_add_lshl_u32 v26, s5, v1, 1
    dd 0xcf216080, 0x0000009f, 0x17001a1b    ; 01c8c: v_dual_mov_b32 v27, 0 :: v_dual_ashrrev_i32 v23, 31, v26
    dd 0x7e2c031a    ; 01c98: v_mov_b32_e32 v22, v26
    dd 0xbf8701a2    ; 01c9c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd652001c, 0x0449051a    ; 01ca0: v_lshl_add_u64 v[28:29], v[26:27], 2, v[18:19]
    dd 0x4a343490    ; 01ca8: v_add_nc_u32_e32 v26, 16, v26
    dd 0xd652001e, 0x04490516    ; 01cac: v_lshl_add_u64 v[30:31], v[22:23], 2, v[18:19]
    dd 0xbf870002    ; 01cb4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6520020, 0x0449051a    ; 01cb8: v_lshl_add_u64 v[32:33], v[26:27], 2, v[18:19]
    dd 0xbf850002    ; 01cc0: s_clause 0x2
    dd 0xee05007c, 0x00000015, 0x0000001c    ; 01cc4: global_load_b32 v21, v[28:29], off
    dd 0xee05c07c, 0x00000016, 0x0000041e    ; 01cd0: global_load_b128 v[22:25], v[30:31], off offset:4
    dd 0xee05007c, 0x00000025, 0x00000020    ; 01cdc: global_load_b32 v37, v[32:33], off
    dd 0x3436349f    ; 01ce8: v_ashrrev_i32_e32 v27, 31, v26
    dd 0xee05807c, 0x0000001e, 0x0000141e    ; 01cec: global_load_b96 v[30:32], v[30:31], off offset:20
    dd 0xbfc00003    ; 01cf8: s_wait_loadcnt 0x3
    dd 0xcf0c3115, 0x000a0115, 0x15000b21    ; 01cfc: v_dual_mul_f32 v33, v21, v10 :: v_dual_mul_f32 v21, v21, v11
    dd 0xd6520026, 0x0449051a    ; 01d08: v_lshl_add_u64 v[38:39], v[26:27], 2, v[18:19]
    dd 0xbf850001    ; 01d10: s_clause 0x1
    dd 0xee05c07c, 0x0000001a, 0x00000426    ; 01d14: global_load_b128 v[26:29], v[38:39], off offset:4
    dd 0xee05807c, 0x00000022, 0x00001426    ; 01d20: global_load_b96 v[34:36], v[38:39], off offset:20
    dd 0xbfc00004    ; 01d2c: s_wait_loadcnt 0x4
    dd 0xc8c61716, 0x0b0a1516    ; 01d30: v_dual_mul_f32 v11, v22, v11 :: v_dual_mul_f32 v10, v22, v10
    dd 0xbfc00003    ; 01d38: s_wait_loadcnt 0x3
    dd 0xbfc50000    ; 01d3c: s_wait_xcnt 0x0
    dd 0xcf0c3125, 0x00020117, 0x26000c16    ; 01d40: v_dual_mul_f32 v22, v37, v2 :: v_dual_mul_f32 v38, v23, v12
    dd 0xc8c61b18, 0x270c1918    ; 01d4c: v_dual_mul_f32 v39, v24, v13 :: v_dual_mul_f32 v12, v24, v12
    dd 0xcf0c3125, 0x00030117, 0x0d000d25    ; 01d54: v_dual_mul_f32 v37, v37, v3 :: v_dual_mul_f32 v13, v23, v13
    dd 0xbfc00002    ; 01d60: s_wait_loadcnt 0x2
    dd 0xc8c61d19, 0x17181f1e    ; 01d64: v_dual_mul_f32 v23, v25, v14 :: v_dual_mul_f32 v24, v30, v15
    dd 0xc8c61d1e, 0x0e0e1f19    ; 01d6c: v_dual_mul_f32 v14, v30, v14 :: v_dual_mul_f32 v15, v25, v15
    dd 0xc8c6211f, 0x191e2320    ; 01d74: v_dual_mul_f32 v25, v31, v16 :: v_dual_mul_f32 v30, v32, v17
    dd 0xc8c62120, 0x1010231f    ; 01d7c: v_dual_mul_f32 v16, v32, v16 :: v_dual_mul_f32 v17, v31, v17
    dd 0x08161721    ; 01d84: v_sub_f32_e32 v11, v33, v11
    dd 0xc90a1515, 0x0a144f26    ; 01d88: v_dual_add_f32 v10, v21, v10 :: v_dual_sub_f32 v21, v38, v39
    dd 0x082e3117    ; 01d90: v_sub_f32_e32 v23, v23, v24
    dd 0x061c1d0f    ; 01d94: v_add_f32_e32 v14, v15, v14
    dd 0x08323d19    ; 01d98: v_sub_f32_e32 v25, v25, v30
    dd 0x0618190d    ; 01d9c: v_add_f32_e32 v12, v13, v12
    dd 0x06202111    ; 01da0: v_add_f32_e32 v16, v17, v16
    dd 0xbf870002    ; 01da4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd610001e, 0x0205210c    ; 01da8: v_bfe_u32 v30, v12, 16, 1
    dd 0xbfc00001    ; 01db0: s_wait_loadcnt 0x1
    dd 0xc8c6071a, 0x0302051a    ; 01db4: v_dual_mul_f32 v3, v26, v3 :: v_dual_mul_f32 v2, v26, v2
    dd 0xc8c6091b, 0x0d1a0b1c    ; 01dbc: v_dual_mul_f32 v13, v27, v4 :: v_dual_mul_f32 v26, v28, v5
    dd 0xc8c6091c, 0x04040b1b    ; 01dc4: v_dual_mul_f32 v4, v28, v4 :: v_dual_mul_f32 v5, v27, v5
    dd 0xbfc00000    ; 01dcc: s_wait_loadcnt 0x0
    dd 0xc8c60d1d, 0x0f180f22    ; 01dd0: v_dual_mul_f32 v15, v29, v6 :: v_dual_mul_f32 v24, v34, v7
    dd 0xc8c60d22, 0x06060f1d    ; 01dd8: v_dual_mul_f32 v6, v34, v6 :: v_dual_mul_f32 v7, v29, v7
    dd 0xcf0c3123, 0x00080124, 0x1b000911    ; 01de0: v_dual_mul_f32 v17, v35, v8 :: v_dual_mul_f32 v27, v36, v9
    dd 0xc8c61124, 0x08081323    ; 01dec: v_dual_mul_f32 v8, v36, v8 :: v_dual_mul_f32 v9, v35, v9
    dd 0x08060716    ; 01df4: v_sub_f32_e32 v3, v22, v3
    dd 0xd610001c, 0x0205210b    ; 01df8: v_bfe_u32 v28, v11, 16, 1
    dd 0xd610001d, 0x0205210a    ; 01e00: v_bfe_u32 v29, v10, 16, 1
    dd 0xd6100016, 0x02052115    ; 01e08: v_bfe_u32 v22, v21, 16, 1
    dd 0xcf105125, 0x0002010f, 0x18001802    ; 01e10: v_dual_add_f32 v2, v37, v2 :: v_dual_sub_f32 v24, v15, v24
    dd 0xcf104105, 0x00040107, 0x06000604    ; 01e1c: v_dual_add_f32 v4, v5, v4 :: v_dual_add_f32 v6, v7, v6
    dd 0xd6100005, 0x02052117    ; 01e28: v_bfe_u32 v5, v23, 16, 1
    dd 0x06101109    ; 01e30: v_add_f32_e32 v8, v9, v8
    dd 0xd6550009, 0x03fe390b, 0x00007fff    ; 01e34: v_add3_u32 v9, v11, v28, 0x7fff
    dd 0x0834350d    ; 01e40: v_sub_f32_e32 v26, v13, v26
    dd 0xd610000d, 0x0205210e    ; 01e44: v_bfe_u32 v13, v14, 16, 1
    dd 0xd655000b, 0x03fe3b0a, 0x00007fff    ; 01e4c: v_add3_u32 v11, v10, v29, 0x7fff
    dd 0xd6550015, 0x03fe2d15, 0x00007fff    ; 01e58: v_add3_u32 v21, v21, v22, 0x7fff
    dd 0x08223711    ; 01e64: v_sub_f32_e32 v17, v17, v27
    dd 0xd6100007, 0x02052119    ; 01e68: v_bfe_u32 v7, v25, 16, 1
    dd 0xd610000f, 0x02052110    ; 01e70: v_bfe_u32 v15, v16, 16, 1
    dd 0xd610001b, 0x02052103    ; 01e78: v_bfe_u32 v27, v3, 16, 1
    dd 0xd610001c, 0x02052102    ; 01e80: v_bfe_u32 v28, v2, 16, 1
    dd 0xd6550016, 0x03fe3d0c, 0x00007fff    ; 01e88: v_add3_u32 v22, v12, v30, 0x7fff
    dd 0xd610001e, 0x02052104    ; 01e94: v_bfe_u32 v30, v4, 16, 1
    dd 0xd6550005, 0x03fe0b17, 0x00007fff    ; 01e9c: v_add3_u32 v5, v23, v5, 0x7fff
    dd 0xd6550017, 0x03fe1b0e, 0x00007fff    ; 01ea8: v_add3_u32 v23, v14, v13, 0x7fff
    dd 0xd610001f, 0x02052118    ; 01eb4: v_bfe_u32 v31, v24, 16, 1
    dd 0xd6100020, 0x02052106    ; 01ebc: v_bfe_u32 v32, v6, 16, 1
    dd 0x361412ff, 0xffff0000    ; 01ec4: v_and_b32_e32 v10, 0xffff0000, v9
    dd 0xd610001d, 0x0205211a    ; 01ecc: v_bfe_u32 v29, v26, 16, 1
    dd 0x361616ff, 0xffff0000    ; 01ed4: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0xd6100022, 0x02052108    ; 01edc: v_bfe_u32 v34, v8, 16, 1
    dd 0x36182aff, 0xffff0000    ; 01ee4: v_and_b32_e32 v12, 0xffff0000, v21
    dd 0xd6100021, 0x02052111    ; 01eec: v_bfe_u32 v33, v17, 16, 1
    dd 0xd6550007, 0x03fe0f19, 0x00007fff    ; 01ef4: v_add3_u32 v7, v25, v7, 0x7fff
    dd 0xd6550019, 0x03fe1f10, 0x00007fff    ; 01f00: v_add3_u32 v25, v16, v15, 0x7fff
    dd 0xd6550003, 0x03fe3703, 0x00007fff    ; 01f0c: v_add3_u32 v3, v3, v27, 0x7fff
    dd 0xd6550009, 0x03fe3902, 0x00007fff    ; 01f18: v_add3_u32 v9, v2, v28, 0x7fff
    dd 0x361a2cff, 0xffff0000    ; 01f24: v_and_b32_e32 v13, 0xffff0000, v22
    dd 0xd6550015, 0x03fe3b1a, 0x00007fff    ; 01f2c: v_add3_u32 v21, v26, v29, 0x7fff
    dd 0xd6550016, 0x03fe3d04, 0x00007fff    ; 01f38: v_add3_u32 v22, v4, v30, 0x7fff
    dd 0x361e2eff, 0xffff0000    ; 01f44: v_and_b32_e32 v15, 0xffff0000, v23
    dd 0xd6550017, 0x03fe3f18, 0x00007fff    ; 01f4c: v_add3_u32 v23, v24, v31, 0x7fff
    dd 0xd6550018, 0x03fe4106, 0x00007fff    ; 01f58: v_add3_u32 v24, v6, v32, 0x7fff
    dd 0xd6550011, 0x03fe4311, 0x00007fff    ; 01f64: v_add3_u32 v17, v17, v33, 0x7fff
    dd 0xd655001a, 0x03fe4508, 0x00007fff    ; 01f70: v_add3_u32 v26, v8, v34, 0x7fff
    dd 0x361c0aff, 0xffff0000    ; 01f7c: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x36200eff, 0xffff0000    ; 01f84: v_and_b32_e32 v16, 0xffff0000, v7
    dd 0x360406ff, 0xffff0000    ; 01f8c: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x360612ff, 0xffff0000    ; 01f94: v_and_b32_e32 v3, 0xffff0000, v9
    dd 0x36082aff, 0xffff0000    ; 01f9c: v_and_b32_e32 v4, 0xffff0000, v21
    dd 0x360a2cff, 0xffff0000    ; 01fa4: v_and_b32_e32 v5, 0xffff0000, v22
    dd 0x360c2eff, 0xffff0000    ; 01fac: v_and_b32_e32 v6, 0xffff0000, v23
    dd 0x360e30ff, 0xffff0000    ; 01fb4: v_and_b32_e32 v7, 0xffff0000, v24
    dd 0x361022ff, 0xffff0000    ; 01fbc: v_and_b32_e32 v8, 0xffff0000, v17
    dd 0x361234ff, 0xffff0000    ; 01fc4: v_and_b32_e32 v9, 0xffff0000, v26
    dd 0x362232ff, 0xffff0000    ; 01fcc: v_and_b32_e32 v17, 0xffff0000, v25
    dd 0xd62a0515, 0x0409010a    ; 01fd4: v_max3_num_f32 v21, |v10|, 0, |v2|
    dd 0x7f323880    ; 01fdc: v_mov_b16_e32 v25.h, 0
    dd 0xbe8500ff, 0xc3e00000    ; 01fe0: s_mov_b32 s5, 0xc3e00000
    dd 0xbf870112    ; 01fe8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0615, 0x040e1715    ; 01fec: v_max3_num_f32 v21, v21, |v11|, |v3|
    dd 0xd644001a, 0x03fe3319, 0x07060302    ; 01ff4: v_perm_b32 v26, v25, v25, 0x7060302
    dd 0xbf870242    ; 02000: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xd62a0615, 0x04121915    ; 02004: v_max3_num_f32 v21, v21, |v12|, |v4|
    dd 0xd644001b, 0x03fe3319, 0x07060302    ; 0200c: v_perm_b32 v27, v25, v25, 0x7060302
    dd 0xd6440018, 0x03fe3319, 0x07060302    ; 02018: v_perm_b32 v24, v25, v25, 0x7060302
    dd 0x7e323999    ; 02024: v_mov_b16_e32 v25.l, v25.h
    dd 0xd62a0615, 0x04161b15    ; 02028: v_max3_num_f32 v21, v21, |v13|, |v5|
    dd 0xbf870091    ; 02030: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0615, 0x041a1d15    ; 02034: v_max3_num_f32 v21, v21, |v14|, |v6|
    dd 0xd62a0615, 0x041e1f15    ; 0203c: v_max3_num_f32 v21, v21, |v15|, |v7|
    dd 0xbf870091    ; 02044: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0615, 0x04222115    ; 02048: v_max3_num_f32 v21, v21, |v16|, |v8|
    dd 0xd62a0615, 0x04262315    ; 02050: v_max3_num_f32 v21, v21, |v17|, |v9|
    dd 0xbf870091    ; 02058: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6730016, 0x02812115    ; 0205c: v_permlane_xor_b32 v22, v21, 16, 32
    dd 0xd62a0015, 0x03fe2d15, 0x38d1b717    ; 02064: v_max3_num_f32 v21, v21, v22, 0x38d1b717
    dd 0xbf870091    ; 02070: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x102a2aff, 0x3b124925    ; 02074: v_mul_f32_e32 v21, 0x3b124925, v21
    dd 0x4a2c2aff, 0x007fffff    ; 0207c: v_add_nc_u32_e32 v22, 0x7fffff, v21
    dd 0xd60b0015, 0x0055ff83, 0x00000090    ; 02084: v_mad_u32_u24 v21, v131, 0x90, s21
    dd 0xbe8600ff, 0xff800000    ; 02090: s_mov_b32 s6, 0xff800000
    dd 0xbf870481    ; 02098: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf412115, 0x00140006, 0x17401614    ; 0209c: v_dual_add_nc_u32 v20, v21, v20 :: v_dual_bitop2_b32 v23, s6, v22 bitop3:0x40
    dd 0xd6560015, 0x00110583    ; 020a8: v_lshl_or_b32 v21, v131, 2, s4
    dd 0xbf870092    ; 020b0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c2e2eff, 0x7f000000    ; 020b4: v_sub_nc_u32_e32 v23, 0x7f000000, v23
    dd 0xc8c62f11, 0x11022f02    ; 020bc: v_dual_mul_f32 v17, v17, v23 :: v_dual_mul_f32 v2, v2, v23
    dd 0xc8c62f03, 0x03042f04    ; 020c4: v_dual_mul_f32 v3, v3, v23 :: v_dual_mul_f32 v4, v4, v23
    dd 0xc8c62f0a, 0x0a0a2f0b    ; 020cc: v_dual_mul_f32 v10, v10, v23 :: v_dual_mul_f32 v11, v11, v23
    dd 0xc8c62f0c, 0x0c0c2f0d    ; 020d4: v_dual_mul_f32 v12, v12, v23 :: v_dual_mul_f32 v13, v13, v23
    dd 0xc8c62f0e, 0x0e0e2f0f    ; 020dc: v_dual_mul_f32 v14, v14, v23 :: v_dual_mul_f32 v15, v15, v23
    dd 0xc8c62f10, 0x10042f05    ; 020e4: v_dual_mul_f32 v16, v16, v23 :: v_dual_mul_f32 v5, v5, v23
    dd 0xc8c62f06, 0x06062f07    ; 020ec: v_dual_mul_f32 v6, v6, v23 :: v_dual_mul_f32 v7, v7, v23
    dd 0xc8c62f08, 0x08082f09    ; 020f4: v_dual_mul_f32 v8, v8, v23 :: v_dual_mul_f32 v9, v9, v23
    dd 0xd6310002, 0x03fc0b02, 0x43e00000    ; 020fc: v_med3_num_f32 v2, v2, s5, 0x43e00000
    dd 0xd6310003, 0x03fc0b03, 0x43e00000    ; 02108: v_med3_num_f32 v3, v3, s5, 0x43e00000
    dd 0xd631000a, 0x03fc0b0a, 0x43e00000    ; 02114: v_med3_num_f32 v10, v10, s5, 0x43e00000
    dd 0xd631000b, 0x03fc0b0b, 0x43e00000    ; 02120: v_med3_num_f32 v11, v11, s5, 0x43e00000
    dd 0xd631000c, 0x03fc0b0c, 0x43e00000    ; 0212c: v_med3_num_f32 v12, v12, s5, 0x43e00000
    dd 0xd631000d, 0x03fc0b0d, 0x43e00000    ; 02138: v_med3_num_f32 v13, v13, s5, 0x43e00000
    dd 0xd631000e, 0x03fc0b0e, 0x43e00000    ; 02144: v_med3_num_f32 v14, v14, s5, 0x43e00000
    dd 0xd631000f, 0x03fc0b0f, 0x43e00000    ; 02150: v_med3_num_f32 v15, v15, s5, 0x43e00000
    dd 0xd6310010, 0x03fc0b10, 0x43e00000    ; 0215c: v_med3_num_f32 v16, v16, s5, 0x43e00000
    dd 0xd6310011, 0x03fc0b11, 0x43e00000    ; 02168: v_med3_num_f32 v17, v17, s5, 0x43e00000
    dd 0xd6310004, 0x03fc0b04, 0x43e00000    ; 02174: v_med3_num_f32 v4, v4, s5, 0x43e00000
    dd 0xd6310005, 0x03fc0b05, 0x43e00000    ; 02180: v_med3_num_f32 v5, v5, s5, 0x43e00000
    dd 0xd6310006, 0x03fc0b06, 0x43e00000    ; 0218c: v_med3_num_f32 v6, v6, s5, 0x43e00000
    dd 0xd6310007, 0x03fc0b07, 0x43e00000    ; 02198: v_med3_num_f32 v7, v7, s5, 0x43e00000
    dd 0xd6310008, 0x03fc0b08, 0x43e00000    ; 021a4: v_med3_num_f32 v8, v8, s5, 0x43e00000
    dd 0xd7690018, 0x02020702    ; 021b0: v_cvt_pk_fp8_f32 v24.l, v2, v3
    dd 0x4a0428ff, 0x00000800    ; 021b8: v_add_nc_u32_e32 v2, 0x800, v20
    dd 0xd6310009, 0x03fc0b09, 0x43e00000    ; 021c0: v_med3_num_f32 v9, v9, s5, 0x43e00000
    dd 0xd769001a, 0x0202170a    ; 021cc: v_cvt_pk_fp8_f32 v26.l, v10, v11
    dd 0xd769401a, 0x02021b0c    ; 021d4: v_cvt_pk_fp8_f32 v26.h, v12, v13 op_sel:[0,0,1]
    dd 0xd769001b, 0x02021f0e    ; 021dc: v_cvt_pk_fp8_f32 v27.l, v14, v15
    dd 0xd769401b, 0x02022310    ; 021e4: v_cvt_pk_fp8_f32 v27.h, v16, v17 op_sel:[0,0,1]
    dd 0xd7694018, 0x02020b04    ; 021ec: v_cvt_pk_fp8_f32 v24.h, v4, v5 op_sel:[0,0,1]
    dd 0xd7690019, 0x02020f06    ; 021f4: v_cvt_pk_fp8_f32 v25.l, v6, v7
    dd 0xd7694019, 0x02021308    ; 021fc: v_cvt_pk_fp8_f32 v25.h, v8, v9 op_sel:[0,0,1]
    dd 0xd9382220, 0x00181a02    ; 02204: ds_store_2addr_b64 v2, v[26:27], v[24:25] offset0:32 offset1:34
    dd 0xbe84206a    ; 0220c: s_and_saveexec_b32 s4, vcc_lo
    dd 0x32042c97    ; 02210: v_lshrrev_b32_e32 v2, 23, v22
    dd 0xd8782440, 0x00000215    ; 02214: ds_store_b8 v21, v2 offset:9280
    dd 0x8c7e047e    ; 0221c: s_or_b32 exec_lo, exec_lo, s4
    dd 0xd6100002, 0x0205214a    ; 02220: v_bfe_u32 v2, v74, 16, 1
    dd 0xd6100003, 0x02052142    ; 02228: v_bfe_u32 v3, v66, 16, 1
    dd 0xd6100004, 0x0205214b    ; 02230: v_bfe_u32 v4, v75, 16, 1
    dd 0xd6100005, 0x02052143    ; 02238: v_bfe_u32 v5, v67, 16, 1
    dd 0xd6100006, 0x0205214c    ; 02240: v_bfe_u32 v6, v76, 16, 1
    dd 0xd6100007, 0x02052144    ; 02248: v_bfe_u32 v7, v68, 16, 1
    dd 0xd6550002, 0x03fe054a, 0x00007fff    ; 02250: v_add3_u32 v2, v74, v2, 0x7fff
    dd 0xd6550003, 0x03fe0742, 0x00007fff    ; 0225c: v_add3_u32 v3, v66, v3, 0x7fff
    dd 0xd6550004, 0x03fe094b, 0x00007fff    ; 02268: v_add3_u32 v4, v75, v4, 0x7fff
    dd 0xd6550005, 0x03fe0b43, 0x00007fff    ; 02274: v_add3_u32 v5, v67, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d4c, 0x00007fff    ; 02280: v_add3_u32 v6, v76, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f44, 0x00007fff    ; 0228c: v_add3_u32 v7, v68, v7, 0x7fff
    dd 0x361404ff, 0xffff0000    ; 02298: v_and_b32_e32 v10, 0xffff0000, v2
    dd 0x360406ff, 0xffff0000    ; 022a0: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x361608ff, 0xffff0000    ; 022a8: v_and_b32_e32 v11, 0xffff0000, v4
    dd 0x36060aff, 0xffff0000    ; 022b0: v_and_b32_e32 v3, 0xffff0000, v5
    dd 0x36180cff, 0xffff0000    ; 022b8: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0x36080eff, 0xffff0000    ; 022c0: v_and_b32_e32 v4, 0xffff0000, v7
    dd 0xd6100005, 0x0205214d    ; 022c8: v_bfe_u32 v5, v77, 16, 1
    dd 0xd6100006, 0x02052145    ; 022d0: v_bfe_u32 v6, v69, 16, 1
    dd 0xd6100007, 0x0205214e    ; 022d8: v_bfe_u32 v7, v78, 16, 1
    dd 0xd6100008, 0x02052146    ; 022e0: v_bfe_u32 v8, v70, 16, 1
    dd 0xd6100009, 0x0205214f    ; 022e8: v_bfe_u32 v9, v79, 16, 1
    dd 0xd6550005, 0x03fe0b4d, 0x00007fff    ; 022f0: v_add3_u32 v5, v77, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d45, 0x00007fff    ; 022fc: v_add3_u32 v6, v69, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f4e, 0x00007fff    ; 02308: v_add3_u32 v7, v78, v7, 0x7fff
    dd 0xd6550008, 0x03fe1146, 0x00007fff    ; 02314: v_add3_u32 v8, v70, v8, 0x7fff
    dd 0xd6550009, 0x03fe134f, 0x00007fff    ; 02320: v_add3_u32 v9, v79, v9, 0x7fff
    dd 0x361a0aff, 0xffff0000    ; 0232c: v_and_b32_e32 v13, 0xffff0000, v5
    dd 0x360a0cff, 0xffff0000    ; 02334: v_and_b32_e32 v5, 0xffff0000, v6
    dd 0x361c0eff, 0xffff0000    ; 0233c: v_and_b32_e32 v14, 0xffff0000, v7
    dd 0x360c10ff, 0xffff0000    ; 02344: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0x361e12ff, 0xffff0000    ; 0234c: v_and_b32_e32 v15, 0xffff0000, v9
    dd 0xd6100007, 0x02052147    ; 02354: v_bfe_u32 v7, v71, 16, 1
    dd 0xd6100008, 0x02052150    ; 0235c: v_bfe_u32 v8, v80, 16, 1
    dd 0xd6100009, 0x02052148    ; 02364: v_bfe_u32 v9, v72, 16, 1
    dd 0xd6100010, 0x02052151    ; 0236c: v_bfe_u32 v16, v81, 16, 1
    dd 0xd6100011, 0x02052149    ; 02374: v_bfe_u32 v17, v73, 16, 1
    dd 0xd6550007, 0x03fe0f47, 0x00007fff    ; 0237c: v_add3_u32 v7, v71, v7, 0x7fff
    dd 0xd6550008, 0x03fe1150, 0x00007fff    ; 02388: v_add3_u32 v8, v80, v8, 0x7fff
    dd 0xd6550009, 0x03fe1348, 0x00007fff    ; 02394: v_add3_u32 v9, v72, v9, 0x7fff
    dd 0xd6550016, 0x03fe2151, 0x00007fff    ; 023a0: v_add3_u32 v22, v81, v16, 0x7fff
    dd 0xd6550017, 0x03fe2349, 0x00007fff    ; 023ac: v_add3_u32 v23, v73, v17, 0x7fff
    dd 0x360e0eff, 0xffff0000    ; 023b8: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x362010ff, 0xffff0000    ; 023c0: v_and_b32_e32 v16, 0xffff0000, v8
    dd 0x361012ff, 0xffff0000    ; 023c8: v_and_b32_e32 v8, 0xffff0000, v9
    dd 0x36222cff, 0xffff0000    ; 023d0: v_and_b32_e32 v17, 0xffff0000, v22
    dd 0x36122eff, 0xffff0000    ; 023d8: v_and_b32_e32 v9, 0xffff0000, v23
    dd 0x8b037e03    ; 023e0: s_and_b32 s3, s3, exec_lo
    dd 0xbfa100db    ; 023e4: s_cbranch_scc0 219
    dd 0x8102a002    ; 023e8: s_add_co_i32 s2, s2, 32
    dd 0xbf870499    ; 023ec: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x9302ff02, 0x00040005    ; 023f0: s_bfe_u32 s2, s2, 0x40005
    dd 0xbf0a8e02    ; 023f8: s_cmp_lt_u32 s2, 14
    dd 0xbfa200d5    ; 023fc: s_cbranch_scc1 213
    dd 0x84028402    ; 02400: s_lshl_b32 s2, s2, 4
    dd 0xbf870099    ; 02404: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd647001a, 0x02060202    ; 02408: v_add_lshl_u32 v26, s2, v1, 1
    dd 0xcf216080, 0x0000009f, 0x17001a1b    ; 02410: v_dual_mov_b32 v27, 0 :: v_dual_ashrrev_i32 v23, 31, v26
    dd 0x7e2c031a    ; 0241c: v_mov_b32_e32 v22, v26
    dd 0xbf8701a2    ; 02420: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd652001c, 0x0449051a    ; 02424: v_lshl_add_u64 v[28:29], v[26:27], 2, v[18:19]
    dd 0x4a343490    ; 0242c: v_add_nc_u32_e32 v26, 16, v26
    dd 0xd652001e, 0x04490516    ; 02430: v_lshl_add_u64 v[30:31], v[22:23], 2, v[18:19]
    dd 0xbf870002    ; 02438: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6520020, 0x0449051a    ; 0243c: v_lshl_add_u64 v[32:33], v[26:27], 2, v[18:19]
    dd 0xbf850002    ; 02444: s_clause 0x2
    dd 0xee05007c, 0x00000001, 0x0000001c    ; 02448: global_load_b32 v1, v[28:29], off
    dd 0xee05c07c, 0x00000016, 0x0000041e    ; 02454: global_load_b128 v[22:25], v[30:31], off offset:4
    dd 0xee05007c, 0x00000025, 0x00000020    ; 02460: global_load_b32 v37, v[32:33], off
    dd 0x3436349f    ; 0246c: v_ashrrev_i32_e32 v27, 31, v26
    dd 0xee05807c, 0x0000001e, 0x0000141e    ; 02470: global_load_b96 v[30:32], v[30:31], off offset:20
    dd 0xd6520012, 0x0449051a    ; 0247c: v_lshl_add_u64 v[18:19], v[26:27], 2, v[18:19]
    dd 0xbf850001    ; 02484: s_clause 0x1
    dd 0xee05c07c, 0x0000001a, 0x00000412    ; 02488: global_load_b128 v[26:29], v[18:19], off offset:4
    dd 0xee05807c, 0x00000022, 0x00001412    ; 02494: global_load_b96 v[34:36], v[18:19], off offset:20
    dd 0xbfc00005    ; 024a0: s_wait_loadcnt 0x5
    dd 0xbfc50000    ; 024a4: s_wait_xcnt 0x0
    dd 0xc8c61501, 0x12001701    ; 024a8: v_dual_mul_f32 v18, v1, v10 :: v_dual_mul_f32 v1, v1, v11
    dd 0xbfc00004    ; 024b0: s_wait_loadcnt 0x4
    dd 0xc8c61716, 0x0b0a1516    ; 024b4: v_dual_mul_f32 v11, v22, v11 :: v_dual_mul_f32 v10, v22, v10
    dd 0xbfc00003    ; 024bc: s_wait_loadcnt 0x3
    dd 0xc8c60725, 0x16120525    ; 024c0: v_dual_mul_f32 v22, v37, v3 :: v_dual_mul_f32 v19, v37, v2
    dd 0xcf0c3117, 0x000c0118, 0x25000d21    ; 024c8: v_dual_mul_f32 v33, v23, v12 :: v_dual_mul_f32 v37, v24, v13
    dd 0xc8c61918, 0x0c0c1b17    ; 024d4: v_dual_mul_f32 v12, v24, v12 :: v_dual_mul_f32 v13, v23, v13
    dd 0xbfc00002    ; 024dc: s_wait_loadcnt 0x2
    dd 0xc8c61d19, 0x17181f1e    ; 024e0: v_dual_mul_f32 v23, v25, v14 :: v_dual_mul_f32 v24, v30, v15
    dd 0xc8c61d1e, 0x0e0e1f19    ; 024e8: v_dual_mul_f32 v14, v30, v14 :: v_dual_mul_f32 v15, v25, v15
    dd 0xc8c6211f, 0x191e2320    ; 024f0: v_dual_mul_f32 v25, v31, v16 :: v_dual_mul_f32 v30, v32, v17
    dd 0xc8c62120, 0x1010231f    ; 024f8: v_dual_mul_f32 v16, v32, v16 :: v_dual_mul_f32 v17, v31, v17
    dd 0xcf144112, 0x000b0101, 0x01000a0b    ; 02500: v_dual_sub_f32 v11, v18, v11 :: v_dual_add_f32 v1, v1, v10
    dd 0xbfc00001    ; 0250c: s_wait_loadcnt 0x1
    dd 0xc8c6071a, 0x0302051a    ; 02510: v_dual_mul_f32 v3, v26, v3 :: v_dual_mul_f32 v2, v26, v2
    dd 0x08144b21    ; 02518: v_sub_f32_e32 v10, v33, v37
    dd 0xcf10310d, 0x000c011c, 0x1200050c    ; 0251c: v_dual_add_f32 v12, v13, v12 :: v_dual_mul_f32 v18, v28, v5
    dd 0xc8c6091b, 0x0d04091c    ; 02528: v_dual_mul_f32 v13, v27, v4 :: v_dual_mul_f32 v4, v28, v4
    dd 0x100a0b1b    ; 02530: v_mul_f32_e32 v5, v27, v5
    dd 0xbfc00000    ; 02534: s_wait_loadcnt 0x0
    dd 0xc9463117, 0x17180f22    ; 02538: v_dual_sub_f32 v23, v23, v24 :: v_dual_mul_f32 v24, v34, v7
    dd 0xc9061d0f, 0x0e060f1d    ; 02540: v_dual_add_f32 v14, v15, v14 :: v_dual_mul_f32 v7, v29, v7
    dd 0xc8c60d1d, 0x0f060d22    ; 02548: v_dual_mul_f32 v15, v29, v6 :: v_dual_mul_f32 v6, v34, v6
    dd 0x06202111    ; 02550: v_add_f32_e32 v16, v17, v16
    dd 0xcf143119, 0x001e0123, 0x11000819    ; 02554: v_dual_sub_f32 v25, v25, v30 :: v_dual_mul_f32 v17, v35, v8
    dd 0xcf0c3124, 0x00090124, 0x0800081a    ; 02560: v_dual_mul_f32 v26, v36, v9 :: v_dual_mul_f32 v8, v36, v8
    dd 0xc8c81323, 0x09020516    ; 0256c: v_dual_mul_f32 v9, v35, v9 :: v_dual_add_f32 v2, v22, v2
    dd 0xd610001b, 0x0205210b    ; 02574: v_bfe_u32 v27, v11, 16, 1
    dd 0xd610001c, 0x02052101    ; 0257c: v_bfe_u32 v28, v1, 16, 1
    dd 0xc94a0713, 0x0312250d    ; 02584: v_dual_sub_f32 v3, v19, v3 :: v_dual_sub_f32 v18, v13, v18
    dd 0xd6100013, 0x0205210a    ; 0258c: v_bfe_u32 v19, v10, 16, 1
    dd 0xd6100016, 0x0205210c    ; 02594: v_bfe_u32 v22, v12, 16, 1
    dd 0xcf104105, 0x00040107, 0x06000604    ; 0259c: v_dual_add_f32 v4, v5, v4 :: v_dual_add_f32 v6, v7, v6
    dd 0xd6100005, 0x02052117    ; 025a8: v_bfe_u32 v5, v23, 16, 1
    dd 0xd610000d, 0x0205210e    ; 025b0: v_bfe_u32 v13, v14, 16, 1
    dd 0xc94a310f, 0x18103511    ; 025b8: v_dual_sub_f32 v24, v15, v24 :: v_dual_sub_f32 v17, v17, v26
    dd 0x06101109    ; 025c0: v_add_f32_e32 v8, v9, v8
    dd 0xd6550009, 0x03fe370b, 0x00007fff    ; 025c4: v_add3_u32 v9, v11, v27, 0x7fff
    dd 0xd6100007, 0x02052119    ; 025d0: v_bfe_u32 v7, v25, 16, 1
    dd 0xd610000f, 0x02052110    ; 025d8: v_bfe_u32 v15, v16, 16, 1
    dd 0xd6550001, 0x03fe3901, 0x00007fff    ; 025e0: v_add3_u32 v1, v1, v28, 0x7fff
    dd 0xd610001a, 0x02052103    ; 025ec: v_bfe_u32 v26, v3, 16, 1
    dd 0xd610001b, 0x02052102    ; 025f4: v_bfe_u32 v27, v2, 16, 1
    dd 0xd6550013, 0x03fe270a, 0x00007fff    ; 025fc: v_add3_u32 v19, v10, v19, 0x7fff
    dd 0xd6550016, 0x03fe2d0c, 0x00007fff    ; 02608: v_add3_u32 v22, v12, v22, 0x7fff
    dd 0xd610001c, 0x02052112    ; 02614: v_bfe_u32 v28, v18, 16, 1
    dd 0xd610001d, 0x02052104    ; 0261c: v_bfe_u32 v29, v4, 16, 1
    dd 0xd6550005, 0x03fe0b17, 0x00007fff    ; 02624: v_add3_u32 v5, v23, v5, 0x7fff
    dd 0xd6550017, 0x03fe1b0e, 0x00007fff    ; 02630: v_add3_u32 v23, v14, v13, 0x7fff
    dd 0xd610001e, 0x02052118    ; 0263c: v_bfe_u32 v30, v24, 16, 1
    dd 0xd610001f, 0x02052106    ; 02644: v_bfe_u32 v31, v6, 16, 1
    dd 0xd6100020, 0x02052111    ; 0264c: v_bfe_u32 v32, v17, 16, 1
    dd 0x361412ff, 0xffff0000    ; 02654: v_and_b32_e32 v10, 0xffff0000, v9
    dd 0xd6100021, 0x02052108    ; 0265c: v_bfe_u32 v33, v8, 16, 1
    dd 0xd6550007, 0x03fe0f19, 0x00007fff    ; 02664: v_add3_u32 v7, v25, v7, 0x7fff
    dd 0xd6550019, 0x03fe1f10, 0x00007fff    ; 02670: v_add3_u32 v25, v16, v15, 0x7fff
    dd 0x361602ff, 0xffff0000    ; 0267c: v_and_b32_e32 v11, 0xffff0000, v1
    dd 0xd6550001, 0x03fe3503, 0x00007fff    ; 02684: v_add3_u32 v1, v3, v26, 0x7fff
    dd 0xd6550003, 0x03fe3702, 0x00007fff    ; 02690: v_add3_u32 v3, v2, v27, 0x7fff
    dd 0x361826ff, 0xffff0000    ; 0269c: v_and_b32_e32 v12, 0xffff0000, v19
    dd 0x361a2cff, 0xffff0000    ; 026a4: v_and_b32_e32 v13, 0xffff0000, v22
    dd 0xd6550009, 0x03fe3912, 0x00007fff    ; 026ac: v_add3_u32 v9, v18, v28, 0x7fff
    dd 0xd6550012, 0x03fe3b04, 0x00007fff    ; 026b8: v_add3_u32 v18, v4, v29, 0x7fff
    dd 0x361e2eff, 0xffff0000    ; 026c4: v_and_b32_e32 v15, 0xffff0000, v23
    dd 0xd6550013, 0x03fe3d18, 0x00007fff    ; 026cc: v_add3_u32 v19, v24, v30, 0x7fff
    dd 0xd6550016, 0x03fe3f06, 0x00007fff    ; 026d8: v_add3_u32 v22, v6, v31, 0x7fff
    dd 0xd6550011, 0x03fe4111, 0x00007fff    ; 026e4: v_add3_u32 v17, v17, v32, 0x7fff
    dd 0xd6550017, 0x03fe4308, 0x00007fff    ; 026f0: v_add3_u32 v23, v8, v33, 0x7fff
    dd 0x361c0aff, 0xffff0000    ; 026fc: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x36200eff, 0xffff0000    ; 02704: v_and_b32_e32 v16, 0xffff0000, v7
    dd 0x360402ff, 0xffff0000    ; 0270c: v_and_b32_e32 v2, 0xffff0000, v1
    dd 0x360606ff, 0xffff0000    ; 02714: v_and_b32_e32 v3, 0xffff0000, v3
    dd 0x360812ff, 0xffff0000    ; 0271c: v_and_b32_e32 v4, 0xffff0000, v9
    dd 0x360a24ff, 0xffff0000    ; 02724: v_and_b32_e32 v5, 0xffff0000, v18
    dd 0x360c26ff, 0xffff0000    ; 0272c: v_and_b32_e32 v6, 0xffff0000, v19
    dd 0x360e2cff, 0xffff0000    ; 02734: v_and_b32_e32 v7, 0xffff0000, v22
    dd 0x361022ff, 0xffff0000    ; 0273c: v_and_b32_e32 v8, 0xffff0000, v17
    dd 0x36122eff, 0xffff0000    ; 02744: v_and_b32_e32 v9, 0xffff0000, v23
    dd 0x362232ff, 0xffff0000    ; 0274c: v_and_b32_e32 v17, 0xffff0000, v25
    dd 0xd62a0501, 0x0409010a    ; 02754: v_max3_num_f32 v1, |v10|, 0, |v2|
    dd 0x7f263880    ; 0275c: v_mov_b16_e32 v19.h, 0
    dd 0xbe8200ff, 0xc3e00000    ; 02760: s_mov_b32 s2, 0xc3e00000
    dd 0xbf870112    ; 02768: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0601, 0x040e1701    ; 0276c: v_max3_num_f32 v1, v1, |v11|, |v3|
    dd 0xd6440016, 0x03fe2713, 0x07060302    ; 02774: v_perm_b32 v22, v19, v19, 0x7060302
    dd 0xd6440017, 0x03fe2713, 0x07060302    ; 02780: v_perm_b32 v23, v19, v19, 0x7060302
    dd 0xbf870123    ; 0278c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd62a0601, 0x04121901    ; 02790: v_max3_num_f32 v1, v1, |v12|, |v4|
    dd 0x7e263993    ; 02798: v_mov_b16_e32 v19.l, v19.h
    dd 0xd62a0601, 0x04161b01    ; 0279c: v_max3_num_f32 v1, v1, |v13|, |v5|
    dd 0xbf870091    ; 027a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0601, 0x041a1d01    ; 027a8: v_max3_num_f32 v1, v1, |v14|, |v6|
    dd 0xd62a0601, 0x041e1f01    ; 027b0: v_max3_num_f32 v1, v1, |v15|, |v7|
    dd 0xbf870091    ; 027b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0601, 0x04222101    ; 027bc: v_max3_num_f32 v1, v1, |v16|, |v8|
    dd 0xd62a0601, 0x04262301    ; 027c4: v_max3_num_f32 v1, v1, |v17|, |v9|
    dd 0xbf870091    ; 027cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6730012, 0x02812101    ; 027d0: v_permlane_xor_b32 v18, v1, 16, 32
    dd 0xd62a0001, 0x03fe2501, 0x38d1b717    ; 027d8: v_max3_num_f32 v1, v1, v18, 0x38d1b717
    dd 0xbf870091    ; 027e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100202ff, 0x3b124925    ; 027e8: v_mul_f32_e32 v1, 0x3b124925, v1
    dd 0x4a0202ff, 0x007fffff    ; 027f0: v_add_nc_u32_e32 v1, 0x7fffff, v1
    dd 0xbf870091    ; 027f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362402ff, 0xff800000    ; 027fc: v_and_b32_e32 v18, 0xff800000, v1
    dd 0x4c3024ff, 0x7f000000    ; 02804: v_sub_nc_u32_e32 v24, 0x7f000000, v18
    dd 0xd6440012, 0x03fe2713, 0x07060302    ; 0280c: v_perm_b32 v18, v19, v19, 0x7060302
    dd 0xbf870002    ; 02818: s_delay_alu instid0(VALU_DEP_2)
    dd 0xc8c6310a, 0x0a0a310b    ; 0281c: v_dual_mul_f32 v10, v10, v24 :: v_dual_mul_f32 v11, v11, v24
    dd 0xc8c6310c, 0x0c0c310d    ; 02824: v_dual_mul_f32 v12, v12, v24 :: v_dual_mul_f32 v13, v13, v24
    dd 0xc8c6310e, 0x0e0e310f    ; 0282c: v_dual_mul_f32 v14, v14, v24 :: v_dual_mul_f32 v15, v15, v24
    dd 0xc8c63110, 0x10103111    ; 02834: v_dual_mul_f32 v16, v16, v24 :: v_dual_mul_f32 v17, v17, v24
    dd 0xc8c63102, 0x02023103    ; 0283c: v_dual_mul_f32 v2, v2, v24 :: v_dual_mul_f32 v3, v3, v24
    dd 0xc8c63104, 0x04043105    ; 02844: v_dual_mul_f32 v4, v4, v24 :: v_dual_mul_f32 v5, v5, v24
    dd 0xc8c63106, 0x06063107    ; 0284c: v_dual_mul_f32 v6, v6, v24 :: v_dual_mul_f32 v7, v7, v24
    dd 0xc8c63108, 0x08083109    ; 02854: v_dual_mul_f32 v8, v8, v24 :: v_dual_mul_f32 v9, v9, v24
    dd 0xd631000a, 0x03fc050a, 0x43e00000    ; 0285c: v_med3_num_f32 v10, v10, s2, 0x43e00000
    dd 0xd631000b, 0x03fc050b, 0x43e00000    ; 02868: v_med3_num_f32 v11, v11, s2, 0x43e00000
    dd 0xd631000c, 0x03fc050c, 0x43e00000    ; 02874: v_med3_num_f32 v12, v12, s2, 0x43e00000
    dd 0xd631000d, 0x03fc050d, 0x43e00000    ; 02880: v_med3_num_f32 v13, v13, s2, 0x43e00000
    dd 0xd631000e, 0x03fc050e, 0x43e00000    ; 0288c: v_med3_num_f32 v14, v14, s2, 0x43e00000
    dd 0xd631000f, 0x03fc050f, 0x43e00000    ; 02898: v_med3_num_f32 v15, v15, s2, 0x43e00000
    dd 0xd6310010, 0x03fc0510, 0x43e00000    ; 028a4: v_med3_num_f32 v16, v16, s2, 0x43e00000
    dd 0xd6310011, 0x03fc0511, 0x43e00000    ; 028b0: v_med3_num_f32 v17, v17, s2, 0x43e00000
    dd 0xd6310002, 0x03fc0502, 0x43e00000    ; 028bc: v_med3_num_f32 v2, v2, s2, 0x43e00000
    dd 0xd6310003, 0x03fc0503, 0x43e00000    ; 028c8: v_med3_num_f32 v3, v3, s2, 0x43e00000
    dd 0xd6310004, 0x03fc0504, 0x43e00000    ; 028d4: v_med3_num_f32 v4, v4, s2, 0x43e00000
    dd 0xd6310005, 0x03fc0505, 0x43e00000    ; 028e0: v_med3_num_f32 v5, v5, s2, 0x43e00000
    dd 0xd6310006, 0x03fc0506, 0x43e00000    ; 028ec: v_med3_num_f32 v6, v6, s2, 0x43e00000
    dd 0xd6310007, 0x03fc0507, 0x43e00000    ; 028f8: v_med3_num_f32 v7, v7, s2, 0x43e00000
    dd 0xd6310008, 0x03fc0508, 0x43e00000    ; 02904: v_med3_num_f32 v8, v8, s2, 0x43e00000
    dd 0xd6310009, 0x03fc0509, 0x43e00000    ; 02910: v_med3_num_f32 v9, v9, s2, 0x43e00000
    dd 0xd7690016, 0x0202170a    ; 0291c: v_cvt_pk_fp8_f32 v22.l, v10, v11
    dd 0xd7694016, 0x02021b0c    ; 02924: v_cvt_pk_fp8_f32 v22.h, v12, v13 op_sel:[0,0,1]
    dd 0xd7690017, 0x02021f0e    ; 0292c: v_cvt_pk_fp8_f32 v23.l, v14, v15
    dd 0xd7694017, 0x02022310    ; 02934: v_cvt_pk_fp8_f32 v23.h, v16, v17 op_sel:[0,0,1]
    dd 0xd7690012, 0x02020702    ; 0293c: v_cvt_pk_fp8_f32 v18.l, v2, v3
    dd 0xd7694012, 0x02020b04    ; 02944: v_cvt_pk_fp8_f32 v18.h, v4, v5 op_sel:[0,0,1]
    dd 0xd7690013, 0x02020f06    ; 0294c: v_cvt_pk_fp8_f32 v19.l, v6, v7
    dd 0xd7694013, 0x02021308    ; 02954: v_cvt_pk_fp8_f32 v19.h, v8, v9 op_sel:[0,0,1]
    dd 0x4a0428ff, 0x00000800    ; 0295c: v_add_nc_u32_e32 v2, 0x800, v20
    dd 0xd9382624, 0x00121602    ; 02964: ds_store_2addr_b64 v2, v[22:23], v[18:19] offset0:36 offset1:38
    dd 0x8b7e6a7e    ; 0296c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0x32020297    ; 02970: v_lshrrev_b32_e32 v1, 23, v1
    dd 0xd8782441, 0x00000115    ; 02974: ds_store_b8 v21, v1 offset:9281
    dd 0x8c7e007e    ; 0297c: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 02980: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02984: s_barrier_signal -1
    dd 0xcf455084, 0x00000083, 0x01000002    ; 02988: v_dual_lshlrev_b32 v2, 4, v0 :: v_dual_lshrrev_b32 v1, 3, v0
    dd 0x7e0a0280    ; 02994: v_mov_b32_e32 v5, 0
    dd 0x81003201    ; 02998: s_add_co_i32 s0, s1, s50
    dd 0xbe810080    ; 0299c: s_mov_b32 s1, 0
    dd 0xbf870002    ; 029a0: s_delay_alu instid0(VALU_DEP_2)
    dd 0x360804ff, 0x00000070    ; 029a4: v_and_b32_e32 v4, 0x70, v2
    dd 0xa9820010    ; 029ac: s_add_nc_u64 s[2:3], s[16:17], s[0:1]
    dd 0x85008500    ; 029b0: s_lshr_b32 s0, s0, 5
    dd 0x8b6a147e    ; 029b4: s_and_b32 vcc_lo, exec_lo, s20
    dd 0xa9800012    ; 029b8: s_add_nc_u64 s[0:1], s[18:19], s[0:1]
    dd 0x50040802    ; 029bc: v_add_nc_u64_e32 v[2:3], s[2:3], v[4:5]
    dd 0xbf94ffff    ; 029c0: s_barrier_wait 0xffff
    dd 0xbfa3060b    ; 029c4: s_cbranch_vccz 1547
    dd 0xd60b0010, 0x0411ff01, 0x00000090    ; 029c8: v_mad_u32_u24 v16, v1, 0x90, v4
    dd 0x4a020222    ; 029d4: v_add_nc_u32_e32 v1, s34, v1
    dd 0x8b6a237e    ; 029d8: s_and_b32 vcc_lo, exec_lo, s35
    dd 0xdbfc0000, 0x04000010    ; 029dc: ds_load_b128 v[4:7], v16
    dd 0xdbfc0900, 0x08000010    ; 029e4: ds_load_b128 v[8:11], v16 offset:2304
    dd 0xdbfc1200, 0x0c000010    ; 029ec: ds_load_b128 v[12:15], v16 offset:4608
    dd 0xdbfc1b00, 0x10000010    ; 029f4: ds_load_b128 v[16:19], v16 offset:6912
    dd 0xcf410090, 0x000100a0, 0x18000116    ; 029fc: v_dual_add_nc_u32 v22, 16, v1 :: v_dual_add_nc_u32 v24, 32, v1
    dd 0x4a3402b0    ; 02a08: v_add_nc_u32_e32 v26, 48, v1
    dd 0xd6fa0014, 0x040a021c    ; 02a0c: v_mad_nc_u64_u32 v[20:21], s28, v1, v[2:3]
    dd 0xbf870213    ; 02a14: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6fa0016, 0x040a2c1c    ; 02a18: v_mad_nc_u64_u32 v[22:23], s28, v22, v[2:3]
    dd 0xd6fa0018, 0x040a301c    ; 02a20: v_mad_nc_u64_u32 v[24:25], s28, v24, v[2:3]
    dd 0xbf870004    ; 02a28: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6fa0002, 0x040a341c    ; 02a2c: v_mad_nc_u64_u32 v[2:3], s28, v26, v[2:3]
    dd 0xbfc60003    ; 02a34: s_wait_dscnt 0x3
    dd 0xee07407c, 0x02000000, 0x00000014    ; 02a38: global_store_b128 v[20:21], v[4:7], off
    dd 0xbfc60002    ; 02a44: s_wait_dscnt 0x2
    dd 0xee07407c, 0x04000000, 0x00000016    ; 02a48: global_store_b128 v[22:23], v[8:11], off
    dd 0xbfc60001    ; 02a54: s_wait_dscnt 0x1
    dd 0xee07407c, 0x06000000, 0x00000018    ; 02a58: global_store_b128 v[24:25], v[12:15], off
    dd 0xbfc60000    ; 02a64: s_wait_dscnt 0x0
    dd 0xee07407c, 0x08000000, 0x00000002    ; 02a68: global_store_b128 v[2:3], v[16:19], off
    dd 0xbfa30a9f    ; 02a74: s_cbranch_vccz 2719
    dd 0xcf450082, 0x00000022, 0x00000001    ; 02a78: v_dual_lshlrev_b32 v1, 2, v0 :: v_dual_add_nc_u32 v0, s34, v0
    dd 0xd8d82400, 0x02000001    ; 02a84: ds_load_b32 v2, v1 offset:9216
    dd 0xd6fa0000, 0x0002001d    ; 02a8c: v_mad_nc_u64_u32 v[0:1], s29, v0, s[0:1]
    dd 0xbfc60000    ; 02a94: s_wait_dscnt 0x0
    dd 0xee06807c, 0x01000000, 0x00000000    ; 02a98: global_store_b32 v[0:1], v2, off
    dd 0xbfb60003    ; 02aa4: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 02aa8: s_endpgm
    dd 0xbf068033    ; 02aac: s_cmp_eq_u32 s51, 0
    dd 0xbfa20627    ; 02ab0: s_cbranch_scc1 1575
    dd 0x16030cff, 0x00000110    ; 02ab4: v_mul_u32_u24_e32 v1, 0x110, v134
    dd 0xb8520110    ; 02abc: s_mulk_i32 s82, 0x110
    dd 0x84008724    ; 02ac0: s_lshl_b32 s0, s36, 7
    dd 0xd76d0002, 0x0202f77a    ; 02ac4: v_cvt_pk_bf16_f32 v2, v122, v123
    dd 0x81005200    ; 02acc: s_add_co_i32 s0, s0, s82
    dd 0xd76d0003, 0x0202fb7c    ; 02ad0: v_cvt_pk_bf16_f32 v3, v124, v125
    dd 0xd6550001, 0x061e0200    ; 02ad8: v_add3_u32 v1, s0, v1, v135
    dd 0xd76d0004, 0x0202ff7e    ; 02ae0: v_cvt_pk_bf16_f32 v4, v126, v127
    dd 0xd76d0005, 0x02030380    ; 02ae8: v_cvt_pk_bf16_f32 v5, v128, v129
    dd 0xd76d0006, 0x0202e772    ; 02af0: v_cvt_pk_bf16_f32 v6, v114, v115
    dd 0xd76d0007, 0x0202eb74    ; 02af8: v_cvt_pk_bf16_f32 v7, v116, v117
    dd 0xd76d0008, 0x0202ef76    ; 02b00: v_cvt_pk_bf16_f32 v8, v118, v119
    dd 0xd76d0009, 0x0202f378    ; 02b08: v_cvt_pk_bf16_f32 v9, v120, v121
    dd 0xdb7c0000, 0x00000201    ; 02b10: ds_store_b128 v1, v[2:5]
    dd 0xdb7c0020, 0x00000601    ; 02b18: ds_store_b128 v1, v[6:9] offset:32
    dd 0xd76d0002, 0x0202d76a    ; 02b20: v_cvt_pk_bf16_f32 v2, v106, v107
    dd 0xd76d0003, 0x0202db6c    ; 02b28: v_cvt_pk_bf16_f32 v3, v108, v109
    dd 0xd76d0004, 0x0202df6e    ; 02b30: v_cvt_pk_bf16_f32 v4, v110, v111
    dd 0xd76d0005, 0x0202e370    ; 02b38: v_cvt_pk_bf16_f32 v5, v112, v113
    dd 0xd76d0006, 0x0202c762    ; 02b40: v_cvt_pk_bf16_f32 v6, v98, v99
    dd 0xd76d0007, 0x0202cb64    ; 02b48: v_cvt_pk_bf16_f32 v7, v100, v101
    dd 0xd76d0008, 0x0202cf66    ; 02b50: v_cvt_pk_bf16_f32 v8, v102, v103
    dd 0xd76d0009, 0x0202d368    ; 02b58: v_cvt_pk_bf16_f32 v9, v104, v105
    dd 0xdb7c0040, 0x00000201    ; 02b60: ds_store_b128 v1, v[2:5] offset:64
    dd 0xdb7c0060, 0x00000601    ; 02b68: ds_store_b128 v1, v[6:9] offset:96
    dd 0xd76d0002, 0x0202b75a    ; 02b70: v_cvt_pk_bf16_f32 v2, v90, v91
    dd 0xd76d0003, 0x0202bb5c    ; 02b78: v_cvt_pk_bf16_f32 v3, v92, v93
    dd 0xd76d0004, 0x0202bf5e    ; 02b80: v_cvt_pk_bf16_f32 v4, v94, v95
    dd 0xd76d0005, 0x0202c360    ; 02b88: v_cvt_pk_bf16_f32 v5, v96, v97
    dd 0xd76d0006, 0x0202a752    ; 02b90: v_cvt_pk_bf16_f32 v6, v82, v83
    dd 0xd76d0007, 0x0202ab54    ; 02b98: v_cvt_pk_bf16_f32 v7, v84, v85
    dd 0xd76d0008, 0x0202af56    ; 02ba0: v_cvt_pk_bf16_f32 v8, v86, v87
    dd 0xd76d0009, 0x0202b358    ; 02ba8: v_cvt_pk_bf16_f32 v9, v88, v89
    dd 0xdb7c1100, 0x00000201    ; 02bb0: ds_store_b128 v1, v[2:5] offset:4352
    dd 0xdb7c1120, 0x00000601    ; 02bb8: ds_store_b128 v1, v[6:9] offset:4384
    dd 0xd76d0002, 0x0202974a    ; 02bc0: v_cvt_pk_bf16_f32 v2, v74, v75
    dd 0xd76d0003, 0x02029b4c    ; 02bc8: v_cvt_pk_bf16_f32 v3, v76, v77
    dd 0xd76d0004, 0x02029f4e    ; 02bd0: v_cvt_pk_bf16_f32 v4, v78, v79
    dd 0xd76d0005, 0x0202a350    ; 02bd8: v_cvt_pk_bf16_f32 v5, v80, v81
    dd 0xd76d0006, 0x02028742    ; 02be0: v_cvt_pk_bf16_f32 v6, v66, v67
    dd 0xd76d0007, 0x02028b44    ; 02be8: v_cvt_pk_bf16_f32 v7, v68, v69
    dd 0xd76d0008, 0x02028f46    ; 02bf0: v_cvt_pk_bf16_f32 v8, v70, v71
    dd 0xd76d0009, 0x02029348    ; 02bf8: v_cvt_pk_bf16_f32 v9, v72, v73
    dd 0xdb7c1140, 0x00000201    ; 02c00: ds_store_b128 v1, v[2:5] offset:4416
    dd 0xdb7c1160, 0x00000601    ; 02c08: ds_store_b128 v1, v[6:9] offset:4448
    dd 0xbfc60000    ; 02c10: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02c14: s_barrier_signal -1
    dd 0xaa80423c    ; 02c18: s_mul_u64 s[0:1], s[60:61], s[66:67]
    dd 0xbeb30080    ; 02c1c: s_mov_b32 s51, 0
    dd 0x84808100    ; 02c20: s_lshl_b64 s[0:1], s[0:1], 1
    dd 0xca220080, 0x03030c84    ; 02c24: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 4, v134
    dd 0xa980002c    ; 02c2c: s_add_nc_u64 s[0:1], s[44:45], s[0:1]
    dd 0x84828132    ; 02c30: s_lshl_b64 s[2:3], s[50:51], 1
    dd 0x32080084    ; 02c34: v_lshrrev_b32_e32 v4, 4, v0
    dd 0xa9800200    ; 02c38: s_add_nc_u64 s[0:1], s[0:1], s[2:3]
    dd 0x8b6a147e    ; 02c3c: s_and_b32 vcc_lo, exec_lo, s20
    dd 0x50000400    ; 02c40: v_add_nc_u64_e32 v[0:1], s[0:1], v[2:3]
    dd 0xbf94ffff    ; 02c44: s_barrier_wait 0xffff
    dd 0xbfa306c2    ; 02c48: s_cbranch_vccz 1730
    dd 0xcf412022, 0x00040022, 0x03540428    ; 02c4c: v_dual_add_nc_u32 v40, s34, v4 :: v_dual_bitop2_b32 v3, s34, v4 bitop3:0x54
    dd 0xd60b0020, 0x0409ff04, 0x00000110    ; 02c58: v_mad_u32_u24 v32, v4, 0x110, v2
    dd 0xdbfc2200, 0x12000020    ; 02c64: ds_load_b128 v[18:21], v32 offset:8704
    dd 0xdbfc2a80, 0x16000020    ; 02c6c: ds_load_b128 v[22:25], v32 offset:10880
    dd 0xcf410088, 0x00280090, 0x0b00280a    ; 02c74: v_dual_add_nc_u32 v10, 8, v40 :: v_dual_add_nc_u32 v11, 16, v40
    dd 0xd6fa001a, 0x02020631    ; 02c80: v_mad_nc_u64_u32 v[26:27], s49, v3, 0
    dd 0xdbfc0000, 0x02000020    ; 02c88: ds_load_b128 v[2:5], v32
    dd 0xdbfc0880, 0x06000020    ; 02c90: ds_load_b128 v[6:9], v32 offset:2176
    dd 0xcf410098, 0x002800a0, 0x2a002829    ; 02c98: v_dual_add_nc_u32 v41, 24, v40 :: v_dual_add_nc_u32 v42, 32, v40
    dd 0xd6fa001c, 0x02021431    ; 02ca4: v_mad_nc_u64_u32 v[28:29], s49, v10, 0
    dd 0xd6fa001e, 0x02021631    ; 02cac: v_mad_nc_u64_u32 v[30:31], s49, v11, 0
    dd 0xdbfc1100, 0x0a000020    ; 02cb4: ds_load_b128 v[10:13], v32 offset:4352
    dd 0xdbfc1980, 0x0e000020    ; 02cbc: ds_load_b128 v[14:17], v32 offset:6528
    dd 0xcf4100a8, 0x002800b0, 0x2e00282c    ; 02cc4: v_dual_add_nc_u32 v44, 40, v40 :: v_dual_add_nc_u32 v46, 48, v40
    dd 0xd6520022, 0x0401031a    ; 02cd0: v_lshl_add_u64 v[34:35], v[26:27], 1, v[0:1]
    dd 0x4a6050b8    ; 02cd8: v_add_nc_u32_e32 v48, 56, v40
    dd 0xd6fa0028, 0x02025231    ; 02cdc: v_mad_nc_u64_u32 v[40:41], s49, v41, 0
    dd 0xd6520024, 0x0401031c    ; 02ce4: v_lshl_add_u64 v[36:37], v[28:29], 1, v[0:1]
    dd 0xd6520026, 0x0401031e    ; 02cec: v_lshl_add_u64 v[38:39], v[30:31], 1, v[0:1]
    dd 0xdbfc3300, 0x1a000020    ; 02cf4: ds_load_b128 v[26:29], v32 offset:13056
    dd 0xdbfc3b80, 0x1e000020    ; 02cfc: ds_load_b128 v[30:33], v32 offset:15232
    dd 0xd6fa002a, 0x02025431    ; 02d04: v_mad_nc_u64_u32 v[42:43], s49, v42, 0
    dd 0xd6fa002c, 0x02025831    ; 02d0c: v_mad_nc_u64_u32 v[44:45], s49, v44, 0
    dd 0xd6fa002e, 0x02025c31    ; 02d14: v_mad_nc_u64_u32 v[46:47], s49, v46, 0
    dd 0xd6fa0030, 0x02026031    ; 02d1c: v_mad_nc_u64_u32 v[48:49], s49, v48, 0
    dd 0xbfc60005    ; 02d24: s_wait_dscnt 0x5
    dd 0xee07407c, 0x01000000, 0x00000022    ; 02d28: global_store_b128 v[34:35], v[2:5], off
    dd 0xbfc60004    ; 02d34: s_wait_dscnt 0x4
    dd 0xee07407c, 0x03000000, 0x00000024    ; 02d38: global_store_b128 v[36:37], v[6:9], off
    dd 0xbfc60003    ; 02d44: s_wait_dscnt 0x3
    dd 0xee07407c, 0x05000000, 0x00000026    ; 02d48: global_store_b128 v[38:39], v[10:13], off
    dd 0xbfc50002    ; 02d54: s_wait_xcnt 0x2
    dd 0xd6520002, 0x04010328    ; 02d58: v_lshl_add_u64 v[2:3], v[40:41], 1, v[0:1]
    dd 0xd6520004, 0x0401032a    ; 02d60: v_lshl_add_u64 v[4:5], v[42:43], 1, v[0:1]
    dd 0xbfc50001    ; 02d68: s_wait_xcnt 0x1
    dd 0xd6520006, 0x0401032c    ; 02d6c: v_lshl_add_u64 v[6:7], v[44:45], 1, v[0:1]
    dd 0xd6520008, 0x0401032e    ; 02d74: v_lshl_add_u64 v[8:9], v[46:47], 1, v[0:1]
    dd 0xd6520000, 0x04010330    ; 02d7c: v_lshl_add_u64 v[0:1], v[48:49], 1, v[0:1]
    dd 0xbfc60002    ; 02d84: s_wait_dscnt 0x2
    dd 0xbf850002    ; 02d88: s_clause 0x2
    dd 0xee07407c, 0x07000000, 0x00000002    ; 02d8c: global_store_b128 v[2:3], v[14:17], off
    dd 0xee07407c, 0x09000000, 0x00000004    ; 02d98: global_store_b128 v[4:5], v[18:21], off
    dd 0xee07407c, 0x0b000000, 0x00000006    ; 02da4: global_store_b128 v[6:7], v[22:25], off
    dd 0xbfc60001    ; 02db0: s_wait_dscnt 0x1
    dd 0xee07407c, 0x0d000000, 0x00000008    ; 02db4: global_store_b128 v[8:9], v[26:29], off
    dd 0xbfc60000    ; 02dc0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x0f000000, 0x00000000    ; 02dc4: global_store_b128 v[0:1], v[30:33], off
    dd 0xbfb60003    ; 02dd0: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 02dd4: s_endpgm
    dd 0xbf078140    ; 02dd8: s_cmp_lg_u32 s64, 1
    dd 0xbfa209c5    ; 02ddc: s_cbranch_scc1 2501
    dd 0xbf10800c    ; 02de0: s_cmp_eq_u64 s[12:13], 0
    dd 0xbe820180    ; 02de4: s_mov_b64 s[2:3], 0
    dd 0xbfa20004    ; 02de8: s_cbranch_scc1 4
    dd 0xaa82423c    ; 02dec: s_mul_u64 s[2:3], s[60:61], s[66:67]
    dd 0xbf870499    ; 02df0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x84828202    ; 02df4: s_lshl_b64 s[2:3], s[2:3], 2
    dd 0xa982020c    ; 02df8: s_add_nc_u64 s[2:3], s[12:13], s[2:3]
    dd 0x7e000000    ; 02dfc: v_nop
    dd 0x7e000000    ; 02e00: v_nop
    dd 0xcf452083, 0x00010022, 0x02548301    ; 02e04: v_dual_lshlrev_b32 v1, 3, v1 :: v_dual_bitop2_b32 v2, s34, v131 bitop3:0x54
    dd 0xbf108002    ; 02e10: s_cmp_eq_u64 s[2:3], 0
    dd 0xbe810080    ; 02e14: s_mov_b32 s1, 0
    dd 0xd6560004, 0x061d0e24    ; 02e18: v_lshl_or_b32 v4, s36, 7, v135
    dd 0xbf8704b2    ; 02e20: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c98042e    ; 02e24: v_cmp_gt_u32_e32 vcc_lo, s46, v2
    dd 0x980c80c1    ; 02e28: s_cselect_b32 s12, -1, 0
    dd 0x84808200    ; 02e2c: s_lshl_b64 s[0:1], s[0:1], 2
    dd 0xa9800002    ; 02e30: s_add_nc_u64 s[0:1], s[2:3], s[0:1]
    dd 0x8c036a14    ; 02e34: s_or_b32 s3, s20, vcc_lo
    dd 0xbf870009    ; 02e38: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe822003    ; 02e3c: s_and_saveexec_b32 s2, s3
    dd 0xbfa501f1    ; 02e40: s_cbranch_execz 497
    dd 0xd6fa0002, 0x02020431    ; 02e44: v_mad_nc_u64_u32 v[2:3], s49, v2, 0
    dd 0x8b6a0c7e    ; 02e4c: s_and_b32 vcc_lo, exec_lo, s12
    dd 0xbf870001    ; 02e50: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x00010502    ; 02e54: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0xbfa40015    ; 02e5c: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 02e60: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 02e68: s_delay_alu instid0(VALU_DEP_1)
    dd 0x501c0d02    ; 02e6c: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 02e70: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000100e    ; 02e74: global_load_b128 v[6:9], v[14:15], off offset:16
    dd 0xee05c07c, 0x0000000a, 0x0000000e    ; 02e80: global_load_b128 v[10:13], v[14:15], off
    dd 0xbfc00001    ; 02e8c: s_wait_loadcnt 0x1
    dd 0xcc29407e, 0x1a020d7e    ; 02e90: v_pk_add_f32 v[126:127], v[126:127], v[6:7]
    dd 0xcc294080, 0x1a021180    ; 02e98: v_pk_add_f32 v[128:129], v[128:129], v[8:9]
    dd 0xbfc00000    ; 02ea0: s_wait_loadcnt 0x0
    dd 0xcc29407c, 0x1a02197c    ; 02ea4: v_pk_add_f32 v[124:125], v[124:125], v[12:13]
    dd 0xcc29407a, 0x1a02157a    ; 02eac: v_pk_add_f32 v[122:123], v[122:123], v[10:11]
    dd 0xbf870111    ; 02eb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100005, 0x0205217a    ; 02eb8: v_bfe_u32 v5, v122, 16, 1
    dd 0xd6100006, 0x0205217b    ; 02ec0: v_bfe_u32 v6, v123, 16, 1
    dd 0xbf870004    ; 02ec8: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100007, 0x0205217c    ; 02ecc: v_bfe_u32 v7, v124, 16, 1
    dd 0xd6100008, 0x0205217d    ; 02ed4: v_bfe_u32 v8, v125, 16, 1
    dd 0xd6100009, 0x0205217e    ; 02edc: v_bfe_u32 v9, v126, 16, 1
    dd 0xd6550005, 0x03fe0b7a, 0x00007fff    ; 02ee4: v_add3_u32 v5, v122, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d7b, 0x00007fff    ; 02ef0: v_add3_u32 v6, v123, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f7c, 0x00007fff    ; 02efc: v_add3_u32 v7, v124, v7, 0x7fff
    dd 0xd6550008, 0x03fe117d, 0x00007fff    ; 02f08: v_add3_u32 v8, v125, v8, 0x7fff
    dd 0xd610000d, 0x02052181    ; 02f14: v_bfe_u32 v13, v129, 16, 1
    dd 0xbe8300ff, 0xffff0000    ; 02f1c: s_mov_b32 s3, 0xffff0000
    dd 0xbf870099    ; 02f24: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552090, 0x00050003, 0x0a400605    ; 02f28: v_dual_lshrrev_b32 v5, 16, v5 :: v_dual_bitop2_b32 v10, s3, v6 bitop3:0x40
    dd 0x7c9a0aff, 0x00008000    ; 02f34: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0xcf549090, 0x00070080, 0x0b6a0507    ; 02f3c: v_dual_lshrrev_b32 v7, 16, v7 :: v_dual_cndmask_b32 v11, 0, v5, vcc_lo
    dd 0x7c820cff, 0x8000ffff    ; 02f48: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0xd6550005, 0x03fe137e, 0x00007fff    ; 02f50: v_add3_u32 v5, v126, v9, 0x7fff
    dd 0xd6100009, 0x0205217f    ; 02f5c: v_bfe_u32 v9, v127, 16, 1
    dd 0xbe8300ff, 0xffff0000    ; 02f64: s_mov_b32 s3, 0xffff0000
    dd 0xbf870009    ; 02f6c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a0a0003, 0x0c400806    ; 02f70: v_dual_cndmask_b32 v6, 0, v10, vcc_lo :: v_dual_bitop2_b32 v12, s3, v8 bitop3:0x40
    dd 0x7c9a0eff, 0x00008000    ; 02f7c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v7
    dd 0xd610000a, 0x02052180    ; 02f84: v_bfe_u32 v10, v128, 16, 1
    dd 0x320a0a90    ; 02f8c: v_lshrrev_b32_e32 v5, 16, v5
    dd 0xd6550009, 0x03fe137f, 0x00007fff    ; 02f90: v_add3_u32 v9, v127, v9, 0x7fff
    dd 0x020e0e80    ; 02f9c: v_cndmask_b32_e32 v7, 0, v7, vcc_lo
    dd 0x7c8210ff, 0x8000ffff    ; 02fa0: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v8
    dd 0xd655000a, 0x03fe1580, 0x00007fff    ; 02fa8: v_add3_u32 v10, v128, v10, 0x7fff
    dd 0xcf252080, 0x6a0c010b, 0x06540608    ; 02fb4: v_dual_cndmask_b32 v8, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v11, v6 bitop3:0x54
    dd 0x7c9a0aff, 0x00008000    ; 02fc0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0xd655000c, 0x03fe1b81, 0x00007fff    ; 02fc8: v_add3_u32 v12, v129, v13, 0x7fff
    dd 0xbe8300ff, 0xffff0000    ; 02fd4: s_mov_b32 s3, 0xffff0000
    dd 0xbf870009    ; 02fdc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x000a0003, 0x0d40090a    ; 02fe0: v_dual_lshrrev_b32 v10, 16, v10 :: v_dual_bitop2_b32 v13, s3, v9 bitop3:0x40
    dd 0xcf252080, 0x6a050107, 0x0754080e    ; 02fec: v_dual_cndmask_b32 v14, 0, v5, vcc_lo :: v_dual_bitop2_b32 v7, v7, v8 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 02ff8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0xbe8300ff, 0xffff0000    ; 03000: s_mov_b32 s3, 0xffff0000
    dd 0xbf870483    ; 03008: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a0d0003, 0x05400c09    ; 0300c: v_dual_cndmask_b32 v9, 0, v13, vcc_lo :: v_dual_bitop2_b32 v5, s3, v12 bitop3:0x40
    dd 0x7c9a14ff, 0x00008000    ; 03018: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xbf870222    ; 03020: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf252080, 0x6a0a010e, 0x0854090a    ; 03024: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v8, v14, v9 bitop3:0x54
    dd 0x7c8218ff, 0x8000ffff    ; 03030: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v12
    dd 0x02180a80    ; 03038: v_cndmask_b32_e32 v12, 0, v5, vcc_lo
    dd 0xd60b0005, 0x0411ff83, 0x00000110    ; 0303c: v_mad_u32_u24 v5, v131, 0x110, v4
    dd 0x8b6a0c7e    ; 03048: s_and_b32 vcc_lo, exec_lo, s12
    dd 0xbf870002    ; 0304c: s_delay_alu instid0(VALU_DEP_2)
    dd 0x3812190a    ; 03050: v_or_b32_e32 v9, v10, v12
    dd 0xdb7c0000, 0x00000605    ; 03054: ds_store_b128 v5, v[6:9]
    dd 0xbfa40015    ; 0305c: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 03060: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 03068: s_delay_alu instid0(VALU_DEP_1)
    dd 0x501c0d02    ; 0306c: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 03070: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000500e    ; 03074: global_load_b128 v[6:9], v[14:15], off offset:80
    dd 0xee05c07c, 0x0000000a, 0x0000400e    ; 03080: global_load_b128 v[10:13], v[14:15], off offset:64
    dd 0xbfc00001    ; 0308c: s_wait_loadcnt 0x1
    dd 0xcc294076, 0x1a020d76    ; 03090: v_pk_add_f32 v[118:119], v[118:119], v[6:7]
    dd 0xcc294078, 0x1a021178    ; 03098: v_pk_add_f32 v[120:121], v[120:121], v[8:9]
    dd 0xbfc00000    ; 030a0: s_wait_loadcnt 0x0
    dd 0xcc294074, 0x1a021974    ; 030a4: v_pk_add_f32 v[116:117], v[116:117], v[12:13]
    dd 0xcc294072, 0x1a021572    ; 030ac: v_pk_add_f32 v[114:115], v[114:115], v[10:11]
    dd 0xbf870111    ; 030b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100006, 0x02052172    ; 030b8: v_bfe_u32 v6, v114, 16, 1
    dd 0xd6100007, 0x02052173    ; 030c0: v_bfe_u32 v7, v115, 16, 1
    dd 0xbf870004    ; 030c8: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100008, 0x02052174    ; 030cc: v_bfe_u32 v8, v116, 16, 1
    dd 0xd6100009, 0x02052175    ; 030d4: v_bfe_u32 v9, v117, 16, 1
    dd 0xd610000a, 0x02052176    ; 030dc: v_bfe_u32 v10, v118, 16, 1
    dd 0xd6550006, 0x03fe0d72, 0x00007fff    ; 030e4: v_add3_u32 v6, v114, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f73, 0x00007fff    ; 030f0: v_add3_u32 v7, v115, v7, 0x7fff
    dd 0xd6550008, 0x03fe1174, 0x00007fff    ; 030fc: v_add3_u32 v8, v116, v8, 0x7fff
    dd 0xd6550009, 0x03fe1375, 0x00007fff    ; 03108: v_add3_u32 v9, v117, v9, 0x7fff
    dd 0xd655000a, 0x03fe1576, 0x00007fff    ; 03114: v_add3_u32 v10, v118, v10, 0x7fff
    dd 0xbe8300ff, 0xffff0000    ; 03120: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704b9    ; 03128: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00060003, 0x0b400706    ; 0312c: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v11, s3, v7 bitop3:0x40
    dd 0xd610000c, 0x02052178    ; 03138: v_bfe_u32 v12, v120, 16, 1
    dd 0xbe8300ff, 0xffff0000    ; 03140: s_mov_b32 s3, 0xffff0000
    dd 0xcf552090, 0x000a0003, 0x0d40090a    ; 03148: v_dual_lshrrev_b32 v10, 16, v10 :: v_dual_bitop2_b32 v13, s3, v9 bitop3:0x40
    dd 0xbf870003    ; 03154: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7c9a0cff, 0x00008000    ; 03158: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x32101090    ; 03160: v_lshrrev_b32_e32 v8, 16, v8
    dd 0xd610000e, 0x02052179    ; 03164: v_bfe_u32 v14, v121, 16, 1
    dd 0xd655000c, 0x03fe1978, 0x00007fff    ; 0316c: v_add3_u32 v12, v120, v12, 0x7fff
    dd 0x020c0c80    ; 03178: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 0317c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x020e1680    ; 03184: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 03188: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xd610000b, 0x02052177    ; 03190: v_bfe_u32 v11, v119, 16, 1
    dd 0x02101080    ; 03198: v_cndmask_b32_e32 v8, 0, v8, vcc_lo
    dd 0x7c8212ff, 0x8000ffff    ; 0319c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0xbf8704d3    ; 031a4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xd655000b, 0x03fe1777, 0x00007fff    ; 031a8: v_add3_u32 v11, v119, v11, 0x7fff
    dd 0xcf252080, 0x6a0d0106, 0x06540709    ; 031b4: v_dual_cndmask_b32 v9, 0, v13, vcc_lo :: v_dual_bitop2_b32 v6, v6, v7 bitop3:0x54
    dd 0x7c9a14ff, 0x00008000    ; 031c0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xd655000d, 0x03fe1d79, 0x00007fff    ; 031c8: v_add3_u32 v13, v121, v14, 0x7fff
    dd 0xbe8300ff, 0xffff0000    ; 031d4: s_mov_b32 s3, 0xffff0000
    dd 0xcf552090, 0x000c0003, 0x0e400b0c    ; 031dc: v_dual_lshrrev_b32 v12, 16, v12 :: v_dual_bitop2_b32 v14, s3, v11 bitop3:0x40
    dd 0xcf252080, 0x6a0a0108, 0x0754090a    ; 031e8: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v7, v8, v9 bitop3:0x54
    dd 0x7c8216ff, 0x8000ffff    ; 031f4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v11
    dd 0xbe8300ff, 0xffff0000    ; 031fc: s_mov_b32 s3, 0xffff0000
    dd 0xbf870483    ; 03204: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a0e0003, 0x0f400d0b    ; 03208: v_dual_cndmask_b32 v11, 0, v14, vcc_lo :: v_dual_bitop2_b32 v15, s3, v13 bitop3:0x40
    dd 0x7c9a18ff, 0x00008000    ; 03214: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v12
    dd 0xbf870222    ; 0321c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf252080, 0x6a0c010a, 0x08540b0c    ; 03220: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v8, v10, v11 bitop3:0x54
    dd 0x7c821aff, 0x8000ffff    ; 0322c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v13
    dd 0x021a1e80    ; 03234: v_cndmask_b32_e32 v13, 0, v15, vcc_lo
    dd 0x8b6a0c7e    ; 03238: s_and_b32 vcc_lo, exec_lo, s12
    dd 0xbf870001    ; 0323c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x38121b0c    ; 03240: v_or_b32_e32 v9, v12, v13
    dd 0xdb7c0020, 0x00000605    ; 03244: ds_store_b128 v5, v[6:9] offset:32
    dd 0xbfa40015    ; 0324c: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 03250: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 03258: s_delay_alu instid0(VALU_DEP_1)
    dd 0x501c0d02    ; 0325c: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 03260: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000900e    ; 03264: global_load_b128 v[6:9], v[14:15], off offset:144
    dd 0xee05c07c, 0x0000000a, 0x0000800e    ; 03270: global_load_b128 v[10:13], v[14:15], off offset:128
    dd 0xbfc00001    ; 0327c: s_wait_loadcnt 0x1
    dd 0xcc29406e, 0x1a020d6e    ; 03280: v_pk_add_f32 v[110:111], v[110:111], v[6:7]
    dd 0xcc294070, 0x1a021170    ; 03288: v_pk_add_f32 v[112:113], v[112:113], v[8:9]
    dd 0xbfc00000    ; 03290: s_wait_loadcnt 0x0
    dd 0xcc29406c, 0x1a02196c    ; 03294: v_pk_add_f32 v[108:109], v[108:109], v[12:13]
    dd 0xcc29406a, 0x1a02156a    ; 0329c: v_pk_add_f32 v[106:107], v[106:107], v[10:11]
    dd 0xbf870111    ; 032a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100006, 0x0205216a    ; 032a8: v_bfe_u32 v6, v106, 16, 1
    dd 0xd6100007, 0x0205216b    ; 032b0: v_bfe_u32 v7, v107, 16, 1
    dd 0xbf870004    ; 032b8: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100008, 0x0205216c    ; 032bc: v_bfe_u32 v8, v108, 16, 1
    dd 0xd6100009, 0x0205216d    ; 032c4: v_bfe_u32 v9, v109, 16, 1
    dd 0xd610000a, 0x0205216e    ; 032cc: v_bfe_u32 v10, v110, 16, 1
    dd 0xd6550006, 0x03fe0d6a, 0x00007fff    ; 032d4: v_add3_u32 v6, v106, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f6b, 0x00007fff    ; 032e0: v_add3_u32 v7, v107, v7, 0x7fff
    dd 0xd6550008, 0x03fe116c, 0x00007fff    ; 032ec: v_add3_u32 v8, v108, v8, 0x7fff
    dd 0xd6550009, 0x03fe136d, 0x00007fff    ; 032f8: v_add3_u32 v9, v109, v9, 0x7fff
    dd 0xd655000a, 0x03fe156e, 0x00007fff    ; 03304: v_add3_u32 v10, v110, v10, 0x7fff
    dd 0xbe8300ff, 0xffff0000    ; 03310: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704b9    ; 03318: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00060003, 0x0b400706    ; 0331c: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v11, s3, v7 bitop3:0x40
    dd 0xd610000c, 0x02052170    ; 03328: v_bfe_u32 v12, v112, 16, 1
    dd 0xbe8300ff, 0xffff0000    ; 03330: s_mov_b32 s3, 0xffff0000
    dd 0xcf552090, 0x000a0003, 0x0d40090a    ; 03338: v_dual_lshrrev_b32 v10, 16, v10 :: v_dual_bitop2_b32 v13, s3, v9 bitop3:0x40
    dd 0xbf870003    ; 03344: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7c9a0cff, 0x00008000    ; 03348: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x32101090    ; 03350: v_lshrrev_b32_e32 v8, 16, v8
    dd 0xd610000e, 0x02052171    ; 03354: v_bfe_u32 v14, v113, 16, 1
    dd 0xd655000c, 0x03fe1970, 0x00007fff    ; 0335c: v_add3_u32 v12, v112, v12, 0x7fff
    dd 0x020c0c80    ; 03368: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820eff, 0x8000ffff    ; 0336c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0x020e1680    ; 03374: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 03378: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xd610000b, 0x0205216f    ; 03380: v_bfe_u32 v11, v111, 16, 1
    dd 0x02101080    ; 03388: v_cndmask_b32_e32 v8, 0, v8, vcc_lo
    dd 0x7c8212ff, 0x8000ffff    ; 0338c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0xbf8704d3    ; 03394: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xd655000b, 0x03fe176f, 0x00007fff    ; 03398: v_add3_u32 v11, v111, v11, 0x7fff
    dd 0xcf252080, 0x6a0d0106, 0x06540709    ; 033a4: v_dual_cndmask_b32 v9, 0, v13, vcc_lo :: v_dual_bitop2_b32 v6, v6, v7 bitop3:0x54
    dd 0x7c9a14ff, 0x00008000    ; 033b0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xd655000d, 0x03fe1d71, 0x00007fff    ; 033b8: v_add3_u32 v13, v113, v14, 0x7fff
    dd 0xbe8300ff, 0xffff0000    ; 033c4: s_mov_b32 s3, 0xffff0000
    dd 0xcf552090, 0x000c0003, 0x0e400b0c    ; 033cc: v_dual_lshrrev_b32 v12, 16, v12 :: v_dual_bitop2_b32 v14, s3, v11 bitop3:0x40
    dd 0xcf252080, 0x6a0a0108, 0x0754090a    ; 033d8: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v7, v8, v9 bitop3:0x54
    dd 0x7c8216ff, 0x8000ffff    ; 033e4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v11
    dd 0xbe8300ff, 0xffff0000    ; 033ec: s_mov_b32 s3, 0xffff0000
    dd 0xbf870483    ; 033f4: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a0e0003, 0x0f400d0b    ; 033f8: v_dual_cndmask_b32 v11, 0, v14, vcc_lo :: v_dual_bitop2_b32 v15, s3, v13 bitop3:0x40
    dd 0x7c9a18ff, 0x00008000    ; 03404: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v12
    dd 0xbf870222    ; 0340c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf252080, 0x6a0c010a, 0x08540b0c    ; 03410: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v8, v10, v11 bitop3:0x54
    dd 0x7c821aff, 0x8000ffff    ; 0341c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v13
    dd 0x021a1e80    ; 03424: v_cndmask_b32_e32 v13, 0, v15, vcc_lo
    dd 0x8b6a0c7e    ; 03428: s_and_b32 vcc_lo, exec_lo, s12
    dd 0xbf870001    ; 0342c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x38121b0c    ; 03430: v_or_b32_e32 v9, v12, v13
    dd 0xdb7c0040, 0x00000605    ; 03434: ds_store_b128 v5, v[6:9] offset:64
    dd 0xbfa40015    ; 0343c: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 03440: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 03448: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040d02    ; 0344c: v_add_nc_u64_e32 v[2:3], v[2:3], v[6:7]
    dd 0xbf850001    ; 03450: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000d002    ; 03454: global_load_b128 v[6:9], v[2:3], off offset:208
    dd 0xee05c07c, 0x0000000a, 0x0000c002    ; 03460: global_load_b128 v[10:13], v[2:3], off offset:192
    dd 0xbfc00001    ; 0346c: s_wait_loadcnt 0x1
    dd 0xcc294066, 0x1a020d66    ; 03470: v_pk_add_f32 v[102:103], v[102:103], v[6:7]
    dd 0xcc294068, 0x1a021168    ; 03478: v_pk_add_f32 v[104:105], v[104:105], v[8:9]
    dd 0xbfc00000    ; 03480: s_wait_loadcnt 0x0
    dd 0xcc294064, 0x1a021964    ; 03484: v_pk_add_f32 v[100:101], v[100:101], v[12:13]
    dd 0xcc294062, 0x1a021562    ; 0348c: v_pk_add_f32 v[98:99], v[98:99], v[10:11]
    dd 0xbf870111    ; 03494: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100002, 0x02052162    ; 03498: v_bfe_u32 v2, v98, 16, 1
    dd 0xd6100003, 0x02052163    ; 034a0: v_bfe_u32 v3, v99, 16, 1
    dd 0xbf870004    ; 034a8: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100006, 0x02052164    ; 034ac: v_bfe_u32 v6, v100, 16, 1
    dd 0xd6100007, 0x02052165    ; 034b4: v_bfe_u32 v7, v101, 16, 1
    dd 0xd6100008, 0x02052166    ; 034bc: v_bfe_u32 v8, v102, 16, 1
    dd 0xd6550002, 0x03fe0562, 0x00007fff    ; 034c4: v_add3_u32 v2, v98, v2, 0x7fff
    dd 0xd6550003, 0x03fe0763, 0x00007fff    ; 034d0: v_add3_u32 v3, v99, v3, 0x7fff
    dd 0xd6550006, 0x03fe0d64, 0x00007fff    ; 034dc: v_add3_u32 v6, v100, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f65, 0x00007fff    ; 034e8: v_add3_u32 v7, v101, v7, 0x7fff
    dd 0xd6550008, 0x03fe1166, 0x00007fff    ; 034f4: v_add3_u32 v8, v102, v8, 0x7fff
    dd 0xbe8300ff, 0xffff0000    ; 03500: s_mov_b32 s3, 0xffff0000
    dd 0xbf870249    ; 03508: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf552090, 0x00020003, 0x09400302    ; 0350c: v_dual_lshrrev_b32 v2, 16, v2 :: v_dual_bitop2_b32 v9, s3, v3 bitop3:0x40
    dd 0xd610000a, 0x02052168    ; 03518: v_bfe_u32 v10, v104, 16, 1
    dd 0xd610000c, 0x02052169    ; 03520: v_bfe_u32 v12, v105, 16, 1
    dd 0x36160eff, 0xffff0000    ; 03528: v_and_b32_e32 v11, 0xffff0000, v7
    dd 0x7c9a04ff, 0x00008000    ; 03530: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32101090    ; 03538: v_lshrrev_b32_e32 v8, 16, v8
    dd 0xd655000a, 0x03fe1568, 0x00007fff    ; 0353c: v_add3_u32 v10, v104, v10, 0x7fff
    dd 0x02040480    ; 03548: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 0354c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xca6a1280, 0x03060c90    ; 03554: v_dual_cndmask_b32 v3, 0, v9 :: v_dual_lshrrev_b32 v6, 16, v6
    dd 0xbf870141    ; 0355c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0x7c9a0cff, 0x00008000    ; 03560: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x02120c80    ; 03568: v_cndmask_b32_e32 v9, 0, v6, vcc_lo
    dd 0xd6100006, 0x02052167    ; 0356c: v_bfe_u32 v6, v103, 16, 1
    dd 0x7c820eff, 0x8000ffff    ; 03574: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xd6550006, 0x03fe0d67, 0x00007fff    ; 0357c: v_add3_u32 v6, v103, v6, 0x7fff
    dd 0x020e1680    ; 03588: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 0358c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xd655000b, 0x03fe1969, 0x00007fff    ; 03594: v_add3_u32 v11, v105, v12, 0x7fff
    dd 0x32141490    ; 035a0: v_lshrrev_b32_e32 v10, 16, v10
    dd 0x36180cff, 0xffff0000    ; 035a4: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0xcf252080, 0x6a080109, 0x07540708    ; 035ac: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v7, v9, v7 bitop3:0x54
    dd 0x7c820cff, 0x8000ffff    ; 035b8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0x361a16ff, 0xffff0000    ; 035c0: v_and_b32_e32 v13, 0xffff0000, v11
    dd 0xbf870124    ; 035c8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x6a0c0102, 0x0654030c    ; 035cc: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v2, v3 bitop3:0x54
    dd 0x7c9a14ff, 0x00008000    ; 035d8: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xcf252080, 0x6a0a0108, 0x08540c0a    ; 035e0: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v8, v8, v12 bitop3:0x54
    dd 0x7c8216ff, 0x8000ffff    ; 035ec: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v11
    dd 0x02161a80    ; 035f4: v_cndmask_b32_e32 v11, 0, v13, vcc_lo
    dd 0xbf870001    ; 035f8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x3812170a    ; 035fc: v_or_b32_e32 v9, v10, v11
    dd 0xdb7c0060, 0x00000605    ; 03600: ds_store_b128 v5, v[6:9] offset:96
    dd 0x8c7e027e    ; 03608: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6580002, 0x02404583    ; 0360c: v_or3_b32 v2, v131, s34, 16
    dd 0xbf8704a1    ; 03614: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c98042e    ; 03618: v_cmp_gt_u32_e32 vcc_lo, s46, v2
    dd 0x8c036a14    ; 0361c: s_or_b32 s3, s20, vcc_lo
    dd 0xbe822003    ; 03620: s_and_saveexec_b32 s2, s3
    dd 0xbfa501ef    ; 03624: s_cbranch_execz 495
    dd 0xd6fa0002, 0x02020431    ; 03628: v_mad_nc_u64_u32 v[2:3], s49, v2, 0
    dd 0x8b6a0c7e    ; 03630: s_and_b32 vcc_lo, exec_lo, s12
    dd 0xbf870001    ; 03634: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x00010502    ; 03638: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0xbfa40015    ; 03640: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 03644: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 0364c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x501c0d02    ; 03650: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 03654: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000100e    ; 03658: global_load_b128 v[6:9], v[14:15], off offset:16
    dd 0xee05c07c, 0x0000000a, 0x0000000e    ; 03664: global_load_b128 v[10:13], v[14:15], off
    dd 0xbfc00001    ; 03670: s_wait_loadcnt 0x1
    dd 0xcc29405e, 0x1a020d5e    ; 03674: v_pk_add_f32 v[94:95], v[94:95], v[6:7]
    dd 0xcc294060, 0x1a021160    ; 0367c: v_pk_add_f32 v[96:97], v[96:97], v[8:9]
    dd 0xbfc00000    ; 03684: s_wait_loadcnt 0x0
    dd 0xcc29405c, 0x1a02195c    ; 03688: v_pk_add_f32 v[92:93], v[92:93], v[12:13]
    dd 0xcc29405a, 0x1a02155a    ; 03690: v_pk_add_f32 v[90:91], v[90:91], v[10:11]
    dd 0xbf870111    ; 03698: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100005, 0x0205215a    ; 0369c: v_bfe_u32 v5, v90, 16, 1
    dd 0xd6100006, 0x0205215b    ; 036a4: v_bfe_u32 v6, v91, 16, 1
    dd 0xbf870004    ; 036ac: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100007, 0x0205215c    ; 036b0: v_bfe_u32 v7, v92, 16, 1
    dd 0xd6100008, 0x0205215d    ; 036b8: v_bfe_u32 v8, v93, 16, 1
    dd 0xd6100009, 0x0205215e    ; 036c0: v_bfe_u32 v9, v94, 16, 1
    dd 0xd6550005, 0x03fe0b5a, 0x00007fff    ; 036c8: v_add3_u32 v5, v90, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d5b, 0x00007fff    ; 036d4: v_add3_u32 v6, v91, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f5c, 0x00007fff    ; 036e0: v_add3_u32 v7, v92, v7, 0x7fff
    dd 0xd6550008, 0x03fe115d, 0x00007fff    ; 036ec: v_add3_u32 v8, v93, v8, 0x7fff
    dd 0xd6550009, 0x03fe135e, 0x00007fff    ; 036f8: v_add3_u32 v9, v94, v9, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 03704: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704b9    ; 0370c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00050000, 0x0a400605    ; 03710: v_dual_lshrrev_b32 v5, 16, v5 :: v_dual_bitop2_b32 v10, s0, v6 bitop3:0x40
    dd 0xd610000b, 0x02052160    ; 0371c: v_bfe_u32 v11, v96, 16, 1
    dd 0xbe8000ff, 0xffff0000    ; 03724: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00090000, 0x0c400809    ; 0372c: v_dual_lshrrev_b32 v9, 16, v9 :: v_dual_bitop2_b32 v12, s0, v8 bitop3:0x40
    dd 0xbf870003    ; 03738: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7c9a0aff, 0x00008000    ; 0373c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0x320e0e90    ; 03744: v_lshrrev_b32_e32 v7, 16, v7
    dd 0xd610000d, 0x02052161    ; 03748: v_bfe_u32 v13, v97, 16, 1
    dd 0xd655000b, 0x03fe1760, 0x00007fff    ; 03750: v_add3_u32 v11, v96, v11, 0x7fff
    dd 0xd60b0004, 0x0411ff83, 0x00000110    ; 0375c: v_mad_u32_u24 v4, v131, 0x110, v4
    dd 0x020a0a80    ; 03768: v_cndmask_b32_e32 v5, 0, v5, vcc_lo
    dd 0x7c820cff, 0x8000ffff    ; 0376c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0x020c1480    ; 03774: v_cndmask_b32_e32 v6, 0, v10, vcc_lo
    dd 0x7c9a0eff, 0x00008000    ; 03778: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v7
    dd 0xd610000a, 0x0205215f    ; 03780: v_bfe_u32 v10, v95, 16, 1
    dd 0x020e0e80    ; 03788: v_cndmask_b32_e32 v7, 0, v7, vcc_lo
    dd 0x7c8210ff, 0x8000ffff    ; 0378c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v8
    dd 0xbf8704d3    ; 03794: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xd655000a, 0x03fe155f, 0x00007fff    ; 03798: v_add3_u32 v10, v95, v10, 0x7fff
    dd 0xcf252080, 0x6a0c0105, 0x06540608    ; 037a4: v_dual_cndmask_b32 v8, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v5, v6 bitop3:0x54
    dd 0x7c9a12ff, 0x00008000    ; 037b0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v9
    dd 0xd655000c, 0x03fe1b61, 0x00007fff    ; 037b8: v_add3_u32 v12, v97, v13, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 037c4: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x000b0000, 0x0d400a0b    ; 037cc: v_dual_lshrrev_b32 v11, 16, v11 :: v_dual_bitop2_b32 v13, s0, v10 bitop3:0x40
    dd 0xcf252080, 0x6a090107, 0x07540809    ; 037d8: v_dual_cndmask_b32 v9, 0, v9, vcc_lo :: v_dual_bitop2_b32 v7, v7, v8 bitop3:0x54
    dd 0x7c8214ff, 0x8000ffff    ; 037e4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v10
    dd 0xbe8000ff, 0xffff0000    ; 037ec: s_mov_b32 s0, 0xffff0000
    dd 0xbf870483    ; 037f4: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a0d0000, 0x0e400c0a    ; 037f8: v_dual_cndmask_b32 v10, 0, v13, vcc_lo :: v_dual_bitop2_b32 v14, s0, v12 bitop3:0x40
    dd 0x7c9a16ff, 0x00008000    ; 03804: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v11
    dd 0xbf870222    ; 0380c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf252080, 0x6a0b0109, 0x08540a0b    ; 03810: v_dual_cndmask_b32 v11, 0, v11, vcc_lo :: v_dual_bitop2_b32 v8, v9, v10 bitop3:0x54
    dd 0x7c8218ff, 0x8000ffff    ; 0381c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v12
    dd 0x02181c80    ; 03824: v_cndmask_b32_e32 v12, 0, v14, vcc_lo
    dd 0x8b6a0c7e    ; 03828: s_and_b32 vcc_lo, exec_lo, s12
    dd 0xbf870001    ; 0382c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x3812190b    ; 03830: v_or_b32_e32 v9, v11, v12
    dd 0xdb7c1100, 0x00000604    ; 03834: ds_store_b128 v4, v[6:9] offset:4352
    dd 0xbfa40015    ; 0383c: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 03840: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 03848: s_delay_alu instid0(VALU_DEP_1)
    dd 0x501c0d02    ; 0384c: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 03850: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000500e    ; 03854: global_load_b128 v[6:9], v[14:15], off offset:80
    dd 0xee05c07c, 0x0000000a, 0x0000400e    ; 03860: global_load_b128 v[10:13], v[14:15], off offset:64
    dd 0xbfc00001    ; 0386c: s_wait_loadcnt 0x1
    dd 0xcc294056, 0x1a020d56    ; 03870: v_pk_add_f32 v[86:87], v[86:87], v[6:7]
    dd 0xcc294058, 0x1a021158    ; 03878: v_pk_add_f32 v[88:89], v[88:89], v[8:9]
    dd 0xbfc00000    ; 03880: s_wait_loadcnt 0x0
    dd 0xcc294054, 0x1a021954    ; 03884: v_pk_add_f32 v[84:85], v[84:85], v[12:13]
    dd 0xcc294052, 0x1a021552    ; 0388c: v_pk_add_f32 v[82:83], v[82:83], v[10:11]
    dd 0xbf870111    ; 03894: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100005, 0x02052152    ; 03898: v_bfe_u32 v5, v82, 16, 1
    dd 0xd6100006, 0x02052153    ; 038a0: v_bfe_u32 v6, v83, 16, 1
    dd 0xbf870004    ; 038a8: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100007, 0x02052154    ; 038ac: v_bfe_u32 v7, v84, 16, 1
    dd 0xd6100008, 0x02052155    ; 038b4: v_bfe_u32 v8, v85, 16, 1
    dd 0xd6100009, 0x02052156    ; 038bc: v_bfe_u32 v9, v86, 16, 1
    dd 0xd6550005, 0x03fe0b52, 0x00007fff    ; 038c4: v_add3_u32 v5, v82, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d53, 0x00007fff    ; 038d0: v_add3_u32 v6, v83, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f54, 0x00007fff    ; 038dc: v_add3_u32 v7, v84, v7, 0x7fff
    dd 0xd6550008, 0x03fe1155, 0x00007fff    ; 038e8: v_add3_u32 v8, v85, v8, 0x7fff
    dd 0xd6550009, 0x03fe1356, 0x00007fff    ; 038f4: v_add3_u32 v9, v86, v9, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 03900: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704b9    ; 03908: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00050000, 0x0a400605    ; 0390c: v_dual_lshrrev_b32 v5, 16, v5 :: v_dual_bitop2_b32 v10, s0, v6 bitop3:0x40
    dd 0xd610000b, 0x02052158    ; 03918: v_bfe_u32 v11, v88, 16, 1
    dd 0xbe8000ff, 0xffff0000    ; 03920: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00090000, 0x0c400809    ; 03928: v_dual_lshrrev_b32 v9, 16, v9 :: v_dual_bitop2_b32 v12, s0, v8 bitop3:0x40
    dd 0xbf870003    ; 03934: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7c9a0aff, 0x00008000    ; 03938: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0x320e0e90    ; 03940: v_lshrrev_b32_e32 v7, 16, v7
    dd 0xd610000d, 0x02052159    ; 03944: v_bfe_u32 v13, v89, 16, 1
    dd 0xd655000b, 0x03fe1758, 0x00007fff    ; 0394c: v_add3_u32 v11, v88, v11, 0x7fff
    dd 0x020a0a80    ; 03958: v_cndmask_b32_e32 v5, 0, v5, vcc_lo
    dd 0x7c820cff, 0x8000ffff    ; 0395c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0x020c1480    ; 03964: v_cndmask_b32_e32 v6, 0, v10, vcc_lo
    dd 0x7c9a0eff, 0x00008000    ; 03968: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v7
    dd 0xd610000a, 0x02052157    ; 03970: v_bfe_u32 v10, v87, 16, 1
    dd 0x020e0e80    ; 03978: v_cndmask_b32_e32 v7, 0, v7, vcc_lo
    dd 0x7c8210ff, 0x8000ffff    ; 0397c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v8
    dd 0xbf8704d3    ; 03984: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xd655000a, 0x03fe1557, 0x00007fff    ; 03988: v_add3_u32 v10, v87, v10, 0x7fff
    dd 0xcf252080, 0x6a0c0105, 0x06540608    ; 03994: v_dual_cndmask_b32 v8, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v5, v6 bitop3:0x54
    dd 0x7c9a12ff, 0x00008000    ; 039a0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v9
    dd 0xd655000c, 0x03fe1b59, 0x00007fff    ; 039a8: v_add3_u32 v12, v89, v13, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 039b4: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x000b0000, 0x0d400a0b    ; 039bc: v_dual_lshrrev_b32 v11, 16, v11 :: v_dual_bitop2_b32 v13, s0, v10 bitop3:0x40
    dd 0xcf252080, 0x6a090107, 0x07540809    ; 039c8: v_dual_cndmask_b32 v9, 0, v9, vcc_lo :: v_dual_bitop2_b32 v7, v7, v8 bitop3:0x54
    dd 0x7c8214ff, 0x8000ffff    ; 039d4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v10
    dd 0xbe8000ff, 0xffff0000    ; 039dc: s_mov_b32 s0, 0xffff0000
    dd 0xbf870483    ; 039e4: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a0d0000, 0x0e400c0a    ; 039e8: v_dual_cndmask_b32 v10, 0, v13, vcc_lo :: v_dual_bitop2_b32 v14, s0, v12 bitop3:0x40
    dd 0x7c9a16ff, 0x00008000    ; 039f4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v11
    dd 0xbf870222    ; 039fc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf252080, 0x6a0b0109, 0x08540a0b    ; 03a00: v_dual_cndmask_b32 v11, 0, v11, vcc_lo :: v_dual_bitop2_b32 v8, v9, v10 bitop3:0x54
    dd 0x7c8218ff, 0x8000ffff    ; 03a0c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v12
    dd 0x02181c80    ; 03a14: v_cndmask_b32_e32 v12, 0, v14, vcc_lo
    dd 0x8b6a0c7e    ; 03a18: s_and_b32 vcc_lo, exec_lo, s12
    dd 0xbf870001    ; 03a1c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x3812190b    ; 03a20: v_or_b32_e32 v9, v11, v12
    dd 0xdb7c1120, 0x00000604    ; 03a24: ds_store_b128 v4, v[6:9] offset:4384
    dd 0xbfa40015    ; 03a2c: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 03a30: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 03a38: s_delay_alu instid0(VALU_DEP_1)
    dd 0x501c0d02    ; 03a3c: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 03a40: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000900e    ; 03a44: global_load_b128 v[6:9], v[14:15], off offset:144
    dd 0xee05c07c, 0x0000000a, 0x0000800e    ; 03a50: global_load_b128 v[10:13], v[14:15], off offset:128
    dd 0xbfc00001    ; 03a5c: s_wait_loadcnt 0x1
    dd 0xcc29404e, 0x1a020d4e    ; 03a60: v_pk_add_f32 v[78:79], v[78:79], v[6:7]
    dd 0xcc294050, 0x1a021150    ; 03a68: v_pk_add_f32 v[80:81], v[80:81], v[8:9]
    dd 0xbfc00000    ; 03a70: s_wait_loadcnt 0x0
    dd 0xcc29404c, 0x1a02194c    ; 03a74: v_pk_add_f32 v[76:77], v[76:77], v[12:13]
    dd 0xcc29404a, 0x1a02154a    ; 03a7c: v_pk_add_f32 v[74:75], v[74:75], v[10:11]
    dd 0xbf870111    ; 03a84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100005, 0x0205214a    ; 03a88: v_bfe_u32 v5, v74, 16, 1
    dd 0xd6100006, 0x0205214b    ; 03a90: v_bfe_u32 v6, v75, 16, 1
    dd 0xbf870004    ; 03a98: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100007, 0x0205214c    ; 03a9c: v_bfe_u32 v7, v76, 16, 1
    dd 0xd6100008, 0x0205214d    ; 03aa4: v_bfe_u32 v8, v77, 16, 1
    dd 0xd6100009, 0x0205214e    ; 03aac: v_bfe_u32 v9, v78, 16, 1
    dd 0xd6550005, 0x03fe0b4a, 0x00007fff    ; 03ab4: v_add3_u32 v5, v74, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d4b, 0x00007fff    ; 03ac0: v_add3_u32 v6, v75, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f4c, 0x00007fff    ; 03acc: v_add3_u32 v7, v76, v7, 0x7fff
    dd 0xd6550008, 0x03fe114d, 0x00007fff    ; 03ad8: v_add3_u32 v8, v77, v8, 0x7fff
    dd 0xd6550009, 0x03fe134e, 0x00007fff    ; 03ae4: v_add3_u32 v9, v78, v9, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 03af0: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704b9    ; 03af8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00050000, 0x0a400605    ; 03afc: v_dual_lshrrev_b32 v5, 16, v5 :: v_dual_bitop2_b32 v10, s0, v6 bitop3:0x40
    dd 0xd610000b, 0x02052150    ; 03b08: v_bfe_u32 v11, v80, 16, 1
    dd 0xbe8000ff, 0xffff0000    ; 03b10: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00090000, 0x0c400809    ; 03b18: v_dual_lshrrev_b32 v9, 16, v9 :: v_dual_bitop2_b32 v12, s0, v8 bitop3:0x40
    dd 0xbf870003    ; 03b24: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7c9a0aff, 0x00008000    ; 03b28: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0x320e0e90    ; 03b30: v_lshrrev_b32_e32 v7, 16, v7
    dd 0xd610000d, 0x02052151    ; 03b34: v_bfe_u32 v13, v81, 16, 1
    dd 0xd655000b, 0x03fe1750, 0x00007fff    ; 03b3c: v_add3_u32 v11, v80, v11, 0x7fff
    dd 0x020a0a80    ; 03b48: v_cndmask_b32_e32 v5, 0, v5, vcc_lo
    dd 0x7c820cff, 0x8000ffff    ; 03b4c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0x020c1480    ; 03b54: v_cndmask_b32_e32 v6, 0, v10, vcc_lo
    dd 0x7c9a0eff, 0x00008000    ; 03b58: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v7
    dd 0xd610000a, 0x0205214f    ; 03b60: v_bfe_u32 v10, v79, 16, 1
    dd 0x020e0e80    ; 03b68: v_cndmask_b32_e32 v7, 0, v7, vcc_lo
    dd 0x7c8210ff, 0x8000ffff    ; 03b6c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v8
    dd 0xbf8704d3    ; 03b74: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xd655000a, 0x03fe154f, 0x00007fff    ; 03b78: v_add3_u32 v10, v79, v10, 0x7fff
    dd 0xcf252080, 0x6a0c0105, 0x06540608    ; 03b84: v_dual_cndmask_b32 v8, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v5, v6 bitop3:0x54
    dd 0x7c9a12ff, 0x00008000    ; 03b90: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v9
    dd 0xd655000c, 0x03fe1b51, 0x00007fff    ; 03b98: v_add3_u32 v12, v81, v13, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 03ba4: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x000b0000, 0x0d400a0b    ; 03bac: v_dual_lshrrev_b32 v11, 16, v11 :: v_dual_bitop2_b32 v13, s0, v10 bitop3:0x40
    dd 0xcf252080, 0x6a090107, 0x07540809    ; 03bb8: v_dual_cndmask_b32 v9, 0, v9, vcc_lo :: v_dual_bitop2_b32 v7, v7, v8 bitop3:0x54
    dd 0x7c8214ff, 0x8000ffff    ; 03bc4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v10
    dd 0xbe8000ff, 0xffff0000    ; 03bcc: s_mov_b32 s0, 0xffff0000
    dd 0xbf870483    ; 03bd4: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a0d0000, 0x0e400c0a    ; 03bd8: v_dual_cndmask_b32 v10, 0, v13, vcc_lo :: v_dual_bitop2_b32 v14, s0, v12 bitop3:0x40
    dd 0x7c9a16ff, 0x00008000    ; 03be4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v11
    dd 0xbf870222    ; 03bec: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf252080, 0x6a0b0109, 0x08540a0b    ; 03bf0: v_dual_cndmask_b32 v11, 0, v11, vcc_lo :: v_dual_bitop2_b32 v8, v9, v10 bitop3:0x54
    dd 0x7c8218ff, 0x8000ffff    ; 03bfc: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v12
    dd 0x02181c80    ; 03c04: v_cndmask_b32_e32 v12, 0, v14, vcc_lo
    dd 0x8b6a0c7e    ; 03c08: s_and_b32 vcc_lo, exec_lo, s12
    dd 0xbf870001    ; 03c0c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x3812190b    ; 03c10: v_or_b32_e32 v9, v11, v12
    dd 0xdb7c1140, 0x00000604    ; 03c14: ds_store_b128 v4, v[6:9] offset:4416
    dd 0xbfa40015    ; 03c1c: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 03c20: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 03c28: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040d02    ; 03c2c: v_add_nc_u64_e32 v[2:3], v[2:3], v[6:7]
    dd 0xbf850001    ; 03c30: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000d002    ; 03c34: global_load_b128 v[6:9], v[2:3], off offset:208
    dd 0xee05c07c, 0x0000000a, 0x0000c002    ; 03c40: global_load_b128 v[10:13], v[2:3], off offset:192
    dd 0xbfc00001    ; 03c4c: s_wait_loadcnt 0x1
    dd 0xcc294046, 0x1a020d46    ; 03c50: v_pk_add_f32 v[70:71], v[70:71], v[6:7]
    dd 0xcc294048, 0x1a021148    ; 03c58: v_pk_add_f32 v[72:73], v[72:73], v[8:9]
    dd 0xbfc00000    ; 03c60: s_wait_loadcnt 0x0
    dd 0xcc294044, 0x1a021944    ; 03c64: v_pk_add_f32 v[68:69], v[68:69], v[12:13]
    dd 0xcc294042, 0x1a021542    ; 03c6c: v_pk_add_f32 v[66:67], v[66:67], v[10:11]
    dd 0xbf870111    ; 03c74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100001, 0x02052142    ; 03c78: v_bfe_u32 v1, v66, 16, 1
    dd 0xd6100002, 0x02052143    ; 03c80: v_bfe_u32 v2, v67, 16, 1
    dd 0xbf870004    ; 03c88: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100003, 0x02052144    ; 03c8c: v_bfe_u32 v3, v68, 16, 1
    dd 0xd6100005, 0x02052145    ; 03c94: v_bfe_u32 v5, v69, 16, 1
    dd 0xd6100006, 0x02052146    ; 03c9c: v_bfe_u32 v6, v70, 16, 1
    dd 0xd6550001, 0x03fe0342, 0x00007fff    ; 03ca4: v_add3_u32 v1, v66, v1, 0x7fff
    dd 0xd6550002, 0x03fe0543, 0x00007fff    ; 03cb0: v_add3_u32 v2, v67, v2, 0x7fff
    dd 0xd6550003, 0x03fe0744, 0x00007fff    ; 03cbc: v_add3_u32 v3, v68, v3, 0x7fff
    dd 0xd6550005, 0x03fe0b45, 0x00007fff    ; 03cc8: v_add3_u32 v5, v69, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d46, 0x00007fff    ; 03cd4: v_add3_u32 v6, v70, v6, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 03ce0: s_mov_b32 s0, 0xffff0000
    dd 0xbf870249    ; 03ce8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf552090, 0x00010000, 0x07400201    ; 03cec: v_dual_lshrrev_b32 v1, 16, v1 :: v_dual_bitop2_b32 v7, s0, v2 bitop3:0x40
    dd 0xd6100008, 0x02052148    ; 03cf8: v_bfe_u32 v8, v72, 16, 1
    dd 0xd610000a, 0x02052149    ; 03d00: v_bfe_u32 v10, v73, 16, 1
    dd 0x36120aff, 0xffff0000    ; 03d08: v_and_b32_e32 v9, 0xffff0000, v5
    dd 0x7c9a02ff, 0x00008000    ; 03d10: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v1
    dd 0x32060690    ; 03d18: v_lshrrev_b32_e32 v3, 16, v3
    dd 0xd6550008, 0x03fe1148, 0x00007fff    ; 03d1c: v_add3_u32 v8, v72, v8, 0x7fff
    dd 0xca6a0280, 0x01060c90    ; 03d28: v_dual_cndmask_b32 v1, 0, v1 :: v_dual_lshrrev_b32 v6, 16, v6
    dd 0x7c8204ff, 0x8000ffff    ; 03d30: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v2
    dd 0x02040e80    ; 03d38: v_cndmask_b32_e32 v2, 0, v7, vcc_lo
    dd 0x7c9a06ff, 0x00008000    ; 03d3c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v3
    dd 0xd6100007, 0x02052147    ; 03d44: v_bfe_u32 v7, v71, 16, 1
    dd 0x02060680    ; 03d4c: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 03d50: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xbf870243    ; 03d58: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xd6550007, 0x03fe0f47, 0x00007fff    ; 03d5c: v_add3_u32 v7, v71, v7, 0x7fff
    dd 0x020a1280    ; 03d68: v_cndmask_b32_e32 v5, 0, v9, vcc_lo
    dd 0x7c9a0cff, 0x00008000    ; 03d6c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xd6550009, 0x03fe1549, 0x00007fff    ; 03d74: v_add3_u32 v9, v73, v10, 0x7fff
    dd 0x36140eff, 0xffff0000    ; 03d80: v_and_b32_e32 v10, 0xffff0000, v7
    dd 0xca6a0c80, 0x0b081090    ; 03d88: v_dual_cndmask_b32 v11, 0, v6 :: v_dual_lshrrev_b32 v8, 16, v8
    dd 0x7c820eff, 0x8000ffff    ; 03d90: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xbf870214    ; 03d98: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x360c12ff, 0xffff0000    ; 03d9c: v_and_b32_e32 v6, 0xffff0000, v9
    dd 0xcf252080, 0x6a0a0103, 0x0754050a    ; 03da4: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v7, v3, v5 bitop3:0x54
    dd 0xbf870234    ; 03db0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x7c9a10ff, 0x00008000    ; 03db4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0x02181080    ; 03dbc: v_cndmask_b32_e32 v12, 0, v8, vcc_lo
    dd 0x7c8212ff, 0x8000ffff    ; 03dc0: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x3810150b    ; 03dc8: v_or_b32_e32 v8, v11, v10
    dd 0x02120c80    ; 03dcc: v_cndmask_b32_e32 v9, 0, v6, vcc_lo
    dd 0x380c0501    ; 03dd0: v_or_b32_e32 v6, v1, v2
    dd 0xbf870002    ; 03dd4: s_delay_alu instid0(VALU_DEP_2)
    dd 0x3812130c    ; 03dd8: v_or_b32_e32 v9, v12, v9
    dd 0xdb7c1160, 0x00000604    ; 03ddc: ds_store_b128 v4, v[6:9] offset:4448
    dd 0x8c7e027e    ; 03de4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6560002, 0x00c90786    ; 03de8: v_lshl_or_b32 v2, v134, 3, s50
    dd 0xca2a0080, 0x030e0084    ; 03df0: v_dual_mov_b32 v3, 0 :: v_dual_lshrrev_b32 v14, 4, v0
    dd 0xbfc60000    ; 03df8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 03dfc: s_barrier_signal -1
    dd 0xbe810080    ; 03e00: s_mov_b32 s1, 0
    dd 0xbf8704a1    ; 03e04: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd6fa0002, 0x0408842f    ; 03e08: v_mad_nc_u64_u32 v[2:3], s47, s66, v[2:3]
    dd 0xbe80000f    ; 03e10: s_mov_b32 s0, s15
    dd 0x84808100    ; 03e14: s_lshl_b64 s[0:1], s[0:1], 1
    dd 0xbf02800e    ; 03e18: s_cmp_gt_i32 s14, 0
    dd 0x980d80c1    ; 03e1c: s_cselect_b32 s13, -1, 0
    dd 0xbf02810e    ; 03e20: s_cmp_gt_i32 s14, 1
    dd 0xbf870151    ; 03e24: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_2)
    dd 0x3e000481    ; 03e28: v_lshlrev_b64_e32 v[0:1], 1, v[2:3]
    dd 0x30050c84    ; 03e2c: v_lshlrev_b32_e32 v2, 4, v134
    dd 0x980c80c1    ; 03e30: s_cselect_b32 s12, -1, 0
    dd 0xbf02820e    ; 03e34: s_cmp_gt_i32 s14, 2
    dd 0x980380c1    ; 03e38: s_cselect_b32 s3, -1, 0
    dd 0x50140004    ; 03e3c: v_add_nc_u64_e32 v[10:11], s[4:5], v[0:1]
    dd 0x50100006    ; 03e40: v_add_nc_u64_e32 v[8:9], s[6:7], v[0:1]
    dd 0x500c0008    ; 03e44: v_add_nc_u64_e32 v[6:7], s[8:9], v[0:1]
    dd 0x5008000a    ; 03e48: v_add_nc_u64_e32 v[4:5], s[10:11], v[0:1]
    dd 0xd60b000f, 0x0409ff0e, 0x00000110    ; 03e4c: v_mad_u32_u24 v15, v14, 0x110, v2
    dd 0xbf02830e    ; 03e58: s_cmp_gt_i32 s14, 3
    dd 0xbf94ffff    ; 03e5c: s_barrier_wait 0xffff
    dd 0x980280c1    ; 03e60: s_cselect_b32 s2, -1, 0
    dd 0x8b6a147e    ; 03e64: s_and_b32 vcc_lo, exec_lo, s20
    dd 0xbfa302d3    ; 03e68: s_cbranch_vccz 723
    dd 0x38201c22    ; 03e6c: v_or_b32_e32 v16, s34, v14
    dd 0xdbfc0000, 0x0000000f    ; 03e70: ds_load_b128 v[0:3], v15
    dd 0x8b6a0d7e    ; 03e78: s_and_b32 vcc_lo, exec_lo, s13
    dd 0xd6fa000c, 0x02022000    ; 03e7c: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 03e84: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 03e88: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa30006    ; 03e90: s_cbranch_vccz 6
    dd 0xbf870001    ; 03e94: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 03e98: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 03e9c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 03ea0: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e0c    ; 03eac: s_and_b32 s4, s12, exec_lo
    dd 0xbfa20504    ; 03eb0: s_cbranch_scc1 1284
    dd 0x8b047e03    ; 03eb4: s_and_b32 s4, s3, exec_lo
    dd 0xbfa2050a    ; 03eb8: s_cbranch_scc1 1290
    dd 0x8b047e02    ; 03ebc: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 03ec0: s_cbranch_scc0 5
    dd 0x5018090c    ; 03ec4: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 03ec8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 03ecc: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xd6550010, 0x0220450e    ; 03ed8: v_add3_u32 v16, v14, s34, 8
    dd 0xbfc60000    ; 03ee0: s_wait_dscnt 0x0
    dd 0xdbfc0880, 0x0000000f    ; 03ee4: ds_load_b128 v[0:3], v15 offset:2176
    dd 0x8b040d7e    ; 03eec: s_and_b32 s4, exec_lo, s13
    dd 0xd6fa000c, 0x02022000    ; 03ef0: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 03ef8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 03efc: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 03f04: s_cbranch_scc0 6
    dd 0xbf870001    ; 03f08: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 03f0c: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 03f10: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 03f14: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e0c    ; 03f20: s_and_b32 s4, s12, exec_lo
    dd 0xbfa204f8    ; 03f24: s_cbranch_scc1 1272
    dd 0x8b047e03    ; 03f28: s_and_b32 s4, s3, exec_lo
    dd 0xbfa204fe    ; 03f2c: s_cbranch_scc1 1278
    dd 0x8b047e02    ; 03f30: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 03f34: s_cbranch_scc0 5
    dd 0x5018090c    ; 03f38: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 03f3c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 03f40: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xd6550010, 0x0240450e    ; 03f4c: v_add3_u32 v16, v14, s34, 16
    dd 0xbfc60000    ; 03f54: s_wait_dscnt 0x0
    dd 0xdbfc1100, 0x0000000f    ; 03f58: ds_load_b128 v[0:3], v15 offset:4352
    dd 0x8b040d7e    ; 03f60: s_and_b32 s4, exec_lo, s13
    dd 0xd6fa000c, 0x02022000    ; 03f64: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 03f6c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 03f70: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 03f78: s_cbranch_scc0 6
    dd 0xbf870001    ; 03f7c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 03f80: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 03f84: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 03f88: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e0c    ; 03f94: s_and_b32 s4, s12, exec_lo
    dd 0xbfa204ec    ; 03f98: s_cbranch_scc1 1260
    dd 0x8b047e03    ; 03f9c: s_and_b32 s4, s3, exec_lo
    dd 0xbfa204f2    ; 03fa0: s_cbranch_scc1 1266
    dd 0x8b047e02    ; 03fa4: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 03fa8: s_cbranch_scc0 5
    dd 0x5018090c    ; 03fac: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 03fb0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 03fb4: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xd6550010, 0x0260450e    ; 03fc0: v_add3_u32 v16, v14, s34, 24
    dd 0xbfc60000    ; 03fc8: s_wait_dscnt 0x0
    dd 0xdbfc1980, 0x0000000f    ; 03fcc: ds_load_b128 v[0:3], v15 offset:6528
    dd 0x8b040d7e    ; 03fd4: s_and_b32 s4, exec_lo, s13
    dd 0xd6fa000c, 0x02022000    ; 03fd8: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 03fe0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 03fe4: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 03fec: s_cbranch_scc0 6
    dd 0xbf870001    ; 03ff0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 03ff4: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 03ff8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 03ffc: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e0c    ; 04008: s_and_b32 s4, s12, exec_lo
    dd 0xbfa204e0    ; 0400c: s_cbranch_scc1 1248
    dd 0x8b047e03    ; 04010: s_and_b32 s4, s3, exec_lo
    dd 0xbfa204e6    ; 04014: s_cbranch_scc1 1254
    dd 0x8b047e02    ; 04018: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 0401c: s_cbranch_scc0 5
    dd 0x5018090c    ; 04020: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 04024: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 04028: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xd6550010, 0x0280450e    ; 04034: v_add3_u32 v16, v14, s34, 32
    dd 0xbfc60000    ; 0403c: s_wait_dscnt 0x0
    dd 0xdbfc2200, 0x0000000f    ; 04040: ds_load_b128 v[0:3], v15 offset:8704
    dd 0x8b040d7e    ; 04048: s_and_b32 s4, exec_lo, s13
    dd 0xd6fa000c, 0x02022000    ; 0404c: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 04054: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 04058: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 04060: s_cbranch_scc0 6
    dd 0xbf870001    ; 04064: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 04068: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 0406c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 04070: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e0c    ; 0407c: s_and_b32 s4, s12, exec_lo
    dd 0xbfa204d4    ; 04080: s_cbranch_scc1 1236
    dd 0x8b047e03    ; 04084: s_and_b32 s4, s3, exec_lo
    dd 0xbfa204da    ; 04088: s_cbranch_scc1 1242
    dd 0x8b047e02    ; 0408c: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 04090: s_cbranch_scc0 5
    dd 0x5018090c    ; 04094: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 04098: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 0409c: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xd6550010, 0x02a0450e    ; 040a8: v_add3_u32 v16, v14, s34, 40
    dd 0xbfc60000    ; 040b0: s_wait_dscnt 0x0
    dd 0xdbfc2a80, 0x0000000f    ; 040b4: ds_load_b128 v[0:3], v15 offset:10880
    dd 0x8b040d7e    ; 040bc: s_and_b32 s4, exec_lo, s13
    dd 0xd6fa000c, 0x02022000    ; 040c0: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 040c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 040cc: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 040d4: s_cbranch_scc0 6
    dd 0xbf870001    ; 040d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 040dc: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 040e0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 040e4: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e0c    ; 040f0: s_and_b32 s4, s12, exec_lo
    dd 0xbfa204c8    ; 040f4: s_cbranch_scc1 1224
    dd 0x8b047e03    ; 040f8: s_and_b32 s4, s3, exec_lo
    dd 0xbfa204ce    ; 040fc: s_cbranch_scc1 1230
    dd 0x8b047e02    ; 04100: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 04104: s_cbranch_scc0 5
    dd 0x5018090c    ; 04108: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 0410c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 04110: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xd6550010, 0x02c0450e    ; 0411c: v_add3_u32 v16, v14, s34, 48
    dd 0xbfc60000    ; 04124: s_wait_dscnt 0x0
    dd 0xdbfc3300, 0x0000000f    ; 04128: ds_load_b128 v[0:3], v15 offset:13056
    dd 0x8b040d7e    ; 04130: s_and_b32 s4, exec_lo, s13
    dd 0xd6fa000c, 0x02022000    ; 04134: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 0413c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 04140: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 04148: s_cbranch_scc0 6
    dd 0xbf870001    ; 0414c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 04150: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 04154: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 04158: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e0c    ; 04164: s_and_b32 s4, s12, exec_lo
    dd 0xbfa204bc    ; 04168: s_cbranch_scc1 1212
    dd 0x8b047e03    ; 0416c: s_and_b32 s4, s3, exec_lo
    dd 0xbfa204c2    ; 04170: s_cbranch_scc1 1218
    dd 0x8b047e02    ; 04174: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 04178: s_cbranch_scc0 5
    dd 0x5018090c    ; 0417c: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 04180: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 04184: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xd655000e, 0x02e0450e    ; 04190: v_add3_u32 v14, v14, s34, 56
    dd 0xbfc60000    ; 04198: s_wait_dscnt 0x0
    dd 0xdbfc3b80, 0x0000000f    ; 0419c: ds_load_b128 v[0:3], v15 offset:15232
    dd 0xd6fa000c, 0x02021c00    ; 041a4: v_mad_nc_u64_u32 v[12:13], s0, v14, 0
    dd 0x8b000d7e    ; 041ac: s_and_b32 s0, exec_lo, s13
    dd 0xbf870001    ; 041b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04361c01    ; 041b4: v_mad_u32 v13, s1, v14, v13
    dd 0xbfa10006    ; 041bc: s_cbranch_scc0 6
    dd 0xbf870001    ; 041c0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5014150c    ; 041c4: v_add_nc_u64_e32 v[10:11], v[12:13], v[10:11]
    dd 0xbfc60000    ; 041c8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000a    ; 041cc: global_store_b128 v[10:11], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e0c    ; 041d8: s_and_b32 s0, s12, exec_lo
    dd 0xbfa204b0    ; 041dc: s_cbranch_scc1 1200
    dd 0x8b007e03    ; 041e0: s_and_b32 s0, s3, exec_lo
    dd 0xbfa204b6    ; 041e4: s_cbranch_scc1 1206
    dd 0x8b007e02    ; 041e8: s_and_b32 s0, s2, exec_lo
    dd 0xbfa204bc    ; 041ec: s_cbranch_scc1 1212
    dd 0xbfa004c0    ; 041f0: s_branch 1216
    dd 0xd60b0004, 0x0411ff01, 0x00000090    ; 041f4: v_mad_u32_u24 v4, v1, 0x90, v4
    dd 0xbe82007e    ; 04200: s_mov_b32 s2, exec_lo
    dd 0x7d980221    ; 04204: v_cmpx_gt_u32_e32 s33, v1
    dd 0xbfa5000a    ; 04208: s_cbranch_execz 10
    dd 0xdbfc0000, 0x06000004    ; 0420c: ds_load_b128 v[6:9], v4
    dd 0x4a0a0222    ; 04214: v_add_nc_u32_e32 v5, s34, v1
    dd 0xbf870001    ; 04218: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fa000a, 0x040a0a1c    ; 0421c: v_mad_nc_u64_u32 v[10:11], s28, v5, v[2:3]
    dd 0xbfc60000    ; 04224: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 04228: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 04234: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 04238: s_or_b32 exec_lo, exec_lo, s2
    dd 0x380a0290    ; 0423c: v_or_b32_e32 v5, 16, v1
    dd 0xbe82007e    ; 04240: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04244: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980a21    ; 04248: v_cmpx_gt_u32_e32 s33, v5
    dd 0xbfa5000a    ; 0424c: s_cbranch_execz 10
    dd 0xdbfc0900, 0x06000004    ; 04250: ds_load_b128 v[6:9], v4 offset:2304
    dd 0x4a0a0a22    ; 04258: v_add_nc_u32_e32 v5, s34, v5
    dd 0xbf870001    ; 0425c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fa000a, 0x040a0a1c    ; 04260: v_mad_nc_u64_u32 v[10:11], s28, v5, v[2:3]
    dd 0xbfc60000    ; 04268: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 0426c: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 04278: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 0427c: s_or_b32 exec_lo, exec_lo, s2
    dd 0x380a02a0    ; 04280: v_or_b32_e32 v5, 32, v1
    dd 0xbe82007e    ; 04284: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04288: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980a21    ; 0428c: v_cmpx_gt_u32_e32 s33, v5
    dd 0xbfa5000a    ; 04290: s_cbranch_execz 10
    dd 0xdbfc1200, 0x06000004    ; 04294: ds_load_b128 v[6:9], v4 offset:4608
    dd 0x4a0a0a22    ; 0429c: v_add_nc_u32_e32 v5, s34, v5
    dd 0xbf870001    ; 042a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fa000a, 0x040a0a1c    ; 042a4: v_mad_nc_u64_u32 v[10:11], s28, v5, v[2:3]
    dd 0xbfc60000    ; 042ac: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 042b0: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 042bc: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 042c0: s_or_b32 exec_lo, exec_lo, s2
    dd 0x380202b0    ; 042c4: v_or_b32_e32 v1, 48, v1
    dd 0xbe82007e    ; 042c8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 042cc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980221    ; 042d0: v_cmpx_gt_u32_e32 s33, v1
    dd 0xbfa5000a    ; 042d4: s_cbranch_execz 10
    dd 0xdbfc1b00, 0x04000004    ; 042d8: ds_load_b128 v[4:7], v4 offset:6912
    dd 0x4a020222    ; 042e0: v_add_nc_u32_e32 v1, s34, v1
    dd 0xbf870001    ; 042e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fa0002, 0x040a021c    ; 042e8: v_mad_nc_u64_u32 v[2:3], s28, v1, v[2:3]
    dd 0xbfc60000    ; 042f0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000002    ; 042f4: global_store_b128 v[2:3], v[4:7], off
    dd 0xbfc50000    ; 04300: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 04304: s_or_b32 exec_lo, exec_lo, s2
    dd 0x8982c021    ; 04308: s_min_u32 s2, s33, 64
    dd 0xbf870009    ; 0430c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7c980002    ; 04310: v_cmp_gt_u32_e32 vcc_lo, s2, v0
    dd 0xbe82206a    ; 04314: s_and_saveexec_b32 s2, vcc_lo
    dd 0xbfa50476    ; 04318: s_cbranch_execz 1142
    dd 0xcf452082, 0x00000022, 0x00540001    ; 0431c: v_dual_lshlrev_b32 v1, 2, v0 :: v_dual_bitop2_b32 v0, s34, v0 bitop3:0x54
    dd 0xd8d82400, 0x02000001    ; 04328: ds_load_b32 v2, v1 offset:9216
    dd 0xd6fa0000, 0x0002001d    ; 04330: v_mad_nc_u64_u32 v[0:1], s29, v0, s[0:1]
    dd 0xbfc60000    ; 04338: s_wait_dscnt 0x0
    dd 0xee06807c, 0x01000000, 0x00000000    ; 0433c: global_store_b32 v[0:1], v2, off
    dd 0xbfb60003    ; 04348: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 0434c: s_endpgm
    dd 0x7e000000    ; 04350: v_nop
    dd 0x7e000000    ; 04354: v_nop
    dd 0x16050cff, 0x00000210    ; 04358: v_mul_u32_u24_e32 v2, 0x210, v134
    dd 0xcf448085, 0x00010080, 0x83000001    ; 04360: v_dual_lshlrev_b32 v1, 5, v1 :: v_dual_mov_b32 v131, 0
    dd 0xb8520210    ; 0436c: s_mulk_i32 s82, 0x210
    dd 0xbeb30080    ; 04370: s_mov_b32 s51, 0
    dd 0x87805215    ; 04374: s_lshl2_add_u32 s0, s21, s82
    dd 0x84828232    ; 04378: s_lshl_b64 s[2:3], s[50:51], 2
    dd 0xd6550001, 0x04060400    ; 0437c: v_add3_u32 v1, s0, v2, v1
    dd 0xaa80423c    ; 04384: s_mul_u64 s[0:1], s[60:61], s[66:67]
    dd 0x32060085    ; 04388: v_lshrrev_b32_e32 v3, 5, v0
    dd 0xdb7c0000, 0x00007a01    ; 0438c: ds_store_b128 v1, v[122:125]
    dd 0xdb7c0010, 0x00007e01    ; 04394: ds_store_b128 v1, v[126:129] offset:16
    dd 0xdb7c0040, 0x00007201    ; 0439c: ds_store_b128 v1, v[114:117] offset:64
    dd 0xdb7c0050, 0x00007601    ; 043a4: ds_store_b128 v1, v[118:121] offset:80
    dd 0xdb7c0080, 0x00006a01    ; 043ac: ds_store_b128 v1, v[106:109] offset:128
    dd 0xdb7c0090, 0x00006e01    ; 043b4: ds_store_b128 v1, v[110:113] offset:144
    dd 0xdb7c00c0, 0x00006201    ; 043bc: ds_store_b128 v1, v[98:101] offset:192
    dd 0xdb7c00d0, 0x00006601    ; 043c4: ds_store_b128 v1, v[102:105] offset:208
    dd 0xdb7c2100, 0x00005a01    ; 043cc: ds_store_b128 v1, v[90:93] offset:8448
    dd 0xdb7c2110, 0x00005e01    ; 043d4: ds_store_b128 v1, v[94:97] offset:8464
    dd 0xdb7c2140, 0x00005201    ; 043dc: ds_store_b128 v1, v[82:85] offset:8512
    dd 0xdb7c2150, 0x00005601    ; 043e4: ds_store_b128 v1, v[86:89] offset:8528
    dd 0xdb7c2180, 0x00004a01    ; 043ec: ds_store_b128 v1, v[74:77] offset:8576
    dd 0xdb7c2190, 0x00004e01    ; 043f4: ds_store_b128 v1, v[78:81] offset:8592
    dd 0xdb7c21c0, 0x00004201    ; 043fc: ds_store_b128 v1, v[66:69] offset:8640
    dd 0xdb7c21d0, 0x00004601    ; 04404: ds_store_b128 v1, v[70:73] offset:8656
    dd 0xbfc60000    ; 0440c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 04410: s_barrier_signal -1
    dd 0x84808200    ; 04414: s_lshl_b64 s[0:1], s[0:1], 2
    dd 0xd60b0002, 0x0609ff03, 0x00000210    ; 04418: v_mad_u32_u24 v2, v3, 0x210, v130
    dd 0xa980002c    ; 04424: s_add_nc_u64 s[0:1], s[44:45], s[0:1]
    dd 0x8b6a147e    ; 04428: s_and_b32 vcc_lo, exec_lo, s20
    dd 0xa9800200    ; 0442c: s_add_nc_u64 s[0:1], s[0:1], s[2:3]
    dd 0xbf870009    ; 04430: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x50010400    ; 04434: v_add_nc_u64_e32 v[0:1], s[0:1], v[130:131]
    dd 0xbf94ffff    ; 04438: s_barrier_wait 0xffff
    dd 0xbfa30273    ; 0443c: s_cbranch_vccz 627
    dd 0xcf412022, 0x00030022, 0x0354032a    ; 04440: v_dual_add_nc_u32 v42, s34, v3 :: v_dual_bitop2_b32 v3, s34, v3 bitop3:0x54
    dd 0xdbfc0000, 0x04000002    ; 0444c: ds_load_b128 v[4:7], v2
    dd 0xdbfc0840, 0x08000002    ; 04454: ds_load_b128 v[8:11], v2 offset:2112
    dd 0xdbfc1080, 0x0c000002    ; 0445c: ds_load_b128 v[12:15], v2 offset:4224
    dd 0xdbfc18c0, 0x10000002    ; 04464: ds_load_b128 v[16:19], v2 offset:6336
    dd 0xcf410084, 0x002a0088, 0x15002a14    ; 0446c: v_dual_add_nc_u32 v20, 4, v42 :: v_dual_add_nc_u32 v21, 8, v42
    dd 0xd6fa001c, 0x02020631    ; 04478: v_mad_nc_u64_u32 v[28:29], s49, v3, 0
    dd 0xcf41008c, 0x002a0090, 0x24002a22    ; 04480: v_dual_add_nc_u32 v34, 12, v42 :: v_dual_add_nc_u32 v36, 16, v42
    dd 0xbf870213    ; 0448c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6fa001e, 0x02022831    ; 04490: v_mad_nc_u64_u32 v[30:31], s49, v20, 0
    dd 0xd6fa0020, 0x02022a31    ; 04498: v_mad_nc_u64_u32 v[32:33], s49, v21, 0
    dd 0xdbfc2100, 0x14000002    ; 044a0: ds_load_b128 v[20:23], v2 offset:8448
    dd 0xdbfc2940, 0x18000002    ; 044a8: ds_load_b128 v[24:27], v2 offset:10560
    dd 0xd6fa0022, 0x02024431    ; 044b0: v_mad_nc_u64_u32 v[34:35], s49, v34, 0
    dd 0xd6fa0024, 0x02024831    ; 044b8: v_mad_nc_u64_u32 v[36:37], s49, v36, 0
    dd 0xd652001c, 0x0401051c    ; 044c0: v_lshl_add_u64 v[28:29], v[28:29], 2, v[0:1]
    dd 0xcf410094, 0x002a00b4, 0x2c002a26    ; 044c8: v_dual_add_nc_u32 v38, 20, v42 :: v_dual_add_nc_u32 v44, 52, v42
    dd 0x4a5c54b8    ; 044d4: v_add_nc_u32_e32 v46, 56, v42
    dd 0xd652001e, 0x0401051e    ; 044d8: v_lshl_add_u64 v[30:31], v[30:31], 2, v[0:1]
    dd 0xd6520020, 0x04010520    ; 044e0: v_lshl_add_u64 v[32:33], v[32:33], 2, v[0:1]
    dd 0x4a6054bc    ; 044e8: v_add_nc_u32_e32 v48, 60, v42
    dd 0xbfc60005    ; 044ec: s_wait_dscnt 0x5
    dd 0xee07407c, 0x02000000, 0x0000001c    ; 044f0: global_store_b128 v[28:29], v[4:7], off
    dd 0xbfc60004    ; 044fc: s_wait_dscnt 0x4
    dd 0xee07407c, 0x04000000, 0x0000001e    ; 04500: global_store_b128 v[30:31], v[8:11], off
    dd 0xbfc60003    ; 0450c: s_wait_dscnt 0x3
    dd 0xee07407c, 0x06000000, 0x00000020    ; 04510: global_store_b128 v[32:33], v[12:15], off
    dd 0xbfc50002    ; 0451c: s_wait_xcnt 0x2
    dd 0xdbfc3180, 0x04000002    ; 04520: ds_load_b128 v[4:7], v2 offset:12672
    dd 0xbfc50001    ; 04528: s_wait_xcnt 0x1
    dd 0xdbfc39c0, 0x08000002    ; 0452c: ds_load_b128 v[8:11], v2 offset:14784
    dd 0xbfc50000    ; 04534: s_wait_xcnt 0x0
    dd 0xcf410098, 0x002a009c, 0x20002a1e    ; 04538: v_dual_add_nc_u32 v30, 24, v42 :: v_dual_add_nc_u32 v32, 28, v42
    dd 0x380606a0    ; 04544: v_or_b32_e32 v3, 32, v3
    dd 0xd652000e, 0x04010522    ; 04548: v_lshl_add_u64 v[14:15], v[34:35], 2, v[0:1]
    dd 0xd6fa000c, 0x02024c31    ; 04550: v_mad_nc_u64_u32 v[12:13], s49, v38, 0
    dd 0xd652001c, 0x04010524    ; 04558: v_lshl_add_u64 v[28:29], v[36:37], 2, v[0:1]
    dd 0xd6fa001e, 0x02023c31    ; 04560: v_mad_nc_u64_u32 v[30:31], s49, v30, 0
    dd 0xd6fa0020, 0x02024031    ; 04568: v_mad_nc_u64_u32 v[32:33], s49, v32, 0
    dd 0xbfc60004    ; 04570: s_wait_dscnt 0x4
    dd 0xee07407c, 0x08000000, 0x0000000e    ; 04574: global_store_b128 v[14:15], v[16:19], off
    dd 0xbfc60003    ; 04580: s_wait_dscnt 0x3
    dd 0xee07407c, 0x0a000000, 0x0000001c    ; 04584: global_store_b128 v[28:29], v[20:23], off
    dd 0xbfc50001    ; 04590: s_wait_xcnt 0x1
    dd 0xd6fa000e, 0x02020631    ; 04594: v_mad_nc_u64_u32 v[14:15], s49, v3, 0
    dd 0xbfc50000    ; 0459c: s_wait_xcnt 0x0
    dd 0xcf4100a4, 0x002a00a8, 0x16002a03    ; 045a0: v_dual_add_nc_u32 v3, 36, v42 :: v_dual_add_nc_u32 v22, 40, v42
    dd 0xd652000c, 0x0401050c    ; 045ac: v_lshl_add_u64 v[12:13], v[12:13], 2, v[0:1]
    dd 0xd6520010, 0x0401051e    ; 045b4: v_lshl_add_u64 v[16:17], v[30:31], 2, v[0:1]
    dd 0xd6520012, 0x04010520    ; 045bc: v_lshl_add_u64 v[18:19], v[32:33], 2, v[0:1]
    dd 0xbf870004    ; 045c4: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6fa0014, 0x02020631    ; 045c8: v_mad_nc_u64_u32 v[20:21], s49, v3, 0
    dd 0xd6fa0016, 0x02022c31    ; 045d0: v_mad_nc_u64_u32 v[22:23], s49, v22, 0
    dd 0xbfc60002    ; 045d8: s_wait_dscnt 0x2
    dd 0xee07407c, 0x0c000000, 0x0000000c    ; 045dc: global_store_b128 v[12:13], v[24:27], off
    dd 0xbfc60001    ; 045e8: s_wait_dscnt 0x1
    dd 0xee07407c, 0x02000000, 0x00000010    ; 045ec: global_store_b128 v[16:17], v[4:7], off
    dd 0xbfc60000    ; 045f8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x00000012    ; 045fc: global_store_b128 v[18:19], v[8:11], off
    dd 0xd6520024, 0x0401050e    ; 04608: v_lshl_add_u64 v[36:37], v[14:15], 2, v[0:1]
    dd 0xbfc50001    ; 04610: s_wait_xcnt 0x1
    dd 0xdbfc4200, 0x04000002    ; 04614: ds_load_b128 v[4:7], v2 offset:16896
    dd 0xbfc50000    ; 0461c: s_wait_xcnt 0x0
    dd 0xdbfc4a40, 0x08000002    ; 04620: ds_load_b128 v[8:11], v2 offset:19008
    dd 0xdbfc5280, 0x0c000002    ; 04628: ds_load_b128 v[12:15], v2 offset:21120
    dd 0xdbfc5ac0, 0x10000002    ; 04630: ds_load_b128 v[16:19], v2 offset:23232
    dd 0xdbfc7380, 0x1c000002    ; 04638: ds_load_b128 v[28:31], v2 offset:29568
    dd 0xdbfc7bc0, 0x20000002    ; 04640: ds_load_b128 v[32:35], v2 offset:31680
    dd 0xd6520026, 0x04010514    ; 04648: v_lshl_add_u64 v[38:39], v[20:21], 2, v[0:1]
    dd 0xd6520028, 0x04010516    ; 04650: v_lshl_add_u64 v[40:41], v[22:23], 2, v[0:1]
    dd 0xdbfc6300, 0x14000002    ; 04658: ds_load_b128 v[20:23], v2 offset:25344
    dd 0xdbfc6b40, 0x18000002    ; 04660: ds_load_b128 v[24:27], v2 offset:27456
    dd 0xcf4100ac, 0x002a00b0, 0x2b002a03    ; 04668: v_dual_add_nc_u32 v3, 44, v42 :: v_dual_add_nc_u32 v43, 48, v42
    dd 0xd6fa002c, 0x02025831    ; 04674: v_mad_nc_u64_u32 v[44:45], s49, v44, 0
    dd 0xd6fa002e, 0x02025c31    ; 0467c: v_mad_nc_u64_u32 v[46:47], s49, v46, 0
    dd 0xd6fa0030, 0x02026031    ; 04684: v_mad_nc_u64_u32 v[48:49], s49, v48, 0
    dd 0xbf870004    ; 0468c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6fa0002, 0x02020631    ; 04690: v_mad_nc_u64_u32 v[2:3], s49, v3, 0
    dd 0xd6fa002a, 0x02025631    ; 04698: v_mad_nc_u64_u32 v[42:43], s49, v43, 0
    dd 0xbfc60007    ; 046a0: s_wait_dscnt 0x7
    dd 0xee07407c, 0x02000000, 0x00000024    ; 046a4: global_store_b128 v[36:37], v[4:7], off
    dd 0xbfc60006    ; 046b0: s_wait_dscnt 0x6
    dd 0xee07407c, 0x04000000, 0x00000026    ; 046b4: global_store_b128 v[38:39], v[8:11], off
    dd 0xbfc60005    ; 046c0: s_wait_dscnt 0x5
    dd 0xee07407c, 0x06000000, 0x00000028    ; 046c4: global_store_b128 v[40:41], v[12:15], off
    dd 0xd6520002, 0x04010502    ; 046d0: v_lshl_add_u64 v[2:3], v[2:3], 2, v[0:1]
    dd 0xbfc50002    ; 046d8: s_wait_xcnt 0x2
    dd 0xd6520004, 0x0401052a    ; 046dc: v_lshl_add_u64 v[4:5], v[42:43], 2, v[0:1]
    dd 0xd6520006, 0x0401052c    ; 046e4: v_lshl_add_u64 v[6:7], v[44:45], 2, v[0:1]
    dd 0xbfc50001    ; 046ec: s_wait_xcnt 0x1
    dd 0xd6520008, 0x0401052e    ; 046f0: v_lshl_add_u64 v[8:9], v[46:47], 2, v[0:1]
    dd 0xd6520000, 0x04010530    ; 046f8: v_lshl_add_u64 v[0:1], v[48:49], 2, v[0:1]
    dd 0xbfc60004    ; 04700: s_wait_dscnt 0x4
    dd 0xee07407c, 0x08000000, 0x00000002    ; 04704: global_store_b128 v[2:3], v[16:19], off
    dd 0xbfc60001    ; 04710: s_wait_dscnt 0x1
    dd 0xee07407c, 0x0a000000, 0x00000004    ; 04714: global_store_b128 v[4:5], v[20:23], off
    dd 0xbfc60000    ; 04720: s_wait_dscnt 0x0
    dd 0xbf850002    ; 04724: s_clause 0x2
    dd 0xee07407c, 0x0c000000, 0x00000006    ; 04728: global_store_b128 v[6:7], v[24:27], off
    dd 0xee07407c, 0x0e000000, 0x00000008    ; 04734: global_store_b128 v[8:9], v[28:31], off
    dd 0xee07407c, 0x10000000, 0x00000000    ; 04740: global_store_b128 v[0:1], v[32:35], off
    dd 0xbfb60003    ; 0474c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 04750: s_endpgm
    dd 0xd60b0002, 0x0409ff04, 0x00000110    ; 04754: v_mad_u32_u24 v2, v4, 0x110, v2
    dd 0xbe80007e    ; 04760: s_mov_b32 s0, exec_lo
    dd 0x7d980821    ; 04764: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 04768: s_cbranch_execz 12
    dd 0xdbfc0000, 0x06000002    ; 0476c: ds_load_b128 v[6:9], v2
    dd 0x38060822    ; 04774: v_or_b32_e32 v3, s34, v4
    dd 0xbf870091    ; 04778: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa000a, 0x02020631    ; 0477c: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401030a    ; 04784: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xbfc60000    ; 0478c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 04790: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 0479c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 047a0: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060888    ; 047a4: v_or_b32_e32 v3, 8, v4
    dd 0xbe80007e    ; 047a8: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 047ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 047b0: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000c    ; 047b4: s_cbranch_execz 12
    dd 0xdbfc0880, 0x06000002    ; 047b8: ds_load_b128 v[6:9], v2 offset:2176
    dd 0x4a060622    ; 047c0: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf870091    ; 047c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa000a, 0x02020631    ; 047c8: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401030a    ; 047d0: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xbfc60000    ; 047d8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 047dc: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 047e8: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 047ec: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060890    ; 047f0: v_or_b32_e32 v3, 16, v4
    dd 0xbe80007e    ; 047f4: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 047f8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 047fc: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000c    ; 04800: s_cbranch_execz 12
    dd 0xdbfc1100, 0x06000002    ; 04804: ds_load_b128 v[6:9], v2 offset:4352
    dd 0x4a060622    ; 0480c: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf870091    ; 04810: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa000a, 0x02020631    ; 04814: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401030a    ; 0481c: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xbfc60000    ; 04824: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 04828: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 04834: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04838: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060898    ; 0483c: v_or_b32_e32 v3, 24, v4
    dd 0xbe80007e    ; 04840: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 04844: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 04848: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000c    ; 0484c: s_cbranch_execz 12
    dd 0xdbfc1980, 0x06000002    ; 04850: ds_load_b128 v[6:9], v2 offset:6528
    dd 0x4a060622    ; 04858: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf870091    ; 0485c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa000a, 0x02020631    ; 04860: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401030a    ; 04868: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xbfc60000    ; 04870: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 04874: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 04880: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04884: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380608a0    ; 04888: v_or_b32_e32 v3, 32, v4
    dd 0xbe80007e    ; 0488c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 04890: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 04894: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000c    ; 04898: s_cbranch_execz 12
    dd 0xdbfc2200, 0x06000002    ; 0489c: ds_load_b128 v[6:9], v2 offset:8704
    dd 0x4a060622    ; 048a4: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf870091    ; 048a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa000a, 0x02020631    ; 048ac: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401030a    ; 048b4: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xbfc60000    ; 048bc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 048c0: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 048cc: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 048d0: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380608a8    ; 048d4: v_or_b32_e32 v3, 40, v4
    dd 0xbe80007e    ; 048d8: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 048dc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 048e0: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000c    ; 048e4: s_cbranch_execz 12
    dd 0xdbfc2a80, 0x06000002    ; 048e8: ds_load_b128 v[6:9], v2 offset:10880
    dd 0x4a060622    ; 048f0: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf870091    ; 048f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa000a, 0x02020631    ; 048f8: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401030a    ; 04900: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xbfc60000    ; 04908: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 0490c: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 04918: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 0491c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380608b0    ; 04920: v_or_b32_e32 v3, 48, v4
    dd 0xbe80007e    ; 04924: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 04928: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 0492c: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000c    ; 04930: s_cbranch_execz 12
    dd 0xdbfc3300, 0x06000002    ; 04934: ds_load_b128 v[6:9], v2 offset:13056
    dd 0x4a060622    ; 0493c: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf870091    ; 04940: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa000a, 0x02020631    ; 04944: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401030a    ; 0494c: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xbfc60000    ; 04954: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 04958: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 04964: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04968: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380608b8    ; 0496c: v_or_b32_e32 v3, 56, v4
    dd 0xbe80007e    ; 04970: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 04974: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 04978: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa502dd    ; 0497c: s_cbranch_execz 733
    dd 0xdbfc3b80, 0x04000002    ; 04980: ds_load_b128 v[4:7], v2 offset:15232
    dd 0x4a040622    ; 04988: v_add_nc_u32_e32 v2, s34, v3
    dd 0xbf870091    ; 0498c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0002, 0x02020431    ; 04990: v_mad_nc_u64_u32 v[2:3], s49, v2, 0
    dd 0xd6520000, 0x04010302    ; 04998: v_lshl_add_u64 v[0:1], v[2:3], 1, v[0:1]
    dd 0xbfc60000    ; 049a0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000000    ; 049a4: global_store_b128 v[0:1], v[4:7], off
    dd 0xbfb60003    ; 049b0: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 049b4: s_endpgm
    dd 0xbe84007e    ; 049b8: s_mov_b32 s4, exec_lo
    dd 0x7d981c21    ; 049bc: v_cmpx_gt_u32_e32 s33, v14
    dd 0xbfa5001c    ; 049c0: s_cbranch_execz 28
    dd 0x38201c22    ; 049c4: v_or_b32_e32 v16, s34, v14
    dd 0xdbfc0000, 0x0000000f    ; 049c8: ds_load_b128 v[0:3], v15
    dd 0x8b057e0d    ; 049d0: s_and_b32 s5, s13, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 049d4: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 049dc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 049e0: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 049e8: s_cbranch_scc0 6
    dd 0xbf870001    ; 049ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 049f0: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 049f4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 049f8: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e0c    ; 04a04: s_and_b32 s5, s12, exec_lo
    dd 0xbfa202bc    ; 04a08: s_cbranch_scc1 700
    dd 0x8b057e03    ; 04a0c: s_and_b32 s5, s3, exec_lo
    dd 0xbfa202c2    ; 04a10: s_cbranch_scc1 706
    dd 0x8b057e02    ; 04a14: s_and_b32 s5, s2, exec_lo
    dd 0xbfa10005    ; 04a18: s_cbranch_scc0 5
    dd 0x5018090c    ; 04a1c: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 04a20: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 04a24: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 04a30: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 04a34: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 04a38: s_wait_dscnt 0x0
    dd 0x38001c88    ; 04a3c: v_or_b32_e32 v0, 8, v14
    dd 0xbe84007e    ; 04a40: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 04a44: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 04a48: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa5001c    ; 04a4c: s_cbranch_execz 28
    dd 0x4a200022    ; 04a50: v_add_nc_u32_e32 v16, s34, v0
    dd 0xdbfc0880, 0x0000000f    ; 04a54: ds_load_b128 v[0:3], v15 offset:2176
    dd 0x8b057e0d    ; 04a5c: s_and_b32 s5, s13, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 04a60: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 04a68: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 04a6c: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 04a74: s_cbranch_scc0 6
    dd 0xbf870001    ; 04a78: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 04a7c: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 04a80: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 04a84: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e0c    ; 04a90: s_and_b32 s5, s12, exec_lo
    dd 0xbfa202aa    ; 04a94: s_cbranch_scc1 682
    dd 0x8b057e03    ; 04a98: s_and_b32 s5, s3, exec_lo
    dd 0xbfa202b0    ; 04a9c: s_cbranch_scc1 688
    dd 0x8b057e02    ; 04aa0: s_and_b32 s5, s2, exec_lo
    dd 0xbfa10005    ; 04aa4: s_cbranch_scc0 5
    dd 0x5018090c    ; 04aa8: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 04aac: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 04ab0: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 04abc: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 04ac0: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 04ac4: s_wait_dscnt 0x0
    dd 0x38001c90    ; 04ac8: v_or_b32_e32 v0, 16, v14
    dd 0xbe84007e    ; 04acc: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 04ad0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 04ad4: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa5001c    ; 04ad8: s_cbranch_execz 28
    dd 0x4a200022    ; 04adc: v_add_nc_u32_e32 v16, s34, v0
    dd 0xdbfc1100, 0x0000000f    ; 04ae0: ds_load_b128 v[0:3], v15 offset:4352
    dd 0x8b057e0d    ; 04ae8: s_and_b32 s5, s13, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 04aec: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 04af4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 04af8: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 04b00: s_cbranch_scc0 6
    dd 0xbf870001    ; 04b04: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 04b08: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 04b0c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 04b10: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e0c    ; 04b1c: s_and_b32 s5, s12, exec_lo
    dd 0xbfa20298    ; 04b20: s_cbranch_scc1 664
    dd 0x8b057e03    ; 04b24: s_and_b32 s5, s3, exec_lo
    dd 0xbfa2029e    ; 04b28: s_cbranch_scc1 670
    dd 0x8b057e02    ; 04b2c: s_and_b32 s5, s2, exec_lo
    dd 0xbfa10005    ; 04b30: s_cbranch_scc0 5
    dd 0x5018090c    ; 04b34: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 04b38: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 04b3c: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 04b48: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 04b4c: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 04b50: s_wait_dscnt 0x0
    dd 0x38001c98    ; 04b54: v_or_b32_e32 v0, 24, v14
    dd 0xbe84007e    ; 04b58: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 04b5c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 04b60: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa5001c    ; 04b64: s_cbranch_execz 28
    dd 0x4a200022    ; 04b68: v_add_nc_u32_e32 v16, s34, v0
    dd 0xdbfc1980, 0x0000000f    ; 04b6c: ds_load_b128 v[0:3], v15 offset:6528
    dd 0x8b057e0d    ; 04b74: s_and_b32 s5, s13, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 04b78: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 04b80: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 04b84: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 04b8c: s_cbranch_scc0 6
    dd 0xbf870001    ; 04b90: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 04b94: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 04b98: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 04b9c: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e0c    ; 04ba8: s_and_b32 s5, s12, exec_lo
    dd 0xbfa20286    ; 04bac: s_cbranch_scc1 646
    dd 0x8b057e03    ; 04bb0: s_and_b32 s5, s3, exec_lo
    dd 0xbfa2028c    ; 04bb4: s_cbranch_scc1 652
    dd 0x8b057e02    ; 04bb8: s_and_b32 s5, s2, exec_lo
    dd 0xbfa10005    ; 04bbc: s_cbranch_scc0 5
    dd 0x5018090c    ; 04bc0: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 04bc4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 04bc8: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 04bd4: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 04bd8: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 04bdc: s_wait_dscnt 0x0
    dd 0x38001ca0    ; 04be0: v_or_b32_e32 v0, 32, v14
    dd 0xbe84007e    ; 04be4: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 04be8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 04bec: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa5001c    ; 04bf0: s_cbranch_execz 28
    dd 0x4a200022    ; 04bf4: v_add_nc_u32_e32 v16, s34, v0
    dd 0xdbfc2200, 0x0000000f    ; 04bf8: ds_load_b128 v[0:3], v15 offset:8704
    dd 0x8b057e0d    ; 04c00: s_and_b32 s5, s13, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 04c04: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 04c0c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 04c10: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 04c18: s_cbranch_scc0 6
    dd 0xbf870001    ; 04c1c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 04c20: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 04c24: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 04c28: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e0c    ; 04c34: s_and_b32 s5, s12, exec_lo
    dd 0xbfa20274    ; 04c38: s_cbranch_scc1 628
    dd 0x8b057e03    ; 04c3c: s_and_b32 s5, s3, exec_lo
    dd 0xbfa2027a    ; 04c40: s_cbranch_scc1 634
    dd 0x8b057e02    ; 04c44: s_and_b32 s5, s2, exec_lo
    dd 0xbfa10005    ; 04c48: s_cbranch_scc0 5
    dd 0x5018090c    ; 04c4c: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 04c50: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 04c54: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 04c60: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 04c64: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 04c68: s_wait_dscnt 0x0
    dd 0x38001ca8    ; 04c6c: v_or_b32_e32 v0, 40, v14
    dd 0xbe84007e    ; 04c70: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 04c74: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 04c78: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa5001c    ; 04c7c: s_cbranch_execz 28
    dd 0x4a200022    ; 04c80: v_add_nc_u32_e32 v16, s34, v0
    dd 0xdbfc2a80, 0x0000000f    ; 04c84: ds_load_b128 v[0:3], v15 offset:10880
    dd 0x8b057e0d    ; 04c8c: s_and_b32 s5, s13, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 04c90: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 04c98: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 04c9c: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 04ca4: s_cbranch_scc0 6
    dd 0xbf870001    ; 04ca8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 04cac: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 04cb0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 04cb4: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e0c    ; 04cc0: s_and_b32 s5, s12, exec_lo
    dd 0xbfa20262    ; 04cc4: s_cbranch_scc1 610
    dd 0x8b057e03    ; 04cc8: s_and_b32 s5, s3, exec_lo
    dd 0xbfa20268    ; 04ccc: s_cbranch_scc1 616
    dd 0x8b057e02    ; 04cd0: s_and_b32 s5, s2, exec_lo
    dd 0xbfa10005    ; 04cd4: s_cbranch_scc0 5
    dd 0x5018090c    ; 04cd8: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 04cdc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 04ce0: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 04cec: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 04cf0: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 04cf4: s_wait_dscnt 0x0
    dd 0x38001cb0    ; 04cf8: v_or_b32_e32 v0, 48, v14
    dd 0xbe84007e    ; 04cfc: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 04d00: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 04d04: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa5001c    ; 04d08: s_cbranch_execz 28
    dd 0x4a200022    ; 04d0c: v_add_nc_u32_e32 v16, s34, v0
    dd 0xdbfc3300, 0x0000000f    ; 04d10: ds_load_b128 v[0:3], v15 offset:13056
    dd 0x8b057e0d    ; 04d18: s_and_b32 s5, s13, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 04d1c: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 04d24: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 04d28: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 04d30: s_cbranch_scc0 6
    dd 0xbf870001    ; 04d34: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 04d38: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 04d3c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 04d40: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e0c    ; 04d4c: s_and_b32 s5, s12, exec_lo
    dd 0xbfa20250    ; 04d50: s_cbranch_scc1 592
    dd 0x8b057e03    ; 04d54: s_and_b32 s5, s3, exec_lo
    dd 0xbfa20256    ; 04d58: s_cbranch_scc1 598
    dd 0x8b057e02    ; 04d5c: s_and_b32 s5, s2, exec_lo
    dd 0xbfa10005    ; 04d60: s_cbranch_scc0 5
    dd 0x5018090c    ; 04d64: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 04d68: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 04d6c: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 04d78: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 04d7c: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 04d80: s_wait_dscnt 0x0
    dd 0x38001cb8    ; 04d84: v_or_b32_e32 v0, 56, v14
    dd 0xbe84007e    ; 04d88: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 04d8c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 04d90: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa501d7    ; 04d94: s_cbranch_execz 471
    dd 0x4a1c0022    ; 04d98: v_add_nc_u32_e32 v14, s34, v0
    dd 0xdbfc3b80, 0x0000000f    ; 04d9c: ds_load_b128 v[0:3], v15 offset:15232
    dd 0xd6fa000c, 0x02021c00    ; 04da4: v_mad_nc_u64_u32 v[12:13], s0, v14, 0
    dd 0x8b007e0d    ; 04dac: s_and_b32 s0, s13, exec_lo
    dd 0xbf870001    ; 04db0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04361c01    ; 04db4: v_mad_u32 v13, s1, v14, v13
    dd 0xbfa10006    ; 04dbc: s_cbranch_scc0 6
    dd 0xbf870001    ; 04dc0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5014150c    ; 04dc4: v_add_nc_u64_e32 v[10:11], v[12:13], v[10:11]
    dd 0xbfc60000    ; 04dc8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000a    ; 04dcc: global_store_b128 v[10:11], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e0c    ; 04dd8: s_and_b32 s0, s12, exec_lo
    dd 0xbfa2023e    ; 04ddc: s_cbranch_scc1 574
    dd 0x8b007e03    ; 04de0: s_and_b32 s0, s3, exec_lo
    dd 0xbfa20244    ; 04de4: s_cbranch_scc1 580
    dd 0x8b007e02    ; 04de8: s_and_b32 s0, s2, exec_lo
    dd 0xbfa10005    ; 04dec: s_cbranch_scc0 5
    dd 0x5008090c    ; 04df0: v_add_nc_u64_e32 v[4:5], v[12:13], v[4:5]
    dd 0xbfc60000    ; 04df4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000004    ; 04df8: global_store_b128 v[4:5], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 04e04: s_wait_xcnt 0x0
    dd 0xbfb00000    ; 04e08: s_endpgm
    dd 0xbe80007e    ; 04e0c: s_mov_b32 s0, exec_lo
    dd 0x7d980621    ; 04e10: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000c    ; 04e14: s_cbranch_execz 12
    dd 0xdbfc0000, 0x04000002    ; 04e18: ds_load_b128 v[4:7], v2
    dd 0x38100622    ; 04e20: v_or_b32_e32 v8, s34, v3
    dd 0xbf870091    ; 04e24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0008, 0x02021031    ; 04e28: v_mad_nc_u64_u32 v[8:9], s49, v8, 0
    dd 0xd6520008, 0x04010508    ; 04e30: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 04e38: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000008    ; 04e3c: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 04e48: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04e4c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38080684    ; 04e50: v_or_b32_e32 v4, 4, v3
    dd 0xbe80007e    ; 04e54: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 04e58: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 04e5c: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 04e60: s_cbranch_execz 12
    dd 0xdbfc0840, 0x06000002    ; 04e64: ds_load_b128 v[6:9], v2 offset:2112
    dd 0x38080822    ; 04e6c: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 04e70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020831    ; 04e74: v_mad_nc_u64_u32 v[4:5], s49, v4, 0
    dd 0xd6520004, 0x04010504    ; 04e7c: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 04e84: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 04e88: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 04e94: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04e98: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38080688    ; 04e9c: v_or_b32_e32 v4, 8, v3
    dd 0xbe80007e    ; 04ea0: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 04ea4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 04ea8: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 04eac: s_cbranch_execz 12
    dd 0xdbfc1080, 0x06000002    ; 04eb0: ds_load_b128 v[6:9], v2 offset:4224
    dd 0x38080822    ; 04eb8: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 04ebc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020831    ; 04ec0: v_mad_nc_u64_u32 v[4:5], s49, v4, 0
    dd 0xd6520004, 0x04010504    ; 04ec8: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 04ed0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 04ed4: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 04ee0: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04ee4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x3808068c    ; 04ee8: v_or_b32_e32 v4, 12, v3
    dd 0xbe80007e    ; 04eec: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 04ef0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 04ef4: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 04ef8: s_cbranch_execz 12
    dd 0xdbfc18c0, 0x06000002    ; 04efc: ds_load_b128 v[6:9], v2 offset:6336
    dd 0x38080822    ; 04f04: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 04f08: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020831    ; 04f0c: v_mad_nc_u64_u32 v[4:5], s49, v4, 0
    dd 0xd6520004, 0x04010504    ; 04f14: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 04f1c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 04f20: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 04f2c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04f30: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38080690    ; 04f34: v_or_b32_e32 v4, 16, v3
    dd 0xbe80007e    ; 04f38: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 04f3c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 04f40: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 04f44: s_cbranch_execz 12
    dd 0xdbfc2100, 0x06000002    ; 04f48: ds_load_b128 v[6:9], v2 offset:8448
    dd 0x38080822    ; 04f50: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 04f54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020831    ; 04f58: v_mad_nc_u64_u32 v[4:5], s49, v4, 0
    dd 0xd6520004, 0x04010504    ; 04f60: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 04f68: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 04f6c: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 04f78: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04f7c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38080694    ; 04f80: v_or_b32_e32 v4, 20, v3
    dd 0xbe80007e    ; 04f84: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 04f88: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 04f8c: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 04f90: s_cbranch_execz 12
    dd 0xdbfc2940, 0x06000002    ; 04f94: ds_load_b128 v[6:9], v2 offset:10560
    dd 0x38080822    ; 04f9c: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 04fa0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020831    ; 04fa4: v_mad_nc_u64_u32 v[4:5], s49, v4, 0
    dd 0xd6520004, 0x04010504    ; 04fac: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 04fb4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 04fb8: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 04fc4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04fc8: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38080698    ; 04fcc: v_or_b32_e32 v4, 24, v3
    dd 0xbe80007e    ; 04fd0: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 04fd4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 04fd8: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 04fdc: s_cbranch_execz 12
    dd 0xdbfc3180, 0x06000002    ; 04fe0: ds_load_b128 v[6:9], v2 offset:12672
    dd 0x38080822    ; 04fe8: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 04fec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020831    ; 04ff0: v_mad_nc_u64_u32 v[4:5], s49, v4, 0
    dd 0xd6520004, 0x04010504    ; 04ff8: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 05000: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 05004: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 05010: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05014: s_or_b32 exec_lo, exec_lo, s0
    dd 0x3808069c    ; 05018: v_or_b32_e32 v4, 28, v3
    dd 0xbe80007e    ; 0501c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 05020: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 05024: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 05028: s_cbranch_execz 12
    dd 0xdbfc39c0, 0x06000002    ; 0502c: ds_load_b128 v[6:9], v2 offset:14784
    dd 0x38080822    ; 05034: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 05038: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020831    ; 0503c: v_mad_nc_u64_u32 v[4:5], s49, v4, 0
    dd 0xd6520004, 0x04010504    ; 05044: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 0504c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 05050: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 0505c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05060: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806a0    ; 05064: v_or_b32_e32 v4, 32, v3
    dd 0xbe80007e    ; 05068: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 0506c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 05070: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 05074: s_cbranch_execz 12
    dd 0xdbfc4200, 0x06000002    ; 05078: ds_load_b128 v[6:9], v2 offset:16896
    dd 0x38080822    ; 05080: v_or_b32_e32 v4, s34, v4
    dd 0xbf870091    ; 05084: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020831    ; 05088: v_mad_nc_u64_u32 v[4:5], s49, v4, 0
    dd 0xd6520004, 0x04010504    ; 05090: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 05098: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 0509c: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 050a8: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 050ac: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806a4    ; 050b0: v_or_b32_e32 v4, 36, v3
    dd 0xbe80007e    ; 050b4: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 050b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 050bc: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 050c0: s_cbranch_execz 12
    dd 0xdbfc4a40, 0x06000002    ; 050c4: ds_load_b128 v[6:9], v2 offset:19008
    dd 0x4a080822    ; 050cc: v_add_nc_u32_e32 v4, s34, v4
    dd 0xbf870091    ; 050d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020831    ; 050d4: v_mad_nc_u64_u32 v[4:5], s49, v4, 0
    dd 0xd6520004, 0x04010504    ; 050dc: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 050e4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 050e8: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 050f4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 050f8: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806a8    ; 050fc: v_or_b32_e32 v4, 40, v3
    dd 0xbe80007e    ; 05100: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 05104: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 05108: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 0510c: s_cbranch_execz 12
    dd 0xdbfc5280, 0x06000002    ; 05110: ds_load_b128 v[6:9], v2 offset:21120
    dd 0x4a080822    ; 05118: v_add_nc_u32_e32 v4, s34, v4
    dd 0xbf870091    ; 0511c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020831    ; 05120: v_mad_nc_u64_u32 v[4:5], s49, v4, 0
    dd 0xd6520004, 0x04010504    ; 05128: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 05130: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 05134: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 05140: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05144: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806ac    ; 05148: v_or_b32_e32 v4, 44, v3
    dd 0xbe80007e    ; 0514c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 05150: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 05154: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 05158: s_cbranch_execz 12
    dd 0xdbfc5ac0, 0x06000002    ; 0515c: ds_load_b128 v[6:9], v2 offset:23232
    dd 0x4a080822    ; 05164: v_add_nc_u32_e32 v4, s34, v4
    dd 0xbf870091    ; 05168: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020831    ; 0516c: v_mad_nc_u64_u32 v[4:5], s49, v4, 0
    dd 0xd6520004, 0x04010504    ; 05174: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 0517c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 05180: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 0518c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05190: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806b0    ; 05194: v_or_b32_e32 v4, 48, v3
    dd 0xbe80007e    ; 05198: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 0519c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 051a0: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 051a4: s_cbranch_execz 12
    dd 0xdbfc6300, 0x06000002    ; 051a8: ds_load_b128 v[6:9], v2 offset:25344
    dd 0x4a080822    ; 051b0: v_add_nc_u32_e32 v4, s34, v4
    dd 0xbf870091    ; 051b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020831    ; 051b8: v_mad_nc_u64_u32 v[4:5], s49, v4, 0
    dd 0xd6520004, 0x04010504    ; 051c0: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 051c8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 051cc: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 051d8: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 051dc: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806b4    ; 051e0: v_or_b32_e32 v4, 52, v3
    dd 0xbe80007e    ; 051e4: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 051e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 051ec: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 051f0: s_cbranch_execz 12
    dd 0xdbfc6b40, 0x06000002    ; 051f4: ds_load_b128 v[6:9], v2 offset:27456
    dd 0x4a080822    ; 051fc: v_add_nc_u32_e32 v4, s34, v4
    dd 0xbf870091    ; 05200: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020831    ; 05204: v_mad_nc_u64_u32 v[4:5], s49, v4, 0
    dd 0xd6520004, 0x04010504    ; 0520c: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 05214: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 05218: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 05224: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05228: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380806b8    ; 0522c: v_or_b32_e32 v4, 56, v3
    dd 0xbe80007e    ; 05230: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 05234: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 05238: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 0523c: s_cbranch_execz 12
    dd 0xdbfc7380, 0x06000002    ; 05240: ds_load_b128 v[6:9], v2 offset:29568
    dd 0x4a080822    ; 05248: v_add_nc_u32_e32 v4, s34, v4
    dd 0xbf870091    ; 0524c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x02020831    ; 05250: v_mad_nc_u64_u32 v[4:5], s49, v4, 0
    dd 0xd6520004, 0x04010504    ; 05258: v_lshl_add_u64 v[4:5], v[4:5], 2, v[0:1]
    dd 0xbfc60000    ; 05260: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x00000004    ; 05264: global_store_b128 v[4:5], v[6:9], off
    dd 0xbfc50000    ; 05270: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05274: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380606bc    ; 05278: v_or_b32_e32 v3, 60, v3
    dd 0xbe80007e    ; 0527c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 05280: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 05284: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5009a    ; 05288: s_cbranch_execz 154
    dd 0xdbfc7bc0, 0x04000002    ; 0528c: ds_load_b128 v[4:7], v2 offset:31680
    dd 0x4a040622    ; 05294: v_add_nc_u32_e32 v2, s34, v3
    dd 0xbf870091    ; 05298: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0002, 0x02020431    ; 0529c: v_mad_nc_u64_u32 v[2:3], s49, v2, 0
    dd 0xd6520000, 0x04010502    ; 052a4: v_lshl_add_u64 v[0:1], v[2:3], 2, v[0:1]
    dd 0xbfc60000    ; 052ac: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000000    ; 052b0: global_store_b128 v[0:1], v[4:7], off
    dd 0xbfb60003    ; 052bc: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 052c0: s_endpgm
    dd 0xbf870001    ; 052c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 052c8: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 052cc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 052d0: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 052dc: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1faf6    ; 052e0: s_cbranch_scc0 64246
    dd 0xbf870001    ; 052e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 052e8: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 052ec: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 052f0: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 052fc: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2faf0    ; 05300: s_cbranch_scc1 64240
    dd 0xbfa0faf4    ; 05304: s_branch 64244
    dd 0xbf870001    ; 05308: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 0530c: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 05310: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05314: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 05320: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1fb02    ; 05324: s_cbranch_scc0 64258
    dd 0xbf870001    ; 05328: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 0532c: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 05330: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05334: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 05340: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2fafc    ; 05344: s_cbranch_scc1 64252
    dd 0xbfa0fb00    ; 05348: s_branch 64256
    dd 0xbf870001    ; 0534c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 05350: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 05354: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05358: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 05364: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1fb0e    ; 05368: s_cbranch_scc0 64270
    dd 0xbf870001    ; 0536c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 05370: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 05374: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05378: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 05384: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2fb08    ; 05388: s_cbranch_scc1 64264
    dd 0xbfa0fb0c    ; 0538c: s_branch 64268
    dd 0xbf870001    ; 05390: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 05394: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 05398: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0539c: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 053a8: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1fb1a    ; 053ac: s_cbranch_scc0 64282
    dd 0xbf870001    ; 053b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 053b4: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 053b8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 053bc: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 053c8: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2fb14    ; 053cc: s_cbranch_scc1 64276
    dd 0xbfa0fb18    ; 053d0: s_branch 64280
    dd 0xbf870001    ; 053d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 053d8: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 053dc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 053e0: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 053ec: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1fb26    ; 053f0: s_cbranch_scc0 64294
    dd 0xbf870001    ; 053f4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 053f8: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 053fc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05400: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 0540c: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2fb20    ; 05410: s_cbranch_scc1 64288
    dd 0xbfa0fb24    ; 05414: s_branch 64292
    dd 0xbf870001    ; 05418: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 0541c: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 05420: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05424: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 05430: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1fb32    ; 05434: s_cbranch_scc0 64306
    dd 0xbf870001    ; 05438: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 0543c: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 05440: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05444: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 05450: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2fb2c    ; 05454: s_cbranch_scc1 64300
    dd 0xbfa0fb30    ; 05458: s_branch 64304
    dd 0xbf870001    ; 0545c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 05460: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 05464: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05468: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 05474: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1fb3e    ; 05478: s_cbranch_scc0 64318
    dd 0xbf870001    ; 0547c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 05480: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 05484: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05488: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 05494: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2fb38    ; 05498: s_cbranch_scc1 64312
    dd 0xbfa0fb3c    ; 0549c: s_branch 64316
    dd 0xbf870001    ; 054a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5010110c    ; 054a4: v_add_nc_u64_e32 v[8:9], v[12:13], v[8:9]
    dd 0xbfc60000    ; 054a8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000008    ; 054ac: global_store_b128 v[8:9], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e03    ; 054b8: s_and_b32 s0, s3, exec_lo
    dd 0xbfa1fb4a    ; 054bc: s_cbranch_scc0 64330
    dd 0xbf870001    ; 054c0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x500c0d0c    ; 054c4: v_add_nc_u64_e32 v[6:7], v[12:13], v[6:7]
    dd 0xbfc60000    ; 054c8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000006    ; 054cc: global_store_b128 v[6:7], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e02    ; 054d8: s_and_b32 s0, s2, exec_lo
    dd 0xbfa10005    ; 054dc: s_cbranch_scc0 5
    dd 0x5008090c    ; 054e0: v_add_nc_u64_e32 v[4:5], v[12:13], v[4:5]
    dd 0xbfc60000    ; 054e4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000004    ; 054e8: global_store_b128 v[4:5], v[0:3], off scope:SCOPE_SYS
    dd 0xbfb60003    ; 054f4: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 054f8: s_endpgm
    dd 0xbf870001    ; 054fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 05500: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 05504: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05508: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e03    ; 05514: s_and_b32 s5, s3, exec_lo
    dd 0xbfa1fd3e    ; 05518: s_cbranch_scc0 64830
    dd 0xbf870001    ; 0551c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 05520: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 05524: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05528: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e02    ; 05534: s_and_b32 s5, s2, exec_lo
    dd 0xbfa2fd38    ; 05538: s_cbranch_scc1 64824
    dd 0xbfa0fd3c    ; 0553c: s_branch 64828
    dd 0xbf870001    ; 05540: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 05544: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 05548: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0554c: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e03    ; 05558: s_and_b32 s5, s3, exec_lo
    dd 0xbfa1fd50    ; 0555c: s_cbranch_scc0 64848
    dd 0xbf870001    ; 05560: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 05564: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 05568: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0556c: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e02    ; 05578: s_and_b32 s5, s2, exec_lo
    dd 0xbfa2fd4a    ; 0557c: s_cbranch_scc1 64842
    dd 0xbfa0fd4e    ; 05580: s_branch 64846
    dd 0xbf870001    ; 05584: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 05588: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 0558c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05590: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e03    ; 0559c: s_and_b32 s5, s3, exec_lo
    dd 0xbfa1fd62    ; 055a0: s_cbranch_scc0 64866
    dd 0xbf870001    ; 055a4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 055a8: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 055ac: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 055b0: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e02    ; 055bc: s_and_b32 s5, s2, exec_lo
    dd 0xbfa2fd5c    ; 055c0: s_cbranch_scc1 64860
    dd 0xbfa0fd60    ; 055c4: s_branch 64864
    dd 0xbf870001    ; 055c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 055cc: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 055d0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 055d4: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e03    ; 055e0: s_and_b32 s5, s3, exec_lo
    dd 0xbfa1fd74    ; 055e4: s_cbranch_scc0 64884
    dd 0xbf870001    ; 055e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 055ec: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 055f0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 055f4: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e02    ; 05600: s_and_b32 s5, s2, exec_lo
    dd 0xbfa2fd6e    ; 05604: s_cbranch_scc1 64878
    dd 0xbfa0fd72    ; 05608: s_branch 64882
    dd 0xbf870001    ; 0560c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 05610: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 05614: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05618: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e03    ; 05624: s_and_b32 s5, s3, exec_lo
    dd 0xbfa1fd86    ; 05628: s_cbranch_scc0 64902
    dd 0xbf870001    ; 0562c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 05630: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 05634: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05638: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e02    ; 05644: s_and_b32 s5, s2, exec_lo
    dd 0xbfa2fd80    ; 05648: s_cbranch_scc1 64896
    dd 0xbfa0fd84    ; 0564c: s_branch 64900
    dd 0xbf870001    ; 05650: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 05654: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 05658: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0565c: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e03    ; 05668: s_and_b32 s5, s3, exec_lo
    dd 0xbfa1fd98    ; 0566c: s_cbranch_scc0 64920
    dd 0xbf870001    ; 05670: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 05674: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 05678: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0567c: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e02    ; 05688: s_and_b32 s5, s2, exec_lo
    dd 0xbfa2fd92    ; 0568c: s_cbranch_scc1 64914
    dd 0xbfa0fd96    ; 05690: s_branch 64918
    dd 0xbf870001    ; 05694: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 05698: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 0569c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 056a0: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e03    ; 056ac: s_and_b32 s5, s3, exec_lo
    dd 0xbfa1fdaa    ; 056b0: s_cbranch_scc0 64938
    dd 0xbf870001    ; 056b4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 056b8: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 056bc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 056c0: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e02    ; 056cc: s_and_b32 s5, s2, exec_lo
    dd 0xbfa2fda4    ; 056d0: s_cbranch_scc1 64932
    dd 0xbfa0fda8    ; 056d4: s_branch 64936
    dd 0xbf870001    ; 056d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5010110c    ; 056dc: v_add_nc_u64_e32 v[8:9], v[12:13], v[8:9]
    dd 0xbfc60000    ; 056e0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000008    ; 056e4: global_store_b128 v[8:9], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e03    ; 056f0: s_and_b32 s0, s3, exec_lo
    dd 0xbfa1fdbc    ; 056f4: s_cbranch_scc0 64956
    dd 0xbf870001    ; 056f8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x500c0d0c    ; 056fc: v_add_nc_u64_e32 v[6:7], v[12:13], v[6:7]
    dd 0xbfc60000    ; 05700: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000006    ; 05704: global_store_b128 v[6:7], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e02    ; 05710: s_and_b32 s0, s2, exec_lo
    dd 0xbfa2fdb6    ; 05714: s_cbranch_scc1 64950
    dd 0xbfa0fdba    ; 05718: s_branch 64954
