; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; MXFP8 GEMM 64 x 64 with the push epilogue, non-temporal stores.
; LDS 111936 B, kernarg 216 B, code 14016 B.
bits 64

    db 0x40, 0xb5, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0xd8, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xe0, 0x06, 0x00, 0x00
    db 0x15, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xb980081a, 0x00000002    ; 0001c: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_SCHED_MODE, 0, 2), 2
    dd 0xbf850004    ; 00024: s_clause 0x4
    dd 0xf4108900, 0xf8000000    ; 00028: s_load_b512 s[36:51], s[0:1], 0x0 nv
    dd 0xf4108d00, 0xf8000040    ; 00030: s_load_b512 s[52:67], s[0:1], 0x40 nv
    dd 0xf4108100, 0xf8000080    ; 00038: s_load_b512 s[4:19], s[0:1], 0x80 nv
    dd 0xf4103300, 0xf80000d0    ; 00040: s_load_b64 s[76:77], s[0:1], 0xd0 nv
    dd 0xf4104700, 0xf80000c0    ; 00048: s_load_b128 s[28:31], s[0:1], 0xc0 nv
    dd 0xbece0080    ; 00050: s_mov_b32 s78, 0
    dd 0xbfc70000    ; 00054: s_wait_kmcnt 0x0
    dd 0xbf04812e    ; 00058: s_cmp_lt_i32 s46, 1
    dd 0x980080c1    ; 0005c: s_cselect_b32 s0, -1, 0
    dd 0x8101c332    ; 00060: s_add_co_i32 s1, s50, -3
    dd 0xbf8704a9    ; 00064: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xbf0ac201    ; 00068: s_cmp_lt_u32 s1, -2
    dd 0x980180c1    ; 0006c: s_cselect_b32 s1, -1, 0
    dd 0x8c000100    ; 00070: s_or_b32 s0, s0, s1
    dd 0xbf02813e    ; 00074: s_cmp_gt_i32 s62, 1
    dd 0x980180c1    ; 00078: s_cselect_b32 s1, -1, 0
    dd 0x8102ff30, 0xffffebff    ; 0007c: s_add_co_i32 s2, s48, 0xffffebff
    dd 0x8c000001    ; 00084: s_or_b32 s0, s1, s0
    dd 0xbf0aff02, 0xffffeeff    ; 00088: s_cmp_lt_u32 s2, 0xffffeeff
    dd 0x980180c1    ; 00090: s_cselect_b32 s1, -1, 0
    dd 0x8b02ff30, 0x000000ff    ; 00094: s_and_b32 s2, s48, 0xff
    dd 0x8b03bf2f    ; 0009c: s_and_b32 s3, s47, 63
    dd 0x8c000100    ; 000a0: s_or_b32 s0, s0, s1
    dd 0x8c010203    ; 000a4: s_or_b32 s1, s3, s2
    dd 0x980180c1    ; 000a8: s_cselect_b32 s1, -1, 0
    dd 0xbf870499    ; 000ac: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000100    ; 000b0: s_or_b32 s0, s0, s1
    dd 0x8b6a007e    ; 000b4: s_and_b32 vcc_lo, exec_lo, s0
    dd 0xbfa40d23    ; 000b8: s_cbranch_vccnz 3363
    dd 0x8100bf2e    ; 000bc: s_add_co_i32 s0, s46, 63
    dd 0x8501862f    ; 000c0: s_lshr_b32 s1, s47, 6
    dd 0x8b028f72    ; 000c4: s_and_b32 s2, ttmp6, 15
    dd 0x9303ff72, 0x0004000c    ; 000c8: s_bfe_u32 s3, ttmp6, 0x4000c
    dd 0xb894199c    ; 000d0: s_getreg_b32 s20, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x85008600    ; 000d4: s_lshr_b32 s0, s0, 6
    dd 0x81038103    ; 000d8: s_add_co_i32 s3, s3, 1
    dd 0x96000001    ; 000dc: s_mul_i32 s0, s1, s0
    dd 0x96030375    ; 000e0: s_mul_i32 s3, ttmp9, s3
    dd 0x7ea00500    ; 000e4: v_readfirstlane_b32 s80, v0
    dd 0x81020302    ; 000e8: s_add_co_i32 s2, s2, s3
    dd 0xbf068014    ; 000ec: s_cmp_eq_u32 s20, 0
    dd 0x98020275    ; 000f0: s_cselect_b32 s2, ttmp9, s2
    dd 0xbf0a8232    ; 000f4: s_cmp_lt_u32 s50, 2
    dd 0xbfa2001a    ; 000f8: s_cbranch_scc1 26
    dd 0xbe836500    ; 000fc: s_cvt_f32_u32 s3, s0
    dd 0x81940080    ; 00100: s_sub_co_i32 s20, 0, s0
    dd 0xbf87029a    ; 00104: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd6840003, 0x02010003    ; 00108: v_s_rcp_f32 s3, s3
    dd 0xa203ff03, 0x4f7ffffe    ; 00110: s_mul_f32 s3, s3, 0x4f7ffffe
    dd 0xbf87059b    ; 00118: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe836703    ; 0011c: s_cvt_u32_f32 s3, s3
    dd 0x96140314    ; 00120: s_mul_i32 s20, s20, s3
    dd 0xbf870499    ; 00124: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96941403    ; 00128: s_mul_hi_u32 s20, s3, s20
    dd 0x81031403    ; 0012c: s_add_co_i32 s3, s3, s20
    dd 0xbf870499    ; 00130: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96830302    ; 00134: s_mul_hi_u32 s3, s2, s3
    dd 0x96140003    ; 00138: s_mul_i32 s20, s3, s0
    dd 0x81158103    ; 0013c: s_add_co_i32 s21, s3, 1
    dd 0x81941402    ; 00140: s_sub_co_i32 s20, s2, s20
    dd 0xbf870009    ; 00144: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81960014    ; 00148: s_sub_co_i32 s22, s20, s0
    dd 0xbf090014    ; 0014c: s_cmp_ge_u32 s20, s0
    dd 0x98030315    ; 00150: s_cselect_b32 s3, s21, s3
    dd 0x98141416    ; 00154: s_cselect_b32 s20, s22, s20
    dd 0x81158103    ; 00158: s_add_co_i32 s21, s3, 1
    dd 0xbf090014    ; 0015c: s_cmp_ge_u32 s20, s0
    dd 0x984e0315    ; 00160: s_cselect_b32 s78, s21, s3
    dd 0x85148550    ; 00164: s_lshr_b32 s20, s80, 5
    dd 0x9603004e    ; 00168: s_mul_i32 s3, s78, s0
    dd 0xbe956501    ; 0016c: s_cvt_f32_u32 s21, s1
    dd 0xbecf0080    ; 00170: s_mov_b32 s79, 0
    dd 0x81960180    ; 00174: s_sub_co_i32 s22, 0, s1
    dd 0xbe800081    ; 00178: s_mov_b32 s0, 1
    dd 0xd6840015, 0x02010015    ; 0017c: v_s_rcp_f32 s21, s21
    dd 0x81820302    ; 00184: s_sub_co_i32 s2, s2, s3
    dd 0xbf870595    ; 00188: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa203ff15, 0x4f7ffffe    ; 0018c: s_mul_f32 s3, s21, 0x4f7ffffe
    dd 0xbe836703    ; 00194: s_cvt_u32_f32 s3, s3
    dd 0xbf87049b    ; 00198: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96160316    ; 0019c: s_mul_i32 s22, s22, s3
    dd 0x96951603    ; 001a0: s_mul_hi_u32 s21, s3, s22
    dd 0xbf870499    ; 001a4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81031503    ; 001a8: s_add_co_i32 s3, s3, s21
    dd 0x96830302    ; 001ac: s_mul_hi_u32 s3, s2, s3
    dd 0xbf8704b9    ; 001b0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x96150103    ; 001b4: s_mul_i32 s21, s3, s1
    dd 0x81168103    ; 001b8: s_add_co_i32 s22, s3, 1
    dd 0x81951502    ; 001bc: s_sub_co_i32 s21, s2, s21
    dd 0x81970115    ; 001c0: s_sub_co_i32 s23, s21, s1
    dd 0xbf090115    ; 001c4: s_cmp_ge_u32 s21, s1
    dd 0x98030316    ; 001c8: s_cselect_b32 s3, s22, s3
    dd 0x98151517    ; 001cc: s_cselect_b32 s21, s23, s21
    dd 0x81168103    ; 001d0: s_add_co_i32 s22, s3, 1
    dd 0xbf090115    ; 001d4: s_cmp_ge_u32 s21, s1
    dd 0x98030316    ; 001d8: s_cselect_b32 s3, s22, s3
    dd 0xbf8704b9    ; 001dc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x96010103    ; 001e0: s_mul_i32 s1, s3, s1
    dd 0x84228603    ; 001e4: s_lshl_b32 s34, s3, 6
    dd 0x81810102    ; 001e8: s_sub_co_i32 s1, s2, s1
    dd 0x84328601    ; 001ec: s_lshl_b32 s50, s1, 6
    dd 0xbf06803f    ; 001f0: s_cmp_eq_u32 s63, 0
    dd 0x98193f30    ; 001f4: s_cselect_b32 s25, s48, s63
    dd 0x85498530    ; 001f8: s_lshr_b32 s73, s48, 5
    dd 0x8a81222e    ; 001fc: s_max_u32 s1, s46, s34
    dd 0xbf8704d9    ; 00200: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x81a12201    ; 00204: s_sub_co_i32 s33, s1, s34
    dd 0xbf068014    ; 00208: s_cmp_eq_u32 s20, 0
    dd 0x980180c1    ; 0020c: s_cselect_b32 s1, -1, 0
    dd 0xbf08222e    ; 00210: s_cmp_gt_u32 s46, s34
    dd 0x984180c1    ; 00214: s_cselect_b32 s65, -1, 0
    dd 0x8b014101    ; 00218: s_and_b32 s1, s1, s65
    dd 0xbf870009    ; 0021c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b017e01    ; 00220: s_and_b32 s1, s1, exec_lo
    dd 0xbfa1001e    ; 00224: s_cbranch_scc0 30
    dd 0xaa824e36    ; 00228: s_mul_u64 s[2:3], s[54:55], s[78:79]
    dd 0x85168519    ; 0022c: s_lshr_b32 s22, s25, 5
    dd 0xbe8100ff, 0x00018c00    ; 00230: s_mov_b32 s1, 0x18c00
    dd 0x84459049    ; 00238: s_lshl_b32 s69, s73, 16
    dd 0x84469021    ; 0023c: s_lshl_b32 s70, s33, 16
    dd 0xbeca00ff, 0x00010000    ; 00240: s_mov_b32 s74, 0x10000
    dd 0xbec800c0    ; 00248: s_mov_b32 s72, 64
    dd 0xbec700ff, 0x00a00000    ; 0024c: s_mov_b32 s71, 0xa00000
    dd 0xbec400ff, 0x00200000    ; 00254: s_mov_b32 s68, 0x200000
    dd 0xbea3004f    ; 0025c: s_mov_b32 s35, s79
    dd 0xbe97004f    ; 00260: s_mov_b32 s23, s79
    dd 0xbecb004f    ; 00264: s_mov_b32 s75, s79
    dd 0xaa9a2216    ; 00268: s_mul_u64 s[26:27], s[22:23], s[34:35]
    dd 0xbec90016    ; 0026c: s_mov_b32 s73, s22
    dd 0xa996261a    ; 00270: s_add_nc_u64 s[22:23], s[26:27], s[38:39]
    dd 0xbf870499    ; 00274: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xa9820216    ; 00278: s_add_nc_u64 s[2:3], s[22:23], s[2:3]
    dd 0x8b03ff03, 0x01ffffff    ; 0027c: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbf870499    ; 00284: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe83129f    ; 00288: s_bitset1_b32 s3, 31
    dd 0xd0710001, 0x7c000000, 0x7c7c4400    ; 0028c: tensor_load_to_lds s[0:3], s[68:75]
    dd 0x7e000000    ; 00298: v_nop
    dd 0xbfa00021    ; 0029c: s_branch 33
    dd 0xbec80082    ; 002a0: s_mov_b32 s72, 2
    dd 0xbf078214    ; 002a4: s_cmp_lg_u32 s20, 2
    dd 0xbfa2001e    ; 002a8: s_cbranch_scc1 30
    dd 0x84459049    ; 002ac: s_lshl_b32 s69, s73, 16
    dd 0xbecb0080    ; 002b0: s_mov_b32 s75, 0
    dd 0xbeca00ff, 0x00010000    ; 002b4: s_mov_b32 s74, 0x10000
    dd 0xbec700ff, 0x00a00000    ; 002bc: s_mov_b32 s71, 0xa00000
    dd 0xbec600ff, 0x00020000    ; 002c4: s_mov_b32 s70, 0x20000
    dd 0xbec400ff, 0x00200000    ; 002cc: s_mov_b32 s68, 0x200000
    dd 0xaa824e3a    ; 002d4: s_mul_u64 s[2:3], s[58:59], s[78:79]
    dd 0x85168532    ; 002d8: s_lshr_b32 s22, s50, 5
    dd 0xbe8100ff, 0x0001b400    ; 002dc: s_mov_b32 s1, 0x1b400
    dd 0xbe9a0049    ; 002e4: s_mov_b32 s26, s73
    dd 0xbe97004b    ; 002e8: s_mov_b32 s23, s75
    dd 0xbe9b004b    ; 002ec: s_mov_b32 s27, s75
    dd 0xbf870499    ; 002f0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xaa961a16    ; 002f4: s_mul_u64 s[22:23], s[22:23], s[26:27]
    dd 0xa9821602    ; 002f8: s_add_nc_u64 s[2:3], s[2:3], s[22:23]
    dd 0xbf870499    ; 002fc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xa9822a02    ; 00300: s_add_nc_u64 s[2:3], s[2:3], s[42:43]
    dd 0x8b03ff03, 0x01ffffff    ; 00304: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbf870499    ; 0030c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe83129f    ; 00310: s_bitset1_b32 s3, 31
    dd 0xd0710001, 0x7c100000, 0x7c7c4400    ; 00314: tensor_load_to_lds s[0:3], s[68:75] th:TH_LOAD_NT
    dd 0x7e000000    ; 00320: v_nop
    dd 0x8b2b8114    ; 00324: s_and_b32 s43, s20, 1
    dd 0xaa824e34    ; 00328: s_mul_u64 s[2:3], s[52:53], s[78:79]
    dd 0xbe9b0080    ; 0032c: s_mov_b32 s27, 0
    dd 0xaa964e38    ; 00330: s_mul_u64 s[22:23], s[56:57], s[78:79]
    dd 0x85238432    ; 00334: s_lshr_b32 s35, s50, 4
    dd 0x84398430    ; 00338: s_lshl_b32 s57, s48, 4
    dd 0xbe9800a0    ; 0033c: s_mov_b32 s24, 32
    dd 0xbe9500ff, 0x01000000    ; 00340: s_mov_b32 s21, 0x1000000
    dd 0xbe9400ff, 0x07700000    ; 00348: s_mov_b32 s20, 0x7700000
    dd 0x8444852b    ; 00350: s_lshl_b32 s68, s43, 5
    dd 0x8427812b    ; 00354: s_lshl_b32 s39, s43, 1
    dd 0x962aff2b, 0x00002200    ; 00358: s_mul_i32 s42, s43, 0x2200
    dd 0x8c1a4422    ; 00360: s_or_b32 s26, s34, s68
    dd 0xbe800019    ; 00364: s_mov_b32 s0, s25
    dd 0xbe81001b    ; 00368: s_mov_b32 s1, s27
    dd 0xbea60039    ; 0036c: s_mov_b32 s38, s57
    dd 0xaa801a00    ; 00370: s_mul_u64 s[0:1], s[0:1], s[26:27]
    dd 0x8c1a2723    ; 00374: s_or_b32 s26, s35, s39
    dd 0xbf0ac050    ; 00378: s_cmp_lt_u32 s80, 64
    dd 0xbea7001b    ; 0037c: s_mov_b32 s39, s27
    dd 0x982380c1    ; 00380: s_cselect_b32 s35, -1, 0
    dd 0xaaa6261a    ; 00384: s_mul_u64 s[38:39], s[26:27], s[38:39]
    dd 0xbe9a00ff, 0x00010000    ; 00388: s_mov_b32 s26, 0x10000
    dd 0xbf0aff50, 0x00000080    ; 00390: s_cmp_lt_u32 s80, 0x80
    dd 0xa9a42400    ; 00398: s_add_nc_u64 s[36:37], s[0:1], s[36:37]
    dd 0x984580c1    ; 0039c: s_cselect_b32 s69, -1, 0
    dd 0x84018d2b    ; 003a0: s_lshl_b32 s1, s43, 13
    dd 0xbf084421    ; 003a4: s_cmp_gt_u32 s33, s68
    dd 0xa9be0224    ; 003a8: s_add_nc_u64 s[62:63], s[36:37], s[2:3]
    dd 0xa9822826    ; 003ac: s_add_nc_u64 s[2:3], s[38:39], s[40:41]
    dd 0x984680c1    ; 003b0: s_cselect_b32 s70, -1, 0
    dd 0x8c25ff2a, 0x0000c000    ; 003b4: s_or_b32 s37, s42, 0xc000
    dd 0x81804421    ; 003bc: s_sub_co_i32 s0, s33, s68
    dd 0xa9c21602    ; 003c0: s_add_nc_u64 s[66:67], s[2:3], s[22:23]
    dd 0x84169000    ; 003c4: s_lshl_b32 s22, s0, 16
    dd 0xbf08bf50    ; 003c8: s_cmp_gt_u32 s80, 63
    dd 0xbe970015    ; 003cc: s_mov_b32 s23, s21
    dd 0xbfa2000f    ; 003d0: s_cbranch_scc1 15
    dd 0x8b007e46    ; 003d4: s_and_b32 s0, s70, exec_lo
    dd 0xbfa10023    ; 003d8: s_cbranch_scc0 35
    dd 0x8b00ff3f, 0x01ffffff    ; 003dc: s_and_b32 s0, s63, 0x1ffffff
    dd 0xbea40081    ; 003e4: s_mov_b32 s36, 1
    dd 0x8c27ff00, 0x80000000    ; 003e8: s_or_b32 s39, s0, 0x80000000
    dd 0xbea6003e    ; 003f0: s_mov_b32 s38, s62
    dd 0x7e000000    ; 003f4: v_nop
    dd 0xbfcb000a    ; 003f8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1424    ; 003fc: tensor_load_to_lds s[36:39], s[20:27]
    dd 0x7e000000    ; 00408: v_nop
    dd 0xbfa00016    ; 0040c: s_branch 22
    dd 0x8b007e45    ; 00410: s_and_b32 s0, s69, exec_lo
    dd 0xbfa10014    ; 00414: s_cbranch_scc0 20
    dd 0x8b03ff43, 0x01ffffff    ; 00418: s_and_b32 s3, s67, 0x1ffffff
    dd 0xbe800081    ; 00420: s_mov_b32 s0, 1
    dd 0xbebb0080    ; 00424: s_mov_b32 s59, 0
    dd 0xbeba00ff, 0x00010000    ; 00428: s_mov_b32 s58, 0x10000
    dd 0xbeb80082    ; 00430: s_mov_b32 s56, 2
    dd 0xbeb600ff, 0x00020000    ; 00434: s_mov_b32 s54, 0x20000
    dd 0xbeb50488    ; 0043c: s_brev_b32 s53, 8
    dd 0xbeb400ff, 0x00200000    ; 00440: s_mov_b32 s52, 0x200000
    dd 0xbe820042    ; 00448: s_mov_b32 s2, s66
    dd 0xbe83129f    ; 0044c: s_bitset1_b32 s3, 31
    dd 0xbeb70035    ; 00450: s_mov_b32 s55, s53
    dd 0xbfcb000a    ; 00454: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c3400    ; 00458: tensor_load_to_lds s[0:3], s[52:59] th:TH_LOAD_NT
    dd 0x7e000000    ; 00464: v_nop
    dd 0x8b6a237e    ; 00468: s_and_b32 vcc_lo, exec_lo, s35
    dd 0xbfa30013    ; 0046c: s_cbranch_vccz 19
    dd 0x8b007e46    ; 00470: s_and_b32 s0, s70, exec_lo
    dd 0xbea80081    ; 00474: s_mov_b32 s40, 1
    dd 0xbfa1002a    ; 00478: s_cbranch_scc0 42
    dd 0x8129ff2a, 0x00010400    ; 0047c: s_add_co_i32 s41, s42, 0x10400
    dd 0xa9aaff3e, 0x00000100    ; 00484: s_add_nc_u64 s[42:43], s[62:63], 0x100
    dd 0xbf870499    ; 0048c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b00ff2b, 0x01ffffff    ; 00490: s_and_b32 s0, s43, 0x1ffffff
    dd 0x8c2bff00, 0x80000000    ; 00498: s_or_b32 s43, s0, 0x80000000
    dd 0x7e000000    ; 004a0: v_nop
    dd 0xbfcb000a    ; 004a4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1428    ; 004a8: tensor_load_to_lds s[40:43], s[20:27]
    dd 0x7e000000    ; 004b4: v_nop
    dd 0xbfa0001a    ; 004b8: s_branch 26
    dd 0x8b007e45    ; 004bc: s_and_b32 s0, s69, exec_lo
    dd 0xbea80081    ; 004c0: s_mov_b32 s40, 1
    dd 0xbfa10017    ; 004c4: s_cbranch_scc0 23
    dd 0x8c29ff01, 0x00004000    ; 004c8: s_or_b32 s41, s1, 0x4000
    dd 0xa9aaff42, 0x00001000    ; 004d0: s_add_nc_u64 s[42:43], s[66:67], 0x1000
    dd 0xbebb0080    ; 004d8: s_mov_b32 s59, 0
    dd 0xbeba00ff, 0x00010000    ; 004dc: s_mov_b32 s58, 0x10000
    dd 0xbeb80082    ; 004e4: s_mov_b32 s56, 2
    dd 0xbeb600ff, 0x00020000    ; 004e8: s_mov_b32 s54, 0x20000
    dd 0xbeb50488    ; 004f0: s_brev_b32 s53, 8
    dd 0xbeb400ff, 0x00200000    ; 004f4: s_mov_b32 s52, 0x200000
    dd 0x8b00ff2b, 0x01ffffff    ; 004fc: s_and_b32 s0, s43, 0x1ffffff
    dd 0xbeb70035    ; 00504: s_mov_b32 s55, s53
    dd 0x8c2bff00, 0x80000000    ; 00508: s_or_b32 s43, s0, 0x80000000
    dd 0xbfcb000a    ; 00510: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c3428    ; 00514: tensor_load_to_lds s[40:43], s[52:59] th:TH_LOAD_NT
    dd 0x7e000000    ; 00520: v_nop
    dd 0xbfcb0001    ; 00524: s_wait_tensorcnt 0x1
    dd 0x36ee009f    ; 00528: v_and_b32_e32 v119, 31, v0
    dd 0x36ec008f    ; 0052c: v_and_b32_e32 v118, 15, v0
    dd 0xcf212080, 0x00000090, 0x7540006a    ; 00530: v_dual_mov_b32 v106, 0 :: v_dual_bitop2_b32 v117, 16, v0 bitop3:0x40
    dd 0xca100080, 0x6b6c0080    ; 0053c: v_dual_mov_b32 v107, 0 :: v_dual_mov_b32 v108, 0
    dd 0xca100080, 0x6d6e0080    ; 00544: v_dual_mov_b32 v109, 0 :: v_dual_mov_b32 v110, 0
    dd 0xca100080, 0x6f700080    ; 0054c: v_dual_mov_b32 v111, 0 :: v_dual_mov_b32 v112, 0
    dd 0xca100080, 0x71620080    ; 00554: v_dual_mov_b32 v113, 0 :: v_dual_mov_b32 v98, 0
    dd 0xca100080, 0x63640080    ; 0055c: v_dual_mov_b32 v99, 0 :: v_dual_mov_b32 v100, 0
    dd 0xca100080, 0x65660080    ; 00564: v_dual_mov_b32 v101, 0 :: v_dual_mov_b32 v102, 0
    dd 0xca100080, 0x67680080    ; 0056c: v_dual_mov_b32 v103, 0 :: v_dual_mov_b32 v104, 0
    dd 0xca100080, 0x695a0080    ; 00574: v_dual_mov_b32 v105, 0 :: v_dual_mov_b32 v90, 0
    dd 0xca100080, 0x5b5c0080    ; 0057c: v_dual_mov_b32 v91, 0 :: v_dual_mov_b32 v92, 0
    dd 0xca100080, 0x5d5e0080    ; 00584: v_dual_mov_b32 v93, 0 :: v_dual_mov_b32 v94, 0
    dd 0xca100080, 0x5f600080    ; 0058c: v_dual_mov_b32 v95, 0 :: v_dual_mov_b32 v96, 0
    dd 0x7ec20280    ; 00594: v_mov_b32_e32 v97, 0
    dd 0x85008830    ; 00598: s_lshr_b32 s0, s48, 8
    dd 0x7ea40280    ; 0059c: v_mov_b32_e32 v82, 0
    dd 0x85248650    ; 005a0: s_lshr_b32 s36, s80, 6
    dd 0x7ea60280    ; 005a4: v_mov_b32_e32 v83, 0
    dd 0xb00200a0    ; 005a8: s_movk_i32 s2, 0xa0
    dd 0x7ea80280    ; 005ac: v_mov_b32_e32 v84, 0
    dd 0xbeb80082    ; 005b0: s_mov_b32 s56, 2
    dd 0x7eaa0280    ; 005b4: v_mov_b32_e32 v85, 0
    dd 0xbe830080    ; 005b8: s_mov_b32 s3, 0
    dd 0xca100080, 0x56560080    ; 005bc: v_dual_mov_b32 v86, 0 :: v_dual_mov_b32 v87, 0
    dd 0xbeba00ff, 0x00010000    ; 005c4: s_mov_b32 s58, 0x10000
    dd 0x7eb00280    ; 005cc: v_mov_b32_e32 v88, 0
    dd 0xbeb600ff, 0x00020000    ; 005d0: s_mov_b32 s54, 0x20000
    dd 0x7eb20280    ; 005d8: v_mov_b32_e32 v89, 0
    dd 0xbeb50488    ; 005dc: s_brev_b32 s53, 8
    dd 0xbe804ec1    ; 005e0: s_barrier_signal -1
    dd 0x38e8ec44    ; 005e4: v_or_b32_e32 v116, s68, v118
    dd 0xbeb400ff, 0x00200000    ; 005e8: s_mov_b32 s52, 0x200000
    dd 0x3002ee84    ; 005f0: v_lshlrev_b32_e32 v1, 4, v119
    dd 0xbeb00080    ; 005f4: s_mov_b32 s48, 0
    dd 0xbec70080    ; 005f8: s_mov_b32 s71, 0
    dd 0xd60b0078, 0x05d5ff74, 0x00000110    ; 005fc: v_mad_u32_u24 v120, v116, 0x110, v117
    dd 0xd60b0079, 0x03fc0574, 0x00018c00    ; 00608: v_mad_u32_u24 v121, v116, s2, 0x18c00
    dd 0x9648ff24, 0x000000a0    ; 00614: s_mul_i32 s72, s36, 0xa0
    dd 0xd656007a, 0x04051a24    ; 0061c: v_lshl_or_b32 v122, s36, 13, v1
    dd 0x8c48ff48, 0x0001b400    ; 00624: s_or_b32 s72, s72, 0x1b400
    dd 0xbe820038    ; 0062c: s_mov_b32 s2, s56
    dd 0xbfa00011    ; 00630: s_branch 17
    dd 0xbfcb0000    ; 00634: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 00638: s_barrier_signal -1
    dd 0xbfc60000    ; 0063c: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202e501, 0xcc330062, 0x058a2522    ; 00640: v_wmma_scale_f32_16x16x128_f8f6f4 v[98:105], v[34:49], v[18:33], v[98:105], v1, v114
    dd 0x81268147    ; 00650: s_add_co_i32 s38, s71, 1
    dd 0xbe820047    ; 00654: s_mov_b32 s2, s71
    dd 0xbf078326    ; 00658: s_cmp_lg_u32 s38, 3
    dd 0x98478026    ; 0065c: s_cselect_b32 s71, s38, 0
    dd 0xbf060030    ; 00660: s_cmp_eq_u32 s48, s0
    dd 0xcc350000, 0x0202e701, 0xcc330052, 0x054a0522    ; 00664: v_wmma_scale_f32_16x16x128_f8f6f4 v[82:89], v[34:49], v[2:17], v[82:89], v1, v115
    dd 0xbfa200ae    ; 00674: s_cbranch_scc1 174
    dd 0xbf94ffff    ; 00678: s_barrier_wait 0xffff
    dd 0x81268230    ; 0067c: s_add_co_i32 s38, s48, 2
    dd 0xbf870009    ; 00680: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf090026    ; 00684: s_cmp_ge_u32 s38, s0
    dd 0xbfa20027    ; 00688: s_cbranch_scc1 39
    dd 0x8b27237e    ; 0068c: s_and_b32 s39, exec_lo, s35
    dd 0xbfa10012    ; 00690: s_cbranch_scc0 18
    dd 0x8b277e46    ; 00694: s_and_b32 s39, s70, exec_lo
    dd 0xbfa10023    ; 00698: s_cbranch_scc0 35
    dd 0x9627ff02, 0x00004400    ; 0069c: s_mul_i32 s39, s2, 0x4400
    dd 0x84028826    ; 006a4: s_lshl_b32 s2, s38, 8
    dd 0x81292527    ; 006a8: s_add_co_i32 s41, s39, s37
    dd 0xa9aa023e    ; 006ac: s_add_nc_u64 s[42:43], s[62:63], s[2:3]
    dd 0xbf870499    ; 006b0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b02ff2b, 0x01ffffff    ; 006b4: s_and_b32 s2, s43, 0x1ffffff
    dd 0x8c2bff02, 0x80000000    ; 006bc: s_or_b32 s43, s2, 0x80000000
    dd 0xbfcb000a    ; 006c4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1428    ; 006c8: tensor_load_to_lds s[40:43], s[20:27]
    dd 0x7e000000    ; 006d4: v_nop
    dd 0xbfa00013    ; 006d8: s_branch 19
    dd 0x8b277e45    ; 006dc: s_and_b32 s39, s69, exec_lo
    dd 0xbfa10011    ; 006e0: s_cbranch_scc0 17
    dd 0x84028e02    ; 006e4: s_lshl_b32 s2, s2, 14
    dd 0xbea70003    ; 006e8: s_mov_b32 s39, s3
    dd 0x8c290102    ; 006ec: s_or_b32 s41, s2, s1
    dd 0x84aa8c26    ; 006f0: s_lshl_b64 s[42:43], s[38:39], 12
    dd 0xbeb70035    ; 006f4: s_mov_b32 s55, s53
    dd 0xa9aa2a42    ; 006f8: s_add_nc_u64 s[42:43], s[66:67], s[42:43]
    dd 0xbebb0003    ; 006fc: s_mov_b32 s59, s3
    dd 0x8b02ff2b, 0x01ffffff    ; 00700: s_and_b32 s2, s43, 0x1ffffff
    dd 0xbf870009    ; 00708: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c2bff02, 0x80000000    ; 0070c: s_or_b32 s43, s2, 0x80000000
    dd 0xbfcb000a    ; 00714: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c3428    ; 00718: tensor_load_to_lds s[40:43], s[52:59] th:TH_LOAD_NT
    dd 0x7e000000    ; 00724: v_nop
    dd 0xbf88ff97    ; 00728: s_wait_alu depctr_vm_vsrc(5)
    dd 0xd635007c, 0x05e1fe47, 0x00004400    ; 0072c: v_mad_u32 v124, s71, 0x4400, v120
    dd 0x84028330    ; 00738: s_lshl_b32 s2, s48, 3
    dd 0xbf88ff83    ; 0073c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd656007d, 0x05e91c47    ; 00740: v_lshl_or_b32 v125, s71, 14, v122
    dd 0x81308130    ; 00748: s_add_co_i32 s48, s48, 1
    dd 0x4a02f202    ; 0074c: v_add_nc_u32_e32 v1, s2, v121
    dd 0x81020248    ; 00750: s_add_co_i32 s2, s72, s2
    dd 0xbf090030    ; 00754: s_cmp_ge_u32 s48, s0
    dd 0xbf880f9f    ; 00758: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x1200007d    ; 0075c: ds_load_b128 v[18:21], v125
    dd 0xdbfcc000, 0x0200007c    ; 00764: ds_load_b128 v[2:5], v124 offset:49152
    dd 0xdbfcd140, 0x2a00007c    ; 0076c: ds_load_b128 v[42:45], v124 offset:53568
    dd 0xdbfc0600, 0x1e00007d    ; 00774: ds_load_b128 v[30:33], v125 offset:1536
    dd 0xdbfc0200, 0x1600007d    ; 0077c: ds_load_b128 v[22:25], v125 offset:512
    dd 0xdbfc0400, 0x1a00007d    ; 00784: ds_load_b128 v[26:29], v125 offset:1024
    dd 0xd8e00a00, 0x38000001    ; 0078c: ds_load_2addr_stride64_b32 v[56:57], v1 offset1:10
    dd 0xdbfcd160, 0x2e00007c    ; 00794: ds_load_b128 v[46:49], v124 offset:53600
    dd 0xdbfcc020, 0x0600007c    ; 0079c: ds_load_b128 v[6:9], v124 offset:49184
    dd 0xdbfcc040, 0x0a00007c    ; 007a4: ds_load_b128 v[10:13], v124 offset:49216
    dd 0xdbfcc060, 0x0e00007c    ; 007ac: ds_load_b128 v[14:17], v124 offset:49248
    dd 0xdbfcd100, 0x2200007c    ; 007b4: ds_load_b128 v[34:37], v124 offset:53504
    dd 0xdbfcd120, 0x2600007c    ; 007bc: ds_load_b128 v[38:41], v124 offset:53536
    dd 0xca200002, 0x7e360284    ; 007c4: v_dual_mov_b32 v126, s2 :: v_dual_add_nc_u32 v55, 4, v1
    dd 0xbf880f9b    ; 007cc: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(6)
    dd 0xd8d80000, 0x0100007e    ; 007d0: ds_load_b32 v1, v126
    dd 0xbfc60000    ; 007d8: s_wait_dscnt 0x0
    dd 0xcc350000, 0x02027101, 0xcc33006a, 0x05aa0512    ; 007dc: v_wmma_scale_f32_16x16x128_f8f6f4 v[106:113], v[18:33], v[2:17], v[106:113], v1, v56
    dd 0xd8d80000, 0x3600007e    ; 007ec: ds_load_b32 v54, v126
    dd 0xdbfc1600, 0x4e00007d    ; 007f4: ds_load_b128 v[78:81], v125 offset:5632
    dd 0xdbfc1000, 0x4200007d    ; 007fc: ds_load_b128 v[66:69], v125 offset:4096
    dd 0xdbfc1400, 0x4a00007d    ; 00804: ds_load_b128 v[74:77], v125 offset:5120
    dd 0xdbfc1200, 0x4600007d    ; 0080c: ds_load_b128 v[70:73], v125 offset:4608
    dd 0xcc350000, 0x02027301, 0xcc33005a, 0x056a4512    ; 00814: v_wmma_scale_f32_16x16x128_f8f6f4 v[90:97], v[18:33], v[34:49], v[90:97], v1, v57
    dd 0xbfc60004    ; 00824: s_wait_dscnt 0x4
    dd 0xd8d80004, 0x7b00007e    ; 00828: ds_load_b32 v123, v126 offset:4
    dd 0xdbfc0800, 0x3200007d    ; 00830: ds_load_b128 v[50:53], v125 offset:2048
    dd 0xdbfc0e00, 0x3e00007d    ; 00838: ds_load_b128 v[62:65], v125 offset:3584
    dd 0xbfc60003    ; 00840: s_wait_dscnt 0x3
    dd 0xcc350000, 0x02027136, 0xcc330062, 0x058a0542    ; 00844: v_wmma_scale_f32_16x16x128_f8f6f4 v[98:105], v[66:81], v[2:17], v[98:105], v54, v56
    dd 0xbf880f9f    ; 00854: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfcd1c0, 0x0a00007c    ; 00858: ds_load_b128 v[10:13], v124 offset:53696
    dd 0xdbfcd1a0, 0x0600007c    ; 00860: ds_load_b128 v[6:9], v124 offset:53664
    dd 0xdbfcd180, 0x0200007c    ; 00868: ds_load_b128 v[2:5], v124 offset:53632
    dd 0xdbfcc0e0, 0x1e00007c    ; 00870: ds_load_b128 v[30:33], v124 offset:49376
    dd 0xdbfcc0c0, 0x1a00007c    ; 00878: ds_load_b128 v[26:29], v124 offset:49344
    dd 0xdbfcc080, 0x1200007c    ; 00880: ds_load_b128 v[18:21], v124 offset:49280
    dd 0xdbfcc0a0, 0x1600007c    ; 00888: ds_load_b128 v[22:25], v124 offset:49312
    dd 0xcc350000, 0x02027336, 0xcc330052, 0x054a4542    ; 00890: v_wmma_scale_f32_16x16x128_f8f6f4 v[82:89], v[66:81], v[34:49], v[82:89], v54, v57
    dd 0xd8e00a00, 0x72000037    ; 008a0: ds_load_2addr_stride64_b32 v[114:115], v55 offset1:10
    dd 0xbf880f83    ; 008a8: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfc0a00, 0x3600007d    ; 008ac: ds_load_b128 v[54:57], v125 offset:2560
    dd 0xdbfc0c00, 0x3a00007d    ; 008b4: ds_load_b128 v[58:61], v125 offset:3072
    dd 0xdbfcd1e0, 0x0e00007c    ; 008bc: ds_load_b128 v[14:17], v124 offset:53728
    dd 0xbfc6000d    ; 008c4: s_wait_dscnt 0xd
    dd 0xd8d80004, 0x0100007e    ; 008c8: ds_load_b32 v1, v126 offset:4
    dd 0xdbfc1a00, 0x2600007d    ; 008d0: ds_load_b128 v[38:41], v125 offset:6656
    dd 0xdbfc1800, 0x2200007d    ; 008d8: ds_load_b128 v[34:37], v125 offset:6144
    dd 0xdbfc1e00, 0x2e00007d    ; 008e0: ds_load_b128 v[46:49], v125 offset:7680
    dd 0xdbfc1c00, 0x2a00007d    ; 008e8: ds_load_b128 v[42:45], v125 offset:7168
    dd 0xbfc60006    ; 008f0: s_wait_dscnt 0x6
    dd 0xcc350000, 0x0202e57b, 0xcc33006a, 0x05aa2532    ; 008f4: v_wmma_scale_f32_16x16x128_f8f6f4 v[106:113], v[50:65], v[18:33], v[106:113], v123, v114
    dd 0xbfc60004    ; 00904: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0202e77b, 0xcc33005a, 0x056a0532    ; 00908: v_wmma_scale_f32_16x16x128_f8f6f4 v[90:97], v[50:65], v[2:17], v[90:97], v123, v115
    dd 0xbfc60000    ; 00918: s_wait_dscnt 0x0
    dd 0xbfa2ff47    ; 0091c: s_cbranch_scc1 65351
    dd 0xbf060026    ; 00920: s_cmp_eq_u32 s38, s0
    dd 0xbfa2ff43    ; 00924: s_cbranch_scc1 65347
    dd 0xbfcb0001    ; 00928: s_wait_tensorcnt 0x1
    dd 0xbfa0ff42    ; 0092c: s_branch 65346
    dd 0xbfcb0000    ; 00930: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 00934: s_barrier_signal -1
    dd 0x8b6a417e    ; 00938: s_and_b32 vcc_lo, exec_lo, s65
    dd 0xbf94ffff    ; 0093c: s_barrier_wait 0xffff
    dd 0xbfa30b01    ; 00940: s_cbranch_vccz 2817
    dd 0xbf08bf21    ; 00944: s_cmp_gt_u32 s33, 63
    dd 0x7e000000    ; 00948: v_nop
    dd 0x7e000000    ; 0094c: v_nop
    dd 0x7e000000    ; 00950: v_nop
    dd 0x7e000000    ; 00954: v_nop
    dd 0x3204ee84    ; 00958: v_lshrrev_b32_e32 v2, 4, v119
    dd 0x981480c1    ; 0095c: s_cselect_b32 s20, -1, 0
    dd 0x84028524    ; 00960: s_lshl_b32 s2, s36, 5
    dd 0xbf078040    ; 00964: s_cmp_lg_u32 s64, 0
    dd 0xbfa1002e    ; 00968: s_cbranch_scc0 46
    dd 0x8c000232    ; 0096c: s_or_b32 s0, s50, s2
    dd 0x8b01c240    ; 00970: s_and_b32 s1, s64, -2
    dd 0xbf870009    ; 00974: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078201    ; 00978: s_cmp_lg_u32 s1, 2
    dd 0xbfa200c9    ; 0097c: s_cbranch_scc1 201
    dd 0x96014e2f    ; 00980: s_mul_i32 s1, s47, s78
    dd 0x30060482    ; 00984: v_lshlrev_b32_e32 v3, 2, v2
    dd 0x81000001    ; 00988: s_add_co_i32 s0, s1, s0
    dd 0xbf068340    ; 0098c: s_cmp_eq_u32 s64, 3
    dd 0x30020483    ; 00990: v_lshlrev_b32_e32 v1, 3, v2
    dd 0x980480c1    ; 00994: s_cselect_b32 s4, -1, 0
    dd 0x9305ff00, 0x00040005    ; 00998: s_bfe_u32 s5, s0, 0x40005
    dd 0xd44a0000, 0x02020480    ; 009a0: v_cmp_eq_u32_e64 s0, 0, v2
    dd 0xbf0a8e05    ; 009a8: s_cmp_lt_u32 s5, 14
    dd 0x3804e822    ; 009ac: v_or_b32_e32 v2, s34, v116
    dd 0x980380c1    ; 009b0: s_cselect_b32 s3, -1, 0
    dd 0x84058405    ; 009b4: s_lshl_b32 s5, s5, 4
    dd 0xbf870099    ; 009b8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x8106ff05, 0x7fffff20    ; 009bc: s_add_co_i32 s6, s5, 0x7fffff20
    dd 0x7c98042e    ; 009c4: v_cmp_gt_u32_e32 vcc_lo, s46, v2
    dd 0x382a0606    ; 009c8: v_or_b32_e32 v21, s6, v3
    dd 0x8105ff05, 0x7fffff28    ; 009cc: s_add_co_i32 s5, s5, 0x7fffff28
    dd 0xbf8704a9    ; 009d4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x38280605    ; 009d8: v_or_b32_e32 v20, s5, v3
    dd 0x8c066a14    ; 009dc: s_or_b32 s6, s20, vcc_lo
    dd 0xbe852006    ; 009e0: s_and_saveexec_b32 s5, s6
    dd 0xbfa50699    ; 009e4: s_cbranch_execz 1689
    dd 0x8b067e04    ; 009e8: s_and_b32 s6, s4, exec_lo
    dd 0xbfa1048b    ; 009ec: s_cbranch_scc0 1163
    dd 0x7e060280    ; 009f0: v_mov_b32_e32 v3, 0
    dd 0xbe860003    ; 009f4: s_mov_b32 s6, s3
    dd 0xbf8700d1    ; 009f8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0xd6520004, 0x01310502    ; 009fc: v_lshl_add_u64 v[4:5], v[2:3], 2, s[76:77]
    dd 0xbf880f9f    ; 00a04: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000002, 0x00000004    ; 00a08: global_load_b32 v2, v[4:5], off
    dd 0xbfc00000    ; 00a14: s_wait_loadcnt 0x0
    dd 0x3e040488    ; 00a18: v_lshlrev_b64_e32 v[2:3], 8, v[2:3]
    dd 0x5024041e    ; 00a1c: v_add_nc_u64_e32 v[18:19], s[30:31], v[2:3]
    dd 0xbfa00480    ; 00a20: s_branch 1152
    dd 0xbf068033    ; 00a24: s_cmp_eq_u32 s51, 0
    dd 0xbfa20389    ; 00a28: s_cbranch_scc1 905
    dd 0xb8440090    ; 00a2c: s_mulk_i32 s68, 0x90
    dd 0x84028624    ; 00a30: s_lshl_b32 s2, s36, 6
    dd 0xaa804e3c    ; 00a34: s_mul_u64 s[0:1], s[60:61], s[78:79]
    dd 0xbeb30080    ; 00a38: s_mov_b32 s51, 0
    dd 0x1602ecff, 0x00000090    ; 00a3c: v_mul_u32_u24_e32 v1, 0x90, v118
    dd 0x8b6a147e    ; 00a44: s_and_b32 vcc_lo, exec_lo, s20
    dd 0x32080083    ; 00a48: v_lshrrev_b32_e32 v4, 3, v0
    dd 0x81044402    ; 00a4c: s_add_co_i32 s4, s2, s68
    dd 0x36000087    ; 00a50: v_and_b32_e32 v0, 7, v0
    dd 0x84808100    ; 00a54: s_lshl_b64 s[0:1], s[0:1], 1
    dd 0x7e060280    ; 00a58: v_mov_b32_e32 v3, 0
    dd 0x84828132    ; 00a5c: s_lshl_b64 s[2:3], s[50:51], 1
    dd 0xd6550005, 0x05d60204    ; 00a60: v_add3_u32 v5, s4, v1, v117
    dd 0xa980002c    ; 00a68: s_add_nc_u64 s[0:1], s[44:45], s[0:1]
    dd 0x30040084    ; 00a6c: v_lshlrev_b32_e32 v2, 4, v0
    dd 0xa9800200    ; 00a70: s_add_nc_u64 s[0:1], s[0:1], s[2:3]
    dd 0xbf880f9f    ; 00a74: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 00a78: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0006, 0x0202d76a    ; 00a7c: v_cvt_pk_bf16_f32 v6, v106, v107
    dd 0xbf880f9f    ; 00a84: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 00a88: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0007, 0x0202db6c    ; 00a8c: v_cvt_pk_bf16_f32 v7, v108, v109
    dd 0xbf880f9f    ; 00a94: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 00a98: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0008, 0x0202df6e    ; 00a9c: v_cvt_pk_bf16_f32 v8, v110, v111
    dd 0xbf880f9f    ; 00aa4: s_wait_alu depctr_va_vdst(0)
    dd 0x50000400    ; 00aa8: v_add_nc_u64_e32 v[0:1], s[0:1], v[2:3]
    dd 0xbf88ff83    ; 00aac: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0009, 0x0202e370    ; 00ab0: v_cvt_pk_bf16_f32 v9, v112, v113
    dd 0xbf880f9f    ; 00ab8: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00000605    ; 00abc: ds_store_b128 v5, v[6:9]
    dd 0xbf88ff83    ; 00ac4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf88ff83    ; 00ac8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0006, 0x0202c762    ; 00acc: v_cvt_pk_bf16_f32 v6, v98, v99
    dd 0xbf880f9f    ; 00ad4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 00ad8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0007, 0x0202cb64    ; 00adc: v_cvt_pk_bf16_f32 v7, v100, v101
    dd 0xbf880f9f    ; 00ae4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 00ae8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0008, 0x0202cf66    ; 00aec: v_cvt_pk_bf16_f32 v8, v102, v103
    dd 0xbf880f9f    ; 00af4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 00af8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0009, 0x0202d368    ; 00afc: v_cvt_pk_bf16_f32 v9, v104, v105
    dd 0xbf880f9f    ; 00b04: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0020, 0x00000605    ; 00b08: ds_store_b128 v5, v[6:9] offset:32
    dd 0xbf88ff83    ; 00b10: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf88ff83    ; 00b14: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0006, 0x0202b75a    ; 00b18: v_cvt_pk_bf16_f32 v6, v90, v91
    dd 0xbf880f9f    ; 00b20: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 00b24: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0007, 0x0202bb5c    ; 00b28: v_cvt_pk_bf16_f32 v7, v92, v93
    dd 0xbf880f9f    ; 00b30: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 00b34: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0008, 0x0202bf5e    ; 00b38: v_cvt_pk_bf16_f32 v8, v94, v95
    dd 0xbf880f9f    ; 00b40: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 00b44: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0009, 0x0202c360    ; 00b48: v_cvt_pk_bf16_f32 v9, v96, v97
    dd 0xbf880f9f    ; 00b50: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0900, 0x00000605    ; 00b54: ds_store_b128 v5, v[6:9] offset:2304
    dd 0xbf88ff83    ; 00b5c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf88ff83    ; 00b60: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0006, 0x0202a752    ; 00b64: v_cvt_pk_bf16_f32 v6, v82, v83
    dd 0xbf880f9f    ; 00b6c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 00b70: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0007, 0x0202ab54    ; 00b74: v_cvt_pk_bf16_f32 v7, v84, v85
    dd 0xbf880f9f    ; 00b7c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 00b80: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0008, 0x0202af56    ; 00b84: v_cvt_pk_bf16_f32 v8, v86, v87
    dd 0xbf880f9f    ; 00b8c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 00b90: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0009, 0x0202b358    ; 00b94: v_cvt_pk_bf16_f32 v9, v88, v89
    dd 0xbf880f9f    ; 00b9c: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0920, 0x00000605    ; 00ba0: ds_store_b128 v5, v[6:9] offset:2336
    dd 0xbfc60000    ; 00ba8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 00bac: s_barrier_signal -1
    dd 0xbf94ffff    ; 00bb0: s_barrier_wait 0xffff
    dd 0xbfa303c3    ; 00bb4: s_cbranch_vccz 963
    dd 0xd60b000e, 0x0409ff04, 0x00000090    ; 00bb8: v_mad_u32_u24 v14, v4, 0x90, v2
    dd 0x4a280822    ; 00bc4: v_add_nc_u32_e32 v20, s34, v4
    dd 0xbf880f83    ; 00bc8: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x0200000e    ; 00bcc: ds_load_b128 v[2:5], v14
    dd 0xd6fa0012, 0x02022831    ; 00bd4: v_mad_nc_u64_u32 v[18:19], s49, v20, 0
    dd 0xdbfc0900, 0x0600000e    ; 00bdc: ds_load_b128 v[6:9], v14 offset:2304
    dd 0xdbfc1200, 0x0a00000e    ; 00be4: ds_load_b128 v[10:13], v14 offset:4608
    dd 0xbf88ff83    ; 00bec: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc1b00, 0x0e00000e    ; 00bf0: ds_load_b128 v[14:17], v14 offset:6912
    dd 0xcf410090, 0x001400a0, 0x16001415    ; 00bf8: v_dual_add_nc_u32 v21, 16, v20 :: v_dual_add_nc_u32 v22, 32, v20
    dd 0x4a3028b0    ; 00c04: v_add_nc_u32_e32 v24, 48, v20
    dd 0xd6520012, 0x04010312    ; 00c08: v_lshl_add_u64 v[18:19], v[18:19], 1, v[0:1]
    dd 0xbf870213    ; 00c10: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6fa0014, 0x02022a31    ; 00c14: v_mad_nc_u64_u32 v[20:21], s49, v21, 0
    dd 0xd6fa0016, 0x02022c31    ; 00c1c: v_mad_nc_u64_u32 v[22:23], s49, v22, 0
    dd 0xbf870194    ; 00c24: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6fa0018, 0x02023031    ; 00c28: v_mad_nc_u64_u32 v[24:25], s49, v24, 0
    dd 0xd6520014, 0x04010314    ; 00c30: v_lshl_add_u64 v[20:21], v[20:21], 1, v[0:1]
    dd 0xbf870193    ; 00c38: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6520016, 0x04010316    ; 00c3c: v_lshl_add_u64 v[22:23], v[22:23], 1, v[0:1]
    dd 0xd6520000, 0x04010318    ; 00c44: v_lshl_add_u64 v[0:1], v[24:25], 1, v[0:1]
    dd 0xbfc60003    ; 00c4c: s_wait_dscnt 0x3
    dd 0xbf886f9f    ; 00c50: s_wait_alu depctr_va_vdst(6)
    dd 0xee07407c, 0x01000000, 0x00000012    ; 00c54: global_store_b128 v[18:19], v[2:5], off
    dd 0xbfc60002    ; 00c60: s_wait_dscnt 0x2
    dd 0xbf882f9f    ; 00c64: s_wait_alu depctr_va_vdst(2)
    dd 0xee07407c, 0x03000000, 0x00000014    ; 00c68: global_store_b128 v[20:21], v[6:9], off
    dd 0xbfc60001    ; 00c74: s_wait_dscnt 0x1
    dd 0xbf881f9f    ; 00c78: s_wait_alu depctr_va_vdst(1)
    dd 0xee07407c, 0x05000000, 0x00000016    ; 00c7c: global_store_b128 v[22:23], v[10:13], off
    dd 0xbfc60000    ; 00c88: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00c8c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x07000000, 0x00000000    ; 00c90: global_store_b128 v[0:1], v[14:17], off
    dd 0xbfb60003    ; 00c9c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 00ca0: s_endpgm
    dd 0xbf078140    ; 00ca4: s_cmp_lg_u32 s64, 1
    dd 0xbfa20a27    ; 00ca8: s_cbranch_scc1 2599
    dd 0xbe820180    ; 00cac: s_mov_b64 s[2:3], 0
    dd 0xbf10800c    ; 00cb0: s_cmp_eq_u64 s[12:13], 0
    dd 0xbfa20004    ; 00cb4: s_cbranch_scc1 4
    dd 0xaa824e3c    ; 00cb8: s_mul_u64 s[2:3], s[60:61], s[78:79]
    dd 0xbf870499    ; 00cbc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x84828202    ; 00cc0: s_lshl_b64 s[2:3], s[2:3], 2
    dd 0xa982020c    ; 00cc4: s_add_nc_u64 s[2:3], s[12:13], s[2:3]
    dd 0xbf870009    ; 00cc8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf108002    ; 00ccc: s_cmp_eq_u64 s[2:3], 0
    dd 0xbe810080    ; 00cd0: s_mov_b32 s1, 0
    dd 0xd6560004, 0x05d50c24    ; 00cd4: v_lshl_or_b32 v4, s36, 6, v117
    dd 0x981080c1    ; 00cdc: s_cselect_b32 s16, -1, 0
    dd 0x30020483    ; 00ce0: v_lshlrev_b32_e32 v1, 3, v2
    dd 0x84808200    ; 00ce4: s_lshl_b64 s[0:1], s[0:1], 2
    dd 0x3804e822    ; 00ce8: v_or_b32_e32 v2, s34, v116
    dd 0xa98c0002    ; 00cec: s_add_nc_u64 s[12:13], s[2:3], s[0:1]
    dd 0xbf8704a1    ; 00cf0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c98042e    ; 00cf4: v_cmp_gt_u32_e32 vcc_lo, s46, v2
    dd 0x8c006a14    ; 00cf8: s_or_b32 s0, s20, vcc_lo
    dd 0xbe912000    ; 00cfc: s_and_saveexec_b32 s17, s0
    dd 0xbfa50112    ; 00d00: s_cbranch_execz 274
    dd 0xd6fa0002, 0x02020431    ; 00d04: v_mad_nc_u64_u32 v[2:3], s49, v2, 0
    dd 0x8b6a107e    ; 00d0c: s_and_b32 vcc_lo, exec_lo, s16
    dd 0xbf870001    ; 00d10: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x00310502    ; 00d14: v_lshl_add_u64 v[2:3], v[2:3], 2, s[12:13]
    dd 0xbfa40016    ; 00d1c: s_cbranch_vccnz 22
    dd 0xca220080, 0x07060282    ; 00d20: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 00d28: s_delay_alu instid0(VALU_DEP_1)
    dd 0x501c0d02    ; 00d2c: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf880f9f    ; 00d30: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 00d34: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000000e    ; 00d38: global_load_b128 v[6:9], v[14:15], off
    dd 0xee05c07c, 0x0000000a, 0x0000100e    ; 00d44: global_load_b128 v[10:13], v[14:15], off offset:16
    dd 0xbfc00001    ; 00d50: s_wait_loadcnt 0x1
    dd 0xcc29406c, 0x1a02116c    ; 00d54: v_pk_add_f32 v[108:109], v[108:109], v[8:9]
    dd 0xbfc00000    ; 00d5c: s_wait_loadcnt 0x0
    dd 0xcc29406e, 0x1a02156e    ; 00d60: v_pk_add_f32 v[110:111], v[110:111], v[10:11]
    dd 0xcc294070, 0x1a021970    ; 00d68: v_pk_add_f32 v[112:113], v[112:113], v[12:13]
    dd 0xcc29406a, 0x1a020d6a    ; 00d70: v_pk_add_f32 v[106:107], v[106:107], v[6:7]
    dd 0xd60b0005, 0x0411ff74, 0x00000090    ; 00d78: v_mad_u32_u24 v5, v116, 0x90, v4
    dd 0xbf870192    ; 00d84: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6100006, 0x0205216a    ; 00d88: v_bfe_u32 v6, v106, 16, 1
    dd 0xd6100007, 0x0205216b    ; 00d90: v_bfe_u32 v7, v107, 16, 1
    dd 0xd6100008, 0x0205216c    ; 00d98: v_bfe_u32 v8, v108, 16, 1
    dd 0xd6100009, 0x0205216d    ; 00da0: v_bfe_u32 v9, v109, 16, 1
    dd 0xd610000a, 0x0205216e    ; 00da8: v_bfe_u32 v10, v110, 16, 1
    dd 0xd610000b, 0x0205216f    ; 00db0: v_bfe_u32 v11, v111, 16, 1
    dd 0xd610000c, 0x02052170    ; 00db8: v_bfe_u32 v12, v112, 16, 1
    dd 0xd610000d, 0x02052171    ; 00dc0: v_bfe_u32 v13, v113, 16, 1
    dd 0xd6550006, 0x03fe0d6a, 0x00007fff    ; 00dc8: v_add3_u32 v6, v106, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f6b, 0x00007fff    ; 00dd4: v_add3_u32 v7, v107, v7, 0x7fff
    dd 0xd6550008, 0x03fe116c, 0x00007fff    ; 00de0: v_add3_u32 v8, v108, v8, 0x7fff
    dd 0xd6550009, 0x03fe136d, 0x00007fff    ; 00dec: v_add3_u32 v9, v109, v9, 0x7fff
    dd 0xd655000a, 0x03fe156e, 0x00007fff    ; 00df8: v_add3_u32 v10, v110, v10, 0x7fff
    dd 0xd655000b, 0x03fe176f, 0x00007fff    ; 00e04: v_add3_u32 v11, v111, v11, 0x7fff
    dd 0xd655000c, 0x03fe1970, 0x00007fff    ; 00e10: v_add3_u32 v12, v112, v12, 0x7fff
    dd 0xd655000d, 0x03fe1b71, 0x00007fff    ; 00e1c: v_add3_u32 v13, v113, v13, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 00e28: s_mov_b32 s0, 0xffff0000
    dd 0xbf88ff83    ; 00e30: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf552090, 0x00060000, 0x0e400706    ; 00e34: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v14, s0, v7 bitop3:0x40
    dd 0x7c820eff, 0x8000ffff    ; 00e40: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xbe8000ff, 0xffff0000    ; 00e48: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704b9    ; 00e50: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00080000, 0x08400907    ; 00e54: v_dual_lshrrev_b32 v7, 16, v8 :: v_dual_bitop2_b32 v8, s0, v9 bitop3:0x40
    dd 0xd4410000, 0x020212ff, 0x8000ffff    ; 00e60: v_cmp_lt_i32_e64 s0, 0x8000ffff, v9
    dd 0xbe8100ff, 0xffff0000    ; 00e6c: s_mov_b32 s1, 0xffff0000
    dd 0xcf552090, 0x000a0001, 0x0a400b09    ; 00e74: v_dual_lshrrev_b32 v9, 16, v10 :: v_dual_bitop2_b32 v10, s1, v11 bitop3:0x40
    dd 0xd4410001, 0x020216ff, 0x8000ffff    ; 00e80: v_cmp_lt_i32_e64 s1, 0x8000ffff, v11
    dd 0xbe8200ff, 0xffff0000    ; 00e8c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 00e94: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x000c0002, 0x0c400d0b    ; 00e98: v_dual_lshrrev_b32 v11, 16, v12 :: v_dual_bitop2_b32 v12, s2, v13 bitop3:0x40
    dd 0xd4410002, 0x02021aff, 0x8000ffff    ; 00ea4: v_cmp_lt_i32_e64 s2, 0x8000ffff, v13
    dd 0xd44d0003, 0x02020cff, 0x00008000    ; 00eb0: v_cmp_ne_u32_e64 s3, 0x8000, v6
    dd 0x021a1c80    ; 00ebc: v_cndmask_b32_e32 v13, 0, v14, vcc_lo
    dd 0x7c9a0eff, 0x00008000    ; 00ec0: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v7
    dd 0xd5010008, 0x00021080    ; 00ec8: v_cndmask_b32_e64 v8, 0, v8, s0
    dd 0xd44d0000, 0x020212ff, 0x00008000    ; 00ed0: v_cmp_ne_u32_e64 s0, 0x8000, v9
    dd 0xd501000a, 0x00061480    ; 00edc: v_cndmask_b32_e64 v10, 0, v10, s1
    dd 0xd44d0001, 0x020216ff, 0x00008000    ; 00ee4: v_cmp_ne_u32_e64 s1, 0x8000, v11
    dd 0xcf249080, 0x020c0080, 0x0603060c    ; 00ef0: v_dual_cndmask_b32 v12, 0, v12, s2 :: v_dual_cndmask_b32 v6, 0, v6, s3
    dd 0xbf870194    ; 00efc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249080, 0x6a070080, 0x09000907    ; 00f00: v_dual_cndmask_b32 v7, 0, v7, vcc_lo :: v_dual_cndmask_b32 v9, 0, v9, s0
    dd 0xd501000b, 0x00061680    ; 00f0c: v_cndmask_b32_e64 v11, 0, v11, s1
    dd 0x8b6a107e    ; 00f14: s_and_b32 vcc_lo, exec_lo, s16
    dd 0xbf870193    ; 00f18: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x380c1b06    ; 00f1c: v_or_b32_e32 v6, v6, v13
    dd 0x380e1107    ; 00f20: v_or_b32_e32 v7, v7, v8
    dd 0x38101509    ; 00f24: v_or_b32_e32 v8, v9, v10
    dd 0x3812190b    ; 00f28: v_or_b32_e32 v9, v11, v12
    dd 0xbf880f9f    ; 00f2c: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00000605    ; 00f30: ds_store_b128 v5, v[6:9]
    dd 0xbfa40017    ; 00f38: s_cbranch_vccnz 23
    dd 0xbf88ff83    ; 00f3c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x07060282    ; 00f40: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 00f48: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040d02    ; 00f4c: v_add_nc_u64_e32 v[2:3], v[2:3], v[6:7]
    dd 0xbf880f9f    ; 00f50: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 00f54: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x00004002    ; 00f58: global_load_b128 v[6:9], v[2:3], off offset:64
    dd 0xee05c07c, 0x0000000a, 0x00005002    ; 00f64: global_load_b128 v[10:13], v[2:3], off offset:80
    dd 0xbfc00001    ; 00f70: s_wait_loadcnt 0x1
    dd 0xcc294064, 0x1a021164    ; 00f74: v_pk_add_f32 v[100:101], v[100:101], v[8:9]
    dd 0xbfc00000    ; 00f7c: s_wait_loadcnt 0x0
    dd 0xcc294066, 0x1a021566    ; 00f80: v_pk_add_f32 v[102:103], v[102:103], v[10:11]
    dd 0xcc294068, 0x1a021968    ; 00f88: v_pk_add_f32 v[104:105], v[104:105], v[12:13]
    dd 0xcc294062, 0x1a020d62    ; 00f90: v_pk_add_f32 v[98:99], v[98:99], v[6:7]
    dd 0xbf88ff83    ; 00f98: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870111    ; 00f9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100002, 0x02052162    ; 00fa0: v_bfe_u32 v2, v98, 16, 1
    dd 0xd6100003, 0x02052163    ; 00fa8: v_bfe_u32 v3, v99, 16, 1
    dd 0xd6100006, 0x02052164    ; 00fb0: v_bfe_u32 v6, v100, 16, 1
    dd 0xd6100007, 0x02052165    ; 00fb8: v_bfe_u32 v7, v101, 16, 1
    dd 0xd6100008, 0x02052166    ; 00fc0: v_bfe_u32 v8, v102, 16, 1
    dd 0xd6100009, 0x02052167    ; 00fc8: v_bfe_u32 v9, v103, 16, 1
    dd 0xd610000a, 0x02052168    ; 00fd0: v_bfe_u32 v10, v104, 16, 1
    dd 0xd610000b, 0x02052169    ; 00fd8: v_bfe_u32 v11, v105, 16, 1
    dd 0xd6550002, 0x03fe0562, 0x00007fff    ; 00fe0: v_add3_u32 v2, v98, v2, 0x7fff
    dd 0xd6550003, 0x03fe0763, 0x00007fff    ; 00fec: v_add3_u32 v3, v99, v3, 0x7fff
    dd 0xd6550006, 0x03fe0d64, 0x00007fff    ; 00ff8: v_add3_u32 v6, v100, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f65, 0x00007fff    ; 01004: v_add3_u32 v7, v101, v7, 0x7fff
    dd 0xd6550008, 0x03fe1166, 0x00007fff    ; 01010: v_add3_u32 v8, v102, v8, 0x7fff
    dd 0xd6550009, 0x03fe1367, 0x00007fff    ; 0101c: v_add3_u32 v9, v103, v9, 0x7fff
    dd 0xd655000a, 0x03fe1568, 0x00007fff    ; 01028: v_add3_u32 v10, v104, v10, 0x7fff
    dd 0xd655000b, 0x03fe1769, 0x00007fff    ; 01034: v_add3_u32 v11, v105, v11, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 01040: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704b9    ; 01048: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00020000, 0x0c400302    ; 0104c: v_dual_lshrrev_b32 v2, 16, v2 :: v_dual_bitop2_b32 v12, s0, v3 bitop3:0x40
    dd 0x7c8206ff, 0x8000ffff    ; 01058: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xbe8000ff, 0xffff0000    ; 01060: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00060000, 0x06400703    ; 01068: v_dual_lshrrev_b32 v3, 16, v6 :: v_dual_bitop2_b32 v6, s0, v7 bitop3:0x40
    dd 0xd4410000, 0x02020eff, 0x8000ffff    ; 01074: v_cmp_lt_i32_e64 s0, 0x8000ffff, v7
    dd 0xbe8100ff, 0xffff0000    ; 01080: s_mov_b32 s1, 0xffff0000
    dd 0xbf8704b9    ; 01088: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00080001, 0x08400907    ; 0108c: v_dual_lshrrev_b32 v7, 16, v8 :: v_dual_bitop2_b32 v8, s1, v9 bitop3:0x40
    dd 0xd4410001, 0x020212ff, 0x8000ffff    ; 01098: v_cmp_lt_i32_e64 s1, 0x8000ffff, v9
    dd 0xbe8200ff, 0xffff0000    ; 010a4: s_mov_b32 s2, 0xffff0000
    dd 0xcf552090, 0x000a0002, 0x0a400b09    ; 010ac: v_dual_lshrrev_b32 v9, 16, v10 :: v_dual_bitop2_b32 v10, s2, v11 bitop3:0x40
    dd 0xd4410002, 0x020216ff, 0x8000ffff    ; 010b8: v_cmp_lt_i32_e64 s2, 0x8000ffff, v11
    dd 0xd44d0003, 0x020204ff, 0x00008000    ; 010c4: v_cmp_ne_u32_e64 s3, 0x8000, v2
    dd 0x02161880    ; 010d0: v_cndmask_b32_e32 v11, 0, v12, vcc_lo
    dd 0x7c9a06ff, 0x00008000    ; 010d4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v3
    dd 0xd501000c, 0x00020c80    ; 010dc: v_cndmask_b32_e64 v12, 0, v6, s0
    dd 0xd44d0000, 0x02020eff, 0x00008000    ; 010e4: v_cmp_ne_u32_e64 s0, 0x8000, v7
    dd 0xd5010008, 0x00061080    ; 010f0: v_cndmask_b32_e64 v8, 0, v8, s1
    dd 0xd44d0001, 0x020212ff, 0x00008000    ; 010f8: v_cmp_ne_u32_e64 s1, 0x8000, v9
    dd 0xd501000a, 0x000a1480    ; 01104: v_cndmask_b32_e64 v10, 0, v10, s2
    dd 0xcf249080, 0x03020080, 0x036a0302    ; 0110c: v_dual_cndmask_b32 v2, 0, v2, s3 :: v_dual_cndmask_b32 v3, 0, v3, vcc_lo
    dd 0xbf870113    ; 01118: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249080, 0x00070080, 0x0901090d    ; 0111c: v_dual_cndmask_b32 v13, 0, v7, s0 :: v_dual_cndmask_b32 v9, 0, v9, s1
    dd 0x380c1702    ; 01128: v_or_b32_e32 v6, v2, v11
    dd 0xbf870193    ; 0112c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x380e1903    ; 01130: v_or_b32_e32 v7, v3, v12
    dd 0x3810110d    ; 01134: v_or_b32_e32 v8, v13, v8
    dd 0xbf870004    ; 01138: s_delay_alu instid0(VALU_DEP_4)
    dd 0x38121509    ; 0113c: v_or_b32_e32 v9, v9, v10
    dd 0xbf880f9f    ; 01140: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0020, 0x00000605    ; 01144: ds_store_b128 v5, v[6:9] offset:32
    dd 0x8c7e117e    ; 0114c: s_or_b32 exec_lo, exec_lo, s17
    dd 0xd6580002, 0x02404574    ; 01150: v_or3_b32 v2, v116, s34, 16
    dd 0xbf8704a1    ; 01158: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c98042e    ; 0115c: v_cmp_gt_u32_e32 vcc_lo, s46, v2
    dd 0x8c006a14    ; 01160: s_or_b32 s0, s20, vcc_lo
    dd 0xbe912000    ; 01164: s_and_saveexec_b32 s17, s0
    dd 0xbfa50113    ; 01168: s_cbranch_execz 275
    dd 0xd6fa0002, 0x02020431    ; 0116c: v_mad_nc_u64_u32 v[2:3], s49, v2, 0
    dd 0x8b6a107e    ; 01174: s_and_b32 vcc_lo, exec_lo, s16
    dd 0xbf870001    ; 01178: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x00310502    ; 0117c: v_lshl_add_u64 v[2:3], v[2:3], 2, s[12:13]
    dd 0xbfa40017    ; 01184: s_cbranch_vccnz 23
    dd 0xbf88ff83    ; 01188: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x07060282    ; 0118c: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 01194: s_delay_alu instid0(VALU_DEP_1)
    dd 0x501c0d02    ; 01198: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf880f9f    ; 0119c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 011a0: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000000e    ; 011a4: global_load_b128 v[6:9], v[14:15], off
    dd 0xee05c07c, 0x0000000a, 0x0000100e    ; 011b0: global_load_b128 v[10:13], v[14:15], off offset:16
    dd 0xbfc00001    ; 011bc: s_wait_loadcnt 0x1
    dd 0xcc29405c, 0x1a02115c    ; 011c0: v_pk_add_f32 v[92:93], v[92:93], v[8:9]
    dd 0xbfc00000    ; 011c8: s_wait_loadcnt 0x0
    dd 0xcc29405e, 0x1a02155e    ; 011cc: v_pk_add_f32 v[94:95], v[94:95], v[10:11]
    dd 0xcc294060, 0x1a021960    ; 011d4: v_pk_add_f32 v[96:97], v[96:97], v[12:13]
    dd 0xcc29405a, 0x1a020d5a    ; 011dc: v_pk_add_f32 v[90:91], v[90:91], v[6:7]
    dd 0xd60b0004, 0x0411ff74, 0x00000090    ; 011e4: v_mad_u32_u24 v4, v116, 0x90, v4
    dd 0xbf88ff83    ; 011f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870192    ; 011f4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6100005, 0x0205215a    ; 011f8: v_bfe_u32 v5, v90, 16, 1
    dd 0xd6100006, 0x0205215b    ; 01200: v_bfe_u32 v6, v91, 16, 1
    dd 0xd6100007, 0x0205215c    ; 01208: v_bfe_u32 v7, v92, 16, 1
    dd 0xd6100008, 0x0205215d    ; 01210: v_bfe_u32 v8, v93, 16, 1
    dd 0xd6100009, 0x0205215e    ; 01218: v_bfe_u32 v9, v94, 16, 1
    dd 0xd610000a, 0x0205215f    ; 01220: v_bfe_u32 v10, v95, 16, 1
    dd 0xd610000b, 0x02052160    ; 01228: v_bfe_u32 v11, v96, 16, 1
    dd 0xd610000c, 0x02052161    ; 01230: v_bfe_u32 v12, v97, 16, 1
    dd 0xd6550005, 0x03fe0b5a, 0x00007fff    ; 01238: v_add3_u32 v5, v90, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d5b, 0x00007fff    ; 01244: v_add3_u32 v6, v91, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f5c, 0x00007fff    ; 01250: v_add3_u32 v7, v92, v7, 0x7fff
    dd 0xd6550008, 0x03fe115d, 0x00007fff    ; 0125c: v_add3_u32 v8, v93, v8, 0x7fff
    dd 0xd6550009, 0x03fe135e, 0x00007fff    ; 01268: v_add3_u32 v9, v94, v9, 0x7fff
    dd 0xd655000a, 0x03fe155f, 0x00007fff    ; 01274: v_add3_u32 v10, v95, v10, 0x7fff
    dd 0xd655000b, 0x03fe1760, 0x00007fff    ; 01280: v_add3_u32 v11, v96, v11, 0x7fff
    dd 0xd655000c, 0x03fe1961, 0x00007fff    ; 0128c: v_add3_u32 v12, v97, v12, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 01298: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704b9    ; 012a0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00050000, 0x0d400605    ; 012a4: v_dual_lshrrev_b32 v5, 16, v5 :: v_dual_bitop2_b32 v13, s0, v6 bitop3:0x40
    dd 0x7c820cff, 0x8000ffff    ; 012b0: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0xbe8000ff, 0xffff0000    ; 012b8: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00070000, 0x07400806    ; 012c0: v_dual_lshrrev_b32 v6, 16, v7 :: v_dual_bitop2_b32 v7, s0, v8 bitop3:0x40
    dd 0xd4410000, 0x020210ff, 0x8000ffff    ; 012cc: v_cmp_lt_i32_e64 s0, 0x8000ffff, v8
    dd 0xbe8100ff, 0xffff0000    ; 012d8: s_mov_b32 s1, 0xffff0000
    dd 0xbf8704b9    ; 012e0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00090001, 0x09400a08    ; 012e4: v_dual_lshrrev_b32 v8, 16, v9 :: v_dual_bitop2_b32 v9, s1, v10 bitop3:0x40
    dd 0xd4410001, 0x020214ff, 0x8000ffff    ; 012f0: v_cmp_lt_i32_e64 s1, 0x8000ffff, v10
    dd 0xbe8200ff, 0xffff0000    ; 012fc: s_mov_b32 s2, 0xffff0000
    dd 0xcf552090, 0x000b0002, 0x0b400c0a    ; 01304: v_dual_lshrrev_b32 v10, 16, v11 :: v_dual_bitop2_b32 v11, s2, v12 bitop3:0x40
    dd 0xd4410002, 0x020218ff, 0x8000ffff    ; 01310: v_cmp_lt_i32_e64 s2, 0x8000ffff, v12
    dd 0xd44d0003, 0x02020aff, 0x00008000    ; 0131c: v_cmp_ne_u32_e64 s3, 0x8000, v5
    dd 0x02181a80    ; 01328: v_cndmask_b32_e32 v12, 0, v13, vcc_lo
    dd 0x7c9a0cff, 0x00008000    ; 0132c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xd5010007, 0x00020e80    ; 01334: v_cndmask_b32_e64 v7, 0, v7, s0
    dd 0xd44d0000, 0x020210ff, 0x00008000    ; 0133c: v_cmp_ne_u32_e64 s0, 0x8000, v8
    dd 0xd5010009, 0x00061280    ; 01348: v_cndmask_b32_e64 v9, 0, v9, s1
    dd 0xd44d0001, 0x020214ff, 0x00008000    ; 01350: v_cmp_ne_u32_e64 s1, 0x8000, v10
    dd 0xcf249080, 0x020b0080, 0x0503050b    ; 0135c: v_dual_cndmask_b32 v11, 0, v11, s2 :: v_dual_cndmask_b32 v5, 0, v5, s3
    dd 0xbf870194    ; 01368: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249080, 0x6a060080, 0x0800080d    ; 0136c: v_dual_cndmask_b32 v13, 0, v6, vcc_lo :: v_dual_cndmask_b32 v8, 0, v8, s0
    dd 0xd501000a, 0x00061480    ; 01378: v_cndmask_b32_e64 v10, 0, v10, s1
    dd 0x8b6a107e    ; 01380: s_and_b32 vcc_lo, exec_lo, s16
    dd 0xbf870193    ; 01384: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x380c1905    ; 01388: v_or_b32_e32 v6, v5, v12
    dd 0x380e0f0d    ; 0138c: v_or_b32_e32 v7, v13, v7
    dd 0x38101308    ; 01390: v_or_b32_e32 v8, v8, v9
    dd 0x3812170a    ; 01394: v_or_b32_e32 v9, v10, v11
    dd 0xbf880f9f    ; 01398: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0900, 0x00000604    ; 0139c: ds_store_b128 v4, v[6:9] offset:2304
    dd 0xbfa40017    ; 013a4: s_cbranch_vccnz 23
    dd 0xbf88ff83    ; 013a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x07060282    ; 013ac: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 013b4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040d02    ; 013b8: v_add_nc_u64_e32 v[2:3], v[2:3], v[6:7]
    dd 0xbf880f9f    ; 013bc: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 013c0: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x00004002    ; 013c4: global_load_b128 v[6:9], v[2:3], off offset:64
    dd 0xee05c07c, 0x0000000a, 0x00005002    ; 013d0: global_load_b128 v[10:13], v[2:3], off offset:80
    dd 0xbfc00001    ; 013dc: s_wait_loadcnt 0x1
    dd 0xcc294054, 0x1a021154    ; 013e0: v_pk_add_f32 v[84:85], v[84:85], v[8:9]
    dd 0xbfc00000    ; 013e8: s_wait_loadcnt 0x0
    dd 0xcc294056, 0x1a021556    ; 013ec: v_pk_add_f32 v[86:87], v[86:87], v[10:11]
    dd 0xcc294058, 0x1a021958    ; 013f4: v_pk_add_f32 v[88:89], v[88:89], v[12:13]
    dd 0xcc294052, 0x1a020d52    ; 013fc: v_pk_add_f32 v[82:83], v[82:83], v[6:7]
    dd 0xbf870121    ; 01404: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6100001, 0x02052152    ; 01408: v_bfe_u32 v1, v82, 16, 1
    dd 0xbf88ff83    ; 01410: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6100002, 0x02052153    ; 01414: v_bfe_u32 v2, v83, 16, 1
    dd 0xd6100003, 0x02052154    ; 0141c: v_bfe_u32 v3, v84, 16, 1
    dd 0xd6100005, 0x02052155    ; 01424: v_bfe_u32 v5, v85, 16, 1
    dd 0xd6100006, 0x02052156    ; 0142c: v_bfe_u32 v6, v86, 16, 1
    dd 0xd6100007, 0x02052157    ; 01434: v_bfe_u32 v7, v87, 16, 1
    dd 0xd6100008, 0x02052158    ; 0143c: v_bfe_u32 v8, v88, 16, 1
    dd 0xd6100009, 0x02052159    ; 01444: v_bfe_u32 v9, v89, 16, 1
    dd 0xd6550001, 0x03fe0352, 0x00007fff    ; 0144c: v_add3_u32 v1, v82, v1, 0x7fff
    dd 0xd6550002, 0x03fe0553, 0x00007fff    ; 01458: v_add3_u32 v2, v83, v2, 0x7fff
    dd 0xd6550003, 0x03fe0754, 0x00007fff    ; 01464: v_add3_u32 v3, v84, v3, 0x7fff
    dd 0xd6550005, 0x03fe0b55, 0x00007fff    ; 01470: v_add3_u32 v5, v85, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d56, 0x00007fff    ; 0147c: v_add3_u32 v6, v86, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f57, 0x00007fff    ; 01488: v_add3_u32 v7, v87, v7, 0x7fff
    dd 0xd6550008, 0x03fe1158, 0x00007fff    ; 01494: v_add3_u32 v8, v88, v8, 0x7fff
    dd 0xd6550009, 0x03fe1359, 0x00007fff    ; 014a0: v_add3_u32 v9, v89, v9, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 014ac: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704b9    ; 014b4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00010000, 0x0a400201    ; 014b8: v_dual_lshrrev_b32 v1, 16, v1 :: v_dual_bitop2_b32 v10, s0, v2 bitop3:0x40
    dd 0x7c8204ff, 0x8000ffff    ; 014c4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v2
    dd 0xbe8000ff, 0xffff0000    ; 014cc: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00030000, 0x03400502    ; 014d4: v_dual_lshrrev_b32 v2, 16, v3 :: v_dual_bitop2_b32 v3, s0, v5 bitop3:0x40
    dd 0xd4410000, 0x02020aff, 0x8000ffff    ; 014e0: v_cmp_lt_i32_e64 s0, 0x8000ffff, v5
    dd 0xbe8100ff, 0xffff0000    ; 014ec: s_mov_b32 s1, 0xffff0000
    dd 0xbf8704b9    ; 014f4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00060001, 0x06400705    ; 014f8: v_dual_lshrrev_b32 v5, 16, v6 :: v_dual_bitop2_b32 v6, s1, v7 bitop3:0x40
    dd 0xd4410001, 0x02020eff, 0x8000ffff    ; 01504: v_cmp_lt_i32_e64 s1, 0x8000ffff, v7
    dd 0xbe8200ff, 0xffff0000    ; 01510: s_mov_b32 s2, 0xffff0000
    dd 0xcf552090, 0x00080002, 0x08400907    ; 01518: v_dual_lshrrev_b32 v7, 16, v8 :: v_dual_bitop2_b32 v8, s2, v9 bitop3:0x40
    dd 0xd4410002, 0x020212ff, 0x8000ffff    ; 01524: v_cmp_lt_i32_e64 s2, 0x8000ffff, v9
    dd 0xd44d0003, 0x020202ff, 0x00008000    ; 01530: v_cmp_ne_u32_e64 s3, 0x8000, v1
    dd 0x02121480    ; 0153c: v_cndmask_b32_e32 v9, 0, v10, vcc_lo
    dd 0x7c9a04ff, 0x00008000    ; 01540: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0xd5010003, 0x00020680    ; 01548: v_cndmask_b32_e64 v3, 0, v3, s0
    dd 0xd44d0000, 0x02020aff, 0x00008000    ; 01550: v_cmp_ne_u32_e64 s0, 0x8000, v5
    dd 0xd501000a, 0x00060c80    ; 0155c: v_cndmask_b32_e64 v10, 0, v6, s1
    dd 0xd44d0001, 0x02020eff, 0x00008000    ; 01564: v_cmp_ne_u32_e64 s1, 0x8000, v7
    dd 0xcf249080, 0x02080080, 0x0103010b    ; 01570: v_dual_cndmask_b32 v11, 0, v8, s2 :: v_dual_cndmask_b32 v1, 0, v1, s3
    dd 0xbf870114    ; 0157c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249080, 0x6a020080, 0x05000502    ; 01580: v_dual_cndmask_b32 v2, 0, v2, vcc_lo :: v_dual_cndmask_b32 v5, 0, v5, s0
    dd 0xcf252080, 0x01070101, 0x0654090c    ; 0158c: v_dual_cndmask_b32 v12, 0, v7, s1 :: v_dual_bitop2_b32 v6, v1, v9 bitop3:0x54
    dd 0xbf870192    ; 01598: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x380e0702    ; 0159c: v_or_b32_e32 v7, v2, v3
    dd 0x38101505    ; 015a0: v_or_b32_e32 v8, v5, v10
    dd 0xbf870003    ; 015a4: s_delay_alu instid0(VALU_DEP_3)
    dd 0x3812170c    ; 015a8: v_or_b32_e32 v9, v12, v11
    dd 0xbf880f9f    ; 015ac: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0920, 0x00000604    ; 015b0: ds_store_b128 v4, v[6:9] offset:2336
    dd 0x8c7e117e    ; 015b8: s_or_b32 exec_lo, exec_lo, s17
    dd 0xbfc60000    ; 015bc: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 015c0: s_barrier_signal -1
    dd 0xbe810080    ; 015c4: s_mov_b32 s1, 0
    dd 0xcf552083, 0x00000087, 0x0240000f    ; 015c8: v_dual_lshrrev_b32 v15, 3, v0 :: v_dual_bitop2_b32 v2, 7, v0 bitop3:0x40
    dd 0x7e020280    ; 015d4: v_mov_b32_e32 v1, 0
    dd 0xbe80000f    ; 015d8: s_mov_b32 s0, s15
    dd 0xbf870009    ; 015dc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x84808100    ; 015e0: s_lshl_b64 s[0:1], s[0:1], 1
    dd 0xbf02800e    ; 015e4: s_cmp_gt_i32 s14, 0
    dd 0xd6560000, 0x00c90702    ; 015e8: v_lshl_or_b32 v0, v2, 3, s50
    dd 0x980d80c1    ; 015f0: s_cselect_b32 s13, -1, 0
    dd 0xbf02810e    ; 015f4: s_cmp_gt_i32 s14, 1
    dd 0x30040484    ; 015f8: v_lshlrev_b32_e32 v2, 4, v2
    dd 0x980c80c1    ; 015fc: s_cselect_b32 s12, -1, 0
    dd 0xd6fa0000, 0x04009c2f    ; 01600: v_mad_nc_u64_u32 v[0:1], s47, s78, v[0:1]
    dd 0xbf02820e    ; 01608: s_cmp_gt_i32 s14, 2
    dd 0xbf94ffff    ; 0160c: s_barrier_wait 0xffff
    dd 0x980380c1    ; 01610: s_cselect_b32 s3, -1, 0
    dd 0xbf02830e    ; 01614: s_cmp_gt_i32 s14, 3
    dd 0xd60b000e, 0x0409ff0f, 0x00000090    ; 01618: v_mad_u32_u24 v14, v15, 0x90, v2
    dd 0x980280c1    ; 01624: s_cselect_b32 s2, -1, 0
    dd 0xbf8700a2    ; 01628: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3e000081    ; 0162c: v_lshlrev_b64_e32 v[0:1], 1, v[0:1]
    dd 0x8b6a147e    ; 01630: s_and_b32 vcc_lo, exec_lo, s20
    dd 0x50140004    ; 01634: v_add_nc_u64_e32 v[10:11], s[4:5], v[0:1]
    dd 0xbf88ff83    ; 01638: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50100006    ; 0163c: v_add_nc_u64_e32 v[8:9], s[6:7], v[0:1]
    dd 0x500c0008    ; 01640: v_add_nc_u64_e32 v[6:7], s[8:9], v[0:1]
    dd 0x5008000a    ; 01644: v_add_nc_u64_e32 v[4:5], s[10:11], v[0:1]
    dd 0xbfa30398    ; 01648: s_cbranch_vccz 920
    dd 0x4a1e1e22    ; 0164c: v_add_nc_u32_e32 v15, s34, v15
    dd 0xbf880f9f    ; 01650: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x0000000e    ; 01654: ds_load_b128 v[0:3], v14
    dd 0x8b6a0d7e    ; 0165c: s_and_b32 vcc_lo, exec_lo, s13
    dd 0xd6fa000c, 0x02021e00    ; 01660: v_mad_nc_u64_u32 v[12:13], s0, v15, 0
    dd 0xbf870001    ; 01668: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04361e01    ; 0166c: v_mad_u32 v13, s1, v15, v13
    dd 0xbfa30009    ; 01674: s_cbranch_vccz 9
    dd 0xbf870001    ; 01678: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 0167c: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 01680: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01684: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 01688: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x00000010    ; 0168c: global_store_b128 v[16:17], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 01698: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b047e0c    ; 0169c: s_and_b32 s4, s12, exec_lo
    dd 0xbfa20746    ; 016a0: s_cbranch_scc1 1862
    dd 0x8b047e03    ; 016a4: s_and_b32 s4, s3, exec_lo
    dd 0xbfa2074f    ; 016a8: s_cbranch_scc1 1871
    dd 0x8b047e02    ; 016ac: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10008    ; 016b0: s_cbranch_scc0 8
    dd 0x5018090c    ; 016b4: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 016b8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 016bc: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 016c0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x0000000c    ; 016c4: global_store_b128 v[12:13], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 016d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a201e90    ; 016d4: v_add_nc_u32_e32 v16, 16, v15
    dd 0xbfc60000    ; 016d8: s_wait_dscnt 0x0
    dd 0xdbfc0900, 0x0000000e    ; 016dc: ds_load_b128 v[0:3], v14 offset:2304
    dd 0x8b040d7e    ; 016e4: s_and_b32 s4, exec_lo, s13
    dd 0xd6fa000c, 0x02022000    ; 016e8: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 016f0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 016f4: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10009    ; 016fc: s_cbranch_scc0 9
    dd 0xbf870001    ; 01700: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 01704: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 01708: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 0170c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 01710: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x00000010    ; 01714: global_store_b128 v[16:17], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 01720: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b047e0c    ; 01724: s_and_b32 s4, s12, exec_lo
    dd 0xbfa2073b    ; 01728: s_cbranch_scc1 1851
    dd 0x8b047e03    ; 0172c: s_and_b32 s4, s3, exec_lo
    dd 0xbfa20744    ; 01730: s_cbranch_scc1 1860
    dd 0x8b047e02    ; 01734: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10008    ; 01738: s_cbranch_scc0 8
    dd 0x5018090c    ; 0173c: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 01740: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01744: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 01748: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x0000000c    ; 0174c: global_store_b128 v[12:13], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 01758: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a201ea0    ; 0175c: v_add_nc_u32_e32 v16, 32, v15
    dd 0xbfc60000    ; 01760: s_wait_dscnt 0x0
    dd 0xdbfc1200, 0x0000000e    ; 01764: ds_load_b128 v[0:3], v14 offset:4608
    dd 0x8b040d7e    ; 0176c: s_and_b32 s4, exec_lo, s13
    dd 0xd6fa000c, 0x02022000    ; 01770: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 01778: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 0177c: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10009    ; 01784: s_cbranch_scc0 9
    dd 0xbf870001    ; 01788: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 0178c: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 01790: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01794: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 01798: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x00000010    ; 0179c: global_store_b128 v[16:17], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 017a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b047e0c    ; 017ac: s_and_b32 s4, s12, exec_lo
    dd 0xbfa20730    ; 017b0: s_cbranch_scc1 1840
    dd 0x8b047e03    ; 017b4: s_and_b32 s4, s3, exec_lo
    dd 0xbfa20739    ; 017b8: s_cbranch_scc1 1849
    dd 0x8b047e02    ; 017bc: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10008    ; 017c0: s_cbranch_scc0 8
    dd 0x5018090c    ; 017c4: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 017c8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 017cc: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 017d0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x0000000c    ; 017d4: global_store_b128 v[12:13], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 017e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a1e1eb0    ; 017e4: v_add_nc_u32_e32 v15, 48, v15
    dd 0xbfc60000    ; 017e8: s_wait_dscnt 0x0
    dd 0xdbfc1b00, 0x0000000e    ; 017ec: ds_load_b128 v[0:3], v14 offset:6912
    dd 0x8b040d7e    ; 017f4: s_and_b32 s4, exec_lo, s13
    dd 0xd6fa000c, 0x02021e00    ; 017f8: v_mad_nc_u64_u32 v[12:13], s0, v15, 0
    dd 0xbf870001    ; 01800: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04361e01    ; 01804: v_mad_u32 v13, s1, v15, v13
    dd 0xbfa10009    ; 0180c: s_cbranch_scc0 9
    dd 0xbf870001    ; 01810: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5014150c    ; 01814: v_add_nc_u64_e32 v[10:11], v[12:13], v[10:11]
    dd 0xbfc60000    ; 01818: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 0181c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 01820: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x0000000a    ; 01824: global_store_b128 v[10:11], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 01830: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b007e0c    ; 01834: s_and_b32 s0, s12, exec_lo
    dd 0xbfa20725    ; 01838: s_cbranch_scc1 1829
    dd 0x8b007e03    ; 0183c: s_and_b32 s0, s3, exec_lo
    dd 0xbfa2072e    ; 01840: s_cbranch_scc1 1838
    dd 0x8b007e02    ; 01844: s_and_b32 s0, s2, exec_lo
    dd 0xbfa20737    ; 01848: s_cbranch_scc1 1847
    dd 0xbfa0073e    ; 0184c: s_branch 1854
    dd 0xb8440110    ; 01850: s_mulk_i32 s68, 0x110
    dd 0xaa804e3c    ; 01854: s_mul_u64 s[0:1], s[60:61], s[78:79]
    dd 0x1602ecff, 0x00000110    ; 01858: v_mul_u32_u24_e32 v1, 0x110, v118
    dd 0xbeb30080    ; 01860: s_mov_b32 s51, 0
    dd 0x30040485    ; 01864: v_lshlrev_b32_e32 v2, 5, v2
    dd 0x8b6a147e    ; 01868: s_and_b32 vcc_lo, exec_lo, s20
    dd 0x32080084    ; 0186c: v_lshrrev_b32_e32 v4, 4, v0
    dd 0x87844402    ; 01870: s_lshl2_add_u32 s4, s2, s68
    dd 0x7e060280    ; 01874: v_mov_b32_e32 v3, 0
    dd 0x84808200    ; 01878: s_lshl_b64 s[0:1], s[0:1], 2
    dd 0x30000084    ; 0187c: v_lshlrev_b32_e32 v0, 4, v0
    dd 0x84828232    ; 01880: s_lshl_b64 s[2:3], s[50:51], 2
    dd 0xd6550005, 0x040a0204    ; 01884: v_add3_u32 v5, s4, v1, v2
    dd 0xa980002c    ; 0188c: s_add_nc_u64 s[0:1], s[44:45], s[0:1]
    dd 0xbf870002    ; 01890: s_delay_alu instid0(VALU_DEP_2)
    dd 0x360400ff, 0x000000f0    ; 01894: v_and_b32_e32 v2, 0xf0, v0
    dd 0xa9800200    ; 0189c: s_add_nc_u64 s[0:1], s[0:1], s[2:3]
    dd 0xbf880f9f    ; 018a0: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00006a05    ; 018a4: ds_store_b128 v5, v[106:109]
    dd 0xdb7c0010, 0x00006e05    ; 018ac: ds_store_b128 v5, v[110:113] offset:16
    dd 0xdb7c0040, 0x00006205    ; 018b4: ds_store_b128 v5, v[98:101] offset:64
    dd 0x50000400    ; 018bc: v_add_nc_u64_e32 v[0:1], s[0:1], v[2:3]
    dd 0xdb7c1100, 0x00005a05    ; 018c0: ds_store_b128 v5, v[90:93] offset:4352
    dd 0xdb7c1110, 0x00005e05    ; 018c8: ds_store_b128 v5, v[94:97] offset:4368
    dd 0xdb7c1140, 0x00005205    ; 018d0: ds_store_b128 v5, v[82:85] offset:4416
    dd 0xdb7c1150, 0x00005605    ; 018d8: ds_store_b128 v5, v[86:89] offset:4432
    dd 0xdb7c0050, 0x00006605    ; 018e0: ds_store_b128 v5, v[102:105] offset:80
    dd 0xbfc60000    ; 018e8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 018ec: s_barrier_signal -1
    dd 0xbf94ffff    ; 018f0: s_barrier_wait 0xffff
    dd 0xbfa30607    ; 018f4: s_cbranch_vccz 1543
    dd 0xd60b001e, 0x0409ff04, 0x00000110    ; 018f8: v_mad_u32_u24 v30, v4, 0x110, v2
    dd 0xcf412022, 0x00040022, 0x0654042e    ; 01904: v_dual_add_nc_u32 v46, s34, v4 :: v_dual_bitop2_b32 v6, s34, v4 bitop3:0x54
    dd 0xbf880f83    ; 01910: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x0200001e    ; 01914: ds_load_b128 v[2:5], v30
    dd 0xd6fa0022, 0x02020c31    ; 0191c: v_mad_nc_u64_u32 v[34:35], s49, v6, 0
    dd 0xbf880f9f    ; 01924: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0880, 0x0600001e    ; 01928: ds_load_b128 v[6:9], v30 offset:2176
    dd 0xdbfc1100, 0x0a00001e    ; 01930: ds_load_b128 v[10:13], v30 offset:4352
    dd 0xdbfc1980, 0x0e00001e    ; 01938: ds_load_b128 v[14:17], v30 offset:6528
    dd 0xdbfc2200, 0x1200001e    ; 01940: ds_load_b128 v[18:21], v30 offset:8704
    dd 0xdbfc2a80, 0x1600001e    ; 01948: ds_load_b128 v[22:25], v30 offset:10880
    dd 0xdbfc3300, 0x1a00001e    ; 01950: ds_load_b128 v[26:29], v30 offset:13056
    dd 0xbf88ff83    ; 01958: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc3b80, 0x1e00001e    ; 0195c: ds_load_b128 v[30:33], v30 offset:15232
    dd 0xd6520022, 0x04010522    ; 01964: v_lshl_add_u64 v[34:35], v[34:35], 2, v[0:1]
    dd 0xcf410088, 0x002e0090, 0x26002e24    ; 0196c: v_dual_add_nc_u32 v36, 8, v46 :: v_dual_add_nc_u32 v38, 16, v46
    dd 0xcf410098, 0x002e00a0, 0x2a002e28    ; 01978: v_dual_add_nc_u32 v40, 24, v46 :: v_dual_add_nc_u32 v42, 32, v46
    dd 0x4a585ca8    ; 01984: v_add_nc_u32_e32 v44, 40, v46
    dd 0xbf870213    ; 01988: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6fa0024, 0x02024831    ; 0198c: v_mad_nc_u64_u32 v[36:37], s49, v36, 0
    dd 0xd6fa0026, 0x02024c31    ; 01994: v_mad_nc_u64_u32 v[38:39], s49, v38, 0
    dd 0xbf870004    ; 0199c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6fa0028, 0x02025031    ; 019a0: v_mad_nc_u64_u32 v[40:41], s49, v40, 0
    dd 0xd6fa002a, 0x02025431    ; 019a8: v_mad_nc_u64_u32 v[42:43], s49, v42, 0
    dd 0xd6fa002c, 0x02025831    ; 019b0: v_mad_nc_u64_u32 v[44:45], s49, v44, 0
    dd 0xbfc60007    ; 019b8: s_wait_dscnt 0x7
    dd 0xbf888f9f    ; 019bc: s_wait_alu depctr_va_vdst(8)
    dd 0xee07407c, 0x01000000, 0x00000022    ; 019c0: global_store_b128 v[34:35], v[2:5], off
    dd 0xcf4100b0, 0x002e00b8, 0x2e002e2f    ; 019cc: v_dual_add_nc_u32 v47, 48, v46 :: v_dual_add_nc_u32 v46, 56, v46
    dd 0xbfc50000    ; 019d8: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 019dc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6520002, 0x04010524    ; 019e0: v_lshl_add_u64 v[2:3], v[36:37], 2, v[0:1]
    dd 0xd6520004, 0x04010526    ; 019e8: v_lshl_add_u64 v[4:5], v[38:39], 2, v[0:1]
    dd 0xd6520022, 0x04010528    ; 019f0: v_lshl_add_u64 v[34:35], v[40:41], 2, v[0:1]
    dd 0xd6fa0024, 0x02025e31    ; 019f8: v_mad_nc_u64_u32 v[36:37], s49, v47, 0
    dd 0xd6fa0026, 0x02025c31    ; 01a00: v_mad_nc_u64_u32 v[38:39], s49, v46, 0
    dd 0xd6520028, 0x0401052a    ; 01a08: v_lshl_add_u64 v[40:41], v[42:43], 2, v[0:1]
    dd 0xd652002a, 0x0401052c    ; 01a10: v_lshl_add_u64 v[42:43], v[44:45], 2, v[0:1]
    dd 0xbfc60006    ; 01a18: s_wait_dscnt 0x6
    dd 0xbf886f9f    ; 01a1c: s_wait_alu depctr_va_vdst(6)
    dd 0xee07407c, 0x03000000, 0x00000002    ; 01a20: global_store_b128 v[2:3], v[6:9], off
    dd 0xbfc60005    ; 01a2c: s_wait_dscnt 0x5
    dd 0xbf885f9f    ; 01a30: s_wait_alu depctr_va_vdst(5)
    dd 0xee07407c, 0x05000000, 0x00000004    ; 01a34: global_store_b128 v[4:5], v[10:13], off
    dd 0xbfc60004    ; 01a40: s_wait_dscnt 0x4
    dd 0xbf884f9f    ; 01a44: s_wait_alu depctr_va_vdst(4)
    dd 0xee07407c, 0x07000000, 0x00000022    ; 01a48: global_store_b128 v[34:35], v[14:17], off
    dd 0xbfc60003    ; 01a54: s_wait_dscnt 0x3
    dd 0xbf881f9f    ; 01a58: s_wait_alu depctr_va_vdst(1)
    dd 0xee07407c, 0x09000000, 0x00000028    ; 01a5c: global_store_b128 v[40:41], v[18:21], off
    dd 0xbfc50003    ; 01a68: s_wait_xcnt 0x3
    dd 0xbf88ff8f    ; 01a6c: s_wait_alu depctr_vm_vsrc(3)
    dd 0xd6520002, 0x04010524    ; 01a70: v_lshl_add_u64 v[2:3], v[36:37], 2, v[0:1]
    dd 0xd6520000, 0x04010526    ; 01a78: v_lshl_add_u64 v[0:1], v[38:39], 2, v[0:1]
    dd 0xbfc60002    ; 01a80: s_wait_dscnt 0x2
    dd 0xbf882f9f    ; 01a84: s_wait_alu depctr_va_vdst(2)
    dd 0xee07407c, 0x0b000000, 0x0000002a    ; 01a88: global_store_b128 v[42:43], v[22:25], off
    dd 0xbfc60001    ; 01a94: s_wait_dscnt 0x1
    dd 0xbf881f9f    ; 01a98: s_wait_alu depctr_va_vdst(1)
    dd 0xee07407c, 0x0d000000, 0x00000002    ; 01a9c: global_store_b128 v[2:3], v[26:29], off
    dd 0xbfc60000    ; 01aa8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01aac: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x0f000000, 0x00000000    ; 01ab0: global_store_b128 v[0:1], v[30:33], off
    dd 0xbfb60003    ; 01abc: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01ac0: s_endpgm
    dd 0xd60b0002, 0x0409ff04, 0x00000090    ; 01ac4: v_mad_u32_u24 v2, v4, 0x90, v2
    dd 0xbe80007e    ; 01ad0: s_mov_b32 s0, exec_lo
    dd 0x7d980821    ; 01ad4: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000e    ; 01ad8: s_cbranch_execz 14
    dd 0x4a060822    ; 01adc: v_add_nc_u32_e32 v3, s34, v4
    dd 0xbf882f83    ; 01ae0: s_wait_alu depctr_va_vdst(2) depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x06000002    ; 01ae4: ds_load_b128 v[6:9], v2
    dd 0xd6fa000a, 0x02020631    ; 01aec: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xbf870001    ; 01af4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0401030a    ; 01af8: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xbfc60000    ; 01b00: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01b04: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 01b08: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 01b14: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01b18: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060890    ; 01b1c: v_or_b32_e32 v3, 16, v4
    dd 0xbe80007e    ; 01b20: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 01b24: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 01b28: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000e    ; 01b2c: s_cbranch_execz 14
    dd 0x4a060622    ; 01b30: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf884f83    ; 01b34: s_wait_alu depctr_va_vdst(4) depctr_vm_vsrc(0)
    dd 0xdbfc0900, 0x06000002    ; 01b38: ds_load_b128 v[6:9], v2 offset:2304
    dd 0xd6fa000a, 0x02020631    ; 01b40: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xbf870001    ; 01b48: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0401030a    ; 01b4c: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xbfc60000    ; 01b54: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01b58: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 01b5c: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 01b68: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01b6c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380608a0    ; 01b70: v_or_b32_e32 v3, 32, v4
    dd 0xbe80007e    ; 01b74: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 01b78: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 01b7c: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000e    ; 01b80: s_cbranch_execz 14
    dd 0x4a060622    ; 01b84: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf886f83    ; 01b88: s_wait_alu depctr_va_vdst(6) depctr_vm_vsrc(0)
    dd 0xdbfc1200, 0x06000002    ; 01b8c: ds_load_b128 v[6:9], v2 offset:4608
    dd 0xd6fa000a, 0x02020631    ; 01b94: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xbf870001    ; 01b9c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0401030a    ; 01ba0: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xbfc60000    ; 01ba8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01bac: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 01bb0: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 01bbc: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01bc0: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380608b0    ; 01bc4: v_or_b32_e32 v3, 48, v4
    dd 0xbe80007e    ; 01bc8: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 01bcc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 01bd0: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5065c    ; 01bd4: s_cbranch_execz 1628
    dd 0xbf88ff83    ; 01bd8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0c0622    ; 01bdc: v_add_nc_u32_e32 v6, s34, v3
    dd 0xbf880f9f    ; 01be0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1b00, 0x02000002    ; 01be4: ds_load_b128 v[2:5], v2 offset:6912
    dd 0xd6fa0006, 0x02020c31    ; 01bec: v_mad_nc_u64_u32 v[6:7], s49, v6, 0
    dd 0xbf870001    ; 01bf4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520000, 0x04010306    ; 01bf8: v_lshl_add_u64 v[0:1], v[6:7], 1, v[0:1]
    dd 0xbfc60000    ; 01c00: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01c04: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x00000000    ; 01c08: global_store_b128 v[0:1], v[2:5], off
    dd 0xbfb60003    ; 01c14: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01c18: s_endpgm
    dd 0x7e243a80    ; 01c1c: v_mov_b64_e32 v[18:19], 0
    dd 0xbe8600c1    ; 01c20: s_mov_b32 s6, -1
    dd 0xd6100002, 0x0205216a    ; 01c24: v_bfe_u32 v2, v106, 16, 1
    dd 0xd6100003, 0x02052162    ; 01c2c: v_bfe_u32 v3, v98, 16, 1
    dd 0xbf88ff83    ; 01c34: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6100004, 0x0205216b    ; 01c38: v_bfe_u32 v4, v107, 16, 1
    dd 0xd6100005, 0x02052163    ; 01c40: v_bfe_u32 v5, v99, 16, 1
    dd 0xd6100006, 0x0205216c    ; 01c48: v_bfe_u32 v6, v108, 16, 1
    dd 0xd6100007, 0x0205216d    ; 01c50: v_bfe_u32 v7, v109, 16, 1
    dd 0xd6100008, 0x02052164    ; 01c58: v_bfe_u32 v8, v100, 16, 1
    dd 0xd6100009, 0x02052165    ; 01c60: v_bfe_u32 v9, v101, 16, 1
    dd 0xd610000a, 0x0205216e    ; 01c68: v_bfe_u32 v10, v110, 16, 1
    dd 0xd610000b, 0x02052166    ; 01c70: v_bfe_u32 v11, v102, 16, 1
    dd 0xd610000c, 0x0205216f    ; 01c78: v_bfe_u32 v12, v111, 16, 1
    dd 0xd610000d, 0x02052167    ; 01c80: v_bfe_u32 v13, v103, 16, 1
    dd 0xd610000e, 0x02052170    ; 01c88: v_bfe_u32 v14, v112, 16, 1
    dd 0xd610000f, 0x02052168    ; 01c90: v_bfe_u32 v15, v104, 16, 1
    dd 0xd6100010, 0x02052171    ; 01c98: v_bfe_u32 v16, v113, 16, 1
    dd 0xd6100011, 0x02052169    ; 01ca0: v_bfe_u32 v17, v105, 16, 1
    dd 0xd6550002, 0x03fe056a, 0x00007fff    ; 01ca8: v_add3_u32 v2, v106, v2, 0x7fff
    dd 0xd6550003, 0x03fe0762, 0x00007fff    ; 01cb4: v_add3_u32 v3, v98, v3, 0x7fff
    dd 0xd6550004, 0x03fe096b, 0x00007fff    ; 01cc0: v_add3_u32 v4, v107, v4, 0x7fff
    dd 0xd6550005, 0x03fe0b63, 0x00007fff    ; 01ccc: v_add3_u32 v5, v99, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d6c, 0x00007fff    ; 01cd8: v_add3_u32 v6, v108, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f6d, 0x00007fff    ; 01ce4: v_add3_u32 v7, v109, v7, 0x7fff
    dd 0xd6550008, 0x03fe1164, 0x00007fff    ; 01cf0: v_add3_u32 v8, v100, v8, 0x7fff
    dd 0xd6550009, 0x03fe1365, 0x00007fff    ; 01cfc: v_add3_u32 v9, v101, v9, 0x7fff
    dd 0xd6550016, 0x03fe156e, 0x00007fff    ; 01d08: v_add3_u32 v22, v110, v10, 0x7fff
    dd 0xd6550017, 0x03fe1766, 0x00007fff    ; 01d14: v_add3_u32 v23, v102, v11, 0x7fff
    dd 0xd6550018, 0x03fe196f, 0x00007fff    ; 01d20: v_add3_u32 v24, v111, v12, 0x7fff
    dd 0xd6550019, 0x03fe1b67, 0x00007fff    ; 01d2c: v_add3_u32 v25, v103, v13, 0x7fff
    dd 0xd655001a, 0x03fe1d70, 0x00007fff    ; 01d38: v_add3_u32 v26, v112, v14, 0x7fff
    dd 0xd655001b, 0x03fe1f68, 0x00007fff    ; 01d44: v_add3_u32 v27, v104, v15, 0x7fff
    dd 0xd655001c, 0x03fe2171, 0x00007fff    ; 01d50: v_add3_u32 v28, v113, v16, 0x7fff
    dd 0xd6550011, 0x03fe2369, 0x00007fff    ; 01d5c: v_add3_u32 v17, v105, v17, 0x7fff
    dd 0x360404ff, 0xffff0000    ; 01d68: v_and_b32_e32 v2, 0xffff0000, v2
    dd 0x361406ff, 0xffff0000    ; 01d70: v_and_b32_e32 v10, 0xffff0000, v3
    dd 0x360608ff, 0xffff0000    ; 01d78: v_and_b32_e32 v3, 0xffff0000, v4
    dd 0x36160aff, 0xffff0000    ; 01d80: v_and_b32_e32 v11, 0xffff0000, v5
    dd 0x36080cff, 0xffff0000    ; 01d88: v_and_b32_e32 v4, 0xffff0000, v6
    dd 0x360a0eff, 0xffff0000    ; 01d90: v_and_b32_e32 v5, 0xffff0000, v7
    dd 0x361810ff, 0xffff0000    ; 01d98: v_and_b32_e32 v12, 0xffff0000, v8
    dd 0x361a12ff, 0xffff0000    ; 01da0: v_and_b32_e32 v13, 0xffff0000, v9
    dd 0x360c2cff, 0xffff0000    ; 01da8: v_and_b32_e32 v6, 0xffff0000, v22
    dd 0x361c2eff, 0xffff0000    ; 01db0: v_and_b32_e32 v14, 0xffff0000, v23
    dd 0x360e30ff, 0xffff0000    ; 01db8: v_and_b32_e32 v7, 0xffff0000, v24
    dd 0x361e32ff, 0xffff0000    ; 01dc0: v_and_b32_e32 v15, 0xffff0000, v25
    dd 0x361034ff, 0xffff0000    ; 01dc8: v_and_b32_e32 v8, 0xffff0000, v26
    dd 0x362036ff, 0xffff0000    ; 01dd0: v_and_b32_e32 v16, 0xffff0000, v27
    dd 0x361238ff, 0xffff0000    ; 01dd8: v_and_b32_e32 v9, 0xffff0000, v28
    dd 0x362222ff, 0xffff0000    ; 01de0: v_and_b32_e32 v17, 0xffff0000, v17
    dd 0x8b6a067e    ; 01de8: s_and_b32 vcc_lo, exec_lo, s6
    dd 0xbfa40107    ; 01dec: s_cbranch_vccnz 263
    dd 0xca220080, 0x1b1a2a81    ; 01df0: v_dual_mov_b32 v27, 0 :: v_dual_lshlrev_b32 v26, 1, v21
    dd 0xca100102, 0x26260104    ; 01df8: v_dual_mov_b32 v38, v2 :: v_dual_mov_b32 v39, v4
    dd 0xca100103, 0x28280105    ; 01e00: v_dual_mov_b32 v40, v3 :: v_dual_mov_b32 v41, v5
    dd 0xbf870003    ; 01e08: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd652001c, 0x0449051a    ; 01e0c: v_lshl_add_u64 v[28:29], v[26:27], 2, v[18:19]
    dd 0xcf448081, 0x0014010a, 0x2a00001a    ; 01e14: v_dual_lshlrev_b32 v26, 1, v20 :: v_dual_mov_b32 v42, v10
    dd 0xca10010c, 0x2b2c010b    ; 01e20: v_dual_mov_b32 v43, v12 :: v_dual_mov_b32 v44, v11
    dd 0xbf880f9f    ; 01e28: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000016, 0x0000001c    ; 01e2c: global_load_b128 v[22:25], v[28:29], off
    dd 0xd6520012, 0x0449051a    ; 01e38: v_lshl_add_u64 v[18:19], v[26:27], 2, v[18:19]
    dd 0xbf880f83    ; 01e40: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xee05c07c, 0x0000001a, 0x0000101c    ; 01e44: global_load_b128 v[26:29], v[28:29], off offset:16
    dd 0xca10010d, 0x2d2e0107    ; 01e50: v_dual_mov_b32 v45, v13 :: v_dual_mov_b32 v46, v7
    dd 0x7e60030f    ; 01e58: v_mov_b32_e32 v48, v15
    dd 0xbf850001    ; 01e5c: s_clause 0x1
    dd 0xee05c07c, 0x0000001e, 0x00000012    ; 01e60: global_load_b128 v[30:33], v[18:19], off
    dd 0xee05c07c, 0x00000022, 0x00001012    ; 01e6c: global_load_b128 v[34:37], v[18:19], off offset:16
    dd 0xbfc50000    ; 01e78: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 01e7c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf208109, 0x00000111, 0x32000012    ; 01e80: v_dual_mov_b32 v18, v9 :: v_dual_mov_b32 v50, v17
    dd 0xbfc00003    ; 01e8c: s_wait_loadcnt 0x3
    dd 0xcf0c3116, 0x00020117, 0x2f000313    ; 01e90: v_dual_mul_f32 v19, v22, v2 :: v_dual_mul_f32 v47, v23, v3
    dd 0xcf0c3119, 0x00040118, 0x33000531    ; 01e9c: v_dual_mul_f32 v49, v25, v4 :: v_dual_mul_f32 v51, v24, v5
    dd 0xbfc00002    ; 01ea8: s_wait_loadcnt 0x2
    dd 0xcc284002, 0x0a020d1a    ; 01eac: v_pk_mul_f32 v[2:3], v[26:27], v[6:7] op_sel_hi:[1,0]
    dd 0xbf870003    ; 01eb4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcc284804, 0x02025d1a    ; 01eb8: v_pk_mul_f32 v[4:5], v[26:27], v[46:47] op_sel:[1,0] op_sel_hi:[0,0]
    dd 0xcc284008, 0x0a02111c    ; 01ec0: v_pk_mul_f32 v[8:9], v[28:29], v[8:9] op_sel_hi:[1,0]
    dd 0xbfc00001    ; 01ec8: s_wait_loadcnt 0x1
    dd 0xc8ca151e, 0x0a125f13    ; 01ecc: v_dual_mul_f32 v10, v30, v10 :: v_dual_sub_f32 v19, v19, v47
    dd 0x065c6333    ; 01ed4: v_add_f32_e32 v46, v51, v49
    dd 0xc8c6171f, 0x0b0c1921    ; 01ed8: v_dual_mul_f32 v11, v31, v11 :: v_dual_mul_f32 v12, v33, v12
    dd 0x101a1b20    ; 01ee0: v_mul_f32_e32 v13, v32, v13
    dd 0xcc294206, 0x5a020902    ; 01ee4: v_pk_add_f32 v[6:7], v[2:3], v[4:5] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294002, 0x1a020902    ; 01eec: v_pk_add_f32 v[2:3], v[2:3], v[4:5]
    dd 0xbfc00000    ; 01ef4: s_wait_loadcnt 0x0
    dd 0xcc28400e, 0x0a021d22    ; 01ef8: v_pk_mul_f32 v[14:15], v[34:35], v[14:15] op_sel_hi:[1,0]
    dd 0xcc28481a, 0x02026122    ; 01f00: v_pk_mul_f32 v[26:27], v[34:35], v[48:49] op_sel:[1,0] op_sel_hi:[0,0]
    dd 0xcc284010, 0x0a022124    ; 01f08: v_pk_mul_f32 v[16:17], v[36:37], v[16:17] op_sel_hi:[1,0]
    dd 0xd6100002, 0x02052113    ; 01f10: v_bfe_u32 v2, v19, 16, 1
    dd 0xd6100004, 0x0205212e    ; 01f18: v_bfe_u32 v4, v46, 16, 1
    dd 0xc948170a, 0x070a190d    ; 01f20: v_dual_sub_f32 v7, v10, v11 :: v_dual_add_f32 v10, v13, v12
    dd 0x32160690    ; 01f28: v_lshrrev_b32_e32 v11, 16, v3
    dd 0xbf870214    ; 01f2c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550002, 0x03fe0513, 0x00007fff    ; 01f30: v_add3_u32 v2, v19, v2, 0x7fff
    dd 0xd6550004, 0x03fe092e, 0x00007fff    ; 01f3c: v_add3_u32 v4, v46, v4, 0x7fff
    dd 0xbf870004    ; 01f48: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd610000c, 0x02052107    ; 01f4c: v_bfe_u32 v12, v7, 16, 1
    dd 0xd610000d, 0x0205210a    ; 01f54: v_bfe_u32 v13, v10, 16, 1
    dd 0x32260c90    ; 01f5c: v_lshrrev_b32_e32 v19, 16, v6
    dd 0x360404ff, 0xffff0000    ; 01f60: v_and_b32_e32 v2, 0xffff0000, v2
    dd 0x360a08ff, 0xffff0000    ; 01f68: v_and_b32_e32 v5, 0xffff0000, v4
    dd 0xd6550004, 0x03fe1907, 0x00007fff    ; 01f70: v_add3_u32 v4, v7, v12, 0x7fff
    dd 0xd6550007, 0x03fe1b0a, 0x00007fff    ; 01f7c: v_add3_u32 v7, v10, v13, 0x7fff
    dd 0x36161681    ; 01f88: v_and_b32_e32 v11, 1, v11
    dd 0x36262681    ; 01f8c: v_and_b32_e32 v19, 1, v19
    dd 0xcc29420c, 0x5a02350e    ; 01f90: v_pk_add_f32 v[12:13], v[14:15], v[26:27] neg_lo:[0,1] neg_hi:[0,1]
    dd 0x361408ff, 0xffff0000    ; 01f98: v_and_b32_e32 v10, 0xffff0000, v4
    dd 0x361a0eff, 0xffff0000    ; 01fa0: v_and_b32_e32 v13, 0xffff0000, v7
    dd 0xd6550003, 0x03fe1703, 0x00007fff    ; 01fa8: v_add3_u32 v3, v3, v11, 0x7fff
    dd 0xd6550004, 0x03fe2706, 0x00007fff    ; 01fb4: v_add3_u32 v4, v6, v19, 0x7fff
    dd 0xcc29400e, 0x1a02350e    ; 01fc0: v_pk_add_f32 v[14:15], v[14:15], v[26:27]
    dd 0xca2a0117, 0x1a0a1890    ; 01fc8: v_dual_mov_b32 v26, v23 :: v_dual_lshrrev_b32 v11, 16, v12
    dd 0xbf870004    ; 01fd0: s_delay_alu instid0(VALU_DEP_4)
    dd 0x360e06ff, 0xffff0000    ; 01fd4: v_and_b32_e32 v7, 0xffff0000, v3
    dd 0xbe8600ff, 0xffff0000    ; 01fdc: s_mov_b32 s6, 0xffff0000
    dd 0xbf870483    ; 01fe4: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x000f0006, 0x06400403    ; 01fe8: v_dual_lshrrev_b32 v3, 16, v15 :: v_dual_bitop2_b32 v6, s6, v4 bitop3:0x40
    dd 0xbf8701a3    ; 01ff4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf212118, 0x00000081, 0x04400b1b    ; 01ff8: v_dual_mov_b32 v27, v24 :: v_dual_bitop2_b32 v4, 1, v11 bitop3:0x40
    dd 0xca100119, 0x1718011d    ; 02004: v_dual_mov_b32 v23, v25 :: v_dual_mov_b32 v24, v29
    dd 0x36060681    ; 0200c: v_and_b32_e32 v3, 1, v3
    dd 0xbf870213    ; 02010: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550004, 0x03fe090c, 0x00007fff    ; 02014: v_add3_u32 v4, v12, v4, 0x7fff
    dd 0xcc28401a, 0x1a024d1a    ; 02020: v_pk_mul_f32 v[26:27], v[26:27], v[38:39]
    dd 0xbf8704c4    ; 02028: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcc284016, 0x1a025116    ; 0202c: v_pk_mul_f32 v[22:23], v[22:23], v[40:41]
    dd 0x7e32031c    ; 02034: v_mov_b32_e32 v25, v28
    dd 0xd6550003, 0x03fe070f, 0x00007fff    ; 02038: v_add3_u32 v3, v15, v3, 0x7fff
    dd 0xbe8600ff, 0xffff0000    ; 02044: s_mov_b32 s6, 0xffff0000
    dd 0xcf21211f, 0x00000006, 0x0e40041c    ; 0204c: v_dual_mov_b32 v28, v31 :: v_dual_bitop2_b32 v14, s6, v4 bitop3:0x40
    dd 0xcc294022, 0x1a022d1a    ; 02058: v_pk_add_f32 v[34:35], v[26:27], v[22:23]
    dd 0xcc284012, 0x0a022518    ; 02060: v_pk_mul_f32 v[18:19], v[24:25], v[18:19] op_sel_hi:[1,0]
    dd 0xcc294216, 0x5a022d1a    ; 02068: v_pk_add_f32 v[22:23], v[26:27], v[22:23] neg_lo:[0,1] neg_hi:[0,1]
    dd 0x361e06ff, 0xffff0000    ; 02070: v_and_b32_e32 v15, 0xffff0000, v3
    dd 0xbf870214    ; 02078: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf215120, 0x00000090, 0x0300221d    ; 0207c: v_dual_mov_b32 v29, v32 :: v_dual_lshrrev_b32 v3, 16, v34
    dd 0xcc294218, 0x5a022508    ; 02088: v_pk_add_f32 v[24:25], v[8:9], v[18:19] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294008, 0x1a022508    ; 02090: v_pk_add_f32 v[8:9], v[8:9], v[18:19]
    dd 0x32082e90    ; 02098: v_lshrrev_b32_e32 v4, 16, v23
    dd 0xbf870214    ; 0209c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc284012, 0x1a02551c    ; 020a0: v_pk_mul_f32 v[18:19], v[28:29], v[42:43]
    dd 0xcf552090, 0x00180081, 0x03400308    ; 020a8: v_dual_lshrrev_b32 v8, 16, v24 :: v_dual_bitop2_b32 v3, 1, v3 bitop3:0x40
    dd 0xbf8701a3    ; 020b4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf552090, 0x00090081, 0x0440040b    ; 020b8: v_dual_lshrrev_b32 v11, 16, v9 :: v_dual_bitop2_b32 v4, 1, v4 bitop3:0x40
    dd 0x7e3e0321    ; 020c4: v_mov_b32_e32 v31, v33
    dd 0xd6550003, 0x03fe0722, 0x00007fff    ; 020c8: v_add3_u32 v3, v34, v3, 0x7fff
    dd 0xbf870214    ; 020d4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x36101081    ; 020d8: v_and_b32_e32 v8, 1, v8
    dd 0x36161681    ; 020dc: v_and_b32_e32 v11, 1, v11
    dd 0xd6550004, 0x03fe0917, 0x00007fff    ; 020e0: v_add3_u32 v4, v23, v4, 0x7fff
    dd 0xcc284016, 0x1a02591e    ; 020ec: v_pk_mul_f32 v[22:23], v[30:31], v[44:45]
    dd 0x360606ff, 0xffff0000    ; 020f4: v_and_b32_e32 v3, 0xffff0000, v3
    dd 0xd6550008, 0x03fe1118, 0x00007fff    ; 020fc: v_add3_u32 v8, v24, v8, 0x7fff
    dd 0xd6550009, 0x03fe1709, 0x00007fff    ; 02108: v_add3_u32 v9, v9, v11, 0x7fff
    dd 0x360808ff, 0xffff0000    ; 02114: v_and_b32_e32 v4, 0xffff0000, v4
    dd 0xcc294018, 0x1a022d12    ; 0211c: v_pk_add_f32 v[24:25], v[18:19], v[22:23]
    dd 0xcc294212, 0x5a022d12    ; 02124: v_pk_add_f32 v[18:19], v[18:19], v[22:23] neg_lo:[0,1] neg_hi:[0,1]
    dd 0x361010ff, 0xffff0000    ; 0212c: v_and_b32_e32 v8, 0xffff0000, v8
    dd 0xbe8600ff, 0xffff0000    ; 02134: s_mov_b32 s6, 0xffff0000
    dd 0xbf870199    ; 0213c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf212125, 0x00000006, 0x09400916    ; 02140: v_dual_mov_b32 v22, v37 :: v_dual_bitop2_b32 v9, s6, v9 bitop3:0x40
    dd 0xcf555090, 0x00180090, 0x0c00130b    ; 0214c: v_dual_lshrrev_b32 v11, 16, v24 :: v_dual_lshrrev_b32 v12, 16, v19
    dd 0xbf870111    ; 02158: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf212124, 0x00000081, 0x0b400b17    ; 0215c: v_dual_mov_b32 v23, v36 :: v_dual_bitop2_b32 v11, 1, v11 bitop3:0x40
    dd 0x36181881    ; 02168: v_and_b32_e32 v12, 1, v12
    dd 0xbf870192    ; 0216c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc284016, 0x0a026516    ; 02170: v_pk_mul_f32 v[22:23], v[22:23], v[50:51] op_sel_hi:[1,0]
    dd 0xd655000b, 0x03fe1718, 0x00007fff    ; 02178: v_add3_u32 v11, v24, v11, 0x7fff
    dd 0xbf870193    ; 02184: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd655000c, 0x03fe1913, 0x00007fff    ; 02188: v_add3_u32 v12, v19, v12, 0x7fff
    dd 0xcc294212, 0x5a022d10    ; 02194: v_pk_add_f32 v[18:19], v[16:17], v[22:23] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294010, 0x1a022d10    ; 0219c: v_pk_add_f32 v[16:17], v[16:17], v[22:23]
    dd 0xbf870004    ; 021a4: s_delay_alu instid0(VALU_DEP_4)
    dd 0x361616ff, 0xffff0000    ; 021a8: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0xbe8600ff, 0xffff0000    ; 021b0: s_mov_b32 s6, 0xffff0000
    dd 0xbf870483    ; 021b8: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00120006, 0x0c400c10    ; 021bc: v_dual_lshrrev_b32 v16, 16, v18 :: v_dual_bitop2_b32 v12, s6, v12 bitop3:0x40
    dd 0xbf870091    ; 021c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552090, 0x00110081, 0x10401013    ; 021cc: v_dual_lshrrev_b32 v19, 16, v17 :: v_dual_bitop2_b32 v16, 1, v16 bitop3:0x40
    dd 0x36262681    ; 021d8: v_and_b32_e32 v19, 1, v19
    dd 0xbf870112    ; 021dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6550010, 0x03fe2112, 0x00007fff    ; 021e0: v_add3_u32 v16, v18, v16, 0x7fff
    dd 0xd6550011, 0x03fe2711, 0x00007fff    ; 021ec: v_add3_u32 v17, v17, v19, 0x7fff
    dd 0xbf870112    ; 021f8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x362020ff, 0xffff0000    ; 021fc: v_and_b32_e32 v16, 0xffff0000, v16
    dd 0x362222ff, 0xffff0000    ; 02204: v_and_b32_e32 v17, 0xffff0000, v17
    dd 0x1624e8ff, 0x00000050    ; 0220c: v_mul_u32_u24_e32 v18, 0x50, v116
    dd 0xd62a0513, 0x04290102    ; 02214: v_max3_num_f32 v19, |v2|, 0, |v10|
    dd 0x7f2e3880    ; 0221c: v_mov_b16_e32 v23.h, 0
    dd 0xbe8600ff, 0xc3e00000    ; 02220: s_mov_b32 s6, 0xc3e00000
    dd 0xbf870193    ; 02228: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd655001a, 0x04062402    ; 0222c: v_add3_u32 v26, s2, v18, v1
    dd 0xd62a0612, 0x042e0713    ; 02234: v_max3_num_f32 v18, v19, |v3|, |v11|
    dd 0xbf8701a3    ; 0223c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6440018, 0x03fe2f17, 0x07060302    ; 02240: v_perm_b32 v24, v23, v23, 0x7060302
    dd 0xd6440019, 0x03fe2f17, 0x07060302    ; 0224c: v_perm_b32 v25, v23, v23, 0x7060302
    dd 0xd62a0612, 0x04320912    ; 02258: v_max3_num_f32 v18, v18, |v4|, |v12|
    dd 0xd6440016, 0x03fe2f17, 0x07060302    ; 02260: v_perm_b32 v22, v23, v23, 0x7060302
    dd 0x7e2e3997    ; 0226c: v_mov_b16_e32 v23.l, v23.h
    dd 0xbf870093    ; 02270: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0612, 0x04360b12    ; 02274: v_max3_num_f32 v18, v18, |v5|, |v13|
    dd 0xd62a0612, 0x043a0d12    ; 0227c: v_max3_num_f32 v18, v18, |v6|, |v14|
    dd 0xbf870091    ; 02284: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0612, 0x043e0f12    ; 02288: v_max3_num_f32 v18, v18, |v7|, |v15|
    dd 0xd62a0612, 0x04421112    ; 02290: v_max3_num_f32 v18, v18, |v8|, |v16|
    dd 0xbf870091    ; 02298: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0612, 0x04461312    ; 0229c: v_max3_num_f32 v18, v18, |v9|, |v17|
    dd 0xd6730013, 0x02812112    ; 022a4: v_permlane_xor_b32 v19, v18, 16, 32
    dd 0xbf870091    ; 022ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0012, 0x03fe2712, 0x38d1b717    ; 022b0: v_max3_num_f32 v18, v18, v19, 0x38d1b717
    dd 0x102424ff, 0x3b124925    ; 022bc: v_mul_f32_e32 v18, 0x3b124925, v18
    dd 0xbf870091    ; 022c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a2424ff, 0x007fffff    ; 022c8: v_add_nc_u32_e32 v18, 0x7fffff, v18
    dd 0x362624ff, 0xff800000    ; 022d0: v_and_b32_e32 v19, 0xff800000, v18
    dd 0xbf870091    ; 022d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c2626ff, 0x7f000000    ; 022dc: v_sub_nc_u32_e32 v19, 0x7f000000, v19
    dd 0xc8c62702, 0x02022703    ; 022e4: v_dual_mul_f32 v2, v2, v19 :: v_dual_mul_f32 v3, v3, v19
    dd 0xc8c62704, 0x04042705    ; 022ec: v_dual_mul_f32 v4, v4, v19 :: v_dual_mul_f32 v5, v5, v19
    dd 0xc8c62706, 0x06062707    ; 022f4: v_dual_mul_f32 v6, v6, v19 :: v_dual_mul_f32 v7, v7, v19
    dd 0xc8c62708, 0x08082709    ; 022fc: v_dual_mul_f32 v8, v8, v19 :: v_dual_mul_f32 v9, v9, v19
    dd 0xc8c6270a, 0x0a0a270b    ; 02304: v_dual_mul_f32 v10, v10, v19 :: v_dual_mul_f32 v11, v11, v19
    dd 0xc8c6270c, 0x0c0c270d    ; 0230c: v_dual_mul_f32 v12, v12, v19 :: v_dual_mul_f32 v13, v13, v19
    dd 0xc8c6270e, 0x0e0e270f    ; 02314: v_dual_mul_f32 v14, v14, v19 :: v_dual_mul_f32 v15, v15, v19
    dd 0xc8c62710, 0x10102711    ; 0231c: v_dual_mul_f32 v16, v16, v19 :: v_dual_mul_f32 v17, v17, v19
    dd 0xd6310002, 0x03fc0d02, 0x43e00000    ; 02324: v_med3_num_f32 v2, v2, s6, 0x43e00000
    dd 0xd6310003, 0x03fc0d03, 0x43e00000    ; 02330: v_med3_num_f32 v3, v3, s6, 0x43e00000
    dd 0xd6310004, 0x03fc0d04, 0x43e00000    ; 0233c: v_med3_num_f32 v4, v4, s6, 0x43e00000
    dd 0xd6310005, 0x03fc0d05, 0x43e00000    ; 02348: v_med3_num_f32 v5, v5, s6, 0x43e00000
    dd 0xd6310006, 0x03fc0d06, 0x43e00000    ; 02354: v_med3_num_f32 v6, v6, s6, 0x43e00000
    dd 0xd6310007, 0x03fc0d07, 0x43e00000    ; 02360: v_med3_num_f32 v7, v7, s6, 0x43e00000
    dd 0xd6310008, 0x03fc0d08, 0x43e00000    ; 0236c: v_med3_num_f32 v8, v8, s6, 0x43e00000
    dd 0xd6310009, 0x03fc0d09, 0x43e00000    ; 02378: v_med3_num_f32 v9, v9, s6, 0x43e00000
    dd 0xd631000a, 0x03fc0d0a, 0x43e00000    ; 02384: v_med3_num_f32 v10, v10, s6, 0x43e00000
    dd 0xd631000b, 0x03fc0d0b, 0x43e00000    ; 02390: v_med3_num_f32 v11, v11, s6, 0x43e00000
    dd 0xd631000c, 0x03fc0d0c, 0x43e00000    ; 0239c: v_med3_num_f32 v12, v12, s6, 0x43e00000
    dd 0xd631000d, 0x03fc0d0d, 0x43e00000    ; 023a8: v_med3_num_f32 v13, v13, s6, 0x43e00000
    dd 0xd631000e, 0x03fc0d0e, 0x43e00000    ; 023b4: v_med3_num_f32 v14, v14, s6, 0x43e00000
    dd 0xd631000f, 0x03fc0d0f, 0x43e00000    ; 023c0: v_med3_num_f32 v15, v15, s6, 0x43e00000
    dd 0xd6310010, 0x03fc0d10, 0x43e00000    ; 023cc: v_med3_num_f32 v16, v16, s6, 0x43e00000
    dd 0xd6310011, 0x03fc0d11, 0x43e00000    ; 023d8: v_med3_num_f32 v17, v17, s6, 0x43e00000
    dd 0xd7690018, 0x02020702    ; 023e4: v_cvt_pk_fp8_f32 v24.l, v2, v3
    dd 0xd7694018, 0x02020b04    ; 023ec: v_cvt_pk_fp8_f32 v24.h, v4, v5 op_sel:[0,0,1]
    dd 0xd7690019, 0x02020f06    ; 023f4: v_cvt_pk_fp8_f32 v25.l, v6, v7
    dd 0xd7694019, 0x02021308    ; 023fc: v_cvt_pk_fp8_f32 v25.h, v8, v9 op_sel:[0,0,1]
    dd 0xd7690016, 0x0202170a    ; 02404: v_cvt_pk_fp8_f32 v22.l, v10, v11
    dd 0xd7694016, 0x02021b0c    ; 0240c: v_cvt_pk_fp8_f32 v22.h, v12, v13 op_sel:[0,0,1]
    dd 0xd7690017, 0x02021f0e    ; 02414: v_cvt_pk_fp8_f32 v23.l, v14, v15
    dd 0xd7694017, 0x02022310    ; 0241c: v_cvt_pk_fp8_f32 v23.h, v16, v17 op_sel:[0,0,1]
    dd 0xbf880f9f    ; 02424: s_wait_alu depctr_va_vdst(0)
    dd 0xd9380200, 0x0016181a    ; 02428: ds_store_2addr_b64 v26, v[24:25], v[22:23] offset1:2
    dd 0x8b7e007e    ; 02430: s_and_b32 exec_lo, exec_lo, s0
    dd 0xd6560002, 0x00910374    ; 02434: v_lshl_or_b32 v2, v116, 1, s36
    dd 0x32062497    ; 0243c: v_lshrrev_b32_e32 v3, 23, v18
    dd 0xbf880f9f    ; 02440: s_wait_alu depctr_va_vdst(0)
    dd 0xd8781400, 0x00000302    ; 02444: ds_store_b8 v2, v3 offset:5120
    dd 0x8c7e057e    ; 0244c: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf88ff83    ; 02450: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6580002, 0x02404574    ; 02454: v_or3_b32 v2, v116, s34, 16
    dd 0xbf8704a1    ; 0245c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c98042e    ; 02460: v_cmp_gt_u32_e32 vcc_lo, s46, v2
    dd 0x8c066a14    ; 02464: s_or_b32 s6, s20, vcc_lo
    dd 0xbe852006    ; 02468: s_and_saveexec_b32 s5, s6
    dd 0xbfa502c0    ; 0246c: s_cbranch_execz 704
    dd 0x8b047e04    ; 02470: s_and_b32 s4, s4, exec_lo
    dd 0xbfa100b2    ; 02474: s_cbranch_scc0 178
    dd 0xca200080, 0x0302e822    ; 02478: v_dual_mov_b32 v3, 0 :: v_dual_add_nc_u32 v2, s34, v116
    dd 0xbf8700d1    ; 02480: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0xd6520004, 0x01310502    ; 02484: v_lshl_add_u64 v[4:5], v[2:3], 2, s[76:77]
    dd 0xbf880f9f    ; 0248c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000002, 0x00004004    ; 02490: global_load_b32 v2, v[4:5], off offset:64
    dd 0xbfc00000    ; 0249c: s_wait_loadcnt 0x0
    dd 0x3e040488    ; 024a0: v_lshlrev_b64_e32 v[2:3], 8, v[2:3]
    dd 0x5024041e    ; 024a4: v_add_nc_u64_e32 v[18:19], s[30:31], v[2:3]
    dd 0xbfa000a7    ; 024a8: s_branch 167
    dd 0xbe84007e    ; 024ac: s_mov_b32 s4, exec_lo
    dd 0x7d981e21    ; 024b0: v_cmpx_gt_u32_e32 s33, v15
    dd 0xbfa50023    ; 024b4: s_cbranch_execz 35
    dd 0x4a201e22    ; 024b8: v_add_nc_u32_e32 v16, s34, v15
    dd 0xbf880f9f    ; 024bc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x0000000e    ; 024c0: ds_load_b128 v[0:3], v14
    dd 0x8b057e0d    ; 024c8: s_and_b32 s5, s13, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 024cc: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 024d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 024d8: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10009    ; 024e0: s_cbranch_scc0 9
    dd 0xbf870001    ; 024e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 024e8: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 024ec: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 024f0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 024f4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x00000010    ; 024f8: global_store_b128 v[16:17], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 02504: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b057e0c    ; 02508: s_and_b32 s5, s12, exec_lo
    dd 0xbfa20410    ; 0250c: s_cbranch_scc1 1040
    dd 0x8b057e03    ; 02510: s_and_b32 s5, s3, exec_lo
    dd 0xbfa20419    ; 02514: s_cbranch_scc1 1049
    dd 0x8b057e02    ; 02518: s_and_b32 s5, s2, exec_lo
    dd 0xbfa10008    ; 0251c: s_cbranch_scc0 8
    dd 0x5018090c    ; 02520: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 02524: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 02528: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 0252c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x0000000c    ; 02530: global_store_b128 v[12:13], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 0253c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbfc50000    ; 02540: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 02544: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 02548: s_wait_dscnt 0x0
    dd 0x38001e90    ; 0254c: v_or_b32_e32 v0, 16, v15
    dd 0xbe84007e    ; 02550: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 02554: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 02558: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa50023    ; 0255c: s_cbranch_execz 35
    dd 0x4a200022    ; 02560: v_add_nc_u32_e32 v16, s34, v0
    dd 0xbf880f9f    ; 02564: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0900, 0x0000000e    ; 02568: ds_load_b128 v[0:3], v14 offset:2304
    dd 0x8b057e0d    ; 02570: s_and_b32 s5, s13, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 02574: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 0257c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 02580: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10009    ; 02588: s_cbranch_scc0 9
    dd 0xbf870001    ; 0258c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 02590: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 02594: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 02598: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 0259c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x00000010    ; 025a0: global_store_b128 v[16:17], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 025ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b057e0c    ; 025b0: s_and_b32 s5, s12, exec_lo
    dd 0xbfa203fd    ; 025b4: s_cbranch_scc1 1021
    dd 0x8b057e03    ; 025b8: s_and_b32 s5, s3, exec_lo
    dd 0xbfa20406    ; 025bc: s_cbranch_scc1 1030
    dd 0x8b057e02    ; 025c0: s_and_b32 s5, s2, exec_lo
    dd 0xbfa10008    ; 025c4: s_cbranch_scc0 8
    dd 0x5018090c    ; 025c8: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 025cc: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 025d0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 025d4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x0000000c    ; 025d8: global_store_b128 v[12:13], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 025e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbfc50000    ; 025e8: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 025ec: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 025f0: s_wait_dscnt 0x0
    dd 0x38001ea0    ; 025f4: v_or_b32_e32 v0, 32, v15
    dd 0xbe84007e    ; 025f8: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 025fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 02600: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa50023    ; 02604: s_cbranch_execz 35
    dd 0x4a200022    ; 02608: v_add_nc_u32_e32 v16, s34, v0
    dd 0xbf880f9f    ; 0260c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1200, 0x0000000e    ; 02610: ds_load_b128 v[0:3], v14 offset:4608
    dd 0x8b057e0d    ; 02618: s_and_b32 s5, s13, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 0261c: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 02624: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 02628: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10009    ; 02630: s_cbranch_scc0 9
    dd 0xbf870001    ; 02634: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 02638: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 0263c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 02640: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 02644: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x00000010    ; 02648: global_store_b128 v[16:17], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 02654: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b057e0c    ; 02658: s_and_b32 s5, s12, exec_lo
    dd 0xbfa203ea    ; 0265c: s_cbranch_scc1 1002
    dd 0x8b057e03    ; 02660: s_and_b32 s5, s3, exec_lo
    dd 0xbfa203f3    ; 02664: s_cbranch_scc1 1011
    dd 0x8b057e02    ; 02668: s_and_b32 s5, s2, exec_lo
    dd 0xbfa10008    ; 0266c: s_cbranch_scc0 8
    dd 0x5018090c    ; 02670: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 02674: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 02678: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 0267c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x0000000c    ; 02680: global_store_b128 v[12:13], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 0268c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbfc50000    ; 02690: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 02694: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 02698: s_wait_dscnt 0x0
    dd 0x38001eb0    ; 0269c: v_or_b32_e32 v0, 48, v15
    dd 0xbe84007e    ; 026a0: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 026a4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 026a8: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa503a6    ; 026ac: s_cbranch_execz 934
    dd 0x4a1e0022    ; 026b0: v_add_nc_u32_e32 v15, s34, v0
    dd 0xbf880f9f    ; 026b4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1b00, 0x0000000e    ; 026b8: ds_load_b128 v[0:3], v14 offset:6912
    dd 0x8b047e0d    ; 026c0: s_and_b32 s4, s13, exec_lo
    dd 0xd6fa000c, 0x02021e00    ; 026c4: v_mad_nc_u64_u32 v[12:13], s0, v15, 0
    dd 0xbf870001    ; 026cc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04361e01    ; 026d0: v_mad_u32 v13, s1, v15, v13
    dd 0xbfa10009    ; 026d8: s_cbranch_scc0 9
    dd 0xbf870001    ; 026dc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5014150c    ; 026e0: v_add_nc_u64_e32 v[10:11], v[12:13], v[10:11]
    dd 0xbfc60000    ; 026e4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 026e8: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 026ec: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x0000000a    ; 026f0: global_store_b128 v[10:11], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 026fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b007e0c    ; 02700: s_and_b32 s0, s12, exec_lo
    dd 0xbfa203d7    ; 02704: s_cbranch_scc1 983
    dd 0x8b007e03    ; 02708: s_and_b32 s0, s3, exec_lo
    dd 0xbfa203e0    ; 0270c: s_cbranch_scc1 992
    dd 0x8b007e02    ; 02710: s_and_b32 s0, s2, exec_lo
    dd 0xbfa10008    ; 02714: s_cbranch_scc0 8
    dd 0x5008090c    ; 02718: v_add_nc_u64_e32 v[4:5], v[12:13], v[4:5]
    dd 0xbfc60000    ; 0271c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 02720: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 02724: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x00000004    ; 02728: global_store_b128 v[4:5], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 02734: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbfc50000    ; 02738: s_wait_xcnt 0x0
    dd 0xbfb00000    ; 0273c: s_endpgm
    dd 0x7e243a80    ; 02740: v_mov_b64_e32 v[18:19], 0
    dd 0xbe8300c1    ; 02744: s_mov_b32 s3, -1
    dd 0xd6100002, 0x0205215a    ; 02748: v_bfe_u32 v2, v90, 16, 1
    dd 0xd6100003, 0x02052152    ; 02750: v_bfe_u32 v3, v82, 16, 1
    dd 0xbf88ff83    ; 02758: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6100004, 0x0205215b    ; 0275c: v_bfe_u32 v4, v91, 16, 1
    dd 0xd6100005, 0x02052153    ; 02764: v_bfe_u32 v5, v83, 16, 1
    dd 0xd6100006, 0x0205215c    ; 0276c: v_bfe_u32 v6, v92, 16, 1
    dd 0xd6100007, 0x0205215d    ; 02774: v_bfe_u32 v7, v93, 16, 1
    dd 0xd6100008, 0x02052154    ; 0277c: v_bfe_u32 v8, v84, 16, 1
    dd 0xd6100009, 0x02052155    ; 02784: v_bfe_u32 v9, v85, 16, 1
    dd 0xd610000a, 0x0205215e    ; 0278c: v_bfe_u32 v10, v94, 16, 1
    dd 0xd610000b, 0x02052156    ; 02794: v_bfe_u32 v11, v86, 16, 1
    dd 0xd610000c, 0x0205215f    ; 0279c: v_bfe_u32 v12, v95, 16, 1
    dd 0xd610000d, 0x02052157    ; 027a4: v_bfe_u32 v13, v87, 16, 1
    dd 0xd610000e, 0x02052160    ; 027ac: v_bfe_u32 v14, v96, 16, 1
    dd 0xd610000f, 0x02052158    ; 027b4: v_bfe_u32 v15, v88, 16, 1
    dd 0xd6100010, 0x02052161    ; 027bc: v_bfe_u32 v16, v97, 16, 1
    dd 0xd6100011, 0x02052159    ; 027c4: v_bfe_u32 v17, v89, 16, 1
    dd 0xd6550002, 0x03fe055a, 0x00007fff    ; 027cc: v_add3_u32 v2, v90, v2, 0x7fff
    dd 0xd6550003, 0x03fe0752, 0x00007fff    ; 027d8: v_add3_u32 v3, v82, v3, 0x7fff
    dd 0xd6550004, 0x03fe095b, 0x00007fff    ; 027e4: v_add3_u32 v4, v91, v4, 0x7fff
    dd 0xd6550005, 0x03fe0b53, 0x00007fff    ; 027f0: v_add3_u32 v5, v83, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d5c, 0x00007fff    ; 027fc: v_add3_u32 v6, v92, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f5d, 0x00007fff    ; 02808: v_add3_u32 v7, v93, v7, 0x7fff
    dd 0xd6550008, 0x03fe1154, 0x00007fff    ; 02814: v_add3_u32 v8, v84, v8, 0x7fff
    dd 0xd6550009, 0x03fe1355, 0x00007fff    ; 02820: v_add3_u32 v9, v85, v9, 0x7fff
    dd 0xd6550016, 0x03fe155e, 0x00007fff    ; 0282c: v_add3_u32 v22, v94, v10, 0x7fff
    dd 0xd6550017, 0x03fe1756, 0x00007fff    ; 02838: v_add3_u32 v23, v86, v11, 0x7fff
    dd 0xd6550018, 0x03fe195f, 0x00007fff    ; 02844: v_add3_u32 v24, v95, v12, 0x7fff
    dd 0xd6550019, 0x03fe1b57, 0x00007fff    ; 02850: v_add3_u32 v25, v87, v13, 0x7fff
    dd 0xd655001a, 0x03fe1d60, 0x00007fff    ; 0285c: v_add3_u32 v26, v96, v14, 0x7fff
    dd 0xd655001b, 0x03fe1f58, 0x00007fff    ; 02868: v_add3_u32 v27, v88, v15, 0x7fff
    dd 0xd655001c, 0x03fe2161, 0x00007fff    ; 02874: v_add3_u32 v28, v97, v16, 0x7fff
    dd 0xd6550011, 0x03fe2359, 0x00007fff    ; 02880: v_add3_u32 v17, v89, v17, 0x7fff
    dd 0x360404ff, 0xffff0000    ; 0288c: v_and_b32_e32 v2, 0xffff0000, v2
    dd 0x361406ff, 0xffff0000    ; 02894: v_and_b32_e32 v10, 0xffff0000, v3
    dd 0x360608ff, 0xffff0000    ; 0289c: v_and_b32_e32 v3, 0xffff0000, v4
    dd 0x36160aff, 0xffff0000    ; 028a4: v_and_b32_e32 v11, 0xffff0000, v5
    dd 0x36080cff, 0xffff0000    ; 028ac: v_and_b32_e32 v4, 0xffff0000, v6
    dd 0x360a0eff, 0xffff0000    ; 028b4: v_and_b32_e32 v5, 0xffff0000, v7
    dd 0x361810ff, 0xffff0000    ; 028bc: v_and_b32_e32 v12, 0xffff0000, v8
    dd 0x361a12ff, 0xffff0000    ; 028c4: v_and_b32_e32 v13, 0xffff0000, v9
    dd 0x360c2cff, 0xffff0000    ; 028cc: v_and_b32_e32 v6, 0xffff0000, v22
    dd 0x361c2eff, 0xffff0000    ; 028d4: v_and_b32_e32 v14, 0xffff0000, v23
    dd 0x360e30ff, 0xffff0000    ; 028dc: v_and_b32_e32 v7, 0xffff0000, v24
    dd 0x361e32ff, 0xffff0000    ; 028e4: v_and_b32_e32 v15, 0xffff0000, v25
    dd 0x361034ff, 0xffff0000    ; 028ec: v_and_b32_e32 v8, 0xffff0000, v26
    dd 0x362036ff, 0xffff0000    ; 028f4: v_and_b32_e32 v16, 0xffff0000, v27
    dd 0x361238ff, 0xffff0000    ; 028fc: v_and_b32_e32 v9, 0xffff0000, v28
    dd 0x362222ff, 0xffff0000    ; 02904: v_and_b32_e32 v17, 0xffff0000, v17
    dd 0x8b6a037e    ; 0290c: s_and_b32 vcc_lo, exec_lo, s3
    dd 0xbfa40107    ; 02910: s_cbranch_vccnz 263
    dd 0xca220080, 0x19182a81    ; 02914: v_dual_mov_b32 v25, 0 :: v_dual_lshlrev_b32 v24, 1, v21
    dd 0xca100102, 0x24240104    ; 0291c: v_dual_mov_b32 v36, v2 :: v_dual_mov_b32 v37, v4
    dd 0xca100103, 0x26260105    ; 02924: v_dual_mov_b32 v38, v3 :: v_dual_mov_b32 v39, v5
    dd 0xbf870003    ; 0292c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd652001a, 0x04490518    ; 02930: v_lshl_add_u64 v[26:27], v[24:25], 2, v[18:19]
    dd 0xcf448081, 0x0014010a, 0x28000018    ; 02938: v_dual_lshlrev_b32 v24, 1, v20 :: v_dual_mov_b32 v40, v10
    dd 0xca10010c, 0x292a010b    ; 02944: v_dual_mov_b32 v41, v12 :: v_dual_mov_b32 v42, v11
    dd 0xbf880f9f    ; 0294c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000014, 0x0000001a    ; 02950: global_load_b128 v[20:23], v[26:27], off
    dd 0xd6520012, 0x04490518    ; 0295c: v_lshl_add_u64 v[18:19], v[24:25], 2, v[18:19]
    dd 0xbf880f83    ; 02964: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xee05c07c, 0x00000018, 0x0000101a    ; 02968: global_load_b128 v[24:27], v[26:27], off offset:16
    dd 0xca10010d, 0x2b2c0107    ; 02974: v_dual_mov_b32 v43, v13 :: v_dual_mov_b32 v44, v7
    dd 0x7e5c030f    ; 0297c: v_mov_b32_e32 v46, v15
    dd 0xbf850001    ; 02980: s_clause 0x1
    dd 0xee05c07c, 0x0000001c, 0x00000012    ; 02984: global_load_b128 v[28:31], v[18:19], off
    dd 0xee05c07c, 0x00000020, 0x00001012    ; 02990: global_load_b128 v[32:35], v[18:19], off offset:16
    dd 0xbfc50000    ; 0299c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 029a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf208109, 0x00000111, 0x30000012    ; 029a4: v_dual_mov_b32 v18, v9 :: v_dual_mov_b32 v48, v17
    dd 0xbfc00003    ; 029b0: s_wait_loadcnt 0x3
    dd 0xcf0c3114, 0x00020115, 0x2d000313    ; 029b4: v_dual_mul_f32 v19, v20, v2 :: v_dual_mul_f32 v45, v21, v3
    dd 0xcf0c3117, 0x00040116, 0x3100052f    ; 029c0: v_dual_mul_f32 v47, v23, v4 :: v_dual_mul_f32 v49, v22, v5
    dd 0xbfc00002    ; 029cc: s_wait_loadcnt 0x2
    dd 0xcc284002, 0x0a020d18    ; 029d0: v_pk_mul_f32 v[2:3], v[24:25], v[6:7] op_sel_hi:[1,0]
    dd 0xbf870003    ; 029d8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcc284804, 0x02025918    ; 029dc: v_pk_mul_f32 v[4:5], v[24:25], v[44:45] op_sel:[1,0] op_sel_hi:[0,0]
    dd 0xcc284008, 0x0a02111a    ; 029e4: v_pk_mul_f32 v[8:9], v[26:27], v[8:9] op_sel_hi:[1,0]
    dd 0xbfc00001    ; 029ec: s_wait_loadcnt 0x1
    dd 0xc8ca151c, 0x0a125b13    ; 029f0: v_dual_mul_f32 v10, v28, v10 :: v_dual_sub_f32 v19, v19, v45
    dd 0x06585f31    ; 029f8: v_add_f32_e32 v44, v49, v47
    dd 0xc8c6171d, 0x0b0c191f    ; 029fc: v_dual_mul_f32 v11, v29, v11 :: v_dual_mul_f32 v12, v31, v12
    dd 0x101a1b1e    ; 02a04: v_mul_f32_e32 v13, v30, v13
    dd 0xcc294206, 0x5a020902    ; 02a08: v_pk_add_f32 v[6:7], v[2:3], v[4:5] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294002, 0x1a020902    ; 02a10: v_pk_add_f32 v[2:3], v[2:3], v[4:5]
    dd 0xbfc00000    ; 02a18: s_wait_loadcnt 0x0
    dd 0xcc28400e, 0x0a021d20    ; 02a1c: v_pk_mul_f32 v[14:15], v[32:33], v[14:15] op_sel_hi:[1,0]
    dd 0xcc284818, 0x02025d20    ; 02a24: v_pk_mul_f32 v[24:25], v[32:33], v[46:47] op_sel:[1,0] op_sel_hi:[0,0]
    dd 0xcc284010, 0x0a022122    ; 02a2c: v_pk_mul_f32 v[16:17], v[34:35], v[16:17] op_sel_hi:[1,0]
    dd 0xd6100002, 0x02052113    ; 02a34: v_bfe_u32 v2, v19, 16, 1
    dd 0xd6100004, 0x0205212c    ; 02a3c: v_bfe_u32 v4, v44, 16, 1
    dd 0xc948170a, 0x070a190d    ; 02a44: v_dual_sub_f32 v7, v10, v11 :: v_dual_add_f32 v10, v13, v12
    dd 0x32160690    ; 02a4c: v_lshrrev_b32_e32 v11, 16, v3
    dd 0xbf870214    ; 02a50: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550002, 0x03fe0513, 0x00007fff    ; 02a54: v_add3_u32 v2, v19, v2, 0x7fff
    dd 0xd6550004, 0x03fe092c, 0x00007fff    ; 02a60: v_add3_u32 v4, v44, v4, 0x7fff
    dd 0xbf870004    ; 02a6c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd610000c, 0x02052107    ; 02a70: v_bfe_u32 v12, v7, 16, 1
    dd 0xd610000d, 0x0205210a    ; 02a78: v_bfe_u32 v13, v10, 16, 1
    dd 0x32260c90    ; 02a80: v_lshrrev_b32_e32 v19, 16, v6
    dd 0x360404ff, 0xffff0000    ; 02a84: v_and_b32_e32 v2, 0xffff0000, v2
    dd 0x360a08ff, 0xffff0000    ; 02a8c: v_and_b32_e32 v5, 0xffff0000, v4
    dd 0xd6550004, 0x03fe1907, 0x00007fff    ; 02a94: v_add3_u32 v4, v7, v12, 0x7fff
    dd 0xd6550007, 0x03fe1b0a, 0x00007fff    ; 02aa0: v_add3_u32 v7, v10, v13, 0x7fff
    dd 0x36161681    ; 02aac: v_and_b32_e32 v11, 1, v11
    dd 0x36262681    ; 02ab0: v_and_b32_e32 v19, 1, v19
    dd 0xcc29420c, 0x5a02310e    ; 02ab4: v_pk_add_f32 v[12:13], v[14:15], v[24:25] neg_lo:[0,1] neg_hi:[0,1]
    dd 0x361408ff, 0xffff0000    ; 02abc: v_and_b32_e32 v10, 0xffff0000, v4
    dd 0x361a0eff, 0xffff0000    ; 02ac4: v_and_b32_e32 v13, 0xffff0000, v7
    dd 0xd6550003, 0x03fe1703, 0x00007fff    ; 02acc: v_add3_u32 v3, v3, v11, 0x7fff
    dd 0xd6550004, 0x03fe2706, 0x00007fff    ; 02ad8: v_add3_u32 v4, v6, v19, 0x7fff
    dd 0xcc29400e, 0x1a02310e    ; 02ae4: v_pk_add_f32 v[14:15], v[14:15], v[24:25]
    dd 0xca2a0115, 0x180a1890    ; 02aec: v_dual_mov_b32 v24, v21 :: v_dual_lshrrev_b32 v11, 16, v12
    dd 0xbf870004    ; 02af4: s_delay_alu instid0(VALU_DEP_4)
    dd 0x360e06ff, 0xffff0000    ; 02af8: v_and_b32_e32 v7, 0xffff0000, v3
    dd 0xbe8300ff, 0xffff0000    ; 02b00: s_mov_b32 s3, 0xffff0000
    dd 0xbf870483    ; 02b08: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x000f0003, 0x06400403    ; 02b0c: v_dual_lshrrev_b32 v3, 16, v15 :: v_dual_bitop2_b32 v6, s3, v4 bitop3:0x40
    dd 0xbf8701a3    ; 02b18: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf212116, 0x00000081, 0x04400b19    ; 02b1c: v_dual_mov_b32 v25, v22 :: v_dual_bitop2_b32 v4, 1, v11 bitop3:0x40
    dd 0xca100117, 0x1516011b    ; 02b28: v_dual_mov_b32 v21, v23 :: v_dual_mov_b32 v22, v27
    dd 0x36060681    ; 02b30: v_and_b32_e32 v3, 1, v3
    dd 0xbf870213    ; 02b34: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550004, 0x03fe090c, 0x00007fff    ; 02b38: v_add3_u32 v4, v12, v4, 0x7fff
    dd 0xcc284018, 0x1a024918    ; 02b44: v_pk_mul_f32 v[24:25], v[24:25], v[36:37]
    dd 0xbf8704c4    ; 02b4c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcc284014, 0x1a024d14    ; 02b50: v_pk_mul_f32 v[20:21], v[20:21], v[38:39]
    dd 0x7e2e031a    ; 02b58: v_mov_b32_e32 v23, v26
    dd 0xd6550003, 0x03fe070f, 0x00007fff    ; 02b5c: v_add3_u32 v3, v15, v3, 0x7fff
    dd 0xbe8300ff, 0xffff0000    ; 02b68: s_mov_b32 s3, 0xffff0000
    dd 0xcf21211d, 0x00000003, 0x0e40041a    ; 02b70: v_dual_mov_b32 v26, v29 :: v_dual_bitop2_b32 v14, s3, v4 bitop3:0x40
    dd 0xcc294020, 0x1a022918    ; 02b7c: v_pk_add_f32 v[32:33], v[24:25], v[20:21]
    dd 0xcc284012, 0x0a022516    ; 02b84: v_pk_mul_f32 v[18:19], v[22:23], v[18:19] op_sel_hi:[1,0]
    dd 0xcc294214, 0x5a022918    ; 02b8c: v_pk_add_f32 v[20:21], v[24:25], v[20:21] neg_lo:[0,1] neg_hi:[0,1]
    dd 0x361e06ff, 0xffff0000    ; 02b94: v_and_b32_e32 v15, 0xffff0000, v3
    dd 0xbf870214    ; 02b9c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf21511e, 0x00000090, 0x0300201b    ; 02ba0: v_dual_mov_b32 v27, v30 :: v_dual_lshrrev_b32 v3, 16, v32
    dd 0xcc294216, 0x5a022508    ; 02bac: v_pk_add_f32 v[22:23], v[8:9], v[18:19] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294008, 0x1a022508    ; 02bb4: v_pk_add_f32 v[8:9], v[8:9], v[18:19]
    dd 0x32082a90    ; 02bbc: v_lshrrev_b32_e32 v4, 16, v21
    dd 0xbf870214    ; 02bc0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc284012, 0x1a02511a    ; 02bc4: v_pk_mul_f32 v[18:19], v[26:27], v[40:41]
    dd 0xcf552090, 0x00160081, 0x03400308    ; 02bcc: v_dual_lshrrev_b32 v8, 16, v22 :: v_dual_bitop2_b32 v3, 1, v3 bitop3:0x40
    dd 0xbf8701a3    ; 02bd8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf552090, 0x00090081, 0x0440040b    ; 02bdc: v_dual_lshrrev_b32 v11, 16, v9 :: v_dual_bitop2_b32 v4, 1, v4 bitop3:0x40
    dd 0x7e3a031f    ; 02be8: v_mov_b32_e32 v29, v31
    dd 0xd6550003, 0x03fe0720, 0x00007fff    ; 02bec: v_add3_u32 v3, v32, v3, 0x7fff
    dd 0xbf870214    ; 02bf8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x36101081    ; 02bfc: v_and_b32_e32 v8, 1, v8
    dd 0x36161681    ; 02c00: v_and_b32_e32 v11, 1, v11
    dd 0xd6550004, 0x03fe0915, 0x00007fff    ; 02c04: v_add3_u32 v4, v21, v4, 0x7fff
    dd 0xcc284014, 0x1a02551c    ; 02c10: v_pk_mul_f32 v[20:21], v[28:29], v[42:43]
    dd 0x360606ff, 0xffff0000    ; 02c18: v_and_b32_e32 v3, 0xffff0000, v3
    dd 0xd6550008, 0x03fe1116, 0x00007fff    ; 02c20: v_add3_u32 v8, v22, v8, 0x7fff
    dd 0xd6550009, 0x03fe1709, 0x00007fff    ; 02c2c: v_add3_u32 v9, v9, v11, 0x7fff
    dd 0x360808ff, 0xffff0000    ; 02c38: v_and_b32_e32 v4, 0xffff0000, v4
    dd 0xcc294016, 0x1a022912    ; 02c40: v_pk_add_f32 v[22:23], v[18:19], v[20:21]
    dd 0xcc294212, 0x5a022912    ; 02c48: v_pk_add_f32 v[18:19], v[18:19], v[20:21] neg_lo:[0,1] neg_hi:[0,1]
    dd 0x361010ff, 0xffff0000    ; 02c50: v_and_b32_e32 v8, 0xffff0000, v8
    dd 0xbe8300ff, 0xffff0000    ; 02c58: s_mov_b32 s3, 0xffff0000
    dd 0xbf870199    ; 02c60: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf212123, 0x00000003, 0x09400914    ; 02c64: v_dual_mov_b32 v20, v35 :: v_dual_bitop2_b32 v9, s3, v9 bitop3:0x40
    dd 0xcf555090, 0x00160090, 0x0c00130b    ; 02c70: v_dual_lshrrev_b32 v11, 16, v22 :: v_dual_lshrrev_b32 v12, 16, v19
    dd 0xbf870111    ; 02c7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf212122, 0x00000081, 0x0b400b15    ; 02c80: v_dual_mov_b32 v21, v34 :: v_dual_bitop2_b32 v11, 1, v11 bitop3:0x40
    dd 0x36181881    ; 02c8c: v_and_b32_e32 v12, 1, v12
    dd 0xbf870192    ; 02c90: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc284014, 0x0a026114    ; 02c94: v_pk_mul_f32 v[20:21], v[20:21], v[48:49] op_sel_hi:[1,0]
    dd 0xd655000b, 0x03fe1716, 0x00007fff    ; 02c9c: v_add3_u32 v11, v22, v11, 0x7fff
    dd 0xbf870193    ; 02ca8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd655000c, 0x03fe1913, 0x00007fff    ; 02cac: v_add3_u32 v12, v19, v12, 0x7fff
    dd 0xcc294212, 0x5a022910    ; 02cb8: v_pk_add_f32 v[18:19], v[16:17], v[20:21] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294010, 0x1a022910    ; 02cc0: v_pk_add_f32 v[16:17], v[16:17], v[20:21]
    dd 0xbf870004    ; 02cc8: s_delay_alu instid0(VALU_DEP_4)
    dd 0x361616ff, 0xffff0000    ; 02ccc: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0xbe8300ff, 0xffff0000    ; 02cd4: s_mov_b32 s3, 0xffff0000
    dd 0xbf870483    ; 02cdc: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00120003, 0x0c400c10    ; 02ce0: v_dual_lshrrev_b32 v16, 16, v18 :: v_dual_bitop2_b32 v12, s3, v12 bitop3:0x40
    dd 0xbf870091    ; 02cec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552090, 0x00110081, 0x10401013    ; 02cf0: v_dual_lshrrev_b32 v19, 16, v17 :: v_dual_bitop2_b32 v16, 1, v16 bitop3:0x40
    dd 0x36262681    ; 02cfc: v_and_b32_e32 v19, 1, v19
    dd 0xbf870112    ; 02d00: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6550010, 0x03fe2112, 0x00007fff    ; 02d04: v_add3_u32 v16, v18, v16, 0x7fff
    dd 0xd6550011, 0x03fe2711, 0x00007fff    ; 02d10: v_add3_u32 v17, v17, v19, 0x7fff
    dd 0xbf870112    ; 02d1c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x362020ff, 0xffff0000    ; 02d20: v_and_b32_e32 v16, 0xffff0000, v16
    dd 0x362222ff, 0xffff0000    ; 02d28: v_and_b32_e32 v17, 0xffff0000, v17
    dd 0x1624e8ff, 0x00000050    ; 02d30: v_mul_u32_u24_e32 v18, 0x50, v116
    dd 0xd62a0514, 0x04290102    ; 02d38: v_max3_num_f32 v20, |v2|, 0, |v10|
    dd 0x7f263880    ; 02d40: v_mov_b16_e32 v19.h, 0
    dd 0xbe8300ff, 0xc3e00000    ; 02d44: s_mov_b32 s3, 0xc3e00000
    dd 0xbf870193    ; 02d4c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6550016, 0x04062402    ; 02d50: v_add3_u32 v22, s2, v18, v1
    dd 0xd62a0601, 0x042e0714    ; 02d58: v_max3_num_f32 v1, v20, |v3|, |v11|
    dd 0xbf8701a3    ; 02d60: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6440014, 0x03fe2713, 0x07060302    ; 02d64: v_perm_b32 v20, v19, v19, 0x7060302
    dd 0xd6440015, 0x03fe2713, 0x07060302    ; 02d70: v_perm_b32 v21, v19, v19, 0x7060302
    dd 0xd62a0601, 0x04320901    ; 02d7c: v_max3_num_f32 v1, v1, |v4|, |v12|
    dd 0xd6440012, 0x03fe2713, 0x07060302    ; 02d84: v_perm_b32 v18, v19, v19, 0x7060302
    dd 0x7e263993    ; 02d90: v_mov_b16_e32 v19.l, v19.h
    dd 0xbf870093    ; 02d94: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0601, 0x04360b01    ; 02d98: v_max3_num_f32 v1, v1, |v5|, |v13|
    dd 0xd62a0601, 0x043a0d01    ; 02da0: v_max3_num_f32 v1, v1, |v6|, |v14|
    dd 0xbf870091    ; 02da8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0601, 0x043e0f01    ; 02dac: v_max3_num_f32 v1, v1, |v7|, |v15|
    dd 0xd62a0601, 0x04421101    ; 02db4: v_max3_num_f32 v1, v1, |v8|, |v16|
    dd 0xbf870091    ; 02dbc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0601, 0x04461301    ; 02dc0: v_max3_num_f32 v1, v1, |v9|, |v17|
    dd 0xd6730017, 0x02812101    ; 02dc8: v_permlane_xor_b32 v23, v1, 16, 32
    dd 0xbf870091    ; 02dd0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0001, 0x03fe2f01, 0x38d1b717    ; 02dd4: v_max3_num_f32 v1, v1, v23, 0x38d1b717
    dd 0x100202ff, 0x3b124925    ; 02de0: v_mul_f32_e32 v1, 0x3b124925, v1
    dd 0xbf870091    ; 02de8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0202ff, 0x007fffff    ; 02dec: v_add_nc_u32_e32 v1, 0x7fffff, v1
    dd 0x362e02ff, 0xff800000    ; 02df4: v_and_b32_e32 v23, 0xff800000, v1
    dd 0xbf870091    ; 02dfc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c2e2eff, 0x7f000000    ; 02e00: v_sub_nc_u32_e32 v23, 0x7f000000, v23
    dd 0xc8c62f02, 0x02022f03    ; 02e08: v_dual_mul_f32 v2, v2, v23 :: v_dual_mul_f32 v3, v3, v23
    dd 0xc8c62f04, 0x04042f05    ; 02e10: v_dual_mul_f32 v4, v4, v23 :: v_dual_mul_f32 v5, v5, v23
    dd 0xc8c62f06, 0x06062f07    ; 02e18: v_dual_mul_f32 v6, v6, v23 :: v_dual_mul_f32 v7, v7, v23
    dd 0xc8c62f08, 0x08082f09    ; 02e20: v_dual_mul_f32 v8, v8, v23 :: v_dual_mul_f32 v9, v9, v23
    dd 0xc8c62f0a, 0x0a0a2f0b    ; 02e28: v_dual_mul_f32 v10, v10, v23 :: v_dual_mul_f32 v11, v11, v23
    dd 0xc8c62f0c, 0x0c0c2f0d    ; 02e30: v_dual_mul_f32 v12, v12, v23 :: v_dual_mul_f32 v13, v13, v23
    dd 0xc8c62f0e, 0x0e0e2f0f    ; 02e38: v_dual_mul_f32 v14, v14, v23 :: v_dual_mul_f32 v15, v15, v23
    dd 0xc8c62f10, 0x10102f11    ; 02e40: v_dual_mul_f32 v16, v16, v23 :: v_dual_mul_f32 v17, v17, v23
    dd 0xd6310002, 0x03fc0702, 0x43e00000    ; 02e48: v_med3_num_f32 v2, v2, s3, 0x43e00000
    dd 0xd6310003, 0x03fc0703, 0x43e00000    ; 02e54: v_med3_num_f32 v3, v3, s3, 0x43e00000
    dd 0xd6310004, 0x03fc0704, 0x43e00000    ; 02e60: v_med3_num_f32 v4, v4, s3, 0x43e00000
    dd 0xd6310005, 0x03fc0705, 0x43e00000    ; 02e6c: v_med3_num_f32 v5, v5, s3, 0x43e00000
    dd 0xd6310006, 0x03fc0706, 0x43e00000    ; 02e78: v_med3_num_f32 v6, v6, s3, 0x43e00000
    dd 0xd6310007, 0x03fc0707, 0x43e00000    ; 02e84: v_med3_num_f32 v7, v7, s3, 0x43e00000
    dd 0xd6310008, 0x03fc0708, 0x43e00000    ; 02e90: v_med3_num_f32 v8, v8, s3, 0x43e00000
    dd 0xd6310009, 0x03fc0709, 0x43e00000    ; 02e9c: v_med3_num_f32 v9, v9, s3, 0x43e00000
    dd 0xd631000a, 0x03fc070a, 0x43e00000    ; 02ea8: v_med3_num_f32 v10, v10, s3, 0x43e00000
    dd 0xd631000b, 0x03fc070b, 0x43e00000    ; 02eb4: v_med3_num_f32 v11, v11, s3, 0x43e00000
    dd 0xd631000c, 0x03fc070c, 0x43e00000    ; 02ec0: v_med3_num_f32 v12, v12, s3, 0x43e00000
    dd 0xd631000d, 0x03fc070d, 0x43e00000    ; 02ecc: v_med3_num_f32 v13, v13, s3, 0x43e00000
    dd 0xd631000e, 0x03fc070e, 0x43e00000    ; 02ed8: v_med3_num_f32 v14, v14, s3, 0x43e00000
    dd 0xd631000f, 0x03fc070f, 0x43e00000    ; 02ee4: v_med3_num_f32 v15, v15, s3, 0x43e00000
    dd 0xd6310010, 0x03fc0710, 0x43e00000    ; 02ef0: v_med3_num_f32 v16, v16, s3, 0x43e00000
    dd 0xd6310011, 0x03fc0711, 0x43e00000    ; 02efc: v_med3_num_f32 v17, v17, s3, 0x43e00000
    dd 0xd7690014, 0x02020702    ; 02f08: v_cvt_pk_fp8_f32 v20.l, v2, v3
    dd 0xd7694014, 0x02020b04    ; 02f10: v_cvt_pk_fp8_f32 v20.h, v4, v5 op_sel:[0,0,1]
    dd 0xd7690015, 0x02020f06    ; 02f18: v_cvt_pk_fp8_f32 v21.l, v6, v7
    dd 0xd7694015, 0x02021308    ; 02f20: v_cvt_pk_fp8_f32 v21.h, v8, v9 op_sel:[0,0,1]
    dd 0xd7690012, 0x0202170a    ; 02f28: v_cvt_pk_fp8_f32 v18.l, v10, v11
    dd 0xd7694012, 0x02021b0c    ; 02f30: v_cvt_pk_fp8_f32 v18.h, v12, v13 op_sel:[0,0,1]
    dd 0xd7690013, 0x02021f0e    ; 02f38: v_cvt_pk_fp8_f32 v19.l, v14, v15
    dd 0xd7694013, 0x02022310    ; 02f40: v_cvt_pk_fp8_f32 v19.h, v16, v17 op_sel:[0,0,1]
    dd 0xbf880f9f    ; 02f48: s_wait_alu depctr_va_vdst(0)
    dd 0xd938a2a0, 0x00121416    ; 02f4c: ds_store_2addr_b64 v22, v[20:21], v[18:19] offset0:160 offset1:162
    dd 0x8b7e007e    ; 02f54: s_and_b32 exec_lo, exec_lo, s0
    dd 0xd6560002, 0x00910374    ; 02f58: v_lshl_or_b32 v2, v116, 1, s36
    dd 0x32020297    ; 02f60: v_lshrrev_b32_e32 v1, 23, v1
    dd 0xbf880f9f    ; 02f64: s_wait_alu depctr_va_vdst(0)
    dd 0xd8781420, 0x00000102    ; 02f68: ds_store_b8 v2, v1 offset:5152
    dd 0x8c7e057e    ; 02f70: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbfc60000    ; 02f74: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02f78: s_barrier_signal -1
    dd 0x81003201    ; 02f7c: s_add_co_i32 s0, s1, s50
    dd 0xbe810080    ; 02f80: s_mov_b32 s1, 0
    dd 0xbf88ff83    ; 02f84: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32020082    ; 02f88: v_lshrrev_b32_e32 v1, 2, v0
    dd 0x8b6a147e    ; 02f8c: s_and_b32 vcc_lo, exec_lo, s20
    dd 0x30040084    ; 02f90: v_lshlrev_b32_e32 v2, 4, v0
    dd 0xa9820010    ; 02f94: s_add_nc_u64 s[2:3], s[16:17], s[0:1]
    dd 0x7e0a0280    ; 02f98: v_mov_b32_e32 v5, 0
    dd 0x85008500    ; 02f9c: s_lshr_b32 s0, s0, 5
    dd 0xbf8700a2    ; 02fa0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x360804b0    ; 02fa4: v_and_b32_e32 v4, 48, v2
    dd 0xa9800012    ; 02fa8: s_add_nc_u64 s[0:1], s[18:19], s[0:1]
    dd 0x50040802    ; 02fac: v_add_nc_u64_e32 v[2:3], s[2:3], v[4:5]
    dd 0xbf94ffff    ; 02fb0: s_barrier_wait 0xffff
    dd 0xbfa3001e    ; 02fb4: s_cbranch_vccz 30
    dd 0xd60b0008, 0x0411ff01, 0x00000050    ; 02fb8: v_mad_u32_u24 v8, v1, 0x50, v4
    dd 0x4a020222    ; 02fc4: v_add_nc_u32_e32 v1, s34, v1
    dd 0x8b6a237e    ; 02fc8: s_and_b32 vcc_lo, exec_lo, s35
    dd 0xbf880f9f    ; 02fcc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x04000008    ; 02fd0: ds_load_b128 v[4:7], v8
    dd 0xd6fa000c, 0x040a021c    ; 02fd8: v_mad_nc_u64_u32 v[12:13], s28, v1, v[2:3]
    dd 0xbf88ff83    ; 02fe0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc0a00, 0x08000008    ; 02fe4: ds_load_b128 v[8:11], v8 offset:2560
    dd 0x4a0202a0    ; 02fec: v_add_nc_u32_e32 v1, 32, v1
    dd 0xbf870001    ; 02ff0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fa0002, 0x040a021c    ; 02ff4: v_mad_nc_u64_u32 v[2:3], s28, v1, v[2:3]
    dd 0xbfc60001    ; 02ffc: s_wait_dscnt 0x1
    dd 0xbf882f9f    ; 03000: s_wait_alu depctr_va_vdst(2)
    dd 0xee07407c, 0x02000000, 0x0000000c    ; 03004: global_store_b128 v[12:13], v[4:7], off
    dd 0xbfc60000    ; 03010: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 03014: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x04000000, 0x00000002    ; 03018: global_store_b128 v[2:3], v[8:11], off
    dd 0xbfa30148    ; 03024: s_cbranch_vccz 328
    dd 0x4a020022    ; 03028: v_add_nc_u32_e32 v1, s34, v0
    dd 0xbfa0002b    ; 0302c: s_branch 43
    dd 0xd60b0004, 0x0411ff01, 0x00000050    ; 03030: v_mad_u32_u24 v4, v1, 0x50, v4
    dd 0xbe82007e    ; 0303c: s_mov_b32 s2, exec_lo
    dd 0x7d980221    ; 03040: v_cmpx_gt_u32_e32 s33, v1
    dd 0xbfa5000b    ; 03044: s_cbranch_execz 11
    dd 0x4a0a0222    ; 03048: v_add_nc_u32_e32 v5, s34, v1
    dd 0xbf880f9f    ; 0304c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x06000004    ; 03050: ds_load_b128 v[6:9], v4
    dd 0xd6fa000a, 0x040a0a1c    ; 03058: v_mad_nc_u64_u32 v[10:11], s28, v5, v[2:3]
    dd 0xbfc60000    ; 03060: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 03064: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 03068: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 03074: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 03078: s_or_b32 exec_lo, exec_lo, s2
    dd 0x380202a0    ; 0307c: v_or_b32_e32 v1, 32, v1
    dd 0xbe82007e    ; 03080: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03084: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980221    ; 03088: v_cmpx_gt_u32_e32 s33, v1
    dd 0xbfa5000b    ; 0308c: s_cbranch_execz 11
    dd 0x4a020222    ; 03090: v_add_nc_u32_e32 v1, s34, v1
    dd 0xbf880f83    ; 03094: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfc0a00, 0x04000004    ; 03098: ds_load_b128 v[4:7], v4 offset:2560
    dd 0xd6fa0002, 0x040a021c    ; 030a0: v_mad_nc_u64_u32 v[2:3], s28, v1, v[2:3]
    dd 0xbfc60000    ; 030a8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 030ac: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x02000000, 0x00000002    ; 030b0: global_store_b128 v[2:3], v[4:7], off
    dd 0xbfc50000    ; 030bc: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 030c0: s_or_b32 exec_lo, exec_lo, s2
    dd 0x8982c021    ; 030c4: s_min_u32 s2, s33, 64
    dd 0xbf870009    ; 030c8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7c980002    ; 030cc: v_cmp_gt_u32_e32 vcc_lo, s2, v0
    dd 0xbe82206a    ; 030d0: s_and_saveexec_b32 s2, vcc_lo
    dd 0xbfa5011c    ; 030d4: s_cbranch_execz 284
    dd 0x38020022    ; 030d8: v_or_b32_e32 v1, s34, v0
    dd 0xbf88ff83    ; 030dc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30040081    ; 030e0: v_lshlrev_b32_e32 v2, 1, v0
    dd 0xbf870002    ; 030e4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6fa0000, 0x0002021d    ; 030e8: v_mad_nc_u64_u32 v[0:1], s29, v1, s[0:1]
    dd 0xbf880f9f    ; 030f0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f01400, 0x02000002    ; 030f4: ds_load_u16 v2, v2 offset:5120
    dd 0xbfc60000    ; 030fc: s_wait_dscnt 0x0
    dd 0xee06407c, 0x01000000, 0x00000000    ; 03100: global_store_b16 v[0:1], v2, off
    dd 0xbfb60003    ; 0310c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 03110: s_endpgm
    dd 0xd60b0002, 0x0409ff04, 0x00000110    ; 03114: v_mad_u32_u24 v2, v4, 0x110, v2
    dd 0xbe80007e    ; 03120: s_mov_b32 s0, exec_lo
    dd 0x7d980821    ; 03124: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000e    ; 03128: s_cbranch_execz 14
    dd 0x38060822    ; 0312c: v_or_b32_e32 v3, s34, v4
    dd 0xbf882f9f    ; 03130: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc0000, 0x06000002    ; 03134: ds_load_b128 v[6:9], v2
    dd 0xd6fa000a, 0x02020631    ; 0313c: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xbf870001    ; 03144: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0401050a    ; 03148: v_lshl_add_u64 v[10:11], v[10:11], 2, v[0:1]
    dd 0xbfc60000    ; 03150: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 03154: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 03158: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 03164: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 03168: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060888    ; 0316c: v_or_b32_e32 v3, 8, v4
    dd 0xbe80007e    ; 03170: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 03174: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 03178: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000e    ; 0317c: s_cbranch_execz 14
    dd 0x4a060622    ; 03180: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf884f83    ; 03184: s_wait_alu depctr_va_vdst(4) depctr_vm_vsrc(0)
    dd 0xdbfc0880, 0x06000002    ; 03188: ds_load_b128 v[6:9], v2 offset:2176
    dd 0xd6fa000a, 0x02020631    ; 03190: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xbf870001    ; 03198: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0401050a    ; 0319c: v_lshl_add_u64 v[10:11], v[10:11], 2, v[0:1]
    dd 0xbfc60000    ; 031a4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 031a8: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 031ac: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 031b8: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 031bc: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060890    ; 031c0: v_or_b32_e32 v3, 16, v4
    dd 0xbe80007e    ; 031c4: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 031c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 031cc: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000e    ; 031d0: s_cbranch_execz 14
    dd 0x4a060622    ; 031d4: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf886f83    ; 031d8: s_wait_alu depctr_va_vdst(6) depctr_vm_vsrc(0)
    dd 0xdbfc1100, 0x06000002    ; 031dc: ds_load_b128 v[6:9], v2 offset:4352
    dd 0xd6fa000a, 0x02020631    ; 031e4: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xbf870001    ; 031ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0401050a    ; 031f0: v_lshl_add_u64 v[10:11], v[10:11], 2, v[0:1]
    dd 0xbfc60000    ; 031f8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 031fc: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 03200: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 0320c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 03210: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060898    ; 03214: v_or_b32_e32 v3, 24, v4
    dd 0xbe80007e    ; 03218: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 0321c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 03220: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000e    ; 03224: s_cbranch_execz 14
    dd 0x4a060622    ; 03228: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf888f83    ; 0322c: s_wait_alu depctr_va_vdst(8) depctr_vm_vsrc(0)
    dd 0xdbfc1980, 0x06000002    ; 03230: ds_load_b128 v[6:9], v2 offset:6528
    dd 0xd6fa000a, 0x02020631    ; 03238: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xbf870001    ; 03240: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0401050a    ; 03244: v_lshl_add_u64 v[10:11], v[10:11], 2, v[0:1]
    dd 0xbfc60000    ; 0324c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 03250: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 03254: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 03260: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 03264: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380608a0    ; 03268: v_or_b32_e32 v3, 32, v4
    dd 0xbe80007e    ; 0326c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 03270: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 03274: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000e    ; 03278: s_cbranch_execz 14
    dd 0x4a060622    ; 0327c: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf88af83    ; 03280: s_wait_alu depctr_va_vdst(10) depctr_vm_vsrc(0)
    dd 0xdbfc2200, 0x06000002    ; 03284: ds_load_b128 v[6:9], v2 offset:8704
    dd 0xd6fa000a, 0x02020631    ; 0328c: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xbf870001    ; 03294: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0401050a    ; 03298: v_lshl_add_u64 v[10:11], v[10:11], 2, v[0:1]
    dd 0xbfc60000    ; 032a0: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 032a4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 032a8: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 032b4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 032b8: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380608a8    ; 032bc: v_or_b32_e32 v3, 40, v4
    dd 0xbe80007e    ; 032c0: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 032c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 032c8: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000e    ; 032cc: s_cbranch_execz 14
    dd 0x4a060622    ; 032d0: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf88cf83    ; 032d4: s_wait_alu depctr_va_vdst(12) depctr_vm_vsrc(0)
    dd 0xdbfc2a80, 0x06000002    ; 032d8: ds_load_b128 v[6:9], v2 offset:10880
    dd 0xd6fa000a, 0x02020631    ; 032e0: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xbf870001    ; 032e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0401050a    ; 032ec: v_lshl_add_u64 v[10:11], v[10:11], 2, v[0:1]
    dd 0xbfc60000    ; 032f4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 032f8: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 032fc: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 03308: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 0330c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380608b0    ; 03310: v_or_b32_e32 v3, 48, v4
    dd 0xbe80007e    ; 03314: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 03318: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 0331c: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000e    ; 03320: s_cbranch_execz 14
    dd 0x4a060622    ; 03324: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf88ef83    ; 03328: s_wait_alu depctr_va_vdst(14) depctr_vm_vsrc(0)
    dd 0xdbfc3300, 0x06000002    ; 0332c: ds_load_b128 v[6:9], v2 offset:13056
    dd 0xd6fa000a, 0x02020631    ; 03334: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xbf870001    ; 0333c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0401050a    ; 03340: v_lshl_add_u64 v[10:11], v[10:11], 2, v[0:1]
    dd 0xbfc60000    ; 03348: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 0334c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 03350: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 0335c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 03360: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380608b8    ; 03364: v_or_b32_e32 v3, 56, v4
    dd 0xbe80007e    ; 03368: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 0336c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 03370: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa50074    ; 03374: s_cbranch_execz 116
    dd 0xbf88ff83    ; 03378: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0c0622    ; 0337c: v_add_nc_u32_e32 v6, s34, v3
    dd 0xbf880f9f    ; 03380: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc3b80, 0x02000002    ; 03384: ds_load_b128 v[2:5], v2 offset:15232
    dd 0xd6fa0006, 0x02020c31    ; 0338c: v_mad_nc_u64_u32 v[6:7], s49, v6, 0
    dd 0xbf870001    ; 03394: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520000, 0x04010506    ; 03398: v_lshl_add_u64 v[0:1], v[6:7], 2, v[0:1]
    dd 0xbfc60000    ; 033a0: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 033a4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x00000000    ; 033a8: global_store_b128 v[0:1], v[2:5], off
    dd 0xbfb60003    ; 033b4: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 033b8: s_endpgm
    dd 0xbf870001    ; 033bc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 033c0: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 033c4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 033c8: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 033cc: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x00000010    ; 033d0: global_store_b128 v[16:17], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 033dc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b047e03    ; 033e0: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1f8b1    ; 033e4: s_cbranch_scc0 63665
    dd 0xbf870001    ; 033e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 033ec: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 033f0: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 033f4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 033f8: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x00000010    ; 033fc: global_store_b128 v[16:17], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 03408: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b047e02    ; 0340c: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2f8a8    ; 03410: s_cbranch_scc1 63656
    dd 0xbfa0f8af    ; 03414: s_branch 63663
    dd 0xbf870001    ; 03418: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 0341c: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 03420: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 03424: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 03428: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x00000010    ; 0342c: global_store_b128 v[16:17], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 03438: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b047e03    ; 0343c: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1f8bc    ; 03440: s_cbranch_scc0 63676
    dd 0xbf870001    ; 03444: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 03448: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 0344c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 03450: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 03454: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x00000010    ; 03458: global_store_b128 v[16:17], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 03464: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b047e02    ; 03468: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2f8b3    ; 0346c: s_cbranch_scc1 63667
    dd 0xbfa0f8ba    ; 03470: s_branch 63674
    dd 0xbf870001    ; 03474: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 03478: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 0347c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 03480: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 03484: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x00000010    ; 03488: global_store_b128 v[16:17], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 03494: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b047e03    ; 03498: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1f8c7    ; 0349c: s_cbranch_scc0 63687
    dd 0xbf870001    ; 034a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 034a4: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 034a8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 034ac: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 034b0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x00000010    ; 034b4: global_store_b128 v[16:17], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 034c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b047e02    ; 034c4: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2f8be    ; 034c8: s_cbranch_scc1 63678
    dd 0xbfa0f8c5    ; 034cc: s_branch 63685
    dd 0xbf870001    ; 034d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5010110c    ; 034d4: v_add_nc_u64_e32 v[8:9], v[12:13], v[8:9]
    dd 0xbfc60000    ; 034d8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 034dc: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 034e0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x00000008    ; 034e4: global_store_b128 v[8:9], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 034f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b007e03    ; 034f4: s_and_b32 s0, s3, exec_lo
    dd 0xbfa1f8d2    ; 034f8: s_cbranch_scc0 63698
    dd 0xbf870001    ; 034fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x500c0d0c    ; 03500: v_add_nc_u64_e32 v[6:7], v[12:13], v[6:7]
    dd 0xbfc60000    ; 03504: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 03508: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 0350c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x00000006    ; 03510: global_store_b128 v[6:7], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 0351c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b007e02    ; 03520: s_and_b32 s0, s2, exec_lo
    dd 0xbfa10008    ; 03524: s_cbranch_scc0 8
    dd 0x5008090c    ; 03528: v_add_nc_u64_e32 v[4:5], v[12:13], v[4:5]
    dd 0xbfc60000    ; 0352c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 03530: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 03534: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x00000004    ; 03538: global_store_b128 v[4:5], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 03544: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbfb60003    ; 03548: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 0354c: s_endpgm
    dd 0xbf870001    ; 03550: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 03554: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 03558: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 0355c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 03560: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x00000010    ; 03564: global_store_b128 v[16:17], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 03570: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b057e03    ; 03574: s_and_b32 s5, s3, exec_lo
    dd 0xbfa1fbe7    ; 03578: s_cbranch_scc0 64487
    dd 0xbf870001    ; 0357c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 03580: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 03584: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 03588: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 0358c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x00000010    ; 03590: global_store_b128 v[16:17], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 0359c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b057e02    ; 035a0: s_and_b32 s5, s2, exec_lo
    dd 0xbfa2fbde    ; 035a4: s_cbranch_scc1 64478
    dd 0xbfa0fbe5    ; 035a8: s_branch 64485
    dd 0xbf870001    ; 035ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 035b0: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 035b4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 035b8: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 035bc: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x00000010    ; 035c0: global_store_b128 v[16:17], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 035cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b057e03    ; 035d0: s_and_b32 s5, s3, exec_lo
    dd 0xbfa1fbfa    ; 035d4: s_cbranch_scc0 64506
    dd 0xbf870001    ; 035d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 035dc: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 035e0: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 035e4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 035e8: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x00000010    ; 035ec: global_store_b128 v[16:17], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 035f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b057e02    ; 035fc: s_and_b32 s5, s2, exec_lo
    dd 0xbfa2fbf1    ; 03600: s_cbranch_scc1 64497
    dd 0xbfa0fbf8    ; 03604: s_branch 64504
    dd 0xbf870001    ; 03608: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 0360c: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 03610: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 03614: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 03618: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x00000010    ; 0361c: global_store_b128 v[16:17], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 03628: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b057e03    ; 0362c: s_and_b32 s5, s3, exec_lo
    dd 0xbfa1fc0d    ; 03630: s_cbranch_scc0 64525
    dd 0xbf870001    ; 03634: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 03638: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 0363c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 03640: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 03644: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x00000010    ; 03648: global_store_b128 v[16:17], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 03654: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b057e02    ; 03658: s_and_b32 s5, s2, exec_lo
    dd 0xbfa2fc04    ; 0365c: s_cbranch_scc1 64516
    dd 0xbfa0fc0b    ; 03660: s_branch 64523
    dd 0xbf870001    ; 03664: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5010110c    ; 03668: v_add_nc_u64_e32 v[8:9], v[12:13], v[8:9]
    dd 0xbfc60000    ; 0366c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 03670: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 03674: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x00000008    ; 03678: global_store_b128 v[8:9], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 03684: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b007e03    ; 03688: s_and_b32 s0, s3, exec_lo
    dd 0xbfa1fc20    ; 0368c: s_cbranch_scc0 64544
    dd 0xbf870001    ; 03690: s_delay_alu instid0(VALU_DEP_1)
    dd 0x500c0d0c    ; 03694: v_add_nc_u64_e32 v[6:7], v[12:13], v[6:7]
    dd 0xbfc60000    ; 03698: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 0369c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 036a0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x001c0000, 0x00000006    ; 036a4: global_store_b128 v[6:7], v[0:3], off th:TH_STORE_NT scope:SCOPE_SYS
    dd 0xbf88ff83    ; 036b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b007e02    ; 036b4: s_and_b32 s0, s2, exec_lo
    dd 0xbfa2fc17    ; 036b8: s_cbranch_scc1 64535
    dd 0xbfa0fc1e    ; 036bc: s_branch 64542
