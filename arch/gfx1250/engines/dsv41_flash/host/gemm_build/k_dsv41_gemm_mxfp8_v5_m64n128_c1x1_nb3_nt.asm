; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; MXFP8 GEMM, 64x128 tile, K step 256, 3 LDS buffers, non-temporal weight loads, filled by tensor_load_to_lds.
; Weights and row counts: C64_GEMM in host/plan/dsv41_step_plan.c.
; LDS 154880 B, kernarg 216 B, code 24176 B.
bits 64

    db 0x00, 0x5d, 0x02, 0x00, 0x00, 0x00, 0x00, 0x00, 0xd8, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xd0, 0x0b, 0x00, 0x00
    db 0x15, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

; ---- code ----
    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xb980081a, 0x00000002    ; 0001c: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_SCHED_MODE, 0, 2), 2
    dd 0xbf850004    ; 00024: s_clause 0x4
    dd 0xf4108100, 0xf8000000    ; 00028: s_load_b512 s[4:19], s[0:1], 0x0 nv
    dd 0xf4108d00, 0xf8000040    ; 00030: s_load_b512 s[52:67], s[0:1], 0x40 nv
    dd 0xf4108900, 0xf8000080    ; 00038: s_load_b512 s[36:51], s[0:1], 0x80 nv
    dd 0xf4103300, 0xf80000d0    ; 00040: s_load_b64 s[76:77], s[0:1], 0xd0 nv
    dd 0xf4104700, 0xf80000c0    ; 00048: s_load_b128 s[28:31], s[0:1], 0xc0 nv
    dd 0xbece0080    ; 00050: s_mov_b32 s78, 0
    dd 0xbfc70000    ; 00054: s_wait_kmcnt 0x0
    dd 0xbf04810e    ; 00058: s_cmp_lt_i32 s14, 1
    dd 0x980080c1    ; 0005c: s_cselect_b32 s0, -1, 0
    dd 0x8101c312    ; 00060: s_add_co_i32 s1, s18, -3
    dd 0xbf8704a9    ; 00064: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xbf0ac201    ; 00068: s_cmp_lt_u32 s1, -2
    dd 0x980180c1    ; 0006c: s_cselect_b32 s1, -1, 0
    dd 0x8c000100    ; 00070: s_or_b32 s0, s0, s1
    dd 0xbf02813e    ; 00074: s_cmp_gt_i32 s62, 1
    dd 0x980180c1    ; 00078: s_cselect_b32 s1, -1, 0
    dd 0x8102ff10, 0xfffff7ff    ; 0007c: s_add_co_i32 s2, s16, 0xfffff7ff
    dd 0x8c000001    ; 00084: s_or_b32 s0, s1, s0
    dd 0xbf0aff02, 0xfffffaff    ; 00088: s_cmp_lt_u32 s2, 0xfffffaff
    dd 0x980180c1    ; 00090: s_cselect_b32 s1, -1, 0
    dd 0x8b02ff10, 0x000000ff    ; 00094: s_and_b32 s2, s16, 0xff
    dd 0x8b03ff0f, 0x0000007f    ; 0009c: s_and_b32 s3, s15, 0x7f
    dd 0x8c000100    ; 000a4: s_or_b32 s0, s0, s1
    dd 0x8c010203    ; 000a8: s_or_b32 s1, s3, s2
    dd 0x980180c1    ; 000ac: s_cselect_b32 s1, -1, 0
    dd 0xbf870499    ; 000b0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000100    ; 000b4: s_or_b32 s0, s0, s1
    dd 0x8b6a007e    ; 000b8: s_and_b32 vcc_lo, exec_lo, s0
    dd 0xbfa416b2    ; 000bc: s_cbranch_vccnz 5810
    dd 0x8100bf0e    ; 000c0: s_add_co_i32 s0, s14, 63
    dd 0x8501870f    ; 000c4: s_lshr_b32 s1, s15, 7
    dd 0x8b028f72    ; 000c8: s_and_b32 s2, ttmp6, 15
    dd 0x9303ff72, 0x0004000c    ; 000cc: s_bfe_u32 s3, ttmp6, 0x4000c
    dd 0xb894199c    ; 000d4: s_getreg_b32 s20, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x85008600    ; 000d8: s_lshr_b32 s0, s0, 6
    dd 0x81038103    ; 000dc: s_add_co_i32 s3, s3, 1
    dd 0x96000001    ; 000e0: s_mul_i32 s0, s1, s0
    dd 0x96030375    ; 000e4: s_mul_i32 s3, ttmp9, s3
    dd 0x7ea00500    ; 000e8: v_readfirstlane_b32 s80, v0
    dd 0x81020302    ; 000ec: s_add_co_i32 s2, s2, s3
    dd 0xbf068014    ; 000f0: s_cmp_eq_u32 s20, 0
    dd 0x98020275    ; 000f4: s_cselect_b32 s2, ttmp9, s2
    dd 0xbf0a8212    ; 000f8: s_cmp_lt_u32 s18, 2
    dd 0xbfa2001a    ; 000fc: s_cbranch_scc1 26
    dd 0xbe836500    ; 00100: s_cvt_f32_u32 s3, s0
    dd 0x81920080    ; 00104: s_sub_co_i32 s18, 0, s0
    dd 0xbf87029a    ; 00108: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd6840003, 0x02010003    ; 0010c: v_s_rcp_f32 s3, s3
    dd 0xa203ff03, 0x4f7ffffe    ; 00114: s_mul_f32 s3, s3, 0x4f7ffffe
    dd 0xbf87059b    ; 0011c: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe836703    ; 00120: s_cvt_u32_f32 s3, s3
    dd 0x96120312    ; 00124: s_mul_i32 s18, s18, s3
    dd 0xbf870499    ; 00128: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96921203    ; 0012c: s_mul_hi_u32 s18, s3, s18
    dd 0x81031203    ; 00130: s_add_co_i32 s3, s3, s18
    dd 0xbf870499    ; 00134: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96830302    ; 00138: s_mul_hi_u32 s3, s2, s3
    dd 0x96120003    ; 0013c: s_mul_i32 s18, s3, s0
    dd 0x81148103    ; 00140: s_add_co_i32 s20, s3, 1
    dd 0x81921202    ; 00144: s_sub_co_i32 s18, s2, s18
    dd 0xbf870009    ; 00148: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81950012    ; 0014c: s_sub_co_i32 s21, s18, s0
    dd 0xbf090012    ; 00150: s_cmp_ge_u32 s18, s0
    dd 0x98030314    ; 00154: s_cselect_b32 s3, s20, s3
    dd 0x98121215    ; 00158: s_cselect_b32 s18, s21, s18
    dd 0x81148103    ; 0015c: s_add_co_i32 s20, s3, 1
    dd 0xbf090012    ; 00160: s_cmp_ge_u32 s18, s0
    dd 0x984e0314    ; 00164: s_cselect_b32 s78, s20, s3
    dd 0x85148550    ; 00168: s_lshr_b32 s20, s80, 5
    dd 0x9603004e    ; 0016c: s_mul_i32 s3, s78, s0
    dd 0xbe926501    ; 00170: s_cvt_f32_u32 s18, s1
    dd 0xbecf0080    ; 00174: s_mov_b32 s79, 0
    dd 0x81950180    ; 00178: s_sub_co_i32 s21, 0, s1
    dd 0xbe800081    ; 0017c: s_mov_b32 s0, 1
    dd 0xd6840012, 0x02010012    ; 00180: v_s_rcp_f32 s18, s18
    dd 0x81820302    ; 00188: s_sub_co_i32 s2, s2, s3
    dd 0xbf870595    ; 0018c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa203ff12, 0x4f7ffffe    ; 00190: s_mul_f32 s3, s18, 0x4f7ffffe
    dd 0xbe836703    ; 00198: s_cvt_u32_f32 s3, s3
    dd 0xbf87049b    ; 0019c: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96150315    ; 001a0: s_mul_i32 s21, s21, s3
    dd 0x96921503    ; 001a4: s_mul_hi_u32 s18, s3, s21
    dd 0xbf870499    ; 001a8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81031203    ; 001ac: s_add_co_i32 s3, s3, s18
    dd 0x96830302    ; 001b0: s_mul_hi_u32 s3, s2, s3
    dd 0xbf8704b9    ; 001b4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x96120103    ; 001b8: s_mul_i32 s18, s3, s1
    dd 0x81158103    ; 001bc: s_add_co_i32 s21, s3, 1
    dd 0x81921202    ; 001c0: s_sub_co_i32 s18, s2, s18
    dd 0x81960112    ; 001c4: s_sub_co_i32 s22, s18, s1
    dd 0xbf090112    ; 001c8: s_cmp_ge_u32 s18, s1
    dd 0x98030315    ; 001cc: s_cselect_b32 s3, s21, s3
    dd 0x98121216    ; 001d0: s_cselect_b32 s18, s22, s18
    dd 0x81158103    ; 001d4: s_add_co_i32 s21, s3, 1
    dd 0xbf090112    ; 001d8: s_cmp_ge_u32 s18, s1
    dd 0x98030315    ; 001dc: s_cselect_b32 s3, s21, s3
    dd 0xbf8704b9    ; 001e0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x96010103    ; 001e4: s_mul_i32 s1, s3, s1
    dd 0x84228603    ; 001e8: s_lshl_b32 s34, s3, 6
    dd 0x81810102    ; 001ec: s_sub_co_i32 s1, s2, s1
    dd 0x84128701    ; 001f0: s_lshl_b32 s18, s1, 7
    dd 0xbf06803f    ; 001f4: s_cmp_eq_u32 s63, 0
    dd 0x98193f10    ; 001f8: s_cselect_b32 s25, s16, s63
    dd 0x85498510    ; 001fc: s_lshr_b32 s73, s16, 5
    dd 0x8a81220e    ; 00200: s_max_u32 s1, s14, s34
    dd 0xbf8704d9    ; 00204: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x81a12201    ; 00208: s_sub_co_i32 s33, s1, s34
    dd 0xbf068014    ; 0020c: s_cmp_eq_u32 s20, 0
    dd 0x980180c1    ; 00210: s_cselect_b32 s1, -1, 0
    dd 0xbf08220e    ; 00214: s_cmp_gt_u32 s14, s34
    dd 0x984180c1    ; 00218: s_cselect_b32 s65, -1, 0
    dd 0x8b014101    ; 0021c: s_and_b32 s1, s1, s65
    dd 0xbf870009    ; 00220: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b017e01    ; 00224: s_and_b32 s1, s1, exec_lo
    dd 0xbfa1001e    ; 00228: s_cbranch_scc0 30
    dd 0xaa824e36    ; 0022c: s_mul_u64 s[2:3], s[54:55], s[78:79]
    dd 0x850a8519    ; 00230: s_lshr_b32 s10, s25, 5
    dd 0xbe8100ff, 0x00024c00    ; 00234: s_mov_b32 s1, 0x24c00
    dd 0x84459049    ; 0023c: s_lshl_b32 s69, s73, 16
    dd 0x84469021    ; 00240: s_lshl_b32 s70, s33, 16
    dd 0xbeca00ff, 0x00010000    ; 00244: s_mov_b32 s74, 0x10000
    dd 0xbec800c0    ; 0024c: s_mov_b32 s72, 64
    dd 0xbec700ff, 0x00400000    ; 00250: s_mov_b32 s71, 0x400000
    dd 0xbec400ff, 0x00200000    ; 00258: s_mov_b32 s68, 0x200000
    dd 0xbea3004f    ; 00260: s_mov_b32 s35, s79
    dd 0xbe8b004f    ; 00264: s_mov_b32 s11, s79
    dd 0xbecb004f    ; 00268: s_mov_b32 s75, s79
    dd 0xaa96220a    ; 0026c: s_mul_u64 s[22:23], s[10:11], s[34:35]
    dd 0xbec9000a    ; 00270: s_mov_b32 s73, s10
    dd 0xa9860616    ; 00274: s_add_nc_u64 s[6:7], s[22:23], s[6:7]
    dd 0xbf870499    ; 00278: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xa9820206    ; 0027c: s_add_nc_u64 s[2:3], s[6:7], s[2:3]
    dd 0x8b03ff03, 0x01ffffff    ; 00280: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbf870499    ; 00288: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe83129f    ; 0028c: s_bitset1_b32 s3, 31
    dd 0xd0710001, 0x7c000000, 0x7c7c4400    ; 00290: tensor_load_to_lds s[0:3], s[68:75]
    dd 0x7e000000    ; 0029c: v_nop
    dd 0xbfa00021    ; 002a0: s_branch 33
    dd 0xbf078214    ; 002a4: s_cmp_lg_u32 s20, 2
    dd 0xbfa2001f    ; 002a8: s_cbranch_scc1 31
    dd 0x84459049    ; 002ac: s_lshl_b32 s69, s73, 16
    dd 0xbecb0080    ; 002b0: s_mov_b32 s75, 0
    dd 0xbeca00ff, 0x00010000    ; 002b4: s_mov_b32 s74, 0x10000
    dd 0xbec80084    ; 002bc: s_mov_b32 s72, 4
    dd 0xbec700ff, 0x00400000    ; 002c0: s_mov_b32 s71, 0x400000
    dd 0xbec600ff, 0x00040000    ; 002c8: s_mov_b32 s70, 0x40000
    dd 0xbec400ff, 0x00200000    ; 002d0: s_mov_b32 s68, 0x200000
    dd 0xaa824e3a    ; 002d8: s_mul_u64 s[2:3], s[58:59], s[78:79]
    dd 0x85068512    ; 002dc: s_lshr_b32 s6, s18, 5
    dd 0xbe8100ff, 0x00025c00    ; 002e0: s_mov_b32 s1, 0x25c00
    dd 0xbe960049    ; 002e8: s_mov_b32 s22, s73
    dd 0xbe87004b    ; 002ec: s_mov_b32 s7, s75
    dd 0xbe97004b    ; 002f0: s_mov_b32 s23, s75
    dd 0xbf870499    ; 002f4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xaa861606    ; 002f8: s_mul_u64 s[6:7], s[6:7], s[22:23]
    dd 0xa9820602    ; 002fc: s_add_nc_u64 s[2:3], s[2:3], s[6:7]
    dd 0xbf870499    ; 00300: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xa9820a02    ; 00304: s_add_nc_u64 s[2:3], s[2:3], s[10:11]
    dd 0x8b03ff03, 0x01ffffff    ; 00308: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbf870499    ; 00310: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe83129f    ; 00314: s_bitset1_b32 s3, 31
    dd 0xd0710001, 0x7c100000, 0x7c7c4400    ; 00318: tensor_load_to_lds s[0:3], s[68:75] th:TH_LOAD_NT
    dd 0x7e000000    ; 00324: v_nop
    dd 0x8b0b8114    ; 00328: s_and_b32 s11, s20, 1
    dd 0xaa824e34    ; 0032c: s_mul_u64 s[2:3], s[52:53], s[78:79]
    dd 0xbe9b0080    ; 00330: s_mov_b32 s27, 0
    dd 0xaa864e38    ; 00334: s_mul_u64 s[6:7], s[56:57], s[78:79]
    dd 0x85178412    ; 00338: s_lshr_b32 s23, s18, 4
    dd 0x84398410    ; 0033c: s_lshl_b32 s57, s16, 4
    dd 0xbe9800a0    ; 00340: s_mov_b32 s24, 32
    dd 0xbe9500ff, 0x01000000    ; 00344: s_mov_b32 s21, 0x1000000
    dd 0xbe9400ff, 0x07700000    ; 0034c: s_mov_b32 s20, 0x7700000
    dd 0x8444850b    ; 00354: s_lshl_b32 s68, s11, 5
    dd 0x8423820b    ; 00358: s_lshl_b32 s35, s11, 2
    dd 0x960aff0b, 0x00002200    ; 0035c: s_mul_i32 s10, s11, 0x2200
    dd 0x8c1a4422    ; 00364: s_or_b32 s26, s34, s68
    dd 0xbe800019    ; 00368: s_mov_b32 s0, s25
    dd 0xbe81001b    ; 0036c: s_mov_b32 s1, s27
    dd 0xbe960039    ; 00370: s_mov_b32 s22, s57
    dd 0xaa801a00    ; 00374: s_mul_u64 s[0:1], s[0:1], s[26:27]
    dd 0x8c1a2317    ; 00378: s_or_b32 s26, s23, s35
    dd 0xbf0ac050    ; 0037c: s_cmp_lt_u32 s80, 64
    dd 0xbe97001b    ; 00380: s_mov_b32 s23, s27
    dd 0x982380c1    ; 00384: s_cselect_b32 s35, -1, 0
    dd 0xaa96161a    ; 00388: s_mul_u64 s[22:23], s[26:27], s[22:23]
    dd 0xbe9a00ff, 0x00010000    ; 0038c: s_mov_b32 s26, 0x10000
    dd 0xbf0aff50, 0x00000080    ; 00394: s_cmp_lt_u32 s80, 0x80
    dd 0xa9840400    ; 0039c: s_add_nc_u64 s[4:5], s[0:1], s[4:5]
    dd 0x984580c1    ; 003a0: s_cselect_b32 s69, -1, 0
    dd 0x84018e0b    ; 003a4: s_lshl_b32 s1, s11, 14
    dd 0xbf084421    ; 003a8: s_cmp_gt_u32 s33, s68
    dd 0xa9be0204    ; 003ac: s_add_nc_u64 s[62:63], s[4:5], s[2:3]
    dd 0xa9820816    ; 003b0: s_add_nc_u64 s[2:3], s[22:23], s[8:9]
    dd 0x984680c1    ; 003b4: s_cselect_b32 s70, -1, 0
    dd 0x8c05ff0a, 0x00018000    ; 003b8: s_or_b32 s5, s10, 0x18000
    dd 0x81804421    ; 003c0: s_sub_co_i32 s0, s33, s68
    dd 0xa9c20602    ; 003c4: s_add_nc_u64 s[66:67], s[2:3], s[6:7]
    dd 0x84169000    ; 003c8: s_lshl_b32 s22, s0, 16
    dd 0xbf08bf50    ; 003cc: s_cmp_gt_u32 s80, 63
    dd 0xbe970015    ; 003d0: s_mov_b32 s23, s21
    dd 0xbfa2000e    ; 003d4: s_cbranch_scc1 14
    dd 0x8b007e46    ; 003d8: s_and_b32 s0, s70, exec_lo
    dd 0xbfa10022    ; 003dc: s_cbranch_scc0 34
    dd 0x8b00ff3f, 0x01ffffff    ; 003e0: s_and_b32 s0, s63, 0x1ffffff
    dd 0xbe840081    ; 003e8: s_mov_b32 s4, 1
    dd 0x8c07ff00, 0x80000000    ; 003ec: s_or_b32 s7, s0, 0x80000000
    dd 0xbe86003e    ; 003f4: s_mov_b32 s6, s62
    dd 0xbfcb000a    ; 003f8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1404    ; 003fc: tensor_load_to_lds s[4:7], s[20:27]
    dd 0x7e000000    ; 00408: v_nop
    dd 0xbfa00016    ; 0040c: s_branch 22
    dd 0x8b007e45    ; 00410: s_and_b32 s0, s69, exec_lo
    dd 0xbfa10014    ; 00414: s_cbranch_scc0 20
    dd 0x8b03ff43, 0x01ffffff    ; 00418: s_and_b32 s3, s67, 0x1ffffff
    dd 0xbe800081    ; 00420: s_mov_b32 s0, 1
    dd 0xbebb0080    ; 00424: s_mov_b32 s59, 0
    dd 0xbeba00ff, 0x00010000    ; 00428: s_mov_b32 s58, 0x10000
    dd 0xbeb80084    ; 00430: s_mov_b32 s56, 4
    dd 0xbeb600ff, 0x00040000    ; 00434: s_mov_b32 s54, 0x40000
    dd 0xbeb50488    ; 0043c: s_brev_b32 s53, 8
    dd 0xbeb400ff, 0x00200000    ; 00440: s_mov_b32 s52, 0x200000
    dd 0xbe820042    ; 00448: s_mov_b32 s2, s66
    dd 0xbe83129f    ; 0044c: s_bitset1_b32 s3, 31
    dd 0xbeb70035    ; 00450: s_mov_b32 s55, s53
    dd 0xbfcb000a    ; 00454: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c3400    ; 00458: tensor_load_to_lds s[0:3], s[52:59] th:TH_LOAD_NT
    dd 0x7e000000    ; 00464: v_nop
    dd 0x8b6a237e    ; 00468: s_and_b32 vcc_lo, exec_lo, s35
    dd 0xbfa30012    ; 0046c: s_cbranch_vccz 18
    dd 0x8b007e46    ; 00470: s_and_b32 s0, s70, exec_lo
    dd 0xbe880081    ; 00474: s_mov_b32 s8, 1
    dd 0xbfa10029    ; 00478: s_cbranch_scc0 41
    dd 0x8109ff0a, 0x0001c400    ; 0047c: s_add_co_i32 s9, s10, 0x1c400
    dd 0xa98aff3e, 0x00000100    ; 00484: s_add_nc_u64 s[10:11], s[62:63], 0x100
    dd 0xbf870499    ; 0048c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b00ff0b, 0x01ffffff    ; 00490: s_and_b32 s0, s11, 0x1ffffff
    dd 0x8c0bff00, 0x80000000    ; 00498: s_or_b32 s11, s0, 0x80000000
    dd 0xbfcb000a    ; 004a0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1408    ; 004a4: tensor_load_to_lds s[8:11], s[20:27]
    dd 0x7e000000    ; 004b0: v_nop
    dd 0xbfa0001a    ; 004b4: s_branch 26
    dd 0x8b007e45    ; 004b8: s_and_b32 s0, s69, exec_lo
    dd 0xbe880081    ; 004bc: s_mov_b32 s8, 1
    dd 0xbfa10017    ; 004c0: s_cbranch_scc0 23
    dd 0x8c09ff01, 0x00008000    ; 004c4: s_or_b32 s9, s1, 0x8000
    dd 0xa98aff42, 0x00001000    ; 004cc: s_add_nc_u64 s[10:11], s[66:67], 0x1000
    dd 0xbebb0080    ; 004d4: s_mov_b32 s59, 0
    dd 0xbeba00ff, 0x00010000    ; 004d8: s_mov_b32 s58, 0x10000
    dd 0xbeb80084    ; 004e0: s_mov_b32 s56, 4
    dd 0xbeb600ff, 0x00040000    ; 004e4: s_mov_b32 s54, 0x40000
    dd 0xbeb50488    ; 004ec: s_brev_b32 s53, 8
    dd 0xbeb400ff, 0x00200000    ; 004f0: s_mov_b32 s52, 0x200000
    dd 0x8b00ff0b, 0x01ffffff    ; 004f8: s_and_b32 s0, s11, 0x1ffffff
    dd 0xbeb70035    ; 00500: s_mov_b32 s55, s53
    dd 0x8c0bff00, 0x80000000    ; 00504: s_or_b32 s11, s0, 0x80000000
    dd 0xbfcb000a    ; 0050c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c3408    ; 00510: tensor_load_to_lds s[8:11], s[52:59] th:TH_LOAD_NT
    dd 0x7e000000    ; 0051c: v_nop
    dd 0xbfcb0001    ; 00520: s_wait_tensorcnt 0x1
    dd 0x3744009f    ; 00524: v_and_b32_e32 v162, 31, v0
    dd 0x3740008f    ; 00528: v_and_b32_e32 v160, 15, v0
    dd 0xcf212080, 0x00000090, 0xa1400096    ; 0052c: v_dual_mov_b32 v150, 0 :: v_dual_bitop2_b32 v161, 16, v0 bitop3:0x40
    dd 0xca100080, 0x97980080    ; 00538: v_dual_mov_b32 v151, 0 :: v_dual_mov_b32 v152, 0
    dd 0xca100080, 0x999a0080    ; 00540: v_dual_mov_b32 v153, 0 :: v_dual_mov_b32 v154, 0
    dd 0xca100080, 0x9b9c0080    ; 00548: v_dual_mov_b32 v155, 0 :: v_dual_mov_b32 v156, 0
    dd 0xca100080, 0x9d8e0080    ; 00550: v_dual_mov_b32 v157, 0 :: v_dual_mov_b32 v142, 0
    dd 0xca100080, 0x8f900080    ; 00558: v_dual_mov_b32 v143, 0 :: v_dual_mov_b32 v144, 0
    dd 0xca100080, 0x91920080    ; 00560: v_dual_mov_b32 v145, 0 :: v_dual_mov_b32 v146, 0
    dd 0xca100080, 0x93940080    ; 00568: v_dual_mov_b32 v147, 0 :: v_dual_mov_b32 v148, 0
    dd 0xca100080, 0x95860080    ; 00570: v_dual_mov_b32 v149, 0 :: v_dual_mov_b32 v134, 0
    dd 0xca100080, 0x87880080    ; 00578: v_dual_mov_b32 v135, 0 :: v_dual_mov_b32 v136, 0
    dd 0xca100080, 0x898a0080    ; 00580: v_dual_mov_b32 v137, 0 :: v_dual_mov_b32 v138, 0
    dd 0xca100080, 0x8b8c0080    ; 00588: v_dual_mov_b32 v139, 0 :: v_dual_mov_b32 v140, 0
    dd 0xca100080, 0x8d7e0080    ; 00590: v_dual_mov_b32 v141, 0 :: v_dual_mov_b32 v126, 0
    dd 0xca100080, 0x7f800080    ; 00598: v_dual_mov_b32 v127, 0 :: v_dual_mov_b32 v128, 0
    dd 0xca100080, 0x81820080    ; 005a0: v_dual_mov_b32 v129, 0 :: v_dual_mov_b32 v130, 0
    dd 0xca100080, 0x83840080    ; 005a8: v_dual_mov_b32 v131, 0 :: v_dual_mov_b32 v132, 0
    dd 0xca100080, 0x85760080    ; 005b0: v_dual_mov_b32 v133, 0 :: v_dual_mov_b32 v118, 0
    dd 0xca100080, 0x77780080    ; 005b8: v_dual_mov_b32 v119, 0 :: v_dual_mov_b32 v120, 0
    dd 0xca100080, 0x797a0080    ; 005c0: v_dual_mov_b32 v121, 0 :: v_dual_mov_b32 v122, 0
    dd 0xca100080, 0x7b7c0080    ; 005c8: v_dual_mov_b32 v123, 0 :: v_dual_mov_b32 v124, 0
    dd 0xca100080, 0x7d6e0080    ; 005d0: v_dual_mov_b32 v125, 0 :: v_dual_mov_b32 v110, 0
    dd 0xca100080, 0x6f700080    ; 005d8: v_dual_mov_b32 v111, 0 :: v_dual_mov_b32 v112, 0
    dd 0xca100080, 0x71720080    ; 005e0: v_dual_mov_b32 v113, 0 :: v_dual_mov_b32 v114, 0
    dd 0xca100080, 0x73740080    ; 005e8: v_dual_mov_b32 v115, 0 :: v_dual_mov_b32 v116, 0
    dd 0xca100080, 0x75660080    ; 005f0: v_dual_mov_b32 v117, 0 :: v_dual_mov_b32 v102, 0
    dd 0xca100080, 0x67680080    ; 005f8: v_dual_mov_b32 v103, 0 :: v_dual_mov_b32 v104, 0
    dd 0xca100080, 0x696a0080    ; 00600: v_dual_mov_b32 v105, 0 :: v_dual_mov_b32 v106, 0
    dd 0xca100080, 0x6b6c0080    ; 00608: v_dual_mov_b32 v107, 0 :: v_dual_mov_b32 v108, 0
    dd 0xca100080, 0x6d5e0080    ; 00610: v_dual_mov_b32 v109, 0 :: v_dual_mov_b32 v94, 0
    dd 0x85008810    ; 00618: s_lshr_b32 s0, s16, 8
    dd 0x7ebe0280    ; 0061c: v_mov_b32_e32 v95, 0
    dd 0x85108650    ; 00620: s_lshr_b32 s16, s80, 6
    dd 0x7ec00280    ; 00624: v_mov_b32_e32 v96, 0
    dd 0xbeb80084    ; 00628: s_mov_b32 s56, 4
    dd 0x7ec20280    ; 0062c: v_mov_b32_e32 v97, 0
    dd 0xbe820082    ; 00630: s_mov_b32 s2, 2
    dd 0x7ec40280    ; 00634: v_mov_b32_e32 v98, 0
    dd 0xbe830080    ; 00638: s_mov_b32 s3, 0
    dd 0xca100080, 0x63640080    ; 0063c: v_dual_mov_b32 v99, 0 :: v_dual_mov_b32 v100, 0
    dd 0xbeba00ff, 0x00010000    ; 00644: s_mov_b32 s58, 0x10000
    dd 0x7eca0280    ; 0064c: v_mov_b32_e32 v101, 0
    dd 0xbeb600ff, 0x00040000    ; 00650: s_mov_b32 s54, 0x40000
    dd 0x393f4044    ; 00658: v_or_b32_e32 v159, s68, v160
    dd 0xbeb50488    ; 0065c: s_brev_b32 s53, 8
    dd 0x313d4484    ; 00660: v_lshlrev_b32_e32 v158, 4, v162
    dd 0xbeb400ff, 0x00200000    ; 00664: s_mov_b32 s52, 0x200000
    dd 0xbe804ec1    ; 0066c: s_barrier_signal -1
    dd 0x16033eff, 0x00000110    ; 00670: v_mul_u32_u24_e32 v1, 0x110, v159
    dd 0xbe840080    ; 00678: s_mov_b32 s4, 0
    dd 0xd65600a3, 0x06791c10    ; 0067c: v_lshl_or_b32 v163, s16, 14, v158
    dd 0xbec90080    ; 00684: s_mov_b32 s73, 0
    dd 0xd64600a4, 0x03fd0d9f, 0x00024c00    ; 00688: v_lshl_add_u32 v164, v159, 6, 0x24c00
    dd 0x84478710    ; 00694: s_lshl_b32 s71, s16, 7
    dd 0xd65500a5, 0x03fe03a1, 0x00018000    ; 00698: v_add3_u32 v165, v161, v1, 0x18000
    dd 0x8c48ff47, 0x00025c00    ; 006a4: s_or_b32 s72, s71, 0x25c00
    dd 0xbfa00011    ; 006ac: s_branch 17
    dd 0xbfcb0000    ; 006b0: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 006b4: s_barrier_signal -1
    dd 0xbfc60000    ; 006b8: s_wait_dscnt 0x0
    dd 0xcc350000, 0x02022501, 0xcc33007e, 0x05fa3d2e    ; 006bc: v_wmma_scale_f32_16x16x128_f8f6f4 v[126:133], v[46:61], v[30:45], v[126:133], v1, v18
    dd 0x81068149    ; 006cc: s_add_co_i32 s6, s73, 1
    dd 0xbe820049    ; 006d0: s_mov_b32 s2, s73
    dd 0xbf078306    ; 006d4: s_cmp_lg_u32 s6, 3
    dd 0x98498006    ; 006d8: s_cselect_b32 s73, s6, 0
    dd 0xbf060004    ; 006dc: s_cmp_eq_u32 s4, s0
    dd 0xcc350000, 0x02022701, 0xcc33005e, 0x057a052e    ; 006e0: v_wmma_scale_f32_16x16x128_f8f6f4 v[94:101], v[46:61], v[2:17], v[94:101], v1, v19
    dd 0xbfa20103    ; 006f0: s_cbranch_scc1 259
    dd 0xbf94ffff    ; 006f4: s_barrier_wait 0xffff
    dd 0x81068204    ; 006f8: s_add_co_i32 s6, s4, 2
    dd 0xbf870009    ; 006fc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf090006    ; 00700: s_cmp_ge_u32 s6, s0
    dd 0xbfa20026    ; 00704: s_cbranch_scc1 38
    dd 0x8b07237e    ; 00708: s_and_b32 s7, exec_lo, s35
    dd 0xbfa10012    ; 0070c: s_cbranch_scc0 18
    dd 0x8b077e46    ; 00710: s_and_b32 s7, s70, exec_lo
    dd 0xbfa10022    ; 00714: s_cbranch_scc0 34
    dd 0x9607ff02, 0x00004400    ; 00718: s_mul_i32 s7, s2, 0x4400
    dd 0x84028806    ; 00720: s_lshl_b32 s2, s6, 8
    dd 0x81090507    ; 00724: s_add_co_i32 s9, s7, s5
    dd 0xa98a023e    ; 00728: s_add_nc_u64 s[10:11], s[62:63], s[2:3]
    dd 0xbf870499    ; 0072c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b02ff0b, 0x01ffffff    ; 00730: s_and_b32 s2, s11, 0x1ffffff
    dd 0x8c0bff02, 0x80000000    ; 00738: s_or_b32 s11, s2, 0x80000000
    dd 0xbfcb000a    ; 00740: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1408    ; 00744: tensor_load_to_lds s[8:11], s[20:27]
    dd 0x7e000000    ; 00750: v_nop
    dd 0xbfa00012    ; 00754: s_branch 18
    dd 0x8b077e45    ; 00758: s_and_b32 s7, s69, exec_lo
    dd 0xbfa10010    ; 0075c: s_cbranch_scc0 16
    dd 0x84028f02    ; 00760: s_lshl_b32 s2, s2, 15
    dd 0xbe870003    ; 00764: s_mov_b32 s7, s3
    dd 0x8c090102    ; 00768: s_or_b32 s9, s2, s1
    dd 0x848a8c06    ; 0076c: s_lshl_b64 s[10:11], s[6:7], 12
    dd 0xbeb70035    ; 00770: s_mov_b32 s55, s53
    dd 0xa98a0a42    ; 00774: s_add_nc_u64 s[10:11], s[66:67], s[10:11]
    dd 0xbebb0003    ; 00778: s_mov_b32 s59, s3
    dd 0x8b02ff0b, 0x01ffffff    ; 0077c: s_and_b32 s2, s11, 0x1ffffff
    dd 0xbf870009    ; 00784: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c0bff02, 0x80000000    ; 00788: s_or_b32 s11, s2, 0x80000000
    dd 0xbfcb000a    ; 00790: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c3408    ; 00794: tensor_load_to_lds s[8:11], s[52:59] th:TH_LOAD_NT
    dd 0x7e000000    ; 007a0: v_nop
    dd 0x7e000000    ; 007a4: v_nop
    dd 0xd635004f, 0x0695fe49, 0x00004400    ; 007a8: v_mad_u32 v79, s73, 0x4400, v165
    dd 0x84028304    ; 007b4: s_lshl_b32 s2, s4, 3
    dd 0xbf88ff83    ; 007b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd65600a8, 0x068d1e49    ; 007bc: v_lshl_or_b32 v168, s73, 15, v163
    dd 0x81048104    ; 007c4: s_add_co_i32 s4, s4, 1
    dd 0x4a034802    ; 007c8: v_add_nc_u32_e32 v1, s2, v164
    dd 0x81020248    ; 007cc: s_add_co_i32 s2, s72, s2
    dd 0xbf090004    ; 007d0: s_cmp_ge_u32 s4, s0
    dd 0xbf880f9f    ; 007d4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x2e0000a8    ; 007d8: ds_load_b128 v[46:49], v168
    dd 0xdbfc0000, 0x1e00004f    ; 007e0: ds_load_b128 v[30:33], v79
    dd 0xdbfc1160, 0x1a00004f    ; 007e8: ds_load_b128 v[26:29], v79 offset:4448
    dd 0xdbfc0400, 0x360000a8    ; 007f0: ds_load_b128 v[54:57], v168 offset:1024
    dd 0xdbfc0600, 0x3a0000a8    ; 007f8: ds_load_b128 v[58:61], v168 offset:1536
    dd 0xd8e00400, 0x50000001    ; 00800: ds_load_2addr_stride64_b32 v[80:81], v1 offset1:4
    dd 0xdbfc0200, 0x320000a8    ; 00808: ds_load_b128 v[50:53], v168 offset:512
    dd 0xdbfc0020, 0x2200004f    ; 00810: ds_load_b128 v[34:37], v79 offset:32
    dd 0xdbfc0040, 0x2600004f    ; 00818: ds_load_b128 v[38:41], v79 offset:64
    dd 0xdbfc0060, 0x2a00004f    ; 00820: ds_load_b128 v[42:45], v79 offset:96
    dd 0xdbfc1100, 0x0e00004f    ; 00828: ds_load_b128 v[14:17], v79 offset:4352
    dd 0xdbfc1120, 0x1200004f    ; 00830: ds_load_b128 v[18:21], v79 offset:4384
    dd 0xdbfc1140, 0x1600004f    ; 00838: ds_load_b128 v[22:25], v79 offset:4416
    dd 0xca200002, 0xa9520284    ; 00840: v_dual_mov_b32 v169, s2 :: v_dual_add_nc_u32 v82, 4, v1
    dd 0xbf880f9b    ; 00848: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(6)
    dd 0xd8d80000, 0x010000a9    ; 0084c: ds_load_b32 v1, v169
    dd 0xbfc60000    ; 00854: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202a101, 0xcc330096, 0x065a3d2e    ; 00858: v_wmma_scale_f32_16x16x128_f8f6f4 v[150:157], v[46:61], v[30:45], v[150:157], v1, v80
    dd 0xd8d80000, 0x020000a9    ; 00868: ds_load_b32 v2, v169
    dd 0xdbfc1400, 0x460000a8    ; 00870: ds_load_b128 v[70:73], v168 offset:5120
    dd 0xdbfc1000, 0x3e0000a8    ; 00878: ds_load_b128 v[62:65], v168 offset:4096
    dd 0xdbfc1200, 0x420000a8    ; 00880: ds_load_b128 v[66:69], v168 offset:4608
    dd 0xdbfc1600, 0x4a0000a8    ; 00888: ds_load_b128 v[74:77], v168 offset:5632
    dd 0xcc350000, 0x0202a301, 0xcc330076, 0x05da1d2e    ; 00890: v_wmma_scale_f32_16x16x128_f8f6f4 v[118:125], v[46:61], v[14:29], v[118:125], v1, v81
    dd 0xbfc60004    ; 008a0: s_wait_dscnt 0x4
    dd 0xbf880f9f    ; 008a4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80040, 0x010000a9    ; 008a8: ds_load_b32 v1, v169 offset:64
    dd 0xdbfc2600, 0x3a0000a8    ; 008b0: ds_load_b128 v[58:61], v168 offset:9728
    dd 0xdbfc2400, 0x360000a8    ; 008b8: ds_load_b128 v[54:57], v168 offset:9216
    dd 0xbfc60003    ; 008c0: s_wait_dscnt 0x3
    dd 0xcc350000, 0x0202a102, 0xcc33008e, 0x063a3d3e    ; 008c4: v_wmma_scale_f32_16x16x128_f8f6f4 v[142:149], v[62:77], v[30:45], v[142:149], v2, v80
    dd 0xdbfc2200, 0x320000a8    ; 008d4: ds_load_b128 v[50:53], v168 offset:8704
    dd 0xdbfc2000, 0x2e0000a8    ; 008dc: ds_load_b128 v[46:49], v168 offset:8192
    dd 0xcc350000, 0x0202a302, 0xcc33006e, 0x05ba1d3e    ; 008e4: v_wmma_scale_f32_16x16x128_f8f6f4 v[110:117], v[62:77], v[14:29], v[110:117], v2, v81
    dd 0xbfc60004    ; 008f4: s_wait_dscnt 0x4
    dd 0xd8d80040, 0x4e0000a9    ; 008f8: ds_load_b32 v78, v169 offset:64
    dd 0xbf880f9f    ; 00900: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc3600, 0x4a0000a8    ; 00904: ds_load_b128 v[74:77], v168 offset:13824
    dd 0xdbfc3400, 0x460000a8    ; 0090c: ds_load_b128 v[70:73], v168 offset:13312
    dd 0xdbfc3200, 0x420000a8    ; 00914: ds_load_b128 v[66:69], v168 offset:12800
    dd 0xbfc60004    ; 0091c: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0202a101, 0xcc330086, 0x061a3d2e    ; 00920: v_wmma_scale_f32_16x16x128_f8f6f4 v[134:141], v[46:61], v[30:45], v[134:141], v1, v80
    dd 0xdbfc3000, 0x3e0000a8    ; 00930: ds_load_b128 v[62:65], v168 offset:12288
    dd 0xcc350000, 0x0202a301, 0xcc330066, 0x059a1d2e    ; 00938: v_wmma_scale_f32_16x16x128_f8f6f4 v[102:109], v[46:61], v[14:29], v[102:109], v1, v81
    dd 0xbfc60004    ; 00948: s_wait_dscnt 0x4
    dd 0xbf880f9f    ; 0094c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80004, 0x010000a9    ; 00950: ds_load_b32 v1, v169 offset:4
    dd 0xdbfc0e00, 0x3a0000a8    ; 00958: ds_load_b128 v[58:61], v168 offset:3584
    dd 0xdbfc0c00, 0x360000a8    ; 00960: ds_load_b128 v[54:57], v168 offset:3072
    dd 0xdbfc0a00, 0x320000a8    ; 00968: ds_load_b128 v[50:53], v168 offset:2560
    dd 0xbfc60004    ; 00970: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0202a14e, 0xcc33007e, 0x05fa3d3e    ; 00974: v_wmma_scale_f32_16x16x128_f8f6f4 v[126:133], v[62:77], v[30:45], v[126:133], v78, v80
    dd 0xdbfc11c0, 0x0a00004f    ; 00984: ds_load_b128 v[10:13], v79 offset:4544
    dd 0xdbfc11a0, 0x0600004f    ; 0098c: ds_load_b128 v[6:9], v79 offset:4512
    dd 0xdbfc1180, 0x0200004f    ; 00994: ds_load_b128 v[2:5], v79 offset:4480
    dd 0xbf880f9f    ; 0099c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc00e0, 0x2a00004f    ; 009a0: ds_load_b128 v[42:45], v79 offset:224
    dd 0xdbfc00c0, 0x2600004f    ; 009a8: ds_load_b128 v[38:41], v79 offset:192
    dd 0xdbfc0080, 0x1e00004f    ; 009b0: ds_load_b128 v[30:33], v79 offset:128
    dd 0xdbfc00a0, 0x2200004f    ; 009b8: ds_load_b128 v[34:37], v79 offset:160
    dd 0xcc350000, 0x0202a34e, 0xcc33005e, 0x057a1d3e    ; 009c0: v_wmma_scale_f32_16x16x128_f8f6f4 v[94:101], v[62:77], v[14:29], v[94:101], v78, v81
    dd 0xbf880f9f    ; 009d0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e00400, 0x12000052    ; 009d4: ds_load_2addr_stride64_b32 v[18:19], v82 offset1:4
    dd 0xdbfc0800, 0x2e0000a8    ; 009dc: ds_load_b128 v[46:49], v168 offset:2048
    dd 0xdbfc11e0, 0x0e00004f    ; 009e4: ds_load_b128 v[14:17], v79 offset:4576
    dd 0xbfc6000d    ; 009ec: s_wait_dscnt 0xd
    dd 0xd8d80004, 0xa60000a9    ; 009f0: ds_load_b32 v166, v169 offset:4
    dd 0xdbfc1800, 0x3e0000a8    ; 009f8: ds_load_b128 v[62:65], v168 offset:6144
    dd 0xdbfc1e00, 0x4a0000a8    ; 00a00: ds_load_b128 v[74:77], v168 offset:7680
    dd 0xdbfc1c00, 0x460000a8    ; 00a08: ds_load_b128 v[70:73], v168 offset:7168
    dd 0xdbfc1a00, 0x420000a8    ; 00a10: ds_load_b128 v[66:69], v168 offset:6656
    dd 0xbfc60006    ; 00a18: s_wait_dscnt 0x6
    dd 0xcc350000, 0x02022501, 0xcc330096, 0x065a3d2e    ; 00a1c: v_wmma_scale_f32_16x16x128_f8f6f4 v[150:157], v[46:61], v[30:45], v[150:157], v1, v18
    dd 0xbfc60004    ; 00a2c: s_wait_dscnt 0x4
    dd 0xcc350000, 0x02022701, 0xcc330076, 0x05da052e    ; 00a30: v_wmma_scale_f32_16x16x128_f8f6f4 v[118:125], v[46:61], v[2:17], v[118:125], v1, v19
    dd 0xd8d80044, 0xa70000a9    ; 00a40: ds_load_b32 v167, v169 offset:68
    dd 0xdbfc2c00, 0x560000a8    ; 00a48: ds_load_b128 v[86:89], v168 offset:11264
    dd 0xbf88ff9b    ; 00a50: s_wait_alu depctr_vm_vsrc(6)
    dd 0xdbfc2a00, 0x520000a8    ; 00a54: ds_load_b128 v[82:85], v168 offset:10752
    dd 0xdbfc2800, 0x4e0000a8    ; 00a5c: ds_load_b128 v[78:81], v168 offset:10240
    dd 0xdbfc2e00, 0x5a0000a8    ; 00a64: ds_load_b128 v[90:93], v168 offset:11776
    dd 0xbfc60005    ; 00a6c: s_wait_dscnt 0x5
    dd 0xcc350000, 0x020225a6, 0xcc33008e, 0x063a3d3e    ; 00a70: v_wmma_scale_f32_16x16x128_f8f6f4 v[142:149], v[62:77], v[30:45], v[142:149], v166, v18
    dd 0xcc350000, 0x020227a6, 0xcc33006e, 0x05ba053e    ; 00a80: v_wmma_scale_f32_16x16x128_f8f6f4 v[110:117], v[62:77], v[2:17], v[110:117], v166, v19
    dd 0xbfc60004    ; 00a90: s_wait_dscnt 0x4
    dd 0xbf884f9f    ; 00a94: s_wait_alu depctr_va_vdst(4)
    dd 0xd8d80044, 0x010000a9    ; 00a98: ds_load_b32 v1, v169 offset:68
    dd 0xdbfc3800, 0x2e0000a8    ; 00aa0: ds_load_b128 v[46:49], v168 offset:14336
    dd 0xdbfc3e00, 0x3a0000a8    ; 00aa8: ds_load_b128 v[58:61], v168 offset:15872
    dd 0xbfc60003    ; 00ab0: s_wait_dscnt 0x3
    dd 0xcc350000, 0x020225a7, 0xcc330086, 0x061a3d4e    ; 00ab4: v_wmma_scale_f32_16x16x128_f8f6f4 v[134:141], v[78:93], v[30:45], v[134:141], v167, v18
    dd 0xdbfc3c00, 0x360000a8    ; 00ac4: ds_load_b128 v[54:57], v168 offset:15360
    dd 0xdbfc3a00, 0x320000a8    ; 00acc: ds_load_b128 v[50:53], v168 offset:14848
    dd 0xcc350000, 0x020227a7, 0xcc330066, 0x059a054e    ; 00ad4: v_wmma_scale_f32_16x16x128_f8f6f4 v[102:109], v[78:93], v[2:17], v[102:109], v167, v19
    dd 0xbfc60004    ; 00ae4: s_wait_dscnt 0x4
    dd 0xbfc60000    ; 00ae8: s_wait_dscnt 0x0
    dd 0xbfa2fef2    ; 00aec: s_cbranch_scc1 65266
    dd 0xbf060006    ; 00af0: s_cmp_eq_u32 s6, s0
    dd 0xbfa2feee    ; 00af4: s_cbranch_scc1 65262
    dd 0xbfcb0001    ; 00af8: s_wait_tensorcnt 0x1
    dd 0xbfa0feed    ; 00afc: s_branch 65261
    dd 0xbfcb0000    ; 00b00: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 00b04: s_barrier_signal -1
    dd 0x8b6a417e    ; 00b08: s_and_b32 vcc_lo, exec_lo, s65
    dd 0xbf94ffff    ; 00b0c: s_barrier_wait 0xffff
    dd 0xbfa3141d    ; 00b10: s_cbranch_vccz 5149
    dd 0xbf08bf21    ; 00b14: s_cmp_gt_u32 s33, 63
    dd 0x32034484    ; 00b18: v_lshrrev_b32_e32 v1, 4, v162
    dd 0x980680c1    ; 00b1c: s_cselect_b32 s6, -1, 0
    dd 0x84048610    ; 00b20: s_lshl_b32 s4, s16, 6
    dd 0xbf078040    ; 00b24: s_cmp_lg_u32 s64, 0
    dd 0xbfa107ee    ; 00b28: s_cbranch_scc0 2030
    dd 0x8c000412    ; 00b2c: s_or_b32 s0, s18, s4
    dd 0x8b01c240    ; 00b30: s_and_b32 s1, s64, -2
    dd 0xbf870009    ; 00b34: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078201    ; 00b38: s_cmp_lg_u32 s1, 2
    dd 0xbfa2090b    ; 00b3c: s_cbranch_scc1 2315
    dd 0x96014e0f    ; 00b40: s_mul_i32 s1, s15, s78
    dd 0x30280283    ; 00b44: v_lshlrev_b32_e32 v20, 3, v1
    dd 0x81020001    ; 00b48: s_add_co_i32 s2, s1, s0
    dd 0x7c940280    ; 00b4c: v_cmp_eq_u32_e32 vcc_lo, 0, v1
    dd 0xbf068340    ; 00b50: s_cmp_eq_u32 s64, 3
    dd 0xd6560001, 0x03fd0501, 0x7fffff20    ; 00b54: v_lshl_or_b32 v1, v1, 2, 0x7fffff20
    dd 0x980380c1    ; 00b60: s_cselect_b32 s3, -1, 0
    dd 0x38053e22    ; 00b64: v_or_b32_e32 v2, s34, v159
    dd 0x84058110    ; 00b68: s_lshl_b32 s5, s16, 1
    dd 0xbf8704a1    ; 00b6c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44c0000, 0x0202040e    ; 00b70: v_cmp_gt_u32_e64 s0, s14, v2
    dd 0x8c070006    ; 00b78: s_or_b32 s7, s6, s0
    dd 0xbe802007    ; 00b7c: s_and_saveexec_b32 s0, s7
    dd 0xbfa503c1    ; 00b80: s_cbranch_execz 961
    dd 0x7e243a80    ; 00b84: v_mov_b64_e32 v[18:19], 0
    dd 0x8b077e03    ; 00b88: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1000b    ; 00b8c: s_cbranch_scc0 11
    dd 0x7e060280    ; 00b90: v_mov_b32_e32 v3, 0
    dd 0xbf8700d1    ; 00b94: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0xd6520004, 0x01310502    ; 00b98: v_lshl_add_u64 v[4:5], v[2:3], 2, s[76:77]
    dd 0xbf880f9f    ; 00ba0: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000002, 0x00000004    ; 00ba4: global_load_b32 v2, v[4:5], off
    dd 0xbfc00000    ; 00bb0: s_wait_loadcnt 0x0
    dd 0x3e040488    ; 00bb4: v_lshlrev_b64_e32 v[2:3], 8, v[2:3]
    dd 0x5024041e    ; 00bb8: v_add_nc_u64_e32 v[18:19], s[30:31], v[2:3]
    dd 0xd6100002, 0x02052196    ; 00bbc: v_bfe_u32 v2, v150, 16, 1
    dd 0xd6100003, 0x0205218e    ; 00bc4: v_bfe_u32 v3, v142, 16, 1
    dd 0xbf88ff83    ; 00bcc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6100004, 0x02052197    ; 00bd0: v_bfe_u32 v4, v151, 16, 1
    dd 0xd6100005, 0x0205218f    ; 00bd8: v_bfe_u32 v5, v143, 16, 1
    dd 0xd6100006, 0x02052198    ; 00be0: v_bfe_u32 v6, v152, 16, 1
    dd 0xd6100007, 0x02052190    ; 00be8: v_bfe_u32 v7, v144, 16, 1
    dd 0xd6100008, 0x02052199    ; 00bf0: v_bfe_u32 v8, v153, 16, 1
    dd 0xd6100009, 0x02052191    ; 00bf8: v_bfe_u32 v9, v145, 16, 1
    dd 0xd610000a, 0x0205219a    ; 00c00: v_bfe_u32 v10, v154, 16, 1
    dd 0xd610000b, 0x02052192    ; 00c08: v_bfe_u32 v11, v146, 16, 1
    dd 0xd610000c, 0x0205219b    ; 00c10: v_bfe_u32 v12, v155, 16, 1
    dd 0xd610000d, 0x02052193    ; 00c18: v_bfe_u32 v13, v147, 16, 1
    dd 0xd610000e, 0x0205219c    ; 00c20: v_bfe_u32 v14, v156, 16, 1
    dd 0xd610000f, 0x02052194    ; 00c28: v_bfe_u32 v15, v148, 16, 1
    dd 0xd6100010, 0x0205219d    ; 00c30: v_bfe_u32 v16, v157, 16, 1
    dd 0xd6100011, 0x02052195    ; 00c38: v_bfe_u32 v17, v149, 16, 1
    dd 0xd6550002, 0x03fe0596, 0x00007fff    ; 00c40: v_add3_u32 v2, v150, v2, 0x7fff
    dd 0xd6550003, 0x03fe078e, 0x00007fff    ; 00c4c: v_add3_u32 v3, v142, v3, 0x7fff
    dd 0xd6550004, 0x03fe0997, 0x00007fff    ; 00c58: v_add3_u32 v4, v151, v4, 0x7fff
    dd 0xd6550005, 0x03fe0b8f, 0x00007fff    ; 00c64: v_add3_u32 v5, v143, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d98, 0x00007fff    ; 00c70: v_add3_u32 v6, v152, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f90, 0x00007fff    ; 00c7c: v_add3_u32 v7, v144, v7, 0x7fff
    dd 0xd6550008, 0x03fe1199, 0x00007fff    ; 00c88: v_add3_u32 v8, v153, v8, 0x7fff
    dd 0xd6550009, 0x03fe1391, 0x00007fff    ; 00c94: v_add3_u32 v9, v145, v9, 0x7fff
    dd 0xd6550015, 0x03fe159a, 0x00007fff    ; 00ca0: v_add3_u32 v21, v154, v10, 0x7fff
    dd 0xd6550016, 0x03fe1792, 0x00007fff    ; 00cac: v_add3_u32 v22, v146, v11, 0x7fff
    dd 0xd6550017, 0x03fe199b, 0x00007fff    ; 00cb8: v_add3_u32 v23, v155, v12, 0x7fff
    dd 0xd6550018, 0x03fe1b93, 0x00007fff    ; 00cc4: v_add3_u32 v24, v147, v13, 0x7fff
    dd 0xd6550019, 0x03fe1d9c, 0x00007fff    ; 00cd0: v_add3_u32 v25, v156, v14, 0x7fff
    dd 0xd655001a, 0x03fe1f94, 0x00007fff    ; 00cdc: v_add3_u32 v26, v148, v15, 0x7fff
    dd 0xd655001b, 0x03fe219d, 0x00007fff    ; 00ce8: v_add3_u32 v27, v157, v16, 0x7fff
    dd 0xd655001c, 0x03fe2395, 0x00007fff    ; 00cf4: v_add3_u32 v28, v149, v17, 0x7fff
    dd 0x361404ff, 0xffff0000    ; 00d00: v_and_b32_e32 v10, 0xffff0000, v2
    dd 0x360406ff, 0xffff0000    ; 00d08: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x361608ff, 0xffff0000    ; 00d10: v_and_b32_e32 v11, 0xffff0000, v4
    dd 0x36060aff, 0xffff0000    ; 00d18: v_and_b32_e32 v3, 0xffff0000, v5
    dd 0x36180cff, 0xffff0000    ; 00d20: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0x36080eff, 0xffff0000    ; 00d28: v_and_b32_e32 v4, 0xffff0000, v7
    dd 0x361a10ff, 0xffff0000    ; 00d30: v_and_b32_e32 v13, 0xffff0000, v8
    dd 0x360a12ff, 0xffff0000    ; 00d38: v_and_b32_e32 v5, 0xffff0000, v9
    dd 0x361c2aff, 0xffff0000    ; 00d40: v_and_b32_e32 v14, 0xffff0000, v21
    dd 0x360c2cff, 0xffff0000    ; 00d48: v_and_b32_e32 v6, 0xffff0000, v22
    dd 0x361e2eff, 0xffff0000    ; 00d50: v_and_b32_e32 v15, 0xffff0000, v23
    dd 0x360e30ff, 0xffff0000    ; 00d58: v_and_b32_e32 v7, 0xffff0000, v24
    dd 0x362032ff, 0xffff0000    ; 00d60: v_and_b32_e32 v16, 0xffff0000, v25
    dd 0x361034ff, 0xffff0000    ; 00d68: v_and_b32_e32 v8, 0xffff0000, v26
    dd 0x362236ff, 0xffff0000    ; 00d70: v_and_b32_e32 v17, 0xffff0000, v27
    dd 0x361238ff, 0xffff0000    ; 00d78: v_and_b32_e32 v9, 0xffff0000, v28
    dd 0x8b077e03    ; 00d80: s_and_b32 s7, s3, exec_lo
    dd 0xbfa100d8    ; 00d84: s_cbranch_scc0 216
    dd 0x9307ff02, 0x00040005    ; 00d88: s_bfe_u32 s7, s2, 0x40005
    dd 0xbf870009    ; 00d90: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0a8e07    ; 00d94: s_cmp_lt_u32 s7, 14
    dd 0xbfa200d3    ; 00d98: s_cbranch_scc1 211
    dd 0x7e360280    ; 00d9c: v_mov_b32_e32 v27, 0
    dd 0x84078407    ; 00da0: s_lshl_b32 s7, s7, 4
    dd 0xbf870099    ; 00da4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd647001a, 0x02060207    ; 00da8: v_add_lshl_u32 v26, s7, v1, 1
    dd 0xd6520026, 0x0449051a    ; 00db0: v_lshl_add_u64 v[38:39], v[26:27], 2, v[18:19]
    dd 0xca2c011a, 0x1616349f    ; 00db8: v_dual_mov_b32 v22, v26 :: v_dual_ashrrev_i32 v23, 31, v26
    dd 0x4a343490    ; 00dc0: v_add_nc_u32_e32 v26, 16, v26
    dd 0xbf880f9f    ; 00dc4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000015, 0x00000026    ; 00dc8: global_load_b32 v21, v[38:39], off
    dd 0xd6520028, 0x04490516    ; 00dd4: v_lshl_add_u64 v[40:41], v[22:23], 2, v[18:19]
    dd 0xd652002a, 0x0449051a    ; 00ddc: v_lshl_add_u64 v[42:43], v[26:27], 2, v[18:19]
    dd 0x3436349f    ; 00de4: v_ashrrev_i32_e32 v27, 31, v26
    dd 0xbf882f9f    ; 00de8: s_wait_alu depctr_va_vdst(2)
    dd 0xbf850001    ; 00dec: s_clause 0x1
    dd 0xee05807c, 0x0000001e, 0x00001428    ; 00df0: global_load_b96 v[30:32], v[40:41], off offset:20
    dd 0xee05c07c, 0x00000016, 0x00000428    ; 00dfc: global_load_b128 v[22:25], v[40:41], off offset:4
    dd 0xd652002c, 0x0449051a    ; 00e08: v_lshl_add_u64 v[44:45], v[26:27], 2, v[18:19]
    dd 0xbf882f9f    ; 00e10: s_wait_alu depctr_va_vdst(2)
    dd 0xee05007c, 0x00000021, 0x0000002a    ; 00e14: global_load_b32 v33, v[42:43], off
    dd 0xbf880f9f    ; 00e20: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 00e24: s_clause 0x1
    dd 0xee05807c, 0x00000022, 0x0000142c    ; 00e28: global_load_b96 v[34:36], v[44:45], off offset:20
    dd 0xee05c07c, 0x0000001a, 0x0000042c    ; 00e34: global_load_b128 v[26:29], v[44:45], off offset:4
    dd 0xbfc00005    ; 00e40: s_wait_loadcnt 0x5
    dd 0xcf0c3115, 0x000a0115, 0x15000b25    ; 00e44: v_dual_mul_f32 v37, v21, v10 :: v_dual_mul_f32 v21, v21, v11
    dd 0xbfc00004    ; 00e50: s_wait_loadcnt 0x4
    dd 0x105c1f1e    ; 00e54: v_mul_f32_e32 v46, v30, v15
    dd 0xbfc00003    ; 00e58: s_wait_loadcnt 0x3
    dd 0xc8c61716, 0x0b0a1516    ; 00e5c: v_dual_mul_f32 v11, v22, v11 :: v_dual_mul_f32 v10, v22, v10
    dd 0xbfc00002    ; 00e64: s_wait_loadcnt 0x2
    dd 0xc8c60521, 0x16200721    ; 00e68: v_dual_mul_f32 v22, v33, v2 :: v_dual_mul_f32 v33, v33, v3
    dd 0xc8c61917, 0x2f301b18    ; 00e70: v_dual_mul_f32 v47, v23, v12 :: v_dual_mul_f32 v48, v24, v13
    dd 0xc8c61918, 0x0c0c1b17    ; 00e78: v_dual_mul_f32 v12, v24, v12 :: v_dual_mul_f32 v13, v23, v13
    dd 0xc8c61d19, 0x170e1d1e    ; 00e80: v_dual_mul_f32 v23, v25, v14 :: v_dual_mul_f32 v14, v30, v14
    dd 0xc8c61f19, 0x0f18211f    ; 00e88: v_dual_mul_f32 v15, v25, v15 :: v_dual_mul_f32 v24, v31, v16
    dd 0xc8c62320, 0x19102120    ; 00e90: v_dual_mul_f32 v25, v32, v17 :: v_dual_mul_f32 v16, v32, v16
    dd 0xcf0c511f, 0x00110125, 0x0b000b11    ; 00e98: v_dual_mul_f32 v17, v31, v17 :: v_dual_sub_f32 v11, v37, v11
    dd 0xbfc00000    ; 00ea4: s_wait_loadcnt 0x0
    dd 0xc9061515, 0x0a02071a    ; 00ea8: v_dual_add_f32 v10, v21, v10 :: v_dual_mul_f32 v3, v26, v3
    dd 0xc8ca051a, 0x0214612f    ; 00eb0: v_dual_mul_f32 v2, v26, v2 :: v_dual_sub_f32 v21, v47, v48
    dd 0x0618190d    ; 00eb8: v_add_f32_e32 v12, v13, v12
    dd 0xc8c6091b, 0x0d1a0b1c    ; 00ebc: v_dual_mul_f32 v13, v27, v4 :: v_dual_mul_f32 v26, v28, v5
    dd 0xc8c6091c, 0x04040b1b    ; 00ec4: v_dual_mul_f32 v4, v28, v4 :: v_dual_mul_f32 v5, v27, v5
    dd 0x082e5d17    ; 00ecc: v_sub_f32_e32 v23, v23, v46
    dd 0x061c1d0f    ; 00ed0: v_add_f32_e32 v14, v15, v14
    dd 0xcf0c311d, 0x00060122, 0x1b00070f    ; 00ed4: v_dual_mul_f32 v15, v29, v6 :: v_dual_mul_f32 v27, v34, v7
    dd 0xc8c60d22, 0x06060f1d    ; 00ee0: v_dual_mul_f32 v6, v34, v6 :: v_dual_mul_f32 v7, v29, v7
    dd 0xcf144118, 0x00190111, 0x10001018    ; 00ee8: v_dual_sub_f32 v24, v24, v25 :: v_dual_add_f32 v16, v17, v16
    dd 0xcf0c3123, 0x00080124, 0x19000911    ; 00ef4: v_dual_mul_f32 v17, v35, v8 :: v_dual_mul_f32 v25, v36, v9
    dd 0xc8c61124, 0x08081323    ; 00f00: v_dual_mul_f32 v8, v36, v8 :: v_dual_mul_f32 v9, v35, v9
    dd 0xd610001c, 0x0205210b    ; 00f08: v_bfe_u32 v28, v11, 16, 1
    dd 0xd610001d, 0x0205210a    ; 00f10: v_bfe_u32 v29, v10, 16, 1
    dd 0xc9480716, 0x03020521    ; 00f18: v_dual_sub_f32 v3, v22, v3 :: v_dual_add_f32 v2, v33, v2
    dd 0xd6100016, 0x02052115    ; 00f20: v_bfe_u32 v22, v21, 16, 1
    dd 0xd610001e, 0x0205210c    ; 00f28: v_bfe_u32 v30, v12, 16, 1
    dd 0x0834350d    ; 00f30: v_sub_f32_e32 v26, v13, v26
    dd 0x06080905    ; 00f34: v_add_f32_e32 v4, v5, v4
    dd 0xd6100005, 0x02052117    ; 00f38: v_bfe_u32 v5, v23, 16, 1
    dd 0xd610000d, 0x0205210e    ; 00f40: v_bfe_u32 v13, v14, 16, 1
    dd 0x0836370f    ; 00f48: v_sub_f32_e32 v27, v15, v27
    dd 0x060c0d07    ; 00f4c: v_add_f32_e32 v6, v7, v6
    dd 0xd6100007, 0x02052118    ; 00f50: v_bfe_u32 v7, v24, 16, 1
    dd 0xd610000f, 0x02052110    ; 00f58: v_bfe_u32 v15, v16, 16, 1
    dd 0x08323311    ; 00f60: v_sub_f32_e32 v25, v17, v25
    dd 0x06101109    ; 00f64: v_add_f32_e32 v8, v9, v8
    dd 0xd6550009, 0x03fe390b, 0x00007fff    ; 00f68: v_add3_u32 v9, v11, v28, 0x7fff
    dd 0xd655000b, 0x03fe3b0a, 0x00007fff    ; 00f74: v_add3_u32 v11, v10, v29, 0x7fff
    dd 0xd6100011, 0x02052103    ; 00f80: v_bfe_u32 v17, v3, 16, 1
    dd 0xd610001c, 0x02052102    ; 00f88: v_bfe_u32 v28, v2, 16, 1
    dd 0xd6550015, 0x03fe2d15, 0x00007fff    ; 00f90: v_add3_u32 v21, v21, v22, 0x7fff
    dd 0xd6550016, 0x03fe3d0c, 0x00007fff    ; 00f9c: v_add3_u32 v22, v12, v30, 0x7fff
    dd 0xd610001d, 0x0205211a    ; 00fa8: v_bfe_u32 v29, v26, 16, 1
    dd 0xd610001e, 0x02052104    ; 00fb0: v_bfe_u32 v30, v4, 16, 1
    dd 0xd6550005, 0x03fe0b17, 0x00007fff    ; 00fb8: v_add3_u32 v5, v23, v5, 0x7fff
    dd 0xd6550017, 0x03fe1b0e, 0x00007fff    ; 00fc4: v_add3_u32 v23, v14, v13, 0x7fff
    dd 0xd610001f, 0x0205211b    ; 00fd0: v_bfe_u32 v31, v27, 16, 1
    dd 0xd6100020, 0x02052106    ; 00fd8: v_bfe_u32 v32, v6, 16, 1
    dd 0xd6550007, 0x03fe0f18, 0x00007fff    ; 00fe0: v_add3_u32 v7, v24, v7, 0x7fff
    dd 0xd6550018, 0x03fe1f10, 0x00007fff    ; 00fec: v_add3_u32 v24, v16, v15, 0x7fff
    dd 0xd6100021, 0x02052119    ; 00ff8: v_bfe_u32 v33, v25, 16, 1
    dd 0xd6100022, 0x02052108    ; 01000: v_bfe_u32 v34, v8, 16, 1
    dd 0x361412ff, 0xffff0000    ; 01008: v_and_b32_e32 v10, 0xffff0000, v9
    dd 0x361616ff, 0xffff0000    ; 01010: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0xd6550003, 0x03fe2303, 0x00007fff    ; 01018: v_add3_u32 v3, v3, v17, 0x7fff
    dd 0xd6550009, 0x03fe3902, 0x00007fff    ; 01024: v_add3_u32 v9, v2, v28, 0x7fff
    dd 0x36182aff, 0xffff0000    ; 01030: v_and_b32_e32 v12, 0xffff0000, v21
    dd 0x361a2cff, 0xffff0000    ; 01038: v_and_b32_e32 v13, 0xffff0000, v22
    dd 0xd6550015, 0x03fe3b1a, 0x00007fff    ; 01040: v_add3_u32 v21, v26, v29, 0x7fff
    dd 0xd6550016, 0x03fe3d04, 0x00007fff    ; 0104c: v_add3_u32 v22, v4, v30, 0x7fff
    dd 0x361c0aff, 0xffff0000    ; 01058: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x361e2eff, 0xffff0000    ; 01060: v_and_b32_e32 v15, 0xffff0000, v23
    dd 0xd6550017, 0x03fe3f1b, 0x00007fff    ; 01068: v_add3_u32 v23, v27, v31, 0x7fff
    dd 0xd655001a, 0x03fe4106, 0x00007fff    ; 01074: v_add3_u32 v26, v6, v32, 0x7fff
    dd 0x36200eff, 0xffff0000    ; 01080: v_and_b32_e32 v16, 0xffff0000, v7
    dd 0x362230ff, 0xffff0000    ; 01088: v_and_b32_e32 v17, 0xffff0000, v24
    dd 0xd6550018, 0x03fe4319, 0x00007fff    ; 01090: v_add3_u32 v24, v25, v33, 0x7fff
    dd 0xd6550019, 0x03fe4508, 0x00007fff    ; 0109c: v_add3_u32 v25, v8, v34, 0x7fff
    dd 0x360406ff, 0xffff0000    ; 010a8: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x360612ff, 0xffff0000    ; 010b0: v_and_b32_e32 v3, 0xffff0000, v9
    dd 0x36082aff, 0xffff0000    ; 010b8: v_and_b32_e32 v4, 0xffff0000, v21
    dd 0x360a2cff, 0xffff0000    ; 010c0: v_and_b32_e32 v5, 0xffff0000, v22
    dd 0x360c2eff, 0xffff0000    ; 010c8: v_and_b32_e32 v6, 0xffff0000, v23
    dd 0x360e34ff, 0xffff0000    ; 010d0: v_and_b32_e32 v7, 0xffff0000, v26
    dd 0x361030ff, 0xffff0000    ; 010d8: v_and_b32_e32 v8, 0xffff0000, v24
    dd 0x361232ff, 0xffff0000    ; 010e0: v_and_b32_e32 v9, 0xffff0000, v25
    dd 0xd60b0016, 0x0011ff9f, 0x00000090    ; 010e8: v_mad_u32_u24 v22, v159, 0x90, s4
    dd 0xd6560015, 0x0015059f    ; 010f4: v_lshl_or_b32 v21, v159, 2, s5
    dd 0xd62a0517, 0x0409010a    ; 010fc: v_max3_num_f32 v23, |v10|, 0, |v2|
    dd 0x7f323880    ; 01104: v_mov_b16_e32 v25.h, 0
    dd 0xbe8700ff, 0xc3e00000    ; 01108: s_mov_b32 s7, 0xc3e00000
    dd 0x4a2c2916    ; 01110: v_add_nc_u32_e32 v22, v22, v20
    dd 0xbf870193    ; 01114: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0617, 0x040e1717    ; 01118: v_max3_num_f32 v23, v23, |v11|, |v3|
    dd 0xd644001a, 0x03fe3319, 0x07060302    ; 01120: v_perm_b32 v26, v25, v25, 0x7060302
    dd 0xd644001b, 0x03fe3319, 0x07060302    ; 0112c: v_perm_b32 v27, v25, v25, 0x7060302
    dd 0xbf8701b3    ; 01138: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd62a0617, 0x04121917    ; 0113c: v_max3_num_f32 v23, v23, |v12|, |v4|
    dd 0xd6440018, 0x03fe3319, 0x07060302    ; 01144: v_perm_b32 v24, v25, v25, 0x7060302
    dd 0x7e323999    ; 01150: v_mov_b16_e32 v25.l, v25.h
    dd 0xd62a0617, 0x04161b17    ; 01154: v_max3_num_f32 v23, v23, |v13|, |v5|
    dd 0xbf870091    ; 0115c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0617, 0x041a1d17    ; 01160: v_max3_num_f32 v23, v23, |v14|, |v6|
    dd 0xd62a0617, 0x041e1f17    ; 01168: v_max3_num_f32 v23, v23, |v15|, |v7|
    dd 0xbf870091    ; 01170: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0617, 0x04222117    ; 01174: v_max3_num_f32 v23, v23, |v16|, |v8|
    dd 0xd62a0617, 0x04262317    ; 0117c: v_max3_num_f32 v23, v23, |v17|, |v9|
    dd 0xbf870091    ; 01184: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd673001c, 0x02812117    ; 01188: v_permlane_xor_b32 v28, v23, 16, 32
    dd 0xd62a0017, 0x03fe3917, 0x38d1b717    ; 01190: v_max3_num_f32 v23, v23, v28, 0x38d1b717
    dd 0xbf870091    ; 0119c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x102e2eff, 0x3b124925    ; 011a0: v_mul_f32_e32 v23, 0x3b124925, v23
    dd 0x4a2e2eff, 0x007fffff    ; 011a8: v_add_nc_u32_e32 v23, 0x7fffff, v23
    dd 0xbf870091    ; 011b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36382eff, 0xff800000    ; 011b4: v_and_b32_e32 v28, 0xff800000, v23
    dd 0x4c3838ff, 0x7f000000    ; 011bc: v_sub_nc_u32_e32 v28, 0x7f000000, v28
    dd 0xbf870001    ; 011c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xc8c6390a, 0x0a0a390b    ; 011c8: v_dual_mul_f32 v10, v10, v28 :: v_dual_mul_f32 v11, v11, v28
    dd 0xc8c6390c, 0x0c0c390d    ; 011d0: v_dual_mul_f32 v12, v12, v28 :: v_dual_mul_f32 v13, v13, v28
    dd 0xc8c6390e, 0x0e0e390f    ; 011d8: v_dual_mul_f32 v14, v14, v28 :: v_dual_mul_f32 v15, v15, v28
    dd 0xc8c63910, 0x10103911    ; 011e0: v_dual_mul_f32 v16, v16, v28 :: v_dual_mul_f32 v17, v17, v28
    dd 0xc8c63902, 0x02023903    ; 011e8: v_dual_mul_f32 v2, v2, v28 :: v_dual_mul_f32 v3, v3, v28
    dd 0xc8c63904, 0x04043905    ; 011f0: v_dual_mul_f32 v4, v4, v28 :: v_dual_mul_f32 v5, v5, v28
    dd 0xc8c63906, 0x06063907    ; 011f8: v_dual_mul_f32 v6, v6, v28 :: v_dual_mul_f32 v7, v7, v28
    dd 0xc8c63908, 0x08083909    ; 01200: v_dual_mul_f32 v8, v8, v28 :: v_dual_mul_f32 v9, v9, v28
    dd 0xd631000a, 0x03fc0f0a, 0x43e00000    ; 01208: v_med3_num_f32 v10, v10, s7, 0x43e00000
    dd 0xd631000b, 0x03fc0f0b, 0x43e00000    ; 01214: v_med3_num_f32 v11, v11, s7, 0x43e00000
    dd 0xd631000c, 0x03fc0f0c, 0x43e00000    ; 01220: v_med3_num_f32 v12, v12, s7, 0x43e00000
    dd 0xd631000d, 0x03fc0f0d, 0x43e00000    ; 0122c: v_med3_num_f32 v13, v13, s7, 0x43e00000
    dd 0xd631000e, 0x03fc0f0e, 0x43e00000    ; 01238: v_med3_num_f32 v14, v14, s7, 0x43e00000
    dd 0xd631000f, 0x03fc0f0f, 0x43e00000    ; 01244: v_med3_num_f32 v15, v15, s7, 0x43e00000
    dd 0xd6310010, 0x03fc0f10, 0x43e00000    ; 01250: v_med3_num_f32 v16, v16, s7, 0x43e00000
    dd 0xd6310011, 0x03fc0f11, 0x43e00000    ; 0125c: v_med3_num_f32 v17, v17, s7, 0x43e00000
    dd 0xd6310002, 0x03fc0f02, 0x43e00000    ; 01268: v_med3_num_f32 v2, v2, s7, 0x43e00000
    dd 0xd6310003, 0x03fc0f03, 0x43e00000    ; 01274: v_med3_num_f32 v3, v3, s7, 0x43e00000
    dd 0xd6310004, 0x03fc0f04, 0x43e00000    ; 01280: v_med3_num_f32 v4, v4, s7, 0x43e00000
    dd 0xd6310005, 0x03fc0f05, 0x43e00000    ; 0128c: v_med3_num_f32 v5, v5, s7, 0x43e00000
    dd 0xd6310006, 0x03fc0f06, 0x43e00000    ; 01298: v_med3_num_f32 v6, v6, s7, 0x43e00000
    dd 0xd6310007, 0x03fc0f07, 0x43e00000    ; 012a4: v_med3_num_f32 v7, v7, s7, 0x43e00000
    dd 0xd6310008, 0x03fc0f08, 0x43e00000    ; 012b0: v_med3_num_f32 v8, v8, s7, 0x43e00000
    dd 0xd6310009, 0x03fc0f09, 0x43e00000    ; 012bc: v_med3_num_f32 v9, v9, s7, 0x43e00000
    dd 0xd769001a, 0x0202170a    ; 012c8: v_cvt_pk_fp8_f32 v26.l, v10, v11
    dd 0xd769401a, 0x02021b0c    ; 012d0: v_cvt_pk_fp8_f32 v26.h, v12, v13 op_sel:[0,0,1]
    dd 0xd769001b, 0x02021f0e    ; 012d8: v_cvt_pk_fp8_f32 v27.l, v14, v15
    dd 0xd769401b, 0x02022310    ; 012e0: v_cvt_pk_fp8_f32 v27.h, v16, v17 op_sel:[0,0,1]
    dd 0xd7690018, 0x02020702    ; 012e8: v_cvt_pk_fp8_f32 v24.l, v2, v3
    dd 0xd7694018, 0x02020b04    ; 012f0: v_cvt_pk_fp8_f32 v24.h, v4, v5 op_sel:[0,0,1]
    dd 0xd7690019, 0x02020f06    ; 012f8: v_cvt_pk_fp8_f32 v25.l, v6, v7
    dd 0xd7694019, 0x02021308    ; 01300: v_cvt_pk_fp8_f32 v25.h, v8, v9 op_sel:[0,0,1]
    dd 0xbf880f9f    ; 01308: s_wait_alu depctr_va_vdst(0)
    dd 0xd9380200, 0x00181a16    ; 0130c: ds_store_2addr_b64 v22, v[26:27], v[24:25] offset1:2
    dd 0xbe87206a    ; 01314: s_and_saveexec_b32 s7, vcc_lo
    dd 0x32042e97    ; 01318: v_lshrrev_b32_e32 v2, 23, v23
    dd 0xbf880f9f    ; 0131c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8782400, 0x00000215    ; 01320: ds_store_b8 v21, v2 offset:9216
    dd 0x8c7e077e    ; 01328: s_or_b32 exec_lo, exec_lo, s7
    dd 0xbf88ff83    ; 0132c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6100002, 0x02052186    ; 01330: v_bfe_u32 v2, v134, 16, 1
    dd 0xd6100003, 0x0205217e    ; 01338: v_bfe_u32 v3, v126, 16, 1
    dd 0xd6100004, 0x02052187    ; 01340: v_bfe_u32 v4, v135, 16, 1
    dd 0xd6100005, 0x0205217f    ; 01348: v_bfe_u32 v5, v127, 16, 1
    dd 0xd6100006, 0x02052188    ; 01350: v_bfe_u32 v6, v136, 16, 1
    dd 0xd6100007, 0x02052180    ; 01358: v_bfe_u32 v7, v128, 16, 1
    dd 0xd6100008, 0x02052189    ; 01360: v_bfe_u32 v8, v137, 16, 1
    dd 0xd6100009, 0x02052181    ; 01368: v_bfe_u32 v9, v129, 16, 1
    dd 0xd610000a, 0x0205218a    ; 01370: v_bfe_u32 v10, v138, 16, 1
    dd 0xd610000b, 0x02052182    ; 01378: v_bfe_u32 v11, v130, 16, 1
    dd 0xd610000c, 0x0205218b    ; 01380: v_bfe_u32 v12, v139, 16, 1
    dd 0xd610000d, 0x02052183    ; 01388: v_bfe_u32 v13, v131, 16, 1
    dd 0xd610000e, 0x0205218c    ; 01390: v_bfe_u32 v14, v140, 16, 1
    dd 0xd610000f, 0x02052184    ; 01398: v_bfe_u32 v15, v132, 16, 1
    dd 0xd6100010, 0x0205218d    ; 013a0: v_bfe_u32 v16, v141, 16, 1
    dd 0xd6100011, 0x02052185    ; 013a8: v_bfe_u32 v17, v133, 16, 1
    dd 0xd6550002, 0x03fe0586, 0x00007fff    ; 013b0: v_add3_u32 v2, v134, v2, 0x7fff
    dd 0xd6550003, 0x03fe077e, 0x00007fff    ; 013bc: v_add3_u32 v3, v126, v3, 0x7fff
    dd 0xd6550004, 0x03fe0987, 0x00007fff    ; 013c8: v_add3_u32 v4, v135, v4, 0x7fff
    dd 0xd6550005, 0x03fe0b7f, 0x00007fff    ; 013d4: v_add3_u32 v5, v127, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d88, 0x00007fff    ; 013e0: v_add3_u32 v6, v136, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f80, 0x00007fff    ; 013ec: v_add3_u32 v7, v128, v7, 0x7fff
    dd 0xd6550008, 0x03fe1189, 0x00007fff    ; 013f8: v_add3_u32 v8, v137, v8, 0x7fff
    dd 0xd6550009, 0x03fe1381, 0x00007fff    ; 01404: v_add3_u32 v9, v129, v9, 0x7fff
    dd 0xd6550017, 0x03fe158a, 0x00007fff    ; 01410: v_add3_u32 v23, v138, v10, 0x7fff
    dd 0xd6550018, 0x03fe1782, 0x00007fff    ; 0141c: v_add3_u32 v24, v130, v11, 0x7fff
    dd 0xd6550019, 0x03fe198b, 0x00007fff    ; 01428: v_add3_u32 v25, v139, v12, 0x7fff
    dd 0xd655001a, 0x03fe1b83, 0x00007fff    ; 01434: v_add3_u32 v26, v131, v13, 0x7fff
    dd 0xd655001b, 0x03fe1d8c, 0x00007fff    ; 01440: v_add3_u32 v27, v140, v14, 0x7fff
    dd 0xd655001c, 0x03fe1f84, 0x00007fff    ; 0144c: v_add3_u32 v28, v132, v15, 0x7fff
    dd 0xd655001d, 0x03fe218d, 0x00007fff    ; 01458: v_add3_u32 v29, v141, v16, 0x7fff
    dd 0xd655001e, 0x03fe2385, 0x00007fff    ; 01464: v_add3_u32 v30, v133, v17, 0x7fff
    dd 0x361404ff, 0xffff0000    ; 01470: v_and_b32_e32 v10, 0xffff0000, v2
    dd 0x360406ff, 0xffff0000    ; 01478: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x361608ff, 0xffff0000    ; 01480: v_and_b32_e32 v11, 0xffff0000, v4
    dd 0x36060aff, 0xffff0000    ; 01488: v_and_b32_e32 v3, 0xffff0000, v5
    dd 0x36180cff, 0xffff0000    ; 01490: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0x36080eff, 0xffff0000    ; 01498: v_and_b32_e32 v4, 0xffff0000, v7
    dd 0x361a10ff, 0xffff0000    ; 014a0: v_and_b32_e32 v13, 0xffff0000, v8
    dd 0x360a12ff, 0xffff0000    ; 014a8: v_and_b32_e32 v5, 0xffff0000, v9
    dd 0x361c2eff, 0xffff0000    ; 014b0: v_and_b32_e32 v14, 0xffff0000, v23
    dd 0x360c30ff, 0xffff0000    ; 014b8: v_and_b32_e32 v6, 0xffff0000, v24
    dd 0x361e32ff, 0xffff0000    ; 014c0: v_and_b32_e32 v15, 0xffff0000, v25
    dd 0x360e34ff, 0xffff0000    ; 014c8: v_and_b32_e32 v7, 0xffff0000, v26
    dd 0x362036ff, 0xffff0000    ; 014d0: v_and_b32_e32 v16, 0xffff0000, v27
    dd 0x361038ff, 0xffff0000    ; 014d8: v_and_b32_e32 v8, 0xffff0000, v28
    dd 0x36223aff, 0xffff0000    ; 014e0: v_and_b32_e32 v17, 0xffff0000, v29
    dd 0x36123cff, 0xffff0000    ; 014e8: v_and_b32_e32 v9, 0xffff0000, v30
    dd 0x8b077e03    ; 014f0: s_and_b32 s7, s3, exec_lo
    dd 0xbfa100d9    ; 014f4: s_cbranch_scc0 217
    dd 0x8107a002    ; 014f8: s_add_co_i32 s7, s2, 32
    dd 0xbf870499    ; 014fc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x9307ff07, 0x00040005    ; 01500: s_bfe_u32 s7, s7, 0x40005
    dd 0xbf0a8e07    ; 01508: s_cmp_lt_u32 s7, 14
    dd 0xbfa200d3    ; 0150c: s_cbranch_scc1 211
    dd 0x7e3a0280    ; 01510: v_mov_b32_e32 v29, 0
    dd 0x84078407    ; 01514: s_lshl_b32 s7, s7, 4
    dd 0xbf870099    ; 01518: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd647001c, 0x02060207    ; 0151c: v_add_lshl_u32 v28, s7, v1, 1
    dd 0xd6520028, 0x0449051c    ; 01524: v_lshl_add_u64 v[40:41], v[28:29], 2, v[18:19]
    dd 0xca2c011c, 0x1818389f    ; 0152c: v_dual_mov_b32 v24, v28 :: v_dual_ashrrev_i32 v25, 31, v28
    dd 0x4a383890    ; 01534: v_add_nc_u32_e32 v28, 16, v28
    dd 0xbf882f9f    ; 01538: s_wait_alu depctr_va_vdst(2)
    dd 0xee05007c, 0x00000017, 0x00000028    ; 0153c: global_load_b32 v23, v[40:41], off
    dd 0xd652002a, 0x04490518    ; 01548: v_lshl_add_u64 v[42:43], v[24:25], 2, v[18:19]
    dd 0xd652002c, 0x0449051c    ; 01550: v_lshl_add_u64 v[44:45], v[28:29], 2, v[18:19]
    dd 0x343a389f    ; 01558: v_ashrrev_i32_e32 v29, 31, v28
    dd 0xbf882f9f    ; 0155c: s_wait_alu depctr_va_vdst(2)
    dd 0xbf850001    ; 01560: s_clause 0x1
    dd 0xee05807c, 0x00000020, 0x0000142a    ; 01564: global_load_b96 v[32:34], v[42:43], off offset:20
    dd 0xee05c07c, 0x00000018, 0x0000042a    ; 01570: global_load_b128 v[24:27], v[42:43], off offset:4
    dd 0xd6520012, 0x0449051c    ; 0157c: v_lshl_add_u64 v[18:19], v[28:29], 2, v[18:19]
    dd 0xbf882f9f    ; 01584: s_wait_alu depctr_va_vdst(2)
    dd 0xee05007c, 0x00000023, 0x0000002c    ; 01588: global_load_b32 v35, v[44:45], off
    dd 0xbf880f9f    ; 01594: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 01598: s_clause 0x1
    dd 0xee05807c, 0x00000024, 0x00001412    ; 0159c: global_load_b96 v[36:38], v[18:19], off offset:20
    dd 0xee05c07c, 0x0000001c, 0x00000412    ; 015a8: global_load_b128 v[28:31], v[18:19], off offset:4
    dd 0xbfc00005    ; 015b4: s_wait_loadcnt 0x5
    dd 0xcf0c3117, 0x000a0117, 0x17000b27    ; 015b8: v_dual_mul_f32 v39, v23, v10 :: v_dual_mul_f32 v23, v23, v11
    dd 0xbfc00004    ; 015c4: s_wait_loadcnt 0x4
    dd 0x105c1f20    ; 015c8: v_mul_f32_e32 v46, v32, v15
    dd 0xbfc00003    ; 015cc: s_wait_loadcnt 0x3
    dd 0xc8c61718, 0x0b0a1518    ; 015d0: v_dual_mul_f32 v11, v24, v11 :: v_dual_mul_f32 v10, v24, v10
    dd 0xbfc00002    ; 015d8: s_wait_loadcnt 0x2
    dd 0xc8c60523, 0x18220723    ; 015dc: v_dual_mul_f32 v24, v35, v2 :: v_dual_mul_f32 v35, v35, v3
    dd 0xc8c61919, 0x2f301b1a    ; 015e4: v_dual_mul_f32 v47, v25, v12 :: v_dual_mul_f32 v48, v26, v13
    dd 0xc8c6191a, 0x0c0c1b19    ; 015ec: v_dual_mul_f32 v12, v26, v12 :: v_dual_mul_f32 v13, v25, v13
    dd 0xc8c61d1b, 0x190e1d20    ; 015f4: v_dual_mul_f32 v25, v27, v14 :: v_dual_mul_f32 v14, v32, v14
    dd 0xc8c61f1b, 0x0f1a2121    ; 015fc: v_dual_mul_f32 v15, v27, v15 :: v_dual_mul_f32 v26, v33, v16
    dd 0xc8c62322, 0x1b102122    ; 01604: v_dual_mul_f32 v27, v34, v17 :: v_dual_mul_f32 v16, v34, v16
    dd 0xcf0c5121, 0x00110127, 0x0b000b11    ; 0160c: v_dual_mul_f32 v17, v33, v17 :: v_dual_sub_f32 v11, v39, v11
    dd 0xbfc00000    ; 01618: s_wait_loadcnt 0x0
    dd 0xc9061517, 0x0a02071c    ; 0161c: v_dual_add_f32 v10, v23, v10 :: v_dual_mul_f32 v3, v28, v3
    dd 0xc8ca051c, 0x0216612f    ; 01624: v_dual_mul_f32 v2, v28, v2 :: v_dual_sub_f32 v23, v47, v48
    dd 0x0618190d    ; 0162c: v_add_f32_e32 v12, v13, v12
    dd 0xc8c6091d, 0x0d1c0b1e    ; 01630: v_dual_mul_f32 v13, v29, v4 :: v_dual_mul_f32 v28, v30, v5
    dd 0xc8c6091e, 0x04040b1d    ; 01638: v_dual_mul_f32 v4, v30, v4 :: v_dual_mul_f32 v5, v29, v5
    dd 0x08325d19    ; 01640: v_sub_f32_e32 v25, v25, v46
    dd 0x061c1d0f    ; 01644: v_add_f32_e32 v14, v15, v14
    dd 0xcf0c311f, 0x00060124, 0x1d00070f    ; 01648: v_dual_mul_f32 v15, v31, v6 :: v_dual_mul_f32 v29, v36, v7
    dd 0xc8c60d24, 0x06060f1f    ; 01654: v_dual_mul_f32 v6, v36, v6 :: v_dual_mul_f32 v7, v31, v7
    dd 0xcf14411a, 0x001b0111, 0x1000101a    ; 0165c: v_dual_sub_f32 v26, v26, v27 :: v_dual_add_f32 v16, v17, v16
    dd 0xcf0c3125, 0x00080126, 0x1b000911    ; 01668: v_dual_mul_f32 v17, v37, v8 :: v_dual_mul_f32 v27, v38, v9
    dd 0xc8c61126, 0x08081325    ; 01674: v_dual_mul_f32 v8, v38, v8 :: v_dual_mul_f32 v9, v37, v9
    dd 0xd610001e, 0x0205210b    ; 0167c: v_bfe_u32 v30, v11, 16, 1
    dd 0xd610001f, 0x0205210a    ; 01684: v_bfe_u32 v31, v10, 16, 1
    dd 0xc9480718, 0x03020523    ; 0168c: v_dual_sub_f32 v3, v24, v3 :: v_dual_add_f32 v2, v35, v2
    dd 0xd6100018, 0x02052117    ; 01694: v_bfe_u32 v24, v23, 16, 1
    dd 0xd6100020, 0x0205210c    ; 0169c: v_bfe_u32 v32, v12, 16, 1
    dd 0x0838390d    ; 016a4: v_sub_f32_e32 v28, v13, v28
    dd 0x06080905    ; 016a8: v_add_f32_e32 v4, v5, v4
    dd 0xd6100005, 0x02052119    ; 016ac: v_bfe_u32 v5, v25, 16, 1
    dd 0xd610000d, 0x0205210e    ; 016b4: v_bfe_u32 v13, v14, 16, 1
    dd 0x083a3b0f    ; 016bc: v_sub_f32_e32 v29, v15, v29
    dd 0x060c0d07    ; 016c0: v_add_f32_e32 v6, v7, v6
    dd 0xd6100007, 0x0205211a    ; 016c4: v_bfe_u32 v7, v26, 16, 1
    dd 0xd610000f, 0x02052110    ; 016cc: v_bfe_u32 v15, v16, 16, 1
    dd 0x08363711    ; 016d4: v_sub_f32_e32 v27, v17, v27
    dd 0x06101109    ; 016d8: v_add_f32_e32 v8, v9, v8
    dd 0xd6550009, 0x03fe3d0b, 0x00007fff    ; 016dc: v_add3_u32 v9, v11, v30, 0x7fff
    dd 0xd655000b, 0x03fe3f0a, 0x00007fff    ; 016e8: v_add3_u32 v11, v10, v31, 0x7fff
    dd 0xd6100011, 0x02052103    ; 016f4: v_bfe_u32 v17, v3, 16, 1
    dd 0xd610001e, 0x02052102    ; 016fc: v_bfe_u32 v30, v2, 16, 1
    dd 0xd6550017, 0x03fe3117, 0x00007fff    ; 01704: v_add3_u32 v23, v23, v24, 0x7fff
    dd 0xd6550018, 0x03fe410c, 0x00007fff    ; 01710: v_add3_u32 v24, v12, v32, 0x7fff
    dd 0xd610001f, 0x0205211c    ; 0171c: v_bfe_u32 v31, v28, 16, 1
    dd 0xd6100020, 0x02052104    ; 01724: v_bfe_u32 v32, v4, 16, 1
    dd 0xd6550005, 0x03fe0b19, 0x00007fff    ; 0172c: v_add3_u32 v5, v25, v5, 0x7fff
    dd 0xd6550019, 0x03fe1b0e, 0x00007fff    ; 01738: v_add3_u32 v25, v14, v13, 0x7fff
    dd 0xd6100021, 0x0205211d    ; 01744: v_bfe_u32 v33, v29, 16, 1
    dd 0xd6100022, 0x02052106    ; 0174c: v_bfe_u32 v34, v6, 16, 1
    dd 0xd6550007, 0x03fe0f1a, 0x00007fff    ; 01754: v_add3_u32 v7, v26, v7, 0x7fff
    dd 0xd655001a, 0x03fe1f10, 0x00007fff    ; 01760: v_add3_u32 v26, v16, v15, 0x7fff
    dd 0xd6100023, 0x0205211b    ; 0176c: v_bfe_u32 v35, v27, 16, 1
    dd 0xd6100024, 0x02052108    ; 01774: v_bfe_u32 v36, v8, 16, 1
    dd 0x361412ff, 0xffff0000    ; 0177c: v_and_b32_e32 v10, 0xffff0000, v9
    dd 0x361616ff, 0xffff0000    ; 01784: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0xd6550003, 0x03fe2303, 0x00007fff    ; 0178c: v_add3_u32 v3, v3, v17, 0x7fff
    dd 0xd6550009, 0x03fe3d02, 0x00007fff    ; 01798: v_add3_u32 v9, v2, v30, 0x7fff
    dd 0x36182eff, 0xffff0000    ; 017a4: v_and_b32_e32 v12, 0xffff0000, v23
    dd 0x361a30ff, 0xffff0000    ; 017ac: v_and_b32_e32 v13, 0xffff0000, v24
    dd 0xd6550017, 0x03fe3f1c, 0x00007fff    ; 017b4: v_add3_u32 v23, v28, v31, 0x7fff
    dd 0xd6550018, 0x03fe4104, 0x00007fff    ; 017c0: v_add3_u32 v24, v4, v32, 0x7fff
    dd 0x361c0aff, 0xffff0000    ; 017cc: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x361e32ff, 0xffff0000    ; 017d4: v_and_b32_e32 v15, 0xffff0000, v25
    dd 0xd6550019, 0x03fe431d, 0x00007fff    ; 017dc: v_add3_u32 v25, v29, v33, 0x7fff
    dd 0xd655001c, 0x03fe4506, 0x00007fff    ; 017e8: v_add3_u32 v28, v6, v34, 0x7fff
    dd 0x36200eff, 0xffff0000    ; 017f4: v_and_b32_e32 v16, 0xffff0000, v7
    dd 0x362234ff, 0xffff0000    ; 017fc: v_and_b32_e32 v17, 0xffff0000, v26
    dd 0xd655001a, 0x03fe471b, 0x00007fff    ; 01804: v_add3_u32 v26, v27, v35, 0x7fff
    dd 0xd655001b, 0x03fe4908, 0x00007fff    ; 01810: v_add3_u32 v27, v8, v36, 0x7fff
    dd 0x360406ff, 0xffff0000    ; 0181c: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x360612ff, 0xffff0000    ; 01824: v_and_b32_e32 v3, 0xffff0000, v9
    dd 0x36082eff, 0xffff0000    ; 0182c: v_and_b32_e32 v4, 0xffff0000, v23
    dd 0x360a30ff, 0xffff0000    ; 01834: v_and_b32_e32 v5, 0xffff0000, v24
    dd 0x360c32ff, 0xffff0000    ; 0183c: v_and_b32_e32 v6, 0xffff0000, v25
    dd 0x360e38ff, 0xffff0000    ; 01844: v_and_b32_e32 v7, 0xffff0000, v28
    dd 0x361034ff, 0xffff0000    ; 0184c: v_and_b32_e32 v8, 0xffff0000, v26
    dd 0x361236ff, 0xffff0000    ; 01854: v_and_b32_e32 v9, 0xffff0000, v27
    dd 0xbf88ff83    ; 0185c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd62a0512, 0x0409010a    ; 01860: v_max3_num_f32 v18, |v10|, 0, |v2|
    dd 0x7f323880    ; 01868: v_mov_b16_e32 v25.h, 0
    dd 0xbe8700ff, 0xc3e00000    ; 0186c: s_mov_b32 s7, 0xc3e00000
    dd 0xbf870112    ; 01874: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0612, 0x040e1712    ; 01878: v_max3_num_f32 v18, v18, |v11|, |v3|
    dd 0xd644001a, 0x03fe3319, 0x07060302    ; 01880: v_perm_b32 v26, v25, v25, 0x7060302
    dd 0xd644001b, 0x03fe3319, 0x07060302    ; 0188c: v_perm_b32 v27, v25, v25, 0x7060302
    dd 0xbf8701b3    ; 01898: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd62a0612, 0x04121912    ; 0189c: v_max3_num_f32 v18, v18, |v12|, |v4|
    dd 0xd6440018, 0x03fe3319, 0x07060302    ; 018a4: v_perm_b32 v24, v25, v25, 0x7060302
    dd 0x7e323999    ; 018b0: v_mov_b16_e32 v25.l, v25.h
    dd 0xd62a0612, 0x04161b12    ; 018b4: v_max3_num_f32 v18, v18, |v13|, |v5|
    dd 0xbf870091    ; 018bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0612, 0x041a1d12    ; 018c0: v_max3_num_f32 v18, v18, |v14|, |v6|
    dd 0xd62a0612, 0x041e1f12    ; 018c8: v_max3_num_f32 v18, v18, |v15|, |v7|
    dd 0xbf870091    ; 018d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0612, 0x04222112    ; 018d4: v_max3_num_f32 v18, v18, |v16|, |v8|
    dd 0xd62a0612, 0x04262312    ; 018dc: v_max3_num_f32 v18, v18, |v17|, |v9|
    dd 0xbf870091    ; 018e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6730013, 0x02812112    ; 018e8: v_permlane_xor_b32 v19, v18, 16, 32
    dd 0xd62a0012, 0x03fe2712, 0x38d1b717    ; 018f0: v_max3_num_f32 v18, v18, v19, 0x38d1b717
    dd 0xbf870091    ; 018fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x102424ff, 0x3b124925    ; 01900: v_mul_f32_e32 v18, 0x3b124925, v18
    dd 0x4a2424ff, 0x007fffff    ; 01908: v_add_nc_u32_e32 v18, 0x7fffff, v18
    dd 0xbf870091    ; 01910: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362624ff, 0xff800000    ; 01914: v_and_b32_e32 v19, 0xff800000, v18
    dd 0x4c2626ff, 0x7f000000    ; 0191c: v_sub_nc_u32_e32 v19, 0x7f000000, v19
    dd 0xbf870001    ; 01924: s_delay_alu instid0(VALU_DEP_1)
    dd 0xc8c6270a, 0x0a0a270b    ; 01928: v_dual_mul_f32 v10, v10, v19 :: v_dual_mul_f32 v11, v11, v19
    dd 0xc8c6270c, 0x0c0c270d    ; 01930: v_dual_mul_f32 v12, v12, v19 :: v_dual_mul_f32 v13, v13, v19
    dd 0xc8c6270e, 0x0e0e270f    ; 01938: v_dual_mul_f32 v14, v14, v19 :: v_dual_mul_f32 v15, v15, v19
    dd 0xc8c62710, 0x10102711    ; 01940: v_dual_mul_f32 v16, v16, v19 :: v_dual_mul_f32 v17, v17, v19
    dd 0xc8c62702, 0x02022703    ; 01948: v_dual_mul_f32 v2, v2, v19 :: v_dual_mul_f32 v3, v3, v19
    dd 0xc8c62704, 0x04042705    ; 01950: v_dual_mul_f32 v4, v4, v19 :: v_dual_mul_f32 v5, v5, v19
    dd 0xc8c62706, 0x06062707    ; 01958: v_dual_mul_f32 v6, v6, v19 :: v_dual_mul_f32 v7, v7, v19
    dd 0xc8c62708, 0x08082709    ; 01960: v_dual_mul_f32 v8, v8, v19 :: v_dual_mul_f32 v9, v9, v19
    dd 0xd631000a, 0x03fc0f0a, 0x43e00000    ; 01968: v_med3_num_f32 v10, v10, s7, 0x43e00000
    dd 0xd631000b, 0x03fc0f0b, 0x43e00000    ; 01974: v_med3_num_f32 v11, v11, s7, 0x43e00000
    dd 0xd631000c, 0x03fc0f0c, 0x43e00000    ; 01980: v_med3_num_f32 v12, v12, s7, 0x43e00000
    dd 0xd631000d, 0x03fc0f0d, 0x43e00000    ; 0198c: v_med3_num_f32 v13, v13, s7, 0x43e00000
    dd 0xd631000e, 0x03fc0f0e, 0x43e00000    ; 01998: v_med3_num_f32 v14, v14, s7, 0x43e00000
    dd 0xd631000f, 0x03fc0f0f, 0x43e00000    ; 019a4: v_med3_num_f32 v15, v15, s7, 0x43e00000
    dd 0xd6310010, 0x03fc0f10, 0x43e00000    ; 019b0: v_med3_num_f32 v16, v16, s7, 0x43e00000
    dd 0xd6310011, 0x03fc0f11, 0x43e00000    ; 019bc: v_med3_num_f32 v17, v17, s7, 0x43e00000
    dd 0xd6310002, 0x03fc0f02, 0x43e00000    ; 019c8: v_med3_num_f32 v2, v2, s7, 0x43e00000
    dd 0xd6310003, 0x03fc0f03, 0x43e00000    ; 019d4: v_med3_num_f32 v3, v3, s7, 0x43e00000
    dd 0xd6310004, 0x03fc0f04, 0x43e00000    ; 019e0: v_med3_num_f32 v4, v4, s7, 0x43e00000
    dd 0xd6310005, 0x03fc0f05, 0x43e00000    ; 019ec: v_med3_num_f32 v5, v5, s7, 0x43e00000
    dd 0xd6310006, 0x03fc0f06, 0x43e00000    ; 019f8: v_med3_num_f32 v6, v6, s7, 0x43e00000
    dd 0xd6310007, 0x03fc0f07, 0x43e00000    ; 01a04: v_med3_num_f32 v7, v7, s7, 0x43e00000
    dd 0xd6310008, 0x03fc0f08, 0x43e00000    ; 01a10: v_med3_num_f32 v8, v8, s7, 0x43e00000
    dd 0xd6310009, 0x03fc0f09, 0x43e00000    ; 01a1c: v_med3_num_f32 v9, v9, s7, 0x43e00000
    dd 0xd769001a, 0x0202170a    ; 01a28: v_cvt_pk_fp8_f32 v26.l, v10, v11
    dd 0xd769401a, 0x02021b0c    ; 01a30: v_cvt_pk_fp8_f32 v26.h, v12, v13 op_sel:[0,0,1]
    dd 0xd769001b, 0x02021f0e    ; 01a38: v_cvt_pk_fp8_f32 v27.l, v14, v15
    dd 0xd769401b, 0x02022310    ; 01a40: v_cvt_pk_fp8_f32 v27.h, v16, v17 op_sel:[0,0,1]
    dd 0xd7690018, 0x02020702    ; 01a48: v_cvt_pk_fp8_f32 v24.l, v2, v3
    dd 0xd7694018, 0x02020b04    ; 01a50: v_cvt_pk_fp8_f32 v24.h, v4, v5 op_sel:[0,0,1]
    dd 0xd7690019, 0x02020f06    ; 01a58: v_cvt_pk_fp8_f32 v25.l, v6, v7
    dd 0xd7694019, 0x02021308    ; 01a60: v_cvt_pk_fp8_f32 v25.h, v8, v9 op_sel:[0,0,1]
    dd 0xbf880f9f    ; 01a68: s_wait_alu depctr_va_vdst(0)
    dd 0xd9380604, 0x00181a16    ; 01a6c: ds_store_2addr_b64 v22, v[26:27], v[24:25] offset0:4 offset1:6
    dd 0x8b7e6a7e    ; 01a74: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0x32042497    ; 01a78: v_lshrrev_b32_e32 v2, 23, v18
    dd 0xbf880f9f    ; 01a7c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8782401, 0x00000215    ; 01a80: ds_store_b8 v21, v2 offset:9217
    dd 0x8c7e007e    ; 01a88: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf88ff83    ; 01a8c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6580002, 0x0240459f    ; 01a90: v_or3_b32 v2, v159, s34, 16
    dd 0xbf8704a1    ; 01a98: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44c0000, 0x0202040e    ; 01a9c: v_cmp_gt_u32_e64 s0, s14, v2
    dd 0x8c070006    ; 01aa4: s_or_b32 s7, s6, s0
    dd 0xbe802007    ; 01aa8: s_and_saveexec_b32 s0, s7
    dd 0xbfa503c6    ; 01aac: s_cbranch_execz 966
    dd 0x7e243a80    ; 01ab0: v_mov_b64_e32 v[18:19], 0
    dd 0x8b077e03    ; 01ab4: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1000c    ; 01ab8: s_cbranch_scc0 12
    dd 0xca200080, 0x03033e22    ; 01abc: v_dual_mov_b32 v3, 0 :: v_dual_add_nc_u32 v2, s34, v159
    dd 0xbf8700d1    ; 01ac4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0xd6520004, 0x01310502    ; 01ac8: v_lshl_add_u64 v[4:5], v[2:3], 2, s[76:77]
    dd 0xbf880f9f    ; 01ad0: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000002, 0x00004004    ; 01ad4: global_load_b32 v2, v[4:5], off offset:64
    dd 0xbfc00000    ; 01ae0: s_wait_loadcnt 0x0
    dd 0x3e040488    ; 01ae4: v_lshlrev_b64_e32 v[2:3], 8, v[2:3]
    dd 0x5024041e    ; 01ae8: v_add_nc_u64_e32 v[18:19], s[30:31], v[2:3]
    dd 0xd6100002, 0x02052176    ; 01aec: v_bfe_u32 v2, v118, 16, 1
    dd 0xd6100003, 0x0205216e    ; 01af4: v_bfe_u32 v3, v110, 16, 1
    dd 0xbf88ff83    ; 01afc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6100004, 0x02052177    ; 01b00: v_bfe_u32 v4, v119, 16, 1
    dd 0xd6100005, 0x0205216f    ; 01b08: v_bfe_u32 v5, v111, 16, 1
    dd 0xd6100006, 0x02052178    ; 01b10: v_bfe_u32 v6, v120, 16, 1
    dd 0xd6100007, 0x02052170    ; 01b18: v_bfe_u32 v7, v112, 16, 1
    dd 0xd6100008, 0x02052179    ; 01b20: v_bfe_u32 v8, v121, 16, 1
    dd 0xd6100009, 0x02052171    ; 01b28: v_bfe_u32 v9, v113, 16, 1
    dd 0xd610000a, 0x0205217a    ; 01b30: v_bfe_u32 v10, v122, 16, 1
    dd 0xd610000b, 0x02052172    ; 01b38: v_bfe_u32 v11, v114, 16, 1
    dd 0xd610000c, 0x0205217b    ; 01b40: v_bfe_u32 v12, v123, 16, 1
    dd 0xd610000d, 0x02052173    ; 01b48: v_bfe_u32 v13, v115, 16, 1
    dd 0xd610000e, 0x0205217c    ; 01b50: v_bfe_u32 v14, v124, 16, 1
    dd 0xd610000f, 0x02052174    ; 01b58: v_bfe_u32 v15, v116, 16, 1
    dd 0xd6100010, 0x0205217d    ; 01b60: v_bfe_u32 v16, v125, 16, 1
    dd 0xd6100011, 0x02052175    ; 01b68: v_bfe_u32 v17, v117, 16, 1
    dd 0xd6550002, 0x03fe0576, 0x00007fff    ; 01b70: v_add3_u32 v2, v118, v2, 0x7fff
    dd 0xd6550003, 0x03fe076e, 0x00007fff    ; 01b7c: v_add3_u32 v3, v110, v3, 0x7fff
    dd 0xd6550004, 0x03fe0977, 0x00007fff    ; 01b88: v_add3_u32 v4, v119, v4, 0x7fff
    dd 0xd6550005, 0x03fe0b6f, 0x00007fff    ; 01b94: v_add3_u32 v5, v111, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d78, 0x00007fff    ; 01ba0: v_add3_u32 v6, v120, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f70, 0x00007fff    ; 01bac: v_add3_u32 v7, v112, v7, 0x7fff
    dd 0xd6550008, 0x03fe1179, 0x00007fff    ; 01bb8: v_add3_u32 v8, v121, v8, 0x7fff
    dd 0xd6550009, 0x03fe1371, 0x00007fff    ; 01bc4: v_add3_u32 v9, v113, v9, 0x7fff
    dd 0xd6550015, 0x03fe157a, 0x00007fff    ; 01bd0: v_add3_u32 v21, v122, v10, 0x7fff
    dd 0xd6550016, 0x03fe1772, 0x00007fff    ; 01bdc: v_add3_u32 v22, v114, v11, 0x7fff
    dd 0xd6550017, 0x03fe197b, 0x00007fff    ; 01be8: v_add3_u32 v23, v123, v12, 0x7fff
    dd 0xd6550018, 0x03fe1b73, 0x00007fff    ; 01bf4: v_add3_u32 v24, v115, v13, 0x7fff
    dd 0xd6550019, 0x03fe1d7c, 0x00007fff    ; 01c00: v_add3_u32 v25, v124, v14, 0x7fff
    dd 0xd655001a, 0x03fe1f74, 0x00007fff    ; 01c0c: v_add3_u32 v26, v116, v15, 0x7fff
    dd 0xd655001b, 0x03fe217d, 0x00007fff    ; 01c18: v_add3_u32 v27, v125, v16, 0x7fff
    dd 0xd655001c, 0x03fe2375, 0x00007fff    ; 01c24: v_add3_u32 v28, v117, v17, 0x7fff
    dd 0x361404ff, 0xffff0000    ; 01c30: v_and_b32_e32 v10, 0xffff0000, v2
    dd 0x360406ff, 0xffff0000    ; 01c38: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x361608ff, 0xffff0000    ; 01c40: v_and_b32_e32 v11, 0xffff0000, v4
    dd 0x36060aff, 0xffff0000    ; 01c48: v_and_b32_e32 v3, 0xffff0000, v5
    dd 0x36180cff, 0xffff0000    ; 01c50: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0x36080eff, 0xffff0000    ; 01c58: v_and_b32_e32 v4, 0xffff0000, v7
    dd 0x361a10ff, 0xffff0000    ; 01c60: v_and_b32_e32 v13, 0xffff0000, v8
    dd 0x360a12ff, 0xffff0000    ; 01c68: v_and_b32_e32 v5, 0xffff0000, v9
    dd 0x361c2aff, 0xffff0000    ; 01c70: v_and_b32_e32 v14, 0xffff0000, v21
    dd 0x360c2cff, 0xffff0000    ; 01c78: v_and_b32_e32 v6, 0xffff0000, v22
    dd 0x361e2eff, 0xffff0000    ; 01c80: v_and_b32_e32 v15, 0xffff0000, v23
    dd 0x360e30ff, 0xffff0000    ; 01c88: v_and_b32_e32 v7, 0xffff0000, v24
    dd 0x362032ff, 0xffff0000    ; 01c90: v_and_b32_e32 v16, 0xffff0000, v25
    dd 0x361034ff, 0xffff0000    ; 01c98: v_and_b32_e32 v8, 0xffff0000, v26
    dd 0x362236ff, 0xffff0000    ; 01ca0: v_and_b32_e32 v17, 0xffff0000, v27
    dd 0x361238ff, 0xffff0000    ; 01ca8: v_and_b32_e32 v9, 0xffff0000, v28
    dd 0x8b077e03    ; 01cb0: s_and_b32 s7, s3, exec_lo
    dd 0xbfa100d8    ; 01cb4: s_cbranch_scc0 216
    dd 0x9307ff02, 0x00040005    ; 01cb8: s_bfe_u32 s7, s2, 0x40005
    dd 0xbf870009    ; 01cc0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0a8e07    ; 01cc4: s_cmp_lt_u32 s7, 14
    dd 0xbfa200d3    ; 01cc8: s_cbranch_scc1 211
    dd 0x7e360280    ; 01ccc: v_mov_b32_e32 v27, 0
    dd 0x84078407    ; 01cd0: s_lshl_b32 s7, s7, 4
    dd 0xbf870099    ; 01cd4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd647001a, 0x02060207    ; 01cd8: v_add_lshl_u32 v26, s7, v1, 1
    dd 0xd6520026, 0x0449051a    ; 01ce0: v_lshl_add_u64 v[38:39], v[26:27], 2, v[18:19]
    dd 0xca2c011a, 0x1616349f    ; 01ce8: v_dual_mov_b32 v22, v26 :: v_dual_ashrrev_i32 v23, 31, v26
    dd 0x4a343490    ; 01cf0: v_add_nc_u32_e32 v26, 16, v26
    dd 0xbf880f9f    ; 01cf4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000015, 0x00000026    ; 01cf8: global_load_b32 v21, v[38:39], off
    dd 0xd6520028, 0x04490516    ; 01d04: v_lshl_add_u64 v[40:41], v[22:23], 2, v[18:19]
    dd 0xd652002a, 0x0449051a    ; 01d0c: v_lshl_add_u64 v[42:43], v[26:27], 2, v[18:19]
    dd 0x3436349f    ; 01d14: v_ashrrev_i32_e32 v27, 31, v26
    dd 0xbf882f9f    ; 01d18: s_wait_alu depctr_va_vdst(2)
    dd 0xbf850001    ; 01d1c: s_clause 0x1
    dd 0xee05807c, 0x0000001e, 0x00001428    ; 01d20: global_load_b96 v[30:32], v[40:41], off offset:20
    dd 0xee05c07c, 0x00000016, 0x00000428    ; 01d2c: global_load_b128 v[22:25], v[40:41], off offset:4
    dd 0xd652002c, 0x0449051a    ; 01d38: v_lshl_add_u64 v[44:45], v[26:27], 2, v[18:19]
    dd 0xbf882f9f    ; 01d40: s_wait_alu depctr_va_vdst(2)
    dd 0xee05007c, 0x00000021, 0x0000002a    ; 01d44: global_load_b32 v33, v[42:43], off
    dd 0xbf880f9f    ; 01d50: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 01d54: s_clause 0x1
    dd 0xee05807c, 0x00000022, 0x0000142c    ; 01d58: global_load_b96 v[34:36], v[44:45], off offset:20
    dd 0xee05c07c, 0x0000001a, 0x0000042c    ; 01d64: global_load_b128 v[26:29], v[44:45], off offset:4
    dd 0xbfc00005    ; 01d70: s_wait_loadcnt 0x5
    dd 0xcf0c3115, 0x000a0115, 0x15000b25    ; 01d74: v_dual_mul_f32 v37, v21, v10 :: v_dual_mul_f32 v21, v21, v11
    dd 0xbfc00004    ; 01d80: s_wait_loadcnt 0x4
    dd 0x105c1f1e    ; 01d84: v_mul_f32_e32 v46, v30, v15
    dd 0xbfc00003    ; 01d88: s_wait_loadcnt 0x3
    dd 0xc8c61716, 0x0b0a1516    ; 01d8c: v_dual_mul_f32 v11, v22, v11 :: v_dual_mul_f32 v10, v22, v10
    dd 0xbfc00002    ; 01d94: s_wait_loadcnt 0x2
    dd 0xc8c60521, 0x16200721    ; 01d98: v_dual_mul_f32 v22, v33, v2 :: v_dual_mul_f32 v33, v33, v3
    dd 0xc8c61917, 0x2f301b18    ; 01da0: v_dual_mul_f32 v47, v23, v12 :: v_dual_mul_f32 v48, v24, v13
    dd 0xc8c61918, 0x0c0c1b17    ; 01da8: v_dual_mul_f32 v12, v24, v12 :: v_dual_mul_f32 v13, v23, v13
    dd 0xc8c61d19, 0x170e1d1e    ; 01db0: v_dual_mul_f32 v23, v25, v14 :: v_dual_mul_f32 v14, v30, v14
    dd 0xc8c61f19, 0x0f18211f    ; 01db8: v_dual_mul_f32 v15, v25, v15 :: v_dual_mul_f32 v24, v31, v16
    dd 0xc8c62320, 0x19102120    ; 01dc0: v_dual_mul_f32 v25, v32, v17 :: v_dual_mul_f32 v16, v32, v16
    dd 0xcf0c511f, 0x00110125, 0x0b000b11    ; 01dc8: v_dual_mul_f32 v17, v31, v17 :: v_dual_sub_f32 v11, v37, v11
    dd 0xbfc00000    ; 01dd4: s_wait_loadcnt 0x0
    dd 0xc9061515, 0x0a02071a    ; 01dd8: v_dual_add_f32 v10, v21, v10 :: v_dual_mul_f32 v3, v26, v3
    dd 0xc8ca051a, 0x0214612f    ; 01de0: v_dual_mul_f32 v2, v26, v2 :: v_dual_sub_f32 v21, v47, v48
    dd 0x0618190d    ; 01de8: v_add_f32_e32 v12, v13, v12
    dd 0xc8c6091b, 0x0d1a0b1c    ; 01dec: v_dual_mul_f32 v13, v27, v4 :: v_dual_mul_f32 v26, v28, v5
    dd 0xc8c6091c, 0x04040b1b    ; 01df4: v_dual_mul_f32 v4, v28, v4 :: v_dual_mul_f32 v5, v27, v5
    dd 0x082e5d17    ; 01dfc: v_sub_f32_e32 v23, v23, v46
    dd 0x061c1d0f    ; 01e00: v_add_f32_e32 v14, v15, v14
    dd 0xcf0c311d, 0x00060122, 0x1b00070f    ; 01e04: v_dual_mul_f32 v15, v29, v6 :: v_dual_mul_f32 v27, v34, v7
    dd 0xc8c60d22, 0x06060f1d    ; 01e10: v_dual_mul_f32 v6, v34, v6 :: v_dual_mul_f32 v7, v29, v7
    dd 0xcf144118, 0x00190111, 0x10001018    ; 01e18: v_dual_sub_f32 v24, v24, v25 :: v_dual_add_f32 v16, v17, v16
    dd 0xcf0c3123, 0x00080124, 0x19000911    ; 01e24: v_dual_mul_f32 v17, v35, v8 :: v_dual_mul_f32 v25, v36, v9
    dd 0xc8c61124, 0x08081323    ; 01e30: v_dual_mul_f32 v8, v36, v8 :: v_dual_mul_f32 v9, v35, v9
    dd 0xd610001c, 0x0205210b    ; 01e38: v_bfe_u32 v28, v11, 16, 1
    dd 0xd610001d, 0x0205210a    ; 01e40: v_bfe_u32 v29, v10, 16, 1
    dd 0xc9480716, 0x03020521    ; 01e48: v_dual_sub_f32 v3, v22, v3 :: v_dual_add_f32 v2, v33, v2
    dd 0xd6100016, 0x02052115    ; 01e50: v_bfe_u32 v22, v21, 16, 1
    dd 0xd610001e, 0x0205210c    ; 01e58: v_bfe_u32 v30, v12, 16, 1
    dd 0x0834350d    ; 01e60: v_sub_f32_e32 v26, v13, v26
    dd 0x06080905    ; 01e64: v_add_f32_e32 v4, v5, v4
    dd 0xd6100005, 0x02052117    ; 01e68: v_bfe_u32 v5, v23, 16, 1
    dd 0xd610000d, 0x0205210e    ; 01e70: v_bfe_u32 v13, v14, 16, 1
    dd 0x0836370f    ; 01e78: v_sub_f32_e32 v27, v15, v27
    dd 0x060c0d07    ; 01e7c: v_add_f32_e32 v6, v7, v6
    dd 0xd6100007, 0x02052118    ; 01e80: v_bfe_u32 v7, v24, 16, 1
    dd 0xd610000f, 0x02052110    ; 01e88: v_bfe_u32 v15, v16, 16, 1
    dd 0x08323311    ; 01e90: v_sub_f32_e32 v25, v17, v25
    dd 0x06101109    ; 01e94: v_add_f32_e32 v8, v9, v8
    dd 0xd6550009, 0x03fe390b, 0x00007fff    ; 01e98: v_add3_u32 v9, v11, v28, 0x7fff
    dd 0xd655000b, 0x03fe3b0a, 0x00007fff    ; 01ea4: v_add3_u32 v11, v10, v29, 0x7fff
    dd 0xd6100011, 0x02052103    ; 01eb0: v_bfe_u32 v17, v3, 16, 1
    dd 0xd610001c, 0x02052102    ; 01eb8: v_bfe_u32 v28, v2, 16, 1
    dd 0xd6550015, 0x03fe2d15, 0x00007fff    ; 01ec0: v_add3_u32 v21, v21, v22, 0x7fff
    dd 0xd6550016, 0x03fe3d0c, 0x00007fff    ; 01ecc: v_add3_u32 v22, v12, v30, 0x7fff
    dd 0xd610001d, 0x0205211a    ; 01ed8: v_bfe_u32 v29, v26, 16, 1
    dd 0xd610001e, 0x02052104    ; 01ee0: v_bfe_u32 v30, v4, 16, 1
    dd 0xd6550005, 0x03fe0b17, 0x00007fff    ; 01ee8: v_add3_u32 v5, v23, v5, 0x7fff
    dd 0xd6550017, 0x03fe1b0e, 0x00007fff    ; 01ef4: v_add3_u32 v23, v14, v13, 0x7fff
    dd 0xd610001f, 0x0205211b    ; 01f00: v_bfe_u32 v31, v27, 16, 1
    dd 0xd6100020, 0x02052106    ; 01f08: v_bfe_u32 v32, v6, 16, 1
    dd 0xd6550007, 0x03fe0f18, 0x00007fff    ; 01f10: v_add3_u32 v7, v24, v7, 0x7fff
    dd 0xd6550018, 0x03fe1f10, 0x00007fff    ; 01f1c: v_add3_u32 v24, v16, v15, 0x7fff
    dd 0xd6100021, 0x02052119    ; 01f28: v_bfe_u32 v33, v25, 16, 1
    dd 0xd6100022, 0x02052108    ; 01f30: v_bfe_u32 v34, v8, 16, 1
    dd 0x361412ff, 0xffff0000    ; 01f38: v_and_b32_e32 v10, 0xffff0000, v9
    dd 0x361616ff, 0xffff0000    ; 01f40: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0xd6550003, 0x03fe2303, 0x00007fff    ; 01f48: v_add3_u32 v3, v3, v17, 0x7fff
    dd 0xd6550009, 0x03fe3902, 0x00007fff    ; 01f54: v_add3_u32 v9, v2, v28, 0x7fff
    dd 0x36182aff, 0xffff0000    ; 01f60: v_and_b32_e32 v12, 0xffff0000, v21
    dd 0x361a2cff, 0xffff0000    ; 01f68: v_and_b32_e32 v13, 0xffff0000, v22
    dd 0xd6550015, 0x03fe3b1a, 0x00007fff    ; 01f70: v_add3_u32 v21, v26, v29, 0x7fff
    dd 0xd6550016, 0x03fe3d04, 0x00007fff    ; 01f7c: v_add3_u32 v22, v4, v30, 0x7fff
    dd 0x361c0aff, 0xffff0000    ; 01f88: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x361e2eff, 0xffff0000    ; 01f90: v_and_b32_e32 v15, 0xffff0000, v23
    dd 0xd6550017, 0x03fe3f1b, 0x00007fff    ; 01f98: v_add3_u32 v23, v27, v31, 0x7fff
    dd 0xd655001a, 0x03fe4106, 0x00007fff    ; 01fa4: v_add3_u32 v26, v6, v32, 0x7fff
    dd 0x36200eff, 0xffff0000    ; 01fb0: v_and_b32_e32 v16, 0xffff0000, v7
    dd 0x362230ff, 0xffff0000    ; 01fb8: v_and_b32_e32 v17, 0xffff0000, v24
    dd 0xd6550018, 0x03fe4319, 0x00007fff    ; 01fc0: v_add3_u32 v24, v25, v33, 0x7fff
    dd 0xd6550019, 0x03fe4508, 0x00007fff    ; 01fcc: v_add3_u32 v25, v8, v34, 0x7fff
    dd 0x360406ff, 0xffff0000    ; 01fd8: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x360612ff, 0xffff0000    ; 01fe0: v_and_b32_e32 v3, 0xffff0000, v9
    dd 0x36082aff, 0xffff0000    ; 01fe8: v_and_b32_e32 v4, 0xffff0000, v21
    dd 0x360a2cff, 0xffff0000    ; 01ff0: v_and_b32_e32 v5, 0xffff0000, v22
    dd 0x360c2eff, 0xffff0000    ; 01ff8: v_and_b32_e32 v6, 0xffff0000, v23
    dd 0x360e34ff, 0xffff0000    ; 02000: v_and_b32_e32 v7, 0xffff0000, v26
    dd 0x361030ff, 0xffff0000    ; 02008: v_and_b32_e32 v8, 0xffff0000, v24
    dd 0x361232ff, 0xffff0000    ; 02010: v_and_b32_e32 v9, 0xffff0000, v25
    dd 0xd60b0016, 0x0011ff9f, 0x00000090    ; 02018: v_mad_u32_u24 v22, v159, 0x90, s4
    dd 0xd6560015, 0x0015059f    ; 02024: v_lshl_or_b32 v21, v159, 2, s5
    dd 0xd62a0517, 0x0409010a    ; 0202c: v_max3_num_f32 v23, |v10|, 0, |v2|
    dd 0x7f323880    ; 02034: v_mov_b16_e32 v25.h, 0
    dd 0xbe8400ff, 0xc3e00000    ; 02038: s_mov_b32 s4, 0xc3e00000
    dd 0x4a282916    ; 02040: v_add_nc_u32_e32 v20, v22, v20
    dd 0xbf870193    ; 02044: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0616, 0x040e1717    ; 02048: v_max3_num_f32 v22, v23, |v11|, |v3|
    dd 0xd644001a, 0x03fe3319, 0x07060302    ; 02050: v_perm_b32 v26, v25, v25, 0x7060302
    dd 0xbf870193    ; 0205c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x4a2e28ff, 0x00000800    ; 02060: v_add_nc_u32_e32 v23, 0x800, v20
    dd 0xd62a0616, 0x04121916    ; 02068: v_max3_num_f32 v22, v22, |v12|, |v4|
    dd 0xd644001b, 0x03fe3319, 0x07060302    ; 02070: v_perm_b32 v27, v25, v25, 0x7060302
    dd 0xd6440018, 0x03fe3319, 0x07060302    ; 0207c: v_perm_b32 v24, v25, v25, 0x7060302
    dd 0x7e323999    ; 02088: v_mov_b16_e32 v25.l, v25.h
    dd 0xbf870094    ; 0208c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0616, 0x04161b16    ; 02090: v_max3_num_f32 v22, v22, |v13|, |v5|
    dd 0xd62a0616, 0x041a1d16    ; 02098: v_max3_num_f32 v22, v22, |v14|, |v6|
    dd 0xbf870091    ; 020a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0616, 0x041e1f16    ; 020a4: v_max3_num_f32 v22, v22, |v15|, |v7|
    dd 0xd62a0616, 0x04222116    ; 020ac: v_max3_num_f32 v22, v22, |v16|, |v8|
    dd 0xbf870091    ; 020b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0616, 0x04262316    ; 020b8: v_max3_num_f32 v22, v22, |v17|, |v9|
    dd 0xd673001c, 0x02812116    ; 020c0: v_permlane_xor_b32 v28, v22, 16, 32
    dd 0xbf870091    ; 020c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0016, 0x03fe3916, 0x38d1b717    ; 020cc: v_max3_num_f32 v22, v22, v28, 0x38d1b717
    dd 0x102c2cff, 0x3b124925    ; 020d8: v_mul_f32_e32 v22, 0x3b124925, v22
    dd 0xbf870091    ; 020e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a2c2cff, 0x007fffff    ; 020e4: v_add_nc_u32_e32 v22, 0x7fffff, v22
    dd 0x36382cff, 0xff800000    ; 020ec: v_and_b32_e32 v28, 0xff800000, v22
    dd 0xbf870091    ; 020f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c3838ff, 0x7f000000    ; 020f8: v_sub_nc_u32_e32 v28, 0x7f000000, v28
    dd 0xc8c6390a, 0x0a0a390b    ; 02100: v_dual_mul_f32 v10, v10, v28 :: v_dual_mul_f32 v11, v11, v28
    dd 0xc8c6390c, 0x0c0c390d    ; 02108: v_dual_mul_f32 v12, v12, v28 :: v_dual_mul_f32 v13, v13, v28
    dd 0xc8c6390e, 0x0e0e390f    ; 02110: v_dual_mul_f32 v14, v14, v28 :: v_dual_mul_f32 v15, v15, v28
    dd 0xc8c63910, 0x10103911    ; 02118: v_dual_mul_f32 v16, v16, v28 :: v_dual_mul_f32 v17, v17, v28
    dd 0xc8c63902, 0x02023903    ; 02120: v_dual_mul_f32 v2, v2, v28 :: v_dual_mul_f32 v3, v3, v28
    dd 0xc8c63904, 0x04043905    ; 02128: v_dual_mul_f32 v4, v4, v28 :: v_dual_mul_f32 v5, v5, v28
    dd 0xc8c63906, 0x06063907    ; 02130: v_dual_mul_f32 v6, v6, v28 :: v_dual_mul_f32 v7, v7, v28
    dd 0xc8c63908, 0x08083909    ; 02138: v_dual_mul_f32 v8, v8, v28 :: v_dual_mul_f32 v9, v9, v28
    dd 0xd631000a, 0x03fc090a, 0x43e00000    ; 02140: v_med3_num_f32 v10, v10, s4, 0x43e00000
    dd 0xd631000b, 0x03fc090b, 0x43e00000    ; 0214c: v_med3_num_f32 v11, v11, s4, 0x43e00000
    dd 0xd631000c, 0x03fc090c, 0x43e00000    ; 02158: v_med3_num_f32 v12, v12, s4, 0x43e00000
    dd 0xd631000d, 0x03fc090d, 0x43e00000    ; 02164: v_med3_num_f32 v13, v13, s4, 0x43e00000
    dd 0xd631000e, 0x03fc090e, 0x43e00000    ; 02170: v_med3_num_f32 v14, v14, s4, 0x43e00000
    dd 0xd631000f, 0x03fc090f, 0x43e00000    ; 0217c: v_med3_num_f32 v15, v15, s4, 0x43e00000
    dd 0xd6310010, 0x03fc0910, 0x43e00000    ; 02188: v_med3_num_f32 v16, v16, s4, 0x43e00000
    dd 0xd6310011, 0x03fc0911, 0x43e00000    ; 02194: v_med3_num_f32 v17, v17, s4, 0x43e00000
    dd 0xd6310002, 0x03fc0902, 0x43e00000    ; 021a0: v_med3_num_f32 v2, v2, s4, 0x43e00000
    dd 0xd6310003, 0x03fc0903, 0x43e00000    ; 021ac: v_med3_num_f32 v3, v3, s4, 0x43e00000
    dd 0xd6310004, 0x03fc0904, 0x43e00000    ; 021b8: v_med3_num_f32 v4, v4, s4, 0x43e00000
    dd 0xd6310005, 0x03fc0905, 0x43e00000    ; 021c4: v_med3_num_f32 v5, v5, s4, 0x43e00000
    dd 0xd6310006, 0x03fc0906, 0x43e00000    ; 021d0: v_med3_num_f32 v6, v6, s4, 0x43e00000
    dd 0xd6310007, 0x03fc0907, 0x43e00000    ; 021dc: v_med3_num_f32 v7, v7, s4, 0x43e00000
    dd 0xd6310008, 0x03fc0908, 0x43e00000    ; 021e8: v_med3_num_f32 v8, v8, s4, 0x43e00000
    dd 0xd6310009, 0x03fc0909, 0x43e00000    ; 021f4: v_med3_num_f32 v9, v9, s4, 0x43e00000
    dd 0xd769001a, 0x0202170a    ; 02200: v_cvt_pk_fp8_f32 v26.l, v10, v11
    dd 0xd769401a, 0x02021b0c    ; 02208: v_cvt_pk_fp8_f32 v26.h, v12, v13 op_sel:[0,0,1]
    dd 0xd769001b, 0x02021f0e    ; 02210: v_cvt_pk_fp8_f32 v27.l, v14, v15
    dd 0xd769401b, 0x02022310    ; 02218: v_cvt_pk_fp8_f32 v27.h, v16, v17 op_sel:[0,0,1]
    dd 0xd7690018, 0x02020702    ; 02220: v_cvt_pk_fp8_f32 v24.l, v2, v3
    dd 0xd7694018, 0x02020b04    ; 02228: v_cvt_pk_fp8_f32 v24.h, v4, v5 op_sel:[0,0,1]
    dd 0xd7690019, 0x02020f06    ; 02230: v_cvt_pk_fp8_f32 v25.l, v6, v7
    dd 0xd7694019, 0x02021308    ; 02238: v_cvt_pk_fp8_f32 v25.h, v8, v9 op_sel:[0,0,1]
    dd 0xbf880f9f    ; 02240: s_wait_alu depctr_va_vdst(0)
    dd 0xd9382220, 0x00181a17    ; 02244: ds_store_2addr_b64 v23, v[26:27], v[24:25] offset0:32 offset1:34
    dd 0xbe84206a    ; 0224c: s_and_saveexec_b32 s4, vcc_lo
    dd 0x32042c97    ; 02250: v_lshrrev_b32_e32 v2, 23, v22
    dd 0xbf880f9f    ; 02254: s_wait_alu depctr_va_vdst(0)
    dd 0xd8782440, 0x00000215    ; 02258: ds_store_b8 v21, v2 offset:9280
    dd 0x8c7e047e    ; 02260: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 02264: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6100002, 0x02052166    ; 02268: v_bfe_u32 v2, v102, 16, 1
    dd 0xd6100003, 0x0205215e    ; 02270: v_bfe_u32 v3, v94, 16, 1
    dd 0xd6100004, 0x02052167    ; 02278: v_bfe_u32 v4, v103, 16, 1
    dd 0xd6100005, 0x0205215f    ; 02280: v_bfe_u32 v5, v95, 16, 1
    dd 0xd6100006, 0x02052168    ; 02288: v_bfe_u32 v6, v104, 16, 1
    dd 0xd6100007, 0x02052160    ; 02290: v_bfe_u32 v7, v96, 16, 1
    dd 0xd6100008, 0x02052169    ; 02298: v_bfe_u32 v8, v105, 16, 1
    dd 0xd6100009, 0x02052161    ; 022a0: v_bfe_u32 v9, v97, 16, 1
    dd 0xd610000a, 0x0205216a    ; 022a8: v_bfe_u32 v10, v106, 16, 1
    dd 0xd610000b, 0x02052162    ; 022b0: v_bfe_u32 v11, v98, 16, 1
    dd 0xd610000c, 0x0205216b    ; 022b8: v_bfe_u32 v12, v107, 16, 1
    dd 0xd610000d, 0x02052163    ; 022c0: v_bfe_u32 v13, v99, 16, 1
    dd 0xd610000e, 0x0205216c    ; 022c8: v_bfe_u32 v14, v108, 16, 1
    dd 0xd610000f, 0x02052164    ; 022d0: v_bfe_u32 v15, v100, 16, 1
    dd 0xd6100010, 0x0205216d    ; 022d8: v_bfe_u32 v16, v109, 16, 1
    dd 0xd6100011, 0x02052165    ; 022e0: v_bfe_u32 v17, v101, 16, 1
    dd 0xd6550002, 0x03fe0566, 0x00007fff    ; 022e8: v_add3_u32 v2, v102, v2, 0x7fff
    dd 0xd6550003, 0x03fe075e, 0x00007fff    ; 022f4: v_add3_u32 v3, v94, v3, 0x7fff
    dd 0xd6550004, 0x03fe0967, 0x00007fff    ; 02300: v_add3_u32 v4, v103, v4, 0x7fff
    dd 0xd6550005, 0x03fe0b5f, 0x00007fff    ; 0230c: v_add3_u32 v5, v95, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d68, 0x00007fff    ; 02318: v_add3_u32 v6, v104, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f60, 0x00007fff    ; 02324: v_add3_u32 v7, v96, v7, 0x7fff
    dd 0xd6550008, 0x03fe1169, 0x00007fff    ; 02330: v_add3_u32 v8, v105, v8, 0x7fff
    dd 0xd6550009, 0x03fe1361, 0x00007fff    ; 0233c: v_add3_u32 v9, v97, v9, 0x7fff
    dd 0xd6550016, 0x03fe156a, 0x00007fff    ; 02348: v_add3_u32 v22, v106, v10, 0x7fff
    dd 0xd6550017, 0x03fe1762, 0x00007fff    ; 02354: v_add3_u32 v23, v98, v11, 0x7fff
    dd 0xd6550018, 0x03fe196b, 0x00007fff    ; 02360: v_add3_u32 v24, v107, v12, 0x7fff
    dd 0xd6550019, 0x03fe1b63, 0x00007fff    ; 0236c: v_add3_u32 v25, v99, v13, 0x7fff
    dd 0xd655001a, 0x03fe1d6c, 0x00007fff    ; 02378: v_add3_u32 v26, v108, v14, 0x7fff
    dd 0xd655001b, 0x03fe1f64, 0x00007fff    ; 02384: v_add3_u32 v27, v100, v15, 0x7fff
    dd 0xd655001c, 0x03fe216d, 0x00007fff    ; 02390: v_add3_u32 v28, v109, v16, 0x7fff
    dd 0xd655001d, 0x03fe2365, 0x00007fff    ; 0239c: v_add3_u32 v29, v101, v17, 0x7fff
    dd 0x361404ff, 0xffff0000    ; 023a8: v_and_b32_e32 v10, 0xffff0000, v2
    dd 0x360406ff, 0xffff0000    ; 023b0: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x361608ff, 0xffff0000    ; 023b8: v_and_b32_e32 v11, 0xffff0000, v4
    dd 0x36060aff, 0xffff0000    ; 023c0: v_and_b32_e32 v3, 0xffff0000, v5
    dd 0x36180cff, 0xffff0000    ; 023c8: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0x36080eff, 0xffff0000    ; 023d0: v_and_b32_e32 v4, 0xffff0000, v7
    dd 0x361a10ff, 0xffff0000    ; 023d8: v_and_b32_e32 v13, 0xffff0000, v8
    dd 0x360a12ff, 0xffff0000    ; 023e0: v_and_b32_e32 v5, 0xffff0000, v9
    dd 0x361c2cff, 0xffff0000    ; 023e8: v_and_b32_e32 v14, 0xffff0000, v22
    dd 0x360c2eff, 0xffff0000    ; 023f0: v_and_b32_e32 v6, 0xffff0000, v23
    dd 0x361e30ff, 0xffff0000    ; 023f8: v_and_b32_e32 v15, 0xffff0000, v24
    dd 0x360e32ff, 0xffff0000    ; 02400: v_and_b32_e32 v7, 0xffff0000, v25
    dd 0x362034ff, 0xffff0000    ; 02408: v_and_b32_e32 v16, 0xffff0000, v26
    dd 0x361036ff, 0xffff0000    ; 02410: v_and_b32_e32 v8, 0xffff0000, v27
    dd 0x362238ff, 0xffff0000    ; 02418: v_and_b32_e32 v17, 0xffff0000, v28
    dd 0x36123aff, 0xffff0000    ; 02420: v_and_b32_e32 v9, 0xffff0000, v29
    dd 0x8b037e03    ; 02428: s_and_b32 s3, s3, exec_lo
    dd 0xbfa100da    ; 0242c: s_cbranch_scc0 218
    dd 0x8102a002    ; 02430: s_add_co_i32 s2, s2, 32
    dd 0xbf870499    ; 02434: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x9302ff02, 0x00040005    ; 02438: s_bfe_u32 s2, s2, 0x40005
    dd 0xbf0a8e02    ; 02440: s_cmp_lt_u32 s2, 14
    dd 0xbfa200d4    ; 02444: s_cbranch_scc1 212
    dd 0x7e360280    ; 02448: v_mov_b32_e32 v27, 0
    dd 0x84028402    ; 0244c: s_lshl_b32 s2, s2, 4
    dd 0xbf870099    ; 02450: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd647001a, 0x02060202    ; 02454: v_add_lshl_u32 v26, s2, v1, 1
    dd 0xd6520026, 0x0449051a    ; 0245c: v_lshl_add_u64 v[38:39], v[26:27], 2, v[18:19]
    dd 0xca2c011a, 0x1616349f    ; 02464: v_dual_mov_b32 v22, v26 :: v_dual_ashrrev_i32 v23, 31, v26
    dd 0x4a343490    ; 0246c: v_add_nc_u32_e32 v26, 16, v26
    dd 0xbf882f9f    ; 02470: s_wait_alu depctr_va_vdst(2)
    dd 0xee05007c, 0x00000001, 0x00000026    ; 02474: global_load_b32 v1, v[38:39], off
    dd 0xd6520028, 0x04490516    ; 02480: v_lshl_add_u64 v[40:41], v[22:23], 2, v[18:19]
    dd 0xd652002a, 0x0449051a    ; 02488: v_lshl_add_u64 v[42:43], v[26:27], 2, v[18:19]
    dd 0x3436349f    ; 02490: v_ashrrev_i32_e32 v27, 31, v26
    dd 0xbf882f9f    ; 02494: s_wait_alu depctr_va_vdst(2)
    dd 0xbf850001    ; 02498: s_clause 0x1
    dd 0xee05807c, 0x0000001e, 0x00001428    ; 0249c: global_load_b96 v[30:32], v[40:41], off offset:20
    dd 0xee05c07c, 0x00000016, 0x00000428    ; 024a8: global_load_b128 v[22:25], v[40:41], off offset:4
    dd 0xd6520012, 0x0449051a    ; 024b4: v_lshl_add_u64 v[18:19], v[26:27], 2, v[18:19]
    dd 0xbf882f9f    ; 024bc: s_wait_alu depctr_va_vdst(2)
    dd 0xee05007c, 0x00000021, 0x0000002a    ; 024c0: global_load_b32 v33, v[42:43], off
    dd 0xbf880f9f    ; 024cc: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 024d0: s_clause 0x1
    dd 0xee05807c, 0x00000022, 0x00001412    ; 024d4: global_load_b96 v[34:36], v[18:19], off offset:20
    dd 0xee05c07c, 0x0000001a, 0x00000412    ; 024e0: global_load_b128 v[26:29], v[18:19], off offset:4
    dd 0xbfc00005    ; 024ec: s_wait_loadcnt 0x5
    dd 0xcf0c3101, 0x000a0101, 0x01000b25    ; 024f0: v_dual_mul_f32 v37, v1, v10 :: v_dual_mul_f32 v1, v1, v11
    dd 0xbfc00004    ; 024fc: s_wait_loadcnt 0x4
    dd 0x10581f1e    ; 02500: v_mul_f32_e32 v44, v30, v15
    dd 0xbfc00003    ; 02504: s_wait_loadcnt 0x3
    dd 0xc8c61716, 0x0b0a1516    ; 02508: v_dual_mul_f32 v11, v22, v11 :: v_dual_mul_f32 v10, v22, v10
    dd 0xbfc00002    ; 02510: s_wait_loadcnt 0x2
    dd 0xc8c60521, 0x16200721    ; 02514: v_dual_mul_f32 v22, v33, v2 :: v_dual_mul_f32 v33, v33, v3
    dd 0xc8c61917, 0x2d2e1b18    ; 0251c: v_dual_mul_f32 v45, v23, v12 :: v_dual_mul_f32 v46, v24, v13
    dd 0xc8c61918, 0x0c0c1b17    ; 02524: v_dual_mul_f32 v12, v24, v12 :: v_dual_mul_f32 v13, v23, v13
    dd 0xc8c61d19, 0x170e1d1e    ; 0252c: v_dual_mul_f32 v23, v25, v14 :: v_dual_mul_f32 v14, v30, v14
    dd 0xc8c61f19, 0x0f18211f    ; 02534: v_dual_mul_f32 v15, v25, v15 :: v_dual_mul_f32 v24, v31, v16
    dd 0xc8c62320, 0x19102120    ; 0253c: v_dual_mul_f32 v25, v32, v17 :: v_dual_mul_f32 v16, v32, v16
    dd 0xcf0c511f, 0x00110125, 0x0b000b11    ; 02544: v_dual_mul_f32 v17, v31, v17 :: v_dual_sub_f32 v11, v37, v11
    dd 0xbfc00000    ; 02550: s_wait_loadcnt 0x0
    dd 0xcf103101, 0x000a011a, 0x03000301    ; 02554: v_dual_add_f32 v1, v1, v10 :: v_dual_mul_f32 v3, v26, v3
    dd 0x1004051a    ; 02560: v_mul_f32_e32 v2, v26, v2
    dd 0x08145d2d    ; 02564: v_sub_f32_e32 v10, v45, v46
    dd 0x0618190d    ; 02568: v_add_f32_e32 v12, v13, v12
    dd 0xc8c6091b, 0x0d1a0b1c    ; 0256c: v_dual_mul_f32 v13, v27, v4 :: v_dual_mul_f32 v26, v28, v5
    dd 0xc8c6091c, 0x04040b1b    ; 02574: v_dual_mul_f32 v4, v28, v4 :: v_dual_mul_f32 v5, v27, v5
    dd 0x082e5917    ; 0257c: v_sub_f32_e32 v23, v23, v44
    dd 0x061c1d0f    ; 02580: v_add_f32_e32 v14, v15, v14
    dd 0xcf0c311d, 0x00060122, 0x1b00070f    ; 02584: v_dual_mul_f32 v15, v29, v6 :: v_dual_mul_f32 v27, v34, v7
    dd 0xc8c60d22, 0x06060f1d    ; 02590: v_dual_mul_f32 v6, v34, v6 :: v_dual_mul_f32 v7, v29, v7
    dd 0xcf144118, 0x00190111, 0x10001018    ; 02598: v_dual_sub_f32 v24, v24, v25 :: v_dual_add_f32 v16, v17, v16
    dd 0xcf0c3123, 0x00080124, 0x19000911    ; 025a4: v_dual_mul_f32 v17, v35, v8 :: v_dual_mul_f32 v25, v36, v9
    dd 0xc8c61124, 0x08081323    ; 025b0: v_dual_mul_f32 v8, v36, v8 :: v_dual_mul_f32 v9, v35, v9
    dd 0xd610001c, 0x0205210b    ; 025b8: v_bfe_u32 v28, v11, 16, 1
    dd 0xd610001d, 0x02052101    ; 025c0: v_bfe_u32 v29, v1, 16, 1
    dd 0xc9480716, 0x03020521    ; 025c8: v_dual_sub_f32 v3, v22, v3 :: v_dual_add_f32 v2, v33, v2
    dd 0xd6100016, 0x0205210a    ; 025d0: v_bfe_u32 v22, v10, 16, 1
    dd 0xd610001e, 0x0205210c    ; 025d8: v_bfe_u32 v30, v12, 16, 1
    dd 0x0834350d    ; 025e0: v_sub_f32_e32 v26, v13, v26
    dd 0x06080905    ; 025e4: v_add_f32_e32 v4, v5, v4
    dd 0xd6100005, 0x02052117    ; 025e8: v_bfe_u32 v5, v23, 16, 1
    dd 0xd610000d, 0x0205210e    ; 025f0: v_bfe_u32 v13, v14, 16, 1
    dd 0x0836370f    ; 025f8: v_sub_f32_e32 v27, v15, v27
    dd 0x060c0d07    ; 025fc: v_add_f32_e32 v6, v7, v6
    dd 0xd6100007, 0x02052118    ; 02600: v_bfe_u32 v7, v24, 16, 1
    dd 0xd610000f, 0x02052110    ; 02608: v_bfe_u32 v15, v16, 16, 1
    dd 0x08323311    ; 02610: v_sub_f32_e32 v25, v17, v25
    dd 0x06101109    ; 02614: v_add_f32_e32 v8, v9, v8
    dd 0xd6550009, 0x03fe390b, 0x00007fff    ; 02618: v_add3_u32 v9, v11, v28, 0x7fff
    dd 0xd6550001, 0x03fe3b01, 0x00007fff    ; 02624: v_add3_u32 v1, v1, v29, 0x7fff
    dd 0xd6100011, 0x02052103    ; 02630: v_bfe_u32 v17, v3, 16, 1
    dd 0xd610001c, 0x02052102    ; 02638: v_bfe_u32 v28, v2, 16, 1
    dd 0xd6550016, 0x03fe2d0a, 0x00007fff    ; 02640: v_add3_u32 v22, v10, v22, 0x7fff
    dd 0xd655001d, 0x03fe3d0c, 0x00007fff    ; 0264c: v_add3_u32 v29, v12, v30, 0x7fff
    dd 0xd610001e, 0x0205211a    ; 02658: v_bfe_u32 v30, v26, 16, 1
    dd 0xd610001f, 0x02052104    ; 02660: v_bfe_u32 v31, v4, 16, 1
    dd 0xd6550005, 0x03fe0b17, 0x00007fff    ; 02668: v_add3_u32 v5, v23, v5, 0x7fff
    dd 0xd6550017, 0x03fe1b0e, 0x00007fff    ; 02674: v_add3_u32 v23, v14, v13, 0x7fff
    dd 0xd6100020, 0x0205211b    ; 02680: v_bfe_u32 v32, v27, 16, 1
    dd 0xd6100021, 0x02052106    ; 02688: v_bfe_u32 v33, v6, 16, 1
    dd 0xd6550007, 0x03fe0f18, 0x00007fff    ; 02690: v_add3_u32 v7, v24, v7, 0x7fff
    dd 0xd6550018, 0x03fe1f10, 0x00007fff    ; 0269c: v_add3_u32 v24, v16, v15, 0x7fff
    dd 0xd6100022, 0x02052119    ; 026a8: v_bfe_u32 v34, v25, 16, 1
    dd 0xd6100023, 0x02052108    ; 026b0: v_bfe_u32 v35, v8, 16, 1
    dd 0x361412ff, 0xffff0000    ; 026b8: v_and_b32_e32 v10, 0xffff0000, v9
    dd 0x361602ff, 0xffff0000    ; 026c0: v_and_b32_e32 v11, 0xffff0000, v1
    dd 0xd6550001, 0x03fe2303, 0x00007fff    ; 026c8: v_add3_u32 v1, v3, v17, 0x7fff
    dd 0xd6550003, 0x03fe3902, 0x00007fff    ; 026d4: v_add3_u32 v3, v2, v28, 0x7fff
    dd 0x36182cff, 0xffff0000    ; 026e0: v_and_b32_e32 v12, 0xffff0000, v22
    dd 0x361a3aff, 0xffff0000    ; 026e8: v_and_b32_e32 v13, 0xffff0000, v29
    dd 0xd6550009, 0x03fe3d1a, 0x00007fff    ; 026f0: v_add3_u32 v9, v26, v30, 0x7fff
    dd 0xd6550016, 0x03fe3f04, 0x00007fff    ; 026fc: v_add3_u32 v22, v4, v31, 0x7fff
    dd 0x361c0aff, 0xffff0000    ; 02708: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x361e2eff, 0xffff0000    ; 02710: v_and_b32_e32 v15, 0xffff0000, v23
    dd 0xd6550017, 0x03fe411b, 0x00007fff    ; 02718: v_add3_u32 v23, v27, v32, 0x7fff
    dd 0xd655001a, 0x03fe4306, 0x00007fff    ; 02724: v_add3_u32 v26, v6, v33, 0x7fff
    dd 0x36200eff, 0xffff0000    ; 02730: v_and_b32_e32 v16, 0xffff0000, v7
    dd 0x362230ff, 0xffff0000    ; 02738: v_and_b32_e32 v17, 0xffff0000, v24
    dd 0xd6550018, 0x03fe4519, 0x00007fff    ; 02740: v_add3_u32 v24, v25, v34, 0x7fff
    dd 0xd6550019, 0x03fe4708, 0x00007fff    ; 0274c: v_add3_u32 v25, v8, v35, 0x7fff
    dd 0x360402ff, 0xffff0000    ; 02758: v_and_b32_e32 v2, 0xffff0000, v1
    dd 0x360606ff, 0xffff0000    ; 02760: v_and_b32_e32 v3, 0xffff0000, v3
    dd 0x360812ff, 0xffff0000    ; 02768: v_and_b32_e32 v4, 0xffff0000, v9
    dd 0x360a2cff, 0xffff0000    ; 02770: v_and_b32_e32 v5, 0xffff0000, v22
    dd 0x360c2eff, 0xffff0000    ; 02778: v_and_b32_e32 v6, 0xffff0000, v23
    dd 0x360e34ff, 0xffff0000    ; 02780: v_and_b32_e32 v7, 0xffff0000, v26
    dd 0x361030ff, 0xffff0000    ; 02788: v_and_b32_e32 v8, 0xffff0000, v24
    dd 0x361232ff, 0xffff0000    ; 02790: v_and_b32_e32 v9, 0xffff0000, v25
    dd 0xd62a0501, 0x0409010a    ; 02798: v_max3_num_f32 v1, |v10|, 0, |v2|
    dd 0xbf88ff83    ; 027a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7f263880    ; 027a4: v_mov_b16_e32 v19.h, 0
    dd 0x4a2828ff, 0x00000800    ; 027a8: v_add_nc_u32_e32 v20, 0x800, v20
    dd 0xbe8200ff, 0xc3e00000    ; 027b0: s_mov_b32 s2, 0xc3e00000
    dd 0xd62a0601, 0x040e1701    ; 027b8: v_max3_num_f32 v1, v1, |v11|, |v3|
    dd 0xbf8701a3    ; 027c0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6440016, 0x03fe2713, 0x07060302    ; 027c4: v_perm_b32 v22, v19, v19, 0x7060302
    dd 0xd6440017, 0x03fe2713, 0x07060302    ; 027d0: v_perm_b32 v23, v19, v19, 0x7060302
    dd 0xd62a0601, 0x04121901    ; 027dc: v_max3_num_f32 v1, v1, |v12|, |v4|
    dd 0xd6440012, 0x03fe2713, 0x07060302    ; 027e4: v_perm_b32 v18, v19, v19, 0x7060302
    dd 0x7e263993    ; 027f0: v_mov_b16_e32 v19.l, v19.h
    dd 0xbf870093    ; 027f4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0601, 0x04161b01    ; 027f8: v_max3_num_f32 v1, v1, |v13|, |v5|
    dd 0xd62a0601, 0x041a1d01    ; 02800: v_max3_num_f32 v1, v1, |v14|, |v6|
    dd 0xbf870091    ; 02808: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0601, 0x041e1f01    ; 0280c: v_max3_num_f32 v1, v1, |v15|, |v7|
    dd 0xd62a0601, 0x04222101    ; 02814: v_max3_num_f32 v1, v1, |v16|, |v8|
    dd 0xbf870091    ; 0281c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0601, 0x04262301    ; 02820: v_max3_num_f32 v1, v1, |v17|, |v9|
    dd 0xd6730018, 0x02812101    ; 02828: v_permlane_xor_b32 v24, v1, 16, 32
    dd 0xbf870091    ; 02830: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0001, 0x03fe3101, 0x38d1b717    ; 02834: v_max3_num_f32 v1, v1, v24, 0x38d1b717
    dd 0x100202ff, 0x3b124925    ; 02840: v_mul_f32_e32 v1, 0x3b124925, v1
    dd 0xbf870091    ; 02848: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0202ff, 0x007fffff    ; 0284c: v_add_nc_u32_e32 v1, 0x7fffff, v1
    dd 0x363002ff, 0xff800000    ; 02854: v_and_b32_e32 v24, 0xff800000, v1
    dd 0xbf870091    ; 0285c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c3030ff, 0x7f000000    ; 02860: v_sub_nc_u32_e32 v24, 0x7f000000, v24
    dd 0xc8c6310a, 0x0a0a310b    ; 02868: v_dual_mul_f32 v10, v10, v24 :: v_dual_mul_f32 v11, v11, v24
    dd 0xc8c6310c, 0x0c0c310d    ; 02870: v_dual_mul_f32 v12, v12, v24 :: v_dual_mul_f32 v13, v13, v24
    dd 0xc8c6310e, 0x0e0e310f    ; 02878: v_dual_mul_f32 v14, v14, v24 :: v_dual_mul_f32 v15, v15, v24
    dd 0xc8c63110, 0x10103111    ; 02880: v_dual_mul_f32 v16, v16, v24 :: v_dual_mul_f32 v17, v17, v24
    dd 0xc8c63102, 0x02023103    ; 02888: v_dual_mul_f32 v2, v2, v24 :: v_dual_mul_f32 v3, v3, v24
    dd 0xc8c63104, 0x04043105    ; 02890: v_dual_mul_f32 v4, v4, v24 :: v_dual_mul_f32 v5, v5, v24
    dd 0xc8c63106, 0x06063107    ; 02898: v_dual_mul_f32 v6, v6, v24 :: v_dual_mul_f32 v7, v7, v24
    dd 0xc8c63108, 0x08083109    ; 028a0: v_dual_mul_f32 v8, v8, v24 :: v_dual_mul_f32 v9, v9, v24
    dd 0xd631000a, 0x03fc050a, 0x43e00000    ; 028a8: v_med3_num_f32 v10, v10, s2, 0x43e00000
    dd 0xd631000b, 0x03fc050b, 0x43e00000    ; 028b4: v_med3_num_f32 v11, v11, s2, 0x43e00000
    dd 0xd631000c, 0x03fc050c, 0x43e00000    ; 028c0: v_med3_num_f32 v12, v12, s2, 0x43e00000
    dd 0xd631000d, 0x03fc050d, 0x43e00000    ; 028cc: v_med3_num_f32 v13, v13, s2, 0x43e00000
    dd 0xd631000e, 0x03fc050e, 0x43e00000    ; 028d8: v_med3_num_f32 v14, v14, s2, 0x43e00000
    dd 0xd631000f, 0x03fc050f, 0x43e00000    ; 028e4: v_med3_num_f32 v15, v15, s2, 0x43e00000
    dd 0xd6310010, 0x03fc0510, 0x43e00000    ; 028f0: v_med3_num_f32 v16, v16, s2, 0x43e00000
    dd 0xd6310011, 0x03fc0511, 0x43e00000    ; 028fc: v_med3_num_f32 v17, v17, s2, 0x43e00000
    dd 0xd6310002, 0x03fc0502, 0x43e00000    ; 02908: v_med3_num_f32 v2, v2, s2, 0x43e00000
    dd 0xd6310003, 0x03fc0503, 0x43e00000    ; 02914: v_med3_num_f32 v3, v3, s2, 0x43e00000
    dd 0xd6310004, 0x03fc0504, 0x43e00000    ; 02920: v_med3_num_f32 v4, v4, s2, 0x43e00000
    dd 0xd6310005, 0x03fc0505, 0x43e00000    ; 0292c: v_med3_num_f32 v5, v5, s2, 0x43e00000
    dd 0xd6310006, 0x03fc0506, 0x43e00000    ; 02938: v_med3_num_f32 v6, v6, s2, 0x43e00000
    dd 0xd6310007, 0x03fc0507, 0x43e00000    ; 02944: v_med3_num_f32 v7, v7, s2, 0x43e00000
    dd 0xd6310008, 0x03fc0508, 0x43e00000    ; 02950: v_med3_num_f32 v8, v8, s2, 0x43e00000
    dd 0xd6310009, 0x03fc0509, 0x43e00000    ; 0295c: v_med3_num_f32 v9, v9, s2, 0x43e00000
    dd 0xd7690016, 0x0202170a    ; 02968: v_cvt_pk_fp8_f32 v22.l, v10, v11
    dd 0xd7694016, 0x02021b0c    ; 02970: v_cvt_pk_fp8_f32 v22.h, v12, v13 op_sel:[0,0,1]
    dd 0xd7690017, 0x02021f0e    ; 02978: v_cvt_pk_fp8_f32 v23.l, v14, v15
    dd 0xd7694017, 0x02022310    ; 02980: v_cvt_pk_fp8_f32 v23.h, v16, v17 op_sel:[0,0,1]
    dd 0xd7690012, 0x02020702    ; 02988: v_cvt_pk_fp8_f32 v18.l, v2, v3
    dd 0xd7694012, 0x02020b04    ; 02990: v_cvt_pk_fp8_f32 v18.h, v4, v5 op_sel:[0,0,1]
    dd 0xd7690013, 0x02020f06    ; 02998: v_cvt_pk_fp8_f32 v19.l, v6, v7
    dd 0xd7694013, 0x02021308    ; 029a0: v_cvt_pk_fp8_f32 v19.h, v8, v9 op_sel:[0,0,1]
    dd 0xbf880f9f    ; 029a8: s_wait_alu depctr_va_vdst(0)
    dd 0xd9382624, 0x00121614    ; 029ac: ds_store_2addr_b64 v20, v[22:23], v[18:19] offset0:36 offset1:38
    dd 0x8b7e6a7e    ; 029b4: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0x32020297    ; 029b8: v_lshrrev_b32_e32 v1, 23, v1
    dd 0xbf880f9f    ; 029bc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8782441, 0x00000115    ; 029c0: ds_store_b8 v21, v1 offset:9281
    dd 0x8c7e007e    ; 029c8: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 029cc: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 029d0: s_barrier_signal -1
    dd 0x81001201    ; 029d4: s_add_co_i32 s0, s1, s18
    dd 0xbe810080    ; 029d8: s_mov_b32 s1, 0
    dd 0xbf88ff83    ; 029dc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32020083    ; 029e0: v_lshrrev_b32_e32 v1, 3, v0
    dd 0x8b6a067e    ; 029e4: s_and_b32 vcc_lo, exec_lo, s6
    dd 0x30040084    ; 029e8: v_lshlrev_b32_e32 v2, 4, v0
    dd 0xa9820030    ; 029ec: s_add_nc_u64 s[2:3], s[48:49], s[0:1]
    dd 0x7e0a0280    ; 029f0: v_mov_b32_e32 v5, 0
    dd 0x85008500    ; 029f4: s_lshr_b32 s0, s0, 5
    dd 0xbf8700a2    ; 029f8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x360804ff, 0x00000070    ; 029fc: v_and_b32_e32 v4, 0x70, v2
    dd 0xa9800032    ; 02a04: s_add_nc_u64 s[0:1], s[50:51], s[0:1]
    dd 0x50040802    ; 02a08: v_add_nc_u64_e32 v[2:3], s[2:3], v[4:5]
    dd 0xbf94ffff    ; 02a0c: s_barrier_wait 0xffff
    dd 0xbfa306de    ; 02a10: s_cbranch_vccz 1758
    dd 0xd60b0010, 0x0411ff01, 0x00000090    ; 02a14: v_mad_u32_u24 v16, v1, 0x90, v4
    dd 0x4a020222    ; 02a20: v_add_nc_u32_e32 v1, s34, v1
    dd 0x8b6a237e    ; 02a24: s_and_b32 vcc_lo, exec_lo, s35
    dd 0xbf880f9f    ; 02a28: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x04000010    ; 02a2c: ds_load_b128 v[4:7], v16
    dd 0xd6fa0014, 0x040a021c    ; 02a34: v_mad_nc_u64_u32 v[20:21], s28, v1, v[2:3]
    dd 0xdbfc0900, 0x08000010    ; 02a3c: ds_load_b128 v[8:11], v16 offset:2304
    dd 0xdbfc1200, 0x0c000010    ; 02a44: ds_load_b128 v[12:15], v16 offset:4608
    dd 0xbf88ff83    ; 02a4c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc1b00, 0x10000010    ; 02a50: ds_load_b128 v[16:19], v16 offset:6912
    dd 0xcf410090, 0x000100a0, 0x18000116    ; 02a58: v_dual_add_nc_u32 v22, 16, v1 :: v_dual_add_nc_u32 v24, 32, v1
    dd 0x4a0202b0    ; 02a64: v_add_nc_u32_e32 v1, 48, v1
    dd 0xbf870192    ; 02a68: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6fa0016, 0x040a2c1c    ; 02a6c: v_mad_nc_u64_u32 v[22:23], s28, v22, v[2:3]
    dd 0xd6fa0018, 0x040a301c    ; 02a74: v_mad_nc_u64_u32 v[24:25], s28, v24, v[2:3]
    dd 0xbf870003    ; 02a7c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6fa0002, 0x040a021c    ; 02a80: v_mad_nc_u64_u32 v[2:3], s28, v1, v[2:3]
    dd 0xbfc60003    ; 02a88: s_wait_dscnt 0x3
    dd 0xbf885f9f    ; 02a8c: s_wait_alu depctr_va_vdst(5)
    dd 0xee07407c, 0x02000000, 0x00000014    ; 02a90: global_store_b128 v[20:21], v[4:7], off
    dd 0xbfc60002    ; 02a9c: s_wait_dscnt 0x2
    dd 0xbf882f9f    ; 02aa0: s_wait_alu depctr_va_vdst(2)
    dd 0xee07407c, 0x04000000, 0x00000016    ; 02aa4: global_store_b128 v[22:23], v[8:11], off
    dd 0xbfc60001    ; 02ab0: s_wait_dscnt 0x1
    dd 0xbf881f9f    ; 02ab4: s_wait_alu depctr_va_vdst(1)
    dd 0xee07407c, 0x06000000, 0x00000018    ; 02ab8: global_store_b128 v[24:25], v[12:15], off
    dd 0xbfc60000    ; 02ac4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 02ac8: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x08000000, 0x00000002    ; 02acc: global_store_b128 v[2:3], v[16:19], off
    dd 0xbfa30c2b    ; 02ad8: s_cbranch_vccz 3115
    dd 0x4a020022    ; 02adc: v_add_nc_u32_e32 v1, s34, v0
    dd 0xbfa006f9    ; 02ae0: s_branch 1785
    dd 0xbf068013    ; 02ae4: s_cmp_eq_u32 s19, 0
    dd 0xbfa20705    ; 02ae8: s_cbranch_scc1 1797
    dd 0xb8440110    ; 02aec: s_mulk_i32 s68, 0x110
    dd 0xaa804e3c    ; 02af0: s_mul_u64 s[0:1], s[60:61], s[78:79]
    dd 0xbe930080    ; 02af4: s_mov_b32 s19, 0
    dd 0x8b6a067e    ; 02af8: s_and_b32 vcc_lo, exec_lo, s6
    dd 0x160340ff, 0x00000110    ; 02afc: v_mul_u32_u24_e32 v1, 0x110, v160
    dd 0x81474447    ; 02b04: s_add_co_i32 s71, s71, s68
    dd 0x7e000000    ; 02b08: v_nop
    dd 0x7e000000    ; 02b0c: v_nop
    dd 0x32080084    ; 02b10: v_lshrrev_b32_e32 v4, 4, v0
    dd 0x84808100    ; 02b14: s_lshl_b64 s[0:1], s[0:1], 1
    dd 0x7e060280    ; 02b18: v_mov_b32_e32 v3, 0
    dd 0x84828112    ; 02b1c: s_lshl_b64 s[2:3], s[18:19], 1
    dd 0x30054084    ; 02b20: v_lshlrev_b32_e32 v2, 4, v160
    dd 0xa980000c    ; 02b24: s_add_nc_u64 s[0:1], s[12:13], s[0:1]
    dd 0xd6550005, 0x06860247    ; 02b28: v_add3_u32 v5, s71, v1, v161
    dd 0xa9800200    ; 02b30: s_add_nc_u64 s[0:1], s[0:1], s[2:3]
    dd 0xbf880f9f    ; 02b34: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 02b38: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0006, 0x02032f96    ; 02b3c: v_cvt_pk_bf16_f32 v6, v150, v151
    dd 0xbf880f9f    ; 02b44: s_wait_alu depctr_va_vdst(0)
    dd 0x50000400    ; 02b48: v_add_nc_u64_e32 v[0:1], s[0:1], v[2:3]
    dd 0xbf88ff83    ; 02b4c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0007, 0x02033398    ; 02b50: v_cvt_pk_bf16_f32 v7, v152, v153
    dd 0xbf880f9f    ; 02b58: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 02b5c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0008, 0x0203379a    ; 02b60: v_cvt_pk_bf16_f32 v8, v154, v155
    dd 0xbf880f9f    ; 02b68: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 02b6c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0009, 0x02033b9c    ; 02b70: v_cvt_pk_bf16_f32 v9, v156, v157
    dd 0xbf880f9f    ; 02b78: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00000605    ; 02b7c: ds_store_b128 v5, v[6:9]
    dd 0xbf88ff83    ; 02b84: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf88ff83    ; 02b88: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0006, 0x02031f8e    ; 02b8c: v_cvt_pk_bf16_f32 v6, v142, v143
    dd 0xbf880f9f    ; 02b94: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 02b98: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0007, 0x02032390    ; 02b9c: v_cvt_pk_bf16_f32 v7, v144, v145
    dd 0xbf880f9f    ; 02ba4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 02ba8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0008, 0x02032792    ; 02bac: v_cvt_pk_bf16_f32 v8, v146, v147
    dd 0xbf880f9f    ; 02bb4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 02bb8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0009, 0x02032b94    ; 02bbc: v_cvt_pk_bf16_f32 v9, v148, v149
    dd 0xbf880f9f    ; 02bc4: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0020, 0x00000605    ; 02bc8: ds_store_b128 v5, v[6:9] offset:32
    dd 0xbf88ff83    ; 02bd0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf88ff83    ; 02bd4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0006, 0x02030f86    ; 02bd8: v_cvt_pk_bf16_f32 v6, v134, v135
    dd 0xbf880f9f    ; 02be0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 02be4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0007, 0x02031388    ; 02be8: v_cvt_pk_bf16_f32 v7, v136, v137
    dd 0xbf880f9f    ; 02bf0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 02bf4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0008, 0x0203178a    ; 02bf8: v_cvt_pk_bf16_f32 v8, v138, v139
    dd 0xbf880f9f    ; 02c00: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 02c04: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0009, 0x02031b8c    ; 02c08: v_cvt_pk_bf16_f32 v9, v140, v141
    dd 0xbf880f9f    ; 02c10: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0040, 0x00000605    ; 02c14: ds_store_b128 v5, v[6:9] offset:64
    dd 0xbf88ff83    ; 02c1c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf88ff83    ; 02c20: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0006, 0x0202ff7e    ; 02c24: v_cvt_pk_bf16_f32 v6, v126, v127
    dd 0xbf880f9f    ; 02c2c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 02c30: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0007, 0x02030380    ; 02c34: v_cvt_pk_bf16_f32 v7, v128, v129
    dd 0xbf880f9f    ; 02c3c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 02c40: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0008, 0x02030782    ; 02c44: v_cvt_pk_bf16_f32 v8, v130, v131
    dd 0xbf880f9f    ; 02c4c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 02c50: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0009, 0x02030b84    ; 02c54: v_cvt_pk_bf16_f32 v9, v132, v133
    dd 0xbf880f9f    ; 02c5c: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0060, 0x00000605    ; 02c60: ds_store_b128 v5, v[6:9] offset:96
    dd 0xbf88ff83    ; 02c68: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf88ff83    ; 02c6c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0006, 0x0202ef76    ; 02c70: v_cvt_pk_bf16_f32 v6, v118, v119
    dd 0xbf880f9f    ; 02c78: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 02c7c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0007, 0x0202f378    ; 02c80: v_cvt_pk_bf16_f32 v7, v120, v121
    dd 0xbf880f9f    ; 02c88: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 02c8c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0008, 0x0202f77a    ; 02c90: v_cvt_pk_bf16_f32 v8, v122, v123
    dd 0xbf880f9f    ; 02c98: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 02c9c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0009, 0x0202fb7c    ; 02ca0: v_cvt_pk_bf16_f32 v9, v124, v125
    dd 0xbf880f9f    ; 02ca8: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c1100, 0x00000605    ; 02cac: ds_store_b128 v5, v[6:9] offset:4352
    dd 0xbf88ff83    ; 02cb4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf88ff83    ; 02cb8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0006, 0x0202df6e    ; 02cbc: v_cvt_pk_bf16_f32 v6, v110, v111
    dd 0xbf880f9f    ; 02cc4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 02cc8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0007, 0x0202e370    ; 02ccc: v_cvt_pk_bf16_f32 v7, v112, v113
    dd 0xbf880f9f    ; 02cd4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 02cd8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0008, 0x0202e772    ; 02cdc: v_cvt_pk_bf16_f32 v8, v114, v115
    dd 0xbf880f9f    ; 02ce4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 02ce8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0009, 0x0202eb74    ; 02cec: v_cvt_pk_bf16_f32 v9, v116, v117
    dd 0xbf880f9f    ; 02cf4: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c1120, 0x00000605    ; 02cf8: ds_store_b128 v5, v[6:9] offset:4384
    dd 0xbf88ff83    ; 02d00: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf88ff83    ; 02d04: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0006, 0x0202cf66    ; 02d08: v_cvt_pk_bf16_f32 v6, v102, v103
    dd 0xbf880f9f    ; 02d10: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 02d14: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0007, 0x0202d368    ; 02d18: v_cvt_pk_bf16_f32 v7, v104, v105
    dd 0xbf880f9f    ; 02d20: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 02d24: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0008, 0x0202d76a    ; 02d28: v_cvt_pk_bf16_f32 v8, v106, v107
    dd 0xbf880f9f    ; 02d30: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 02d34: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0009, 0x0202db6c    ; 02d38: v_cvt_pk_bf16_f32 v9, v108, v109
    dd 0xbf880f9f    ; 02d40: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c1140, 0x00000605    ; 02d44: ds_store_b128 v5, v[6:9] offset:4416
    dd 0xbf88ff83    ; 02d4c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf88ff83    ; 02d50: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0006, 0x0202bf5e    ; 02d54: v_cvt_pk_bf16_f32 v6, v94, v95
    dd 0xbf880f9f    ; 02d5c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 02d60: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0007, 0x0202c360    ; 02d64: v_cvt_pk_bf16_f32 v7, v96, v97
    dd 0xbf880f9f    ; 02d6c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 02d70: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0008, 0x0202c762    ; 02d74: v_cvt_pk_bf16_f32 v8, v98, v99
    dd 0xbf880f9f    ; 02d7c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 02d80: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0009, 0x0202cb64    ; 02d84: v_cvt_pk_bf16_f32 v9, v100, v101
    dd 0xbf880f9f    ; 02d8c: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c1160, 0x00000605    ; 02d90: ds_store_b128 v5, v[6:9] offset:4448
    dd 0xbfc60000    ; 02d98: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02d9c: s_barrier_signal -1
    dd 0xbf94ffff    ; 02da0: s_barrier_wait 0xffff
    dd 0xbfa30765    ; 02da4: s_cbranch_vccz 1893
    dd 0xd60b001e, 0x0409ff04, 0x00000110    ; 02da8: v_mad_u32_u24 v30, v4, 0x110, v2
    dd 0xbf88ff83    ; 02db4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf412022, 0x00040022, 0x0654042e    ; 02db8: v_dual_add_nc_u32 v46, s34, v4 :: v_dual_bitop2_b32 v6, s34, v4 bitop3:0x54
    dd 0xbf880f9f    ; 02dc4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x0200001e    ; 02dc8: ds_load_b128 v[2:5], v30
    dd 0xd6fa0022, 0x02020c11    ; 02dd0: v_mad_nc_u64_u32 v[34:35], s17, v6, 0
    dd 0xbf880f9f    ; 02dd8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0880, 0x0600001e    ; 02ddc: ds_load_b128 v[6:9], v30 offset:2176
    dd 0xdbfc1100, 0x0a00001e    ; 02de4: ds_load_b128 v[10:13], v30 offset:4352
    dd 0xdbfc1980, 0x0e00001e    ; 02dec: ds_load_b128 v[14:17], v30 offset:6528
    dd 0xdbfc2200, 0x1200001e    ; 02df4: ds_load_b128 v[18:21], v30 offset:8704
    dd 0xdbfc2a80, 0x1600001e    ; 02dfc: ds_load_b128 v[22:25], v30 offset:10880
    dd 0xdbfc3300, 0x1a00001e    ; 02e04: ds_load_b128 v[26:29], v30 offset:13056
    dd 0xbf88ff83    ; 02e0c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc3b80, 0x1e00001e    ; 02e10: ds_load_b128 v[30:33], v30 offset:15232
    dd 0xd6520022, 0x04010322    ; 02e18: v_lshl_add_u64 v[34:35], v[34:35], 1, v[0:1]
    dd 0xcf410088, 0x002e0090, 0x26002e24    ; 02e20: v_dual_add_nc_u32 v36, 8, v46 :: v_dual_add_nc_u32 v38, 16, v46
    dd 0xcf410098, 0x002e00a0, 0x2a002e28    ; 02e2c: v_dual_add_nc_u32 v40, 24, v46 :: v_dual_add_nc_u32 v42, 32, v46
    dd 0x4a585ca8    ; 02e38: v_add_nc_u32_e32 v44, 40, v46
    dd 0xbf870213    ; 02e3c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6fa0024, 0x02024811    ; 02e40: v_mad_nc_u64_u32 v[36:37], s17, v36, 0
    dd 0xd6fa0026, 0x02024c11    ; 02e48: v_mad_nc_u64_u32 v[38:39], s17, v38, 0
    dd 0xbf870004    ; 02e50: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6fa0028, 0x02025011    ; 02e54: v_mad_nc_u64_u32 v[40:41], s17, v40, 0
    dd 0xd6fa002a, 0x02025411    ; 02e5c: v_mad_nc_u64_u32 v[42:43], s17, v42, 0
    dd 0xd6fa002c, 0x02025811    ; 02e64: v_mad_nc_u64_u32 v[44:45], s17, v44, 0
    dd 0xbfc60007    ; 02e6c: s_wait_dscnt 0x7
    dd 0xbf888f9f    ; 02e70: s_wait_alu depctr_va_vdst(8)
    dd 0xee07407c, 0x01000000, 0x00000022    ; 02e74: global_store_b128 v[34:35], v[2:5], off
    dd 0xcf4100b0, 0x002e00b8, 0x30002e2f    ; 02e80: v_dual_add_nc_u32 v47, 48, v46 :: v_dual_add_nc_u32 v48, 56, v46
    dd 0xd6520024, 0x04010324    ; 02e8c: v_lshl_add_u64 v[36:37], v[36:37], 1, v[0:1]
    dd 0xd6520026, 0x04010326    ; 02e94: v_lshl_add_u64 v[38:39], v[38:39], 1, v[0:1]
    dd 0xd6520028, 0x04010328    ; 02e9c: v_lshl_add_u64 v[40:41], v[40:41], 1, v[0:1]
    dd 0xbf870004    ; 02ea4: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6fa002e, 0x02025e11    ; 02ea8: v_mad_nc_u64_u32 v[46:47], s17, v47, 0
    dd 0xd6fa0030, 0x02026011    ; 02eb0: v_mad_nc_u64_u32 v[48:49], s17, v48, 0
    dd 0xd652002a, 0x0401032a    ; 02eb8: v_lshl_add_u64 v[42:43], v[42:43], 1, v[0:1]
    dd 0xd652002c, 0x0401032c    ; 02ec0: v_lshl_add_u64 v[44:45], v[44:45], 1, v[0:1]
    dd 0xbfc60006    ; 02ec8: s_wait_dscnt 0x6
    dd 0xbf886f9f    ; 02ecc: s_wait_alu depctr_va_vdst(6)
    dd 0xee07407c, 0x03000000, 0x00000024    ; 02ed0: global_store_b128 v[36:37], v[6:9], off
    dd 0xbfc60005    ; 02edc: s_wait_dscnt 0x5
    dd 0xbf885f9f    ; 02ee0: s_wait_alu depctr_va_vdst(5)
    dd 0xee07407c, 0x05000000, 0x00000026    ; 02ee4: global_store_b128 v[38:39], v[10:13], off
    dd 0xbfc60004    ; 02ef0: s_wait_dscnt 0x4
    dd 0xbf884f9f    ; 02ef4: s_wait_alu depctr_va_vdst(4)
    dd 0xee07407c, 0x07000000, 0x00000028    ; 02ef8: global_store_b128 v[40:41], v[14:17], off
    dd 0xbfc60003    ; 02f04: s_wait_dscnt 0x3
    dd 0xbf881f9f    ; 02f08: s_wait_alu depctr_va_vdst(1)
    dd 0xee07407c, 0x09000000, 0x0000002a    ; 02f0c: global_store_b128 v[42:43], v[18:21], off
    dd 0xd652002e, 0x0401032e    ; 02f18: v_lshl_add_u64 v[46:47], v[46:47], 1, v[0:1]
    dd 0xd6520000, 0x04010330    ; 02f20: v_lshl_add_u64 v[0:1], v[48:49], 1, v[0:1]
    dd 0xbfc60002    ; 02f28: s_wait_dscnt 0x2
    dd 0xbf882f9f    ; 02f2c: s_wait_alu depctr_va_vdst(2)
    dd 0xee07407c, 0x0b000000, 0x0000002c    ; 02f30: global_store_b128 v[44:45], v[22:25], off
    dd 0xbfc60001    ; 02f3c: s_wait_dscnt 0x1
    dd 0xbf881f9f    ; 02f40: s_wait_alu depctr_va_vdst(1)
    dd 0xee07407c, 0x0d000000, 0x0000002e    ; 02f44: global_store_b128 v[46:47], v[26:29], off
    dd 0xbfc60000    ; 02f50: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 02f54: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x0f000000, 0x00000000    ; 02f58: global_store_b128 v[0:1], v[30:33], off
    dd 0xbfb60003    ; 02f64: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 02f68: s_endpgm
    dd 0xbf078140    ; 02f6c: s_cmp_lg_u32 s64, 1
    dd 0xbfa20b05    ; 02f70: s_cbranch_scc1 2821
    dd 0xbe820180    ; 02f74: s_mov_b64 s[2:3], 0
    dd 0xbf10802c    ; 02f78: s_cmp_eq_u64 s[44:45], 0
    dd 0xbfa20004    ; 02f7c: s_cbranch_scc1 4
    dd 0xaa824e3c    ; 02f80: s_mul_u64 s[2:3], s[60:61], s[78:79]
    dd 0xbf870499    ; 02f84: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x84828202    ; 02f88: s_lshl_b64 s[2:3], s[2:3], 2
    dd 0xa982022c    ; 02f8c: s_add_nc_u64 s[2:3], s[44:45], s[2:3]
    dd 0xbf870009    ; 02f90: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf108002    ; 02f94: s_cmp_eq_u64 s[2:3], 0
    dd 0xbe810080    ; 02f98: s_mov_b32 s1, 0
    dd 0x7e000000    ; 02f9c: v_nop
    dd 0x7e000000    ; 02fa0: v_nop
    dd 0x7e000000    ; 02fa4: v_nop
    dd 0x4a094247    ; 02fa8: v_add_nc_u32_e32 v4, s71, v161
    dd 0x980780c1    ; 02fac: s_cselect_b32 s7, -1, 0
    dd 0x30020283    ; 02fb0: v_lshlrev_b32_e32 v1, 3, v1
    dd 0x84808200    ; 02fb4: s_lshl_b64 s[0:1], s[0:1], 2
    dd 0x38053e22    ; 02fb8: v_or_b32_e32 v2, s34, v159
    dd 0xa9840002    ; 02fbc: s_add_nc_u64 s[4:5], s[2:3], s[0:1]
    dd 0xbf8704a1    ; 02fc0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c98040e    ; 02fc4: v_cmp_gt_u32_e32 vcc_lo, s14, v2
    dd 0x8c006a06    ; 02fc8: s_or_b32 s0, s6, vcc_lo
    dd 0xbe882000    ; 02fcc: s_and_saveexec_b32 s8, s0
    dd 0xbfa5021c    ; 02fd0: s_cbranch_execz 540
    dd 0xd6fa0002, 0x02020411    ; 02fd4: v_mad_nc_u64_u32 v[2:3], s17, v2, 0
    dd 0x8b6a077e    ; 02fdc: s_and_b32 vcc_lo, exec_lo, s7
    dd 0xbf870001    ; 02fe0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x00110502    ; 02fe4: v_lshl_add_u64 v[2:3], v[2:3], 2, s[4:5]
    dd 0xbfa40016    ; 02fec: s_cbranch_vccnz 22
    dd 0xca220080, 0x07060282    ; 02ff0: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 02ff8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x501c0d02    ; 02ffc: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf880f9f    ; 03000: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 03004: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000000e    ; 03008: global_load_b128 v[6:9], v[14:15], off
    dd 0xee05c07c, 0x0000000a, 0x0000100e    ; 03014: global_load_b128 v[10:13], v[14:15], off offset:16
    dd 0xbfc00001    ; 03020: s_wait_loadcnt 0x1
    dd 0xcc294098, 0x1a021198    ; 03024: v_pk_add_f32 v[152:153], v[152:153], v[8:9]
    dd 0xbfc00000    ; 0302c: s_wait_loadcnt 0x0
    dd 0xcc29409a, 0x1a02159a    ; 03030: v_pk_add_f32 v[154:155], v[154:155], v[10:11]
    dd 0xcc29409c, 0x1a02199c    ; 03038: v_pk_add_f32 v[156:157], v[156:157], v[12:13]
    dd 0xcc294096, 0x1a020d96    ; 03040: v_pk_add_f32 v[150:151], v[150:151], v[6:7]
    dd 0xd60b0005, 0x0411ff9f, 0x00000110    ; 03048: v_mad_u32_u24 v5, v159, 0x110, v4
    dd 0xbf870192    ; 03054: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6100006, 0x02052196    ; 03058: v_bfe_u32 v6, v150, 16, 1
    dd 0xd6100007, 0x02052197    ; 03060: v_bfe_u32 v7, v151, 16, 1
    dd 0xd6100008, 0x02052198    ; 03068: v_bfe_u32 v8, v152, 16, 1
    dd 0xd6100009, 0x02052199    ; 03070: v_bfe_u32 v9, v153, 16, 1
    dd 0xd610000a, 0x0205219a    ; 03078: v_bfe_u32 v10, v154, 16, 1
    dd 0xd610000b, 0x0205219b    ; 03080: v_bfe_u32 v11, v155, 16, 1
    dd 0xd610000c, 0x0205219c    ; 03088: v_bfe_u32 v12, v156, 16, 1
    dd 0xd610000d, 0x0205219d    ; 03090: v_bfe_u32 v13, v157, 16, 1
    dd 0xd6550006, 0x03fe0d96, 0x00007fff    ; 03098: v_add3_u32 v6, v150, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f97, 0x00007fff    ; 030a4: v_add3_u32 v7, v151, v7, 0x7fff
    dd 0xd6550008, 0x03fe1198, 0x00007fff    ; 030b0: v_add3_u32 v8, v152, v8, 0x7fff
    dd 0xd6550009, 0x03fe1399, 0x00007fff    ; 030bc: v_add3_u32 v9, v153, v9, 0x7fff
    dd 0xd655000a, 0x03fe159a, 0x00007fff    ; 030c8: v_add3_u32 v10, v154, v10, 0x7fff
    dd 0xd655000b, 0x03fe179b, 0x00007fff    ; 030d4: v_add3_u32 v11, v155, v11, 0x7fff
    dd 0xd655000c, 0x03fe199c, 0x00007fff    ; 030e0: v_add3_u32 v12, v156, v12, 0x7fff
    dd 0xd655000d, 0x03fe1b9d, 0x00007fff    ; 030ec: v_add3_u32 v13, v157, v13, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 030f8: s_mov_b32 s0, 0xffff0000
    dd 0xbf88ff83    ; 03100: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf552090, 0x00060000, 0x0e400706    ; 03104: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v14, s0, v7 bitop3:0x40
    dd 0x7c820eff, 0x8000ffff    ; 03110: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xbe8000ff, 0xffff0000    ; 03118: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704b9    ; 03120: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00080000, 0x08400907    ; 03124: v_dual_lshrrev_b32 v7, 16, v8 :: v_dual_bitop2_b32 v8, s0, v9 bitop3:0x40
    dd 0xd4410000, 0x020212ff, 0x8000ffff    ; 03130: v_cmp_lt_i32_e64 s0, 0x8000ffff, v9
    dd 0xbe8100ff, 0xffff0000    ; 0313c: s_mov_b32 s1, 0xffff0000
    dd 0xcf552090, 0x000a0001, 0x0a400b09    ; 03144: v_dual_lshrrev_b32 v9, 16, v10 :: v_dual_bitop2_b32 v10, s1, v11 bitop3:0x40
    dd 0xd4410001, 0x020216ff, 0x8000ffff    ; 03150: v_cmp_lt_i32_e64 s1, 0x8000ffff, v11
    dd 0xbe8200ff, 0xffff0000    ; 0315c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 03164: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x000c0002, 0x0c400d0b    ; 03168: v_dual_lshrrev_b32 v11, 16, v12 :: v_dual_bitop2_b32 v12, s2, v13 bitop3:0x40
    dd 0xd4410002, 0x02021aff, 0x8000ffff    ; 03174: v_cmp_lt_i32_e64 s2, 0x8000ffff, v13
    dd 0xd44d0003, 0x02020cff, 0x00008000    ; 03180: v_cmp_ne_u32_e64 s3, 0x8000, v6
    dd 0x021a1c80    ; 0318c: v_cndmask_b32_e32 v13, 0, v14, vcc_lo
    dd 0x7c9a0eff, 0x00008000    ; 03190: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v7
    dd 0xd5010008, 0x00021080    ; 03198: v_cndmask_b32_e64 v8, 0, v8, s0
    dd 0xd44d0000, 0x020212ff, 0x00008000    ; 031a0: v_cmp_ne_u32_e64 s0, 0x8000, v9
    dd 0xd501000a, 0x00061480    ; 031ac: v_cndmask_b32_e64 v10, 0, v10, s1
    dd 0xd44d0001, 0x020216ff, 0x00008000    ; 031b4: v_cmp_ne_u32_e64 s1, 0x8000, v11
    dd 0xcf249080, 0x020c0080, 0x0603060c    ; 031c0: v_dual_cndmask_b32 v12, 0, v12, s2 :: v_dual_cndmask_b32 v6, 0, v6, s3
    dd 0xbf870194    ; 031cc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249080, 0x6a070080, 0x09000907    ; 031d0: v_dual_cndmask_b32 v7, 0, v7, vcc_lo :: v_dual_cndmask_b32 v9, 0, v9, s0
    dd 0xd501000b, 0x00061680    ; 031dc: v_cndmask_b32_e64 v11, 0, v11, s1
    dd 0x8b6a077e    ; 031e4: s_and_b32 vcc_lo, exec_lo, s7
    dd 0xbf870193    ; 031e8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x380c1b06    ; 031ec: v_or_b32_e32 v6, v6, v13
    dd 0x380e1107    ; 031f0: v_or_b32_e32 v7, v7, v8
    dd 0x38101509    ; 031f4: v_or_b32_e32 v8, v9, v10
    dd 0x3812190b    ; 031f8: v_or_b32_e32 v9, v11, v12
    dd 0xbf880f9f    ; 031fc: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00000605    ; 03200: ds_store_b128 v5, v[6:9]
    dd 0xbfa40017    ; 03208: s_cbranch_vccnz 23
    dd 0xbf88ff83    ; 0320c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x07060282    ; 03210: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 03218: s_delay_alu instid0(VALU_DEP_1)
    dd 0x501c0d02    ; 0321c: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf880f9f    ; 03220: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 03224: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000400e    ; 03228: global_load_b128 v[6:9], v[14:15], off offset:64
    dd 0xee05c07c, 0x0000000a, 0x0000500e    ; 03234: global_load_b128 v[10:13], v[14:15], off offset:80
    dd 0xbfc00001    ; 03240: s_wait_loadcnt 0x1
    dd 0xcc294090, 0x1a021190    ; 03244: v_pk_add_f32 v[144:145], v[144:145], v[8:9]
    dd 0xbfc00000    ; 0324c: s_wait_loadcnt 0x0
    dd 0xcc294092, 0x1a021592    ; 03250: v_pk_add_f32 v[146:147], v[146:147], v[10:11]
    dd 0xcc294094, 0x1a021994    ; 03258: v_pk_add_f32 v[148:149], v[148:149], v[12:13]
    dd 0xcc29408e, 0x1a020d8e    ; 03260: v_pk_add_f32 v[142:143], v[142:143], v[6:7]
    dd 0xbf88ff83    ; 03268: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870111    ; 0326c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100006, 0x0205218e    ; 03270: v_bfe_u32 v6, v142, 16, 1
    dd 0xd6100007, 0x0205218f    ; 03278: v_bfe_u32 v7, v143, 16, 1
    dd 0xd6100008, 0x02052190    ; 03280: v_bfe_u32 v8, v144, 16, 1
    dd 0xd6100009, 0x02052191    ; 03288: v_bfe_u32 v9, v145, 16, 1
    dd 0xd610000a, 0x02052192    ; 03290: v_bfe_u32 v10, v146, 16, 1
    dd 0xd610000b, 0x02052193    ; 03298: v_bfe_u32 v11, v147, 16, 1
    dd 0xd610000c, 0x02052194    ; 032a0: v_bfe_u32 v12, v148, 16, 1
    dd 0xd610000d, 0x02052195    ; 032a8: v_bfe_u32 v13, v149, 16, 1
    dd 0xd6550006, 0x03fe0d8e, 0x00007fff    ; 032b0: v_add3_u32 v6, v142, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f8f, 0x00007fff    ; 032bc: v_add3_u32 v7, v143, v7, 0x7fff
    dd 0xd6550008, 0x03fe1190, 0x00007fff    ; 032c8: v_add3_u32 v8, v144, v8, 0x7fff
    dd 0xd6550009, 0x03fe1391, 0x00007fff    ; 032d4: v_add3_u32 v9, v145, v9, 0x7fff
    dd 0xd655000a, 0x03fe1592, 0x00007fff    ; 032e0: v_add3_u32 v10, v146, v10, 0x7fff
    dd 0xd655000b, 0x03fe1793, 0x00007fff    ; 032ec: v_add3_u32 v11, v147, v11, 0x7fff
    dd 0xd655000c, 0x03fe1994, 0x00007fff    ; 032f8: v_add3_u32 v12, v148, v12, 0x7fff
    dd 0xd655000d, 0x03fe1b95, 0x00007fff    ; 03304: v_add3_u32 v13, v149, v13, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 03310: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704b9    ; 03318: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00060000, 0x0e400706    ; 0331c: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v14, s0, v7 bitop3:0x40
    dd 0x7c820eff, 0x8000ffff    ; 03328: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xbe8000ff, 0xffff0000    ; 03330: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00080000, 0x08400907    ; 03338: v_dual_lshrrev_b32 v7, 16, v8 :: v_dual_bitop2_b32 v8, s0, v9 bitop3:0x40
    dd 0xd4410000, 0x020212ff, 0x8000ffff    ; 03344: v_cmp_lt_i32_e64 s0, 0x8000ffff, v9
    dd 0xbe8100ff, 0xffff0000    ; 03350: s_mov_b32 s1, 0xffff0000
    dd 0xbf8704b9    ; 03358: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x000a0001, 0x0a400b09    ; 0335c: v_dual_lshrrev_b32 v9, 16, v10 :: v_dual_bitop2_b32 v10, s1, v11 bitop3:0x40
    dd 0xd4410001, 0x020216ff, 0x8000ffff    ; 03368: v_cmp_lt_i32_e64 s1, 0x8000ffff, v11
    dd 0xbe8200ff, 0xffff0000    ; 03374: s_mov_b32 s2, 0xffff0000
    dd 0xcf552090, 0x000c0002, 0x0c400d0b    ; 0337c: v_dual_lshrrev_b32 v11, 16, v12 :: v_dual_bitop2_b32 v12, s2, v13 bitop3:0x40
    dd 0xd4410002, 0x02021aff, 0x8000ffff    ; 03388: v_cmp_lt_i32_e64 s2, 0x8000ffff, v13
    dd 0xd44d0003, 0x02020cff, 0x00008000    ; 03394: v_cmp_ne_u32_e64 s3, 0x8000, v6
    dd 0x021a1c80    ; 033a0: v_cndmask_b32_e32 v13, 0, v14, vcc_lo
    dd 0x7c9a0eff, 0x00008000    ; 033a4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v7
    dd 0xd5010008, 0x00021080    ; 033ac: v_cndmask_b32_e64 v8, 0, v8, s0
    dd 0xd44d0000, 0x020212ff, 0x00008000    ; 033b4: v_cmp_ne_u32_e64 s0, 0x8000, v9
    dd 0xd501000a, 0x00061480    ; 033c0: v_cndmask_b32_e64 v10, 0, v10, s1
    dd 0xd44d0001, 0x020216ff, 0x00008000    ; 033c8: v_cmp_ne_u32_e64 s1, 0x8000, v11
    dd 0xcf249080, 0x020c0080, 0x0603060c    ; 033d4: v_dual_cndmask_b32 v12, 0, v12, s2 :: v_dual_cndmask_b32 v6, 0, v6, s3
    dd 0xbf870194    ; 033e0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249080, 0x6a070080, 0x09000907    ; 033e4: v_dual_cndmask_b32 v7, 0, v7, vcc_lo :: v_dual_cndmask_b32 v9, 0, v9, s0
    dd 0xd501000b, 0x00061680    ; 033f0: v_cndmask_b32_e64 v11, 0, v11, s1
    dd 0x8b6a077e    ; 033f8: s_and_b32 vcc_lo, exec_lo, s7
    dd 0xbf870193    ; 033fc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x380c1b06    ; 03400: v_or_b32_e32 v6, v6, v13
    dd 0x380e1107    ; 03404: v_or_b32_e32 v7, v7, v8
    dd 0x38101509    ; 03408: v_or_b32_e32 v8, v9, v10
    dd 0x3812190b    ; 0340c: v_or_b32_e32 v9, v11, v12
    dd 0xbf880f9f    ; 03410: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0020, 0x00000605    ; 03414: ds_store_b128 v5, v[6:9] offset:32
    dd 0xbfa40017    ; 0341c: s_cbranch_vccnz 23
    dd 0xbf88ff83    ; 03420: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x07060282    ; 03424: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 0342c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x501c0d02    ; 03430: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf880f9f    ; 03434: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 03438: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000800e    ; 0343c: global_load_b128 v[6:9], v[14:15], off offset:128
    dd 0xee05c07c, 0x0000000a, 0x0000900e    ; 03448: global_load_b128 v[10:13], v[14:15], off offset:144
    dd 0xbfc00001    ; 03454: s_wait_loadcnt 0x1
    dd 0xcc294088, 0x1a021188    ; 03458: v_pk_add_f32 v[136:137], v[136:137], v[8:9]
    dd 0xbfc00000    ; 03460: s_wait_loadcnt 0x0
    dd 0xcc29408a, 0x1a02158a    ; 03464: v_pk_add_f32 v[138:139], v[138:139], v[10:11]
    dd 0xcc29408c, 0x1a02198c    ; 0346c: v_pk_add_f32 v[140:141], v[140:141], v[12:13]
    dd 0xcc294086, 0x1a020d86    ; 03474: v_pk_add_f32 v[134:135], v[134:135], v[6:7]
    dd 0xbf88ff83    ; 0347c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870111    ; 03480: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100006, 0x02052186    ; 03484: v_bfe_u32 v6, v134, 16, 1
    dd 0xd6100007, 0x02052187    ; 0348c: v_bfe_u32 v7, v135, 16, 1
    dd 0xd6100008, 0x02052188    ; 03494: v_bfe_u32 v8, v136, 16, 1
    dd 0xd6100009, 0x02052189    ; 0349c: v_bfe_u32 v9, v137, 16, 1
    dd 0xd610000a, 0x0205218a    ; 034a4: v_bfe_u32 v10, v138, 16, 1
    dd 0xd610000b, 0x0205218b    ; 034ac: v_bfe_u32 v11, v139, 16, 1
    dd 0xd610000c, 0x0205218c    ; 034b4: v_bfe_u32 v12, v140, 16, 1
    dd 0xd610000d, 0x0205218d    ; 034bc: v_bfe_u32 v13, v141, 16, 1
    dd 0xd6550006, 0x03fe0d86, 0x00007fff    ; 034c4: v_add3_u32 v6, v134, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f87, 0x00007fff    ; 034d0: v_add3_u32 v7, v135, v7, 0x7fff
    dd 0xd6550008, 0x03fe1188, 0x00007fff    ; 034dc: v_add3_u32 v8, v136, v8, 0x7fff
    dd 0xd6550009, 0x03fe1389, 0x00007fff    ; 034e8: v_add3_u32 v9, v137, v9, 0x7fff
    dd 0xd655000a, 0x03fe158a, 0x00007fff    ; 034f4: v_add3_u32 v10, v138, v10, 0x7fff
    dd 0xd655000b, 0x03fe178b, 0x00007fff    ; 03500: v_add3_u32 v11, v139, v11, 0x7fff
    dd 0xd655000c, 0x03fe198c, 0x00007fff    ; 0350c: v_add3_u32 v12, v140, v12, 0x7fff
    dd 0xd655000d, 0x03fe1b8d, 0x00007fff    ; 03518: v_add3_u32 v13, v141, v13, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 03524: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704b9    ; 0352c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00060000, 0x0e400706    ; 03530: v_dual_lshrrev_b32 v6, 16, v6 :: v_dual_bitop2_b32 v14, s0, v7 bitop3:0x40
    dd 0x7c820eff, 0x8000ffff    ; 0353c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xbe8000ff, 0xffff0000    ; 03544: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00080000, 0x08400907    ; 0354c: v_dual_lshrrev_b32 v7, 16, v8 :: v_dual_bitop2_b32 v8, s0, v9 bitop3:0x40
    dd 0xd4410000, 0x020212ff, 0x8000ffff    ; 03558: v_cmp_lt_i32_e64 s0, 0x8000ffff, v9
    dd 0xbe8100ff, 0xffff0000    ; 03564: s_mov_b32 s1, 0xffff0000
    dd 0xbf8704b9    ; 0356c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x000a0001, 0x0a400b09    ; 03570: v_dual_lshrrev_b32 v9, 16, v10 :: v_dual_bitop2_b32 v10, s1, v11 bitop3:0x40
    dd 0xd4410001, 0x020216ff, 0x8000ffff    ; 0357c: v_cmp_lt_i32_e64 s1, 0x8000ffff, v11
    dd 0xbe8200ff, 0xffff0000    ; 03588: s_mov_b32 s2, 0xffff0000
    dd 0xcf552090, 0x000c0002, 0x0c400d0b    ; 03590: v_dual_lshrrev_b32 v11, 16, v12 :: v_dual_bitop2_b32 v12, s2, v13 bitop3:0x40
    dd 0xd4410002, 0x02021aff, 0x8000ffff    ; 0359c: v_cmp_lt_i32_e64 s2, 0x8000ffff, v13
    dd 0xd44d0003, 0x02020cff, 0x00008000    ; 035a8: v_cmp_ne_u32_e64 s3, 0x8000, v6
    dd 0x021a1c80    ; 035b4: v_cndmask_b32_e32 v13, 0, v14, vcc_lo
    dd 0x7c9a0eff, 0x00008000    ; 035b8: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v7
    dd 0xd5010008, 0x00021080    ; 035c0: v_cndmask_b32_e64 v8, 0, v8, s0
    dd 0xd44d0000, 0x020212ff, 0x00008000    ; 035c8: v_cmp_ne_u32_e64 s0, 0x8000, v9
    dd 0xd501000a, 0x00061480    ; 035d4: v_cndmask_b32_e64 v10, 0, v10, s1
    dd 0xd44d0001, 0x020216ff, 0x00008000    ; 035dc: v_cmp_ne_u32_e64 s1, 0x8000, v11
    dd 0xcf249080, 0x020c0080, 0x0603060c    ; 035e8: v_dual_cndmask_b32 v12, 0, v12, s2 :: v_dual_cndmask_b32 v6, 0, v6, s3
    dd 0xbf870194    ; 035f4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249080, 0x6a070080, 0x09000907    ; 035f8: v_dual_cndmask_b32 v7, 0, v7, vcc_lo :: v_dual_cndmask_b32 v9, 0, v9, s0
    dd 0xd501000b, 0x00061680    ; 03604: v_cndmask_b32_e64 v11, 0, v11, s1
    dd 0x8b6a077e    ; 0360c: s_and_b32 vcc_lo, exec_lo, s7
    dd 0xbf870193    ; 03610: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x380c1b06    ; 03614: v_or_b32_e32 v6, v6, v13
    dd 0x380e1107    ; 03618: v_or_b32_e32 v7, v7, v8
    dd 0x38101509    ; 0361c: v_or_b32_e32 v8, v9, v10
    dd 0x3812190b    ; 03620: v_or_b32_e32 v9, v11, v12
    dd 0xbf880f9f    ; 03624: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0040, 0x00000605    ; 03628: ds_store_b128 v5, v[6:9] offset:64
    dd 0xbfa40017    ; 03630: s_cbranch_vccnz 23
    dd 0xbf88ff83    ; 03634: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x07060282    ; 03638: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 03640: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040d02    ; 03644: v_add_nc_u64_e32 v[2:3], v[2:3], v[6:7]
    dd 0xbf880f9f    ; 03648: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 0364c: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000c002    ; 03650: global_load_b128 v[6:9], v[2:3], off offset:192
    dd 0xee05c07c, 0x0000000a, 0x0000d002    ; 0365c: global_load_b128 v[10:13], v[2:3], off offset:208
    dd 0xbfc00001    ; 03668: s_wait_loadcnt 0x1
    dd 0xcc294080, 0x1a021180    ; 0366c: v_pk_add_f32 v[128:129], v[128:129], v[8:9]
    dd 0xbfc00000    ; 03674: s_wait_loadcnt 0x0
    dd 0xcc294082, 0x1a021582    ; 03678: v_pk_add_f32 v[130:131], v[130:131], v[10:11]
    dd 0xcc294084, 0x1a021984    ; 03680: v_pk_add_f32 v[132:133], v[132:133], v[12:13]
    dd 0xcc29407e, 0x1a020d7e    ; 03688: v_pk_add_f32 v[126:127], v[126:127], v[6:7]
    dd 0xbf88ff83    ; 03690: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870111    ; 03694: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100002, 0x0205217e    ; 03698: v_bfe_u32 v2, v126, 16, 1
    dd 0xd6100003, 0x0205217f    ; 036a0: v_bfe_u32 v3, v127, 16, 1
    dd 0xd6100006, 0x02052180    ; 036a8: v_bfe_u32 v6, v128, 16, 1
    dd 0xd6100007, 0x02052181    ; 036b0: v_bfe_u32 v7, v129, 16, 1
    dd 0xd6100008, 0x02052182    ; 036b8: v_bfe_u32 v8, v130, 16, 1
    dd 0xd6100009, 0x02052183    ; 036c0: v_bfe_u32 v9, v131, 16, 1
    dd 0xd610000a, 0x02052184    ; 036c8: v_bfe_u32 v10, v132, 16, 1
    dd 0xd610000b, 0x02052185    ; 036d0: v_bfe_u32 v11, v133, 16, 1
    dd 0xd6550002, 0x03fe057e, 0x00007fff    ; 036d8: v_add3_u32 v2, v126, v2, 0x7fff
    dd 0xd6550003, 0x03fe077f, 0x00007fff    ; 036e4: v_add3_u32 v3, v127, v3, 0x7fff
    dd 0xd6550006, 0x03fe0d80, 0x00007fff    ; 036f0: v_add3_u32 v6, v128, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f81, 0x00007fff    ; 036fc: v_add3_u32 v7, v129, v7, 0x7fff
    dd 0xd6550008, 0x03fe1182, 0x00007fff    ; 03708: v_add3_u32 v8, v130, v8, 0x7fff
    dd 0xd6550009, 0x03fe1383, 0x00007fff    ; 03714: v_add3_u32 v9, v131, v9, 0x7fff
    dd 0xd655000a, 0x03fe1584, 0x00007fff    ; 03720: v_add3_u32 v10, v132, v10, 0x7fff
    dd 0xd655000b, 0x03fe1785, 0x00007fff    ; 0372c: v_add3_u32 v11, v133, v11, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 03738: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704b9    ; 03740: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00020000, 0x0c400302    ; 03744: v_dual_lshrrev_b32 v2, 16, v2 :: v_dual_bitop2_b32 v12, s0, v3 bitop3:0x40
    dd 0x7c8206ff, 0x8000ffff    ; 03750: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xbe8000ff, 0xffff0000    ; 03758: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00060000, 0x06400703    ; 03760: v_dual_lshrrev_b32 v3, 16, v6 :: v_dual_bitop2_b32 v6, s0, v7 bitop3:0x40
    dd 0xd4410000, 0x02020eff, 0x8000ffff    ; 0376c: v_cmp_lt_i32_e64 s0, 0x8000ffff, v7
    dd 0xbe8100ff, 0xffff0000    ; 03778: s_mov_b32 s1, 0xffff0000
    dd 0xbf8704b9    ; 03780: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00080001, 0x08400907    ; 03784: v_dual_lshrrev_b32 v7, 16, v8 :: v_dual_bitop2_b32 v8, s1, v9 bitop3:0x40
    dd 0xd4410001, 0x020212ff, 0x8000ffff    ; 03790: v_cmp_lt_i32_e64 s1, 0x8000ffff, v9
    dd 0xbe8200ff, 0xffff0000    ; 0379c: s_mov_b32 s2, 0xffff0000
    dd 0xcf552090, 0x000a0002, 0x0a400b09    ; 037a4: v_dual_lshrrev_b32 v9, 16, v10 :: v_dual_bitop2_b32 v10, s2, v11 bitop3:0x40
    dd 0xd4410002, 0x020216ff, 0x8000ffff    ; 037b0: v_cmp_lt_i32_e64 s2, 0x8000ffff, v11
    dd 0xd44d0003, 0x020204ff, 0x00008000    ; 037bc: v_cmp_ne_u32_e64 s3, 0x8000, v2
    dd 0x02161880    ; 037c8: v_cndmask_b32_e32 v11, 0, v12, vcc_lo
    dd 0x7c9a06ff, 0x00008000    ; 037cc: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v3
    dd 0xd501000c, 0x00020c80    ; 037d4: v_cndmask_b32_e64 v12, 0, v6, s0
    dd 0xd44d0000, 0x02020eff, 0x00008000    ; 037dc: v_cmp_ne_u32_e64 s0, 0x8000, v7
    dd 0xd5010008, 0x00061080    ; 037e8: v_cndmask_b32_e64 v8, 0, v8, s1
    dd 0xd44d0001, 0x020212ff, 0x00008000    ; 037f0: v_cmp_ne_u32_e64 s1, 0x8000, v9
    dd 0xd501000a, 0x000a1480    ; 037fc: v_cndmask_b32_e64 v10, 0, v10, s2
    dd 0xcf249080, 0x03020080, 0x036a0302    ; 03804: v_dual_cndmask_b32 v2, 0, v2, s3 :: v_dual_cndmask_b32 v3, 0, v3, vcc_lo
    dd 0xbf870113    ; 03810: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249080, 0x00070080, 0x0901090d    ; 03814: v_dual_cndmask_b32 v13, 0, v7, s0 :: v_dual_cndmask_b32 v9, 0, v9, s1
    dd 0x380c1702    ; 03820: v_or_b32_e32 v6, v2, v11
    dd 0xbf870193    ; 03824: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x380e1903    ; 03828: v_or_b32_e32 v7, v3, v12
    dd 0x3810110d    ; 0382c: v_or_b32_e32 v8, v13, v8
    dd 0xbf870004    ; 03830: s_delay_alu instid0(VALU_DEP_4)
    dd 0x38121509    ; 03834: v_or_b32_e32 v9, v9, v10
    dd 0xbf880f9f    ; 03838: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0060, 0x00000605    ; 0383c: ds_store_b128 v5, v[6:9] offset:96
    dd 0x8c7e087e    ; 03844: s_or_b32 exec_lo, exec_lo, s8
    dd 0xd6580002, 0x0240459f    ; 03848: v_or3_b32 v2, v159, s34, 16
    dd 0xbf8704a1    ; 03850: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c98040e    ; 03854: v_cmp_gt_u32_e32 vcc_lo, s14, v2
    dd 0x8c006a06    ; 03858: s_or_b32 s0, s6, vcc_lo
    dd 0xbe882000    ; 0385c: s_and_saveexec_b32 s8, s0
    dd 0xbfa5021d    ; 03860: s_cbranch_execz 541
    dd 0xd6fa0002, 0x02020411    ; 03864: v_mad_nc_u64_u32 v[2:3], s17, v2, 0
    dd 0x8b6a077e    ; 0386c: s_and_b32 vcc_lo, exec_lo, s7
    dd 0xbf870001    ; 03870: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x00110502    ; 03874: v_lshl_add_u64 v[2:3], v[2:3], 2, s[4:5]
    dd 0xbfa40017    ; 0387c: s_cbranch_vccnz 23
    dd 0xbf88ff83    ; 03880: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x07060282    ; 03884: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 0388c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x501c0d02    ; 03890: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf880f9f    ; 03894: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 03898: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000000e    ; 0389c: global_load_b128 v[6:9], v[14:15], off
    dd 0xee05c07c, 0x0000000a, 0x0000100e    ; 038a8: global_load_b128 v[10:13], v[14:15], off offset:16
    dd 0xbfc00001    ; 038b4: s_wait_loadcnt 0x1
    dd 0xcc294078, 0x1a021178    ; 038b8: v_pk_add_f32 v[120:121], v[120:121], v[8:9]
    dd 0xbfc00000    ; 038c0: s_wait_loadcnt 0x0
    dd 0xcc29407a, 0x1a02157a    ; 038c4: v_pk_add_f32 v[122:123], v[122:123], v[10:11]
    dd 0xcc29407c, 0x1a02197c    ; 038cc: v_pk_add_f32 v[124:125], v[124:125], v[12:13]
    dd 0xcc294076, 0x1a020d76    ; 038d4: v_pk_add_f32 v[118:119], v[118:119], v[6:7]
    dd 0xd60b0004, 0x0411ff9f, 0x00000110    ; 038dc: v_mad_u32_u24 v4, v159, 0x110, v4
    dd 0xbf88ff83    ; 038e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870192    ; 038ec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6100005, 0x02052176    ; 038f0: v_bfe_u32 v5, v118, 16, 1
    dd 0xd6100006, 0x02052177    ; 038f8: v_bfe_u32 v6, v119, 16, 1
    dd 0xd6100007, 0x02052178    ; 03900: v_bfe_u32 v7, v120, 16, 1
    dd 0xd6100008, 0x02052179    ; 03908: v_bfe_u32 v8, v121, 16, 1
    dd 0xd6100009, 0x0205217a    ; 03910: v_bfe_u32 v9, v122, 16, 1
    dd 0xd610000a, 0x0205217b    ; 03918: v_bfe_u32 v10, v123, 16, 1
    dd 0xd610000b, 0x0205217c    ; 03920: v_bfe_u32 v11, v124, 16, 1
    dd 0xd610000c, 0x0205217d    ; 03928: v_bfe_u32 v12, v125, 16, 1
    dd 0xd6550005, 0x03fe0b76, 0x00007fff    ; 03930: v_add3_u32 v5, v118, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d77, 0x00007fff    ; 0393c: v_add3_u32 v6, v119, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f78, 0x00007fff    ; 03948: v_add3_u32 v7, v120, v7, 0x7fff
    dd 0xd6550008, 0x03fe1179, 0x00007fff    ; 03954: v_add3_u32 v8, v121, v8, 0x7fff
    dd 0xd6550009, 0x03fe137a, 0x00007fff    ; 03960: v_add3_u32 v9, v122, v9, 0x7fff
    dd 0xd655000a, 0x03fe157b, 0x00007fff    ; 0396c: v_add3_u32 v10, v123, v10, 0x7fff
    dd 0xd655000b, 0x03fe177c, 0x00007fff    ; 03978: v_add3_u32 v11, v124, v11, 0x7fff
    dd 0xd655000c, 0x03fe197d, 0x00007fff    ; 03984: v_add3_u32 v12, v125, v12, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 03990: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704b9    ; 03998: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00050000, 0x0d400605    ; 0399c: v_dual_lshrrev_b32 v5, 16, v5 :: v_dual_bitop2_b32 v13, s0, v6 bitop3:0x40
    dd 0x7c820cff, 0x8000ffff    ; 039a8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0xbe8000ff, 0xffff0000    ; 039b0: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00070000, 0x07400806    ; 039b8: v_dual_lshrrev_b32 v6, 16, v7 :: v_dual_bitop2_b32 v7, s0, v8 bitop3:0x40
    dd 0xd4410000, 0x020210ff, 0x8000ffff    ; 039c4: v_cmp_lt_i32_e64 s0, 0x8000ffff, v8
    dd 0xbe8100ff, 0xffff0000    ; 039d0: s_mov_b32 s1, 0xffff0000
    dd 0xbf8704b9    ; 039d8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00090001, 0x09400a08    ; 039dc: v_dual_lshrrev_b32 v8, 16, v9 :: v_dual_bitop2_b32 v9, s1, v10 bitop3:0x40
    dd 0xd4410001, 0x020214ff, 0x8000ffff    ; 039e8: v_cmp_lt_i32_e64 s1, 0x8000ffff, v10
    dd 0xbe8200ff, 0xffff0000    ; 039f4: s_mov_b32 s2, 0xffff0000
    dd 0xcf552090, 0x000b0002, 0x0b400c0a    ; 039fc: v_dual_lshrrev_b32 v10, 16, v11 :: v_dual_bitop2_b32 v11, s2, v12 bitop3:0x40
    dd 0xd4410002, 0x020218ff, 0x8000ffff    ; 03a08: v_cmp_lt_i32_e64 s2, 0x8000ffff, v12
    dd 0xd44d0003, 0x02020aff, 0x00008000    ; 03a14: v_cmp_ne_u32_e64 s3, 0x8000, v5
    dd 0x02181a80    ; 03a20: v_cndmask_b32_e32 v12, 0, v13, vcc_lo
    dd 0x7c9a0cff, 0x00008000    ; 03a24: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xd5010007, 0x00020e80    ; 03a2c: v_cndmask_b32_e64 v7, 0, v7, s0
    dd 0xd44d0000, 0x020210ff, 0x00008000    ; 03a34: v_cmp_ne_u32_e64 s0, 0x8000, v8
    dd 0xd5010009, 0x00061280    ; 03a40: v_cndmask_b32_e64 v9, 0, v9, s1
    dd 0xd44d0001, 0x020214ff, 0x00008000    ; 03a48: v_cmp_ne_u32_e64 s1, 0x8000, v10
    dd 0xcf249080, 0x020b0080, 0x0503050b    ; 03a54: v_dual_cndmask_b32 v11, 0, v11, s2 :: v_dual_cndmask_b32 v5, 0, v5, s3
    dd 0xbf870194    ; 03a60: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249080, 0x6a060080, 0x0800080d    ; 03a64: v_dual_cndmask_b32 v13, 0, v6, vcc_lo :: v_dual_cndmask_b32 v8, 0, v8, s0
    dd 0xd501000a, 0x00061480    ; 03a70: v_cndmask_b32_e64 v10, 0, v10, s1
    dd 0x8b6a077e    ; 03a78: s_and_b32 vcc_lo, exec_lo, s7
    dd 0xbf870193    ; 03a7c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x380c1905    ; 03a80: v_or_b32_e32 v6, v5, v12
    dd 0x380e0f0d    ; 03a84: v_or_b32_e32 v7, v13, v7
    dd 0x38101308    ; 03a88: v_or_b32_e32 v8, v8, v9
    dd 0x3812170a    ; 03a8c: v_or_b32_e32 v9, v10, v11
    dd 0xbf880f9f    ; 03a90: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c1100, 0x00000604    ; 03a94: ds_store_b128 v4, v[6:9] offset:4352
    dd 0xbfa40017    ; 03a9c: s_cbranch_vccnz 23
    dd 0xbf88ff83    ; 03aa0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x07060282    ; 03aa4: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 03aac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x501c0d02    ; 03ab0: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf880f9f    ; 03ab4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 03ab8: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000400e    ; 03abc: global_load_b128 v[6:9], v[14:15], off offset:64
    dd 0xee05c07c, 0x0000000a, 0x0000500e    ; 03ac8: global_load_b128 v[10:13], v[14:15], off offset:80
    dd 0xbfc00001    ; 03ad4: s_wait_loadcnt 0x1
    dd 0xcc294070, 0x1a021170    ; 03ad8: v_pk_add_f32 v[112:113], v[112:113], v[8:9]
    dd 0xbfc00000    ; 03ae0: s_wait_loadcnt 0x0
    dd 0xcc294072, 0x1a021572    ; 03ae4: v_pk_add_f32 v[114:115], v[114:115], v[10:11]
    dd 0xcc294074, 0x1a021974    ; 03aec: v_pk_add_f32 v[116:117], v[116:117], v[12:13]
    dd 0xcc29406e, 0x1a020d6e    ; 03af4: v_pk_add_f32 v[110:111], v[110:111], v[6:7]
    dd 0xbf870121    ; 03afc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6100005, 0x0205216e    ; 03b00: v_bfe_u32 v5, v110, 16, 1
    dd 0xbf88ff83    ; 03b08: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6100006, 0x0205216f    ; 03b0c: v_bfe_u32 v6, v111, 16, 1
    dd 0xd6100007, 0x02052170    ; 03b14: v_bfe_u32 v7, v112, 16, 1
    dd 0xd6100008, 0x02052171    ; 03b1c: v_bfe_u32 v8, v113, 16, 1
    dd 0xd6100009, 0x02052172    ; 03b24: v_bfe_u32 v9, v114, 16, 1
    dd 0xd610000a, 0x02052173    ; 03b2c: v_bfe_u32 v10, v115, 16, 1
    dd 0xd610000b, 0x02052174    ; 03b34: v_bfe_u32 v11, v116, 16, 1
    dd 0xd610000c, 0x02052175    ; 03b3c: v_bfe_u32 v12, v117, 16, 1
    dd 0xd6550005, 0x03fe0b6e, 0x00007fff    ; 03b44: v_add3_u32 v5, v110, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d6f, 0x00007fff    ; 03b50: v_add3_u32 v6, v111, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f70, 0x00007fff    ; 03b5c: v_add3_u32 v7, v112, v7, 0x7fff
    dd 0xd6550008, 0x03fe1171, 0x00007fff    ; 03b68: v_add3_u32 v8, v113, v8, 0x7fff
    dd 0xd6550009, 0x03fe1372, 0x00007fff    ; 03b74: v_add3_u32 v9, v114, v9, 0x7fff
    dd 0xd655000a, 0x03fe1573, 0x00007fff    ; 03b80: v_add3_u32 v10, v115, v10, 0x7fff
    dd 0xd655000b, 0x03fe1774, 0x00007fff    ; 03b8c: v_add3_u32 v11, v116, v11, 0x7fff
    dd 0xd655000c, 0x03fe1975, 0x00007fff    ; 03b98: v_add3_u32 v12, v117, v12, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 03ba4: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704b9    ; 03bac: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00050000, 0x0d400605    ; 03bb0: v_dual_lshrrev_b32 v5, 16, v5 :: v_dual_bitop2_b32 v13, s0, v6 bitop3:0x40
    dd 0x7c820cff, 0x8000ffff    ; 03bbc: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0xbe8000ff, 0xffff0000    ; 03bc4: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00070000, 0x07400806    ; 03bcc: v_dual_lshrrev_b32 v6, 16, v7 :: v_dual_bitop2_b32 v7, s0, v8 bitop3:0x40
    dd 0xd4410000, 0x020210ff, 0x8000ffff    ; 03bd8: v_cmp_lt_i32_e64 s0, 0x8000ffff, v8
    dd 0xbe8100ff, 0xffff0000    ; 03be4: s_mov_b32 s1, 0xffff0000
    dd 0xbf8704b9    ; 03bec: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00090001, 0x09400a08    ; 03bf0: v_dual_lshrrev_b32 v8, 16, v9 :: v_dual_bitop2_b32 v9, s1, v10 bitop3:0x40
    dd 0xd4410001, 0x020214ff, 0x8000ffff    ; 03bfc: v_cmp_lt_i32_e64 s1, 0x8000ffff, v10
    dd 0xbe8200ff, 0xffff0000    ; 03c08: s_mov_b32 s2, 0xffff0000
    dd 0xcf552090, 0x000b0002, 0x0b400c0a    ; 03c10: v_dual_lshrrev_b32 v10, 16, v11 :: v_dual_bitop2_b32 v11, s2, v12 bitop3:0x40
    dd 0xd4410002, 0x020218ff, 0x8000ffff    ; 03c1c: v_cmp_lt_i32_e64 s2, 0x8000ffff, v12
    dd 0xd44d0003, 0x02020aff, 0x00008000    ; 03c28: v_cmp_ne_u32_e64 s3, 0x8000, v5
    dd 0x02181a80    ; 03c34: v_cndmask_b32_e32 v12, 0, v13, vcc_lo
    dd 0x7c9a0cff, 0x00008000    ; 03c38: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xd5010007, 0x00020e80    ; 03c40: v_cndmask_b32_e64 v7, 0, v7, s0
    dd 0xd44d0000, 0x020210ff, 0x00008000    ; 03c48: v_cmp_ne_u32_e64 s0, 0x8000, v8
    dd 0xd5010009, 0x00061280    ; 03c54: v_cndmask_b32_e64 v9, 0, v9, s1
    dd 0xd44d0001, 0x020214ff, 0x00008000    ; 03c5c: v_cmp_ne_u32_e64 s1, 0x8000, v10
    dd 0xcf249080, 0x020b0080, 0x0503050b    ; 03c68: v_dual_cndmask_b32 v11, 0, v11, s2 :: v_dual_cndmask_b32 v5, 0, v5, s3
    dd 0xbf870194    ; 03c74: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249080, 0x6a060080, 0x0800080d    ; 03c78: v_dual_cndmask_b32 v13, 0, v6, vcc_lo :: v_dual_cndmask_b32 v8, 0, v8, s0
    dd 0xd501000a, 0x00061480    ; 03c84: v_cndmask_b32_e64 v10, 0, v10, s1
    dd 0x8b6a077e    ; 03c8c: s_and_b32 vcc_lo, exec_lo, s7
    dd 0xbf870193    ; 03c90: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x380c1905    ; 03c94: v_or_b32_e32 v6, v5, v12
    dd 0x380e0f0d    ; 03c98: v_or_b32_e32 v7, v13, v7
    dd 0x38101308    ; 03c9c: v_or_b32_e32 v8, v8, v9
    dd 0x3812170a    ; 03ca0: v_or_b32_e32 v9, v10, v11
    dd 0xbf880f9f    ; 03ca4: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c1120, 0x00000604    ; 03ca8: ds_store_b128 v4, v[6:9] offset:4384
    dd 0xbfa40017    ; 03cb0: s_cbranch_vccnz 23
    dd 0xbf88ff83    ; 03cb4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x07060282    ; 03cb8: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 03cc0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x501c0d02    ; 03cc4: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf880f9f    ; 03cc8: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 03ccc: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000800e    ; 03cd0: global_load_b128 v[6:9], v[14:15], off offset:128
    dd 0xee05c07c, 0x0000000a, 0x0000900e    ; 03cdc: global_load_b128 v[10:13], v[14:15], off offset:144
    dd 0xbfc00001    ; 03ce8: s_wait_loadcnt 0x1
    dd 0xcc294068, 0x1a021168    ; 03cec: v_pk_add_f32 v[104:105], v[104:105], v[8:9]
    dd 0xbfc00000    ; 03cf4: s_wait_loadcnt 0x0
    dd 0xcc29406a, 0x1a02156a    ; 03cf8: v_pk_add_f32 v[106:107], v[106:107], v[10:11]
    dd 0xcc29406c, 0x1a02196c    ; 03d00: v_pk_add_f32 v[108:109], v[108:109], v[12:13]
    dd 0xcc294066, 0x1a020d66    ; 03d08: v_pk_add_f32 v[102:103], v[102:103], v[6:7]
    dd 0xbf870121    ; 03d10: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6100005, 0x02052166    ; 03d14: v_bfe_u32 v5, v102, 16, 1
    dd 0xbf88ff83    ; 03d1c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6100006, 0x02052167    ; 03d20: v_bfe_u32 v6, v103, 16, 1
    dd 0xd6100007, 0x02052168    ; 03d28: v_bfe_u32 v7, v104, 16, 1
    dd 0xd6100008, 0x02052169    ; 03d30: v_bfe_u32 v8, v105, 16, 1
    dd 0xd6100009, 0x0205216a    ; 03d38: v_bfe_u32 v9, v106, 16, 1
    dd 0xd610000a, 0x0205216b    ; 03d40: v_bfe_u32 v10, v107, 16, 1
    dd 0xd610000b, 0x0205216c    ; 03d48: v_bfe_u32 v11, v108, 16, 1
    dd 0xd610000c, 0x0205216d    ; 03d50: v_bfe_u32 v12, v109, 16, 1
    dd 0xd6550005, 0x03fe0b66, 0x00007fff    ; 03d58: v_add3_u32 v5, v102, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d67, 0x00007fff    ; 03d64: v_add3_u32 v6, v103, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f68, 0x00007fff    ; 03d70: v_add3_u32 v7, v104, v7, 0x7fff
    dd 0xd6550008, 0x03fe1169, 0x00007fff    ; 03d7c: v_add3_u32 v8, v105, v8, 0x7fff
    dd 0xd6550009, 0x03fe136a, 0x00007fff    ; 03d88: v_add3_u32 v9, v106, v9, 0x7fff
    dd 0xd655000a, 0x03fe156b, 0x00007fff    ; 03d94: v_add3_u32 v10, v107, v10, 0x7fff
    dd 0xd655000b, 0x03fe176c, 0x00007fff    ; 03da0: v_add3_u32 v11, v108, v11, 0x7fff
    dd 0xd655000c, 0x03fe196d, 0x00007fff    ; 03dac: v_add3_u32 v12, v109, v12, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 03db8: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704b9    ; 03dc0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00050000, 0x0d400605    ; 03dc4: v_dual_lshrrev_b32 v5, 16, v5 :: v_dual_bitop2_b32 v13, s0, v6 bitop3:0x40
    dd 0x7c820cff, 0x8000ffff    ; 03dd0: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0xbe8000ff, 0xffff0000    ; 03dd8: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00070000, 0x07400806    ; 03de0: v_dual_lshrrev_b32 v6, 16, v7 :: v_dual_bitop2_b32 v7, s0, v8 bitop3:0x40
    dd 0xd4410000, 0x020210ff, 0x8000ffff    ; 03dec: v_cmp_lt_i32_e64 s0, 0x8000ffff, v8
    dd 0xbe8100ff, 0xffff0000    ; 03df8: s_mov_b32 s1, 0xffff0000
    dd 0xbf8704b9    ; 03e00: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00090001, 0x09400a08    ; 03e04: v_dual_lshrrev_b32 v8, 16, v9 :: v_dual_bitop2_b32 v9, s1, v10 bitop3:0x40
    dd 0xd4410001, 0x020214ff, 0x8000ffff    ; 03e10: v_cmp_lt_i32_e64 s1, 0x8000ffff, v10
    dd 0xbe8200ff, 0xffff0000    ; 03e1c: s_mov_b32 s2, 0xffff0000
    dd 0xcf552090, 0x000b0002, 0x0b400c0a    ; 03e24: v_dual_lshrrev_b32 v10, 16, v11 :: v_dual_bitop2_b32 v11, s2, v12 bitop3:0x40
    dd 0xd4410002, 0x020218ff, 0x8000ffff    ; 03e30: v_cmp_lt_i32_e64 s2, 0x8000ffff, v12
    dd 0xd44d0003, 0x02020aff, 0x00008000    ; 03e3c: v_cmp_ne_u32_e64 s3, 0x8000, v5
    dd 0x02181a80    ; 03e48: v_cndmask_b32_e32 v12, 0, v13, vcc_lo
    dd 0x7c9a0cff, 0x00008000    ; 03e4c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xd5010007, 0x00020e80    ; 03e54: v_cndmask_b32_e64 v7, 0, v7, s0
    dd 0xd44d0000, 0x020210ff, 0x00008000    ; 03e5c: v_cmp_ne_u32_e64 s0, 0x8000, v8
    dd 0xd5010009, 0x00061280    ; 03e68: v_cndmask_b32_e64 v9, 0, v9, s1
    dd 0xd44d0001, 0x020214ff, 0x00008000    ; 03e70: v_cmp_ne_u32_e64 s1, 0x8000, v10
    dd 0xcf249080, 0x020b0080, 0x0503050b    ; 03e7c: v_dual_cndmask_b32 v11, 0, v11, s2 :: v_dual_cndmask_b32 v5, 0, v5, s3
    dd 0xbf870194    ; 03e88: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249080, 0x6a060080, 0x0800080d    ; 03e8c: v_dual_cndmask_b32 v13, 0, v6, vcc_lo :: v_dual_cndmask_b32 v8, 0, v8, s0
    dd 0xd501000a, 0x00061480    ; 03e98: v_cndmask_b32_e64 v10, 0, v10, s1
    dd 0x8b6a077e    ; 03ea0: s_and_b32 vcc_lo, exec_lo, s7
    dd 0xbf870193    ; 03ea4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x380c1905    ; 03ea8: v_or_b32_e32 v6, v5, v12
    dd 0x380e0f0d    ; 03eac: v_or_b32_e32 v7, v13, v7
    dd 0x38101308    ; 03eb0: v_or_b32_e32 v8, v8, v9
    dd 0x3812170a    ; 03eb4: v_or_b32_e32 v9, v10, v11
    dd 0xbf880f9f    ; 03eb8: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c1140, 0x00000604    ; 03ebc: ds_store_b128 v4, v[6:9] offset:4416
    dd 0xbfa40017    ; 03ec4: s_cbranch_vccnz 23
    dd 0xbf88ff83    ; 03ec8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x07060282    ; 03ecc: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 03ed4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040d02    ; 03ed8: v_add_nc_u64_e32 v[2:3], v[2:3], v[6:7]
    dd 0xbf880f9f    ; 03edc: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 03ee0: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000c002    ; 03ee4: global_load_b128 v[6:9], v[2:3], off offset:192
    dd 0xee05c07c, 0x0000000a, 0x0000d002    ; 03ef0: global_load_b128 v[10:13], v[2:3], off offset:208
    dd 0xbfc00001    ; 03efc: s_wait_loadcnt 0x1
    dd 0xcc294060, 0x1a021160    ; 03f00: v_pk_add_f32 v[96:97], v[96:97], v[8:9]
    dd 0xbfc00000    ; 03f08: s_wait_loadcnt 0x0
    dd 0xcc294062, 0x1a021562    ; 03f0c: v_pk_add_f32 v[98:99], v[98:99], v[10:11]
    dd 0xcc294064, 0x1a021964    ; 03f14: v_pk_add_f32 v[100:101], v[100:101], v[12:13]
    dd 0xcc29405e, 0x1a020d5e    ; 03f1c: v_pk_add_f32 v[94:95], v[94:95], v[6:7]
    dd 0xbf870121    ; 03f24: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6100001, 0x0205215e    ; 03f28: v_bfe_u32 v1, v94, 16, 1
    dd 0xbf88ff83    ; 03f30: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6100002, 0x0205215f    ; 03f34: v_bfe_u32 v2, v95, 16, 1
    dd 0xd6100003, 0x02052160    ; 03f3c: v_bfe_u32 v3, v96, 16, 1
    dd 0xd6100005, 0x02052161    ; 03f44: v_bfe_u32 v5, v97, 16, 1
    dd 0xd6100006, 0x02052162    ; 03f4c: v_bfe_u32 v6, v98, 16, 1
    dd 0xd6100007, 0x02052163    ; 03f54: v_bfe_u32 v7, v99, 16, 1
    dd 0xd6100008, 0x02052164    ; 03f5c: v_bfe_u32 v8, v100, 16, 1
    dd 0xd6100009, 0x02052165    ; 03f64: v_bfe_u32 v9, v101, 16, 1
    dd 0xd6550001, 0x03fe035e, 0x00007fff    ; 03f6c: v_add3_u32 v1, v94, v1, 0x7fff
    dd 0xd6550002, 0x03fe055f, 0x00007fff    ; 03f78: v_add3_u32 v2, v95, v2, 0x7fff
    dd 0xd6550003, 0x03fe0760, 0x00007fff    ; 03f84: v_add3_u32 v3, v96, v3, 0x7fff
    dd 0xd6550005, 0x03fe0b61, 0x00007fff    ; 03f90: v_add3_u32 v5, v97, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d62, 0x00007fff    ; 03f9c: v_add3_u32 v6, v98, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f63, 0x00007fff    ; 03fa8: v_add3_u32 v7, v99, v7, 0x7fff
    dd 0xd6550008, 0x03fe1164, 0x00007fff    ; 03fb4: v_add3_u32 v8, v100, v8, 0x7fff
    dd 0xd6550009, 0x03fe1365, 0x00007fff    ; 03fc0: v_add3_u32 v9, v101, v9, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 03fcc: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704b9    ; 03fd4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00010000, 0x0a400201    ; 03fd8: v_dual_lshrrev_b32 v1, 16, v1 :: v_dual_bitop2_b32 v10, s0, v2 bitop3:0x40
    dd 0x7c8204ff, 0x8000ffff    ; 03fe4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v2
    dd 0xbe8000ff, 0xffff0000    ; 03fec: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00030000, 0x03400502    ; 03ff4: v_dual_lshrrev_b32 v2, 16, v3 :: v_dual_bitop2_b32 v3, s0, v5 bitop3:0x40
    dd 0xd4410000, 0x02020aff, 0x8000ffff    ; 04000: v_cmp_lt_i32_e64 s0, 0x8000ffff, v5
    dd 0xbe8100ff, 0xffff0000    ; 0400c: s_mov_b32 s1, 0xffff0000
    dd 0xbf8704b9    ; 04014: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00060001, 0x06400705    ; 04018: v_dual_lshrrev_b32 v5, 16, v6 :: v_dual_bitop2_b32 v6, s1, v7 bitop3:0x40
    dd 0xd4410001, 0x02020eff, 0x8000ffff    ; 04024: v_cmp_lt_i32_e64 s1, 0x8000ffff, v7
    dd 0xbe8200ff, 0xffff0000    ; 04030: s_mov_b32 s2, 0xffff0000
    dd 0xcf552090, 0x00080002, 0x08400907    ; 04038: v_dual_lshrrev_b32 v7, 16, v8 :: v_dual_bitop2_b32 v8, s2, v9 bitop3:0x40
    dd 0xd4410002, 0x020212ff, 0x8000ffff    ; 04044: v_cmp_lt_i32_e64 s2, 0x8000ffff, v9
    dd 0xd44d0003, 0x020202ff, 0x00008000    ; 04050: v_cmp_ne_u32_e64 s3, 0x8000, v1
    dd 0x02121480    ; 0405c: v_cndmask_b32_e32 v9, 0, v10, vcc_lo
    dd 0x7c9a04ff, 0x00008000    ; 04060: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0xd5010003, 0x00020680    ; 04068: v_cndmask_b32_e64 v3, 0, v3, s0
    dd 0xd44d0000, 0x02020aff, 0x00008000    ; 04070: v_cmp_ne_u32_e64 s0, 0x8000, v5
    dd 0xd501000a, 0x00060c80    ; 0407c: v_cndmask_b32_e64 v10, 0, v6, s1
    dd 0xd44d0001, 0x02020eff, 0x00008000    ; 04084: v_cmp_ne_u32_e64 s1, 0x8000, v7
    dd 0xcf249080, 0x02080080, 0x0103010b    ; 04090: v_dual_cndmask_b32 v11, 0, v8, s2 :: v_dual_cndmask_b32 v1, 0, v1, s3
    dd 0xbf870114    ; 0409c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249080, 0x6a020080, 0x05000502    ; 040a0: v_dual_cndmask_b32 v2, 0, v2, vcc_lo :: v_dual_cndmask_b32 v5, 0, v5, s0
    dd 0xcf252080, 0x01070101, 0x0654090c    ; 040ac: v_dual_cndmask_b32 v12, 0, v7, s1 :: v_dual_bitop2_b32 v6, v1, v9 bitop3:0x54
    dd 0xbf870192    ; 040b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x380e0702    ; 040bc: v_or_b32_e32 v7, v2, v3
    dd 0x38101505    ; 040c0: v_or_b32_e32 v8, v5, v10
    dd 0xbf870003    ; 040c4: s_delay_alu instid0(VALU_DEP_3)
    dd 0x3812170c    ; 040c8: v_or_b32_e32 v9, v12, v11
    dd 0xbf880f9f    ; 040cc: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c1160, 0x00000604    ; 040d0: ds_store_b128 v4, v[6:9] offset:4448
    dd 0x8c7e087e    ; 040d8: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbfc60000    ; 040dc: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 040e0: s_barrier_signal -1
    dd 0xbe810080    ; 040e4: s_mov_b32 s1, 0
    dd 0x321e0084    ; 040e8: v_lshrrev_b32_e32 v15, 4, v0
    dd 0xd6560000, 0x004907a0    ; 040ec: v_lshl_or_b32 v0, v160, 3, s18
    dd 0xca220080, 0x01034084    ; 040f4: v_dual_mov_b32 v1, 0 :: v_dual_lshlrev_b32 v2, 4, v160
    dd 0xbe80002f    ; 040fc: s_mov_b32 s0, s47
    dd 0xbf870099    ; 04100: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x84808100    ; 04104: s_lshl_b64 s[0:1], s[0:1], 1
    dd 0xd6fa0000, 0x04009c0f    ; 04108: v_mad_nc_u64_u32 v[0:1], s15, s78, v[0:1]
    dd 0xbf02802e    ; 04110: s_cmp_gt_i32 s46, 0
    dd 0xd60b000e, 0x0409ff0f, 0x00000110    ; 04114: v_mad_u32_u24 v14, v15, 0x110, v2
    dd 0x980580c1    ; 04120: s_cselect_b32 s5, -1, 0
    dd 0xbf02812e    ; 04124: s_cmp_gt_i32 s46, 1
    dd 0x980480c1    ; 04128: s_cselect_b32 s4, -1, 0
    dd 0xbf94ffff    ; 0412c: s_barrier_wait 0xffff
    dd 0xbf8700c2    ; 04130: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x3e000081    ; 04134: v_lshlrev_b64_e32 v[0:1], 1, v[0:1]
    dd 0xbf02822e    ; 04138: s_cmp_gt_i32 s46, 2
    dd 0x980380c1    ; 0413c: s_cselect_b32 s3, -1, 0
    dd 0xbf02832e    ; 04140: s_cmp_gt_i32 s46, 3
    dd 0x50140024    ; 04144: v_add_nc_u64_e32 v[10:11], s[36:37], v[0:1]
    dd 0xbf88ff83    ; 04148: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50100026    ; 0414c: v_add_nc_u64_e32 v[8:9], s[38:39], v[0:1]
    dd 0x500c0028    ; 04150: v_add_nc_u64_e32 v[6:7], s[40:41], v[0:1]
    dd 0x5008002a    ; 04154: v_add_nc_u64_e32 v[4:5], s[42:43], v[0:1]
    dd 0x980280c1    ; 04158: s_cselect_b32 s2, -1, 0
    dd 0x8b6a067e    ; 0415c: s_and_b32 vcc_lo, exec_lo, s6
    dd 0xbfa30320    ; 04160: s_cbranch_vccz 800
    dd 0x38201e22    ; 04164: v_or_b32_e32 v16, s34, v15
    dd 0xbf880f9f    ; 04168: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x0000000e    ; 0416c: ds_load_b128 v[0:3], v14
    dd 0x8b6a057e    ; 04174: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xd6fa000c, 0x02022000    ; 04178: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 04180: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 04184: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa30009    ; 0418c: s_cbranch_vccz 9
    dd 0xbf870001    ; 04190: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 04194: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 04198: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 0419c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 041a0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 041a4: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 041b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b067e04    ; 041b4: s_and_b32 s6, s4, exec_lo
    dd 0xbfa205b4    ; 041b8: s_cbranch_scc1 1460
    dd 0x8b067e03    ; 041bc: s_and_b32 s6, s3, exec_lo
    dd 0xbfa205bd    ; 041c0: s_cbranch_scc1 1469
    dd 0x8b067e02    ; 041c4: s_and_b32 s6, s2, exec_lo
    dd 0xbfa10008    ; 041c8: s_cbranch_scc0 8
    dd 0x5018090c    ; 041cc: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 041d0: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 041d4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 041d8: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 041dc: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 041e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd655000f, 0x0220450f    ; 041ec: v_add3_u32 v15, v15, s34, 8
    dd 0xbfc60000    ; 041f4: s_wait_dscnt 0x0
    dd 0xdbfc0880, 0x0000000e    ; 041f8: ds_load_b128 v[0:3], v14 offset:2176
    dd 0x8b06057e    ; 04200: s_and_b32 s6, exec_lo, s5
    dd 0xd6fa000c, 0x02021e00    ; 04204: v_mad_nc_u64_u32 v[12:13], s0, v15, 0
    dd 0xbf870001    ; 0420c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04361e01    ; 04210: v_mad_u32 v13, s1, v15, v13
    dd 0xbfa10009    ; 04218: s_cbranch_scc0 9
    dd 0xbf870001    ; 0421c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 04220: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 04224: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 04228: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 0422c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 04230: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 0423c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b067e04    ; 04240: s_and_b32 s6, s4, exec_lo
    dd 0xbfa205a8    ; 04244: s_cbranch_scc1 1448
    dd 0x8b067e03    ; 04248: s_and_b32 s6, s3, exec_lo
    dd 0xbfa205b1    ; 0424c: s_cbranch_scc1 1457
    dd 0x8b067e02    ; 04250: s_and_b32 s6, s2, exec_lo
    dd 0xbfa10008    ; 04254: s_cbranch_scc0 8
    dd 0x5018090c    ; 04258: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 0425c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 04260: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 04264: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 04268: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 04274: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a201e88    ; 04278: v_add_nc_u32_e32 v16, 8, v15
    dd 0xbfc60000    ; 0427c: s_wait_dscnt 0x0
    dd 0xdbfc1100, 0x0000000e    ; 04280: ds_load_b128 v[0:3], v14 offset:4352
    dd 0x8b06057e    ; 04288: s_and_b32 s6, exec_lo, s5
    dd 0xd6fa000c, 0x02022000    ; 0428c: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 04294: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 04298: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10009    ; 042a0: s_cbranch_scc0 9
    dd 0xbf870001    ; 042a4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 042a8: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 042ac: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 042b0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 042b4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 042b8: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 042c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b067e04    ; 042c8: s_and_b32 s6, s4, exec_lo
    dd 0xbfa2059d    ; 042cc: s_cbranch_scc1 1437
    dd 0x8b067e03    ; 042d0: s_and_b32 s6, s3, exec_lo
    dd 0xbfa205a6    ; 042d4: s_cbranch_scc1 1446
    dd 0x8b067e02    ; 042d8: s_and_b32 s6, s2, exec_lo
    dd 0xbfa10008    ; 042dc: s_cbranch_scc0 8
    dd 0x5018090c    ; 042e0: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 042e4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 042e8: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 042ec: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 042f0: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 042fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a201e90    ; 04300: v_add_nc_u32_e32 v16, 16, v15
    dd 0xbfc60000    ; 04304: s_wait_dscnt 0x0
    dd 0xdbfc1980, 0x0000000e    ; 04308: ds_load_b128 v[0:3], v14 offset:6528
    dd 0x8b06057e    ; 04310: s_and_b32 s6, exec_lo, s5
    dd 0xd6fa000c, 0x02022000    ; 04314: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 0431c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 04320: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10009    ; 04328: s_cbranch_scc0 9
    dd 0xbf870001    ; 0432c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 04330: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 04334: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 04338: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 0433c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 04340: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 0434c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b067e04    ; 04350: s_and_b32 s6, s4, exec_lo
    dd 0xbfa20592    ; 04354: s_cbranch_scc1 1426
    dd 0x8b067e03    ; 04358: s_and_b32 s6, s3, exec_lo
    dd 0xbfa2059b    ; 0435c: s_cbranch_scc1 1435
    dd 0x8b067e02    ; 04360: s_and_b32 s6, s2, exec_lo
    dd 0xbfa10008    ; 04364: s_cbranch_scc0 8
    dd 0x5018090c    ; 04368: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 0436c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 04370: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 04374: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 04378: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 04384: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a201e98    ; 04388: v_add_nc_u32_e32 v16, 24, v15
    dd 0xbfc60000    ; 0438c: s_wait_dscnt 0x0
    dd 0xdbfc2200, 0x0000000e    ; 04390: ds_load_b128 v[0:3], v14 offset:8704
    dd 0x8b06057e    ; 04398: s_and_b32 s6, exec_lo, s5
    dd 0xd6fa000c, 0x02022000    ; 0439c: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 043a4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 043a8: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10009    ; 043b0: s_cbranch_scc0 9
    dd 0xbf870001    ; 043b4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 043b8: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 043bc: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 043c0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 043c4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 043c8: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 043d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b067e04    ; 043d8: s_and_b32 s6, s4, exec_lo
    dd 0xbfa20587    ; 043dc: s_cbranch_scc1 1415
    dd 0x8b067e03    ; 043e0: s_and_b32 s6, s3, exec_lo
    dd 0xbfa20590    ; 043e4: s_cbranch_scc1 1424
    dd 0x8b067e02    ; 043e8: s_and_b32 s6, s2, exec_lo
    dd 0xbfa10008    ; 043ec: s_cbranch_scc0 8
    dd 0x5018090c    ; 043f0: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 043f4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 043f8: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 043fc: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 04400: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 0440c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a201ea0    ; 04410: v_add_nc_u32_e32 v16, 32, v15
    dd 0xbfc60000    ; 04414: s_wait_dscnt 0x0
    dd 0xdbfc2a80, 0x0000000e    ; 04418: ds_load_b128 v[0:3], v14 offset:10880
    dd 0x8b06057e    ; 04420: s_and_b32 s6, exec_lo, s5
    dd 0xd6fa000c, 0x02022000    ; 04424: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 0442c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 04430: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10009    ; 04438: s_cbranch_scc0 9
    dd 0xbf870001    ; 0443c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 04440: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 04444: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 04448: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 0444c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 04450: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 0445c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b067e04    ; 04460: s_and_b32 s6, s4, exec_lo
    dd 0xbfa2057c    ; 04464: s_cbranch_scc1 1404
    dd 0x8b067e03    ; 04468: s_and_b32 s6, s3, exec_lo
    dd 0xbfa20585    ; 0446c: s_cbranch_scc1 1413
    dd 0x8b067e02    ; 04470: s_and_b32 s6, s2, exec_lo
    dd 0xbfa10008    ; 04474: s_cbranch_scc0 8
    dd 0x5018090c    ; 04478: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 0447c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 04480: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 04484: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 04488: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 04494: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a201ea8    ; 04498: v_add_nc_u32_e32 v16, 40, v15
    dd 0xbfc60000    ; 0449c: s_wait_dscnt 0x0
    dd 0xdbfc3300, 0x0000000e    ; 044a0: ds_load_b128 v[0:3], v14 offset:13056
    dd 0x8b06057e    ; 044a8: s_and_b32 s6, exec_lo, s5
    dd 0xd6fa000c, 0x02022000    ; 044ac: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 044b4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 044b8: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10009    ; 044c0: s_cbranch_scc0 9
    dd 0xbf870001    ; 044c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 044c8: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 044cc: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 044d0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 044d4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 044d8: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 044e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b067e04    ; 044e8: s_and_b32 s6, s4, exec_lo
    dd 0xbfa20571    ; 044ec: s_cbranch_scc1 1393
    dd 0x8b067e03    ; 044f0: s_and_b32 s6, s3, exec_lo
    dd 0xbfa2057a    ; 044f4: s_cbranch_scc1 1402
    dd 0x8b067e02    ; 044f8: s_and_b32 s6, s2, exec_lo
    dd 0xbfa10008    ; 044fc: s_cbranch_scc0 8
    dd 0x5018090c    ; 04500: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 04504: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 04508: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 0450c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 04510: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 0451c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a1e1eb0    ; 04520: v_add_nc_u32_e32 v15, 48, v15
    dd 0xbfc60000    ; 04524: s_wait_dscnt 0x0
    dd 0xdbfc3b80, 0x0000000e    ; 04528: ds_load_b128 v[0:3], v14 offset:15232
    dd 0x8b05057e    ; 04530: s_and_b32 s5, exec_lo, s5
    dd 0xd6fa000c, 0x02021e00    ; 04534: v_mad_nc_u64_u32 v[12:13], s0, v15, 0
    dd 0xbf870001    ; 0453c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04361e01    ; 04540: v_mad_u32 v13, s1, v15, v13
    dd 0xbfa10009    ; 04548: s_cbranch_scc0 9
    dd 0xbf870001    ; 0454c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5014150c    ; 04550: v_add_nc_u64_e32 v[10:11], v[12:13], v[10:11]
    dd 0xbfc60000    ; 04554: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 04558: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 0455c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x0000000a    ; 04560: global_store_b128 v[10:11], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 0456c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b007e04    ; 04570: s_and_b32 s0, s4, exec_lo
    dd 0xbfa20566    ; 04574: s_cbranch_scc1 1382
    dd 0x8b007e03    ; 04578: s_and_b32 s0, s3, exec_lo
    dd 0xbfa2056f    ; 0457c: s_cbranch_scc1 1391
    dd 0x8b007e02    ; 04580: s_and_b32 s0, s2, exec_lo
    dd 0xbfa20578    ; 04584: s_cbranch_scc1 1400
    dd 0xbfa0057f    ; 04588: s_branch 1407
    dd 0xd60b0004, 0x0411ff01, 0x00000090    ; 0458c: v_mad_u32_u24 v4, v1, 0x90, v4
    dd 0xbe82007e    ; 04598: s_mov_b32 s2, exec_lo
    dd 0x7d980221    ; 0459c: v_cmpx_gt_u32_e32 s33, v1
    dd 0xbfa5000b    ; 045a0: s_cbranch_execz 11
    dd 0x4a0a0222    ; 045a4: v_add_nc_u32_e32 v5, s34, v1
    dd 0xbf880f9f    ; 045a8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x06000004    ; 045ac: ds_load_b128 v[6:9], v4
    dd 0xd6fa000a, 0x040a0a1c    ; 045b4: v_mad_nc_u64_u32 v[10:11], s28, v5, v[2:3]
    dd 0xbfc60000    ; 045bc: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 045c0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 045c4: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 045d0: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 045d4: s_or_b32 exec_lo, exec_lo, s2
    dd 0x380a0290    ; 045d8: v_or_b32_e32 v5, 16, v1
    dd 0xbe82007e    ; 045dc: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 045e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980a21    ; 045e4: v_cmpx_gt_u32_e32 s33, v5
    dd 0xbfa5000b    ; 045e8: s_cbranch_execz 11
    dd 0x4a0a0a22    ; 045ec: v_add_nc_u32_e32 v5, s34, v5
    dd 0xbf880f83    ; 045f0: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfc0900, 0x06000004    ; 045f4: ds_load_b128 v[6:9], v4 offset:2304
    dd 0xd6fa000a, 0x040a0a1c    ; 045fc: v_mad_nc_u64_u32 v[10:11], s28, v5, v[2:3]
    dd 0xbfc60000    ; 04604: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 04608: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 0460c: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 04618: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 0461c: s_or_b32 exec_lo, exec_lo, s2
    dd 0x380a02a0    ; 04620: v_or_b32_e32 v5, 32, v1
    dd 0xbe82007e    ; 04624: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04628: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980a21    ; 0462c: v_cmpx_gt_u32_e32 s33, v5
    dd 0xbfa5000b    ; 04630: s_cbranch_execz 11
    dd 0x4a0a0a22    ; 04634: v_add_nc_u32_e32 v5, s34, v5
    dd 0xbf880f83    ; 04638: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfc1200, 0x06000004    ; 0463c: ds_load_b128 v[6:9], v4 offset:4608
    dd 0xd6fa000a, 0x040a0a1c    ; 04644: v_mad_nc_u64_u32 v[10:11], s28, v5, v[2:3]
    dd 0xbfc60000    ; 0464c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 04650: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 04654: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 04660: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 04664: s_or_b32 exec_lo, exec_lo, s2
    dd 0x380202b0    ; 04668: v_or_b32_e32 v1, 48, v1
    dd 0xbe82007e    ; 0466c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04670: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980221    ; 04674: v_cmpx_gt_u32_e32 s33, v1
    dd 0xbfa5000b    ; 04678: s_cbranch_execz 11
    dd 0x4a020222    ; 0467c: v_add_nc_u32_e32 v1, s34, v1
    dd 0xbf880f83    ; 04680: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfc1b00, 0x04000004    ; 04684: ds_load_b128 v[4:7], v4 offset:6912
    dd 0xd6fa0002, 0x040a021c    ; 0468c: v_mad_nc_u64_u32 v[2:3], s28, v1, v[2:3]
    dd 0xbfc60000    ; 04694: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 04698: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x02000000, 0x00000002    ; 0469c: global_store_b128 v[2:3], v[4:7], off
    dd 0xbfc50000    ; 046a8: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 046ac: s_or_b32 exec_lo, exec_lo, s2
    dd 0x8982c021    ; 046b0: s_min_u32 s2, s33, 64
    dd 0xbf870009    ; 046b4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7c980002    ; 046b8: v_cmp_gt_u32_e32 vcc_lo, s2, v0
    dd 0xbe82206a    ; 046bc: s_and_saveexec_b32 s2, vcc_lo
    dd 0xbfa50531    ; 046c0: s_cbranch_execz 1329
    dd 0x38020022    ; 046c4: v_or_b32_e32 v1, s34, v0
    dd 0xbf88ff83    ; 046c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30040082    ; 046cc: v_lshlrev_b32_e32 v2, 2, v0
    dd 0xbf870002    ; 046d0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6fa0000, 0x0002021d    ; 046d4: v_mad_nc_u64_u32 v[0:1], s29, v1, s[0:1]
    dd 0xbf880f9f    ; 046dc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d82400, 0x02000002    ; 046e0: ds_load_b32 v2, v2 offset:9216
    dd 0xbfc60000    ; 046e8: s_wait_dscnt 0x0
    dd 0xee06807c, 0x01000000, 0x00000000    ; 046ec: global_store_b32 v[0:1], v2, off
    dd 0xbfb60003    ; 046f8: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 046fc: s_endpgm
    dd 0xb8440210    ; 04700: s_mulk_i32 s68, 0x210
    dd 0xaa804e3c    ; 04704: s_mul_u64 s[0:1], s[60:61], s[78:79]
    dd 0xbe930080    ; 04708: s_mov_b32 s19, 0
    dd 0x7e000000    ; 0470c: v_nop
    dd 0x7e000000    ; 04710: v_nop
    dd 0x7e000000    ; 04714: v_nop
    dd 0x160540ff, 0x00000210    ; 04718: v_mul_u32_u24_e32 v2, 0x210, v160
    dd 0x8b6a067e    ; 04720: s_and_b32 vcc_lo, exec_lo, s6
    dd 0x30020285    ; 04724: v_lshlrev_b32_e32 v1, 5, v1
    dd 0x87844404    ; 04728: s_lshl2_add_u32 s4, s4, s68
    dd 0x32060085    ; 0472c: v_lshrrev_b32_e32 v3, 5, v0
    dd 0x84808200    ; 04730: s_lshl_b64 s[0:1], s[0:1], 2
    dd 0x7f3e0280    ; 04734: v_mov_b32_e32 v159, 0
    dd 0x84828212    ; 04738: s_lshl_b64 s[2:3], s[18:19], 2
    dd 0xd6550004, 0x04060404    ; 0473c: v_add3_u32 v4, s4, v2, v1
    dd 0xa980000c    ; 04744: s_add_nc_u64 s[0:1], s[12:13], s[0:1]
    dd 0xd60b0002, 0x0679ff03, 0x00000210    ; 04748: v_mad_u32_u24 v2, v3, 0x210, v158
    dd 0xa9800200    ; 04754: s_add_nc_u64 s[0:1], s[0:1], s[2:3]
    dd 0xbf870009    ; 04758: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x50013c00    ; 0475c: v_add_nc_u64_e32 v[0:1], s[0:1], v[158:159]
    dd 0xbf880f9f    ; 04760: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00009604    ; 04764: ds_store_b128 v4, v[150:153]
    dd 0xdb7c0040, 0x00008e04    ; 0476c: ds_store_b128 v4, v[142:145] offset:64
    dd 0xdb7c0050, 0x00009204    ; 04774: ds_store_b128 v4, v[146:149] offset:80
    dd 0xdb7c0080, 0x00008604    ; 0477c: ds_store_b128 v4, v[134:137] offset:128
    dd 0xdb7c0090, 0x00008a04    ; 04784: ds_store_b128 v4, v[138:141] offset:144
    dd 0xdb7c00c0, 0x00007e04    ; 0478c: ds_store_b128 v4, v[126:129] offset:192
    dd 0xdb7c00d0, 0x00008204    ; 04794: ds_store_b128 v4, v[130:133] offset:208
    dd 0xdb7c2100, 0x00007604    ; 0479c: ds_store_b128 v4, v[118:121] offset:8448
    dd 0xdb7c2110, 0x00007a04    ; 047a4: ds_store_b128 v4, v[122:125] offset:8464
    dd 0xdb7c2140, 0x00006e04    ; 047ac: ds_store_b128 v4, v[110:113] offset:8512
    dd 0xdb7c2150, 0x00007204    ; 047b4: ds_store_b128 v4, v[114:117] offset:8528
    dd 0xdb7c2180, 0x00006604    ; 047bc: ds_store_b128 v4, v[102:105] offset:8576
    dd 0xdb7c2190, 0x00006a04    ; 047c4: ds_store_b128 v4, v[106:109] offset:8592
    dd 0xdb7c21c0, 0x00005e04    ; 047cc: ds_store_b128 v4, v[94:97] offset:8640
    dd 0xdb7c21d0, 0x00006204    ; 047d4: ds_store_b128 v4, v[98:101] offset:8656
    dd 0xdb7c0010, 0x00009a04    ; 047dc: ds_store_b128 v4, v[154:157] offset:16
    dd 0xbfc60000    ; 047e4: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 047e8: s_barrier_signal -1
    dd 0xbf94ffff    ; 047ec: s_barrier_wait 0xffff
    dd 0xbfa302c9    ; 047f0: s_cbranch_vccz 713
    dd 0xbf88ff83    ; 047f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x04000002    ; 047f8: ds_load_b128 v[4:7], v2
    dd 0xdbfc0840, 0x08000002    ; 04800: ds_load_b128 v[8:11], v2 offset:2112
    dd 0xdbfc1080, 0x0c000002    ; 04808: ds_load_b128 v[12:15], v2 offset:4224
    dd 0xdbfc18c0, 0x10000002    ; 04810: ds_load_b128 v[16:19], v2 offset:6336
    dd 0xdbfc2100, 0x14000002    ; 04818: ds_load_b128 v[20:23], v2 offset:8448
    dd 0xdbfc2940, 0x18000002    ; 04820: ds_load_b128 v[24:27], v2 offset:10560
    dd 0xdbfc3180, 0x1c000002    ; 04828: ds_load_b128 v[28:31], v2 offset:12672
    dd 0xdbfc39c0, 0x20000002    ; 04830: ds_load_b128 v[32:35], v2 offset:14784
    dd 0xdbfc4200, 0x24000002    ; 04838: ds_load_b128 v[36:39], v2 offset:16896
    dd 0xdbfc4a40, 0x28000002    ; 04840: ds_load_b128 v[40:43], v2 offset:19008
    dd 0xdbfc5280, 0x2c000002    ; 04848: ds_load_b128 v[44:47], v2 offset:21120
    dd 0xdbfc5ac0, 0x30000002    ; 04850: ds_load_b128 v[48:51], v2 offset:23232
    dd 0xdbfc6300, 0x34000002    ; 04858: ds_load_b128 v[52:55], v2 offset:25344
    dd 0xdbfc6b40, 0x38000002    ; 04860: ds_load_b128 v[56:59], v2 offset:27456
    dd 0xdbfc7380, 0x3c000002    ; 04868: ds_load_b128 v[60:63], v2 offset:29568
    dd 0xdbfc7bc0, 0x40000002    ; 04870: ds_load_b128 v[64:67], v2 offset:31680
    dd 0xcf412022, 0x00030022, 0x52540360    ; 04878: v_dual_add_nc_u32 v96, s34, v3 :: v_dual_bitop2_b32 v82, s34, v3 bitop3:0x54
    dd 0xbf88ff83    ; 04884: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870111    ; 04888: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6fa0002, 0x0202a411    ; 0488c: v_mad_nc_u64_u32 v[2:3], s17, v82, 0
    dd 0xcf410084, 0x00600088, 0x46006044    ; 04894: v_dual_add_nc_u32 v68, 4, v96 :: v_dual_add_nc_u32 v70, 8, v96
    dd 0xcf41008c, 0x00600090, 0x4a006048    ; 048a0: v_dual_add_nc_u32 v72, 12, v96 :: v_dual_add_nc_u32 v74, 16, v96
    dd 0x4a98c094    ; 048ac: v_add_nc_u32_e32 v76, 20, v96
    dd 0xbf870213    ; 048b0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6fa0044, 0x02028811    ; 048b4: v_mad_nc_u64_u32 v[68:69], s17, v68, 0
    dd 0xd6fa0046, 0x02028c11    ; 048bc: v_mad_nc_u64_u32 v[70:71], s17, v70, 0
    dd 0xbf870004    ; 048c4: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6fa0048, 0x02029011    ; 048c8: v_mad_nc_u64_u32 v[72:73], s17, v72, 0
    dd 0xd6fa004a, 0x02029411    ; 048d0: v_mad_nc_u64_u32 v[74:75], s17, v74, 0
    dd 0xd6fa004c, 0x02029811    ; 048d8: v_mad_nc_u64_u32 v[76:77], s17, v76, 0
    dd 0xd6520002, 0x04010502    ; 048e0: v_lshl_add_u64 v[2:3], v[2:3], 2, v[0:1]
    dd 0xcf410098, 0x0060009c, 0x5000604e    ; 048e8: v_dual_add_nc_u32 v78, 24, v96 :: v_dual_add_nc_u32 v80, 28, v96
    dd 0xd6520044, 0x04010544    ; 048f4: v_lshl_add_u64 v[68:69], v[68:69], 2, v[0:1]
    dd 0xd6520046, 0x04010546    ; 048fc: v_lshl_add_u64 v[70:71], v[70:71], 2, v[0:1]
    dd 0xd6520048, 0x04010548    ; 04904: v_lshl_add_u64 v[72:73], v[72:73], 2, v[0:1]
    dd 0xbf870004    ; 0490c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6fa004e, 0x02029c11    ; 04910: v_mad_nc_u64_u32 v[78:79], s17, v78, 0
    dd 0xd6fa0050, 0x0202a011    ; 04918: v_mad_nc_u64_u32 v[80:81], s17, v80, 0
    dd 0xd652004a, 0x0401054a    ; 04920: v_lshl_add_u64 v[74:75], v[74:75], 2, v[0:1]
    dd 0xd652004c, 0x0401054c    ; 04928: v_lshl_add_u64 v[76:77], v[76:77], 2, v[0:1]
    dd 0xbfc6000f    ; 04930: s_wait_dscnt 0xf
    dd 0xbf888f9f    ; 04934: s_wait_alu depctr_va_vdst(8)
    dd 0xee07407c, 0x02000000, 0x00000002    ; 04938: global_store_b128 v[2:3], v[4:7], off
    dd 0xbfc6000e    ; 04944: s_wait_dscnt 0xe
    dd 0xbf886f9f    ; 04948: s_wait_alu depctr_va_vdst(6)
    dd 0xee07407c, 0x04000000, 0x00000044    ; 0494c: global_store_b128 v[68:69], v[8:11], off
    dd 0xbfc6000d    ; 04958: s_wait_dscnt 0xd
    dd 0xbf885f9f    ; 0495c: s_wait_alu depctr_va_vdst(5)
    dd 0xee07407c, 0x06000000, 0x00000046    ; 04960: global_store_b128 v[70:71], v[12:15], off
    dd 0xbfc6000c    ; 0496c: s_wait_dscnt 0xc
    dd 0xbf884f9f    ; 04970: s_wait_alu depctr_va_vdst(4)
    dd 0xee07407c, 0x08000000, 0x00000048    ; 04974: global_store_b128 v[72:73], v[16:19], off
    dd 0xd652004e, 0x0401054e    ; 04980: v_lshl_add_u64 v[78:79], v[78:79], 2, v[0:1]
    dd 0xd6520050, 0x04010550    ; 04988: v_lshl_add_u64 v[80:81], v[80:81], 2, v[0:1]
    dd 0xbfc6000b    ; 04990: s_wait_dscnt 0xb
    dd 0xbf883f9f    ; 04994: s_wait_alu depctr_va_vdst(3)
    dd 0xee07407c, 0x0a000000, 0x0000004a    ; 04998: global_store_b128 v[74:75], v[20:23], off
    dd 0xbfc6000a    ; 049a4: s_wait_dscnt 0xa
    dd 0xbf882f9f    ; 049a8: s_wait_alu depctr_va_vdst(2)
    dd 0xee07407c, 0x0c000000, 0x0000004c    ; 049ac: global_store_b128 v[76:77], v[24:27], off
    dd 0x38a4a4a0    ; 049b8: v_or_b32_e32 v82, 32, v82
    dd 0xbfc60009    ; 049bc: s_wait_dscnt 0x9
    dd 0xbf882f9f    ; 049c0: s_wait_alu depctr_va_vdst(2)
    dd 0xee07407c, 0x0e000000, 0x0000004e    ; 049c4: global_store_b128 v[78:79], v[28:31], off
    dd 0xbfc60008    ; 049d0: s_wait_dscnt 0x8
    dd 0xbf881f9f    ; 049d4: s_wait_alu depctr_va_vdst(1)
    dd 0xee07407c, 0x10000000, 0x00000050    ; 049d8: global_store_b128 v[80:81], v[32:35], off
    dd 0xcf4100a4, 0x006000a8, 0x56006054    ; 049e4: v_dual_add_nc_u32 v84, 36, v96 :: v_dual_add_nc_u32 v86, 40, v96
    dd 0xd6fa0052, 0x0202a411    ; 049f0: v_mad_nc_u64_u32 v[82:83], s17, v82, 0
    dd 0xcf4100ac, 0x006000b0, 0x5a006058    ; 049f8: v_dual_add_nc_u32 v88, 44, v96 :: v_dual_add_nc_u32 v90, 48, v96
    dd 0xbf870213    ; 04a04: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6fa0054, 0x0202a811    ; 04a08: v_mad_nc_u64_u32 v[84:85], s17, v84, 0
    dd 0xd6fa0056, 0x0202ac11    ; 04a10: v_mad_nc_u64_u32 v[86:87], s17, v86, 0
    dd 0x4ab8c0b4    ; 04a18: v_add_nc_u32_e32 v92, 52, v96
    dd 0xbf870004    ; 04a1c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6fa0058, 0x0202b011    ; 04a20: v_mad_nc_u64_u32 v[88:89], s17, v88, 0
    dd 0xd6fa005a, 0x0202b411    ; 04a28: v_mad_nc_u64_u32 v[90:91], s17, v90, 0
    dd 0xd6520052, 0x04010552    ; 04a30: v_lshl_add_u64 v[82:83], v[82:83], 2, v[0:1]
    dd 0x4abcc0b8    ; 04a38: v_add_nc_u32_e32 v94, 56, v96
    dd 0xd6fa005c, 0x0202b811    ; 04a3c: v_mad_nc_u64_u32 v[92:93], s17, v92, 0
    dd 0xd6520054, 0x04010554    ; 04a44: v_lshl_add_u64 v[84:85], v[84:85], 2, v[0:1]
    dd 0xd6520056, 0x04010556    ; 04a4c: v_lshl_add_u64 v[86:87], v[86:87], 2, v[0:1]
    dd 0xbfc60007    ; 04a54: s_wait_dscnt 0x7
    dd 0xbf884f9f    ; 04a58: s_wait_alu depctr_va_vdst(4)
    dd 0xee07407c, 0x12000000, 0x00000052    ; 04a5c: global_store_b128 v[82:83], v[36:39], off
    dd 0xd6fa005e, 0x0202bc11    ; 04a68: v_mad_nc_u64_u32 v[94:95], s17, v94, 0
    dd 0xd6520058, 0x04010558    ; 04a70: v_lshl_add_u64 v[88:89], v[88:89], 2, v[0:1]
    dd 0xd652005a, 0x0401055a    ; 04a78: v_lshl_add_u64 v[90:91], v[90:91], 2, v[0:1]
    dd 0xbfc60006    ; 04a80: s_wait_dscnt 0x6
    dd 0xbf884f9f    ; 04a84: s_wait_alu depctr_va_vdst(4)
    dd 0xee07407c, 0x14000000, 0x00000054    ; 04a88: global_store_b128 v[84:85], v[40:43], off
    dd 0xd652005c, 0x0401055c    ; 04a94: v_lshl_add_u64 v[92:93], v[92:93], 2, v[0:1]
    dd 0xbfc60005    ; 04a9c: s_wait_dscnt 0x5
    dd 0xbf884f9f    ; 04aa0: s_wait_alu depctr_va_vdst(4)
    dd 0xee07407c, 0x16000000, 0x00000056    ; 04aa4: global_store_b128 v[86:87], v[44:47], off
    dd 0xbfc60004    ; 04ab0: s_wait_dscnt 0x4
    dd 0xbf882f9f    ; 04ab4: s_wait_alu depctr_va_vdst(2)
    dd 0xee07407c, 0x18000000, 0x00000058    ; 04ab8: global_store_b128 v[88:89], v[48:51], off
    dd 0xbfc60003    ; 04ac4: s_wait_dscnt 0x3
    dd 0xbf881f9f    ; 04ac8: s_wait_alu depctr_va_vdst(1)
    dd 0xee07407c, 0x1a000000, 0x0000005a    ; 04acc: global_store_b128 v[90:91], v[52:55], off
    dd 0xd652005e, 0x0401055e    ; 04ad8: v_lshl_add_u64 v[94:95], v[94:95], 2, v[0:1]
    dd 0xbfc60002    ; 04ae0: s_wait_dscnt 0x2
    dd 0xbf881f9f    ; 04ae4: s_wait_alu depctr_va_vdst(1)
    dd 0xee07407c, 0x1c000000, 0x0000005c    ; 04ae8: global_store_b128 v[92:93], v[56:59], off
    dd 0x4ac0c0bc    ; 04af4: v_add_nc_u32_e32 v96, 60, v96
    dd 0xbfc60001    ; 04af8: s_wait_dscnt 0x1
    dd 0xbf881f9f    ; 04afc: s_wait_alu depctr_va_vdst(1)
    dd 0xee07407c, 0x1e000000, 0x0000005e    ; 04b00: global_store_b128 v[94:95], v[60:63], off
    dd 0xd6fa0060, 0x0202c011    ; 04b0c: v_mad_nc_u64_u32 v[96:97], s17, v96, 0
    dd 0xbf870001    ; 04b14: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520000, 0x04010560    ; 04b18: v_lshl_add_u64 v[0:1], v[96:97], 2, v[0:1]
    dd 0xbfc60000    ; 04b20: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 04b24: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x20000000, 0x00000000    ; 04b28: global_store_b128 v[0:1], v[64:67], off
    dd 0xbfb60003    ; 04b34: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 04b38: s_endpgm
    dd 0xd60b0002, 0x0409ff04, 0x00000110    ; 04b3c: v_mad_u32_u24 v2, v4, 0x110, v2
    dd 0xbe80007e    ; 04b48: s_mov_b32 s0, exec_lo
    dd 0x7d980821    ; 04b4c: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000e    ; 04b50: s_cbranch_execz 14
    dd 0x38060822    ; 04b54: v_or_b32_e32 v3, s34, v4
    dd 0xbf882f83    ; 04b58: s_wait_alu depctr_va_vdst(2) depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x06000002    ; 04b5c: ds_load_b128 v[6:9], v2
    dd 0xd6fa000a, 0x02020611    ; 04b64: v_mad_nc_u64_u32 v[10:11], s17, v3, 0
    dd 0xbf870001    ; 04b6c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0401030a    ; 04b70: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xbfc60000    ; 04b78: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 04b7c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 04b80: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 04b8c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04b90: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060888    ; 04b94: v_or_b32_e32 v3, 8, v4
    dd 0xbe80007e    ; 04b98: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 04b9c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 04ba0: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000e    ; 04ba4: s_cbranch_execz 14
    dd 0x4a060622    ; 04ba8: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf884f83    ; 04bac: s_wait_alu depctr_va_vdst(4) depctr_vm_vsrc(0)
    dd 0xdbfc0880, 0x06000002    ; 04bb0: ds_load_b128 v[6:9], v2 offset:2176
    dd 0xd6fa000a, 0x02020611    ; 04bb8: v_mad_nc_u64_u32 v[10:11], s17, v3, 0
    dd 0xbf870001    ; 04bc0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0401030a    ; 04bc4: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xbfc60000    ; 04bcc: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 04bd0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 04bd4: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 04be0: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04be4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060890    ; 04be8: v_or_b32_e32 v3, 16, v4
    dd 0xbe80007e    ; 04bec: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 04bf0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 04bf4: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000e    ; 04bf8: s_cbranch_execz 14
    dd 0x4a060622    ; 04bfc: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf886f83    ; 04c00: s_wait_alu depctr_va_vdst(6) depctr_vm_vsrc(0)
    dd 0xdbfc1100, 0x06000002    ; 04c04: ds_load_b128 v[6:9], v2 offset:4352
    dd 0xd6fa000a, 0x02020611    ; 04c0c: v_mad_nc_u64_u32 v[10:11], s17, v3, 0
    dd 0xbf870001    ; 04c14: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0401030a    ; 04c18: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xbfc60000    ; 04c20: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 04c24: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 04c28: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 04c34: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04c38: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060898    ; 04c3c: v_or_b32_e32 v3, 24, v4
    dd 0xbe80007e    ; 04c40: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 04c44: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 04c48: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000e    ; 04c4c: s_cbranch_execz 14
    dd 0x4a060622    ; 04c50: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf888f83    ; 04c54: s_wait_alu depctr_va_vdst(8) depctr_vm_vsrc(0)
    dd 0xdbfc1980, 0x06000002    ; 04c58: ds_load_b128 v[6:9], v2 offset:6528
    dd 0xd6fa000a, 0x02020611    ; 04c60: v_mad_nc_u64_u32 v[10:11], s17, v3, 0
    dd 0xbf870001    ; 04c68: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0401030a    ; 04c6c: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xbfc60000    ; 04c74: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 04c78: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 04c7c: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 04c88: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04c8c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380608a0    ; 04c90: v_or_b32_e32 v3, 32, v4
    dd 0xbe80007e    ; 04c94: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 04c98: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 04c9c: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000e    ; 04ca0: s_cbranch_execz 14
    dd 0x4a060622    ; 04ca4: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf88af83    ; 04ca8: s_wait_alu depctr_va_vdst(10) depctr_vm_vsrc(0)
    dd 0xdbfc2200, 0x06000002    ; 04cac: ds_load_b128 v[6:9], v2 offset:8704
    dd 0xd6fa000a, 0x02020611    ; 04cb4: v_mad_nc_u64_u32 v[10:11], s17, v3, 0
    dd 0xbf870001    ; 04cbc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0401030a    ; 04cc0: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xbfc60000    ; 04cc8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 04ccc: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 04cd0: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 04cdc: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04ce0: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380608a8    ; 04ce4: v_or_b32_e32 v3, 40, v4
    dd 0xbe80007e    ; 04ce8: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 04cec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 04cf0: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000e    ; 04cf4: s_cbranch_execz 14
    dd 0x4a060622    ; 04cf8: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf88cf83    ; 04cfc: s_wait_alu depctr_va_vdst(12) depctr_vm_vsrc(0)
    dd 0xdbfc2a80, 0x06000002    ; 04d00: ds_load_b128 v[6:9], v2 offset:10880
    dd 0xd6fa000a, 0x02020611    ; 04d08: v_mad_nc_u64_u32 v[10:11], s17, v3, 0
    dd 0xbf870001    ; 04d10: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0401030a    ; 04d14: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xbfc60000    ; 04d1c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 04d20: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 04d24: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 04d30: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04d34: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380608b0    ; 04d38: v_or_b32_e32 v3, 48, v4
    dd 0xbe80007e    ; 04d3c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 04d40: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 04d44: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000e    ; 04d48: s_cbranch_execz 14
    dd 0x4a060622    ; 04d4c: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf88ef83    ; 04d50: s_wait_alu depctr_va_vdst(14) depctr_vm_vsrc(0)
    dd 0xdbfc3300, 0x06000002    ; 04d54: ds_load_b128 v[6:9], v2 offset:13056
    dd 0xd6fa000a, 0x02020611    ; 04d5c: v_mad_nc_u64_u32 v[10:11], s17, v3, 0
    dd 0xbf870001    ; 04d64: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0401030a    ; 04d68: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xbfc60000    ; 04d70: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 04d74: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 04d78: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 04d84: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 04d88: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380608b8    ; 04d8c: v_or_b32_e32 v3, 56, v4
    dd 0xbe80007e    ; 04d90: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 04d94: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 04d98: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5037a    ; 04d9c: s_cbranch_execz 890
    dd 0xbf88ff83    ; 04da0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0c0622    ; 04da4: v_add_nc_u32_e32 v6, s34, v3
    dd 0xbf880f9f    ; 04da8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc3b80, 0x02000002    ; 04dac: ds_load_b128 v[2:5], v2 offset:15232
    dd 0xd6fa0006, 0x02020c11    ; 04db4: v_mad_nc_u64_u32 v[6:7], s17, v6, 0
    dd 0xbf870001    ; 04dbc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520000, 0x04010306    ; 04dc0: v_lshl_add_u64 v[0:1], v[6:7], 1, v[0:1]
    dd 0xbfc60000    ; 04dc8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 04dcc: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x00000000    ; 04dd0: global_store_b128 v[0:1], v[2:5], off
    dd 0xbfb60003    ; 04ddc: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 04de0: s_endpgm
    dd 0xbe86007e    ; 04de4: s_mov_b32 s6, exec_lo
    dd 0x7d981e21    ; 04de8: v_cmpx_gt_u32_e32 s33, v15
    dd 0xbfa50023    ; 04dec: s_cbranch_execz 35
    dd 0x38201e22    ; 04df0: v_or_b32_e32 v16, s34, v15
    dd 0xbf880f9f    ; 04df4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x0000000e    ; 04df8: ds_load_b128 v[0:3], v14
    dd 0x8b077e05    ; 04e00: s_and_b32 s7, s5, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 04e04: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 04e0c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 04e10: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10009    ; 04e18: s_cbranch_scc0 9
    dd 0xbf870001    ; 04e1c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 04e20: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 04e24: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 04e28: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 04e2c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 04e30: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 04e3c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b077e04    ; 04e40: s_and_b32 s7, s4, exec_lo
    dd 0xbfa20352    ; 04e44: s_cbranch_scc1 850
    dd 0x8b077e03    ; 04e48: s_and_b32 s7, s3, exec_lo
    dd 0xbfa2035b    ; 04e4c: s_cbranch_scc1 859
    dd 0x8b077e02    ; 04e50: s_and_b32 s7, s2, exec_lo
    dd 0xbfa10008    ; 04e54: s_cbranch_scc0 8
    dd 0x5018090c    ; 04e58: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 04e5c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 04e60: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 04e64: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 04e68: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 04e74: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbfc50000    ; 04e78: s_wait_xcnt 0x0
    dd 0x8c7e067e    ; 04e7c: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc60000    ; 04e80: s_wait_dscnt 0x0
    dd 0x38001e88    ; 04e84: v_or_b32_e32 v0, 8, v15
    dd 0xbe86007e    ; 04e88: s_mov_b32 s6, exec_lo
    dd 0xbf870001    ; 04e8c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 04e90: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa50023    ; 04e94: s_cbranch_execz 35
    dd 0x4a200022    ; 04e98: v_add_nc_u32_e32 v16, s34, v0
    dd 0xbf880f9f    ; 04e9c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0880, 0x0000000e    ; 04ea0: ds_load_b128 v[0:3], v14 offset:2176
    dd 0x8b077e05    ; 04ea8: s_and_b32 s7, s5, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 04eac: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 04eb4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 04eb8: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10009    ; 04ec0: s_cbranch_scc0 9
    dd 0xbf870001    ; 04ec4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 04ec8: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 04ecc: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 04ed0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 04ed4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 04ed8: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 04ee4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b077e04    ; 04ee8: s_and_b32 s7, s4, exec_lo
    dd 0xbfa2033f    ; 04eec: s_cbranch_scc1 831
    dd 0x8b077e03    ; 04ef0: s_and_b32 s7, s3, exec_lo
    dd 0xbfa20348    ; 04ef4: s_cbranch_scc1 840
    dd 0x8b077e02    ; 04ef8: s_and_b32 s7, s2, exec_lo
    dd 0xbfa10008    ; 04efc: s_cbranch_scc0 8
    dd 0x5018090c    ; 04f00: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 04f04: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 04f08: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 04f0c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 04f10: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 04f1c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbfc50000    ; 04f20: s_wait_xcnt 0x0
    dd 0x8c7e067e    ; 04f24: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc60000    ; 04f28: s_wait_dscnt 0x0
    dd 0x38001e90    ; 04f2c: v_or_b32_e32 v0, 16, v15
    dd 0xbe86007e    ; 04f30: s_mov_b32 s6, exec_lo
    dd 0xbf870001    ; 04f34: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 04f38: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa50023    ; 04f3c: s_cbranch_execz 35
    dd 0x4a200022    ; 04f40: v_add_nc_u32_e32 v16, s34, v0
    dd 0xbf880f9f    ; 04f44: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1100, 0x0000000e    ; 04f48: ds_load_b128 v[0:3], v14 offset:4352
    dd 0x8b077e05    ; 04f50: s_and_b32 s7, s5, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 04f54: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 04f5c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 04f60: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10009    ; 04f68: s_cbranch_scc0 9
    dd 0xbf870001    ; 04f6c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 04f70: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 04f74: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 04f78: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 04f7c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 04f80: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 04f8c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b077e04    ; 04f90: s_and_b32 s7, s4, exec_lo
    dd 0xbfa2032c    ; 04f94: s_cbranch_scc1 812
    dd 0x8b077e03    ; 04f98: s_and_b32 s7, s3, exec_lo
    dd 0xbfa20335    ; 04f9c: s_cbranch_scc1 821
    dd 0x8b077e02    ; 04fa0: s_and_b32 s7, s2, exec_lo
    dd 0xbfa10008    ; 04fa4: s_cbranch_scc0 8
    dd 0x5018090c    ; 04fa8: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 04fac: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 04fb0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 04fb4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 04fb8: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 04fc4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbfc50000    ; 04fc8: s_wait_xcnt 0x0
    dd 0x8c7e067e    ; 04fcc: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc60000    ; 04fd0: s_wait_dscnt 0x0
    dd 0x38001e98    ; 04fd4: v_or_b32_e32 v0, 24, v15
    dd 0xbe86007e    ; 04fd8: s_mov_b32 s6, exec_lo
    dd 0xbf870001    ; 04fdc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 04fe0: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa50023    ; 04fe4: s_cbranch_execz 35
    dd 0x4a200022    ; 04fe8: v_add_nc_u32_e32 v16, s34, v0
    dd 0xbf880f9f    ; 04fec: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1980, 0x0000000e    ; 04ff0: ds_load_b128 v[0:3], v14 offset:6528
    dd 0x8b077e05    ; 04ff8: s_and_b32 s7, s5, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 04ffc: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 05004: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 05008: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10009    ; 05010: s_cbranch_scc0 9
    dd 0xbf870001    ; 05014: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 05018: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 0501c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05020: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05024: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05028: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05034: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b077e04    ; 05038: s_and_b32 s7, s4, exec_lo
    dd 0xbfa20319    ; 0503c: s_cbranch_scc1 793
    dd 0x8b077e03    ; 05040: s_and_b32 s7, s3, exec_lo
    dd 0xbfa20322    ; 05044: s_cbranch_scc1 802
    dd 0x8b077e02    ; 05048: s_and_b32 s7, s2, exec_lo
    dd 0xbfa10008    ; 0504c: s_cbranch_scc0 8
    dd 0x5018090c    ; 05050: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 05054: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05058: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 0505c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 05060: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 0506c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbfc50000    ; 05070: s_wait_xcnt 0x0
    dd 0x8c7e067e    ; 05074: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc60000    ; 05078: s_wait_dscnt 0x0
    dd 0x38001ea0    ; 0507c: v_or_b32_e32 v0, 32, v15
    dd 0xbe86007e    ; 05080: s_mov_b32 s6, exec_lo
    dd 0xbf870001    ; 05084: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 05088: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa50023    ; 0508c: s_cbranch_execz 35
    dd 0x4a200022    ; 05090: v_add_nc_u32_e32 v16, s34, v0
    dd 0xbf880f9f    ; 05094: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2200, 0x0000000e    ; 05098: ds_load_b128 v[0:3], v14 offset:8704
    dd 0x8b077e05    ; 050a0: s_and_b32 s7, s5, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 050a4: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 050ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 050b0: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10009    ; 050b8: s_cbranch_scc0 9
    dd 0xbf870001    ; 050bc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 050c0: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 050c4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 050c8: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 050cc: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 050d0: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 050dc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b077e04    ; 050e0: s_and_b32 s7, s4, exec_lo
    dd 0xbfa20306    ; 050e4: s_cbranch_scc1 774
    dd 0x8b077e03    ; 050e8: s_and_b32 s7, s3, exec_lo
    dd 0xbfa2030f    ; 050ec: s_cbranch_scc1 783
    dd 0x8b077e02    ; 050f0: s_and_b32 s7, s2, exec_lo
    dd 0xbfa10008    ; 050f4: s_cbranch_scc0 8
    dd 0x5018090c    ; 050f8: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 050fc: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05100: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05104: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 05108: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05114: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbfc50000    ; 05118: s_wait_xcnt 0x0
    dd 0x8c7e067e    ; 0511c: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc60000    ; 05120: s_wait_dscnt 0x0
    dd 0x38001ea8    ; 05124: v_or_b32_e32 v0, 40, v15
    dd 0xbe86007e    ; 05128: s_mov_b32 s6, exec_lo
    dd 0xbf870001    ; 0512c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 05130: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa50023    ; 05134: s_cbranch_execz 35
    dd 0x4a200022    ; 05138: v_add_nc_u32_e32 v16, s34, v0
    dd 0xbf880f9f    ; 0513c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2a80, 0x0000000e    ; 05140: ds_load_b128 v[0:3], v14 offset:10880
    dd 0x8b077e05    ; 05148: s_and_b32 s7, s5, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 0514c: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 05154: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 05158: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10009    ; 05160: s_cbranch_scc0 9
    dd 0xbf870001    ; 05164: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 05168: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 0516c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05170: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05174: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05178: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05184: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b077e04    ; 05188: s_and_b32 s7, s4, exec_lo
    dd 0xbfa202f3    ; 0518c: s_cbranch_scc1 755
    dd 0x8b077e03    ; 05190: s_and_b32 s7, s3, exec_lo
    dd 0xbfa202fc    ; 05194: s_cbranch_scc1 764
    dd 0x8b077e02    ; 05198: s_and_b32 s7, s2, exec_lo
    dd 0xbfa10008    ; 0519c: s_cbranch_scc0 8
    dd 0x5018090c    ; 051a0: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 051a4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 051a8: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 051ac: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 051b0: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 051bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbfc50000    ; 051c0: s_wait_xcnt 0x0
    dd 0x8c7e067e    ; 051c4: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc60000    ; 051c8: s_wait_dscnt 0x0
    dd 0x38001eb0    ; 051cc: v_or_b32_e32 v0, 48, v15
    dd 0xbe86007e    ; 051d0: s_mov_b32 s6, exec_lo
    dd 0xbf870001    ; 051d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 051d8: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa50023    ; 051dc: s_cbranch_execz 35
    dd 0x4a200022    ; 051e0: v_add_nc_u32_e32 v16, s34, v0
    dd 0xbf880f9f    ; 051e4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc3300, 0x0000000e    ; 051e8: ds_load_b128 v[0:3], v14 offset:13056
    dd 0x8b077e05    ; 051f0: s_and_b32 s7, s5, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 051f4: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 051fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 05200: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10009    ; 05208: s_cbranch_scc0 9
    dd 0xbf870001    ; 0520c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 05210: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 05214: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05218: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 0521c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05220: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 0522c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b077e04    ; 05230: s_and_b32 s7, s4, exec_lo
    dd 0xbfa202e0    ; 05234: s_cbranch_scc1 736
    dd 0x8b077e03    ; 05238: s_and_b32 s7, s3, exec_lo
    dd 0xbfa202e9    ; 0523c: s_cbranch_scc1 745
    dd 0x8b077e02    ; 05240: s_and_b32 s7, s2, exec_lo
    dd 0xbfa10008    ; 05244: s_cbranch_scc0 8
    dd 0x5018090c    ; 05248: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 0524c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05250: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05254: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 05258: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05264: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbfc50000    ; 05268: s_wait_xcnt 0x0
    dd 0x8c7e067e    ; 0526c: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc60000    ; 05270: s_wait_dscnt 0x0
    dd 0x38001eb8    ; 05274: v_or_b32_e32 v0, 56, v15
    dd 0xbe86007e    ; 05278: s_mov_b32 s6, exec_lo
    dd 0xbf870001    ; 0527c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 05280: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa50240    ; 05284: s_cbranch_execz 576
    dd 0x4a1e0022    ; 05288: v_add_nc_u32_e32 v15, s34, v0
    dd 0xbf880f9f    ; 0528c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc3b80, 0x0000000e    ; 05290: ds_load_b128 v[0:3], v14 offset:15232
    dd 0x8b057e05    ; 05298: s_and_b32 s5, s5, exec_lo
    dd 0xd6fa000c, 0x02021e00    ; 0529c: v_mad_nc_u64_u32 v[12:13], s0, v15, 0
    dd 0xbf870001    ; 052a4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04361e01    ; 052a8: v_mad_u32 v13, s1, v15, v13
    dd 0xbfa10009    ; 052b0: s_cbranch_scc0 9
    dd 0xbf870001    ; 052b4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5014150c    ; 052b8: v_add_nc_u64_e32 v[10:11], v[12:13], v[10:11]
    dd 0xbfc60000    ; 052bc: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 052c0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 052c4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x0000000a    ; 052c8: global_store_b128 v[10:11], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 052d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b007e04    ; 052d8: s_and_b32 s0, s4, exec_lo
    dd 0xbfa202cd    ; 052dc: s_cbranch_scc1 717
    dd 0x8b007e03    ; 052e0: s_and_b32 s0, s3, exec_lo
    dd 0xbfa202d6    ; 052e4: s_cbranch_scc1 726
    dd 0x8b007e02    ; 052e8: s_and_b32 s0, s2, exec_lo
    dd 0xbfa10008    ; 052ec: s_cbranch_scc0 8
    dd 0x5008090c    ; 052f0: v_add_nc_u64_e32 v[4:5], v[12:13], v[4:5]
    dd 0xbfc60000    ; 052f4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 052f8: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 052fc: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000004    ; 05300: global_store_b128 v[4:5], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 0530c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbfc50000    ; 05310: s_wait_xcnt 0x0
    dd 0xbfb00000    ; 05314: s_endpgm
    dd 0xbe80007e    ; 05318: s_mov_b32 s0, exec_lo
    dd 0x7d980621    ; 0531c: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000e    ; 05320: s_cbranch_execz 14
    dd 0x38100622    ; 05324: v_or_b32_e32 v8, s34, v3
    dd 0xbf88ff83    ; 05328: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x04000002    ; 0532c: ds_load_b128 v[4:7], v2
    dd 0xd6fa0008, 0x02021011    ; 05334: v_mad_nc_u64_u32 v[8:9], s17, v8, 0
    dd 0xbf870001    ; 0533c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520008, 0x04010508    ; 05340: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 05348: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 0534c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x02000000, 0x00000008    ; 05350: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 0535c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05360: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf88ff83    ; 05364: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38080684    ; 05368: v_or_b32_e32 v4, 4, v3
    dd 0xbe80007e    ; 0536c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 05370: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 05374: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000e    ; 05378: s_cbranch_execz 14
    dd 0x38100822    ; 0537c: v_or_b32_e32 v8, s34, v4
    dd 0xbf880f9f    ; 05380: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0840, 0x04000002    ; 05384: ds_load_b128 v[4:7], v2 offset:2112
    dd 0xd6fa0008, 0x02021011    ; 0538c: v_mad_nc_u64_u32 v[8:9], s17, v8, 0
    dd 0xbf870001    ; 05394: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520008, 0x04010508    ; 05398: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 053a0: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 053a4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x02000000, 0x00000008    ; 053a8: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 053b4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 053b8: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf88ff83    ; 053bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38080688    ; 053c0: v_or_b32_e32 v4, 8, v3
    dd 0xbe80007e    ; 053c4: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 053c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 053cc: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000e    ; 053d0: s_cbranch_execz 14
    dd 0x38100822    ; 053d4: v_or_b32_e32 v8, s34, v4
    dd 0xbf880f9f    ; 053d8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1080, 0x04000002    ; 053dc: ds_load_b128 v[4:7], v2 offset:4224
    dd 0xd6fa0008, 0x02021011    ; 053e4: v_mad_nc_u64_u32 v[8:9], s17, v8, 0
    dd 0xbf870001    ; 053ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520008, 0x04010508    ; 053f0: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 053f8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 053fc: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x02000000, 0x00000008    ; 05400: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 0540c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05410: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf88ff83    ; 05414: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3808068c    ; 05418: v_or_b32_e32 v4, 12, v3
    dd 0xbe80007e    ; 0541c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 05420: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 05424: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000e    ; 05428: s_cbranch_execz 14
    dd 0x38100822    ; 0542c: v_or_b32_e32 v8, s34, v4
    dd 0xbf880f9f    ; 05430: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc18c0, 0x04000002    ; 05434: ds_load_b128 v[4:7], v2 offset:6336
    dd 0xd6fa0008, 0x02021011    ; 0543c: v_mad_nc_u64_u32 v[8:9], s17, v8, 0
    dd 0xbf870001    ; 05444: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520008, 0x04010508    ; 05448: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 05450: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05454: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x02000000, 0x00000008    ; 05458: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 05464: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05468: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf88ff83    ; 0546c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38080690    ; 05470: v_or_b32_e32 v4, 16, v3
    dd 0xbe80007e    ; 05474: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 05478: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 0547c: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000e    ; 05480: s_cbranch_execz 14
    dd 0x38100822    ; 05484: v_or_b32_e32 v8, s34, v4
    dd 0xbf880f9f    ; 05488: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2100, 0x04000002    ; 0548c: ds_load_b128 v[4:7], v2 offset:8448
    dd 0xd6fa0008, 0x02021011    ; 05494: v_mad_nc_u64_u32 v[8:9], s17, v8, 0
    dd 0xbf870001    ; 0549c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520008, 0x04010508    ; 054a0: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 054a8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 054ac: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x02000000, 0x00000008    ; 054b0: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 054bc: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 054c0: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf88ff83    ; 054c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38080694    ; 054c8: v_or_b32_e32 v4, 20, v3
    dd 0xbe80007e    ; 054cc: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 054d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 054d4: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000e    ; 054d8: s_cbranch_execz 14
    dd 0x38100822    ; 054dc: v_or_b32_e32 v8, s34, v4
    dd 0xbf880f9f    ; 054e0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2940, 0x04000002    ; 054e4: ds_load_b128 v[4:7], v2 offset:10560
    dd 0xd6fa0008, 0x02021011    ; 054ec: v_mad_nc_u64_u32 v[8:9], s17, v8, 0
    dd 0xbf870001    ; 054f4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520008, 0x04010508    ; 054f8: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 05500: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05504: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x02000000, 0x00000008    ; 05508: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 05514: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05518: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf88ff83    ; 0551c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38080698    ; 05520: v_or_b32_e32 v4, 24, v3
    dd 0xbe80007e    ; 05524: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 05528: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 0552c: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000e    ; 05530: s_cbranch_execz 14
    dd 0x38100822    ; 05534: v_or_b32_e32 v8, s34, v4
    dd 0xbf880f9f    ; 05538: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc3180, 0x04000002    ; 0553c: ds_load_b128 v[4:7], v2 offset:12672
    dd 0xd6fa0008, 0x02021011    ; 05544: v_mad_nc_u64_u32 v[8:9], s17, v8, 0
    dd 0xbf870001    ; 0554c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520008, 0x04010508    ; 05550: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 05558: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 0555c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x02000000, 0x00000008    ; 05560: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 0556c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05570: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf88ff83    ; 05574: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3808069c    ; 05578: v_or_b32_e32 v4, 28, v3
    dd 0xbe80007e    ; 0557c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 05580: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 05584: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000e    ; 05588: s_cbranch_execz 14
    dd 0x38100822    ; 0558c: v_or_b32_e32 v8, s34, v4
    dd 0xbf880f9f    ; 05590: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc39c0, 0x04000002    ; 05594: ds_load_b128 v[4:7], v2 offset:14784
    dd 0xd6fa0008, 0x02021011    ; 0559c: v_mad_nc_u64_u32 v[8:9], s17, v8, 0
    dd 0xbf870001    ; 055a4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520008, 0x04010508    ; 055a8: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 055b0: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 055b4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x02000000, 0x00000008    ; 055b8: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 055c4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 055c8: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf88ff83    ; 055cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380806a0    ; 055d0: v_or_b32_e32 v4, 32, v3
    dd 0xbe80007e    ; 055d4: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 055d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 055dc: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000e    ; 055e0: s_cbranch_execz 14
    dd 0x38100822    ; 055e4: v_or_b32_e32 v8, s34, v4
    dd 0xbf880f9f    ; 055e8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc4200, 0x04000002    ; 055ec: ds_load_b128 v[4:7], v2 offset:16896
    dd 0xd6fa0008, 0x02021011    ; 055f4: v_mad_nc_u64_u32 v[8:9], s17, v8, 0
    dd 0xbf870001    ; 055fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520008, 0x04010508    ; 05600: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 05608: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 0560c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x02000000, 0x00000008    ; 05610: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 0561c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05620: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf88ff83    ; 05624: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380806a4    ; 05628: v_or_b32_e32 v4, 36, v3
    dd 0xbe80007e    ; 0562c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 05630: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 05634: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000e    ; 05638: s_cbranch_execz 14
    dd 0x4a100822    ; 0563c: v_add_nc_u32_e32 v8, s34, v4
    dd 0xbf880f9f    ; 05640: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc4a40, 0x04000002    ; 05644: ds_load_b128 v[4:7], v2 offset:19008
    dd 0xd6fa0008, 0x02021011    ; 0564c: v_mad_nc_u64_u32 v[8:9], s17, v8, 0
    dd 0xbf870001    ; 05654: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520008, 0x04010508    ; 05658: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 05660: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05664: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x02000000, 0x00000008    ; 05668: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 05674: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05678: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf88ff83    ; 0567c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380806a8    ; 05680: v_or_b32_e32 v4, 40, v3
    dd 0xbe80007e    ; 05684: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 05688: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 0568c: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000e    ; 05690: s_cbranch_execz 14
    dd 0x4a100822    ; 05694: v_add_nc_u32_e32 v8, s34, v4
    dd 0xbf880f9f    ; 05698: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc5280, 0x04000002    ; 0569c: ds_load_b128 v[4:7], v2 offset:21120
    dd 0xd6fa0008, 0x02021011    ; 056a4: v_mad_nc_u64_u32 v[8:9], s17, v8, 0
    dd 0xbf870001    ; 056ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520008, 0x04010508    ; 056b0: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 056b8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 056bc: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x02000000, 0x00000008    ; 056c0: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 056cc: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 056d0: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf88ff83    ; 056d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380806ac    ; 056d8: v_or_b32_e32 v4, 44, v3
    dd 0xbe80007e    ; 056dc: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 056e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 056e4: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000e    ; 056e8: s_cbranch_execz 14
    dd 0x4a100822    ; 056ec: v_add_nc_u32_e32 v8, s34, v4
    dd 0xbf880f9f    ; 056f0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc5ac0, 0x04000002    ; 056f4: ds_load_b128 v[4:7], v2 offset:23232
    dd 0xd6fa0008, 0x02021011    ; 056fc: v_mad_nc_u64_u32 v[8:9], s17, v8, 0
    dd 0xbf870001    ; 05704: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520008, 0x04010508    ; 05708: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 05710: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05714: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x02000000, 0x00000008    ; 05718: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 05724: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05728: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf88ff83    ; 0572c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380806b0    ; 05730: v_or_b32_e32 v4, 48, v3
    dd 0xbe80007e    ; 05734: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 05738: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 0573c: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000e    ; 05740: s_cbranch_execz 14
    dd 0x4a100822    ; 05744: v_add_nc_u32_e32 v8, s34, v4
    dd 0xbf880f9f    ; 05748: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6300, 0x04000002    ; 0574c: ds_load_b128 v[4:7], v2 offset:25344
    dd 0xd6fa0008, 0x02021011    ; 05754: v_mad_nc_u64_u32 v[8:9], s17, v8, 0
    dd 0xbf870001    ; 0575c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520008, 0x04010508    ; 05760: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 05768: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 0576c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x02000000, 0x00000008    ; 05770: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 0577c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05780: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf88ff83    ; 05784: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380806b4    ; 05788: v_or_b32_e32 v4, 52, v3
    dd 0xbe80007e    ; 0578c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 05790: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 05794: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000e    ; 05798: s_cbranch_execz 14
    dd 0x4a100822    ; 0579c: v_add_nc_u32_e32 v8, s34, v4
    dd 0xbf880f9f    ; 057a0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6b40, 0x04000002    ; 057a4: ds_load_b128 v[4:7], v2 offset:27456
    dd 0xd6fa0008, 0x02021011    ; 057ac: v_mad_nc_u64_u32 v[8:9], s17, v8, 0
    dd 0xbf870001    ; 057b4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520008, 0x04010508    ; 057b8: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 057c0: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 057c4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x02000000, 0x00000008    ; 057c8: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 057d4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 057d8: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf88ff83    ; 057dc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380806b8    ; 057e0: v_or_b32_e32 v4, 56, v3
    dd 0xbe80007e    ; 057e4: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 057e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980821    ; 057ec: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000e    ; 057f0: s_cbranch_execz 14
    dd 0x4a100822    ; 057f4: v_add_nc_u32_e32 v8, s34, v4
    dd 0xbf880f9f    ; 057f8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc7380, 0x04000002    ; 057fc: ds_load_b128 v[4:7], v2 offset:29568
    dd 0xd6fa0008, 0x02021011    ; 05804: v_mad_nc_u64_u32 v[8:9], s17, v8, 0
    dd 0xbf870001    ; 0580c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520008, 0x04010508    ; 05810: v_lshl_add_u64 v[8:9], v[8:9], 2, v[0:1]
    dd 0xbfc60000    ; 05818: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 0581c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x02000000, 0x00000008    ; 05820: global_store_b128 v[8:9], v[4:7], off
    dd 0xbfc50000    ; 0582c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05830: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380606bc    ; 05834: v_or_b32_e32 v3, 60, v3
    dd 0xbe80007e    ; 05838: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 0583c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 05840: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa500d0    ; 05844: s_cbranch_execz 208
    dd 0xbf88ff83    ; 05848: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0c0622    ; 0584c: v_add_nc_u32_e32 v6, s34, v3
    dd 0xbf880f9f    ; 05850: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc7bc0, 0x02000002    ; 05854: ds_load_b128 v[2:5], v2 offset:31680
    dd 0xd6fa0006, 0x02020c11    ; 0585c: v_mad_nc_u64_u32 v[6:7], s17, v6, 0
    dd 0xbf870001    ; 05864: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520000, 0x04010506    ; 05868: v_lshl_add_u64 v[0:1], v[6:7], 2, v[0:1]
    dd 0xbfc60000    ; 05870: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05874: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x00000000    ; 05878: global_store_b128 v[0:1], v[2:5], off
    dd 0xbfb60003    ; 05884: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 05888: s_endpgm
    dd 0xbf870001    ; 0588c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 05890: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 05894: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05898: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 0589c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 058a0: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 058ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b067e03    ; 058b0: s_and_b32 s6, s3, exec_lo
    dd 0xbfa1fa43    ; 058b4: s_cbranch_scc0 64067
    dd 0xbf870001    ; 058b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 058bc: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 058c0: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 058c4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 058c8: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 058cc: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 058d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b067e02    ; 058dc: s_and_b32 s6, s2, exec_lo
    dd 0xbfa2fa3a    ; 058e0: s_cbranch_scc1 64058
    dd 0xbfa0fa41    ; 058e4: s_branch 64065
    dd 0xbf870001    ; 058e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 058ec: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 058f0: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 058f4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 058f8: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 058fc: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05908: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b067e03    ; 0590c: s_and_b32 s6, s3, exec_lo
    dd 0xbfa1fa4f    ; 05910: s_cbranch_scc0 64079
    dd 0xbf870001    ; 05914: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 05918: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 0591c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05920: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05924: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05928: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05934: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b067e02    ; 05938: s_and_b32 s6, s2, exec_lo
    dd 0xbfa2fa46    ; 0593c: s_cbranch_scc1 64070
    dd 0xbfa0fa4d    ; 05940: s_branch 64077
    dd 0xbf870001    ; 05944: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 05948: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 0594c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05950: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05954: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05958: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05964: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b067e03    ; 05968: s_and_b32 s6, s3, exec_lo
    dd 0xbfa1fa5a    ; 0596c: s_cbranch_scc0 64090
    dd 0xbf870001    ; 05970: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 05974: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 05978: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 0597c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05980: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05984: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05990: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b067e02    ; 05994: s_and_b32 s6, s2, exec_lo
    dd 0xbfa2fa51    ; 05998: s_cbranch_scc1 64081
    dd 0xbfa0fa58    ; 0599c: s_branch 64088
    dd 0xbf870001    ; 059a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 059a4: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 059a8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 059ac: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 059b0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 059b4: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 059c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b067e03    ; 059c4: s_and_b32 s6, s3, exec_lo
    dd 0xbfa1fa65    ; 059c8: s_cbranch_scc0 64101
    dd 0xbf870001    ; 059cc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 059d0: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 059d4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 059d8: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 059dc: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 059e0: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 059ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b067e02    ; 059f0: s_and_b32 s6, s2, exec_lo
    dd 0xbfa2fa5c    ; 059f4: s_cbranch_scc1 64092
    dd 0xbfa0fa63    ; 059f8: s_branch 64099
    dd 0xbf870001    ; 059fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 05a00: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 05a04: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05a08: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05a0c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05a10: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05a1c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b067e03    ; 05a20: s_and_b32 s6, s3, exec_lo
    dd 0xbfa1fa70    ; 05a24: s_cbranch_scc0 64112
    dd 0xbf870001    ; 05a28: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 05a2c: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 05a30: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05a34: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05a38: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05a3c: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05a48: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b067e02    ; 05a4c: s_and_b32 s6, s2, exec_lo
    dd 0xbfa2fa67    ; 05a50: s_cbranch_scc1 64103
    dd 0xbfa0fa6e    ; 05a54: s_branch 64110
    dd 0xbf870001    ; 05a58: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 05a5c: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 05a60: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05a64: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05a68: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05a6c: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05a78: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b067e03    ; 05a7c: s_and_b32 s6, s3, exec_lo
    dd 0xbfa1fa7b    ; 05a80: s_cbranch_scc0 64123
    dd 0xbf870001    ; 05a84: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 05a88: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 05a8c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05a90: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05a94: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05a98: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05aa4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b067e02    ; 05aa8: s_and_b32 s6, s2, exec_lo
    dd 0xbfa2fa72    ; 05aac: s_cbranch_scc1 64114
    dd 0xbfa0fa79    ; 05ab0: s_branch 64121
    dd 0xbf870001    ; 05ab4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 05ab8: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 05abc: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05ac0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05ac4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05ac8: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05ad4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b067e03    ; 05ad8: s_and_b32 s6, s3, exec_lo
    dd 0xbfa1fa86    ; 05adc: s_cbranch_scc0 64134
    dd 0xbf870001    ; 05ae0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 05ae4: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 05ae8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05aec: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05af0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05af4: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05b00: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b067e02    ; 05b04: s_and_b32 s6, s2, exec_lo
    dd 0xbfa2fa7d    ; 05b08: s_cbranch_scc1 64125
    dd 0xbfa0fa84    ; 05b0c: s_branch 64132
    dd 0xbf870001    ; 05b10: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5010110c    ; 05b14: v_add_nc_u64_e32 v[8:9], v[12:13], v[8:9]
    dd 0xbfc60000    ; 05b18: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05b1c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05b20: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000008    ; 05b24: global_store_b128 v[8:9], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05b30: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b007e03    ; 05b34: s_and_b32 s0, s3, exec_lo
    dd 0xbfa1fa91    ; 05b38: s_cbranch_scc0 64145
    dd 0xbf870001    ; 05b3c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x500c0d0c    ; 05b40: v_add_nc_u64_e32 v[6:7], v[12:13], v[6:7]
    dd 0xbfc60000    ; 05b44: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05b48: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05b4c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000006    ; 05b50: global_store_b128 v[6:7], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05b5c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b007e02    ; 05b60: s_and_b32 s0, s2, exec_lo
    dd 0xbfa10008    ; 05b64: s_cbranch_scc0 8
    dd 0x5008090c    ; 05b68: v_add_nc_u64_e32 v[4:5], v[12:13], v[4:5]
    dd 0xbfc60000    ; 05b6c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05b70: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05b74: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000004    ; 05b78: global_store_b128 v[4:5], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05b84: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbfb60003    ; 05b88: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 05b8c: s_endpgm
    dd 0xbf870001    ; 05b90: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 05b94: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 05b98: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05b9c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05ba0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05ba4: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05bb0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b077e03    ; 05bb4: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1fca5    ; 05bb8: s_cbranch_scc0 64677
    dd 0xbf870001    ; 05bbc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 05bc0: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 05bc4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05bc8: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05bcc: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05bd0: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05bdc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b077e02    ; 05be0: s_and_b32 s7, s2, exec_lo
    dd 0xbfa2fc9c    ; 05be4: s_cbranch_scc1 64668
    dd 0xbfa0fca3    ; 05be8: s_branch 64675
    dd 0xbf870001    ; 05bec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 05bf0: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 05bf4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05bf8: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05bfc: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05c00: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05c0c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b077e03    ; 05c10: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1fcb8    ; 05c14: s_cbranch_scc0 64696
    dd 0xbf870001    ; 05c18: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 05c1c: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 05c20: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05c24: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05c28: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05c2c: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05c38: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b077e02    ; 05c3c: s_and_b32 s7, s2, exec_lo
    dd 0xbfa2fcaf    ; 05c40: s_cbranch_scc1 64687
    dd 0xbfa0fcb6    ; 05c44: s_branch 64694
    dd 0xbf870001    ; 05c48: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 05c4c: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 05c50: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05c54: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05c58: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05c5c: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05c68: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b077e03    ; 05c6c: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1fccb    ; 05c70: s_cbranch_scc0 64715
    dd 0xbf870001    ; 05c74: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 05c78: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 05c7c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05c80: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05c84: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05c88: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05c94: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b077e02    ; 05c98: s_and_b32 s7, s2, exec_lo
    dd 0xbfa2fcc2    ; 05c9c: s_cbranch_scc1 64706
    dd 0xbfa0fcc9    ; 05ca0: s_branch 64713
    dd 0xbf870001    ; 05ca4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 05ca8: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 05cac: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05cb0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05cb4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05cb8: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05cc4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b077e03    ; 05cc8: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1fcde    ; 05ccc: s_cbranch_scc0 64734
    dd 0xbf870001    ; 05cd0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 05cd4: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 05cd8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05cdc: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05ce0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05ce4: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05cf0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b077e02    ; 05cf4: s_and_b32 s7, s2, exec_lo
    dd 0xbfa2fcd5    ; 05cf8: s_cbranch_scc1 64725
    dd 0xbfa0fcdc    ; 05cfc: s_branch 64732
    dd 0xbf870001    ; 05d00: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 05d04: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 05d08: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05d0c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05d10: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05d14: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05d20: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b077e03    ; 05d24: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1fcf1    ; 05d28: s_cbranch_scc0 64753
    dd 0xbf870001    ; 05d2c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 05d30: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 05d34: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05d38: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05d3c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05d40: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05d4c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b077e02    ; 05d50: s_and_b32 s7, s2, exec_lo
    dd 0xbfa2fce8    ; 05d54: s_cbranch_scc1 64744
    dd 0xbfa0fcef    ; 05d58: s_branch 64751
    dd 0xbf870001    ; 05d5c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 05d60: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 05d64: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05d68: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05d6c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05d70: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05d7c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b077e03    ; 05d80: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1fd04    ; 05d84: s_cbranch_scc0 64772
    dd 0xbf870001    ; 05d88: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 05d8c: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 05d90: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05d94: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05d98: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05d9c: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05da8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b077e02    ; 05dac: s_and_b32 s7, s2, exec_lo
    dd 0xbfa2fcfb    ; 05db0: s_cbranch_scc1 64763
    dd 0xbfa0fd02    ; 05db4: s_branch 64770
    dd 0xbf870001    ; 05db8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 05dbc: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 05dc0: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05dc4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05dc8: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05dcc: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05dd8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b077e03    ; 05ddc: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1fd17    ; 05de0: s_cbranch_scc0 64791
    dd 0xbf870001    ; 05de4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 05de8: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 05dec: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05df0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05df4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 05df8: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05e04: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b077e02    ; 05e08: s_and_b32 s7, s2, exec_lo
    dd 0xbfa2fd0e    ; 05e0c: s_cbranch_scc1 64782
    dd 0xbfa0fd15    ; 05e10: s_branch 64789
    dd 0xbf870001    ; 05e14: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5010110c    ; 05e18: v_add_nc_u64_e32 v[8:9], v[12:13], v[8:9]
    dd 0xbfc60000    ; 05e1c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05e20: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05e24: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000008    ; 05e28: global_store_b128 v[8:9], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05e34: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b007e03    ; 05e38: s_and_b32 s0, s3, exec_lo
    dd 0xbfa1fd2a    ; 05e3c: s_cbranch_scc0 64810
    dd 0xbf870001    ; 05e40: s_delay_alu instid0(VALU_DEP_1)
    dd 0x500c0d0c    ; 05e44: v_add_nc_u64_e32 v[6:7], v[12:13], v[6:7]
    dd 0xbfc60000    ; 05e48: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05e4c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 05e50: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000006    ; 05e54: global_store_b128 v[6:7], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 05e60: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b007e02    ; 05e64: s_and_b32 s0, s2, exec_lo
    dd 0xbfa2fd21    ; 05e68: s_cbranch_scc1 64801
    dd 0xbfa0fd28    ; 05e6c: s_branch 64808
