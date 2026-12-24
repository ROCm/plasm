; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; MXFP8 GEMM, 32x64 tile, K step 512, 3 LDS buffers, non-temporal weight loads, filled by tensor_load_to_lds.
; Weights and row counts: C64_GEMM in host/plan/dsv41_step_plan.c.
; LDS 154432 B, kernarg 216 B, code 8524 B.
bits 64

    db 0x40, 0x5b, 0x02, 0x00, 0x00, 0x00, 0x00, 0x00, 0xd8, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x30, 0x04, 0x00, 0x00
    db 0x15, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

; ---- code ----
    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xb980081a, 0x00000002    ; 0001c: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_SCHED_MODE, 0, 2), 2
    dd 0xbf850004    ; 00024: s_clause 0x4
    dd 0xf4108900, 0xf8000000    ; 00028: s_load_b512 s[36:51], s[0:1], 0x0 nv
    dd 0xf4108d00, 0xf8000040    ; 00030: s_load_b512 s[52:67], s[0:1], 0x40 nv
    dd 0xf4108200, 0xf8000080    ; 00038: s_load_b512 s[8:23], s[0:1], 0x80 nv
    dd 0xf4103280, 0xf80000d0    ; 00040: s_load_b64 s[74:75], s[0:1], 0xd0 nv
    dd 0xf4105100, 0xf80000c0    ; 00048: s_load_b128 s[68:71], s[0:1], 0xc0 nv
    dd 0xbec80080    ; 00050: s_mov_b32 s72, 0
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
    dd 0xbf0aff02, 0xfffff1ff    ; 00088: s_cmp_lt_u32 s2, 0xfffff1ff
    dd 0x980180c1    ; 00090: s_cselect_b32 s1, -1, 0
    dd 0x8b02ff30, 0x000001ff    ; 00094: s_and_b32 s2, s48, 0x1ff
    dd 0x8b03bf2f    ; 0009c: s_and_b32 s3, s47, 63
    dd 0x8c000100    ; 000a0: s_or_b32 s0, s0, s1
    dd 0x8c010203    ; 000a4: s_or_b32 s1, s3, s2
    dd 0x980180c1    ; 000a8: s_cselect_b32 s1, -1, 0
    dd 0xbf870499    ; 000ac: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000100    ; 000b0: s_or_b32 s0, s0, s1
    dd 0x8b6a007e    ; 000b4: s_and_b32 vcc_lo, exec_lo, s0
    dd 0xbfa407f4    ; 000b8: s_cbranch_vccnz 2036
    dd 0x81009f2e    ; 000bc: s_add_co_i32 s0, s46, 31
    dd 0x8501862f    ; 000c0: s_lshr_b32 s1, s47, 6
    dd 0x8b028f72    ; 000c4: s_and_b32 s2, ttmp6, 15
    dd 0x9303ff72, 0x0004000c    ; 000c8: s_bfe_u32 s3, ttmp6, 0x4000c
    dd 0xb884199c    ; 000d0: s_getreg_b32 s4, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x85008500    ; 000d4: s_lshr_b32 s0, s0, 5
    dd 0x81038103    ; 000d8: s_add_co_i32 s3, s3, 1
    dd 0x96000001    ; 000dc: s_mul_i32 s0, s1, s0
    dd 0x96030375    ; 000e0: s_mul_i32 s3, ttmp9, s3
    dd 0x7e9a0500    ; 000e4: v_readfirstlane_b32 s77, v0
    dd 0x81020302    ; 000e8: s_add_co_i32 s2, s2, s3
    dd 0xbf068004    ; 000ec: s_cmp_eq_u32 s4, 0
    dd 0x98020275    ; 000f0: s_cselect_b32 s2, ttmp9, s2
    dd 0xbf0a8232    ; 000f4: s_cmp_lt_u32 s50, 2
    dd 0xbfa2001a    ; 000f8: s_cbranch_scc1 26
    dd 0xbe836500    ; 000fc: s_cvt_f32_u32 s3, s0
    dd 0x81840080    ; 00100: s_sub_co_i32 s4, 0, s0
    dd 0xbf87029a    ; 00104: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd6840003, 0x02010003    ; 00108: v_s_rcp_f32 s3, s3
    dd 0xa203ff03, 0x4f7ffffe    ; 00110: s_mul_f32 s3, s3, 0x4f7ffffe
    dd 0xbf87059b    ; 00118: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe836703    ; 0011c: s_cvt_u32_f32 s3, s3
    dd 0x96040304    ; 00120: s_mul_i32 s4, s4, s3
    dd 0xbf870499    ; 00124: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96840403    ; 00128: s_mul_hi_u32 s4, s3, s4
    dd 0x81030403    ; 0012c: s_add_co_i32 s3, s3, s4
    dd 0xbf870499    ; 00130: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96830302    ; 00134: s_mul_hi_u32 s3, s2, s3
    dd 0x96040003    ; 00138: s_mul_i32 s4, s3, s0
    dd 0x81058103    ; 0013c: s_add_co_i32 s5, s3, 1
    dd 0x81840402    ; 00140: s_sub_co_i32 s4, s2, s4
    dd 0xbf870009    ; 00144: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81860004    ; 00148: s_sub_co_i32 s6, s4, s0
    dd 0xbf090004    ; 0014c: s_cmp_ge_u32 s4, s0
    dd 0x98030305    ; 00150: s_cselect_b32 s3, s5, s3
    dd 0x98040406    ; 00154: s_cselect_b32 s4, s6, s4
    dd 0x81058103    ; 00158: s_add_co_i32 s5, s3, 1
    dd 0xbf090004    ; 0015c: s_cmp_ge_u32 s4, s0
    dd 0x98480305    ; 00160: s_cselect_b32 s72, s5, s3
    dd 0x8504854d    ; 00164: s_lshr_b32 s4, s77, 5
    dd 0x96030048    ; 00168: s_mul_i32 s3, s72, s0
    dd 0xbe856501    ; 0016c: s_cvt_f32_u32 s5, s1
    dd 0xbec90080    ; 00170: s_mov_b32 s73, 0
    dd 0x81860180    ; 00174: s_sub_co_i32 s6, 0, s1
    dd 0xbe800081    ; 00178: s_mov_b32 s0, 1
    dd 0xd6840005, 0x02010005    ; 0017c: v_s_rcp_f32 s5, s5
    dd 0x81820302    ; 00184: s_sub_co_i32 s2, s2, s3
    dd 0xbf870595    ; 00188: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa203ff05, 0x4f7ffffe    ; 0018c: s_mul_f32 s3, s5, 0x4f7ffffe
    dd 0xbe836703    ; 00194: s_cvt_u32_f32 s3, s3
    dd 0xbf87049b    ; 00198: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96060306    ; 0019c: s_mul_i32 s6, s6, s3
    dd 0x96850603    ; 001a0: s_mul_hi_u32 s5, s3, s6
    dd 0xbf870499    ; 001a4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81030503    ; 001a8: s_add_co_i32 s3, s3, s5
    dd 0x96830302    ; 001ac: s_mul_hi_u32 s3, s2, s3
    dd 0xbf8704b9    ; 001b0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x96050103    ; 001b4: s_mul_i32 s5, s3, s1
    dd 0x81068103    ; 001b8: s_add_co_i32 s6, s3, 1
    dd 0x81850502    ; 001bc: s_sub_co_i32 s5, s2, s5
    dd 0x81870105    ; 001c0: s_sub_co_i32 s7, s5, s1
    dd 0xbf090105    ; 001c4: s_cmp_ge_u32 s5, s1
    dd 0x98030306    ; 001c8: s_cselect_b32 s3, s6, s3
    dd 0x98050507    ; 001cc: s_cselect_b32 s5, s7, s5
    dd 0x81068103    ; 001d0: s_add_co_i32 s6, s3, 1
    dd 0xbf090105    ; 001d4: s_cmp_ge_u32 s5, s1
    dd 0x98030306    ; 001d8: s_cselect_b32 s3, s6, s3
    dd 0xbf8704b9    ; 001dc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x96010103    ; 001e0: s_mul_i32 s1, s3, s1
    dd 0x84228503    ; 001e4: s_lshl_b32 s34, s3, 5
    dd 0x81810102    ; 001e8: s_sub_co_i32 s1, s2, s1
    dd 0x84328601    ; 001ec: s_lshl_b32 s50, s1, 6
    dd 0xbf06803f    ; 001f0: s_cmp_eq_u32 s63, 0
    dd 0x98053f30    ; 001f4: s_cselect_b32 s5, s48, s63
    dd 0x851d8530    ; 001f8: s_lshr_b32 s29, s48, 5
    dd 0x8a81222e    ; 001fc: s_max_u32 s1, s46, s34
    dd 0xbf8704d9    ; 00200: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x81a12201    ; 00204: s_sub_co_i32 s33, s1, s34
    dd 0xbf068004    ; 00208: s_cmp_eq_u32 s4, 0
    dd 0x983e80c1    ; 0020c: s_cselect_b32 s62, -1, 0
    dd 0xbf08222e    ; 00210: s_cmp_gt_u32 s46, s34
    dd 0x983f80c1    ; 00214: s_cselect_b32 s63, -1, 0
    dd 0x8b013f3e    ; 00218: s_and_b32 s1, s62, s63
    dd 0xbf870009    ; 0021c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b017e01    ; 00220: s_and_b32 s1, s1, exec_lo
    dd 0xbfa1001e    ; 00224: s_cbranch_scc0 30
    dd 0xaa824836    ; 00228: s_mul_u64 s[2:3], s[54:55], s[72:73]
    dd 0x85068505    ; 0022c: s_lshr_b32 s6, s5, 5
    dd 0xbe8100ff, 0x00024600    ; 00230: s_mov_b32 s1, 0x24600
    dd 0x8419901d    ; 00238: s_lshl_b32 s25, s29, 16
    dd 0x841a9021    ; 0023c: s_lshl_b32 s26, s33, 16
    dd 0xbe9e00ff, 0x00010000    ; 00240: s_mov_b32 s30, 0x10000
    dd 0xbe9c00a0    ; 00248: s_mov_b32 s28, 32
    dd 0xbe9b00ff, 0x00a00000    ; 0024c: s_mov_b32 s27, 0xa00000
    dd 0xbe9800ff, 0x00200000    ; 00254: s_mov_b32 s24, 0x200000
    dd 0xbea30049    ; 0025c: s_mov_b32 s35, s73
    dd 0xbe870049    ; 00260: s_mov_b32 s7, s73
    dd 0xbe9f0049    ; 00264: s_mov_b32 s31, s73
    dd 0xaaaa2206    ; 00268: s_mul_u64 s[42:43], s[6:7], s[34:35]
    dd 0xbe9d0006    ; 0026c: s_mov_b32 s29, s6
    dd 0xa986262a    ; 00270: s_add_nc_u64 s[6:7], s[42:43], s[38:39]
    dd 0xbf870499    ; 00274: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xa9820206    ; 00278: s_add_nc_u64 s[2:3], s[6:7], s[2:3]
    dd 0x8b03ff03, 0x01ffffff    ; 0027c: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbf870499    ; 00284: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe83129f    ; 00288: s_bitset1_b32 s3, 31
    dd 0xd0710001, 0x7c000000, 0x7c7c1800    ; 0028c: tensor_load_to_lds s[0:3], s[24:31]
    dd 0x7e000000    ; 00298: v_nop
    dd 0xbfa00021    ; 0029c: s_branch 33
    dd 0xbe9c0082    ; 002a0: s_mov_b32 s28, 2
    dd 0xbf078204    ; 002a4: s_cmp_lg_u32 s4, 2
    dd 0xbfa2001e    ; 002a8: s_cbranch_scc1 30
    dd 0x8419901d    ; 002ac: s_lshl_b32 s25, s29, 16
    dd 0xbe9f0080    ; 002b0: s_mov_b32 s31, 0
    dd 0xbe9e00ff, 0x00010000    ; 002b4: s_mov_b32 s30, 0x10000
    dd 0xbe9b00ff, 0x00a00000    ; 002bc: s_mov_b32 s27, 0xa00000
    dd 0xbe9a00ff, 0x00020000    ; 002c4: s_mov_b32 s26, 0x20000
    dd 0xbe9800ff, 0x00200000    ; 002cc: s_mov_b32 s24, 0x200000
    dd 0xaa82483a    ; 002d4: s_mul_u64 s[2:3], s[58:59], s[72:73]
    dd 0x85068532    ; 002d8: s_lshr_b32 s6, s50, 5
    dd 0xbe8100ff, 0x00025a00    ; 002dc: s_mov_b32 s1, 0x25a00
    dd 0xbea6001d    ; 002e4: s_mov_b32 s38, s29
    dd 0xbe87001f    ; 002e8: s_mov_b32 s7, s31
    dd 0xbea7001f    ; 002ec: s_mov_b32 s39, s31
    dd 0xbf870499    ; 002f0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xaa862606    ; 002f4: s_mul_u64 s[6:7], s[6:7], s[38:39]
    dd 0xa9820602    ; 002f8: s_add_nc_u64 s[2:3], s[2:3], s[6:7]
    dd 0xbf870499    ; 002fc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xa9822a02    ; 00300: s_add_nc_u64 s[2:3], s[2:3], s[42:43]
    dd 0x8b03ff03, 0x01ffffff    ; 00304: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbf870499    ; 0030c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe83129f    ; 00310: s_bitset1_b32 s3, 31
    dd 0xd0710001, 0x7c100000, 0x7c7c1800    ; 00314: tensor_load_to_lds s[0:3], s[24:31] th:TH_LOAD_NT
    dd 0x7e000000    ; 00320: v_nop
    dd 0x8b1c8104    ; 00324: s_and_b32 s28, s4, 1
    dd 0xaa824834    ; 00328: s_mul_u64 s[2:3], s[52:53], s[72:73]
    dd 0xbe870080    ; 0032c: s_mov_b32 s7, 0
    dd 0xaa984838    ; 00330: s_mul_u64 s[24:25], s[56:57], s[72:73]
    dd 0x851f8432    ; 00334: s_lshr_b32 s31, s50, 4
    dd 0x841d8430    ; 00338: s_lshl_b32 s29, s48, 4
    dd 0xbe840090    ; 0033c: s_mov_b32 s4, 16
    dd 0xbe8104c0    ; 00340: s_brev_b32 s1, 64
    dd 0xbe8000ff, 0x07b00000    ; 00344: s_mov_b32 s0, 0x7b00000
    dd 0x8441841c    ; 0034c: s_lshl_b32 s65, s28, 4
    dd 0x8426811c    ; 00350: s_lshl_b32 s38, s28, 1
    dd 0x9623ff1c, 0x00002100    ; 00354: s_mul_i32 s35, s28, 0x2100
    dd 0x8c064122    ; 0035c: s_or_b32 s6, s34, s65
    dd 0xbe9a0005    ; 00360: s_mov_b32 s26, s5
    dd 0xbe9b0007    ; 00364: s_mov_b32 s27, s7
    dd 0xbe9e001d    ; 00368: s_mov_b32 s30, s29
    dd 0xaa9a061a    ; 0036c: s_mul_u64 s[26:27], s[26:27], s[6:7]
    dd 0x8c06261f    ; 00370: s_or_b32 s6, s31, s38
    dd 0xbf0ac04d    ; 00374: s_cmp_lt_u32 s77, 64
    dd 0xbe9f0007    ; 00378: s_mov_b32 s31, s7
    dd 0x984280c1    ; 0037c: s_cselect_b32 s66, -1, 0
    dd 0xaa9e1e06    ; 00380: s_mul_u64 s[30:31], s[6:7], s[30:31]
    dd 0xbe8600ff, 0x00010000    ; 00384: s_mov_b32 s6, 0x10000
    dd 0xbf0aff4d, 0x00000080    ; 0038c: s_cmp_lt_u32 s77, 0x80
    dd 0xa99a241a    ; 00394: s_add_nc_u64 s[26:27], s[26:27], s[36:37]
    dd 0x984380c1    ; 00398: s_cselect_b32 s67, -1, 0
    dd 0x84258e1c    ; 0039c: s_lshl_b32 s37, s28, 14
    dd 0xbf084121    ; 003a0: s_cmp_gt_u32 s33, s65
    dd 0xa9b8021a    ; 003a4: s_add_nc_u64 s[56:57], s[26:27], s[2:3]
    dd 0xa982281e    ; 003a8: s_add_nc_u64 s[2:3], s[30:31], s[40:41]
    dd 0x984c80c1    ; 003ac: s_cselect_b32 s76, -1, 0
    dd 0x8c29ff23, 0x00018000    ; 003b0: s_or_b32 s41, s35, 0x18000
    dd 0x819a4121    ; 003b8: s_sub_co_i32 s26, s33, s65
    dd 0xa9ba1802    ; 003bc: s_add_nc_u64 s[58:59], s[2:3], s[24:25]
    dd 0x8402901a    ; 003c0: s_lshl_b32 s2, s26, 16
    dd 0xbf08bf4d    ; 003c4: s_cmp_gt_u32 s77, 63
    dd 0xbe830001    ; 003c8: s_mov_b32 s3, s1
    dd 0xbfa2000f    ; 003cc: s_cbranch_scc1 15
    dd 0x8b187e4c    ; 003d0: s_and_b32 s24, s76, exec_lo
    dd 0xbfa10024    ; 003d4: s_cbranch_scc0 36
    dd 0x8b18ff39, 0x01ffffff    ; 003d8: s_and_b32 s24, s57, 0x1ffffff
    dd 0xbea80081    ; 003e0: s_mov_b32 s40, 1
    dd 0x8c2bff18, 0x80000000    ; 003e4: s_or_b32 s43, s24, 0x80000000
    dd 0xbeaa0038    ; 003ec: s_mov_b32 s42, s56
    dd 0x7e000000    ; 003f0: v_nop
    dd 0xbfcb000a    ; 003f4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0028    ; 003f8: tensor_load_to_lds s[40:43], s[0:7]
    dd 0x7e000000    ; 00404: v_nop
    dd 0xbfa00017    ; 00408: s_branch 23
    dd 0x8b187e43    ; 0040c: s_and_b32 s24, s67, exec_lo
    dd 0xbfa10015    ; 00410: s_cbranch_scc0 21
    dd 0x8b1bff3b, 0x01ffffff    ; 00414: s_and_b32 s27, s59, 0x1ffffff
    dd 0xbea40081    ; 0041c: s_mov_b32 s36, 1
    dd 0xbe9f0080    ; 00420: s_mov_b32 s31, 0
    dd 0xbe9e00ff, 0x00010000    ; 00424: s_mov_b32 s30, 0x10000
    dd 0xbe9c0082    ; 0042c: s_mov_b32 s28, 2
    dd 0xbe9a00ff, 0x00020000    ; 00430: s_mov_b32 s26, 0x20000
    dd 0xbe990484    ; 00438: s_brev_b32 s25, 4
    dd 0xbe9800ff, 0x00200000    ; 0043c: s_mov_b32 s24, 0x200000
    dd 0xbea6003a    ; 00444: s_mov_b32 s38, s58
    dd 0x8c27ff1b, 0x80000000    ; 00448: s_or_b32 s39, s27, 0x80000000
    dd 0xbe9b0019    ; 00450: s_mov_b32 s27, s25
    dd 0xbfcb000a    ; 00454: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c1824    ; 00458: tensor_load_to_lds s[36:39], s[24:31] th:TH_LOAD_NT
    dd 0x7e000000    ; 00464: v_nop
    dd 0x8b6a427e    ; 00468: s_and_b32 vcc_lo, exec_lo, s66
    dd 0xbfa30012    ; 0046c: s_cbranch_vccz 18
    dd 0x8b187e4c    ; 00470: s_and_b32 s24, s76, exec_lo
    dd 0xbe980081    ; 00474: s_mov_b32 s24, 1
    dd 0xbfa10029    ; 00478: s_cbranch_scc0 41
    dd 0x8119ff23, 0x0001c200    ; 0047c: s_add_co_i32 s25, s35, 0x1c200
    dd 0xa99aff38, 0x00000200    ; 00484: s_add_nc_u64 s[26:27], s[56:57], 0x200
    dd 0xbf870499    ; 0048c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b1bff1b, 0x01ffffff    ; 00490: s_and_b32 s27, s27, 0x1ffffff
    dd 0xbe9b129f    ; 00498: s_bitset1_b32 s27, 31
    dd 0x7e000000    ; 0049c: v_nop
    dd 0xbfcb000a    ; 004a0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0018    ; 004a4: tensor_load_to_lds s[24:27], s[0:7]
    dd 0x7e000000    ; 004b0: v_nop
    dd 0xbfa0001a    ; 004b4: s_branch 26
    dd 0x8b187e43    ; 004b8: s_and_b32 s24, s67, exec_lo
    dd 0xbeb40081    ; 004bc: s_mov_b32 s52, 1
    dd 0xbfa10017    ; 004c0: s_cbranch_scc0 23
    dd 0x8c35ff25, 0x00008000    ; 004c4: s_or_b32 s53, s37, 0x8000
    dd 0xa9b6ff3a, 0x00002000    ; 004cc: s_add_nc_u64 s[54:55], s[58:59], 0x2000
    dd 0xbe9f0080    ; 004d4: s_mov_b32 s31, 0
    dd 0xbe9e00ff, 0x00010000    ; 004d8: s_mov_b32 s30, 0x10000
    dd 0xbe9c0082    ; 004e0: s_mov_b32 s28, 2
    dd 0xbe9a00ff, 0x00020000    ; 004e4: s_mov_b32 s26, 0x20000
    dd 0xbe990484    ; 004ec: s_brev_b32 s25, 4
    dd 0xbe9800ff, 0x00200000    ; 004f0: s_mov_b32 s24, 0x200000
    dd 0x8b23ff37, 0x01ffffff    ; 004f8: s_and_b32 s35, s55, 0x1ffffff
    dd 0xbe9b0019    ; 00500: s_mov_b32 s27, s25
    dd 0x8c37ff23, 0x80000000    ; 00504: s_or_b32 s55, s35, 0x80000000
    dd 0xbfcb000a    ; 0050c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c1834    ; 00510: tensor_load_to_lds s[52:55], s[24:31] th:TH_LOAD_NT
    dd 0x7e000000    ; 0051c: v_nop
    dd 0xbfcb0001    ; 00520: s_wait_tensorcnt 0x1
    dd 0x36ac009f    ; 00524: v_and_b32_e32 v86, 31, v0
    dd 0x36aa008f    ; 00528: v_and_b32_e32 v85, 15, v0
    dd 0xcf212080, 0x00000090, 0x5440004a    ; 0052c: v_dual_mov_b32 v74, 0 :: v_dual_bitop2_b32 v84, 16, v0 bitop3:0x40
    dd 0xca100080, 0x4b4c0080    ; 00538: v_dual_mov_b32 v75, 0 :: v_dual_mov_b32 v76, 0
    dd 0xca100080, 0x4d4e0080    ; 00540: v_dual_mov_b32 v77, 0 :: v_dual_mov_b32 v78, 0
    dd 0xca100080, 0x4f500080    ; 00548: v_dual_mov_b32 v79, 0 :: v_dual_mov_b32 v80, 0
    dd 0xca100080, 0x51420080    ; 00550: v_dual_mov_b32 v81, 0 :: v_dual_mov_b32 v66, 0
    dd 0x85248930    ; 00558: s_lshr_b32 s36, s48, 9
    dd 0x7e860280    ; 0055c: v_mov_b32_e32 v67, 0
    dd 0x8523864d    ; 00560: s_lshr_b32 s35, s77, 6
    dd 0x7e880280    ; 00564: v_mov_b32_e32 v68, 0
    dd 0xb01b00a0    ; 00568: s_movk_i32 s27, 0xa0
    dd 0x7e8a0280    ; 0056c: v_mov_b32_e32 v69, 0
    dd 0xbe9c0082    ; 00570: s_mov_b32 s28, 2
    dd 0x7e8c0280    ; 00574: v_mov_b32_e32 v70, 0
    dd 0xbea70080    ; 00578: s_mov_b32 s39, 0
    dd 0x7e8e0280    ; 0057c: v_mov_b32_e32 v71, 0
    dd 0xbeb40081    ; 00580: s_mov_b32 s52, 1
    dd 0x7e900280    ; 00584: v_mov_b32_e32 v72, 0
    dd 0xbe9e00ff, 0x00010000    ; 00588: s_mov_b32 s30, 0x10000
    dd 0x7e920280    ; 00590: v_mov_b32_e32 v73, 0
    dd 0xbe9a00ff, 0x00020000    ; 00594: s_mov_b32 s26, 0x20000
    dd 0x38a6aa41    ; 0059c: v_or_b32_e32 v83, s65, v85
    dd 0xbe990484    ; 005a0: s_brev_b32 s25, 4
    dd 0xbe804ec1    ; 005a4: s_barrier_signal -1
    dd 0x3002ac84    ; 005a8: v_lshlrev_b32_e32 v1, 4, v86
    dd 0xbe9800ff, 0x00200000    ; 005ac: s_mov_b32 s24, 0x200000
    dd 0xd60b0002, 0x0551ff53, 0x00000210    ; 005b4: v_mad_u32_u24 v2, v83, 0x210, v84
    dd 0xbea80080    ; 005c0: s_mov_b32 s40, 0
    dd 0xd60b0057, 0x03fc3753, 0x00024600    ; 005c4: v_mad_u32_u24 v87, v83, s27, 0x24600
    dd 0xbecd0080    ; 005d0: s_mov_b32 s77, 0
    dd 0xd6560058, 0x04051c23    ; 005d4: v_lshl_or_b32 v88, s35, 14, v1
    dd 0x9630ff23, 0x000000a0    ; 005dc: s_mul_i32 s48, s35, 0xa0
    dd 0x38b204ff, 0x00018000    ; 005e4: v_or_b32_e32 v89, 0x18000, v2
    dd 0x8c30ff30, 0x00025a00    ; 005ec: s_or_b32 s48, s48, 0x25a00
    dd 0xbe9b001c    ; 005f4: s_mov_b32 s27, s28
    dd 0xbfa0000d    ; 005f8: s_branch 13
    dd 0xbfcb0000    ; 005fc: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 00600: s_barrier_signal -1
    dd 0xbfc60000    ; 00604: s_wait_dscnt 0x0
    dd 0xcc350000, 0x02020352, 0xcc330042, 0x050a0512    ; 00608: v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[18:33], v[2:17], v[66:73], v82, v1
    dd 0x811f814d    ; 00618: s_add_co_i32 s31, s77, 1
    dd 0xbe9b004d    ; 0061c: s_mov_b32 s27, s77
    dd 0xbf07831f    ; 00620: s_cmp_lg_u32 s31, 3
    dd 0x984d801f    ; 00624: s_cselect_b32 s77, s31, 0
    dd 0xbf062428    ; 00628: s_cmp_eq_u32 s40, s36
    dd 0xbfa200e7    ; 0062c: s_cbranch_scc1 231
    dd 0xbf94ffff    ; 00630: s_barrier_wait 0xffff
    dd 0x812a8228    ; 00634: s_add_co_i32 s42, s40, 2
    dd 0xbf870009    ; 00638: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf09242a    ; 0063c: s_cmp_ge_u32 s42, s36
    dd 0xbfa20026    ; 00640: s_cbranch_scc1 38
    dd 0x8b1f427e    ; 00644: s_and_b32 s31, exec_lo, s66
    dd 0xbfa10011    ; 00648: s_cbranch_scc0 17
    dd 0x8b1f7e4c    ; 0064c: s_and_b32 s31, s76, exec_lo
    dd 0xbfa10022    ; 00650: s_cbranch_scc0 34
    dd 0xb81b4200    ; 00654: s_mulk_i32 s27, 0x4200
    dd 0x8426892a    ; 00658: s_lshl_b32 s38, s42, 9
    dd 0x8135291b    ; 0065c: s_add_co_i32 s53, s27, s41
    dd 0xa9b62638    ; 00660: s_add_nc_u64 s[54:55], s[56:57], s[38:39]
    dd 0xbf870499    ; 00664: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b1bff37, 0x01ffffff    ; 00668: s_and_b32 s27, s55, 0x1ffffff
    dd 0x8c37ff1b, 0x80000000    ; 00670: s_or_b32 s55, s27, 0x80000000
    dd 0xbfcb000a    ; 00678: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0034    ; 0067c: tensor_load_to_lds s[52:55], s[0:7]
    dd 0x7e000000    ; 00688: v_nop
    dd 0xbfa00013    ; 0068c: s_branch 19
    dd 0x8b1f7e43    ; 00690: s_and_b32 s31, s67, exec_lo
    dd 0xbfa10011    ; 00694: s_cbranch_scc0 17
    dd 0x841b8f1b    ; 00698: s_lshl_b32 s27, s27, 15
    dd 0xbeab0027    ; 0069c: s_mov_b32 s43, s39
    dd 0x8c35251b    ; 006a0: s_or_b32 s53, s27, s37
    dd 0x84b68d2a    ; 006a4: s_lshl_b64 s[54:55], s[42:43], 13
    dd 0xbe9b0019    ; 006a8: s_mov_b32 s27, s25
    dd 0xa9b6363a    ; 006ac: s_add_nc_u64 s[54:55], s[58:59], s[54:55]
    dd 0xbe9f0027    ; 006b0: s_mov_b32 s31, s39
    dd 0x8b26ff37, 0x01ffffff    ; 006b4: s_and_b32 s38, s55, 0x1ffffff
    dd 0xbf870009    ; 006bc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c37ff26, 0x80000000    ; 006c0: s_or_b32 s55, s38, 0x80000000
    dd 0xbfcb000a    ; 006c8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c1834    ; 006cc: tensor_load_to_lds s[52:55], s[24:31] th:TH_LOAD_NT
    dd 0x7e000000    ; 006d8: v_nop
    dd 0xbf88ff9b    ; 006dc: s_wait_alu depctr_vm_vsrc(6)
    dd 0xd635005b, 0x0565fe4d, 0x00004200    ; 006e0: v_mad_u32 v91, s77, 0x4200, v89
    dd 0x841b8428    ; 006ec: s_lshl_b32 s27, s40, 4
    dd 0x81288128    ; 006f0: s_add_co_i32 s40, s40, 1
    dd 0xbf88ff83    ; 006f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd656005c, 0x05611e4d    ; 006f8: v_lshl_or_b32 v92, s77, 15, v88
    dd 0x811f1b30    ; 00700: s_add_co_i32 s31, s48, s27
    dd 0xbf870009    ; 00704: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xca20001f, 0x5e5cae1b    ; 00708: v_dual_mov_b32 v94, s31 :: v_dual_add_nc_u32 v93, s27, v87
    dd 0xbf092428    ; 00710: s_cmp_ge_u32 s40, s36
    dd 0xbf880f9f    ; 00714: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x0200005b    ; 00718: ds_load_b128 v[2:5], v91
    dd 0xdbfc0000, 0x1200005c    ; 00720: ds_load_b128 v[18:21], v92
    dd 0xd8d80000, 0x0100005d    ; 00728: ds_load_b32 v1, v93
    dd 0xd8d80000, 0x2200005e    ; 00730: ds_load_b32 v34, v94
    dd 0xdbfc0400, 0x1a00005c    ; 00738: ds_load_b128 v[26:29], v92 offset:1024
    dd 0xdbfc0600, 0x1e00005c    ; 00740: ds_load_b128 v[30:33], v92 offset:1536
    dd 0xdbfc0020, 0x0600005b    ; 00748: ds_load_b128 v[6:9], v91 offset:32
    dd 0xdbfc0040, 0x0a00005b    ; 00750: ds_load_b128 v[10:13], v91 offset:64
    dd 0xdbfc0060, 0x0e00005b    ; 00758: ds_load_b128 v[14:17], v91 offset:96
    dd 0xdbfc0200, 0x1600005c    ; 00760: ds_load_b128 v[22:25], v92 offset:512
    dd 0xbfc60006    ; 00768: s_wait_dscnt 0x6
    dd 0xd8d80000, 0x2300005e    ; 0076c: ds_load_b32 v35, v94
    dd 0xdbfc2000, 0x3200005c    ; 00774: ds_load_b128 v[50:53], v92 offset:8192
    dd 0xdbfc2600, 0x3e00005c    ; 0077c: ds_load_b128 v[62:65], v92 offset:9728
    dd 0xdbfc2400, 0x3a00005c    ; 00784: ds_load_b128 v[58:61], v92 offset:9216
    dd 0xdbfc2200, 0x3600005c    ; 0078c: ds_load_b128 v[54:57], v92 offset:8704
    dd 0xbfc60005    ; 00794: s_wait_dscnt 0x5
    dd 0xcc350000, 0x02020322, 0xcc33004a, 0x052a0512    ; 00798: v_wmma_scale_f32_16x16x128_f8f6f4 v[74:81], v[18:33], v[2:17], v[74:81], v34, v1
    dd 0xbfc60004    ; 007a8: s_wait_dscnt 0x4
    dd 0xd8d80004, 0x5200005e    ; 007ac: ds_load_b32 v82, v94 offset:4
    dd 0xdbfc0e00, 0x2e00005c    ; 007b4: ds_load_b128 v[46:49], v92 offset:3584
    dd 0xdbfc0c00, 0x2a00005c    ; 007bc: ds_load_b128 v[42:45], v92 offset:3072
    dd 0xbfc60003    ; 007c4: s_wait_dscnt 0x3
    dd 0xcc350000, 0x02020323, 0xcc330042, 0x050a0532    ; 007c8: v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[50:65], v[2:17], v[66:73], v35, v1
    dd 0xbf880f9f    ; 007d8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0800, 0x2200005c    ; 007dc: ds_load_b128 v[34:37], v92 offset:2048
    dd 0xdbfc00e0, 0x1e00005b    ; 007e4: ds_load_b128 v[30:33], v91 offset:224
    dd 0xdbfc00c0, 0x1a00005b    ; 007ec: ds_load_b128 v[26:29], v91 offset:192
    dd 0xdbfc0080, 0x1200005b    ; 007f4: ds_load_b128 v[18:21], v91 offset:128
    dd 0xdbfc00a0, 0x1600005b    ; 007fc: ds_load_b128 v[22:25], v91 offset:160
    dd 0xd8d80004, 0x0100005d    ; 00804: ds_load_b32 v1, v93 offset:4
    dd 0xdbfc0a00, 0x2600005c    ; 0080c: ds_load_b128 v[38:41], v92 offset:2560
    dd 0xbfc60009    ; 00814: s_wait_dscnt 0x9
    dd 0xd8d80004, 0x5a00005e    ; 00818: ds_load_b32 v90, v94 offset:4
    dd 0xdbfc2800, 0x3200005c    ; 00820: ds_load_b128 v[50:53], v92 offset:10240
    dd 0xdbfc2e00, 0x3e00005c    ; 00828: ds_load_b128 v[62:65], v92 offset:11776
    dd 0xdbfc2c00, 0x3a00005c    ; 00830: ds_load_b128 v[58:61], v92 offset:11264
    dd 0xdbfc2a00, 0x3600005c    ; 00838: ds_load_b128 v[54:57], v92 offset:10752
    dd 0xbfc60005    ; 00840: s_wait_dscnt 0x5
    dd 0xcc350000, 0x02020352, 0xcc33004a, 0x052a2522    ; 00844: v_wmma_scale_f32_16x16x128_f8f6f4 v[74:81], v[34:49], v[18:33], v[74:81], v82, v1
    dd 0xbfc60004    ; 00854: s_wait_dscnt 0x4
    dd 0xbf880f9f    ; 00858: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80008, 0x5200005e    ; 0085c: ds_load_b32 v82, v94 offset:8
    dd 0xdbfc1600, 0x0e00005c    ; 00864: ds_load_b128 v[14:17], v92 offset:5632
    dd 0xdbfc1400, 0x0a00005c    ; 0086c: ds_load_b128 v[10:13], v92 offset:5120
    dd 0xbfc60003    ; 00874: s_wait_dscnt 0x3
    dd 0xcc350000, 0x0202035a, 0xcc330042, 0x050a2532    ; 00878: v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[50:65], v[18:33], v[66:73], v90, v1
    dd 0xdbfc1000, 0x0200005c    ; 00888: ds_load_b128 v[2:5], v92 offset:4096
    dd 0xdbfc0160, 0x2e00005b    ; 00890: ds_load_b128 v[46:49], v91 offset:352
    dd 0xdbfc0140, 0x2a00005b    ; 00898: ds_load_b128 v[42:45], v91 offset:320
    dd 0xdbfc0100, 0x2200005b    ; 008a0: ds_load_b128 v[34:37], v91 offset:256
    dd 0xdbfc0120, 0x2600005b    ; 008a8: ds_load_b128 v[38:41], v91 offset:288
    dd 0xbf880f9f    ; 008b0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80008, 0x0100005d    ; 008b4: ds_load_b32 v1, v93 offset:8
    dd 0xdbfc1200, 0x0600005c    ; 008bc: ds_load_b128 v[6:9], v92 offset:4608
    dd 0xbfc60009    ; 008c4: s_wait_dscnt 0x9
    dd 0xd8d80008, 0x3a00005e    ; 008c8: ds_load_b32 v58, v94 offset:8
    dd 0xdbfc3000, 0x1200005c    ; 008d0: ds_load_b128 v[18:21], v92 offset:12288
    dd 0xdbfc3600, 0x1e00005c    ; 008d8: ds_load_b128 v[30:33], v92 offset:13824
    dd 0xdbfc3400, 0x1a00005c    ; 008e0: ds_load_b128 v[26:29], v92 offset:13312
    dd 0xdbfc3200, 0x1600005c    ; 008e8: ds_load_b128 v[22:25], v92 offset:12800
    dd 0xbfc60005    ; 008f0: s_wait_dscnt 0x5
    dd 0xcc350000, 0x02020352, 0xcc33004a, 0x052a4502    ; 008f4: v_wmma_scale_f32_16x16x128_f8f6f4 v[74:81], v[2:17], v[34:49], v[74:81], v82, v1
    dd 0xbfc60004    ; 00904: s_wait_dscnt 0x4
    dd 0xd8d8000c, 0x3b00005e    ; 00908: ds_load_b32 v59, v94 offset:12
    dd 0xdbfc1e00, 0x3600005c    ; 00910: ds_load_b128 v[54:57], v92 offset:7680
    dd 0xdbfc1c00, 0x3200005c    ; 00918: ds_load_b128 v[50:53], v92 offset:7168
    dd 0xbfc60003    ; 00920: s_wait_dscnt 0x3
    dd 0xcc350000, 0x0202033a, 0xcc330042, 0x050a4512    ; 00924: v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[18:33], v[34:49], v[66:73], v58, v1
    dd 0xbf880f9f    ; 00934: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1800, 0x2a00005c    ; 00938: ds_load_b128 v[42:45], v92 offset:6144
    dd 0xdbfc01e0, 0x0e00005b    ; 00940: ds_load_b128 v[14:17], v91 offset:480
    dd 0xdbfc01c0, 0x0a00005b    ; 00948: ds_load_b128 v[10:13], v91 offset:448
    dd 0xdbfc0180, 0x0200005b    ; 00950: ds_load_b128 v[2:5], v91 offset:384
    dd 0xdbfc01a0, 0x0600005b    ; 00958: ds_load_b128 v[6:9], v91 offset:416
    dd 0xd8d8000c, 0x0100005d    ; 00960: ds_load_b32 v1, v93 offset:12
    dd 0xdbfc1a00, 0x2e00005c    ; 00968: ds_load_b128 v[46:49], v92 offset:6656
    dd 0xbfc60009    ; 00970: s_wait_dscnt 0x9
    dd 0xd8d8000c, 0x5200005e    ; 00974: ds_load_b32 v82, v94 offset:12
    dd 0xdbfc3800, 0x1200005c    ; 0097c: ds_load_b128 v[18:21], v92 offset:14336
    dd 0xdbfc3e00, 0x1e00005c    ; 00984: ds_load_b128 v[30:33], v92 offset:15872
    dd 0xdbfc3c00, 0x1a00005c    ; 0098c: ds_load_b128 v[26:29], v92 offset:15360
    dd 0xdbfc3a00, 0x1600005c    ; 00994: ds_load_b128 v[22:25], v92 offset:14848
    dd 0xbfc60005    ; 0099c: s_wait_dscnt 0x5
    dd 0xcc350000, 0x0202033b, 0xcc33004a, 0x052a052a    ; 009a0: v_wmma_scale_f32_16x16x128_f8f6f4 v[74:81], v[42:57], v[2:17], v[74:81], v59, v1
    dd 0xbfc60004    ; 009b0: s_wait_dscnt 0x4
    dd 0xbfc60000    ; 009b4: s_wait_dscnt 0x0
    dd 0xbfa2ff12    ; 009b8: s_cbranch_scc1 65298
    dd 0xbf06242a    ; 009bc: s_cmp_eq_u32 s42, s36
    dd 0xbfa2ff0e    ; 009c0: s_cbranch_scc1 65294
    dd 0xbfcb0001    ; 009c4: s_wait_tensorcnt 0x1
    dd 0xbfa0ff0d    ; 009c8: s_branch 65293
    dd 0xbfcb0000    ; 009cc: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 009d0: s_barrier_signal -1
    dd 0x8b6a3f7e    ; 009d4: s_and_b32 vcc_lo, exec_lo, s63
    dd 0xbf94ffff    ; 009d8: s_barrier_wait 0xffff
    dd 0xbfa305ab    ; 009dc: s_cbranch_vccz 1451
    dd 0xbf089f21    ; 009e0: s_cmp_gt_u32 s33, 31
    dd 0x3202ac84    ; 009e4: v_lshrrev_b32_e32 v1, 4, v86
    dd 0x980780c1    ; 009e8: s_cselect_b32 s7, -1, 0
    dd 0x84038523    ; 009ec: s_lshl_b32 s3, s35, 5
    dd 0xbf078040    ; 009f0: s_cmp_lg_u32 s64, 0
    dd 0xbfa1022b    ; 009f4: s_cbranch_scc0 555
    dd 0x8c000332    ; 009f8: s_or_b32 s0, s50, s3
    dd 0x8b01c240    ; 009fc: s_and_b32 s1, s64, -2
    dd 0xbf870009    ; 00a00: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf078201    ; 00a04: s_cmp_lg_u32 s1, 2
    dd 0xbfa20288    ; 00a08: s_cbranch_scc1 648
    dd 0x7e000000    ; 00a0c: v_nop
    dd 0x7e000000    ; 00a10: v_nop
    dd 0x7e000000    ; 00a14: v_nop
    dd 0x3804a622    ; 00a18: v_or_b32_e32 v2, s34, v83
    dd 0x9601482f    ; 00a1c: s_mul_i32 s1, s47, s72
    dd 0xbf8704a1    ; 00a20: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c98042e    ; 00a24: v_cmp_gt_u32_e32 vcc_lo, s46, v2
    dd 0x8c046a07    ; 00a28: s_or_b32 s4, s7, vcc_lo
    dd 0xbe822004    ; 00a2c: s_and_saveexec_b32 s2, s4
    dd 0xbfa501f8    ; 00a30: s_cbranch_execz 504
    dd 0xbf068340    ; 00a34: s_cmp_eq_u32 s64, 3
    dd 0x7e243a80    ; 00a38: v_mov_b64_e32 v[18:19], 0
    dd 0x980480c1    ; 00a3c: s_cselect_b32 s4, -1, 0
    dd 0xbf078340    ; 00a40: s_cmp_lg_u32 s64, 3
    dd 0xbfa2000b    ; 00a44: s_cbranch_scc1 11
    dd 0x7e060280    ; 00a48: v_mov_b32_e32 v3, 0
    dd 0xbf8700d1    ; 00a4c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0xd6520004, 0x01290502    ; 00a50: v_lshl_add_u64 v[4:5], v[2:3], 2, s[74:75]
    dd 0xbf880f9f    ; 00a58: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000002, 0x00000004    ; 00a5c: global_load_b32 v2, v[4:5], off
    dd 0xbfc00000    ; 00a68: s_wait_loadcnt 0x0
    dd 0x3e040488    ; 00a6c: v_lshlrev_b64_e32 v[2:3], 8, v[2:3]
    dd 0x50240446    ; 00a70: v_add_nc_u64_e32 v[18:19], s[70:71], v[2:3]
    dd 0xd6100002, 0x0205214a    ; 00a74: v_bfe_u32 v2, v74, 16, 1
    dd 0xd6100003, 0x02052142    ; 00a7c: v_bfe_u32 v3, v66, 16, 1
    dd 0xbf88ff83    ; 00a84: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6100004, 0x0205214b    ; 00a88: v_bfe_u32 v4, v75, 16, 1
    dd 0xd6100005, 0x02052143    ; 00a90: v_bfe_u32 v5, v67, 16, 1
    dd 0xd6100006, 0x0205214c    ; 00a98: v_bfe_u32 v6, v76, 16, 1
    dd 0xd6100007, 0x02052144    ; 00aa0: v_bfe_u32 v7, v68, 16, 1
    dd 0xd6100008, 0x0205214d    ; 00aa8: v_bfe_u32 v8, v77, 16, 1
    dd 0xd6100009, 0x02052145    ; 00ab0: v_bfe_u32 v9, v69, 16, 1
    dd 0xd610000a, 0x0205214e    ; 00ab8: v_bfe_u32 v10, v78, 16, 1
    dd 0xd610000b, 0x02052146    ; 00ac0: v_bfe_u32 v11, v70, 16, 1
    dd 0xd610000c, 0x0205214f    ; 00ac8: v_bfe_u32 v12, v79, 16, 1
    dd 0xd610000d, 0x02052147    ; 00ad0: v_bfe_u32 v13, v71, 16, 1
    dd 0xd610000e, 0x02052150    ; 00ad8: v_bfe_u32 v14, v80, 16, 1
    dd 0xd610000f, 0x02052148    ; 00ae0: v_bfe_u32 v15, v72, 16, 1
    dd 0xd6100010, 0x02052151    ; 00ae8: v_bfe_u32 v16, v81, 16, 1
    dd 0xd6100011, 0x02052149    ; 00af0: v_bfe_u32 v17, v73, 16, 1
    dd 0xd6550002, 0x03fe054a, 0x00007fff    ; 00af8: v_add3_u32 v2, v74, v2, 0x7fff
    dd 0xd6550003, 0x03fe0742, 0x00007fff    ; 00b04: v_add3_u32 v3, v66, v3, 0x7fff
    dd 0xd6550004, 0x03fe094b, 0x00007fff    ; 00b10: v_add3_u32 v4, v75, v4, 0x7fff
    dd 0xd6550005, 0x03fe0b43, 0x00007fff    ; 00b1c: v_add3_u32 v5, v67, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d4c, 0x00007fff    ; 00b28: v_add3_u32 v6, v76, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f44, 0x00007fff    ; 00b34: v_add3_u32 v7, v68, v7, 0x7fff
    dd 0xd6550008, 0x03fe114d, 0x00007fff    ; 00b40: v_add3_u32 v8, v77, v8, 0x7fff
    dd 0xd6550009, 0x03fe1345, 0x00007fff    ; 00b4c: v_add3_u32 v9, v69, v9, 0x7fff
    dd 0xd6550014, 0x03fe154e, 0x00007fff    ; 00b58: v_add3_u32 v20, v78, v10, 0x7fff
    dd 0xd6550015, 0x03fe1746, 0x00007fff    ; 00b64: v_add3_u32 v21, v70, v11, 0x7fff
    dd 0xd6550016, 0x03fe194f, 0x00007fff    ; 00b70: v_add3_u32 v22, v79, v12, 0x7fff
    dd 0xd6550017, 0x03fe1b47, 0x00007fff    ; 00b7c: v_add3_u32 v23, v71, v13, 0x7fff
    dd 0xd6550018, 0x03fe1d50, 0x00007fff    ; 00b88: v_add3_u32 v24, v80, v14, 0x7fff
    dd 0xd6550019, 0x03fe1f48, 0x00007fff    ; 00b94: v_add3_u32 v25, v72, v15, 0x7fff
    dd 0xd655001a, 0x03fe2151, 0x00007fff    ; 00ba0: v_add3_u32 v26, v81, v16, 0x7fff
    dd 0xd655001b, 0x03fe2349, 0x00007fff    ; 00bac: v_add3_u32 v27, v73, v17, 0x7fff
    dd 0x361404ff, 0xffff0000    ; 00bb8: v_and_b32_e32 v10, 0xffff0000, v2
    dd 0x360406ff, 0xffff0000    ; 00bc0: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x361608ff, 0xffff0000    ; 00bc8: v_and_b32_e32 v11, 0xffff0000, v4
    dd 0x36060aff, 0xffff0000    ; 00bd0: v_and_b32_e32 v3, 0xffff0000, v5
    dd 0x36180cff, 0xffff0000    ; 00bd8: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0x36080eff, 0xffff0000    ; 00be0: v_and_b32_e32 v4, 0xffff0000, v7
    dd 0x361a10ff, 0xffff0000    ; 00be8: v_and_b32_e32 v13, 0xffff0000, v8
    dd 0x360a12ff, 0xffff0000    ; 00bf0: v_and_b32_e32 v5, 0xffff0000, v9
    dd 0x361c28ff, 0xffff0000    ; 00bf8: v_and_b32_e32 v14, 0xffff0000, v20
    dd 0x360c2aff, 0xffff0000    ; 00c00: v_and_b32_e32 v6, 0xffff0000, v21
    dd 0x361e2cff, 0xffff0000    ; 00c08: v_and_b32_e32 v15, 0xffff0000, v22
    dd 0x360e2eff, 0xffff0000    ; 00c10: v_and_b32_e32 v7, 0xffff0000, v23
    dd 0x362030ff, 0xffff0000    ; 00c18: v_and_b32_e32 v16, 0xffff0000, v24
    dd 0x361032ff, 0xffff0000    ; 00c20: v_and_b32_e32 v8, 0xffff0000, v25
    dd 0x362234ff, 0xffff0000    ; 00c28: v_and_b32_e32 v17, 0xffff0000, v26
    dd 0x361236ff, 0xffff0000    ; 00c30: v_and_b32_e32 v9, 0xffff0000, v27
    dd 0x8b047e04    ; 00c38: s_and_b32 s4, s4, exec_lo
    dd 0xbfa100e4    ; 00c3c: s_cbranch_scc0 228
    dd 0x81000001    ; 00c40: s_add_co_i32 s0, s1, s0
    dd 0xbf870499    ; 00c44: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x9300ff00, 0x00040005    ; 00c48: s_bfe_u32 s0, s0, 0x40005
    dd 0xbf0a8e00    ; 00c50: s_cmp_lt_u32 s0, 14
    dd 0xbfa200de    ; 00c54: s_cbranch_scc1 222
    dd 0xca220080, 0x19140282    ; 00c58: v_dual_mov_b32 v25, 0 :: v_dual_lshlrev_b32 v20, 2, v1
    dd 0x84008400    ; 00c60: s_lshl_b32 s0, s0, 4
    dd 0xbf8700a9    ; 00c64: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x8104ff00, 0x7fffff20    ; 00c68: s_add_co_i32 s4, s0, 0x7fffff20
    dd 0x8100ff00, 0x7fffff28    ; 00c70: s_add_co_i32 s0, s0, 0x7fffff28
    dd 0x382a2804    ; 00c78: v_or_b32_e32 v21, s4, v20
    dd 0xbf870091    ; 00c7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452081, 0x00150000, 0x1a541418    ; 00c80: v_dual_lshlrev_b32 v24, 1, v21 :: v_dual_bitop2_b32 v26, s0, v20 bitop3:0x54
    dd 0xd6520014, 0x04490518    ; 00c8c: v_lshl_add_u64 v[20:21], v[24:25], 2, v[18:19]
    dd 0xca2c0118, 0x1616309f    ; 00c94: v_dual_mov_b32 v22, v24 :: v_dual_ashrrev_i32 v23, 31, v24
    dd 0xbf870003    ; 00c9c: s_delay_alu instid0(VALU_DEP_3)
    dd 0x30303481    ; 00ca0: v_lshlrev_b32_e32 v24, 1, v26
    dd 0xbf880f9f    ; 00ca4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x0000001f, 0x00000014    ; 00ca8: global_load_b32 v31, v[20:21], off
    dd 0xd652001a, 0x04490516    ; 00cb4: v_lshl_add_u64 v[26:27], v[22:23], 2, v[18:19]
    dd 0xd6520024, 0x04490518    ; 00cbc: v_lshl_add_u64 v[36:37], v[24:25], 2, v[18:19]
    dd 0x3432309f    ; 00cc4: v_ashrrev_i32_e32 v25, 31, v24
    dd 0xbf882f9f    ; 00cc8: s_wait_alu depctr_va_vdst(2)
    dd 0xee05807c, 0x0000001c, 0x0000141a    ; 00ccc: global_load_b96 v[28:30], v[26:27], off offset:20
    dd 0xbf88ff87    ; 00cd8: s_wait_alu depctr_vm_vsrc(1)
    dd 0xee05c07c, 0x00000014, 0x0000041a    ; 00cdc: global_load_b128 v[20:23], v[26:27], off offset:4
    dd 0xd6520012, 0x04490518    ; 00ce8: v_lshl_add_u64 v[18:19], v[24:25], 2, v[18:19]
    dd 0xbf882f9f    ; 00cf0: s_wait_alu depctr_va_vdst(2)
    dd 0xee05007c, 0x00000023, 0x00000024    ; 00cf4: global_load_b32 v35, v[36:37], off
    dd 0xbf880f9f    ; 00d00: s_wait_alu depctr_va_vdst(0)
    dd 0xee05807c, 0x00000020, 0x00001412    ; 00d04: global_load_b96 v[32:34], v[18:19], off offset:20
    dd 0xbf88ff8b    ; 00d10: s_wait_alu depctr_vm_vsrc(2)
    dd 0xee05c07c, 0x00000018, 0x00000412    ; 00d14: global_load_b128 v[24:27], v[18:19], off offset:4
    dd 0xbfc00005    ; 00d20: s_wait_loadcnt 0x5
    dd 0xbfc50000    ; 00d24: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 00d28: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc8c6151f, 0x1212171f    ; 00d2c: v_dual_mul_f32 v18, v31, v10 :: v_dual_mul_f32 v19, v31, v11
    dd 0xbfc00004    ; 00d34: s_wait_loadcnt 0x4
    dd 0x103e1f1c    ; 00d38: v_mul_f32_e32 v31, v28, v15
    dd 0xbfc00003    ; 00d3c: s_wait_loadcnt 0x3
    dd 0xc8c61714, 0x0b0a1514    ; 00d40: v_dual_mul_f32 v11, v20, v11 :: v_dual_mul_f32 v10, v20, v10
    dd 0xbfc00002    ; 00d48: s_wait_loadcnt 0x2
    dd 0xc8c60523, 0x14220723    ; 00d4c: v_dual_mul_f32 v20, v35, v2 :: v_dual_mul_f32 v35, v35, v3
    dd 0xc8c61915, 0x24241b16    ; 00d54: v_dual_mul_f32 v36, v21, v12 :: v_dual_mul_f32 v37, v22, v13
    dd 0xc8c61916, 0x0c0c1b15    ; 00d5c: v_dual_mul_f32 v12, v22, v12 :: v_dual_mul_f32 v13, v21, v13
    dd 0xc8c61d17, 0x150e1d1c    ; 00d64: v_dual_mul_f32 v21, v23, v14 :: v_dual_mul_f32 v14, v28, v14
    dd 0xc8c61f17, 0x0f16211d    ; 00d6c: v_dual_mul_f32 v15, v23, v15 :: v_dual_mul_f32 v22, v29, v16
    dd 0xc8c6231e, 0x1710211e    ; 00d74: v_dual_mul_f32 v23, v30, v17 :: v_dual_mul_f32 v16, v30, v16
    dd 0xcf0c511d, 0x00110112, 0x0b000b11    ; 00d7c: v_dual_mul_f32 v17, v29, v17 :: v_dual_sub_f32 v11, v18, v11
    dd 0xbfc00000    ; 00d88: s_wait_loadcnt 0x0
    dd 0xc9061513, 0x0a020718    ; 00d8c: v_dual_add_f32 v10, v19, v10 :: v_dual_mul_f32 v3, v24, v3
    dd 0x10040518    ; 00d94: v_mul_f32_e32 v2, v24, v2
    dd 0xcf144124, 0x0025010d, 0x0c000c12    ; 00d98: v_dual_sub_f32 v18, v36, v37 :: v_dual_add_f32 v12, v13, v12
    dd 0xcf0c3119, 0x0004011a, 0x1300050d    ; 00da4: v_dual_mul_f32 v13, v25, v4 :: v_dual_mul_f32 v19, v26, v5
    dd 0xc8c6091a, 0x04040b19    ; 00db0: v_dual_mul_f32 v4, v26, v4 :: v_dual_mul_f32 v5, v25, v5
    dd 0xc9483f15, 0x150e1d0f    ; 00db8: v_dual_sub_f32 v21, v21, v31 :: v_dual_add_f32 v14, v15, v14
    dd 0xc8c60d1b, 0x0f180f20    ; 00dc0: v_dual_mul_f32 v15, v27, v6 :: v_dual_mul_f32 v24, v32, v7
    dd 0xc8c60d20, 0x06060f1b    ; 00dc8: v_dual_mul_f32 v6, v32, v6 :: v_dual_mul_f32 v7, v27, v7
    dd 0xcf144116, 0x00170111, 0x10001016    ; 00dd0: v_dual_sub_f32 v22, v22, v23 :: v_dual_add_f32 v16, v17, v16
    dd 0xcf0c3121, 0x00080122, 0x17000911    ; 00ddc: v_dual_mul_f32 v17, v33, v8 :: v_dual_mul_f32 v23, v34, v9
    dd 0xc8c61122, 0x08081321    ; 00de8: v_dual_mul_f32 v8, v34, v8 :: v_dual_mul_f32 v9, v33, v9
    dd 0xd6100019, 0x0205210b    ; 00df0: v_bfe_u32 v25, v11, 16, 1
    dd 0xd610001a, 0x0205210a    ; 00df8: v_bfe_u32 v26, v10, 16, 1
    dd 0xc9480714, 0x03020523    ; 00e00: v_dual_sub_f32 v3, v20, v3 :: v_dual_add_f32 v2, v35, v2
    dd 0xd6100014, 0x02052112    ; 00e08: v_bfe_u32 v20, v18, 16, 1
    dd 0xd610001b, 0x0205210c    ; 00e10: v_bfe_u32 v27, v12, 16, 1
    dd 0x0826270d    ; 00e18: v_sub_f32_e32 v19, v13, v19
    dd 0x06080905    ; 00e1c: v_add_f32_e32 v4, v5, v4
    dd 0xd6100005, 0x02052115    ; 00e20: v_bfe_u32 v5, v21, 16, 1
    dd 0xd610000d, 0x0205210e    ; 00e28: v_bfe_u32 v13, v14, 16, 1
    dd 0x0830310f    ; 00e30: v_sub_f32_e32 v24, v15, v24
    dd 0x060c0d07    ; 00e34: v_add_f32_e32 v6, v7, v6
    dd 0xd6100007, 0x02052116    ; 00e38: v_bfe_u32 v7, v22, 16, 1
    dd 0xd610000f, 0x02052110    ; 00e40: v_bfe_u32 v15, v16, 16, 1
    dd 0x082e2f11    ; 00e48: v_sub_f32_e32 v23, v17, v23
    dd 0x06101109    ; 00e4c: v_add_f32_e32 v8, v9, v8
    dd 0xd6550009, 0x03fe330b, 0x00007fff    ; 00e50: v_add3_u32 v9, v11, v25, 0x7fff
    dd 0xd655000b, 0x03fe350a, 0x00007fff    ; 00e5c: v_add3_u32 v11, v10, v26, 0x7fff
    dd 0xd6100011, 0x02052103    ; 00e68: v_bfe_u32 v17, v3, 16, 1
    dd 0xd6100019, 0x02052102    ; 00e70: v_bfe_u32 v25, v2, 16, 1
    dd 0xd6550012, 0x03fe2912, 0x00007fff    ; 00e78: v_add3_u32 v18, v18, v20, 0x7fff
    dd 0xd6550014, 0x03fe370c, 0x00007fff    ; 00e84: v_add3_u32 v20, v12, v27, 0x7fff
    dd 0xd610001a, 0x02052113    ; 00e90: v_bfe_u32 v26, v19, 16, 1
    dd 0xd610001b, 0x02052104    ; 00e98: v_bfe_u32 v27, v4, 16, 1
    dd 0xd6550005, 0x03fe0b15, 0x00007fff    ; 00ea0: v_add3_u32 v5, v21, v5, 0x7fff
    dd 0xd6550015, 0x03fe1b0e, 0x00007fff    ; 00eac: v_add3_u32 v21, v14, v13, 0x7fff
    dd 0xd610001c, 0x02052118    ; 00eb8: v_bfe_u32 v28, v24, 16, 1
    dd 0xd610001d, 0x02052106    ; 00ec0: v_bfe_u32 v29, v6, 16, 1
    dd 0xd6550007, 0x03fe0f16, 0x00007fff    ; 00ec8: v_add3_u32 v7, v22, v7, 0x7fff
    dd 0xd6550016, 0x03fe1f10, 0x00007fff    ; 00ed4: v_add3_u32 v22, v16, v15, 0x7fff
    dd 0xd610001e, 0x02052117    ; 00ee0: v_bfe_u32 v30, v23, 16, 1
    dd 0xd610001f, 0x02052108    ; 00ee8: v_bfe_u32 v31, v8, 16, 1
    dd 0x361412ff, 0xffff0000    ; 00ef0: v_and_b32_e32 v10, 0xffff0000, v9
    dd 0x361616ff, 0xffff0000    ; 00ef8: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0xd6550003, 0x03fe2303, 0x00007fff    ; 00f00: v_add3_u32 v3, v3, v17, 0x7fff
    dd 0xd6550009, 0x03fe3302, 0x00007fff    ; 00f0c: v_add3_u32 v9, v2, v25, 0x7fff
    dd 0x361824ff, 0xffff0000    ; 00f18: v_and_b32_e32 v12, 0xffff0000, v18
    dd 0x361a28ff, 0xffff0000    ; 00f20: v_and_b32_e32 v13, 0xffff0000, v20
    dd 0xd6550012, 0x03fe3513, 0x00007fff    ; 00f28: v_add3_u32 v18, v19, v26, 0x7fff
    dd 0xd6550013, 0x03fe3704, 0x00007fff    ; 00f34: v_add3_u32 v19, v4, v27, 0x7fff
    dd 0x361c0aff, 0xffff0000    ; 00f40: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x361e2aff, 0xffff0000    ; 00f48: v_and_b32_e32 v15, 0xffff0000, v21
    dd 0xd6550014, 0x03fe3918, 0x00007fff    ; 00f50: v_add3_u32 v20, v24, v28, 0x7fff
    dd 0xd6550015, 0x03fe3b06, 0x00007fff    ; 00f5c: v_add3_u32 v21, v6, v29, 0x7fff
    dd 0x36200eff, 0xffff0000    ; 00f68: v_and_b32_e32 v16, 0xffff0000, v7
    dd 0x36222cff, 0xffff0000    ; 00f70: v_and_b32_e32 v17, 0xffff0000, v22
    dd 0xd6550016, 0x03fe3d17, 0x00007fff    ; 00f78: v_add3_u32 v22, v23, v30, 0x7fff
    dd 0xd6550017, 0x03fe3f08, 0x00007fff    ; 00f84: v_add3_u32 v23, v8, v31, 0x7fff
    dd 0x360406ff, 0xffff0000    ; 00f90: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x360612ff, 0xffff0000    ; 00f98: v_and_b32_e32 v3, 0xffff0000, v9
    dd 0x360824ff, 0xffff0000    ; 00fa0: v_and_b32_e32 v4, 0xffff0000, v18
    dd 0x360a26ff, 0xffff0000    ; 00fa8: v_and_b32_e32 v5, 0xffff0000, v19
    dd 0x360c28ff, 0xffff0000    ; 00fb0: v_and_b32_e32 v6, 0xffff0000, v20
    dd 0x360e2aff, 0xffff0000    ; 00fb8: v_and_b32_e32 v7, 0xffff0000, v21
    dd 0x36102cff, 0xffff0000    ; 00fc0: v_and_b32_e32 v8, 0xffff0000, v22
    dd 0x36122eff, 0xffff0000    ; 00fc8: v_and_b32_e32 v9, 0xffff0000, v23
    dd 0x1624a6ff, 0x00000050    ; 00fd0: v_mul_u32_u24_e32 v18, 0x50, v83
    dd 0xd62a0514, 0x0409010a    ; 00fd8: v_max3_num_f32 v20, |v10|, 0, |v2|
    dd 0x7f263880    ; 00fe0: v_mov_b16_e32 v19.h, 0
    dd 0x302a0283    ; 00fe4: v_lshlrev_b32_e32 v21, 3, v1
    dd 0x7c940280    ; 00fe8: v_cmp_eq_u32_e32 vcc_lo, 0, v1
    dd 0xbe8000ff, 0xc3e00000    ; 00fec: s_mov_b32 s0, 0xc3e00000
    dd 0xd62a0601, 0x040e1714    ; 00ff4: v_max3_num_f32 v1, v20, |v11|, |v3|
    dd 0xbf8701a3    ; 00ffc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6550016, 0x04562403    ; 01000: v_add3_u32 v22, s3, v18, v21
    dd 0xd6440014, 0x03fe2713, 0x07060302    ; 01008: v_perm_b32 v20, v19, v19, 0x7060302
    dd 0xd62a0601, 0x04121901    ; 01014: v_max3_num_f32 v1, v1, |v12|, |v4|
    dd 0xd6440015, 0x03fe2713, 0x07060302    ; 0101c: v_perm_b32 v21, v19, v19, 0x7060302
    dd 0xd6440012, 0x03fe2713, 0x07060302    ; 01028: v_perm_b32 v18, v19, v19, 0x7060302
    dd 0x7e263993    ; 01034: v_mov_b16_e32 v19.l, v19.h
    dd 0xbf870094    ; 01038: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0601, 0x04161b01    ; 0103c: v_max3_num_f32 v1, v1, |v13|, |v5|
    dd 0xd62a0601, 0x041a1d01    ; 01044: v_max3_num_f32 v1, v1, |v14|, |v6|
    dd 0xbf870091    ; 0104c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0601, 0x041e1f01    ; 01050: v_max3_num_f32 v1, v1, |v15|, |v7|
    dd 0xd62a0601, 0x04222101    ; 01058: v_max3_num_f32 v1, v1, |v16|, |v8|
    dd 0xbf870091    ; 01060: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0601, 0x04262301    ; 01064: v_max3_num_f32 v1, v1, |v17|, |v9|
    dd 0xd6730017, 0x02812101    ; 0106c: v_permlane_xor_b32 v23, v1, 16, 32
    dd 0xbf870091    ; 01074: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0001, 0x03fe2f01, 0x38d1b717    ; 01078: v_max3_num_f32 v1, v1, v23, 0x38d1b717
    dd 0x100202ff, 0x3b124925    ; 01084: v_mul_f32_e32 v1, 0x3b124925, v1
    dd 0xbf870091    ; 0108c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0202ff, 0x007fffff    ; 01090: v_add_nc_u32_e32 v1, 0x7fffff, v1
    dd 0x362e02ff, 0xff800000    ; 01098: v_and_b32_e32 v23, 0xff800000, v1
    dd 0xbf870091    ; 010a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c2e2eff, 0x7f000000    ; 010a4: v_sub_nc_u32_e32 v23, 0x7f000000, v23
    dd 0xc8c62f0a, 0x0a0a2f0b    ; 010ac: v_dual_mul_f32 v10, v10, v23 :: v_dual_mul_f32 v11, v11, v23
    dd 0xc8c62f0c, 0x0c0c2f0d    ; 010b4: v_dual_mul_f32 v12, v12, v23 :: v_dual_mul_f32 v13, v13, v23
    dd 0xc8c62f0e, 0x0e0e2f0f    ; 010bc: v_dual_mul_f32 v14, v14, v23 :: v_dual_mul_f32 v15, v15, v23
    dd 0xc8c62f10, 0x10102f11    ; 010c4: v_dual_mul_f32 v16, v16, v23 :: v_dual_mul_f32 v17, v17, v23
    dd 0xc8c62f02, 0x02022f03    ; 010cc: v_dual_mul_f32 v2, v2, v23 :: v_dual_mul_f32 v3, v3, v23
    dd 0xc8c62f04, 0x04042f05    ; 010d4: v_dual_mul_f32 v4, v4, v23 :: v_dual_mul_f32 v5, v5, v23
    dd 0xc8c62f06, 0x06062f07    ; 010dc: v_dual_mul_f32 v6, v6, v23 :: v_dual_mul_f32 v7, v7, v23
    dd 0xc8c62f08, 0x08082f09    ; 010e4: v_dual_mul_f32 v8, v8, v23 :: v_dual_mul_f32 v9, v9, v23
    dd 0xd631000a, 0x03fc010a, 0x43e00000    ; 010ec: v_med3_num_f32 v10, v10, s0, 0x43e00000
    dd 0xd631000b, 0x03fc010b, 0x43e00000    ; 010f8: v_med3_num_f32 v11, v11, s0, 0x43e00000
    dd 0xd631000c, 0x03fc010c, 0x43e00000    ; 01104: v_med3_num_f32 v12, v12, s0, 0x43e00000
    dd 0xd631000d, 0x03fc010d, 0x43e00000    ; 01110: v_med3_num_f32 v13, v13, s0, 0x43e00000
    dd 0xd631000e, 0x03fc010e, 0x43e00000    ; 0111c: v_med3_num_f32 v14, v14, s0, 0x43e00000
    dd 0xd631000f, 0x03fc010f, 0x43e00000    ; 01128: v_med3_num_f32 v15, v15, s0, 0x43e00000
    dd 0xd6310010, 0x03fc0110, 0x43e00000    ; 01134: v_med3_num_f32 v16, v16, s0, 0x43e00000
    dd 0xd6310011, 0x03fc0111, 0x43e00000    ; 01140: v_med3_num_f32 v17, v17, s0, 0x43e00000
    dd 0xd6310002, 0x03fc0102, 0x43e00000    ; 0114c: v_med3_num_f32 v2, v2, s0, 0x43e00000
    dd 0xd6310003, 0x03fc0103, 0x43e00000    ; 01158: v_med3_num_f32 v3, v3, s0, 0x43e00000
    dd 0xd6310004, 0x03fc0104, 0x43e00000    ; 01164: v_med3_num_f32 v4, v4, s0, 0x43e00000
    dd 0xd6310005, 0x03fc0105, 0x43e00000    ; 01170: v_med3_num_f32 v5, v5, s0, 0x43e00000
    dd 0xd6310006, 0x03fc0106, 0x43e00000    ; 0117c: v_med3_num_f32 v6, v6, s0, 0x43e00000
    dd 0xd6310007, 0x03fc0107, 0x43e00000    ; 01188: v_med3_num_f32 v7, v7, s0, 0x43e00000
    dd 0xd6310008, 0x03fc0108, 0x43e00000    ; 01194: v_med3_num_f32 v8, v8, s0, 0x43e00000
    dd 0xd6310009, 0x03fc0109, 0x43e00000    ; 011a0: v_med3_num_f32 v9, v9, s0, 0x43e00000
    dd 0xd7690014, 0x0202170a    ; 011ac: v_cvt_pk_fp8_f32 v20.l, v10, v11
    dd 0xd7694014, 0x02021b0c    ; 011b4: v_cvt_pk_fp8_f32 v20.h, v12, v13 op_sel:[0,0,1]
    dd 0xd7690015, 0x02021f0e    ; 011bc: v_cvt_pk_fp8_f32 v21.l, v14, v15
    dd 0xd7694015, 0x02022310    ; 011c4: v_cvt_pk_fp8_f32 v21.h, v16, v17 op_sel:[0,0,1]
    dd 0xd7690012, 0x02020702    ; 011cc: v_cvt_pk_fp8_f32 v18.l, v2, v3
    dd 0xd7694012, 0x02020b04    ; 011d4: v_cvt_pk_fp8_f32 v18.h, v4, v5 op_sel:[0,0,1]
    dd 0xd7690013, 0x02020f06    ; 011dc: v_cvt_pk_fp8_f32 v19.l, v6, v7
    dd 0xd7694013, 0x02021308    ; 011e4: v_cvt_pk_fp8_f32 v19.h, v8, v9 op_sel:[0,0,1]
    dd 0xbf880f9f    ; 011ec: s_wait_alu depctr_va_vdst(0)
    dd 0xd9380200, 0x00121416    ; 011f0: ds_store_2addr_b64 v22, v[20:21], v[18:19] offset1:2
    dd 0x8b7e6a7e    ; 011f8: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0x32020297    ; 011fc: v_lshrrev_b32_e32 v1, 23, v1
    dd 0xd6560002, 0x008d0353    ; 01200: v_lshl_or_b32 v2, v83, 1, s35
    dd 0xbf880f9f    ; 01208: s_wait_alu depctr_va_vdst(0)
    dd 0xd8780a00, 0x00000102    ; 0120c: ds_store_b8 v2, v1 offset:2560
    dd 0x8c7e027e    ; 01214: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 01218: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0121c: s_barrier_signal -1
    dd 0x81003201    ; 01220: s_add_co_i32 s0, s1, s50
    dd 0xbe810080    ; 01224: s_mov_b32 s1, 0
    dd 0xbf88ff83    ; 01228: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32020082    ; 0122c: v_lshrrev_b32_e32 v1, 2, v0
    dd 0xa9820014    ; 01230: s_add_nc_u64 s[2:3], s[20:21], s[0:1]
    dd 0x30040084    ; 01234: v_lshlrev_b32_e32 v2, 4, v0
    dd 0x85008500    ; 01238: s_lshr_b32 s0, s0, 5
    dd 0x7e0a0280    ; 0123c: v_mov_b32_e32 v5, 0
    dd 0x8b047e07    ; 01240: s_and_b32 s4, s7, exec_lo
    dd 0xa9800016    ; 01244: s_add_nc_u64 s[0:1], s[22:23], s[0:1]
    dd 0x360804b0    ; 01248: v_and_b32_e32 v4, 48, v2
    dd 0xbf870001    ; 0124c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040802    ; 01250: v_add_nc_u64_e32 v[2:3], s[2:3], v[4:5]
    dd 0xbf94ffff    ; 01254: s_barrier_wait 0xffff
    dd 0xbfa101fd    ; 01258: s_cbranch_scc0 509
    dd 0xd60b0004, 0x0411ff01, 0x00000050    ; 0125c: v_mad_u32_u24 v4, v1, 0x50, v4
    dd 0x4a020222    ; 01268: v_add_nc_u32_e32 v1, s34, v1
    dd 0x8b027e3e    ; 0126c: s_and_b32 s2, s62, exec_lo
    dd 0xbf880f9f    ; 01270: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x04000004    ; 01274: ds_load_b128 v[4:7], v4
    dd 0xd6fa0002, 0x040a0244    ; 0127c: v_mad_nc_u64_u32 v[2:3], s68, v1, v[2:3]
    dd 0xbfc60000    ; 01284: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01288: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x02000000, 0x00000002    ; 0128c: global_store_b128 v[2:3], v[4:7], off
    dd 0xbfa1037c    ; 01298: s_cbranch_scc0 892
    dd 0x4a020022    ; 0129c: v_add_nc_u32_e32 v1, s34, v0
    dd 0xbfa00204    ; 012a0: s_branch 516
    dd 0xbf068033    ; 012a4: s_cmp_eq_u32 s51, 0
    dd 0xbfa20210    ; 012a8: s_cbranch_scc1 528
    dd 0xb8410090    ; 012ac: s_mulk_i32 s65, 0x90
    dd 0x84028623    ; 012b0: s_lshl_b32 s2, s35, 6
    dd 0xaa80483c    ; 012b4: s_mul_u64 s[0:1], s[60:61], s[72:73]
    dd 0xbeb30080    ; 012b8: s_mov_b32 s51, 0
    dd 0x1602aaff, 0x00000090    ; 012bc: v_mul_u32_u24_e32 v1, 0x90, v85
    dd 0x8b6a077e    ; 012c4: s_and_b32 vcc_lo, exec_lo, s7
    dd 0x7e000000    ; 012c8: v_nop
    dd 0x7e000000    ; 012cc: v_nop
    dd 0x32080083    ; 012d0: v_lshrrev_b32_e32 v4, 3, v0
    dd 0x81044102    ; 012d4: s_add_co_i32 s4, s2, s65
    dd 0x36000087    ; 012d8: v_and_b32_e32 v0, 7, v0
    dd 0x84808100    ; 012dc: s_lshl_b64 s[0:1], s[0:1], 1
    dd 0x7e060280    ; 012e0: v_mov_b32_e32 v3, 0
    dd 0x84828132    ; 012e4: s_lshl_b64 s[2:3], s[50:51], 1
    dd 0xd6550005, 0x05520204    ; 012e8: v_add3_u32 v5, s4, v1, v84
    dd 0xa980002c    ; 012f0: s_add_nc_u64 s[0:1], s[44:45], s[0:1]
    dd 0x30040084    ; 012f4: v_lshlrev_b32_e32 v2, 4, v0
    dd 0xa9800200    ; 012f8: s_add_nc_u64 s[0:1], s[0:1], s[2:3]
    dd 0xbf880f9f    ; 012fc: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 01300: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0006, 0x0202974a    ; 01304: v_cvt_pk_bf16_f32 v6, v74, v75
    dd 0xbf880f9f    ; 0130c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 01310: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0007, 0x02029b4c    ; 01314: v_cvt_pk_bf16_f32 v7, v76, v77
    dd 0xbf880f9f    ; 0131c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 01320: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0008, 0x02029f4e    ; 01324: v_cvt_pk_bf16_f32 v8, v78, v79
    dd 0xbf880f9f    ; 0132c: s_wait_alu depctr_va_vdst(0)
    dd 0x50000400    ; 01330: v_add_nc_u64_e32 v[0:1], s[0:1], v[2:3]
    dd 0xbf88ff83    ; 01334: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0009, 0x0202a350    ; 01338: v_cvt_pk_bf16_f32 v9, v80, v81
    dd 0xbf880f9f    ; 01340: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00000605    ; 01344: ds_store_b128 v5, v[6:9]
    dd 0xbf88ff83    ; 0134c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf88ff83    ; 01350: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0006, 0x02028742    ; 01354: v_cvt_pk_bf16_f32 v6, v66, v67
    dd 0xbf880f9f    ; 0135c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 01360: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0007, 0x02028b44    ; 01364: v_cvt_pk_bf16_f32 v7, v68, v69
    dd 0xbf880f9f    ; 0136c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 01370: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0008, 0x02028f46    ; 01374: v_cvt_pk_bf16_f32 v8, v70, v71
    dd 0xbf880f9f    ; 0137c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf88ff83    ; 01380: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0009, 0x02029348    ; 01384: v_cvt_pk_bf16_f32 v9, v72, v73
    dd 0xbf880f9f    ; 0138c: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0020, 0x00000605    ; 01390: ds_store_b128 v5, v[6:9] offset:32
    dd 0xbfc60000    ; 01398: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0139c: s_barrier_signal -1
    dd 0xbf94ffff    ; 013a0: s_barrier_wait 0xffff
    dd 0xbfa30231    ; 013a4: s_cbranch_vccz 561
    dd 0xbf88ff83    ; 013a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b0006, 0x0409ff04, 0x00000090    ; 013ac: v_mad_u32_u24 v6, v4, 0x90, v2
    dd 0x4a180822    ; 013b8: v_add_nc_u32_e32 v12, s34, v4
    dd 0xbf880f9f    ; 013bc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x02000006    ; 013c0: ds_load_b128 v[2:5], v6
    dd 0xd6fa000a, 0x02021831    ; 013c8: v_mad_nc_u64_u32 v[10:11], s49, v12, 0
    dd 0xbf88ff83    ; 013d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc0900, 0x06000006    ; 013d4: ds_load_b128 v[6:9], v6 offset:2304
    dd 0x4a181890    ; 013dc: v_add_nc_u32_e32 v12, 16, v12
    dd 0xbf870121    ; 013e0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fa000c, 0x02021831    ; 013e4: v_mad_nc_u64_u32 v[12:13], s49, v12, 0
    dd 0xd652000a, 0x0401030a    ; 013ec: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xd6520000, 0x0401030c    ; 013f4: v_lshl_add_u64 v[0:1], v[12:13], 1, v[0:1]
    dd 0xbfc60001    ; 013fc: s_wait_dscnt 0x1
    dd 0xbf881f9f    ; 01400: s_wait_alu depctr_va_vdst(1)
    dd 0xee07407c, 0x01000000, 0x0000000a    ; 01404: global_store_b128 v[10:11], v[2:5], off
    dd 0xbfc60000    ; 01410: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01414: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x00000000    ; 01418: global_store_b128 v[0:1], v[6:9], off
    dd 0xbfb60003    ; 01424: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01428: s_endpgm
    dd 0xbf078140    ; 0142c: s_cmp_lg_u32 s64, 1
    dd 0xbfa20316    ; 01430: s_cbranch_scc1 790
    dd 0xbe820180    ; 01434: s_mov_b64 s[2:3], 0
    dd 0xbf108010    ; 01438: s_cmp_eq_u64 s[16:17], 0
    dd 0xbfa20004    ; 0143c: s_cbranch_scc1 4
    dd 0xaa82483c    ; 01440: s_mul_u64 s[2:3], s[60:61], s[72:73]
    dd 0xbf870499    ; 01444: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x84828202    ; 01448: s_lshl_b64 s[2:3], s[2:3], 2
    dd 0xa9820210    ; 0144c: s_add_nc_u64 s[2:3], s[16:17], s[2:3]
    dd 0x7e000000    ; 01450: v_nop
    dd 0x7e000000    ; 01454: v_nop
    dd 0x7e000000    ; 01458: v_nop
    dd 0x3804a622    ; 0145c: v_or_b32_e32 v2, s34, v83
    dd 0xbf8704a1    ; 01460: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c98042e    ; 01464: v_cmp_gt_u32_e32 vcc_lo, s46, v2
    dd 0x8c016a07    ; 01468: s_or_b32 s1, s7, vcc_lo
    dd 0xbe902001    ; 0146c: s_and_saveexec_b32 s16, s1
    dd 0xbfa50115    ; 01470: s_cbranch_execz 277
    dd 0xd6fa0002, 0x02020431    ; 01474: v_mad_nc_u64_u32 v[2:3], s49, v2, 0
    dd 0xbf108002    ; 0147c: s_cmp_eq_u64 s[2:3], 0
    dd 0xbe810080    ; 01480: s_mov_b32 s1, 0
    dd 0x981180c1    ; 01484: s_cselect_b32 s17, -1, 0
    dd 0x30020283    ; 01488: v_lshlrev_b32_e32 v1, 3, v1
    dd 0x8b6a117e    ; 0148c: s_and_b32 vcc_lo, exec_lo, s17
    dd 0xbf870092    ; 01490: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520002, 0x00090502    ; 01494: v_lshl_add_u64 v[2:3], v[2:3], 2, s[2:3]
    dd 0xd6520002, 0x04090400    ; 0149c: v_lshl_add_u64 v[2:3], s[0:1], 2, v[2:3]
    dd 0xbfa40016    ; 014a4: s_cbranch_vccnz 22
    dd 0xca220080, 0x05040282    ; 014a8: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v4, 2, v1
    dd 0xbf870001    ; 014b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50180902    ; 014b4: v_add_nc_u64_e32 v[12:13], v[2:3], v[4:5]
    dd 0xbf880f9f    ; 014b8: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 014bc: s_clause 0x1
    dd 0xee05c07c, 0x00000004, 0x0000000c    ; 014c0: global_load_b128 v[4:7], v[12:13], off
    dd 0xee05c07c, 0x00000008, 0x0000100c    ; 014cc: global_load_b128 v[8:11], v[12:13], off offset:16
    dd 0xbfc00001    ; 014d8: s_wait_loadcnt 0x1
    dd 0xcc29404c, 0x1a029906    ; 014dc: v_pk_add_f32 v[76:77], v[6:7], v[76:77]
    dd 0xbfc00000    ; 014e4: s_wait_loadcnt 0x0
    dd 0xcc29404e, 0x1a029d08    ; 014e8: v_pk_add_f32 v[78:79], v[8:9], v[78:79]
    dd 0xcc294050, 0x1a02a10a    ; 014f0: v_pk_add_f32 v[80:81], v[10:11], v[80:81]
    dd 0xcc29404a, 0x1a029504    ; 014f8: v_pk_add_f32 v[74:75], v[4:5], v[74:75]
    dd 0xbf870111    ; 01500: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6100004, 0x0205214a    ; 01504: v_bfe_u32 v4, v74, 16, 1
    dd 0xd6100005, 0x0205214b    ; 0150c: v_bfe_u32 v5, v75, 16, 1
    dd 0xd6100006, 0x0205214c    ; 01514: v_bfe_u32 v6, v76, 16, 1
    dd 0xd6100007, 0x0205214d    ; 0151c: v_bfe_u32 v7, v77, 16, 1
    dd 0xd6100008, 0x0205214e    ; 01524: v_bfe_u32 v8, v78, 16, 1
    dd 0xd6100009, 0x0205214f    ; 0152c: v_bfe_u32 v9, v79, 16, 1
    dd 0xd610000a, 0x02052150    ; 01534: v_bfe_u32 v10, v80, 16, 1
    dd 0xd610000b, 0x02052151    ; 0153c: v_bfe_u32 v11, v81, 16, 1
    dd 0xd6550004, 0x03fe094a, 0x00007fff    ; 01544: v_add3_u32 v4, v74, v4, 0x7fff
    dd 0xd6550006, 0x03fe0d4c, 0x00007fff    ; 01550: v_add3_u32 v6, v76, v6, 0x7fff
    dd 0xd6550008, 0x03fe114e, 0x00007fff    ; 0155c: v_add3_u32 v8, v78, v8, 0x7fff
    dd 0xd655000a, 0x03fe1550, 0x00007fff    ; 01568: v_add3_u32 v10, v80, v10, 0x7fff
    dd 0xd655000b, 0x03fe1751, 0x00007fff    ; 01574: v_add3_u32 v11, v81, v11, 0x7fff
    dd 0xd6550005, 0x03fe0b4b, 0x00007fff    ; 01580: v_add3_u32 v5, v75, v5, 0x7fff
    dd 0x32080890    ; 0158c: v_lshrrev_b32_e32 v4, 16, v4
    dd 0xd6550007, 0x03fe0f4d, 0x00007fff    ; 01590: v_add3_u32 v7, v77, v7, 0x7fff
    dd 0x32141490    ; 0159c: v_lshrrev_b32_e32 v10, 16, v10
    dd 0x320c0c90    ; 015a0: v_lshrrev_b32_e32 v6, 16, v6
    dd 0xd6550009, 0x03fe134f, 0x00007fff    ; 015a4: v_add3_u32 v9, v79, v9, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 015b0: s_mov_b32 s0, 0xffff0000
    dd 0xbf88ff83    ; 015b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf552090, 0x00080000, 0x0c400708    ; 015bc: v_dual_lshrrev_b32 v8, 16, v8 :: v_dual_bitop2_b32 v12, s0, v7 bitop3:0x40
    dd 0x361a16ff, 0xffff0000    ; 015c8: v_and_b32_e32 v13, 0xffff0000, v11
    dd 0x361c0aff, 0xffff0000    ; 015d0: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x7c8212ff, 0x8000ffff    ; 015d8: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0xbf870004    ; 015e0: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd44d0000, 0x020210ff, 0x00008000    ; 015e4: v_cmp_ne_u32_e64 s0, 0x8000, v8
    dd 0xd4410001, 0x020216ff, 0x8000ffff    ; 015f0: v_cmp_lt_i32_e64 s1, 0x8000ffff, v11
    dd 0xd4410002, 0x02020aff, 0x8000ffff    ; 015fc: v_cmp_lt_i32_e64 s2, 0x8000ffff, v5
    dd 0xd4410003, 0x02020eff, 0x8000ffff    ; 01608: v_cmp_lt_i32_e64 s3, 0x8000ffff, v7
    dd 0xd44d0004, 0x020208ff, 0x00008000    ; 01614: v_cmp_ne_u32_e64 s4, 0x8000, v4
    dd 0xd44d0005, 0x020214ff, 0x00008000    ; 01620: v_cmp_ne_u32_e64 s5, 0x8000, v10
    dd 0xd44d0006, 0x02020cff, 0x00008000    ; 0162c: v_cmp_ne_u32_e64 s6, 0x8000, v6
    dd 0xbe9400ff, 0xffff0000    ; 01638: s_mov_b32 s20, 0xffff0000
    dd 0xbf870129    ; 01640: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x00080014, 0x05400907    ; 01644: v_dual_cndmask_b32 v7, 0, v8, s0 :: v_dual_bitop2_b32 v5, s20, v9 bitop3:0x40
    dd 0xcf249080, 0x010d0080, 0x0b020e09    ; 01650: v_dual_cndmask_b32 v9, 0, v13, s1 :: v_dual_cndmask_b32 v11, 0, v14, s2
    dd 0xcf249080, 0x06060080, 0x056a050d    ; 0165c: v_dual_cndmask_b32 v13, 0, v6, s6 :: v_dual_cndmask_b32 v5, 0, v5, vcc_lo
    dd 0xd501000c, 0x000e1880    ; 01668: v_cndmask_b32_e64 v12, 0, v12, s3
    dd 0xcf249080, 0x04040080, 0x0a050a04    ; 01670: v_dual_cndmask_b32 v4, 0, v4, s4 :: v_dual_cndmask_b32 v10, 0, v10, s5
    dd 0x84008623    ; 0167c: s_lshl_b32 s0, s35, 6
    dd 0xbf8701a3    ; 01680: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x38100b07    ; 01684: v_or_b32_e32 v8, v7, v5
    dd 0xd60b0005, 0x0001ff53, 0x00000090    ; 01688: v_mad_u32_u24 v5, v83, 0x90, s0
    dd 0x380c1704    ; 01694: v_or_b32_e32 v6, v4, v11
    dd 0x3812130a    ; 01698: v_or_b32_e32 v9, v10, v9
    dd 0x380e190d    ; 0169c: v_or_b32_e32 v7, v13, v12
    dd 0x8b6a117e    ; 016a0: s_and_b32 vcc_lo, exec_lo, s17
    dd 0x4a08a905    ; 016a4: v_add_nc_u32_e32 v4, v5, v84
    dd 0xbf880f9f    ; 016a8: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00000604    ; 016ac: ds_store_b128 v4, v[6:9]
    dd 0xbfa40017    ; 016b4: s_cbranch_vccnz 23
    dd 0xbf88ff83    ; 016b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x07060282    ; 016bc: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0xbf870001    ; 016c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040d02    ; 016c8: v_add_nc_u64_e32 v[2:3], v[2:3], v[6:7]
    dd 0xbf880f9f    ; 016cc: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 016d0: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x00004002    ; 016d4: global_load_b128 v[6:9], v[2:3], off offset:64
    dd 0xee05c07c, 0x0000000a, 0x00005002    ; 016e0: global_load_b128 v[10:13], v[2:3], off offset:80
    dd 0xbfc00001    ; 016ec: s_wait_loadcnt 0x1
    dd 0xcc294044, 0x1a028908    ; 016f0: v_pk_add_f32 v[68:69], v[8:9], v[68:69]
    dd 0xbfc00000    ; 016f8: s_wait_loadcnt 0x0
    dd 0xcc294046, 0x1a028d0a    ; 016fc: v_pk_add_f32 v[70:71], v[10:11], v[70:71]
    dd 0xcc294048, 0x1a02910c    ; 01704: v_pk_add_f32 v[72:73], v[12:13], v[72:73]
    dd 0xcc294042, 0x1a028506    ; 0170c: v_pk_add_f32 v[66:67], v[6:7], v[66:67]
    dd 0xbf870121    ; 01714: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6100001, 0x02052142    ; 01718: v_bfe_u32 v1, v66, 16, 1
    dd 0xbf88ff83    ; 01720: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6100002, 0x02052143    ; 01724: v_bfe_u32 v2, v67, 16, 1
    dd 0xd6100003, 0x02052144    ; 0172c: v_bfe_u32 v3, v68, 16, 1
    dd 0xd6100005, 0x02052145    ; 01734: v_bfe_u32 v5, v69, 16, 1
    dd 0xd6100006, 0x02052146    ; 0173c: v_bfe_u32 v6, v70, 16, 1
    dd 0xd6100007, 0x02052147    ; 01744: v_bfe_u32 v7, v71, 16, 1
    dd 0xd6100008, 0x02052148    ; 0174c: v_bfe_u32 v8, v72, 16, 1
    dd 0xd6100009, 0x02052149    ; 01754: v_bfe_u32 v9, v73, 16, 1
    dd 0xd6550001, 0x03fe0342, 0x00007fff    ; 0175c: v_add3_u32 v1, v66, v1, 0x7fff
    dd 0xd6550002, 0x03fe0543, 0x00007fff    ; 01768: v_add3_u32 v2, v67, v2, 0x7fff
    dd 0xd6550003, 0x03fe0744, 0x00007fff    ; 01774: v_add3_u32 v3, v68, v3, 0x7fff
    dd 0xd6550005, 0x03fe0b45, 0x00007fff    ; 01780: v_add3_u32 v5, v69, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d46, 0x00007fff    ; 0178c: v_add3_u32 v6, v70, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f47, 0x00007fff    ; 01798: v_add3_u32 v7, v71, v7, 0x7fff
    dd 0xd6550008, 0x03fe1148, 0x00007fff    ; 017a4: v_add3_u32 v8, v72, v8, 0x7fff
    dd 0xd6550009, 0x03fe1349, 0x00007fff    ; 017b0: v_add3_u32 v9, v73, v9, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 017bc: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704b9    ; 017c4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00010000, 0x0a400201    ; 017c8: v_dual_lshrrev_b32 v1, 16, v1 :: v_dual_bitop2_b32 v10, s0, v2 bitop3:0x40
    dd 0x7c8204ff, 0x8000ffff    ; 017d4: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v2
    dd 0xbe8000ff, 0xffff0000    ; 017dc: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00030000, 0x03400502    ; 017e4: v_dual_lshrrev_b32 v2, 16, v3 :: v_dual_bitop2_b32 v3, s0, v5 bitop3:0x40
    dd 0xd4410000, 0x02020aff, 0x8000ffff    ; 017f0: v_cmp_lt_i32_e64 s0, 0x8000ffff, v5
    dd 0xbe8100ff, 0xffff0000    ; 017fc: s_mov_b32 s1, 0xffff0000
    dd 0xbf8704b9    ; 01804: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00060001, 0x06400705    ; 01808: v_dual_lshrrev_b32 v5, 16, v6 :: v_dual_bitop2_b32 v6, s1, v7 bitop3:0x40
    dd 0xd4410001, 0x02020eff, 0x8000ffff    ; 01814: v_cmp_lt_i32_e64 s1, 0x8000ffff, v7
    dd 0xbe8200ff, 0xffff0000    ; 01820: s_mov_b32 s2, 0xffff0000
    dd 0xcf552090, 0x00080002, 0x08400907    ; 01828: v_dual_lshrrev_b32 v7, 16, v8 :: v_dual_bitop2_b32 v8, s2, v9 bitop3:0x40
    dd 0xd4410002, 0x020212ff, 0x8000ffff    ; 01834: v_cmp_lt_i32_e64 s2, 0x8000ffff, v9
    dd 0xd44d0003, 0x020202ff, 0x00008000    ; 01840: v_cmp_ne_u32_e64 s3, 0x8000, v1
    dd 0x02121480    ; 0184c: v_cndmask_b32_e32 v9, 0, v10, vcc_lo
    dd 0x7c9a04ff, 0x00008000    ; 01850: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0xd5010003, 0x00020680    ; 01858: v_cndmask_b32_e64 v3, 0, v3, s0
    dd 0xd44d0000, 0x02020aff, 0x00008000    ; 01860: v_cmp_ne_u32_e64 s0, 0x8000, v5
    dd 0xd501000a, 0x00060c80    ; 0186c: v_cndmask_b32_e64 v10, 0, v6, s1
    dd 0xd44d0001, 0x02020eff, 0x00008000    ; 01874: v_cmp_ne_u32_e64 s1, 0x8000, v7
    dd 0xcf249080, 0x02080080, 0x0103010b    ; 01880: v_dual_cndmask_b32 v11, 0, v8, s2 :: v_dual_cndmask_b32 v1, 0, v1, s3
    dd 0xbf870114    ; 0188c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249080, 0x6a020080, 0x05000502    ; 01890: v_dual_cndmask_b32 v2, 0, v2, vcc_lo :: v_dual_cndmask_b32 v5, 0, v5, s0
    dd 0xcf252080, 0x01070101, 0x0654090c    ; 0189c: v_dual_cndmask_b32 v12, 0, v7, s1 :: v_dual_bitop2_b32 v6, v1, v9 bitop3:0x54
    dd 0xbf870192    ; 018a8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x380e0702    ; 018ac: v_or_b32_e32 v7, v2, v3
    dd 0x38101505    ; 018b0: v_or_b32_e32 v8, v5, v10
    dd 0xbf870003    ; 018b4: s_delay_alu instid0(VALU_DEP_3)
    dd 0x3812170c    ; 018b8: v_or_b32_e32 v9, v12, v11
    dd 0xbf880f9f    ; 018bc: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0020, 0x00000604    ; 018c0: ds_store_b128 v4, v[6:9] offset:32
    dd 0x8c7e107e    ; 018c8: s_or_b32 exec_lo, exec_lo, s16
    dd 0xbfc60000    ; 018cc: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 018d0: s_barrier_signal -1
    dd 0xbe810080    ; 018d4: s_mov_b32 s1, 0
    dd 0xcf552083, 0x00000087, 0x0040000e    ; 018d8: v_dual_lshrrev_b32 v14, 3, v0 :: v_dual_bitop2_b32 v0, 7, v0 bitop3:0x40
    dd 0x7e060280    ; 018e4: v_mov_b32_e32 v3, 0
    dd 0xbe800013    ; 018e8: s_mov_b32 s0, s19
    dd 0xbf870009    ; 018ec: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x84808100    ; 018f0: s_lshl_b64 s[0:1], s[0:1], 1
    dd 0xbf028012    ; 018f4: s_cmp_gt_i32 s18, 0
    dd 0xd6560002, 0x00c90700    ; 018f8: v_lshl_or_b32 v2, v0, 3, s50
    dd 0x980580c1    ; 01900: s_cselect_b32 s5, -1, 0
    dd 0xbf028112    ; 01904: s_cmp_gt_i32 s18, 1
    dd 0x30000084    ; 01908: v_lshlrev_b32_e32 v0, 4, v0
    dd 0x980480c1    ; 0190c: s_cselect_b32 s4, -1, 0
    dd 0xd6fa0002, 0x0408902f    ; 01910: v_mad_nc_u64_u32 v[2:3], s47, s72, v[2:3]
    dd 0xbf028212    ; 01918: s_cmp_gt_i32 s18, 2
    dd 0xbf94ffff    ; 0191c: s_barrier_wait 0xffff
    dd 0x980380c1    ; 01920: s_cselect_b32 s3, -1, 0
    dd 0xbf028312    ; 01924: s_cmp_gt_i32 s18, 3
    dd 0x980280c1    ; 01928: s_cselect_b32 s2, -1, 0
    dd 0xbf8700a1    ; 0192c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3e040481    ; 01930: v_lshlrev_b64_e32 v[2:3], 1, v[2:3]
    dd 0x8b6a077e    ; 01934: s_and_b32 vcc_lo, exec_lo, s7
    dd 0x50140408    ; 01938: v_add_nc_u64_e32 v[10:11], s[8:9], v[2:3]
    dd 0xbf88ff83    ; 0193c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x5010040a    ; 01940: v_add_nc_u64_e32 v[8:9], s[10:11], v[2:3]
    dd 0x500c040c    ; 01944: v_add_nc_u64_e32 v[6:7], s[12:13], v[2:3]
    dd 0x5008040e    ; 01948: v_add_nc_u64_e32 v[4:5], s[14:15], v[2:3]
    dd 0xd60b000f, 0x0401ff0e, 0x00000090    ; 0194c: v_mad_u32_u24 v15, v14, 0x90, v0
    dd 0xbfa300f0    ; 01958: s_cbranch_vccz 240
    dd 0x4a1c1c22    ; 0195c: v_add_nc_u32_e32 v14, s34, v14
    dd 0x8b067e05    ; 01960: s_and_b32 s6, s5, exec_lo
    dd 0xbf880f9f    ; 01964: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x0000000f    ; 01968: ds_load_b128 v[0:3], v15
    dd 0xd6fa000c, 0x02021c00    ; 01970: v_mad_nc_u64_u32 v[12:13], s0, v14, 0
    dd 0xbf870001    ; 01978: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04361c01    ; 0197c: v_mad_u32 v13, s1, v14, v13
    dd 0xbfa10009    ; 01984: s_cbranch_scc0 9
    dd 0xbf870001    ; 01988: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 0198c: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 01990: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01994: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 01998: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 0199c: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 019a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b067e04    ; 019ac: s_and_b32 s6, s4, exec_lo
    dd 0xbfa20181    ; 019b0: s_cbranch_scc1 385
    dd 0x8b067e03    ; 019b4: s_and_b32 s6, s3, exec_lo
    dd 0xbfa2018a    ; 019b8: s_cbranch_scc1 394
    dd 0x8b067e02    ; 019bc: s_and_b32 s6, s2, exec_lo
    dd 0xbfa10008    ; 019c0: s_cbranch_scc0 8
    dd 0x5018090c    ; 019c4: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 019c8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 019cc: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 019d0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 019d4: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 019e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a1c1c90    ; 019e4: v_add_nc_u32_e32 v14, 16, v14
    dd 0xbfc60000    ; 019e8: s_wait_dscnt 0x0
    dd 0xdbfc0900, 0x0000000f    ; 019ec: ds_load_b128 v[0:3], v15 offset:2304
    dd 0x8b057e05    ; 019f4: s_and_b32 s5, s5, exec_lo
    dd 0xd6fa000c, 0x02021c00    ; 019f8: v_mad_nc_u64_u32 v[12:13], s0, v14, 0
    dd 0xbf870001    ; 01a00: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04361c01    ; 01a04: v_mad_u32 v13, s1, v14, v13
    dd 0xbfa10009    ; 01a0c: s_cbranch_scc0 9
    dd 0xbf870001    ; 01a10: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5014150c    ; 01a14: v_add_nc_u64_e32 v[10:11], v[12:13], v[10:11]
    dd 0xbfc60000    ; 01a18: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01a1c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 01a20: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x0000000a    ; 01a24: global_store_b128 v[10:11], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 01a30: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b007e04    ; 01a34: s_and_b32 s0, s4, exec_lo
    dd 0xbfa20176    ; 01a38: s_cbranch_scc1 374
    dd 0x8b007e03    ; 01a3c: s_and_b32 s0, s3, exec_lo
    dd 0xbfa2017f    ; 01a40: s_cbranch_scc1 383
    dd 0x8b007e02    ; 01a44: s_and_b32 s0, s2, exec_lo
    dd 0xbfa20188    ; 01a48: s_cbranch_scc1 392
    dd 0xbfa0018f    ; 01a4c: s_branch 399
    dd 0xbe82007e    ; 01a50: s_mov_b32 s2, exec_lo
    dd 0x7d980221    ; 01a54: v_cmpx_gt_u32_e32 s33, v1
    dd 0xbfa5000e    ; 01a58: s_cbranch_execz 14
    dd 0xd60b0004, 0x0411ff01, 0x00000050    ; 01a5c: v_mad_u32_u24 v4, v1, 0x50, v4
    dd 0x4a020222    ; 01a68: v_add_nc_u32_e32 v1, s34, v1
    dd 0xbf880f9f    ; 01a6c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x04000004    ; 01a70: ds_load_b128 v[4:7], v4
    dd 0xd6fa0002, 0x040a0244    ; 01a78: v_mad_nc_u64_u32 v[2:3], s68, v1, v[2:3]
    dd 0xbfc60000    ; 01a80: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01a84: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x02000000, 0x00000002    ; 01a88: global_store_b128 v[2:3], v[4:7], off
    dd 0xbfc50000    ; 01a94: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 01a98: s_or_b32 exec_lo, exec_lo, s2
    dd 0x8982a021    ; 01a9c: s_min_u32 s2, s33, 32
    dd 0xbf870009    ; 01aa0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7c980002    ; 01aa4: v_cmp_gt_u32_e32 vcc_lo, s2, v0
    dd 0xbe82206a    ; 01aa8: s_and_saveexec_b32 s2, vcc_lo
    dd 0xbfa50177    ; 01aac: s_cbranch_execz 375
    dd 0x38020022    ; 01ab0: v_or_b32_e32 v1, s34, v0
    dd 0xbf88ff83    ; 01ab4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30040081    ; 01ab8: v_lshlrev_b32_e32 v2, 1, v0
    dd 0xbf870002    ; 01abc: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6fa0000, 0x00020245    ; 01ac0: v_mad_nc_u64_u32 v[0:1], s69, v1, s[0:1]
    dd 0xbf880f9f    ; 01ac8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00a00, 0x02000002    ; 01acc: ds_load_u16 v2, v2 offset:2560
    dd 0xbfc60000    ; 01ad4: s_wait_dscnt 0x0
    dd 0xee06407c, 0x01000000, 0x00000000    ; 01ad8: global_store_b16 v[0:1], v2, off
    dd 0xbfb60003    ; 01ae4: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01ae8: s_endpgm
    dd 0xb8410110    ; 01aec: s_mulk_i32 s65, 0x110
    dd 0xaa80483c    ; 01af0: s_mul_u64 s[0:1], s[60:61], s[72:73]
    dd 0x7e000000    ; 01af4: v_nop
    dd 0x7e000000    ; 01af8: v_nop
    dd 0x7e000000    ; 01afc: v_nop
    dd 0x1604aaff, 0x00000110    ; 01b00: v_mul_u32_u24_e32 v2, 0x110, v85
    dd 0xbeb30080    ; 01b08: s_mov_b32 s51, 0
    dd 0x30020285    ; 01b0c: v_lshlrev_b32_e32 v1, 5, v1
    dd 0x8b6a077e    ; 01b10: s_and_b32 vcc_lo, exec_lo, s7
    dd 0x32080084    ; 01b14: v_lshrrev_b32_e32 v4, 4, v0
    dd 0x87844103    ; 01b18: s_lshl2_add_u32 s4, s3, s65
    dd 0x7e060280    ; 01b1c: v_mov_b32_e32 v3, 0
    dd 0x84808200    ; 01b20: s_lshl_b64 s[0:1], s[0:1], 2
    dd 0x30000084    ; 01b24: v_lshlrev_b32_e32 v0, 4, v0
    dd 0x84828232    ; 01b28: s_lshl_b64 s[2:3], s[50:51], 2
    dd 0xd6550005, 0x04060404    ; 01b2c: v_add3_u32 v5, s4, v2, v1
    dd 0xa980002c    ; 01b34: s_add_nc_u64 s[0:1], s[44:45], s[0:1]
    dd 0xbf870002    ; 01b38: s_delay_alu instid0(VALU_DEP_2)
    dd 0x360400ff, 0x000000f0    ; 01b3c: v_and_b32_e32 v2, 0xf0, v0
    dd 0xa9800200    ; 01b44: s_add_nc_u64 s[0:1], s[0:1], s[2:3]
    dd 0xbf880f9f    ; 01b48: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00004a05    ; 01b4c: ds_store_b128 v5, v[74:77]
    dd 0xdb7c0010, 0x00004e05    ; 01b54: ds_store_b128 v5, v[78:81] offset:16
    dd 0xdb7c0040, 0x00004205    ; 01b5c: ds_store_b128 v5, v[66:69] offset:64
    dd 0x50000400    ; 01b64: v_add_nc_u64_e32 v[0:1], s[0:1], v[2:3]
    dd 0xdb7c0050, 0x00004605    ; 01b68: ds_store_b128 v5, v[70:73] offset:80
    dd 0xbfc60000    ; 01b70: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01b74: s_barrier_signal -1
    dd 0xbf94ffff    ; 01b78: s_barrier_wait 0xffff
    dd 0xbfa300b8    ; 01b7c: s_cbranch_vccz 184
    dd 0xd60b000e, 0x0409ff04, 0x00000110    ; 01b80: v_mad_u32_u24 v14, v4, 0x110, v2
    dd 0x4a280822    ; 01b8c: v_add_nc_u32_e32 v20, s34, v4
    dd 0xbf880f83    ; 01b90: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x0200000e    ; 01b94: ds_load_b128 v[2:5], v14
    dd 0xd6fa0012, 0x02022831    ; 01b9c: v_mad_nc_u64_u32 v[18:19], s49, v20, 0
    dd 0xdbfc0880, 0x0600000e    ; 01ba4: ds_load_b128 v[6:9], v14 offset:2176
    dd 0xdbfc1100, 0x0a00000e    ; 01bac: ds_load_b128 v[10:13], v14 offset:4352
    dd 0xbf88ff83    ; 01bb4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc1980, 0x0e00000e    ; 01bb8: ds_load_b128 v[14:17], v14 offset:6528
    dd 0xcf410088, 0x00140090, 0x16001415    ; 01bc0: v_dual_add_nc_u32 v21, 8, v20 :: v_dual_add_nc_u32 v22, 16, v20
    dd 0x4a302898    ; 01bcc: v_add_nc_u32_e32 v24, 24, v20
    dd 0xd6520012, 0x04010512    ; 01bd0: v_lshl_add_u64 v[18:19], v[18:19], 2, v[0:1]
    dd 0xbf870213    ; 01bd8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6fa0014, 0x02022a31    ; 01bdc: v_mad_nc_u64_u32 v[20:21], s49, v21, 0
    dd 0xd6fa0016, 0x02022c31    ; 01be4: v_mad_nc_u64_u32 v[22:23], s49, v22, 0
    dd 0xbf870194    ; 01bec: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6fa0018, 0x02023031    ; 01bf0: v_mad_nc_u64_u32 v[24:25], s49, v24, 0
    dd 0xd6520014, 0x04010514    ; 01bf8: v_lshl_add_u64 v[20:21], v[20:21], 2, v[0:1]
    dd 0xbf870193    ; 01c00: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6520016, 0x04010516    ; 01c04: v_lshl_add_u64 v[22:23], v[22:23], 2, v[0:1]
    dd 0xd6520000, 0x04010518    ; 01c0c: v_lshl_add_u64 v[0:1], v[24:25], 2, v[0:1]
    dd 0xbfc60003    ; 01c14: s_wait_dscnt 0x3
    dd 0xbf886f9f    ; 01c18: s_wait_alu depctr_va_vdst(6)
    dd 0xee07407c, 0x01000000, 0x00000012    ; 01c1c: global_store_b128 v[18:19], v[2:5], off
    dd 0xbfc60002    ; 01c28: s_wait_dscnt 0x2
    dd 0xbf882f9f    ; 01c2c: s_wait_alu depctr_va_vdst(2)
    dd 0xee07407c, 0x03000000, 0x00000014    ; 01c30: global_store_b128 v[20:21], v[6:9], off
    dd 0xbfc60001    ; 01c3c: s_wait_dscnt 0x1
    dd 0xbf881f9f    ; 01c40: s_wait_alu depctr_va_vdst(1)
    dd 0xee07407c, 0x05000000, 0x00000016    ; 01c44: global_store_b128 v[22:23], v[10:13], off
    dd 0xbfc60000    ; 01c50: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01c54: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x07000000, 0x00000000    ; 01c58: global_store_b128 v[0:1], v[14:17], off
    dd 0xbfb60003    ; 01c64: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01c68: s_endpgm
    dd 0xd60b0002, 0x0409ff04, 0x00000090    ; 01c6c: v_mad_u32_u24 v2, v4, 0x90, v2
    dd 0xbe80007e    ; 01c78: s_mov_b32 s0, exec_lo
    dd 0x7d980821    ; 01c7c: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000e    ; 01c80: s_cbranch_execz 14
    dd 0x4a060822    ; 01c84: v_add_nc_u32_e32 v3, s34, v4
    dd 0xbf882f83    ; 01c88: s_wait_alu depctr_va_vdst(2) depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x06000002    ; 01c8c: ds_load_b128 v[6:9], v2
    dd 0xd6fa000a, 0x02020631    ; 01c94: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xbf870001    ; 01c9c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0401030a    ; 01ca0: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xbfc60000    ; 01ca8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01cac: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 01cb0: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 01cbc: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01cc0: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060890    ; 01cc4: v_or_b32_e32 v3, 16, v4
    dd 0xbe80007e    ; 01cc8: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 01ccc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 01cd0: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa500ed    ; 01cd4: s_cbranch_execz 237
    dd 0xbf88ff83    ; 01cd8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0c0622    ; 01cdc: v_add_nc_u32_e32 v6, s34, v3
    dd 0xbf880f9f    ; 01ce0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0900, 0x02000002    ; 01ce4: ds_load_b128 v[2:5], v2 offset:2304
    dd 0xd6fa0006, 0x02020c31    ; 01cec: v_mad_nc_u64_u32 v[6:7], s49, v6, 0
    dd 0xbf870001    ; 01cf4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520000, 0x04010306    ; 01cf8: v_lshl_add_u64 v[0:1], v[6:7], 1, v[0:1]
    dd 0xbfc60000    ; 01d00: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01d04: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x00000000    ; 01d08: global_store_b128 v[0:1], v[2:5], off
    dd 0xbfb60003    ; 01d14: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01d18: s_endpgm
    dd 0xbe86007e    ; 01d1c: s_mov_b32 s6, exec_lo
    dd 0x7d981c21    ; 01d20: v_cmpx_gt_u32_e32 s33, v14
    dd 0xbfa50023    ; 01d24: s_cbranch_execz 35
    dd 0x4a201c22    ; 01d28: v_add_nc_u32_e32 v16, s34, v14
    dd 0xbf880f9f    ; 01d2c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x0000000f    ; 01d30: ds_load_b128 v[0:3], v15
    dd 0x8b077e05    ; 01d38: s_and_b32 s7, s5, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 01d3c: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xbf870001    ; 01d44: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04362001    ; 01d48: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10009    ; 01d50: s_cbranch_scc0 9
    dd 0xbf870001    ; 01d54: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020150c    ; 01d58: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 01d5c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01d60: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 01d64: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 01d68: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 01d74: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b077e04    ; 01d78: s_and_b32 s7, s4, exec_lo
    dd 0xbfa200c5    ; 01d7c: s_cbranch_scc1 197
    dd 0x8b077e03    ; 01d80: s_and_b32 s7, s3, exec_lo
    dd 0xbfa200ce    ; 01d84: s_cbranch_scc1 206
    dd 0x8b077e02    ; 01d88: s_and_b32 s7, s2, exec_lo
    dd 0xbfa10008    ; 01d8c: s_cbranch_scc0 8
    dd 0x5018090c    ; 01d90: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 01d94: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01d98: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 01d9c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 01da0: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 01dac: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbfc50000    ; 01db0: s_wait_xcnt 0x0
    dd 0x8c7e067e    ; 01db4: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc60000    ; 01db8: s_wait_dscnt 0x0
    dd 0x38001c90    ; 01dbc: v_or_b32_e32 v0, 16, v14
    dd 0xbe86007e    ; 01dc0: s_mov_b32 s6, exec_lo
    dd 0xbf870001    ; 01dc4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980021    ; 01dc8: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa500af    ; 01dcc: s_cbranch_execz 175
    dd 0x4a1c0022    ; 01dd0: v_add_nc_u32_e32 v14, s34, v0
    dd 0xbf880f9f    ; 01dd4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0900, 0x0000000f    ; 01dd8: ds_load_b128 v[0:3], v15 offset:2304
    dd 0x8b057e05    ; 01de0: s_and_b32 s5, s5, exec_lo
    dd 0xd6fa000c, 0x02021c00    ; 01de4: v_mad_nc_u64_u32 v[12:13], s0, v14, 0
    dd 0xbf870001    ; 01dec: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd635000d, 0x04361c01    ; 01df0: v_mad_u32 v13, s1, v14, v13
    dd 0xbfa10009    ; 01df8: s_cbranch_scc0 9
    dd 0xbf870001    ; 01dfc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5014150c    ; 01e00: v_add_nc_u64_e32 v[10:11], v[12:13], v[10:11]
    dd 0xbfc60000    ; 01e04: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01e08: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 01e0c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x0000000a    ; 01e10: global_store_b128 v[10:11], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 01e1c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b007e04    ; 01e20: s_and_b32 s0, s4, exec_lo
    dd 0xbfa200b2    ; 01e24: s_cbranch_scc1 178
    dd 0x8b007e03    ; 01e28: s_and_b32 s0, s3, exec_lo
    dd 0xbfa200bb    ; 01e2c: s_cbranch_scc1 187
    dd 0x8b007e02    ; 01e30: s_and_b32 s0, s2, exec_lo
    dd 0xbfa10008    ; 01e34: s_cbranch_scc0 8
    dd 0x5008090c    ; 01e38: v_add_nc_u64_e32 v[4:5], v[12:13], v[4:5]
    dd 0xbfc60000    ; 01e3c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01e40: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 01e44: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000004    ; 01e48: global_store_b128 v[4:5], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 01e54: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbfc50000    ; 01e58: s_wait_xcnt 0x0
    dd 0xbfb00000    ; 01e5c: s_endpgm
    dd 0xd60b0002, 0x0409ff04, 0x00000110    ; 01e60: v_mad_u32_u24 v2, v4, 0x110, v2
    dd 0xbe80007e    ; 01e6c: s_mov_b32 s0, exec_lo
    dd 0x7d980821    ; 01e70: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000e    ; 01e74: s_cbranch_execz 14
    dd 0x4a060822    ; 01e78: v_add_nc_u32_e32 v3, s34, v4
    dd 0xbf882f9f    ; 01e7c: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc0000, 0x06000002    ; 01e80: ds_load_b128 v[6:9], v2
    dd 0xd6fa000a, 0x02020631    ; 01e88: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xbf870001    ; 01e90: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0401050a    ; 01e94: v_lshl_add_u64 v[10:11], v[10:11], 2, v[0:1]
    dd 0xbfc60000    ; 01e9c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01ea0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 01ea4: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 01eb0: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01eb4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060888    ; 01eb8: v_or_b32_e32 v3, 8, v4
    dd 0xbe80007e    ; 01ebc: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 01ec0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 01ec4: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000e    ; 01ec8: s_cbranch_execz 14
    dd 0x4a060622    ; 01ecc: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf884f83    ; 01ed0: s_wait_alu depctr_va_vdst(4) depctr_vm_vsrc(0)
    dd 0xdbfc0880, 0x06000002    ; 01ed4: ds_load_b128 v[6:9], v2 offset:2176
    dd 0xd6fa000a, 0x02020631    ; 01edc: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xbf870001    ; 01ee4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0401050a    ; 01ee8: v_lshl_add_u64 v[10:11], v[10:11], 2, v[0:1]
    dd 0xbfc60000    ; 01ef0: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01ef4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 01ef8: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 01f04: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01f08: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060890    ; 01f0c: v_or_b32_e32 v3, 16, v4
    dd 0xbe80007e    ; 01f10: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 01f14: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 01f18: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000e    ; 01f1c: s_cbranch_execz 14
    dd 0x4a060622    ; 01f20: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf886f83    ; 01f24: s_wait_alu depctr_va_vdst(6) depctr_vm_vsrc(0)
    dd 0xdbfc1100, 0x06000002    ; 01f28: ds_load_b128 v[6:9], v2 offset:4352
    dd 0xd6fa000a, 0x02020631    ; 01f30: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xbf870001    ; 01f38: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0401050a    ; 01f3c: v_lshl_add_u64 v[10:11], v[10:11], 2, v[0:1]
    dd 0xbfc60000    ; 01f44: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01f48: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 01f4c: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 01f58: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01f5c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060898    ; 01f60: v_or_b32_e32 v3, 24, v4
    dd 0xbe80007e    ; 01f64: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 01f68: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980621    ; 01f6c: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa50046    ; 01f70: s_cbranch_execz 70
    dd 0xbf88ff83    ; 01f74: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0c0622    ; 01f78: v_add_nc_u32_e32 v6, s34, v3
    dd 0xbf880f9f    ; 01f7c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1980, 0x02000002    ; 01f80: ds_load_b128 v[2:5], v2 offset:6528
    dd 0xd6fa0006, 0x02020c31    ; 01f88: v_mad_nc_u64_u32 v[6:7], s49, v6, 0
    dd 0xbf870001    ; 01f90: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520000, 0x04010506    ; 01f94: v_lshl_add_u64 v[0:1], v[6:7], 2, v[0:1]
    dd 0xbfc60000    ; 01f9c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01fa0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x00000000    ; 01fa4: global_store_b128 v[0:1], v[2:5], off
    dd 0xbfb60003    ; 01fb0: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01fb4: s_endpgm
    dd 0xbf870001    ; 01fb8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 01fbc: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 01fc0: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01fc4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 01fc8: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 01fcc: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 01fd8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b067e03    ; 01fdc: s_and_b32 s6, s3, exec_lo
    dd 0xbfa1fe76    ; 01fe0: s_cbranch_scc0 65142
    dd 0xbf870001    ; 01fe4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 01fe8: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 01fec: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01ff0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 01ff4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 01ff8: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 02004: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b067e02    ; 02008: s_and_b32 s6, s2, exec_lo
    dd 0xbfa2fe6d    ; 0200c: s_cbranch_scc1 65133
    dd 0xbfa0fe74    ; 02010: s_branch 65140
    dd 0xbf870001    ; 02014: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5010110c    ; 02018: v_add_nc_u64_e32 v[8:9], v[12:13], v[8:9]
    dd 0xbfc60000    ; 0201c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 02020: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 02024: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000008    ; 02028: global_store_b128 v[8:9], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 02034: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b007e03    ; 02038: s_and_b32 s0, s3, exec_lo
    dd 0xbfa1fe81    ; 0203c: s_cbranch_scc0 65153
    dd 0xbf870001    ; 02040: s_delay_alu instid0(VALU_DEP_1)
    dd 0x500c0d0c    ; 02044: v_add_nc_u64_e32 v[6:7], v[12:13], v[6:7]
    dd 0xbfc60000    ; 02048: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 0204c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 02050: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000006    ; 02054: global_store_b128 v[6:7], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 02060: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b007e02    ; 02064: s_and_b32 s0, s2, exec_lo
    dd 0xbfa10008    ; 02068: s_cbranch_scc0 8
    dd 0x5008090c    ; 0206c: v_add_nc_u64_e32 v[4:5], v[12:13], v[4:5]
    dd 0xbfc60000    ; 02070: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 02074: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 02078: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000004    ; 0207c: global_store_b128 v[4:5], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 02088: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbfb60003    ; 0208c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 02090: s_endpgm
    dd 0xbf870001    ; 02094: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5020110c    ; 02098: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 0209c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 020a0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 020a4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 020a8: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 020b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b077e03    ; 020b8: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1ff32    ; 020bc: s_cbranch_scc0 65330
    dd 0xbf870001    ; 020c0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50200d0c    ; 020c4: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 020c8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 020cc: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 020d0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 020d4: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 020e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b077e02    ; 020e4: s_and_b32 s7, s2, exec_lo
    dd 0xbfa2ff29    ; 020e8: s_cbranch_scc1 65321
    dd 0xbfa0ff30    ; 020ec: s_branch 65328
    dd 0xbf870001    ; 020f0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5010110c    ; 020f4: v_add_nc_u64_e32 v[8:9], v[12:13], v[8:9]
    dd 0xbfc60000    ; 020f8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 020fc: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 02100: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000008    ; 02104: global_store_b128 v[8:9], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 02110: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b007e03    ; 02114: s_and_b32 s0, s3, exec_lo
    dd 0xbfa1ff45    ; 02118: s_cbranch_scc0 65349
    dd 0xbf870001    ; 0211c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x500c0d0c    ; 02120: v_add_nc_u64_e32 v[6:7], v[12:13], v[6:7]
    dd 0xbfc60000    ; 02124: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 02128: s_wait_alu depctr_va_vdst(0)
    dd 0xbf880f9f    ; 0212c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000006    ; 02130: global_store_b128 v[6:7], v[0:3], off scope:SCOPE_SYS
    dd 0xbf88ff83    ; 0213c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x8b007e02    ; 02140: s_and_b32 s0, s2, exec_lo
    dd 0xbfa2ff3c    ; 02144: s_cbranch_scc1 65340
    dd 0xbfa0ff43    ; 02148: s_branch 65347
