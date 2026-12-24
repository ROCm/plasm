; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; MXFP8 GEMM, 64x64 tile, K step 128, 5 LDS buffers, filled by tensor_load_to_lds.
; Weights and row counts: C64_GEMM in host/plan/dsv41_step_plan.c.
; LDS 97600 B, kernarg 216 B, code 12972 B.
bits 64

    db 0x40, 0x7d, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0xd8, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x60, 0x06, 0x00, 0x00
    db 0x15, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

; ---- code ----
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
    dd 0x980080c1    ; 00050: s_cselect_b32 s0, -1, 0
    dd 0x8101c332    ; 00054: s_add_co_i32 s1, s50, -3
    dd 0xbf8704a9    ; 00058: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xbf0ac201    ; 0005c: s_cmp_lt_u32 s1, -2
    dd 0x980180c1    ; 00060: s_cselect_b32 s1, -1, 0
    dd 0x8c000100    ; 00064: s_or_b32 s0, s0, s1
    dd 0xbf02813e    ; 00068: s_cmp_gt_i32 s62, 1
    dd 0xbebe0080    ; 0006c: s_mov_b32 s62, 0
    dd 0x980180c1    ; 00070: s_cselect_b32 s1, -1, 0
    dd 0x8102ff30, 0xffffebff    ; 00074: s_add_co_i32 s2, s48, 0xffffebff
    dd 0x8c000001    ; 0007c: s_or_b32 s0, s1, s0
    dd 0xbf0aff02, 0xffffee7f    ; 00080: s_cmp_lt_u32 s2, 0xffffee7f
    dd 0x980180c1    ; 00088: s_cselect_b32 s1, -1, 0
    dd 0x8b02ff30, 0x0000007f    ; 0008c: s_and_b32 s2, s48, 0x7f
    dd 0x8b03bf2f    ; 00094: s_and_b32 s3, s47, 63
    dd 0x8c000100    ; 00098: s_or_b32 s0, s0, s1
    dd 0x8c010203    ; 0009c: s_or_b32 s1, s3, s2
    dd 0x980180c1    ; 000a0: s_cselect_b32 s1, -1, 0
    dd 0xbf870499    ; 000a4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000100    ; 000a8: s_or_b32 s0, s0, s1
    dd 0x8b6a007e    ; 000ac: s_and_b32 vcc_lo, exec_lo, s0
    dd 0xbfa40c38    ; 000b0: s_cbranch_vccnz 3128
    dd 0x9301ff72, 0x0004000c    ; 000b4: s_bfe_u32 s1, ttmp6, 0x4000c
    dd 0x8100bf2e    ; 000bc: s_add_co_i32 s0, s46, 63
    dd 0x81018101    ; 000c0: s_add_co_i32 s1, s1, 1
    dd 0x8b038f72    ; 000c4: s_and_b32 s3, ttmp6, 15
    dd 0x96010175    ; 000c8: s_mul_i32 s1, ttmp9, s1
    dd 0xb894199c    ; 000cc: s_getreg_b32 s20, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x85028600    ; 000d0: s_lshr_b32 s2, s0, 6
    dd 0x8500862f    ; 000d4: s_lshr_b32 s0, s47, 6
    dd 0x81030103    ; 000d8: s_add_co_i32 s3, s3, s1
    dd 0x7e840500    ; 000dc: v_readfirstlane_b32 s66, v0
    dd 0xbf068014    ; 000e0: s_cmp_eq_u32 s20, 0
    dd 0x96020200    ; 000e4: s_mul_i32 s2, s0, s2
    dd 0x98010375    ; 000e8: s_cselect_b32 s1, ttmp9, s3
    dd 0xbf0a8232    ; 000ec: s_cmp_lt_u32 s50, 2
    dd 0xbfa2001a    ; 000f0: s_cbranch_scc1 26
    dd 0xbe836502    ; 000f4: s_cvt_f32_u32 s3, s2
    dd 0x81940280    ; 000f8: s_sub_co_i32 s20, 0, s2
    dd 0xbf87029a    ; 000fc: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd6840003, 0x02010003    ; 00100: v_s_rcp_f32 s3, s3
    dd 0xa203ff03, 0x4f7ffffe    ; 00108: s_mul_f32 s3, s3, 0x4f7ffffe
    dd 0xbf87059b    ; 00110: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe836703    ; 00114: s_cvt_u32_f32 s3, s3
    dd 0x96140314    ; 00118: s_mul_i32 s20, s20, s3
    dd 0xbf870499    ; 0011c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96941403    ; 00120: s_mul_hi_u32 s20, s3, s20
    dd 0x81031403    ; 00124: s_add_co_i32 s3, s3, s20
    dd 0xbf870499    ; 00128: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96830301    ; 0012c: s_mul_hi_u32 s3, s1, s3
    dd 0x96140203    ; 00130: s_mul_i32 s20, s3, s2
    dd 0x81158103    ; 00134: s_add_co_i32 s21, s3, 1
    dd 0x81941401    ; 00138: s_sub_co_i32 s20, s1, s20
    dd 0xbf870009    ; 0013c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81960214    ; 00140: s_sub_co_i32 s22, s20, s2
    dd 0xbf090214    ; 00144: s_cmp_ge_u32 s20, s2
    dd 0x98030315    ; 00148: s_cselect_b32 s3, s21, s3
    dd 0x98141416    ; 0014c: s_cselect_b32 s20, s22, s20
    dd 0x81158103    ; 00150: s_add_co_i32 s21, s3, 1
    dd 0xbf090214    ; 00154: s_cmp_ge_u32 s20, s2
    dd 0x983e0315    ; 00158: s_cselect_b32 s62, s21, s3
    dd 0xbe836500    ; 0015c: s_cvt_f32_u32 s3, s0
    dd 0x81940080    ; 00160: s_sub_co_i32 s20, 0, s0
    dd 0x9602023e    ; 00164: s_mul_i32 s2, s62, s2
    dd 0xbf8702a9    ; 00168: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x81810201    ; 0016c: s_sub_co_i32 s1, s1, s2
    dd 0xd6840003, 0x02010003    ; 00170: v_s_rcp_f32 s3, s3
    dd 0xa203ff03, 0x4f7ffffe    ; 00178: s_mul_f32 s3, s3, 0x4f7ffffe
    dd 0xbf87059b    ; 00180: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe836703    ; 00184: s_cvt_u32_f32 s3, s3
    dd 0x96140314    ; 00188: s_mul_i32 s20, s20, s3
    dd 0xbf870499    ; 0018c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96941403    ; 00190: s_mul_hi_u32 s20, s3, s20
    dd 0x81031403    ; 00194: s_add_co_i32 s3, s3, s20
    dd 0x85148542    ; 00198: s_lshr_b32 s20, s66, 5
    dd 0x96820301    ; 0019c: s_mul_hi_u32 s2, s1, s3
    dd 0xbf8704b9    ; 001a0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x96030002    ; 001a4: s_mul_i32 s3, s2, s0
    dd 0x81158102    ; 001a8: s_add_co_i32 s21, s2, 1
    dd 0x81830301    ; 001ac: s_sub_co_i32 s3, s1, s3
    dd 0x81960003    ; 001b0: s_sub_co_i32 s22, s3, s0
    dd 0xbf090003    ; 001b4: s_cmp_ge_u32 s3, s0
    dd 0x98020215    ; 001b8: s_cselect_b32 s2, s21, s2
    dd 0x98030316    ; 001bc: s_cselect_b32 s3, s22, s3
    dd 0x81158102    ; 001c0: s_add_co_i32 s21, s2, 1
    dd 0xbf090003    ; 001c4: s_cmp_ge_u32 s3, s0
    dd 0x98020215    ; 001c8: s_cselect_b32 s2, s21, s2
    dd 0xbf8704b9    ; 001cc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x96000002    ; 001d0: s_mul_i32 s0, s2, s0
    dd 0x84228602    ; 001d4: s_lshl_b32 s34, s2, 6
    dd 0x81800001    ; 001d8: s_sub_co_i32 s0, s1, s0
    dd 0x84328600    ; 001dc: s_lshl_b32 s50, s0, 6
    dd 0xbf06803f    ; 001e0: s_cmp_eq_u32 s63, 0
    dd 0x98193f30    ; 001e4: s_cselect_b32 s25, s48, s63
    dd 0x8a80222e    ; 001e8: s_max_u32 s0, s46, s34
    dd 0x85498530    ; 001ec: s_lshr_b32 s73, s48, 5
    dd 0x81a12200    ; 001f0: s_sub_co_i32 s33, s0, s34
    dd 0xbf068014    ; 001f4: s_cmp_eq_u32 s20, 0
    dd 0xbebf0080    ; 001f8: s_mov_b32 s63, 0
    dd 0x980080c1    ; 001fc: s_cselect_b32 s0, -1, 0
    dd 0xbf08222e    ; 00200: s_cmp_gt_u32 s46, s34
    dd 0x984180c1    ; 00204: s_cselect_b32 s65, -1, 0
    dd 0xbf870009    ; 00208: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b014100    ; 0020c: s_and_b32 s1, s0, s65
    dd 0xbe800081    ; 00210: s_mov_b32 s0, 1
    dd 0x8b017e01    ; 00214: s_and_b32 s1, s1, exec_lo
    dd 0xbfa1001d    ; 00218: s_cbranch_scc0 29
    dd 0xbea3003f    ; 0021c: s_mov_b32 s35, s63
    dd 0x85168519    ; 00220: s_lshr_b32 s22, s25, 5
    dd 0xbe97003f    ; 00224: s_mov_b32 s23, s63
    dd 0xaa9a3e36    ; 00228: s_mul_u64 s[26:27], s[54:55], s[62:63]
    dd 0xaa822216    ; 0022c: s_mul_u64 s[2:3], s[22:23], s[34:35]
    dd 0xbe8100ff, 0x00015400    ; 00230: s_mov_b32 s1, 0x15400
    dd 0xa9822602    ; 00238: s_add_nc_u64 s[2:3], s[2:3], s[38:39]
    dd 0x84459049    ; 0023c: s_lshl_b32 s69, s73, 16
    dd 0xa9821a02    ; 00240: s_add_nc_u64 s[2:3], s[2:3], s[26:27]
    dd 0x84469021    ; 00244: s_lshl_b32 s70, s33, 16
    dd 0x8b03ff03, 0x01ffffff    ; 00248: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbeca00ff, 0x00010000    ; 00250: s_mov_b32 s74, 0x10000
    dd 0xbec800c0    ; 00258: s_mov_b32 s72, 64
    dd 0xbe83129f    ; 0025c: s_bitset1_b32 s3, 31
    dd 0xbec700ff, 0x00a00000    ; 00260: s_mov_b32 s71, 0xa00000
    dd 0xbec400ff, 0x00200000    ; 00268: s_mov_b32 s68, 0x200000
    dd 0xbec90016    ; 00270: s_mov_b32 s73, s22
    dd 0xbecb003f    ; 00274: s_mov_b32 s75, s63
    dd 0x7e000000    ; 00278: v_nop
    dd 0xd0710001, 0x7c000000, 0x7c7c4400    ; 0027c: tensor_load_to_lds s[0:3], s[68:75]
    dd 0x7e000000    ; 00288: v_nop
    dd 0xbfa00021    ; 0028c: s_branch 33
    dd 0xbf078214    ; 00290: s_cmp_lg_u32 s20, 2
    dd 0xbec80082    ; 00294: s_mov_b32 s72, 2
    dd 0xbfa2001e    ; 00298: s_cbranch_scc1 30
    dd 0xbecb0080    ; 0029c: s_mov_b32 s75, 0
    dd 0x85008532    ; 002a0: s_lshr_b32 s0, s50, 5
    dd 0xbe81004b    ; 002a4: s_mov_b32 s1, s75
    dd 0xbe820049    ; 002a8: s_mov_b32 s2, s73
    dd 0xbe83004b    ; 002ac: s_mov_b32 s3, s75
    dd 0x84459049    ; 002b0: s_lshl_b32 s69, s73, 16
    dd 0xaa800200    ; 002b4: s_mul_u64 s[0:1], s[0:1], s[2:3]
    dd 0xaa823e3a    ; 002b8: s_mul_u64 s[2:3], s[58:59], s[62:63]
    dd 0xbeca00ff, 0x00010000    ; 002bc: s_mov_b32 s74, 0x10000
    dd 0xa9800002    ; 002c4: s_add_nc_u64 s[0:1], s[2:3], s[0:1]
    dd 0xbec700ff, 0x00a00000    ; 002c8: s_mov_b32 s71, 0xa00000
    dd 0xa9822a00    ; 002d0: s_add_nc_u64 s[2:3], s[0:1], s[42:43]
    dd 0xbec600ff, 0x00020000    ; 002d4: s_mov_b32 s70, 0x20000
    dd 0x8b00ff03, 0x01ffffff    ; 002dc: s_and_b32 s0, s3, 0x1ffffff
    dd 0xbec400ff, 0x00200000    ; 002e4: s_mov_b32 s68, 0x200000
    dd 0x8c03ff00, 0x80000000    ; 002ec: s_or_b32 s3, s0, 0x80000000
    dd 0xbe8100ff, 0x00017c00    ; 002f4: s_mov_b32 s1, 0x17c00
    dd 0xbe800081    ; 002fc: s_mov_b32 s0, 1
    dd 0x7e000000    ; 00300: v_nop
    dd 0xd0710001, 0x7c400000, 0x7c7c4400    ; 00304: tensor_load_to_lds s[0:3], s[68:75] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 00310: v_nop
    dd 0x8b3b8114    ; 00314: s_and_b32 s59, s20, 1
    dd 0xbe9b0080    ; 00318: s_mov_b32 s27, 0
    dd 0x843a853b    ; 0031c: s_lshl_b32 s58, s59, 5
    dd 0xbe800019    ; 00320: s_mov_b32 s0, s25
    dd 0xbe81001b    ; 00324: s_mov_b32 s1, s27
    dd 0x8c1a3a22    ; 00328: s_or_b32 s26, s34, s58
    dd 0x85148432    ; 0032c: s_lshr_b32 s20, s50, 4
    dd 0x8415813b    ; 00330: s_lshl_b32 s21, s59, 1
    dd 0xaa801a00    ; 00334: s_mul_u64 s[0:1], s[0:1], s[26:27]
    dd 0x84498430    ; 00338: s_lshl_b32 s73, s48, 4
    dd 0x8c1a1514    ; 0033c: s_or_b32 s26, s20, s21
    dd 0xaa823e34    ; 00340: s_mul_u64 s[2:3], s[52:53], s[62:63]
    dd 0xa9802400    ; 00344: s_add_nc_u64 s[0:1], s[0:1], s[36:37]
    dd 0xbe940049    ; 00348: s_mov_b32 s20, s73
    dd 0xbe95001b    ; 0034c: s_mov_b32 s21, s27
    dd 0xbf0ac042    ; 00350: s_cmp_lt_u32 s66, 64
    dd 0xa9b40200    ; 00354: s_add_nc_u64 s[52:53], s[0:1], s[2:3]
    dd 0xaa80141a    ; 00358: s_mul_u64 s[0:1], s[26:27], s[20:21]
    dd 0x982380c1    ; 0035c: s_cselect_b32 s35, -1, 0
    dd 0xbf0aff42, 0x00000080    ; 00360: s_cmp_lt_u32 s66, 0x80
    dd 0xaa823e38    ; 00368: s_mul_u64 s[2:3], s[56:57], s[62:63]
    dd 0xa9942800    ; 0036c: s_add_nc_u64 s[20:21], s[0:1], s[40:41]
    dd 0x983880c1    ; 00370: s_cselect_b32 s56, -1, 0
    dd 0x84018c3b    ; 00374: s_lshl_b32 s1, s59, 12
    dd 0xbf083a21    ; 00378: s_cmp_gt_u32 s33, s58
    dd 0xb83b1200    ; 0037c: s_mulk_i32 s59, 0x1200
    dd 0x983980c1    ; 00380: s_cselect_b32 s57, -1, 0
    dd 0x81803a21    ; 00384: s_sub_co_i32 s0, s33, s58
    dd 0xa9b60214    ; 00388: s_add_nc_u64 s[54:55], s[20:21], s[2:3]
    dd 0xbe9500ff, 0x00800000    ; 0038c: s_mov_b32 s21, 0x800000
    dd 0x8c25ff3b, 0x0000a000    ; 00394: s_or_b32 s37, s59, 0xa000
    dd 0x84169000    ; 0039c: s_lshl_b32 s22, s0, 16
    dd 0xbf08bf42    ; 003a0: s_cmp_gt_u32 s66, 63
    dd 0xbe9a00ff, 0x00010000    ; 003a4: s_mov_b32 s26, 0x10000
    dd 0xbe9800a0    ; 003ac: s_mov_b32 s24, 32
    dd 0xbe9400ff, 0x07300000    ; 003b0: s_mov_b32 s20, 0x7300000
    dd 0xbe970015    ; 003b8: s_mov_b32 s23, s21
    dd 0xbfa2000e    ; 003bc: s_cbranch_scc1 14
    dd 0x8b007e39    ; 003c0: s_and_b32 s0, s57, exec_lo
    dd 0xbfa10024    ; 003c4: s_cbranch_scc0 36
    dd 0x8b00ff35, 0x01ffffff    ; 003c8: s_and_b32 s0, s53, 0x1ffffff
    dd 0xbea40081    ; 003d0: s_mov_b32 s36, 1
    dd 0x8c27ff00, 0x80000000    ; 003d4: s_or_b32 s39, s0, 0x80000000
    dd 0xbea60034    ; 003dc: s_mov_b32 s38, s52
    dd 0xbfcb000a    ; 003e0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1424    ; 003e4: tensor_load_to_lds s[36:39], s[20:27]
    dd 0x7e000000    ; 003f0: v_nop
    dd 0xbfa00018    ; 003f4: s_branch 24
    dd 0x8b007e38    ; 003f8: s_and_b32 s0, s56, exec_lo
    dd 0xbfa10016    ; 003fc: s_cbranch_scc0 22
    dd 0x8b02ff37, 0x01ffffff    ; 00400: s_and_b32 s2, s55, 0x1ffffff
    dd 0xbec50490    ; 00408: s_brev_b32 s69, 16
    dd 0xbe800081    ; 0040c: s_mov_b32 s0, 1
    dd 0x8c03ff02, 0x80000000    ; 00410: s_or_b32 s3, s2, 0x80000000
    dd 0xbe820036    ; 00418: s_mov_b32 s2, s54
    dd 0xbecb0080    ; 0041c: s_mov_b32 s75, 0
    dd 0xbeca00ff, 0x00010000    ; 00420: s_mov_b32 s74, 0x10000
    dd 0xbec80082    ; 00428: s_mov_b32 s72, 2
    dd 0xbec600ff, 0x00020000    ; 0042c: s_mov_b32 s70, 0x20000
    dd 0xbec400ff, 0x00200000    ; 00434: s_mov_b32 s68, 0x200000
    dd 0xbec70045    ; 0043c: s_mov_b32 s71, s69
    dd 0x7e000000    ; 00440: v_nop
    dd 0xbfcb000a    ; 00444: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c4400    ; 00448: tensor_load_to_lds s[0:3], s[68:75] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 00454: v_nop
    dd 0x8b6a237e    ; 00458: s_and_b32 vcc_lo, exec_lo, s35
    dd 0xbfa30012    ; 0045c: s_cbranch_vccz 18
    dd 0xbea80081    ; 00460: s_mov_b32 s40, 1
    dd 0x8b007e39    ; 00464: s_and_b32 s0, s57, exec_lo
    dd 0xbfa10029    ; 00468: s_cbranch_scc0 41
    dd 0xa9aaff34, 0x00000080    ; 0046c: s_add_nc_u64 s[42:43], s[52:53], 0x80
    dd 0x8129ff3b, 0x0000c400    ; 00474: s_add_co_i32 s41, s59, 0xc400
    dd 0x8b00ff2b, 0x01ffffff    ; 0047c: s_and_b32 s0, s43, 0x1ffffff
    dd 0xbf870009    ; 00484: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c2bff00, 0x80000000    ; 00488: s_or_b32 s43, s0, 0x80000000
    dd 0xbfcb000a    ; 00490: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1428    ; 00494: tensor_load_to_lds s[40:43], s[20:27]
    dd 0x7e000000    ; 004a0: v_nop
    dd 0xbfa0001a    ; 004a4: s_branch 26
    dd 0xbea80081    ; 004a8: s_mov_b32 s40, 1
    dd 0x8b007e38    ; 004ac: s_and_b32 s0, s56, exec_lo
    dd 0xbfa10017    ; 004b0: s_cbranch_scc0 23
    dd 0xa9aaff36, 0x00000800    ; 004b4: s_add_nc_u64 s[42:43], s[54:55], 0x800
    dd 0xbec50490    ; 004bc: s_brev_b32 s69, 16
    dd 0x8b00ff2b, 0x01ffffff    ; 004c0: s_and_b32 s0, s43, 0x1ffffff
    dd 0x8c29ff01, 0x00002000    ; 004c8: s_or_b32 s41, s1, 0x2000
    dd 0xbecb0080    ; 004d0: s_mov_b32 s75, 0
    dd 0x8c2bff00, 0x80000000    ; 004d4: s_or_b32 s43, s0, 0x80000000
    dd 0xbeca00ff, 0x00010000    ; 004dc: s_mov_b32 s74, 0x10000
    dd 0xbec80082    ; 004e4: s_mov_b32 s72, 2
    dd 0xbec600ff, 0x00020000    ; 004e8: s_mov_b32 s70, 0x20000
    dd 0xbec400ff, 0x00200000    ; 004f0: s_mov_b32 s68, 0x200000
    dd 0xbec70045    ; 004f8: s_mov_b32 s71, s69
    dd 0xbfcb000a    ; 004fc: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c4428    ; 00500: tensor_load_to_lds s[40:43], s[68:75] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 0050c: v_nop
    dd 0x8b6a237e    ; 00510: s_and_b32 vcc_lo, exec_lo, s35
    dd 0xbfa30011    ; 00514: s_cbranch_vccz 17
    dd 0x8b007e39    ; 00518: s_and_b32 s0, s57, exec_lo
    dd 0xbfa10028    ; 0051c: s_cbranch_scc0 40
    dd 0xa9aaff34, 0x00000100    ; 00520: s_add_nc_u64 s[42:43], s[52:53], 0x100
    dd 0x8129ff3b, 0x0000e800    ; 00528: s_add_co_i32 s41, s59, 0xe800
    dd 0x8b00ff2b, 0x01ffffff    ; 00530: s_and_b32 s0, s43, 0x1ffffff
    dd 0xbf870009    ; 00538: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c2bff00, 0x80000000    ; 0053c: s_or_b32 s43, s0, 0x80000000
    dd 0xbfcb000a    ; 00544: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1428    ; 00548: tensor_load_to_lds s[40:43], s[20:27]
    dd 0x7e000000    ; 00554: v_nop
    dd 0xbfa00019    ; 00558: s_branch 25
    dd 0x8b007e38    ; 0055c: s_and_b32 s0, s56, exec_lo
    dd 0xbfa10017    ; 00560: s_cbranch_scc0 23
    dd 0xa9aaff36, 0x00001000    ; 00564: s_add_nc_u64 s[42:43], s[54:55], 0x1000
    dd 0xbec50490    ; 0056c: s_brev_b32 s69, 16
    dd 0x8b00ff2b, 0x01ffffff    ; 00570: s_and_b32 s0, s43, 0x1ffffff
    dd 0x8c29ff01, 0x00004000    ; 00578: s_or_b32 s41, s1, 0x4000
    dd 0xbecb0080    ; 00580: s_mov_b32 s75, 0
    dd 0x8c2bff00, 0x80000000    ; 00584: s_or_b32 s43, s0, 0x80000000
    dd 0xbeca00ff, 0x00010000    ; 0058c: s_mov_b32 s74, 0x10000
    dd 0xbec80082    ; 00594: s_mov_b32 s72, 2
    dd 0xbec600ff, 0x00020000    ; 00598: s_mov_b32 s70, 0x20000
    dd 0xbec400ff, 0x00200000    ; 005a0: s_mov_b32 s68, 0x200000
    dd 0xbec70045    ; 005a8: s_mov_b32 s71, s69
    dd 0xbfcb000a    ; 005ac: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c4428    ; 005b0: tensor_load_to_lds s[40:43], s[68:75] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 005bc: v_nop
    dd 0x8b6a237e    ; 005c0: s_and_b32 vcc_lo, exec_lo, s35
    dd 0xbfa30011    ; 005c4: s_cbranch_vccz 17
    dd 0x8b007e39    ; 005c8: s_and_b32 s0, s57, exec_lo
    dd 0xbfa10028    ; 005cc: s_cbranch_scc0 40
    dd 0xa9aaff34, 0x00000180    ; 005d0: s_add_nc_u64 s[42:43], s[52:53], 0x180
    dd 0x8129ff3b, 0x00010c00    ; 005d8: s_add_co_i32 s41, s59, 0x10c00
    dd 0x8b00ff2b, 0x01ffffff    ; 005e0: s_and_b32 s0, s43, 0x1ffffff
    dd 0xbf870009    ; 005e8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c2bff00, 0x80000000    ; 005ec: s_or_b32 s43, s0, 0x80000000
    dd 0xbfcb000a    ; 005f4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1428    ; 005f8: tensor_load_to_lds s[40:43], s[20:27]
    dd 0x7e000000    ; 00604: v_nop
    dd 0xbfa00019    ; 00608: s_branch 25
    dd 0x8b007e38    ; 0060c: s_and_b32 s0, s56, exec_lo
    dd 0xbfa10017    ; 00610: s_cbranch_scc0 23
    dd 0xa9aaff36, 0x00001800    ; 00614: s_add_nc_u64 s[42:43], s[54:55], 0x1800
    dd 0xbec50490    ; 0061c: s_brev_b32 s69, 16
    dd 0x8b00ff2b, 0x01ffffff    ; 00620: s_and_b32 s0, s43, 0x1ffffff
    dd 0x8c29ff01, 0x00006000    ; 00628: s_or_b32 s41, s1, 0x6000
    dd 0xbecb0080    ; 00630: s_mov_b32 s75, 0
    dd 0x8c2bff00, 0x80000000    ; 00634: s_or_b32 s43, s0, 0x80000000
    dd 0xbeca00ff, 0x00010000    ; 0063c: s_mov_b32 s74, 0x10000
    dd 0xbec80082    ; 00644: s_mov_b32 s72, 2
    dd 0xbec600ff, 0x00020000    ; 00648: s_mov_b32 s70, 0x20000
    dd 0xbec400ff, 0x00200000    ; 00650: s_mov_b32 s68, 0x200000
    dd 0xbec70045    ; 00658: s_mov_b32 s71, s69
    dd 0xbfcb000a    ; 0065c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c4428    ; 00660: tensor_load_to_lds s[40:43], s[68:75] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 0066c: v_nop
    dd 0xcf212080, 0x0000009f, 0x6740005a    ; 00670: v_dual_mov_b32 v90, 0 :: v_dual_bitop2_b32 v103, 31, v0 bitop3:0x40
    dd 0x36cc008f    ; 0067c: v_and_b32_e32 v102, 15, v0
    dd 0xcf212080, 0x00000090, 0x6540005b    ; 00680: v_dual_mov_b32 v91, 0 :: v_dual_bitop2_b32 v101, 16, v0 bitop3:0x40
    dd 0xbf8701a3    ; 0068c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x3002ce84    ; 00690: v_lshlrev_b32_e32 v1, 4, v103
    dd 0x85248642    ; 00694: s_lshr_b32 s36, s66, 6
    dd 0xcf212080, 0x0000003a, 0x6454665c    ; 00698: v_dual_mov_b32 v92, 0 :: v_dual_bitop2_b32 v100, s58, v102 bitop3:0x54
    dd 0xb00200a0    ; 006a4: s_movk_i32 s2, 0xa0
    dd 0xbf8701a2    ; 006a8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6560069, 0x04051824    ; 006ac: v_lshl_or_b32 v105, s36, 12, v1
    dd 0xca100080, 0x5d5e0080    ; 006b4: v_dual_mov_b32 v93, 0 :: v_dual_mov_b32 v94, 0
    dd 0xd60b0068, 0x0595ff64, 0x00000090    ; 006bc: v_mad_u32_u24 v104, v100, 0x90, v101
    dd 0xd60b006a, 0x03fc0564, 0x00015400    ; 006c8: v_mad_u32_u24 v106, v100, s2, 0x15400
    dd 0xca100080, 0x5f600080    ; 006d4: v_dual_mov_b32 v95, 0 :: v_dual_mov_b32 v96, 0
    dd 0xca100080, 0x61520080    ; 006dc: v_dual_mov_b32 v97, 0 :: v_dual_mov_b32 v82, 0
    dd 0xca100080, 0x53540080    ; 006e4: v_dual_mov_b32 v83, 0 :: v_dual_mov_b32 v84, 0
    dd 0xca100080, 0x55560080    ; 006ec: v_dual_mov_b32 v85, 0 :: v_dual_mov_b32 v86, 0
    dd 0xca100080, 0x57580080    ; 006f4: v_dual_mov_b32 v87, 0 :: v_dual_mov_b32 v88, 0
    dd 0xca100080, 0x594a0080    ; 006fc: v_dual_mov_b32 v89, 0 :: v_dual_mov_b32 v74, 0
    dd 0xca100080, 0x4b4c0080    ; 00704: v_dual_mov_b32 v75, 0 :: v_dual_mov_b32 v76, 0
    dd 0xca100080, 0x4d4e0080    ; 0070c: v_dual_mov_b32 v77, 0 :: v_dual_mov_b32 v78, 0
    dd 0xca100080, 0x4f500080    ; 00714: v_dual_mov_b32 v79, 0 :: v_dual_mov_b32 v80, 0
    dd 0xca100080, 0x51420080    ; 0071c: v_dual_mov_b32 v81, 0 :: v_dual_mov_b32 v66, 0
    dd 0xca100080, 0x43440080    ; 00724: v_dual_mov_b32 v67, 0 :: v_dual_mov_b32 v68, 0
    dd 0xca100080, 0x45460080    ; 0072c: v_dual_mov_b32 v69, 0 :: v_dual_mov_b32 v70, 0
    dd 0xca100080, 0x47480080    ; 00734: v_dual_mov_b32 v71, 0 :: v_dual_mov_b32 v72, 0
    dd 0x7e920280    ; 0073c: v_mov_b32_e32 v73, 0
    dd 0x85008730    ; 00740: s_lshr_b32 s0, s48, 7
    dd 0xbfcb0003    ; 00744: s_wait_tensorcnt 0x3
    dd 0x9626ff24, 0x000000a0    ; 00748: s_mul_i32 s38, s36, 0xa0
    dd 0xbea90084    ; 00750: s_mov_b32 s41, 4
    dd 0x8c26ff26, 0x00017c00    ; 00754: s_or_b32 s38, s38, 0x17c00
    dd 0x8127c100    ; 0075c: s_add_co_i32 s39, s0, -1
    dd 0xbe830080    ; 00760: s_mov_b32 s3, 0
    dd 0xbeca00ff, 0x00010000    ; 00764: s_mov_b32 s74, 0x10000
    dd 0xbec80082    ; 0076c: s_mov_b32 s72, 2
    dd 0xbec600ff, 0x00020000    ; 00770: s_mov_b32 s70, 0x20000
    dd 0xbec50490    ; 00778: s_brev_b32 s69, 16
    dd 0xbec400ff, 0x00200000    ; 0077c: s_mov_b32 s68, 0x200000
    dd 0xbeb00080    ; 00784: s_mov_b32 s48, 0
    dd 0xbebb0080    ; 00788: s_mov_b32 s59, 0
    dd 0xbe804ec1    ; 0078c: s_barrier_signal -1
    dd 0xbfa00012    ; 00790: s_branch 18
    dd 0xbfcb0003    ; 00794: s_wait_tensorcnt 0x3
    dd 0xbe804ec1    ; 00798: s_barrier_signal -1
    dd 0xbfc60000    ; 0079c: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202c501, 0xcc330052, 0x054a0522    ; 007a0: v_wmma_scale_f32_16x16x128_f8f6f4 v[82:89], v[34:49], v[2:17], v[82:89], v1, v98
    dd 0x8102813b    ; 007b0: s_add_co_i32 s2, s59, 1
    dd 0xbea9003b    ; 007b4: s_mov_b32 s41, s59
    dd 0xbf078502    ; 007b8: s_cmp_lg_u32 s2, 5
    dd 0x98028002    ; 007bc: s_cselect_b32 s2, s2, 0
    dd 0xbf060030    ; 007c0: s_cmp_eq_u32 s48, s0
    dd 0xbebb0002    ; 007c4: s_mov_b32 s59, s2
    dd 0xcc350000, 0x0202c701, 0xcc330042, 0x050a2522    ; 007c8: v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[34:49], v[18:33], v[66:73], v1, v99
    dd 0xbfa20076    ; 007d8: s_cbranch_scc1 118
    dd 0x81028430    ; 007dc: s_add_co_i32 s2, s48, 4
    dd 0xbf94ffff    ; 007e0: s_barrier_wait 0xffff
    dd 0xbf090002    ; 007e4: s_cmp_ge_u32 s2, s0
    dd 0xbfa20022    ; 007e8: s_cbranch_scc1 34
    dd 0x8b2a237e    ; 007ec: s_and_b32 s42, exec_lo, s35
    dd 0xbfa10010    ; 007f0: s_cbranch_scc0 16
    dd 0x8b2a7e39    ; 007f4: s_and_b32 s42, s57, exec_lo
    dd 0xbfa1001e    ; 007f8: s_cbranch_scc0 30
    dd 0x84aa8702    ; 007fc: s_lshl_b64 s[42:43], s[2:3], 7
    dd 0xb8292400    ; 00800: s_mulk_i32 s41, 0x2400
    dd 0xa9aa2a34    ; 00804: s_add_nc_u64 s[42:43], s[52:53], s[42:43]
    dd 0x81292529    ; 00808: s_add_co_i32 s41, s41, s37
    dd 0x8b2bff2b, 0x01ffffff    ; 0080c: s_and_b32 s43, s43, 0x1ffffff
    dd 0xbf870009    ; 00814: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbeab129f    ; 00818: s_bitset1_b32 s43, 31
    dd 0xbfcb000a    ; 0081c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c1428    ; 00820: tensor_load_to_lds s[40:43], s[20:27]
    dd 0x7e000000    ; 0082c: v_nop
    dd 0xbfa00010    ; 00830: s_branch 16
    dd 0x8b2a7e38    ; 00834: s_and_b32 s42, s56, exec_lo
    dd 0xbfa1000e    ; 00838: s_cbranch_scc0 14
    dd 0x84aa8b02    ; 0083c: s_lshl_b64 s[42:43], s[2:3], 11
    dd 0x84298d29    ; 00840: s_lshl_b32 s41, s41, 13
    dd 0xa9aa2a36    ; 00844: s_add_nc_u64 s[42:43], s[54:55], s[42:43]
    dd 0xbec70045    ; 00848: s_mov_b32 s71, s69
    dd 0x8b2bff2b, 0x01ffffff    ; 0084c: s_and_b32 s43, s43, 0x1ffffff
    dd 0x8c290129    ; 00854: s_or_b32 s41, s41, s1
    dd 0xbeab129f    ; 00858: s_bitset1_b32 s43, 31
    dd 0xbecb0003    ; 0085c: s_mov_b32 s75, s3
    dd 0xbfcb000a    ; 00860: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c4428    ; 00864: tensor_load_to_lds s[40:43], s[68:75] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 00870: v_nop
    dd 0xd6350001, 0x05a1fe3b, 0x00002400    ; 00874: v_mad_u32 v1, s59, 0x2400, v104
    dd 0x84298230    ; 00880: s_lshl_b32 s41, s48, 2
    dd 0x7e000000    ; 00884: v_nop
    dd 0x7e000000    ; 00888: v_nop
    dd 0x7e000000    ; 0088c: v_nop
    dd 0xd6560023, 0x05a51a3b    ; 00890: v_lshl_or_b32 v35, s59, 13, v105
    dd 0x4a04d429    ; 00898: v_add_nc_u32_e32 v2, s41, v106
    dd 0x81292926    ; 0089c: s_add_co_i32 s41, s38, s41
    dd 0x81308130    ; 008a0: s_add_co_i32 s48, s48, 1
    dd 0x7e440229    ; 008a4: v_mov_b32_e32 v34, s41
    dd 0xd8e00a00, 0x62000002    ; 008a8: ds_load_2addr_stride64_b32 v[98:99], v2 offset1:10
    dd 0xdbfca000, 0x02000001    ; 008b0: ds_load_b128 v[2:5], v1 offset:40960
    dd 0xdbfca020, 0x06000001    ; 008b8: ds_load_b128 v[6:9], v1 offset:40992
    dd 0xd8d80000, 0x6b000022    ; 008c0: ds_load_b32 v107, v34
    dd 0xdbfc0000, 0x32000023    ; 008c8: ds_load_b128 v[50:53], v35
    dd 0xdbfc0200, 0x36000023    ; 008d0: ds_load_b128 v[54:57], v35 offset:512
    dd 0xdbfc0400, 0x3a000023    ; 008d8: ds_load_b128 v[58:61], v35 offset:1024
    dd 0xdbfc0600, 0x3e000023    ; 008e0: ds_load_b128 v[62:65], v35 offset:1536
    dd 0xdbfca040, 0x0a000001    ; 008e8: ds_load_b128 v[10:13], v1 offset:41024
    dd 0xdbfca060, 0x0e000001    ; 008f0: ds_load_b128 v[14:17], v1 offset:41056
    dd 0xdbfca900, 0x12000001    ; 008f8: ds_load_b128 v[18:21], v1 offset:43264
    dd 0xdbfca920, 0x16000001    ; 00900: ds_load_b128 v[22:25], v1 offset:43296
    dd 0xdbfca940, 0x1a000001    ; 00908: ds_load_b128 v[26:29], v1 offset:43328
    dd 0xdbfca960, 0x1e000001    ; 00910: ds_load_b128 v[30:33], v1 offset:43360
    dd 0xbf090030    ; 00918: s_cmp_ge_u32 s48, s0
    dd 0xbfc6000a    ; 0091c: s_wait_dscnt 0xa
    dd 0xd8d80000, 0x01000022    ; 00920: ds_load_b32 v1, v34
    dd 0xdbfc0e00, 0x2e000023    ; 00928: ds_load_b128 v[46:49], v35 offset:3584
    dd 0xdbfc0c00, 0x2a000023    ; 00930: ds_load_b128 v[42:45], v35 offset:3072
    dd 0xdbfc0a00, 0x26000023    ; 00938: ds_load_b128 v[38:41], v35 offset:2560
    dd 0xdbfc0800, 0x22000023    ; 00940: ds_load_b128 v[34:37], v35 offset:2048
    dd 0xbfc60009    ; 00948: s_wait_dscnt 0x9
    dd 0xcc350000, 0x0202c56b, 0xcc33005a, 0x056a0532    ; 0094c: v_wmma_scale_f32_16x16x128_f8f6f4 v[90:97], v[50:65], v[2:17], v[90:97], v107, v98
    dd 0xbfc60004    ; 0095c: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0202c76b, 0xcc33004a, 0x052a2532    ; 00960: v_wmma_scale_f32_16x16x128_f8f6f4 v[74:81], v[50:65], v[18:33], v[74:81], v107, v99
    dd 0xbfc60000    ; 00970: s_wait_dscnt 0x0
    dd 0xbfa2ff89    ; 00974: s_cbranch_scc1 65417
    dd 0x89822702    ; 00978: s_min_u32 s2, s2, s39
    dd 0xbf870499    ; 0097c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81823002    ; 00980: s_sub_co_i32 s2, s2, s48
    dd 0xbf088202    ; 00984: s_cmp_gt_u32 s2, 2
    dd 0xbfa2ff82    ; 00988: s_cbranch_scc1 65410
    dd 0xbf028102    ; 0098c: s_cmp_gt_i32 s2, 1
    dd 0xbfa20004    ; 00990: s_cbranch_scc1 4
    dd 0xbf078102    ; 00994: s_cmp_lg_u32 s2, 1
    dd 0xbfa20004    ; 00998: s_cbranch_scc1 4
    dd 0xbfcb0001    ; 0099c: s_wait_tensorcnt 0x1
    dd 0xbfa0ff7d    ; 009a0: s_branch 65405
    dd 0xbfcb0002    ; 009a4: s_wait_tensorcnt 0x2
    dd 0xbfa0ff7b    ; 009a8: s_branch 65403
    dd 0xbfcb0000    ; 009ac: s_wait_tensorcnt 0x0
    dd 0xbfa0ff79    ; 009b0: s_branch 65401
    dd 0xbfcb0000    ; 009b4: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 009b8: s_barrier_signal -1
    dd 0x8b6a417e    ; 009bc: s_and_b32 vcc_lo, exec_lo, s65
    dd 0xbf94ffff    ; 009c0: s_barrier_wait 0xffff
    dd 0xbfa309f3    ; 009c4: s_cbranch_vccz 2547
    dd 0xbf08bf21    ; 009c8: s_cmp_gt_u32 s33, 63
    dd 0x7e000000    ; 009cc: v_nop
    dd 0x7e000000    ; 009d0: v_nop
    dd 0x7e000000    ; 009d4: v_nop
    dd 0x3206ce84    ; 009d8: v_lshrrev_b32_e32 v3, 4, v103
    dd 0x981480c1    ; 009dc: s_cselect_b32 s20, -1, 0
    dd 0x84028524    ; 009e0: s_lshl_b32 s2, s36, 5
    dd 0xbf078040    ; 009e4: s_cmp_lg_u32 s64, 0
    dd 0xbfa1002c    ; 009e8: s_cbranch_scc0 44
    dd 0x8b01c240    ; 009ec: s_and_b32 s1, s64, -2
    dd 0x8c000232    ; 009f0: s_or_b32 s0, s50, s2
    dd 0xbf078201    ; 009f4: s_cmp_lg_u32 s1, 2
    dd 0xbfa200a2    ; 009f8: s_cbranch_scc1 162
    dd 0x96013e2f    ; 009fc: s_mul_i32 s1, s47, s62
    dd 0xcf452082, 0x00030022, 0x02546401    ; 00a00: v_dual_lshlrev_b32 v1, 2, v3 :: v_dual_bitop2_b32 v2, s34, v100 bitop3:0x54
    dd 0x81000001    ; 00a0c: s_add_co_i32 s0, s1, s0
    dd 0xbf068340    ; 00a10: s_cmp_eq_u32 s64, 3
    dd 0x980480c1    ; 00a14: s_cselect_b32 s4, -1, 0
    dd 0x9300ff00, 0x00040005    ; 00a18: s_bfe_u32 s0, s0, 0x40005
    dd 0x7c98042e    ; 00a20: v_cmp_gt_u32_e32 vcc_lo, s46, v2
    dd 0xbf0a8e00    ; 00a24: s_cmp_lt_u32 s0, 14
    dd 0x980380c1    ; 00a28: s_cselect_b32 s3, -1, 0
    dd 0x84008400    ; 00a2c: s_lshl_b32 s0, s0, 4
    dd 0x8c066a14    ; 00a30: s_or_b32 s6, s20, vcc_lo
    dd 0x8105ff00, 0x7fffff20    ; 00a34: s_add_co_i32 s5, s0, 0x7fffff20
    dd 0x8100ff00, 0x7fffff28    ; 00a3c: s_add_co_i32 s0, s0, 0x7fffff28
    dd 0x382a0205    ; 00a44: v_or_b32_e32 v21, s5, v1
    dd 0xcf452083, 0x00030000, 0x14540101    ; 00a48: v_dual_lshlrev_b32 v1, 3, v3 :: v_dual_bitop2_b32 v20, s0, v1 bitop3:0x54
    dd 0xd44a0000, 0x02020680    ; 00a54: v_cmp_eq_u32_e64 s0, 0, v3
    dd 0xbe852006    ; 00a5c: s_and_saveexec_b32 s5, s6
    dd 0xbfa505f2    ; 00a60: s_cbranch_execz 1522
    dd 0x8b067e04    ; 00a64: s_and_b32 s6, s4, exec_lo
    dd 0xbfa10400    ; 00a68: s_cbranch_scc0 1024
    dd 0x7e060280    ; 00a6c: v_mov_b32_e32 v3, 0
    dd 0xbe860003    ; 00a70: s_mov_b32 s6, s3
    dd 0xbf8700c1    ; 00a74: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xd6520004, 0x01310502    ; 00a78: v_lshl_add_u64 v[4:5], v[2:3], 2, s[76:77]
    dd 0xee05007c, 0x00000002, 0x00000004    ; 00a80: global_load_b32 v2, v[4:5], off
    dd 0xbfc00000    ; 00a8c: s_wait_loadcnt 0x0
    dd 0x3e040488    ; 00a90: v_lshlrev_b64_e32 v[2:3], 8, v[2:3]
    dd 0x5024041e    ; 00a94: v_add_nc_u64_e32 v[18:19], s[30:31], v[2:3]
    dd 0xbfa003f6    ; 00a98: s_branch 1014
    dd 0xbf068033    ; 00a9c: s_cmp_eq_u32 s51, 0
    dd 0xbfa20318    ; 00aa0: s_cbranch_scc1 792
    dd 0x1602ccff, 0x00000090    ; 00aa4: v_mul_u32_u24_e32 v1, 0x90, v102
    dd 0xb83a0090    ; 00aac: s_mulk_i32 s58, 0x90
    dd 0x84008624    ; 00ab0: s_lshl_b32 s0, s36, 6
    dd 0xd76d0002, 0x0202b75a    ; 00ab4: v_cvt_pk_bf16_f32 v2, v90, v91
    dd 0x81003a00    ; 00abc: s_add_co_i32 s0, s0, s58
    dd 0xd76d0003, 0x0202bb5c    ; 00ac0: v_cvt_pk_bf16_f32 v3, v92, v93
    dd 0xd6550001, 0x05960200    ; 00ac8: v_add3_u32 v1, s0, v1, v101
    dd 0xd76d0004, 0x0202bf5e    ; 00ad0: v_cvt_pk_bf16_f32 v4, v94, v95
    dd 0xd76d0005, 0x0202c360    ; 00ad8: v_cvt_pk_bf16_f32 v5, v96, v97
    dd 0xd76d0006, 0x0202a752    ; 00ae0: v_cvt_pk_bf16_f32 v6, v82, v83
    dd 0xd76d0007, 0x0202ab54    ; 00ae8: v_cvt_pk_bf16_f32 v7, v84, v85
    dd 0xd76d0008, 0x0202af56    ; 00af0: v_cvt_pk_bf16_f32 v8, v86, v87
    dd 0xd76d0009, 0x0202b358    ; 00af8: v_cvt_pk_bf16_f32 v9, v88, v89
    dd 0xdb7c0000, 0x00000201    ; 00b00: ds_store_b128 v1, v[2:5]
    dd 0xdb7c0020, 0x00000601    ; 00b08: ds_store_b128 v1, v[6:9] offset:32
    dd 0xd76d0002, 0x0202974a    ; 00b10: v_cvt_pk_bf16_f32 v2, v74, v75
    dd 0xd76d0003, 0x02029b4c    ; 00b18: v_cvt_pk_bf16_f32 v3, v76, v77
    dd 0xd76d0004, 0x02029f4e    ; 00b20: v_cvt_pk_bf16_f32 v4, v78, v79
    dd 0xd76d0005, 0x0202a350    ; 00b28: v_cvt_pk_bf16_f32 v5, v80, v81
    dd 0xd76d0006, 0x02028742    ; 00b30: v_cvt_pk_bf16_f32 v6, v66, v67
    dd 0xd76d0007, 0x02028b44    ; 00b38: v_cvt_pk_bf16_f32 v7, v68, v69
    dd 0xd76d0008, 0x02028f46    ; 00b40: v_cvt_pk_bf16_f32 v8, v70, v71
    dd 0xd76d0009, 0x02029348    ; 00b48: v_cvt_pk_bf16_f32 v9, v72, v73
    dd 0xdb7c0900, 0x00000201    ; 00b50: ds_store_b128 v1, v[2:5] offset:2304
    dd 0xdb7c0920, 0x00000601    ; 00b58: ds_store_b128 v1, v[6:9] offset:2336
    dd 0xbfc60000    ; 00b60: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 00b64: s_barrier_signal -1
    dd 0xcf212080, 0x00000087, 0x01400003    ; 00b68: v_dual_mov_b32 v3, 0 :: v_dual_bitop2_b32 v1, 7, v0 bitop3:0x40
    dd 0xaa803e3c    ; 00b74: s_mul_u64 s[0:1], s[60:61], s[62:63]
    dd 0xbeb30080    ; 00b78: s_mov_b32 s51, 0
    dd 0x84808100    ; 00b7c: s_lshl_b64 s[0:1], s[0:1], 1
    dd 0xbf8704d1    ; 00b80: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf455084, 0x00010083, 0x04000002    ; 00b84: v_dual_lshlrev_b32 v2, 4, v1 :: v_dual_lshrrev_b32 v4, 3, v0
    dd 0xa980002c    ; 00b90: s_add_nc_u64 s[0:1], s[44:45], s[0:1]
    dd 0x84828132    ; 00b94: s_lshl_b64 s[2:3], s[50:51], 1
    dd 0x8b6a147e    ; 00b98: s_and_b32 vcc_lo, exec_lo, s20
    dd 0xa9800200    ; 00b9c: s_add_nc_u64 s[0:1], s[0:1], s[2:3]
    dd 0x50000400    ; 00ba0: v_add_nc_u64_e32 v[0:1], s[0:1], v[2:3]
    dd 0xbf94ffff    ; 00ba4: s_barrier_wait 0xffff
    dd 0xbfa30363    ; 00ba8: s_cbranch_vccz 867
    dd 0xd60b000e, 0x0409ff04, 0x00000090    ; 00bac: v_mad_u32_u24 v14, v4, 0x90, v2
    dd 0x4a240822    ; 00bb8: v_add_nc_u32_e32 v18, s34, v4
    dd 0xdbfc0000, 0x0200000e    ; 00bbc: ds_load_b128 v[2:5], v14
    dd 0xdbfc0900, 0x0600000e    ; 00bc4: ds_load_b128 v[6:9], v14 offset:2304
    dd 0xdbfc1200, 0x0a00000e    ; 00bcc: ds_load_b128 v[10:13], v14 offset:4608
    dd 0xdbfc1b00, 0x0e00000e    ; 00bd4: ds_load_b128 v[14:17], v14 offset:6912
    dd 0xcf410090, 0x001200a0, 0x16001214    ; 00bdc: v_dual_add_nc_u32 v20, 16, v18 :: v_dual_add_nc_u32 v22, 32, v18
    dd 0x4a3024b0    ; 00be8: v_add_nc_u32_e32 v24, 48, v18
    dd 0xd6fa0012, 0x02022431    ; 00bec: v_mad_nc_u64_u32 v[18:19], s49, v18, 0
    dd 0xbf870213    ; 00bf4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6fa0014, 0x02022831    ; 00bf8: v_mad_nc_u64_u32 v[20:21], s49, v20, 0
    dd 0xd6fa0016, 0x02022c31    ; 00c00: v_mad_nc_u64_u32 v[22:23], s49, v22, 0
    dd 0xbf870214    ; 00c08: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6fa0018, 0x02023031    ; 00c0c: v_mad_nc_u64_u32 v[24:25], s49, v24, 0
    dd 0xd6520012, 0x04010312    ; 00c14: v_lshl_add_u64 v[18:19], v[18:19], 1, v[0:1]
    dd 0xbf870214    ; 00c1c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6520014, 0x04010314    ; 00c20: v_lshl_add_u64 v[20:21], v[20:21], 1, v[0:1]
    dd 0xd6520016, 0x04010316    ; 00c28: v_lshl_add_u64 v[22:23], v[22:23], 1, v[0:1]
    dd 0xbf870004    ; 00c30: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6520000, 0x04010318    ; 00c34: v_lshl_add_u64 v[0:1], v[24:25], 1, v[0:1]
    dd 0xbfc60003    ; 00c3c: s_wait_dscnt 0x3
    dd 0xee07407c, 0x01000000, 0x00000012    ; 00c40: global_store_b128 v[18:19], v[2:5], off
    dd 0xbfc60002    ; 00c4c: s_wait_dscnt 0x2
    dd 0xee07407c, 0x03000000, 0x00000014    ; 00c50: global_store_b128 v[20:21], v[6:9], off
    dd 0xbfc60001    ; 00c5c: s_wait_dscnt 0x1
    dd 0xee07407c, 0x05000000, 0x00000016    ; 00c60: global_store_b128 v[22:23], v[10:13], off
    dd 0xbfc60000    ; 00c6c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x07000000, 0x00000000    ; 00c70: global_store_b128 v[0:1], v[14:17], off
    dd 0xbfb60003    ; 00c7c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 00c80: s_endpgm
    dd 0xbf078140    ; 00c84: s_cmp_lg_u32 s64, 1
    dd 0xbfa20942    ; 00c88: s_cbranch_scc1 2370
    dd 0xbf10800c    ; 00c8c: s_cmp_eq_u64 s[12:13], 0
    dd 0xbe820180    ; 00c90: s_mov_b64 s[2:3], 0
    dd 0xbfa20004    ; 00c94: s_cbranch_scc1 4
    dd 0xaa823e3c    ; 00c98: s_mul_u64 s[2:3], s[60:61], s[62:63]
    dd 0xbf870499    ; 00c9c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x84828202    ; 00ca0: s_lshl_b64 s[2:3], s[2:3], 2
    dd 0xa982020c    ; 00ca4: s_add_nc_u64 s[2:3], s[12:13], s[2:3]
    dd 0xcf452083, 0x00030022, 0x02546401    ; 00ca8: v_dual_lshlrev_b32 v1, 3, v3 :: v_dual_bitop2_b32 v2, s34, v100 bitop3:0x54
    dd 0xbf108002    ; 00cb4: s_cmp_eq_u64 s[2:3], 0
    dd 0xbe810080    ; 00cb8: s_mov_b32 s1, 0
    dd 0xd6560004, 0x05950c24    ; 00cbc: v_lshl_or_b32 v4, s36, 6, v101
    dd 0xbf8704b2    ; 00cc4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c98042e    ; 00cc8: v_cmp_gt_u32_e32 vcc_lo, s46, v2
    dd 0x980c80c1    ; 00ccc: s_cselect_b32 s12, -1, 0
    dd 0x84808200    ; 00cd0: s_lshl_b64 s[0:1], s[0:1], 2
    dd 0xa9800002    ; 00cd4: s_add_nc_u64 s[0:1], s[2:3], s[0:1]
    dd 0x8c036a14    ; 00cd8: s_or_b32 s3, s20, vcc_lo
    dd 0xbf870009    ; 00cdc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe822003    ; 00ce0: s_and_saveexec_b32 s2, s3
    dd 0xbfa500f9    ; 00ce4: s_cbranch_execz 249
    dd 0xd6fa0002, 0x02020431    ; 00ce8: v_mad_nc_u64_u32 v[2:3], s49, v2, 0
    dd 0x8b6a0c7e    ; 00cf0: s_and_b32 vcc_lo, exec_lo, s12
    dd 0xbf870001    ; 00cf4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x00010502    ; 00cf8: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0xbfa40015    ; 00d00: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 00d04: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 00d0c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x501c0d02    ; 00d10: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 00d14: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000100e    ; 00d18: global_load_b128 v[6:9], v[14:15], off offset:16
    dd 0xee05c07c, 0x0000000a, 0x0000000e    ; 00d24: global_load_b128 v[10:13], v[14:15], off
    dd 0xbfc00001    ; 00d30: s_wait_loadcnt 0x1
    dd 0xcc29405e, 0x1a020d5e    ; 00d34: v_pk_add_f32 v[94:95], v[94:95], v[6:7]
    dd 0xcc294060, 0x1a021160    ; 00d3c: v_pk_add_f32 v[96:97], v[96:97], v[8:9]
    dd 0xbfc00000    ; 00d44: s_wait_loadcnt 0x0
    dd 0xcc29405c, 0x1a02195c    ; 00d48: v_pk_add_f32 v[92:93], v[92:93], v[12:13]
    dd 0xcc29405a, 0x1a02155a    ; 00d50: v_pk_add_f32 v[90:91], v[90:91], v[10:11]
    dd 0xbf870111    ; 00d58: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100005, 0x0205215a    ; 00d5c: v_bfe_u32 v5, v90, 16, 1
    dd 0xd6100006, 0x0205215b    ; 00d64: v_bfe_u32 v6, v91, 16, 1
    dd 0xbf870004    ; 00d6c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100007, 0x0205215c    ; 00d70: v_bfe_u32 v7, v92, 16, 1
    dd 0xd6100008, 0x0205215d    ; 00d78: v_bfe_u32 v8, v93, 16, 1
    dd 0xd6100009, 0x0205215e    ; 00d80: v_bfe_u32 v9, v94, 16, 1
    dd 0xd6550005, 0x03fe0b5a, 0x00007fff    ; 00d88: v_add3_u32 v5, v90, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d5b, 0x00007fff    ; 00d94: v_add3_u32 v6, v91, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f5c, 0x00007fff    ; 00da0: v_add3_u32 v7, v92, v7, 0x7fff
    dd 0xd6550008, 0x03fe115d, 0x00007fff    ; 00dac: v_add3_u32 v8, v93, v8, 0x7fff
    dd 0xd610000d, 0x02052161    ; 00db8: v_bfe_u32 v13, v97, 16, 1
    dd 0xbe8300ff, 0xffff0000    ; 00dc0: s_mov_b32 s3, 0xffff0000
    dd 0xbf870099    ; 00dc8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552090, 0x00050003, 0x0a400605    ; 00dcc: v_dual_lshrrev_b32 v5, 16, v5 :: v_dual_bitop2_b32 v10, s3, v6 bitop3:0x40
    dd 0x7c9a0aff, 0x00008000    ; 00dd8: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0xcf549090, 0x00070080, 0x0b6a0507    ; 00de0: v_dual_lshrrev_b32 v7, 16, v7 :: v_dual_cndmask_b32 v11, 0, v5, vcc_lo
    dd 0x7c820cff, 0x8000ffff    ; 00dec: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0xd6550005, 0x03fe135e, 0x00007fff    ; 00df4: v_add3_u32 v5, v94, v9, 0x7fff
    dd 0xd6100009, 0x0205215f    ; 00e00: v_bfe_u32 v9, v95, 16, 1
    dd 0xbe8300ff, 0xffff0000    ; 00e08: s_mov_b32 s3, 0xffff0000
    dd 0xbf870009    ; 00e10: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a0a0003, 0x0c400806    ; 00e14: v_dual_cndmask_b32 v6, 0, v10, vcc_lo :: v_dual_bitop2_b32 v12, s3, v8 bitop3:0x40
    dd 0x7c9a0eff, 0x00008000    ; 00e20: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v7
    dd 0xd610000a, 0x02052160    ; 00e28: v_bfe_u32 v10, v96, 16, 1
    dd 0x320a0a90    ; 00e30: v_lshrrev_b32_e32 v5, 16, v5
    dd 0xd6550009, 0x03fe135f, 0x00007fff    ; 00e34: v_add3_u32 v9, v95, v9, 0x7fff
    dd 0x020e0e80    ; 00e40: v_cndmask_b32_e32 v7, 0, v7, vcc_lo
    dd 0x7c8210ff, 0x8000ffff    ; 00e44: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v8
    dd 0xd655000a, 0x03fe1560, 0x00007fff    ; 00e4c: v_add3_u32 v10, v96, v10, 0x7fff
    dd 0xcf252080, 0x6a0c010b, 0x06540608    ; 00e58: v_dual_cndmask_b32 v8, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v11, v6 bitop3:0x54
    dd 0x7c9a0aff, 0x00008000    ; 00e64: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0xd655000c, 0x03fe1b61, 0x00007fff    ; 00e6c: v_add3_u32 v12, v97, v13, 0x7fff
    dd 0xbe8300ff, 0xffff0000    ; 00e78: s_mov_b32 s3, 0xffff0000
    dd 0xbf870009    ; 00e80: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x000a0003, 0x0d40090a    ; 00e84: v_dual_lshrrev_b32 v10, 16, v10 :: v_dual_bitop2_b32 v13, s3, v9 bitop3:0x40
    dd 0xcf252080, 0x6a050107, 0x0754080e    ; 00e90: v_dual_cndmask_b32 v14, 0, v5, vcc_lo :: v_dual_bitop2_b32 v7, v7, v8 bitop3:0x54
    dd 0x7c8212ff, 0x8000ffff    ; 00e9c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0xbe8300ff, 0xffff0000    ; 00ea4: s_mov_b32 s3, 0xffff0000
    dd 0xbf870483    ; 00eac: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a0d0003, 0x05400c09    ; 00eb0: v_dual_cndmask_b32 v9, 0, v13, vcc_lo :: v_dual_bitop2_b32 v5, s3, v12 bitop3:0x40
    dd 0x7c9a14ff, 0x00008000    ; 00ebc: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xbf870222    ; 00ec4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf252080, 0x6a0a010e, 0x0854090a    ; 00ec8: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v8, v14, v9 bitop3:0x54
    dd 0x7c8218ff, 0x8000ffff    ; 00ed4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v12
    dd 0x02180a80    ; 00edc: v_cndmask_b32_e32 v12, 0, v5, vcc_lo
    dd 0xd60b0005, 0x0411ff64, 0x00000090    ; 00ee0: v_mad_u32_u24 v5, v100, 0x90, v4
    dd 0x8b6a0c7e    ; 00eec: s_and_b32 vcc_lo, exec_lo, s12
    dd 0xbf870002    ; 00ef0: s_delay_alu instid0(VALU_DEP_2)
    dd 0x3812190a    ; 00ef4: v_or_b32_e32 v9, v10, v12
    dd 0xdb7c0000, 0x00000605    ; 00ef8: ds_store_b128 v5, v[6:9]
    dd 0xbfa40015    ; 00f00: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 00f04: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 00f0c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040d02    ; 00f10: v_add_nc_u64_e32 v[2:3], v[2:3], v[6:7]
    dd 0xbf850001    ; 00f14: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x00005002    ; 00f18: global_load_b128 v[6:9], v[2:3], off offset:80
    dd 0xee05c07c, 0x0000000a, 0x00004002    ; 00f24: global_load_b128 v[10:13], v[2:3], off offset:64
    dd 0xbfc00001    ; 00f30: s_wait_loadcnt 0x1
    dd 0xcc294056, 0x1a020d56    ; 00f34: v_pk_add_f32 v[86:87], v[86:87], v[6:7]
    dd 0xcc294058, 0x1a021158    ; 00f3c: v_pk_add_f32 v[88:89], v[88:89], v[8:9]
    dd 0xbfc00000    ; 00f44: s_wait_loadcnt 0x0
    dd 0xcc294054, 0x1a021954    ; 00f48: v_pk_add_f32 v[84:85], v[84:85], v[12:13]
    dd 0xcc294052, 0x1a021552    ; 00f50: v_pk_add_f32 v[82:83], v[82:83], v[10:11]
    dd 0xbf870111    ; 00f58: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100002, 0x02052152    ; 00f5c: v_bfe_u32 v2, v82, 16, 1
    dd 0xd6100003, 0x02052153    ; 00f64: v_bfe_u32 v3, v83, 16, 1
    dd 0xbf870004    ; 00f6c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100006, 0x02052154    ; 00f70: v_bfe_u32 v6, v84, 16, 1
    dd 0xd6100007, 0x02052155    ; 00f78: v_bfe_u32 v7, v85, 16, 1
    dd 0xd6100008, 0x02052156    ; 00f80: v_bfe_u32 v8, v86, 16, 1
    dd 0xd6550002, 0x03fe0552, 0x00007fff    ; 00f88: v_add3_u32 v2, v82, v2, 0x7fff
    dd 0xd6550003, 0x03fe0753, 0x00007fff    ; 00f94: v_add3_u32 v3, v83, v3, 0x7fff
    dd 0xd6550006, 0x03fe0d54, 0x00007fff    ; 00fa0: v_add3_u32 v6, v84, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f55, 0x00007fff    ; 00fac: v_add3_u32 v7, v85, v7, 0x7fff
    dd 0xd6550008, 0x03fe1156, 0x00007fff    ; 00fb8: v_add3_u32 v8, v86, v8, 0x7fff
    dd 0xbe8300ff, 0xffff0000    ; 00fc4: s_mov_b32 s3, 0xffff0000
    dd 0xbf870249    ; 00fcc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf552090, 0x00020003, 0x09400302    ; 00fd0: v_dual_lshrrev_b32 v2, 16, v2 :: v_dual_bitop2_b32 v9, s3, v3 bitop3:0x40
    dd 0xd610000a, 0x02052158    ; 00fdc: v_bfe_u32 v10, v88, 16, 1
    dd 0xd610000c, 0x02052159    ; 00fe4: v_bfe_u32 v12, v89, 16, 1
    dd 0x36160eff, 0xffff0000    ; 00fec: v_and_b32_e32 v11, 0xffff0000, v7
    dd 0x7c9a04ff, 0x00008000    ; 00ff4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0x32101090    ; 00ffc: v_lshrrev_b32_e32 v8, 16, v8
    dd 0xd655000a, 0x03fe1558, 0x00007fff    ; 01000: v_add3_u32 v10, v88, v10, 0x7fff
    dd 0x02040480    ; 0100c: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8206ff, 0x8000ffff    ; 01010: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v3
    dd 0xca6a1280, 0x03060c90    ; 01018: v_dual_cndmask_b32 v3, 0, v9 :: v_dual_lshrrev_b32 v6, 16, v6
    dd 0xbf870141    ; 01020: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0x7c9a0cff, 0x00008000    ; 01024: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0x02120c80    ; 0102c: v_cndmask_b32_e32 v9, 0, v6, vcc_lo
    dd 0xd6100006, 0x02052157    ; 01030: v_bfe_u32 v6, v87, 16, 1
    dd 0x7c820eff, 0x8000ffff    ; 01038: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xd6550006, 0x03fe0d57, 0x00007fff    ; 01040: v_add3_u32 v6, v87, v6, 0x7fff
    dd 0x020e1680    ; 0104c: v_cndmask_b32_e32 v7, 0, v11, vcc_lo
    dd 0x7c9a10ff, 0x00008000    ; 01050: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0xd655000b, 0x03fe1959, 0x00007fff    ; 01058: v_add3_u32 v11, v89, v12, 0x7fff
    dd 0x32141490    ; 01064: v_lshrrev_b32_e32 v10, 16, v10
    dd 0x36180cff, 0xffff0000    ; 01068: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0xcf252080, 0x6a080109, 0x07540708    ; 01070: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_bitop2_b32 v7, v9, v7 bitop3:0x54
    dd 0x7c820cff, 0x8000ffff    ; 0107c: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0x361a16ff, 0xffff0000    ; 01084: v_and_b32_e32 v13, 0xffff0000, v11
    dd 0xbf870124    ; 0108c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x6a0c0102, 0x0654030c    ; 01090: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v2, v3 bitop3:0x54
    dd 0x7c9a14ff, 0x00008000    ; 0109c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v10
    dd 0xcf252080, 0x6a0a0108, 0x08540c0a    ; 010a4: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v8, v8, v12 bitop3:0x54
    dd 0x7c8216ff, 0x8000ffff    ; 010b0: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v11
    dd 0x02161a80    ; 010b8: v_cndmask_b32_e32 v11, 0, v13, vcc_lo
    dd 0xbf870001    ; 010bc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x3812170a    ; 010c0: v_or_b32_e32 v9, v10, v11
    dd 0xdb7c0020, 0x00000605    ; 010c4: ds_store_b128 v5, v[6:9] offset:32
    dd 0x8c7e027e    ; 010cc: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6580002, 0x02404564    ; 010d0: v_or3_b32 v2, v100, s34, 16
    dd 0xbf8704a1    ; 010d8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c98042e    ; 010dc: v_cmp_gt_u32_e32 vcc_lo, s46, v2
    dd 0x8c036a14    ; 010e0: s_or_b32 s3, s20, vcc_lo
    dd 0xbe822003    ; 010e4: s_and_saveexec_b32 s2, s3
    dd 0xbfa500f7    ; 010e8: s_cbranch_execz 247
    dd 0xd6fa0002, 0x02020431    ; 010ec: v_mad_nc_u64_u32 v[2:3], s49, v2, 0
    dd 0x8b6a0c7e    ; 010f4: s_and_b32 vcc_lo, exec_lo, s12
    dd 0xbf870001    ; 010f8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x00010502    ; 010fc: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0xbfa40015    ; 01104: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 01108: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 01110: s_delay_alu instid0(VALU_DEP_1)
    dd 0x501c0d02    ; 01114: v_add_nc_u64_e32 v[14:15], v[2:3], v[6:7]
    dd 0xbf850001    ; 01118: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000100e    ; 0111c: global_load_b128 v[6:9], v[14:15], off offset:16
    dd 0xee05c07c, 0x0000000a, 0x0000000e    ; 01128: global_load_b128 v[10:13], v[14:15], off
    dd 0xbfc00001    ; 01134: s_wait_loadcnt 0x1
    dd 0xcc29404e, 0x1a020d4e    ; 01138: v_pk_add_f32 v[78:79], v[78:79], v[6:7]
    dd 0xcc294050, 0x1a021150    ; 01140: v_pk_add_f32 v[80:81], v[80:81], v[8:9]
    dd 0xbfc00000    ; 01148: s_wait_loadcnt 0x0
    dd 0xcc29404c, 0x1a02194c    ; 0114c: v_pk_add_f32 v[76:77], v[76:77], v[12:13]
    dd 0xcc29404a, 0x1a02154a    ; 01154: v_pk_add_f32 v[74:75], v[74:75], v[10:11]
    dd 0xbf870111    ; 0115c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100005, 0x0205214a    ; 01160: v_bfe_u32 v5, v74, 16, 1
    dd 0xd6100006, 0x0205214b    ; 01168: v_bfe_u32 v6, v75, 16, 1
    dd 0xbf870004    ; 01170: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100007, 0x0205214c    ; 01174: v_bfe_u32 v7, v76, 16, 1
    dd 0xd6100008, 0x0205214d    ; 0117c: v_bfe_u32 v8, v77, 16, 1
    dd 0xd6100009, 0x0205214e    ; 01184: v_bfe_u32 v9, v78, 16, 1
    dd 0xd6550005, 0x03fe0b4a, 0x00007fff    ; 0118c: v_add3_u32 v5, v74, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d4b, 0x00007fff    ; 01198: v_add3_u32 v6, v75, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f4c, 0x00007fff    ; 011a4: v_add3_u32 v7, v76, v7, 0x7fff
    dd 0xd6550008, 0x03fe114d, 0x00007fff    ; 011b0: v_add3_u32 v8, v77, v8, 0x7fff
    dd 0xd6550009, 0x03fe134e, 0x00007fff    ; 011bc: v_add3_u32 v9, v78, v9, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 011c8: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704b9    ; 011d0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00050000, 0x0a400605    ; 011d4: v_dual_lshrrev_b32 v5, 16, v5 :: v_dual_bitop2_b32 v10, s0, v6 bitop3:0x40
    dd 0xd610000b, 0x02052150    ; 011e0: v_bfe_u32 v11, v80, 16, 1
    dd 0xbe8000ff, 0xffff0000    ; 011e8: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00090000, 0x0c400809    ; 011f0: v_dual_lshrrev_b32 v9, 16, v9 :: v_dual_bitop2_b32 v12, s0, v8 bitop3:0x40
    dd 0xbf870003    ; 011fc: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7c9a0aff, 0x00008000    ; 01200: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v5
    dd 0x320e0e90    ; 01208: v_lshrrev_b32_e32 v7, 16, v7
    dd 0xd610000d, 0x02052151    ; 0120c: v_bfe_u32 v13, v81, 16, 1
    dd 0xd655000b, 0x03fe1750, 0x00007fff    ; 01214: v_add3_u32 v11, v80, v11, 0x7fff
    dd 0xd60b0004, 0x0411ff64, 0x00000090    ; 01220: v_mad_u32_u24 v4, v100, 0x90, v4
    dd 0x020a0a80    ; 0122c: v_cndmask_b32_e32 v5, 0, v5, vcc_lo
    dd 0x7c820cff, 0x8000ffff    ; 01230: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v6
    dd 0x020c1480    ; 01238: v_cndmask_b32_e32 v6, 0, v10, vcc_lo
    dd 0x7c9a0eff, 0x00008000    ; 0123c: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v7
    dd 0xd610000a, 0x0205214f    ; 01244: v_bfe_u32 v10, v79, 16, 1
    dd 0x020e0e80    ; 0124c: v_cndmask_b32_e32 v7, 0, v7, vcc_lo
    dd 0x7c8210ff, 0x8000ffff    ; 01250: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v8
    dd 0xbf8704d3    ; 01258: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xd655000a, 0x03fe154f, 0x00007fff    ; 0125c: v_add3_u32 v10, v79, v10, 0x7fff
    dd 0xcf252080, 0x6a0c0105, 0x06540608    ; 01268: v_dual_cndmask_b32 v8, 0, v12, vcc_lo :: v_dual_bitop2_b32 v6, v5, v6 bitop3:0x54
    dd 0x7c9a12ff, 0x00008000    ; 01274: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v9
    dd 0xd655000c, 0x03fe1b51, 0x00007fff    ; 0127c: v_add3_u32 v12, v81, v13, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 01288: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x000b0000, 0x0d400a0b    ; 01290: v_dual_lshrrev_b32 v11, 16, v11 :: v_dual_bitop2_b32 v13, s0, v10 bitop3:0x40
    dd 0xcf252080, 0x6a090107, 0x07540809    ; 0129c: v_dual_cndmask_b32 v9, 0, v9, vcc_lo :: v_dual_bitop2_b32 v7, v7, v8 bitop3:0x54
    dd 0x7c8214ff, 0x8000ffff    ; 012a8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v10
    dd 0xbe8000ff, 0xffff0000    ; 012b0: s_mov_b32 s0, 0xffff0000
    dd 0xbf870483    ; 012b8: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a0d0000, 0x0e400c0a    ; 012bc: v_dual_cndmask_b32 v10, 0, v13, vcc_lo :: v_dual_bitop2_b32 v14, s0, v12 bitop3:0x40
    dd 0x7c9a16ff, 0x00008000    ; 012c8: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v11
    dd 0xbf870222    ; 012d0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf252080, 0x6a0b0109, 0x08540a0b    ; 012d4: v_dual_cndmask_b32 v11, 0, v11, vcc_lo :: v_dual_bitop2_b32 v8, v9, v10 bitop3:0x54
    dd 0x7c8218ff, 0x8000ffff    ; 012e0: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v12
    dd 0x02181c80    ; 012e8: v_cndmask_b32_e32 v12, 0, v14, vcc_lo
    dd 0x8b6a0c7e    ; 012ec: s_and_b32 vcc_lo, exec_lo, s12
    dd 0xbf870001    ; 012f0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x3812190b    ; 012f4: v_or_b32_e32 v9, v11, v12
    dd 0xdb7c0900, 0x00000604    ; 012f8: ds_store_b128 v4, v[6:9] offset:2304
    dd 0xbfa40015    ; 01300: s_cbranch_vccnz 21
    dd 0xca220080, 0x07060282    ; 01304: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 0130c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040d02    ; 01310: v_add_nc_u64_e32 v[2:3], v[2:3], v[6:7]
    dd 0xbf850001    ; 01314: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x00005002    ; 01318: global_load_b128 v[6:9], v[2:3], off offset:80
    dd 0xee05c07c, 0x0000000a, 0x00004002    ; 01324: global_load_b128 v[10:13], v[2:3], off offset:64
    dd 0xbfc00001    ; 01330: s_wait_loadcnt 0x1
    dd 0xcc294046, 0x1a020d46    ; 01334: v_pk_add_f32 v[70:71], v[70:71], v[6:7]
    dd 0xcc294048, 0x1a021148    ; 0133c: v_pk_add_f32 v[72:73], v[72:73], v[8:9]
    dd 0xbfc00000    ; 01344: s_wait_loadcnt 0x0
    dd 0xcc294044, 0x1a021944    ; 01348: v_pk_add_f32 v[68:69], v[68:69], v[12:13]
    dd 0xcc294042, 0x1a021542    ; 01350: v_pk_add_f32 v[66:67], v[66:67], v[10:11]
    dd 0xbf870111    ; 01358: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100001, 0x02052142    ; 0135c: v_bfe_u32 v1, v66, 16, 1
    dd 0xd6100002, 0x02052143    ; 01364: v_bfe_u32 v2, v67, 16, 1
    dd 0xbf870004    ; 0136c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6100003, 0x02052144    ; 01370: v_bfe_u32 v3, v68, 16, 1
    dd 0xd6100005, 0x02052145    ; 01378: v_bfe_u32 v5, v69, 16, 1
    dd 0xd6100006, 0x02052146    ; 01380: v_bfe_u32 v6, v70, 16, 1
    dd 0xd6550001, 0x03fe0342, 0x00007fff    ; 01388: v_add3_u32 v1, v66, v1, 0x7fff
    dd 0xd6550002, 0x03fe0543, 0x00007fff    ; 01394: v_add3_u32 v2, v67, v2, 0x7fff
    dd 0xd6550003, 0x03fe0744, 0x00007fff    ; 013a0: v_add3_u32 v3, v68, v3, 0x7fff
    dd 0xd6550005, 0x03fe0b45, 0x00007fff    ; 013ac: v_add3_u32 v5, v69, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d46, 0x00007fff    ; 013b8: v_add3_u32 v6, v70, v6, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 013c4: s_mov_b32 s0, 0xffff0000
    dd 0xbf870249    ; 013cc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf552090, 0x00010000, 0x07400201    ; 013d0: v_dual_lshrrev_b32 v1, 16, v1 :: v_dual_bitop2_b32 v7, s0, v2 bitop3:0x40
    dd 0xd6100008, 0x02052148    ; 013dc: v_bfe_u32 v8, v72, 16, 1
    dd 0xd610000a, 0x02052149    ; 013e4: v_bfe_u32 v10, v73, 16, 1
    dd 0x36120aff, 0xffff0000    ; 013ec: v_and_b32_e32 v9, 0xffff0000, v5
    dd 0x7c9a02ff, 0x00008000    ; 013f4: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v1
    dd 0x32060690    ; 013fc: v_lshrrev_b32_e32 v3, 16, v3
    dd 0xd6550008, 0x03fe1148, 0x00007fff    ; 01400: v_add3_u32 v8, v72, v8, 0x7fff
    dd 0xca6a0280, 0x01060c90    ; 0140c: v_dual_cndmask_b32 v1, 0, v1 :: v_dual_lshrrev_b32 v6, 16, v6
    dd 0x7c8204ff, 0x8000ffff    ; 01414: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v2
    dd 0x02040e80    ; 0141c: v_cndmask_b32_e32 v2, 0, v7, vcc_lo
    dd 0x7c9a06ff, 0x00008000    ; 01420: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v3
    dd 0xd6100007, 0x02052147    ; 01428: v_bfe_u32 v7, v71, 16, 1
    dd 0x02060680    ; 01430: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0x7c820aff, 0x8000ffff    ; 01434: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v5
    dd 0xbf870243    ; 0143c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xd6550007, 0x03fe0f47, 0x00007fff    ; 01440: v_add3_u32 v7, v71, v7, 0x7fff
    dd 0x020a1280    ; 0144c: v_cndmask_b32_e32 v5, 0, v9, vcc_lo
    dd 0x7c9a0cff, 0x00008000    ; 01450: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v6
    dd 0xd6550009, 0x03fe1549, 0x00007fff    ; 01458: v_add3_u32 v9, v73, v10, 0x7fff
    dd 0x36140eff, 0xffff0000    ; 01464: v_and_b32_e32 v10, 0xffff0000, v7
    dd 0xca6a0c80, 0x0b081090    ; 0146c: v_dual_cndmask_b32 v11, 0, v6 :: v_dual_lshrrev_b32 v8, 16, v8
    dd 0x7c820eff, 0x8000ffff    ; 01474: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v7
    dd 0xbf870214    ; 0147c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x360c12ff, 0xffff0000    ; 01480: v_and_b32_e32 v6, 0xffff0000, v9
    dd 0xcf252080, 0x6a0a0103, 0x0754050a    ; 01488: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v7, v3, v5 bitop3:0x54
    dd 0xbf870234    ; 01494: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x7c9a10ff, 0x00008000    ; 01498: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v8
    dd 0x02181080    ; 014a0: v_cndmask_b32_e32 v12, 0, v8, vcc_lo
    dd 0x7c8212ff, 0x8000ffff    ; 014a4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0x3810150b    ; 014ac: v_or_b32_e32 v8, v11, v10
    dd 0x02120c80    ; 014b0: v_cndmask_b32_e32 v9, 0, v6, vcc_lo
    dd 0x380c0501    ; 014b4: v_or_b32_e32 v6, v1, v2
    dd 0xbf870002    ; 014b8: s_delay_alu instid0(VALU_DEP_2)
    dd 0x3812130c    ; 014bc: v_or_b32_e32 v9, v12, v9
    dd 0xdb7c0920, 0x00000604    ; 014c0: ds_store_b128 v4, v[6:9] offset:2336
    dd 0x8c7e027e    ; 014c8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xcf212080, 0x00000087, 0x04400003    ; 014cc: v_dual_mov_b32 v3, 0 :: v_dual_bitop2_b32 v4, 7, v0 bitop3:0x40
    dd 0xbfc60000    ; 014d8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 014dc: s_barrier_signal -1
    dd 0xbe810080    ; 014e0: s_mov_b32 s1, 0
    dd 0xbf870001    ; 014e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560002, 0x00c90704    ; 014e8: v_lshl_or_b32 v2, v4, 3, s50
    dd 0xbe80000f    ; 014f0: s_mov_b32 s0, s15
    dd 0x321e0083    ; 014f4: v_lshrrev_b32_e32 v15, 3, v0
    dd 0x84808100    ; 014f8: s_lshl_b64 s[0:1], s[0:1], 1
    dd 0xbf02800e    ; 014fc: s_cmp_gt_i32 s14, 0
    dd 0xd6fa0002, 0x04087c2f    ; 01500: v_mad_nc_u64_u32 v[2:3], s47, s62, v[2:3]
    dd 0x980d80c1    ; 01508: s_cselect_b32 s13, -1, 0
    dd 0xbf02810e    ; 0150c: s_cmp_gt_i32 s14, 1
    dd 0x980c80c1    ; 01510: s_cselect_b32 s12, -1, 0
    dd 0xbf02820e    ; 01514: s_cmp_gt_i32 s14, 2
    dd 0x980380c1    ; 01518: s_cselect_b32 s3, -1, 0
    dd 0xbf870001    ; 0151c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x3e000481    ; 01520: v_lshlrev_b64_e32 v[0:1], 1, v[2:3]
    dd 0x30040884    ; 01524: v_lshlrev_b32_e32 v2, 4, v4
    dd 0xbf02830e    ; 01528: s_cmp_gt_i32 s14, 3
    dd 0xbf94ffff    ; 0152c: s_barrier_wait 0xffff
    dd 0x980280c1    ; 01530: s_cselect_b32 s2, -1, 0
    dd 0x8b6a147e    ; 01534: s_and_b32 vcc_lo, exec_lo, s20
    dd 0x50140004    ; 01538: v_add_nc_u64_e32 v[10:11], s[4:5], v[0:1]
    dd 0x50100006    ; 0153c: v_add_nc_u64_e32 v[8:9], s[6:7], v[0:1]
    dd 0x500c0008    ; 01540: v_add_nc_u64_e32 v[6:7], s[8:9], v[0:1]
    dd 0x5008000a    ; 01544: v_add_nc_u64_e32 v[4:5], s[10:11], v[0:1]
    dd 0xd60b000e, 0x0409ff0f, 0x00000090    ; 01548: v_mad_u32_u24 v14, v15, 0x90, v2
    dd 0xbfa3034b    ; 01554: s_cbranch_vccz 843
    dd 0x4a1e1e22    ; 01558: v_add_nc_u32_e32 v15, s34, v15
    dd 0xdbfc0000, 0x0000000e    ; 0155c: ds_load_b128 v[0:3], v14
    dd 0x8b6a0d7e    ; 01564: s_and_b32 vcc_lo, exec_lo, s13
    dd 0xd6fa000c, 0x02021e00    ; 01568: v_mad_nc_u64_u32 v[12:13], s0, v15, 0
    dd 0xbf870001    ; 01570: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04361e01    ; 01574: v_mad_u32 v13, s1, v15, v13
    dd 0xbfa30006    ; 0157c: s_cbranch_vccz 6
    dd 0xbf870001    ; 01580: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 01584: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 01588: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0158c: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e0c    ; 01598: s_and_b32 s4, s12, exec_lo
    dd 0xbfa206b5    ; 0159c: s_cbranch_scc1 1717
    dd 0x8b047e03    ; 015a0: s_and_b32 s4, s3, exec_lo
    dd 0xbfa206bb    ; 015a4: s_cbranch_scc1 1723
    dd 0x8b047e02    ; 015a8: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 015ac: s_cbranch_scc0 5
    dd 0x5018090c    ; 015b0: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 015b4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 015b8: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0x4a201e90    ; 015c4: v_add_nc_u32_e32 v16, 16, v15
    dd 0xbfc60000    ; 015c8: s_wait_dscnt 0x0
    dd 0xdbfc0900, 0x0000000e    ; 015cc: ds_load_b128 v[0:3], v14 offset:2304
    dd 0x8b040d7e    ; 015d4: s_and_b32 s4, exec_lo, s13
    dd 0xd6fa000c, 0x02022000    ; 015d8: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 015e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 015e4: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 015ec: s_cbranch_scc0 6
    dd 0xbf870001    ; 015f0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 015f4: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 015f8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 015fc: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e0c    ; 01608: s_and_b32 s4, s12, exec_lo
    dd 0xbfa206aa    ; 0160c: s_cbranch_scc1 1706
    dd 0x8b047e03    ; 01610: s_and_b32 s4, s3, exec_lo
    dd 0xbfa206b0    ; 01614: s_cbranch_scc1 1712
    dd 0x8b047e02    ; 01618: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 0161c: s_cbranch_scc0 5
    dd 0x5018090c    ; 01620: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 01624: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 01628: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0x4a201ea0    ; 01634: v_add_nc_u32_e32 v16, 32, v15
    dd 0xbfc60000    ; 01638: s_wait_dscnt 0x0
    dd 0xdbfc1200, 0x0000000e    ; 0163c: ds_load_b128 v[0:3], v14 offset:4608
    dd 0x8b040d7e    ; 01644: s_and_b32 s4, exec_lo, s13
    dd 0xd6fa000c, 0x02022000    ; 01648: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 01650: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 01654: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 0165c: s_cbranch_scc0 6
    dd 0xbf870001    ; 01660: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 01664: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 01668: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0166c: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e0c    ; 01678: s_and_b32 s4, s12, exec_lo
    dd 0xbfa2069f    ; 0167c: s_cbranch_scc1 1695
    dd 0x8b047e03    ; 01680: s_and_b32 s4, s3, exec_lo
    dd 0xbfa206a5    ; 01684: s_cbranch_scc1 1701
    dd 0x8b047e02    ; 01688: s_and_b32 s4, s2, exec_lo
    dd 0xbfa10005    ; 0168c: s_cbranch_scc0 5
    dd 0x5018090c    ; 01690: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 01694: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 01698: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0x4a1e1eb0    ; 016a4: v_add_nc_u32_e32 v15, 48, v15
    dd 0xbfc60000    ; 016a8: s_wait_dscnt 0x0
    dd 0xdbfc1b00, 0x0000000e    ; 016ac: ds_load_b128 v[0:3], v14 offset:6912
    dd 0xd6fa000c, 0x02021e00    ; 016b4: v_mad_nc_u64_u32 v[12:13], s0, v15, 0
    dd 0x8b000d7e    ; 016bc: s_and_b32 s0, exec_lo, s13
    dd 0xbf870001    ; 016c0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04361e01    ; 016c4: v_mad_u32 v13, s1, v15, v13
    dd 0xbfa10006    ; 016cc: s_cbranch_scc0 6
    dd 0xbf870001    ; 016d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5014150c    ; 016d4: v_add_nc_u64_e32 v[10:11], v[12:13], v[10:11]
    dd 0xbfc60000    ; 016d8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000a    ; 016dc: global_store_b128 v[10:11], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e0c    ; 016e8: s_and_b32 s0, s12, exec_lo
    dd 0xbfa20694    ; 016ec: s_cbranch_scc1 1684
    dd 0x8b007e03    ; 016f0: s_and_b32 s0, s3, exec_lo
    dd 0xbfa2069a    ; 016f4: s_cbranch_scc1 1690
    dd 0x8b007e02    ; 016f8: s_and_b32 s0, s2, exec_lo
    dd 0xbfa206a0    ; 016fc: s_cbranch_scc1 1696
    dd 0xbfa006a4    ; 01700: s_branch 1700
    dd 0x1602ccff, 0x00000110    ; 01704: v_mul_u32_u24_e32 v1, 0x110, v102
    dd 0x30040685    ; 0170c: v_lshlrev_b32_e32 v2, 5, v3
    dd 0xb83a0110    ; 01710: s_mulk_i32 s58, 0x110
    dd 0xbeb30080    ; 01714: s_mov_b32 s51, 0
    dd 0x87803a02    ; 01718: s_lshl2_add_u32 s0, s2, s58
    dd 0x84828232    ; 0171c: s_lshl_b64 s[2:3], s[50:51], 2
    dd 0xd6550001, 0x040a0200    ; 01720: v_add3_u32 v1, s0, v1, v2
    dd 0xaa803e3c    ; 01728: s_mul_u64 s[0:1], s[60:61], s[62:63]
    dd 0x32080084    ; 0172c: v_lshrrev_b32_e32 v4, 4, v0
    dd 0x84808200    ; 01730: s_lshl_b64 s[0:1], s[0:1], 2
    dd 0xdb7c0000, 0x00005a01    ; 01734: ds_store_b128 v1, v[90:93]
    dd 0xdb7c0010, 0x00005e01    ; 0173c: ds_store_b128 v1, v[94:97] offset:16
    dd 0xdb7c0040, 0x00005201    ; 01744: ds_store_b128 v1, v[82:85] offset:64
    dd 0xdb7c0050, 0x00005601    ; 0174c: ds_store_b128 v1, v[86:89] offset:80
    dd 0xdb7c1100, 0x00004a01    ; 01754: ds_store_b128 v1, v[74:77] offset:4352
    dd 0xdb7c1110, 0x00004e01    ; 0175c: ds_store_b128 v1, v[78:81] offset:4368
    dd 0xdb7c1140, 0x00004201    ; 01764: ds_store_b128 v1, v[66:69] offset:4416
    dd 0xdb7c1150, 0x00004601    ; 0176c: ds_store_b128 v1, v[70:73] offset:4432
    dd 0xbfc60000    ; 01774: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01778: s_barrier_signal -1
    dd 0xcf448084, 0x00000080, 0x03000001    ; 0177c: v_dual_lshlrev_b32 v1, 4, v0 :: v_dual_mov_b32 v3, 0
    dd 0xa980002c    ; 01788: s_add_nc_u64 s[0:1], s[44:45], s[0:1]
    dd 0x8b6a147e    ; 0178c: s_and_b32 vcc_lo, exec_lo, s20
    dd 0xa9800200    ; 01790: s_add_nc_u64 s[0:1], s[0:1], s[2:3]
    dd 0xbf870091    ; 01794: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360402ff, 0x000000f0    ; 01798: v_and_b32_e32 v2, 0xf0, v1
    dd 0x50000400    ; 017a0: v_add_nc_u64_e32 v[0:1], s[0:1], v[2:3]
    dd 0xbf94ffff    ; 017a4: s_barrier_wait 0xffff
    dd 0xbfa30599    ; 017a8: s_cbranch_vccz 1433
    dd 0xcf412022, 0x00040022, 0x03540428    ; 017ac: v_dual_add_nc_u32 v40, s34, v4 :: v_dual_bitop2_b32 v3, s34, v4 bitop3:0x54
    dd 0xd60b0020, 0x0409ff04, 0x00000110    ; 017b8: v_mad_u32_u24 v32, v4, 0x110, v2
    dd 0xdbfc2200, 0x12000020    ; 017c4: ds_load_b128 v[18:21], v32 offset:8704
    dd 0xdbfc2a80, 0x16000020    ; 017cc: ds_load_b128 v[22:25], v32 offset:10880
    dd 0xcf410088, 0x00280090, 0x0b00280a    ; 017d4: v_dual_add_nc_u32 v10, 8, v40 :: v_dual_add_nc_u32 v11, 16, v40
    dd 0xd6fa001a, 0x02020631    ; 017e0: v_mad_nc_u64_u32 v[26:27], s49, v3, 0
    dd 0xdbfc0000, 0x02000020    ; 017e8: ds_load_b128 v[2:5], v32
    dd 0xdbfc0880, 0x06000020    ; 017f0: ds_load_b128 v[6:9], v32 offset:2176
    dd 0xcf410098, 0x002800a0, 0x2a002829    ; 017f8: v_dual_add_nc_u32 v41, 24, v40 :: v_dual_add_nc_u32 v42, 32, v40
    dd 0xd6fa001c, 0x02021431    ; 01804: v_mad_nc_u64_u32 v[28:29], s49, v10, 0
    dd 0xd6fa001e, 0x02021631    ; 0180c: v_mad_nc_u64_u32 v[30:31], s49, v11, 0
    dd 0xdbfc1100, 0x0a000020    ; 01814: ds_load_b128 v[10:13], v32 offset:4352
    dd 0xdbfc1980, 0x0e000020    ; 0181c: ds_load_b128 v[14:17], v32 offset:6528
    dd 0xcf4100a8, 0x002800b0, 0x2e00282c    ; 01824: v_dual_add_nc_u32 v44, 40, v40 :: v_dual_add_nc_u32 v46, 48, v40
    dd 0xd6520022, 0x0401051a    ; 01830: v_lshl_add_u64 v[34:35], v[26:27], 2, v[0:1]
    dd 0x4a6050b8    ; 01838: v_add_nc_u32_e32 v48, 56, v40
    dd 0xd6fa0028, 0x02025231    ; 0183c: v_mad_nc_u64_u32 v[40:41], s49, v41, 0
    dd 0xd6520024, 0x0401051c    ; 01844: v_lshl_add_u64 v[36:37], v[28:29], 2, v[0:1]
    dd 0xd6520026, 0x0401051e    ; 0184c: v_lshl_add_u64 v[38:39], v[30:31], 2, v[0:1]
    dd 0xdbfc3300, 0x1a000020    ; 01854: ds_load_b128 v[26:29], v32 offset:13056
    dd 0xdbfc3b80, 0x1e000020    ; 0185c: ds_load_b128 v[30:33], v32 offset:15232
    dd 0xd6fa002a, 0x02025431    ; 01864: v_mad_nc_u64_u32 v[42:43], s49, v42, 0
    dd 0xd6fa002c, 0x02025831    ; 0186c: v_mad_nc_u64_u32 v[44:45], s49, v44, 0
    dd 0xd6fa002e, 0x02025c31    ; 01874: v_mad_nc_u64_u32 v[46:47], s49, v46, 0
    dd 0xd6fa0030, 0x02026031    ; 0187c: v_mad_nc_u64_u32 v[48:49], s49, v48, 0
    dd 0xbfc60005    ; 01884: s_wait_dscnt 0x5
    dd 0xee07407c, 0x01000000, 0x00000022    ; 01888: global_store_b128 v[34:35], v[2:5], off
    dd 0xbfc60004    ; 01894: s_wait_dscnt 0x4
    dd 0xee07407c, 0x03000000, 0x00000024    ; 01898: global_store_b128 v[36:37], v[6:9], off
    dd 0xbfc60003    ; 018a4: s_wait_dscnt 0x3
    dd 0xee07407c, 0x05000000, 0x00000026    ; 018a8: global_store_b128 v[38:39], v[10:13], off
    dd 0xbfc50002    ; 018b4: s_wait_xcnt 0x2
    dd 0xd6520002, 0x04010528    ; 018b8: v_lshl_add_u64 v[2:3], v[40:41], 2, v[0:1]
    dd 0xd6520004, 0x0401052a    ; 018c0: v_lshl_add_u64 v[4:5], v[42:43], 2, v[0:1]
    dd 0xbfc50001    ; 018c8: s_wait_xcnt 0x1
    dd 0xd6520006, 0x0401052c    ; 018cc: v_lshl_add_u64 v[6:7], v[44:45], 2, v[0:1]
    dd 0xd6520008, 0x0401052e    ; 018d4: v_lshl_add_u64 v[8:9], v[46:47], 2, v[0:1]
    dd 0xd6520000, 0x04010530    ; 018dc: v_lshl_add_u64 v[0:1], v[48:49], 2, v[0:1]
    dd 0xbfc60002    ; 018e4: s_wait_dscnt 0x2
    dd 0xbf850002    ; 018e8: s_clause 0x2
    dd 0xee07407c, 0x07000000, 0x00000002    ; 018ec: global_store_b128 v[2:3], v[14:17], off
    dd 0xee07407c, 0x09000000, 0x00000004    ; 018f8: global_store_b128 v[4:5], v[18:21], off
    dd 0xee07407c, 0x0b000000, 0x00000006    ; 01904: global_store_b128 v[6:7], v[22:25], off
    dd 0xbfc60001    ; 01910: s_wait_dscnt 0x1
    dd 0xee07407c, 0x0d000000, 0x00000008    ; 01914: global_store_b128 v[8:9], v[26:29], off
    dd 0xbfc60000    ; 01920: s_wait_dscnt 0x0
    dd 0xee07407c, 0x0f000000, 0x00000000    ; 01924: global_store_b128 v[0:1], v[30:33], off
    dd 0xbfb60003    ; 01930: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01934: s_endpgm
    dd 0xd60b0002, 0x0409ff04, 0x00000090    ; 01938: v_mad_u32_u24 v2, v4, 0x90, v2
    dd 0xbe80007e    ; 01944: s_mov_b32 s0, exec_lo
    dd 0x7d980821    ; 01948: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 0194c: s_cbranch_execz 12
    dd 0xdbfc0000, 0x06000002    ; 01950: ds_load_b128 v[6:9], v2
    dd 0x4a060822    ; 01958: v_add_nc_u32_e32 v3, s34, v4
    dd 0xbf870091    ; 0195c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa000a, 0x02020631    ; 01960: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401030a    ; 01968: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xbfc60000    ; 01970: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 01974: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 01980: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01984: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060890    ; 01988: v_or_b32_e32 v3, 16, v4
    dd 0xbe80007e    ; 0198c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 01990: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 01994: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000c    ; 01998: s_cbranch_execz 12
    dd 0xdbfc0900, 0x06000002    ; 0199c: ds_load_b128 v[6:9], v2 offset:2304
    dd 0x4a060622    ; 019a4: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf870091    ; 019a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa000a, 0x02020631    ; 019ac: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401030a    ; 019b4: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xbfc60000    ; 019bc: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 019c0: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 019cc: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 019d0: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380608a0    ; 019d4: v_or_b32_e32 v3, 32, v4
    dd 0xbe80007e    ; 019d8: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 019dc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 019e0: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000c    ; 019e4: s_cbranch_execz 12
    dd 0xdbfc1200, 0x06000002    ; 019e8: ds_load_b128 v[6:9], v2 offset:4608
    dd 0x4a060622    ; 019f0: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf870091    ; 019f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa000a, 0x02020631    ; 019f8: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401030a    ; 01a00: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xbfc60000    ; 01a08: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 01a0c: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 01a18: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01a1c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380608b0    ; 01a20: v_or_b32_e32 v3, 48, v4
    dd 0xbe80007e    ; 01a24: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 01a28: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 01a2c: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa505d8    ; 01a30: s_cbranch_execz 1496
    dd 0xdbfc1b00, 0x04000002    ; 01a34: ds_load_b128 v[4:7], v2 offset:6912
    dd 0x4a040622    ; 01a3c: v_add_nc_u32_e32 v2, s34, v3
    dd 0xbf870091    ; 01a40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0002, 0x02020431    ; 01a44: v_mad_nc_u64_u32 v[2:3], s49, v2, 0
    dd 0xd6520000, 0x04010302    ; 01a4c: v_lshl_add_u64 v[0:1], v[2:3], 1, v[0:1]
    dd 0xbfc60000    ; 01a54: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000000    ; 01a58: global_store_b128 v[0:1], v[4:7], off
    dd 0xbfb60003    ; 01a64: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01a68: s_endpgm
    dd 0x7e243a80    ; 01a6c: v_mov_b64_e32 v[18:19], 0
    dd 0xbe8600c1    ; 01a70: s_mov_b32 s6, -1
    dd 0xd6100006, 0x0205215c    ; 01a74: v_bfe_u32 v6, v92, 16, 1
    dd 0xd6100007, 0x0205215d    ; 01a7c: v_bfe_u32 v7, v93, 16, 1
    dd 0xd6100002, 0x0205215a    ; 01a84: v_bfe_u32 v2, v90, 16, 1
    dd 0xd6100003, 0x02052152    ; 01a8c: v_bfe_u32 v3, v82, 16, 1
    dd 0xd6100004, 0x0205215b    ; 01a94: v_bfe_u32 v4, v91, 16, 1
    dd 0xd6550006, 0x03fe0d5c, 0x00007fff    ; 01a9c: v_add3_u32 v6, v92, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f5d, 0x00007fff    ; 01aa8: v_add3_u32 v7, v93, v7, 0x7fff
    dd 0xd6100005, 0x02052153    ; 01ab4: v_bfe_u32 v5, v83, 16, 1
    dd 0xd6100008, 0x0205215f    ; 01abc: v_bfe_u32 v8, v95, 16, 1
    dd 0xd6550002, 0x03fe055a, 0x00007fff    ; 01ac4: v_add3_u32 v2, v90, v2, 0x7fff
    dd 0x36180cff, 0xffff0000    ; 01ad0: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0x361a0eff, 0xffff0000    ; 01ad8: v_and_b32_e32 v13, 0xffff0000, v7
    dd 0xd6100006, 0x0205215e    ; 01ae0: v_bfe_u32 v6, v94, 16, 1
    dd 0xd6100007, 0x02052156    ; 01ae8: v_bfe_u32 v7, v86, 16, 1
    dd 0xd6550003, 0x03fe0752, 0x00007fff    ; 01af0: v_add3_u32 v3, v82, v3, 0x7fff
    dd 0xd6550004, 0x03fe095b, 0x00007fff    ; 01afc: v_add3_u32 v4, v91, v4, 0x7fff
    dd 0xd6550005, 0x03fe0b53, 0x00007fff    ; 01b08: v_add3_u32 v5, v83, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d5e, 0x00007fff    ; 01b14: v_add3_u32 v6, v94, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f56, 0x00007fff    ; 01b20: v_add3_u32 v7, v86, v7, 0x7fff
    dd 0xd6550008, 0x03fe115f, 0x00007fff    ; 01b2c: v_add3_u32 v8, v95, v8, 0x7fff
    dd 0x361404ff, 0xffff0000    ; 01b38: v_and_b32_e32 v10, 0xffff0000, v2
    dd 0x360406ff, 0xffff0000    ; 01b40: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x361608ff, 0xffff0000    ; 01b48: v_and_b32_e32 v11, 0xffff0000, v4
    dd 0x36060aff, 0xffff0000    ; 01b50: v_and_b32_e32 v3, 0xffff0000, v5
    dd 0xd6100004, 0x02052154    ; 01b58: v_bfe_u32 v4, v84, 16, 1
    dd 0xd6100005, 0x02052155    ; 01b60: v_bfe_u32 v5, v85, 16, 1
    dd 0x361c0cff, 0xffff0000    ; 01b68: v_and_b32_e32 v14, 0xffff0000, v6
    dd 0x360c0eff, 0xffff0000    ; 01b70: v_and_b32_e32 v6, 0xffff0000, v7
    dd 0x361e10ff, 0xffff0000    ; 01b78: v_and_b32_e32 v15, 0xffff0000, v8
    dd 0xd6100007, 0x02052157    ; 01b80: v_bfe_u32 v7, v87, 16, 1
    dd 0xd6100008, 0x02052160    ; 01b88: v_bfe_u32 v8, v96, 16, 1
    dd 0xd6100009, 0x02052158    ; 01b90: v_bfe_u32 v9, v88, 16, 1
    dd 0xd6100010, 0x02052161    ; 01b98: v_bfe_u32 v16, v97, 16, 1
    dd 0xd6100011, 0x02052159    ; 01ba0: v_bfe_u32 v17, v89, 16, 1
    dd 0xd6550004, 0x03fe0954, 0x00007fff    ; 01ba8: v_add3_u32 v4, v84, v4, 0x7fff
    dd 0xd6550005, 0x03fe0b55, 0x00007fff    ; 01bb4: v_add3_u32 v5, v85, v5, 0x7fff
    dd 0xd6550007, 0x03fe0f57, 0x00007fff    ; 01bc0: v_add3_u32 v7, v87, v7, 0x7fff
    dd 0xd6550008, 0x03fe1160, 0x00007fff    ; 01bcc: v_add3_u32 v8, v96, v8, 0x7fff
    dd 0xd6550009, 0x03fe1358, 0x00007fff    ; 01bd8: v_add3_u32 v9, v88, v9, 0x7fff
    dd 0xd6550016, 0x03fe2161, 0x00007fff    ; 01be4: v_add3_u32 v22, v97, v16, 0x7fff
    dd 0xd6550017, 0x03fe2359, 0x00007fff    ; 01bf0: v_add3_u32 v23, v89, v17, 0x7fff
    dd 0x360808ff, 0xffff0000    ; 01bfc: v_and_b32_e32 v4, 0xffff0000, v4
    dd 0x360a0aff, 0xffff0000    ; 01c04: v_and_b32_e32 v5, 0xffff0000, v5
    dd 0x360e0eff, 0xffff0000    ; 01c0c: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x362010ff, 0xffff0000    ; 01c14: v_and_b32_e32 v16, 0xffff0000, v8
    dd 0x361012ff, 0xffff0000    ; 01c1c: v_and_b32_e32 v8, 0xffff0000, v9
    dd 0x36222cff, 0xffff0000    ; 01c24: v_and_b32_e32 v17, 0xffff0000, v22
    dd 0x36122eff, 0xffff0000    ; 01c2c: v_and_b32_e32 v9, 0xffff0000, v23
    dd 0x8b6a067e    ; 01c34: s_and_b32 vcc_lo, exec_lo, s6
    dd 0xbfa400ee    ; 01c38: s_cbranch_vccnz 238
    dd 0xca220080, 0x1f1e2a81    ; 01c3c: v_dual_mov_b32 v31, 0 :: v_dual_lshlrev_b32 v30, 1, v21
    dd 0xca100105, 0x2b2c010f    ; 01c44: v_dual_mov_b32 v43, v5 :: v_dual_mov_b32 v44, v15
    dd 0xca10010d, 0x27280102    ; 01c4c: v_dual_mov_b32 v39, v13 :: v_dual_mov_b32 v40, v2
    dd 0xbf870003    ; 01c54: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd652001a, 0x0449051e    ; 01c58: v_lshl_add_u64 v[26:27], v[30:31], 2, v[18:19]
    dd 0xcf448081, 0x00140107, 0x2e00001e    ; 01c60: v_dual_lshlrev_b32 v30, 1, v20 :: v_dual_mov_b32 v46, v7
    dd 0xca100111, 0x30280104    ; 01c6c: v_dual_mov_b32 v48, v17 :: v_dual_mov_b32 v41, v4
    dd 0x7e540303    ; 01c74: v_mov_b32_e32 v42, v3
    dd 0xbf850001    ; 01c78: s_clause 0x1
    dd 0xee05c07c, 0x00000016, 0x0000001a    ; 01c7c: global_load_b128 v[22:25], v[26:27], off
    dd 0xee05c07c, 0x0000001a, 0x0000101a    ; 01c88: global_load_b128 v[26:29], v[26:27], off offset:16
    dd 0xd6520012, 0x0449051e    ; 01c94: v_lshl_add_u64 v[18:19], v[30:31], 2, v[18:19]
    dd 0xbf850001    ; 01c9c: s_clause 0x1
    dd 0xee05c07c, 0x0000001e, 0x00000012    ; 01ca0: global_load_b128 v[30:33], v[18:19], off
    dd 0xee05c07c, 0x00000022, 0x00001012    ; 01cac: global_load_b128 v[34:37], v[18:19], off offset:16
    dd 0xbfc50000    ; 01cb8: s_wait_xcnt 0x0
    dd 0xca10010a, 0x1212010c    ; 01cbc: v_dual_mov_b32 v18, v10 :: v_dual_mov_b32 v19, v12
    dd 0xcf20810b, 0x00000109, 0x32000026    ; 01cc4: v_dual_mov_b32 v38, v11 :: v_dual_mov_b32 v50, v9
    dd 0xbfc00003    ; 01cd0: s_wait_loadcnt 0x3
    dd 0xca100117, 0x34340118    ; 01cd4: v_dual_mov_b32 v52, v23 :: v_dual_mov_b32 v53, v24
    dd 0xcf0c3116, 0x000a0117, 0x2f000b2d    ; 01cdc: v_dual_mul_f32 v45, v22, v10 :: v_dual_mul_f32 v47, v23, v11
    dd 0xcf203119, 0x00000119, 0x31000c17    ; 01ce8: v_dual_mov_b32 v23, v25 :: v_dual_mul_f32 v49, v25, v12
    dd 0x10661b18    ; 01cf4: v_mul_f32_e32 v51, v24, v13
    dd 0xbfc00002    ; 01cf8: s_wait_loadcnt 0x2
    dd 0xcc28400a, 0x0a021d1a    ; 01cfc: v_pk_mul_f32 v[10:11], v[26:27], v[14:15] op_sel_hi:[1,0]
    dd 0xcc28480c, 0x0202591a    ; 01d04: v_pk_mul_f32 v[12:13], v[26:27], v[44:45] op_sel:[1,0] op_sel_hi:[0,0]
    dd 0xcc28400e, 0x0a02211c    ; 01d0c: v_pk_mul_f32 v[14:15], v[28:29], v[16:17] op_sel_hi:[1,0]
    dd 0xca10011d, 0x1010011c    ; 01d14: v_dual_mov_b32 v16, v29 :: v_dual_mov_b32 v17, v28
    dd 0xbfc00001    ; 01d1c: s_wait_loadcnt 0x1
    dd 0xca10011f, 0x18180120    ; 01d20: v_dual_mov_b32 v24, v31 :: v_dual_mov_b32 v25, v32
    dd 0xcc284012, 0x1a022534    ; 01d28: v_pk_mul_f32 v[18:19], v[52:53], v[18:19]
    dd 0xcc284016, 0x1a024d16    ; 01d30: v_pk_mul_f32 v[22:23], v[22:23], v[38:39]
    dd 0x064c6333    ; 01d38: v_add_f32_e32 v38, v51, v49
    dd 0xcf0c811f, 0x00030121, 0x1f00001d    ; 01d3c: v_dual_mul_f32 v29, v31, v3 :: v_dual_mov_b32 v31, v33
    dd 0xcf0c511e, 0x0002012d, 0x2c002f1c    ; 01d48: v_dual_mul_f32 v28, v30, v2 :: v_dual_sub_f32 v44, v45, v47
    dd 0xc8c60921, 0x21200b20    ; 01d54: v_dual_mul_f32 v33, v33, v4 :: v_dual_mul_f32 v32, v32, v5
    dd 0xcc294202, 0x5a02190a    ; 01d5c: v_pk_add_f32 v[2:3], v[10:11], v[12:13] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294004, 0x1a02190a    ; 01d64: v_pk_add_f32 v[4:5], v[10:11], v[12:13]
    dd 0xbfc00000    ; 01d6c: s_wait_loadcnt 0x0
    dd 0xcc284006, 0x0a020d22    ; 01d70: v_pk_mul_f32 v[6:7], v[34:35], v[6:7] op_sel_hi:[1,0]
    dd 0xcc28480a, 0x02025d22    ; 01d78: v_pk_mul_f32 v[10:11], v[34:35], v[46:47] op_sel:[1,0] op_sel_hi:[0,0]
    dd 0xcc28400c, 0x0a026110    ; 01d80: v_pk_mul_f32 v[12:13], v[16:17], v[48:49] op_sel_hi:[1,0]
    dd 0xca100125, 0x10100124    ; 01d88: v_dual_mov_b32 v16, v37 :: v_dual_mov_b32 v17, v36
    dd 0xcc29401a, 0x1a022d12    ; 01d90: v_pk_add_f32 v[26:27], v[18:19], v[22:23]
    dd 0xcc294212, 0x5a022d12    ; 01d98: v_pk_add_f32 v[18:19], v[18:19], v[22:23] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc284016, 0x1a025118    ; 01da0: v_pk_mul_f32 v[22:23], v[24:25], v[40:41]
    dd 0xcc284018, 0x1a02551e    ; 01da8: v_pk_mul_f32 v[24:25], v[30:31], v[42:43]
    dd 0xcc284008, 0x0a021124    ; 01db0: v_pk_mul_f32 v[8:9], v[36:37], v[8:9] op_sel_hi:[1,0]
    dd 0xd6100003, 0x0205212c    ; 01db8: v_bfe_u32 v3, v44, 16, 1
    dd 0xd6100004, 0x02052126    ; 01dc0: v_bfe_u32 v4, v38, 16, 1
    dd 0x08243b1c    ; 01dc8: v_sub_f32_e32 v18, v28, v29
    dd 0x06364320    ; 01dcc: v_add_f32_e32 v27, v32, v33
    dd 0xcf555090, 0x00050090, 0x21000220    ; 01dd0: v_dual_lshrrev_b32 v32, 16, v5 :: v_dual_lshrrev_b32 v33, 16, v2
    dd 0xcc29421c, 0x5a021506    ; 01ddc: v_pk_add_f32 v[28:29], v[6:7], v[10:11] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294006, 0x1a021506    ; 01de4: v_pk_add_f32 v[6:7], v[6:7], v[10:11]
    dd 0xcc29421e, 0x5a02190e    ; 01dec: v_pk_add_f32 v[30:31], v[14:15], v[12:13] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400a, 0x1a02190e    ; 01df4: v_pk_add_f32 v[10:11], v[14:15], v[12:13]
    dd 0xcc28400c, 0x0a026510    ; 01dfc: v_pk_mul_f32 v[12:13], v[16:17], v[50:51] op_sel_hi:[1,0]
    dd 0xcc294010, 0x1a023116    ; 01e04: v_pk_add_f32 v[16:17], v[22:23], v[24:25]
    dd 0xcc294216, 0x5a023116    ; 01e0c: v_pk_add_f32 v[22:23], v[22:23], v[24:25] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xd6550003, 0x03fe072c, 0x00007fff    ; 01e14: v_add3_u32 v3, v44, v3, 0x7fff
    dd 0xcf555090, 0x00130090, 0x0e001a06    ; 01e20: v_dual_lshrrev_b32 v6, 16, v19 :: v_dual_lshrrev_b32 v14, 16, v26
    dd 0x362c4081    ; 01e2c: v_and_b32_e32 v22, 1, v32
    dd 0xd6550004, 0x03fe0926, 0x00007fff    ; 01e30: v_add3_u32 v4, v38, v4, 0x7fff
    dd 0xd610000f, 0x02052112    ; 01e3c: v_bfe_u32 v15, v18, 16, 1
    dd 0xd6100011, 0x0205211b    ; 01e44: v_bfe_u32 v17, v27, 16, 1
    dd 0xcf552090, 0x00070081, 0x1d40211f    ; 01e4c: v_dual_lshrrev_b32 v31, 16, v7 :: v_dual_bitop2_b32 v29, 1, v33 bitop3:0x40
    dd 0xcf555090, 0x001c0090, 0x21000b20    ; 01e58: v_dual_lshrrev_b32 v32, 16, v28 :: v_dual_lshrrev_b32 v33, 16, v11
    dd 0xcc294218, 0x5a021908    ; 01e64: v_pk_add_f32 v[24:25], v[8:9], v[12:13] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294008, 0x1a021908    ; 01e6c: v_pk_add_f32 v[8:9], v[8:9], v[12:13]
    dd 0xbe8600ff, 0xffff0000    ; 01e74: s_mov_b32 s6, 0xffff0000
    dd 0xbf870009    ; 01e7c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x001e0006, 0x0a400322    ; 01e80: v_dual_lshrrev_b32 v34, 16, v30 :: v_dual_bitop2_b32 v10, s6, v3 bitop3:0x40
    dd 0xcf552090, 0x00170081, 0x03400608    ; 01e8c: v_dual_lshrrev_b32 v8, 16, v23 :: v_dual_bitop2_b32 v3, 1, v6 bitop3:0x40
    dd 0xcf552090, 0x00100081, 0x06400e0c    ; 01e98: v_dual_lshrrev_b32 v12, 16, v16 :: v_dual_bitop2_b32 v6, 1, v14 bitop3:0x40
    dd 0x361a08ff, 0xffff0000    ; 01ea4: v_and_b32_e32 v13, 0xffff0000, v4
    dd 0xd6550004, 0x03fe1f12, 0x00007fff    ; 01eac: v_add3_u32 v4, v18, v15, 0x7fff
    dd 0xd655000e, 0x03fe231b, 0x00007fff    ; 01eb8: v_add3_u32 v14, v27, v17, 0x7fff
    dd 0xd655000f, 0x03fe2d05, 0x00007fff    ; 01ec4: v_add3_u32 v15, v5, v22, 0x7fff
    dd 0xd6550011, 0x03fe3b02, 0x00007fff    ; 01ed0: v_add3_u32 v17, v2, v29, 0x7fff
    dd 0xcf552090, 0x00180081, 0x12401f1f    ; 01edc: v_dual_lshrrev_b32 v31, 16, v24 :: v_dual_bitop2_b32 v18, 1, v31 bitop3:0x40
    dd 0x362c4081    ; 01ee8: v_and_b32_e32 v22, 1, v32
    dd 0x36324281    ; 01eec: v_and_b32_e32 v25, 1, v33
    dd 0xcf552090, 0x00090081, 0x1b40221d    ; 01ef0: v_dual_lshrrev_b32 v29, 16, v9 :: v_dual_bitop2_b32 v27, 1, v34 bitop3:0x40
    dd 0xd6550003, 0x03fe0713, 0x00007fff    ; 01efc: v_add3_u32 v3, v19, v3, 0x7fff
    dd 0x360408ff, 0xffff0000    ; 01f08: v_and_b32_e32 v2, 0xffff0000, v4
    dd 0x36081081    ; 01f10: v_and_b32_e32 v4, 1, v8
    dd 0x36101881    ; 01f14: v_and_b32_e32 v8, 1, v12
    dd 0x360a1cff, 0xffff0000    ; 01f18: v_and_b32_e32 v5, 0xffff0000, v14
    dd 0x361c22ff, 0xffff0000    ; 01f20: v_and_b32_e32 v14, 0xffff0000, v17
    dd 0xd6550007, 0x03fe2507, 0x00007fff    ; 01f28: v_add3_u32 v7, v7, v18, 0x7fff
    dd 0xd6550011, 0x03fe2d1c, 0x00007fff    ; 01f34: v_add3_u32 v17, v28, v22, 0x7fff
    dd 0xd6550012, 0x03fe330b, 0x00007fff    ; 01f40: v_add3_u32 v18, v11, v25, 0x7fff
    dd 0x362c3a81    ; 01f4c: v_and_b32_e32 v22, 1, v29
    dd 0x36323e81    ; 01f50: v_and_b32_e32 v25, 1, v31
    dd 0xd6550006, 0x03fe0d1a, 0x00007fff    ; 01f54: v_add3_u32 v6, v26, v6, 0x7fff
    dd 0xd6550013, 0x03fe371e, 0x00007fff    ; 01f60: v_add3_u32 v19, v30, v27, 0x7fff
    dd 0x361806ff, 0xffff0000    ; 01f6c: v_and_b32_e32 v12, 0xffff0000, v3
    dd 0xd6550003, 0x03fe0917, 0x00007fff    ; 01f74: v_add3_u32 v3, v23, v4, 0x7fff
    dd 0xd6550008, 0x03fe1110, 0x00007fff    ; 01f80: v_add3_u32 v8, v16, v8, 0x7fff
    dd 0xd6550009, 0x03fe2d09, 0x00007fff    ; 01f8c: v_add3_u32 v9, v9, v22, 0x7fff
    dd 0xd6550010, 0x03fe3318, 0x00007fff    ; 01f98: v_add3_u32 v16, v24, v25, 0x7fff
    dd 0x361e1eff, 0xffff0000    ; 01fa4: v_and_b32_e32 v15, 0xffff0000, v15
    dd 0x36160cff, 0xffff0000    ; 01fac: v_and_b32_e32 v11, 0xffff0000, v6
    dd 0x360e0eff, 0xffff0000    ; 01fb4: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x360c22ff, 0xffff0000    ; 01fbc: v_and_b32_e32 v6, 0xffff0000, v17
    dd 0x362224ff, 0xffff0000    ; 01fc4: v_and_b32_e32 v17, 0xffff0000, v18
    dd 0x360806ff, 0xffff0000    ; 01fcc: v_and_b32_e32 v4, 0xffff0000, v3
    dd 0x360610ff, 0xffff0000    ; 01fd4: v_and_b32_e32 v3, 0xffff0000, v8
    dd 0x361212ff, 0xffff0000    ; 01fdc: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361020ff, 0xffff0000    ; 01fe4: v_and_b32_e32 v8, 0xffff0000, v16
    dd 0x362026ff, 0xffff0000    ; 01fec: v_and_b32_e32 v16, 0xffff0000, v19
    dd 0xd62a0512, 0x0409010a    ; 01ff4: v_max3_num_f32 v18, |v10|, 0, |v2|
    dd 0x7f2e3880    ; 01ffc: v_mov_b16_e32 v23.h, 0
    dd 0xbe8600ff, 0xc3e00000    ; 02000: s_mov_b32 s6, 0xc3e00000
    dd 0xbf870112    ; 02008: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0612, 0x040e1712    ; 0200c: v_max3_num_f32 v18, v18, |v11|, |v3|
    dd 0xd6440018, 0x03fe2f17, 0x07060302    ; 02014: v_perm_b32 v24, v23, v23, 0x7060302
    dd 0xd6440019, 0x03fe2f17, 0x07060302    ; 02020: v_perm_b32 v25, v23, v23, 0x7060302
    dd 0xbf870123    ; 0202c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd62a0612, 0x04121912    ; 02030: v_max3_num_f32 v18, v18, |v12|, |v4|
    dd 0x7e2e3997    ; 02038: v_mov_b16_e32 v23.l, v23.h
    dd 0xd62a0612, 0x04161b12    ; 0203c: v_max3_num_f32 v18, v18, |v13|, |v5|
    dd 0xbf870091    ; 02044: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0612, 0x041a1d12    ; 02048: v_max3_num_f32 v18, v18, |v14|, |v6|
    dd 0xd62a0612, 0x041e1f12    ; 02050: v_max3_num_f32 v18, v18, |v15|, |v7|
    dd 0xbf870091    ; 02058: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0612, 0x04222112    ; 0205c: v_max3_num_f32 v18, v18, |v16|, |v8|
    dd 0xd62a0612, 0x04262312    ; 02064: v_max3_num_f32 v18, v18, |v17|, |v9|
    dd 0xbf870091    ; 0206c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6730013, 0x02812112    ; 02070: v_permlane_xor_b32 v19, v18, 16, 32
    dd 0xd62a0012, 0x03fe2712, 0x38d1b717    ; 02078: v_max3_num_f32 v18, v18, v19, 0x38d1b717
    dd 0x1626c8ff, 0x00000050    ; 02084: v_mul_u32_u24_e32 v19, 0x50, v100
    dd 0xbf870112    ; 0208c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x102424ff, 0x3b124925    ; 02090: v_mul_f32_e32 v18, 0x3b124925, v18
    dd 0xd6550013, 0x04062602    ; 02098: v_add3_u32 v19, s2, v19, v1
    dd 0xbf870092    ; 020a0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a2424ff, 0x007fffff    ; 020a4: v_add_nc_u32_e32 v18, 0x7fffff, v18
    dd 0x362c24ff, 0xff800000    ; 020ac: v_and_b32_e32 v22, 0xff800000, v18
    dd 0xbf870121    ; 020b4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x4c342cff, 0x7f000000    ; 020b8: v_sub_nc_u32_e32 v26, 0x7f000000, v22
    dd 0xd6440016, 0x03fe2f17, 0x07060302    ; 020c0: v_perm_b32 v22, v23, v23, 0x7060302
    dd 0xc8c6350a, 0x0a0a350b    ; 020cc: v_dual_mul_f32 v10, v10, v26 :: v_dual_mul_f32 v11, v11, v26
    dd 0xc8c6350c, 0x0c0c350d    ; 020d4: v_dual_mul_f32 v12, v12, v26 :: v_dual_mul_f32 v13, v13, v26
    dd 0xc8c6350e, 0x0e0e350f    ; 020dc: v_dual_mul_f32 v14, v14, v26 :: v_dual_mul_f32 v15, v15, v26
    dd 0xc8c63510, 0x10103511    ; 020e4: v_dual_mul_f32 v16, v16, v26 :: v_dual_mul_f32 v17, v17, v26
    dd 0xc8c63502, 0x02023503    ; 020ec: v_dual_mul_f32 v2, v2, v26 :: v_dual_mul_f32 v3, v3, v26
    dd 0xc8c63504, 0x04043505    ; 020f4: v_dual_mul_f32 v4, v4, v26 :: v_dual_mul_f32 v5, v5, v26
    dd 0xc8c63506, 0x06063507    ; 020fc: v_dual_mul_f32 v6, v6, v26 :: v_dual_mul_f32 v7, v7, v26
    dd 0xc8c63508, 0x08083509    ; 02104: v_dual_mul_f32 v8, v8, v26 :: v_dual_mul_f32 v9, v9, v26
    dd 0xd631000a, 0x03fc0d0a, 0x43e00000    ; 0210c: v_med3_num_f32 v10, v10, s6, 0x43e00000
    dd 0xd631000b, 0x03fc0d0b, 0x43e00000    ; 02118: v_med3_num_f32 v11, v11, s6, 0x43e00000
    dd 0xd631000c, 0x03fc0d0c, 0x43e00000    ; 02124: v_med3_num_f32 v12, v12, s6, 0x43e00000
    dd 0xd631000d, 0x03fc0d0d, 0x43e00000    ; 02130: v_med3_num_f32 v13, v13, s6, 0x43e00000
    dd 0xd631000e, 0x03fc0d0e, 0x43e00000    ; 0213c: v_med3_num_f32 v14, v14, s6, 0x43e00000
    dd 0xd631000f, 0x03fc0d0f, 0x43e00000    ; 02148: v_med3_num_f32 v15, v15, s6, 0x43e00000
    dd 0xd6310010, 0x03fc0d10, 0x43e00000    ; 02154: v_med3_num_f32 v16, v16, s6, 0x43e00000
    dd 0xd6310011, 0x03fc0d11, 0x43e00000    ; 02160: v_med3_num_f32 v17, v17, s6, 0x43e00000
    dd 0xd6310002, 0x03fc0d02, 0x43e00000    ; 0216c: v_med3_num_f32 v2, v2, s6, 0x43e00000
    dd 0xd6310003, 0x03fc0d03, 0x43e00000    ; 02178: v_med3_num_f32 v3, v3, s6, 0x43e00000
    dd 0xd6310004, 0x03fc0d04, 0x43e00000    ; 02184: v_med3_num_f32 v4, v4, s6, 0x43e00000
    dd 0xd6310005, 0x03fc0d05, 0x43e00000    ; 02190: v_med3_num_f32 v5, v5, s6, 0x43e00000
    dd 0xd6310006, 0x03fc0d06, 0x43e00000    ; 0219c: v_med3_num_f32 v6, v6, s6, 0x43e00000
    dd 0xd6310007, 0x03fc0d07, 0x43e00000    ; 021a8: v_med3_num_f32 v7, v7, s6, 0x43e00000
    dd 0xd6310008, 0x03fc0d08, 0x43e00000    ; 021b4: v_med3_num_f32 v8, v8, s6, 0x43e00000
    dd 0xd6310009, 0x03fc0d09, 0x43e00000    ; 021c0: v_med3_num_f32 v9, v9, s6, 0x43e00000
    dd 0xd7690018, 0x0202170a    ; 021cc: v_cvt_pk_fp8_f32 v24.l, v10, v11
    dd 0xd7694018, 0x02021b0c    ; 021d4: v_cvt_pk_fp8_f32 v24.h, v12, v13 op_sel:[0,0,1]
    dd 0xd7690019, 0x02021f0e    ; 021dc: v_cvt_pk_fp8_f32 v25.l, v14, v15
    dd 0xd7694019, 0x02022310    ; 021e4: v_cvt_pk_fp8_f32 v25.h, v16, v17 op_sel:[0,0,1]
    dd 0xd7690016, 0x02020702    ; 021ec: v_cvt_pk_fp8_f32 v22.l, v2, v3
    dd 0xd7694016, 0x02020b04    ; 021f4: v_cvt_pk_fp8_f32 v22.h, v4, v5 op_sel:[0,0,1]
    dd 0xd7690017, 0x02020f06    ; 021fc: v_cvt_pk_fp8_f32 v23.l, v6, v7
    dd 0xd7694017, 0x02021308    ; 02204: v_cvt_pk_fp8_f32 v23.h, v8, v9 op_sel:[0,0,1]
    dd 0xd9380200, 0x00161813    ; 0220c: ds_store_2addr_b64 v19, v[24:25], v[22:23] offset1:2
    dd 0x8b7e007e    ; 02214: s_and_b32 exec_lo, exec_lo, s0
    dd 0xd6560002, 0x00910364    ; 02218: v_lshl_or_b32 v2, v100, 1, s36
    dd 0x32062497    ; 02220: v_lshrrev_b32_e32 v3, 23, v18
    dd 0xd8781400, 0x00000302    ; 02224: ds_store_b8 v2, v3 offset:5120
    dd 0x8c7e057e    ; 0222c: s_or_b32 exec_lo, exec_lo, s5
    dd 0xd6580002, 0x02404564    ; 02230: v_or3_b32 v2, v100, s34, 16
    dd 0xbf8704a1    ; 02238: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c98042e    ; 0223c: v_cmp_gt_u32_e32 vcc_lo, s46, v2
    dd 0x8c066a14    ; 02240: s_or_b32 s6, s20, vcc_lo
    dd 0xbe852006    ; 02244: s_and_saveexec_b32 s5, s6
    dd 0xbfa50285    ; 02248: s_cbranch_execz 645
    dd 0x8b047e04    ; 0224c: s_and_b32 s4, s4, exec_lo
    dd 0xbfa10095    ; 02250: s_cbranch_scc0 149
    dd 0xca200080, 0x0302c822    ; 02254: v_dual_mov_b32 v3, 0 :: v_dual_add_nc_u32 v2, s34, v100
    dd 0xbf8700c1    ; 0225c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xd6520004, 0x01310502    ; 02260: v_lshl_add_u64 v[4:5], v[2:3], 2, s[76:77]
    dd 0xee05007c, 0x00000002, 0x00004004    ; 02268: global_load_b32 v2, v[4:5], off offset:64
    dd 0xbfc00000    ; 02274: s_wait_loadcnt 0x0
    dd 0x3e040488    ; 02278: v_lshlrev_b64_e32 v[2:3], 8, v[2:3]
    dd 0x5024041e    ; 0227c: v_add_nc_u64_e32 v[18:19], s[30:31], v[2:3]
    dd 0xbfa0008b    ; 02280: s_branch 139
    dd 0xbe84007e    ; 02284: s_mov_b32 s4, exec_lo
    dd 0x7d981e21    ; 02288: v_cmpx_gt_u32_e32 s33, v15
    dd 0xbfa5001c    ; 0228c: s_cbranch_execz 28
    dd 0x4a201e22    ; 02290: v_add_nc_u32_e32 v16, s34, v15
    dd 0xdbfc0000, 0x0000000e    ; 02294: ds_load_b128 v[0:3], v14
    dd 0x8b057e0d    ; 0229c: s_and_b32 s5, s13, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 022a0: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 022a8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 022ac: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 022b4: s_cbranch_scc0 6
    dd 0xbf870001    ; 022b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 022bc: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 022c0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 022c4: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e0c    ; 022d0: s_and_b32 s5, s12, exec_lo
    dd 0xbfa203b1    ; 022d4: s_cbranch_scc1 945
    dd 0x8b057e03    ; 022d8: s_and_b32 s5, s3, exec_lo
    dd 0xbfa203b7    ; 022dc: s_cbranch_scc1 951
    dd 0x8b057e02    ; 022e0: s_and_b32 s5, s2, exec_lo
    dd 0xbfa10005    ; 022e4: s_cbranch_scc0 5
    dd 0x5018090c    ; 022e8: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 022ec: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 022f0: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 022fc: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 02300: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 02304: s_wait_dscnt 0x0
    dd 0x38001e90    ; 02308: v_or_b32_e32 v0, 16, v15
    dd 0xbe84007e    ; 0230c: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 02310: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 02314: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa5001c    ; 02318: s_cbranch_execz 28
    dd 0x4a200022    ; 0231c: v_add_nc_u32_e32 v16, s34, v0
    dd 0xdbfc0900, 0x0000000e    ; 02320: ds_load_b128 v[0:3], v14 offset:2304
    dd 0x8b057e0d    ; 02328: s_and_b32 s5, s13, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 0232c: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 02334: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 02338: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 02340: s_cbranch_scc0 6
    dd 0xbf870001    ; 02344: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 02348: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 0234c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 02350: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e0c    ; 0235c: s_and_b32 s5, s12, exec_lo
    dd 0xbfa2039f    ; 02360: s_cbranch_scc1 927
    dd 0x8b057e03    ; 02364: s_and_b32 s5, s3, exec_lo
    dd 0xbfa203a5    ; 02368: s_cbranch_scc1 933
    dd 0x8b057e02    ; 0236c: s_and_b32 s5, s2, exec_lo
    dd 0xbfa10005    ; 02370: s_cbranch_scc0 5
    dd 0x5018090c    ; 02374: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 02378: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 0237c: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 02388: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 0238c: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 02390: s_wait_dscnt 0x0
    dd 0x38001ea0    ; 02394: v_or_b32_e32 v0, 32, v15
    dd 0xbe84007e    ; 02398: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 0239c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 023a0: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa5001c    ; 023a4: s_cbranch_execz 28
    dd 0x4a200022    ; 023a8: v_add_nc_u32_e32 v16, s34, v0
    dd 0xdbfc1200, 0x0000000e    ; 023ac: ds_load_b128 v[0:3], v14 offset:4608
    dd 0x8b057e0d    ; 023b4: s_and_b32 s5, s13, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 023b8: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 023c0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 023c4: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 023cc: s_cbranch_scc0 6
    dd 0xbf870001    ; 023d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 023d4: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 023d8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 023dc: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e0c    ; 023e8: s_and_b32 s5, s12, exec_lo
    dd 0xbfa2038d    ; 023ec: s_cbranch_scc1 909
    dd 0x8b057e03    ; 023f0: s_and_b32 s5, s3, exec_lo
    dd 0xbfa20393    ; 023f4: s_cbranch_scc1 915
    dd 0x8b057e02    ; 023f8: s_and_b32 s5, s2, exec_lo
    dd 0xbfa10005    ; 023fc: s_cbranch_scc0 5
    dd 0x5018090c    ; 02400: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 02404: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 02408: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 02414: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 02418: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 0241c: s_wait_dscnt 0x0
    dd 0x38001eb0    ; 02420: v_or_b32_e32 v0, 48, v15
    dd 0xbe84007e    ; 02424: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 02428: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 0242c: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa50358    ; 02430: s_cbranch_execz 856
    dd 0x4a1e0022    ; 02434: v_add_nc_u32_e32 v15, s34, v0
    dd 0xdbfc1b00, 0x0000000e    ; 02438: ds_load_b128 v[0:3], v14 offset:6912
    dd 0xd6fa000c, 0x02021e00    ; 02440: v_mad_nc_u64_u32 v[12:13], s0, v15, 0
    dd 0x8b007e0d    ; 02448: s_and_b32 s0, s13, exec_lo
    dd 0xbf870001    ; 0244c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04361e01    ; 02450: v_mad_u32 v13, s1, v15, v13
    dd 0xbfa10006    ; 02458: s_cbranch_scc0 6
    dd 0xbf870001    ; 0245c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5014150c    ; 02460: v_add_nc_u64_e32 v[10:11], v[12:13], v[10:11]
    dd 0xbfc60000    ; 02464: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x0000000a    ; 02468: global_store_b128 v[10:11], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e0c    ; 02474: s_and_b32 s0, s12, exec_lo
    dd 0xbfa2037b    ; 02478: s_cbranch_scc1 891
    dd 0x8b007e03    ; 0247c: s_and_b32 s0, s3, exec_lo
    dd 0xbfa20381    ; 02480: s_cbranch_scc1 897
    dd 0x8b007e02    ; 02484: s_and_b32 s0, s2, exec_lo
    dd 0xbfa10005    ; 02488: s_cbranch_scc0 5
    dd 0x5008090c    ; 0248c: v_add_nc_u64_e32 v[4:5], v[12:13], v[4:5]
    dd 0xbfc60000    ; 02490: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000004    ; 02494: global_store_b128 v[4:5], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 024a0: s_wait_xcnt 0x0
    dd 0xbfb00000    ; 024a4: s_endpgm
    dd 0x7e243a80    ; 024a8: v_mov_b64_e32 v[18:19], 0
    dd 0xbe8300c1    ; 024ac: s_mov_b32 s3, -1
    dd 0xd6100006, 0x0205214c    ; 024b0: v_bfe_u32 v6, v76, 16, 1
    dd 0xd6100007, 0x0205214d    ; 024b8: v_bfe_u32 v7, v77, 16, 1
    dd 0xd6100002, 0x0205214a    ; 024c0: v_bfe_u32 v2, v74, 16, 1
    dd 0xd6100003, 0x02052142    ; 024c8: v_bfe_u32 v3, v66, 16, 1
    dd 0xd6100004, 0x0205214b    ; 024d0: v_bfe_u32 v4, v75, 16, 1
    dd 0xd6550006, 0x03fe0d4c, 0x00007fff    ; 024d8: v_add3_u32 v6, v76, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f4d, 0x00007fff    ; 024e4: v_add3_u32 v7, v77, v7, 0x7fff
    dd 0xd6100005, 0x02052143    ; 024f0: v_bfe_u32 v5, v67, 16, 1
    dd 0xd6100008, 0x0205214f    ; 024f8: v_bfe_u32 v8, v79, 16, 1
    dd 0xd6550002, 0x03fe054a, 0x00007fff    ; 02500: v_add3_u32 v2, v74, v2, 0x7fff
    dd 0x36180cff, 0xffff0000    ; 0250c: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0x361a0eff, 0xffff0000    ; 02514: v_and_b32_e32 v13, 0xffff0000, v7
    dd 0xd6100006, 0x0205214e    ; 0251c: v_bfe_u32 v6, v78, 16, 1
    dd 0xd6100007, 0x02052146    ; 02524: v_bfe_u32 v7, v70, 16, 1
    dd 0xd6550003, 0x03fe0742, 0x00007fff    ; 0252c: v_add3_u32 v3, v66, v3, 0x7fff
    dd 0xd6550004, 0x03fe094b, 0x00007fff    ; 02538: v_add3_u32 v4, v75, v4, 0x7fff
    dd 0xd6550005, 0x03fe0b43, 0x00007fff    ; 02544: v_add3_u32 v5, v67, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d4e, 0x00007fff    ; 02550: v_add3_u32 v6, v78, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f46, 0x00007fff    ; 0255c: v_add3_u32 v7, v70, v7, 0x7fff
    dd 0xd6550008, 0x03fe114f, 0x00007fff    ; 02568: v_add3_u32 v8, v79, v8, 0x7fff
    dd 0x361404ff, 0xffff0000    ; 02574: v_and_b32_e32 v10, 0xffff0000, v2
    dd 0x360406ff, 0xffff0000    ; 0257c: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x361608ff, 0xffff0000    ; 02584: v_and_b32_e32 v11, 0xffff0000, v4
    dd 0x36060aff, 0xffff0000    ; 0258c: v_and_b32_e32 v3, 0xffff0000, v5
    dd 0xd6100004, 0x02052144    ; 02594: v_bfe_u32 v4, v68, 16, 1
    dd 0xd6100005, 0x02052145    ; 0259c: v_bfe_u32 v5, v69, 16, 1
    dd 0x361c0cff, 0xffff0000    ; 025a4: v_and_b32_e32 v14, 0xffff0000, v6
    dd 0x360c0eff, 0xffff0000    ; 025ac: v_and_b32_e32 v6, 0xffff0000, v7
    dd 0x361e10ff, 0xffff0000    ; 025b4: v_and_b32_e32 v15, 0xffff0000, v8
    dd 0xd6100007, 0x02052147    ; 025bc: v_bfe_u32 v7, v71, 16, 1
    dd 0xd6100008, 0x02052150    ; 025c4: v_bfe_u32 v8, v80, 16, 1
    dd 0xd6100009, 0x02052148    ; 025cc: v_bfe_u32 v9, v72, 16, 1
    dd 0xd6100010, 0x02052151    ; 025d4: v_bfe_u32 v16, v81, 16, 1
    dd 0xd6100011, 0x02052149    ; 025dc: v_bfe_u32 v17, v73, 16, 1
    dd 0xd6550004, 0x03fe0944, 0x00007fff    ; 025e4: v_add3_u32 v4, v68, v4, 0x7fff
    dd 0xd6550005, 0x03fe0b45, 0x00007fff    ; 025f0: v_add3_u32 v5, v69, v5, 0x7fff
    dd 0xd6550007, 0x03fe0f47, 0x00007fff    ; 025fc: v_add3_u32 v7, v71, v7, 0x7fff
    dd 0xd6550008, 0x03fe1150, 0x00007fff    ; 02608: v_add3_u32 v8, v80, v8, 0x7fff
    dd 0xd6550009, 0x03fe1348, 0x00007fff    ; 02614: v_add3_u32 v9, v72, v9, 0x7fff
    dd 0xd6550016, 0x03fe2151, 0x00007fff    ; 02620: v_add3_u32 v22, v81, v16, 0x7fff
    dd 0xd6550017, 0x03fe2349, 0x00007fff    ; 0262c: v_add3_u32 v23, v73, v17, 0x7fff
    dd 0x360808ff, 0xffff0000    ; 02638: v_and_b32_e32 v4, 0xffff0000, v4
    dd 0x360a0aff, 0xffff0000    ; 02640: v_and_b32_e32 v5, 0xffff0000, v5
    dd 0x360e0eff, 0xffff0000    ; 02648: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x362010ff, 0xffff0000    ; 02650: v_and_b32_e32 v16, 0xffff0000, v8
    dd 0x361012ff, 0xffff0000    ; 02658: v_and_b32_e32 v8, 0xffff0000, v9
    dd 0x36222cff, 0xffff0000    ; 02660: v_and_b32_e32 v17, 0xffff0000, v22
    dd 0x36122eff, 0xffff0000    ; 02668: v_and_b32_e32 v9, 0xffff0000, v23
    dd 0x8b6a037e    ; 02670: s_and_b32 vcc_lo, exec_lo, s3
    dd 0xbfa400ec    ; 02674: s_cbranch_vccnz 236
    dd 0xca220080, 0x1f1e2a81    ; 02678: v_dual_mov_b32 v31, 0 :: v_dual_lshlrev_b32 v30, 1, v21
    dd 0xca100105, 0x292a010f    ; 02680: v_dual_mov_b32 v41, v5 :: v_dual_mov_b32 v42, v15
    dd 0xca10010d, 0x25260102    ; 02688: v_dual_mov_b32 v37, v13 :: v_dual_mov_b32 v38, v2
    dd 0xbf870003    ; 02690: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd652001a, 0x0449051e    ; 02694: v_lshl_add_u64 v[26:27], v[30:31], 2, v[18:19]
    dd 0xcf448081, 0x00140107, 0x2c00001e    ; 0269c: v_dual_lshlrev_b32 v30, 1, v20 :: v_dual_mov_b32 v44, v7
    dd 0xca100111, 0x2e260104    ; 026a8: v_dual_mov_b32 v46, v17 :: v_dual_mov_b32 v39, v4
    dd 0x7e500303    ; 026b0: v_mov_b32_e32 v40, v3
    dd 0xbf850001    ; 026b4: s_clause 0x1
    dd 0xee05c07c, 0x00000016, 0x0000001a    ; 026b8: global_load_b128 v[22:25], v[26:27], off
    dd 0xee05c07c, 0x0000001a, 0x0000101a    ; 026c4: global_load_b128 v[26:29], v[26:27], off offset:16
    dd 0xd6520022, 0x0449051e    ; 026d0: v_lshl_add_u64 v[34:35], v[30:31], 2, v[18:19]
    dd 0xbf850001    ; 026d8: s_clause 0x1
    dd 0xee05c07c, 0x00000012, 0x00000022    ; 026dc: global_load_b128 v[18:21], v[34:35], off
    dd 0xee05c07c, 0x0000001e, 0x00001022    ; 026e8: global_load_b128 v[30:33], v[34:35], off offset:16
    dd 0xbfc50000    ; 026f4: s_wait_xcnt 0x0
    dd 0xca10010a, 0x2222010c    ; 026f8: v_dual_mov_b32 v34, v10 :: v_dual_mov_b32 v35, v12
    dd 0xcf20810b, 0x00000109, 0x30000024    ; 02700: v_dual_mov_b32 v36, v11 :: v_dual_mov_b32 v48, v9
    dd 0xbfc00003    ; 0270c: s_wait_loadcnt 0x3
    dd 0xca100117, 0x32320118    ; 02710: v_dual_mov_b32 v50, v23 :: v_dual_mov_b32 v51, v24
    dd 0xcf0c3116, 0x000a0117, 0x2d000b2b    ; 02718: v_dual_mul_f32 v43, v22, v10 :: v_dual_mul_f32 v45, v23, v11
    dd 0xcf203119, 0x00000119, 0x2f000c17    ; 02724: v_dual_mov_b32 v23, v25 :: v_dual_mul_f32 v47, v25, v12
    dd 0x10621b18    ; 02730: v_mul_f32_e32 v49, v24, v13
    dd 0xbfc00002    ; 02734: s_wait_loadcnt 0x2
    dd 0xcc28400a, 0x0a021d1a    ; 02738: v_pk_mul_f32 v[10:11], v[26:27], v[14:15] op_sel_hi:[1,0]
    dd 0xcc28480c, 0x0202551a    ; 02740: v_pk_mul_f32 v[12:13], v[26:27], v[42:43] op_sel:[1,0] op_sel_hi:[0,0]
    dd 0xcc28400e, 0x0a02211c    ; 02748: v_pk_mul_f32 v[14:15], v[28:29], v[16:17] op_sel_hi:[1,0]
    dd 0xca10011d, 0x1010011c    ; 02750: v_dual_mov_b32 v16, v29 :: v_dual_mov_b32 v17, v28
    dd 0xbfc00001    ; 02758: s_wait_loadcnt 0x1
    dd 0xca100113, 0x18180114    ; 0275c: v_dual_mov_b32 v24, v19 :: v_dual_mov_b32 v25, v20
    dd 0xcc28401a, 0x1a024532    ; 02764: v_pk_mul_f32 v[26:27], v[50:51], v[34:35]
    dd 0xcc284016, 0x1a024916    ; 0276c: v_pk_mul_f32 v[22:23], v[22:23], v[36:37]
    dd 0xcf0c8113, 0x00030115, 0x1300001d    ; 02774: v_dual_mul_f32 v29, v19, v3 :: v_dual_mov_b32 v19, v21
    dd 0xcf0c5112, 0x0002012b, 0x2a002d1c    ; 02780: v_dual_mul_f32 v28, v18, v2 :: v_dual_sub_f32 v42, v43, v45
    dd 0xcf103131, 0x002f0114, 0x24000522    ; 0278c: v_dual_add_f32 v34, v49, v47 :: v_dual_mul_f32 v36, v20, v5
    dd 0x10460915    ; 02798: v_mul_f32_e32 v35, v21, v4
    dd 0xcc294202, 0x5a02190a    ; 0279c: v_pk_add_f32 v[2:3], v[10:11], v[12:13] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294004, 0x1a02190a    ; 027a4: v_pk_add_f32 v[4:5], v[10:11], v[12:13]
    dd 0xbfc00000    ; 027ac: s_wait_loadcnt 0x0
    dd 0xcc284006, 0x0a020d1e    ; 027b0: v_pk_mul_f32 v[6:7], v[30:31], v[6:7] op_sel_hi:[1,0]
    dd 0xcc28480a, 0x0202591e    ; 027b8: v_pk_mul_f32 v[10:11], v[30:31], v[44:45] op_sel:[1,0] op_sel_hi:[0,0]
    dd 0xcc28400c, 0x0a025d10    ; 027c0: v_pk_mul_f32 v[12:13], v[16:17], v[46:47] op_sel_hi:[1,0]
    dd 0xca100121, 0x10100120    ; 027c8: v_dual_mov_b32 v16, v33 :: v_dual_mov_b32 v17, v32
    dd 0xcc294014, 0x1a022d1a    ; 027d0: v_pk_add_f32 v[20:21], v[26:27], v[22:23]
    dd 0xcc294216, 0x5a022d1a    ; 027d8: v_pk_add_f32 v[22:23], v[26:27], v[22:23] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc284018, 0x1a024d18    ; 027e0: v_pk_mul_f32 v[24:25], v[24:25], v[38:39]
    dd 0xcc284012, 0x1a025112    ; 027e8: v_pk_mul_f32 v[18:19], v[18:19], v[40:41]
    dd 0xcc284008, 0x0a021120    ; 027f0: v_pk_mul_f32 v[8:9], v[32:33], v[8:9] op_sel_hi:[1,0]
    dd 0xd6100003, 0x0205212a    ; 027f8: v_bfe_u32 v3, v42, 16, 1
    dd 0xd6100004, 0x02052122    ; 02800: v_bfe_u32 v4, v34, 16, 1
    dd 0x082a3b1c    ; 02808: v_sub_f32_e32 v21, v28, v29
    dd 0xcf115124, 0x00230090, 0x1e000516    ; 0280c: v_dual_add_f32 v22, v36, v35 :: v_dual_lshrrev_b32 v30, 16, v5
    dd 0x323e0490    ; 02818: v_lshrrev_b32_e32 v31, 16, v2
    dd 0xcc29421a, 0x5a021506    ; 0281c: v_pk_add_f32 v[26:27], v[6:7], v[10:11] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294006, 0x1a021506    ; 02824: v_pk_add_f32 v[6:7], v[6:7], v[10:11]
    dd 0xcc29421c, 0x5a02190e    ; 0282c: v_pk_add_f32 v[28:29], v[14:15], v[12:13] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc29400a, 0x1a02190e    ; 02834: v_pk_add_f32 v[10:11], v[14:15], v[12:13]
    dd 0xcc28400c, 0x0a026110    ; 0283c: v_pk_mul_f32 v[12:13], v[16:17], v[48:49] op_sel_hi:[1,0]
    dd 0xcc294010, 0x1a022518    ; 02844: v_pk_add_f32 v[16:17], v[24:25], v[18:19]
    dd 0xcc294212, 0x5a022518    ; 0284c: v_pk_add_f32 v[18:19], v[24:25], v[18:19] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xd6550003, 0x03fe072a, 0x00007fff    ; 02854: v_add3_u32 v3, v42, v3, 0x7fff
    dd 0xcf555090, 0x00170090, 0x0e001406    ; 02860: v_dual_lshrrev_b32 v6, 16, v23 :: v_dual_lshrrev_b32 v14, 16, v20
    dd 0x36243c81    ; 0286c: v_and_b32_e32 v18, 1, v30
    dd 0xd6550004, 0x03fe0922, 0x00007fff    ; 02870: v_add3_u32 v4, v34, v4, 0x7fff
    dd 0xd610000f, 0x02052115    ; 0287c: v_bfe_u32 v15, v21, 16, 1
    dd 0xd6100011, 0x02052116    ; 02884: v_bfe_u32 v17, v22, 16, 1
    dd 0xcf552090, 0x001a0081, 0x1b401f1e    ; 0288c: v_dual_lshrrev_b32 v30, 16, v26 :: v_dual_bitop2_b32 v27, 1, v31 bitop3:0x40
    dd 0xcf555090, 0x00070090, 0x20001c1d    ; 02898: v_dual_lshrrev_b32 v29, 16, v7 :: v_dual_lshrrev_b32 v32, 16, v28
    dd 0x323e1690    ; 028a4: v_lshrrev_b32_e32 v31, 16, v11
    dd 0xcc294218, 0x5a021908    ; 028a8: v_pk_add_f32 v[24:25], v[8:9], v[12:13] neg_lo:[0,1] neg_hi:[0,1]
    dd 0xcc294008, 0x1a021908    ; 028b0: v_pk_add_f32 v[8:9], v[8:9], v[12:13]
    dd 0x361406ff, 0xffff0000    ; 028b8: v_and_b32_e32 v10, 0xffff0000, v3
    dd 0xcf552090, 0x00100081, 0x0340060c    ; 028c0: v_dual_lshrrev_b32 v12, 16, v16 :: v_dual_bitop2_b32 v3, 1, v6 bitop3:0x40
    dd 0xcf552090, 0x00130081, 0x06400e08    ; 028cc: v_dual_lshrrev_b32 v8, 16, v19 :: v_dual_bitop2_b32 v6, 1, v14 bitop3:0x40
    dd 0x361a08ff, 0xffff0000    ; 028d8: v_and_b32_e32 v13, 0xffff0000, v4
    dd 0xd6550004, 0x03fe1f15, 0x00007fff    ; 028e0: v_add3_u32 v4, v21, v15, 0x7fff
    dd 0xd655000e, 0x03fe2316, 0x00007fff    ; 028ec: v_add3_u32 v14, v22, v17, 0x7fff
    dd 0xd655000f, 0x03fe2505, 0x00007fff    ; 028f8: v_add3_u32 v15, v5, v18, 0x7fff
    dd 0xd6550011, 0x03fe3702, 0x00007fff    ; 02904: v_add3_u32 v17, v2, v27, 0x7fff
    dd 0xcf552090, 0x00180081, 0x12401d1d    ; 02910: v_dual_lshrrev_b32 v29, 16, v24 :: v_dual_bitop2_b32 v18, 1, v29 bitop3:0x40
    dd 0x362a3c81    ; 0291c: v_and_b32_e32 v21, 1, v30
    dd 0xcf552090, 0x00090081, 0x16401f1b    ; 02920: v_dual_lshrrev_b32 v27, 16, v9 :: v_dual_bitop2_b32 v22, 1, v31 bitop3:0x40
    dd 0x36324081    ; 0292c: v_and_b32_e32 v25, 1, v32
    dd 0xd6550003, 0x03fe0717, 0x00007fff    ; 02930: v_add3_u32 v3, v23, v3, 0x7fff
    dd 0x360408ff, 0xffff0000    ; 0293c: v_and_b32_e32 v2, 0xffff0000, v4
    dd 0x36081081    ; 02944: v_and_b32_e32 v4, 1, v8
    dd 0x36101881    ; 02948: v_and_b32_e32 v8, 1, v12
    dd 0x360a1cff, 0xffff0000    ; 0294c: v_and_b32_e32 v5, 0xffff0000, v14
    dd 0x361c22ff, 0xffff0000    ; 02954: v_and_b32_e32 v14, 0xffff0000, v17
    dd 0xd6550007, 0x03fe2507, 0x00007fff    ; 0295c: v_add3_u32 v7, v7, v18, 0x7fff
    dd 0xd6550011, 0x03fe2b1a, 0x00007fff    ; 02968: v_add3_u32 v17, v26, v21, 0x7fff
    dd 0xd6550012, 0x03fe2d0b, 0x00007fff    ; 02974: v_add3_u32 v18, v11, v22, 0x7fff
    dd 0x362a3681    ; 02980: v_and_b32_e32 v21, 1, v27
    dd 0x362c3a81    ; 02984: v_and_b32_e32 v22, 1, v29
    dd 0xd6550006, 0x03fe0d14, 0x00007fff    ; 02988: v_add3_u32 v6, v20, v6, 0x7fff
    dd 0xd6550014, 0x03fe331c, 0x00007fff    ; 02994: v_add3_u32 v20, v28, v25, 0x7fff
    dd 0x361806ff, 0xffff0000    ; 029a0: v_and_b32_e32 v12, 0xffff0000, v3
    dd 0xd6550003, 0x03fe0913, 0x00007fff    ; 029a8: v_add3_u32 v3, v19, v4, 0x7fff
    dd 0xd6550008, 0x03fe1110, 0x00007fff    ; 029b4: v_add3_u32 v8, v16, v8, 0x7fff
    dd 0xd6550009, 0x03fe2b09, 0x00007fff    ; 029c0: v_add3_u32 v9, v9, v21, 0x7fff
    dd 0xd6550010, 0x03fe2d18, 0x00007fff    ; 029cc: v_add3_u32 v16, v24, v22, 0x7fff
    dd 0x361e1eff, 0xffff0000    ; 029d8: v_and_b32_e32 v15, 0xffff0000, v15
    dd 0x36160cff, 0xffff0000    ; 029e0: v_and_b32_e32 v11, 0xffff0000, v6
    dd 0x360e0eff, 0xffff0000    ; 029e8: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x360c22ff, 0xffff0000    ; 029f0: v_and_b32_e32 v6, 0xffff0000, v17
    dd 0x362224ff, 0xffff0000    ; 029f8: v_and_b32_e32 v17, 0xffff0000, v18
    dd 0x360806ff, 0xffff0000    ; 02a00: v_and_b32_e32 v4, 0xffff0000, v3
    dd 0x360610ff, 0xffff0000    ; 02a08: v_and_b32_e32 v3, 0xffff0000, v8
    dd 0x361212ff, 0xffff0000    ; 02a10: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361020ff, 0xffff0000    ; 02a18: v_and_b32_e32 v8, 0xffff0000, v16
    dd 0x362028ff, 0xffff0000    ; 02a20: v_and_b32_e32 v16, 0xffff0000, v20
    dd 0xd62a0512, 0x0409010a    ; 02a28: v_max3_num_f32 v18, |v10|, 0, |v2|
    dd 0x7f2a3880    ; 02a30: v_mov_b16_e32 v21.h, 0
    dd 0xbe8300ff, 0xc3e00000    ; 02a34: s_mov_b32 s3, 0xc3e00000
    dd 0xbf870112    ; 02a3c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0612, 0x040e1712    ; 02a40: v_max3_num_f32 v18, v18, |v11|, |v3|
    dd 0xd6440016, 0x03fe2b15, 0x07060302    ; 02a48: v_perm_b32 v22, v21, v21, 0x7060302
    dd 0xd6440017, 0x03fe2b15, 0x07060302    ; 02a54: v_perm_b32 v23, v21, v21, 0x7060302
    dd 0xbf870123    ; 02a60: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd62a0612, 0x04121912    ; 02a64: v_max3_num_f32 v18, v18, |v12|, |v4|
    dd 0x7e2a3995    ; 02a6c: v_mov_b16_e32 v21.l, v21.h
    dd 0xd62a0612, 0x04161b12    ; 02a70: v_max3_num_f32 v18, v18, |v13|, |v5|
    dd 0xbf870091    ; 02a78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0612, 0x041a1d12    ; 02a7c: v_max3_num_f32 v18, v18, |v14|, |v6|
    dd 0xd62a0612, 0x041e1f12    ; 02a84: v_max3_num_f32 v18, v18, |v15|, |v7|
    dd 0xbf870091    ; 02a8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0612, 0x04222112    ; 02a90: v_max3_num_f32 v18, v18, |v16|, |v8|
    dd 0xd62a0612, 0x04262312    ; 02a98: v_max3_num_f32 v18, v18, |v17|, |v9|
    dd 0xbf870091    ; 02aa0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6730013, 0x02812112    ; 02aa4: v_permlane_xor_b32 v19, v18, 16, 32
    dd 0xd62a0012, 0x03fe2712, 0x38d1b717    ; 02aac: v_max3_num_f32 v18, v18, v19, 0x38d1b717
    dd 0x1626c8ff, 0x00000050    ; 02ab8: v_mul_u32_u24_e32 v19, 0x50, v100
    dd 0xbf870112    ; 02ac0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x102424ff, 0x3b124925    ; 02ac4: v_mul_f32_e32 v18, 0x3b124925, v18
    dd 0xd6550001, 0x04062602    ; 02acc: v_add3_u32 v1, s2, v19, v1
    dd 0xbf870092    ; 02ad4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a2424ff, 0x007fffff    ; 02ad8: v_add_nc_u32_e32 v18, 0x7fffff, v18
    dd 0x362824ff, 0xff800000    ; 02ae0: v_and_b32_e32 v20, 0xff800000, v18
    dd 0xbf870121    ; 02ae8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x4c3028ff, 0x7f000000    ; 02aec: v_sub_nc_u32_e32 v24, 0x7f000000, v20
    dd 0xd6440014, 0x03fe2b15, 0x07060302    ; 02af4: v_perm_b32 v20, v21, v21, 0x7060302
    dd 0xc8c6310a, 0x0a0a310b    ; 02b00: v_dual_mul_f32 v10, v10, v24 :: v_dual_mul_f32 v11, v11, v24
    dd 0xc8c6310c, 0x0c0c310d    ; 02b08: v_dual_mul_f32 v12, v12, v24 :: v_dual_mul_f32 v13, v13, v24
    dd 0xc8c6310e, 0x0e0e310f    ; 02b10: v_dual_mul_f32 v14, v14, v24 :: v_dual_mul_f32 v15, v15, v24
    dd 0xc8c63110, 0x10103111    ; 02b18: v_dual_mul_f32 v16, v16, v24 :: v_dual_mul_f32 v17, v17, v24
    dd 0xc8c63102, 0x02023103    ; 02b20: v_dual_mul_f32 v2, v2, v24 :: v_dual_mul_f32 v3, v3, v24
    dd 0xc8c63104, 0x04043105    ; 02b28: v_dual_mul_f32 v4, v4, v24 :: v_dual_mul_f32 v5, v5, v24
    dd 0xc8c63106, 0x06063107    ; 02b30: v_dual_mul_f32 v6, v6, v24 :: v_dual_mul_f32 v7, v7, v24
    dd 0xc8c63108, 0x08083109    ; 02b38: v_dual_mul_f32 v8, v8, v24 :: v_dual_mul_f32 v9, v9, v24
    dd 0xd631000a, 0x03fc070a, 0x43e00000    ; 02b40: v_med3_num_f32 v10, v10, s3, 0x43e00000
    dd 0xd631000b, 0x03fc070b, 0x43e00000    ; 02b4c: v_med3_num_f32 v11, v11, s3, 0x43e00000
    dd 0xd631000c, 0x03fc070c, 0x43e00000    ; 02b58: v_med3_num_f32 v12, v12, s3, 0x43e00000
    dd 0xd631000d, 0x03fc070d, 0x43e00000    ; 02b64: v_med3_num_f32 v13, v13, s3, 0x43e00000
    dd 0xd631000e, 0x03fc070e, 0x43e00000    ; 02b70: v_med3_num_f32 v14, v14, s3, 0x43e00000
    dd 0xd631000f, 0x03fc070f, 0x43e00000    ; 02b7c: v_med3_num_f32 v15, v15, s3, 0x43e00000
    dd 0xd6310010, 0x03fc0710, 0x43e00000    ; 02b88: v_med3_num_f32 v16, v16, s3, 0x43e00000
    dd 0xd6310011, 0x03fc0711, 0x43e00000    ; 02b94: v_med3_num_f32 v17, v17, s3, 0x43e00000
    dd 0xd6310002, 0x03fc0702, 0x43e00000    ; 02ba0: v_med3_num_f32 v2, v2, s3, 0x43e00000
    dd 0xd6310003, 0x03fc0703, 0x43e00000    ; 02bac: v_med3_num_f32 v3, v3, s3, 0x43e00000
    dd 0xd6310004, 0x03fc0704, 0x43e00000    ; 02bb8: v_med3_num_f32 v4, v4, s3, 0x43e00000
    dd 0xd6310005, 0x03fc0705, 0x43e00000    ; 02bc4: v_med3_num_f32 v5, v5, s3, 0x43e00000
    dd 0xd6310006, 0x03fc0706, 0x43e00000    ; 02bd0: v_med3_num_f32 v6, v6, s3, 0x43e00000
    dd 0xd6310007, 0x03fc0707, 0x43e00000    ; 02bdc: v_med3_num_f32 v7, v7, s3, 0x43e00000
    dd 0xd6310008, 0x03fc0708, 0x43e00000    ; 02be8: v_med3_num_f32 v8, v8, s3, 0x43e00000
    dd 0xd6310009, 0x03fc0709, 0x43e00000    ; 02bf4: v_med3_num_f32 v9, v9, s3, 0x43e00000
    dd 0xd7690016, 0x0202170a    ; 02c00: v_cvt_pk_fp8_f32 v22.l, v10, v11
    dd 0xd7694016, 0x02021b0c    ; 02c08: v_cvt_pk_fp8_f32 v22.h, v12, v13 op_sel:[0,0,1]
    dd 0xd7690017, 0x02021f0e    ; 02c10: v_cvt_pk_fp8_f32 v23.l, v14, v15
    dd 0xd7694017, 0x02022310    ; 02c18: v_cvt_pk_fp8_f32 v23.h, v16, v17 op_sel:[0,0,1]
    dd 0xd7690014, 0x02020702    ; 02c20: v_cvt_pk_fp8_f32 v20.l, v2, v3
    dd 0xd7694014, 0x02020b04    ; 02c28: v_cvt_pk_fp8_f32 v20.h, v4, v5 op_sel:[0,0,1]
    dd 0xd7690015, 0x02020f06    ; 02c30: v_cvt_pk_fp8_f32 v21.l, v6, v7
    dd 0xd7694015, 0x02021308    ; 02c38: v_cvt_pk_fp8_f32 v21.h, v8, v9 op_sel:[0,0,1]
    dd 0xd938a2a0, 0x00141601    ; 02c40: ds_store_2addr_b64 v1, v[22:23], v[20:21] offset0:160 offset1:162
    dd 0x8b7e007e    ; 02c48: s_and_b32 exec_lo, exec_lo, s0
    dd 0xd6560001, 0x00910364    ; 02c4c: v_lshl_or_b32 v1, v100, 1, s36
    dd 0x32042497    ; 02c54: v_lshrrev_b32_e32 v2, 23, v18
    dd 0xd8781420, 0x00000201    ; 02c58: ds_store_b8 v1, v2 offset:5152
    dd 0x8c7e057e    ; 02c60: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbfc60000    ; 02c64: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02c68: s_barrier_signal -1
    dd 0xcf455084, 0x00000082, 0x01000002    ; 02c6c: v_dual_lshlrev_b32 v2, 4, v0 :: v_dual_lshrrev_b32 v1, 2, v0
    dd 0x7e0a0280    ; 02c78: v_mov_b32_e32 v5, 0
    dd 0x81003201    ; 02c7c: s_add_co_i32 s0, s1, s50
    dd 0xbe810080    ; 02c80: s_mov_b32 s1, 0
    dd 0xbf870002    ; 02c84: s_delay_alu instid0(VALU_DEP_2)
    dd 0x360804b0    ; 02c88: v_and_b32_e32 v4, 48, v2
    dd 0xa9820010    ; 02c8c: s_add_nc_u64 s[2:3], s[16:17], s[0:1]
    dd 0x85008500    ; 02c90: s_lshr_b32 s0, s0, 5
    dd 0x8b6a147e    ; 02c94: s_and_b32 vcc_lo, exec_lo, s20
    dd 0xa9800012    ; 02c98: s_add_nc_u64 s[0:1], s[18:19], s[0:1]
    dd 0x50040802    ; 02c9c: v_add_nc_u64_e32 v[2:3], s[2:3], v[4:5]
    dd 0xbf94ffff    ; 02ca0: s_barrier_wait 0xffff
    dd 0xbfa30025    ; 02ca4: s_cbranch_vccz 37
    dd 0xd60b0008, 0x0411ff01, 0x00000050    ; 02ca8: v_mad_u32_u24 v8, v1, 0x50, v4
    dd 0x4a020222    ; 02cb4: v_add_nc_u32_e32 v1, s34, v1
    dd 0x8b6a237e    ; 02cb8: s_and_b32 vcc_lo, exec_lo, s35
    dd 0xdbfc0000, 0x04000008    ; 02cbc: ds_load_b128 v[4:7], v8
    dd 0xdbfc0a00, 0x08000008    ; 02cc4: ds_load_b128 v[8:11], v8 offset:2560
    dd 0x4a1c02a0    ; 02ccc: v_add_nc_u32_e32 v14, 32, v1
    dd 0xd6fa000c, 0x040a021c    ; 02cd0: v_mad_nc_u64_u32 v[12:13], s28, v1, v[2:3]
    dd 0xbf870002    ; 02cd8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6fa0002, 0x040a1c1c    ; 02cdc: v_mad_nc_u64_u32 v[2:3], s28, v14, v[2:3]
    dd 0xbfc60001    ; 02ce4: s_wait_dscnt 0x1
    dd 0xee07407c, 0x02000000, 0x0000000c    ; 02ce8: global_store_b128 v[12:13], v[4:7], off
    dd 0xbfc60000    ; 02cf4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x04000000, 0x00000002    ; 02cf8: global_store_b128 v[2:3], v[8:11], off
    dd 0xbfa30123    ; 02d04: s_cbranch_vccz 291
    dd 0xcf450081, 0x00000022, 0x00000001    ; 02d08: v_dual_lshlrev_b32 v1, 1, v0 :: v_dual_add_nc_u32 v0, s34, v0
    dd 0xd8f01400, 0x02000001    ; 02d14: ds_load_u16 v2, v1 offset:5120
    dd 0xd6fa0000, 0x0002001d    ; 02d1c: v_mad_nc_u64_u32 v[0:1], s29, v0, s[0:1]
    dd 0xbfc60000    ; 02d24: s_wait_dscnt 0x0
    dd 0xee06407c, 0x01000000, 0x00000000    ; 02d28: global_store_b16 v[0:1], v2, off
    dd 0xbfb60003    ; 02d34: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 02d38: s_endpgm
    dd 0xd60b0004, 0x0411ff01, 0x00000050    ; 02d3c: v_mad_u32_u24 v4, v1, 0x50, v4
    dd 0xbe82007e    ; 02d48: s_mov_b32 s2, exec_lo
    dd 0x7d980221    ; 02d4c: v_cmpx_gt_u32_e32 s33, v1
    dd 0xbfa5000a    ; 02d50: s_cbranch_execz 10
    dd 0xdbfc0000, 0x06000004    ; 02d54: ds_load_b128 v[6:9], v4
    dd 0x4a0a0222    ; 02d5c: v_add_nc_u32_e32 v5, s34, v1
    dd 0xbf870001    ; 02d60: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fa000a, 0x040a0a1c    ; 02d64: v_mad_nc_u64_u32 v[10:11], s28, v5, v[2:3]
    dd 0xbfc60000    ; 02d6c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 02d70: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 02d7c: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 02d80: s_or_b32 exec_lo, exec_lo, s2
    dd 0x380202a0    ; 02d84: v_or_b32_e32 v1, 32, v1
    dd 0xbe82007e    ; 02d88: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 02d8c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980221    ; 02d90: v_cmpx_gt_u32_e32 s33, v1
    dd 0xbfa5000a    ; 02d94: s_cbranch_execz 10
    dd 0xdbfc0a00, 0x04000004    ; 02d98: ds_load_b128 v[4:7], v4 offset:2560
    dd 0x4a020222    ; 02da0: v_add_nc_u32_e32 v1, s34, v1
    dd 0xbf870001    ; 02da4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fa0002, 0x040a021c    ; 02da8: v_mad_nc_u64_u32 v[2:3], s28, v1, v[2:3]
    dd 0xbfc60000    ; 02db0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000002    ; 02db4: global_store_b128 v[2:3], v[4:7], off
    dd 0xbfc50000    ; 02dc0: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 02dc4: s_or_b32 exec_lo, exec_lo, s2
    dd 0x8982c021    ; 02dc8: s_min_u32 s2, s33, 64
    dd 0xbf870009    ; 02dcc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7c980002    ; 02dd0: v_cmp_gt_u32_e32 vcc_lo, s2, v0
    dd 0xbe82206a    ; 02dd4: s_and_saveexec_b32 s2, vcc_lo
    dd 0xbfa500ee    ; 02dd8: s_cbranch_execz 238
    dd 0xcf452081, 0x00000022, 0x00540001    ; 02ddc: v_dual_lshlrev_b32 v1, 1, v0 :: v_dual_bitop2_b32 v0, s34, v0 bitop3:0x54
    dd 0xd8f01400, 0x02000001    ; 02de8: ds_load_u16 v2, v1 offset:5120
    dd 0xd6fa0000, 0x0002001d    ; 02df0: v_mad_nc_u64_u32 v[0:1], s29, v0, s[0:1]
    dd 0xbfc60000    ; 02df8: s_wait_dscnt 0x0
    dd 0xee06407c, 0x01000000, 0x00000000    ; 02dfc: global_store_b16 v[0:1], v2, off
    dd 0xbfb60003    ; 02e08: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 02e0c: s_endpgm
    dd 0xd60b0002, 0x0409ff04, 0x00000110    ; 02e10: v_mad_u32_u24 v2, v4, 0x110, v2
    dd 0xbe80007e    ; 02e1c: s_mov_b32 s0, exec_lo
    dd 0x7d980821    ; 02e20: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000c    ; 02e24: s_cbranch_execz 12
    dd 0xdbfc0000, 0x06000002    ; 02e28: ds_load_b128 v[6:9], v2
    dd 0x38060822    ; 02e30: v_or_b32_e32 v3, s34, v4
    dd 0xbf870091    ; 02e34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa000a, 0x02020631    ; 02e38: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401050a    ; 02e40: v_lshl_add_u64 v[10:11], v[10:11], 2, v[0:1]
    dd 0xbfc60000    ; 02e48: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 02e4c: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 02e58: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 02e5c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060888    ; 02e60: v_or_b32_e32 v3, 8, v4
    dd 0xbe80007e    ; 02e64: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 02e68: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 02e6c: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000c    ; 02e70: s_cbranch_execz 12
    dd 0xdbfc0880, 0x06000002    ; 02e74: ds_load_b128 v[6:9], v2 offset:2176
    dd 0x4a060622    ; 02e7c: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf870091    ; 02e80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa000a, 0x02020631    ; 02e84: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401050a    ; 02e8c: v_lshl_add_u64 v[10:11], v[10:11], 2, v[0:1]
    dd 0xbfc60000    ; 02e94: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 02e98: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 02ea4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 02ea8: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060890    ; 02eac: v_or_b32_e32 v3, 16, v4
    dd 0xbe80007e    ; 02eb0: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 02eb4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 02eb8: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000c    ; 02ebc: s_cbranch_execz 12
    dd 0xdbfc1100, 0x06000002    ; 02ec0: ds_load_b128 v[6:9], v2 offset:4352
    dd 0x4a060622    ; 02ec8: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf870091    ; 02ecc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa000a, 0x02020631    ; 02ed0: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401050a    ; 02ed8: v_lshl_add_u64 v[10:11], v[10:11], 2, v[0:1]
    dd 0xbfc60000    ; 02ee0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 02ee4: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 02ef0: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 02ef4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060898    ; 02ef8: v_or_b32_e32 v3, 24, v4
    dd 0xbe80007e    ; 02efc: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 02f00: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 02f04: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000c    ; 02f08: s_cbranch_execz 12
    dd 0xdbfc1980, 0x06000002    ; 02f0c: ds_load_b128 v[6:9], v2 offset:6528
    dd 0x4a060622    ; 02f14: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf870091    ; 02f18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa000a, 0x02020631    ; 02f1c: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401050a    ; 02f24: v_lshl_add_u64 v[10:11], v[10:11], 2, v[0:1]
    dd 0xbfc60000    ; 02f2c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 02f30: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 02f3c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 02f40: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380608a0    ; 02f44: v_or_b32_e32 v3, 32, v4
    dd 0xbe80007e    ; 02f48: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 02f4c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 02f50: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000c    ; 02f54: s_cbranch_execz 12
    dd 0xdbfc2200, 0x06000002    ; 02f58: ds_load_b128 v[6:9], v2 offset:8704
    dd 0x4a060622    ; 02f60: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf870091    ; 02f64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa000a, 0x02020631    ; 02f68: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401050a    ; 02f70: v_lshl_add_u64 v[10:11], v[10:11], 2, v[0:1]
    dd 0xbfc60000    ; 02f78: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 02f7c: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 02f88: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 02f8c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380608a8    ; 02f90: v_or_b32_e32 v3, 40, v4
    dd 0xbe80007e    ; 02f94: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 02f98: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 02f9c: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000c    ; 02fa0: s_cbranch_execz 12
    dd 0xdbfc2a80, 0x06000002    ; 02fa4: ds_load_b128 v[6:9], v2 offset:10880
    dd 0x4a060622    ; 02fac: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf870091    ; 02fb0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa000a, 0x02020631    ; 02fb4: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401050a    ; 02fbc: v_lshl_add_u64 v[10:11], v[10:11], 2, v[0:1]
    dd 0xbfc60000    ; 02fc4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 02fc8: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 02fd4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 02fd8: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380608b0    ; 02fdc: v_or_b32_e32 v3, 48, v4
    dd 0xbe80007e    ; 02fe0: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 02fe4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 02fe8: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000c    ; 02fec: s_cbranch_execz 12
    dd 0xdbfc3300, 0x06000002    ; 02ff0: ds_load_b128 v[6:9], v2 offset:13056
    dd 0x4a060622    ; 02ff8: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf870091    ; 02ffc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa000a, 0x02020631    ; 03000: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401050a    ; 03008: v_lshl_add_u64 v[10:11], v[10:11], 2, v[0:1]
    dd 0xbfc60000    ; 03010: s_wait_dscnt 0x0
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 03014: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 03020: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 03024: s_or_b32 exec_lo, exec_lo, s0
    dd 0x380608b8    ; 03028: v_or_b32_e32 v3, 56, v4
    dd 0xbe80007e    ; 0302c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 03030: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 03034: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa50056    ; 03038: s_cbranch_execz 86
    dd 0xdbfc3b80, 0x04000002    ; 0303c: ds_load_b128 v[4:7], v2 offset:15232
    dd 0x4a040622    ; 03044: v_add_nc_u32_e32 v2, s34, v3
    dd 0xbf870091    ; 03048: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0002, 0x02020431    ; 0304c: v_mad_nc_u64_u32 v[2:3], s49, v2, 0
    dd 0xd6520000, 0x04010502    ; 03054: v_lshl_add_u64 v[0:1], v[2:3], 2, v[0:1]
    dd 0xbfc60000    ; 0305c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x02000000, 0x00000000    ; 03060: global_store_b128 v[0:1], v[4:7], off
    dd 0xbfb60003    ; 0306c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 03070: s_endpgm
    dd 0xbf870001    ; 03074: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 03078: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 0307c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 03080: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 0308c: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1f945    ; 03090: s_cbranch_scc0 63813
    dd 0xbf870001    ; 03094: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 03098: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 0309c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 030a0: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 030ac: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2f93f    ; 030b0: s_cbranch_scc1 63807
    dd 0xbfa0f943    ; 030b4: s_branch 63811
    dd 0xbf870001    ; 030b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 030bc: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 030c0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 030c4: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 030d0: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1f950    ; 030d4: s_cbranch_scc0 63824
    dd 0xbf870001    ; 030d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 030dc: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 030e0: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 030e4: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 030f0: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2f94a    ; 030f4: s_cbranch_scc1 63818
    dd 0xbfa0f94e    ; 030f8: s_branch 63822
    dd 0xbf870001    ; 030fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 03100: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 03104: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 03108: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e03    ; 03114: s_and_b32 s4, s3, exec_lo
    dd 0xbfa1f95b    ; 03118: s_cbranch_scc0 63835
    dd 0xbf870001    ; 0311c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 03120: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 03124: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 03128: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b047e02    ; 03134: s_and_b32 s4, s2, exec_lo
    dd 0xbfa2f955    ; 03138: s_cbranch_scc1 63829
    dd 0xbfa0f959    ; 0313c: s_branch 63833
    dd 0xbf870001    ; 03140: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5010110c    ; 03144: v_add_nc_u64_e32 v[8:9], v[12:13], v[8:9]
    dd 0xbfc60000    ; 03148: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000008    ; 0314c: global_store_b128 v[8:9], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e03    ; 03158: s_and_b32 s0, s3, exec_lo
    dd 0xbfa1f966    ; 0315c: s_cbranch_scc0 63846
    dd 0xbf870001    ; 03160: s_delay_alu instid0(VALU_DEP_1)
    dd 0x500c0d0c    ; 03164: v_add_nc_u64_e32 v[6:7], v[12:13], v[6:7]
    dd 0xbfc60000    ; 03168: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000006    ; 0316c: global_store_b128 v[6:7], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e02    ; 03178: s_and_b32 s0, s2, exec_lo
    dd 0xbfa10005    ; 0317c: s_cbranch_scc0 5
    dd 0x5008090c    ; 03180: v_add_nc_u64_e32 v[4:5], v[12:13], v[4:5]
    dd 0xbfc60000    ; 03184: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000004    ; 03188: global_store_b128 v[4:5], v[0:3], off scope:SCOPE_SYS
    dd 0xbfb60003    ; 03194: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 03198: s_endpgm
    dd 0xbf870001    ; 0319c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 031a0: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 031a4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 031a8: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e03    ; 031b4: s_and_b32 s5, s3, exec_lo
    dd 0xbfa1fc49    ; 031b8: s_cbranch_scc0 64585
    dd 0xbf870001    ; 031bc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 031c0: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 031c4: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 031c8: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e02    ; 031d4: s_and_b32 s5, s2, exec_lo
    dd 0xbfa2fc43    ; 031d8: s_cbranch_scc1 64579
    dd 0xbfa0fc47    ; 031dc: s_branch 64583
    dd 0xbf870001    ; 031e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 031e4: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 031e8: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 031ec: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e03    ; 031f8: s_and_b32 s5, s3, exec_lo
    dd 0xbfa1fc5b    ; 031fc: s_cbranch_scc0 64603
    dd 0xbf870001    ; 03200: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 03204: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 03208: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0320c: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e02    ; 03218: s_and_b32 s5, s2, exec_lo
    dd 0xbfa2fc55    ; 0321c: s_cbranch_scc1 64597
    dd 0xbfa0fc59    ; 03220: s_branch 64601
    dd 0xbf870001    ; 03224: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 03228: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 0322c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 03230: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e03    ; 0323c: s_and_b32 s5, s3, exec_lo
    dd 0xbfa1fc6d    ; 03240: s_cbranch_scc0 64621
    dd 0xbf870001    ; 03244: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 03248: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 0324c: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 03250: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b057e02    ; 0325c: s_and_b32 s5, s2, exec_lo
    dd 0xbfa2fc67    ; 03260: s_cbranch_scc1 64615
    dd 0xbfa0fc6b    ; 03264: s_branch 64619
    dd 0xbf870001    ; 03268: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5010110c    ; 0326c: v_add_nc_u64_e32 v[8:9], v[12:13], v[8:9]
    dd 0xbfc60000    ; 03270: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000008    ; 03274: global_store_b128 v[8:9], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e03    ; 03280: s_and_b32 s0, s3, exec_lo
    dd 0xbfa1fc7f    ; 03284: s_cbranch_scc0 64639
    dd 0xbf870001    ; 03288: s_delay_alu instid0(VALU_DEP_1)
    dd 0x500c0d0c    ; 0328c: v_add_nc_u64_e32 v[6:7], v[12:13], v[6:7]
    dd 0xbfc60000    ; 03290: s_wait_dscnt 0x0
    dd 0xee07407c, 0x000c0000, 0x00000006    ; 03294: global_store_b128 v[6:7], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e02    ; 032a0: s_and_b32 s0, s2, exec_lo
    dd 0xbfa2fc79    ; 032a4: s_cbranch_scc1 64633
    dd 0xbfa0fc7d    ; 032a8: s_branch 64637
