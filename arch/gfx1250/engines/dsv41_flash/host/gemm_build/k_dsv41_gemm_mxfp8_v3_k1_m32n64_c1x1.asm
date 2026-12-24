; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; MXFP8 GEMM, 32x64 tile, K step 512, 5 LDS buffers, filled by tensor_load_to_lds.
; Weights and row counts: C64_GEMM in host/plan/dsv41_step_plan.c.
; LDS 253760 B, kernarg 216 B, code 8368 B.
bits 64

    db 0x40, 0xdf, 0x03, 0x00, 0x00, 0x00, 0x00, 0x00, 0xd8, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x20, 0x04, 0x00, 0x00
    db 0x20, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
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
    dd 0xbf0ac201    ; 00064: s_cmp_lt_u32 s1, -2
    dd 0x980180c1    ; 00068: s_cselect_b32 s1, -1, 0
    dd 0x8c000100    ; 0006c: s_or_b32 s0, s0, s1
    dd 0xbf02813e    ; 00070: s_cmp_gt_i32 s62, 1
    dd 0x980180c1    ; 00074: s_cselect_b32 s1, -1, 0
    dd 0x8102ff30, 0xffffebff    ; 00078: s_add_co_i32 s2, s48, 0xffffebff
    dd 0x8c000001    ; 00080: s_or_b32 s0, s1, s0
    dd 0xbf0aff02, 0xfffff5ff    ; 00084: s_cmp_lt_u32 s2, 0xfffff5ff
    dd 0x980180c1    ; 0008c: s_cselect_b32 s1, -1, 0
    dd 0x8b02ff30, 0x000001ff    ; 00090: s_and_b32 s2, s48, 0x1ff
    dd 0x8b03bf2f    ; 00098: s_and_b32 s3, s47, 63
    dd 0x8c000100    ; 0009c: s_or_b32 s0, s0, s1
    dd 0x8c010203    ; 000a0: s_or_b32 s1, s3, s2
    dd 0x980180c1    ; 000a4: s_cselect_b32 s1, -1, 0
    dd 0x8c000100    ; 000a8: s_or_b32 s0, s0, s1
    dd 0x8b6a007e    ; 000ac: s_and_b32 vcc_lo, exec_lo, s0
    dd 0xbfa407db    ; 000b0: s_cbranch_vccnz 2011
    dd 0x81009f2e    ; 000b4: s_add_co_i32 s0, s46, 31
    dd 0x8501862f    ; 000b8: s_lshr_b32 s1, s47, 6
    dd 0x8b028f72    ; 000bc: s_and_b32 s2, ttmp6, 15
    dd 0x9303ff72, 0x0004000c    ; 000c0: s_bfe_u32 s3, ttmp6, 0x4000c
    dd 0xb884199c    ; 000c8: s_getreg_b32 s4, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x85008500    ; 000cc: s_lshr_b32 s0, s0, 5
    dd 0x81038103    ; 000d0: s_add_co_i32 s3, s3, 1
    dd 0x96000001    ; 000d4: s_mul_i32 s0, s1, s0
    dd 0x96030375    ; 000d8: s_mul_i32 s3, ttmp9, s3
    dd 0x7e9a0500    ; 000dc: v_readfirstlane_b32 s77, v0
    dd 0x81020302    ; 000e0: s_add_co_i32 s2, s2, s3
    dd 0xbf068004    ; 000e4: s_cmp_eq_u32 s4, 0
    dd 0x98020275    ; 000e8: s_cselect_b32 s2, ttmp9, s2
    dd 0xbf0a8232    ; 000ec: s_cmp_lt_u32 s50, 2
    dd 0xbfa20015    ; 000f0: s_cbranch_scc1 21
    dd 0xbe836500    ; 000f4: s_cvt_f32_u32 s3, s0
    dd 0x81840080    ; 000f8: s_sub_co_i32 s4, 0, s0
    dd 0xd6840003, 0x02010003    ; 000fc: v_s_rcp_f32 s3, s3
    dd 0xa203ff03, 0x4f7ffffe    ; 00104: s_mul_f32 s3, s3, 0x4f7ffffe
    dd 0xbe836703    ; 0010c: s_cvt_u32_f32 s3, s3
    dd 0x96040304    ; 00110: s_mul_i32 s4, s4, s3
    dd 0x96840403    ; 00114: s_mul_hi_u32 s4, s3, s4
    dd 0x81030403    ; 00118: s_add_co_i32 s3, s3, s4
    dd 0x96830302    ; 0011c: s_mul_hi_u32 s3, s2, s3
    dd 0x96040003    ; 00120: s_mul_i32 s4, s3, s0
    dd 0x81058103    ; 00124: s_add_co_i32 s5, s3, 1
    dd 0x81840402    ; 00128: s_sub_co_i32 s4, s2, s4
    dd 0x81860004    ; 0012c: s_sub_co_i32 s6, s4, s0
    dd 0xbf090004    ; 00130: s_cmp_ge_u32 s4, s0
    dd 0x98030305    ; 00134: s_cselect_b32 s3, s5, s3
    dd 0x98040406    ; 00138: s_cselect_b32 s4, s6, s4
    dd 0x81058103    ; 0013c: s_add_co_i32 s5, s3, 1
    dd 0xbf090004    ; 00140: s_cmp_ge_u32 s4, s0
    dd 0x98480305    ; 00144: s_cselect_b32 s72, s5, s3
    dd 0x8504854d    ; 00148: s_lshr_b32 s4, s77, 5
    dd 0x96030048    ; 0014c: s_mul_i32 s3, s72, s0
    dd 0xbe856501    ; 00150: s_cvt_f32_u32 s5, s1
    dd 0xbec90080    ; 00154: s_mov_b32 s73, 0
    dd 0x81860180    ; 00158: s_sub_co_i32 s6, 0, s1
    dd 0xbe800081    ; 0015c: s_mov_b32 s0, 1
    dd 0xd6840005, 0x02010005    ; 00160: v_s_rcp_f32 s5, s5
    dd 0x81820302    ; 00168: s_sub_co_i32 s2, s2, s3
    dd 0xa203ff05, 0x4f7ffffe    ; 0016c: s_mul_f32 s3, s5, 0x4f7ffffe
    dd 0xbe836703    ; 00174: s_cvt_u32_f32 s3, s3
    dd 0x96060306    ; 00178: s_mul_i32 s6, s6, s3
    dd 0x96850603    ; 0017c: s_mul_hi_u32 s5, s3, s6
    dd 0x81030503    ; 00180: s_add_co_i32 s3, s3, s5
    dd 0x96830302    ; 00184: s_mul_hi_u32 s3, s2, s3
    dd 0x96050103    ; 00188: s_mul_i32 s5, s3, s1
    dd 0x81068103    ; 0018c: s_add_co_i32 s6, s3, 1
    dd 0x81850502    ; 00190: s_sub_co_i32 s5, s2, s5
    dd 0x81870105    ; 00194: s_sub_co_i32 s7, s5, s1
    dd 0xbf090105    ; 00198: s_cmp_ge_u32 s5, s1
    dd 0x98030306    ; 0019c: s_cselect_b32 s3, s6, s3
    dd 0x98050507    ; 001a0: s_cselect_b32 s5, s7, s5
    dd 0x81068103    ; 001a4: s_add_co_i32 s6, s3, 1
    dd 0xbf090105    ; 001a8: s_cmp_ge_u32 s5, s1
    dd 0x98030306    ; 001ac: s_cselect_b32 s3, s6, s3
    dd 0x96010103    ; 001b0: s_mul_i32 s1, s3, s1
    dd 0x84228503    ; 001b4: s_lshl_b32 s34, s3, 5
    dd 0x81810102    ; 001b8: s_sub_co_i32 s1, s2, s1
    dd 0x84328601    ; 001bc: s_lshl_b32 s50, s1, 6
    dd 0xbf06803f    ; 001c0: s_cmp_eq_u32 s63, 0
    dd 0x98053f30    ; 001c4: s_cselect_b32 s5, s48, s63
    dd 0x851d8530    ; 001c8: s_lshr_b32 s29, s48, 5
    dd 0x8a81222e    ; 001cc: s_max_u32 s1, s46, s34
    dd 0x81a12201    ; 001d0: s_sub_co_i32 s33, s1, s34
    dd 0xbf068004    ; 001d4: s_cmp_eq_u32 s4, 0
    dd 0x983e80c1    ; 001d8: s_cselect_b32 s62, -1, 0
    dd 0xbf08222e    ; 001dc: s_cmp_gt_u32 s46, s34
    dd 0x983f80c1    ; 001e0: s_cselect_b32 s63, -1, 0
    dd 0x8b013f3e    ; 001e4: s_and_b32 s1, s62, s63
    dd 0x8b017e01    ; 001e8: s_and_b32 s1, s1, exec_lo
    dd 0xbfa1001c    ; 001ec: s_cbranch_scc0 28
    dd 0xaa824836    ; 001f0: s_mul_u64 s[2:3], s[54:55], s[72:73]
    dd 0x85068505    ; 001f4: s_lshr_b32 s6, s5, 5
    dd 0xbe8100ff, 0x0003ca00    ; 001f8: s_mov_b32 s1, 0x3ca00
    dd 0x8419901d    ; 00200: s_lshl_b32 s25, s29, 16
    dd 0x841a9021    ; 00204: s_lshl_b32 s26, s33, 16
    dd 0xbe9e00ff, 0x00010000    ; 00208: s_mov_b32 s30, 0x10000
    dd 0xbe9c00a0    ; 00210: s_mov_b32 s28, 32
    dd 0xbe9b00ff, 0x00a00000    ; 00214: s_mov_b32 s27, 0xa00000
    dd 0xbe9800ff, 0x00200000    ; 0021c: s_mov_b32 s24, 0x200000
    dd 0xbea30049    ; 00224: s_mov_b32 s35, s73
    dd 0xbe870049    ; 00228: s_mov_b32 s7, s73
    dd 0xbe9f0049    ; 0022c: s_mov_b32 s31, s73
    dd 0xaaaa2206    ; 00230: s_mul_u64 s[42:43], s[6:7], s[34:35]
    dd 0xbe9d0006    ; 00234: s_mov_b32 s29, s6
    dd 0xa986262a    ; 00238: s_add_nc_u64 s[6:7], s[42:43], s[38:39]
    dd 0xa9820206    ; 0023c: s_add_nc_u64 s[2:3], s[6:7], s[2:3]
    dd 0x8b03ff03, 0x01ffffff    ; 00240: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbe83129f    ; 00248: s_bitset1_b32 s3, 31
    dd 0xd0710001, 0x7c000000, 0x7c7c1800    ; 0024c: tensor_load_to_lds s[0:3], s[24:31]
    dd 0x7e000000    ; 00258: v_nop
    dd 0xbfa0001e    ; 0025c: s_branch 30
    dd 0xbe9c0082    ; 00260: s_mov_b32 s28, 2
    dd 0xbf078204    ; 00264: s_cmp_lg_u32 s4, 2
    dd 0xbfa2001b    ; 00268: s_cbranch_scc1 27
    dd 0x8419901d    ; 0026c: s_lshl_b32 s25, s29, 16
    dd 0xbe9f0080    ; 00270: s_mov_b32 s31, 0
    dd 0xbe9e00ff, 0x00010000    ; 00274: s_mov_b32 s30, 0x10000
    dd 0xbe9b00ff, 0x00a00000    ; 0027c: s_mov_b32 s27, 0xa00000
    dd 0xbe9a00ff, 0x00020000    ; 00284: s_mov_b32 s26, 0x20000
    dd 0xbe9800ff, 0x00200000    ; 0028c: s_mov_b32 s24, 0x200000
    dd 0xaa82483a    ; 00294: s_mul_u64 s[2:3], s[58:59], s[72:73]
    dd 0x85068532    ; 00298: s_lshr_b32 s6, s50, 5
    dd 0xbe8100ff, 0x0003de00    ; 0029c: s_mov_b32 s1, 0x3de00
    dd 0xbea6001d    ; 002a4: s_mov_b32 s38, s29
    dd 0xbe87001f    ; 002a8: s_mov_b32 s7, s31
    dd 0xbea7001f    ; 002ac: s_mov_b32 s39, s31
    dd 0xaa862606    ; 002b0: s_mul_u64 s[6:7], s[6:7], s[38:39]
    dd 0xa9820602    ; 002b4: s_add_nc_u64 s[2:3], s[2:3], s[6:7]
    dd 0xa9822a02    ; 002b8: s_add_nc_u64 s[2:3], s[2:3], s[42:43]
    dd 0x8b03ff03, 0x01ffffff    ; 002bc: s_and_b32 s3, s3, 0x1ffffff
    dd 0xbe83129f    ; 002c4: s_bitset1_b32 s3, 31
    dd 0xd0710001, 0x7c400000, 0x7c7c1800    ; 002c8: tensor_load_to_lds s[0:3], s[24:31] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 002d4: v_nop
    dd 0x8b1c8104    ; 002d8: s_and_b32 s28, s4, 1
    dd 0xaa824834    ; 002dc: s_mul_u64 s[2:3], s[52:53], s[72:73]
    dd 0xbe870080    ; 002e0: s_mov_b32 s7, 0
    dd 0xaa984838    ; 002e4: s_mul_u64 s[24:25], s[56:57], s[72:73]
    dd 0x851f8432    ; 002e8: s_lshr_b32 s31, s50, 4
    dd 0x841d8430    ; 002ec: s_lshl_b32 s29, s48, 4
    dd 0xbe840090    ; 002f0: s_mov_b32 s4, 16
    dd 0xbe8104c0    ; 002f4: s_brev_b32 s1, 64
    dd 0xbe8000ff, 0x07b00000    ; 002f8: s_mov_b32 s0, 0x7b00000
    dd 0x8441841c    ; 00300: s_lshl_b32 s65, s28, 4
    dd 0x8426811c    ; 00304: s_lshl_b32 s38, s28, 1
    dd 0x9623ff1c, 0x00002100    ; 00308: s_mul_i32 s35, s28, 0x2100
    dd 0x8c064122    ; 00310: s_or_b32 s6, s34, s65
    dd 0xbe9a0005    ; 00314: s_mov_b32 s26, s5
    dd 0xbe9b0007    ; 00318: s_mov_b32 s27, s7
    dd 0xbe9e001d    ; 0031c: s_mov_b32 s30, s29
    dd 0xaa9a061a    ; 00320: s_mul_u64 s[26:27], s[26:27], s[6:7]
    dd 0x8c06261f    ; 00324: s_or_b32 s6, s31, s38
    dd 0xbf0ac04d    ; 00328: s_cmp_lt_u32 s77, 64
    dd 0xbe9f0007    ; 0032c: s_mov_b32 s31, s7
    dd 0x984280c1    ; 00330: s_cselect_b32 s66, -1, 0
    dd 0xaa9e1e06    ; 00334: s_mul_u64 s[30:31], s[6:7], s[30:31]
    dd 0xbe8600ff, 0x00010000    ; 00338: s_mov_b32 s6, 0x10000
    dd 0xbf0aff4d, 0x00000080    ; 00340: s_cmp_lt_u32 s77, 0x80
    dd 0xa99a241a    ; 00348: s_add_nc_u64 s[26:27], s[26:27], s[36:37]
    dd 0x984380c1    ; 0034c: s_cselect_b32 s67, -1, 0
    dd 0x84258e1c    ; 00350: s_lshl_b32 s37, s28, 14
    dd 0xbf084121    ; 00354: s_cmp_gt_u32 s33, s65
    dd 0xa9b8021a    ; 00358: s_add_nc_u64 s[56:57], s[26:27], s[2:3]
    dd 0xa982281e    ; 0035c: s_add_nc_u64 s[2:3], s[30:31], s[40:41]
    dd 0x984c80c1    ; 00360: s_cselect_b32 s76, -1, 0
    dd 0x8c29ff23, 0x00028000    ; 00364: s_or_b32 s41, s35, 0x28000
    dd 0x819a4121    ; 0036c: s_sub_co_i32 s26, s33, s65
    dd 0xa9ba1802    ; 00370: s_add_nc_u64 s[58:59], s[2:3], s[24:25]
    dd 0x8402901a    ; 00374: s_lshl_b32 s2, s26, 16
    dd 0xbf08bf4d    ; 00378: s_cmp_gt_u32 s77, 63
    dd 0xbe830001    ; 0037c: s_mov_b32 s3, s1
    dd 0xbfa2000f    ; 00380: s_cbranch_scc1 15
    dd 0x8b187e4c    ; 00384: s_and_b32 s24, s76, exec_lo
    dd 0xbfa10024    ; 00388: s_cbranch_scc0 36
    dd 0x8b18ff39, 0x01ffffff    ; 0038c: s_and_b32 s24, s57, 0x1ffffff
    dd 0xbea80081    ; 00394: s_mov_b32 s40, 1
    dd 0x8c2bff18, 0x80000000    ; 00398: s_or_b32 s43, s24, 0x80000000
    dd 0xbeaa0038    ; 003a0: s_mov_b32 s42, s56
    dd 0x7e000000    ; 003a4: v_nop
    dd 0xbfcb000a    ; 003a8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0028    ; 003ac: tensor_load_to_lds s[40:43], s[0:7]
    dd 0x7e000000    ; 003b8: v_nop
    dd 0xbfa00017    ; 003bc: s_branch 23
    dd 0x8b187e43    ; 003c0: s_and_b32 s24, s67, exec_lo
    dd 0xbfa10015    ; 003c4: s_cbranch_scc0 21
    dd 0x8b1bff3b, 0x01ffffff    ; 003c8: s_and_b32 s27, s59, 0x1ffffff
    dd 0xbea40081    ; 003d0: s_mov_b32 s36, 1
    dd 0xbe9f0080    ; 003d4: s_mov_b32 s31, 0
    dd 0xbe9e00ff, 0x00010000    ; 003d8: s_mov_b32 s30, 0x10000
    dd 0xbe9c0082    ; 003e0: s_mov_b32 s28, 2
    dd 0xbe9a00ff, 0x00020000    ; 003e4: s_mov_b32 s26, 0x20000
    dd 0xbe990484    ; 003ec: s_brev_b32 s25, 4
    dd 0xbe9800ff, 0x00200000    ; 003f0: s_mov_b32 s24, 0x200000
    dd 0xbea6003a    ; 003f8: s_mov_b32 s38, s58
    dd 0x8c27ff1b, 0x80000000    ; 003fc: s_or_b32 s39, s27, 0x80000000
    dd 0xbe9b0019    ; 00404: s_mov_b32 s27, s25
    dd 0xbfcb000a    ; 00408: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c1824    ; 0040c: tensor_load_to_lds s[36:39], s[24:31] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 00418: v_nop
    dd 0x8b6a427e    ; 0041c: s_and_b32 vcc_lo, exec_lo, s66
    dd 0xbfa30011    ; 00420: s_cbranch_vccz 17
    dd 0x8b187e4c    ; 00424: s_and_b32 s24, s76, exec_lo
    dd 0xbe980081    ; 00428: s_mov_b32 s24, 1
    dd 0xbfa10028    ; 0042c: s_cbranch_scc0 40
    dd 0x8119ff23, 0x0002c200    ; 00430: s_add_co_i32 s25, s35, 0x2c200
    dd 0xa99aff38, 0x00000200    ; 00438: s_add_nc_u64 s[26:27], s[56:57], 0x200
    dd 0x8b1bff1b, 0x01ffffff    ; 00440: s_and_b32 s27, s27, 0x1ffffff
    dd 0xbe9b129f    ; 00448: s_bitset1_b32 s27, 31
    dd 0x7e000000    ; 0044c: v_nop
    dd 0xbfcb000a    ; 00450: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0018    ; 00454: tensor_load_to_lds s[24:27], s[0:7]
    dd 0x7e000000    ; 00460: v_nop
    dd 0xbfa0001a    ; 00464: s_branch 26
    dd 0x8b187e43    ; 00468: s_and_b32 s24, s67, exec_lo
    dd 0xbeb40081    ; 0046c: s_mov_b32 s52, 1
    dd 0xbfa10017    ; 00470: s_cbranch_scc0 23
    dd 0x8c35ff25, 0x00008000    ; 00474: s_or_b32 s53, s37, 0x8000
    dd 0xa9b6ff3a, 0x00002000    ; 0047c: s_add_nc_u64 s[54:55], s[58:59], 0x2000
    dd 0xbe9f0080    ; 00484: s_mov_b32 s31, 0
    dd 0xbe9e00ff, 0x00010000    ; 00488: s_mov_b32 s30, 0x10000
    dd 0xbe9c0082    ; 00490: s_mov_b32 s28, 2
    dd 0xbe9a00ff, 0x00020000    ; 00494: s_mov_b32 s26, 0x20000
    dd 0xbe990484    ; 0049c: s_brev_b32 s25, 4
    dd 0xbe9800ff, 0x00200000    ; 004a0: s_mov_b32 s24, 0x200000
    dd 0x8b24ff37, 0x01ffffff    ; 004a8: s_and_b32 s36, s55, 0x1ffffff
    dd 0xbe9b0019    ; 004b0: s_mov_b32 s27, s25
    dd 0x8c37ff24, 0x80000000    ; 004b4: s_or_b32 s55, s36, 0x80000000
    dd 0xbfcb000a    ; 004bc: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c1834    ; 004c0: tensor_load_to_lds s[52:55], s[24:31] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 004cc: v_nop
    dd 0x8b6a427e    ; 004d0: s_and_b32 vcc_lo, exec_lo, s66
    dd 0xbfa30011    ; 004d4: s_cbranch_vccz 17
    dd 0x8b187e4c    ; 004d8: s_and_b32 s24, s76, exec_lo
    dd 0xbe980081    ; 004dc: s_mov_b32 s24, 1
    dd 0xbfa10028    ; 004e0: s_cbranch_scc0 40
    dd 0x8119ff23, 0x00030400    ; 004e4: s_add_co_i32 s25, s35, 0x30400
    dd 0xa99aff38, 0x00000400    ; 004ec: s_add_nc_u64 s[26:27], s[56:57], 0x400
    dd 0x8b1bff1b, 0x01ffffff    ; 004f4: s_and_b32 s27, s27, 0x1ffffff
    dd 0xbe9b129f    ; 004fc: s_bitset1_b32 s27, 31
    dd 0x7e000000    ; 00500: v_nop
    dd 0xbfcb000a    ; 00504: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0018    ; 00508: tensor_load_to_lds s[24:27], s[0:7]
    dd 0x7e000000    ; 00514: v_nop
    dd 0xbfa0001a    ; 00518: s_branch 26
    dd 0x8b187e43    ; 0051c: s_and_b32 s24, s67, exec_lo
    dd 0xbeb40081    ; 00520: s_mov_b32 s52, 1
    dd 0xbfa10017    ; 00524: s_cbranch_scc0 23
    dd 0xbe9e00ff, 0x00010000    ; 00528: s_mov_b32 s30, 0x10000
    dd 0x8c35ff25, 0x00010000    ; 00530: s_or_b32 s53, s37, 0x10000
    dd 0xa9b6ff3a, 0x00004000    ; 00538: s_add_nc_u64 s[54:55], s[58:59], 0x4000
    dd 0xbe9f0080    ; 00540: s_mov_b32 s31, 0
    dd 0xbe9c0082    ; 00544: s_mov_b32 s28, 2
    dd 0xbe9a00ff, 0x00020000    ; 00548: s_mov_b32 s26, 0x20000
    dd 0xbe990484    ; 00550: s_brev_b32 s25, 4
    dd 0xbe9800ff, 0x00200000    ; 00554: s_mov_b32 s24, 0x200000
    dd 0x8b24ff37, 0x01ffffff    ; 0055c: s_and_b32 s36, s55, 0x1ffffff
    dd 0xbe9b0019    ; 00564: s_mov_b32 s27, s25
    dd 0x8c37ff24, 0x80000000    ; 00568: s_or_b32 s55, s36, 0x80000000
    dd 0xbfcb000a    ; 00570: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c1834    ; 00574: tensor_load_to_lds s[52:55], s[24:31] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 00580: v_nop
    dd 0x8b6a427e    ; 00584: s_and_b32 vcc_lo, exec_lo, s66
    dd 0xbfa30011    ; 00588: s_cbranch_vccz 17
    dd 0x8b187e4c    ; 0058c: s_and_b32 s24, s76, exec_lo
    dd 0xbe980081    ; 00590: s_mov_b32 s24, 1
    dd 0xbfa10028    ; 00594: s_cbranch_scc0 40
    dd 0x8119ff23, 0x00034600    ; 00598: s_add_co_i32 s25, s35, 0x34600
    dd 0xa99aff38, 0x00000600    ; 005a0: s_add_nc_u64 s[26:27], s[56:57], 0x600
    dd 0x8b1bff1b, 0x01ffffff    ; 005a8: s_and_b32 s27, s27, 0x1ffffff
    dd 0xbe9b129f    ; 005b0: s_bitset1_b32 s27, 31
    dd 0x7e000000    ; 005b4: v_nop
    dd 0xbfcb000a    ; 005b8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0018    ; 005bc: tensor_load_to_lds s[24:27], s[0:7]
    dd 0x7e000000    ; 005c8: v_nop
    dd 0xbfa0001a    ; 005cc: s_branch 26
    dd 0x8b187e43    ; 005d0: s_and_b32 s24, s67, exec_lo
    dd 0xbeb40081    ; 005d4: s_mov_b32 s52, 1
    dd 0xbfa10017    ; 005d8: s_cbranch_scc0 23
    dd 0x8c35ff25, 0x00018000    ; 005dc: s_or_b32 s53, s37, 0x18000
    dd 0xa9b6ff3a, 0x00006000    ; 005e4: s_add_nc_u64 s[54:55], s[58:59], 0x6000
    dd 0xbe9f0080    ; 005ec: s_mov_b32 s31, 0
    dd 0xbe9e00ff, 0x00010000    ; 005f0: s_mov_b32 s30, 0x10000
    dd 0xbe9c0082    ; 005f8: s_mov_b32 s28, 2
    dd 0xbe9a00ff, 0x00020000    ; 005fc: s_mov_b32 s26, 0x20000
    dd 0xbe990484    ; 00604: s_brev_b32 s25, 4
    dd 0xbe9800ff, 0x00200000    ; 00608: s_mov_b32 s24, 0x200000
    dd 0x8b23ff37, 0x01ffffff    ; 00610: s_and_b32 s35, s55, 0x1ffffff
    dd 0xbe9b0019    ; 00618: s_mov_b32 s27, s25
    dd 0x8c37ff23, 0x80000000    ; 0061c: s_or_b32 s55, s35, 0x80000000
    dd 0xbfcb000a    ; 00624: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c1834    ; 00628: tensor_load_to_lds s[52:55], s[24:31] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 00634: v_nop
    dd 0xbfcb0003    ; 00638: s_wait_tensorcnt 0x3
    dd 0x36ac009f    ; 0063c: v_and_b32_e32 v86, 31, v0
    dd 0x36aa008f    ; 00640: v_and_b32_e32 v85, 15, v0
    dd 0xcf212080, 0x00000090, 0x5440004a    ; 00644: v_dual_mov_b32 v74, 0 :: v_dual_bitop2_b32 v84, 16, v0 bitop3:0x40
    dd 0xca100080, 0x4b4c0080    ; 00650: v_dual_mov_b32 v75, 0 :: v_dual_mov_b32 v76, 0
    dd 0xca100080, 0x4d4e0080    ; 00658: v_dual_mov_b32 v77, 0 :: v_dual_mov_b32 v78, 0
    dd 0xca100080, 0x4f500080    ; 00660: v_dual_mov_b32 v79, 0 :: v_dual_mov_b32 v80, 0
    dd 0x85248930    ; 00668: s_lshr_b32 s36, s48, 9
    dd 0x7ea20280    ; 0066c: v_mov_b32_e32 v81, 0
    dd 0x8523864d    ; 00670: s_lshr_b32 s35, s77, 6
    dd 0x7e840280    ; 00674: v_mov_b32_e32 v66, 0
    dd 0xbe9b0084    ; 00678: s_mov_b32 s27, 4
    dd 0x7e860280    ; 0067c: v_mov_b32_e32 v67, 0
    dd 0xb01f00a0    ; 00680: s_movk_i32 s31, 0xa0
    dd 0x7e880280    ; 00684: v_mov_b32_e32 v68, 0
    dd 0xbea70080    ; 00688: s_mov_b32 s39, 0
    dd 0x7e8a0280    ; 0068c: v_mov_b32_e32 v69, 0
    dd 0xbeb40081    ; 00690: s_mov_b32 s52, 1
    dd 0x7e8c0280    ; 00694: v_mov_b32_e32 v70, 0
    dd 0xbe9e00ff, 0x00010000    ; 00698: s_mov_b32 s30, 0x10000
    dd 0x7e8e0280    ; 006a0: v_mov_b32_e32 v71, 0
    dd 0xbe9c0082    ; 006a4: s_mov_b32 s28, 2
    dd 0x7e900280    ; 006a8: v_mov_b32_e32 v72, 0
    dd 0xbe9a00ff, 0x00020000    ; 006ac: s_mov_b32 s26, 0x20000
    dd 0x7e920280    ; 006b4: v_mov_b32_e32 v73, 0
    dd 0xbe990484    ; 006b8: s_brev_b32 s25, 4
    dd 0x38a6aa41    ; 006bc: v_or_b32_e32 v83, s65, v85
    dd 0xbe9800ff, 0x00200000    ; 006c0: s_mov_b32 s24, 0x200000
    dd 0x3002ac84    ; 006c8: v_lshlrev_b32_e32 v1, 4, v86
    dd 0xbea80080    ; 006cc: s_mov_b32 s40, 0
    dd 0xbe804ec1    ; 006d0: s_barrier_signal -1
    dd 0xd60b0002, 0x0551ff53, 0x00000210    ; 006d4: v_mad_u32_u24 v2, v83, 0x210, v84
    dd 0xbeab0080    ; 006e0: s_mov_b32 s43, 0
    dd 0xd6560057, 0x04051c23    ; 006e4: v_lshl_or_b32 v87, s35, 14, v1
    dd 0x9630ff23, 0x000000a0    ; 006ec: s_mul_i32 s48, s35, 0xa0
    dd 0xd60b0058, 0x03fc3f53, 0x0003ca00    ; 006f4: v_mad_u32_u24 v88, v83, s31, 0x3ca00
    dd 0x812ac124    ; 00700: s_add_co_i32 s42, s36, -1
    dd 0x38b204ff, 0x00028000    ; 00704: v_or_b32_e32 v89, 0x28000, v2
    dd 0x8c30ff30, 0x0003de00    ; 0070c: s_or_b32 s48, s48, 0x3de00
    dd 0xbfa0000d    ; 00714: s_branch 13
    dd 0xbfcb0003    ; 00718: s_wait_tensorcnt 0x3
    dd 0xbe804ec1    ; 0071c: s_barrier_signal -1
    dd 0xbfc60000    ; 00720: s_wait_dscnt 0x0
    dd 0xcc350000, 0x02020352, 0xcc330042, 0x050a0512    ; 00724: v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[18:33], v[2:17], v[66:73], v82, v1
    dd 0x811f812b    ; 00734: s_add_co_i32 s31, s43, 1
    dd 0xbe9b002b    ; 00738: s_mov_b32 s27, s43
    dd 0xbf07851f    ; 0073c: s_cmp_lg_u32 s31, 5
    dd 0x982b801f    ; 00740: s_cselect_b32 s43, s31, 0
    dd 0xbf062428    ; 00744: s_cmp_eq_u32 s40, s36
    dd 0xbfa200eb    ; 00748: s_cbranch_scc1 235
    dd 0xbf94ffff    ; 0074c: s_barrier_wait 0xffff
    dd 0x81268428    ; 00750: s_add_co_i32 s38, s40, 4
    dd 0xbf092426    ; 00754: s_cmp_ge_u32 s38, s36
    dd 0xbfa20022    ; 00758: s_cbranch_scc1 34
    dd 0x8b1f427e    ; 0075c: s_and_b32 s31, exec_lo, s66
    dd 0xbfa10010    ; 00760: s_cbranch_scc0 16
    dd 0x8b1f7e4c    ; 00764: s_and_b32 s31, s76, exec_lo
    dd 0xbfa1001e    ; 00768: s_cbranch_scc0 30
    dd 0xb81b4200    ; 0076c: s_mulk_i32 s27, 0x4200
    dd 0x84b68926    ; 00770: s_lshl_b64 s[54:55], s[38:39], 9
    dd 0x8135291b    ; 00774: s_add_co_i32 s53, s27, s41
    dd 0xa9b63638    ; 00778: s_add_nc_u64 s[54:55], s[56:57], s[54:55]
    dd 0x8b1bff37, 0x01ffffff    ; 0077c: s_and_b32 s27, s55, 0x1ffffff
    dd 0x8c37ff1b, 0x80000000    ; 00784: s_or_b32 s55, s27, 0x80000000
    dd 0xbfcb000a    ; 0078c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0034    ; 00790: tensor_load_to_lds s[52:55], s[0:7]
    dd 0x7e000000    ; 0079c: v_nop
    dd 0xbfa00010    ; 007a0: s_branch 16
    dd 0x8b1f7e43    ; 007a4: s_and_b32 s31, s67, exec_lo
    dd 0xbfa1000e    ; 007a8: s_cbranch_scc0 14
    dd 0x841b8f1b    ; 007ac: s_lshl_b32 s27, s27, 15
    dd 0x84b68d26    ; 007b0: s_lshl_b64 s[54:55], s[38:39], 13
    dd 0x8c35251b    ; 007b4: s_or_b32 s53, s27, s37
    dd 0xa9b6363a    ; 007b8: s_add_nc_u64 s[54:55], s[58:59], s[54:55]
    dd 0xbe9b0019    ; 007bc: s_mov_b32 s27, s25
    dd 0x8b37ff37, 0x01ffffff    ; 007c0: s_and_b32 s55, s55, 0x1ffffff
    dd 0xbe9f0027    ; 007c8: s_mov_b32 s31, s39
    dd 0xbeb7129f    ; 007cc: s_bitset1_b32 s55, 31
    dd 0xbfcb000a    ; 007d0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c400000, 0x7c7c1834    ; 007d4: tensor_load_to_lds s[52:55], s[24:31] th:TH_LOAD_NT_RT
    dd 0x7e000000    ; 007e0: v_nop
    dd 0xbf88ff9b    ; 007e4: s_wait_alu depctr_vm_vsrc(6)
    dd 0xd635005b, 0x0565fe2b, 0x00004200    ; 007e8: v_mad_u32 v91, s43, 0x4200, v89
    dd 0x841b8428    ; 007f4: s_lshl_b32 s27, s40, 4
    dd 0x81288128    ; 007f8: s_add_co_i32 s40, s40, 1
    dd 0xbf88ff83    ; 007fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd656005c, 0x055d1e2b    ; 00800: v_lshl_or_b32 v92, s43, 15, v87
    dd 0x811f1b30    ; 00808: s_add_co_i32 s31, s48, s27
    dd 0xca20001f, 0x5e5cb01b    ; 0080c: v_dual_mov_b32 v94, s31 :: v_dual_add_nc_u32 v93, s27, v88
    dd 0xbf092428    ; 00814: s_cmp_ge_u32 s40, s36
    dd 0xbf880f9f    ; 00818: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x0200005b    ; 0081c: ds_load_b128 v[2:5], v91
    dd 0xdbfc0000, 0x1200005c    ; 00824: ds_load_b128 v[18:21], v92
    dd 0xd8d80000, 0x0100005d    ; 0082c: ds_load_b32 v1, v93
    dd 0xd8d80000, 0x2200005e    ; 00834: ds_load_b32 v34, v94
    dd 0xdbfc0400, 0x1a00005c    ; 0083c: ds_load_b128 v[26:29], v92 offset:1024
    dd 0xdbfc0600, 0x1e00005c    ; 00844: ds_load_b128 v[30:33], v92 offset:1536
    dd 0xdbfc0020, 0x0600005b    ; 0084c: ds_load_b128 v[6:9], v91 offset:32
    dd 0xdbfc0040, 0x0a00005b    ; 00854: ds_load_b128 v[10:13], v91 offset:64
    dd 0xdbfc0060, 0x0e00005b    ; 0085c: ds_load_b128 v[14:17], v91 offset:96
    dd 0xdbfc0200, 0x1600005c    ; 00864: ds_load_b128 v[22:25], v92 offset:512
    dd 0xbfc60006    ; 0086c: s_wait_dscnt 0x6
    dd 0xd8d80000, 0x2300005e    ; 00870: ds_load_b32 v35, v94
    dd 0xdbfc2000, 0x3200005c    ; 00878: ds_load_b128 v[50:53], v92 offset:8192
    dd 0xdbfc2600, 0x3e00005c    ; 00880: ds_load_b128 v[62:65], v92 offset:9728
    dd 0xdbfc2400, 0x3a00005c    ; 00888: ds_load_b128 v[58:61], v92 offset:9216
    dd 0xdbfc2200, 0x3600005c    ; 00890: ds_load_b128 v[54:57], v92 offset:8704
    dd 0xbfc60005    ; 00898: s_wait_dscnt 0x5
    dd 0xcc350000, 0x02020322, 0xcc33004a, 0x052a0512    ; 0089c: v_wmma_scale_f32_16x16x128_f8f6f4 v[74:81], v[18:33], v[2:17], v[74:81], v34, v1
    dd 0xbfc60004    ; 008ac: s_wait_dscnt 0x4
    dd 0xd8d80004, 0x5200005e    ; 008b0: ds_load_b32 v82, v94 offset:4
    dd 0xdbfc0e00, 0x2e00005c    ; 008b8: ds_load_b128 v[46:49], v92 offset:3584
    dd 0xdbfc0c00, 0x2a00005c    ; 008c0: ds_load_b128 v[42:45], v92 offset:3072
    dd 0xbfc60003    ; 008c8: s_wait_dscnt 0x3
    dd 0xcc350000, 0x02020323, 0xcc330042, 0x050a0532    ; 008cc: v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[50:65], v[2:17], v[66:73], v35, v1
    dd 0xbf880f9f    ; 008dc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0800, 0x2200005c    ; 008e0: ds_load_b128 v[34:37], v92 offset:2048
    dd 0xdbfc00e0, 0x1e00005b    ; 008e8: ds_load_b128 v[30:33], v91 offset:224
    dd 0xdbfc00c0, 0x1a00005b    ; 008f0: ds_load_b128 v[26:29], v91 offset:192
    dd 0xdbfc0080, 0x1200005b    ; 008f8: ds_load_b128 v[18:21], v91 offset:128
    dd 0xdbfc00a0, 0x1600005b    ; 00900: ds_load_b128 v[22:25], v91 offset:160
    dd 0xd8d80004, 0x0100005d    ; 00908: ds_load_b32 v1, v93 offset:4
    dd 0xdbfc0a00, 0x2600005c    ; 00910: ds_load_b128 v[38:41], v92 offset:2560
    dd 0xbfc60009    ; 00918: s_wait_dscnt 0x9
    dd 0xd8d80004, 0x5a00005e    ; 0091c: ds_load_b32 v90, v94 offset:4
    dd 0xdbfc2800, 0x3200005c    ; 00924: ds_load_b128 v[50:53], v92 offset:10240
    dd 0xdbfc2e00, 0x3e00005c    ; 0092c: ds_load_b128 v[62:65], v92 offset:11776
    dd 0xdbfc2c00, 0x3a00005c    ; 00934: ds_load_b128 v[58:61], v92 offset:11264
    dd 0xdbfc2a00, 0x3600005c    ; 0093c: ds_load_b128 v[54:57], v92 offset:10752
    dd 0xbfc60005    ; 00944: s_wait_dscnt 0x5
    dd 0xcc350000, 0x02020352, 0xcc33004a, 0x052a2522    ; 00948: v_wmma_scale_f32_16x16x128_f8f6f4 v[74:81], v[34:49], v[18:33], v[74:81], v82, v1
    dd 0xbfc60004    ; 00958: s_wait_dscnt 0x4
    dd 0xbf880f9f    ; 0095c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80008, 0x5200005e    ; 00960: ds_load_b32 v82, v94 offset:8
    dd 0xdbfc1600, 0x0e00005c    ; 00968: ds_load_b128 v[14:17], v92 offset:5632
    dd 0xdbfc1400, 0x0a00005c    ; 00970: ds_load_b128 v[10:13], v92 offset:5120
    dd 0xbfc60003    ; 00978: s_wait_dscnt 0x3
    dd 0xcc350000, 0x0202035a, 0xcc330042, 0x050a2532    ; 0097c: v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[50:65], v[18:33], v[66:73], v90, v1
    dd 0xdbfc1000, 0x0200005c    ; 0098c: ds_load_b128 v[2:5], v92 offset:4096
    dd 0xdbfc0160, 0x2e00005b    ; 00994: ds_load_b128 v[46:49], v91 offset:352
    dd 0xdbfc0140, 0x2a00005b    ; 0099c: ds_load_b128 v[42:45], v91 offset:320
    dd 0xdbfc0100, 0x2200005b    ; 009a4: ds_load_b128 v[34:37], v91 offset:256
    dd 0xdbfc0120, 0x2600005b    ; 009ac: ds_load_b128 v[38:41], v91 offset:288
    dd 0xbf880f9f    ; 009b4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80008, 0x0100005d    ; 009b8: ds_load_b32 v1, v93 offset:8
    dd 0xdbfc1200, 0x0600005c    ; 009c0: ds_load_b128 v[6:9], v92 offset:4608
    dd 0xbfc60009    ; 009c8: s_wait_dscnt 0x9
    dd 0xd8d80008, 0x3a00005e    ; 009cc: ds_load_b32 v58, v94 offset:8
    dd 0xdbfc3000, 0x1200005c    ; 009d4: ds_load_b128 v[18:21], v92 offset:12288
    dd 0xdbfc3600, 0x1e00005c    ; 009dc: ds_load_b128 v[30:33], v92 offset:13824
    dd 0xdbfc3400, 0x1a00005c    ; 009e4: ds_load_b128 v[26:29], v92 offset:13312
    dd 0xdbfc3200, 0x1600005c    ; 009ec: ds_load_b128 v[22:25], v92 offset:12800
    dd 0xbfc60005    ; 009f4: s_wait_dscnt 0x5
    dd 0xcc350000, 0x02020352, 0xcc33004a, 0x052a4502    ; 009f8: v_wmma_scale_f32_16x16x128_f8f6f4 v[74:81], v[2:17], v[34:49], v[74:81], v82, v1
    dd 0xbfc60004    ; 00a08: s_wait_dscnt 0x4
    dd 0xd8d8000c, 0x3b00005e    ; 00a0c: ds_load_b32 v59, v94 offset:12
    dd 0xdbfc1e00, 0x3600005c    ; 00a14: ds_load_b128 v[54:57], v92 offset:7680
    dd 0xdbfc1c00, 0x3200005c    ; 00a1c: ds_load_b128 v[50:53], v92 offset:7168
    dd 0xbfc60003    ; 00a24: s_wait_dscnt 0x3
    dd 0xcc350000, 0x0202033a, 0xcc330042, 0x050a4512    ; 00a28: v_wmma_scale_f32_16x16x128_f8f6f4 v[66:73], v[18:33], v[34:49], v[66:73], v58, v1
    dd 0xbf880f9f    ; 00a38: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1800, 0x2a00005c    ; 00a3c: ds_load_b128 v[42:45], v92 offset:6144
    dd 0xdbfc01e0, 0x0e00005b    ; 00a44: ds_load_b128 v[14:17], v91 offset:480
    dd 0xdbfc01c0, 0x0a00005b    ; 00a4c: ds_load_b128 v[10:13], v91 offset:448
    dd 0xdbfc0180, 0x0200005b    ; 00a54: ds_load_b128 v[2:5], v91 offset:384
    dd 0xdbfc01a0, 0x0600005b    ; 00a5c: ds_load_b128 v[6:9], v91 offset:416
    dd 0xd8d8000c, 0x0100005d    ; 00a64: ds_load_b32 v1, v93 offset:12
    dd 0xdbfc1a00, 0x2e00005c    ; 00a6c: ds_load_b128 v[46:49], v92 offset:6656
    dd 0xbfc60009    ; 00a74: s_wait_dscnt 0x9
    dd 0xd8d8000c, 0x5200005e    ; 00a78: ds_load_b32 v82, v94 offset:12
    dd 0xdbfc3800, 0x1200005c    ; 00a80: ds_load_b128 v[18:21], v92 offset:14336
    dd 0xdbfc3e00, 0x1e00005c    ; 00a88: ds_load_b128 v[30:33], v92 offset:15872
    dd 0xdbfc3c00, 0x1a00005c    ; 00a90: ds_load_b128 v[26:29], v92 offset:15360
    dd 0xdbfc3a00, 0x1600005c    ; 00a98: ds_load_b128 v[22:25], v92 offset:14848
    dd 0xbfc60005    ; 00aa0: s_wait_dscnt 0x5
    dd 0xcc350000, 0x0202033b, 0xcc33004a, 0x052a052a    ; 00aa4: v_wmma_scale_f32_16x16x128_f8f6f4 v[74:81], v[42:57], v[2:17], v[74:81], v59, v1
    dd 0xbfc60004    ; 00ab4: s_wait_dscnt 0x4
    dd 0xbfc60000    ; 00ab8: s_wait_dscnt 0x0
    dd 0xbfa2ff18    ; 00abc: s_cbranch_scc1 65304
    dd 0x899b2a26    ; 00ac0: s_min_u32 s27, s38, s42
    dd 0x819b281b    ; 00ac4: s_sub_co_i32 s27, s27, s40
    dd 0xbf08821b    ; 00ac8: s_cmp_gt_u32 s27, 2
    dd 0xbfa2ff12    ; 00acc: s_cbranch_scc1 65298
    dd 0xbf02811b    ; 00ad0: s_cmp_gt_i32 s27, 1
    dd 0xbfa20004    ; 00ad4: s_cbranch_scc1 4
    dd 0xbf07811b    ; 00ad8: s_cmp_lg_u32 s27, 1
    dd 0xbfa20004    ; 00adc: s_cbranch_scc1 4
    dd 0xbfcb0001    ; 00ae0: s_wait_tensorcnt 0x1
    dd 0xbfa0ff0d    ; 00ae4: s_branch 65293
    dd 0xbfcb0002    ; 00ae8: s_wait_tensorcnt 0x2
    dd 0xbfa0ff0b    ; 00aec: s_branch 65291
    dd 0xbfcb0000    ; 00af0: s_wait_tensorcnt 0x0
    dd 0xbfa0ff09    ; 00af4: s_branch 65289
    dd 0xbfcb0000    ; 00af8: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 00afc: s_barrier_signal -1
    dd 0x8b6a3f7e    ; 00b00: s_and_b32 vcc_lo, exec_lo, s63
    dd 0xbf94ffff    ; 00b04: s_barrier_wait 0xffff
    dd 0xbfa30545    ; 00b08: s_cbranch_vccz 1349
    dd 0xbf089f21    ; 00b0c: s_cmp_gt_u32 s33, 31
    dd 0x3202ac84    ; 00b10: v_lshrrev_b32_e32 v1, 4, v86
    dd 0x980780c1    ; 00b14: s_cselect_b32 s7, -1, 0
    dd 0x84038523    ; 00b18: s_lshl_b32 s3, s35, 5
    dd 0xbf078040    ; 00b1c: s_cmp_lg_u32 s64, 0
    dd 0xbfa1021c    ; 00b20: s_cbranch_scc0 540
    dd 0x8c000332    ; 00b24: s_or_b32 s0, s50, s3
    dd 0x8b01c240    ; 00b28: s_and_b32 s1, s64, -2
    dd 0xbf078201    ; 00b2c: s_cmp_lg_u32 s1, 2
    dd 0xbfa20269    ; 00b30: s_cbranch_scc1 617
    dd 0x7e000000    ; 00b34: v_nop
    dd 0x7e000000    ; 00b38: v_nop
    dd 0x7e000000    ; 00b3c: v_nop
    dd 0x3804a622    ; 00b40: v_or_b32_e32 v2, s34, v83
    dd 0x9601482f    ; 00b44: s_mul_i32 s1, s47, s72
    dd 0x7c98042e    ; 00b48: v_cmp_gt_u32_e32 vcc_lo, s46, v2
    dd 0x8c046a07    ; 00b4c: s_or_b32 s4, s7, vcc_lo
    dd 0xbe822004    ; 00b50: s_and_saveexec_b32 s2, s4
    dd 0xbfa501ec    ; 00b54: s_cbranch_execz 492
    dd 0xbf068340    ; 00b58: s_cmp_eq_u32 s64, 3
    dd 0x7e243a80    ; 00b5c: v_mov_b64_e32 v[18:19], 0
    dd 0x980480c1    ; 00b60: s_cselect_b32 s4, -1, 0
    dd 0xbf078340    ; 00b64: s_cmp_lg_u32 s64, 3
    dd 0xbfa2000a    ; 00b68: s_cbranch_scc1 10
    dd 0x7e060280    ; 00b6c: v_mov_b32_e32 v3, 0
    dd 0xd6520004, 0x01290502    ; 00b70: v_lshl_add_u64 v[4:5], v[2:3], 2, s[74:75]
    dd 0xbf880f9f    ; 00b78: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000002, 0x00000004    ; 00b7c: global_load_b32 v2, v[4:5], off
    dd 0xbfc00000    ; 00b88: s_wait_loadcnt 0x0
    dd 0x3e040488    ; 00b8c: v_lshlrev_b64_e32 v[2:3], 8, v[2:3]
    dd 0x50240446    ; 00b90: v_add_nc_u64_e32 v[18:19], s[70:71], v[2:3]
    dd 0xd6100002, 0x0205214a    ; 00b94: v_bfe_u32 v2, v74, 16, 1
    dd 0xd6100003, 0x02052142    ; 00b9c: v_bfe_u32 v3, v66, 16, 1
    dd 0xbf88ff83    ; 00ba4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6100004, 0x0205214b    ; 00ba8: v_bfe_u32 v4, v75, 16, 1
    dd 0xd6100005, 0x02052143    ; 00bb0: v_bfe_u32 v5, v67, 16, 1
    dd 0xd6100006, 0x0205214c    ; 00bb8: v_bfe_u32 v6, v76, 16, 1
    dd 0xd6100007, 0x02052144    ; 00bc0: v_bfe_u32 v7, v68, 16, 1
    dd 0xd6100008, 0x0205214d    ; 00bc8: v_bfe_u32 v8, v77, 16, 1
    dd 0xd6100009, 0x02052145    ; 00bd0: v_bfe_u32 v9, v69, 16, 1
    dd 0xd610000a, 0x0205214e    ; 00bd8: v_bfe_u32 v10, v78, 16, 1
    dd 0xd610000b, 0x02052146    ; 00be0: v_bfe_u32 v11, v70, 16, 1
    dd 0xd610000c, 0x0205214f    ; 00be8: v_bfe_u32 v12, v79, 16, 1
    dd 0xd610000d, 0x02052147    ; 00bf0: v_bfe_u32 v13, v71, 16, 1
    dd 0xd610000e, 0x02052150    ; 00bf8: v_bfe_u32 v14, v80, 16, 1
    dd 0xd610000f, 0x02052148    ; 00c00: v_bfe_u32 v15, v72, 16, 1
    dd 0xd6100010, 0x02052151    ; 00c08: v_bfe_u32 v16, v81, 16, 1
    dd 0xd6100011, 0x02052149    ; 00c10: v_bfe_u32 v17, v73, 16, 1
    dd 0xd6550002, 0x03fe054a, 0x00007fff    ; 00c18: v_add3_u32 v2, v74, v2, 0x7fff
    dd 0xd6550003, 0x03fe0742, 0x00007fff    ; 00c24: v_add3_u32 v3, v66, v3, 0x7fff
    dd 0xd6550004, 0x03fe094b, 0x00007fff    ; 00c30: v_add3_u32 v4, v75, v4, 0x7fff
    dd 0xd6550005, 0x03fe0b43, 0x00007fff    ; 00c3c: v_add3_u32 v5, v67, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d4c, 0x00007fff    ; 00c48: v_add3_u32 v6, v76, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f44, 0x00007fff    ; 00c54: v_add3_u32 v7, v68, v7, 0x7fff
    dd 0xd6550008, 0x03fe114d, 0x00007fff    ; 00c60: v_add3_u32 v8, v77, v8, 0x7fff
    dd 0xd6550009, 0x03fe1345, 0x00007fff    ; 00c6c: v_add3_u32 v9, v69, v9, 0x7fff
    dd 0xd6550014, 0x03fe154e, 0x00007fff    ; 00c78: v_add3_u32 v20, v78, v10, 0x7fff
    dd 0xd6550015, 0x03fe1746, 0x00007fff    ; 00c84: v_add3_u32 v21, v70, v11, 0x7fff
    dd 0xd6550016, 0x03fe194f, 0x00007fff    ; 00c90: v_add3_u32 v22, v79, v12, 0x7fff
    dd 0xd6550017, 0x03fe1b47, 0x00007fff    ; 00c9c: v_add3_u32 v23, v71, v13, 0x7fff
    dd 0xd6550018, 0x03fe1d50, 0x00007fff    ; 00ca8: v_add3_u32 v24, v80, v14, 0x7fff
    dd 0xd6550019, 0x03fe1f48, 0x00007fff    ; 00cb4: v_add3_u32 v25, v72, v15, 0x7fff
    dd 0xd655001a, 0x03fe2151, 0x00007fff    ; 00cc0: v_add3_u32 v26, v81, v16, 0x7fff
    dd 0xd655001b, 0x03fe2349, 0x00007fff    ; 00ccc: v_add3_u32 v27, v73, v17, 0x7fff
    dd 0x361404ff, 0xffff0000    ; 00cd8: v_and_b32_e32 v10, 0xffff0000, v2
    dd 0x360406ff, 0xffff0000    ; 00ce0: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x361608ff, 0xffff0000    ; 00ce8: v_and_b32_e32 v11, 0xffff0000, v4
    dd 0x36060aff, 0xffff0000    ; 00cf0: v_and_b32_e32 v3, 0xffff0000, v5
    dd 0x36180cff, 0xffff0000    ; 00cf8: v_and_b32_e32 v12, 0xffff0000, v6
    dd 0x36080eff, 0xffff0000    ; 00d00: v_and_b32_e32 v4, 0xffff0000, v7
    dd 0x361a10ff, 0xffff0000    ; 00d08: v_and_b32_e32 v13, 0xffff0000, v8
    dd 0x360a12ff, 0xffff0000    ; 00d10: v_and_b32_e32 v5, 0xffff0000, v9
    dd 0x361c28ff, 0xffff0000    ; 00d18: v_and_b32_e32 v14, 0xffff0000, v20
    dd 0x360c2aff, 0xffff0000    ; 00d20: v_and_b32_e32 v6, 0xffff0000, v21
    dd 0x361e2cff, 0xffff0000    ; 00d28: v_and_b32_e32 v15, 0xffff0000, v22
    dd 0x360e2eff, 0xffff0000    ; 00d30: v_and_b32_e32 v7, 0xffff0000, v23
    dd 0x362030ff, 0xffff0000    ; 00d38: v_and_b32_e32 v16, 0xffff0000, v24
    dd 0x361032ff, 0xffff0000    ; 00d40: v_and_b32_e32 v8, 0xffff0000, v25
    dd 0x362234ff, 0xffff0000    ; 00d48: v_and_b32_e32 v17, 0xffff0000, v26
    dd 0x361236ff, 0xffff0000    ; 00d50: v_and_b32_e32 v9, 0xffff0000, v27
    dd 0x8b047e04    ; 00d58: s_and_b32 s4, s4, exec_lo
    dd 0xbfa100e0    ; 00d5c: s_cbranch_scc0 224
    dd 0x81000001    ; 00d60: s_add_co_i32 s0, s1, s0
    dd 0x9300ff00, 0x00040005    ; 00d64: s_bfe_u32 s0, s0, 0x40005
    dd 0xbf0a8e00    ; 00d6c: s_cmp_lt_u32 s0, 14
    dd 0xbfa200db    ; 00d70: s_cbranch_scc1 219
    dd 0xca220080, 0x19140282    ; 00d74: v_dual_mov_b32 v25, 0 :: v_dual_lshlrev_b32 v20, 2, v1
    dd 0x84008400    ; 00d7c: s_lshl_b32 s0, s0, 4
    dd 0x8104ff00, 0x7fffff20    ; 00d80: s_add_co_i32 s4, s0, 0x7fffff20
    dd 0x8100ff00, 0x7fffff28    ; 00d88: s_add_co_i32 s0, s0, 0x7fffff28
    dd 0x382a2804    ; 00d90: v_or_b32_e32 v21, s4, v20
    dd 0xcf452081, 0x00150000, 0x1a541418    ; 00d94: v_dual_lshlrev_b32 v24, 1, v21 :: v_dual_bitop2_b32 v26, s0, v20 bitop3:0x54
    dd 0xd6520014, 0x04490518    ; 00da0: v_lshl_add_u64 v[20:21], v[24:25], 2, v[18:19]
    dd 0xca2c0118, 0x1616309f    ; 00da8: v_dual_mov_b32 v22, v24 :: v_dual_ashrrev_i32 v23, 31, v24
    dd 0x30303481    ; 00db0: v_lshlrev_b32_e32 v24, 1, v26
    dd 0xbf880f9f    ; 00db4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x0000001f, 0x00000014    ; 00db8: global_load_b32 v31, v[20:21], off
    dd 0xd652001a, 0x04490516    ; 00dc4: v_lshl_add_u64 v[26:27], v[22:23], 2, v[18:19]
    dd 0xd6520024, 0x04490518    ; 00dcc: v_lshl_add_u64 v[36:37], v[24:25], 2, v[18:19]
    dd 0x3432309f    ; 00dd4: v_ashrrev_i32_e32 v25, 31, v24
    dd 0xbf882f9f    ; 00dd8: s_wait_alu depctr_va_vdst(2)
    dd 0xee05807c, 0x0000001c, 0x0000141a    ; 00ddc: global_load_b96 v[28:30], v[26:27], off offset:20
    dd 0xbf88ff87    ; 00de8: s_wait_alu depctr_vm_vsrc(1)
    dd 0xee05c07c, 0x00000014, 0x0000041a    ; 00dec: global_load_b128 v[20:23], v[26:27], off offset:4
    dd 0xd6520012, 0x04490518    ; 00df8: v_lshl_add_u64 v[18:19], v[24:25], 2, v[18:19]
    dd 0xbf882f9f    ; 00e00: s_wait_alu depctr_va_vdst(2)
    dd 0xee05007c, 0x00000023, 0x00000024    ; 00e04: global_load_b32 v35, v[36:37], off
    dd 0xbf880f9f    ; 00e10: s_wait_alu depctr_va_vdst(0)
    dd 0xee05807c, 0x00000020, 0x00001412    ; 00e14: global_load_b96 v[32:34], v[18:19], off offset:20
    dd 0xbf88ff8b    ; 00e20: s_wait_alu depctr_vm_vsrc(2)
    dd 0xee05c07c, 0x00000018, 0x00000412    ; 00e24: global_load_b128 v[24:27], v[18:19], off offset:4
    dd 0xbfc00005    ; 00e30: s_wait_loadcnt 0x5
    dd 0xbfc50000    ; 00e34: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 00e38: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc8c6151f, 0x1212171f    ; 00e3c: v_dual_mul_f32 v18, v31, v10 :: v_dual_mul_f32 v19, v31, v11
    dd 0xbfc00004    ; 00e44: s_wait_loadcnt 0x4
    dd 0x103e1f1c    ; 00e48: v_mul_f32_e32 v31, v28, v15
    dd 0xbfc00003    ; 00e4c: s_wait_loadcnt 0x3
    dd 0xc8c61714, 0x0b0a1514    ; 00e50: v_dual_mul_f32 v11, v20, v11 :: v_dual_mul_f32 v10, v20, v10
    dd 0xbfc00002    ; 00e58: s_wait_loadcnt 0x2
    dd 0xc8c60523, 0x14220723    ; 00e5c: v_dual_mul_f32 v20, v35, v2 :: v_dual_mul_f32 v35, v35, v3
    dd 0xc8c61915, 0x24241b16    ; 00e64: v_dual_mul_f32 v36, v21, v12 :: v_dual_mul_f32 v37, v22, v13
    dd 0xc8c61916, 0x0c0c1b15    ; 00e6c: v_dual_mul_f32 v12, v22, v12 :: v_dual_mul_f32 v13, v21, v13
    dd 0xc8c61d17, 0x150e1d1c    ; 00e74: v_dual_mul_f32 v21, v23, v14 :: v_dual_mul_f32 v14, v28, v14
    dd 0xc8c61f17, 0x0f16211d    ; 00e7c: v_dual_mul_f32 v15, v23, v15 :: v_dual_mul_f32 v22, v29, v16
    dd 0xc8c6231e, 0x1710211e    ; 00e84: v_dual_mul_f32 v23, v30, v17 :: v_dual_mul_f32 v16, v30, v16
    dd 0xcf0c511d, 0x00110112, 0x0b000b11    ; 00e8c: v_dual_mul_f32 v17, v29, v17 :: v_dual_sub_f32 v11, v18, v11
    dd 0xbfc00000    ; 00e98: s_wait_loadcnt 0x0
    dd 0xc9061513, 0x0a020718    ; 00e9c: v_dual_add_f32 v10, v19, v10 :: v_dual_mul_f32 v3, v24, v3
    dd 0x10040518    ; 00ea4: v_mul_f32_e32 v2, v24, v2
    dd 0xcf144124, 0x0025010d, 0x0c000c12    ; 00ea8: v_dual_sub_f32 v18, v36, v37 :: v_dual_add_f32 v12, v13, v12
    dd 0xcf0c3119, 0x0004011a, 0x1300050d    ; 00eb4: v_dual_mul_f32 v13, v25, v4 :: v_dual_mul_f32 v19, v26, v5
    dd 0xc8c6091a, 0x04040b19    ; 00ec0: v_dual_mul_f32 v4, v26, v4 :: v_dual_mul_f32 v5, v25, v5
    dd 0xc9483f15, 0x150e1d0f    ; 00ec8: v_dual_sub_f32 v21, v21, v31 :: v_dual_add_f32 v14, v15, v14
    dd 0xc8c60d1b, 0x0f180f20    ; 00ed0: v_dual_mul_f32 v15, v27, v6 :: v_dual_mul_f32 v24, v32, v7
    dd 0xc8c60d20, 0x06060f1b    ; 00ed8: v_dual_mul_f32 v6, v32, v6 :: v_dual_mul_f32 v7, v27, v7
    dd 0xcf144116, 0x00170111, 0x10001016    ; 00ee0: v_dual_sub_f32 v22, v22, v23 :: v_dual_add_f32 v16, v17, v16
    dd 0xcf0c3121, 0x00080122, 0x17000911    ; 00eec: v_dual_mul_f32 v17, v33, v8 :: v_dual_mul_f32 v23, v34, v9
    dd 0xc8c61122, 0x08081321    ; 00ef8: v_dual_mul_f32 v8, v34, v8 :: v_dual_mul_f32 v9, v33, v9
    dd 0xd6100019, 0x0205210b    ; 00f00: v_bfe_u32 v25, v11, 16, 1
    dd 0xd610001a, 0x0205210a    ; 00f08: v_bfe_u32 v26, v10, 16, 1
    dd 0xc9480714, 0x03020523    ; 00f10: v_dual_sub_f32 v3, v20, v3 :: v_dual_add_f32 v2, v35, v2
    dd 0xd6100014, 0x02052112    ; 00f18: v_bfe_u32 v20, v18, 16, 1
    dd 0xd610001b, 0x0205210c    ; 00f20: v_bfe_u32 v27, v12, 16, 1
    dd 0x0826270d    ; 00f28: v_sub_f32_e32 v19, v13, v19
    dd 0x06080905    ; 00f2c: v_add_f32_e32 v4, v5, v4
    dd 0xd6100005, 0x02052115    ; 00f30: v_bfe_u32 v5, v21, 16, 1
    dd 0xd610000d, 0x0205210e    ; 00f38: v_bfe_u32 v13, v14, 16, 1
    dd 0x0830310f    ; 00f40: v_sub_f32_e32 v24, v15, v24
    dd 0x060c0d07    ; 00f44: v_add_f32_e32 v6, v7, v6
    dd 0xd6100007, 0x02052116    ; 00f48: v_bfe_u32 v7, v22, 16, 1
    dd 0xd610000f, 0x02052110    ; 00f50: v_bfe_u32 v15, v16, 16, 1
    dd 0x082e2f11    ; 00f58: v_sub_f32_e32 v23, v17, v23
    dd 0x06101109    ; 00f5c: v_add_f32_e32 v8, v9, v8
    dd 0xd6550009, 0x03fe330b, 0x00007fff    ; 00f60: v_add3_u32 v9, v11, v25, 0x7fff
    dd 0xd655000b, 0x03fe350a, 0x00007fff    ; 00f6c: v_add3_u32 v11, v10, v26, 0x7fff
    dd 0xd6100011, 0x02052103    ; 00f78: v_bfe_u32 v17, v3, 16, 1
    dd 0xd6100019, 0x02052102    ; 00f80: v_bfe_u32 v25, v2, 16, 1
    dd 0xd6550012, 0x03fe2912, 0x00007fff    ; 00f88: v_add3_u32 v18, v18, v20, 0x7fff
    dd 0xd6550014, 0x03fe370c, 0x00007fff    ; 00f94: v_add3_u32 v20, v12, v27, 0x7fff
    dd 0xd610001a, 0x02052113    ; 00fa0: v_bfe_u32 v26, v19, 16, 1
    dd 0xd610001b, 0x02052104    ; 00fa8: v_bfe_u32 v27, v4, 16, 1
    dd 0xd6550005, 0x03fe0b15, 0x00007fff    ; 00fb0: v_add3_u32 v5, v21, v5, 0x7fff
    dd 0xd6550015, 0x03fe1b0e, 0x00007fff    ; 00fbc: v_add3_u32 v21, v14, v13, 0x7fff
    dd 0xd610001c, 0x02052118    ; 00fc8: v_bfe_u32 v28, v24, 16, 1
    dd 0xd610001d, 0x02052106    ; 00fd0: v_bfe_u32 v29, v6, 16, 1
    dd 0xd6550007, 0x03fe0f16, 0x00007fff    ; 00fd8: v_add3_u32 v7, v22, v7, 0x7fff
    dd 0xd6550016, 0x03fe1f10, 0x00007fff    ; 00fe4: v_add3_u32 v22, v16, v15, 0x7fff
    dd 0xd610001e, 0x02052117    ; 00ff0: v_bfe_u32 v30, v23, 16, 1
    dd 0xd610001f, 0x02052108    ; 00ff8: v_bfe_u32 v31, v8, 16, 1
    dd 0x361412ff, 0xffff0000    ; 01000: v_and_b32_e32 v10, 0xffff0000, v9
    dd 0x361616ff, 0xffff0000    ; 01008: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0xd6550003, 0x03fe2303, 0x00007fff    ; 01010: v_add3_u32 v3, v3, v17, 0x7fff
    dd 0xd6550009, 0x03fe3302, 0x00007fff    ; 0101c: v_add3_u32 v9, v2, v25, 0x7fff
    dd 0x361824ff, 0xffff0000    ; 01028: v_and_b32_e32 v12, 0xffff0000, v18
    dd 0x361a28ff, 0xffff0000    ; 01030: v_and_b32_e32 v13, 0xffff0000, v20
    dd 0xd6550012, 0x03fe3513, 0x00007fff    ; 01038: v_add3_u32 v18, v19, v26, 0x7fff
    dd 0xd6550013, 0x03fe3704, 0x00007fff    ; 01044: v_add3_u32 v19, v4, v27, 0x7fff
    dd 0x361c0aff, 0xffff0000    ; 01050: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x361e2aff, 0xffff0000    ; 01058: v_and_b32_e32 v15, 0xffff0000, v21
    dd 0xd6550014, 0x03fe3918, 0x00007fff    ; 01060: v_add3_u32 v20, v24, v28, 0x7fff
    dd 0xd6550015, 0x03fe3b06, 0x00007fff    ; 0106c: v_add3_u32 v21, v6, v29, 0x7fff
    dd 0x36200eff, 0xffff0000    ; 01078: v_and_b32_e32 v16, 0xffff0000, v7
    dd 0x36222cff, 0xffff0000    ; 01080: v_and_b32_e32 v17, 0xffff0000, v22
    dd 0xd6550016, 0x03fe3d17, 0x00007fff    ; 01088: v_add3_u32 v22, v23, v30, 0x7fff
    dd 0xd6550017, 0x03fe3f08, 0x00007fff    ; 01094: v_add3_u32 v23, v8, v31, 0x7fff
    dd 0x360406ff, 0xffff0000    ; 010a0: v_and_b32_e32 v2, 0xffff0000, v3
    dd 0x360612ff, 0xffff0000    ; 010a8: v_and_b32_e32 v3, 0xffff0000, v9
    dd 0x360824ff, 0xffff0000    ; 010b0: v_and_b32_e32 v4, 0xffff0000, v18
    dd 0x360a26ff, 0xffff0000    ; 010b8: v_and_b32_e32 v5, 0xffff0000, v19
    dd 0x360c28ff, 0xffff0000    ; 010c0: v_and_b32_e32 v6, 0xffff0000, v20
    dd 0x360e2aff, 0xffff0000    ; 010c8: v_and_b32_e32 v7, 0xffff0000, v21
    dd 0x36102cff, 0xffff0000    ; 010d0: v_and_b32_e32 v8, 0xffff0000, v22
    dd 0x36122eff, 0xffff0000    ; 010d8: v_and_b32_e32 v9, 0xffff0000, v23
    dd 0x1624a6ff, 0x00000050    ; 010e0: v_mul_u32_u24_e32 v18, 0x50, v83
    dd 0xd62a0514, 0x0409010a    ; 010e8: v_max3_num_f32 v20, |v10|, 0, |v2|
    dd 0x7f263880    ; 010f0: v_mov_b16_e32 v19.h, 0
    dd 0x302a0283    ; 010f4: v_lshlrev_b32_e32 v21, 3, v1
    dd 0x7c940280    ; 010f8: v_cmp_eq_u32_e32 vcc_lo, 0, v1
    dd 0xbe8000ff, 0xc3e00000    ; 010fc: s_mov_b32 s0, 0xc3e00000
    dd 0xd62a0601, 0x040e1714    ; 01104: v_max3_num_f32 v1, v20, |v11|, |v3|
    dd 0xd6550016, 0x04562403    ; 0110c: v_add3_u32 v22, s3, v18, v21
    dd 0xd6440014, 0x03fe2713, 0x07060302    ; 01114: v_perm_b32 v20, v19, v19, 0x7060302
    dd 0xd62a0601, 0x04121901    ; 01120: v_max3_num_f32 v1, v1, |v12|, |v4|
    dd 0xd6440015, 0x03fe2713, 0x07060302    ; 01128: v_perm_b32 v21, v19, v19, 0x7060302
    dd 0xd6440012, 0x03fe2713, 0x07060302    ; 01134: v_perm_b32 v18, v19, v19, 0x7060302
    dd 0x7e263993    ; 01140: v_mov_b16_e32 v19.l, v19.h
    dd 0xd62a0601, 0x04161b01    ; 01144: v_max3_num_f32 v1, v1, |v13|, |v5|
    dd 0xd62a0601, 0x041a1d01    ; 0114c: v_max3_num_f32 v1, v1, |v14|, |v6|
    dd 0xd62a0601, 0x041e1f01    ; 01154: v_max3_num_f32 v1, v1, |v15|, |v7|
    dd 0xd62a0601, 0x04222101    ; 0115c: v_max3_num_f32 v1, v1, |v16|, |v8|
    dd 0xd62a0601, 0x04262301    ; 01164: v_max3_num_f32 v1, v1, |v17|, |v9|
    dd 0xd6730017, 0x02812101    ; 0116c: v_permlane_xor_b32 v23, v1, 16, 32
    dd 0xd62a0001, 0x03fe2f01, 0x38d1b717    ; 01174: v_max3_num_f32 v1, v1, v23, 0x38d1b717
    dd 0x100202ff, 0x3b124925    ; 01180: v_mul_f32_e32 v1, 0x3b124925, v1
    dd 0x4a0202ff, 0x007fffff    ; 01188: v_add_nc_u32_e32 v1, 0x7fffff, v1
    dd 0x362e02ff, 0xff800000    ; 01190: v_and_b32_e32 v23, 0xff800000, v1
    dd 0x4c2e2eff, 0x7f000000    ; 01198: v_sub_nc_u32_e32 v23, 0x7f000000, v23
    dd 0xc8c62f0a, 0x0a0a2f0b    ; 011a0: v_dual_mul_f32 v10, v10, v23 :: v_dual_mul_f32 v11, v11, v23
    dd 0xc8c62f0c, 0x0c0c2f0d    ; 011a8: v_dual_mul_f32 v12, v12, v23 :: v_dual_mul_f32 v13, v13, v23
    dd 0xc8c62f0e, 0x0e0e2f0f    ; 011b0: v_dual_mul_f32 v14, v14, v23 :: v_dual_mul_f32 v15, v15, v23
    dd 0xc8c62f10, 0x10102f11    ; 011b8: v_dual_mul_f32 v16, v16, v23 :: v_dual_mul_f32 v17, v17, v23
    dd 0xc8c62f02, 0x02022f03    ; 011c0: v_dual_mul_f32 v2, v2, v23 :: v_dual_mul_f32 v3, v3, v23
    dd 0xc8c62f04, 0x04042f05    ; 011c8: v_dual_mul_f32 v4, v4, v23 :: v_dual_mul_f32 v5, v5, v23
    dd 0xc8c62f06, 0x06062f07    ; 011d0: v_dual_mul_f32 v6, v6, v23 :: v_dual_mul_f32 v7, v7, v23
    dd 0xc8c62f08, 0x08082f09    ; 011d8: v_dual_mul_f32 v8, v8, v23 :: v_dual_mul_f32 v9, v9, v23
    dd 0xd631000a, 0x03fc010a, 0x43e00000    ; 011e0: v_med3_num_f32 v10, v10, s0, 0x43e00000
    dd 0xd631000b, 0x03fc010b, 0x43e00000    ; 011ec: v_med3_num_f32 v11, v11, s0, 0x43e00000
    dd 0xd631000c, 0x03fc010c, 0x43e00000    ; 011f8: v_med3_num_f32 v12, v12, s0, 0x43e00000
    dd 0xd631000d, 0x03fc010d, 0x43e00000    ; 01204: v_med3_num_f32 v13, v13, s0, 0x43e00000
    dd 0xd631000e, 0x03fc010e, 0x43e00000    ; 01210: v_med3_num_f32 v14, v14, s0, 0x43e00000
    dd 0xd631000f, 0x03fc010f, 0x43e00000    ; 0121c: v_med3_num_f32 v15, v15, s0, 0x43e00000
    dd 0xd6310010, 0x03fc0110, 0x43e00000    ; 01228: v_med3_num_f32 v16, v16, s0, 0x43e00000
    dd 0xd6310011, 0x03fc0111, 0x43e00000    ; 01234: v_med3_num_f32 v17, v17, s0, 0x43e00000
    dd 0xd6310002, 0x03fc0102, 0x43e00000    ; 01240: v_med3_num_f32 v2, v2, s0, 0x43e00000
    dd 0xd6310003, 0x03fc0103, 0x43e00000    ; 0124c: v_med3_num_f32 v3, v3, s0, 0x43e00000
    dd 0xd6310004, 0x03fc0104, 0x43e00000    ; 01258: v_med3_num_f32 v4, v4, s0, 0x43e00000
    dd 0xd6310005, 0x03fc0105, 0x43e00000    ; 01264: v_med3_num_f32 v5, v5, s0, 0x43e00000
    dd 0xd6310006, 0x03fc0106, 0x43e00000    ; 01270: v_med3_num_f32 v6, v6, s0, 0x43e00000
    dd 0xd6310007, 0x03fc0107, 0x43e00000    ; 0127c: v_med3_num_f32 v7, v7, s0, 0x43e00000
    dd 0xd6310008, 0x03fc0108, 0x43e00000    ; 01288: v_med3_num_f32 v8, v8, s0, 0x43e00000
    dd 0xd6310009, 0x03fc0109, 0x43e00000    ; 01294: v_med3_num_f32 v9, v9, s0, 0x43e00000
    dd 0xd7690014, 0x0202170a    ; 012a0: v_cvt_pk_fp8_f32 v20.l, v10, v11
    dd 0xd7694014, 0x02021b0c    ; 012a8: v_cvt_pk_fp8_f32 v20.h, v12, v13 op_sel:[0,0,1]
    dd 0xd7690015, 0x02021f0e    ; 012b0: v_cvt_pk_fp8_f32 v21.l, v14, v15
    dd 0xd7694015, 0x02022310    ; 012b8: v_cvt_pk_fp8_f32 v21.h, v16, v17 op_sel:[0,0,1]
    dd 0xd7690012, 0x02020702    ; 012c0: v_cvt_pk_fp8_f32 v18.l, v2, v3
    dd 0xd7694012, 0x02020b04    ; 012c8: v_cvt_pk_fp8_f32 v18.h, v4, v5 op_sel:[0,0,1]
    dd 0xd7690013, 0x02020f06    ; 012d0: v_cvt_pk_fp8_f32 v19.l, v6, v7
    dd 0xd7694013, 0x02021308    ; 012d8: v_cvt_pk_fp8_f32 v19.h, v8, v9 op_sel:[0,0,1]
    dd 0xbf880f9f    ; 012e0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9380200, 0x00121416    ; 012e4: ds_store_2addr_b64 v22, v[20:21], v[18:19] offset1:2
    dd 0x8b7e6a7e    ; 012ec: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0x32020297    ; 012f0: v_lshrrev_b32_e32 v1, 23, v1
    dd 0xd6560002, 0x008d0353    ; 012f4: v_lshl_or_b32 v2, v83, 1, s35
    dd 0xbf880f9f    ; 012fc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8780a00, 0x00000102    ; 01300: ds_store_b8 v2, v1 offset:2560
    dd 0x8c7e027e    ; 01308: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 0130c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01310: s_barrier_signal -1
    dd 0x81003201    ; 01314: s_add_co_i32 s0, s1, s50
    dd 0xbe810080    ; 01318: s_mov_b32 s1, 0
    dd 0xbf88ff83    ; 0131c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32020082    ; 01320: v_lshrrev_b32_e32 v1, 2, v0
    dd 0xa9820014    ; 01324: s_add_nc_u64 s[2:3], s[20:21], s[0:1]
    dd 0x30040084    ; 01328: v_lshlrev_b32_e32 v2, 4, v0
    dd 0x85008500    ; 0132c: s_lshr_b32 s0, s0, 5
    dd 0x7e0a0280    ; 01330: v_mov_b32_e32 v5, 0
    dd 0x8b047e07    ; 01334: s_and_b32 s4, s7, exec_lo
    dd 0xa9800016    ; 01338: s_add_nc_u64 s[0:1], s[22:23], s[0:1]
    dd 0x360804b0    ; 0133c: v_and_b32_e32 v4, 48, v2
    dd 0x50040802    ; 01340: v_add_nc_u64_e32 v[2:3], s[2:3], v[4:5]
    dd 0xbf94ffff    ; 01344: s_barrier_wait 0xffff
    dd 0xbfa101d1    ; 01348: s_cbranch_scc0 465
    dd 0xd60b0004, 0x0411ff01, 0x00000050    ; 0134c: v_mad_u32_u24 v4, v1, 0x50, v4
    dd 0x4a020222    ; 01358: v_add_nc_u32_e32 v1, s34, v1
    dd 0x8b027e3e    ; 0135c: s_and_b32 s2, s62, exec_lo
    dd 0xbf880f9f    ; 01360: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x04000004    ; 01364: ds_load_b128 v[4:7], v4
    dd 0xd6fa0002, 0x040a0244    ; 0136c: v_mad_nc_u64_u32 v[2:3], s68, v1, v[2:3]
    dd 0xbfc60000    ; 01374: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01378: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x02000000, 0x00000002    ; 0137c: global_store_b128 v[2:3], v[4:7], off
    dd 0xbfa10325    ; 01388: s_cbranch_scc0 805
    dd 0x4a020022    ; 0138c: v_add_nc_u32_e32 v1, s34, v0
    dd 0xbfa001d7    ; 01390: s_branch 471
    dd 0xbf068033    ; 01394: s_cmp_eq_u32 s51, 0
    dd 0xbfa201e2    ; 01398: s_cbranch_scc1 482
    dd 0xb8410090    ; 0139c: s_mulk_i32 s65, 0x90
    dd 0x84028623    ; 013a0: s_lshl_b32 s2, s35, 6
    dd 0xaa80483c    ; 013a4: s_mul_u64 s[0:1], s[60:61], s[72:73]
    dd 0xbeb30080    ; 013a8: s_mov_b32 s51, 0
    dd 0x1602aaff, 0x00000090    ; 013ac: v_mul_u32_u24_e32 v1, 0x90, v85
    dd 0x8b6a077e    ; 013b4: s_and_b32 vcc_lo, exec_lo, s7
    dd 0x7e000000    ; 013b8: v_nop
    dd 0x7e000000    ; 013bc: v_nop
    dd 0x32080083    ; 013c0: v_lshrrev_b32_e32 v4, 3, v0
    dd 0x81044102    ; 013c4: s_add_co_i32 s4, s2, s65
    dd 0x36000087    ; 013c8: v_and_b32_e32 v0, 7, v0
    dd 0x84808100    ; 013cc: s_lshl_b64 s[0:1], s[0:1], 1
    dd 0x7e060280    ; 013d0: v_mov_b32_e32 v3, 0
    dd 0x84828132    ; 013d4: s_lshl_b64 s[2:3], s[50:51], 1
    dd 0xd6550005, 0x05520204    ; 013d8: v_add3_u32 v5, s4, v1, v84
    dd 0xa980002c    ; 013e0: s_add_nc_u64 s[0:1], s[44:45], s[0:1]
    dd 0x30040084    ; 013e4: v_lshlrev_b32_e32 v2, 4, v0
    dd 0xa9800200    ; 013e8: s_add_nc_u64 s[0:1], s[0:1], s[2:3]
    dd 0xbf880f9f    ; 013ec: s_wait_alu depctr_va_vdst(0)
    dd 0xd76d0006, 0x0202974a    ; 013f0: v_cvt_pk_bf16_f32 v6, v74, v75
    dd 0xd76d0007, 0x02029b4c    ; 013f8: v_cvt_pk_bf16_f32 v7, v76, v77
    dd 0xd76d0008, 0x02029f4e    ; 01400: v_cvt_pk_bf16_f32 v8, v78, v79
    dd 0x50000400    ; 01408: v_add_nc_u64_e32 v[0:1], s[0:1], v[2:3]
    dd 0xd76d0009, 0x0202a350    ; 0140c: v_cvt_pk_bf16_f32 v9, v80, v81
    dd 0xdb7c0000, 0x00000605    ; 01414: ds_store_b128 v5, v[6:9]
    dd 0xbf88ff83    ; 0141c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd76d0006, 0x02028742    ; 01420: v_cvt_pk_bf16_f32 v6, v66, v67
    dd 0xd76d0007, 0x02028b44    ; 01428: v_cvt_pk_bf16_f32 v7, v68, v69
    dd 0xd76d0008, 0x02028f46    ; 01430: v_cvt_pk_bf16_f32 v8, v70, v71
    dd 0xd76d0009, 0x02029348    ; 01438: v_cvt_pk_bf16_f32 v9, v72, v73
    dd 0xdb7c0020, 0x00000605    ; 01440: ds_store_b128 v5, v[6:9] offset:32
    dd 0xbfc60000    ; 01448: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0144c: s_barrier_signal -1
    dd 0xbf94ffff    ; 01450: s_barrier_wait 0xffff
    dd 0xbfa3020f    ; 01454: s_cbranch_vccz 527
    dd 0xbf88ff83    ; 01458: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b0006, 0x0409ff04, 0x00000090    ; 0145c: v_mad_u32_u24 v6, v4, 0x90, v2
    dd 0x4a180822    ; 01468: v_add_nc_u32_e32 v12, s34, v4
    dd 0xbf880f9f    ; 0146c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x02000006    ; 01470: ds_load_b128 v[2:5], v6
    dd 0xd6fa000a, 0x02021831    ; 01478: v_mad_nc_u64_u32 v[10:11], s49, v12, 0
    dd 0xbf88ff83    ; 01480: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc0900, 0x06000006    ; 01484: ds_load_b128 v[6:9], v6 offset:2304
    dd 0x4a181890    ; 0148c: v_add_nc_u32_e32 v12, 16, v12
    dd 0xd6fa000c, 0x02021831    ; 01490: v_mad_nc_u64_u32 v[12:13], s49, v12, 0
    dd 0xd652000a, 0x0401030a    ; 01498: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xd6520000, 0x0401030c    ; 014a0: v_lshl_add_u64 v[0:1], v[12:13], 1, v[0:1]
    dd 0xbfc60001    ; 014a8: s_wait_dscnt 0x1
    dd 0xbf881f9f    ; 014ac: s_wait_alu depctr_va_vdst(1)
    dd 0xee07407c, 0x01000000, 0x0000000a    ; 014b0: global_store_b128 v[10:11], v[2:5], off
    dd 0xbfc60000    ; 014bc: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 014c0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x00000000    ; 014c4: global_store_b128 v[0:1], v[6:9], off
    dd 0xbfb60003    ; 014d0: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 014d4: s_endpgm
    dd 0xbf078140    ; 014d8: s_cmp_lg_u32 s64, 1
    dd 0xbfa202d0    ; 014dc: s_cbranch_scc1 720
    dd 0xbe820180    ; 014e0: s_mov_b64 s[2:3], 0
    dd 0xbf108010    ; 014e4: s_cmp_eq_u64 s[16:17], 0
    dd 0xbfa20003    ; 014e8: s_cbranch_scc1 3
    dd 0xaa82483c    ; 014ec: s_mul_u64 s[2:3], s[60:61], s[72:73]
    dd 0x84828202    ; 014f0: s_lshl_b64 s[2:3], s[2:3], 2
    dd 0xa9820210    ; 014f4: s_add_nc_u64 s[2:3], s[16:17], s[2:3]
    dd 0x7e000000    ; 014f8: v_nop
    dd 0x7e000000    ; 014fc: v_nop
    dd 0x7e000000    ; 01500: v_nop
    dd 0x3804a622    ; 01504: v_or_b32_e32 v2, s34, v83
    dd 0x7c98042e    ; 01508: v_cmp_gt_u32_e32 vcc_lo, s46, v2
    dd 0x8c016a07    ; 0150c: s_or_b32 s1, s7, vcc_lo
    dd 0xbe902001    ; 01510: s_and_saveexec_b32 s16, s1
    dd 0xbfa50108    ; 01514: s_cbranch_execz 264
    dd 0xd6fa0002, 0x02020431    ; 01518: v_mad_nc_u64_u32 v[2:3], s49, v2, 0
    dd 0xbf108002    ; 01520: s_cmp_eq_u64 s[2:3], 0
    dd 0xbe810080    ; 01524: s_mov_b32 s1, 0
    dd 0x981180c1    ; 01528: s_cselect_b32 s17, -1, 0
    dd 0x30020283    ; 0152c: v_lshlrev_b32_e32 v1, 3, v1
    dd 0x8b6a117e    ; 01530: s_and_b32 vcc_lo, exec_lo, s17
    dd 0xd6520002, 0x00090502    ; 01534: v_lshl_add_u64 v[2:3], v[2:3], 2, s[2:3]
    dd 0xd6520002, 0x04090400    ; 0153c: v_lshl_add_u64 v[2:3], s[0:1], 2, v[2:3]
    dd 0xbfa40015    ; 01544: s_cbranch_vccnz 21
    dd 0xca220080, 0x05040282    ; 01548: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v4, 2, v1
    dd 0x50180902    ; 01550: v_add_nc_u64_e32 v[12:13], v[2:3], v[4:5]
    dd 0xbf880f9f    ; 01554: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 01558: s_clause 0x1
    dd 0xee05c07c, 0x00000004, 0x0000000c    ; 0155c: global_load_b128 v[4:7], v[12:13], off
    dd 0xee05c07c, 0x00000008, 0x0000100c    ; 01568: global_load_b128 v[8:11], v[12:13], off offset:16
    dd 0xbfc00001    ; 01574: s_wait_loadcnt 0x1
    dd 0xcc29404c, 0x1a029906    ; 01578: v_pk_add_f32 v[76:77], v[6:7], v[76:77]
    dd 0xbfc00000    ; 01580: s_wait_loadcnt 0x0
    dd 0xcc29404e, 0x1a029d08    ; 01584: v_pk_add_f32 v[78:79], v[8:9], v[78:79]
    dd 0xcc294050, 0x1a02a10a    ; 0158c: v_pk_add_f32 v[80:81], v[10:11], v[80:81]
    dd 0xcc29404a, 0x1a029504    ; 01594: v_pk_add_f32 v[74:75], v[4:5], v[74:75]
    dd 0xd6100004, 0x0205214a    ; 0159c: v_bfe_u32 v4, v74, 16, 1
    dd 0xd6100005, 0x0205214b    ; 015a4: v_bfe_u32 v5, v75, 16, 1
    dd 0xd6100006, 0x0205214c    ; 015ac: v_bfe_u32 v6, v76, 16, 1
    dd 0xd6100007, 0x0205214d    ; 015b4: v_bfe_u32 v7, v77, 16, 1
    dd 0xd6100008, 0x0205214e    ; 015bc: v_bfe_u32 v8, v78, 16, 1
    dd 0xd6100009, 0x0205214f    ; 015c4: v_bfe_u32 v9, v79, 16, 1
    dd 0xd610000a, 0x02052150    ; 015cc: v_bfe_u32 v10, v80, 16, 1
    dd 0xd610000b, 0x02052151    ; 015d4: v_bfe_u32 v11, v81, 16, 1
    dd 0xd6550004, 0x03fe094a, 0x00007fff    ; 015dc: v_add3_u32 v4, v74, v4, 0x7fff
    dd 0xd6550006, 0x03fe0d4c, 0x00007fff    ; 015e8: v_add3_u32 v6, v76, v6, 0x7fff
    dd 0xd6550008, 0x03fe114e, 0x00007fff    ; 015f4: v_add3_u32 v8, v78, v8, 0x7fff
    dd 0xd655000a, 0x03fe1550, 0x00007fff    ; 01600: v_add3_u32 v10, v80, v10, 0x7fff
    dd 0xd655000b, 0x03fe1751, 0x00007fff    ; 0160c: v_add3_u32 v11, v81, v11, 0x7fff
    dd 0xd6550005, 0x03fe0b4b, 0x00007fff    ; 01618: v_add3_u32 v5, v75, v5, 0x7fff
    dd 0x32080890    ; 01624: v_lshrrev_b32_e32 v4, 16, v4
    dd 0xd6550007, 0x03fe0f4d, 0x00007fff    ; 01628: v_add3_u32 v7, v77, v7, 0x7fff
    dd 0x32141490    ; 01634: v_lshrrev_b32_e32 v10, 16, v10
    dd 0x320c0c90    ; 01638: v_lshrrev_b32_e32 v6, 16, v6
    dd 0xd6550009, 0x03fe134f, 0x00007fff    ; 0163c: v_add3_u32 v9, v79, v9, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 01648: s_mov_b32 s0, 0xffff0000
    dd 0xbf88ff83    ; 01650: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf552090, 0x00080000, 0x0c400708    ; 01654: v_dual_lshrrev_b32 v8, 16, v8 :: v_dual_bitop2_b32 v12, s0, v7 bitop3:0x40
    dd 0x361a16ff, 0xffff0000    ; 01660: v_and_b32_e32 v13, 0xffff0000, v11
    dd 0x361c0aff, 0xffff0000    ; 01668: v_and_b32_e32 v14, 0xffff0000, v5
    dd 0x7c8212ff, 0x8000ffff    ; 01670: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v9
    dd 0xd44d0000, 0x020210ff, 0x00008000    ; 01678: v_cmp_ne_u32_e64 s0, 0x8000, v8
    dd 0xd4410001, 0x020216ff, 0x8000ffff    ; 01684: v_cmp_lt_i32_e64 s1, 0x8000ffff, v11
    dd 0xd4410002, 0x02020aff, 0x8000ffff    ; 01690: v_cmp_lt_i32_e64 s2, 0x8000ffff, v5
    dd 0xd4410003, 0x02020eff, 0x8000ffff    ; 0169c: v_cmp_lt_i32_e64 s3, 0x8000ffff, v7
    dd 0xd44d0004, 0x020208ff, 0x00008000    ; 016a8: v_cmp_ne_u32_e64 s4, 0x8000, v4
    dd 0xd44d0005, 0x020214ff, 0x00008000    ; 016b4: v_cmp_ne_u32_e64 s5, 0x8000, v10
    dd 0xd44d0006, 0x02020cff, 0x00008000    ; 016c0: v_cmp_ne_u32_e64 s6, 0x8000, v6
    dd 0xbe9400ff, 0xffff0000    ; 016cc: s_mov_b32 s20, 0xffff0000
    dd 0xcf252080, 0x00080014, 0x05400907    ; 016d4: v_dual_cndmask_b32 v7, 0, v8, s0 :: v_dual_bitop2_b32 v5, s20, v9 bitop3:0x40
    dd 0xcf249080, 0x010d0080, 0x0b020e09    ; 016e0: v_dual_cndmask_b32 v9, 0, v13, s1 :: v_dual_cndmask_b32 v11, 0, v14, s2
    dd 0xcf249080, 0x06060080, 0x056a050d    ; 016ec: v_dual_cndmask_b32 v13, 0, v6, s6 :: v_dual_cndmask_b32 v5, 0, v5, vcc_lo
    dd 0xd501000c, 0x000e1880    ; 016f8: v_cndmask_b32_e64 v12, 0, v12, s3
    dd 0xcf249080, 0x04040080, 0x0a050a04    ; 01700: v_dual_cndmask_b32 v4, 0, v4, s4 :: v_dual_cndmask_b32 v10, 0, v10, s5
    dd 0x84008623    ; 0170c: s_lshl_b32 s0, s35, 6
    dd 0x38100b07    ; 01710: v_or_b32_e32 v8, v7, v5
    dd 0xd60b0005, 0x0001ff53, 0x00000090    ; 01714: v_mad_u32_u24 v5, v83, 0x90, s0
    dd 0x380c1704    ; 01720: v_or_b32_e32 v6, v4, v11
    dd 0x3812130a    ; 01724: v_or_b32_e32 v9, v10, v9
    dd 0x380e190d    ; 01728: v_or_b32_e32 v7, v13, v12
    dd 0x8b6a117e    ; 0172c: s_and_b32 vcc_lo, exec_lo, s17
    dd 0x4a08a905    ; 01730: v_add_nc_u32_e32 v4, v5, v84
    dd 0xbf880f9f    ; 01734: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00000604    ; 01738: ds_store_b128 v4, v[6:9]
    dd 0xbfa40016    ; 01740: s_cbranch_vccnz 22
    dd 0xbf88ff83    ; 01744: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x07060282    ; 01748: v_dual_mov_b32 v7, 0 :: v_dual_lshlrev_b32 v6, 2, v1
    dd 0x50040d02    ; 01750: v_add_nc_u64_e32 v[2:3], v[2:3], v[6:7]
    dd 0xbf880f9f    ; 01754: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 01758: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x00004002    ; 0175c: global_load_b128 v[6:9], v[2:3], off offset:64
    dd 0xee05c07c, 0x0000000a, 0x00005002    ; 01768: global_load_b128 v[10:13], v[2:3], off offset:80
    dd 0xbfc00001    ; 01774: s_wait_loadcnt 0x1
    dd 0xcc294044, 0x1a028908    ; 01778: v_pk_add_f32 v[68:69], v[8:9], v[68:69]
    dd 0xbfc00000    ; 01780: s_wait_loadcnt 0x0
    dd 0xcc294046, 0x1a028d0a    ; 01784: v_pk_add_f32 v[70:71], v[10:11], v[70:71]
    dd 0xcc294048, 0x1a02910c    ; 0178c: v_pk_add_f32 v[72:73], v[12:13], v[72:73]
    dd 0xcc294042, 0x1a028506    ; 01794: v_pk_add_f32 v[66:67], v[6:7], v[66:67]
    dd 0xd6100001, 0x02052142    ; 0179c: v_bfe_u32 v1, v66, 16, 1
    dd 0xbf88ff83    ; 017a4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6100002, 0x02052143    ; 017a8: v_bfe_u32 v2, v67, 16, 1
    dd 0xd6100003, 0x02052144    ; 017b0: v_bfe_u32 v3, v68, 16, 1
    dd 0xd6100005, 0x02052145    ; 017b8: v_bfe_u32 v5, v69, 16, 1
    dd 0xd6100006, 0x02052146    ; 017c0: v_bfe_u32 v6, v70, 16, 1
    dd 0xd6100007, 0x02052147    ; 017c8: v_bfe_u32 v7, v71, 16, 1
    dd 0xd6100008, 0x02052148    ; 017d0: v_bfe_u32 v8, v72, 16, 1
    dd 0xd6100009, 0x02052149    ; 017d8: v_bfe_u32 v9, v73, 16, 1
    dd 0xd6550001, 0x03fe0342, 0x00007fff    ; 017e0: v_add3_u32 v1, v66, v1, 0x7fff
    dd 0xd6550002, 0x03fe0543, 0x00007fff    ; 017ec: v_add3_u32 v2, v67, v2, 0x7fff
    dd 0xd6550003, 0x03fe0744, 0x00007fff    ; 017f8: v_add3_u32 v3, v68, v3, 0x7fff
    dd 0xd6550005, 0x03fe0b45, 0x00007fff    ; 01804: v_add3_u32 v5, v69, v5, 0x7fff
    dd 0xd6550006, 0x03fe0d46, 0x00007fff    ; 01810: v_add3_u32 v6, v70, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f47, 0x00007fff    ; 0181c: v_add3_u32 v7, v71, v7, 0x7fff
    dd 0xd6550008, 0x03fe1148, 0x00007fff    ; 01828: v_add3_u32 v8, v72, v8, 0x7fff
    dd 0xd6550009, 0x03fe1349, 0x00007fff    ; 01834: v_add3_u32 v9, v73, v9, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 01840: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00010000, 0x0a400201    ; 01848: v_dual_lshrrev_b32 v1, 16, v1 :: v_dual_bitop2_b32 v10, s0, v2 bitop3:0x40
    dd 0x7c8204ff, 0x8000ffff    ; 01854: v_cmp_lt_i32_e32 vcc_lo, 0x8000ffff, v2
    dd 0xbe8000ff, 0xffff0000    ; 0185c: s_mov_b32 s0, 0xffff0000
    dd 0xcf552090, 0x00030000, 0x03400502    ; 01864: v_dual_lshrrev_b32 v2, 16, v3 :: v_dual_bitop2_b32 v3, s0, v5 bitop3:0x40
    dd 0xd4410000, 0x02020aff, 0x8000ffff    ; 01870: v_cmp_lt_i32_e64 s0, 0x8000ffff, v5
    dd 0xbe8100ff, 0xffff0000    ; 0187c: s_mov_b32 s1, 0xffff0000
    dd 0xcf552090, 0x00060001, 0x06400705    ; 01884: v_dual_lshrrev_b32 v5, 16, v6 :: v_dual_bitop2_b32 v6, s1, v7 bitop3:0x40
    dd 0xd4410001, 0x02020eff, 0x8000ffff    ; 01890: v_cmp_lt_i32_e64 s1, 0x8000ffff, v7
    dd 0xbe8200ff, 0xffff0000    ; 0189c: s_mov_b32 s2, 0xffff0000
    dd 0xcf552090, 0x00080002, 0x08400907    ; 018a4: v_dual_lshrrev_b32 v7, 16, v8 :: v_dual_bitop2_b32 v8, s2, v9 bitop3:0x40
    dd 0xd4410002, 0x020212ff, 0x8000ffff    ; 018b0: v_cmp_lt_i32_e64 s2, 0x8000ffff, v9
    dd 0xd44d0003, 0x020202ff, 0x00008000    ; 018bc: v_cmp_ne_u32_e64 s3, 0x8000, v1
    dd 0x02121480    ; 018c8: v_cndmask_b32_e32 v9, 0, v10, vcc_lo
    dd 0x7c9a04ff, 0x00008000    ; 018cc: v_cmp_ne_u32_e32 vcc_lo, 0x8000, v2
    dd 0xd5010003, 0x00020680    ; 018d4: v_cndmask_b32_e64 v3, 0, v3, s0
    dd 0xd44d0000, 0x02020aff, 0x00008000    ; 018dc: v_cmp_ne_u32_e64 s0, 0x8000, v5
    dd 0xd501000a, 0x00060c80    ; 018e8: v_cndmask_b32_e64 v10, 0, v6, s1
    dd 0xd44d0001, 0x02020eff, 0x00008000    ; 018f0: v_cmp_ne_u32_e64 s1, 0x8000, v7
    dd 0xcf249080, 0x02080080, 0x0103010b    ; 018fc: v_dual_cndmask_b32 v11, 0, v8, s2 :: v_dual_cndmask_b32 v1, 0, v1, s3
    dd 0xcf249080, 0x6a020080, 0x05000502    ; 01908: v_dual_cndmask_b32 v2, 0, v2, vcc_lo :: v_dual_cndmask_b32 v5, 0, v5, s0
    dd 0xcf252080, 0x01070101, 0x0654090c    ; 01914: v_dual_cndmask_b32 v12, 0, v7, s1 :: v_dual_bitop2_b32 v6, v1, v9 bitop3:0x54
    dd 0x380e0702    ; 01920: v_or_b32_e32 v7, v2, v3
    dd 0x38101505    ; 01924: v_or_b32_e32 v8, v5, v10
    dd 0x3812170c    ; 01928: v_or_b32_e32 v9, v12, v11
    dd 0xbf880f9f    ; 0192c: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0020, 0x00000604    ; 01930: ds_store_b128 v4, v[6:9] offset:32
    dd 0x8c7e107e    ; 01938: s_or_b32 exec_lo, exec_lo, s16
    dd 0xbfc60000    ; 0193c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01940: s_barrier_signal -1
    dd 0xbe810080    ; 01944: s_mov_b32 s1, 0
    dd 0xcf552083, 0x00000087, 0x0040000e    ; 01948: v_dual_lshrrev_b32 v14, 3, v0 :: v_dual_bitop2_b32 v0, 7, v0 bitop3:0x40
    dd 0x7e060280    ; 01954: v_mov_b32_e32 v3, 0
    dd 0xbe800013    ; 01958: s_mov_b32 s0, s19
    dd 0x84808100    ; 0195c: s_lshl_b64 s[0:1], s[0:1], 1
    dd 0xbf028012    ; 01960: s_cmp_gt_i32 s18, 0
    dd 0xd6560002, 0x00c90700    ; 01964: v_lshl_or_b32 v2, v0, 3, s50
    dd 0x980580c1    ; 0196c: s_cselect_b32 s5, -1, 0
    dd 0xbf028112    ; 01970: s_cmp_gt_i32 s18, 1
    dd 0x30000084    ; 01974: v_lshlrev_b32_e32 v0, 4, v0
    dd 0x980480c1    ; 01978: s_cselect_b32 s4, -1, 0
    dd 0xd6fa0002, 0x0408902f    ; 0197c: v_mad_nc_u64_u32 v[2:3], s47, s72, v[2:3]
    dd 0xbf028212    ; 01984: s_cmp_gt_i32 s18, 2
    dd 0xbf94ffff    ; 01988: s_barrier_wait 0xffff
    dd 0x980380c1    ; 0198c: s_cselect_b32 s3, -1, 0
    dd 0xbf028312    ; 01990: s_cmp_gt_i32 s18, 3
    dd 0x980280c1    ; 01994: s_cselect_b32 s2, -1, 0
    dd 0x3e040481    ; 01998: v_lshlrev_b64_e32 v[2:3], 1, v[2:3]
    dd 0x8b6a077e    ; 0199c: s_and_b32 vcc_lo, exec_lo, s7
    dd 0x50140408    ; 019a0: v_add_nc_u64_e32 v[10:11], s[8:9], v[2:3]
    dd 0xbf88ff83    ; 019a4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x5010040a    ; 019a8: v_add_nc_u64_e32 v[8:9], s[10:11], v[2:3]
    dd 0x500c040c    ; 019ac: v_add_nc_u64_e32 v[6:7], s[12:13], v[2:3]
    dd 0x5008040e    ; 019b0: v_add_nc_u64_e32 v[4:5], s[14:15], v[2:3]
    dd 0xd60b000f, 0x0401ff0e, 0x00000090    ; 019b4: v_mad_u32_u24 v15, v14, 0x90, v0
    dd 0xbfa300dd    ; 019c0: s_cbranch_vccz 221
    dd 0x4a1c1c22    ; 019c4: v_add_nc_u32_e32 v14, s34, v14
    dd 0x8b067e05    ; 019c8: s_and_b32 s6, s5, exec_lo
    dd 0xbf880f9f    ; 019cc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x0000000f    ; 019d0: ds_load_b128 v[0:3], v15
    dd 0xd6fa000c, 0x02021c00    ; 019d8: v_mad_nc_u64_u32 v[12:13], s0, v14, 0
    dd 0xd635000d, 0x04361c01    ; 019e0: v_mad_u32 v13, s1, v14, v13
    dd 0xbfa10006    ; 019e8: s_cbranch_scc0 6
    dd 0x5020150c    ; 019ec: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 019f0: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 019f4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 019f8: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b067e04    ; 01a04: s_and_b32 s6, s4, exec_lo
    dd 0xbfa2015e    ; 01a08: s_cbranch_scc1 350
    dd 0x8b067e03    ; 01a0c: s_and_b32 s6, s3, exec_lo
    dd 0xbfa20164    ; 01a10: s_cbranch_scc1 356
    dd 0x8b067e02    ; 01a14: s_and_b32 s6, s2, exec_lo
    dd 0xbfa10006    ; 01a18: s_cbranch_scc0 6
    dd 0x5018090c    ; 01a1c: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 01a20: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01a24: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 01a28: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0x4a1c1c90    ; 01a34: v_add_nc_u32_e32 v14, 16, v14
    dd 0xbfc60000    ; 01a38: s_wait_dscnt 0x0
    dd 0xdbfc0900, 0x0000000f    ; 01a3c: ds_load_b128 v[0:3], v15 offset:2304
    dd 0x8b057e05    ; 01a44: s_and_b32 s5, s5, exec_lo
    dd 0xd6fa000c, 0x02021c00    ; 01a48: v_mad_nc_u64_u32 v[12:13], s0, v14, 0
    dd 0xd635000d, 0x04361c01    ; 01a50: v_mad_u32 v13, s1, v14, v13
    dd 0xbfa10006    ; 01a58: s_cbranch_scc0 6
    dd 0x5014150c    ; 01a5c: v_add_nc_u64_e32 v[10:11], v[12:13], v[10:11]
    dd 0xbfc60000    ; 01a60: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01a64: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x0000000a    ; 01a68: global_store_b128 v[10:11], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e04    ; 01a74: s_and_b32 s0, s4, exec_lo
    dd 0xbfa20153    ; 01a78: s_cbranch_scc1 339
    dd 0x8b007e03    ; 01a7c: s_and_b32 s0, s3, exec_lo
    dd 0xbfa20159    ; 01a80: s_cbranch_scc1 345
    dd 0x8b007e02    ; 01a84: s_and_b32 s0, s2, exec_lo
    dd 0xbfa2015f    ; 01a88: s_cbranch_scc1 351
    dd 0xbfa00164    ; 01a8c: s_branch 356
    dd 0xbe82007e    ; 01a90: s_mov_b32 s2, exec_lo
    dd 0x7d980221    ; 01a94: v_cmpx_gt_u32_e32 s33, v1
    dd 0xbfa5000e    ; 01a98: s_cbranch_execz 14
    dd 0xd60b0004, 0x0411ff01, 0x00000050    ; 01a9c: v_mad_u32_u24 v4, v1, 0x50, v4
    dd 0x4a020222    ; 01aa8: v_add_nc_u32_e32 v1, s34, v1
    dd 0xbf880f9f    ; 01aac: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x04000004    ; 01ab0: ds_load_b128 v[4:7], v4
    dd 0xd6fa0002, 0x040a0244    ; 01ab8: v_mad_nc_u64_u32 v[2:3], s68, v1, v[2:3]
    dd 0xbfc60000    ; 01ac0: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01ac4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x02000000, 0x00000002    ; 01ac8: global_store_b128 v[2:3], v[4:7], off
    dd 0xbfc50000    ; 01ad4: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 01ad8: s_or_b32 exec_lo, exec_lo, s2
    dd 0x8982a021    ; 01adc: s_min_u32 s2, s33, 32
    dd 0x7c980002    ; 01ae0: v_cmp_gt_u32_e32 vcc_lo, s2, v0
    dd 0xbe82206a    ; 01ae4: s_and_saveexec_b32 s2, vcc_lo
    dd 0xbfa5014d    ; 01ae8: s_cbranch_execz 333
    dd 0x38020022    ; 01aec: v_or_b32_e32 v1, s34, v0
    dd 0xbf88ff83    ; 01af0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30040081    ; 01af4: v_lshlrev_b32_e32 v2, 1, v0
    dd 0xd6fa0000, 0x00020245    ; 01af8: v_mad_nc_u64_u32 v[0:1], s69, v1, s[0:1]
    dd 0xbf880f9f    ; 01b00: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00a00, 0x02000002    ; 01b04: ds_load_u16 v2, v2 offset:2560
    dd 0xbfc60000    ; 01b0c: s_wait_dscnt 0x0
    dd 0xee06407c, 0x01000000, 0x00000000    ; 01b10: global_store_b16 v[0:1], v2, off
    dd 0xbfb60003    ; 01b1c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01b20: s_endpgm
    dd 0xb8410110    ; 01b24: s_mulk_i32 s65, 0x110
    dd 0xaa80483c    ; 01b28: s_mul_u64 s[0:1], s[60:61], s[72:73]
    dd 0x7e000000    ; 01b2c: v_nop
    dd 0x7e000000    ; 01b30: v_nop
    dd 0x7e000000    ; 01b34: v_nop
    dd 0x1604aaff, 0x00000110    ; 01b38: v_mul_u32_u24_e32 v2, 0x110, v85
    dd 0xbeb30080    ; 01b40: s_mov_b32 s51, 0
    dd 0x30020285    ; 01b44: v_lshlrev_b32_e32 v1, 5, v1
    dd 0x8b6a077e    ; 01b48: s_and_b32 vcc_lo, exec_lo, s7
    dd 0x32080084    ; 01b4c: v_lshrrev_b32_e32 v4, 4, v0
    dd 0x87844103    ; 01b50: s_lshl2_add_u32 s4, s3, s65
    dd 0x7e060280    ; 01b54: v_mov_b32_e32 v3, 0
    dd 0x84808200    ; 01b58: s_lshl_b64 s[0:1], s[0:1], 2
    dd 0x30000084    ; 01b5c: v_lshlrev_b32_e32 v0, 4, v0
    dd 0x84828232    ; 01b60: s_lshl_b64 s[2:3], s[50:51], 2
    dd 0xd6550005, 0x04060404    ; 01b64: v_add3_u32 v5, s4, v2, v1
    dd 0xa980002c    ; 01b6c: s_add_nc_u64 s[0:1], s[44:45], s[0:1]
    dd 0x360400ff, 0x000000f0    ; 01b70: v_and_b32_e32 v2, 0xf0, v0
    dd 0xa9800200    ; 01b78: s_add_nc_u64 s[0:1], s[0:1], s[2:3]
    dd 0xbf880f9f    ; 01b7c: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00004a05    ; 01b80: ds_store_b128 v5, v[74:77]
    dd 0xdb7c0010, 0x00004e05    ; 01b88: ds_store_b128 v5, v[78:81] offset:16
    dd 0xdb7c0040, 0x00004205    ; 01b90: ds_store_b128 v5, v[66:69] offset:64
    dd 0x50000400    ; 01b98: v_add_nc_u64_e32 v[0:1], s[0:1], v[2:3]
    dd 0xdb7c0050, 0x00004605    ; 01b9c: ds_store_b128 v5, v[70:73] offset:80
    dd 0xbfc60000    ; 01ba4: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01ba8: s_barrier_signal -1
    dd 0xbf94ffff    ; 01bac: s_barrier_wait 0xffff
    dd 0xbfa300a5    ; 01bb0: s_cbranch_vccz 165
    dd 0xd60b000e, 0x0409ff04, 0x00000110    ; 01bb4: v_mad_u32_u24 v14, v4, 0x110, v2
    dd 0x4a280822    ; 01bc0: v_add_nc_u32_e32 v20, s34, v4
    dd 0xbf880f83    ; 01bc4: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x0200000e    ; 01bc8: ds_load_b128 v[2:5], v14
    dd 0xd6fa0012, 0x02022831    ; 01bd0: v_mad_nc_u64_u32 v[18:19], s49, v20, 0
    dd 0xdbfc0880, 0x0600000e    ; 01bd8: ds_load_b128 v[6:9], v14 offset:2176
    dd 0xdbfc1100, 0x0a00000e    ; 01be0: ds_load_b128 v[10:13], v14 offset:4352
    dd 0xbf88ff83    ; 01be8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc1980, 0x0e00000e    ; 01bec: ds_load_b128 v[14:17], v14 offset:6528
    dd 0xcf410088, 0x00140090, 0x16001415    ; 01bf4: v_dual_add_nc_u32 v21, 8, v20 :: v_dual_add_nc_u32 v22, 16, v20
    dd 0x4a302898    ; 01c00: v_add_nc_u32_e32 v24, 24, v20
    dd 0xd6520012, 0x04010512    ; 01c04: v_lshl_add_u64 v[18:19], v[18:19], 2, v[0:1]
    dd 0xd6fa0014, 0x02022a31    ; 01c0c: v_mad_nc_u64_u32 v[20:21], s49, v21, 0
    dd 0xd6fa0016, 0x02022c31    ; 01c14: v_mad_nc_u64_u32 v[22:23], s49, v22, 0
    dd 0xd6fa0018, 0x02023031    ; 01c1c: v_mad_nc_u64_u32 v[24:25], s49, v24, 0
    dd 0xd6520014, 0x04010514    ; 01c24: v_lshl_add_u64 v[20:21], v[20:21], 2, v[0:1]
    dd 0xd6520016, 0x04010516    ; 01c2c: v_lshl_add_u64 v[22:23], v[22:23], 2, v[0:1]
    dd 0xd6520000, 0x04010518    ; 01c34: v_lshl_add_u64 v[0:1], v[24:25], 2, v[0:1]
    dd 0xbfc60003    ; 01c3c: s_wait_dscnt 0x3
    dd 0xbf886f9f    ; 01c40: s_wait_alu depctr_va_vdst(6)
    dd 0xee07407c, 0x01000000, 0x00000012    ; 01c44: global_store_b128 v[18:19], v[2:5], off
    dd 0xbfc60002    ; 01c50: s_wait_dscnt 0x2
    dd 0xbf882f9f    ; 01c54: s_wait_alu depctr_va_vdst(2)
    dd 0xee07407c, 0x03000000, 0x00000014    ; 01c58: global_store_b128 v[20:21], v[6:9], off
    dd 0xbfc60001    ; 01c64: s_wait_dscnt 0x1
    dd 0xbf881f9f    ; 01c68: s_wait_alu depctr_va_vdst(1)
    dd 0xee07407c, 0x05000000, 0x00000016    ; 01c6c: global_store_b128 v[22:23], v[10:13], off
    dd 0xbfc60000    ; 01c78: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01c7c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x07000000, 0x00000000    ; 01c80: global_store_b128 v[0:1], v[14:17], off
    dd 0xbfb60003    ; 01c8c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01c90: s_endpgm
    dd 0xd60b0002, 0x0409ff04, 0x00000090    ; 01c94: v_mad_u32_u24 v2, v4, 0x90, v2
    dd 0xbe80007e    ; 01ca0: s_mov_b32 s0, exec_lo
    dd 0x7d980821    ; 01ca4: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000d    ; 01ca8: s_cbranch_execz 13
    dd 0x4a060822    ; 01cac: v_add_nc_u32_e32 v3, s34, v4
    dd 0xbf882f83    ; 01cb0: s_wait_alu depctr_va_vdst(2) depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x06000002    ; 01cb4: ds_load_b128 v[6:9], v2
    dd 0xd6fa000a, 0x02020631    ; 01cbc: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401030a    ; 01cc4: v_lshl_add_u64 v[10:11], v[10:11], 1, v[0:1]
    dd 0xbfc60000    ; 01ccc: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01cd0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 01cd4: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 01ce0: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01ce4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060890    ; 01ce8: v_or_b32_e32 v3, 16, v4
    dd 0xbe80007e    ; 01cec: s_mov_b32 s0, exec_lo
    dd 0x7d980621    ; 01cf0: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa500ca    ; 01cf4: s_cbranch_execz 202
    dd 0xbf88ff83    ; 01cf8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0c0622    ; 01cfc: v_add_nc_u32_e32 v6, s34, v3
    dd 0xbf880f9f    ; 01d00: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0900, 0x02000002    ; 01d04: ds_load_b128 v[2:5], v2 offset:2304
    dd 0xd6fa0006, 0x02020c31    ; 01d0c: v_mad_nc_u64_u32 v[6:7], s49, v6, 0
    dd 0xd6520000, 0x04010306    ; 01d14: v_lshl_add_u64 v[0:1], v[6:7], 1, v[0:1]
    dd 0xbfc60000    ; 01d1c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01d20: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x00000000    ; 01d24: global_store_b128 v[0:1], v[2:5], off
    dd 0xbfb60003    ; 01d30: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01d34: s_endpgm
    dd 0xbe86007e    ; 01d38: s_mov_b32 s6, exec_lo
    dd 0x7d981c21    ; 01d3c: v_cmpx_gt_u32_e32 s33, v14
    dd 0xbfa5001d    ; 01d40: s_cbranch_execz 29
    dd 0x4a201c22    ; 01d44: v_add_nc_u32_e32 v16, s34, v14
    dd 0xbf880f9f    ; 01d48: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x0000000f    ; 01d4c: ds_load_b128 v[0:3], v15
    dd 0x8b077e05    ; 01d54: s_and_b32 s7, s5, exec_lo
    dd 0xd6fa000c, 0x02022000    ; 01d58: v_mad_nc_u64_u32 v[12:13], s0, v16, 0
    dd 0xd635000d, 0x04362001    ; 01d60: v_mad_u32 v13, s1, v16, v13
    dd 0xbfa10006    ; 01d68: s_cbranch_scc0 6
    dd 0x5020150c    ; 01d6c: v_add_nc_u64_e32 v[16:17], v[12:13], v[10:11]
    dd 0xbfc60000    ; 01d70: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01d74: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 01d78: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e04    ; 01d84: s_and_b32 s7, s4, exec_lo
    dd 0xbfa200a7    ; 01d88: s_cbranch_scc1 167
    dd 0x8b077e03    ; 01d8c: s_and_b32 s7, s3, exec_lo
    dd 0xbfa200ad    ; 01d90: s_cbranch_scc1 173
    dd 0x8b077e02    ; 01d94: s_and_b32 s7, s2, exec_lo
    dd 0xbfa10006    ; 01d98: s_cbranch_scc0 6
    dd 0x5018090c    ; 01d9c: v_add_nc_u64_e32 v[12:13], v[12:13], v[4:5]
    dd 0xbfc60000    ; 01da0: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01da4: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x0000000c    ; 01da8: global_store_b128 v[12:13], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 01db4: s_wait_xcnt 0x0
    dd 0x8c7e067e    ; 01db8: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc60000    ; 01dbc: s_wait_dscnt 0x0
    dd 0x38001c90    ; 01dc0: v_or_b32_e32 v0, 16, v14
    dd 0xbe86007e    ; 01dc4: s_mov_b32 s6, exec_lo
    dd 0x7d980021    ; 01dc8: v_cmpx_gt_u32_e32 s33, v0
    dd 0xbfa50094    ; 01dcc: s_cbranch_execz 148
    dd 0x4a1c0022    ; 01dd0: v_add_nc_u32_e32 v14, s34, v0
    dd 0xbf880f9f    ; 01dd4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0900, 0x0000000f    ; 01dd8: ds_load_b128 v[0:3], v15 offset:2304
    dd 0x8b057e05    ; 01de0: s_and_b32 s5, s5, exec_lo
    dd 0xd6fa000c, 0x02021c00    ; 01de4: v_mad_nc_u64_u32 v[12:13], s0, v14, 0
    dd 0xd635000d, 0x04361c01    ; 01dec: v_mad_u32 v13, s1, v14, v13
    dd 0xbfa10006    ; 01df4: s_cbranch_scc0 6
    dd 0x5014150c    ; 01df8: v_add_nc_u64_e32 v[10:11], v[12:13], v[10:11]
    dd 0xbfc60000    ; 01dfc: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01e00: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x0000000a    ; 01e04: global_store_b128 v[10:11], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e04    ; 01e10: s_and_b32 s0, s4, exec_lo
    dd 0xbfa20095    ; 01e14: s_cbranch_scc1 149
    dd 0x8b007e03    ; 01e18: s_and_b32 s0, s3, exec_lo
    dd 0xbfa2009b    ; 01e1c: s_cbranch_scc1 155
    dd 0x8b007e02    ; 01e20: s_and_b32 s0, s2, exec_lo
    dd 0xbfa10006    ; 01e24: s_cbranch_scc0 6
    dd 0x5008090c    ; 01e28: v_add_nc_u64_e32 v[4:5], v[12:13], v[4:5]
    dd 0xbfc60000    ; 01e2c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01e30: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000004    ; 01e34: global_store_b128 v[4:5], v[0:3], off scope:SCOPE_SYS
    dd 0xbfc50000    ; 01e40: s_wait_xcnt 0x0
    dd 0xbfb00000    ; 01e44: s_endpgm
    dd 0xd60b0002, 0x0409ff04, 0x00000110    ; 01e48: v_mad_u32_u24 v2, v4, 0x110, v2
    dd 0xbe80007e    ; 01e54: s_mov_b32 s0, exec_lo
    dd 0x7d980821    ; 01e58: v_cmpx_gt_u32_e32 s33, v4
    dd 0xbfa5000d    ; 01e5c: s_cbranch_execz 13
    dd 0x4a060822    ; 01e60: v_add_nc_u32_e32 v3, s34, v4
    dd 0xbf882f9f    ; 01e64: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc0000, 0x06000002    ; 01e68: ds_load_b128 v[6:9], v2
    dd 0xd6fa000a, 0x02020631    ; 01e70: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401050a    ; 01e78: v_lshl_add_u64 v[10:11], v[10:11], 2, v[0:1]
    dd 0xbfc60000    ; 01e80: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01e84: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 01e88: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 01e94: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01e98: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060888    ; 01e9c: v_or_b32_e32 v3, 8, v4
    dd 0xbe80007e    ; 01ea0: s_mov_b32 s0, exec_lo
    dd 0x7d980621    ; 01ea4: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000d    ; 01ea8: s_cbranch_execz 13
    dd 0x4a060622    ; 01eac: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf884f83    ; 01eb0: s_wait_alu depctr_va_vdst(4) depctr_vm_vsrc(0)
    dd 0xdbfc0880, 0x06000002    ; 01eb4: ds_load_b128 v[6:9], v2 offset:2176
    dd 0xd6fa000a, 0x02020631    ; 01ebc: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401050a    ; 01ec4: v_lshl_add_u64 v[10:11], v[10:11], 2, v[0:1]
    dd 0xbfc60000    ; 01ecc: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01ed0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 01ed4: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 01ee0: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01ee4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060890    ; 01ee8: v_or_b32_e32 v3, 16, v4
    dd 0xbe80007e    ; 01eec: s_mov_b32 s0, exec_lo
    dd 0x7d980621    ; 01ef0: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa5000d    ; 01ef4: s_cbranch_execz 13
    dd 0x4a060622    ; 01ef8: v_add_nc_u32_e32 v3, s34, v3
    dd 0xbf886f83    ; 01efc: s_wait_alu depctr_va_vdst(6) depctr_vm_vsrc(0)
    dd 0xdbfc1100, 0x06000002    ; 01f00: ds_load_b128 v[6:9], v2 offset:4352
    dd 0xd6fa000a, 0x02020631    ; 01f08: v_mad_nc_u64_u32 v[10:11], s49, v3, 0
    dd 0xd652000a, 0x0401050a    ; 01f10: v_lshl_add_u64 v[10:11], v[10:11], 2, v[0:1]
    dd 0xbfc60000    ; 01f18: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01f1c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x03000000, 0x0000000a    ; 01f20: global_store_b128 v[10:11], v[6:9], off
    dd 0xbfc50000    ; 01f2c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01f30: s_or_b32 exec_lo, exec_lo, s0
    dd 0x38060898    ; 01f34: v_or_b32_e32 v3, 24, v4
    dd 0xbe80007e    ; 01f38: s_mov_b32 s0, exec_lo
    dd 0x7d980621    ; 01f3c: v_cmpx_gt_u32_e32 s33, v3
    dd 0xbfa50037    ; 01f40: s_cbranch_execz 55
    dd 0xbf88ff83    ; 01f44: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0c0622    ; 01f48: v_add_nc_u32_e32 v6, s34, v3
    dd 0xbf880f9f    ; 01f4c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1980, 0x02000002    ; 01f50: ds_load_b128 v[2:5], v2 offset:6528
    dd 0xd6fa0006, 0x02020c31    ; 01f58: v_mad_nc_u64_u32 v[6:7], s49, v6, 0
    dd 0xd6520000, 0x04010506    ; 01f60: v_lshl_add_u64 v[0:1], v[6:7], 2, v[0:1]
    dd 0xbfc60000    ; 01f68: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01f6c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x00000000    ; 01f70: global_store_b128 v[0:1], v[2:5], off
    dd 0xbfb60003    ; 01f7c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01f80: s_endpgm
    dd 0x5020110c    ; 01f84: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 01f88: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01f8c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 01f90: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b067e03    ; 01f9c: s_and_b32 s6, s3, exec_lo
    dd 0xbfa1fe9c    ; 01fa0: s_cbranch_scc0 65180
    dd 0x50200d0c    ; 01fa4: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 01fa8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01fac: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 01fb0: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b067e02    ; 01fbc: s_and_b32 s6, s2, exec_lo
    dd 0xbfa2fe96    ; 01fc0: s_cbranch_scc1 65174
    dd 0xbfa0fe9b    ; 01fc4: s_branch 65179
    dd 0x5010110c    ; 01fc8: v_add_nc_u64_e32 v[8:9], v[12:13], v[8:9]
    dd 0xbfc60000    ; 01fcc: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01fd0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000008    ; 01fd4: global_store_b128 v[8:9], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e03    ; 01fe0: s_and_b32 s0, s3, exec_lo
    dd 0xbfa1fea7    ; 01fe4: s_cbranch_scc0 65191
    dd 0x500c0d0c    ; 01fe8: v_add_nc_u64_e32 v[6:7], v[12:13], v[6:7]
    dd 0xbfc60000    ; 01fec: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01ff0: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000006    ; 01ff4: global_store_b128 v[6:7], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e02    ; 02000: s_and_b32 s0, s2, exec_lo
    dd 0xbfa10006    ; 02004: s_cbranch_scc0 6
    dd 0x5008090c    ; 02008: v_add_nc_u64_e32 v[4:5], v[12:13], v[4:5]
    dd 0xbfc60000    ; 0200c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 02010: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000004    ; 02014: global_store_b128 v[4:5], v[0:3], off scope:SCOPE_SYS
    dd 0xbfb60003    ; 02020: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 02024: s_endpgm
    dd 0x5020110c    ; 02028: v_add_nc_u64_e32 v[16:17], v[12:13], v[8:9]
    dd 0xbfc60000    ; 0202c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 02030: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 02034: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e03    ; 02040: s_and_b32 s7, s3, exec_lo
    dd 0xbfa1ff53    ; 02044: s_cbranch_scc0 65363
    dd 0x50200d0c    ; 02048: v_add_nc_u64_e32 v[16:17], v[12:13], v[6:7]
    dd 0xbfc60000    ; 0204c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 02050: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000010    ; 02054: global_store_b128 v[16:17], v[0:3], off scope:SCOPE_SYS
    dd 0x8b077e02    ; 02060: s_and_b32 s7, s2, exec_lo
    dd 0xbfa2ff4d    ; 02064: s_cbranch_scc1 65357
    dd 0xbfa0ff52    ; 02068: s_branch 65362
    dd 0x5010110c    ; 0206c: v_add_nc_u64_e32 v[8:9], v[12:13], v[8:9]
    dd 0xbfc60000    ; 02070: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 02074: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000008    ; 02078: global_store_b128 v[8:9], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e03    ; 02084: s_and_b32 s0, s3, exec_lo
    dd 0xbfa1ff65    ; 02088: s_cbranch_scc0 65381
    dd 0x500c0d0c    ; 0208c: v_add_nc_u64_e32 v[6:7], v[12:13], v[6:7]
    dd 0xbfc60000    ; 02090: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 02094: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x000c0000, 0x00000006    ; 02098: global_store_b128 v[6:7], v[0:3], off scope:SCOPE_SYS
    dd 0x8b007e02    ; 020a4: s_and_b32 s0, s2, exec_lo
    dd 0xbfa2ff5f    ; 020a8: s_cbranch_scc1 65375
    dd 0xbfa0ff64    ; 020ac: s_branch 65380
