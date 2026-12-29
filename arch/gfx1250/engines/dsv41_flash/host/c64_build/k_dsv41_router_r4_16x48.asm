; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; BF16 router, 16 x 48 tile, 97..512 rows.
; LDS 308240 B, kernarg 96 B, code 57116 B.
bits 64

    db 0x10, 0xb4, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x60, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xf0, 0x0f, 0x00, 0x00
    db 0x15, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xb980081a, 0x00000002    ; 0001c: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_SCHED_MODE, 0, 2), 2
    dd 0xbf850001    ; 00024: s_clause 0x1
    dd 0xf4103000, 0xf8000040    ; 00028: s_load_b64 s[64:65], s[0:1], 0x40 nv
    dd 0xf4104f00, 0xf8000048    ; 00030: s_load_b128 s[60:63], s[0:1], 0x48 nv
    dd 0xbf88ff83    ; 00038: s_wait_alu depctr_vm_vsrc(0)
    dd 0xb882199c    ; 0003c: s_getreg_b32 s2, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0xbfc70000    ; 00040: s_wait_kmcnt 0x0
    dd 0x8103ff3c, 0xfffffbff    ; 00044: s_add_co_i32 s3, s60, 0xfffffbff
    dd 0xbf870009    ; 0004c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0aff03, 0xfffffc00    ; 00050: s_cmp_lt_u32 s3, 0xfffffc00
    dd 0xbfa21011    ; 00058: s_cbranch_scc1 4113
    dd 0xf4103180, 0xf8000058    ; 0005c: s_load_b64 s[70:71], s[0:1], 0x58 nv
    dd 0x8183a03d    ; 00064: s_sub_co_i32 s3, s61, 32
    dd 0xbf8704c9    ; 00068: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbf08ff03, 0x00000160    ; 0006c: s_cmp_gt_u32 s3, 0x160
    dd 0x980380c1    ; 00074: s_cselect_b32 s3, -1, 0
    dd 0x8b049f3d    ; 00078: s_and_b32 s4, s61, 31
    dd 0x980480c1    ; 0007c: s_cselect_b32 s4, -1, 0
    dd 0x8c030403    ; 00080: s_or_b32 s3, s3, s4
    dd 0xbf870009    ; 00084: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a037e    ; 00088: s_and_b32 vcc_lo, exec_lo, s3
    dd 0xbfa41004    ; 0008c: s_cbranch_vccnz 4100
    dd 0x8103c73e    ; 00090: s_add_co_i32 s3, s62, -7
    dd 0xbf8704c9    ; 00094: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbf0ac603    ; 00098: s_cmp_lt_u32 s3, -6
    dd 0x980380c1    ; 0009c: s_cselect_b32 s3, -1, 0
    dd 0xbf04813f    ; 000a0: s_cmp_lt_i32 s63, 1
    dd 0x980480c1    ; 000a4: s_cselect_b32 s4, -1, 0
    dd 0x8c030403    ; 000a8: s_or_b32 s3, s3, s4
    dd 0xbf870009    ; 000ac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b037e03    ; 000b0: s_and_b32 s3, s3, exec_lo
    dd 0xbfa20ffa    ; 000b4: s_cbranch_scc1 4090
    dd 0x8103a03d    ; 000b8: s_add_co_i32 s3, s61, 32
    dd 0x81048f3c    ; 000bc: s_add_co_i32 s4, s60, 15
    dd 0x8b058f72    ; 000c0: s_and_b32 s5, ttmp6, 15
    dd 0x9306ff72, 0x0004000c    ; 000c4: s_bfe_u32 s6, ttmp6, 0x4000c
    dd 0x8b03ff03, 0x0000ffff    ; 000cc: s_and_b32 s3, s3, 0xffff
    dd 0x854a8404    ; 000d4: s_lshr_b32 s74, s4, 4
    dd 0x81068106    ; 000d8: s_add_co_i32 s6, s6, 1
    dd 0x9603ff03, 0x0000aaab    ; 000dc: s_mul_i32 s3, s3, 0xaaab
    dd 0x96040675    ; 000e4: s_mul_i32 s4, ttmp9, s6
    dd 0x854c9503    ; 000e8: s_lshr_b32 s76, s3, 21
    dd 0x81050405    ; 000ec: s_add_co_i32 s5, s5, s4
    dd 0xbf068002    ; 000f0: s_cmp_eq_u32 s2, 0
    dd 0x96024c4a    ; 000f4: s_mul_i32 s2, s74, s76
    dd 0x98030575    ; 000f8: s_cselect_b32 s3, ttmp9, s5
    dd 0xbf870009    ; 000fc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf030203    ; 00100: s_cmp_ge_i32 s3, s2
    dd 0xbfa23466    ; 00104: s_cbranch_scc1 13414
    dd 0x86049f03    ; 00108: s_ashr_i32 s4, s3, 31
    dd 0xbe851503    ; 0010c: s_abs_i32 s5, s3
    dd 0xbe86654c    ; 00110: s_cvt_f32_u32 s6, s76
    dd 0x81874c80    ; 00114: s_sub_co_i32 s7, 0, s76
    dd 0xf4108b00, 0xf8000000    ; 00118: s_load_b512 s[44:59], s[0:1], 0x0 nv
    dd 0xbfc50000    ; 00120: s_wait_xcnt 0x0
    dd 0xd6840000, 0x02010006    ; 00124: v_s_rcp_f32 s0, s6
    dd 0xbf870595    ; 0012c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa200ff00, 0x4f7ffffe    ; 00130: s_mul_f32 s0, s0, 0x4f7ffffe
    dd 0xbe806700    ; 00138: s_cvt_u32_f32 s0, s0
    dd 0xbf87049b    ; 0013c: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96070007    ; 00140: s_mul_i32 s7, s7, s0
    dd 0x96810700    ; 00144: s_mul_hi_u32 s1, s0, s7
    dd 0xbf870499    ; 00148: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81000100    ; 0014c: s_add_co_i32 s0, s0, s1
    dd 0x96800005    ; 00150: s_mul_hi_u32 s0, s5, s0
    dd 0xbf8704b9    ; 00154: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x96014c00    ; 00158: s_mul_i32 s1, s0, s76
    dd 0x81068100    ; 0015c: s_add_co_i32 s6, s0, 1
    dd 0x81810105    ; 00160: s_sub_co_i32 s1, s5, s1
    dd 0x81854c01    ; 00164: s_sub_co_i32 s5, s1, s76
    dd 0xbf094c01    ; 00168: s_cmp_ge_u32 s1, s76
    dd 0x98000006    ; 0016c: s_cselect_b32 s0, s6, s0
    dd 0x98010105    ; 00170: s_cselect_b32 s1, s5, s1
    dd 0x81058100    ; 00174: s_add_co_i32 s5, s0, 1
    dd 0xbf094c01    ; 00178: s_cmp_ge_u32 s1, s76
    dd 0x98000005    ; 0017c: s_cselect_b32 s0, s5, s0
    dd 0xbf870499    ; 00180: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8d000400    ; 00184: s_xor_b32 s0, s0, s4
    dd 0x81c40400    ; 00188: s_sub_co_i32 s68, s0, s4
    dd 0xbf870499    ; 0018c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96004c44    ; 00190: s_mul_i32 s0, s68, s76
    dd 0x81cd0003    ; 00194: s_sub_co_i32 s77, s3, s0
    dd 0xbf0aff3c, 0x00000201    ; 00198: s_cmp_lt_u32 s60, 0x201
    dd 0x980080c1    ; 001a0: s_cselect_b32 s0, -1, 0
    dd 0xbf0aff02, 0x00000101    ; 001a4: s_cmp_lt_u32 s2, 0x101
    dd 0x980180c1    ; 001ac: s_cselect_b32 s1, -1, 0
    dd 0xbf870009    ; 001b0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b210100    ; 001b4: s_and_b32 s33, s0, s1
    dd 0xbf07ff3d, 0x00000180    ; 001b8: s_cmp_lg_u32 s61, 0x180
    dd 0x982a80c1    ; 001c0: s_cselect_b32 s42, -1, 0
    dd 0xbf06ff3d, 0x00000180    ; 001c4: s_cmp_eq_u32 s61, 0x180
    dd 0x980080c1    ; 001cc: s_cselect_b32 s0, -1, 0
    dd 0xbf06863e    ; 001d0: s_cmp_eq_u32 s62, 6
    dd 0x980180c1    ; 001d4: s_cselect_b32 s1, -1, 0
    dd 0xbf870499    ; 001d8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b2b0100    ; 001dc: s_and_b32 s43, s0, s1
    dd 0x8b45212b    ; 001e0: s_and_b32 s69, s43, s33
    dd 0x3664008f    ; 001e4: v_and_b32_e32 v50, 15, v0
    dd 0x9622b04d    ; 001e8: s_mul_i32 s34, s77, 48
    dd 0x8b6a457e    ; 001ec: s_and_b32 vcc_lo, exec_lo, s69
    dd 0xbfa316b9    ; 001f0: s_cbranch_vccz 5817
    dd 0xbf870091    ; 001f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd60b0002, 0x00890732    ; 001f8: v_mad_u32_u24 v2, v50, 3, s34
    dd 0x3406049f    ; 00200: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbfc70000    ; 00204: s_wait_kmcnt 0x0
    dd 0xbf870001    ; 00208: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x00c10502    ; 0020c: v_lshl_add_u64 v[2:3], v[2:3], 2, s[48:49]
    dd 0xbf880f9f    ; 00214: s_wait_alu depctr_va_vdst(0)
    dd 0xee05807c, 0x00000006, 0x00000002    ; 00218: global_load_b96 v[6:8], v[2:3], off
    dd 0x84428444    ; 00224: s_lshl_b32 s66, s68, 4
    dd 0xbe8c0090    ; 00228: s_mov_b32 s12, 16
    dd 0xbea50080    ; 0022c: s_mov_b32 s37, 0
    dd 0x8180223d    ; 00230: s_sub_co_i32 s0, s61, s34
    dd 0xbe8400b0    ; 00234: s_mov_b32 s4, 48
    dd 0x86239f22    ; 00238: s_ashr_i32 s35, s34, 31
    dd 0xbe900081    ; 0023c: s_mov_b32 s16, 1
    dd 0xbe8e00ff, 0x00010000    ; 00240: s_mov_b32 s14, 0x10000
    dd 0xb00d2800    ; 00248: s_movk_i32 s13, 0x2800
    dd 0xbe8900ff, 0x01000000    ; 0024c: s_mov_b32 s9, 0x1000000
    dd 0xbe8800ff, 0x07500000    ; 00254: s_mov_b32 s8, 0x7500000
    dd 0x8182423c    ; 0025c: s_sub_co_i32 s2, s60, s66
    dd 0x8903b000    ; 00260: s_min_i32 s3, s0, 48
    dd 0x86439f42    ; 00264: s_ashr_i32 s67, s66, 31
    dd 0xaa80ff22, 0x00002800    ; 00268: s_mul_u64 s[0:1], s[34:35], 0x2800
    dd 0x894b9002    ; 00270: s_min_i32 s75, s2, 16
    dd 0xaa86ff42, 0x00002800    ; 00274: s_mul_u64 s[6:7], s[66:67], 0x2800
    dd 0x84029003    ; 0027c: s_lshl_b32 s2, s3, 16
    dd 0x840a904b    ; 00280: s_lshl_b32 s10, s75, 16
    dd 0xbfc70000    ; 00284: s_wait_kmcnt 0x0
    dd 0xa992002e    ; 00288: s_add_nc_u64 s[18:19], s[46:47], s[0:1]
    dd 0xbe8b0009    ; 0028c: s_mov_b32 s11, s9
    dd 0xa996062c    ; 00290: s_add_nc_u64 s[22:23], s[44:45], s[6:7]
    dd 0xbe8f0025    ; 00294: s_mov_b32 s15, s37
    dd 0xbe940010    ; 00298: s_mov_b32 s20, s16
    dd 0xbe800008    ; 0029c: s_mov_b32 s0, s8
    dd 0xbe810009    ; 002a0: s_mov_b32 s1, s9
    dd 0xbe830009    ; 002a4: s_mov_b32 s3, s9
    dd 0xbe85000d    ; 002a8: s_mov_b32 s5, s13
    dd 0xbe86000e    ; 002ac: s_mov_b32 s6, s14
    dd 0xbe870025    ; 002b0: s_mov_b32 s7, s37
    dd 0xbe980010    ; 002b4: s_mov_b32 s24, s16
    dd 0xbe9c0010    ; 002b8: s_mov_b32 s28, s16
    dd 0x7e220500    ; 002bc: v_readfirstlane_b32 s17, v0
    dd 0x36020090    ; 002c0: v_and_b32_e32 v1, 16, v0
    dd 0xbfc50000    ; 002c4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 002c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x160464ff, 0x00000110    ; 002cc: v_mul_u32_u24_e32 v2, 0x110, v50
    dd 0x85248511    ; 002d4: s_lshr_b32 s36, s17, 5
    dd 0x30020281    ; 002d8: v_lshlrev_b32_e32 v1, 1, v1
    dd 0x962cff24, 0x00002200    ; 002dc: s_mul_i32 s44, s36, 0x2200
    dd 0x961dff24, 0x00006600    ; 002e4: s_mul_i32 s29, s36, 0x6600
    dd 0xaa9aff24, 0x00000500    ; 002ec: s_mul_u64 s[26:27], s[36:37], 0x500
    dd 0x8111ff2c, 0x00007400    ; 002f4: s_add_co_i32 s17, s44, 0x7400
    dd 0x8115ff1d, 0x00018400    ; 002fc: s_add_co_i32 s21, s29, 0x18400
    dd 0x8119ff2c, 0x00008500    ; 00304: s_add_co_i32 s25, s44, 0x8500
    dd 0x811dff1d, 0x0001b700    ; 0030c: s_add_co_i32 s29, s29, 0x1b700
    dd 0xa9a81a16    ; 00314: s_add_nc_u64 s[40:41], s[22:23], s[26:27]
    dd 0xa9a61a12    ; 00318: s_add_nc_u64 s[38:39], s[18:19], s[26:27]
    dd 0x8b13ff29, 0x01ffffff    ; 0031c: s_and_b32 s19, s41, 0x1ffffff
    dd 0x8b17ff27, 0x01ffffff    ; 00324: s_and_b32 s23, s39, 0x1ffffff
    dd 0xa99aff28, 0x00000100    ; 0032c: s_add_nc_u64 s[26:27], s[40:41], 0x100
    dd 0xa99eff26, 0x00000100    ; 00334: s_add_nc_u64 s[30:31], s[38:39], 0x100
    dd 0xbe920028    ; 0033c: s_mov_b32 s18, s40
    dd 0xbe93129f    ; 00340: s_bitset1_b32 s19, 31
    dd 0xbe960026    ; 00344: s_mov_b32 s22, s38
    dd 0xd0710001, 0x7c000000, 0x7c7c0810    ; 00348: tensor_load_to_lds s[16:19], s[8:15]
    dd 0x7e000000    ; 00354: v_nop
    dd 0xbe97129f    ; 00358: s_bitset1_b32 s23, 31
    dd 0x8b12ff1b, 0x01ffffff    ; 0035c: s_and_b32 s18, s27, 0x1ffffff
    dd 0xbfcb000a    ; 00364: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0014    ; 00368: tensor_load_to_lds s[20:23], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 00374: v_nop
    dd 0x8b13ff1f, 0x01ffffff    ; 00378: s_and_b32 s19, s31, 0x1ffffff
    dd 0xd6550003, 0x0406042c    ; 00380: v_add3_u32 v3, s44, v2, v1
    dd 0x8c1bff12, 0x80000000    ; 00388: s_or_b32 s27, s18, 0x80000000
    dd 0xd6550001, 0x04060415    ; 00390: v_add3_u32 v1, s21, v2, v1
    dd 0xbfcb000a    ; 00398: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0818    ; 0039c: tensor_load_to_lds s[24:27], s[8:15]
    dd 0x7e000000    ; 003a8: v_nop
    dd 0x8c1fff13, 0x80000000    ; 003ac: s_or_b32 s31, s19, 0x80000000
    dd 0xbfcb000a    ; 003b4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c001c    ; 003b8: tensor_load_to_lds s[28:31], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 003c4: v_nop
    dd 0xbfcb0002    ; 003c8: s_wait_tensorcnt 0x2
    dd 0xbf880f9f    ; 003cc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0010, 0x0e000001    ; 003d0: ds_load_b128 v[14:17], v1 offset:16
    dd 0xdbfc7400, 0x12000003    ; 003d8: ds_load_b128 v[18:21], v3 offset:29696
    dd 0xdbfc7410, 0x16000003    ; 003e0: ds_load_b128 v[22:25], v3 offset:29712
    dd 0xdbfc0000, 0x0a000001    ; 003e8: ds_load_b128 v[10:13], v1
    dd 0xdbfc1100, 0x1a000001    ; 003f0: ds_load_b128 v[26:29], v1 offset:4352
    dd 0xdbfc1110, 0x1e000001    ; 003f8: ds_load_b128 v[30:33], v1 offset:4368
    dd 0xdbfc2200, 0x22000001    ; 00400: ds_load_b128 v[34:37], v1 offset:8704
    dd 0xdbfc2210, 0x26000001    ; 00408: ds_load_b128 v[38:41], v1 offset:8720
    dd 0xdbfc0040, 0x2a000001    ; 00410: ds_load_b128 v[42:45], v1 offset:64
    dd 0xdbfc0050, 0x2e000001    ; 00418: ds_load_b128 v[46:49], v1 offset:80
    dd 0xdbfc7440, 0x34000003    ; 00420: ds_load_b128 v[52:55], v3 offset:29760
    dd 0xdbfc7450, 0x38000003    ; 00428: ds_load_b128 v[56:59], v3 offset:29776
    dd 0xdbfc1150, 0x40000001    ; 00430: ds_load_b128 v[64:67], v1 offset:4432
    dd 0xdbfc1140, 0x3c000001    ; 00438: ds_load_b128 v[60:63], v1 offset:4416
    dd 0xdbfc2250, 0x48000001    ; 00440: ds_load_b128 v[72:75], v1 offset:8784
    dd 0xdbfc2240, 0x44000001    ; 00448: ds_load_b128 v[68:71], v1 offset:8768
    dd 0xdbfc7490, 0x50000003    ; 00450: ds_load_b128 v[80:83], v3 offset:29840
    dd 0xdbfc7480, 0x4c000003    ; 00458: ds_load_b128 v[76:79], v3 offset:29824
    dd 0xdbfc0090, 0x58000001    ; 00460: ds_load_b128 v[88:91], v1 offset:144
    dd 0xbfc6000f    ; 00468: s_wait_dscnt 0xf
    dd 0xcc62005c, 0x1a02250a    ; 0046c: v_wmma_f32_16x16x32_bf16 v[92:99], v[10:17], v[18:25], 0
    dd 0xdbfc0080, 0x54000001    ; 00474: ds_load_b128 v[84:87], v1 offset:128
    dd 0xdbfc1190, 0x68000001    ; 0047c: ds_load_b128 v[104:107], v1 offset:4496
    dd 0xdbfc1180, 0x64000001    ; 00484: ds_load_b128 v[100:103], v1 offset:4480
    dd 0xbf880f9f    ; 0048c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2290, 0x0e000001    ; 00490: ds_load_b128 v[14:17], v1 offset:8848
    dd 0xdbfc2280, 0x0a000001    ; 00498: ds_load_b128 v[10:13], v1 offset:8832
    dd 0xdbfc74d0, 0x70000003    ; 004a0: ds_load_b128 v[112:115], v3 offset:29904
    dd 0xdbfc74c0, 0x6c000003    ; 004a8: ds_load_b128 v[108:111], v3 offset:29888
    dd 0xbfc60014    ; 004b0: s_wait_dscnt 0x14
    dd 0xcc620074, 0x1a02251a    ; 004b4: v_wmma_f32_16x16x32_bf16 v[116:123], v[26:33], v[18:25], 0
    dd 0xbf880f9f    ; 004bc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc00d0, 0x1e000001    ; 004c0: ds_load_b128 v[30:33], v1 offset:208
    dd 0xdbfc00c0, 0x1a000001    ; 004c8: ds_load_b128 v[26:29], v1 offset:192
    dd 0xdbfc11d0, 0x80000001    ; 004d0: ds_load_b128 v[128:131], v1 offset:4560
    dd 0xdbfc11c0, 0x7c000001    ; 004d8: ds_load_b128 v[124:127], v1 offset:4544
    dd 0xdbfc22d0, 0x88000001    ; 004e0: ds_load_b128 v[136:139], v1 offset:8912
    dd 0xdbfc22c0, 0x84000001    ; 004e8: ds_load_b128 v[132:135], v1 offset:8896
    dd 0xbfc60018    ; 004f0: s_wait_dscnt 0x18
    dd 0xcc62008c, 0x1a022522    ; 004f4: v_wmma_f32_16x16x32_bf16 v[140:147], v[34:41], v[18:25], 0
    dd 0xbfc60014    ; 004fc: s_wait_dscnt 0x14
    dd 0xcc62005c, 0x1d72692a    ; 00500: v_wmma_f32_16x16x32_bf16 v[92:99], v[42:49], v[52:59], v[92:99]
    dd 0xbfc60012    ; 00508: s_wait_dscnt 0x12
    dd 0xcc620074, 0x1dd2693c    ; 0050c: v_wmma_f32_16x16x32_bf16 v[116:123], v[60:67], v[52:59], v[116:123]
    dd 0xbfc60010    ; 00514: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 00518: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62008c, 0x1e326944    ; 0051c: v_wmma_f32_16x16x32_bf16 v[140:147], v[68:75], v[52:59], v[140:147]
    dd 0xbfc6000c    ; 00524: s_wait_dscnt 0xc
    dd 0xcc62005c, 0x1d729954    ; 00528: v_wmma_f32_16x16x32_bf16 v[92:99], v[84:91], v[76:83], v[92:99]
    dd 0xbfc6000a    ; 00530: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 00534: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620074, 0x1dd29964    ; 00538: v_wmma_f32_16x16x32_bf16 v[116:123], v[100:107], v[76:83], v[116:123]
    dd 0xbfc60008    ; 00540: s_wait_dscnt 0x8
    dd 0xcc62008c, 0x1e32990a    ; 00544: v_wmma_f32_16x16x32_bf16 v[140:147], v[10:17], v[76:83], v[140:147]
    dd 0xbfc60004    ; 0054c: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 00550: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62005c, 0x1d72d91a    ; 00554: v_wmma_f32_16x16x32_bf16 v[92:99], v[26:33], v[108:115], v[92:99]
    dd 0xbfc60002    ; 0055c: s_wait_dscnt 0x2
    dd 0xcc620074, 0x1dd2d97c    ; 00560: v_wmma_f32_16x16x32_bf16 v[116:123], v[124:131], v[108:115], v[116:123]
    dd 0xbfc60000    ; 00568: s_wait_dscnt 0x0
    dd 0xbf870007    ; 0056c: s_delay_alu instid0(TRANS32_DEP_3)
    dd 0xcc62008c, 0x1e32d984    ; 00570: v_wmma_f32_16x16x32_bf16 v[140:147], v[132:139], v[108:115], v[140:147]
    dd 0xbfc60000    ; 00578: s_wait_dscnt 0x0
    dd 0xa992ff28, 0x00000200    ; 0057c: s_add_nc_u64 s[18:19], s[40:41], 0x200
    dd 0xa996ff26, 0x00000200    ; 00584: s_add_nc_u64 s[22:23], s[38:39], 0x200
    dd 0x8b13ff13, 0x01ffffff    ; 0058c: s_and_b32 s19, s19, 0x1ffffff
    dd 0x8b17ff17, 0x01ffffff    ; 00594: s_and_b32 s23, s23, 0x1ffffff
    dd 0xbe93129f    ; 0059c: s_bitset1_b32 s19, 31
    dd 0xbe97129f    ; 005a0: s_bitset1_b32 s23, 31
    dd 0xd0710001, 0x7c000000, 0x7c7c0810    ; 005a4: tensor_load_to_lds s[16:19], s[8:15]
    dd 0x7e000000    ; 005b0: v_nop
    dd 0xbfcb000a    ; 005b4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0014    ; 005b8: tensor_load_to_lds s[20:23], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 005c4: v_nop
    dd 0xbfcb0002    ; 005c8: s_wait_tensorcnt 0x2
    dd 0xbf883f9f    ; 005cc: s_wait_alu depctr_va_vdst(3)
    dd 0xdbfc3310, 0x0e000001    ; 005d0: ds_load_b128 v[14:17], v1 offset:13072
    dd 0xdbfc8500, 0x12000003    ; 005d8: ds_load_b128 v[18:21], v3 offset:34048
    dd 0xdbfc8510, 0x16000003    ; 005e0: ds_load_b128 v[22:25], v3 offset:34064
    dd 0xdbfc3300, 0x0a000001    ; 005e8: ds_load_b128 v[10:13], v1 offset:13056
    dd 0xbf882f9f    ; 005f0: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc4400, 0x1a000001    ; 005f4: ds_load_b128 v[26:29], v1 offset:17408
    dd 0xdbfc4410, 0x1e000001    ; 005fc: ds_load_b128 v[30:33], v1 offset:17424
    dd 0xdbfc5500, 0x22000001    ; 00604: ds_load_b128 v[34:37], v1 offset:21760
    dd 0xdbfc5510, 0x26000001    ; 0060c: ds_load_b128 v[38:41], v1 offset:21776
    dd 0xdbfc3340, 0x2a000001    ; 00614: ds_load_b128 v[42:45], v1 offset:13120
    dd 0xdbfc3350, 0x2e000001    ; 0061c: ds_load_b128 v[46:49], v1 offset:13136
    dd 0xdbfc8540, 0x34000003    ; 00624: ds_load_b128 v[52:55], v3 offset:34112
    dd 0xdbfc8550, 0x38000003    ; 0062c: ds_load_b128 v[56:59], v3 offset:34128
    dd 0xdbfc4450, 0x40000001    ; 00634: ds_load_b128 v[64:67], v1 offset:17488
    dd 0xdbfc4440, 0x3c000001    ; 0063c: ds_load_b128 v[60:63], v1 offset:17472
    dd 0xdbfc5550, 0x48000001    ; 00644: ds_load_b128 v[72:75], v1 offset:21840
    dd 0xdbfc5540, 0x44000001    ; 0064c: ds_load_b128 v[68:71], v1 offset:21824
    dd 0xdbfc8590, 0x50000003    ; 00654: ds_load_b128 v[80:83], v3 offset:34192
    dd 0xdbfc8580, 0x4c000003    ; 0065c: ds_load_b128 v[76:79], v3 offset:34176
    dd 0xdbfc3390, 0x58000001    ; 00664: ds_load_b128 v[88:91], v1 offset:13200
    dd 0xbfc6000f    ; 0066c: s_wait_dscnt 0xf
    dd 0xcc62005c, 0x1d72250a    ; 00670: v_wmma_f32_16x16x32_bf16 v[92:99], v[10:17], v[18:25], v[92:99]
    dd 0xdbfc3380, 0x54000001    ; 00678: ds_load_b128 v[84:87], v1 offset:13184
    dd 0xdbfc4490, 0x68000001    ; 00680: ds_load_b128 v[104:107], v1 offset:17552
    dd 0xdbfc4480, 0x64000001    ; 00688: ds_load_b128 v[100:103], v1 offset:17536
    dd 0xbf882f9f    ; 00690: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc5590, 0x80000001    ; 00694: ds_load_b128 v[128:131], v1 offset:21904
    dd 0xdbfc5580, 0x7c000001    ; 0069c: ds_load_b128 v[124:127], v1 offset:21888
    dd 0xdbfc85d0, 0x98000003    ; 006a4: ds_load_b128 v[152:155], v3 offset:34256
    dd 0xdbfc85c0, 0x94000003    ; 006ac: ds_load_b128 v[148:151], v3 offset:34240
    dd 0xbfc60014    ; 006b4: s_wait_dscnt 0x14
    dd 0xcc620074, 0x1dd2251a    ; 006b8: v_wmma_f32_16x16x32_bf16 v[116:123], v[26:33], v[18:25], v[116:123]
    dd 0xbf881f9f    ; 006c0: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc33d0, 0x0e000001    ; 006c4: ds_load_b128 v[14:17], v1 offset:13264
    dd 0xdbfc33c0, 0x0a000001    ; 006cc: ds_load_b128 v[10:13], v1 offset:13248
    dd 0xbf880f9f    ; 006d4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc44d0, 0x1e000001    ; 006d8: ds_load_b128 v[30:33], v1 offset:17616
    dd 0xdbfc44c0, 0x1a000001    ; 006e0: ds_load_b128 v[26:29], v1 offset:17600
    dd 0xdbfc55d0, 0x70000001    ; 006e8: ds_load_b128 v[112:115], v1 offset:21968
    dd 0xdbfc55c0, 0x6c000001    ; 006f0: ds_load_b128 v[108:111], v1 offset:21952
    dd 0xbfc60018    ; 006f8: s_wait_dscnt 0x18
    dd 0xcc62008c, 0x1e322522    ; 006fc: v_wmma_f32_16x16x32_bf16 v[140:147], v[34:41], v[18:25], v[140:147]
    dd 0xbfc60014    ; 00704: s_wait_dscnt 0x14
    dd 0xcc62005c, 0x1d72692a    ; 00708: v_wmma_f32_16x16x32_bf16 v[92:99], v[42:49], v[52:59], v[92:99]
    dd 0xbfc60012    ; 00710: s_wait_dscnt 0x12
    dd 0xcc620074, 0x1dd2693c    ; 00714: v_wmma_f32_16x16x32_bf16 v[116:123], v[60:67], v[52:59], v[116:123]
    dd 0xbfc60010    ; 0071c: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 00720: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62008c, 0x1e326944    ; 00724: v_wmma_f32_16x16x32_bf16 v[140:147], v[68:75], v[52:59], v[140:147]
    dd 0xbfc6000c    ; 0072c: s_wait_dscnt 0xc
    dd 0xcc62005c, 0x1d729954    ; 00730: v_wmma_f32_16x16x32_bf16 v[92:99], v[84:91], v[76:83], v[92:99]
    dd 0xbfc6000a    ; 00738: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 0073c: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620074, 0x1dd29964    ; 00740: v_wmma_f32_16x16x32_bf16 v[116:123], v[100:107], v[76:83], v[116:123]
    dd 0xbfc60008    ; 00748: s_wait_dscnt 0x8
    dd 0xcc62008c, 0x1e32997c    ; 0074c: v_wmma_f32_16x16x32_bf16 v[140:147], v[124:131], v[76:83], v[140:147]
    dd 0xbfc60004    ; 00754: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 00758: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62005c, 0x1d73290a    ; 0075c: v_wmma_f32_16x16x32_bf16 v[92:99], v[10:17], v[148:155], v[92:99]
    dd 0xbfc60002    ; 00764: s_wait_dscnt 0x2
    dd 0xcc620074, 0x1dd3291a    ; 00768: v_wmma_f32_16x16x32_bf16 v[116:123], v[26:33], v[148:155], v[116:123]
    dd 0xbfc60000    ; 00770: s_wait_dscnt 0x0
    dd 0xbf870007    ; 00774: s_delay_alu instid0(TRANS32_DEP_3)
    dd 0xcc62008c, 0x1e33296c    ; 00778: v_wmma_f32_16x16x32_bf16 v[140:147], v[108:115], v[148:155], v[140:147]
    dd 0xbfc60000    ; 00780: s_wait_dscnt 0x0
    dd 0xa99aff28, 0x00000300    ; 00784: s_add_nc_u64 s[26:27], s[40:41], 0x300
    dd 0xa99eff26, 0x00000300    ; 0078c: s_add_nc_u64 s[30:31], s[38:39], 0x300
    dd 0x8b12ff1b, 0x01ffffff    ; 00794: s_and_b32 s18, s27, 0x1ffffff
    dd 0x8b13ff1f, 0x01ffffff    ; 0079c: s_and_b32 s19, s31, 0x1ffffff
    dd 0x8c1bff12, 0x80000000    ; 007a4: s_or_b32 s27, s18, 0x80000000
    dd 0x8c1fff13, 0x80000000    ; 007ac: s_or_b32 s31, s19, 0x80000000
    dd 0xd0710001, 0x7c000000, 0x7c7c0818    ; 007b4: tensor_load_to_lds s[24:27], s[8:15]
    dd 0x7e000000    ; 007c0: v_nop
    dd 0xbfcb000a    ; 007c4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c001c    ; 007c8: tensor_load_to_lds s[28:31], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 007d4: v_nop
    dd 0xbfcb0002    ; 007d8: s_wait_tensorcnt 0x2
    dd 0xbf882f9f    ; 007dc: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc0010, 0x0e000001    ; 007e0: ds_load_b128 v[14:17], v1 offset:16
    dd 0xdbfc7400, 0x12000003    ; 007e8: ds_load_b128 v[18:21], v3 offset:29696
    dd 0xdbfc7410, 0x16000003    ; 007f0: ds_load_b128 v[22:25], v3 offset:29712
    dd 0xdbfc0000, 0x0a000001    ; 007f8: ds_load_b128 v[10:13], v1
    dd 0xbf881f9f    ; 00800: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc1100, 0x1a000001    ; 00804: ds_load_b128 v[26:29], v1 offset:4352
    dd 0xdbfc1110, 0x1e000001    ; 0080c: ds_load_b128 v[30:33], v1 offset:4368
    dd 0xdbfc2200, 0x22000001    ; 00814: ds_load_b128 v[34:37], v1 offset:8704
    dd 0xdbfc2210, 0x26000001    ; 0081c: ds_load_b128 v[38:41], v1 offset:8720
    dd 0xdbfc0040, 0x2a000001    ; 00824: ds_load_b128 v[42:45], v1 offset:64
    dd 0xdbfc0050, 0x2e000001    ; 0082c: ds_load_b128 v[46:49], v1 offset:80
    dd 0xdbfc7440, 0x34000003    ; 00834: ds_load_b128 v[52:55], v3 offset:29760
    dd 0xdbfc7450, 0x38000003    ; 0083c: ds_load_b128 v[56:59], v3 offset:29776
    dd 0xdbfc1150, 0x40000001    ; 00844: ds_load_b128 v[64:67], v1 offset:4432
    dd 0xdbfc1140, 0x3c000001    ; 0084c: ds_load_b128 v[60:63], v1 offset:4416
    dd 0xdbfc2250, 0x48000001    ; 00854: ds_load_b128 v[72:75], v1 offset:8784
    dd 0xdbfc2240, 0x44000001    ; 0085c: ds_load_b128 v[68:71], v1 offset:8768
    dd 0xdbfc7490, 0x50000003    ; 00864: ds_load_b128 v[80:83], v3 offset:29840
    dd 0xdbfc7480, 0x4c000003    ; 0086c: ds_load_b128 v[76:79], v3 offset:29824
    dd 0xdbfc0090, 0x58000001    ; 00874: ds_load_b128 v[88:91], v1 offset:144
    dd 0xbfc6000f    ; 0087c: s_wait_dscnt 0xf
    dd 0xcc62005c, 0x1d72250a    ; 00880: v_wmma_f32_16x16x32_bf16 v[92:99], v[10:17], v[18:25], v[92:99]
    dd 0xdbfc0080, 0x54000001    ; 00888: ds_load_b128 v[84:87], v1 offset:128
    dd 0xbf880f9f    ; 00890: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1190, 0x0e000001    ; 00894: ds_load_b128 v[14:17], v1 offset:4496
    dd 0xdbfc1180, 0x0a000001    ; 0089c: ds_load_b128 v[10:13], v1 offset:4480
    dd 0xdbfc2290, 0x68000001    ; 008a4: ds_load_b128 v[104:107], v1 offset:8848
    dd 0xdbfc2280, 0x64000001    ; 008ac: ds_load_b128 v[100:103], v1 offset:8832
    dd 0xdbfc74d0, 0x70000003    ; 008b4: ds_load_b128 v[112:115], v3 offset:29904
    dd 0xdbfc74c0, 0x6c000003    ; 008bc: ds_load_b128 v[108:111], v3 offset:29888
    dd 0xbfc60014    ; 008c4: s_wait_dscnt 0x14
    dd 0xcc620074, 0x1dd2251a    ; 008c8: v_wmma_f32_16x16x32_bf16 v[116:123], v[26:33], v[18:25], v[116:123]
    dd 0xbf880f9f    ; 008d0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc00d0, 0x1e000001    ; 008d4: ds_load_b128 v[30:33], v1 offset:208
    dd 0xdbfc00c0, 0x1a000001    ; 008dc: ds_load_b128 v[26:29], v1 offset:192
    dd 0xdbfc11d0, 0x80000001    ; 008e4: ds_load_b128 v[128:131], v1 offset:4560
    dd 0xdbfc11c0, 0x7c000001    ; 008ec: ds_load_b128 v[124:127], v1 offset:4544
    dd 0xdbfc22d0, 0x88000001    ; 008f4: ds_load_b128 v[136:139], v1 offset:8912
    dd 0xdbfc22c0, 0x84000001    ; 008fc: ds_load_b128 v[132:135], v1 offset:8896
    dd 0xbfc60018    ; 00904: s_wait_dscnt 0x18
    dd 0xcc62008c, 0x1e322522    ; 00908: v_wmma_f32_16x16x32_bf16 v[140:147], v[34:41], v[18:25], v[140:147]
    dd 0xbfc60014    ; 00910: s_wait_dscnt 0x14
    dd 0xcc62005c, 0x1d72692a    ; 00914: v_wmma_f32_16x16x32_bf16 v[92:99], v[42:49], v[52:59], v[92:99]
    dd 0xbfc60012    ; 0091c: s_wait_dscnt 0x12
    dd 0xcc620074, 0x1dd2693c    ; 00920: v_wmma_f32_16x16x32_bf16 v[116:123], v[60:67], v[52:59], v[116:123]
    dd 0xbfc60010    ; 00928: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 0092c: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62008c, 0x1e326944    ; 00930: v_wmma_f32_16x16x32_bf16 v[140:147], v[68:75], v[52:59], v[140:147]
    dd 0xbfc6000c    ; 00938: s_wait_dscnt 0xc
    dd 0xcc62005c, 0x1d729954    ; 0093c: v_wmma_f32_16x16x32_bf16 v[92:99], v[84:91], v[76:83], v[92:99]
    dd 0xbfc6000a    ; 00944: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 00948: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620074, 0x1dd2990a    ; 0094c: v_wmma_f32_16x16x32_bf16 v[116:123], v[10:17], v[76:83], v[116:123]
    dd 0xbfc60008    ; 00954: s_wait_dscnt 0x8
    dd 0xcc62008c, 0x1e329964    ; 00958: v_wmma_f32_16x16x32_bf16 v[140:147], v[100:107], v[76:83], v[140:147]
    dd 0xbfc60004    ; 00960: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 00964: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62005c, 0x1d72d91a    ; 00968: v_wmma_f32_16x16x32_bf16 v[92:99], v[26:33], v[108:115], v[92:99]
    dd 0xbfc60002    ; 00970: s_wait_dscnt 0x2
    dd 0xcc620074, 0x1dd2d97c    ; 00974: v_wmma_f32_16x16x32_bf16 v[116:123], v[124:131], v[108:115], v[116:123]
    dd 0xbfc60000    ; 0097c: s_wait_dscnt 0x0
    dd 0xbf8704b7    ; 00980: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcc62008c, 0x1e32d984    ; 00984: v_wmma_f32_16x16x32_bf16 v[140:147], v[132:139], v[108:115], v[140:147]
    dd 0xbfc60000    ; 0098c: s_wait_dscnt 0x0
    dd 0xa992ff28, 0x00000400    ; 00990: s_add_nc_u64 s[18:19], s[40:41], 0x400
    dd 0x8b13ff13, 0x01ffffff    ; 00998: s_and_b32 s19, s19, 0x1ffffff
    dd 0xbf870499    ; 009a0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe93129f    ; 009a4: s_bitset1_b32 s19, 31
    dd 0xd0710001, 0x7c000000, 0x7c7c0810    ; 009a8: tensor_load_to_lds s[16:19], s[8:15]
    dd 0x7e000000    ; 009b4: v_nop
    dd 0xbe910015    ; 009b8: s_mov_b32 s17, s21
    dd 0xa992ff26, 0x00000400    ; 009bc: s_add_nc_u64 s[18:19], s[38:39], 0x400
    dd 0xbf870499    ; 009c4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b08ff13, 0x01ffffff    ; 009c8: s_and_b32 s8, s19, 0x1ffffff
    dd 0x8c13ff08, 0x80000000    ; 009d0: s_or_b32 s19, s8, 0x80000000
    dd 0xbfcb000a    ; 009d8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0010    ; 009dc: tensor_load_to_lds s[16:19], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 009e8: v_nop
    dd 0xbfcb0002    ; 009ec: s_wait_tensorcnt 0x2
    dd 0xbf884f9f    ; 009f0: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc3310, 0x0e000001    ; 009f4: ds_load_b128 v[14:17], v1 offset:13072
    dd 0xdbfc8500, 0x12000003    ; 009fc: ds_load_b128 v[18:21], v3 offset:34048
    dd 0xdbfc8510, 0x16000003    ; 00a04: ds_load_b128 v[22:25], v3 offset:34064
    dd 0xdbfc3300, 0x0a000001    ; 00a0c: ds_load_b128 v[10:13], v1 offset:13056
    dd 0xbf882f9f    ; 00a14: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc4400, 0x1a000001    ; 00a18: ds_load_b128 v[26:29], v1 offset:17408
    dd 0xdbfc4410, 0x1e000001    ; 00a20: ds_load_b128 v[30:33], v1 offset:17424
    dd 0xdbfc5500, 0x22000001    ; 00a28: ds_load_b128 v[34:37], v1 offset:21760
    dd 0xdbfc5510, 0x26000001    ; 00a30: ds_load_b128 v[38:41], v1 offset:21776
    dd 0xdbfc3340, 0x2a000001    ; 00a38: ds_load_b128 v[42:45], v1 offset:13120
    dd 0xdbfc3350, 0x2e000001    ; 00a40: ds_load_b128 v[46:49], v1 offset:13136
    dd 0xdbfc8540, 0x34000003    ; 00a48: ds_load_b128 v[52:55], v3 offset:34112
    dd 0xdbfc8550, 0x38000003    ; 00a50: ds_load_b128 v[56:59], v3 offset:34128
    dd 0xdbfc4450, 0x40000001    ; 00a58: ds_load_b128 v[64:67], v1 offset:17488
    dd 0xdbfc4440, 0x3c000001    ; 00a60: ds_load_b128 v[60:63], v1 offset:17472
    dd 0xdbfc5550, 0x48000001    ; 00a68: ds_load_b128 v[72:75], v1 offset:21840
    dd 0xdbfc5540, 0x44000001    ; 00a70: ds_load_b128 v[68:71], v1 offset:21824
    dd 0xdbfc8590, 0x50000003    ; 00a78: ds_load_b128 v[80:83], v3 offset:34192
    dd 0xdbfc8580, 0x4c000003    ; 00a80: ds_load_b128 v[76:79], v3 offset:34176
    dd 0xdbfc3390, 0x58000001    ; 00a88: ds_load_b128 v[88:91], v1 offset:13200
    dd 0xbfc6000f    ; 00a90: s_wait_dscnt 0xf
    dd 0xcc62005c, 0x1d72250a    ; 00a94: v_wmma_f32_16x16x32_bf16 v[92:99], v[10:17], v[18:25], v[92:99]
    dd 0xdbfc3380, 0x54000001    ; 00a9c: ds_load_b128 v[84:87], v1 offset:13184
    dd 0xbf880f9f    ; 00aa4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc4490, 0x0e000001    ; 00aa8: ds_load_b128 v[14:17], v1 offset:17552
    dd 0xdbfc4480, 0x0a000001    ; 00ab0: ds_load_b128 v[10:13], v1 offset:17536
    dd 0xdbfc5590, 0x68000001    ; 00ab8: ds_load_b128 v[104:107], v1 offset:21904
    dd 0xdbfc5580, 0x64000001    ; 00ac0: ds_load_b128 v[100:103], v1 offset:21888
    dd 0xdbfc85d0, 0x70000003    ; 00ac8: ds_load_b128 v[112:115], v3 offset:34256
    dd 0xdbfc85c0, 0x6c000003    ; 00ad0: ds_load_b128 v[108:111], v3 offset:34240
    dd 0xbfc60014    ; 00ad8: s_wait_dscnt 0x14
    dd 0xcc620074, 0x1dd2251a    ; 00adc: v_wmma_f32_16x16x32_bf16 v[116:123], v[26:33], v[18:25], v[116:123]
    dd 0xbf880f9f    ; 00ae4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc33d0, 0x1e000001    ; 00ae8: ds_load_b128 v[30:33], v1 offset:13264
    dd 0xdbfc33c0, 0x1a000001    ; 00af0: ds_load_b128 v[26:29], v1 offset:13248
    dd 0xdbfc44d0, 0x80000001    ; 00af8: ds_load_b128 v[128:131], v1 offset:17616
    dd 0xdbfc44c0, 0x7c000001    ; 00b00: ds_load_b128 v[124:127], v1 offset:17600
    dd 0xdbfc55d0, 0x88000001    ; 00b08: ds_load_b128 v[136:139], v1 offset:21968
    dd 0xdbfc55c0, 0x84000001    ; 00b10: ds_load_b128 v[132:135], v1 offset:21952
    dd 0xbfc60018    ; 00b18: s_wait_dscnt 0x18
    dd 0xcc62008c, 0x1e322522    ; 00b1c: v_wmma_f32_16x16x32_bf16 v[140:147], v[34:41], v[18:25], v[140:147]
    dd 0xbfc60014    ; 00b24: s_wait_dscnt 0x14
    dd 0xcc62005c, 0x1d72692a    ; 00b28: v_wmma_f32_16x16x32_bf16 v[92:99], v[42:49], v[52:59], v[92:99]
    dd 0xbfc60012    ; 00b30: s_wait_dscnt 0x12
    dd 0xcc620074, 0x1dd2693c    ; 00b34: v_wmma_f32_16x16x32_bf16 v[116:123], v[60:67], v[52:59], v[116:123]
    dd 0xbfc60010    ; 00b3c: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 00b40: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62008c, 0x1e326944    ; 00b44: v_wmma_f32_16x16x32_bf16 v[140:147], v[68:75], v[52:59], v[140:147]
    dd 0xbfc6000c    ; 00b4c: s_wait_dscnt 0xc
    dd 0xcc62005c, 0x1d729954    ; 00b50: v_wmma_f32_16x16x32_bf16 v[92:99], v[84:91], v[76:83], v[92:99]
    dd 0xbfc6000a    ; 00b58: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 00b5c: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620074, 0x1dd2990a    ; 00b60: v_wmma_f32_16x16x32_bf16 v[116:123], v[10:17], v[76:83], v[116:123]
    dd 0xbfc60008    ; 00b68: s_wait_dscnt 0x8
    dd 0xcc62008c, 0x1e329964    ; 00b6c: v_wmma_f32_16x16x32_bf16 v[140:147], v[100:107], v[76:83], v[140:147]
    dd 0xbfc60004    ; 00b74: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 00b78: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62005c, 0x1d72d91a    ; 00b7c: v_wmma_f32_16x16x32_bf16 v[92:99], v[26:33], v[108:115], v[92:99]
    dd 0xbfc60002    ; 00b84: s_wait_dscnt 0x2
    dd 0xcc620074, 0x1dd2d97c    ; 00b88: v_wmma_f32_16x16x32_bf16 v[116:123], v[124:131], v[108:115], v[116:123]
    dd 0xbfc60000    ; 00b90: s_wait_dscnt 0x0
    dd 0xbf870007    ; 00b94: s_delay_alu instid0(TRANS32_DEP_3)
    dd 0xcc62008c, 0x1e32d984    ; 00b98: v_wmma_f32_16x16x32_bf16 v[140:147], v[132:139], v[108:115], v[140:147]
    dd 0xbfcb0000    ; 00ba0: s_wait_tensorcnt 0x0
    dd 0xbf884f9f    ; 00ba4: s_wait_alu depctr_va_vdst(4)
    dd 0xdbfc0010, 0x0e000001    ; 00ba8: ds_load_b128 v[14:17], v1 offset:16
    dd 0xdbfc7400, 0x12000003    ; 00bb0: ds_load_b128 v[18:21], v3 offset:29696
    dd 0xdbfc7410, 0x16000003    ; 00bb8: ds_load_b128 v[22:25], v3 offset:29712
    dd 0xdbfc0000, 0x0a000001    ; 00bc0: ds_load_b128 v[10:13], v1
    dd 0xbf882f9f    ; 00bc8: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc1100, 0x1a000001    ; 00bcc: ds_load_b128 v[26:29], v1 offset:4352
    dd 0xdbfc1110, 0x1e000001    ; 00bd4: ds_load_b128 v[30:33], v1 offset:4368
    dd 0xdbfc2200, 0x22000001    ; 00bdc: ds_load_b128 v[34:37], v1 offset:8704
    dd 0xdbfc2210, 0x26000001    ; 00be4: ds_load_b128 v[38:41], v1 offset:8720
    dd 0xdbfc0040, 0x2a000001    ; 00bec: ds_load_b128 v[42:45], v1 offset:64
    dd 0xdbfc0050, 0x2e000001    ; 00bf4: ds_load_b128 v[46:49], v1 offset:80
    dd 0xdbfc7440, 0x34000003    ; 00bfc: ds_load_b128 v[52:55], v3 offset:29760
    dd 0xdbfc7450, 0x38000003    ; 00c04: ds_load_b128 v[56:59], v3 offset:29776
    dd 0xdbfc1150, 0x40000001    ; 00c0c: ds_load_b128 v[64:67], v1 offset:4432
    dd 0xdbfc1140, 0x3c000001    ; 00c14: ds_load_b128 v[60:63], v1 offset:4416
    dd 0xdbfc2250, 0x48000001    ; 00c1c: ds_load_b128 v[72:75], v1 offset:8784
    dd 0xdbfc2240, 0x44000001    ; 00c24: ds_load_b128 v[68:71], v1 offset:8768
    dd 0xdbfc7490, 0x50000003    ; 00c2c: ds_load_b128 v[80:83], v3 offset:29840
    dd 0xdbfc7480, 0x4c000003    ; 00c34: ds_load_b128 v[76:79], v3 offset:29824
    dd 0xdbfc0090, 0x58000001    ; 00c3c: ds_load_b128 v[88:91], v1 offset:144
    dd 0xbfc6000f    ; 00c44: s_wait_dscnt 0xf
    dd 0xcc62005c, 0x1d72250a    ; 00c48: v_wmma_f32_16x16x32_bf16 v[92:99], v[10:17], v[18:25], v[92:99]
    dd 0xdbfc0080, 0x54000001    ; 00c50: ds_load_b128 v[84:87], v1 offset:128
    dd 0xbf880f9f    ; 00c58: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1190, 0x0e000001    ; 00c5c: ds_load_b128 v[14:17], v1 offset:4496
    dd 0xdbfc1180, 0x0a000001    ; 00c64: ds_load_b128 v[10:13], v1 offset:4480
    dd 0xdbfc2290, 0x68000001    ; 00c6c: ds_load_b128 v[104:107], v1 offset:8848
    dd 0xdbfc2280, 0x64000001    ; 00c74: ds_load_b128 v[100:103], v1 offset:8832
    dd 0xdbfc74d0, 0x70000003    ; 00c7c: ds_load_b128 v[112:115], v3 offset:29904
    dd 0xdbfc74c0, 0x6c000003    ; 00c84: ds_load_b128 v[108:111], v3 offset:29888
    dd 0xbfc60014    ; 00c8c: s_wait_dscnt 0x14
    dd 0xcc620074, 0x1dd2251a    ; 00c90: v_wmma_f32_16x16x32_bf16 v[116:123], v[26:33], v[18:25], v[116:123]
    dd 0xbf880f9f    ; 00c98: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc00d0, 0x1e000001    ; 00c9c: ds_load_b128 v[30:33], v1 offset:208
    dd 0xdbfc00c0, 0x1a000001    ; 00ca4: ds_load_b128 v[26:29], v1 offset:192
    dd 0xdbfc11d0, 0x80000001    ; 00cac: ds_load_b128 v[128:131], v1 offset:4560
    dd 0xdbfc11c0, 0x7c000001    ; 00cb4: ds_load_b128 v[124:127], v1 offset:4544
    dd 0xdbfc22d0, 0x88000001    ; 00cbc: ds_load_b128 v[136:139], v1 offset:8912
    dd 0xdbfc22c0, 0x84000001    ; 00cc4: ds_load_b128 v[132:135], v1 offset:8896
    dd 0xbfc60018    ; 00ccc: s_wait_dscnt 0x18
    dd 0xcc62008c, 0x1e322522    ; 00cd0: v_wmma_f32_16x16x32_bf16 v[140:147], v[34:41], v[18:25], v[140:147]
    dd 0xbfc60014    ; 00cd8: s_wait_dscnt 0x14
    dd 0xcc62005c, 0x1d72692a    ; 00cdc: v_wmma_f32_16x16x32_bf16 v[92:99], v[42:49], v[52:59], v[92:99]
    dd 0xbfc60012    ; 00ce4: s_wait_dscnt 0x12
    dd 0xcc620074, 0x1dd2693c    ; 00ce8: v_wmma_f32_16x16x32_bf16 v[116:123], v[60:67], v[52:59], v[116:123]
    dd 0xbfc60010    ; 00cf0: s_wait_dscnt 0x10
    dd 0xbf8703a7    ; 00cf4: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62008c, 0x1e326944    ; 00cf8: v_wmma_f32_16x16x32_bf16 v[140:147], v[68:75], v[52:59], v[140:147]
    dd 0xbfc6000c    ; 00d00: s_wait_dscnt 0xc
    dd 0xcc62005c, 0x1d729954    ; 00d04: v_wmma_f32_16x16x32_bf16 v[92:99], v[84:91], v[76:83], v[92:99]
    dd 0xbfc6000a    ; 00d0c: s_wait_dscnt 0xa
    dd 0xbf8703a7    ; 00d10: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc620074, 0x1dd2990a    ; 00d14: v_wmma_f32_16x16x32_bf16 v[116:123], v[10:17], v[76:83], v[116:123]
    dd 0xbfc60008    ; 00d1c: s_wait_dscnt 0x8
    dd 0xcc62008c, 0x1e329964    ; 00d20: v_wmma_f32_16x16x32_bf16 v[140:147], v[100:107], v[76:83], v[140:147]
    dd 0xbfc60004    ; 00d28: s_wait_dscnt 0x4
    dd 0xbf8703a7    ; 00d2c: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_1) | instid1(TRANS32_DEP_3)
    dd 0xcc62005c, 0x1d72d91a    ; 00d30: v_wmma_f32_16x16x32_bf16 v[92:99], v[26:33], v[108:115], v[92:99]
    dd 0xbfc60002    ; 00d38: s_wait_dscnt 0x2
    dd 0xcc620074, 0x1dd2d97c    ; 00d3c: v_wmma_f32_16x16x32_bf16 v[116:123], v[124:131], v[108:115], v[116:123]
    dd 0xbfc60000    ; 00d44: s_wait_dscnt 0x0
    dd 0xbf8704d7    ; 00d48: s_delay_alu instid0(TRANS32_DEP_3) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcc62008c, 0x1e32d984    ; 00d4c: v_wmma_f32_16x16x32_bf16 v[140:147], v[132:139], v[108:115], v[140:147]
    dd 0xbf88ff83    ; 00d54: s_wait_alu depctr_vm_vsrc(0)
    dd 0x160264ff, 0x000000c4    ; 00d58: v_mul_u32_u24_e32 v1, 0xc4, v50
    dd 0x30040081    ; 00d60: v_lshlrev_b32_e32 v2, 1, v0
    dd 0x9600ff24, 0xffffea40    ; 00d64: s_mul_i32 s0, s36, 0xffffea40
    dd 0x812c002c    ; 00d6c: s_add_co_i32 s44, s44, s0
    dd 0xbf870091    ; 00d70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360404a0    ; 00d74: v_and_b32_e32 v2, 32, v2
    dd 0xd6550001, 0x040a022c    ; 00d78: v_add3_u32 v1, s44, v1, v2
    dd 0xbf880f9f    ; 00d80: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380100, 0x005d5c01    ; 00d84: ds_store_2addr_b32 v1, v92, v93 offset1:1
    dd 0xd8380302, 0x005f5e01    ; 00d8c: ds_store_2addr_b32 v1, v94, v95 offset0:2 offset1:3
    dd 0xd8380504, 0x00616001    ; 00d94: ds_store_2addr_b32 v1, v96, v97 offset0:4 offset1:5
    dd 0xd8380706, 0x00636201    ; 00d9c: ds_store_2addr_b32 v1, v98, v99 offset0:6 offset1:7
    dd 0xd8381110, 0x00757401    ; 00da4: ds_store_2addr_b32 v1, v116, v117 offset0:16 offset1:17
    dd 0xd8381312, 0x00777601    ; 00dac: ds_store_2addr_b32 v1, v118, v119 offset0:18 offset1:19
    dd 0xd8381514, 0x00797801    ; 00db4: ds_store_2addr_b32 v1, v120, v121 offset0:20 offset1:21
    dd 0xd8381716, 0x007b7a01    ; 00dbc: ds_store_2addr_b32 v1, v122, v123 offset0:22 offset1:23
    dd 0xd8382120, 0x008d8c01    ; 00dc4: ds_store_2addr_b32 v1, v140, v141 offset0:32 offset1:33
    dd 0xd8382322, 0x008f8e01    ; 00dcc: ds_store_2addr_b32 v1, v142, v143 offset0:34 offset1:35
    dd 0xd8382524, 0x00919001    ; 00dd4: ds_store_2addr_b32 v1, v144, v145 offset0:36 offset1:37
    dd 0xd8382726, 0x00939201    ; 00ddc: ds_store_2addr_b32 v1, v146, v147 offset0:38 offset1:39
    dd 0xbe80007e    ; 00de4: s_mov_b32 s0, exec_lo
    dd 0x7d9800ff, 0x00000120    ; 00de8: v_cmpx_gt_u32_e32 0x120, v0
    dd 0xbfa5000e    ; 00df0: s_cbranch_execz 14
    dd 0xbf88ff83    ; 00df4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x02000084    ; 00df8: v_dual_mov_b32 v2, 0 :: v_dual_lshlrev_b32 v1, 4, v0
    dd 0x7c9800a0    ; 00e00: v_cmp_gt_u32_e32 vcc_lo, 32, v0
    dd 0xbf870002    ; 00e04: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca100102, 0x03040102    ; 00e08: v_dual_mov_b32 v3, v2 :: v_dual_mov_b32 v4, v2
    dd 0x7e0a0302    ; 00e10: v_mov_b32_e32 v5, v2
    dd 0xbf880f9f    ; 00e14: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c6200, 0x00000201    ; 00e18: ds_store_b128 v1, v[2:5] offset:25088
    dd 0x8b7e6a7e    ; 00e20: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xdb7c7200, 0x00000201    ; 00e24: ds_store_b128 v1, v[2:5] offset:29184
    dd 0x8c7e007e    ; 00e2c: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 00e30: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 00e34: s_barrier_signal -1
    dd 0x8b00457e    ; 00e38: s_and_b32 s0, exec_lo, s69
    dd 0xbf94ffff    ; 00e3c: s_barrier_wait 0xffff
    dd 0xbfa113a6    ; 00e40: s_cbranch_scc0 5030
    dd 0xbf88ff83    ; 00e44: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32020084    ; 00e48: v_lshrrev_b32_e32 v1, 4, v0
    dd 0x16306483    ; 00e4c: v_mul_u32_u24_e32 v24, 3, v50
    dd 0xbf42f246    ; 00e50: s_cmp_eq_f32 s70, 1.0
    dd 0xbf8700a1    ; 00e54: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x30143082    ; 00e58: v_lshlrev_b32_e32 v10, 2, v24
    dd 0x980080c1    ; 00e5c: s_cselect_b32 s0, -1, 0
    dd 0xd60b001e, 0x0429ff01, 0x000000c4    ; 00e60: v_mad_u32_u24 v30, v1, 0xc4, v10
    dd 0xbf870001    ; 00e6c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a083cff, 0x00000c40    ; 00e70: v_add_nc_u32_e32 v4, 0xc40, v30
    dd 0x4a123cff, 0x00001880    ; 00e78: v_add_nc_u32_e32 v9, 0x1880, v30
    dd 0x4a163cff, 0x000024c0    ; 00e80: v_add_nc_u32_e32 v11, 0x24c0, v30
    dd 0x4a203cff, 0x00003100    ; 00e88: v_add_nc_u32_e32 v16, 0x3100, v30
    dd 0x4a243cff, 0x00003d40    ; 00e90: v_add_nc_u32_e32 v18, 0x3d40, v30
    dd 0x4a283cff, 0x00004980    ; 00e98: v_add_nc_u32_e32 v20, 0x4980, v30
    dd 0x4a2c3cff, 0x000055c0    ; 00ea0: v_add_nc_u32_e32 v22, 0x55c0, v30
    dd 0xbf887f9f    ; 00ea8: s_wait_alu depctr_va_vdst(7)
    dd 0xd8dc0100, 0x0200001e    ; 00eac: ds_load_2addr_b32 v[2:3], v30 offset1:1
    dd 0xbf886f9f    ; 00eb4: s_wait_alu depctr_va_vdst(6)
    dd 0xd8dc0100, 0x04000004    ; 00eb8: ds_load_2addr_b32 v[4:5], v4 offset1:1
    dd 0xbf885f9f    ; 00ec0: s_wait_alu depctr_va_vdst(5)
    dd 0xd8dc0100, 0x0c000009    ; 00ec4: ds_load_2addr_b32 v[12:13], v9 offset1:1
    dd 0xbf884f9f    ; 00ecc: s_wait_alu depctr_va_vdst(4)
    dd 0xd8dc0100, 0x0e00000b    ; 00ed0: ds_load_2addr_b32 v[14:15], v11 offset1:1
    dd 0xbf883f9f    ; 00ed8: s_wait_alu depctr_va_vdst(3)
    dd 0xd8dc0100, 0x10000010    ; 00edc: ds_load_2addr_b32 v[16:17], v16 offset1:1
    dd 0xbf882f9f    ; 00ee4: s_wait_alu depctr_va_vdst(2)
    dd 0xd8dc0100, 0x12000012    ; 00ee8: ds_load_2addr_b32 v[18:19], v18 offset1:1
    dd 0xbf881f9f    ; 00ef0: s_wait_alu depctr_va_vdst(1)
    dd 0xd8dc0100, 0x14000014    ; 00ef4: ds_load_2addr_b32 v[20:21], v20 offset1:1
    dd 0xbf880f9f    ; 00efc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8dc0100, 0x16000016    ; 00f00: ds_load_2addr_b32 v[22:23], v22 offset1:1
    dd 0xbf88ff97    ; 00f08: s_wait_alu depctr_vm_vsrc(5)
    dd 0xd8d80008, 0x0900001e    ; 00f0c: ds_load_b32 v9, v30 offset:8
    dd 0xbf88ff97    ; 00f14: s_wait_alu depctr_vm_vsrc(5)
    dd 0xd8d80c48, 0x0b00001e    ; 00f18: ds_load_b32 v11, v30 offset:3144
    dd 0xd8d81888, 0x1900001e    ; 00f20: ds_load_b32 v25, v30 offset:6280
    dd 0xd8d824c8, 0x1a00001e    ; 00f28: ds_load_b32 v26, v30 offset:9416
    dd 0xd8d83108, 0x1b00001e    ; 00f30: ds_load_b32 v27, v30 offset:12552
    dd 0xd8d83d48, 0x1c00001e    ; 00f38: ds_load_b32 v28, v30 offset:15688
    dd 0xd8d84988, 0x1d00001e    ; 00f40: ds_load_b32 v29, v30 offset:18824
    dd 0xbf88ff83    ; 00f48: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d855c8, 0x1e00001e    ; 00f4c: ds_load_b32 v30, v30 offset:21960
    dd 0xbfc6000f    ; 00f54: s_wait_dscnt 0xf
    dd 0x06040480    ; 00f58: v_add_f32_e32 v2, 0, v2
    dd 0xbfc6000e    ; 00f5c: s_wait_dscnt 0xe
    dd 0xbf8700a1    ; 00f60: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06040902    ; 00f64: v_add_f32_e32 v2, v2, v4
    dd 0xbfc6000d    ; 00f68: s_wait_dscnt 0xd
    dd 0x06041902    ; 00f6c: v_add_f32_e32 v2, v2, v12
    dd 0xbfc6000c    ; 00f70: s_wait_dscnt 0xc
    dd 0xbf8700a1    ; 00f74: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06041d02    ; 00f78: v_add_f32_e32 v2, v2, v14
    dd 0xbfc6000b    ; 00f7c: s_wait_dscnt 0xb
    dd 0x06042102    ; 00f80: v_add_f32_e32 v2, v2, v16
    dd 0xbfc6000a    ; 00f84: s_wait_dscnt 0xa
    dd 0xbf8700a1    ; 00f88: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06042502    ; 00f8c: v_add_f32_e32 v2, v2, v18
    dd 0xbfc60009    ; 00f90: s_wait_dscnt 0x9
    dd 0x06042902    ; 00f94: v_add_f32_e32 v2, v2, v20
    dd 0xbfc60008    ; 00f98: s_wait_dscnt 0x8
    dd 0xbf870091    ; 00f9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06042d02    ; 00fa0: v_add_f32_e32 v2, v2, v22
    dd 0xd6fc7c04, 0x04088c46    ; 00fa4: v_div_scale_f32 v4, null, s70, s70, v2
    dd 0xd6fc6a0c, 0x04088d02    ; 00fac: v_div_scale_f32 v12, vcc_lo, v2, s70, v2
    dd 0xbf8702a2    ; 00fb4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e1c5504    ; 00fb8: v_rcp_f32_e32 v14, v4
    dd 0x7e000000    ; 00fbc: v_nop
    dd 0xd6130010, 0x23ca1d04    ; 00fc0: v_fma_f32 v16, -v4, v14, 1.0
    dd 0xbf870091    ; 00fc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x561c1d10    ; 00fcc: v_fmac_f32_e32 v14, v16, v14
    dd 0x10201d0c    ; 00fd0: v_mul_f32_e32 v16, v12, v14
    dd 0xbf870091    ; 00fd4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130012, 0x24322104    ; 00fd8: v_fma_f32 v18, -v4, v16, v12
    dd 0x56201d12    ; 00fe0: v_fmac_f32_e32 v16, v18, v14
    dd 0xbf870091    ; 00fe4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130004, 0x24322104    ; 00fe8: v_fma_f32 v4, -v4, v16, v12
    dd 0xd6370004, 0x04421d04    ; 00ff0: v_div_fmas_f32 v4, v4, v14, v16
    dd 0xbf870091    ; 00ff8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270004, 0x04088d04    ; 00ffc: v_div_fixup_f32 v4, v4, s70, v2
    dd 0xd5010002, 0x00020504    ; 01004: v_cndmask_b32_e64 v2, v4, v2, s0
    dd 0xbe82007e    ; 0100c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 01010: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c04ff, 0x41a00000    ; 01014: v_cmpx_nlt_f32_e32 0x41a00000, v2
    dd 0xbfa50050    ; 0101c: s_cbranch_execz 80
    dd 0xd5080104, 0x0201ff02, 0xbfb8aa3b    ; 01020: v_mul_f32_e64 v4, |v2|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff02, 0x42ce8ed0    ; 0102c: v_cmp_ngt_f32_e64 vcc_lo, |v2|, 0x42ce8ed0
    dd 0xd41e0101, 0x0201ff02, 0xc2b17218    ; 01038: v_cmp_nlt_f32_e64 s1, |v2|, 0xc2b17218
    dd 0xbf870123    ; 01044: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e1c4704    ; 01048: v_rndne_f32_e32 v14, v4
    dd 0xd6130110, 0x8411ff02, 0xbfb8aa3b    ; 0104c: v_fma_f32 v16, |v2|, 0xbfb8aa3b, -v4
    dd 0x08081d04    ; 01058: v_sub_f32_e32 v4, v4, v14
    dd 0xbf870122    ; 0105c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130110, 0x0441ff02, 0xb2a5705f    ; 01060: v_fma_f32 v16, |v2|, 0xb2a5705f, v16
    dd 0x7e1c110e    ; 0106c: v_cvt_i32_f32_e32 v14, v14
    dd 0x06082104    ; 01070: v_add_f32_e32 v4, v4, v16
    dd 0xbf8702a1    ; 01074: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e084b04    ; 01078: v_exp_f32_e32 v4, v4
    dd 0x7e000000    ; 0107c: v_nop
    dd 0xd71c0004, 0x02021d04    ; 01080: v_ldexp_f32 v4, v4, v14
    dd 0xbf870091    ; 01088: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02080880    ; 0108c: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0xd5010004, 0x000608ff, 0x7f800000    ; 01090: v_cndmask_b32_e64 v4, 0x7f800000, v4, s1
    dd 0xbe81007e    ; 0109c: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 010a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3608ff, 0x3c23d70a    ; 010a4: v_cmpx_ngt_f32_e32 0x3c23d70a, v4
    dd 0x8d01017e    ; 010ac: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5001e    ; 010b0: s_cbranch_execz 30
    dd 0x061808f2    ; 010b4: v_add_f32_e32 v12, 1.0, v4
    dd 0xbf870131    ; 010b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c2818ff, 0x00800000    ; 010bc: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v12
    dd 0xd501000e, 0x01a94080    ; 010c4: v_cndmask_b32_e64 v14, 0, 32, vcc_lo
    dd 0xd5010010, 0x01a9fe80, 0x41b17218    ; 010cc: v_cndmask_b32_e64 v16, 0, 0x41b17218, vcc_lo
    dd 0xd71c000c, 0x02021d0c    ; 010d8: v_ldexp_f32 v12, v12, v14
    dd 0xbf8702a1    ; 010e0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e184f0c    ; 010e4: v_log_f32_e32 v12, v12
    dd 0x7e000000    ; 010e8: v_nop
    dd 0x101c18ff, 0x3f317217    ; 010ec: v_mul_f32_e32 v14, 0x3f317217, v12
    dd 0xd411016a, 0x0201ff0c, 0x7f800000    ; 010f4: v_cmp_lt_f32_e64 vcc_lo, |v12|, 0x7f800000
    dd 0xbf870092    ; 01100: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130012, 0x8439ff0c, 0x3f317217    ; 01104: v_fma_f32 v18, v12, 0x3f317217, -v14
    dd 0x5824250c, 0x3377d1cf    ; 01110: v_fmamk_f32 v18, v12, 0x3377d1cf, v18
    dd 0xbf870091    ; 01118: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c250e    ; 0111c: v_add_f32_e32 v14, v14, v18
    dd 0x02181d0c    ; 01120: v_cndmask_b32_e32 v12, v12, v14, vcc_lo
    dd 0xbf870001    ; 01124: s_delay_alu instid0(VALU_DEP_1)
    dd 0x0818210c    ; 01128: v_sub_f32_e32 v12, v12, v16
    dd 0xbe813001    ; 0112c: s_and_not1_saveexec_b32 s1, s1
    dd 0x101808ff, 0xbeaaaaab    ; 01130: v_mul_f32_e32 v12, 0xbeaaaaab, v4
    dd 0xbf870091    ; 01138: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061818f0    ; 0113c: v_add_f32_e32 v12, 0.5, v12
    dd 0x10181904    ; 01140: v_mul_f32_e32 v12, v4, v12
    dd 0xbf870091    ; 01144: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x081818f2    ; 01148: v_sub_f32_e32 v12, 1.0, v12
    dd 0x10181904    ; 0114c: v_mul_f32_e32 v12, v4, v12
    dd 0x8c7e017e    ; 01150: s_or_b32 exec_lo, exec_lo, s1
    dd 0x2c040480    ; 01154: v_max_num_f32_e32 v2, 0, v2
    dd 0xbf870001    ; 01158: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06041902    ; 0115c: v_add_f32_e32 v2, v2, v12
    dd 0x8c7e027e    ; 01160: s_or_b32 exec_lo, exec_lo, s2
    dd 0x161c02ff, 0x000000c4    ; 01164: v_mul_u32_u24_e32 v14, 0xc4, v1
    dd 0x06060680    ; 0116c: v_add_f32_e32 v3, 0, v3
    dd 0xbf870091    ; 01170: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060b03    ; 01174: v_add_f32_e32 v3, v3, v5
    dd 0x06061b03    ; 01178: v_add_f32_e32 v3, v3, v13
    dd 0xbf870091    ; 0117c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06061f03    ; 01180: v_add_f32_e32 v3, v3, v15
    dd 0x06062303    ; 01184: v_add_f32_e32 v3, v3, v17
    dd 0xbf870091    ; 01188: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06062703    ; 0118c: v_add_f32_e32 v3, v3, v19
    dd 0x06062b03    ; 01190: v_add_f32_e32 v3, v3, v21
    dd 0xbf870091    ; 01194: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06062f03    ; 01198: v_add_f32_e32 v3, v3, v23
    dd 0xd6fc7c04, 0x040c8c46    ; 0119c: v_div_scale_f32 v4, null, s70, s70, v3
    dd 0xd6fc6a05, 0x040c8d03    ; 011a4: v_div_scale_f32 v5, vcc_lo, v3, s70, v3
    dd 0xbf8702a2    ; 011ac: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e185504    ; 011b0: v_rcp_f32_e32 v12, v4
    dd 0x7e000000    ; 011b4: v_nop
    dd 0xd613000d, 0x23ca1904    ; 011b8: v_fma_f32 v13, -v4, v12, 1.0
    dd 0xbf870091    ; 011c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5618190d    ; 011c4: v_fmac_f32_e32 v12, v13, v12
    dd 0x101a1905    ; 011c8: v_mul_f32_e32 v13, v5, v12
    dd 0xbf870091    ; 011cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000f, 0x24161b04    ; 011d0: v_fma_f32 v15, -v4, v13, v5
    dd 0x561a190f    ; 011d8: v_fmac_f32_e32 v13, v15, v12
    dd 0xbf870091    ; 011dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130004, 0x24161b04    ; 011e0: v_fma_f32 v4, -v4, v13, v5
    dd 0xd6370004, 0x04361904    ; 011e8: v_div_fmas_f32 v4, v4, v12, v13
    dd 0xbf870091    ; 011f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270004, 0x040c8d04    ; 011f4: v_div_fixup_f32 v4, v4, s70, v3
    dd 0xd5010003, 0x00020704    ; 011fc: v_cndmask_b32_e64 v3, v4, v3, s0
    dd 0xbe82007e    ; 01204: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 01208: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c06ff, 0x41a00000    ; 0120c: v_cmpx_nlt_f32_e32 0x41a00000, v3
    dd 0xbfa50050    ; 01214: s_cbranch_execz 80
    dd 0xd5080104, 0x0201ff03, 0xbfb8aa3b    ; 01218: v_mul_f32_e64 v4, |v3|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff03, 0x42ce8ed0    ; 01224: v_cmp_ngt_f32_e64 vcc_lo, |v3|, 0x42ce8ed0
    dd 0xd41e0101, 0x0201ff03, 0xc2b17218    ; 01230: v_cmp_nlt_f32_e64 s1, |v3|, 0xc2b17218
    dd 0xbf870123    ; 0123c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e184704    ; 01240: v_rndne_f32_e32 v12, v4
    dd 0xd613010d, 0x8411ff03, 0xbfb8aa3b    ; 01244: v_fma_f32 v13, |v3|, 0xbfb8aa3b, -v4
    dd 0x08081904    ; 01250: v_sub_f32_e32 v4, v4, v12
    dd 0xbf870122    ; 01254: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd613010d, 0x0435ff03, 0xb2a5705f    ; 01258: v_fma_f32 v13, |v3|, 0xb2a5705f, v13
    dd 0x7e18110c    ; 01264: v_cvt_i32_f32_e32 v12, v12
    dd 0x06081b04    ; 01268: v_add_f32_e32 v4, v4, v13
    dd 0xbf8702a1    ; 0126c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e084b04    ; 01270: v_exp_f32_e32 v4, v4
    dd 0x7e000000    ; 01274: v_nop
    dd 0xd71c0004, 0x02021904    ; 01278: v_ldexp_f32 v4, v4, v12
    dd 0xbf870091    ; 01280: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02080880    ; 01284: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0xd5010004, 0x000608ff, 0x7f800000    ; 01288: v_cndmask_b32_e64 v4, 0x7f800000, v4, s1
    dd 0xbe81007e    ; 01294: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 01298: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3608ff, 0x3c23d70a    ; 0129c: v_cmpx_ngt_f32_e32 0x3c23d70a, v4
    dd 0x8d01017e    ; 012a4: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5001e    ; 012a8: s_cbranch_execz 30
    dd 0x060a08f2    ; 012ac: v_add_f32_e32 v5, 1.0, v4
    dd 0xbf870131    ; 012b0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c280aff, 0x00800000    ; 012b4: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v5
    dd 0xd501000c, 0x01a94080    ; 012bc: v_cndmask_b32_e64 v12, 0, 32, vcc_lo
    dd 0xd501000d, 0x01a9fe80, 0x41b17218    ; 012c4: v_cndmask_b32_e64 v13, 0, 0x41b17218, vcc_lo
    dd 0xd71c0005, 0x02021905    ; 012d0: v_ldexp_f32 v5, v5, v12
    dd 0xbf8702a1    ; 012d8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0a4f05    ; 012dc: v_log_f32_e32 v5, v5
    dd 0x7e000000    ; 012e0: v_nop
    dd 0x10180aff, 0x3f317217    ; 012e4: v_mul_f32_e32 v12, 0x3f317217, v5
    dd 0xd411016a, 0x0201ff05, 0x7f800000    ; 012ec: v_cmp_lt_f32_e64 vcc_lo, |v5|, 0x7f800000
    dd 0xbf870092    ; 012f8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000f, 0x8431ff05, 0x3f317217    ; 012fc: v_fma_f32 v15, v5, 0x3f317217, -v12
    dd 0x581e1f05, 0x3377d1cf    ; 01308: v_fmamk_f32 v15, v5, 0x3377d1cf, v15
    dd 0xbf870091    ; 01310: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06181f0c    ; 01314: v_add_f32_e32 v12, v12, v15
    dd 0x020a1905    ; 01318: v_cndmask_b32_e32 v5, v5, v12, vcc_lo
    dd 0xbf870001    ; 0131c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x080a1b05    ; 01320: v_sub_f32_e32 v5, v5, v13
    dd 0xbe813001    ; 01324: s_and_not1_saveexec_b32 s1, s1
    dd 0x100a08ff, 0xbeaaaaab    ; 01328: v_mul_f32_e32 v5, 0xbeaaaaab, v4
    dd 0xbf870091    ; 01330: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060a0af0    ; 01334: v_add_f32_e32 v5, 0.5, v5
    dd 0x100a0b04    ; 01338: v_mul_f32_e32 v5, v4, v5
    dd 0xbf870091    ; 0133c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x080a0af2    ; 01340: v_sub_f32_e32 v5, 1.0, v5
    dd 0x100a0b04    ; 01344: v_mul_f32_e32 v5, v4, v5
    dd 0x8c7e017e    ; 01348: s_or_b32 exec_lo, exec_lo, s1
    dd 0x2c060680    ; 0134c: v_max_num_f32_e32 v3, 0, v3
    dd 0xbf870001    ; 01350: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06060b03    ; 01354: v_add_f32_e32 v3, v3, v5
    dd 0x8c7e027e    ; 01358: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60007    ; 0135c: s_wait_dscnt 0x7
    dd 0x06081280    ; 01360: v_add_f32_e32 v4, 0, v9
    dd 0xbfc60006    ; 01364: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 01368: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06081704    ; 0136c: v_add_f32_e32 v4, v4, v11
    dd 0xbfc60005    ; 01370: s_wait_dscnt 0x5
    dd 0x06083304    ; 01374: v_add_f32_e32 v4, v4, v25
    dd 0xbfc60004    ; 01378: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 0137c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06083504    ; 01380: v_add_f32_e32 v4, v4, v26
    dd 0xbfc60003    ; 01384: s_wait_dscnt 0x3
    dd 0x06083704    ; 01388: v_add_f32_e32 v4, v4, v27
    dd 0xbfc60002    ; 0138c: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 01390: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06083904    ; 01394: v_add_f32_e32 v4, v4, v28
    dd 0xbfc60001    ; 01398: s_wait_dscnt 0x1
    dd 0x06083b04    ; 0139c: v_add_f32_e32 v4, v4, v29
    dd 0xbfc60000    ; 013a0: s_wait_dscnt 0x0
    dd 0xbf870091    ; 013a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06083d04    ; 013a8: v_add_f32_e32 v4, v4, v30
    dd 0xd6fc7c05, 0x04108c46    ; 013ac: v_div_scale_f32 v5, null, s70, s70, v4
    dd 0xd6fc6a09, 0x04108d04    ; 013b4: v_div_scale_f32 v9, vcc_lo, v4, s70, v4
    dd 0xbf8702a2    ; 013bc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e165505    ; 013c0: v_rcp_f32_e32 v11, v5
    dd 0x7e000000    ; 013c4: v_nop
    dd 0xd613000c, 0x23ca1705    ; 013c8: v_fma_f32 v12, -v5, v11, 1.0
    dd 0xbf870091    ; 013d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5616170c    ; 013d4: v_fmac_f32_e32 v11, v12, v11
    dd 0x10181709    ; 013d8: v_mul_f32_e32 v12, v9, v11
    dd 0xbf870091    ; 013dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000d, 0x24261905    ; 013e0: v_fma_f32 v13, -v5, v12, v9
    dd 0x5618170d    ; 013e8: v_fmac_f32_e32 v12, v13, v11
    dd 0xbf870091    ; 013ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130005, 0x24261905    ; 013f0: v_fma_f32 v5, -v5, v12, v9
    dd 0xd6370005, 0x04321705    ; 013f8: v_div_fmas_f32 v5, v5, v11, v12
    dd 0xbf870091    ; 01400: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270005, 0x04108d05    ; 01404: v_div_fixup_f32 v5, v5, s70, v4
    dd 0xd5010004, 0x00020905    ; 0140c: v_cndmask_b32_e64 v4, v5, v4, s0
    dd 0xbe81007e    ; 01414: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 01418: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c08ff, 0x41a00000    ; 0141c: v_cmpx_nlt_f32_e32 0x41a00000, v4
    dd 0xbfa50050    ; 01424: s_cbranch_execz 80
    dd 0xd5080105, 0x0201ff04, 0xbfb8aa3b    ; 01428: v_mul_f32_e64 v5, |v4|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff04, 0x42ce8ed0    ; 01434: v_cmp_ngt_f32_e64 vcc_lo, |v4|, 0x42ce8ed0
    dd 0xd41e0100, 0x0201ff04, 0xc2b17218    ; 01440: v_cmp_nlt_f32_e64 s0, |v4|, 0xc2b17218
    dd 0xbf870123    ; 0144c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e164705    ; 01450: v_rndne_f32_e32 v11, v5
    dd 0xd613010c, 0x8415ff04, 0xbfb8aa3b    ; 01454: v_fma_f32 v12, |v4|, 0xbfb8aa3b, -v5
    dd 0x080a1705    ; 01460: v_sub_f32_e32 v5, v5, v11
    dd 0xbf870122    ; 01464: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd613010c, 0x0431ff04, 0xb2a5705f    ; 01468: v_fma_f32 v12, |v4|, 0xb2a5705f, v12
    dd 0x7e16110b    ; 01474: v_cvt_i32_f32_e32 v11, v11
    dd 0x060a1905    ; 01478: v_add_f32_e32 v5, v5, v12
    dd 0xbf8702a1    ; 0147c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0a4b05    ; 01480: v_exp_f32_e32 v5, v5
    dd 0x7e000000    ; 01484: v_nop
    dd 0xd71c0005, 0x02021705    ; 01488: v_ldexp_f32 v5, v5, v11
    dd 0xbf870091    ; 01490: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020a0a80    ; 01494: v_cndmask_b32_e32 v5, 0, v5, vcc_lo
    dd 0xd5010005, 0x00020aff, 0x7f800000    ; 01498: v_cndmask_b32_e64 v5, 0x7f800000, v5, s0
    dd 0xbe80007e    ; 014a4: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 014a8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d360aff, 0x3c23d70a    ; 014ac: v_cmpx_ngt_f32_e32 0x3c23d70a, v5
    dd 0x8d00007e    ; 014b4: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001e    ; 014b8: s_cbranch_execz 30
    dd 0x06120af2    ; 014bc: v_add_f32_e32 v9, 1.0, v5
    dd 0xbf870131    ; 014c0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c2812ff, 0x00800000    ; 014c4: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v9
    dd 0xd501000b, 0x01a94080    ; 014cc: v_cndmask_b32_e64 v11, 0, 32, vcc_lo
    dd 0xd501000c, 0x01a9fe80, 0x41b17218    ; 014d4: v_cndmask_b32_e64 v12, 0, 0x41b17218, vcc_lo
    dd 0xd71c0009, 0x02021709    ; 014e0: v_ldexp_f32 v9, v9, v11
    dd 0xbf8702a1    ; 014e8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e124f09    ; 014ec: v_log_f32_e32 v9, v9
    dd 0x7e000000    ; 014f0: v_nop
    dd 0x101612ff, 0x3f317217    ; 014f4: v_mul_f32_e32 v11, 0x3f317217, v9
    dd 0xd411016a, 0x0201ff09, 0x7f800000    ; 014fc: v_cmp_lt_f32_e64 vcc_lo, |v9|, 0x7f800000
    dd 0xbf870092    ; 01508: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000d, 0x842dff09, 0x3f317217    ; 0150c: v_fma_f32 v13, v9, 0x3f317217, -v11
    dd 0x581a1b09, 0x3377d1cf    ; 01518: v_fmamk_f32 v13, v9, 0x3377d1cf, v13
    dd 0xbf870091    ; 01520: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06161b0b    ; 01524: v_add_f32_e32 v11, v11, v13
    dd 0x02121709    ; 01528: v_cndmask_b32_e32 v9, v9, v11, vcc_lo
    dd 0xbf870001    ; 0152c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x08121909    ; 01530: v_sub_f32_e32 v9, v9, v12
    dd 0xbe803000    ; 01534: s_and_not1_saveexec_b32 s0, s0
    dd 0x10120aff, 0xbeaaaaab    ; 01538: v_mul_f32_e32 v9, 0xbeaaaaab, v5
    dd 0xbf870091    ; 01540: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061212f0    ; 01544: v_add_f32_e32 v9, 0.5, v9
    dd 0x10121305    ; 01548: v_mul_f32_e32 v9, v5, v9
    dd 0xbf870091    ; 0154c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x081212f2    ; 01550: v_sub_f32_e32 v9, 1.0, v9
    dd 0x10121305    ; 01554: v_mul_f32_e32 v9, v5, v9
    dd 0x8c7e007e    ; 01558: s_or_b32 exec_lo, exec_lo, s0
    dd 0x2c080880    ; 0155c: v_max_num_f32_e32 v4, 0, v4
    dd 0xbf870001    ; 01560: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06081304    ; 01564: v_add_f32_e32 v4, v4, v9
    dd 0x8c7e017e    ; 01568: s_or_b32 exec_lo, exec_lo, s1
    dd 0x7c2806ff, 0x0f800000    ; 0156c: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v3
    dd 0x100a06ff, 0x4f800000    ; 01574: v_mul_f32_e32 v5, 0x4f800000, v3
    dd 0xd4140000, 0x020204ff, 0x0f800000    ; 0157c: v_cmp_gt_f32_e64 s0, 0xf800000, v2
    dd 0x101204ff, 0x4f800000    ; 01588: v_mul_f32_e32 v9, 0x4f800000, v2
    dd 0xd4140001, 0x020208ff, 0x0f800000    ; 01590: v_cmp_gt_f32_e64 s1, 0xf800000, v4
    dd 0x101608ff, 0x4f800000    ; 0159c: v_mul_f32_e32 v11, 0x4f800000, v4
    dd 0xd4440005, 0x0202024b    ; 015a4: v_cmp_gt_i32_e64 s5, s75, v1
    dd 0x02060b03    ; 015ac: v_cndmask_b32_e32 v3, v3, v5, vcc_lo
    dd 0xbf870113    ; 015b0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249102, 0x00090104, 0x04010b02    ; 015b4: v_dual_cndmask_b32 v2, v2, v9, s0 :: v_dual_cndmask_b32 v4, v4, v11, s1
    dd 0x7e0a6703    ; 015c0: v_sqrt_f32_e32 v5, v3
    dd 0xd47e0002, 0x0201ff03, 0x00000260    ; 015c4: v_cmp_class_f32_e64 s2, v3, 0x260
    dd 0xbf8703c2    ; 015d0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(TRANS32_DEP_3)
    dd 0x7e126702    ; 015d4: v_sqrt_f32_e32 v9, v2
    dd 0xd47e0003, 0x0201ff02, 0x00000260    ; 015d8: v_cmp_class_f32_e64 s3, v2, 0x260
    dd 0x7e166704    ; 015e4: v_sqrt_f32_e32 v11, v4
    dd 0xd47e0004, 0x0201ff04, 0x00000260    ; 015e8: v_cmp_class_f32_e64 s4, v4, 0x260
    dd 0xcf4100c1, 0x00050081, 0x0d00050c    ; 015f4: v_dual_add_nc_u32 v12, -1, v5 :: v_dual_add_nc_u32 v13, 1, v5
    dd 0xbf870296    ; 01600: s_delay_alu instid0(TRANS32_DEP_2) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xcf4100c1, 0x00090081, 0x1000090f    ; 01604: v_dual_add_nc_u32 v15, -1, v9 :: v_dual_add_nc_u32 v16, 1, v9
    dd 0xcf4100c1, 0x000b0081, 0x12000b11    ; 01610: v_dual_add_nc_u32 v17, -1, v11 :: v_dual_add_nc_u32 v18, 1, v11
    dd 0xbf870193    ; 0161c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf4d310c, 0x0305130d, 0x14030513    ; 01620: v_dual_fma_f32 v19, -v12, v5, v3 :: v_dual_fma_f32 v20, -v13, v5, v3
    dd 0xcf4d310f, 0x02091310, 0x16020915    ; 0162c: v_dual_fma_f32 v21, -v15, v9, v2 :: v_dual_fma_f32 v22, -v16, v9, v2
    dd 0xbf870193    ; 01638: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf4d3111, 0x040b1312, 0x19040b17    ; 0163c: v_dual_fma_f32 v23, -v17, v11, v4 :: v_dual_fma_f32 v25, -v18, v11, v4
    dd 0xd4160006, 0x02022680    ; 01648: v_cmp_ge_f32_e64 s6, 0, v19
    dd 0xbf870214    ; 01650: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd4110007, 0x02022880    ; 01654: v_cmp_lt_f32_e64 s7, 0, v20
    dd 0xd4160008, 0x02022a80    ; 0165c: v_cmp_ge_f32_e64 s8, 0, v21
    dd 0xd4110009, 0x02022c80    ; 01664: v_cmp_lt_f32_e64 s9, 0, v22
    dd 0xd416000a, 0x02022e80    ; 0166c: v_cmp_ge_f32_e64 s10, 0, v23
    dd 0xd411000b, 0x02023280    ; 01674: v_cmp_lt_f32_e64 s11, 0, v25
    dd 0xd5010005, 0x001a1905    ; 0167c: v_cndmask_b32_e64 v5, v5, v12, s6
    dd 0xbf870113    ; 01684: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249109, 0x080f010b, 0x0b0a1109    ; 01688: v_dual_cndmask_b32 v9, v9, v15, s8 :: v_dual_cndmask_b32 v11, v11, v17, s10
    dd 0xd5010005, 0x001e1b05    ; 01694: v_cndmask_b32_e64 v5, v5, v13, s7
    dd 0xbf870112    ; 0169c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249109, 0x0910010b, 0x0b0b1209    ; 016a0: v_dual_cndmask_b32 v9, v9, v16, s9 :: v_dual_cndmask_b32 v11, v11, v18, s11
    dd 0x10180aff, 0x37800000    ; 016ac: v_mul_f32_e32 v12, 0x37800000, v5
    dd 0xbe8600ff, 0x37800000    ; 016b4: s_mov_b32 s6, 0x37800000
    dd 0xbf870482    ; 016bc: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf0c3006, 0x00090006, 0x0f000b0d    ; 016c0: v_dual_mul_f32 v13, s6, v9 :: v_dual_mul_f32 v15, s6, v11
    dd 0xbf870112    ; 016cc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x020a1905    ; 016d0: v_cndmask_b32_e32 v5, v5, v12, vcc_lo
    dd 0xcf249109, 0x000d010b, 0x0b010f09    ; 016d4: v_dual_cndmask_b32 v9, v9, v13, s0 :: v_dual_cndmask_b32 v11, v11, v15, s1
    dd 0xbf870112    ; 016e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010003, 0x000a0705    ; 016e4: v_cndmask_b32_e64 v3, v5, v3, s2
    dd 0xcf249109, 0x0302010b, 0x04040402    ; 016ec: v_dual_cndmask_b32 v2, v9, v2, s3 :: v_dual_cndmask_b32 v4, v11, v4, s4
    dd 0xbe802005    ; 016f8: s_and_saveexec_b32 s0, s5
    dd 0xbfa5000f    ; 016fc: s_cbranch_execz 15
    dd 0xcf408042, 0x00010080, 0x0b000005    ; 01700: v_dual_add_nc_u32 v5, s66, v1 :: v_dual_mov_b32 v11, 0
    dd 0xbf870091    ; 0170c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fb000c, 0x00c9ff05, 0x00000600    ; 01710: v_mad_nc_i64_i32 v[12:13], v5, 0x600, s[50:51]
    dd 0xd652000c, 0x04310422    ; 0171c: v_lshl_add_u64 v[12:13], s[34:35], 2, v[12:13]
    dd 0xbf870001    ; 01724: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5014150c    ; 01728: v_add_nc_u64_e32 v[10:11], v[12:13], v[10:11]
    dd 0xbf880f9f    ; 0172c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07007c, 0x01000000, 0x0000000a    ; 01730: global_store_b96 v[10:11], v[2:4], off
    dd 0xbfc50000    ; 0173c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01740: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc00000    ; 01744: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 01748: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf104108, 0x00040107, 0x0a000308    ; 0174c: v_dual_add_f32 v8, v8, v4 :: v_dual_add_f32 v10, v7, v3
    dd 0xcf112106, 0x00020081, 0x0640000c    ; 01758: v_dual_add_f32 v12, v6, v2 :: v_dual_bitop2_b32 v6, 1, v0 bitop3:0x40
    dd 0x360e0082    ; 01764: v_and_b32_e32 v7, 2, v0
    dd 0xbf870213    ; 01768: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7e1e02fa, 0xff016108    ; 0176c: v_mov_b32_dpp v15, v8 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e2002fa, 0xff01610a    ; 01774: v_mov_b32_dpp v16, v10 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870004    ; 0177c: s_delay_alu instid0(VALU_DEP_4)
    dd 0x7e7802fa, 0xff01610c    ; 01780: v_mov_b32_dpp v60, v12 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e2202fa, 0xff01620c    ; 01788: v_mov_b32_dpp v17, v12 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e2402fa, 0xff01620a    ; 01790: v_mov_b32_dpp v18, v10 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e2602fa, 0xff016208    ; 01798: v_mov_b32_dpp v19, v8 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e2802fa, 0xff01630c    ; 017a0: v_mov_b32_dpp v20, v12 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e2a02fa, 0xff01630a    ; 017a8: v_mov_b32_dpp v21, v10 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e2c02fa, 0xff016308    ; 017b0: v_mov_b32_dpp v22, v8 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e2e02fa, 0xff01640c    ; 017b8: v_mov_b32_dpp v23, v12 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff01640a    ; 017c0: v_mov_b32_dpp v25, v10 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3402fa, 0xff016408    ; 017c8: v_mov_b32_dpp v26, v8 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3602fa, 0xff01650c    ; 017d0: v_mov_b32_dpp v27, v12 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e3802fa, 0xff01650a    ; 017d8: v_mov_b32_dpp v28, v10 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff016508    ; 017e0: v_mov_b32_dpp v29, v8 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e3c02fa, 0xff01660c    ; 017e8: v_mov_b32_dpp v30, v12 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e3e02fa, 0xff01660a    ; 017f0: v_mov_b32_dpp v31, v10 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e4002fa, 0xff016608    ; 017f8: v_mov_b32_dpp v32, v8 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e4202fa, 0xff01670c    ; 01800: v_mov_b32_dpp v33, v12 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e4402fa, 0xff01670a    ; 01808: v_mov_b32_dpp v34, v10 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e4602fa, 0xff016708    ; 01810: v_mov_b32_dpp v35, v8 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e4802fa, 0xff01680c    ; 01818: v_mov_b32_dpp v36, v12 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e4a02fa, 0xff01680a    ; 01820: v_mov_b32_dpp v37, v10 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e4c02fa, 0xff016808    ; 01828: v_mov_b32_dpp v38, v8 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e4e02fa, 0xff01690c    ; 01830: v_mov_b32_dpp v39, v12 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e5002fa, 0xff01690a    ; 01838: v_mov_b32_dpp v40, v10 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e5202fa, 0xff016908    ; 01840: v_mov_b32_dpp v41, v8 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e5402fa, 0xff016a0c    ; 01848: v_mov_b32_dpp v42, v12 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e5602fa, 0xff016a0a    ; 01850: v_mov_b32_dpp v43, v10 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e5802fa, 0xff016a08    ; 01858: v_mov_b32_dpp v44, v8 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e5a02fa, 0xff016b0c    ; 01860: v_mov_b32_dpp v45, v12 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e5c02fa, 0xff016b0a    ; 01868: v_mov_b32_dpp v46, v10 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e5e02fa, 0xff016b08    ; 01870: v_mov_b32_dpp v47, v8 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e6002fa, 0xff016c0c    ; 01878: v_mov_b32_dpp v48, v12 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e6202fa, 0xff016c0a    ; 01880: v_mov_b32_dpp v49, v10 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e6402fa, 0xff016c08    ; 01888: v_mov_b32_dpp v50, v8 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e6602fa, 0xff016d0c    ; 01890: v_mov_b32_dpp v51, v12 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e6802fa, 0xff016d0a    ; 01898: v_mov_b32_dpp v52, v10 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e6a02fa, 0xff016d08    ; 018a0: v_mov_b32_dpp v53, v8 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e6c02fa, 0xff016e0c    ; 018a8: v_mov_b32_dpp v54, v12 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e6e02fa, 0xff016e0a    ; 018b0: v_mov_b32_dpp v55, v10 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e7002fa, 0xff016e08    ; 018b8: v_mov_b32_dpp v56, v8 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e7202fa, 0xff016f0c    ; 018c0: v_mov_b32_dpp v57, v12 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e7402fa, 0xff016f0a    ; 018c8: v_mov_b32_dpp v58, v10 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e7602fa, 0xff016f08    ; 018d0: v_mov_b32_dpp v59, v8 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x36120084    ; 018d8: v_and_b32_e32 v9, 4, v0
    dd 0x36160088    ; 018dc: v_and_b32_e32 v11, 8, v0
    dd 0x160a02b0    ; 018e0: v_mul_u32_u24_e32 v5, 48, v1
    dd 0xd44a0001, 0x02020c80    ; 018e4: v_cmp_eq_u32_e64 s1, 0, v6
    dd 0xd44a0002, 0x02020e80    ; 018ec: v_cmp_eq_u32_e64 s2, 0, v7
    dd 0xd44a0003, 0x02021280    ; 018f4: v_cmp_eq_u32_e64 s3, 0, v9
    dd 0xd44a0004, 0x02021680    ; 018fc: v_cmp_eq_u32_e64 s4, 0, v11
    dd 0x9648ff3c, 0x00000180    ; 01904: s_mul_i32 s72, s60, 0x180
    dd 0xbebd2005    ; 0190c: s_and_saveexec_b32 s61, s5
    dd 0xbfa502d6    ; 01910: s_cbranch_execz 726
    dd 0x7c8218c1    ; 01914: v_cmp_lt_i32_e32 vcc_lo, -1, v12
    dd 0xd41d0000, 0x02021880    ; 01918: v_cmp_neq_f32_e64 s0, 0, v12
    dd 0xd4140006, 0x0202190a    ; 01920: v_cmp_gt_f32_e64 s6, v10, v12
    dd 0xd4140007, 0x02021908    ; 01928: v_cmp_gt_f32_e64 s7, v8, v12
    dd 0x4a123022    ; 01930: v_add_nc_u32_e32 v9, s34, v24
    dd 0xd5010006, 0x01a98281    ; 01934: v_cndmask_b32_e64 v6, 1, -1, vcc_lo
    dd 0xbec90080    ; 0193c: s_mov_b32 s73, 0
    dd 0xd501000b, 0x00190280    ; 01940: v_cndmask_b32_e64 v11, 0, 1, s6
    dd 0xd501000d, 0x001d0280    ; 01948: v_cndmask_b32_e64 v13, 0, 1, s7
    dd 0x86459f44    ; 01950: s_ashr_i32 s69, s68, 31
    dd 0x4a0e1906    ; 01954: v_add_nc_u32_e32 v7, v6, v12
    dd 0x964d864d    ; 01958: s_mul_i32 s77, s77, 6
    dd 0x84868248    ; 0195c: s_lshl_b64 s[6:7], s[72:73], 2
    dd 0xd6470006, 0x020a0a4d    ; 01960: v_add_lshl_u32 v6, s77, v5, 2
    dd 0xaa88ff44, 0x00003000    ; 01968: s_mul_u64 s[8:9], s[68:69], 0x3000
    dd 0xd501003d, 0x00020eff, 0x80000001    ; 01970: v_cndmask_b32_e64 v61, 0x80000001, v7, s0
    dd 0xa9860632    ; 0197c: s_add_nc_u64 s[6:7], s[50:51], s[6:7]
    dd 0xbf870122    ; 01980: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x340e0c9f    ; 01984: v_ashrrev_i32_e32 v7, 31, v6
    dd 0xa9860806    ; 01988: s_add_nc_u64 s[6:7], s[6:7], s[8:9]
    dd 0xcf24913d, 0x010c013d, 0x3f020c3e    ; 0198c: v_dual_cndmask_b32 v62, v61, v12, s1 :: v_dual_cndmask_b32 v63, v61, v12, s2
    dd 0xd5010040, 0x000e193d    ; 01998: v_cndmask_b32_e64 v64, v61, v12, s3
    dd 0xbf870223    ; 019a0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd6520006, 0x00190506    ; 019a4: v_lshl_add_u64 v[6:7], v[6:7], 2, s[6:7]
    dd 0xd501003d, 0x0012193d    ; 019ac: v_cndmask_b32_e64 v61, v61, v12, s4
    dd 0x7c22793e    ; 019b4: v_cmp_lt_f32_e32 vcc_lo, v62, v60
    dd 0xd4110000, 0x0202213e    ; 019b8: v_cmp_lt_f32_e64 s0, v62, v16
    dd 0xd4110006, 0x02021f3e    ; 019c0: v_cmp_lt_f32_e64 s6, v62, v15
    dd 0xd4110007, 0x0202233f    ; 019c8: v_cmp_lt_f32_e64 s7, v63, v17
    dd 0xd4110008, 0x0202253f    ; 019d0: v_cmp_lt_f32_e64 s8, v63, v18
    dd 0xd4110009, 0x0202273f    ; 019d8: v_cmp_lt_f32_e64 s9, v63, v19
    dd 0xd411000a, 0x0202293f    ; 019e0: v_cmp_lt_f32_e64 s10, v63, v20
    dd 0xd411000b, 0x02022b3f    ; 019e8: v_cmp_lt_f32_e64 s11, v63, v21
    dd 0xd411000c, 0x02022d3f    ; 019f0: v_cmp_lt_f32_e64 s12, v63, v22
    dd 0xd411000d, 0x02022f40    ; 019f8: v_cmp_lt_f32_e64 s13, v64, v23
    dd 0xd411000e, 0x02023340    ; 01a00: v_cmp_lt_f32_e64 s14, v64, v25
    dd 0xd411000f, 0x02023540    ; 01a08: v_cmp_lt_f32_e64 s15, v64, v26
    dd 0xd4110010, 0x02023740    ; 01a10: v_cmp_lt_f32_e64 s16, v64, v27
    dd 0xd4110011, 0x02023940    ; 01a18: v_cmp_lt_f32_e64 s17, v64, v28
    dd 0xd4110012, 0x02023b40    ; 01a20: v_cmp_lt_f32_e64 s18, v64, v29
    dd 0xd4110013, 0x02023d40    ; 01a28: v_cmp_lt_f32_e64 s19, v64, v30
    dd 0xd4110014, 0x02023f40    ; 01a30: v_cmp_lt_f32_e64 s20, v64, v31
    dd 0xd4110015, 0x02024140    ; 01a38: v_cmp_lt_f32_e64 s21, v64, v32
    dd 0xd4110016, 0x02024340    ; 01a40: v_cmp_lt_f32_e64 s22, v64, v33
    dd 0xd4110017, 0x02024540    ; 01a48: v_cmp_lt_f32_e64 s23, v64, v34
    dd 0xd4110018, 0x02024740    ; 01a50: v_cmp_lt_f32_e64 s24, v64, v35
    dd 0xd4110019, 0x0202493d    ; 01a58: v_cmp_lt_f32_e64 s25, v61, v36
    dd 0xd411001a, 0x02024b3d    ; 01a60: v_cmp_lt_f32_e64 s26, v61, v37
    dd 0xd411001b, 0x02024d3d    ; 01a68: v_cmp_lt_f32_e64 s27, v61, v38
    dd 0xd411001c, 0x02024f3d    ; 01a70: v_cmp_lt_f32_e64 s28, v61, v39
    dd 0xd411001d, 0x0202513d    ; 01a78: v_cmp_lt_f32_e64 s29, v61, v40
    dd 0xd411001e, 0x0202533d    ; 01a80: v_cmp_lt_f32_e64 s30, v61, v41
    dd 0xd411001f, 0x0202553d    ; 01a88: v_cmp_lt_f32_e64 s31, v61, v42
    dd 0xd4110021, 0x0202573d    ; 01a90: v_cmp_lt_f32_e64 s33, v61, v43
    dd 0xd4110022, 0x0202593d    ; 01a98: v_cmp_lt_f32_e64 s34, v61, v44
    dd 0xd4110023, 0x02025b3d    ; 01aa0: v_cmp_lt_f32_e64 s35, v61, v45
    dd 0xd4110024, 0x02025d3d    ; 01aa8: v_cmp_lt_f32_e64 s36, v61, v46
    dd 0xd4110025, 0x02025f3d    ; 01ab0: v_cmp_lt_f32_e64 s37, v61, v47
    dd 0xd4110026, 0x0202613d    ; 01ab8: v_cmp_lt_f32_e64 s38, v61, v48
    dd 0xd4110027, 0x0202633d    ; 01ac0: v_cmp_lt_f32_e64 s39, v61, v49
    dd 0xd4110028, 0x0202653d    ; 01ac8: v_cmp_lt_f32_e64 s40, v61, v50
    dd 0xd4110029, 0x0202673d    ; 01ad0: v_cmp_lt_f32_e64 s41, v61, v51
    dd 0xd411002a, 0x0202693d    ; 01ad8: v_cmp_lt_f32_e64 s42, v61, v52
    dd 0xd411002b, 0x02026b3d    ; 01ae0: v_cmp_lt_f32_e64 s43, v61, v53
    dd 0xd411002c, 0x02026d3d    ; 01ae8: v_cmp_lt_f32_e64 s44, v61, v54
    dd 0xd411002d, 0x02026f3d    ; 01af0: v_cmp_lt_f32_e64 s45, v61, v55
    dd 0xd411002e, 0x0202713d    ; 01af8: v_cmp_lt_f32_e64 s46, v61, v56
    dd 0xd411002f, 0x0202733d    ; 01b00: v_cmp_lt_f32_e64 s47, v61, v57
    dd 0xd4110030, 0x0202753d    ; 01b08: v_cmp_lt_f32_e64 s48, v61, v58
    dd 0xd4110031, 0x0202773d    ; 01b10: v_cmp_lt_f32_e64 s49, v61, v59
    dd 0xd5207c0b, 0x01aa170d    ; 01b18: v_add_co_ci_u32_e64 v11, null, v13, v11, vcc_lo
    dd 0xd501000d, 0x00010280    ; 01b20: v_cndmask_b32_e64 v13, 0, 1, s0
    dd 0xd501003d, 0x001d0280    ; 01b28: v_cndmask_b32_e64 v61, 0, 1, s7
    dd 0xd501003e, 0x00250280    ; 01b30: v_cndmask_b32_e64 v62, 0, 1, s9
    dd 0xd501003f, 0x002d0280    ; 01b38: v_cndmask_b32_e64 v63, 0, 1, s11
    dd 0xd5010040, 0x00350280    ; 01b40: v_cndmask_b32_e64 v64, 0, 1, s13
    dd 0xd5010041, 0x003d0280    ; 01b48: v_cndmask_b32_e64 v65, 0, 1, s15
    dd 0xd5010042, 0x00450280    ; 01b50: v_cndmask_b32_e64 v66, 0, 1, s17
    dd 0xd5010043, 0x004d0280    ; 01b58: v_cndmask_b32_e64 v67, 0, 1, s19
    dd 0xd5010044, 0x00550280    ; 01b60: v_cndmask_b32_e64 v68, 0, 1, s21
    dd 0xd5010045, 0x005d0280    ; 01b68: v_cndmask_b32_e64 v69, 0, 1, s23
    dd 0xd5010046, 0x00650280    ; 01b70: v_cndmask_b32_e64 v70, 0, 1, s25
    dd 0xd5010047, 0x006d0280    ; 01b78: v_cndmask_b32_e64 v71, 0, 1, s27
    dd 0xd5010048, 0x00750280    ; 01b80: v_cndmask_b32_e64 v72, 0, 1, s29
    dd 0xd5010049, 0x007d0280    ; 01b88: v_cndmask_b32_e64 v73, 0, 1, s31
    dd 0xd501004a, 0x00890280    ; 01b90: v_cndmask_b32_e64 v74, 0, 1, s34
    dd 0xd501004b, 0x00910280    ; 01b98: v_cndmask_b32_e64 v75, 0, 1, s36
    dd 0xd501004c, 0x00990280    ; 01ba0: v_cndmask_b32_e64 v76, 0, 1, s38
    dd 0xd501004d, 0x00a10280    ; 01ba8: v_cndmask_b32_e64 v77, 0, 1, s40
    dd 0xd501004e, 0x00a90280    ; 01bb0: v_cndmask_b32_e64 v78, 0, 1, s42
    dd 0xd501004f, 0x00b10280    ; 01bb8: v_cndmask_b32_e64 v79, 0, 1, s44
    dd 0xd5010050, 0x00b90280    ; 01bc0: v_cndmask_b32_e64 v80, 0, 1, s46
    dd 0xd5010051, 0x00c10280    ; 01bc8: v_cndmask_b32_e64 v81, 0, 1, s48
    dd 0xd5207c0b, 0x001a1b0b    ; 01bd0: v_add_co_ci_u32_e64 v11, null, v11, v13, s6
    dd 0xbf870091    ; 01bd8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0b, 0x00227b0b    ; 01bdc: v_add_co_ci_u32_e64 v11, null, v11, v61, s8
    dd 0xd5207c0b, 0x002a7d0b    ; 01be4: v_add_co_ci_u32_e64 v11, null, v11, v62, s10
    dd 0xbf870091    ; 01bec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0b, 0x00327f0b    ; 01bf0: v_add_co_ci_u32_e64 v11, null, v11, v63, s12
    dd 0xd5207c0b, 0x003a810b    ; 01bf8: v_add_co_ci_u32_e64 v11, null, v11, v64, s14
    dd 0xbf870091    ; 01c00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0b, 0x0042830b    ; 01c04: v_add_co_ci_u32_e64 v11, null, v11, v65, s16
    dd 0xd5207c0b, 0x004a850b    ; 01c0c: v_add_co_ci_u32_e64 v11, null, v11, v66, s18
    dd 0xbf870091    ; 01c14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0b, 0x0052870b    ; 01c18: v_add_co_ci_u32_e64 v11, null, v11, v67, s20
    dd 0xd5207c0b, 0x005a890b    ; 01c20: v_add_co_ci_u32_e64 v11, null, v11, v68, s22
    dd 0xbf870091    ; 01c28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0b, 0x00628b0b    ; 01c2c: v_add_co_ci_u32_e64 v11, null, v11, v69, s24
    dd 0xd5207c0b, 0x006a8d0b    ; 01c34: v_add_co_ci_u32_e64 v11, null, v11, v70, s26
    dd 0xbf870091    ; 01c3c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0b, 0x00728f0b    ; 01c40: v_add_co_ci_u32_e64 v11, null, v11, v71, s28
    dd 0xd5207c0b, 0x007a910b    ; 01c48: v_add_co_ci_u32_e64 v11, null, v11, v72, s30
    dd 0xbf870091    ; 01c50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0b, 0x0086930b    ; 01c54: v_add_co_ci_u32_e64 v11, null, v11, v73, s33
    dd 0xd5207c0b, 0x008e950b    ; 01c5c: v_add_co_ci_u32_e64 v11, null, v11, v74, s35
    dd 0xbf870091    ; 01c64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0b, 0x0096970b    ; 01c68: v_add_co_ci_u32_e64 v11, null, v11, v75, s37
    dd 0xd5207c0b, 0x009e990b    ; 01c70: v_add_co_ci_u32_e64 v11, null, v11, v76, s39
    dd 0xbf870091    ; 01c78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0b, 0x00a69b0b    ; 01c7c: v_add_co_ci_u32_e64 v11, null, v11, v77, s41
    dd 0xd5207c0b, 0x00ae9d0b    ; 01c84: v_add_co_ci_u32_e64 v11, null, v11, v78, s43
    dd 0xbf870091    ; 01c8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0b, 0x00b69f0b    ; 01c90: v_add_co_ci_u32_e64 v11, null, v11, v79, s45
    dd 0xd5207c0b, 0x00bea10b    ; 01c98: v_add_co_ci_u32_e64 v11, null, v11, v80, s47
    dd 0xbf870001    ; 01ca0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5207c0b, 0x00c6a30b    ; 01ca4: v_add_co_ci_u32_e64 v11, null, v11, v81, s49
    dd 0xbe80007e    ; 01cac: s_mov_b32 s0, exec_lo
    dd 0x7d981686    ; 01cb0: v_cmpx_gt_u32_e32 6, v11
    dd 0xbfa5000e    ; 01cb4: s_cbranch_execz 14
    dd 0xca220080, 0x3f3e1682    ; 01cb8: v_dual_mov_b32 v63, 0 :: v_dual_lshlrev_b32 v62, 2, v11
    dd 0x7e1a0302    ; 01cc0: v_mov_b32_e32 v13, v2
    dd 0xbf870002    ; 01cc4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd652003e, 0x0419053e    ; 01cc8: v_lshl_add_u64 v[62:63], v[62:63], 2, v[6:7]
    dd 0xbf880f9f    ; 01cd0: s_wait_alu depctr_va_vdst(0)
    dd 0xee06c07c, 0x06080000, 0x0030003e    ; 01cd4: global_store_b64 v[62:63], v[12:13], off offset:12288 scope:SCOPE_DEV
    dd 0xbfc50000    ; 01ce0: s_wait_xcnt 0x0
    dd 0xee06807c, 0x04880000, 0x0030083e    ; 01ce4: global_store_b32 v[62:63], v9, off offset:12296 scope:SCOPE_DEV
    dd 0xbfc50000    ; 01cf0: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 01cf4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x7c8214c1    ; 01cf8: v_cmp_lt_i32_e32 vcc_lo, -1, v10
    dd 0xd41d0000, 0x02021480    ; 01cfc: v_cmp_neq_f32_e64 s0, 0, v10
    dd 0xd4160006, 0x0202150c    ; 01d04: v_cmp_ge_f32_e64 s6, v12, v10
    dd 0xd4140007, 0x02021508    ; 01d0c: v_cmp_gt_f32_e64 s7, v8, v10
    dd 0xd5010002, 0x01a98281    ; 01d14: v_cndmask_b32_e64 v2, 1, -1, vcc_lo
    dd 0xbf8701a3    ; 01d1c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd501000b, 0x00190280    ; 01d20: v_cndmask_b32_e64 v11, 0, 1, s6
    dd 0xbf88ff87    ; 01d28: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd501000d, 0x001d0280    ; 01d2c: v_cndmask_b32_e64 v13, 0, 1, s7
    dd 0xbf870093    ; 01d34: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a041502    ; 01d38: v_add_nc_u32_e32 v2, v2, v10
    dd 0xd5010002, 0x000204ff, 0x80000001    ; 01d3c: v_cndmask_b32_e64 v2, 0x80000001, v2, s0
    dd 0xbf88ff83    ; 01d48: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870121    ; 01d4c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf249102, 0x010a0102, 0x3e020a3d    ; 01d50: v_dual_cndmask_b32 v61, v2, v10, s1 :: v_dual_cndmask_b32 v62, v2, v10, s2
    dd 0xcf249102, 0x030a0102, 0x02040a3f    ; 01d5c: v_dual_cndmask_b32 v63, v2, v10, s3 :: v_dual_cndmask_b32 v2, v2, v10, s4
    dd 0x7c22793d    ; 01d68: v_cmp_lt_f32_e32 vcc_lo, v61, v60
    dd 0xd4110000, 0x0202213d    ; 01d6c: v_cmp_lt_f32_e64 s0, v61, v16
    dd 0xd4110006, 0x02021f3d    ; 01d74: v_cmp_lt_f32_e64 s6, v61, v15
    dd 0xd4110007, 0x0202233e    ; 01d7c: v_cmp_lt_f32_e64 s7, v62, v17
    dd 0xd4110008, 0x0202253e    ; 01d84: v_cmp_lt_f32_e64 s8, v62, v18
    dd 0xd4110009, 0x0202273e    ; 01d8c: v_cmp_lt_f32_e64 s9, v62, v19
    dd 0xd411000a, 0x0202293e    ; 01d94: v_cmp_lt_f32_e64 s10, v62, v20
    dd 0xd411000b, 0x02022b3e    ; 01d9c: v_cmp_lt_f32_e64 s11, v62, v21
    dd 0xd411000c, 0x02022d3e    ; 01da4: v_cmp_lt_f32_e64 s12, v62, v22
    dd 0xd411000d, 0x02022f3f    ; 01dac: v_cmp_lt_f32_e64 s13, v63, v23
    dd 0xd411000e, 0x0202333f    ; 01db4: v_cmp_lt_f32_e64 s14, v63, v25
    dd 0xd411000f, 0x0202353f    ; 01dbc: v_cmp_lt_f32_e64 s15, v63, v26
    dd 0xd4110010, 0x0202373f    ; 01dc4: v_cmp_lt_f32_e64 s16, v63, v27
    dd 0xd4110011, 0x0202393f    ; 01dcc: v_cmp_lt_f32_e64 s17, v63, v28
    dd 0xd4110012, 0x02023b3f    ; 01dd4: v_cmp_lt_f32_e64 s18, v63, v29
    dd 0xd4110013, 0x02023d3f    ; 01ddc: v_cmp_lt_f32_e64 s19, v63, v30
    dd 0xd4110014, 0x02023f3f    ; 01de4: v_cmp_lt_f32_e64 s20, v63, v31
    dd 0xd4110015, 0x0202413f    ; 01dec: v_cmp_lt_f32_e64 s21, v63, v32
    dd 0xd4110016, 0x0202433f    ; 01df4: v_cmp_lt_f32_e64 s22, v63, v33
    dd 0xd4110017, 0x0202453f    ; 01dfc: v_cmp_lt_f32_e64 s23, v63, v34
    dd 0xd4110018, 0x0202473f    ; 01e04: v_cmp_lt_f32_e64 s24, v63, v35
    dd 0xd4110019, 0x02024902    ; 01e0c: v_cmp_lt_f32_e64 s25, v2, v36
    dd 0xd411001a, 0x02024b02    ; 01e14: v_cmp_lt_f32_e64 s26, v2, v37
    dd 0xd411001b, 0x02024d02    ; 01e1c: v_cmp_lt_f32_e64 s27, v2, v38
    dd 0xd411001c, 0x02024f02    ; 01e24: v_cmp_lt_f32_e64 s28, v2, v39
    dd 0xd411001d, 0x02025102    ; 01e2c: v_cmp_lt_f32_e64 s29, v2, v40
    dd 0xd411001e, 0x02025302    ; 01e34: v_cmp_lt_f32_e64 s30, v2, v41
    dd 0xd411001f, 0x02025502    ; 01e3c: v_cmp_lt_f32_e64 s31, v2, v42
    dd 0xd4110021, 0x02025702    ; 01e44: v_cmp_lt_f32_e64 s33, v2, v43
    dd 0xd4110022, 0x02025902    ; 01e4c: v_cmp_lt_f32_e64 s34, v2, v44
    dd 0xd4110023, 0x02025b02    ; 01e54: v_cmp_lt_f32_e64 s35, v2, v45
    dd 0xd4110024, 0x02025d02    ; 01e5c: v_cmp_lt_f32_e64 s36, v2, v46
    dd 0xd4110025, 0x02025f02    ; 01e64: v_cmp_lt_f32_e64 s37, v2, v47
    dd 0xd4110026, 0x02026102    ; 01e6c: v_cmp_lt_f32_e64 s38, v2, v48
    dd 0xd4110027, 0x02026302    ; 01e74: v_cmp_lt_f32_e64 s39, v2, v49
    dd 0xd4110028, 0x02026502    ; 01e7c: v_cmp_lt_f32_e64 s40, v2, v50
    dd 0xd4110029, 0x02026702    ; 01e84: v_cmp_lt_f32_e64 s41, v2, v51
    dd 0xd411002a, 0x02026902    ; 01e8c: v_cmp_lt_f32_e64 s42, v2, v52
    dd 0xd411002b, 0x02026b02    ; 01e94: v_cmp_lt_f32_e64 s43, v2, v53
    dd 0xd411002c, 0x02026d02    ; 01e9c: v_cmp_lt_f32_e64 s44, v2, v54
    dd 0xd411002d, 0x02026f02    ; 01ea4: v_cmp_lt_f32_e64 s45, v2, v55
    dd 0xd411002e, 0x02027102    ; 01eac: v_cmp_lt_f32_e64 s46, v2, v56
    dd 0xd411002f, 0x02027302    ; 01eb4: v_cmp_lt_f32_e64 s47, v2, v57
    dd 0xd4110030, 0x02027502    ; 01ebc: v_cmp_lt_f32_e64 s48, v2, v58
    dd 0xd4110031, 0x02027702    ; 01ec4: v_cmp_lt_f32_e64 s49, v2, v59
    dd 0xd5207c02, 0x01aa170d    ; 01ecc: v_add_co_ci_u32_e64 v2, null, v13, v11, vcc_lo
    dd 0xd501000b, 0x00010280    ; 01ed4: v_cndmask_b32_e64 v11, 0, 1, s0
    dd 0xd501000d, 0x001d0280    ; 01edc: v_cndmask_b32_e64 v13, 0, 1, s7
    dd 0xd501003d, 0x00250280    ; 01ee4: v_cndmask_b32_e64 v61, 0, 1, s9
    dd 0xd501003e, 0x002d0280    ; 01eec: v_cndmask_b32_e64 v62, 0, 1, s11
    dd 0xd501003f, 0x00350280    ; 01ef4: v_cndmask_b32_e64 v63, 0, 1, s13
    dd 0xd5010040, 0x003d0280    ; 01efc: v_cndmask_b32_e64 v64, 0, 1, s15
    dd 0xd5010041, 0x00450280    ; 01f04: v_cndmask_b32_e64 v65, 0, 1, s17
    dd 0xd5010042, 0x004d0280    ; 01f0c: v_cndmask_b32_e64 v66, 0, 1, s19
    dd 0xd5010043, 0x00550280    ; 01f14: v_cndmask_b32_e64 v67, 0, 1, s21
    dd 0xd5010044, 0x005d0280    ; 01f1c: v_cndmask_b32_e64 v68, 0, 1, s23
    dd 0xd5010045, 0x00650280    ; 01f24: v_cndmask_b32_e64 v69, 0, 1, s25
    dd 0xd5010046, 0x006d0280    ; 01f2c: v_cndmask_b32_e64 v70, 0, 1, s27
    dd 0xd5010047, 0x00750280    ; 01f34: v_cndmask_b32_e64 v71, 0, 1, s29
    dd 0xd5010048, 0x007d0280    ; 01f3c: v_cndmask_b32_e64 v72, 0, 1, s31
    dd 0xd5010049, 0x00890280    ; 01f44: v_cndmask_b32_e64 v73, 0, 1, s34
    dd 0xd501004a, 0x00910280    ; 01f4c: v_cndmask_b32_e64 v74, 0, 1, s36
    dd 0xd501004b, 0x00990280    ; 01f54: v_cndmask_b32_e64 v75, 0, 1, s38
    dd 0xd501004c, 0x00a10280    ; 01f5c: v_cndmask_b32_e64 v76, 0, 1, s40
    dd 0xd501004d, 0x00a90280    ; 01f64: v_cndmask_b32_e64 v77, 0, 1, s42
    dd 0xd501004e, 0x00b10280    ; 01f6c: v_cndmask_b32_e64 v78, 0, 1, s44
    dd 0xd501004f, 0x00b90280    ; 01f74: v_cndmask_b32_e64 v79, 0, 1, s46
    dd 0xd5010050, 0x00c10280    ; 01f7c: v_cndmask_b32_e64 v80, 0, 1, s48
    dd 0xd5207c02, 0x001a1702    ; 01f84: v_add_co_ci_u32_e64 v2, null, v2, v11, s6
    dd 0xbf870091    ; 01f8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00221b02    ; 01f90: v_add_co_ci_u32_e64 v2, null, v2, v13, s8
    dd 0xd5207c02, 0x002a7b02    ; 01f98: v_add_co_ci_u32_e64 v2, null, v2, v61, s10
    dd 0xbf870091    ; 01fa0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00327d02    ; 01fa4: v_add_co_ci_u32_e64 v2, null, v2, v62, s12
    dd 0xd5207c02, 0x003a7f02    ; 01fac: v_add_co_ci_u32_e64 v2, null, v2, v63, s14
    dd 0xbf870091    ; 01fb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00428102    ; 01fb8: v_add_co_ci_u32_e64 v2, null, v2, v64, s16
    dd 0xd5207c02, 0x004a8302    ; 01fc0: v_add_co_ci_u32_e64 v2, null, v2, v65, s18
    dd 0xbf870091    ; 01fc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00528502    ; 01fcc: v_add_co_ci_u32_e64 v2, null, v2, v66, s20
    dd 0xd5207c02, 0x005a8702    ; 01fd4: v_add_co_ci_u32_e64 v2, null, v2, v67, s22
    dd 0xbf870091    ; 01fdc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00628902    ; 01fe0: v_add_co_ci_u32_e64 v2, null, v2, v68, s24
    dd 0xd5207c02, 0x006a8b02    ; 01fe8: v_add_co_ci_u32_e64 v2, null, v2, v69, s26
    dd 0xbf870091    ; 01ff0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00728d02    ; 01ff4: v_add_co_ci_u32_e64 v2, null, v2, v70, s28
    dd 0xd5207c02, 0x007a8f02    ; 01ffc: v_add_co_ci_u32_e64 v2, null, v2, v71, s30
    dd 0xbf870091    ; 02004: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00869102    ; 02008: v_add_co_ci_u32_e64 v2, null, v2, v72, s33
    dd 0xd5207c02, 0x008e9302    ; 02010: v_add_co_ci_u32_e64 v2, null, v2, v73, s35
    dd 0xbf870091    ; 02018: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00969502    ; 0201c: v_add_co_ci_u32_e64 v2, null, v2, v74, s37
    dd 0xd5207c02, 0x009e9702    ; 02024: v_add_co_ci_u32_e64 v2, null, v2, v75, s39
    dd 0xbf870091    ; 0202c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00a69902    ; 02030: v_add_co_ci_u32_e64 v2, null, v2, v76, s41
    dd 0xd5207c02, 0x00ae9b02    ; 02038: v_add_co_ci_u32_e64 v2, null, v2, v77, s43
    dd 0xbf870091    ; 02040: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00b69d02    ; 02044: v_add_co_ci_u32_e64 v2, null, v2, v78, s45
    dd 0xd5207c02, 0x00be9f02    ; 0204c: v_add_co_ci_u32_e64 v2, null, v2, v79, s47
    dd 0xbf870001    ; 02054: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5207c02, 0x00c6a102    ; 02058: v_add_co_ci_u32_e64 v2, null, v2, v80, s49
    dd 0xbe80007e    ; 02060: s_mov_b32 s0, exec_lo
    dd 0x7d980486    ; 02064: v_cmpx_gt_u32_e32 6, v2
    dd 0xbfa50011    ; 02068: s_cbranch_execz 17
    dd 0xcf411081, 0x00090082, 0x3e00020d    ; 0206c: v_dual_add_nc_u32 v13, 1, v9 :: v_dual_lshlrev_b32 v62, 2, v2
    dd 0xcf208080, 0x00000103, 0x0b00003f    ; 02078: v_dual_mov_b32 v63, 0 :: v_dual_mov_b32 v11, v3
    dd 0xbf870001    ; 02084: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x0419053e    ; 02088: v_lshl_add_u64 v[2:3], v[62:63], 2, v[6:7]
    dd 0xbf880f9f    ; 02090: s_wait_alu depctr_va_vdst(0)
    dd 0xee06c07c, 0x05080000, 0x00300002    ; 02094: global_store_b64 v[2:3], v[10:11], off offset:12288 scope:SCOPE_DEV
    dd 0xbfc50000    ; 020a0: s_wait_xcnt 0x0
    dd 0xee06807c, 0x06880000, 0x00300802    ; 020a4: global_store_b32 v[2:3], v13, off offset:12296 scope:SCOPE_DEV
    dd 0xbfc50000    ; 020b0: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 020b4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x7c8210c1    ; 020b8: v_cmp_lt_i32_e32 vcc_lo, -1, v8
    dd 0xd41d0000, 0x02021080    ; 020bc: v_cmp_neq_f32_e64 s0, 0, v8
    dd 0xd4160006, 0x0202110c    ; 020c4: v_cmp_ge_f32_e64 s6, v12, v8
    dd 0xd4160007, 0x0202110a    ; 020cc: v_cmp_ge_f32_e64 s7, v10, v8
    dd 0xbf88ff83    ; 020d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010002, 0x01a98281    ; 020d8: v_cndmask_b32_e64 v2, 1, -1, vcc_lo
    dd 0xbf870193    ; 020e0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5010003, 0x00190280    ; 020e4: v_cndmask_b32_e64 v3, 0, 1, s6
    dd 0xd501000a, 0x001d0280    ; 020ec: v_cndmask_b32_e64 v10, 0, 1, s7
    dd 0xbf870093    ; 020f4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a041102    ; 020f8: v_add_nc_u32_e32 v2, v2, v8
    dd 0xd5010002, 0x000204ff, 0x80000001    ; 020fc: v_cndmask_b32_e64 v2, 0x80000001, v2, s0
    dd 0xbf870121    ; 02108: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf249102, 0x01080102, 0x0c02080b    ; 0210c: v_dual_cndmask_b32 v11, v2, v8, s1 :: v_dual_cndmask_b32 v12, v2, v8, s2
    dd 0xcf249102, 0x03080102, 0x0204080d    ; 02118: v_dual_cndmask_b32 v13, v2, v8, s3 :: v_dual_cndmask_b32 v2, v2, v8, s4
    dd 0x7c22790b    ; 02124: v_cmp_lt_f32_e32 vcc_lo, v11, v60
    dd 0xd4110000, 0x0202210b    ; 02128: v_cmp_lt_f32_e64 s0, v11, v16
    dd 0xd4110006, 0x02021f0b    ; 02130: v_cmp_lt_f32_e64 s6, v11, v15
    dd 0xd4110007, 0x0202230c    ; 02138: v_cmp_lt_f32_e64 s7, v12, v17
    dd 0xd4110008, 0x0202250c    ; 02140: v_cmp_lt_f32_e64 s8, v12, v18
    dd 0xd4110009, 0x0202270c    ; 02148: v_cmp_lt_f32_e64 s9, v12, v19
    dd 0xd411000a, 0x0202290c    ; 02150: v_cmp_lt_f32_e64 s10, v12, v20
    dd 0xd411000b, 0x02022b0c    ; 02158: v_cmp_lt_f32_e64 s11, v12, v21
    dd 0xd411000c, 0x02022d0c    ; 02160: v_cmp_lt_f32_e64 s12, v12, v22
    dd 0xd411000d, 0x02022f0d    ; 02168: v_cmp_lt_f32_e64 s13, v13, v23
    dd 0xd411000e, 0x0202330d    ; 02170: v_cmp_lt_f32_e64 s14, v13, v25
    dd 0xd411000f, 0x0202350d    ; 02178: v_cmp_lt_f32_e64 s15, v13, v26
    dd 0xd4110010, 0x0202370d    ; 02180: v_cmp_lt_f32_e64 s16, v13, v27
    dd 0xd4110011, 0x0202390d    ; 02188: v_cmp_lt_f32_e64 s17, v13, v28
    dd 0xd4110012, 0x02023b0d    ; 02190: v_cmp_lt_f32_e64 s18, v13, v29
    dd 0xd4110013, 0x02023d0d    ; 02198: v_cmp_lt_f32_e64 s19, v13, v30
    dd 0xd4110014, 0x02023f0d    ; 021a0: v_cmp_lt_f32_e64 s20, v13, v31
    dd 0xd4110015, 0x0202410d    ; 021a8: v_cmp_lt_f32_e64 s21, v13, v32
    dd 0xd4110016, 0x0202430d    ; 021b0: v_cmp_lt_f32_e64 s22, v13, v33
    dd 0xd4110017, 0x0202450d    ; 021b8: v_cmp_lt_f32_e64 s23, v13, v34
    dd 0xd4110018, 0x0202470d    ; 021c0: v_cmp_lt_f32_e64 s24, v13, v35
    dd 0xd4110019, 0x02024902    ; 021c8: v_cmp_lt_f32_e64 s25, v2, v36
    dd 0xd411001a, 0x02024b02    ; 021d0: v_cmp_lt_f32_e64 s26, v2, v37
    dd 0xd411001b, 0x02024d02    ; 021d8: v_cmp_lt_f32_e64 s27, v2, v38
    dd 0xd411001c, 0x02024f02    ; 021e0: v_cmp_lt_f32_e64 s28, v2, v39
    dd 0xd411001d, 0x02025102    ; 021e8: v_cmp_lt_f32_e64 s29, v2, v40
    dd 0xd411001e, 0x02025302    ; 021f0: v_cmp_lt_f32_e64 s30, v2, v41
    dd 0xd411001f, 0x02025502    ; 021f8: v_cmp_lt_f32_e64 s31, v2, v42
    dd 0xd4110021, 0x02025702    ; 02200: v_cmp_lt_f32_e64 s33, v2, v43
    dd 0xd4110022, 0x02025902    ; 02208: v_cmp_lt_f32_e64 s34, v2, v44
    dd 0xd4110023, 0x02025b02    ; 02210: v_cmp_lt_f32_e64 s35, v2, v45
    dd 0xd4110024, 0x02025d02    ; 02218: v_cmp_lt_f32_e64 s36, v2, v46
    dd 0xd4110025, 0x02025f02    ; 02220: v_cmp_lt_f32_e64 s37, v2, v47
    dd 0xd4110026, 0x02026102    ; 02228: v_cmp_lt_f32_e64 s38, v2, v48
    dd 0xd4110027, 0x02026302    ; 02230: v_cmp_lt_f32_e64 s39, v2, v49
    dd 0xd4110028, 0x02026502    ; 02238: v_cmp_lt_f32_e64 s40, v2, v50
    dd 0xd4110029, 0x02026702    ; 02240: v_cmp_lt_f32_e64 s41, v2, v51
    dd 0xd411002a, 0x02026902    ; 02248: v_cmp_lt_f32_e64 s42, v2, v52
    dd 0xd411002b, 0x02026b02    ; 02250: v_cmp_lt_f32_e64 s43, v2, v53
    dd 0xd411002c, 0x02026d02    ; 02258: v_cmp_lt_f32_e64 s44, v2, v54
    dd 0xd411002d, 0x02026f02    ; 02260: v_cmp_lt_f32_e64 s45, v2, v55
    dd 0xd411002e, 0x02027102    ; 02268: v_cmp_lt_f32_e64 s46, v2, v56
    dd 0xd411002f, 0x02027302    ; 02270: v_cmp_lt_f32_e64 s47, v2, v57
    dd 0xd4110030, 0x02027502    ; 02278: v_cmp_lt_f32_e64 s48, v2, v58
    dd 0xd4110031, 0x02027702    ; 02280: v_cmp_lt_f32_e64 s49, v2, v59
    dd 0xd5207c02, 0x01aa1503    ; 02288: v_add_co_ci_u32_e64 v2, null, v3, v10, vcc_lo
    dd 0xd5010003, 0x00010280    ; 02290: v_cndmask_b32_e64 v3, 0, 1, s0
    dd 0xd501000a, 0x001d0280    ; 02298: v_cndmask_b32_e64 v10, 0, 1, s7
    dd 0xd501000b, 0x00250280    ; 022a0: v_cndmask_b32_e64 v11, 0, 1, s9
    dd 0xd501000c, 0x002d0280    ; 022a8: v_cndmask_b32_e64 v12, 0, 1, s11
    dd 0xd501000d, 0x00350280    ; 022b0: v_cndmask_b32_e64 v13, 0, 1, s13
    dd 0xd501000f, 0x003d0280    ; 022b8: v_cndmask_b32_e64 v15, 0, 1, s15
    dd 0xd5010010, 0x00450280    ; 022c0: v_cndmask_b32_e64 v16, 0, 1, s17
    dd 0xd5010011, 0x004d0280    ; 022c8: v_cndmask_b32_e64 v17, 0, 1, s19
    dd 0xd5010012, 0x00550280    ; 022d0: v_cndmask_b32_e64 v18, 0, 1, s21
    dd 0xd5010013, 0x005d0280    ; 022d8: v_cndmask_b32_e64 v19, 0, 1, s23
    dd 0xd5010014, 0x00650280    ; 022e0: v_cndmask_b32_e64 v20, 0, 1, s25
    dd 0xd5010015, 0x006d0280    ; 022e8: v_cndmask_b32_e64 v21, 0, 1, s27
    dd 0xd5010016, 0x00750280    ; 022f0: v_cndmask_b32_e64 v22, 0, 1, s29
    dd 0xd5010017, 0x007d0280    ; 022f8: v_cndmask_b32_e64 v23, 0, 1, s31
    dd 0xd5010019, 0x00890280    ; 02300: v_cndmask_b32_e64 v25, 0, 1, s34
    dd 0xd501001a, 0x00910280    ; 02308: v_cndmask_b32_e64 v26, 0, 1, s36
    dd 0xd501001b, 0x00990280    ; 02310: v_cndmask_b32_e64 v27, 0, 1, s38
    dd 0xd501001c, 0x00a10280    ; 02318: v_cndmask_b32_e64 v28, 0, 1, s40
    dd 0xd501001d, 0x00a90280    ; 02320: v_cndmask_b32_e64 v29, 0, 1, s42
    dd 0xd501001e, 0x00b10280    ; 02328: v_cndmask_b32_e64 v30, 0, 1, s44
    dd 0xd501001f, 0x00b90280    ; 02330: v_cndmask_b32_e64 v31, 0, 1, s46
    dd 0xd5010020, 0x00c10280    ; 02338: v_cndmask_b32_e64 v32, 0, 1, s48
    dd 0xd5207c02, 0x001a0702    ; 02340: v_add_co_ci_u32_e64 v2, null, v2, v3, s6
    dd 0xbf870091    ; 02348: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00221502    ; 0234c: v_add_co_ci_u32_e64 v2, null, v2, v10, s8
    dd 0xd5207c02, 0x002a1702    ; 02354: v_add_co_ci_u32_e64 v2, null, v2, v11, s10
    dd 0xbf870091    ; 0235c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00321902    ; 02360: v_add_co_ci_u32_e64 v2, null, v2, v12, s12
    dd 0xd5207c02, 0x003a1b02    ; 02368: v_add_co_ci_u32_e64 v2, null, v2, v13, s14
    dd 0xbf870091    ; 02370: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00421f02    ; 02374: v_add_co_ci_u32_e64 v2, null, v2, v15, s16
    dd 0xd5207c02, 0x004a2102    ; 0237c: v_add_co_ci_u32_e64 v2, null, v2, v16, s18
    dd 0xbf870091    ; 02384: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00522302    ; 02388: v_add_co_ci_u32_e64 v2, null, v2, v17, s20
    dd 0xd5207c02, 0x005a2502    ; 02390: v_add_co_ci_u32_e64 v2, null, v2, v18, s22
    dd 0xbf870091    ; 02398: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00622702    ; 0239c: v_add_co_ci_u32_e64 v2, null, v2, v19, s24
    dd 0xd5207c02, 0x006a2902    ; 023a4: v_add_co_ci_u32_e64 v2, null, v2, v20, s26
    dd 0xbf870091    ; 023ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00722b02    ; 023b0: v_add_co_ci_u32_e64 v2, null, v2, v21, s28
    dd 0xd5207c02, 0x007a2d02    ; 023b8: v_add_co_ci_u32_e64 v2, null, v2, v22, s30
    dd 0xbf870091    ; 023c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00862f02    ; 023c4: v_add_co_ci_u32_e64 v2, null, v2, v23, s33
    dd 0xd5207c02, 0x008e3302    ; 023cc: v_add_co_ci_u32_e64 v2, null, v2, v25, s35
    dd 0xbf870091    ; 023d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00963502    ; 023d8: v_add_co_ci_u32_e64 v2, null, v2, v26, s37
    dd 0xd5207c02, 0x009e3702    ; 023e0: v_add_co_ci_u32_e64 v2, null, v2, v27, s39
    dd 0xbf870091    ; 023e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00a63902    ; 023ec: v_add_co_ci_u32_e64 v2, null, v2, v28, s41
    dd 0xd5207c02, 0x00ae3b02    ; 023f4: v_add_co_ci_u32_e64 v2, null, v2, v29, s43
    dd 0xbf870091    ; 023fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00b63d02    ; 02400: v_add_co_ci_u32_e64 v2, null, v2, v30, s45
    dd 0xd5207c02, 0x00be3f02    ; 02408: v_add_co_ci_u32_e64 v2, null, v2, v31, s47
    dd 0xbf870091    ; 02410: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x00c64102    ; 02414: v_add_co_ci_u32_e64 v2, null, v2, v32, s49
    dd 0x7c980486    ; 0241c: v_cmp_gt_u32_e32 vcc_lo, 6, v2
    dd 0x8b7e6a7e    ; 02420: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50011    ; 02424: s_cbranch_execz 17
    dd 0xcf411082, 0x00090082, 0x0200020a    ; 02428: v_dual_add_nc_u32 v10, 2, v9 :: v_dual_lshlrev_b32 v2, 2, v2
    dd 0xcf208080, 0x00000104, 0x09000003    ; 02434: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v9, v4
    dd 0xbf870001    ; 02440: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x04190502    ; 02444: v_lshl_add_u64 v[2:3], v[2:3], 2, v[6:7]
    dd 0xbf880f9f    ; 0244c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06c07c, 0x04080000, 0x00300002    ; 02450: global_store_b64 v[2:3], v[8:9], off offset:12288 scope:SCOPE_DEV
    dd 0xbfc50000    ; 0245c: s_wait_xcnt 0x0
    dd 0xee06807c, 0x05080000, 0x00300802    ; 02460: global_store_b32 v[2:3], v10, off offset:12296 scope:SCOPE_DEV
    dd 0xbfc50000    ; 0246c: s_wait_xcnt 0x0
    dd 0x8c7e3d7e    ; 02470: s_or_b32 exec_lo, exec_lo, s61
    dd 0xbfc10000    ; 02474: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 02478: s_barrier_signal -1
    dd 0xd44a0000, 0x02020080    ; 0247c: v_cmp_eq_u32_e64 s0, 0, v0
    dd 0xbf94ffff    ; 02484: s_barrier_wait 0xffff
    dd 0xbe862000    ; 02488: s_and_saveexec_b32 s6, s0
    dd 0xbfa50014    ; 0248c: s_cbranch_execz 20
    dd 0xbf88ff83    ; 02490: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca1000ff, 0x02020044, 0x0004b400    ; 02494: v_dual_mov_b32 v2, 0x4b400 :: v_dual_mov_b32 v3, s68
    dd 0x8107c14c    ; 024a0: s_add_co_i32 s7, s76, -1
    dd 0xbf870009    ; 024a4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e080207    ; 024a8: v_mov_b32_e32 v4, s7
    dd 0xbf880f9f    ; 024ac: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x02190003, 0x00000403    ; 024b0: global_atomic_inc_u32 v3, v3, v4, s[52:53] offset:4 scale_offset th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc00000    ; 024bc: s_wait_loadcnt 0x0
    dd 0x7c940607    ; 024c0: v_cmp_eq_u32_e32 vcc_lo, s7, v3
    dd 0xbfc50000    ; 024c4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 024c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010003, 0x01a90280    ; 024cc: v_cndmask_b32_e64 v3, 0, 1, vcc_lo
    dd 0xbf880f9f    ; 024d4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000302    ; 024d8: ds_store_b32 v2, v3
    dd 0x8c7e067e    ; 024e0: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc60000    ; 024e4: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 024e8: s_barrier_signal -1
    dd 0xbf88ff83    ; 024ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0402ff, 0x0004b400    ; 024f0: v_mov_b32_e32 v2, 0x4b400
    dd 0xbf94ffff    ; 024f8: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 024fc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x02000002    ; 02500: ds_load_b32 v2, v2
    dd 0xbfc60000    ; 02508: s_wait_dscnt 0x0
    dd 0x7c940480    ; 0250c: v_cmp_eq_u32_e32 vcc_lo, 0, v2
    dd 0xbfa42b63    ; 02510: s_cbranch_vccnz 11107
    dd 0xbfc10000    ; 02514: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 02518: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 02524: s_wait_loadcnt 0x0
    dd 0xbec90080    ; 02528: s_mov_b32 s73, 0
    dd 0x86459f44    ; 0252c: s_ashr_i32 s69, s68, 31
    dd 0x84868248    ; 02530: s_lshl_b64 s[6:7], s[72:73], 2
    dd 0xaa88ff44, 0x00003000    ; 02534: s_mul_u64 s[8:9], s[68:69], 0x3000
    dd 0xbf88ff83    ; 0253c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010002, 0x00160a80    ; 02540: v_cndmask_b32_e64 v2, 0, v5, s5
    dd 0xa9b20632    ; 02548: s_add_nc_u64 s[50:51], s[50:51], s[6:7]
    dd 0xbf870099    ; 0254c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa9860832    ; 02550: s_add_nc_u64 s[6:7], s[50:51], s[8:9]
    dd 0x4a1e3102    ; 02554: v_add_nc_u32_e32 v15, v2, v24
    dd 0xbf880f9f    ; 02558: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0255c: s_clause 0x2
    dd 0xee05c006, 0x00010002, 0x0030200f    ; 02560: global_load_b128 v[2:5], v15, s[6:7] offset:12320 scale_offset
    dd 0xee05c006, 0x00010006, 0x0030100f    ; 0256c: global_load_b128 v[6:9], v15, s[6:7] offset:12304 scale_offset
    dd 0xee05c006, 0x0001000a, 0x0030000f    ; 02578: global_load_b128 v[10:13], v15, s[6:7] offset:12288 scale_offset
    dd 0xbfc00002    ; 02584: s_wait_loadcnt 0x2
    dd 0x7e2402fa, 0xff016102    ; 02588: v_mov_b32_dpp v18, v2 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbfc00001    ; 02590: s_wait_loadcnt 0x1
    dd 0x7e2802fa, 0xff016106    ; 02594: v_mov_b32_dpp v20, v6 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbfc00000    ; 0259c: s_wait_loadcnt 0x0
    dd 0x7e2a02fa, 0xff01610a    ; 025a0: v_mov_b32_dpp v21, v10 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e2602fa, 0xff01620a    ; 025a8: v_mov_b32_dpp v19, v10 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e2202fa, 0xff01630a    ; 025b0: v_mov_b32_dpp v17, v10 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e2002fa, 0xff01640a    ; 025b8: v_mov_b32_dpp v16, v10 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf88ff83    ; 025c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e1e02fa, 0xff01650a    ; 025c4: v_mov_b32_dpp v15, v10 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e1a02fa, 0xff01660a    ; 025cc: v_mov_b32_dpp v13, v10 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e1202fa, 0xff01670a    ; 025d4: v_mov_b32_dpp v9, v10 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e5202fa, 0xff01680a    ; 025dc: v_mov_b32_dpp v41, v10 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e5002fa, 0xff01690a    ; 025e4: v_mov_b32_dpp v40, v10 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e4e02fa, 0xff016a0a    ; 025ec: v_mov_b32_dpp v39, v10 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e4c02fa, 0xff016b0a    ; 025f4: v_mov_b32_dpp v38, v10 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e4a02fa, 0xff016c0a    ; 025fc: v_mov_b32_dpp v37, v10 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e4802fa, 0xff016d0a    ; 02604: v_mov_b32_dpp v36, v10 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e4602fa, 0xff016e0a    ; 0260c: v_mov_b32_dpp v35, v10 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e4402fa, 0xff016f0a    ; 02614: v_mov_b32_dpp v34, v10 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e4002fa, 0xff016206    ; 0261c: v_mov_b32_dpp v32, v6 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e4202fa, 0xff016202    ; 02624: v_mov_b32_dpp v33, v2 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e3c02fa, 0xff016306    ; 0262c: v_mov_b32_dpp v30, v6 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e3e02fa, 0xff016302    ; 02634: v_mov_b32_dpp v31, v2 row_xmask:3 row_mask:0xf bank_mask:0xf
    dd 0x7e3802fa, 0xff016406    ; 0263c: v_mov_b32_dpp v28, v6 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3a02fa, 0xff016402    ; 02644: v_mov_b32_dpp v29, v2 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3402fa, 0xff016506    ; 0264c: v_mov_b32_dpp v26, v6 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e3602fa, 0xff016502    ; 02654: v_mov_b32_dpp v27, v2 row_xmask:5 row_mask:0xf bank_mask:0xf
    dd 0x7e3002fa, 0xff016606    ; 0265c: v_mov_b32_dpp v24, v6 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016602    ; 02664: v_mov_b32_dpp v25, v2 row_xmask:6 row_mask:0xf bank_mask:0xf
    dd 0x7e2c02fa, 0xff016706    ; 0266c: v_mov_b32_dpp v22, v6 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e2e02fa, 0xff016702    ; 02674: v_mov_b32_dpp v23, v2 row_xmask:7 row_mask:0xf bank_mask:0xf
    dd 0x7e6e02fa, 0xff016806    ; 0267c: v_mov_b32_dpp v55, v6 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7002fa, 0xff016802    ; 02684: v_mov_b32_dpp v56, v2 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e6a02fa, 0xff016906    ; 0268c: v_mov_b32_dpp v53, v6 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e6c02fa, 0xff016902    ; 02694: v_mov_b32_dpp v54, v2 row_xmask:9 row_mask:0xf bank_mask:0xf
    dd 0x7e6602fa, 0xff016a06    ; 0269c: v_mov_b32_dpp v51, v6 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e6802fa, 0xff016a02    ; 026a4: v_mov_b32_dpp v52, v2 row_xmask:10 row_mask:0xf bank_mask:0xf
    dd 0x7e6202fa, 0xff016b06    ; 026ac: v_mov_b32_dpp v49, v6 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e6402fa, 0xff016b02    ; 026b4: v_mov_b32_dpp v50, v2 row_xmask:11 row_mask:0xf bank_mask:0xf
    dd 0x7e5e02fa, 0xff016c06    ; 026bc: v_mov_b32_dpp v47, v6 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e6002fa, 0xff016c02    ; 026c4: v_mov_b32_dpp v48, v2 row_xmask:12 row_mask:0xf bank_mask:0xf
    dd 0x7e5a02fa, 0xff016d06    ; 026cc: v_mov_b32_dpp v45, v6 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e5c02fa, 0xff016d02    ; 026d4: v_mov_b32_dpp v46, v2 row_xmask:13 row_mask:0xf bank_mask:0xf
    dd 0x7e5602fa, 0xff016e06    ; 026dc: v_mov_b32_dpp v43, v6 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e5802fa, 0xff016e02    ; 026e4: v_mov_b32_dpp v44, v2 row_xmask:14 row_mask:0xf bank_mask:0xf
    dd 0x7e7202fa, 0xff016f06    ; 026ec: v_mov_b32_dpp v57, v6 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0x7e5402fa, 0xff016f02    ; 026f4: v_mov_b32_dpp v42, v2 row_xmask:15 row_mask:0xf bank_mask:0xf
    dd 0xbebd2005    ; 026fc: s_and_saveexec_b32 s61, s5
    dd 0xbfa502b4    ; 02700: s_cbranch_execz 692
    dd 0x7c281502    ; 02704: v_cmp_gt_f32_e32 vcc_lo, v2, v10
    dd 0xd4140005, 0x02021506    ; 02708: v_cmp_gt_f32_e64 s5, v6, v10
    dd 0xd4410006, 0x020214c1    ; 02710: v_cmp_lt_i32_e64 s6, -1, v10
    dd 0xd41d0007, 0x02021480    ; 02718: v_cmp_neq_f32_e64 s7, 0, v10
    dd 0xd60a0005, 0x0439ff01, 0xffffff5c    ; 02720: v_mad_i32_i24 v5, v1, 0xffffff5c, v14
    dd 0xd5180001, 0x02010301    ; 0272c: v_lshlrev_b32_e64 v1, v1, 1
    dd 0xd501000e, 0x01a90280    ; 02734: v_cndmask_b32_e64 v14, 0, 1, vcc_lo
    dd 0xd501003a, 0x00150280    ; 0273c: v_cndmask_b32_e64 v58, 0, 1, s5
    dd 0xd501003b, 0x00198281    ; 02744: v_cndmask_b32_e64 v59, 1, -1, s6
    dd 0xbf870091    ; 0274c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a76153b    ; 02750: v_add_nc_u32_e32 v59, v59, v10
    dd 0xd501003b, 0x001e76ff, 0x80000001    ; 02754: v_cndmask_b32_e64 v59, 0x80000001, v59, s7
    dd 0xbf870121    ; 02760: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf24913b, 0x010a013b, 0x3d020a3c    ; 02764: v_dual_cndmask_b32 v60, v59, v10, s1 :: v_dual_cndmask_b32 v61, v59, v10, s2
    dd 0xcf24913b, 0x030a013b, 0x3b040a3e    ; 02770: v_dual_cndmask_b32 v62, v59, v10, s3 :: v_dual_cndmask_b32 v59, v59, v10, s4
    dd 0x7c222b3c    ; 0277c: v_cmp_lt_f32_e32 vcc_lo, v60, v21
    dd 0xd4110005, 0x0202293c    ; 02780: v_cmp_lt_f32_e64 s5, v60, v20
    dd 0xd4110006, 0x0202253c    ; 02788: v_cmp_lt_f32_e64 s6, v60, v18
    dd 0xd4110007, 0x0202273d    ; 02790: v_cmp_lt_f32_e64 s7, v61, v19
    dd 0xd4110008, 0x0202413d    ; 02798: v_cmp_lt_f32_e64 s8, v61, v32
    dd 0xd4110009, 0x0202433d    ; 027a0: v_cmp_lt_f32_e64 s9, v61, v33
    dd 0xd411000a, 0x0202233d    ; 027a8: v_cmp_lt_f32_e64 s10, v61, v17
    dd 0xd411000b, 0x02023d3d    ; 027b0: v_cmp_lt_f32_e64 s11, v61, v30
    dd 0xd411000c, 0x02023f3d    ; 027b8: v_cmp_lt_f32_e64 s12, v61, v31
    dd 0xd411000d, 0x0202213e    ; 027c0: v_cmp_lt_f32_e64 s13, v62, v16
    dd 0xd411000e, 0x0202393e    ; 027c8: v_cmp_lt_f32_e64 s14, v62, v28
    dd 0xd411000f, 0x02023b3e    ; 027d0: v_cmp_lt_f32_e64 s15, v62, v29
    dd 0xd4110010, 0x02021f3e    ; 027d8: v_cmp_lt_f32_e64 s16, v62, v15
    dd 0xd4110011, 0x0202353e    ; 027e0: v_cmp_lt_f32_e64 s17, v62, v26
    dd 0xd4110012, 0x0202373e    ; 027e8: v_cmp_lt_f32_e64 s18, v62, v27
    dd 0xd4110013, 0x02021b3e    ; 027f0: v_cmp_lt_f32_e64 s19, v62, v13
    dd 0xd4110014, 0x0202313e    ; 027f8: v_cmp_lt_f32_e64 s20, v62, v24
    dd 0xd4110015, 0x0202333e    ; 02800: v_cmp_lt_f32_e64 s21, v62, v25
    dd 0xd4110016, 0x0202133e    ; 02808: v_cmp_lt_f32_e64 s22, v62, v9
    dd 0xd4110017, 0x02022d3e    ; 02810: v_cmp_lt_f32_e64 s23, v62, v22
    dd 0xd4110018, 0x02022f3e    ; 02818: v_cmp_lt_f32_e64 s24, v62, v23
    dd 0xd4110019, 0x0202533b    ; 02820: v_cmp_lt_f32_e64 s25, v59, v41
    dd 0xd411001a, 0x02026f3b    ; 02828: v_cmp_lt_f32_e64 s26, v59, v55
    dd 0xd411001b, 0x0202713b    ; 02830: v_cmp_lt_f32_e64 s27, v59, v56
    dd 0xd411001c, 0x0202513b    ; 02838: v_cmp_lt_f32_e64 s28, v59, v40
    dd 0xd411001d, 0x02026b3b    ; 02840: v_cmp_lt_f32_e64 s29, v59, v53
    dd 0xd411001e, 0x02026d3b    ; 02848: v_cmp_lt_f32_e64 s30, v59, v54
    dd 0xd411001f, 0x02024f3b    ; 02850: v_cmp_lt_f32_e64 s31, v59, v39
    dd 0xd4110021, 0x0202673b    ; 02858: v_cmp_lt_f32_e64 s33, v59, v51
    dd 0xd4110022, 0x0202693b    ; 02860: v_cmp_lt_f32_e64 s34, v59, v52
    dd 0xd4110023, 0x02024d3b    ; 02868: v_cmp_lt_f32_e64 s35, v59, v38
    dd 0xd4110024, 0x0202633b    ; 02870: v_cmp_lt_f32_e64 s36, v59, v49
    dd 0xd4110025, 0x0202653b    ; 02878: v_cmp_lt_f32_e64 s37, v59, v50
    dd 0xd4110026, 0x02024b3b    ; 02880: v_cmp_lt_f32_e64 s38, v59, v37
    dd 0xd4110027, 0x02025f3b    ; 02888: v_cmp_lt_f32_e64 s39, v59, v47
    dd 0xd4110028, 0x0202613b    ; 02890: v_cmp_lt_f32_e64 s40, v59, v48
    dd 0xd4110029, 0x0202493b    ; 02898: v_cmp_lt_f32_e64 s41, v59, v36
    dd 0xd411002a, 0x02025b3b    ; 028a0: v_cmp_lt_f32_e64 s42, v59, v45
    dd 0xd411002b, 0x02025d3b    ; 028a8: v_cmp_lt_f32_e64 s43, v59, v46
    dd 0xd411002c, 0x0202473b    ; 028b0: v_cmp_lt_f32_e64 s44, v59, v35
    dd 0xd411002d, 0x0202573b    ; 028b8: v_cmp_lt_f32_e64 s45, v59, v43
    dd 0xd411002e, 0x0202593b    ; 028c0: v_cmp_lt_f32_e64 s46, v59, v44
    dd 0xd411002f, 0x0202453b    ; 028c8: v_cmp_lt_f32_e64 s47, v59, v34
    dd 0xd4110030, 0x0202733b    ; 028d0: v_cmp_lt_f32_e64 s48, v59, v57
    dd 0xd4110031, 0x0202553b    ; 028d8: v_cmp_lt_f32_e64 s49, v59, v42
    dd 0xd5207c0e, 0x01aa750e    ; 028e0: v_add_co_ci_u32_e64 v14, null, v14, v58, vcc_lo
    dd 0xd501003a, 0x00150280    ; 028e8: v_cndmask_b32_e64 v58, 0, 1, s5
    dd 0xd501003b, 0x001d0280    ; 028f0: v_cndmask_b32_e64 v59, 0, 1, s7
    dd 0xd501003c, 0x00250280    ; 028f8: v_cndmask_b32_e64 v60, 0, 1, s9
    dd 0xd501003d, 0x002d0280    ; 02900: v_cndmask_b32_e64 v61, 0, 1, s11
    dd 0xd501003e, 0x00350280    ; 02908: v_cndmask_b32_e64 v62, 0, 1, s13
    dd 0xd501003f, 0x003d0280    ; 02910: v_cndmask_b32_e64 v63, 0, 1, s15
    dd 0xd5010040, 0x00450280    ; 02918: v_cndmask_b32_e64 v64, 0, 1, s17
    dd 0xd5010041, 0x004d0280    ; 02920: v_cndmask_b32_e64 v65, 0, 1, s19
    dd 0xd5010042, 0x00550280    ; 02928: v_cndmask_b32_e64 v66, 0, 1, s21
    dd 0xd5010043, 0x005d0280    ; 02930: v_cndmask_b32_e64 v67, 0, 1, s23
    dd 0xd5010044, 0x00650280    ; 02938: v_cndmask_b32_e64 v68, 0, 1, s25
    dd 0xd5010045, 0x006d0280    ; 02940: v_cndmask_b32_e64 v69, 0, 1, s27
    dd 0xd5010046, 0x00750280    ; 02948: v_cndmask_b32_e64 v70, 0, 1, s29
    dd 0xd5010047, 0x007d0280    ; 02950: v_cndmask_b32_e64 v71, 0, 1, s31
    dd 0xd5010048, 0x00890280    ; 02958: v_cndmask_b32_e64 v72, 0, 1, s34
    dd 0xd5010049, 0x00910280    ; 02960: v_cndmask_b32_e64 v73, 0, 1, s36
    dd 0xd501004a, 0x00990280    ; 02968: v_cndmask_b32_e64 v74, 0, 1, s38
    dd 0xd501004b, 0x00a10280    ; 02970: v_cndmask_b32_e64 v75, 0, 1, s40
    dd 0xd501004c, 0x00a90280    ; 02978: v_cndmask_b32_e64 v76, 0, 1, s42
    dd 0xd501004d, 0x00b10280    ; 02980: v_cndmask_b32_e64 v77, 0, 1, s44
    dd 0xd501004e, 0x00b90280    ; 02988: v_cndmask_b32_e64 v78, 0, 1, s46
    dd 0xd501004f, 0x00c10280    ; 02990: v_cndmask_b32_e64 v79, 0, 1, s48
    dd 0xd5207c0e, 0x001a750e    ; 02998: v_add_co_ci_u32_e64 v14, null, v14, v58, s6
    dd 0xbf870091    ; 029a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0e, 0x0022770e    ; 029a4: v_add_co_ci_u32_e64 v14, null, v14, v59, s8
    dd 0xd5207c0e, 0x002a790e    ; 029ac: v_add_co_ci_u32_e64 v14, null, v14, v60, s10
    dd 0xbf870091    ; 029b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0e, 0x00327b0e    ; 029b8: v_add_co_ci_u32_e64 v14, null, v14, v61, s12
    dd 0xd5207c0e, 0x003a7d0e    ; 029c0: v_add_co_ci_u32_e64 v14, null, v14, v62, s14
    dd 0xbf870091    ; 029c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0e, 0x00427f0e    ; 029cc: v_add_co_ci_u32_e64 v14, null, v14, v63, s16
    dd 0xd5207c0e, 0x004a810e    ; 029d4: v_add_co_ci_u32_e64 v14, null, v14, v64, s18
    dd 0xbf870091    ; 029dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0e, 0x0052830e    ; 029e0: v_add_co_ci_u32_e64 v14, null, v14, v65, s20
    dd 0xd5207c0e, 0x005a850e    ; 029e8: v_add_co_ci_u32_e64 v14, null, v14, v66, s22
    dd 0xbf870091    ; 029f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0e, 0x0062870e    ; 029f4: v_add_co_ci_u32_e64 v14, null, v14, v67, s24
    dd 0xd5207c0e, 0x006a890e    ; 029fc: v_add_co_ci_u32_e64 v14, null, v14, v68, s26
    dd 0xbf870091    ; 02a04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0e, 0x00728b0e    ; 02a08: v_add_co_ci_u32_e64 v14, null, v14, v69, s28
    dd 0xd5207c0e, 0x007a8d0e    ; 02a10: v_add_co_ci_u32_e64 v14, null, v14, v70, s30
    dd 0xbf870091    ; 02a18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0e, 0x00868f0e    ; 02a1c: v_add_co_ci_u32_e64 v14, null, v14, v71, s33
    dd 0xd5207c0e, 0x008e910e    ; 02a24: v_add_co_ci_u32_e64 v14, null, v14, v72, s35
    dd 0xbf870091    ; 02a2c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0e, 0x0096930e    ; 02a30: v_add_co_ci_u32_e64 v14, null, v14, v73, s37
    dd 0xd5207c0e, 0x009e950e    ; 02a38: v_add_co_ci_u32_e64 v14, null, v14, v74, s39
    dd 0xbf870091    ; 02a40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0e, 0x00a6970e    ; 02a44: v_add_co_ci_u32_e64 v14, null, v14, v75, s41
    dd 0xd5207c0e, 0x00ae990e    ; 02a4c: v_add_co_ci_u32_e64 v14, null, v14, v76, s43
    dd 0xbf870091    ; 02a54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0e, 0x00b69b0e    ; 02a58: v_add_co_ci_u32_e64 v14, null, v14, v77, s45
    dd 0xd5207c0e, 0x00be9d0e    ; 02a60: v_add_co_ci_u32_e64 v14, null, v14, v78, s47
    dd 0xbf870001    ; 02a68: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5207c0e, 0x00c69f0e    ; 02a6c: v_add_co_ci_u32_e64 v14, null, v14, v79, s49
    dd 0xbe85007e    ; 02a74: s_mov_b32 s5, exec_lo
    dd 0x7d981c86    ; 02a78: v_cmpx_gt_u32_e32 6, v14
    dd 0xbfa50008    ; 02a7c: s_cbranch_execz 8
    dd 0x30741882    ; 02a80: v_lshlrev_b32_e32 v58, 2, v12
    dd 0xd646000e, 0x0415050e    ; 02a84: v_lshl_add_u32 v14, v14, 2, v5
    dd 0xbf880f9f    ; 02a8c: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c7674, 0x000c0b0e    ; 02a90: ds_store_2addr_stride64_b32 v14, v11, v12 offset0:116 offset1:118
    dd 0xd8286200, 0x0000013a    ; 02a98: ds_or_b32 v58, v1 offset:25088
    dd 0x8c7e057e    ; 02aa0: s_or_b32 exec_lo, exec_lo, s5
    dd 0x7c2c0d0a    ; 02aa4: v_cmp_ge_f32_e32 vcc_lo, v10, v6
    dd 0xd4140005, 0x02020d02    ; 02aa8: v_cmp_gt_f32_e64 s5, v2, v6
    dd 0xd4410006, 0x02020cc1    ; 02ab0: v_cmp_lt_i32_e64 s6, -1, v6
    dd 0xd4410007, 0x020204c1    ; 02ab8: v_cmp_lt_i32_e64 s7, -1, v2
    dd 0xd41d0008, 0x02020480    ; 02ac0: v_cmp_neq_f32_e64 s8, 0, v2
    dd 0xd41d0009, 0x02020c80    ; 02ac8: v_cmp_neq_f32_e64 s9, 0, v6
    dd 0xbf88ff87    ; 02ad0: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd501000e, 0x01a90280    ; 02ad4: v_cndmask_b32_e64 v14, 0, 1, vcc_lo
    dd 0xbf88ff83    ; 02adc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501003a, 0x00150280    ; 02ae0: v_cndmask_b32_e64 v58, 0, 1, s5
    dd 0xd501000b, 0x001d8281    ; 02ae8: v_cndmask_b32_e64 v11, 1, -1, s7
    dd 0xd501000c, 0x00198281    ; 02af0: v_cndmask_b32_e64 v12, 1, -1, s6
    dd 0xbf870002    ; 02af8: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4a16050b    ; 02afc: v_add_nc_u32_e32 v11, v11, v2
    dd 0xbe8500ff, 0x80000001    ; 02b00: s_mov_b32 s5, 0x80000001
    dd 0xbf870481    ; 02b08: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf40910c, 0x00060005, 0x0c080b3b    ; 02b0c: v_dual_add_nc_u32 v59, v12, v6 :: v_dual_cndmask_b32 v12, s5, v11, s8
    dd 0xbf870111    ; 02b18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501003b, 0x002676ff, 0x80000001    ; 02b1c: v_cndmask_b32_e64 v59, 0x80000001, v59, s9
    dd 0xd501000b, 0x0012050c    ; 02b28: v_cndmask_b32_e64 v11, v12, v2, s4
    dd 0xbf8701a2    ; 02b30: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf24913b, 0x0106013b, 0x3d02063c    ; 02b34: v_dual_cndmask_b32 v60, v59, v6, s1 :: v_dual_cndmask_b32 v61, v59, v6, s2
    dd 0xcf24913b, 0x0306013b, 0x3b04063e    ; 02b40: v_dual_cndmask_b32 v62, v59, v6, s3 :: v_dual_cndmask_b32 v59, v59, v6, s4
    dd 0x7c22730b    ; 02b4c: v_cmp_lt_f32_e32 vcc_lo, v11, v57
    dd 0xbf870003    ; 02b50: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd4110004, 0x02022b3c    ; 02b54: v_cmp_lt_f32_e64 s4, v60, v21
    dd 0xd4110005, 0x0202293c    ; 02b5c: v_cmp_lt_f32_e64 s5, v60, v20
    dd 0xd4110006, 0x0202253c    ; 02b64: v_cmp_lt_f32_e64 s6, v60, v18
    dd 0xd4110007, 0x0202273d    ; 02b6c: v_cmp_lt_f32_e64 s7, v61, v19
    dd 0xd4110008, 0x0202413d    ; 02b74: v_cmp_lt_f32_e64 s8, v61, v32
    dd 0xd4110009, 0x0202433d    ; 02b7c: v_cmp_lt_f32_e64 s9, v61, v33
    dd 0xd411000a, 0x0202233d    ; 02b84: v_cmp_lt_f32_e64 s10, v61, v17
    dd 0xd411000b, 0x02023d3d    ; 02b8c: v_cmp_lt_f32_e64 s11, v61, v30
    dd 0xd411000c, 0x02023f3d    ; 02b94: v_cmp_lt_f32_e64 s12, v61, v31
    dd 0xd411000d, 0x0202213e    ; 02b9c: v_cmp_lt_f32_e64 s13, v62, v16
    dd 0xd411000e, 0x0202393e    ; 02ba4: v_cmp_lt_f32_e64 s14, v62, v28
    dd 0xd411000f, 0x02023b3e    ; 02bac: v_cmp_lt_f32_e64 s15, v62, v29
    dd 0xd4110010, 0x02021f3e    ; 02bb4: v_cmp_lt_f32_e64 s16, v62, v15
    dd 0xd4110011, 0x0202353e    ; 02bbc: v_cmp_lt_f32_e64 s17, v62, v26
    dd 0xd4110012, 0x0202373e    ; 02bc4: v_cmp_lt_f32_e64 s18, v62, v27
    dd 0xd4110013, 0x02021b3e    ; 02bcc: v_cmp_lt_f32_e64 s19, v62, v13
    dd 0xd4110014, 0x0202313e    ; 02bd4: v_cmp_lt_f32_e64 s20, v62, v24
    dd 0xd4110015, 0x0202333e    ; 02bdc: v_cmp_lt_f32_e64 s21, v62, v25
    dd 0xd4110016, 0x0202133e    ; 02be4: v_cmp_lt_f32_e64 s22, v62, v9
    dd 0xd4110017, 0x02022d3e    ; 02bec: v_cmp_lt_f32_e64 s23, v62, v22
    dd 0xd4110018, 0x02022f3e    ; 02bf4: v_cmp_lt_f32_e64 s24, v62, v23
    dd 0xd4110019, 0x0202533b    ; 02bfc: v_cmp_lt_f32_e64 s25, v59, v41
    dd 0xd411001a, 0x02026f3b    ; 02c04: v_cmp_lt_f32_e64 s26, v59, v55
    dd 0xd411001b, 0x0202713b    ; 02c0c: v_cmp_lt_f32_e64 s27, v59, v56
    dd 0xd411001c, 0x0202513b    ; 02c14: v_cmp_lt_f32_e64 s28, v59, v40
    dd 0xd411001d, 0x02026b3b    ; 02c1c: v_cmp_lt_f32_e64 s29, v59, v53
    dd 0xd411001e, 0x02026d3b    ; 02c24: v_cmp_lt_f32_e64 s30, v59, v54
    dd 0xd411001f, 0x02024f3b    ; 02c2c: v_cmp_lt_f32_e64 s31, v59, v39
    dd 0xd4110021, 0x0202673b    ; 02c34: v_cmp_lt_f32_e64 s33, v59, v51
    dd 0xd4110022, 0x0202693b    ; 02c3c: v_cmp_lt_f32_e64 s34, v59, v52
    dd 0xd4110023, 0x02024d3b    ; 02c44: v_cmp_lt_f32_e64 s35, v59, v38
    dd 0xd4110024, 0x0202633b    ; 02c4c: v_cmp_lt_f32_e64 s36, v59, v49
    dd 0xd4110025, 0x0202653b    ; 02c54: v_cmp_lt_f32_e64 s37, v59, v50
    dd 0xd4110026, 0x02024b3b    ; 02c5c: v_cmp_lt_f32_e64 s38, v59, v37
    dd 0xd4110027, 0x02025f3b    ; 02c64: v_cmp_lt_f32_e64 s39, v59, v47
    dd 0xd4110028, 0x0202613b    ; 02c6c: v_cmp_lt_f32_e64 s40, v59, v48
    dd 0xd4110029, 0x0202493b    ; 02c74: v_cmp_lt_f32_e64 s41, v59, v36
    dd 0xd411002a, 0x02025b3b    ; 02c7c: v_cmp_lt_f32_e64 s42, v59, v45
    dd 0xd411002b, 0x02025d3b    ; 02c84: v_cmp_lt_f32_e64 s43, v59, v46
    dd 0xd411002c, 0x0202473b    ; 02c8c: v_cmp_lt_f32_e64 s44, v59, v35
    dd 0xd411002d, 0x0202573b    ; 02c94: v_cmp_lt_f32_e64 s45, v59, v43
    dd 0xd411002e, 0x0202593b    ; 02c9c: v_cmp_lt_f32_e64 s46, v59, v44
    dd 0xd411002f, 0x0202453b    ; 02ca4: v_cmp_lt_f32_e64 s47, v59, v34
    dd 0xd4110030, 0x0202733b    ; 02cac: v_cmp_lt_f32_e64 s48, v59, v57
    dd 0xd4110031, 0x0202553b    ; 02cb4: v_cmp_lt_f32_e64 s49, v59, v42
    dd 0xd5207c0e, 0x00121d3a    ; 02cbc: v_add_co_ci_u32_e64 v14, null, v58, v14, s4
    dd 0xd5010039, 0x00150280    ; 02cc4: v_cndmask_b32_e64 v57, 0, 1, s5
    dd 0xd501003a, 0x001d0280    ; 02ccc: v_cndmask_b32_e64 v58, 0, 1, s7
    dd 0xd501003b, 0x00250280    ; 02cd4: v_cndmask_b32_e64 v59, 0, 1, s9
    dd 0xd501003c, 0x002d0280    ; 02cdc: v_cndmask_b32_e64 v60, 0, 1, s11
    dd 0xd501003d, 0x00350280    ; 02ce4: v_cndmask_b32_e64 v61, 0, 1, s13
    dd 0xd501003e, 0x003d0280    ; 02cec: v_cndmask_b32_e64 v62, 0, 1, s15
    dd 0xd501003f, 0x00450280    ; 02cf4: v_cndmask_b32_e64 v63, 0, 1, s17
    dd 0xd5010040, 0x004d0280    ; 02cfc: v_cndmask_b32_e64 v64, 0, 1, s19
    dd 0xd5010041, 0x00550280    ; 02d04: v_cndmask_b32_e64 v65, 0, 1, s21
    dd 0xd5010042, 0x005d0280    ; 02d0c: v_cndmask_b32_e64 v66, 0, 1, s23
    dd 0xd5010043, 0x00650280    ; 02d14: v_cndmask_b32_e64 v67, 0, 1, s25
    dd 0xd5010044, 0x006d0280    ; 02d1c: v_cndmask_b32_e64 v68, 0, 1, s27
    dd 0xd5010045, 0x00750280    ; 02d24: v_cndmask_b32_e64 v69, 0, 1, s29
    dd 0xd5010046, 0x007d0280    ; 02d2c: v_cndmask_b32_e64 v70, 0, 1, s31
    dd 0xd5010047, 0x00890280    ; 02d34: v_cndmask_b32_e64 v71, 0, 1, s34
    dd 0xd5010048, 0x00910280    ; 02d3c: v_cndmask_b32_e64 v72, 0, 1, s36
    dd 0xd5010049, 0x00990280    ; 02d44: v_cndmask_b32_e64 v73, 0, 1, s38
    dd 0xd501004a, 0x00a10280    ; 02d4c: v_cndmask_b32_e64 v74, 0, 1, s40
    dd 0xd501004b, 0x00a90280    ; 02d54: v_cndmask_b32_e64 v75, 0, 1, s42
    dd 0xd501004c, 0x00b10280    ; 02d5c: v_cndmask_b32_e64 v76, 0, 1, s44
    dd 0xd501004d, 0x00b90280    ; 02d64: v_cndmask_b32_e64 v77, 0, 1, s46
    dd 0xd501004e, 0x00c10280    ; 02d6c: v_cndmask_b32_e64 v78, 0, 1, s48
    dd 0xd5207c0e, 0x001a730e    ; 02d74: v_add_co_ci_u32_e64 v14, null, v14, v57, s6
    dd 0xbf870091    ; 02d7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0e, 0x0022750e    ; 02d80: v_add_co_ci_u32_e64 v14, null, v14, v58, s8
    dd 0xd5207c0e, 0x002a770e    ; 02d88: v_add_co_ci_u32_e64 v14, null, v14, v59, s10
    dd 0xbf870091    ; 02d90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0e, 0x0032790e    ; 02d94: v_add_co_ci_u32_e64 v14, null, v14, v60, s12
    dd 0xd5207c0e, 0x003a7b0e    ; 02d9c: v_add_co_ci_u32_e64 v14, null, v14, v61, s14
    dd 0xbf870091    ; 02da4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0e, 0x00427d0e    ; 02da8: v_add_co_ci_u32_e64 v14, null, v14, v62, s16
    dd 0xd5207c0e, 0x004a7f0e    ; 02db0: v_add_co_ci_u32_e64 v14, null, v14, v63, s18
    dd 0xbf870091    ; 02db8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0e, 0x0052810e    ; 02dbc: v_add_co_ci_u32_e64 v14, null, v14, v64, s20
    dd 0xd5207c0e, 0x005a830e    ; 02dc4: v_add_co_ci_u32_e64 v14, null, v14, v65, s22
    dd 0xbf870091    ; 02dcc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0e, 0x0062850e    ; 02dd0: v_add_co_ci_u32_e64 v14, null, v14, v66, s24
    dd 0xd5207c0e, 0x006a870e    ; 02dd8: v_add_co_ci_u32_e64 v14, null, v14, v67, s26
    dd 0xbf870091    ; 02de0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0e, 0x0072890e    ; 02de4: v_add_co_ci_u32_e64 v14, null, v14, v68, s28
    dd 0xd5207c0e, 0x007a8b0e    ; 02dec: v_add_co_ci_u32_e64 v14, null, v14, v69, s30
    dd 0xbf870091    ; 02df4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0e, 0x00868d0e    ; 02df8: v_add_co_ci_u32_e64 v14, null, v14, v70, s33
    dd 0xd5207c0e, 0x008e8f0e    ; 02e00: v_add_co_ci_u32_e64 v14, null, v14, v71, s35
    dd 0xbf870091    ; 02e08: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0e, 0x0096910e    ; 02e0c: v_add_co_ci_u32_e64 v14, null, v14, v72, s37
    dd 0xd5207c0e, 0x009e930e    ; 02e14: v_add_co_ci_u32_e64 v14, null, v14, v73, s39
    dd 0xbf870091    ; 02e1c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0e, 0x00a6950e    ; 02e20: v_add_co_ci_u32_e64 v14, null, v14, v74, s41
    dd 0xd5207c0e, 0x00ae970e    ; 02e28: v_add_co_ci_u32_e64 v14, null, v14, v75, s43
    dd 0xbf870091    ; 02e30: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0e, 0x00b6990e    ; 02e34: v_add_co_ci_u32_e64 v14, null, v14, v76, s45
    dd 0xd5207c0e, 0x00be9b0e    ; 02e3c: v_add_co_ci_u32_e64 v14, null, v14, v77, s47
    dd 0xbf870001    ; 02e44: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5207c0e, 0x00c69d0e    ; 02e48: v_add_co_ci_u32_e64 v14, null, v14, v78, s49
    dd 0xbe85007e    ; 02e50: s_mov_b32 s5, exec_lo
    dd 0x7d981c86    ; 02e54: v_cmpx_gt_u32_e32 6, v14
    dd 0xbfa50008    ; 02e58: s_cbranch_execz 8
    dd 0x30721082    ; 02e5c: v_lshlrev_b32_e32 v57, 2, v8
    dd 0xd646000e, 0x0415050e    ; 02e60: v_lshl_add_u32 v14, v14, 2, v5
    dd 0xbf880f9f    ; 02e68: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c7674, 0x0008070e    ; 02e6c: ds_store_2addr_stride64_b32 v14, v7, v8 offset0:116 offset1:118
    dd 0xd8286200, 0x00000139    ; 02e74: ds_or_b32 v57, v1 offset:25088
    dd 0x8c7e057e    ; 02e7c: s_or_b32 exec_lo, exec_lo, s5
    dd 0xd4160004, 0x0202050a    ; 02e80: v_cmp_ge_f32_e64 s4, v10, v2
    dd 0xd4160005, 0x02020506    ; 02e88: v_cmp_ge_f32_e64 s5, v6, v2
    dd 0xbf88ff87    ; 02e90: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf24910c, 0x0102010c, 0x07020206    ; 02e94: v_dual_cndmask_b32 v6, v12, v2, s1 :: v_dual_cndmask_b32 v7, v12, v2, s2
    dd 0xd5010002, 0x000e050c    ; 02ea0: v_cndmask_b32_e64 v2, v12, v2, s3
    dd 0xd4110001, 0x0202530b    ; 02ea8: v_cmp_lt_f32_e64 s1, v11, v41
    dd 0xd4110002, 0x02026f0b    ; 02eb0: v_cmp_lt_f32_e64 s2, v11, v55
    dd 0xd4110003, 0x0202710b    ; 02eb8: v_cmp_lt_f32_e64 s3, v11, v56
    dd 0xd4110006, 0x0202510b    ; 02ec0: v_cmp_lt_f32_e64 s6, v11, v40
    dd 0xd4110007, 0x02026b0b    ; 02ec8: v_cmp_lt_f32_e64 s7, v11, v53
    dd 0xd4110008, 0x02026d0b    ; 02ed0: v_cmp_lt_f32_e64 s8, v11, v54
    dd 0xd4110009, 0x02024f0b    ; 02ed8: v_cmp_lt_f32_e64 s9, v11, v39
    dd 0xd411000a, 0x0202670b    ; 02ee0: v_cmp_lt_f32_e64 s10, v11, v51
    dd 0xd411000b, 0x0202690b    ; 02ee8: v_cmp_lt_f32_e64 s11, v11, v52
    dd 0xd411000c, 0x02024d0b    ; 02ef0: v_cmp_lt_f32_e64 s12, v11, v38
    dd 0xd411000d, 0x0202630b    ; 02ef8: v_cmp_lt_f32_e64 s13, v11, v49
    dd 0xd411000e, 0x0202650b    ; 02f00: v_cmp_lt_f32_e64 s14, v11, v50
    dd 0xd411000f, 0x02024b0b    ; 02f08: v_cmp_lt_f32_e64 s15, v11, v37
    dd 0xd4110010, 0x02025f0b    ; 02f10: v_cmp_lt_f32_e64 s16, v11, v47
    dd 0xd4110011, 0x0202610b    ; 02f18: v_cmp_lt_f32_e64 s17, v11, v48
    dd 0xd4110012, 0x0202490b    ; 02f20: v_cmp_lt_f32_e64 s18, v11, v36
    dd 0xd4110013, 0x02025b0b    ; 02f28: v_cmp_lt_f32_e64 s19, v11, v45
    dd 0xd4110014, 0x02025d0b    ; 02f30: v_cmp_lt_f32_e64 s20, v11, v46
    dd 0xd4110015, 0x0202470b    ; 02f38: v_cmp_lt_f32_e64 s21, v11, v35
    dd 0xd4110016, 0x0202570b    ; 02f40: v_cmp_lt_f32_e64 s22, v11, v43
    dd 0xd4110017, 0x0202590b    ; 02f48: v_cmp_lt_f32_e64 s23, v11, v44
    dd 0xd4110018, 0x0202450b    ; 02f50: v_cmp_lt_f32_e64 s24, v11, v34
    dd 0xd5010008, 0x01a90280    ; 02f58: v_cndmask_b32_e64 v8, 0, 1, vcc_lo
    dd 0x7c22550b    ; 02f60: v_cmp_lt_f32_e32 vcc_lo, v11, v42
    dd 0xd501000a, 0x00110280    ; 02f64: v_cndmask_b32_e64 v10, 0, 1, s4
    dd 0xd501000b, 0x00150280    ; 02f6c: v_cndmask_b32_e64 v11, 0, 1, s5
    dd 0xd4110004, 0x02022b06    ; 02f74: v_cmp_lt_f32_e64 s4, v6, v21
    dd 0xd4110005, 0x02022906    ; 02f7c: v_cmp_lt_f32_e64 s5, v6, v20
    dd 0xd4110019, 0x02022506    ; 02f84: v_cmp_lt_f32_e64 s25, v6, v18
    dd 0xd411001a, 0x02022707    ; 02f8c: v_cmp_lt_f32_e64 s26, v7, v19
    dd 0xd411001b, 0x02024107    ; 02f94: v_cmp_lt_f32_e64 s27, v7, v32
    dd 0xd411001c, 0x02024307    ; 02f9c: v_cmp_lt_f32_e64 s28, v7, v33
    dd 0xd411001d, 0x02022307    ; 02fa4: v_cmp_lt_f32_e64 s29, v7, v17
    dd 0xd411001e, 0x02023d07    ; 02fac: v_cmp_lt_f32_e64 s30, v7, v30
    dd 0xd411001f, 0x02023f07    ; 02fb4: v_cmp_lt_f32_e64 s31, v7, v31
    dd 0xd4110021, 0x02022102    ; 02fbc: v_cmp_lt_f32_e64 s33, v2, v16
    dd 0xd4110022, 0x02023902    ; 02fc4: v_cmp_lt_f32_e64 s34, v2, v28
    dd 0xd4110023, 0x02023b02    ; 02fcc: v_cmp_lt_f32_e64 s35, v2, v29
    dd 0xd4110024, 0x02021f02    ; 02fd4: v_cmp_lt_f32_e64 s36, v2, v15
    dd 0xd4110025, 0x02023502    ; 02fdc: v_cmp_lt_f32_e64 s37, v2, v26
    dd 0xd4110026, 0x02023702    ; 02fe4: v_cmp_lt_f32_e64 s38, v2, v27
    dd 0xd4110027, 0x02021b02    ; 02fec: v_cmp_lt_f32_e64 s39, v2, v13
    dd 0xd4110028, 0x02023102    ; 02ff4: v_cmp_lt_f32_e64 s40, v2, v24
    dd 0xd4110029, 0x02023302    ; 02ffc: v_cmp_lt_f32_e64 s41, v2, v25
    dd 0xd411002a, 0x02021302    ; 03004: v_cmp_lt_f32_e64 s42, v2, v9
    dd 0xd411002b, 0x02022d02    ; 0300c: v_cmp_lt_f32_e64 s43, v2, v22
    dd 0xd411002c, 0x02022f02    ; 03014: v_cmp_lt_f32_e64 s44, v2, v23
    dd 0xd5010002, 0x00050280    ; 0301c: v_cndmask_b32_e64 v2, 0, 1, s1
    dd 0xd5010006, 0x000d0280    ; 03024: v_cndmask_b32_e64 v6, 0, 1, s3
    dd 0xd5010007, 0x001d0280    ; 0302c: v_cndmask_b32_e64 v7, 0, 1, s7
    dd 0xd5010009, 0x00250280    ; 03034: v_cndmask_b32_e64 v9, 0, 1, s9
    dd 0xd501000c, 0x002d0280    ; 0303c: v_cndmask_b32_e64 v12, 0, 1, s11
    dd 0xd501000d, 0x00350280    ; 03044: v_cndmask_b32_e64 v13, 0, 1, s13
    dd 0xd501000e, 0x003d0280    ; 0304c: v_cndmask_b32_e64 v14, 0, 1, s15
    dd 0xd501000f, 0x00450280    ; 03054: v_cndmask_b32_e64 v15, 0, 1, s17
    dd 0xd5010010, 0x004d0280    ; 0305c: v_cndmask_b32_e64 v16, 0, 1, s19
    dd 0xd5010011, 0x00550280    ; 03064: v_cndmask_b32_e64 v17, 0, 1, s21
    dd 0xd5010012, 0x005d0280    ; 0306c: v_cndmask_b32_e64 v18, 0, 1, s23
    dd 0xd5207c0a, 0x0012170a    ; 03074: v_add_co_ci_u32_e64 v10, null, v10, v11, s4
    dd 0xd501000b, 0x00150280    ; 0307c: v_cndmask_b32_e64 v11, 0, 1, s5
    dd 0xd5010013, 0x00690280    ; 03084: v_cndmask_b32_e64 v19, 0, 1, s26
    dd 0xd5010014, 0x00710280    ; 0308c: v_cndmask_b32_e64 v20, 0, 1, s28
    dd 0xd5010015, 0x00790280    ; 03094: v_cndmask_b32_e64 v21, 0, 1, s30
    dd 0xd5010016, 0x00850280    ; 0309c: v_cndmask_b32_e64 v22, 0, 1, s33
    dd 0xd5010017, 0x008d0280    ; 030a4: v_cndmask_b32_e64 v23, 0, 1, s35
    dd 0xd5010018, 0x00950280    ; 030ac: v_cndmask_b32_e64 v24, 0, 1, s37
    dd 0xd5010019, 0x009d0280    ; 030b4: v_cndmask_b32_e64 v25, 0, 1, s39
    dd 0xd501001a, 0x00a50280    ; 030bc: v_cndmask_b32_e64 v26, 0, 1, s41
    dd 0xd501001b, 0x00ad0280    ; 030c4: v_cndmask_b32_e64 v27, 0, 1, s43
    dd 0xd5207c0a, 0x0066170a    ; 030cc: v_add_co_ci_u32_e64 v10, null, v10, v11, s25
    dd 0xbf870091    ; 030d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0a, 0x006e270a    ; 030d8: v_add_co_ci_u32_e64 v10, null, v10, v19, s27
    dd 0xd5207c0a, 0x0076290a    ; 030e0: v_add_co_ci_u32_e64 v10, null, v10, v20, s29
    dd 0xbf870091    ; 030e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0a, 0x007e2b0a    ; 030ec: v_add_co_ci_u32_e64 v10, null, v10, v21, s31
    dd 0xd5207c0a, 0x008a2d0a    ; 030f4: v_add_co_ci_u32_e64 v10, null, v10, v22, s34
    dd 0xbf870091    ; 030fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0a, 0x00922f0a    ; 03100: v_add_co_ci_u32_e64 v10, null, v10, v23, s36
    dd 0xd5207c0a, 0x009a310a    ; 03108: v_add_co_ci_u32_e64 v10, null, v10, v24, s38
    dd 0xbf870091    ; 03110: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0a, 0x00a2330a    ; 03114: v_add_co_ci_u32_e64 v10, null, v10, v25, s40
    dd 0xd5207c0a, 0x00aa350a    ; 0311c: v_add_co_ci_u32_e64 v10, null, v10, v26, s42
    dd 0xbf870091    ; 03124: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c0a, 0x00b2370a    ; 03128: v_add_co_ci_u32_e64 v10, null, v10, v27, s44
    dd 0xd5207c02, 0x000a050a    ; 03130: v_add_co_ci_u32_e64 v2, null, v10, v2, s2
    dd 0xbf870091    ; 03138: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x001a0d02    ; 0313c: v_add_co_ci_u32_e64 v2, null, v2, v6, s6
    dd 0xd5207c02, 0x00220f02    ; 03144: v_add_co_ci_u32_e64 v2, null, v2, v7, s8
    dd 0xbf870091    ; 0314c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x002a1302    ; 03150: v_add_co_ci_u32_e64 v2, null, v2, v9, s10
    dd 0xd5207c02, 0x00321902    ; 03158: v_add_co_ci_u32_e64 v2, null, v2, v12, s12
    dd 0xbf870091    ; 03160: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x003a1b02    ; 03164: v_add_co_ci_u32_e64 v2, null, v2, v13, s14
    dd 0xd5207c02, 0x00421d02    ; 0316c: v_add_co_ci_u32_e64 v2, null, v2, v14, s16
    dd 0xbf870091    ; 03174: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x004a1f02    ; 03178: v_add_co_ci_u32_e64 v2, null, v2, v15, s18
    dd 0xd5207c02, 0x00522102    ; 03180: v_add_co_ci_u32_e64 v2, null, v2, v16, s20
    dd 0xbf870091    ; 03188: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x005a2302    ; 0318c: v_add_co_ci_u32_e64 v2, null, v2, v17, s22
    dd 0xd5207c02, 0x00622502    ; 03194: v_add_co_ci_u32_e64 v2, null, v2, v18, s24
    dd 0xbf870091    ; 0319c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5207c02, 0x01aa1102    ; 031a0: v_add_co_ci_u32_e64 v2, null, v2, v8, vcc_lo
    dd 0x7c980486    ; 031a8: v_cmp_gt_u32_e32 vcc_lo, 6, v2
    dd 0x8b7e6a7e    ; 031ac: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50008    ; 031b0: s_cbranch_execz 8
    dd 0x300c0882    ; 031b4: v_lshlrev_b32_e32 v6, 2, v4
    dd 0xd6460002, 0x04150502    ; 031b8: v_lshl_add_u32 v2, v2, 2, v5
    dd 0xbf880f9f    ; 031c0: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c7674, 0x00040302    ; 031c4: ds_store_2addr_stride64_b32 v2, v3, v4 offset0:116 offset1:118
    dd 0xd8286200, 0x00000106    ; 031cc: ds_or_b32 v6, v1 offset:25088
    dd 0x8c7e3d7e    ; 031d4: s_or_b32 exec_lo, exec_lo, s61
    dd 0xbfc60000    ; 031d8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 031dc: s_barrier_signal -1
    dd 0xbf94ffff    ; 031e0: s_barrier_wait 0xffff
    dd 0xbe81007e    ; 031e4: s_mov_b32 s1, exec_lo
    dd 0x7d9800ff, 0x00000060    ; 031e8: v_cmpx_gt_u32_e32 0x60, v0
    dd 0xbfa5001e    ; 031f0: s_cbranch_execz 30
    dd 0xbf88ff83    ; 031f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30020084    ; 031f8: v_lshlrev_b32_e32 v1, 4, v0
    dd 0xd6460006, 0x01110b00    ; 031fc: v_lshl_add_u32 v6, v0, 5, s68
    dd 0xbf881f9f    ; 03204: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc6200, 0x02000001    ; 03208: ds_load_b128 v[2:5], v1 offset:25088
    dd 0xbfc60000    ; 03210: s_wait_dscnt 0x0
    dd 0xd71e0001, 0x02010102    ; 03214: v_bcnt_u32_b32 v1, v2, 0
    dd 0xd71e0002, 0x02010103    ; 0321c: v_bcnt_u32_b32 v2, v3, 0
    dd 0xd71e0003, 0x02010104    ; 03224: v_bcnt_u32_b32 v3, v4, 0
    dd 0xd71e0004, 0x02010105    ; 0322c: v_bcnt_u32_b32 v4, v5, 0
    dd 0xbf88ff83    ; 03234: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870113    ; 03238: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560001, 0x04051102    ; 0323c: v_lshl_or_b32 v1, v2, 8, v1
    dd 0xcf451090, 0x00030098, 0x03000402    ; 03244: v_dual_lshlrev_b32 v2, 16, v3 :: v_dual_lshlrev_b32 v3, 24, v4
    dd 0xbf870001    ; 03250: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6580001, 0x040e0501    ; 03254: v_or3_b32 v1, v1, v2, v3
    dd 0xbf880f9f    ; 0325c: s_wait_alu depctr_va_vdst(0)
    dd 0xee068032, 0x00890000, 0x00000006    ; 03260: global_store_b32 v6, v1, s[50:51] scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 0326c: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 03270: s_or_b32 exec_lo, exec_lo, s1
    dd 0x964b864b    ; 03274: s_mul_i32 s75, s75, 6
    dd 0xbf870009    ; 03278: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd4430001, 0x0202004b    ; 0327c: v_cmp_le_i32_e64 s1, s75, v0
    dd 0xd4440002, 0x0202004b    ; 03284: v_cmp_gt_i32_e64 s2, s75, v0
    dd 0xbe832002    ; 0328c: s_and_saveexec_b32 s3, s2
    dd 0xbfa50045    ; 03290: s_cbranch_execz 69
    dd 0xbf88ff83    ; 03294: s_wait_alu depctr_vm_vsrc(0)
    dd 0x160200ab    ; 03298: v_mul_u32_u24_e32 v1, 43, v0
    dd 0xbf870091    ; 0329c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020288    ; 032a0: v_lshrrev_b32_e32 v1, 8, v1
    dd 0xd60a0002, 0x04018d01    ; 032a4: v_mad_i32_i24 v2, v1, -6, v0
    dd 0x300c0285    ; 032ac: v_lshlrev_b32_e32 v6, 5, v1
    dd 0xbf870001    ; 032b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd646000a, 0x04190502    ; 032b4: v_lshl_add_u32 v10, v2, 2, v6
    dd 0xbf880f9f    ; 032bc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc7400, 0x02000006    ; 032c0: ds_load_b128 v[2:5], v6 offset:29696
    dd 0xbf88ff83    ; 032c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc7410, 0x06000006    ; 032cc: ds_load_b128 v[6:9], v6 offset:29712
    dd 0xbfc60000    ; 032d4: s_wait_dscnt 0x0
    dd 0xd8e07674, 0x0800000a    ; 032d8: ds_load_2addr_stride64_b32 v[8:9], v10 offset0:116 offset1:118
    dd 0xbfc60000    ; 032e0: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 032e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf111080, 0x00020082, 0x0a000902    ; 032e8: v_dual_add_f32 v2, 0, v2 :: v_dual_lshlrev_b32 v10, 2, v9
    dd 0xbf8700c1    ; 032f4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xc9100503, 0x03020109    ; 032f8: v_dual_add_f32 v3, v3, v2 :: v_dual_mov_b32 v2, v9
    dd 0xbf880f9f    ; 03300: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d86200, 0x0900000a    ; 03304: ds_load_b32 v9, v10 offset:25088
    dd 0x06060704    ; 0330c: v_add_f32_e32 v3, v4, v3
    dd 0x06060705    ; 03310: v_add_f32_e32 v3, v5, v3
    dd 0xbf870091    ; 03314: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060706    ; 03318: v_add_f32_e32 v3, v6, v3
    dd 0x06060707    ; 0331c: v_add_f32_e32 v3, v7, v3
    dd 0xbfc60000    ; 03320: s_wait_dscnt 0x0
    dd 0xd6100001, 0x04050109    ; 03324: v_bfe_u32 v1, v9, 0, v1
    dd 0xbf870112    ; 0332c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x060806ff, 0x1e3ce508    ; 03330: v_add_f32_e32 v4, 0x1e3ce508, v3
    dd 0xd71e0003, 0x02010101    ; 03338: v_bcnt_u32_b32 v3, v1, 0
    dd 0xbf870122    ; 03340: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c01, 0x04220904    ; 03344: v_div_scale_f32 v1, null, v4, v4, v8
    dd 0xd6fc6a05, 0x04220908    ; 0334c: v_div_scale_f32 v5, vcc_lo, v8, v4, v8
    dd 0x7e0c5501    ; 03354: v_rcp_f32_e32 v6, v1
    dd 0x7e000000    ; 03358: v_nop
    dd 0xbf870095    ; 0335c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130007, 0x23ca0d01    ; 03360: v_fma_f32 v7, -v1, v6, 1.0
    dd 0x560c0d07    ; 03368: v_fmac_f32_e32 v6, v7, v6
    dd 0xbf870091    ; 0336c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100e0d05    ; 03370: v_mul_f32_e32 v7, v5, v6
    dd 0xd6130009, 0x24160f01    ; 03374: v_fma_f32 v9, -v1, v7, v5
    dd 0xbf870091    ; 0337c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x560e0d09    ; 03380: v_fmac_f32_e32 v7, v9, v6
    dd 0xd6130001, 0x24160f01    ; 03384: v_fma_f32 v1, -v1, v7, v5
    dd 0xbf870091    ; 0338c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370001, 0x041e0d01    ; 03390: v_div_fmas_f32 v1, v1, v6, v7
    dd 0xd6270001, 0x04220901    ; 03398: v_div_fixup_f32 v1, v1, v4, v8
    dd 0xbf870001    ; 033a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x10180247    ; 033a4: v_mul_f32_e32 v12, s71, v1
    dd 0x8c7e037e    ; 033a8: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc10000    ; 033ac: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 033b0: s_barrier_signal -1
    dd 0x7e060500    ; 033b4: v_readfirstlane_b32 s3, v0
    dd 0xbf089f03    ; 033b8: s_cmp_gt_u32 s3, 31
    dd 0xbf94ffff    ; 033bc: s_barrier_wait 0xffff
    dd 0xbfa20975    ; 033c0: s_cbranch_scc1 2421
    dd 0xbf08903c    ; 033c4: s_cmp_gt_u32 s60, 16
    dd 0x980380c1    ; 033c8: s_cselect_b32 s3, -1, 0
    dd 0xbf870499    ; 033cc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b040300    ; 033d0: s_and_b32 s4, s0, s3
    dd 0x8d04c104    ; 033d4: s_xor_b32 s4, s4, -1
    dd 0xbf870499    ; 033d8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe852004    ; 033dc: s_and_saveexec_b32 s5, s4
    dd 0x8d04057e    ; 033e0: s_xor_b32 s4, exec_lo, s5
    dd 0xbfa50345    ; 033e4: s_cbranch_execz 837
    dd 0xbfc10000    ; 033e8: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 033ec: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 033f8: s_wait_loadcnt 0x0
    dd 0xbe843004    ; 033fc: s_and_not1_saveexec_b32 s4, s4
    dd 0xbfa60340    ; 03400: s_cbranch_execnz 832
    dd 0x8c7e047e    ; 03404: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf08ff3c, 0x00000180    ; 03408: s_cmp_gt_u32 s60, 0x180
    dd 0xbfa2036a    ; 03410: s_cbranch_scc1 874
    dd 0xbeab0080    ; 03414: s_mov_b32 s43, 0
    dd 0xbfa50951    ; 03418: s_cbranch_execz 2385
    dd 0xbf88ff83    ; 0341c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x160200ff, 0x00000060    ; 03420: v_mul_u32_u24_e32 v1, 0x60, v0
    dd 0x7e0a0280    ; 03428: v_mov_b32_e32 v5, 0
    dd 0xbf08ff3c, 0x000000c0    ; 0342c: s_cmp_gt_u32 s60, 0xc0
    dd 0xbf870092    ; 03434: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30080282    ; 03438: v_lshlrev_b32_e32 v4, 2, v1
    dd 0x50100832    ; 0343c: v_add_nc_u64_e32 v[8:9], s[50:51], v[4:5]
    dd 0xbf880f9f    ; 03440: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c032, 0x00000004, 0x00002004    ; 03444: global_load_b128 v[4:7], v4, s[50:51] offset:32
    dd 0xbfa10702    ; 03450: s_cbranch_scc0 1794
    dd 0xbf85000f    ; 03454: s_clause 0xf
    dd 0xee05c07c, 0x0000000e, 0x00004008    ; 03458: global_load_b128 v[14:17], v[8:9], off offset:64
    dd 0xee05c07c, 0x00000012, 0x00005008    ; 03464: global_load_b128 v[18:21], v[8:9], off offset:80
    dd 0xee05c07c, 0x00000016, 0x00003008    ; 03470: global_load_b128 v[22:25], v[8:9], off offset:48
    dd 0xee05c07c, 0x0000001a, 0x0000a008    ; 0347c: global_load_b128 v[26:29], v[8:9], off offset:160
    dd 0xee05c07c, 0x0000001e, 0x0000b008    ; 03488: global_load_b128 v[30:33], v[8:9], off offset:176
    dd 0xee05c07c, 0x00000022, 0x00008008    ; 03494: global_load_b128 v[34:37], v[8:9], off offset:128
    dd 0xee05c07c, 0x00000026, 0x00009008    ; 034a0: global_load_b128 v[38:41], v[8:9], off offset:144
    dd 0xee05c07c, 0x0000002a, 0x0000c008    ; 034ac: global_load_b128 v[42:45], v[8:9], off offset:192
    dd 0xee05c07c, 0x0000002e, 0x0000d008    ; 034b8: global_load_b128 v[46:49], v[8:9], off offset:208
    dd 0xee05c07c, 0x00000032, 0x00012008    ; 034c4: global_load_b128 v[50:53], v[8:9], off offset:288
    dd 0xee05c07c, 0x00000036, 0x00013008    ; 034d0: global_load_b128 v[54:57], v[8:9], off offset:304
    dd 0xee05c07c, 0x0000003a, 0x00010008    ; 034dc: global_load_b128 v[58:61], v[8:9], off offset:256
    dd 0xee05c07c, 0x0000003e, 0x00011008    ; 034e8: global_load_b128 v[62:65], v[8:9], off offset:272
    dd 0xee05c07c, 0x00000042, 0x00014008    ; 034f4: global_load_b128 v[66:69], v[8:9], off offset:320
    dd 0xee05c07c, 0x00000046, 0x00015008    ; 03500: global_load_b128 v[70:73], v[8:9], off offset:336
    dd 0xee05c07c, 0x0000004a, 0x00000008    ; 0350c: global_load_b128 v[74:77], v[8:9], off
    dd 0xbfc00010    ; 03518: s_wait_loadcnt 0x10
    dd 0x4a020905    ; 0351c: v_add_nc_u32_e32 v1, v5, v4
    dd 0x7c92008f    ; 03520: v_cmp_lt_u32_e32 vcc_lo, 15, v0
    dd 0x30140083    ; 03524: v_lshlrev_b32_e32 v10, 3, v0
    dd 0xee05c07c, 0x0000004e, 0x00001008    ; 03528: global_load_b128 v[78:81], v[8:9], off offset:16
    dd 0xbf028744    ; 03534: s_cmp_gt_i32 s68, 7
    dd 0xd6550001, 0x041e0d01    ; 03538: v_add3_u32 v1, v1, v6, v7
    dd 0xbea70080    ; 03540: s_mov_b32 s39, 0
    dd 0x4a1a14ff, 0x00007800    ; 03544: v_add_nc_u32_e32 v13, 0x7800, v10
    dd 0x4aa414ff, 0x00008000    ; 0354c: v_add_nc_u32_e32 v82, 0x8000, v10
    dd 0x980480c1    ; 03554: s_cselect_b32 s4, -1, 0
    dd 0xbf028644    ; 03558: s_cmp_gt_i32 s68, 6
    dd 0x980580c1    ; 0355c: s_cselect_b32 s5, -1, 0
    dd 0xbf028544    ; 03560: s_cmp_gt_i32 s68, 5
    dd 0x980680c1    ; 03564: s_cselect_b32 s6, -1, 0
    dd 0xbf028444    ; 03568: s_cmp_gt_i32 s68, 4
    dd 0x980780c1    ; 0356c: s_cselect_b32 s7, -1, 0
    dd 0xbf028344    ; 03570: s_cmp_gt_i32 s68, 3
    dd 0x980880c1    ; 03574: s_cselect_b32 s8, -1, 0
    dd 0xbf028244    ; 03578: s_cmp_gt_i32 s68, 2
    dd 0x980980c1    ; 0357c: s_cselect_b32 s9, -1, 0
    dd 0xbf028144    ; 03580: s_cmp_gt_i32 s68, 1
    dd 0x980a80c1    ; 03584: s_cselect_b32 s10, -1, 0
    dd 0xbf028044    ; 03588: s_cmp_gt_i32 s68, 0
    dd 0x980b80c1    ; 0358c: s_cselect_b32 s11, -1, 0
    dd 0xbf028f44    ; 03590: s_cmp_gt_i32 s68, 15
    dd 0x980c80c1    ; 03594: s_cselect_b32 s12, -1, 0
    dd 0xbf028e44    ; 03598: s_cmp_gt_i32 s68, 14
    dd 0x980d80c1    ; 0359c: s_cselect_b32 s13, -1, 0
    dd 0xbf028d44    ; 035a0: s_cmp_gt_i32 s68, 13
    dd 0x980e80c1    ; 035a4: s_cselect_b32 s14, -1, 0
    dd 0xbf028c44    ; 035a8: s_cmp_gt_i32 s68, 12
    dd 0x980f80c1    ; 035ac: s_cselect_b32 s15, -1, 0
    dd 0xbf028b44    ; 035b0: s_cmp_gt_i32 s68, 11
    dd 0x981080c1    ; 035b4: s_cselect_b32 s16, -1, 0
    dd 0xbf028a44    ; 035b8: s_cmp_gt_i32 s68, 10
    dd 0xd501000a, 0x00420e80    ; 035bc: v_cndmask_b32_e64 v10, 0, v7, s16
    dd 0x981180c1    ; 035c4: s_cselect_b32 s17, -1, 0
    dd 0xbf028944    ; 035c8: s_cmp_gt_i32 s68, 9
    dd 0xd501000b, 0x00460c80    ; 035cc: v_cndmask_b32_e64 v11, 0, v6, s17
    dd 0x981280c1    ; 035d4: s_cselect_b32 s18, -1, 0
    dd 0xbf028844    ; 035d8: s_cmp_gt_i32 s68, 8
    dd 0xd5010053, 0x004a0a80    ; 035dc: v_cndmask_b32_e64 v83, 0, v5, s18
    dd 0x981380c1    ; 035e4: s_cselect_b32 s19, -1, 0
    dd 0xbf08ff3c, 0x000000f0    ; 035e8: s_cmp_gt_u32 s60, 0xf0
    dd 0xd5010054, 0x004e0880    ; 035f0: v_cndmask_b32_e64 v84, 0, v4, s19
    dd 0x981480c1    ; 035f8: s_cselect_b32 s20, -1, 0
    dd 0xbf08ff3c, 0x000000e0    ; 035fc: s_cmp_gt_u32 s60, 0xe0
    dd 0x981580c1    ; 03604: s_cselect_b32 s21, -1, 0
    dd 0xbf8700c1    ; 03608: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x4aa6a953    ; 0360c: v_add_nc_u32_e32 v83, v83, v84
    dd 0xbf068d4a    ; 03610: s_cmp_eq_u32 s74, 13
    dd 0x982880c1    ; 03614: s_cselect_b32 s40, -1, 0
    dd 0xbf029744    ; 03618: s_cmp_gt_i32 s68, 23
    dd 0xd655000a, 0x042a1753    ; 0361c: v_add3_u32 v10, v83, v11, v10
    dd 0x981680c1    ; 03624: s_cselect_b32 s22, -1, 0
    dd 0xbf029644    ; 03628: s_cmp_gt_i32 s68, 22
    dd 0x981780c1    ; 0362c: s_cselect_b32 s23, -1, 0
    dd 0xbf029544    ; 03630: s_cmp_gt_i32 s68, 21
    dd 0x981880c1    ; 03634: s_cselect_b32 s24, -1, 0
    dd 0xbf029444    ; 03638: s_cmp_gt_i32 s68, 20
    dd 0x981980c1    ; 0363c: s_cselect_b32 s25, -1, 0
    dd 0xbf029344    ; 03640: s_cmp_gt_i32 s68, 19
    dd 0x981a80c1    ; 03644: s_cselect_b32 s26, -1, 0
    dd 0xbf029244    ; 03648: s_cmp_gt_i32 s68, 18
    dd 0x981b80c1    ; 0364c: s_cselect_b32 s27, -1, 0
    dd 0xbf029144    ; 03650: s_cmp_gt_i32 s68, 17
    dd 0x981c80c1    ; 03654: s_cselect_b32 s28, -1, 0
    dd 0xbf029044    ; 03658: s_cmp_gt_i32 s68, 16
    dd 0x981d80c1    ; 0365c: s_cselect_b32 s29, -1, 0
    dd 0xbf08ff3c, 0x00000170    ; 03660: s_cmp_gt_u32 s60, 0x170
    dd 0x981e80c1    ; 03668: s_cselect_b32 s30, -1, 0
    dd 0xbf08ff3c, 0x00000160    ; 0366c: s_cmp_gt_u32 s60, 0x160
    dd 0x981f80c1    ; 03674: s_cselect_b32 s31, -1, 0
    dd 0xbf08ff3c, 0x00000150    ; 03678: s_cmp_gt_u32 s60, 0x150
    dd 0x982180c1    ; 03680: s_cselect_b32 s33, -1, 0
    dd 0xbf08ff3c, 0x00000140    ; 03684: s_cmp_gt_u32 s60, 0x140
    dd 0x982280c1    ; 0368c: s_cselect_b32 s34, -1, 0
    dd 0xbf08ff3c, 0x00000130    ; 03690: s_cmp_gt_u32 s60, 0x130
    dd 0x982380c1    ; 03698: s_cselect_b32 s35, -1, 0
    dd 0xbf08ff3c, 0x00000120    ; 0369c: s_cmp_gt_u32 s60, 0x120
    dd 0x982480c1    ; 036a4: s_cselect_b32 s36, -1, 0
    dd 0xbf08ff3c, 0x00000110    ; 036a8: s_cmp_gt_u32 s60, 0x110
    dd 0x982580c1    ; 036b0: s_cselect_b32 s37, -1, 0
    dd 0xbf08ff3c, 0x00000100    ; 036b4: s_cmp_gt_u32 s60, 0x100
    dd 0x982680c1    ; 036bc: s_cselect_b32 s38, -1, 0
    dd 0xbfc00010    ; 036c0: s_wait_loadcnt 0x10
    dd 0xd501000b, 0x006a2280    ; 036c4: v_cndmask_b32_e64 v11, 0, v17, s26
    dd 0xbfc0000f    ; 036cc: s_wait_loadcnt 0xf
    dd 0xd5010053, 0x005a2a80    ; 036d0: v_cndmask_b32_e64 v83, 0, v21, s22
    dd 0xbfc0000e    ; 036d8: s_wait_loadcnt 0xe
    dd 0xcf249080, 0x0c190080, 0x550d1854    ; 036dc: v_dual_cndmask_b32 v84, 0, v25, s12 :: v_dual_cndmask_b32 v85, 0, v24, s13
    dd 0xcf249080, 0x0e170080, 0x570f1656    ; 036e8: v_dual_cndmask_b32 v86, 0, v23, s14 :: v_dual_cndmask_b32 v87, 0, v22, s15
    dd 0xcf249080, 0x14190080, 0x18151819    ; 036f4: v_dual_cndmask_b32 v25, 0, v25, s20 :: v_dual_cndmask_b32 v24, 0, v24, s21
    dd 0xd5010017, 0x00a10117    ; 03700: v_cndmask_b32_e64 v23, v23, 0, s40
    dd 0xcf249080, 0x17140080, 0x59181358    ; 03708: v_dual_cndmask_b32 v88, 0, v20, s23 :: v_dual_cndmask_b32 v89, 0, v19, s24
    dd 0xcf249080, 0x19120080, 0x5b1b105a    ; 03714: v_dual_cndmask_b32 v90, 0, v18, s25 :: v_dual_cndmask_b32 v91, 0, v16, s27
    dd 0xcf249080, 0x1c0f0080, 0x5d1d0e5c    ; 03720: v_dual_cndmask_b32 v92, 0, v15, s28 :: v_dual_cndmask_b32 v93, 0, v14, s29
    dd 0xbfc00001    ; 0372c: s_wait_loadcnt 0x1
    dd 0xcf249080, 0x084d0080, 0x5f094c5e    ; 03730: v_dual_cndmask_b32 v94, 0, v77, s8 :: v_dual_cndmask_b32 v95, 0, v76, s9
    dd 0xcf249080, 0x0a4b0080, 0x610b4a60    ; 0373c: v_dual_cndmask_b32 v96, 0, v75, s10 :: v_dual_cndmask_b32 v97, 0, v74, s11
    dd 0xbfc00000    ; 03748: s_wait_loadcnt 0x0
    dd 0xcf249080, 0x04510080, 0x63055062    ; 0374c: v_dual_cndmask_b32 v98, 0, v81, s4 :: v_dual_cndmask_b32 v99, 0, v80, s5
    dd 0xcf249080, 0x064f0080, 0x65074e64    ; 03758: v_dual_cndmask_b32 v100, 0, v79, s6 :: v_dual_cndmask_b32 v101, 0, v78, s7
    dd 0xcf40914f, 0x004e0080, 0x151e154e    ; 03764: v_dual_add_nc_u32 v78, v79, v78 :: v_dual_cndmask_b32 v21, 0, v21, s30
    dd 0xcf249080, 0x1f140080, 0x13211314    ; 03770: v_dual_cndmask_b32 v20, 0, v20, s31 :: v_dual_cndmask_b32 v19, 0, v19, s33
    dd 0xcf249080, 0x22120080, 0x11231112    ; 0377c: v_dual_cndmask_b32 v18, 0, v18, s34 :: v_dual_cndmask_b32 v17, 0, v17, s35
    dd 0xcf249080, 0x24100080, 0x0f250f10    ; 03788: v_dual_cndmask_b32 v16, 0, v16, s36 :: v_dual_cndmask_b32 v15, 0, v15, s37
    dd 0xcf249080, 0x260e0080, 0x4f04290e    ; 03794: v_dual_cndmask_b32 v14, 0, v14, s38 :: v_dual_cndmask_b32 v79, 0, v41, s4
    dd 0xcf249080, 0x05280080, 0x67062766    ; 037a0: v_dual_cndmask_b32 v102, 0, v40, s5 :: v_dual_cndmask_b32 v103, 0, v39, s6
    dd 0xcf249080, 0x07260080, 0x69082568    ; 037ac: v_dual_cndmask_b32 v104, 0, v38, s7 :: v_dual_cndmask_b32 v105, 0, v37, s8
    dd 0xcf249080, 0x09240080, 0x6b0a236a    ; 037b8: v_dual_cndmask_b32 v106, 0, v36, s9 :: v_dual_cndmask_b32 v107, 0, v35, s10
    dd 0xcf250080, 0x0b220123, 0x2200226c    ; 037c4: v_dual_cndmask_b32 v108, 0, v34, s11 :: v_dual_add_nc_u32 v34, v35, v34
    dd 0xcf249080, 0x0c210080, 0x6d0d2023    ; 037d0: v_dual_cndmask_b32 v35, 0, v33, s12 :: v_dual_cndmask_b32 v109, 0, v32, s13
    dd 0xcf249080, 0x0e1f0080, 0x6f0f1e6e    ; 037dc: v_dual_cndmask_b32 v110, 0, v31, s14 :: v_dual_cndmask_b32 v111, 0, v30, s15
    dd 0xcf249080, 0x101d0080, 0x71111c70    ; 037e8: v_dual_cndmask_b32 v112, 0, v29, s16 :: v_dual_cndmask_b32 v113, 0, v28, s17
    dd 0xcf249080, 0x121b0080, 0x73131a72    ; 037f4: v_dual_cndmask_b32 v114, 0, v27, s18 :: v_dual_cndmask_b32 v115, 0, v26, s19
    dd 0xcf249080, 0x14210080, 0x20152021    ; 03800: v_dual_cndmask_b32 v33, 0, v33, s20 :: v_dual_cndmask_b32 v32, 0, v32, s21
    dd 0xd501001f, 0x00a1011f    ; 0380c: v_cndmask_b32_e64 v31, v31, 0, s40
    dd 0xcf40911b, 0x001a0080, 0x1b16311a    ; 03814: v_dual_add_nc_u32 v26, v27, v26 :: v_dual_cndmask_b32 v27, 0, v49, s22
    dd 0xcf249080, 0x17300080, 0x75182f74    ; 03820: v_dual_cndmask_b32 v116, 0, v48, s23 :: v_dual_cndmask_b32 v117, 0, v47, s24
    dd 0xcf249080, 0x192e0080, 0x771a2d76    ; 0382c: v_dual_cndmask_b32 v118, 0, v46, s25 :: v_dual_cndmask_b32 v119, 0, v45, s26
    dd 0xcf249080, 0x1b2c0080, 0x791c2b78    ; 03838: v_dual_cndmask_b32 v120, 0, v44, s27 :: v_dual_cndmask_b32 v121, 0, v43, s28
    dd 0xcf249080, 0x1d2a0080, 0x311e317a    ; 03844: v_dual_cndmask_b32 v122, 0, v42, s29 :: v_dual_cndmask_b32 v49, 0, v49, s30
    dd 0xcf249080, 0x1f300080, 0x2f212f30    ; 03850: v_dual_cndmask_b32 v48, 0, v48, s31 :: v_dual_cndmask_b32 v47, 0, v47, s33
    dd 0xcf249080, 0x222e0080, 0x2d232d2e    ; 0385c: v_dual_cndmask_b32 v46, 0, v46, s34 :: v_dual_cndmask_b32 v45, 0, v45, s35
    dd 0xcf249080, 0x242c0080, 0x2b252b2c    ; 03868: v_dual_cndmask_b32 v44, 0, v44, s36 :: v_dual_cndmask_b32 v43, 0, v43, s37
    dd 0xcf249080, 0x262a0080, 0x7b04412a    ; 03874: v_dual_cndmask_b32 v42, 0, v42, s38 :: v_dual_cndmask_b32 v123, 0, v65, s4
    dd 0xcf249080, 0x05400080, 0x7d063f7c    ; 03880: v_dual_cndmask_b32 v124, 0, v64, s5 :: v_dual_cndmask_b32 v125, 0, v63, s6
    dd 0xcf249080, 0x073e0080, 0x7f083d7e    ; 0388c: v_dual_cndmask_b32 v126, 0, v62, s7 :: v_dual_cndmask_b32 v127, 0, v61, s8
    dd 0xcf249080, 0x093c0080, 0x810a3b80    ; 03898: v_dual_cndmask_b32 v128, 0, v60, s9 :: v_dual_cndmask_b32 v129, 0, v59, s10
    dd 0xcf250080, 0x0b3a013b, 0x3a003a82    ; 038a4: v_dual_cndmask_b32 v130, 0, v58, s11 :: v_dual_add_nc_u32 v58, v59, v58
    dd 0xcf249080, 0x0c390080, 0x830d383b    ; 038b0: v_dual_cndmask_b32 v59, 0, v57, s12 :: v_dual_cndmask_b32 v131, 0, v56, s13
    dd 0xcf249080, 0x0e370080, 0x850f3684    ; 038bc: v_dual_cndmask_b32 v132, 0, v55, s14 :: v_dual_cndmask_b32 v133, 0, v54, s15
    dd 0xcf249080, 0x10350080, 0x87113486    ; 038c8: v_dual_cndmask_b32 v134, 0, v53, s16 :: v_dual_cndmask_b32 v135, 0, v52, s17
    dd 0xcf249080, 0x12330080, 0x89133288    ; 038d4: v_dual_cndmask_b32 v136, 0, v51, s18 :: v_dual_cndmask_b32 v137, 0, v50, s19
    dd 0xcf249080, 0x14390080, 0x38153839    ; 038e0: v_dual_cndmask_b32 v57, 0, v57, s20 :: v_dual_cndmask_b32 v56, 0, v56, s21
    dd 0xd5010037, 0x00a10137    ; 038ec: v_cndmask_b32_e64 v55, v55, 0, s40
    dd 0xcf409133, 0x00320080, 0x33164932    ; 038f4: v_dual_add_nc_u32 v50, v51, v50 :: v_dual_cndmask_b32 v51, 0, v73, s22
    dd 0xcf249080, 0x17480080, 0x8b18478a    ; 03900: v_dual_cndmask_b32 v138, 0, v72, s23 :: v_dual_cndmask_b32 v139, 0, v71, s24
    dd 0xcf249080, 0x19460080, 0x8d1a458c    ; 0390c: v_dual_cndmask_b32 v140, 0, v70, s25 :: v_dual_cndmask_b32 v141, 0, v69, s26
    dd 0xcf249080, 0x1b440080, 0x8f1c438e    ; 03918: v_dual_cndmask_b32 v142, 0, v68, s27 :: v_dual_cndmask_b32 v143, 0, v67, s28
    dd 0xcf249080, 0x1d420080, 0x491e4990    ; 03924: v_dual_cndmask_b32 v144, 0, v66, s29 :: v_dual_cndmask_b32 v73, 0, v73, s30
    dd 0xcf249080, 0x1f480080, 0x47214748    ; 03930: v_dual_cndmask_b32 v72, 0, v72, s31 :: v_dual_cndmask_b32 v71, 0, v71, s33
    dd 0xcf249080, 0x22460080, 0x45234546    ; 0393c: v_dual_cndmask_b32 v70, 0, v70, s34 :: v_dual_cndmask_b32 v69, 0, v69, s35
    dd 0xcf249080, 0x24440080, 0x43254344    ; 03948: v_dual_cndmask_b32 v68, 0, v68, s36 :: v_dual_cndmask_b32 v67, 0, v67, s37
    dd 0xcf250080, 0x26420164, 0x64006542    ; 03954: v_dual_cndmask_b32 v66, 0, v66, s38 :: v_dual_add_nc_u32 v100, v100, v101
    dd 0xd655004e, 0x0546a14e    ; 03960: v_add3_u32 v78, v78, v80, v81
    dd 0xd655000a, 0x055aaf0a    ; 03968: v_add3_u32 v10, v10, v87, v86
    dd 0xd6550001, 0x045e2d01    ; 03970: v_add3_u32 v1, v1, v22, v23
    dd 0xcf41015c, 0x005d010f, 0x0e000e16    ; 03978: v_dual_add_nc_u32 v22, v92, v93 :: v_dual_add_nc_u32 v14, v15, v14
    dd 0x4a1ed96b    ; 03984: v_add_nc_u32_e32 v15, v107, v108
    dd 0xd6550017, 0x04964922    ; 03988: v_add3_u32 v23, v34, v36, v37
    dd 0x4a44e772    ; 03990: v_add_nc_u32_e32 v34, v114, v115
    dd 0xd655001a, 0x0476391a    ; 03994: v_add3_u32 v26, v26, v28, v29
    dd 0x4a38f579    ; 0399c: v_add_nc_u32_e32 v28, v121, v122
    dd 0x4a3a552b    ; 039a0: v_add_nc_u32_e32 v29, v43, v42
    dd 0x4a490581    ; 039a4: v_add_nc_u32_e32 v36, v129, v130
    dd 0xd6550025, 0x04f6793a    ; 039a8: v_add3_u32 v37, v58, v60, v61
    dd 0x4a551388    ; 039b0: v_add_nc_u32_e32 v42, v136, v137
    dd 0xd655002b, 0x04d66932    ; 039b4: v_add3_u32 v43, v50, v52, v53
    dd 0x4a65218f    ; 039bc: v_add_nc_u32_e32 v50, v143, v144
    dd 0x4a688543    ; 039c0: v_add_nc_u32_e32 v52, v67, v66
    dd 0xd6550035, 0x058ac764    ; 039c4: v_add3_u32 v53, v100, v99, v98
    dd 0xd655003a, 0x052e954e    ; 039cc: v_add3_u32 v58, v78, v74, v75
    dd 0xd655000a, 0x0552ab0a    ; 039d4: v_add3_u32 v10, v10, v85, v84
    dd 0xd6550001, 0x04663101    ; 039dc: v_add3_u32 v1, v1, v24, v25
    dd 0xd655000b, 0x042eb716    ; 039e4: v_add3_u32 v11, v22, v91, v11
    dd 0xd655000e, 0x0446210e    ; 039ec: v_add3_u32 v14, v14, v16, v17
    dd 0xd655000f, 0x05a6d50f    ; 039f4: v_add3_u32 v15, v15, v106, v105
    dd 0xd6550010, 0x049e4d17    ; 039fc: v_add3_u32 v16, v23, v38, v39
    dd 0xd6550011, 0x05c2e322    ; 03a04: v_add3_u32 v17, v34, v113, v112
    dd 0xd6550016, 0x047e3d1a    ; 03a0c: v_add3_u32 v22, v26, v30, v31
    dd 0xd6550017, 0x05def11c    ; 03a14: v_add3_u32 v23, v28, v120, v119
    dd 0xd6550018, 0x04b6591d    ; 03a1c: v_add3_u32 v24, v29, v44, v45
    dd 0xd6550019, 0x05ff0124    ; 03a24: v_add3_u32 v25, v36, v128, v127
    dd 0xd655001a, 0x04fe7d25    ; 03a2c: v_add3_u32 v26, v37, v62, v63
    dd 0xd655001c, 0x061b0f2a    ; 03a34: v_add3_u32 v28, v42, v135, v134
    dd 0xd655001d, 0x04de6d2b    ; 03a3c: v_add3_u32 v29, v43, v54, v55
    dd 0xd655001e, 0x06371d32    ; 03a44: v_add3_u32 v30, v50, v142, v141
    dd 0xd655001f, 0x05168934    ; 03a4c: v_add3_u32 v31, v52, v68, v69
    dd 0xd6550022, 0x0582c335    ; 03a54: v_add3_u32 v34, v53, v97, v96
    dd 0xd6550024, 0x0536993a    ; 03a5c: v_add3_u32 v36, v58, v76, v77
    dd 0x364a02ff, 0x00ff00ff    ; 03a64: v_and_b32_e32 v37, 0xff00ff, v1
    dd 0xbe8400ff, 0x00ff00ff    ; 03a6c: s_mov_b32 s4, 0xff00ff
    dd 0xbf870009    ; 03a74: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00010004, 0x26400a01    ; 03a78: v_dual_lshrrev_b32 v1, 8, v1 :: v_dual_bitop2_b32 v38, s4, v10 bitop3:0x40
    dd 0x32141488    ; 03a84: v_lshrrev_b32_e32 v10, 8, v10
    dd 0xd655000b, 0x0566b50b    ; 03a88: v_add3_u32 v11, v11, v90, v89
    dd 0xd655000e, 0x044e250e    ; 03a90: v_add3_u32 v14, v14, v18, v19
    dd 0xd655000f, 0x059ed10f    ; 03a98: v_add3_u32 v15, v15, v104, v103
    dd 0xd6550010, 0x04a65110    ; 03aa0: v_add3_u32 v16, v16, v40, v41
    dd 0xd6550011, 0x05badf11    ; 03aa8: v_add3_u32 v17, v17, v111, v110
    dd 0xd6550012, 0x04864116    ; 03ab0: v_add3_u32 v18, v22, v32, v33
    dd 0xd6550013, 0x05d6ed17    ; 03ab8: v_add3_u32 v19, v23, v118, v117
    dd 0xd6550016, 0x04be5d18    ; 03ac0: v_add3_u32 v22, v24, v46, v47
    dd 0xd6550017, 0x05f6fd19    ; 03ac8: v_add3_u32 v23, v25, v126, v125
    dd 0xd6550018, 0x0506811a    ; 03ad0: v_add3_u32 v24, v26, v64, v65
    dd 0xd6550019, 0x06130b1c    ; 03ad8: v_add3_u32 v25, v28, v133, v132
    dd 0xd655001a, 0x04e6711d    ; 03ae0: v_add3_u32 v26, v29, v56, v57
    dd 0xd655001c, 0x062f191e    ; 03ae8: v_add3_u32 v28, v30, v140, v139
    dd 0xd655001d, 0x051e8d1f    ; 03af0: v_add3_u32 v29, v31, v70, v71
    dd 0xd655001e, 0x057abf22    ; 03af8: v_add3_u32 v30, v34, v95, v94
    dd 0xbe8400ff, 0x00ff00ff    ; 03b00: s_mov_b32 s4, 0xff00ff
    dd 0xbf870009    ; 03b08: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00240004, 0x1f402420    ; 03b0c: v_dual_lshrrev_b32 v32, 8, v36 :: v_dual_bitop2_b32 v31, s4, v36 bitop3:0x40
    dd 0x360202ff, 0x00ff00ff    ; 03b18: v_and_b32_e32 v1, 0xff00ff, v1
    dd 0x361414ff, 0x00ff00ff    ; 03b20: v_and_b32_e32 v10, 0xff00ff, v10
    dd 0xd655000b, 0x054eb10b    ; 03b28: v_add3_u32 v11, v11, v88, v83
    dd 0xd655000e, 0x0456290e    ; 03b30: v_add3_u32 v14, v14, v20, v21
    dd 0xd655000f, 0x053ecd0f    ; 03b38: v_add3_u32 v15, v15, v102, v79
    dd 0x362820ff, 0x00ff00ff    ; 03b40: v_and_b32_e32 v20, 0xff00ff, v16
    dd 0x32202088    ; 03b48: v_lshrrev_b32_e32 v16, 8, v16
    dd 0xd6550011, 0x048edb11    ; 03b4c: v_add3_u32 v17, v17, v109, v35
    dd 0x362a24ff, 0x00ff00ff    ; 03b54: v_and_b32_e32 v21, 0xff00ff, v18
    dd 0x32242488    ; 03b5c: v_lshrrev_b32_e32 v18, 8, v18
    dd 0xd6550013, 0x046ee913    ; 03b60: v_add3_u32 v19, v19, v116, v27
    dd 0xd6550016, 0x04c66116    ; 03b68: v_add3_u32 v22, v22, v48, v49
    dd 0xd6550017, 0x05eef917    ; 03b70: v_add3_u32 v23, v23, v124, v123
    dd 0x363630ff, 0x00ff00ff    ; 03b78: v_and_b32_e32 v27, 0xff00ff, v24
    dd 0x32303088    ; 03b80: v_lshrrev_b32_e32 v24, 8, v24
    dd 0xd6550019, 0x04ef0719    ; 03b84: v_add3_u32 v25, v25, v131, v59
    dd 0x364234ff, 0x00ff00ff    ; 03b8c: v_and_b32_e32 v33, 0xff00ff, v26
    dd 0x32343488    ; 03b94: v_lshrrev_b32_e32 v26, 8, v26
    dd 0xd655001c, 0x04cf151c    ; 03b98: v_add3_u32 v28, v28, v138, v51
    dd 0xd655001d, 0x0526911d    ; 03ba0: v_add3_u32 v29, v29, v72, v73
    dd 0x364040ff, 0x00ff00ff    ; 03ba8: v_and_b32_e32 v32, 0xff00ff, v32
    dd 0x36443cff, 0x00ff00ff    ; 03bb0: v_and_b32_e32 v34, 0xff00ff, v30
    dd 0x323c3c88    ; 03bb8: v_lshrrev_b32_e32 v30, 8, v30
    dd 0x36461cff, 0x00ff00ff    ; 03bbc: v_and_b32_e32 v35, 0xff00ff, v14
    dd 0xbe8400ff, 0x00ff00ff    ; 03bc4: s_mov_b32 s4, 0xff00ff
    dd 0xbf8704a9    ; 03bcc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x000e0004, 0x24400b0e    ; 03bd0: v_dual_lshrrev_b32 v14, 8, v14 :: v_dual_bitop2_b32 v36, s4, v11 bitop3:0x40
    dd 0xbe8400ff, 0x00ff00ff    ; 03bdc: s_mov_b32 s4, 0xff00ff
    dd 0xcf552088, 0x000b0004, 0x1040100b    ; 03be4: v_dual_lshrrev_b32 v11, 8, v11 :: v_dual_bitop2_b32 v16, s4, v16 bitop3:0x40
    dd 0x364e1eff, 0x00ff00ff    ; 03bf0: v_and_b32_e32 v39, 0xff00ff, v15
    dd 0xbe8400ff, 0x00ff00ff    ; 03bf8: s_mov_b32 s4, 0xff00ff
    dd 0xbf8704b9    ; 03c00: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x000f0004, 0x1240120f    ; 03c04: v_dual_lshrrev_b32 v15, 8, v15 :: v_dual_bitop2_b32 v18, s4, v18 bitop3:0x40
    dd 0x365022ff, 0x00ff00ff    ; 03c10: v_and_b32_e32 v40, 0xff00ff, v17
    dd 0xbe8400ff, 0x00ff00ff    ; 03c18: s_mov_b32 s4, 0xff00ff
    dd 0xcf552088, 0x00110004, 0x29401611    ; 03c20: v_dual_lshrrev_b32 v17, 8, v17 :: v_dual_bitop2_b32 v41, s4, v22 bitop3:0x40
    dd 0xbe8400ff, 0x00ff00ff    ; 03c2c: s_mov_b32 s4, 0xff00ff
    dd 0xbf8704a9    ; 03c34: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00160004, 0x2a401316    ; 03c38: v_dual_lshrrev_b32 v22, 8, v22 :: v_dual_bitop2_b32 v42, s4, v19 bitop3:0x40
    dd 0xbe8400ff, 0x00ff00ff    ; 03c44: s_mov_b32 s4, 0xff00ff
    dd 0xcf552088, 0x00130004, 0x18401813    ; 03c4c: v_dual_lshrrev_b32 v19, 8, v19 :: v_dual_bitop2_b32 v24, s4, v24 bitop3:0x40
    dd 0x36562eff, 0x00ff00ff    ; 03c58: v_and_b32_e32 v43, 0xff00ff, v23
    dd 0xbe8400ff, 0x00ff00ff    ; 03c60: s_mov_b32 s4, 0xff00ff
    dd 0xbf8704d9    ; 03c68: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00170004, 0x1a401a17    ; 03c6c: v_dual_lshrrev_b32 v23, 8, v23 :: v_dual_bitop2_b32 v26, s4, v26 bitop3:0x40
    dd 0x365832ff, 0x00ff00ff    ; 03c78: v_and_b32_e32 v44, 0xff00ff, v25
    dd 0x32323288    ; 03c80: v_lshrrev_b32_e32 v25, 8, v25
    dd 0x365a3aff, 0x00ff00ff    ; 03c84: v_and_b32_e32 v45, 0xff00ff, v29
    dd 0xbe8400ff, 0x00ff00ff    ; 03c8c: s_mov_b32 s4, 0xff00ff
    dd 0xcf552088, 0x001d0004, 0x2e401c1d    ; 03c94: v_dual_lshrrev_b32 v29, 8, v29 :: v_dual_bitop2_b32 v46, s4, v28 bitop3:0x40
    dd 0xbe8400ff, 0x00ff00ff    ; 03ca0: s_mov_b32 s4, 0xff00ff
    dd 0xbf870009    ; 03ca8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x001c0004, 0x1e401e1c    ; 03cac: v_dual_lshrrev_b32 v28, 8, v28 :: v_dual_bitop2_b32 v30, s4, v30 bitop3:0x40
    dd 0xd655001f, 0x047e4b23    ; 03cb8: v_add3_u32 v31, v35, v37, v31
    dd 0x361c1cff, 0x00ff00ff    ; 03cc0: v_and_b32_e32 v14, 0xff00ff, v14
    dd 0xd6550022, 0x048a4d24    ; 03cc8: v_add3_u32 v34, v36, v38, v34
    dd 0x361616ff, 0x00ff00ff    ; 03cd0: v_and_b32_e32 v11, 0xff00ff, v11
    dd 0x361e1eff, 0x00ff00ff    ; 03cd8: v_and_b32_e32 v15, 0xff00ff, v15
    dd 0x362222ff, 0x00ff00ff    ; 03ce0: v_and_b32_e32 v17, 0xff00ff, v17
    dd 0xd6550014, 0x04a62915    ; 03ce8: v_add3_u32 v20, v21, v20, v41
    dd 0x362a2cff, 0x00ff00ff    ; 03cf0: v_and_b32_e32 v21, 0xff00ff, v22
    dd 0xd6550016, 0x04aa4f28    ; 03cf8: v_add3_u32 v22, v40, v39, v42
    dd 0x362626ff, 0x00ff00ff    ; 03d00: v_and_b32_e32 v19, 0xff00ff, v19
    dd 0x362e2eff, 0x00ff00ff    ; 03d08: v_and_b32_e32 v23, 0xff00ff, v23
    dd 0x363232ff, 0x00ff00ff    ; 03d10: v_and_b32_e32 v25, 0xff00ff, v25
    dd 0xd655001b, 0x04b63721    ; 03d18: v_add3_u32 v27, v33, v27, v45
    dd 0x363a3aff, 0x00ff00ff    ; 03d20: v_and_b32_e32 v29, 0xff00ff, v29
    dd 0xd6550021, 0x04ba572c    ; 03d28: v_add3_u32 v33, v44, v43, v46
    dd 0x363838ff, 0x00ff00ff    ; 03d30: v_and_b32_e32 v28, 0xff00ff, v28
    dd 0xd6550001, 0x0482030e    ; 03d38: v_add3_u32 v1, v14, v1, v32
    dd 0xd655000b, 0x047a150b    ; 03d40: v_add3_u32 v11, v11, v10, v30
    dd 0xd6550015, 0x04562112    ; 03d48: v_add3_u32 v21, v18, v16, v21
    dd 0xd655000f, 0x044e1f11    ; 03d50: v_add3_u32 v15, v17, v15, v19
    dd 0xd6550011, 0x0476311a    ; 03d58: v_add3_u32 v17, v26, v24, v29
    dd 0xd6550013, 0x04722f19    ; 03d60: v_add3_u32 v19, v25, v23, v28
    dd 0xbe8400ff, 0x000003ff    ; 03d68: s_mov_b32 s4, 0x3ff
    dd 0xbf8704a9    ; 03d70: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x001f0004, 0x0a401f0e    ; 03d74: v_dual_lshrrev_b32 v14, 16, v31 :: v_dual_bitop2_b32 v10, s4, v31 bitop3:0x40
    dd 0xbe8400ff, 0x000003ff    ; 03d80: s_mov_b32 s4, 0x3ff
    dd 0xcf552090, 0x00140004, 0x10401412    ; 03d88: v_dual_lshrrev_b32 v18, 16, v20 :: v_dual_bitop2_b32 v16, s4, v20 bitop3:0x40
    dd 0xbe8400ff, 0x000003ff    ; 03d94: s_mov_b32 s4, 0x3ff
    dd 0xbf8704c9    ; 03d9c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x001b0004, 0x17401b18    ; 03da0: v_dual_lshrrev_b32 v24, 16, v27 :: v_dual_bitop2_b32 v23, s4, v27 bitop3:0x40
    dd 0xcf455090, 0x001f0090, 0x1a002219    ; 03dac: v_dual_lshlrev_b32 v25, 16, v31 :: v_dual_lshrrev_b32 v26, 16, v34
    dd 0x36382cff, 0x000003ff    ; 03db8: v_and_b32_e32 v28, 0x3ff, v22
    dd 0xbe8400ff, 0x000003ff    ; 03dc0: s_mov_b32 s4, 0x3ff
    dd 0xcf552090, 0x00160004, 0x1d402116    ; 03dc8: v_dual_lshrrev_b32 v22, 16, v22 :: v_dual_bitop2_b32 v29, s4, v33 bitop3:0x40
    dd 0xcf550090, 0x0021008f, 0x20000a1e    ; 03dd4: v_dual_lshrrev_b32 v30, 16, v33 :: v_dual_add_nc_u32 v32, 15, v10
    dd 0xbe8400ff, 0x000003ff    ; 03de0: s_mov_b32 s4, 0x3ff
    dd 0xbf8704b9    ; 03de8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf41208f, 0x000e0004, 0x21400123    ; 03dec: v_dual_add_nc_u32 v35, 15, v14 :: v_dual_bitop2_b32 v33, s4, v1 bitop3:0x40
    dd 0xcf550090, 0x0001008f, 0x25001024    ; 03df8: v_dual_lshrrev_b32 v36, 16, v1 :: v_dual_add_nc_u32 v37, 15, v16
    dd 0xbe8400ff, 0x000003ff    ; 03e04: s_mov_b32 s4, 0x3ff
    dd 0xcf41208f, 0x00120004, 0x26401527    ; 03e0c: v_dual_add_nc_u32 v39, 15, v18 :: v_dual_bitop2_b32 v38, s4, v21 bitop3:0x40
    dd 0xcf550090, 0x0015008f, 0x17001728    ; 03e18: v_dual_lshrrev_b32 v40, 16, v21 :: v_dual_add_nc_u32 v23, 15, v23
    dd 0x365222ff, 0x000003ff    ; 03e24: v_and_b32_e32 v41, 0x3ff, v17
    dd 0xcf41508f, 0x00180090, 0x2a001118    ; 03e2c: v_dual_add_nc_u32 v24, 15, v24 :: v_dual_lshrrev_b32 v42, 16, v17
    dd 0xd657000a, 0x0465ff22, 0x000003ff    ; 03e38: v_and_or_b32 v10, v34, 0x3ff, v25
    dd 0x30320290    ; 03e44: v_lshlrev_b32_e32 v25, 16, v1
    dd 0xd657000e, 0x0469ff1f, 0x03ff0000    ; 03e48: v_and_or_b32 v14, v31, 0x3ff0000, v26
    dd 0x32341690    ; 03e54: v_lshrrev_b32_e32 v26, 16, v11
    dd 0xd6560010, 0x04712114    ; 03e58: v_lshl_or_b32 v16, v20, 16, v28
    dd 0x36381eff, 0x000003ff    ; 03e60: v_and_b32_e32 v28, 0x3ff, v15
    dd 0xd6570012, 0x0459ff14, 0x03ff0000    ; 03e68: v_and_or_b32 v18, v20, 0x3ff0000, v22
    dd 0x321e1e90    ; 03e74: v_lshrrev_b32_e32 v15, 16, v15
    dd 0xd6560014, 0x0475211b    ; 03e78: v_lshl_or_b32 v20, v27, 16, v29
    dd 0x363a26ff, 0x000003ff    ; 03e80: v_and_b32_e32 v29, 0x3ff, v19
    dd 0xd6570016, 0x0479ff1b, 0x03ff0000    ; 03e88: v_and_or_b32 v22, v27, 0x3ff0000, v30
    dd 0xcf555090, 0x00130084, 0x1b002013    ; 03e94: v_dual_lshrrev_b32 v19, 16, v19 :: v_dual_lshrrev_b32 v27, 4, v32
    dd 0xcf41508f, 0x00210084, 0x2100231f    ; 03ea0: v_dual_add_nc_u32 v31, 15, v33 :: v_dual_lshrrev_b32 v33, 4, v35
    dd 0xcf41508f, 0x00240084, 0x24002523    ; 03eac: v_dual_add_nc_u32 v35, 15, v36 :: v_dual_lshrrev_b32 v36, 4, v37
    dd 0xcf41508f, 0x00260084, 0x26002725    ; 03eb8: v_dual_add_nc_u32 v37, 15, v38 :: v_dual_lshrrev_b32 v38, 4, v39
    dd 0xcf41508f, 0x00280084, 0x17001727    ; 03ec4: v_dual_add_nc_u32 v39, 15, v40 :: v_dual_lshrrev_b32 v23, 4, v23
    dd 0xcf41508f, 0x00290084, 0x29001828    ; 03ed0: v_dual_add_nc_u32 v40, 15, v41 :: v_dual_lshrrev_b32 v41, 4, v24
    dd 0x4a54548f    ; 03edc: v_add_nc_u32_e32 v42, 15, v42
    dd 0xd6570018, 0x0465ff0b, 0x000003ff    ; 03ee0: v_and_or_b32 v24, v11, 0x3ff, v25
    dd 0xd657001a, 0x0469ff01, 0x03ff0000    ; 03eec: v_and_or_b32 v26, v1, 0x3ff0000, v26
    dd 0xd656001c, 0x04712115    ; 03ef8: v_lshl_or_b32 v28, v21, 16, v28
    dd 0xd657001e, 0x043dff15, 0x03ff0000    ; 03f00: v_and_or_b32 v30, v21, 0x3ff0000, v15
    dd 0xd6560020, 0x04752111    ; 03f0c: v_lshl_or_b32 v32, v17, 16, v29
    dd 0xd6570022, 0x044dff11, 0x03ff0000    ; 03f14: v_and_or_b32 v34, v17, 0x3ff0000, v19
    dd 0x32023e84    ; 03f20: v_lshrrev_b32_e32 v1, 4, v31
    dd 0xcf555084, 0x00230084, 0x0f00250b    ; 03f24: v_dual_lshrrev_b32 v11, 4, v35 :: v_dual_lshrrev_b32 v15, 4, v37
    dd 0xcf555084, 0x00270084, 0x13002811    ; 03f30: v_dual_lshrrev_b32 v17, 4, v39 :: v_dual_lshrrev_b32 v19, 4, v40
    dd 0xbf870093    ; 03f3c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf550084, 0x002a0101, 0x01001b15    ; 03f40: v_dual_lshrrev_b32 v21, 4, v42 :: v_dual_add_nc_u32 v1, v1, v27
    dd 0x4a3a4301    ; 03f4c: v_add_nc_u32_e32 v29, v1, v33
    dd 0xbf870091    ; 03f50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a3e171d    ; 03f54: v_add_nc_u32_e32 v31, v29, v11
    dd 0x4a42491f    ; 03f58: v_add_nc_u32_e32 v33, v31, v36
    dd 0xbf870091    ; 03f5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a461f21    ; 03f60: v_add_nc_u32_e32 v35, v33, v15
    dd 0x4a484d23    ; 03f64: v_add_nc_u32_e32 v36, v35, v38
    dd 0xbf870091    ; 03f68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a4a2324    ; 03f6c: v_add_nc_u32_e32 v37, v36, v17
    dd 0x4a2e2f25    ; 03f70: v_add_nc_u32_e32 v23, v37, v23
    dd 0xbf870091    ; 03f74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a4c2717    ; 03f78: v_add_nc_u32_e32 v38, v23, v19
    dd 0xd655000b, 0x04565326    ; 03f7c: v_add3_u32 v11, v38, v41, v21
    dd 0xbf870091    ; 03f84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a1e16fa, 0xff09110b    ; 03f88: v_add_nc_u32_dpp v15, v11, v11 row_shr:1 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a1e1efa, 0xff09120f    ; 03f90: v_add_nc_u32_dpp v15, v15, v15 row_shr:2 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 03f98: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a1e1efa, 0xff09140f    ; 03f9c: v_add_nc_u32_dpp v15, v15, v15 row_shr:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a1e1efa, 0xff09180f    ; 03fa4: v_add_nc_u32_dpp v15, v15, v15 row_shr:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 03fac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7600004, 0x02011f0f    ; 03fb0: v_readlane_b32 s4, v15, 15
    dd 0xd5010011, 0x01a80880    ; 03fb8: v_cndmask_b32_e64 v17, 0, s4, vcc_lo
    dd 0xbf870091    ; 03fc0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a1e230f    ; 03fc4: v_add_nc_u32_e32 v15, v15, v17
    dd 0x4c16170f    ; 03fc8: v_sub_nc_u32_e32 v11, v15, v11
    dd 0xd7600004, 0x02013f0f    ; 03fcc: v_readlane_b32 s4, v15, 31
    dd 0xbf870002    ; 03fd4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf41010b, 0x001b010b, 0x0f000119    ; 03fd8: v_dual_add_nc_u32 v25, v11, v27 :: v_dual_add_nc_u32 v15, v11, v1
    dd 0xcf41010b, 0x001d010b, 0x11001f1b    ; 03fe4: v_dual_add_nc_u32 v27, v11, v29 :: v_dual_add_nc_u32 v17, v11, v31
    dd 0x4a3a430b    ; 03ff0: v_add_nc_u32_e32 v29, v11, v33
    dd 0xbf882f9f    ; 03ff4: s_wait_alu depctr_va_vdst(2)
    dd 0xd9382000, 0x00180a0d    ; 03ff8: ds_store_2addr_b64 v13, v[10:11], v[24:25] offset1:32
    dd 0x4a26470b    ; 04000: v_add_nc_u32_e32 v19, v11, v35
    dd 0xbf882f9f    ; 04004: s_wait_alu depctr_va_vdst(2)
    dd 0xd9386040, 0x001a0e0d    ; 04008: ds_store_2addr_b64 v13, v[14:15], v[26:27] offset0:64 offset1:96
    dd 0x4a3e490b    ; 04010: v_add_nc_u32_e32 v31, v11, v36
    dd 0xbf882f9f    ; 04014: s_wait_alu depctr_va_vdst(2)
    dd 0xd938a080, 0x001c100d    ; 04018: ds_store_2addr_b64 v13, v[16:17], v[28:29] offset0:128 offset1:160
    dd 0xcf41010b, 0x0025010b, 0x21001715    ; 04020: v_dual_add_nc_u32 v21, v11, v37 :: v_dual_add_nc_u32 v33, v11, v23
    dd 0x4a2e4d0b    ; 0402c: v_add_nc_u32_e32 v23, v11, v38
    dd 0xbf882f9f    ; 04030: s_wait_alu depctr_va_vdst(2)
    dd 0xd938e0c0, 0x001e120d    ; 04034: ds_store_2addr_b64 v13, v[18:19], v[30:31] offset0:192 offset1:224
    dd 0xbf881f9f    ; 0403c: s_wait_alu depctr_va_vdst(1)
    dd 0xd9382000, 0x00201452    ; 04040: ds_store_2addr_b64 v82, v[20:21], v[32:33] offset1:32
    dd 0x4a465317    ; 04048: v_add_nc_u32_e32 v35, v23, v41
    dd 0xbf880f9f    ; 0404c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9386040, 0x00221652    ; 04050: ds_store_2addr_b64 v82, v[22:23], v[34:35] offset0:64 offset1:96
    dd 0xbfc50000    ; 04058: s_wait_xcnt 0x0
    dd 0xbe852000    ; 0405c: s_and_saveexec_b32 s5, s0
    dd 0xbf870009    ; 04060: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d05057e    ; 04064: s_xor_b32 s5, exec_lo, s5
    dd 0xbfa5000b    ; 04068: s_cbranch_execz 11
    dd 0xbf068044    ; 0406c: s_cmp_eq_u32 s68, 0
    dd 0x7e020280    ; 04070: v_mov_b32_e32 v1, 0
    dd 0x980680c1    ; 04074: s_cselect_b32 s6, -1, 0
    dd 0x91077e2b    ; 04078: s_and_not1_b32 s7, s43, exec_lo
    dd 0x8b067e06    ; 0407c: s_and_b32 s6, s6, exec_lo
    dd 0xbf88ff83    ; 04080: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e140204    ; 04084: v_mov_b32_e32 v10, s4
    dd 0x8c2b0607    ; 04088: s_or_b32 s43, s7, s6
    dd 0xbf880f9f    ; 0408c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8348400, 0x00000a01    ; 04090: ds_store_b32 v1, v10 offset:33792
    dd 0x8c7e057e    ; 04098: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbfa003f0    ; 0409c: s_branch 1008
    dd 0x8b008f72    ; 040a0: s_and_b32 s0, ttmp6, 15
    dd 0x9301ff72, 0x0004000c    ; 040a4: s_bfe_u32 s1, ttmp6, 0x4000c
    dd 0xbf870499    ; 040ac: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81018101    ; 040b0: s_add_co_i32 s1, s1, 1
    dd 0x96010175    ; 040b4: s_mul_i32 s1, ttmp9, s1
    dd 0xbf8704b9    ; 040b8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x81000100    ; 040bc: s_add_co_i32 s0, s0, s1
    dd 0xbf068002    ; 040c0: s_cmp_eq_u32 s2, 0
    dd 0x98000075    ; 040c4: s_cselect_b32 s0, ttmp9, s0
    dd 0x38000000    ; 040c8: v_or_b32_e32 v0, s0, v0
    dd 0xbe80007e    ; 040cc: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 040d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940080    ; 040d4: v_cmpx_eq_u32_e32 0, v0
    dd 0xbfa52471    ; 040d8: s_cbranch_execz 9329
    dd 0xca100080, 0x000000c1    ; 040dc: v_dual_mov_b32 v0, 0 :: v_dual_mov_b32 v1, -1
    dd 0xbf880f9f    ; 040e4: s_wait_alu depctr_va_vdst(0)
    dd 0xee068040, 0x00800000, 0x00000000    ; 040e8: global_store_b32 v0, v1, s[64:65]
    dd 0xbfb60003    ; 040f4: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 040f8: s_endpgm
    dd 0xbe843004    ; 040fc: s_and_not1_saveexec_b32 s4, s4
    dd 0xbfa5fcc0    ; 04100: s_cbranch_execz 64704
    dd 0xbf88ff83    ; 04104: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 04108: v_mov_b32_e32 v1, 0
    dd 0x8705c14a    ; 0410c: s_lshl1_add_u32 s5, s74, -1
    dd 0x8106c14a    ; 04110: s_add_co_i32 s6, s74, -1
    dd 0x7e080205    ; 04114: v_mov_b32_e32 v4, s5
    dd 0xbf880f9f    ; 04118: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x02180004, 0x00000001    ; 0411c: global_atomic_inc_u32 v4, v1, v4, s[52:53] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc00000    ; 04128: s_wait_loadcnt 0x0
    dd 0x7c9a0806    ; 0412c: v_cmp_ne_u32_e32 vcc_lo, s6, v4
    dd 0xbfc50000    ; 04130: s_wait_xcnt 0x0
    dd 0xbe86206a    ; 04134: s_and_saveexec_b32 s6, vcc_lo
    dd 0xbfa50010    ; 04138: s_cbranch_execz 16
    dd 0xbf880f83    ; 0413c: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xee050034, 0x00080004, 0x00000001    ; 04140: global_load_b32 v4, v1, s[52:53] scope:SCOPE_DEV
    dd 0xbfc00000    ; 0414c: s_wait_loadcnt 0x0
    dd 0x7c96084a    ; 04150: v_cmp_le_u32_e32 vcc_lo, s74, v4
    dd 0xbfa40009    ; 04154: s_cbranch_vccnz 9
    dd 0x7e080280    ; 04158: v_mov_b32_e32 v4, 0
    dd 0xbf830000    ; 0415c: s_sleep 0
    dd 0xbf880f9f    ; 04160: s_wait_alu depctr_va_vdst(0)
    dd 0xee050034, 0x00080005, 0x00000004    ; 04164: global_load_b32 v5, v4, s[52:53] scope:SCOPE_DEV
    dd 0xbfc00000    ; 04170: s_wait_loadcnt 0x0
    dd 0x7c980a4a    ; 04174: v_cmp_gt_u32_e32 vcc_lo, s74, v5
    dd 0xbfa4fff8    ; 04178: s_cbranch_vccnz 65528
    dd 0x8c7e067e    ; 0417c: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc10000    ; 04180: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 04184: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 04190: s_wait_loadcnt 0x0
    dd 0x7e080205    ; 04194: v_mov_b32_e32 v4, s5
    dd 0xbf880f9f    ; 04198: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x02080000, 0x00000001    ; 0419c: global_atomic_inc_u32 v1, v4, s[52:53] scope:SCOPE_DEV
    dd 0xbfc50000    ; 041a8: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 041ac: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf08ff3c, 0x00000180    ; 041b0: s_cmp_gt_u32 s60, 0x180
    dd 0xbfa1fc96    ; 041b8: s_cbranch_scc0 64662
    dd 0xbf88ff83    ; 041bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x160800ff, 0x00000060    ; 041c0: v_mul_u32_u24_e32 v4, 0x60, v0
    dd 0x7e020280    ; 041c8: v_mov_b32_e32 v1, 0
    dd 0x7c92008f    ; 041cc: v_cmp_lt_u32_e32 vcc_lo, 15, v0
    dd 0x300a0083    ; 041d0: v_lshlrev_b32_e32 v5, 3, v0
    dd 0xbf028744    ; 041d4: s_cmp_gt_i32 s68, 7
    dd 0x301a0882    ; 041d8: v_lshlrev_b32_e32 v13, 2, v4
    dd 0xbeac0080    ; 041dc: s_mov_b32 s44, 0
    dd 0xbeab0080    ; 041e0: s_mov_b32 s43, 0
    dd 0x4acc0aff, 0x00007800    ; 041e4: v_add_nc_u32_e32 v102, 0x7800, v5
    dd 0x4ace0aff, 0x00008000    ; 041ec: v_add_nc_u32_e32 v103, 0x8000, v5
    dd 0xbf880f9f    ; 041f4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850017    ; 041f8: s_clause 0x17
    dd 0xee05c032, 0x00000004, 0x0000200d    ; 041fc: global_load_b128 v[4:7], v13, s[50:51] offset:32
    dd 0xee05c032, 0x00000008, 0x0000300d    ; 04208: global_load_b128 v[8:11], v13, s[50:51] offset:48
    dd 0xee05c032, 0x0000000e, 0x0000000d    ; 04214: global_load_b128 v[14:17], v13, s[50:51]
    dd 0xee05c032, 0x00000012, 0x0000100d    ; 04220: global_load_b128 v[18:21], v13, s[50:51] offset:16
    dd 0xee05c032, 0x00000016, 0x0000600d    ; 0422c: global_load_b128 v[22:25], v13, s[50:51] offset:96
    dd 0xee05c032, 0x0000001a, 0x0000700d    ; 04238: global_load_b128 v[26:29], v13, s[50:51] offset:112
    dd 0xee05c032, 0x0000001e, 0x0000400d    ; 04244: global_load_b128 v[30:33], v13, s[50:51] offset:64
    dd 0xee05c032, 0x00000022, 0x0000500d    ; 04250: global_load_b128 v[34:37], v13, s[50:51] offset:80
    dd 0xee05c032, 0x00000026, 0x0000a00d    ; 0425c: global_load_b128 v[38:41], v13, s[50:51] offset:160
    dd 0xee05c032, 0x0000002a, 0x0000b00d    ; 04268: global_load_b128 v[42:45], v13, s[50:51] offset:176
    dd 0xee05c032, 0x0000002e, 0x0000800d    ; 04274: global_load_b128 v[46:49], v13, s[50:51] offset:128
    dd 0xee05c032, 0x00000032, 0x0000900d    ; 04280: global_load_b128 v[50:53], v13, s[50:51] offset:144
    dd 0xee05c032, 0x00000036, 0x0000e00d    ; 0428c: global_load_b128 v[54:57], v13, s[50:51] offset:224
    dd 0xee05c032, 0x0000003a, 0x0000f00d    ; 04298: global_load_b128 v[58:61], v13, s[50:51] offset:240
    dd 0xee05c032, 0x0000003e, 0x0000c00d    ; 042a4: global_load_b128 v[62:65], v13, s[50:51] offset:192
    dd 0xee05c032, 0x00000042, 0x0000d00d    ; 042b0: global_load_b128 v[66:69], v13, s[50:51] offset:208
    dd 0xee05c032, 0x00000046, 0x0001200d    ; 042bc: global_load_b128 v[70:73], v13, s[50:51] offset:288
    dd 0xee05c032, 0x0000004a, 0x0001300d    ; 042c8: global_load_b128 v[74:77], v13, s[50:51] offset:304
    dd 0xee05c032, 0x0000004e, 0x0001000d    ; 042d4: global_load_b128 v[78:81], v13, s[50:51] offset:256
    dd 0xee05c032, 0x00000052, 0x0001100d    ; 042e0: global_load_b128 v[82:85], v13, s[50:51] offset:272
    dd 0xee05c032, 0x00000056, 0x0001600d    ; 042ec: global_load_b128 v[86:89], v13, s[50:51] offset:352
    dd 0xee05c032, 0x0000005a, 0x0001700d    ; 042f8: global_load_b128 v[90:93], v13, s[50:51] offset:368
    dd 0xee05c032, 0x0000005e, 0x0001400d    ; 04304: global_load_b128 v[94:97], v13, s[50:51] offset:320
    dd 0xee05c032, 0x00000062, 0x0001500d    ; 04310: global_load_b128 v[98:101], v13, s[50:51] offset:336
    dd 0x980480c1    ; 0431c: s_cselect_b32 s4, -1, 0
    dd 0xbf028644    ; 04320: s_cmp_gt_i32 s68, 6
    dd 0x980580c1    ; 04324: s_cselect_b32 s5, -1, 0
    dd 0xbf028544    ; 04328: s_cmp_gt_i32 s68, 5
    dd 0x980680c1    ; 0432c: s_cselect_b32 s6, -1, 0
    dd 0xbf028444    ; 04330: s_cmp_gt_i32 s68, 4
    dd 0x980780c1    ; 04334: s_cselect_b32 s7, -1, 0
    dd 0xbf028344    ; 04338: s_cmp_gt_i32 s68, 3
    dd 0x980880c1    ; 0433c: s_cselect_b32 s8, -1, 0
    dd 0xbf028244    ; 04340: s_cmp_gt_i32 s68, 2
    dd 0x980980c1    ; 04344: s_cselect_b32 s9, -1, 0
    dd 0xbf028144    ; 04348: s_cmp_gt_i32 s68, 1
    dd 0x980a80c1    ; 0434c: s_cselect_b32 s10, -1, 0
    dd 0xbf028044    ; 04350: s_cmp_gt_i32 s68, 0
    dd 0x980b80c1    ; 04354: s_cselect_b32 s11, -1, 0
    dd 0xbf028f44    ; 04358: s_cmp_gt_i32 s68, 15
    dd 0x980c80c1    ; 0435c: s_cselect_b32 s12, -1, 0
    dd 0xbf028e44    ; 04360: s_cmp_gt_i32 s68, 14
    dd 0x980d80c1    ; 04364: s_cselect_b32 s13, -1, 0
    dd 0xbf028d44    ; 04368: s_cmp_gt_i32 s68, 13
    dd 0x980e80c1    ; 0436c: s_cselect_b32 s14, -1, 0
    dd 0xbf028c44    ; 04370: s_cmp_gt_i32 s68, 12
    dd 0x980f80c1    ; 04374: s_cselect_b32 s15, -1, 0
    dd 0xbf028b44    ; 04378: s_cmp_gt_i32 s68, 11
    dd 0x981080c1    ; 0437c: s_cselect_b32 s16, -1, 0
    dd 0xbf028a44    ; 04380: s_cmp_gt_i32 s68, 10
    dd 0x981180c1    ; 04384: s_cselect_b32 s17, -1, 0
    dd 0xbf028944    ; 04388: s_cmp_gt_i32 s68, 9
    dd 0x981280c1    ; 0438c: s_cselect_b32 s18, -1, 0
    dd 0xbf028844    ; 04390: s_cmp_gt_i32 s68, 8
    dd 0x981380c1    ; 04394: s_cselect_b32 s19, -1, 0
    dd 0xbf029744    ; 04398: s_cmp_gt_i32 s68, 23
    dd 0x981480c1    ; 0439c: s_cselect_b32 s20, -1, 0
    dd 0xbf029644    ; 043a0: s_cmp_gt_i32 s68, 22
    dd 0x981580c1    ; 043a4: s_cselect_b32 s21, -1, 0
    dd 0xbf029544    ; 043a8: s_cmp_gt_i32 s68, 21
    dd 0x981680c1    ; 043ac: s_cselect_b32 s22, -1, 0
    dd 0xbf029444    ; 043b0: s_cmp_gt_i32 s68, 20
    dd 0x981780c1    ; 043b4: s_cselect_b32 s23, -1, 0
    dd 0xbf029344    ; 043b8: s_cmp_gt_i32 s68, 19
    dd 0x981880c1    ; 043bc: s_cselect_b32 s24, -1, 0
    dd 0xbf029244    ; 043c0: s_cmp_gt_i32 s68, 18
    dd 0x981980c1    ; 043c4: s_cselect_b32 s25, -1, 0
    dd 0xbf029144    ; 043c8: s_cmp_gt_i32 s68, 17
    dd 0x981a80c1    ; 043cc: s_cselect_b32 s26, -1, 0
    dd 0xbf029044    ; 043d0: s_cmp_gt_i32 s68, 16
    dd 0x981b80c1    ; 043d4: s_cselect_b32 s27, -1, 0
    dd 0xbf029f44    ; 043d8: s_cmp_gt_i32 s68, 31
    dd 0x981c80c1    ; 043dc: s_cselect_b32 s28, -1, 0
    dd 0xbf029e44    ; 043e0: s_cmp_gt_i32 s68, 30
    dd 0x981d80c1    ; 043e4: s_cselect_b32 s29, -1, 0
    dd 0xbf029d44    ; 043e8: s_cmp_gt_i32 s68, 29
    dd 0x981e80c1    ; 043ec: s_cselect_b32 s30, -1, 0
    dd 0xbf029c44    ; 043f0: s_cmp_gt_i32 s68, 28
    dd 0x981f80c1    ; 043f4: s_cselect_b32 s31, -1, 0
    dd 0xbf029b44    ; 043f8: s_cmp_gt_i32 s68, 27
    dd 0x982180c1    ; 043fc: s_cselect_b32 s33, -1, 0
    dd 0xbf029a44    ; 04400: s_cmp_gt_i32 s68, 26
    dd 0x982280c1    ; 04404: s_cselect_b32 s34, -1, 0
    dd 0xbf029944    ; 04408: s_cmp_gt_i32 s68, 25
    dd 0x982380c1    ; 0440c: s_cselect_b32 s35, -1, 0
    dd 0xbf029844    ; 04410: s_cmp_gt_i32 s68, 24
    dd 0x982480c1    ; 04414: s_cselect_b32 s36, -1, 0
    dd 0xbf08ff3c, 0x000001f0    ; 04418: s_cmp_gt_u32 s60, 0x1f0
    dd 0x982580c1    ; 04420: s_cselect_b32 s37, -1, 0
    dd 0xbf08ff3c, 0x000001e0    ; 04424: s_cmp_gt_u32 s60, 0x1e0
    dd 0x982680c1    ; 0442c: s_cselect_b32 s38, -1, 0
    dd 0xbf08ff3c, 0x000001d0    ; 04430: s_cmp_gt_u32 s60, 0x1d0
    dd 0x982780c1    ; 04438: s_cselect_b32 s39, -1, 0
    dd 0xbf08ff3c, 0x000001c0    ; 0443c: s_cmp_gt_u32 s60, 0x1c0
    dd 0x982880c1    ; 04444: s_cselect_b32 s40, -1, 0
    dd 0xbf08ff3c, 0x000001b0    ; 04448: s_cmp_gt_u32 s60, 0x1b0
    dd 0x982980c1    ; 04450: s_cselect_b32 s41, -1, 0
    dd 0xbf08ff3c, 0x000001a0    ; 04454: s_cmp_gt_u32 s60, 0x1a0
    dd 0x982a80c1    ; 0445c: s_cselect_b32 s42, -1, 0
    dd 0xbf06994a    ; 04460: s_cmp_eq_u32 s74, 25
    dd 0x982d80c1    ; 04464: s_cselect_b32 s45, -1, 0
    dd 0xbfc00017    ; 04468: s_wait_loadcnt 0x17
    dd 0xbfc50000    ; 0446c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 04470: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501000d, 0x00420e80    ; 04474: v_cndmask_b32_e64 v13, 0, v7, s16
    dd 0xbfc00015    ; 0447c: s_wait_loadcnt 0x15
    dd 0xcf249080, 0x0c0b0080, 0x69081168    ; 04480: v_dual_cndmask_b32 v104, 0, v11, s12 :: v_dual_cndmask_b32 v105, 0, v17, s8
    dd 0xbfc00014    ; 0448c: s_wait_loadcnt 0x14
    dd 0xcf249080, 0x04150080, 0x6b05146a    ; 04490: v_dual_cndmask_b32 v106, 0, v21, s4 :: v_dual_cndmask_b32 v107, 0, v20, s5
    dd 0xcf249080, 0x06130080, 0x6d07126c    ; 0449c: v_dual_cndmask_b32 v108, 0, v19, s6 :: v_dual_cndmask_b32 v109, 0, v18, s7
    dd 0xcf249080, 0x09100080, 0x6f0a0f6e    ; 044a8: v_dual_cndmask_b32 v110, 0, v16, s9 :: v_dual_cndmask_b32 v111, 0, v15, s10
    dd 0xd5010070, 0x002e1c80    ; 044b4: v_cndmask_b32_e64 v112, 0, v14, s11
    dd 0x4a242513    ; 044bc: v_add_nc_u32_e32 v18, v19, v18
    dd 0xcf249080, 0x0d0a0080, 0x710e0913    ; 044c0: v_dual_cndmask_b32 v19, 0, v10, s13 :: v_dual_cndmask_b32 v113, 0, v9, s14
    dd 0xcf249080, 0x0f080080, 0x73110672    ; 044cc: v_dual_cndmask_b32 v114, 0, v8, s15 :: v_dual_cndmask_b32 v115, 0, v6, s17
    dd 0xcf249080, 0x12050080, 0x75130474    ; 044d8: v_dual_cndmask_b32 v116, 0, v5, s18 :: v_dual_cndmask_b32 v117, 0, v4, s19
    dd 0xbfc00010    ; 044e4: s_wait_loadcnt 0x10
    dd 0xcf409105, 0x00040080, 0x05142504    ; 044e8: v_dual_add_nc_u32 v4, v5, v4 :: v_dual_cndmask_b32 v5, 0, v37, s20
    dd 0xcf249080, 0x15240080, 0x77162376    ; 044f4: v_dual_cndmask_b32 v118, 0, v36, s21 :: v_dual_cndmask_b32 v119, 0, v35, s22
    dd 0xcf249080, 0x17220080, 0x79182178    ; 04500: v_dual_cndmask_b32 v120, 0, v34, s23 :: v_dual_cndmask_b32 v121, 0, v33, s24
    dd 0xcf249080, 0x19200080, 0x7b1a1f7a    ; 0450c: v_dual_cndmask_b32 v122, 0, v32, s25 :: v_dual_cndmask_b32 v123, 0, v31, s26
    dd 0xcf250080, 0x1b1e011f, 0x1e001e7c    ; 04518: v_dual_cndmask_b32 v124, 0, v30, s27 :: v_dual_add_nc_u32 v30, v31, v30
    dd 0xcf249080, 0x1c1d0080, 0x7d1d1c1f    ; 04524: v_dual_cndmask_b32 v31, 0, v29, s28 :: v_dual_cndmask_b32 v125, 0, v28, s29
    dd 0xcf249080, 0x1e1b0080, 0x7f1f1a7e    ; 04530: v_dual_cndmask_b32 v126, 0, v27, s30 :: v_dual_cndmask_b32 v127, 0, v26, s31
    dd 0xcf249080, 0x21190080, 0x81221880    ; 0453c: v_dual_cndmask_b32 v128, 0, v25, s33 :: v_dual_cndmask_b32 v129, 0, v24, s34
    dd 0xcf249080, 0x23170080, 0x83241682    ; 04548: v_dual_cndmask_b32 v130, 0, v23, s35 :: v_dual_cndmask_b32 v131, 0, v22, s36
    dd 0xcf249080, 0x251d0080, 0x1c261c1d    ; 04554: v_dual_cndmask_b32 v29, 0, v29, s37 :: v_dual_cndmask_b32 v28, 0, v28, s38
    dd 0xcf249080, 0x271b0080, 0x1a281a1b    ; 04560: v_dual_cndmask_b32 v27, 0, v27, s39 :: v_dual_cndmask_b32 v26, 0, v26, s40
    dd 0xcf249080, 0x29190080, 0x182a1819    ; 0456c: v_dual_cndmask_b32 v25, 0, v25, s41 :: v_dual_cndmask_b32 v24, 0, v24, s42
    dd 0xd5010017, 0x00b50117    ; 04578: v_cndmask_b32_e64 v23, v23, 0, s45
    dd 0xbfc0000c    ; 04580: s_wait_loadcnt 0xc
    dd 0xcf249080, 0x04350080, 0x85053484    ; 04584: v_dual_cndmask_b32 v132, 0, v53, s4 :: v_dual_cndmask_b32 v133, 0, v52, s5
    dd 0xcf249080, 0x06330080, 0x87073286    ; 04590: v_dual_cndmask_b32 v134, 0, v51, s6 :: v_dual_cndmask_b32 v135, 0, v50, s7
    dd 0xcf249080, 0x08310080, 0x89093088    ; 0459c: v_dual_cndmask_b32 v136, 0, v49, s8 :: v_dual_cndmask_b32 v137, 0, v48, s9
    dd 0xcf249080, 0x0a2f0080, 0x8b0b2e8a    ; 045a8: v_dual_cndmask_b32 v138, 0, v47, s10 :: v_dual_cndmask_b32 v139, 0, v46, s11
    dd 0xcf40912f, 0x002e0080, 0x2f0c2d2e    ; 045b4: v_dual_add_nc_u32 v46, v47, v46 :: v_dual_cndmask_b32 v47, 0, v45, s12
    dd 0xcf249080, 0x0d2c0080, 0x8d0e2b8c    ; 045c0: v_dual_cndmask_b32 v140, 0, v44, s13 :: v_dual_cndmask_b32 v141, 0, v43, s14
    dd 0xcf249080, 0x0f2a0080, 0x8f10298e    ; 045cc: v_dual_cndmask_b32 v142, 0, v42, s15 :: v_dual_cndmask_b32 v143, 0, v41, s16
    dd 0xcf249080, 0x11280080, 0x91122790    ; 045d8: v_dual_cndmask_b32 v144, 0, v40, s17 :: v_dual_cndmask_b32 v145, 0, v39, s18
    dd 0xcf250080, 0x13260127, 0x26002692    ; 045e4: v_dual_cndmask_b32 v146, 0, v38, s19 :: v_dual_add_nc_u32 v38, v39, v38
    dd 0xbfc00008    ; 045f0: s_wait_loadcnt 0x8
    dd 0xcf249080, 0x14450080, 0x93154427    ; 045f4: v_dual_cndmask_b32 v39, 0, v69, s20 :: v_dual_cndmask_b32 v147, 0, v68, s21
    dd 0xcf249080, 0x16430080, 0x95174294    ; 04600: v_dual_cndmask_b32 v148, 0, v67, s22 :: v_dual_cndmask_b32 v149, 0, v66, s23
    dd 0xcf249080, 0x18410080, 0x97194096    ; 0460c: v_dual_cndmask_b32 v150, 0, v65, s24 :: v_dual_cndmask_b32 v151, 0, v64, s25
    dd 0xcf249080, 0x1a3f0080, 0x991b3e98    ; 04618: v_dual_cndmask_b32 v152, 0, v63, s26 :: v_dual_cndmask_b32 v153, 0, v62, s27
    dd 0xcf40913f, 0x003e0080, 0x3f1c3d3e    ; 04624: v_dual_add_nc_u32 v62, v63, v62 :: v_dual_cndmask_b32 v63, 0, v61, s28
    dd 0xcf249080, 0x1d3c0080, 0x9b1e3b9a    ; 04630: v_dual_cndmask_b32 v154, 0, v60, s29 :: v_dual_cndmask_b32 v155, 0, v59, s30
    dd 0xcf249080, 0x1f3a0080, 0x9d21399c    ; 0463c: v_dual_cndmask_b32 v156, 0, v58, s31 :: v_dual_cndmask_b32 v157, 0, v57, s33
    dd 0xcf249080, 0x22380080, 0x9f23379e    ; 04648: v_dual_cndmask_b32 v158, 0, v56, s34 :: v_dual_cndmask_b32 v159, 0, v55, s35
    dd 0xcf249080, 0x24360080, 0x3d253da0    ; 04654: v_dual_cndmask_b32 v160, 0, v54, s36 :: v_dual_cndmask_b32 v61, 0, v61, s37
    dd 0xcf249080, 0x263c0080, 0x3b273b3c    ; 04660: v_dual_cndmask_b32 v60, 0, v60, s38 :: v_dual_cndmask_b32 v59, 0, v59, s39
    dd 0xcf249080, 0x283a0080, 0x3929393a    ; 0466c: v_dual_cndmask_b32 v58, 0, v58, s40 :: v_dual_cndmask_b32 v57, 0, v57, s41
    dd 0xd5010038, 0x00aa7080    ; 04678: v_cndmask_b32_e64 v56, 0, v56, s42
    dd 0xd5010037, 0x00b50137    ; 04680: v_cndmask_b32_e64 v55, v55, 0, s45
    dd 0xbfc00004    ; 04688: s_wait_loadcnt 0x4
    dd 0xcf249080, 0x04550080, 0xa20554a1    ; 0468c: v_dual_cndmask_b32 v161, 0, v85, s4 :: v_dual_cndmask_b32 v162, 0, v84, s5
    dd 0xcf249080, 0x06530080, 0xa40752a3    ; 04698: v_dual_cndmask_b32 v163, 0, v83, s6 :: v_dual_cndmask_b32 v164, 0, v82, s7
    dd 0xcf249080, 0x08510080, 0xa60950a5    ; 046a4: v_dual_cndmask_b32 v165, 0, v81, s8 :: v_dual_cndmask_b32 v166, 0, v80, s9
    dd 0xcf249080, 0x0a4f0080, 0xa80b4ea7    ; 046b0: v_dual_cndmask_b32 v167, 0, v79, s10 :: v_dual_cndmask_b32 v168, 0, v78, s11
    dd 0xcf40914f, 0x004e0080, 0x4f0c4d4e    ; 046bc: v_dual_add_nc_u32 v78, v79, v78 :: v_dual_cndmask_b32 v79, 0, v77, s12
    dd 0xcf249080, 0x0d4c0080, 0xaa0e4ba9    ; 046c8: v_dual_cndmask_b32 v169, 0, v76, s13 :: v_dual_cndmask_b32 v170, 0, v75, s14
    dd 0xcf249080, 0x0f4a0080, 0xac1049ab    ; 046d4: v_dual_cndmask_b32 v171, 0, v74, s15 :: v_dual_cndmask_b32 v172, 0, v73, s16
    dd 0xcf249080, 0x11480080, 0xae1247ad    ; 046e0: v_dual_cndmask_b32 v173, 0, v72, s17 :: v_dual_cndmask_b32 v174, 0, v71, s18
    dd 0xcf250080, 0x13460147, 0x460046af    ; 046ec: v_dual_cndmask_b32 v175, 0, v70, s19 :: v_dual_add_nc_u32 v70, v71, v70
    dd 0xbfc00000    ; 046f8: s_wait_loadcnt 0x0
    dd 0xcf249080, 0x14650080, 0xb0156447    ; 046fc: v_dual_cndmask_b32 v71, 0, v101, s20 :: v_dual_cndmask_b32 v176, 0, v100, s21
    dd 0xcf249080, 0x16630080, 0xb21762b1    ; 04708: v_dual_cndmask_b32 v177, 0, v99, s22 :: v_dual_cndmask_b32 v178, 0, v98, s23
    dd 0xcf249080, 0x18610080, 0xb41960b3    ; 04714: v_dual_cndmask_b32 v179, 0, v97, s24 :: v_dual_cndmask_b32 v180, 0, v96, s25
    dd 0xcf249080, 0x1a5f0080, 0xb61b5eb5    ; 04720: v_dual_cndmask_b32 v181, 0, v95, s26 :: v_dual_cndmask_b32 v182, 0, v94, s27
    dd 0xcf40915f, 0x005e0080, 0x5f1c5d5e    ; 0472c: v_dual_add_nc_u32 v94, v95, v94 :: v_dual_cndmask_b32 v95, 0, v93, s28
    dd 0xcf249080, 0x1d5c0080, 0xb81e5bb7    ; 04738: v_dual_cndmask_b32 v183, 0, v92, s29 :: v_dual_cndmask_b32 v184, 0, v91, s30
    dd 0xcf249080, 0x1f5a0080, 0xba2159b9    ; 04744: v_dual_cndmask_b32 v185, 0, v90, s31 :: v_dual_cndmask_b32 v186, 0, v89, s33
    dd 0xcf249080, 0x22580080, 0xbc2357bb    ; 04750: v_dual_cndmask_b32 v187, 0, v88, s34 :: v_dual_cndmask_b32 v188, 0, v87, s35
    dd 0xcf249080, 0x24560080, 0x5d255dbd    ; 0475c: v_dual_cndmask_b32 v189, 0, v86, s36 :: v_dual_cndmask_b32 v93, 0, v93, s37
    dd 0xcf249080, 0x265c0080, 0x5b275b5c    ; 04768: v_dual_cndmask_b32 v92, 0, v92, s38 :: v_dual_cndmask_b32 v91, 0, v91, s39
    dd 0xcf249080, 0x285a0080, 0x5929595a    ; 04774: v_dual_cndmask_b32 v90, 0, v90, s40 :: v_dual_cndmask_b32 v89, 0, v89, s41
    dd 0xd5010058, 0x00aab080    ; 04780: v_cndmask_b32_e64 v88, 0, v88, s42
    dd 0xd5010057, 0x00b50157    ; 04788: v_cndmask_b32_e64 v87, v87, 0, s45
    dd 0x4ad8db6c    ; 04790: v_add_nc_u32_e32 v108, v108, v109
    dd 0xd6550012, 0x04562912    ; 04794: v_add3_u32 v18, v18, v20, v21
    dd 0x4a28eb74    ; 0479c: v_add_nc_u32_e32 v20, v116, v117
    dd 0xd6550004, 0x041e0d04    ; 047a0: v_add3_u32 v4, v4, v6, v7
    dd 0x4a0cf97b    ; 047a8: v_add_nc_u32_e32 v6, v123, v124
    dd 0xd6550007, 0x0486411e    ; 047ac: v_add3_u32 v7, v30, v32, v33
    dd 0xcf410182, 0x00830117, 0x16001615    ; 047b4: v_dual_add_nc_u32 v21, v130, v131 :: v_dual_add_nc_u32 v22, v23, v22
    dd 0x4a2f178a    ; 047c0: v_add_nc_u32_e32 v23, v138, v139
    dd 0xd655001e, 0x04c6612e    ; 047c4: v_add3_u32 v30, v46, v48, v49
    dd 0x4a412591    ; 047cc: v_add_nc_u32_e32 v32, v145, v146
    dd 0xd6550021, 0x04a65126    ; 047d0: v_add3_u32 v33, v38, v40, v41
    dd 0x4a4d3398    ; 047d8: v_add_nc_u32_e32 v38, v152, v153
    dd 0xd6550028, 0x0506813e    ; 047dc: v_add3_u32 v40, v62, v64, v65
    dd 0x4a53419f    ; 047e4: v_add_nc_u32_e32 v41, v159, v160
    dd 0x4a5c6d37    ; 047e8: v_add_nc_u32_e32 v46, v55, v54
    dd 0x4a6151a7    ; 047ec: v_add_nc_u32_e32 v48, v167, v168
    dd 0xd6550031, 0x0546a14e    ; 047f0: v_add3_u32 v49, v78, v80, v81
    dd 0x4a6d5fae    ; 047f8: v_add_nc_u32_e32 v54, v174, v175
    dd 0xd6550037, 0x05269146    ; 047fc: v_add3_u32 v55, v70, v72, v73
    dd 0x4a7d6db5    ; 04804: v_add_nc_u32_e32 v62, v181, v182
    dd 0xd6550040, 0x0586c15e    ; 04808: v_add3_u32 v64, v94, v96, v97
    dd 0xcf4101bc, 0x00bd0157, 0x46005641    ; 04810: v_dual_add_nc_u32 v65, v188, v189 :: v_dual_add_nc_u32 v70, v87, v86
    dd 0xd6550048, 0x05aad76c    ; 0481c: v_add3_u32 v72, v108, v107, v106
    dd 0xd655000e, 0x043e1d12    ; 04824: v_add3_u32 v14, v18, v14, v15
    dd 0xd655000d, 0x0436e714    ; 0482c: v_add3_u32 v13, v20, v115, v13
    dd 0xd6550004, 0x04261104    ; 04834: v_add3_u32 v4, v4, v8, v9
    dd 0xd6550006, 0x05e6f506    ; 0483c: v_add3_u32 v6, v6, v122, v121
    dd 0xd6550007, 0x048e4507    ; 04844: v_add3_u32 v7, v7, v34, v35
    dd 0xd6550008, 0x06030315    ; 0484c: v_add3_u32 v8, v21, v129, v128
    dd 0xd6550009, 0x04663116    ; 04854: v_add3_u32 v9, v22, v24, v25
    dd 0xd655000f, 0x06231317    ; 0485c: v_add3_u32 v15, v23, v137, v136
    dd 0xd6550012, 0x04ce651e    ; 04864: v_add3_u32 v18, v30, v50, v51
    dd 0xd6550014, 0x063f2120    ; 0486c: v_add3_u32 v20, v32, v144, v143
    dd 0xd6550015, 0x04ae5521    ; 04874: v_add3_u32 v21, v33, v42, v43
    dd 0xd6550016, 0x065b2f26    ; 0487c: v_add3_u32 v22, v38, v151, v150
    dd 0xd6550017, 0x050e8528    ; 04884: v_add3_u32 v23, v40, v66, v67
    dd 0xd6550018, 0x06773d29    ; 0488c: v_add3_u32 v24, v41, v158, v157
    dd 0xd6550019, 0x04e6712e    ; 04894: v_add3_u32 v25, v46, v56, v57
    dd 0xd655001e, 0x06974d30    ; 0489c: v_add3_u32 v30, v48, v166, v165
    dd 0xd6550020, 0x054ea531    ; 048a4: v_add3_u32 v32, v49, v82, v83
    dd 0xd6550021, 0x06b35b36    ; 048ac: v_add3_u32 v33, v54, v173, v172
    dd 0xd6550022, 0x052e9537    ; 048b4: v_add3_u32 v34, v55, v74, v75
    dd 0xd6550023, 0x06cf693e    ; 048bc: v_add3_u32 v35, v62, v180, v179
    dd 0xd6550026, 0x058ec540    ; 048c4: v_add3_u32 v38, v64, v98, v99
    dd 0xd6550028, 0x06eb7741    ; 048cc: v_add3_u32 v40, v65, v187, v186
    dd 0xd6550029, 0x0566b146    ; 048d4: v_add3_u32 v41, v70, v88, v89
    dd 0xd655002a, 0x05bee148    ; 048dc: v_add3_u32 v42, v72, v112, v111
    dd 0xd655000e, 0x0446210e    ; 048e4: v_add3_u32 v14, v14, v16, v17
    dd 0xd655000d, 0x05c6e50d    ; 048ec: v_add3_u32 v13, v13, v114, v113
    dd 0xd6550004, 0x042e1504    ; 048f4: v_add3_u32 v4, v4, v10, v11
    dd 0xd6550006, 0x05def106    ; 048fc: v_add3_u32 v6, v6, v120, v119
    dd 0xd6550007, 0x04964907    ; 04904: v_add3_u32 v7, v7, v36, v37
    dd 0xd6550008, 0x05faff08    ; 0490c: v_add3_u32 v8, v8, v127, v126
    dd 0xd6550009, 0x046e3509    ; 04914: v_add3_u32 v9, v9, v26, v27
    dd 0xd655000a, 0x061b0f0f    ; 0491c: v_add3_u32 v10, v15, v135, v134
    dd 0xd655000b, 0x04d66912    ; 04924: v_add3_u32 v11, v18, v52, v53
    dd 0xd655000f, 0x06371d14    ; 0492c: v_add3_u32 v15, v20, v142, v141
    dd 0xd6550010, 0x04b65915    ; 04934: v_add3_u32 v16, v21, v44, v45
    dd 0xd6550011, 0x06532b16    ; 0493c: v_add3_u32 v17, v22, v149, v148
    dd 0xd6550012, 0x05168917    ; 04944: v_add3_u32 v18, v23, v68, v69
    dd 0xd6550014, 0x066f3918    ; 0494c: v_add3_u32 v20, v24, v156, v155
    dd 0xd6550015, 0x04ee7519    ; 04954: v_add3_u32 v21, v25, v58, v59
    dd 0xd6550016, 0x068f491e    ; 0495c: v_add3_u32 v22, v30, v164, v163
    dd 0xd6550017, 0x0556a920    ; 04964: v_add3_u32 v23, v32, v84, v85
    dd 0xd6550018, 0x06ab5721    ; 0496c: v_add3_u32 v24, v33, v171, v170
    dd 0xd6550019, 0x05369922    ; 04974: v_add3_u32 v25, v34, v76, v77
    dd 0xd655001a, 0x06c76523    ; 0497c: v_add3_u32 v26, v35, v178, v177
    dd 0xd655001b, 0x0596c926    ; 04984: v_add3_u32 v27, v38, v100, v101
    dd 0xd655001e, 0x06e37328    ; 0498c: v_add3_u32 v30, v40, v185, v184
    dd 0xd6550020, 0x056eb529    ; 04994: v_add3_u32 v32, v41, v90, v91
    dd 0xd6550021, 0x05a6dd2a    ; 0499c: v_add3_u32 v33, v42, v110, v105
    dd 0x36441cff, 0x00ff00ff    ; 049a4: v_and_b32_e32 v34, 0xff00ff, v14
    dd 0x321c1c88    ; 049ac: v_lshrrev_b32_e32 v14, 8, v14
    dd 0xd655000d, 0x05a2270d    ; 049b0: v_add3_u32 v13, v13, v19, v104
    dd 0x362608ff, 0x00ff00ff    ; 049b8: v_and_b32_e32 v19, 0xff00ff, v4
    dd 0x32080888    ; 049c0: v_lshrrev_b32_e32 v4, 8, v4
    dd 0xd6550005, 0x0416ed06    ; 049c4: v_add3_u32 v5, v6, v118, v5
    dd 0x360c0eff, 0x00ff00ff    ; 049cc: v_and_b32_e32 v6, 0xff00ff, v7
    dd 0x320e0e88    ; 049d4: v_lshrrev_b32_e32 v7, 8, v7
    dd 0xd6550008, 0x047efb08    ; 049d8: v_add3_u32 v8, v8, v125, v31
    dd 0xd6550009, 0x04763909    ; 049e0: v_add3_u32 v9, v9, v28, v29
    dd 0xd655000a, 0x06130b0a    ; 049e8: v_add3_u32 v10, v10, v133, v132
    dd 0x363816ff, 0x00ff00ff    ; 049f0: v_and_b32_e32 v28, 0xff00ff, v11
    dd 0x32161688    ; 049f8: v_lshrrev_b32_e32 v11, 8, v11
    dd 0xd655000f, 0x04bf190f    ; 049fc: v_add3_u32 v15, v15, v140, v47
    dd 0x363a20ff, 0x00ff00ff    ; 04a04: v_and_b32_e32 v29, 0xff00ff, v16
    dd 0x32202088    ; 04a0c: v_lshrrev_b32_e32 v16, 8, v16
    dd 0xd6550011, 0x049f2711    ; 04a10: v_add3_u32 v17, v17, v147, v39
    dd 0x363e24ff, 0x00ff00ff    ; 04a18: v_and_b32_e32 v31, 0xff00ff, v18
    dd 0x32242488    ; 04a20: v_lshrrev_b32_e32 v18, 8, v18
    dd 0xd6550014, 0x04ff3514    ; 04a24: v_add3_u32 v20, v20, v154, v63
    dd 0xd6550015, 0x04f67915    ; 04a2c: v_add3_u32 v21, v21, v60, v61
    dd 0xd6550016, 0x06874516    ; 04a34: v_add3_u32 v22, v22, v162, v161
    dd 0x36462eff, 0x00ff00ff    ; 04a3c: v_and_b32_e32 v35, 0xff00ff, v23
    dd 0x322e2e88    ; 04a44: v_lshrrev_b32_e32 v23, 8, v23
    dd 0xd6550018, 0x053f5318    ; 04a48: v_add3_u32 v24, v24, v169, v79
    dd 0x364832ff, 0x00ff00ff    ; 04a50: v_and_b32_e32 v36, 0xff00ff, v25
    dd 0x32323288    ; 04a58: v_lshrrev_b32_e32 v25, 8, v25
    dd 0xd655001a, 0x051f611a    ; 04a5c: v_add3_u32 v26, v26, v176, v71
    dd 0x364a36ff, 0x00ff00ff    ; 04a64: v_and_b32_e32 v37, 0xff00ff, v27
    dd 0x32363688    ; 04a6c: v_lshrrev_b32_e32 v27, 8, v27
    dd 0xd655001e, 0x057f6f1e    ; 04a70: v_add3_u32 v30, v30, v183, v95
    dd 0xd6550020, 0x0576b920    ; 04a78: v_add3_u32 v32, v32, v92, v93
    dd 0x361c1cff, 0x00ff00ff    ; 04a80: v_and_b32_e32 v14, 0xff00ff, v14
    dd 0x364c42ff, 0x00ff00ff    ; 04a88: v_and_b32_e32 v38, 0xff00ff, v33
    dd 0xbe8400ff, 0x00ff00ff    ; 04a90: s_mov_b32 s4, 0xff00ff
    dd 0xbf8704b9    ; 04a98: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00210004, 0x04400421    ; 04a9c: v_dual_lshrrev_b32 v33, 8, v33 :: v_dual_bitop2_b32 v4, s4, v4 bitop3:0x40
    dd 0x364e1aff, 0x00ff00ff    ; 04aa8: v_and_b32_e32 v39, 0xff00ff, v13
    dd 0xbe8400ff, 0x00ff00ff    ; 04ab0: s_mov_b32 s4, 0xff00ff
    dd 0xcf552088, 0x000d0004, 0x0740070d    ; 04ab8: v_dual_lshrrev_b32 v13, 8, v13 :: v_dual_bitop2_b32 v7, s4, v7 bitop3:0x40
    dd 0x36500aff, 0x00ff00ff    ; 04ac4: v_and_b32_e32 v40, 0xff00ff, v5
    dd 0x320a0a88    ; 04acc: v_lshrrev_b32_e32 v5, 8, v5
    dd 0xbe8400ff, 0x00ff00ff    ; 04ad0: s_mov_b32 s4, 0xff00ff
    dd 0xbf8704a9    ; 04ad8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf412106, 0x00130004, 0x29400906    ; 04adc: v_dual_add_nc_u32 v6, v6, v19 :: v_dual_bitop2_b32 v41, s4, v9 bitop3:0x40
    dd 0xbe8400ff, 0x00ff00ff    ; 04ae8: s_mov_b32 s4, 0xff00ff
    dd 0xcf552088, 0x00090004, 0x13400809    ; 04af0: v_dual_lshrrev_b32 v9, 8, v9 :: v_dual_bitop2_b32 v19, s4, v8 bitop3:0x40
    dd 0xbe8400ff, 0x00ff00ff    ; 04afc: s_mov_b32 s4, 0xff00ff
    dd 0xbf870009    ; 04b04: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00080004, 0x0b400b08    ; 04b08: v_dual_lshrrev_b32 v8, 8, v8 :: v_dual_bitop2_b32 v11, s4, v11 bitop3:0x40
    dd 0x365414ff, 0x00ff00ff    ; 04b14: v_and_b32_e32 v42, 0xff00ff, v10
    dd 0xcf550088, 0x000a011d, 0x1c001c0a    ; 04b1c: v_dual_lshrrev_b32 v10, 8, v10 :: v_dual_add_nc_u32 v28, v29, v28
    dd 0x362020ff, 0x00ff00ff    ; 04b28: v_and_b32_e32 v16, 0xff00ff, v16
    dd 0x363a1eff, 0x00ff00ff    ; 04b30: v_and_b32_e32 v29, 0xff00ff, v15
    dd 0xbe8400ff, 0x00ff00ff    ; 04b38: s_mov_b32 s4, 0xff00ff
    dd 0xbf8704d9    ; 04b40: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x000f0004, 0x1240120f    ; 04b44: v_dual_lshrrev_b32 v15, 8, v15 :: v_dual_bitop2_b32 v18, s4, v18 bitop3:0x40
    dd 0x365622ff, 0x00ff00ff    ; 04b50: v_and_b32_e32 v43, 0xff00ff, v17
    dd 0x32222288    ; 04b58: v_lshrrev_b32_e32 v17, 8, v17
    dd 0x36582aff, 0x00ff00ff    ; 04b5c: v_and_b32_e32 v44, 0xff00ff, v21
    dd 0xbe8400ff, 0x00ff00ff    ; 04b64: s_mov_b32 s4, 0xff00ff
    dd 0xcf552088, 0x00150004, 0x2d401415    ; 04b6c: v_dual_lshrrev_b32 v21, 8, v21 :: v_dual_bitop2_b32 v45, s4, v20 bitop3:0x40
    dd 0xbe8400ff, 0x00ff00ff    ; 04b78: s_mov_b32 s4, 0xff00ff
    dd 0xbf870009    ; 04b80: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00140004, 0x17401714    ; 04b84: v_dual_lshrrev_b32 v20, 8, v20 :: v_dual_bitop2_b32 v23, s4, v23 bitop3:0x40
    dd 0x365c2cff, 0x00ff00ff    ; 04b90: v_and_b32_e32 v46, 0xff00ff, v22
    dd 0xcf550088, 0x00160124, 0x23002316    ; 04b98: v_dual_lshrrev_b32 v22, 8, v22 :: v_dual_add_nc_u32 v35, v36, v35
    dd 0x363232ff, 0x00ff00ff    ; 04ba4: v_and_b32_e32 v25, 0xff00ff, v25
    dd 0x364830ff, 0x00ff00ff    ; 04bac: v_and_b32_e32 v36, 0xff00ff, v24
    dd 0xbe8400ff, 0x00ff00ff    ; 04bb4: s_mov_b32 s4, 0xff00ff
    dd 0xbf8704b9    ; 04bbc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00180004, 0x1b401b18    ; 04bc0: v_dual_lshrrev_b32 v24, 8, v24 :: v_dual_bitop2_b32 v27, s4, v27 bitop3:0x40
    dd 0x365e34ff, 0x00ff00ff    ; 04bcc: v_and_b32_e32 v47, 0xff00ff, v26
    dd 0xbe8400ff, 0x00ff00ff    ; 04bd4: s_mov_b32 s4, 0xff00ff
    dd 0xcf552088, 0x001a0004, 0x3040201a    ; 04bdc: v_dual_lshrrev_b32 v26, 8, v26 :: v_dual_bitop2_b32 v48, s4, v32 bitop3:0x40
    dd 0xbe8400ff, 0x00ff00ff    ; 04be8: s_mov_b32 s4, 0xff00ff
    dd 0xbf8704a9    ; 04bf0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00200004, 0x31401e20    ; 04bf4: v_dual_lshrrev_b32 v32, 8, v32 :: v_dual_bitop2_b32 v49, s4, v30 bitop3:0x40
    dd 0xbe8400ff, 0x00ff00ff    ; 04c00: s_mov_b32 s4, 0xff00ff
    dd 0xcf552088, 0x001e0004, 0x2140211e    ; 04c08: v_dual_lshrrev_b32 v30, 8, v30 :: v_dual_bitop2_b32 v33, s4, v33 bitop3:0x40
    dd 0x361a1aff, 0x00ff00ff    ; 04c14: v_and_b32_e32 v13, 0xff00ff, v13
    dd 0x360a0aff, 0x00ff00ff    ; 04c1c: v_and_b32_e32 v5, 0xff00ff, v5
    dd 0xd6550022, 0x048a5306    ; 04c24: v_add3_u32 v34, v6, v41, v34
    dd 0xbe8400ff, 0x00ff00ff    ; 04c2c: s_mov_b32 s4, 0xff00ff
    dd 0xbf8704a9    ; 04c34: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf412107, 0x00040004, 0x06400904    ; 04c38: v_dual_add_nc_u32 v4, v7, v4 :: v_dual_bitop2_b32 v6, s4, v9 bitop3:0x40
    dd 0xbe8400ff, 0x00ff00ff    ; 04c44: s_mov_b32 s4, 0xff00ff
    dd 0xcf412128, 0x00270004, 0x08400807    ; 04c4c: v_dual_add_nc_u32 v7, v40, v39 :: v_dual_bitop2_b32 v8, s4, v8 bitop3:0x40
    dd 0xbe8400ff, 0x00ff00ff    ; 04c58: s_mov_b32 s4, 0xff00ff
    dd 0xbf8704a9    ; 04c60: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf412110, 0x000b0004, 0x09400a0a    ; 04c64: v_dual_add_nc_u32 v10, v16, v11 :: v_dual_bitop2_b32 v9, s4, v10 bitop3:0x40
    dd 0xbe8400ff, 0x00ff00ff    ; 04c70: s_mov_b32 s4, 0xff00ff
    dd 0xcf41211d, 0x002a0004, 0x0f400f0b    ; 04c78: v_dual_add_nc_u32 v11, v29, v42 :: v_dual_bitop2_b32 v15, s4, v15 bitop3:0x40
    dd 0x362022ff, 0x00ff00ff    ; 04c84: v_and_b32_e32 v16, 0xff00ff, v17
    dd 0xd6550011, 0x04b23f1c    ; 04c8c: v_add3_u32 v17, v28, v31, v44
    dd 0x362a2aff, 0x00ff00ff    ; 04c94: v_and_b32_e32 v21, 0xff00ff, v21
    dd 0x362828ff, 0x00ff00ff    ; 04c9c: v_and_b32_e32 v20, 0xff00ff, v20
    dd 0xbe8400ff, 0x00ff00ff    ; 04ca4: s_mov_b32 s4, 0xff00ff
    dd 0xbf8704a9    ; 04cac: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf412119, 0x00170004, 0x16401617    ; 04cb0: v_dual_add_nc_u32 v23, v25, v23 :: v_dual_bitop2_b32 v22, s4, v22 bitop3:0x40
    dd 0xbe8400ff, 0x00ff00ff    ; 04cbc: s_mov_b32 s4, 0xff00ff
    dd 0xcf412124, 0x002e0004, 0x18401819    ; 04cc4: v_dual_add_nc_u32 v25, v36, v46 :: v_dual_bitop2_b32 v24, s4, v24 bitop3:0x40
    dd 0x363434ff, 0x00ff00ff    ; 04cd0: v_and_b32_e32 v26, 0xff00ff, v26
    dd 0xd655001c, 0x04c24b23    ; 04cd8: v_add3_u32 v28, v35, v37, v48
    dd 0x363a40ff, 0x00ff00ff    ; 04ce0: v_and_b32_e32 v29, 0xff00ff, v32
    dd 0x363c3cff, 0x00ff00ff    ; 04ce8: v_and_b32_e32 v30, 0xff00ff, v30
    dd 0xd655001f, 0x043a0d04    ; 04cf0: v_add3_u32 v31, v4, v6, v14
    dd 0xd6550006, 0x049a2707    ; 04cf8: v_add3_u32 v6, v7, v19, v38
    dd 0x4a081b05    ; 04d00: v_add_nc_u32_e32 v4, v5, v13
    dd 0x4a0a130f    ; 04d04: v_add_nc_u32_e32 v5, v15, v9
    dd 0xd6550007, 0x0456250a    ; 04d08: v_add3_u32 v7, v10, v18, v21
    dd 0xd6550009, 0x04b6570b    ; 04d10: v_add3_u32 v9, v11, v43, v45
    dd 0x4a142d18    ; 04d18: v_add_nc_u32_e32 v10, v24, v22
    dd 0xd655000b, 0x04763717    ; 04d1c: v_add3_u32 v11, v23, v27, v29
    dd 0xd655000d, 0x04c65f19    ; 04d24: v_add3_u32 v13, v25, v47, v49
    dd 0xbe8400ff, 0x000007ff    ; 04d2c: s_mov_b32 s4, 0x7ff
    dd 0xbf8704a9    ; 04d34: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00220004, 0x0e40220f    ; 04d38: v_dual_lshrrev_b32 v15, 16, v34 :: v_dual_bitop2_b32 v14, s4, v34 bitop3:0x40
    dd 0xbe8400ff, 0x000007ff    ; 04d44: s_mov_b32 s4, 0x7ff
    dd 0xcf552090, 0x00110004, 0x12401113    ; 04d4c: v_dual_lshrrev_b32 v19, 16, v17 :: v_dual_bitop2_b32 v18, s4, v17 bitop3:0x40
    dd 0x362a38ff, 0x000007ff    ; 04d58: v_and_b32_e32 v21, 0x7ff, v28
    dd 0xcf551090, 0x001c0090, 0x17002216    ; 04d60: v_dual_lshrrev_b32 v22, 16, v28 :: v_dual_lshlrev_b32 v23, 16, v34
    dd 0xd6550018, 0x04861104    ; 04d6c: v_add3_u32 v24, v4, v8, v33
    dd 0xd6550005, 0x04522105    ; 04d74: v_add3_u32 v5, v5, v16, v20
    dd 0xd6550014, 0x047a350a    ; 04d7c: v_add3_u32 v20, v10, v26, v30
    dd 0xbe8400ff, 0x000007ff    ; 04d84: s_mov_b32 s4, 0x7ff
    dd 0xbf870009    ; 04d8c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf41208f, 0x000e0004, 0x0a401f08    ; 04d90: v_dual_add_nc_u32 v8, 15, v14 :: v_dual_bitop2_b32 v10, s4, v31 bitop3:0x40
    dd 0x4a1c1e8f    ; 04d9c: v_add_nc_u32_e32 v14, 15, v15
    dd 0xcf550090, 0x001f008f, 0x1000120f    ; 04da0: v_dual_lshrrev_b32 v15, 16, v31 :: v_dual_add_nc_u32 v16, 15, v18
    dd 0x36240eff, 0x000007ff    ; 04dac: v_and_b32_e32 v18, 0x7ff, v7
    dd 0x4a26268f    ; 04db4: v_add_nc_u32_e32 v19, 15, v19
    dd 0xcf550090, 0x0007008f, 0x15001519    ; 04db8: v_dual_lshrrev_b32 v25, 16, v7 :: v_dual_add_nc_u32 v21, 15, v21
    dd 0x363416ff, 0x000007ff    ; 04dc4: v_and_b32_e32 v26, 0x7ff, v11
    dd 0xcf41508f, 0x00160090, 0x1b000b16    ; 04dcc: v_dual_add_nc_u32 v22, 15, v22 :: v_dual_lshrrev_b32 v27, 16, v11
    dd 0xd6570004, 0x045dff06, 0x000007ff    ; 04dd8: v_and_or_b32 v4, v6, 0x7ff, v23
    dd 0xcf455090, 0x001f0090, 0x1d000617    ; 04de4: v_dual_lshlrev_b32 v23, 16, v31 :: v_dual_lshrrev_b32 v29, 16, v6
    dd 0x363c12ff, 0x000007ff    ; 04df0: v_and_b32_e32 v30, 0x7ff, v9
    dd 0x32121290    ; 04df8: v_lshrrev_b32_e32 v9, 16, v9
    dd 0x36401aff, 0x000007ff    ; 04dfc: v_and_b32_e32 v32, 0x7ff, v13
    dd 0xcf555090, 0x000d0084, 0x2100080d    ; 04e04: v_dual_lshrrev_b32 v13, 16, v13 :: v_dual_lshrrev_b32 v33, 4, v8
    dd 0x4a46148f    ; 04e10: v_add_nc_u32_e32 v35, 15, v10
    dd 0xcf550084, 0x000e008f, 0x0f000f24    ; 04e14: v_dual_lshrrev_b32 v36, 4, v14 :: v_dual_add_nc_u32 v15, 15, v15
    dd 0xcf550084, 0x0010008f, 0x26001225    ; 04e20: v_dual_lshrrev_b32 v37, 4, v16 :: v_dual_add_nc_u32 v38, 15, v18
    dd 0xcf550084, 0x0013008f, 0x19001913    ; 04e2c: v_dual_lshrrev_b32 v19, 4, v19 :: v_dual_add_nc_u32 v25, 15, v25
    dd 0xcf550084, 0x0015008f, 0x1a001a15    ; 04e38: v_dual_lshrrev_b32 v21, 4, v21 :: v_dual_add_nc_u32 v26, 15, v26
    dd 0xcf550084, 0x0016008f, 0x16001b27    ; 04e44: v_dual_lshrrev_b32 v39, 4, v22 :: v_dual_add_nc_u32 v22, 15, v27
    dd 0xd6570006, 0x045dff18, 0x000007ff    ; 04e50: v_and_or_b32 v6, v24, 0x7ff, v23
    dd 0xd6570008, 0x0475ff22, 0x07ff0000    ; 04e5c: v_and_or_b32 v8, v34, 0x7ff0000, v29
    dd 0x322e3090    ; 04e68: v_lshrrev_b32_e32 v23, 16, v24
    dd 0xd656000a, 0x04792111    ; 04e6c: v_lshl_or_b32 v10, v17, 16, v30
    dd 0x36300aff, 0x000007ff    ; 04e74: v_and_b32_e32 v24, 0x7ff, v5
    dd 0xd657000e, 0x0425ff11, 0x07ff0000    ; 04e7c: v_and_or_b32 v14, v17, 0x7ff0000, v9
    dd 0x320a0a90    ; 04e88: v_lshrrev_b32_e32 v5, 16, v5
    dd 0xd6560010, 0x0481211c    ; 04e8c: v_lshl_or_b32 v16, v28, 16, v32
    dd 0x361228ff, 0x000007ff    ; 04e94: v_and_b32_e32 v9, 0x7ff, v20
    dd 0xd6570012, 0x0435ff1c, 0x07ff0000    ; 04e9c: v_and_or_b32 v18, v28, 0x7ff0000, v13
    dd 0xcf555090, 0x00140084, 0x1100230d    ; 04ea8: v_dual_lshrrev_b32 v13, 16, v20 :: v_dual_lshrrev_b32 v17, 4, v35
    dd 0xcf555084, 0x000f0084, 0x1b00260f    ; 04eb4: v_dual_lshrrev_b32 v15, 4, v15 :: v_dual_lshrrev_b32 v27, 4, v38
    dd 0xcf555084, 0x00190084, 0x1d001a19    ; 04ec0: v_dual_lshrrev_b32 v25, 4, v25 :: v_dual_lshrrev_b32 v29, 4, v26
    dd 0x323c2c84    ; 04ecc: v_lshrrev_b32_e32 v30, 4, v22
    dd 0xd6570014, 0x045dff1f, 0x07ff0000    ; 04ed0: v_and_or_b32 v20, v31, 0x7ff0000, v23
    dd 0xd6560016, 0x04612107    ; 04edc: v_lshl_or_b32 v22, v7, 16, v24
    dd 0xd6570018, 0x0415ff07, 0x07ff0000    ; 04ee4: v_and_or_b32 v24, v7, 0x7ff0000, v5
    dd 0xd656001a, 0x0425210b    ; 04ef0: v_lshl_or_b32 v26, v11, 16, v9
    dd 0xd657001c, 0x0435ff0b, 0x07ff0000    ; 04ef8: v_and_or_b32 v28, v11, 0x7ff0000, v13
    dd 0x4a124311    ; 04f04: v_add_nc_u32_e32 v9, v17, v33
    dd 0xbf870091    ; 04f08: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a164909    ; 04f0c: v_add_nc_u32_e32 v11, v9, v36
    dd 0x4a1a1f0b    ; 04f10: v_add_nc_u32_e32 v13, v11, v15
    dd 0xbf870091    ; 04f14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a1e4b0d    ; 04f18: v_add_nc_u32_e32 v15, v13, v37
    dd 0x4a22370f    ; 04f1c: v_add_nc_u32_e32 v17, v15, v27
    dd 0xbf870091    ; 04f20: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a262711    ; 04f24: v_add_nc_u32_e32 v19, v17, v19
    dd 0x4a363313    ; 04f28: v_add_nc_u32_e32 v27, v19, v25
    dd 0xbf870091    ; 04f2c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a3e2b1b    ; 04f30: v_add_nc_u32_e32 v31, v27, v21
    dd 0x4a3a3b1f    ; 04f34: v_add_nc_u32_e32 v29, v31, v29
    dd 0xbf870091    ; 04f38: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6550005, 0x047a4f1d    ; 04f3c: v_add3_u32 v5, v29, v39, v30
    dd 0x4a0e0afa, 0xff091105    ; 04f44: v_add_nc_u32_dpp v7, v5, v5 row_shr:1 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 04f4c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e0efa, 0xff091207    ; 04f50: v_add_nc_u32_dpp v7, v7, v7 row_shr:2 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a0e0efa, 0xff091407    ; 04f58: v_add_nc_u32_dpp v7, v7, v7 row_shr:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 04f60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e0efa, 0xff091807    ; 04f64: v_add_nc_u32_dpp v7, v7, v7 row_shr:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xd7600004, 0x02011f07    ; 04f6c: v_readlane_b32 s4, v7, 15
    dd 0xbf870091    ; 04f74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x01a80880    ; 04f78: v_cndmask_b32_e64 v21, 0, s4, vcc_lo
    dd 0x4a0e2b07    ; 04f80: v_add_nc_u32_e32 v7, v7, v21
    dd 0xbf870121    ; 04f84: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x4c0a0b07    ; 04f88: v_sub_nc_u32_e32 v5, v7, v5
    dd 0xd7600004, 0x02013f07    ; 04f8c: v_readlane_b32 s4, v7, 31
    dd 0x4a0e4305    ; 04f94: v_add_nc_u32_e32 v7, v5, v33
    dd 0xcf410105, 0x00090105, 0x15000b09    ; 04f98: v_dual_add_nc_u32 v9, v5, v9 :: v_dual_add_nc_u32 v21, v5, v11
    dd 0xcf410105, 0x000d0105, 0x17000f0b    ; 04fa4: v_dual_add_nc_u32 v11, v5, v13 :: v_dual_add_nc_u32 v23, v5, v15
    dd 0xbf882f9f    ; 04fb0: s_wait_alu depctr_va_vdst(2)
    dd 0xd9382000, 0x00060466    ; 04fb4: ds_store_2addr_b64 v102, v[4:5], v[6:7] offset1:32
    dd 0x4a1e2305    ; 04fbc: v_add_nc_u32_e32 v15, v5, v17
    dd 0xbf882f9f    ; 04fc0: s_wait_alu depctr_va_vdst(2)
    dd 0xd9386040, 0x00140866    ; 04fc4: ds_store_2addr_b64 v102, v[8:9], v[20:21] offset0:64 offset1:96
    dd 0x4a322705    ; 04fcc: v_add_nc_u32_e32 v25, v5, v19
    dd 0xbf882f9f    ; 04fd0: s_wait_alu depctr_va_vdst(2)
    dd 0xd938a080, 0x00160a66    ; 04fd4: ds_store_2addr_b64 v102, v[10:11], v[22:23] offset0:128 offset1:160
    dd 0x4a223705    ; 04fdc: v_add_nc_u32_e32 v17, v5, v27
    dd 0xcf410105, 0x001f0105, 0x13001d1b    ; 04fe0: v_dual_add_nc_u32 v27, v5, v31 :: v_dual_add_nc_u32 v19, v5, v29
    dd 0xbf882f9f    ; 04fec: s_wait_alu depctr_va_vdst(2)
    dd 0xd938e0c0, 0x00180e66    ; 04ff0: ds_store_2addr_b64 v102, v[14:15], v[24:25] offset0:192 offset1:224
    dd 0xbf880f9f    ; 04ff8: s_wait_alu depctr_va_vdst(0)
    dd 0xd9382000, 0x001a1067    ; 04ffc: ds_store_2addr_b64 v103, v[16:17], v[26:27] offset1:32
    dd 0x4a3a4f13    ; 05004: v_add_nc_u32_e32 v29, v19, v39
    dd 0xbf880f9f    ; 05008: s_wait_alu depctr_va_vdst(0)
    dd 0xd9386040, 0x001c1267    ; 0500c: ds_store_2addr_b64 v103, v[18:19], v[28:29] offset0:64 offset1:96
    dd 0xbe852000    ; 05014: s_and_saveexec_b32 s5, s0
    dd 0xbf870009    ; 05018: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d05057e    ; 0501c: s_xor_b32 s5, exec_lo, s5
    dd 0xbfa50009    ; 05020: s_cbranch_execz 9
    dd 0xbf068044    ; 05024: s_cmp_eq_u32 s68, 0
    dd 0xbf88ff97    ; 05028: s_wait_alu depctr_vm_vsrc(5)
    dd 0x7e080204    ; 0502c: v_mov_b32_e32 v4, s4
    dd 0x980680c1    ; 05030: s_cselect_b32 s6, -1, 0
    dd 0xbf870009    ; 05034: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b2b7e06    ; 05038: s_and_b32 s43, s6, exec_lo
    dd 0xbf880f9f    ; 0503c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8348400, 0x00000401    ; 05040: ds_store_b32 v1, v4 offset:33792
    dd 0x8c7e057e    ; 05048: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf870009    ; 0504c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a2c7e    ; 05050: s_and_b32 vcc_lo, exec_lo, s44
    dd 0xbfa4f8f1    ; 05054: s_cbranch_vccnz 63729
    dd 0xbfa00241    ; 05058: s_branch 577
    dd 0xbea700c1    ; 0505c: s_mov_b32 s39, -1
    dd 0xbf870009    ; 05060: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a277e    ; 05064: s_and_b32 vcc_lo, exec_lo, s39
    dd 0xbfa3023d    ; 05068: s_cbranch_vccz 573
    dd 0xbf88ff83    ; 0506c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf850007    ; 05070: s_clause 0x7
    dd 0xee05c07c, 0x0000000e, 0x0000a008    ; 05074: global_load_b128 v[14:17], v[8:9], off offset:160
    dd 0xee05c07c, 0x00000012, 0x00008008    ; 05080: global_load_b128 v[18:21], v[8:9], off offset:128
    dd 0xee05c07c, 0x00000016, 0x00009008    ; 0508c: global_load_b128 v[22:25], v[8:9], off offset:144
    dd 0xee05c07c, 0x0000001a, 0x00012008    ; 05098: global_load_b128 v[26:29], v[8:9], off offset:288
    dd 0xee05c07c, 0x0000001e, 0x00010008    ; 050a4: global_load_b128 v[30:33], v[8:9], off offset:256
    dd 0xee05c07c, 0x00000022, 0x00011008    ; 050b0: global_load_b128 v[34:37], v[8:9], off offset:272
    dd 0xee05c07c, 0x00000026, 0x00000008    ; 050bc: global_load_b128 v[38:41], v[8:9], off
    dd 0xee05c07c, 0x0000002a, 0x00001008    ; 050c8: global_load_b128 v[42:45], v[8:9], off offset:16
    dd 0x7c92008f    ; 050d4: v_cmp_lt_u32_e32 vcc_lo, 15, v0
    dd 0x30020083    ; 050d8: v_lshlrev_b32_e32 v1, 3, v0
    dd 0xbf028744    ; 050dc: s_cmp_gt_i32 s68, 7
    dd 0x980480c1    ; 050e0: s_cselect_b32 s4, -1, 0
    dd 0xbf028644    ; 050e4: s_cmp_gt_i32 s68, 6
    dd 0xbf870001    ; 050e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a1a02ff, 0x00007800    ; 050ec: v_add_nc_u32_e32 v13, 0x7800, v1
    dd 0x4a0202ff, 0x00008000    ; 050f4: v_add_nc_u32_e32 v1, 0x8000, v1
    dd 0x980580c1    ; 050fc: s_cselect_b32 s5, -1, 0
    dd 0xbf028544    ; 05100: s_cmp_gt_i32 s68, 5
    dd 0x980680c1    ; 05104: s_cselect_b32 s6, -1, 0
    dd 0xbf028444    ; 05108: s_cmp_gt_i32 s68, 4
    dd 0x980780c1    ; 0510c: s_cselect_b32 s7, -1, 0
    dd 0xbf028344    ; 05110: s_cmp_gt_i32 s68, 3
    dd 0x980880c1    ; 05114: s_cselect_b32 s8, -1, 0
    dd 0xbf028244    ; 05118: s_cmp_gt_i32 s68, 2
    dd 0x980980c1    ; 0511c: s_cselect_b32 s9, -1, 0
    dd 0xbf028144    ; 05120: s_cmp_gt_i32 s68, 1
    dd 0x980a80c1    ; 05124: s_cselect_b32 s10, -1, 0
    dd 0xbf028044    ; 05128: s_cmp_gt_i32 s68, 0
    dd 0x980b80c1    ; 0512c: s_cselect_b32 s11, -1, 0
    dd 0xbf08ff3c, 0x00000070    ; 05130: s_cmp_gt_u32 s60, 0x70
    dd 0x980c80c1    ; 05138: s_cselect_b32 s12, -1, 0
    dd 0xbf08ff3c, 0x00000060    ; 0513c: s_cmp_gt_u32 s60, 0x60
    dd 0x980d80c1    ; 05144: s_cselect_b32 s13, -1, 0
    dd 0xbf08ff3c, 0x00000050    ; 05148: s_cmp_gt_u32 s60, 0x50
    dd 0x980e80c1    ; 05150: s_cselect_b32 s14, -1, 0
    dd 0xbf08c03c    ; 05154: s_cmp_gt_u32 s60, 64
    dd 0x980f80c1    ; 05158: s_cselect_b32 s15, -1, 0
    dd 0xbf08b03c    ; 0515c: s_cmp_gt_u32 s60, 48
    dd 0x981080c1    ; 05160: s_cselect_b32 s16, -1, 0
    dd 0xbf08a03c    ; 05164: s_cmp_gt_u32 s60, 32
    dd 0x981180c1    ; 05168: s_cselect_b32 s17, -1, 0
    dd 0xbf028b44    ; 0516c: s_cmp_gt_i32 s68, 11
    dd 0x981280c1    ; 05170: s_cselect_b32 s18, -1, 0
    dd 0xbf028a44    ; 05174: s_cmp_gt_i32 s68, 10
    dd 0xbfc00008    ; 05178: s_wait_loadcnt 0x8
    dd 0xbfc50000    ; 0517c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 05180: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010008, 0x004a0e80    ; 05184: v_cndmask_b32_e64 v8, 0, v7, s18
    dd 0x981380c1    ; 0518c: s_cselect_b32 s19, -1, 0
    dd 0xbf028944    ; 05190: s_cmp_gt_i32 s68, 9
    dd 0xd5010009, 0x004e0c80    ; 05194: v_cndmask_b32_e64 v9, 0, v6, s19
    dd 0x981480c1    ; 0519c: s_cselect_b32 s20, -1, 0
    dd 0xbf028844    ; 051a0: s_cmp_gt_i32 s68, 8
    dd 0xd501000a, 0x00520a80    ; 051a4: v_cndmask_b32_e64 v10, 0, v5, s20
    dd 0x981580c1    ; 051ac: s_cselect_b32 s21, -1, 0
    dd 0xbf068c4a    ; 051b0: s_cmp_eq_u32 s74, 12
    dd 0xd501000b, 0x00560880    ; 051b4: v_cndmask_b32_e64 v11, 0, v4, s21
    dd 0x981680c1    ; 051bc: s_cselect_b32 s22, -1, 0
    dd 0xbf08ff3c, 0x000000a0    ; 051c0: s_cmp_gt_u32 s60, 0xa0
    dd 0xd5010007, 0x005a0e80    ; 051c8: v_cndmask_b32_e64 v7, 0, v7, s22
    dd 0x981780c1    ; 051d0: s_cselect_b32 s23, -1, 0
    dd 0xbf8700b9    ; 051d4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xcf40910a, 0x000b0080, 0x0617060a    ; 051d8: v_dual_add_nc_u32 v10, v10, v11 :: v_dual_cndmask_b32 v6, 0, v6, s23
    dd 0xbf08ff3c, 0x00000090    ; 051e4: s_cmp_gt_u32 s60, 0x90
    dd 0x981880c1    ; 051ec: s_cselect_b32 s24, -1, 0
    dd 0xd6550008, 0x0422130a    ; 051f0: v_add3_u32 v8, v10, v9, v8
    dd 0xd5010005, 0x00620a80    ; 051f8: v_cndmask_b32_e64 v5, 0, v5, s24
    dd 0xbf08ff3c, 0x00000080    ; 05200: s_cmp_gt_u32 s60, 0x80
    dd 0x981980c1    ; 05208: s_cselect_b32 s25, -1, 0
    dd 0xbf870002    ; 0520c: s_delay_alu instid0(VALU_DEP_2)
    dd 0x32121088    ; 05210: v_lshrrev_b32_e32 v9, 8, v8
    dd 0xd5010004, 0x00660880    ; 05214: v_cndmask_b32_e64 v4, 0, v4, s25
    dd 0x361010ff, 0x00ff00ff    ; 0521c: v_and_b32_e32 v8, 0xff00ff, v8
    dd 0xbe9a00ff, 0x00ff00ff    ; 05224: s_mov_b32 s26, 0xff00ff
    dd 0xbf870482    ; 0522c: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf412105, 0x0004001a, 0x09400904    ; 05230: v_dual_add_nc_u32 v4, v5, v4 :: v_dual_bitop2_b32 v9, s26, v9 bitop3:0x40
    dd 0xbf870091    ; 0523c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6550004, 0x041e0d04    ; 05240: v_add3_u32 v4, v4, v6, v7
    dd 0x360a08ff, 0x00ff00ff    ; 05248: v_and_b32_e32 v5, 0xff00ff, v4
    dd 0x32080888    ; 05250: v_lshrrev_b32_e32 v4, 8, v4
    dd 0xbe9a00ff, 0x00ff00ff    ; 05254: s_mov_b32 s26, 0xff00ff
    dd 0xbfc00007    ; 0525c: s_wait_loadcnt 0x7
    dd 0xbf870001    ; 05260: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf252080, 0x1211001a, 0x04400406    ; 05264: v_dual_cndmask_b32 v6, 0, v17, s18 :: v_dual_bitop2_b32 v4, s26, v4 bitop3:0x40
    dd 0xbfc00006    ; 05270: s_wait_loadcnt 0x6
    dd 0xd5010007, 0x00222a80    ; 05274: v_cndmask_b32_e64 v7, 0, v21, s8
    dd 0xbfc00005    ; 0527c: s_wait_loadcnt 0x5
    dd 0xcf249080, 0x04190080, 0x0b05180a    ; 05280: v_dual_cndmask_b32 v10, 0, v25, s4 :: v_dual_cndmask_b32 v11, 0, v24, s5
    dd 0xcf249080, 0x06170080, 0x2f07162e    ; 0528c: v_dual_cndmask_b32 v46, 0, v23, s6 :: v_dual_cndmask_b32 v47, 0, v22, s7
    dd 0xbfc00001    ; 05298: s_wait_loadcnt 0x1
    dd 0xd5010030, 0x00225280    ; 0529c: v_cndmask_b32_e64 v48, 0, v41, s8
    dd 0xbfc00000    ; 052a4: s_wait_loadcnt 0x0
    dd 0xcf249080, 0x042d0080, 0x32052c31    ; 052a8: v_dual_cndmask_b32 v49, 0, v45, s4 :: v_dual_cndmask_b32 v50, 0, v44, s5
    dd 0xcf249080, 0x062b0080, 0x34072a33    ; 052b4: v_dual_cndmask_b32 v51, 0, v43, s6 :: v_dual_cndmask_b32 v52, 0, v42, s7
    dd 0xcf249080, 0x09280080, 0x360a2735    ; 052c0: v_dual_cndmask_b32 v53, 0, v40, s9 :: v_dual_cndmask_b32 v54, 0, v39, s10
    dd 0xcf249080, 0x0b260080, 0x2d0c2d37    ; 052cc: v_dual_cndmask_b32 v55, 0, v38, s11 :: v_dual_cndmask_b32 v45, 0, v45, s12
    dd 0xcf249080, 0x0d2c0080, 0x2b0e2b2c    ; 052d8: v_dual_cndmask_b32 v44, 0, v44, s13 :: v_dual_cndmask_b32 v43, 0, v43, s14
    dd 0xcf249080, 0x0f2a0080, 0x2910292a    ; 052e4: v_dual_cndmask_b32 v42, 0, v42, s15 :: v_dual_cndmask_b32 v41, 0, v41, s16
    dd 0xcf249080, 0x11280080, 0x27032728    ; 052f0: v_dual_cndmask_b32 v40, 0, v40, s17 :: v_dual_cndmask_b32 v39, 0, v39, s3
    dd 0xcf249080, 0x09140080, 0x390a1338    ; 052fc: v_dual_cndmask_b32 v56, 0, v20, s9 :: v_dual_cndmask_b32 v57, 0, v19, s10
    dd 0xcf249080, 0x0b120080, 0x190c193a    ; 05308: v_dual_cndmask_b32 v58, 0, v18, s11 :: v_dual_cndmask_b32 v25, 0, v25, s12
    dd 0xcf249080, 0x0d180080, 0x170e1718    ; 05314: v_dual_cndmask_b32 v24, 0, v24, s13 :: v_dual_cndmask_b32 v23, 0, v23, s14
    dd 0xcf249080, 0x0f160080, 0x15101516    ; 05320: v_dual_cndmask_b32 v22, 0, v22, s15 :: v_dual_cndmask_b32 v21, 0, v21, s16
    dd 0xcf249080, 0x11140080, 0x13031314    ; 0532c: v_dual_cndmask_b32 v20, 0, v20, s17 :: v_dual_cndmask_b32 v19, 0, v19, s3
    dd 0xcf249080, 0x13100080, 0x3c140f3b    ; 05338: v_dual_cndmask_b32 v59, 0, v16, s19 :: v_dual_cndmask_b32 v60, 0, v15, s20
    dd 0xcf249080, 0x150e0080, 0x1116113d    ; 05344: v_dual_cndmask_b32 v61, 0, v14, s21 :: v_dual_cndmask_b32 v17, 0, v17, s22
    dd 0xcf249080, 0x17100080, 0x0f180f10    ; 05350: v_dual_cndmask_b32 v16, 0, v16, s23 :: v_dual_cndmask_b32 v15, 0, v15, s24
    dd 0xcf249080, 0x190e0080, 0x3e04250e    ; 0535c: v_dual_cndmask_b32 v14, 0, v14, s25 :: v_dual_cndmask_b32 v62, 0, v37, s4
    dd 0xcf249080, 0x05240080, 0x4006233f    ; 05368: v_dual_cndmask_b32 v63, 0, v36, s5 :: v_dual_cndmask_b32 v64, 0, v35, s6
    dd 0xcf249080, 0x07220080, 0x42082141    ; 05374: v_dual_cndmask_b32 v65, 0, v34, s7 :: v_dual_cndmask_b32 v66, 0, v33, s8
    dd 0xcf249080, 0x09200080, 0x440a1f43    ; 05380: v_dual_cndmask_b32 v67, 0, v32, s9 :: v_dual_cndmask_b32 v68, 0, v31, s10
    dd 0xcf249080, 0x0b1e0080, 0x250c2545    ; 0538c: v_dual_cndmask_b32 v69, 0, v30, s11 :: v_dual_cndmask_b32 v37, 0, v37, s12
    dd 0xcf249080, 0x0d240080, 0x230e2324    ; 05398: v_dual_cndmask_b32 v36, 0, v36, s13 :: v_dual_cndmask_b32 v35, 0, v35, s14
    dd 0xcf249080, 0x0f220080, 0x21102122    ; 053a4: v_dual_cndmask_b32 v34, 0, v34, s15 :: v_dual_cndmask_b32 v33, 0, v33, s16
    dd 0xcf249080, 0x11200080, 0x1f031f20    ; 053b0: v_dual_cndmask_b32 v32, 0, v32, s17 :: v_dual_cndmask_b32 v31, 0, v31, s3
    dd 0xcf249080, 0x121d0080, 0x47131c46    ; 053bc: v_dual_cndmask_b32 v70, 0, v29, s18 :: v_dual_cndmask_b32 v71, 0, v28, s19
    dd 0xcf249080, 0x141b0080, 0x49151a48    ; 053c8: v_dual_cndmask_b32 v72, 0, v27, s20 :: v_dual_cndmask_b32 v73, 0, v26, s21
    dd 0xcf249080, 0x161d0080, 0x1c171c1d    ; 053d4: v_dual_cndmask_b32 v29, 0, v29, s22 :: v_dual_cndmask_b32 v28, 0, v28, s23
    dd 0xcf249080, 0x181b0080, 0x1a191a1b    ; 053e0: v_dual_cndmask_b32 v27, 0, v27, s24 :: v_dual_cndmask_b32 v26, 0, v26, s25
    dd 0x4a666933    ; 053ec: v_add_nc_u32_e32 v51, v51, v52
    dd 0x4a54552b    ; 053f0: v_add_nc_u32_e32 v42, v43, v42
    dd 0x4a567539    ; 053f4: v_add_nc_u32_e32 v43, v57, v58
    dd 0xcf410113, 0x0012013c, 0x13003d12    ; 053f8: v_dual_add_nc_u32 v18, v19, v18 :: v_dual_add_nc_u32 v19, v60, v61
    dd 0xcf41010f, 0x000e0144, 0x0f00450e    ; 05404: v_dual_add_nc_u32 v14, v15, v14 :: v_dual_add_nc_u32 v15, v68, v69
    dd 0xcf41011f, 0x001e0148, 0x1f00491e    ; 05410: v_dual_add_nc_u32 v30, v31, v30 :: v_dual_add_nc_u32 v31, v72, v73
    dd 0x4a34351b    ; 0541c: v_add_nc_u32_e32 v26, v27, v26
    dd 0xd655001b, 0x04c66533    ; 05420: v_add3_u32 v27, v51, v50, v49
    dd 0xd655002a, 0x04b6592a    ; 05428: v_add3_u32 v42, v42, v44, v45
    dd 0xd6550007, 0x041e712b    ; 05430: v_add3_u32 v7, v43, v56, v7
    dd 0xd6550012, 0x04562912    ; 05438: v_add3_u32 v18, v18, v20, v21
    dd 0xd6550006, 0x041a7713    ; 05440: v_add3_u32 v6, v19, v59, v6
    dd 0xd655000e, 0x0446210e    ; 05448: v_add3_u32 v14, v14, v16, v17
    dd 0xd655000f, 0x050a870f    ; 05450: v_add3_u32 v15, v15, v67, v66
    dd 0xd6550010, 0x0486411e    ; 05458: v_add3_u32 v16, v30, v32, v33
    dd 0xd6550011, 0x051a8f1f    ; 05460: v_add3_u32 v17, v31, v71, v70
    dd 0xd6550013, 0x0476391a    ; 05468: v_add3_u32 v19, v26, v28, v29
    dd 0xd6550014, 0x04da6f1b    ; 05470: v_add3_u32 v20, v27, v55, v54
    dd 0xd6550015, 0x049e4d2a    ; 05478: v_add3_u32 v21, v42, v38, v39
    dd 0xd6550007, 0x04ba5f07    ; 05480: v_add3_u32 v7, v7, v47, v46
    dd 0xd6550012, 0x045e2d12    ; 05488: v_add3_u32 v18, v18, v22, v23
    dd 0x362c1cff, 0x00ff00ff    ; 05490: v_and_b32_e32 v22, 0xff00ff, v14
    dd 0x321c1c88    ; 05498: v_lshrrev_b32_e32 v14, 8, v14
    dd 0x362e0cff, 0x00ff00ff    ; 0549c: v_and_b32_e32 v23, 0xff00ff, v6
    dd 0x320c0c88    ; 054a4: v_lshrrev_b32_e32 v6, 8, v6
    dd 0xd655000f, 0x0502830f    ; 054a8: v_add3_u32 v15, v15, v65, v64
    dd 0xd6550010, 0x048e4510    ; 054b0: v_add3_u32 v16, v16, v34, v35
    dd 0x363426ff, 0x00ff00ff    ; 054b8: v_and_b32_e32 v26, 0xff00ff, v19
    dd 0xbe8300ff, 0x00ff00ff    ; 054c0: s_mov_b32 s3, 0xff00ff
    dd 0xbf870009    ; 054c8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00130003, 0x1b401113    ; 054cc: v_dual_lshrrev_b32 v19, 8, v19 :: v_dual_bitop2_b32 v27, s3, v17 bitop3:0x40
    dd 0x32222288    ; 054d8: v_lshrrev_b32_e32 v17, 8, v17
    dd 0xd6550014, 0x04c26b14    ; 054dc: v_add3_u32 v20, v20, v53, v48
    dd 0xd6550015, 0x04a65115    ; 054e4: v_add3_u32 v21, v21, v40, v41
    dd 0xd6550007, 0x042a1707    ; 054ec: v_add3_u32 v7, v7, v11, v10
    dd 0xd655000a, 0x04663112    ; 054f4: v_add3_u32 v10, v18, v24, v25
    dd 0x36161cff, 0x00ff00ff    ; 054fc: v_and_b32_e32 v11, 0xff00ff, v14
    dd 0x360c0cff, 0x00ff00ff    ; 05504: v_and_b32_e32 v6, 0xff00ff, v6
    dd 0xd655000e, 0x04fa7f0f    ; 0550c: v_add3_u32 v14, v15, v63, v62
    dd 0xd655000f, 0x04964910    ; 05514: v_add3_u32 v15, v16, v36, v37
    dd 0x362026ff, 0x00ff00ff    ; 0551c: v_and_b32_e32 v16, 0xff00ff, v19
    dd 0x362222ff, 0x00ff00ff    ; 05524: v_and_b32_e32 v17, 0xff00ff, v17
    dd 0xbe8300ff, 0x00ff00ff    ; 0552c: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704b9    ; 05534: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00150003, 0x12401513    ; 05538: v_dual_lshrrev_b32 v19, 8, v21 :: v_dual_bitop2_b32 v18, s3, v21 bitop3:0x40
    dd 0x362a28ff, 0x00ff00ff    ; 05544: v_and_b32_e32 v21, 0xff00ff, v20
    dd 0xbe8300ff, 0x00ff00ff    ; 0554c: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x00140003, 0x18400a14    ; 05554: v_dual_lshrrev_b32 v20, 8, v20 :: v_dual_bitop2_b32 v24, s3, v10 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 05560: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704c9    ; 05568: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x000a0003, 0x1940070a    ; 0556c: v_dual_lshrrev_b32 v10, 8, v10 :: v_dual_bitop2_b32 v25, s3, v7 bitop3:0x40
    dd 0x320e0e88    ; 05578: v_lshrrev_b32_e32 v7, 8, v7
    dd 0x36381eff, 0x00ff00ff    ; 0557c: v_and_b32_e32 v28, 0xff00ff, v15
    dd 0xbe8300ff, 0x00ff00ff    ; 05584: s_mov_b32 s3, 0xff00ff
    dd 0xcf552088, 0x000f0003, 0x1d400e0f    ; 0558c: v_dual_lshrrev_b32 v15, 8, v15 :: v_dual_bitop2_b32 v29, s3, v14 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 05598: s_mov_b32 s3, 0xff00ff
    dd 0xbf8704a9    ; 055a0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x000e0003, 0x1340130e    ; 055a4: v_dual_lshrrev_b32 v14, 8, v14 :: v_dual_bitop2_b32 v19, s3, v19 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 055b0: s_mov_b32 s3, 0xff00ff
    dd 0xcf412112, 0x00050003, 0x14401405    ; 055b8: v_dual_add_nc_u32 v5, v18, v5 :: v_dual_bitop2_b32 v20, s3, v20 bitop3:0x40
    dd 0xbe8300ff, 0x00ff00ff    ; 055c4: s_mov_b32 s3, 0xff00ff
    dd 0xbf870009    ; 055cc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf412115, 0x00080003, 0x0a400a08    ; 055d0: v_dual_add_nc_u32 v8, v21, v8 :: v_dual_bitop2_b32 v10, s3, v10 bitop3:0x40
    dd 0x360e0eff, 0x00ff00ff    ; 055dc: v_and_b32_e32 v7, 0xff00ff, v7
    dd 0xcf410118, 0x00160119, 0x15001712    ; 055e4: v_dual_add_nc_u32 v18, v24, v22 :: v_dual_add_nc_u32 v21, v25, v23
    dd 0x361e1eff, 0x00ff00ff    ; 055f0: v_and_b32_e32 v15, 0xff00ff, v15
    dd 0x361c1cff, 0x00ff00ff    ; 055f8: v_and_b32_e32 v14, 0xff00ff, v14
    dd 0xcf41011c, 0x001a011d, 0x17001b16    ; 05600: v_dual_add_nc_u32 v22, v28, v26 :: v_dual_add_nc_u32 v23, v29, v27
    dd 0xcf410113, 0x00040114, 0x09000913    ; 0560c: v_dual_add_nc_u32 v19, v19, v4 :: v_dual_add_nc_u32 v9, v20, v9
    dd 0xcf41010a, 0x000b0107, 0x0700060b    ; 05618: v_dual_add_nc_u32 v11, v10, v11 :: v_dual_add_nc_u32 v7, v7, v6
    dd 0xbf8704a4    ; 05624: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf41010f, 0x0010010e, 0x1100110f    ; 05628: v_dual_add_nc_u32 v15, v15, v16 :: v_dual_add_nc_u32 v17, v14, v17
    dd 0xbe8300ff, 0x000001ff    ; 05634: s_mov_b32 s3, 0x1ff
    dd 0xcf552090, 0x00050003, 0x04400506    ; 0563c: v_dual_lshrrev_b32 v6, 16, v5 :: v_dual_bitop2_b32 v4, s3, v5 bitop3:0x40
    dd 0xbe8300ff, 0x000001ff    ; 05648: s_mov_b32 s3, 0x1ff
    dd 0xbf8704a9    ; 05650: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00120003, 0x0a40120e    ; 05654: v_dual_lshrrev_b32 v14, 16, v18 :: v_dual_bitop2_b32 v10, s3, v18 bitop3:0x40
    dd 0xbe8300ff, 0x000001ff    ; 05660: s_mov_b32 s3, 0x1ff
    dd 0xcf552090, 0x00160003, 0x10401614    ; 05668: v_dual_lshrrev_b32 v20, 16, v22 :: v_dual_bitop2_b32 v16, s3, v22 bitop3:0x40
    dd 0x363010ff, 0x000001ff    ; 05674: v_and_b32_e32 v24, 0x1ff, v8
    dd 0xbe8300ff, 0x000001ff    ; 0567c: s_mov_b32 s3, 0x1ff
    dd 0xbf8704a9    ; 05684: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00080003, 0x19401508    ; 05688: v_dual_lshrrev_b32 v8, 16, v8 :: v_dual_bitop2_b32 v25, s3, v21 bitop3:0x40
    dd 0xbe8300ff, 0x000001ff    ; 05694: s_mov_b32 s3, 0x1ff
    dd 0xcf552090, 0x00150003, 0x1a401715    ; 0569c: v_dual_lshrrev_b32 v21, 16, v21 :: v_dual_bitop2_b32 v26, s3, v23 bitop3:0x40
    dd 0xcf550090, 0x0017008f, 0x1b000417    ; 056a8: v_dual_lshrrev_b32 v23, 16, v23 :: v_dual_add_nc_u32 v27, 15, v4
    dd 0xbe8300ff, 0x000001ff    ; 056b4: s_mov_b32 s3, 0x1ff
    dd 0xbf8704b9    ; 056bc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf41208f, 0x00060003, 0x1c40131d    ; 056c0: v_dual_add_nc_u32 v29, 15, v6 :: v_dual_bitop2_b32 v28, s3, v19 bitop3:0x40
    dd 0xcf550090, 0x0013008f, 0x1f000a1e    ; 056cc: v_dual_lshrrev_b32 v30, 16, v19 :: v_dual_add_nc_u32 v31, 15, v10
    dd 0xbe8300ff, 0x000001ff    ; 056d8: s_mov_b32 s3, 0x1ff
    dd 0xcf41208f, 0x000e0003, 0x20400b21    ; 056e0: v_dual_add_nc_u32 v33, 15, v14 :: v_dual_bitop2_b32 v32, s3, v11 bitop3:0x40
    dd 0xcf550090, 0x000b008f, 0x23001022    ; 056ec: v_dual_lshrrev_b32 v34, 16, v11 :: v_dual_add_nc_u32 v35, 15, v16
    dd 0x36481eff, 0x000001ff    ; 056f8: v_and_b32_e32 v36, 0x1ff, v15
    dd 0xcf41508f, 0x00140090, 0x25000f14    ; 05700: v_dual_add_nc_u32 v20, 15, v20 :: v_dual_lshrrev_b32 v37, 16, v15
    dd 0xd6560004, 0x04612105    ; 0570c: v_lshl_or_b32 v4, v5, 16, v24
    dd 0x363012ff, 0x000001ff    ; 05714: v_and_b32_e32 v24, 0x1ff, v9
    dd 0xd6570006, 0x0421ff05, 0x01ff0000    ; 0571c: v_and_or_b32 v6, v5, 0x1ff0000, v8
    dd 0x320a1290    ; 05728: v_lshrrev_b32_e32 v5, 16, v9
    dd 0xd6560008, 0x04652112    ; 0572c: v_lshl_or_b32 v8, v18, 16, v25
    dd 0x36120eff, 0x000001ff    ; 05734: v_and_b32_e32 v9, 0x1ff, v7
    dd 0xd657000a, 0x0455ff12, 0x01ff0000    ; 0573c: v_and_or_b32 v10, v18, 0x1ff0000, v21
    dd 0x320e0e90    ; 05748: v_lshrrev_b32_e32 v7, 16, v7
    dd 0xd656000e, 0x04692116    ; 0574c: v_lshl_or_b32 v14, v22, 16, v26
    dd 0x362a22ff, 0x000001ff    ; 05754: v_and_b32_e32 v21, 0x1ff, v17
    dd 0xd6570010, 0x045dff16, 0x01ff0000    ; 0575c: v_and_or_b32 v16, v22, 0x1ff0000, v23
    dd 0xcf555090, 0x00110084, 0x17001b11    ; 05768: v_dual_lshrrev_b32 v17, 16, v17 :: v_dual_lshrrev_b32 v23, 4, v27
    dd 0xcf41508f, 0x001c0084, 0x1b001d19    ; 05774: v_dual_add_nc_u32 v25, 15, v28 :: v_dual_lshrrev_b32 v27, 4, v29
    dd 0xcf41508f, 0x001e0084, 0x1e001f1d    ; 05780: v_dual_add_nc_u32 v29, 15, v30 :: v_dual_lshrrev_b32 v30, 4, v31
    dd 0xcf41508f, 0x00200084, 0x2000211f    ; 0578c: v_dual_add_nc_u32 v31, 15, v32 :: v_dual_lshrrev_b32 v32, 4, v33
    dd 0xcf41508f, 0x00220084, 0x22002321    ; 05798: v_dual_add_nc_u32 v33, 15, v34 :: v_dual_lshrrev_b32 v34, 4, v35
    dd 0x4a46488f    ; 057a4: v_add_nc_u32_e32 v35, 15, v36
    dd 0xcf550084, 0x0014008f, 0x25002524    ; 057a8: v_dual_lshrrev_b32 v36, 4, v20 :: v_dual_add_nc_u32 v37, 15, v37
    dd 0xd6560012, 0x04612113    ; 057b4: v_lshl_or_b32 v18, v19, 16, v24
    dd 0xd6570014, 0x0415ff13, 0x01ff0000    ; 057bc: v_and_or_b32 v20, v19, 0x1ff0000, v5
    dd 0xd6560016, 0x0425210b    ; 057c8: v_lshl_or_b32 v22, v11, 16, v9
    dd 0xd6570018, 0x041dff0b, 0x01ff0000    ; 057d0: v_and_or_b32 v24, v11, 0x1ff0000, v7
    dd 0xd656001a, 0x0455210f    ; 057dc: v_lshl_or_b32 v26, v15, 16, v21
    dd 0xd657001c, 0x0445ff0f, 0x01ff0000    ; 057e4: v_and_or_b32 v28, v15, 0x1ff0000, v17
    dd 0x320a3284    ; 057f0: v_lshrrev_b32_e32 v5, 4, v25
    dd 0xcf555084, 0x001d0084, 0x09001f07    ; 057f4: v_dual_lshrrev_b32 v7, 4, v29 :: v_dual_lshrrev_b32 v9, 4, v31
    dd 0xcf555084, 0x00210084, 0x0f00230b    ; 05800: v_dual_lshrrev_b32 v11, 4, v33 :: v_dual_lshrrev_b32 v15, 4, v35
    dd 0xbf870093    ; 0580c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf550084, 0x00250105, 0x15001711    ; 05810: v_dual_lshrrev_b32 v17, 4, v37 :: v_dual_add_nc_u32 v21, v5, v23
    dd 0x4a323715    ; 0581c: v_add_nc_u32_e32 v25, v21, v27
    dd 0xbf870091    ; 05820: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a360f19    ; 05824: v_add_nc_u32_e32 v27, v25, v7
    dd 0x4a3a3d1b    ; 05828: v_add_nc_u32_e32 v29, v27, v30
    dd 0xbf870091    ; 0582c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a3c131d    ; 05830: v_add_nc_u32_e32 v30, v29, v9
    dd 0x4a3e411e    ; 05834: v_add_nc_u32_e32 v31, v30, v32
    dd 0xbf870091    ; 05838: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a40171f    ; 0583c: v_add_nc_u32_e32 v32, v31, v11
    dd 0x4a424520    ; 05840: v_add_nc_u32_e32 v33, v32, v34
    dd 0xbf870091    ; 05844: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a441f21    ; 05848: v_add_nc_u32_e32 v34, v33, v15
    dd 0xd6550005, 0x04464922    ; 0584c: v_add3_u32 v5, v34, v36, v17
    dd 0xbf870091    ; 05854: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e0afa, 0xff091105    ; 05858: v_add_nc_u32_dpp v7, v5, v5 row_shr:1 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a0e0efa, 0xff091207    ; 05860: v_add_nc_u32_dpp v7, v7, v7 row_shr:2 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 05868: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e0efa, 0xff091407    ; 0586c: v_add_nc_u32_dpp v7, v7, v7 row_shr:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x4a0e0efa, 0xff091807    ; 05874: v_add_nc_u32_dpp v7, v7, v7 row_shr:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 0587c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7600003, 0x02011f07    ; 05880: v_readlane_b32 s3, v7, 15
    dd 0xd5010009, 0x01a80680    ; 05888: v_cndmask_b32_e64 v9, 0, s3, vcc_lo
    dd 0xbf870091    ; 05890: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e1307    ; 05894: v_add_nc_u32_e32 v7, v7, v9
    dd 0x4c0a0b07    ; 05898: v_sub_nc_u32_e32 v5, v7, v5
    dd 0xd7600004, 0x02013f07    ; 0589c: v_readlane_b32 s4, v7, 31
    dd 0xbf870002    ; 058a4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf410105, 0x00170105, 0x07001513    ; 058a8: v_dual_add_nc_u32 v19, v5, v23 :: v_dual_add_nc_u32 v7, v5, v21
    dd 0xcf410105, 0x00190105, 0x09001b15    ; 058b4: v_dual_add_nc_u32 v21, v5, v25 :: v_dual_add_nc_u32 v9, v5, v27
    dd 0x4a2e3b05    ; 058c0: v_add_nc_u32_e32 v23, v5, v29
    dd 0xbf882f9f    ; 058c4: s_wait_alu depctr_va_vdst(2)
    dd 0xd9382000, 0x0012040d    ; 058c8: ds_store_2addr_b64 v13, v[4:5], v[18:19] offset1:32
    dd 0x4a163d05    ; 058d0: v_add_nc_u32_e32 v11, v5, v30
    dd 0xbf882f9f    ; 058d4: s_wait_alu depctr_va_vdst(2)
    dd 0xd9386040, 0x0014060d    ; 058d8: ds_store_2addr_b64 v13, v[6:7], v[20:21] offset0:64 offset1:96
    dd 0x4a323f05    ; 058e0: v_add_nc_u32_e32 v25, v5, v31
    dd 0xbf882f9f    ; 058e4: s_wait_alu depctr_va_vdst(2)
    dd 0xd938a080, 0x0016080d    ; 058e8: ds_store_2addr_b64 v13, v[8:9], v[22:23] offset0:128 offset1:160
    dd 0xcf410105, 0x00200105, 0x1b00210f    ; 058f0: v_dual_add_nc_u32 v15, v5, v32 :: v_dual_add_nc_u32 v27, v5, v33
    dd 0x4a224505    ; 058fc: v_add_nc_u32_e32 v17, v5, v34
    dd 0xbf882f9f    ; 05900: s_wait_alu depctr_va_vdst(2)
    dd 0xd938e0c0, 0x00180a0d    ; 05904: ds_store_2addr_b64 v13, v[10:11], v[24:25] offset0:192 offset1:224
    dd 0xbf881f9f    ; 0590c: s_wait_alu depctr_va_vdst(1)
    dd 0xd9382000, 0x001a0e01    ; 05910: ds_store_2addr_b64 v1, v[14:15], v[26:27] offset1:32
    dd 0x4a3a4911    ; 05918: v_add_nc_u32_e32 v29, v17, v36
    dd 0xbf880f9f    ; 0591c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9386040, 0x001c1001    ; 05920: ds_store_2addr_b64 v1, v[16:17], v[28:29] offset0:64 offset1:96
    dd 0xbe832000    ; 05928: s_and_saveexec_b32 s3, s0
    dd 0xbfa5000b    ; 0592c: s_cbranch_execz 11
    dd 0xbf068044    ; 05930: s_cmp_eq_u32 s68, 0
    dd 0xbf88ff83    ; 05934: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 05938: v_mov_b32_e32 v1, 0
    dd 0x980080c1    ; 0593c: s_cselect_b32 s0, -1, 0
    dd 0x91057e2b    ; 05940: s_and_not1_b32 s5, s43, exec_lo
    dd 0x8b007e00    ; 05944: s_and_b32 s0, s0, exec_lo
    dd 0x7e080204    ; 05948: v_mov_b32_e32 v4, s4
    dd 0x8c2b0005    ; 0594c: s_or_b32 s43, s5, s0
    dd 0xbf880f9f    ; 05950: s_wait_alu depctr_va_vdst(0)
    dd 0xd8348400, 0x00000401    ; 05954: ds_store_b32 v1, v4 offset:33792
    dd 0x8c7e037e    ; 0595c: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe80202b    ; 05960: s_and_saveexec_b32 s0, s43
    dd 0xbfa5000a    ; 05964: s_cbranch_execz 10
    dd 0xbf0b3f04    ; 05968: s_cmp_le_u32 s4, s63
    dd 0xbf88ff83    ; 0596c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 05970: v_mov_b32_e32 v1, 0
    dd 0x9803c104    ; 05974: s_cselect_b32 s3, s4, -1
    dd 0xbfc00000    ; 05978: s_wait_loadcnt 0x0
    dd 0x7e080203    ; 0597c: v_mov_b32_e32 v4, s3
    dd 0xbf880f9f    ; 05980: s_wait_alu depctr_va_vdst(0)
    dd 0xee068040, 0x02000000, 0x00000001    ; 05984: global_store_b32 v1, v4, s[64:65]
    dd 0xbfc50000    ; 05990: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05994: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbe802002    ; 05998: s_and_saveexec_b32 s0, s2
    dd 0xbfa50011    ; 0599c: s_cbranch_execz 17
    dd 0xbf88ff83    ; 059a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 059a4: v_mov_b32_e32 v1, 0
    dd 0xbfc00000    ; 059a8: s_wait_loadcnt 0x0
    dd 0xbf870091    ; 059ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fb0004, 0x04010c42    ; 059b0: v_mad_nc_i64_i32 v[4:5], s66, 6, v[0:1]
    dd 0x3e080882    ; 059b8: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf870001    ; 059bc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x500c0836    ; 059c0: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 059c4: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf880f9f    ; 059c8: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01000000, 0x00000006    ; 059cc: global_store_b32 v[6:7], v2, off
    dd 0xee06807c, 0x06000000, 0x00000004    ; 059d8: global_store_b32 v[4:5], v12, off
    dd 0xbfc50000    ; 059e4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 059e8: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 059ec: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 059f0: s_barrier_signal -1
    dd 0xbf88ff83    ; 059f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 059f8: v_mov_b32_e32 v1, 0
    dd 0xbf94ffff    ; 059fc: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 05a00: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d88400, 0x01000001    ; 05a04: ds_load_b32 v1, v1 offset:33792
    dd 0xbfc60000    ; 05a0c: s_wait_dscnt 0x0
    dd 0x7e000501    ; 05a10: v_readfirstlane_b32 s0, v1
    dd 0xbf0b3f00    ; 05a14: s_cmp_le_u32 s0, s63
    dd 0x980080c1    ; 05a18: s_cselect_b32 s0, -1, 0
    dd 0x8d01c101    ; 05a1c: s_xor_b32 s1, s1, -1
    dd 0xbf870499    ; 05a20: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b000001    ; 05a24: s_and_b32 s0, s1, s0
    dd 0xbe812000    ; 05a28: s_and_saveexec_b32 s1, s0
    dd 0xbfa51e1c    ; 05a2c: s_cbranch_execz 7708
    dd 0xbf88ff83    ; 05a30: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0001, 0x0201ff02, 0x000000ab    ; 05a34: v_mul_lo_u32 v1, v2, 0xab
    dd 0xd635000d, 0x0401fe44, 0x00000060    ; 05a40: v_mad_u32 v13, s68, 0x60, v0
    dd 0xbf870112    ; 05a4c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x3200028b    ; 05a50: v_lshrrev_b32_e32 v0, 11, v1
    dd 0xd72c0001, 0x0201ff0d, 0x00005556    ; 05a54: v_mul_lo_u32 v1, v13, 0x5556
    dd 0xbfc00000    ; 05a60: s_wait_loadcnt 0x0
    dd 0xbf870112    ; 05a64: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd60b0004, 0x0409ff00, 0x00fffff4    ; 05a68: v_mad_u32_u24 v4, v0, 0xfffff4, v2
    dd 0xcf455083, 0x00000091, 0x00000105    ; 05a74: v_dual_lshlrev_b32 v5, 3, v0 :: v_dual_lshrrev_b32 v0, 17, v1
    dd 0xbf870001    ; 05a80: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6460001, 0x04151104    ; 05a84: v_lshl_add_u32 v1, v4, 8, v5
    dd 0xbf880f9f    ; 05a8c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d87800, 0x06000001    ; 05a90: ds_load_b64 v[6:7], v1 offset:30720
    dd 0xbfc60000    ; 05a98: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 05a9c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36020cff, 0x0000ffff    ; 05aa0: v_and_b32_e32 v1, 0xffff, v6
    dd 0xbf870091    ; 05aa8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020701    ; 05aac: v_add_nc_u32_e32 v1, v1, v3
    dd 0xcf552084, 0x0001008f, 0x0e400103    ; 05ab0: v_dual_lshrrev_b32 v3, 4, v1 :: v_dual_bitop2_b32 v14, 15, v1 bitop3:0x40
    dd 0xbf870091    ; 05abc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a080f03    ; 05ac0: v_add_nc_u32_e32 v4, v3, v7
    dd 0xd6fa000a, 0x00e9ff04, 0x000000d0    ; 05ac4: v_mad_nc_u64_u32 v[10:11], v4, 0xd0, s[58:59]
    dd 0xbe84007e    ; 05ad0: s_mov_b32 s4, exec_lo
    dd 0xbf870003    ; 05ad4: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7d941c80    ; 05ad8: v_cmpx_eq_u32_e32 0, v14
    dd 0xbfa5006b    ; 05adc: s_cbranch_execz 107
    dd 0xcf548090, 0x00060080, 0x05000003    ; 05ae0: v_dual_lshrrev_b32 v3, 16, v6 :: v_dual_mov_b32 v5, 0
    dd 0xbf870091    ; 05aec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c100303    ; 05af0: v_sub_nc_u32_e32 v8, v3, v1
    dd 0x7c981090    ; 05af4: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0x26061090    ; 05af8: v_min_u32_e32 v3, 16, v8
    dd 0xbf880f9f    ; 05afc: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x0000000a    ; 05b00: global_store_b128 v[10:11], v[2:5], off
    dd 0xbfc50000    ; 05b0c: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 05b10: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5005d    ; 05b14: s_cbranch_execz 93
    dd 0x4a020683    ; 05b18: v_add_nc_u32_e32 v1, 3, v3
    dd 0xbf88ff83    ; 05b1c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8700a1    ; 05b20: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x360a029c    ; 05b24: v_and_b32_e32 v5, 28, v1
    dd 0xbe80007e    ; 05b28: s_mov_b32 s0, exec_lo
    dd 0x7d920b03    ; 05b2c: v_cmpx_lt_u32_e32 v3, v5
    dd 0xbfa50022    ; 05b30: s_cbranch_execz 34
    dd 0x4c020b03    ; 05b34: v_sub_nc_u32_e32 v1, v3, v5
    dd 0x7c981090    ; 05b38: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0x7e060280    ; 05b3c: v_mov_b32_e32 v3, 0
    dd 0xbe810080    ; 05b40: s_mov_b32 s1, 0
    dd 0x02041090    ; 05b44: v_cndmask_b32_e32 v2, 16, v8, vcc_lo
    dd 0xbf870091    ; 05b48: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040482    ; 05b4c: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xd6fa0006, 0x0409ff04, 0x000000d0    ; 05b50: v_mad_nc_u64_u32 v[6:7], v4, 0xd0, v[2:3]
    dd 0xbf870091    ; 05b5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x500c0c3a    ; 05b60: v_add_nc_u64_e32 v[6:7], s[58:59], v[6:7]
    dd 0x500c0cff, 0x00000050    ; 05b64: v_add_nc_u64_e32 v[6:7], 0x50, v[6:7]
    dd 0xbf880f9f    ; 05b6c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 05b70: s_clause 0x2
    dd 0xee06807c, 0x00000000, 0xffffc006    ; 05b74: global_store_b32 v[6:7], v0, off offset:-64
    dd 0xee06807c, 0x01800000, 0x00000006    ; 05b80: global_store_b32 v[6:7], v3, off
    dd 0xee06807c, 0x01800000, 0x00004006    ; 05b8c: global_store_b32 v[6:7], v3, off offset:64
    dd 0xbfc50000    ; 05b98: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 05b9c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x500c0c84    ; 05ba0: v_add_nc_u64_e32 v[6:7], 4, v[6:7]
    dd 0xd7000201, 0x02010301    ; 05ba4: v_add_co_u32 v1, s2, v1, 1
    dd 0x8c010102    ; 05bac: s_or_b32 s1, s2, s1
    dd 0xbf870009    ; 05bb0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x917e017e    ; 05bb4: s_and_not1_b32 exec_lo, exec_lo, s1
    dd 0xbfa6ffec    ; 05bb8: s_cbranch_execnz 65516
    dd 0x8c7e007e    ; 05bbc: s_or_b32 exec_lo, exec_lo, s0
    dd 0x7c980a90    ; 05bc0: v_cmp_gt_u32_e32 vcc_lo, 16, v5
    dd 0x8b7e6a7e    ; 05bc4: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50030    ; 05bc8: s_cbranch_execz 48
    dd 0xcf210100, 0x000000c4, 0x0f000501    ; 05bcc: v_dual_mov_b32 v1, v0 :: v_dual_add_nc_u32 v15, -4, v5
    dd 0x7e040300    ; 05bd8: v_mov_b32_e32 v2, v0
    dd 0x7c981090    ; 05bdc: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0xcf208100, 0x00000080, 0x11000003    ; 05be0: v_dual_mov_b32 v3, v0 :: v_dual_mov_b32 v17, 0
    dd 0xbe800080    ; 05bec: s_mov_b32 s0, 0
    dd 0xbf8704c9    ; 05bf0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbe810000    ; 05bf4: s_mov_b32 s1, s0
    dd 0x020a1090    ; 05bf8: v_cndmask_b32_e32 v5, 16, v8, vcc_lo
    dd 0xbe820000    ; 05bfc: s_mov_b32 s2, s0
    dd 0xbe830000    ; 05c00: s_mov_b32 s3, s0
    dd 0x7e103a02    ; 05c04: v_mov_b64_e32 v[8:9], s[2:3]
    dd 0x7e0c3a00    ; 05c08: v_mov_b64_e32 v[6:7], s[0:1]
    dd 0xd6460005, 0x02310505    ; 05c0c: v_lshl_add_u32 v5, v5, 2, 12
    dd 0xbf870091    ; 05c14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36200aff, 0x000000f0    ; 05c18: v_and_b32_e32 v16, 0xf0, v5
    dd 0xd6fa0004, 0x0441ff04, 0x000000d0    ; 05c20: v_mad_nc_u64_u32 v[4:5], v4, 0xd0, v[16:17]
    dd 0xbf870091    ; 05c2c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5008083a    ; 05c30: v_add_nc_u64_e32 v[4:5], s[58:59], v[4:5]
    dd 0x500808ff, 0x00000050    ; 05c34: v_add_nc_u64_e32 v[4:5], 0x50, v[4:5]
    dd 0xbf880f9f    ; 05c3c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 05c40: s_clause 0x2
    dd 0xee07407c, 0x00000000, 0xffffc004    ; 05c44: global_store_b128 v[4:5], v[0:3], off offset:-64
    dd 0xee07407c, 0x03000000, 0x00000004    ; 05c50: global_store_b128 v[4:5], v[6:9], off
    dd 0xee07407c, 0x03000000, 0x00004004    ; 05c5c: global_store_b128 v[4:5], v[6:9], off offset:64
    dd 0xbfc50000    ; 05c68: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 05c6c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50080890    ; 05c70: v_add_nc_u64_e32 v[4:5], 16, v[4:5]
    dd 0x4a1e1e84    ; 05c74: v_add_nc_u32_e32 v15, 4, v15
    dd 0xbf8704a1    ; 05c78: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c921e8b    ; 05c7c: v_cmp_lt_u32_e32 vcc_lo, 11, v15
    dd 0x8c00006a    ; 05c80: s_or_b32 s0, vcc_lo, s0
    dd 0x917e007e    ; 05c84: s_and_not1_b32 exec_lo, exec_lo, s0
    dd 0xbfa6ffec    ; 05c88: s_cbranch_execnz 65516
    dd 0x8c7e047e    ; 05c8c: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 05c90: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x03021c82    ; 05c94: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v14
    dd 0xbf870001    ; 05c9c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5004050a    ; 05ca0: v_add_nc_u64_e32 v[2:3], v[10:11], v[2:3]
    dd 0xbf880f9f    ; 05ca4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 05ca8: s_clause 0x2
    dd 0xee06807c, 0x00000000, 0x00001002    ; 05cac: global_store_b32 v[2:3], v0, off offset:16
    dd 0xee06807c, 0x06000000, 0x00005002    ; 05cb8: global_store_b32 v[2:3], v12, off offset:80
    dd 0xee06807c, 0x06800000, 0x00009002    ; 05cc4: global_store_b32 v[2:3], v13, off offset:144
    dd 0xbfb60003    ; 05cd0: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 05cd4: s_endpgm
    dd 0xbfa0e952    ; 05cd8: s_branch 59730
    dd 0xbf88ff83    ; 05cdc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf552085, 0x0000009f, 0x01400033    ; 05ce0: v_dual_lshrrev_b32 v51, 5, v0 :: v_dual_bitop2_b32 v1, 31, v0 bitop3:0x40
    dd 0xbf42f246    ; 05cec: s_cmp_eq_f32 s70, 1.0
    dd 0xbf8701a1    ; 05cf0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x4a186642    ; 05cf4: v_add_nc_u32_e32 v12, s66, v51
    dd 0x160866ff, 0x000000c4    ; 05cf8: v_mul_u32_u24_e32 v4, 0xc4, v51
    dd 0x4a040222    ; 05d00: v_add_nc_u32_e32 v2, s34, v1
    dd 0x980080c1    ; 05d04: s_cselect_b32 s0, -1, 0
    dd 0xbe84007e    ; 05d08: s_mov_b32 s4, exec_lo
    dd 0x7d88183c    ; 05d0c: v_cmpx_gt_i32_e32 s60, v12
    dd 0xbfa501a5    ; 05d10: s_cbranch_execz 421
    dd 0x340a189f    ; 05d14: v_ashrrev_i32_e32 v5, 31, v12
    dd 0xbe85007e    ; 05d18: s_mov_b32 s5, exec_lo
    dd 0x7d88043d    ; 05d1c: v_cmpx_gt_i32_e32 s61, v2
    dd 0xbfa500cb    ; 05d20: s_cbranch_execz 203
    dd 0xd6460003, 0x04110501    ; 05d24: v_lshl_add_u32 v3, v1, 2, v4
    dd 0xbfc00000    ; 05d2c: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 05d30: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x06000003    ; 05d34: ds_load_b32 v6, v3
    dd 0xd8d80c40, 0x07000003    ; 05d3c: ds_load_b32 v7, v3 offset:3136
    dd 0xd8d81880, 0x08000003    ; 05d44: ds_load_b32 v8, v3 offset:6272
    dd 0xd8d824c0, 0x09000003    ; 05d4c: ds_load_b32 v9, v3 offset:9408
    dd 0xd8d83100, 0x0a000003    ; 05d54: ds_load_b32 v10, v3 offset:12544
    dd 0xd8d83d40, 0x0b000003    ; 05d5c: ds_load_b32 v11, v3 offset:15680
    dd 0xd8d84980, 0x0d000003    ; 05d64: ds_load_b32 v13, v3 offset:18816
    dd 0xbf88ff83    ; 05d6c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d855c0, 0x03000003    ; 05d70: ds_load_b32 v3, v3 offset:21952
    dd 0xbfc60007    ; 05d78: s_wait_dscnt 0x7
    dd 0x060c0c80    ; 05d7c: v_add_f32_e32 v6, 0, v6
    dd 0xbfc60006    ; 05d80: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 05d84: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c0f06    ; 05d88: v_add_f32_e32 v6, v6, v7
    dd 0xbfc60005    ; 05d8c: s_wait_dscnt 0x5
    dd 0x060c1106    ; 05d90: v_add_f32_e32 v6, v6, v8
    dd 0xbfc60004    ; 05d94: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 05d98: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1306    ; 05d9c: v_add_f32_e32 v6, v6, v9
    dd 0xbfc60003    ; 05da0: s_wait_dscnt 0x3
    dd 0x060c1506    ; 05da4: v_add_f32_e32 v6, v6, v10
    dd 0xbfc60002    ; 05da8: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 05dac: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1706    ; 05db0: v_add_f32_e32 v6, v6, v11
    dd 0xbfc60001    ; 05db4: s_wait_dscnt 0x1
    dd 0x060c1b06    ; 05db8: v_add_f32_e32 v6, v6, v13
    dd 0xbfc60000    ; 05dbc: s_wait_dscnt 0x0
    dd 0xbf870091    ; 05dc0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060706    ; 05dc4: v_add_f32_e32 v3, v6, v3
    dd 0xd6fc7c06, 0x040c8c46    ; 05dc8: v_div_scale_f32 v6, null, s70, s70, v3
    dd 0xd6fc6a07, 0x040c8d03    ; 05dd0: v_div_scale_f32 v7, vcc_lo, v3, s70, v3
    dd 0xbf8702a2    ; 05dd8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e105506    ; 05ddc: v_rcp_f32_e32 v8, v6
    dd 0x7e000000    ; 05de0: v_nop
    dd 0xd6130009, 0x23ca1106    ; 05de4: v_fma_f32 v9, -v6, v8, 1.0
    dd 0xbf870091    ; 05dec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56101109    ; 05df0: v_fmac_f32_e32 v8, v9, v8
    dd 0x10121107    ; 05df4: v_mul_f32_e32 v9, v7, v8
    dd 0xbf870091    ; 05df8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x241e1306    ; 05dfc: v_fma_f32 v10, -v6, v9, v7
    dd 0x5612110a    ; 05e04: v_fmac_f32_e32 v9, v10, v8
    dd 0xbf870091    ; 05e08: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130006, 0x241e1306    ; 05e0c: v_fma_f32 v6, -v6, v9, v7
    dd 0xd6370006, 0x04261106    ; 05e14: v_div_fmas_f32 v6, v6, v8, v9
    dd 0xbf870091    ; 05e1c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270006, 0x040c8d06    ; 05e20: v_div_fixup_f32 v6, v6, s70, v3
    dd 0xd5010006, 0x00020706    ; 05e28: v_cndmask_b32_e64 v6, v6, v3, s0
    dd 0xbe82007e    ; 05e30: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05e34: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c0cff, 0x41a00000    ; 05e38: v_cmpx_nlt_f32_e32 0x41a00000, v6
    dd 0xbfa50051    ; 05e40: s_cbranch_execz 81
    dd 0xbf88ff83    ; 05e44: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5080103, 0x0201ff06, 0xbfb8aa3b    ; 05e48: v_mul_f32_e64 v3, |v6|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff06, 0x42ce8ed0    ; 05e54: v_cmp_ngt_f32_e64 vcc_lo, |v6|, 0x42ce8ed0
    dd 0xd41e0101, 0x0201ff06, 0xc2b17218    ; 05e60: v_cmp_nlt_f32_e64 s1, |v6|, 0xc2b17218
    dd 0xbf870123    ; 05e6c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e104703    ; 05e70: v_rndne_f32_e32 v8, v3
    dd 0xd6130109, 0x840dff06, 0xbfb8aa3b    ; 05e74: v_fma_f32 v9, |v6|, 0xbfb8aa3b, -v3
    dd 0x08061103    ; 05e80: v_sub_f32_e32 v3, v3, v8
    dd 0xbf870122    ; 05e84: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130109, 0x0425ff06, 0xb2a5705f    ; 05e88: v_fma_f32 v9, |v6|, 0xb2a5705f, v9
    dd 0x7e101108    ; 05e94: v_cvt_i32_f32_e32 v8, v8
    dd 0x06061303    ; 05e98: v_add_f32_e32 v3, v3, v9
    dd 0xbf8702a1    ; 05e9c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 05ea0: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 05ea4: v_nop
    dd 0xd71c0003, 0x02021103    ; 05ea8: v_ldexp_f32 v3, v3, v8
    dd 0xbf870091    ; 05eb0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 05eb4: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000606ff, 0x7f800000    ; 05eb8: v_cndmask_b32_e64 v3, 0x7f800000, v3, s1
    dd 0xbe81007e    ; 05ec4: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 05ec8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 05ecc: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d01017e    ; 05ed4: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5001e    ; 05ed8: s_cbranch_execz 30
    dd 0x060e06f2    ; 05edc: v_add_f32_e32 v7, 1.0, v3
    dd 0xbf870131    ; 05ee0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c280eff, 0x00800000    ; 05ee4: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v7
    dd 0xd5010008, 0x01a94080    ; 05eec: v_cndmask_b32_e64 v8, 0, 32, vcc_lo
    dd 0xd5010009, 0x01a9fe80, 0x41b17218    ; 05ef4: v_cndmask_b32_e64 v9, 0, 0x41b17218, vcc_lo
    dd 0xd71c0007, 0x02021107    ; 05f00: v_ldexp_f32 v7, v7, v8
    dd 0xbf8702a1    ; 05f08: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0e4f07    ; 05f0c: v_log_f32_e32 v7, v7
    dd 0x7e000000    ; 05f10: v_nop
    dd 0x10100eff, 0x3f317217    ; 05f14: v_mul_f32_e32 v8, 0x3f317217, v7
    dd 0xd411016a, 0x0201ff07, 0x7f800000    ; 05f1c: v_cmp_lt_f32_e64 vcc_lo, |v7|, 0x7f800000
    dd 0xbf870092    ; 05f28: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x8421ff07, 0x3f317217    ; 05f2c: v_fma_f32 v10, v7, 0x3f317217, -v8
    dd 0x58141507, 0x3377d1cf    ; 05f38: v_fmamk_f32 v10, v7, 0x3377d1cf, v10
    dd 0xbf870091    ; 05f40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06101508    ; 05f44: v_add_f32_e32 v8, v8, v10
    dd 0x020e1107    ; 05f48: v_cndmask_b32_e32 v7, v7, v8, vcc_lo
    dd 0xbf870001    ; 05f4c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x080e1307    ; 05f50: v_sub_f32_e32 v7, v7, v9
    dd 0xbe813001    ; 05f54: s_and_not1_saveexec_b32 s1, s1
    dd 0x100e06ff, 0xbeaaaaab    ; 05f58: v_mul_f32_e32 v7, 0xbeaaaaab, v3
    dd 0xbf870091    ; 05f60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060e0ef0    ; 05f64: v_add_f32_e32 v7, 0.5, v7
    dd 0x100e0f03    ; 05f68: v_mul_f32_e32 v7, v3, v7
    dd 0xbf870091    ; 05f6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x080e0ef2    ; 05f70: v_sub_f32_e32 v7, 1.0, v7
    dd 0x100e0f03    ; 05f74: v_mul_f32_e32 v7, v3, v7
    dd 0x8c7e017e    ; 05f78: s_or_b32 exec_lo, exec_lo, s1
    dd 0x2c060c80    ; 05f7c: v_max_num_f32_e32 v3, 0, v6
    dd 0xbf870001    ; 05f80: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060c0f03    ; 05f84: v_add_f32_e32 v6, v3, v7
    dd 0x8c7e027e    ; 05f88: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6fa0008, 0x02007b0c    ; 05f8c: v_mad_nc_u64_u32 v[8:9], v12, s61, 0
    dd 0xbf88ff83    ; 05f94: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3406049f    ; 05f98: v_ashrrev_i32_e32 v3, 31, v2
    dd 0x7c280cff, 0x0f800000    ; 05f9c: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v6
    dd 0x100e0cff, 0x4f800000    ; 05fa4: v_mul_f32_e32 v7, 0x4f800000, v6
    dd 0xbf870114    ; 05fac: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6350009, 0x04247b05    ; 05fb0: v_mad_u32 v9, v5, s61, v9
    dd 0x02140f06    ; 05fb8: v_cndmask_b32_e32 v10, v6, v7, vcc_lo
    dd 0xbf8701a1    ; 05fbc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e16670a    ; 05fc0: v_sqrt_f32_e32 v11, v10
    dd 0xd47e0001, 0x0201ff0a, 0x00000260    ; 05fc4: v_cmp_class_f32_e64 s1, v10, 0x260
    dd 0xd6520006, 0x00c90508    ; 05fd0: v_lshl_add_u64 v[6:7], v[8:9], 2, s[50:51]
    dd 0xbf870291    ; 05fd8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd6520006, 0x04190502    ; 05fdc: v_lshl_add_u64 v[6:7], v[2:3], 2, v[6:7]
    dd 0xcf4100c1, 0x000b0081, 0x08000b03    ; 05fe4: v_dual_add_nc_u32 v3, -1, v11 :: v_dual_add_nc_u32 v8, 1, v11
    dd 0xbf870091    ; 05ff0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4d3103, 0x0a0b1308, 0x0d0a0b09    ; 05ff4: v_dual_fma_f32 v9, -v3, v11, v10 :: v_dual_fma_f32 v13, -v8, v11, v10
    dd 0xd4160002, 0x02021280    ; 06000: v_cmp_ge_f32_e64 s2, 0, v9
    dd 0xbf870112    ; 06008: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4110003, 0x02021a80    ; 0600c: v_cmp_lt_f32_e64 s3, 0, v13
    dd 0xd5010003, 0x000a070b    ; 06014: v_cndmask_b32_e64 v3, v11, v3, s2
    dd 0xbf870091    ; 0601c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000e1103    ; 06020: v_cndmask_b32_e64 v3, v3, v8, s3
    dd 0x101006ff, 0x37800000    ; 06028: v_mul_f32_e32 v8, 0x37800000, v3
    dd 0xbf870091    ; 06030: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02061103    ; 06034: v_cndmask_b32_e32 v3, v3, v8, vcc_lo
    dd 0xd5010003, 0x00061503    ; 06038: v_cndmask_b32_e64 v3, v3, v10, s1
    dd 0xbf880f9f    ; 06040: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01880000, 0x00000006    ; 06044: global_store_b32 v[6:7], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 06050: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 06054: s_or_b32 exec_lo, exec_lo, s5
    dd 0x7c980290    ; 06058: v_cmp_gt_u32_e32 vcc_lo, 16, v1
    dd 0x8b7e6a7e    ; 0605c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500d1    ; 06060: s_cbranch_execz 209
    dd 0xbf88ff83    ; 06064: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0604a0    ; 06068: v_add_nc_u32_e32 v3, 32, v2
    dd 0xbf870001    ; 0606c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c88063d    ; 06070: v_cmp_gt_i32_e32 vcc_lo, s61, v3
    dd 0x8b7e6a7e    ; 06074: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500cb    ; 06078: s_cbranch_execz 203
    dd 0xd6460003, 0x04110501    ; 0607c: v_lshl_add_u32 v3, v1, 2, v4
    dd 0xbfc00000    ; 06084: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 06088: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80080, 0x06000003    ; 0608c: ds_load_b32 v6, v3 offset:128
    dd 0xd8d80cc0, 0x07000003    ; 06094: ds_load_b32 v7, v3 offset:3264
    dd 0xd8d81900, 0x08000003    ; 0609c: ds_load_b32 v8, v3 offset:6400
    dd 0xd8d82540, 0x09000003    ; 060a4: ds_load_b32 v9, v3 offset:9536
    dd 0xd8d83180, 0x0a000003    ; 060ac: ds_load_b32 v10, v3 offset:12672
    dd 0xd8d83dc0, 0x0b000003    ; 060b4: ds_load_b32 v11, v3 offset:15808
    dd 0xd8d84a00, 0x0d000003    ; 060bc: ds_load_b32 v13, v3 offset:18944
    dd 0xbf88ff83    ; 060c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d85640, 0x03000003    ; 060c8: ds_load_b32 v3, v3 offset:22080
    dd 0xbfc60007    ; 060d0: s_wait_dscnt 0x7
    dd 0x060c0c80    ; 060d4: v_add_f32_e32 v6, 0, v6
    dd 0xbfc60006    ; 060d8: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 060dc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c0f06    ; 060e0: v_add_f32_e32 v6, v6, v7
    dd 0xbfc60005    ; 060e4: s_wait_dscnt 0x5
    dd 0x060c1106    ; 060e8: v_add_f32_e32 v6, v6, v8
    dd 0xbfc60004    ; 060ec: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 060f0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1306    ; 060f4: v_add_f32_e32 v6, v6, v9
    dd 0xbfc60003    ; 060f8: s_wait_dscnt 0x3
    dd 0x060c1506    ; 060fc: v_add_f32_e32 v6, v6, v10
    dd 0xbfc60002    ; 06100: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 06104: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1706    ; 06108: v_add_f32_e32 v6, v6, v11
    dd 0xbfc60001    ; 0610c: s_wait_dscnt 0x1
    dd 0x060c1b06    ; 06110: v_add_f32_e32 v6, v6, v13
    dd 0xbfc60000    ; 06114: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 06118: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0611c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060706    ; 06120: v_add_f32_e32 v3, v6, v3
    dd 0xd6fc7c06, 0x040c8c46    ; 06124: v_div_scale_f32 v6, null, s70, s70, v3
    dd 0xd6fc6a07, 0x040c8d03    ; 0612c: v_div_scale_f32 v7, vcc_lo, v3, s70, v3
    dd 0xbf8702a2    ; 06134: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e105506    ; 06138: v_rcp_f32_e32 v8, v6
    dd 0x7e000000    ; 0613c: v_nop
    dd 0xd6130009, 0x23ca1106    ; 06140: v_fma_f32 v9, -v6, v8, 1.0
    dd 0xbf870091    ; 06148: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56101109    ; 0614c: v_fmac_f32_e32 v8, v9, v8
    dd 0x10121107    ; 06150: v_mul_f32_e32 v9, v7, v8
    dd 0xbf870091    ; 06154: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x241e1306    ; 06158: v_fma_f32 v10, -v6, v9, v7
    dd 0x5612110a    ; 06160: v_fmac_f32_e32 v9, v10, v8
    dd 0xbf870091    ; 06164: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130006, 0x241e1306    ; 06168: v_fma_f32 v6, -v6, v9, v7
    dd 0xd6370006, 0x04261106    ; 06170: v_div_fmas_f32 v6, v6, v8, v9
    dd 0xbf870091    ; 06178: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270006, 0x040c8d06    ; 0617c: v_div_fixup_f32 v6, v6, s70, v3
    dd 0xd5010006, 0x00020706    ; 06184: v_cndmask_b32_e64 v6, v6, v3, s0
    dd 0xbe82007e    ; 0618c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 06190: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c0cff, 0x41a00000    ; 06194: v_cmpx_nlt_f32_e32 0x41a00000, v6
    dd 0xbfa50050    ; 0619c: s_cbranch_execz 80
    dd 0xd5080103, 0x0201ff06, 0xbfb8aa3b    ; 061a0: v_mul_f32_e64 v3, |v6|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff06, 0x42ce8ed0    ; 061ac: v_cmp_ngt_f32_e64 vcc_lo, |v6|, 0x42ce8ed0
    dd 0xd41e0101, 0x0201ff06, 0xc2b17218    ; 061b8: v_cmp_nlt_f32_e64 s1, |v6|, 0xc2b17218
    dd 0xbf870123    ; 061c4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e104703    ; 061c8: v_rndne_f32_e32 v8, v3
    dd 0xd6130109, 0x840dff06, 0xbfb8aa3b    ; 061cc: v_fma_f32 v9, |v6|, 0xbfb8aa3b, -v3
    dd 0x08061103    ; 061d8: v_sub_f32_e32 v3, v3, v8
    dd 0xbf870122    ; 061dc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130109, 0x0425ff06, 0xb2a5705f    ; 061e0: v_fma_f32 v9, |v6|, 0xb2a5705f, v9
    dd 0x7e101108    ; 061ec: v_cvt_i32_f32_e32 v8, v8
    dd 0x06061303    ; 061f0: v_add_f32_e32 v3, v3, v9
    dd 0xbf8702a1    ; 061f4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 061f8: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 061fc: v_nop
    dd 0xd71c0003, 0x02021103    ; 06200: v_ldexp_f32 v3, v3, v8
    dd 0xbf870091    ; 06208: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 0620c: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000606ff, 0x7f800000    ; 06210: v_cndmask_b32_e64 v3, 0x7f800000, v3, s1
    dd 0xbe81007e    ; 0621c: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 06220: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 06224: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d01017e    ; 0622c: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5001e    ; 06230: s_cbranch_execz 30
    dd 0x060e06f2    ; 06234: v_add_f32_e32 v7, 1.0, v3
    dd 0xbf870131    ; 06238: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c280eff, 0x00800000    ; 0623c: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v7
    dd 0xd5010008, 0x01a94080    ; 06244: v_cndmask_b32_e64 v8, 0, 32, vcc_lo
    dd 0xd5010009, 0x01a9fe80, 0x41b17218    ; 0624c: v_cndmask_b32_e64 v9, 0, 0x41b17218, vcc_lo
    dd 0xd71c0007, 0x02021107    ; 06258: v_ldexp_f32 v7, v7, v8
    dd 0xbf8702a1    ; 06260: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0e4f07    ; 06264: v_log_f32_e32 v7, v7
    dd 0x7e000000    ; 06268: v_nop
    dd 0x10100eff, 0x3f317217    ; 0626c: v_mul_f32_e32 v8, 0x3f317217, v7
    dd 0xd411016a, 0x0201ff07, 0x7f800000    ; 06274: v_cmp_lt_f32_e64 vcc_lo, |v7|, 0x7f800000
    dd 0xbf870092    ; 06280: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x8421ff07, 0x3f317217    ; 06284: v_fma_f32 v10, v7, 0x3f317217, -v8
    dd 0x58141507, 0x3377d1cf    ; 06290: v_fmamk_f32 v10, v7, 0x3377d1cf, v10
    dd 0xbf870091    ; 06298: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06101508    ; 0629c: v_add_f32_e32 v8, v8, v10
    dd 0x020e1107    ; 062a0: v_cndmask_b32_e32 v7, v7, v8, vcc_lo
    dd 0xbf870001    ; 062a4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x080e1307    ; 062a8: v_sub_f32_e32 v7, v7, v9
    dd 0xbe813001    ; 062ac: s_and_not1_saveexec_b32 s1, s1
    dd 0x100e06ff, 0xbeaaaaab    ; 062b0: v_mul_f32_e32 v7, 0xbeaaaaab, v3
    dd 0xbf870091    ; 062b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060e0ef0    ; 062bc: v_add_f32_e32 v7, 0.5, v7
    dd 0x100e0f03    ; 062c0: v_mul_f32_e32 v7, v3, v7
    dd 0xbf870091    ; 062c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x080e0ef2    ; 062c8: v_sub_f32_e32 v7, 1.0, v7
    dd 0x100e0f03    ; 062cc: v_mul_f32_e32 v7, v3, v7
    dd 0x8c7e017e    ; 062d0: s_or_b32 exec_lo, exec_lo, s1
    dd 0x2c060c80    ; 062d4: v_max_num_f32_e32 v3, 0, v6
    dd 0xbf870001    ; 062d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060c0f03    ; 062dc: v_add_f32_e32 v6, v3, v7
    dd 0x8c7e027e    ; 062e0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6fa0008, 0x02007b0c    ; 062e4: v_mad_nc_u64_u32 v[8:9], v12, s61, 0
    dd 0x3406049f    ; 062ec: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbf870223    ; 062f0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c280cff, 0x0f800000    ; 062f4: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v6
    dd 0x100e0cff, 0x4f800000    ; 062fc: v_mul_f32_e32 v7, 0x4f800000, v6
    dd 0xd6350009, 0x04247b05    ; 06304: v_mad_u32 v9, v5, s61, v9
    dd 0xbf870092    ; 0630c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020a0f06    ; 06310: v_cndmask_b32_e32 v5, v6, v7, vcc_lo
    dd 0x7e146705    ; 06314: v_sqrt_f32_e32 v10, v5
    dd 0xd47e0001, 0x0201ff05, 0x00000260    ; 06318: v_cmp_class_f32_e64 s1, v5, 0x260
    dd 0xbf870093    ; 06324: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520006, 0x00c90508    ; 06328: v_lshl_add_u64 v[6:7], v[8:9], 2, s[50:51]
    dd 0xd6520006, 0x04190502    ; 06330: v_lshl_add_u64 v[6:7], v[2:3], 2, v[6:7]
    dd 0xbf870095    ; 06338: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x000a0081, 0x08000a03    ; 0633c: v_dual_add_nc_u32 v3, -1, v10 :: v_dual_add_nc_u32 v8, 1, v10
    dd 0xcf4d3103, 0x050a1308, 0x0b050a09    ; 06348: v_dual_fma_f32 v9, -v3, v10, v5 :: v_dual_fma_f32 v11, -v8, v10, v5
    dd 0xbf870111    ; 06354: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4160002, 0x02021280    ; 06358: v_cmp_ge_f32_e64 s2, 0, v9
    dd 0xd4110003, 0x02021680    ; 06360: v_cmp_lt_f32_e64 s3, 0, v11
    dd 0xbf870092    ; 06368: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000a070a    ; 0636c: v_cndmask_b32_e64 v3, v10, v3, s2
    dd 0xd5010003, 0x000e1103    ; 06374: v_cndmask_b32_e64 v3, v3, v8, s3
    dd 0xbf870091    ; 0637c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x101006ff, 0x37800000    ; 06380: v_mul_f32_e32 v8, 0x37800000, v3
    dd 0x02061103    ; 06388: v_cndmask_b32_e32 v3, v3, v8, vcc_lo
    dd 0xbf870001    ; 0638c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010003, 0x00060b03    ; 06390: v_cndmask_b32_e64 v3, v3, v5, s1
    dd 0xbf880f9f    ; 06398: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01880000, 0x00008006    ; 0639c: global_store_b32 v[6:7], v3, off offset:128 scope:SCOPE_DEV
    dd 0xbfc50000    ; 063a8: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 063ac: s_or_b32 exec_lo, exec_lo, s4
    dd 0x4a0a1888    ; 063b0: v_add_nc_u32_e32 v5, 8, v12
    dd 0xbe84007e    ; 063b4: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 063b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d880a3c    ; 063bc: v_cmpx_gt_i32_e32 s60, v5
    dd 0xbfa501a6    ; 063c0: s_cbranch_execz 422
    dd 0xbfc00000    ; 063c4: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 063c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x340c0a9f    ; 063cc: v_ashrrev_i32_e32 v6, 31, v5
    dd 0xbe85007e    ; 063d0: s_mov_b32 s5, exec_lo
    dd 0x7d88043d    ; 063d4: v_cmpx_gt_i32_e32 s61, v2
    dd 0xbfa500cb    ; 063d8: s_cbranch_execz 203
    dd 0xd6460003, 0x04110501    ; 063dc: v_lshl_add_u32 v3, v1, 2, v4
    dd 0xbf880f9f    ; 063e4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80620, 0x07000003    ; 063e8: ds_load_b32 v7, v3 offset:1568
    dd 0xd8d81260, 0x08000003    ; 063f0: ds_load_b32 v8, v3 offset:4704
    dd 0xd8d81ea0, 0x09000003    ; 063f8: ds_load_b32 v9, v3 offset:7840
    dd 0xd8d82ae0, 0x0a000003    ; 06400: ds_load_b32 v10, v3 offset:10976
    dd 0xd8d83720, 0x0b000003    ; 06408: ds_load_b32 v11, v3 offset:14112
    dd 0xd8d84360, 0x0d000003    ; 06410: ds_load_b32 v13, v3 offset:17248
    dd 0xd8d84fa0, 0x0e000003    ; 06418: ds_load_b32 v14, v3 offset:20384
    dd 0xbf88ff83    ; 06420: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d85be0, 0x03000003    ; 06424: ds_load_b32 v3, v3 offset:23520
    dd 0xbfc60007    ; 0642c: s_wait_dscnt 0x7
    dd 0x060e0e80    ; 06430: v_add_f32_e32 v7, 0, v7
    dd 0xbfc60006    ; 06434: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 06438: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e1107    ; 0643c: v_add_f32_e32 v7, v7, v8
    dd 0xbfc60005    ; 06440: s_wait_dscnt 0x5
    dd 0x060e1307    ; 06444: v_add_f32_e32 v7, v7, v9
    dd 0xbfc60004    ; 06448: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 0644c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e1507    ; 06450: v_add_f32_e32 v7, v7, v10
    dd 0xbfc60003    ; 06454: s_wait_dscnt 0x3
    dd 0x060e1707    ; 06458: v_add_f32_e32 v7, v7, v11
    dd 0xbfc60002    ; 0645c: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 06460: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e1b07    ; 06464: v_add_f32_e32 v7, v7, v13
    dd 0xbfc60001    ; 06468: s_wait_dscnt 0x1
    dd 0x060e1d07    ; 0646c: v_add_f32_e32 v7, v7, v14
    dd 0xbfc60000    ; 06470: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 06474: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 06478: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060707    ; 0647c: v_add_f32_e32 v3, v7, v3
    dd 0xd6fc7c07, 0x040c8c46    ; 06480: v_div_scale_f32 v7, null, s70, s70, v3
    dd 0xd6fc6a08, 0x040c8d03    ; 06488: v_div_scale_f32 v8, vcc_lo, v3, s70, v3
    dd 0xbf8702a2    ; 06490: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e125507    ; 06494: v_rcp_f32_e32 v9, v7
    dd 0x7e000000    ; 06498: v_nop
    dd 0xd613000a, 0x23ca1307    ; 0649c: v_fma_f32 v10, -v7, v9, 1.0
    dd 0xbf870091    ; 064a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5612130a    ; 064a8: v_fmac_f32_e32 v9, v10, v9
    dd 0x10141308    ; 064ac: v_mul_f32_e32 v10, v8, v9
    dd 0xbf870091    ; 064b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000b, 0x24221507    ; 064b4: v_fma_f32 v11, -v7, v10, v8
    dd 0x5614130b    ; 064bc: v_fmac_f32_e32 v10, v11, v9
    dd 0xbf870091    ; 064c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130007, 0x24221507    ; 064c4: v_fma_f32 v7, -v7, v10, v8
    dd 0xd6370007, 0x042a1307    ; 064cc: v_div_fmas_f32 v7, v7, v9, v10
    dd 0xbf870091    ; 064d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270007, 0x040c8d07    ; 064d8: v_div_fixup_f32 v7, v7, s70, v3
    dd 0xd5010007, 0x00020707    ; 064e0: v_cndmask_b32_e64 v7, v7, v3, s0
    dd 0xbe82007e    ; 064e8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 064ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c0eff, 0x41a00000    ; 064f0: v_cmpx_nlt_f32_e32 0x41a00000, v7
    dd 0xbfa50050    ; 064f8: s_cbranch_execz 80
    dd 0xd5080103, 0x0201ff07, 0xbfb8aa3b    ; 064fc: v_mul_f32_e64 v3, |v7|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff07, 0x42ce8ed0    ; 06508: v_cmp_ngt_f32_e64 vcc_lo, |v7|, 0x42ce8ed0
    dd 0xd41e0101, 0x0201ff07, 0xc2b17218    ; 06514: v_cmp_nlt_f32_e64 s1, |v7|, 0xc2b17218
    dd 0xbf870123    ; 06520: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e124703    ; 06524: v_rndne_f32_e32 v9, v3
    dd 0xd613010a, 0x840dff07, 0xbfb8aa3b    ; 06528: v_fma_f32 v10, |v7|, 0xbfb8aa3b, -v3
    dd 0x08061303    ; 06534: v_sub_f32_e32 v3, v3, v9
    dd 0xbf870122    ; 06538: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd613010a, 0x0429ff07, 0xb2a5705f    ; 0653c: v_fma_f32 v10, |v7|, 0xb2a5705f, v10
    dd 0x7e121109    ; 06548: v_cvt_i32_f32_e32 v9, v9
    dd 0x06061503    ; 0654c: v_add_f32_e32 v3, v3, v10
    dd 0xbf8702a1    ; 06550: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 06554: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 06558: v_nop
    dd 0xd71c0003, 0x02021303    ; 0655c: v_ldexp_f32 v3, v3, v9
    dd 0xbf870091    ; 06564: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 06568: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000606ff, 0x7f800000    ; 0656c: v_cndmask_b32_e64 v3, 0x7f800000, v3, s1
    dd 0xbe81007e    ; 06578: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 0657c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 06580: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d01017e    ; 06588: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5001e    ; 0658c: s_cbranch_execz 30
    dd 0x061006f2    ; 06590: v_add_f32_e32 v8, 1.0, v3
    dd 0xbf870131    ; 06594: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c2810ff, 0x00800000    ; 06598: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v8
    dd 0xd5010009, 0x01a94080    ; 065a0: v_cndmask_b32_e64 v9, 0, 32, vcc_lo
    dd 0xd501000a, 0x01a9fe80, 0x41b17218    ; 065a8: v_cndmask_b32_e64 v10, 0, 0x41b17218, vcc_lo
    dd 0xd71c0008, 0x02021308    ; 065b4: v_ldexp_f32 v8, v8, v9
    dd 0xbf8702a1    ; 065bc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e104f08    ; 065c0: v_log_f32_e32 v8, v8
    dd 0x7e000000    ; 065c4: v_nop
    dd 0x101210ff, 0x3f317217    ; 065c8: v_mul_f32_e32 v9, 0x3f317217, v8
    dd 0xd411016a, 0x0201ff08, 0x7f800000    ; 065d0: v_cmp_lt_f32_e64 vcc_lo, |v8|, 0x7f800000
    dd 0xbf870092    ; 065dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000b, 0x8425ff08, 0x3f317217    ; 065e0: v_fma_f32 v11, v8, 0x3f317217, -v9
    dd 0x58161708, 0x3377d1cf    ; 065ec: v_fmamk_f32 v11, v8, 0x3377d1cf, v11
    dd 0xbf870091    ; 065f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06121709    ; 065f8: v_add_f32_e32 v9, v9, v11
    dd 0x02101308    ; 065fc: v_cndmask_b32_e32 v8, v8, v9, vcc_lo
    dd 0xbf870001    ; 06600: s_delay_alu instid0(VALU_DEP_1)
    dd 0x08101508    ; 06604: v_sub_f32_e32 v8, v8, v10
    dd 0xbe813001    ; 06608: s_and_not1_saveexec_b32 s1, s1
    dd 0x101006ff, 0xbeaaaaab    ; 0660c: v_mul_f32_e32 v8, 0xbeaaaaab, v3
    dd 0xbf870091    ; 06614: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061010f0    ; 06618: v_add_f32_e32 v8, 0.5, v8
    dd 0x10101103    ; 0661c: v_mul_f32_e32 v8, v3, v8
    dd 0xbf870091    ; 06620: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x081010f2    ; 06624: v_sub_f32_e32 v8, 1.0, v8
    dd 0x10101103    ; 06628: v_mul_f32_e32 v8, v3, v8
    dd 0x8c7e017e    ; 0662c: s_or_b32 exec_lo, exec_lo, s1
    dd 0x2c060e80    ; 06630: v_max_num_f32_e32 v3, 0, v7
    dd 0xbf870001    ; 06634: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060e1103    ; 06638: v_add_f32_e32 v7, v3, v8
    dd 0x8c7e027e    ; 0663c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xd6fa0008, 0x02007b05    ; 06640: v_mad_nc_u64_u32 v[8:9], v5, s61, 0
    dd 0x3406049f    ; 06648: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbf870223    ; 0664c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c280eff, 0x0f800000    ; 06650: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v7
    dd 0x10140eff, 0x4f800000    ; 06658: v_mul_f32_e32 v10, 0x4f800000, v7
    dd 0xd6350009, 0x04247b06    ; 06660: v_mad_u32 v9, v6, s61, v9
    dd 0xbf870092    ; 06668: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020e1507    ; 0666c: v_cndmask_b32_e32 v7, v7, v10, vcc_lo
    dd 0x7e146707    ; 06670: v_sqrt_f32_e32 v10, v7
    dd 0xd47e0001, 0x0201ff07, 0x00000260    ; 06674: v_cmp_class_f32_e64 s1, v7, 0x260
    dd 0xbf870093    ; 06680: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520008, 0x00c90508    ; 06684: v_lshl_add_u64 v[8:9], v[8:9], 2, s[50:51]
    dd 0xd6520008, 0x04210502    ; 0668c: v_lshl_add_u64 v[8:9], v[2:3], 2, v[8:9]
    dd 0xbf870095    ; 06694: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x000a0081, 0x0b000a03    ; 06698: v_dual_add_nc_u32 v3, -1, v10 :: v_dual_add_nc_u32 v11, 1, v10
    dd 0xd613000d, 0x241e1503    ; 066a4: v_fma_f32 v13, -v3, v10, v7
    dd 0xbf870112    ; 066ac: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd613000e, 0x241e150b    ; 066b0: v_fma_f32 v14, -v11, v10, v7
    dd 0xd4160002, 0x02021a80    ; 066b8: v_cmp_ge_f32_e64 s2, 0, v13
    dd 0xbf870112    ; 066c0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4110003, 0x02021c80    ; 066c4: v_cmp_lt_f32_e64 s3, 0, v14
    dd 0xd5010003, 0x000a070a    ; 066cc: v_cndmask_b32_e64 v3, v10, v3, s2
    dd 0xbf870091    ; 066d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000e1703    ; 066d8: v_cndmask_b32_e64 v3, v3, v11, s3
    dd 0x101406ff, 0x37800000    ; 066e0: v_mul_f32_e32 v10, 0x37800000, v3
    dd 0xbf870091    ; 066e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02061503    ; 066ec: v_cndmask_b32_e32 v3, v3, v10, vcc_lo
    dd 0xd5010003, 0x00060f03    ; 066f0: v_cndmask_b32_e64 v3, v3, v7, s1
    dd 0xbf880f9f    ; 066f8: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01880000, 0x00000008    ; 066fc: global_store_b32 v[8:9], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 06708: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 0670c: s_or_b32 exec_lo, exec_lo, s5
    dd 0x7c980290    ; 06710: v_cmp_gt_u32_e32 vcc_lo, 16, v1
    dd 0x8b7e6a7e    ; 06714: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500d0    ; 06718: s_cbranch_execz 208
    dd 0xbf88ff83    ; 0671c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0604a0    ; 06720: v_add_nc_u32_e32 v3, 32, v2
    dd 0xbf870001    ; 06724: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c88063d    ; 06728: v_cmp_gt_i32_e32 vcc_lo, s61, v3
    dd 0x8b7e6a7e    ; 0672c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa500ca    ; 06730: s_cbranch_execz 202
    dd 0xd6460003, 0x04110501    ; 06734: v_lshl_add_u32 v3, v1, 2, v4
    dd 0xbf880f9f    ; 0673c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d806a0, 0x04000003    ; 06740: ds_load_b32 v4, v3 offset:1696
    dd 0xd8d812e0, 0x07000003    ; 06748: ds_load_b32 v7, v3 offset:4832
    dd 0xd8d81f20, 0x08000003    ; 06750: ds_load_b32 v8, v3 offset:7968
    dd 0xd8d82b60, 0x09000003    ; 06758: ds_load_b32 v9, v3 offset:11104
    dd 0xd8d837a0, 0x0a000003    ; 06760: ds_load_b32 v10, v3 offset:14240
    dd 0xd8d843e0, 0x0b000003    ; 06768: ds_load_b32 v11, v3 offset:17376
    dd 0xd8d85020, 0x0d000003    ; 06770: ds_load_b32 v13, v3 offset:20512
    dd 0xbf88ff83    ; 06778: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d85c60, 0x03000003    ; 0677c: ds_load_b32 v3, v3 offset:23648
    dd 0xbfc60007    ; 06784: s_wait_dscnt 0x7
    dd 0x06080880    ; 06788: v_add_f32_e32 v4, 0, v4
    dd 0xbfc60006    ; 0678c: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 06790: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06080f04    ; 06794: v_add_f32_e32 v4, v4, v7
    dd 0xbfc60005    ; 06798: s_wait_dscnt 0x5
    dd 0x06081104    ; 0679c: v_add_f32_e32 v4, v4, v8
    dd 0xbfc60004    ; 067a0: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 067a4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06081304    ; 067a8: v_add_f32_e32 v4, v4, v9
    dd 0xbfc60003    ; 067ac: s_wait_dscnt 0x3
    dd 0x06081504    ; 067b0: v_add_f32_e32 v4, v4, v10
    dd 0xbfc60002    ; 067b4: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 067b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06081704    ; 067bc: v_add_f32_e32 v4, v4, v11
    dd 0xbfc60001    ; 067c0: s_wait_dscnt 0x1
    dd 0x06081b04    ; 067c4: v_add_f32_e32 v4, v4, v13
    dd 0xbfc60000    ; 067c8: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 067cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 067d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060704    ; 067d4: v_add_f32_e32 v3, v4, v3
    dd 0xd6fc7c04, 0x040c8c46    ; 067d8: v_div_scale_f32 v4, null, s70, s70, v3
    dd 0xd6fc6a07, 0x040c8d03    ; 067e0: v_div_scale_f32 v7, vcc_lo, v3, s70, v3
    dd 0xbf8702a2    ; 067e8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e105504    ; 067ec: v_rcp_f32_e32 v8, v4
    dd 0x7e000000    ; 067f0: v_nop
    dd 0xd6130009, 0x23ca1104    ; 067f4: v_fma_f32 v9, -v4, v8, 1.0
    dd 0xbf870091    ; 067fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56101109    ; 06800: v_fmac_f32_e32 v8, v9, v8
    dd 0x10121107    ; 06804: v_mul_f32_e32 v9, v7, v8
    dd 0xbf870091    ; 06808: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x241e1304    ; 0680c: v_fma_f32 v10, -v4, v9, v7
    dd 0x5612110a    ; 06814: v_fmac_f32_e32 v9, v10, v8
    dd 0xbf870091    ; 06818: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130004, 0x241e1304    ; 0681c: v_fma_f32 v4, -v4, v9, v7
    dd 0xd6370004, 0x04261104    ; 06824: v_div_fmas_f32 v4, v4, v8, v9
    dd 0xbf870091    ; 0682c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270004, 0x040c8d04    ; 06830: v_div_fixup_f32 v4, v4, s70, v3
    dd 0xd5010004, 0x00020704    ; 06838: v_cndmask_b32_e64 v4, v4, v3, s0
    dd 0xbe81007e    ; 06840: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 06844: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3c08ff, 0x41a00000    ; 06848: v_cmpx_nlt_f32_e32 0x41a00000, v4
    dd 0xbfa50050    ; 06850: s_cbranch_execz 80
    dd 0xd5080103, 0x0201ff04, 0xbfb8aa3b    ; 06854: v_mul_f32_e64 v3, |v4|, 0xbfb8aa3b
    dd 0xd41b016a, 0x0201ff04, 0x42ce8ed0    ; 06860: v_cmp_ngt_f32_e64 vcc_lo, |v4|, 0x42ce8ed0
    dd 0xd41e0100, 0x0201ff04, 0xc2b17218    ; 0686c: v_cmp_nlt_f32_e64 s0, |v4|, 0xc2b17218
    dd 0xbf870123    ; 06878: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e104703    ; 0687c: v_rndne_f32_e32 v8, v3
    dd 0xd6130109, 0x840dff04, 0xbfb8aa3b    ; 06880: v_fma_f32 v9, |v4|, 0xbfb8aa3b, -v3
    dd 0x08061103    ; 0688c: v_sub_f32_e32 v3, v3, v8
    dd 0xbf870122    ; 06890: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130109, 0x0425ff04, 0xb2a5705f    ; 06894: v_fma_f32 v9, |v4|, 0xb2a5705f, v9
    dd 0x7e101108    ; 068a0: v_cvt_i32_f32_e32 v8, v8
    dd 0x06061303    ; 068a4: v_add_f32_e32 v3, v3, v9
    dd 0xbf8702a1    ; 068a8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 068ac: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 068b0: v_nop
    dd 0xd71c0003, 0x02021103    ; 068b4: v_ldexp_f32 v3, v3, v8
    dd 0xbf870091    ; 068bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 068c0: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000206ff, 0x7f800000    ; 068c4: v_cndmask_b32_e64 v3, 0x7f800000, v3, s0
    dd 0xbe80007e    ; 068d0: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 068d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d3606ff, 0x3c23d70a    ; 068d8: v_cmpx_ngt_f32_e32 0x3c23d70a, v3
    dd 0x8d00007e    ; 068e0: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001e    ; 068e4: s_cbranch_execz 30
    dd 0x060e06f2    ; 068e8: v_add_f32_e32 v7, 1.0, v3
    dd 0xbf870131    ; 068ec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c280eff, 0x00800000    ; 068f0: v_cmp_gt_f32_e32 vcc_lo, 0x800000, v7
    dd 0xd5010008, 0x01a94080    ; 068f8: v_cndmask_b32_e64 v8, 0, 32, vcc_lo
    dd 0xd5010009, 0x01a9fe80, 0x41b17218    ; 06900: v_cndmask_b32_e64 v9, 0, 0x41b17218, vcc_lo
    dd 0xd71c0007, 0x02021107    ; 0690c: v_ldexp_f32 v7, v7, v8
    dd 0xbf8702a1    ; 06914: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e0e4f07    ; 06918: v_log_f32_e32 v7, v7
    dd 0x7e000000    ; 0691c: v_nop
    dd 0x10100eff, 0x3f317217    ; 06920: v_mul_f32_e32 v8, 0x3f317217, v7
    dd 0xd411016a, 0x0201ff07, 0x7f800000    ; 06928: v_cmp_lt_f32_e64 vcc_lo, |v7|, 0x7f800000
    dd 0xbf870092    ; 06934: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x8421ff07, 0x3f317217    ; 06938: v_fma_f32 v10, v7, 0x3f317217, -v8
    dd 0x58141507, 0x3377d1cf    ; 06944: v_fmamk_f32 v10, v7, 0x3377d1cf, v10
    dd 0xbf870091    ; 0694c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06101508    ; 06950: v_add_f32_e32 v8, v8, v10
    dd 0x020e1107    ; 06954: v_cndmask_b32_e32 v7, v7, v8, vcc_lo
    dd 0xbf870001    ; 06958: s_delay_alu instid0(VALU_DEP_1)
    dd 0x080e1307    ; 0695c: v_sub_f32_e32 v7, v7, v9
    dd 0xbe803000    ; 06960: s_and_not1_saveexec_b32 s0, s0
    dd 0x100e06ff, 0xbeaaaaab    ; 06964: v_mul_f32_e32 v7, 0xbeaaaaab, v3
    dd 0xbf870091    ; 0696c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060e0ef0    ; 06970: v_add_f32_e32 v7, 0.5, v7
    dd 0x100e0f03    ; 06974: v_mul_f32_e32 v7, v3, v7
    dd 0xbf870091    ; 06978: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x080e0ef2    ; 0697c: v_sub_f32_e32 v7, 1.0, v7
    dd 0x100e0f03    ; 06980: v_mul_f32_e32 v7, v3, v7
    dd 0x8c7e007e    ; 06984: s_or_b32 exec_lo, exec_lo, s0
    dd 0x2c060880    ; 06988: v_max_num_f32_e32 v3, 0, v4
    dd 0xbf870001    ; 0698c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06080f03    ; 06990: v_add_f32_e32 v4, v3, v7
    dd 0x8c7e017e    ; 06994: s_or_b32 exec_lo, exec_lo, s1
    dd 0xd6fa0008, 0x02007b05    ; 06998: v_mad_nc_u64_u32 v[8:9], v5, s61, 0
    dd 0x3406049f    ; 069a0: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbf870223    ; 069a4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c2808ff, 0x0f800000    ; 069a8: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v4
    dd 0x100a08ff, 0x4f800000    ; 069b0: v_mul_f32_e32 v5, 0x4f800000, v4
    dd 0xd6350009, 0x04247b06    ; 069b8: v_mad_u32 v9, v6, s61, v9
    dd 0xbf870092    ; 069c0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020c0b04    ; 069c4: v_cndmask_b32_e32 v6, v4, v5, vcc_lo
    dd 0x7e0e6706    ; 069c8: v_sqrt_f32_e32 v7, v6
    dd 0xd47e0000, 0x0201ff06, 0x00000260    ; 069cc: v_cmp_class_f32_e64 s0, v6, 0x260
    dd 0xbf870093    ; 069d8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6520004, 0x00c90508    ; 069dc: v_lshl_add_u64 v[4:5], v[8:9], 2, s[50:51]
    dd 0xd6520002, 0x04110502    ; 069e4: v_lshl_add_u64 v[2:3], v[2:3], 2, v[4:5]
    dd 0xbf870095    ; 069ec: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x00070081, 0x05000704    ; 069f0: v_dual_add_nc_u32 v4, -1, v7 :: v_dual_add_nc_u32 v5, 1, v7
    dd 0xcf4d3104, 0x06071305, 0x09060708    ; 069fc: v_dual_fma_f32 v8, -v4, v7, v6 :: v_dual_fma_f32 v9, -v5, v7, v6
    dd 0xbf870111    ; 06a08: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4160001, 0x02021080    ; 06a0c: v_cmp_ge_f32_e64 s1, 0, v8
    dd 0xd4110002, 0x02021280    ; 06a14: v_cmp_lt_f32_e64 s2, 0, v9
    dd 0xbf870092    ; 06a1c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010004, 0x00060907    ; 06a20: v_cndmask_b32_e64 v4, v7, v4, s1
    dd 0xd5010004, 0x000a0b04    ; 06a28: v_cndmask_b32_e64 v4, v4, v5, s2
    dd 0xbf870091    ; 06a30: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100a08ff, 0x37800000    ; 06a34: v_mul_f32_e32 v5, 0x37800000, v4
    dd 0x02080b04    ; 06a3c: v_cndmask_b32_e32 v4, v4, v5, vcc_lo
    dd 0xbf870001    ; 06a40: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010004, 0x00020d04    ; 06a44: v_cndmask_b32_e64 v4, v4, v6, s0
    dd 0xbf880f9f    ; 06a4c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x02080000, 0x00008002    ; 06a50: global_store_b32 v[2:3], v4, off offset:128 scope:SCOPE_DEV
    dd 0xbfc50000    ; 06a5c: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 06a60: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc10000    ; 06a64: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 06a68: s_barrier_signal -1
    dd 0xd44a0000, 0x02020080    ; 06a6c: v_cmp_eq_u32_e64 s0, 0, v0
    dd 0xbf94ffff    ; 06a74: s_barrier_wait 0xffff
    dd 0xbe812000    ; 06a78: s_and_saveexec_b32 s1, s0
    dd 0xbfa50014    ; 06a7c: s_cbranch_execz 20
    dd 0xbf88ff83    ; 06a80: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca1000ff, 0x02020044, 0x0004b400    ; 06a84: v_dual_mov_b32 v2, 0x4b400 :: v_dual_mov_b32 v3, s68
    dd 0x8102c14c    ; 06a90: s_add_co_i32 s2, s76, -1
    dd 0xbf870009    ; 06a94: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e080202    ; 06a98: v_mov_b32_e32 v4, s2
    dd 0xbf880f9f    ; 06a9c: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x02190003, 0x00000403    ; 06aa0: global_atomic_inc_u32 v3, v3, v4, s[52:53] offset:4 scale_offset th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc00000    ; 06aac: s_wait_loadcnt 0x0
    dd 0x7c940602    ; 06ab0: v_cmp_eq_u32_e32 vcc_lo, s2, v3
    dd 0xbfc50000    ; 06ab4: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 06ab8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010003, 0x01a90280    ; 06abc: v_cndmask_b32_e64 v3, 0, 1, vcc_lo
    dd 0xbf880f9f    ; 06ac4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000302    ; 06ac8: ds_store_b32 v2, v3
    dd 0x8c7e017e    ; 06ad0: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 06ad4: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 06ad8: s_barrier_signal -1
    dd 0xbf88ff83    ; 06adc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0402ff, 0x0004b400    ; 06ae0: v_mov_b32_e32 v2, 0x4b400
    dd 0xbf94ffff    ; 06ae8: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 06aec: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x02000002    ; 06af0: ds_load_b32 v2, v2
    dd 0xbfc60000    ; 06af8: s_wait_dscnt 0x0
    dd 0x7c940480    ; 06afc: v_cmp_eq_u32_e32 vcc_lo, 0, v2
    dd 0xbfa419e7    ; 06b00: s_cbranch_vccnz 6631
    dd 0xbfc00000    ; 06b04: s_wait_loadcnt 0x0
    dd 0xbfc10000    ; 06b08: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 06b0c: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 06b18: s_wait_loadcnt 0x0
    dd 0xbf06ff3d, 0x00000080    ; 06b1c: s_cmp_eq_u32 s61, 0x80
    dd 0x980180c1    ; 06b24: s_cselect_b32 s1, -1, 0
    dd 0xbf06833e    ; 06b28: s_cmp_eq_u32 s62, 3
    dd 0x980280c1    ; 06b2c: s_cselect_b32 s2, -1, 0
    dd 0xbf870499    ; 06b30: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b010201    ; 06b34: s_and_b32 s1, s1, s2
    dd 0x8f1a012b    ; 06b38: s_nor_b32 s26, s43, s1
    dd 0xbf870009    ; 06b3c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a1a7e    ; 06b40: s_and_b32 vcc_lo, exec_lo, s26
    dd 0xbfa411eb    ; 06b44: s_cbranch_vccnz 4587
    dd 0xcf452082, 0x00010088, 0x34543335    ; 06b48: v_dual_lshlrev_b32 v53, 2, v1 :: v_dual_bitop2_b32 v52, 8, v51 bitop3:0x54
    dd 0x8b6a2a7e    ; 06b54: s_and_b32 vcc_lo, exec_lo, s42
    dd 0xbfa414f0    ; 06b58: s_cbranch_vccnz 5360
    dd 0xbe8900c1    ; 06b5c: s_mov_b32 s9, -1
    dd 0xbe980080    ; 06b60: s_mov_b32 s24, 0
    dd 0x8b6a097e    ; 06b64: s_and_b32 vcc_lo, exec_lo, s9
    dd 0xbfa30a7a    ; 06b68: s_cbranch_vccz 2682
    dd 0xbe99007e    ; 06b6c: s_mov_b32 s25, exec_lo
    dd 0x7d88664b    ; 06b70: v_cmpx_gt_i32_e32 s75, v51
    dd 0xbfa50a76    ; 06b74: s_cbranch_execz 2678
    dd 0xbf88ff83    ; 06b78: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x03026a82    ; 06b7c: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v53
    dd 0xd4440001, 0x0202684b    ; 06b84: v_cmp_gt_i32_e64 s1, s75, v52
    dd 0x3a6c6ac0    ; 06b8c: v_xor_b32_e32 v54, 64, v53
    dd 0xbf882f9f    ; 06b90: s_wait_alu depctr_va_vdst(2)
    dd 0xee05c030, 0x00000022, 0x00040002    ; 06b94: global_load_b128 v[34:37], v2, s[48:49] offset:1024
    dd 0x50080432    ; 06ba0: v_add_nc_u64_e32 v[4:5], s[50:51], v[2:3]
    dd 0xbf850001    ; 06ba4: s_clause 0x1
    dd 0xee05c030, 0x0000001c, 0x00020002    ; 06ba8: global_load_b128 v[28:31], v2, s[48:49] offset:512
    dd 0xee05c030, 0x00000038, 0x00000002    ; 06bb4: global_load_b128 v[56:59], v2, s[48:49]
    dd 0xbfc50000    ; 06bc0: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 06bc4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010002, 0x00066880    ; 06bc8: v_cndmask_b32_e64 v2, 0, v52, s1
    dd 0xd6fb001a, 0x0411ff0c, 0x00000600    ; 06bd0: v_mad_nc_i64_i32 v[26:27], v12, 0x600, v[4:5]
    dd 0xbf870092    ; 06bdc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a040442    ; 06be0: v_add_nc_u32_e32 v2, s66, v2
    dd 0xd6fb0020, 0x0411ff02, 0x00000600    ; 06be4: v_mad_nc_i64_i32 v[32:33], v2, 0x600, v[4:5]
    dd 0xbf882f9f    ; 06bf0: s_wait_alu depctr_va_vdst(2)
    dd 0xbf850002    ; 06bf4: s_clause 0x2
    dd 0xee05c07c, 0x00000016, 0x0004001a    ; 06bf8: global_load_b128 v[22:25], v[26:27], off offset:1024
    dd 0xee05c07c, 0x00000012, 0x0002001a    ; 06c04: global_load_b128 v[18:21], v[26:27], off offset:512
    dd 0xee05c07c, 0x0000000e, 0x0000001a    ; 06c10: global_load_b128 v[14:17], v[26:27], off
    dd 0xbf880f9f    ; 06c1c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 06c20: s_clause 0x2
    dd 0xee05c07c, 0x00000002, 0x00000020    ; 06c24: global_load_b128 v[2:5], v[32:33], off
    dd 0xee05c07c, 0x00000006, 0x00020020    ; 06c30: global_load_b128 v[6:9], v[32:33], off offset:512
    dd 0xee05c07c, 0x0000000a, 0x00040020    ; 06c3c: global_load_b128 v[10:13], v[32:33], off offset:1024
    dd 0xbfc00005    ; 06c48: s_wait_loadcnt 0x5
    dd 0xcc294026, 0x1a024918    ; 06c4c: v_pk_add_f32 v[38:39], v[24:25], v[36:37]
    dd 0xbfc00004    ; 06c54: s_wait_loadcnt 0x4
    dd 0xcc29402e, 0x1a023d14    ; 06c58: v_pk_add_f32 v[46:47], v[20:21], v[30:31]
    dd 0xbfc00003    ; 06c60: s_wait_loadcnt 0x3
    dd 0xcc29402a, 0x1a027510    ; 06c64: v_pk_add_f32 v[42:43], v[16:17], v[58:59]
    dd 0xcc294030, 0x1a023912    ; 06c6c: v_pk_add_f32 v[48:49], v[18:19], v[28:29]
    dd 0xcc29402c, 0x1a02710e    ; 06c74: v_pk_add_f32 v[44:45], v[14:15], v[56:57]
    dd 0xcc294028, 0x1a024516    ; 06c7c: v_pk_add_f32 v[40:41], v[22:23], v[34:35]
    dd 0xbfc00002    ; 06c84: s_wait_loadcnt 0x2
    dd 0xbfc50003    ; 06c88: s_wait_xcnt 0x3
    dd 0xbf88ff8f    ; 06c8c: s_wait_alu depctr_vm_vsrc(3)
    dd 0xcc29401a, 0x1a027504    ; 06c90: v_pk_add_f32 v[26:27], v[4:5], v[58:59]
    dd 0xbfc00001    ; 06c98: s_wait_loadcnt 0x1
    dd 0xbfc50000    ; 06c9c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 06ca0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc294020, 0x1a023d08    ; 06ca4: v_pk_add_f32 v[32:33], v[8:9], v[30:31]
    dd 0xcc29401e, 0x1a023906    ; 06cac: v_pk_add_f32 v[30:31], v[6:7], v[28:29]
    dd 0xcc29401c, 0x1a027102    ; 06cb4: v_pk_add_f32 v[28:29], v[2:3], v[56:57]
    dd 0xbfc00000    ; 06cbc: s_wait_loadcnt 0x0
    dd 0xcc294024, 0x1a02490c    ; 06cc0: v_pk_add_f32 v[36:37], v[12:13], v[36:37]
    dd 0xcc294022, 0x1a02450a    ; 06cc8: v_pk_add_f32 v[34:35], v[10:11], v[34:35]
    dd 0xd62a0037, 0x04aa5b2c    ; 06cd0: v_max3_num_f32 v55, v44, v45, v42
    dd 0xd62a0038, 0x04ba6330    ; 06cd8: v_max3_num_f32 v56, v48, v49, v46
    dd 0xd62a0039, 0x049a5328    ; 06ce0: v_max3_num_f32 v57, v40, v41, v38
    dd 0xd62a003a, 0x046a3b1c    ; 06ce8: v_max3_num_f32 v58, v28, v29, v26
    dd 0xd62a003b, 0x04823f1e    ; 06cf0: v_max3_num_f32 v59, v30, v31, v32
    dd 0xd62a003c, 0x04924722    ; 06cf8: v_max3_num_f32 v60, v34, v35, v36
    dd 0xd62a0037, 0x04e25737    ; 06d00: v_max3_num_f32 v55, v55, v43, v56
    dd 0xbf870113    ; 06d08: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0038, 0x04ee373a    ; 06d0c: v_max3_num_f32 v56, v58, v27, v59
    dd 0xd62a0037, 0x04e65f37    ; 06d14: v_max3_num_f32 v55, v55, v47, v57
    dd 0xbf870092    ; 06d1c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0038, 0x04f24338    ; 06d20: v_max3_num_f32 v56, v56, v33, v60
    dd 0xcf28a137, 0x00270138, 0x3700253b    ; 06d28: v_dual_max_num_f32 v59, v55, v39 :: v_dual_max_num_f32 v55, v56, v37
    dd 0xbf870111    ; 06d34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7002fa, 0xff01613b    ; 06d38: v_mov_b32_dpp v56, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7e7202fa, 0xff016137    ; 06d40: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870112    ; 06d48: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c70713b    ; 06d4c: v_max_num_f32_e32 v56, v59, v56
    dd 0x2c727337    ; 06d50: v_max_num_f32_e32 v57, v55, v57
    dd 0xbf870112    ; 06d54: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016238    ; 06d58: v_mov_b32_dpp v58, v56 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e7802fa, 0xff016239    ; 06d60: v_mov_b32_dpp v60, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 06d68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca947538, 0x38387939    ; 06d6c: v_dual_max_num_f32 v56, v56, v58 :: v_dual_max_num_f32 v57, v57, v60
    dd 0x7e7402fa, 0xff016438    ; 06d74: v_mov_b32_dpp v58, v56 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 06d7c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff016439    ; 06d80: v_mov_b32_dpp v60, v57 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca947538, 0x38387939    ; 06d88: v_dual_max_num_f32 v56, v56, v58 :: v_dual_max_num_f32 v57, v57, v60
    dd 0xbf870111    ; 06d90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016838    ; 06d94: v_mov_b32_dpp v58, v56 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7802fa, 0xff016839    ; 06d9c: v_mov_b32_dpp v60, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 06da4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca947538, 0x38387939    ; 06da8: v_dual_max_num_f32 v56, v56, v58 :: v_dual_max_num_f32 v57, v57, v60
    dd 0xbf880f9f    ; 06db0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003836    ; 06db4: ds_bpermute_b32 v60, v54, v56
    dd 0xdacc0000, 0x3a003936    ; 06dbc: ds_bpermute_b32 v58, v54, v57
    dd 0xbfc60001    ; 06dc4: s_wait_dscnt 0x1
    dd 0xbf88ff87    ; 06dc8: s_wait_alu depctr_vm_vsrc(1)
    dd 0x2c707938    ; 06dcc: v_max_num_f32_e32 v56, v56, v60
    dd 0xbf870001    ; 06dd0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x0202713b    ; 06dd4: v_cmp_eq_f32_e64 s13, v59, v56
    dd 0xd412000c, 0x02027127    ; 06ddc: v_cmp_eq_f32_e64 s12, v39, v56
    dd 0xd412000b, 0x02027126    ; 06de4: v_cmp_eq_f32_e64 s11, v38, v56
    dd 0xd412000a, 0x02027129    ; 06dec: v_cmp_eq_f32_e64 s10, v41, v56
    dd 0xd4120009, 0x02027128    ; 06df4: v_cmp_eq_f32_e64 s9, v40, v56
    dd 0xd4120008, 0x0202712f    ; 06dfc: v_cmp_eq_f32_e64 s8, v47, v56
    dd 0xd4120007, 0x0202712e    ; 06e04: v_cmp_eq_f32_e64 s7, v46, v56
    dd 0xd4120006, 0x02027131    ; 06e0c: v_cmp_eq_f32_e64 s6, v49, v56
    dd 0xd4120005, 0x02027130    ; 06e14: v_cmp_eq_f32_e64 s5, v48, v56
    dd 0xd4120004, 0x0202712b    ; 06e1c: v_cmp_eq_f32_e64 s4, v43, v56
    dd 0xd4120003, 0x0202712a    ; 06e24: v_cmp_eq_f32_e64 s3, v42, v56
    dd 0xd4120002, 0x0202712d    ; 06e2c: v_cmp_eq_f32_e64 s2, v45, v56
    dd 0x7c24712c    ; 06e34: v_cmp_eq_f32_e32 vcc_lo, v44, v56
    dd 0xd5010038, 0x00311680    ; 06e38: v_cndmask_b32_e64 v56, 0, 11, s12
    dd 0xbe8f080d    ; 06e40: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 06e44: s_cmp_lg_u32 s13, 0
    dd 0x981f800f    ; 06e48: s_cselect_b32 s31, s15, 0
    dd 0xbf8704a1    ; 06e4c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010038, 0x002d1538    ; 06e50: v_cndmask_b32_e64 v56, v56, 10, s11
    dd 0x810ec10d    ; 06e58: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 06e5c: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 06e60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00291338    ; 06e64: v_cndmask_b32_e64 v56, v56, 9, s10
    dd 0xd5010038, 0x00251138    ; 06e6c: v_cndmask_b32_e64 v56, v56, 8, s9
    dd 0xbf870091    ; 06e74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00210f38    ; 06e78: v_cndmask_b32_e64 v56, v56, 7, s8
    dd 0xd5010038, 0x001d0d38    ; 06e80: v_cndmask_b32_e64 v56, v56, 6, s7
    dd 0xbf870091    ; 06e88: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00190b38    ; 06e8c: v_cndmask_b32_e64 v56, v56, 5, s6
    dd 0xd5010038, 0x00150938    ; 06e94: v_cndmask_b32_e64 v56, v56, 4, s5
    dd 0xbf870091    ; 06e9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00110738    ; 06ea0: v_cndmask_b32_e64 v56, v56, 3, s4
    dd 0xd5010038, 0x000d0538    ; 06ea8: v_cndmask_b32_e64 v56, v56, 2, s3
    dd 0xbf870091    ; 06eb0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00090338    ; 06eb4: v_cndmask_b32_e64 v56, v56, 1, s2
    dd 0xd5010038, 0x01a90138    ; 06ebc: v_cndmask_b32_e64 v56, v56, 0, vcc_lo
    dd 0xbf870091    ; 06ec4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00380083, 0x3c40383b    ; 06ec8: v_dual_lshlrev_b32 v59, 5, v56 :: v_dual_bitop2_b32 v60, 3, v56 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 06ed4: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 06edc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 06ee0: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa218ef    ; 06ee8: s_cbranch_scc1 6383
    dd 0xbfc60000    ; 06eec: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 06ef0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf289139, 0x003a010e, 0x3a0c1939    ; 06ef4: v_dual_max_num_f32 v57, v57, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xd760001d, 0x02003f3b    ; 06f00: v_readlane_b32 s29, v59, s31
    dd 0xbf870192    ; 06f08: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd4120017, 0x02027337    ; 06f0c: v_cmp_eq_f32_e64 s23, v55, v57
    dd 0xd501003a, 0x002e313a    ; 06f14: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02027325    ; 06f1c: v_cmp_eq_f32_e64 s22, v37, v57
    dd 0xd412000b, 0x02027324    ; 06f24: v_cmp_eq_f32_e64 s11, v36, v57
    dd 0xd412000c, 0x02027323    ; 06f2c: v_cmp_eq_f32_e64 s12, v35, v57
    dd 0xd412000d, 0x02027322    ; 06f34: v_cmp_eq_f32_e64 s13, v34, v57
    dd 0xd412000e, 0x02027321    ; 06f3c: v_cmp_eq_f32_e64 s14, v33, v57
    dd 0xd412000f, 0x02027320    ; 06f44: v_cmp_eq_f32_e64 s15, v32, v57
    dd 0xd4120010, 0x0202731f    ; 06f4c: v_cmp_eq_f32_e64 s16, v31, v57
    dd 0xd4120011, 0x0202731e    ; 06f54: v_cmp_eq_f32_e64 s17, v30, v57
    dd 0xd4120012, 0x0202731b    ; 06f5c: v_cmp_eq_f32_e64 s18, v27, v57
    dd 0xd4120013, 0x0202731a    ; 06f64: v_cmp_eq_f32_e64 s19, v26, v57
    dd 0xd4120014, 0x0202731d    ; 06f6c: v_cmp_eq_f32_e64 s20, v29, v57
    dd 0xd4120015, 0x0202731c    ; 06f74: v_cmp_eq_f32_e64 s21, v28, v57
    dd 0xd5010039, 0x002a2f3a    ; 06f7c: v_cndmask_b32_e64 v57, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 06f84: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 06f8c: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 06f90: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 06f94: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00262d39    ; 06f98: v_cndmask_b32_e64 v57, v57, v22, s9
    dd 0xd501003a, 0x002d153a    ; 06fa0: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 06fa8: s_cselect_b32 s9, s10, 0
    dd 0x811bc117    ; 06fac: s_add_co_i32 s27, s23, -1
    dd 0xbf870112    ; 06fb0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00222b39    ; 06fb4: v_cndmask_b32_e64 v57, v57, v21, s8
    dd 0xd501003a, 0x0031133a    ; 06fbc: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b081b17    ; 06fc4: s_and_b32 s8, s23, s27
    dd 0xbf870112    ; 06fc8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001e2939    ; 06fcc: v_cndmask_b32_e64 v57, v57, v20, s7
    dd 0xd501003a, 0x0035113a    ; 06fd4: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 06fdc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001a2739    ; 06fe0: v_cndmask_b32_e64 v57, v57, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 06fe8: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 06ff0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00162539    ; 06ff4: v_cndmask_b32_e64 v57, v57, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 06ffc: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 07004: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00122339    ; 07008: v_cndmask_b32_e64 v57, v57, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 07010: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 07018: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000e2139    ; 0701c: v_cndmask_b32_e64 v57, v57, v16, s3
    dd 0xd501003a, 0x0045093a    ; 07024: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 0702c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000a1f39    ; 07030: v_cndmask_b32_e64 v57, v57, v15, s2
    dd 0xd501003a, 0x0049073a    ; 07038: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 07040: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02721d39    ; 07044: v_cndmask_b32_e32 v57, v57, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 07048: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 07050: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760001c, 0x02003f39    ; 07054: v_readlane_b32 s28, v57, s31
    dd 0xd5010039, 0x0051033a    ; 0705c: v_cndmask_b32_e64 v57, v58, 1, s20
    dd 0xbf870091    ; 07064: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010039, 0x00550139    ; 07068: v_cndmask_b32_e64 v57, v57, 0, s21
    dd 0xcf452085, 0x00390083, 0x3b40393a    ; 07070: v_dual_lshlrev_b32 v58, 5, v57 :: v_dual_bitop2_b32 v59, 3, v57 bitop3:0x40
    dd 0xbf870091    ; 0707c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 07080: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04d6753b    ; 07088: v_or3_b32 v58, v59, v58, v53
    dd 0xbfa218ac    ; 07090: s_cbranch_scc1 6316
    dd 0xd501003b, 0x005a1b02    ; 07094: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 0709c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760001e, 0x0200133a    ; 070a0: v_readlane_b32 s30, v58, s9
    dd 0xd501003a, 0x002e193b    ; 070a8: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 070b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 070b4: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 070bc: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 070c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 070c8: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 070d0: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 070d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 070dc: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 070e4: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 070ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 070f0: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 070f8: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 07100: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 07104: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 0710c: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 07114: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760001b, 0x0200133a    ; 07118: v_readlane_b32 s27, v58, s9
    dd 0xbe8d007e    ; 07120: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 07124: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 07128: s_cbranch_execz 71
    dd 0x7c9a7287    ; 0712c: v_cmp_ne_u32_e32 vcc_lo, 7, v57
    dd 0xd44d0002, 0x02027286    ; 07130: v_cmp_ne_u32_e64 s2, 6, v57
    dd 0xd44d0003, 0x02027285    ; 07138: v_cmp_ne_u32_e64 s3, 5, v57
    dd 0xd44d0004, 0x02027284    ; 07140: v_cmp_ne_u32_e64 s4, 4, v57
    dd 0xd44d0005, 0x02027283    ; 07148: v_cmp_ne_u32_e64 s5, 3, v57
    dd 0xd44d0006, 0x02027282    ; 07150: v_cmp_ne_u32_e64 s6, 2, v57
    dd 0xd44d0007, 0x02027281    ; 07158: v_cmp_ne_u32_e64 s7, 1, v57
    dd 0xd44d0008, 0x02027280    ; 07160: v_cmp_ne_u32_e64 s8, 0, v57
    dd 0xd44d0009, 0x0202728b    ; 07168: v_cmp_ne_u32_e64 s9, 11, v57
    dd 0xd44d000a, 0x0202728a    ; 07170: v_cmp_ne_u32_e64 s10, 10, v57
    dd 0xd44d000b, 0x02027289    ; 07178: v_cmp_ne_u32_e64 s11, 9, v57
    dd 0xd44d000c, 0x02027288    ; 07180: v_cmp_ne_u32_e64 s12, 8, v57
    dd 0x024242ff, 0xff800000    ; 07188: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 07190: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 0719c: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 071a8: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001b, 0x001636ff, 0xff800000    ; 071b4: v_cndmask_b32_e64 v27, 0xff800000, v27, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 071c0: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 071cc: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 071d8: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 071e4: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 071f0: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 071fc: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 07208: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0037, 0x046a3b1c    ; 07214: v_max3_num_f32 v55, v28, v29, v26
    dd 0xd62a0039, 0x04823f1e    ; 0721c: v_max3_num_f32 v57, v30, v31, v32
    dd 0xbf870113    ; 07224: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 07228: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0037, 0x04e63737    ; 07230: v_max3_num_f32 v55, v55, v27, v57
    dd 0xbf870091    ; 07238: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0037, 0x04ea4337    ; 0723c: v_max3_num_f32 v55, v55, v33, v58
    dd 0x2c6e4b37    ; 07244: v_max_num_f32_e32 v55, v55, v37
    dd 0x8c7e0d7e    ; 07248: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 0724c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e7202fa, 0xff016137    ; 07250: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c94021f    ; 07258: v_cmp_eq_u32_e32 vcc_lo, s31, v1
    dd 0xd44d0002, 0x02027080    ; 0725c: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xd44d0003, 0x02027081    ; 07264: v_cmp_ne_u32_e64 s3, 1, v56
    dd 0xd44d0004, 0x02027082    ; 0726c: v_cmp_ne_u32_e64 s4, 2, v56
    dd 0xd44d0005, 0x02027083    ; 07274: v_cmp_ne_u32_e64 s5, 3, v56
    dd 0xd44d0006, 0x02027084    ; 0727c: v_cmp_ne_u32_e64 s6, 4, v56
    dd 0xd44d0007, 0x02027085    ; 07284: v_cmp_ne_u32_e64 s7, 5, v56
    dd 0xd44d0008, 0x02027086    ; 0728c: v_cmp_ne_u32_e64 s8, 6, v56
    dd 0xd44d0009, 0x02027087    ; 07294: v_cmp_ne_u32_e64 s9, 7, v56
    dd 0xd44d000a, 0x02027088    ; 0729c: v_cmp_ne_u32_e64 s10, 8, v56
    dd 0xd44d000b, 0x02027089    ; 072a4: v_cmp_ne_u32_e64 s11, 9, v56
    dd 0xd44d000c, 0x0202708a    ; 072ac: v_cmp_ne_u32_e64 s12, 10, v56
    dd 0xd44d000d, 0x0202708b    ; 072b4: v_cmp_ne_u32_e64 s13, 11, v56
    dd 0xd5010038, 0x000a58ff, 0xff800000    ; 072bc: v_cndmask_b32_e64 v56, 0xff800000, v44, s2
    dd 0xd501003a, 0x000e5aff, 0xff800000    ; 072c8: v_cndmask_b32_e64 v58, 0xff800000, v45, s3
    dd 0xd501003b, 0x001254ff, 0xff800000    ; 072d4: v_cndmask_b32_e64 v59, 0xff800000, v42, s4
    dd 0xd501003c, 0x001656ff, 0xff800000    ; 072e0: v_cndmask_b32_e64 v60, 0xff800000, v43, s5
    dd 0xd501003d, 0x001a60ff, 0xff800000    ; 072ec: v_cndmask_b32_e64 v61, 0xff800000, v48, s6
    dd 0xd501003e, 0x001e62ff, 0xff800000    ; 072f8: v_cndmask_b32_e64 v62, 0xff800000, v49, s7
    dd 0xd501003f, 0x00225cff, 0xff800000    ; 07304: v_cndmask_b32_e64 v63, 0xff800000, v46, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 07310: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a50ff, 0xff800000    ; 0731c: v_cndmask_b32_e64 v65, 0xff800000, v40, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 07328: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x00324cff, 0xff800000    ; 07334: v_cndmask_b32_e64 v67, 0xff800000, v38, s12
    dd 0xbe8200ff, 0xff800000    ; 07340: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 07348: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d270137, 0x39003944    ; 0734c: v_dual_cndmask_b32 v68, s2, v39, s13 :: v_dual_max_num_f32 v57, v55, v57
    dd 0xca52812f, 0x2f2e7f2e    ; 07358: v_dual_cndmask_b32 v47, v47, v64 :: v_dual_cndmask_b32 v46, v46, v63
    dd 0xca527d31, 0x31307b30    ; 07360: v_dual_cndmask_b32 v49, v49, v62 :: v_dual_cndmask_b32 v48, v48, v61
    dd 0x7e7a02fa, 0xff016239    ; 07368: v_mov_b32_dpp v61, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca52792b, 0x2b2a772a    ; 07370: v_dual_cndmask_b32 v43, v43, v60 :: v_dual_cndmask_b32 v42, v42, v59
    dd 0xca52752d, 0x2d2c712c    ; 07378: v_dual_cndmask_b32 v45, v45, v58 :: v_dual_cndmask_b32 v44, v44, v56
    dd 0xca528927, 0x27268726    ; 07380: v_dual_cndmask_b32 v39, v39, v68 :: v_dual_cndmask_b32 v38, v38, v67
    dd 0xca528529, 0x29288328    ; 07388: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v40, v40, v65
    dd 0xbf870233    ; 07390: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0038, 0x04aa5b2c    ; 07394: v_max3_num_f32 v56, v44, v45, v42
    dd 0xd62a003a, 0x04ba6330    ; 0739c: v_max3_num_f32 v58, v48, v49, v46
    dd 0x2c727b39    ; 073a4: v_max_num_f32_e32 v57, v57, v61
    dd 0xd62a003b, 0x049a5328    ; 073a8: v_max3_num_f32 v59, v40, v41, v38
    dd 0xbf870193    ; 073b0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0038, 0x04ea5738    ; 073b4: v_max3_num_f32 v56, v56, v43, v58
    dd 0x7e7402fa, 0xff016439    ; 073bc: v_mov_b32_dpp v58, v57 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 073c4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0038, 0x04ee5f38    ; 073c8: v_max3_num_f32 v56, v56, v47, v59
    dd 0xca947539, 0x39384f38    ; 073d0: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v56, v56, v39
    dd 0xbf870111    ; 073d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016839    ; 073dc: v_mov_b32_dpp v58, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7602fa, 0xff016138    ; 073e4: v_mov_b32_dpp v59, v56 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 073ec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcf28a139, 0x003a0138, 0x3b003b39    ; 073f0: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v59, v56, v59
    dd 0xbf880f9f    ; 073fc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003936    ; 07400: ds_bpermute_b32 v58, v54, v57
    dd 0x7e7802fa, 0xff01623b    ; 07408: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 07410: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 07414: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01643b    ; 07418: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 07420: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 07424: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01683b    ; 07428: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 07430: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 07434: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 07438: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 07440: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 07444: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c76793b    ; 07448: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870001    ; 0744c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027738    ; 07450: v_cmp_eq_f32_e64 s13, v56, v59
    dd 0xd412000c, 0x02027727    ; 07458: v_cmp_eq_f32_e64 s12, v39, v59
    dd 0xd412000b, 0x02027726    ; 07460: v_cmp_eq_f32_e64 s11, v38, v59
    dd 0xd412000a, 0x02027729    ; 07468: v_cmp_eq_f32_e64 s10, v41, v59
    dd 0xd4120009, 0x02027728    ; 07470: v_cmp_eq_f32_e64 s9, v40, v59
    dd 0xd4120008, 0x0202772f    ; 07478: v_cmp_eq_f32_e64 s8, v47, v59
    dd 0xd4120007, 0x0202772e    ; 07480: v_cmp_eq_f32_e64 s7, v46, v59
    dd 0xd4120006, 0x02027731    ; 07488: v_cmp_eq_f32_e64 s6, v49, v59
    dd 0xd4120005, 0x02027730    ; 07490: v_cmp_eq_f32_e64 s5, v48, v59
    dd 0xd4120004, 0x0202772b    ; 07498: v_cmp_eq_f32_e64 s4, v43, v59
    dd 0xd4120003, 0x0202772a    ; 074a0: v_cmp_eq_f32_e64 s3, v42, v59
    dd 0xd4120002, 0x0202772d    ; 074a8: v_cmp_eq_f32_e64 s2, v45, v59
    dd 0x7c24772c    ; 074b0: v_cmp_eq_f32_e32 vcc_lo, v44, v59
    dd 0xd5010038, 0x00311680    ; 074b4: v_cndmask_b32_e64 v56, 0, 11, s12
    dd 0xbe8f080d    ; 074bc: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 074c0: s_cmp_lg_u32 s13, 0
    dd 0x9825800f    ; 074c4: s_cselect_b32 s37, s15, 0
    dd 0xbf8704a1    ; 074c8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010038, 0x002d1538    ; 074cc: v_cndmask_b32_e64 v56, v56, 10, s11
    dd 0x810ec10d    ; 074d4: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 074d8: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 074dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00291338    ; 074e0: v_cndmask_b32_e64 v56, v56, 9, s10
    dd 0xd5010038, 0x00251138    ; 074e8: v_cndmask_b32_e64 v56, v56, 8, s9
    dd 0xbf870091    ; 074f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00210f38    ; 074f4: v_cndmask_b32_e64 v56, v56, 7, s8
    dd 0xd5010038, 0x001d0d38    ; 074fc: v_cndmask_b32_e64 v56, v56, 6, s7
    dd 0xbf870091    ; 07504: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00190b38    ; 07508: v_cndmask_b32_e64 v56, v56, 5, s6
    dd 0xd5010038, 0x00150938    ; 07510: v_cndmask_b32_e64 v56, v56, 4, s5
    dd 0xbf870091    ; 07518: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00110738    ; 0751c: v_cndmask_b32_e64 v56, v56, 3, s4
    dd 0xd5010038, 0x000d0538    ; 07524: v_cndmask_b32_e64 v56, v56, 2, s3
    dd 0xbf870091    ; 0752c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00090338    ; 07530: v_cndmask_b32_e64 v56, v56, 1, s2
    dd 0xd5010038, 0x01a90138    ; 07538: v_cndmask_b32_e64 v56, v56, 0, vcc_lo
    dd 0xbf870091    ; 07540: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00380083, 0x3c40383b    ; 07544: v_dual_lshlrev_b32 v59, 5, v56 :: v_dual_bitop2_b32 v60, 3, v56 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 07550: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 07558: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 0755c: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa2179c    ; 07564: s_cbranch_scc1 6044
    dd 0xcf289139, 0x003a010e, 0x3a0c1939    ; 07568: v_dual_max_num_f32 v57, v57, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xbf870112    ; 07574: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600023, 0x02004b3b    ; 07578: v_readlane_b32 s35, v59, s37
    dd 0xd4120017, 0x02027337    ; 07580: v_cmp_eq_f32_e64 s23, v55, v57
    dd 0xbf870003    ; 07588: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003a, 0x002e313a    ; 0758c: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02027325    ; 07594: v_cmp_eq_f32_e64 s22, v37, v57
    dd 0xd412000b, 0x02027324    ; 0759c: v_cmp_eq_f32_e64 s11, v36, v57
    dd 0xd412000c, 0x02027323    ; 075a4: v_cmp_eq_f32_e64 s12, v35, v57
    dd 0xd412000d, 0x02027322    ; 075ac: v_cmp_eq_f32_e64 s13, v34, v57
    dd 0xd412000e, 0x02027321    ; 075b4: v_cmp_eq_f32_e64 s14, v33, v57
    dd 0xd412000f, 0x02027320    ; 075bc: v_cmp_eq_f32_e64 s15, v32, v57
    dd 0xd4120010, 0x0202731f    ; 075c4: v_cmp_eq_f32_e64 s16, v31, v57
    dd 0xd4120011, 0x0202731e    ; 075cc: v_cmp_eq_f32_e64 s17, v30, v57
    dd 0xd4120012, 0x0202731b    ; 075d4: v_cmp_eq_f32_e64 s18, v27, v57
    dd 0xd4120013, 0x0202731a    ; 075dc: v_cmp_eq_f32_e64 s19, v26, v57
    dd 0xd4120014, 0x0202731d    ; 075e4: v_cmp_eq_f32_e64 s20, v29, v57
    dd 0xd4120015, 0x0202731c    ; 075ec: v_cmp_eq_f32_e64 s21, v28, v57
    dd 0xd5010039, 0x002a2f3a    ; 075f4: v_cndmask_b32_e64 v57, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 075fc: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 07604: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 07608: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 0760c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00262d39    ; 07610: v_cndmask_b32_e64 v57, v57, v22, s9
    dd 0xd501003a, 0x002d153a    ; 07618: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 07620: s_cselect_b32 s9, s10, 0
    dd 0x811fc117    ; 07624: s_add_co_i32 s31, s23, -1
    dd 0xbf870112    ; 07628: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00222b39    ; 0762c: v_cndmask_b32_e64 v57, v57, v21, s8
    dd 0xd501003a, 0x0031133a    ; 07634: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b081f17    ; 0763c: s_and_b32 s8, s23, s31
    dd 0xbf870112    ; 07640: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001e2939    ; 07644: v_cndmask_b32_e64 v57, v57, v20, s7
    dd 0xd501003a, 0x0035113a    ; 0764c: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 07654: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001a2739    ; 07658: v_cndmask_b32_e64 v57, v57, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 07660: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 07668: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00162539    ; 0766c: v_cndmask_b32_e64 v57, v57, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 07674: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 0767c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00122339    ; 07680: v_cndmask_b32_e64 v57, v57, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 07688: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 07690: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000e2139    ; 07694: v_cndmask_b32_e64 v57, v57, v16, s3
    dd 0xd501003a, 0x0045093a    ; 0769c: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 076a4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000a1f39    ; 076a8: v_cndmask_b32_e64 v57, v57, v15, s2
    dd 0xd501003a, 0x0049073a    ; 076b0: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 076b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02721d39    ; 076bc: v_cndmask_b32_e32 v57, v57, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 076c0: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 076c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600022, 0x02004b39    ; 076cc: v_readlane_b32 s34, v57, s37
    dd 0xd5010039, 0x0051033a    ; 076d4: v_cndmask_b32_e64 v57, v58, 1, s20
    dd 0xbf870091    ; 076dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010039, 0x00550139    ; 076e0: v_cndmask_b32_e64 v57, v57, 0, s21
    dd 0xcf452085, 0x00390083, 0x3b40393a    ; 076e8: v_dual_lshlrev_b32 v58, 5, v57 :: v_dual_bitop2_b32 v59, 3, v57 bitop3:0x40
    dd 0xbf870091    ; 076f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 076f8: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04d6753b    ; 07700: v_or3_b32 v58, v59, v58, v53
    dd 0xbfa2175a    ; 07708: s_cbranch_scc1 5978
    dd 0xd501003b, 0x005a1b02    ; 0770c: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 07714: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600024, 0x0200133a    ; 07718: v_readlane_b32 s36, v58, s9
    dd 0xd501003a, 0x002e193b    ; 07720: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 07728: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 0772c: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 07734: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 0773c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 07740: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 07748: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 07750: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 07754: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 0775c: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 07764: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 07768: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 07770: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 07778: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 0777c: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 07784: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 0778c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760001f, 0x0200133a    ; 07790: v_readlane_b32 s31, v58, s9
    dd 0xbe8d007e    ; 07798: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 0779c: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 077a0: s_cbranch_execz 71
    dd 0x7c9a7287    ; 077a4: v_cmp_ne_u32_e32 vcc_lo, 7, v57
    dd 0xd44d0002, 0x02027286    ; 077a8: v_cmp_ne_u32_e64 s2, 6, v57
    dd 0xd44d0003, 0x02027285    ; 077b0: v_cmp_ne_u32_e64 s3, 5, v57
    dd 0xd44d0004, 0x02027284    ; 077b8: v_cmp_ne_u32_e64 s4, 4, v57
    dd 0xd44d0005, 0x02027283    ; 077c0: v_cmp_ne_u32_e64 s5, 3, v57
    dd 0xd44d0006, 0x02027282    ; 077c8: v_cmp_ne_u32_e64 s6, 2, v57
    dd 0xd44d0007, 0x02027281    ; 077d0: v_cmp_ne_u32_e64 s7, 1, v57
    dd 0xd44d0008, 0x02027280    ; 077d8: v_cmp_ne_u32_e64 s8, 0, v57
    dd 0xd44d0009, 0x0202728b    ; 077e0: v_cmp_ne_u32_e64 s9, 11, v57
    dd 0xd44d000a, 0x0202728a    ; 077e8: v_cmp_ne_u32_e64 s10, 10, v57
    dd 0xd44d000b, 0x02027289    ; 077f0: v_cmp_ne_u32_e64 s11, 9, v57
    dd 0xd44d000c, 0x02027288    ; 077f8: v_cmp_ne_u32_e64 s12, 8, v57
    dd 0x024242ff, 0xff800000    ; 07800: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 07808: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 07814: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 07820: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001b, 0x001636ff, 0xff800000    ; 0782c: v_cndmask_b32_e64 v27, 0xff800000, v27, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 07838: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 07844: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 07850: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 0785c: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 07868: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 07874: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 07880: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0037, 0x046a3b1c    ; 0788c: v_max3_num_f32 v55, v28, v29, v26
    dd 0xd62a0039, 0x04823f1e    ; 07894: v_max3_num_f32 v57, v30, v31, v32
    dd 0xbf870113    ; 0789c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 078a0: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0037, 0x04e63737    ; 078a8: v_max3_num_f32 v55, v55, v27, v57
    dd 0xbf870091    ; 078b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0037, 0x04ea4337    ; 078b4: v_max3_num_f32 v55, v55, v33, v58
    dd 0x2c6e4b37    ; 078bc: v_max_num_f32_e32 v55, v55, v37
    dd 0x8c7e0d7e    ; 078c0: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 078c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e7202fa, 0xff016137    ; 078c8: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940225    ; 078d0: v_cmp_eq_u32_e32 vcc_lo, s37, v1
    dd 0xd44d0002, 0x02027080    ; 078d4: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xd44d0003, 0x02027081    ; 078dc: v_cmp_ne_u32_e64 s3, 1, v56
    dd 0xd44d0004, 0x02027082    ; 078e4: v_cmp_ne_u32_e64 s4, 2, v56
    dd 0xd44d0005, 0x02027083    ; 078ec: v_cmp_ne_u32_e64 s5, 3, v56
    dd 0xd44d0006, 0x02027084    ; 078f4: v_cmp_ne_u32_e64 s6, 4, v56
    dd 0xd44d0007, 0x02027085    ; 078fc: v_cmp_ne_u32_e64 s7, 5, v56
    dd 0xd44d0008, 0x02027086    ; 07904: v_cmp_ne_u32_e64 s8, 6, v56
    dd 0xd44d0009, 0x02027087    ; 0790c: v_cmp_ne_u32_e64 s9, 7, v56
    dd 0xd44d000a, 0x02027088    ; 07914: v_cmp_ne_u32_e64 s10, 8, v56
    dd 0xd44d000b, 0x02027089    ; 0791c: v_cmp_ne_u32_e64 s11, 9, v56
    dd 0xd44d000c, 0x0202708a    ; 07924: v_cmp_ne_u32_e64 s12, 10, v56
    dd 0xd44d000d, 0x0202708b    ; 0792c: v_cmp_ne_u32_e64 s13, 11, v56
    dd 0xd5010038, 0x000a58ff, 0xff800000    ; 07934: v_cndmask_b32_e64 v56, 0xff800000, v44, s2
    dd 0xd501003a, 0x000e5aff, 0xff800000    ; 07940: v_cndmask_b32_e64 v58, 0xff800000, v45, s3
    dd 0xd501003b, 0x001254ff, 0xff800000    ; 0794c: v_cndmask_b32_e64 v59, 0xff800000, v42, s4
    dd 0xd501003c, 0x001656ff, 0xff800000    ; 07958: v_cndmask_b32_e64 v60, 0xff800000, v43, s5
    dd 0xd501003d, 0x001a60ff, 0xff800000    ; 07964: v_cndmask_b32_e64 v61, 0xff800000, v48, s6
    dd 0xd501003e, 0x001e62ff, 0xff800000    ; 07970: v_cndmask_b32_e64 v62, 0xff800000, v49, s7
    dd 0xd501003f, 0x00225cff, 0xff800000    ; 0797c: v_cndmask_b32_e64 v63, 0xff800000, v46, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 07988: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a50ff, 0xff800000    ; 07994: v_cndmask_b32_e64 v65, 0xff800000, v40, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 079a0: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x00324cff, 0xff800000    ; 079ac: v_cndmask_b32_e64 v67, 0xff800000, v38, s12
    dd 0xbe8200ff, 0xff800000    ; 079b8: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 079c0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d270137, 0x39003944    ; 079c4: v_dual_cndmask_b32 v68, s2, v39, s13 :: v_dual_max_num_f32 v57, v55, v57
    dd 0xca52812f, 0x2f2e7f2e    ; 079d0: v_dual_cndmask_b32 v47, v47, v64 :: v_dual_cndmask_b32 v46, v46, v63
    dd 0xca527d31, 0x31307b30    ; 079d8: v_dual_cndmask_b32 v49, v49, v62 :: v_dual_cndmask_b32 v48, v48, v61
    dd 0x7e7a02fa, 0xff016239    ; 079e0: v_mov_b32_dpp v61, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca52792b, 0x2b2a772a    ; 079e8: v_dual_cndmask_b32 v43, v43, v60 :: v_dual_cndmask_b32 v42, v42, v59
    dd 0xca52752d, 0x2d2c712c    ; 079f0: v_dual_cndmask_b32 v45, v45, v58 :: v_dual_cndmask_b32 v44, v44, v56
    dd 0xca528927, 0x27268726    ; 079f8: v_dual_cndmask_b32 v39, v39, v68 :: v_dual_cndmask_b32 v38, v38, v67
    dd 0xca528529, 0x29288328    ; 07a00: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v40, v40, v65
    dd 0xbf870233    ; 07a08: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0038, 0x04aa5b2c    ; 07a0c: v_max3_num_f32 v56, v44, v45, v42
    dd 0xd62a003a, 0x04ba6330    ; 07a14: v_max3_num_f32 v58, v48, v49, v46
    dd 0x2c727b39    ; 07a1c: v_max_num_f32_e32 v57, v57, v61
    dd 0xd62a003b, 0x049a5328    ; 07a20: v_max3_num_f32 v59, v40, v41, v38
    dd 0xbf870193    ; 07a28: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0038, 0x04ea5738    ; 07a2c: v_max3_num_f32 v56, v56, v43, v58
    dd 0x7e7402fa, 0xff016439    ; 07a34: v_mov_b32_dpp v58, v57 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 07a3c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0038, 0x04ee5f38    ; 07a40: v_max3_num_f32 v56, v56, v47, v59
    dd 0xca947539, 0x39384f38    ; 07a48: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v56, v56, v39
    dd 0xbf870111    ; 07a50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e7402fa, 0xff016839    ; 07a54: v_mov_b32_dpp v58, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7602fa, 0xff016138    ; 07a5c: v_mov_b32_dpp v59, v56 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 07a64: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcf28a139, 0x003a0138, 0x3b003b39    ; 07a68: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v59, v56, v59
    dd 0xbf880f9f    ; 07a74: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003936    ; 07a78: ds_bpermute_b32 v58, v54, v57
    dd 0x7e7802fa, 0xff01623b    ; 07a80: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 07a88: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 07a8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01643b    ; 07a90: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 07a98: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 07a9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01683b    ; 07aa0: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 07aa8: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 07aac: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 07ab0: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 07ab8: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 07abc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c76793b    ; 07ac0: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870001    ; 07ac4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027738    ; 07ac8: v_cmp_eq_f32_e64 s13, v56, v59
    dd 0xd412000c, 0x02027727    ; 07ad0: v_cmp_eq_f32_e64 s12, v39, v59
    dd 0xd412000b, 0x02027726    ; 07ad8: v_cmp_eq_f32_e64 s11, v38, v59
    dd 0xd412000a, 0x02027729    ; 07ae0: v_cmp_eq_f32_e64 s10, v41, v59
    dd 0xd4120009, 0x02027728    ; 07ae8: v_cmp_eq_f32_e64 s9, v40, v59
    dd 0xd4120008, 0x0202772f    ; 07af0: v_cmp_eq_f32_e64 s8, v47, v59
    dd 0xd4120007, 0x0202772e    ; 07af8: v_cmp_eq_f32_e64 s7, v46, v59
    dd 0xd4120006, 0x02027731    ; 07b00: v_cmp_eq_f32_e64 s6, v49, v59
    dd 0xd4120005, 0x02027730    ; 07b08: v_cmp_eq_f32_e64 s5, v48, v59
    dd 0xd4120004, 0x0202772b    ; 07b10: v_cmp_eq_f32_e64 s4, v43, v59
    dd 0xd4120003, 0x0202772a    ; 07b18: v_cmp_eq_f32_e64 s3, v42, v59
    dd 0xd4120002, 0x0202772d    ; 07b20: v_cmp_eq_f32_e64 s2, v45, v59
    dd 0x7c24772c    ; 07b28: v_cmp_eq_f32_e32 vcc_lo, v44, v59
    dd 0xd5010038, 0x00311680    ; 07b2c: v_cndmask_b32_e64 v56, 0, 11, s12
    dd 0xbe8f080d    ; 07b34: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 07b38: s_cmp_lg_u32 s13, 0
    dd 0x9829800f    ; 07b3c: s_cselect_b32 s41, s15, 0
    dd 0xbf8704a1    ; 07b40: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010038, 0x002d1538    ; 07b44: v_cndmask_b32_e64 v56, v56, 10, s11
    dd 0x810ec10d    ; 07b4c: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 07b50: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 07b54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00291338    ; 07b58: v_cndmask_b32_e64 v56, v56, 9, s10
    dd 0xd5010038, 0x00251138    ; 07b60: v_cndmask_b32_e64 v56, v56, 8, s9
    dd 0xbf870091    ; 07b68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00210f38    ; 07b6c: v_cndmask_b32_e64 v56, v56, 7, s8
    dd 0xd5010038, 0x001d0d38    ; 07b74: v_cndmask_b32_e64 v56, v56, 6, s7
    dd 0xbf870091    ; 07b7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00190b38    ; 07b80: v_cndmask_b32_e64 v56, v56, 5, s6
    dd 0xd5010038, 0x00150938    ; 07b88: v_cndmask_b32_e64 v56, v56, 4, s5
    dd 0xbf870091    ; 07b90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00110738    ; 07b94: v_cndmask_b32_e64 v56, v56, 3, s4
    dd 0xd5010038, 0x000d0538    ; 07b9c: v_cndmask_b32_e64 v56, v56, 2, s3
    dd 0xbf870091    ; 07ba4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00090338    ; 07ba8: v_cndmask_b32_e64 v56, v56, 1, s2
    dd 0xd5010038, 0x01a90138    ; 07bb0: v_cndmask_b32_e64 v56, v56, 0, vcc_lo
    dd 0xbf870091    ; 07bb8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00380083, 0x3c40383b    ; 07bbc: v_dual_lshlrev_b32 v59, 5, v56 :: v_dual_bitop2_b32 v60, 3, v56 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 07bc8: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 07bd0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 07bd4: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa2164a    ; 07bdc: s_cbranch_scc1 5706
    dd 0xcf289139, 0x003a010e, 0x3a0c1939    ; 07be0: v_dual_max_num_f32 v57, v57, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xbf870112    ; 07bec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600026, 0x0200533b    ; 07bf0: v_readlane_b32 s38, v59, s41
    dd 0xd4120017, 0x02027337    ; 07bf8: v_cmp_eq_f32_e64 s23, v55, v57
    dd 0xbf870003    ; 07c00: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003a, 0x002e313a    ; 07c04: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02027325    ; 07c0c: v_cmp_eq_f32_e64 s22, v37, v57
    dd 0xd412000b, 0x02027324    ; 07c14: v_cmp_eq_f32_e64 s11, v36, v57
    dd 0xd412000c, 0x02027323    ; 07c1c: v_cmp_eq_f32_e64 s12, v35, v57
    dd 0xd412000d, 0x02027322    ; 07c24: v_cmp_eq_f32_e64 s13, v34, v57
    dd 0xd412000e, 0x02027321    ; 07c2c: v_cmp_eq_f32_e64 s14, v33, v57
    dd 0xd412000f, 0x02027320    ; 07c34: v_cmp_eq_f32_e64 s15, v32, v57
    dd 0xd4120010, 0x0202731f    ; 07c3c: v_cmp_eq_f32_e64 s16, v31, v57
    dd 0xd4120011, 0x0202731e    ; 07c44: v_cmp_eq_f32_e64 s17, v30, v57
    dd 0xd4120012, 0x0202731b    ; 07c4c: v_cmp_eq_f32_e64 s18, v27, v57
    dd 0xd4120013, 0x0202731a    ; 07c54: v_cmp_eq_f32_e64 s19, v26, v57
    dd 0xd4120014, 0x0202731d    ; 07c5c: v_cmp_eq_f32_e64 s20, v29, v57
    dd 0xd4120015, 0x0202731c    ; 07c64: v_cmp_eq_f32_e64 s21, v28, v57
    dd 0xd5010039, 0x002a2f3a    ; 07c6c: v_cndmask_b32_e64 v57, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 07c74: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 07c7c: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 07c80: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 07c84: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00262d39    ; 07c88: v_cndmask_b32_e64 v57, v57, v22, s9
    dd 0xd501003a, 0x002d153a    ; 07c90: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 07c98: s_cselect_b32 s9, s10, 0
    dd 0x8125c117    ; 07c9c: s_add_co_i32 s37, s23, -1
    dd 0xbf870112    ; 07ca0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00222b39    ; 07ca4: v_cndmask_b32_e64 v57, v57, v21, s8
    dd 0xd501003a, 0x0031133a    ; 07cac: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b082517    ; 07cb4: s_and_b32 s8, s23, s37
    dd 0xbf870112    ; 07cb8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001e2939    ; 07cbc: v_cndmask_b32_e64 v57, v57, v20, s7
    dd 0xd501003a, 0x0035113a    ; 07cc4: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 07ccc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001a2739    ; 07cd0: v_cndmask_b32_e64 v57, v57, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 07cd8: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 07ce0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00162539    ; 07ce4: v_cndmask_b32_e64 v57, v57, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 07cec: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 07cf4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00122339    ; 07cf8: v_cndmask_b32_e64 v57, v57, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 07d00: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 07d08: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000e2139    ; 07d0c: v_cndmask_b32_e64 v57, v57, v16, s3
    dd 0xd501003a, 0x0045093a    ; 07d14: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 07d1c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000a1f39    ; 07d20: v_cndmask_b32_e64 v57, v57, v15, s2
    dd 0xd501003a, 0x0049073a    ; 07d28: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 07d30: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02721d39    ; 07d34: v_cndmask_b32_e32 v57, v57, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 07d38: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 07d40: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600027, 0x02005339    ; 07d44: v_readlane_b32 s39, v57, s41
    dd 0xd5010039, 0x0051033a    ; 07d4c: v_cndmask_b32_e64 v57, v58, 1, s20
    dd 0xbf870091    ; 07d54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010039, 0x00550139    ; 07d58: v_cndmask_b32_e64 v57, v57, 0, s21
    dd 0xcf452085, 0x00390083, 0x3b40393a    ; 07d60: v_dual_lshlrev_b32 v58, 5, v57 :: v_dual_bitop2_b32 v59, 3, v57 bitop3:0x40
    dd 0xbf870091    ; 07d6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 07d70: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04d6753b    ; 07d78: v_or3_b32 v58, v59, v58, v53
    dd 0xbfa21608    ; 07d80: s_cbranch_scc1 5640
    dd 0xd501003b, 0x005a1b02    ; 07d84: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 07d8c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600028, 0x0200133a    ; 07d90: v_readlane_b32 s40, v58, s9
    dd 0xd501003a, 0x002e193b    ; 07d98: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 07da0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 07da4: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 07dac: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 07db4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 07db8: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 07dc0: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 07dc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 07dcc: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 07dd4: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 07ddc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 07de0: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 07de8: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 07df0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 07df4: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 07dfc: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 07e04: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600025, 0x0200133a    ; 07e08: v_readlane_b32 s37, v58, s9
    dd 0xbe8d007e    ; 07e10: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 07e14: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 07e18: s_cbranch_execz 71
    dd 0x7c9a7287    ; 07e1c: v_cmp_ne_u32_e32 vcc_lo, 7, v57
    dd 0xd44d0002, 0x02027286    ; 07e20: v_cmp_ne_u32_e64 s2, 6, v57
    dd 0xd44d0003, 0x02027285    ; 07e28: v_cmp_ne_u32_e64 s3, 5, v57
    dd 0xd44d0004, 0x02027284    ; 07e30: v_cmp_ne_u32_e64 s4, 4, v57
    dd 0xd44d0005, 0x02027283    ; 07e38: v_cmp_ne_u32_e64 s5, 3, v57
    dd 0xd44d0006, 0x02027282    ; 07e40: v_cmp_ne_u32_e64 s6, 2, v57
    dd 0xd44d0007, 0x02027281    ; 07e48: v_cmp_ne_u32_e64 s7, 1, v57
    dd 0xd44d0008, 0x02027280    ; 07e50: v_cmp_ne_u32_e64 s8, 0, v57
    dd 0xd44d0009, 0x0202728b    ; 07e58: v_cmp_ne_u32_e64 s9, 11, v57
    dd 0xd44d000a, 0x0202728a    ; 07e60: v_cmp_ne_u32_e64 s10, 10, v57
    dd 0xd44d000b, 0x02027289    ; 07e68: v_cmp_ne_u32_e64 s11, 9, v57
    dd 0xd44d000c, 0x02027288    ; 07e70: v_cmp_ne_u32_e64 s12, 8, v57
    dd 0x024242ff, 0xff800000    ; 07e78: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 07e80: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 07e8c: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 07e98: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001b, 0x001636ff, 0xff800000    ; 07ea4: v_cndmask_b32_e64 v27, 0xff800000, v27, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 07eb0: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 07ebc: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 07ec8: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 07ed4: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 07ee0: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 07eec: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 07ef8: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0037, 0x046a3b1c    ; 07f04: v_max3_num_f32 v55, v28, v29, v26
    dd 0xd62a0039, 0x04823f1e    ; 07f0c: v_max3_num_f32 v57, v30, v31, v32
    dd 0xbf870113    ; 07f14: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 07f18: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0037, 0x04e63737    ; 07f20: v_max3_num_f32 v55, v55, v27, v57
    dd 0xbf870091    ; 07f28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0037, 0x04ea4337    ; 07f2c: v_max3_num_f32 v55, v55, v33, v58
    dd 0x2c6e4b37    ; 07f34: v_max_num_f32_e32 v55, v55, v37
    dd 0x8c7e0d7e    ; 07f38: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 07f3c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e7202fa, 0xff016137    ; 07f40: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940229    ; 07f48: v_cmp_eq_u32_e32 vcc_lo, s41, v1
    dd 0xd44d0002, 0x02027080    ; 07f4c: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xd44d0003, 0x02027081    ; 07f54: v_cmp_ne_u32_e64 s3, 1, v56
    dd 0xd44d0004, 0x02027082    ; 07f5c: v_cmp_ne_u32_e64 s4, 2, v56
    dd 0xd44d0005, 0x02027083    ; 07f64: v_cmp_ne_u32_e64 s5, 3, v56
    dd 0xd44d0006, 0x02027084    ; 07f6c: v_cmp_ne_u32_e64 s6, 4, v56
    dd 0xd44d0007, 0x02027085    ; 07f74: v_cmp_ne_u32_e64 s7, 5, v56
    dd 0xd44d0008, 0x02027086    ; 07f7c: v_cmp_ne_u32_e64 s8, 6, v56
    dd 0xd44d0009, 0x02027087    ; 07f84: v_cmp_ne_u32_e64 s9, 7, v56
    dd 0xd44d000a, 0x02027088    ; 07f8c: v_cmp_ne_u32_e64 s10, 8, v56
    dd 0xd44d000b, 0x02027089    ; 07f94: v_cmp_ne_u32_e64 s11, 9, v56
    dd 0xd44d000c, 0x0202708a    ; 07f9c: v_cmp_ne_u32_e64 s12, 10, v56
    dd 0xd44d000d, 0x0202708b    ; 07fa4: v_cmp_ne_u32_e64 s13, 11, v56
    dd 0xd5010038, 0x000a58ff, 0xff800000    ; 07fac: v_cndmask_b32_e64 v56, 0xff800000, v44, s2
    dd 0xd501003a, 0x000e5aff, 0xff800000    ; 07fb8: v_cndmask_b32_e64 v58, 0xff800000, v45, s3
    dd 0xd501003b, 0x001254ff, 0xff800000    ; 07fc4: v_cndmask_b32_e64 v59, 0xff800000, v42, s4
    dd 0xd501003c, 0x001656ff, 0xff800000    ; 07fd0: v_cndmask_b32_e64 v60, 0xff800000, v43, s5
    dd 0xd501003d, 0x001a60ff, 0xff800000    ; 07fdc: v_cndmask_b32_e64 v61, 0xff800000, v48, s6
    dd 0xd501003e, 0x001e62ff, 0xff800000    ; 07fe8: v_cndmask_b32_e64 v62, 0xff800000, v49, s7
    dd 0xd501003f, 0x00225cff, 0xff800000    ; 07ff4: v_cndmask_b32_e64 v63, 0xff800000, v46, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 08000: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a50ff, 0xff800000    ; 0800c: v_cndmask_b32_e64 v65, 0xff800000, v40, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 08018: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x00324cff, 0xff800000    ; 08024: v_cndmask_b32_e64 v67, 0xff800000, v38, s12
    dd 0xbe8200ff, 0xff800000    ; 08030: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 08038: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d270137, 0x45003944    ; 0803c: v_dual_cndmask_b32 v68, s2, v39, s13 :: v_dual_max_num_f32 v69, v55, v57
    dd 0xca52812f, 0x2f2e7f2e    ; 08048: v_dual_cndmask_b32 v47, v47, v64 :: v_dual_cndmask_b32 v46, v46, v63
    dd 0xca527d31, 0x31307b30    ; 08050: v_dual_cndmask_b32 v49, v49, v62 :: v_dual_cndmask_b32 v48, v48, v61
    dd 0x7e7a02fa, 0xff016245    ; 08058: v_mov_b32_dpp v61, v69 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca52792b, 0x2b2a772a    ; 08060: v_dual_cndmask_b32 v43, v43, v60 :: v_dual_cndmask_b32 v42, v42, v59
    dd 0xca52752d, 0x2d2c712c    ; 08068: v_dual_cndmask_b32 v45, v45, v58 :: v_dual_cndmask_b32 v44, v44, v56
    dd 0xca528927, 0x38388726    ; 08070: v_dual_cndmask_b32 v56, v39, v68 :: v_dual_cndmask_b32 v57, v38, v67
    dd 0xca528529, 0x293a8328    ; 08078: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v58, v40, v65
    dd 0xbf870233    ; 08080: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0026, 0x04aa5b2c    ; 08084: v_max3_num_f32 v38, v44, v45, v42
    dd 0xd62a0027, 0x04ba6330    ; 0808c: v_max3_num_f32 v39, v48, v49, v46
    dd 0x2c507b45    ; 08094: v_max_num_f32_e32 v40, v69, v61
    dd 0xd62a003b, 0x04e6533a    ; 08098: v_max3_num_f32 v59, v58, v41, v57
    dd 0xbf870193    ; 080a0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0026, 0x049e5726    ; 080a4: v_max3_num_f32 v38, v38, v43, v39
    dd 0x7e4e02fa, 0xff016428    ; 080ac: v_mov_b32_dpp v39, v40 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 080b4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0026, 0x04ee5f26    ; 080b8: v_max3_num_f32 v38, v38, v47, v59
    dd 0xca944f28, 0x27267126    ; 080c0: v_dual_max_num_f32 v39, v40, v39 :: v_dual_max_num_f32 v38, v38, v56
    dd 0xbf870111    ; 080c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e5002fa, 0xff016827    ; 080cc: v_mov_b32_dpp v40, v39 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7602fa, 0xff016126    ; 080d4: v_mov_b32_dpp v59, v38 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 080dc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcf28a127, 0x00280126, 0x3b003b27    ; 080e0: v_dual_max_num_f32 v39, v39, v40 :: v_dual_max_num_f32 v59, v38, v59
    dd 0xbf880f9f    ; 080ec: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x28002736    ; 080f0: ds_bpermute_b32 v40, v54, v39
    dd 0x7e7802fa, 0xff01623b    ; 080f8: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 08100: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 08104: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01643b    ; 08108: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 08110: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870091    ; 08114: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7802fa, 0xff01683b    ; 08118: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c76793b    ; 08120: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 08124: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 08128: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 08130: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 08134: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c76793b    ; 08138: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870001    ; 0813c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027726    ; 08140: v_cmp_eq_f32_e64 s13, v38, v59
    dd 0xd412000c, 0x02027738    ; 08148: v_cmp_eq_f32_e64 s12, v56, v59
    dd 0xd412000b, 0x02027739    ; 08150: v_cmp_eq_f32_e64 s11, v57, v59
    dd 0xd412000a, 0x02027729    ; 08158: v_cmp_eq_f32_e64 s10, v41, v59
    dd 0xd4120009, 0x0202773a    ; 08160: v_cmp_eq_f32_e64 s9, v58, v59
    dd 0xd4120008, 0x0202772f    ; 08168: v_cmp_eq_f32_e64 s8, v47, v59
    dd 0xd4120007, 0x0202772e    ; 08170: v_cmp_eq_f32_e64 s7, v46, v59
    dd 0xd4120006, 0x02027731    ; 08178: v_cmp_eq_f32_e64 s6, v49, v59
    dd 0xd4120005, 0x02027730    ; 08180: v_cmp_eq_f32_e64 s5, v48, v59
    dd 0xd4120004, 0x0202772b    ; 08188: v_cmp_eq_f32_e64 s4, v43, v59
    dd 0xd4120003, 0x0202772a    ; 08190: v_cmp_eq_f32_e64 s3, v42, v59
    dd 0xd4120002, 0x0202772d    ; 08198: v_cmp_eq_f32_e64 s2, v45, v59
    dd 0x7c24772c    ; 081a0: v_cmp_eq_f32_e32 vcc_lo, v44, v59
    dd 0xd5010026, 0x00311680    ; 081a4: v_cndmask_b32_e64 v38, 0, 11, s12
    dd 0xbe8f080d    ; 081ac: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 081b0: s_cmp_lg_u32 s13, 0
    dd 0x982e800f    ; 081b4: s_cselect_b32 s46, s15, 0
    dd 0xbf8704a1    ; 081b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010026, 0x002d1526    ; 081bc: v_cndmask_b32_e64 v38, v38, 10, s11
    dd 0x810ec10d    ; 081c4: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 081c8: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 081cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00291326    ; 081d0: v_cndmask_b32_e64 v38, v38, 9, s10
    dd 0xd5010026, 0x00251126    ; 081d8: v_cndmask_b32_e64 v38, v38, 8, s9
    dd 0xbf870091    ; 081e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00210f26    ; 081e4: v_cndmask_b32_e64 v38, v38, 7, s8
    dd 0xd5010026, 0x001d0d26    ; 081ec: v_cndmask_b32_e64 v38, v38, 6, s7
    dd 0xbf870091    ; 081f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00190b26    ; 081f8: v_cndmask_b32_e64 v38, v38, 5, s6
    dd 0xd5010026, 0x00150926    ; 08200: v_cndmask_b32_e64 v38, v38, 4, s5
    dd 0xbf870091    ; 08208: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00110726    ; 0820c: v_cndmask_b32_e64 v38, v38, 3, s4
    dd 0xd5010026, 0x000d0526    ; 08214: v_cndmask_b32_e64 v38, v38, 2, s3
    dd 0xbf870091    ; 0821c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010026, 0x00090326    ; 08220: v_cndmask_b32_e64 v38, v38, 1, s2
    dd 0xd5010026, 0x01a90126    ; 08228: v_cndmask_b32_e64 v38, v38, 0, vcc_lo
    dd 0xbf870091    ; 08230: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00260083, 0x3c40263b    ; 08234: v_dual_lshlrev_b32 v59, 5, v38 :: v_dual_bitop2_b32 v60, 3, v38 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 08240: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 08248: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 0824c: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa214f8    ; 08254: s_cbranch_scc1 5368
    dd 0xcf289127, 0x0028010e, 0x280c1927    ; 08258: v_dual_max_num_f32 v39, v39, v40 :: v_dual_cndmask_b32 v40, v14, v25, s12
    dd 0xbf870112    ; 08264: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002b, 0x02005d3b    ; 08268: v_readlane_b32 s43, v59, s46
    dd 0xd4120017, 0x02024f37    ; 08270: v_cmp_eq_f32_e64 s23, v55, v39
    dd 0xbf870003    ; 08278: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010028, 0x002e3128    ; 0827c: v_cndmask_b32_e64 v40, v40, v24, s11
    dd 0xd4120016, 0x02024f25    ; 08284: v_cmp_eq_f32_e64 s22, v37, v39
    dd 0xd412000b, 0x02024f24    ; 0828c: v_cmp_eq_f32_e64 s11, v36, v39
    dd 0xd412000c, 0x02024f23    ; 08294: v_cmp_eq_f32_e64 s12, v35, v39
    dd 0xd412000d, 0x02024f22    ; 0829c: v_cmp_eq_f32_e64 s13, v34, v39
    dd 0xd412000e, 0x02024f21    ; 082a4: v_cmp_eq_f32_e64 s14, v33, v39
    dd 0xd412000f, 0x02024f20    ; 082ac: v_cmp_eq_f32_e64 s15, v32, v39
    dd 0xd4120010, 0x02024f1f    ; 082b4: v_cmp_eq_f32_e64 s16, v31, v39
    dd 0xd4120011, 0x02024f1e    ; 082bc: v_cmp_eq_f32_e64 s17, v30, v39
    dd 0xd4120012, 0x02024f1b    ; 082c4: v_cmp_eq_f32_e64 s18, v27, v39
    dd 0xd4120013, 0x02024f1a    ; 082cc: v_cmp_eq_f32_e64 s19, v26, v39
    dd 0xd4120014, 0x02024f1d    ; 082d4: v_cmp_eq_f32_e64 s20, v29, v39
    dd 0xd4120015, 0x02024f1c    ; 082dc: v_cmp_eq_f32_e64 s21, v28, v39
    dd 0xd5010027, 0x002a2f28    ; 082e4: v_cndmask_b32_e64 v39, v40, v23, s10
    dd 0xd5010028, 0x00591680    ; 082ec: v_cndmask_b32_e64 v40, 0, 11, s22
    dd 0xbe8a0817    ; 082f4: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 082f8: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 082fc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x00262d27    ; 08300: v_cndmask_b32_e64 v39, v39, v22, s9
    dd 0xd5010028, 0x002d1528    ; 08308: v_cndmask_b32_e64 v40, v40, 10, s11
    dd 0x9809800a    ; 08310: s_cselect_b32 s9, s10, 0
    dd 0x8129c117    ; 08314: s_add_co_i32 s41, s23, -1
    dd 0xbf870112    ; 08318: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x00222b27    ; 0831c: v_cndmask_b32_e64 v39, v39, v21, s8
    dd 0xd5010028, 0x00311328    ; 08324: v_cndmask_b32_e64 v40, v40, 9, s12
    dd 0x8b082917    ; 0832c: s_and_b32 s8, s23, s41
    dd 0xbf870112    ; 08330: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x001e2927    ; 08334: v_cndmask_b32_e64 v39, v39, v20, s7
    dd 0xd5010028, 0x00351128    ; 0833c: v_cndmask_b32_e64 v40, v40, 8, s13
    dd 0xbf870112    ; 08344: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x001a2727    ; 08348: v_cndmask_b32_e64 v39, v39, v19, s6
    dd 0xd5010028, 0x00390f28    ; 08350: v_cndmask_b32_e64 v40, v40, 7, s14
    dd 0xbf870112    ; 08358: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x00162527    ; 0835c: v_cndmask_b32_e64 v39, v39, v18, s5
    dd 0xd5010028, 0x003d0d28    ; 08364: v_cndmask_b32_e64 v40, v40, 6, s15
    dd 0xbf870112    ; 0836c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x00122327    ; 08370: v_cndmask_b32_e64 v39, v39, v17, s4
    dd 0xd5010028, 0x00410b28    ; 08378: v_cndmask_b32_e64 v40, v40, 5, s16
    dd 0xbf870112    ; 08380: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x000e2127    ; 08384: v_cndmask_b32_e64 v39, v39, v16, s3
    dd 0xd5010028, 0x00450928    ; 0838c: v_cndmask_b32_e64 v40, v40, 4, s17
    dd 0xbf870112    ; 08394: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010027, 0x000a1f27    ; 08398: v_cndmask_b32_e64 v39, v39, v15, s2
    dd 0xd5010028, 0x00490728    ; 083a0: v_cndmask_b32_e64 v40, v40, 3, s18
    dd 0xbf870112    ; 083a8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x024e1d27    ; 083ac: v_cndmask_b32_e32 v39, v39, v14, vcc_lo
    dd 0xd5010028, 0x004d0528    ; 083b0: v_cndmask_b32_e64 v40, v40, 2, s19
    dd 0xbf870112    ; 083b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002c, 0x02005d27    ; 083bc: v_readlane_b32 s44, v39, s46
    dd 0xd5010027, 0x00510328    ; 083c4: v_cndmask_b32_e64 v39, v40, 1, s20
    dd 0xbf870091    ; 083cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010027, 0x00550127    ; 083d0: v_cndmask_b32_e64 v39, v39, 0, s21
    dd 0xcf452085, 0x00270083, 0x3b402728    ; 083d8: v_dual_lshlrev_b32 v40, 5, v39 :: v_dual_bitop2_b32 v59, 3, v39 bitop3:0x40
    dd 0xbf870091    ; 083e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x365050ff, 0x7fffff80    ; 083e8: v_and_b32_e32 v40, 0x7fffff80, v40
    dd 0xd6580028, 0x04d6513b    ; 083f0: v_or3_b32 v40, v59, v40, v53
    dd 0xbfa214b6    ; 083f8: s_cbranch_scc1 5302
    dd 0xd501003b, 0x005a1b02    ; 083fc: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 08404: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002d, 0x02001328    ; 08408: v_readlane_b32 s45, v40, s9
    dd 0xd5010028, 0x002e193b    ; 08410: v_cndmask_b32_e64 v40, v59, v12, s11
    dd 0xbf870091    ; 08418: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00321728    ; 0841c: v_cndmask_b32_e64 v40, v40, v11, s12
    dd 0xd5010028, 0x00361528    ; 08424: v_cndmask_b32_e64 v40, v40, v10, s13
    dd 0xbf870091    ; 0842c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x003a1328    ; 08430: v_cndmask_b32_e64 v40, v40, v9, s14
    dd 0xd5010028, 0x003e1128    ; 08438: v_cndmask_b32_e64 v40, v40, v8, s15
    dd 0xbf870091    ; 08440: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00420f28    ; 08444: v_cndmask_b32_e64 v40, v40, v7, s16
    dd 0xd5010028, 0x00460d28    ; 0844c: v_cndmask_b32_e64 v40, v40, v6, s17
    dd 0xbf870091    ; 08454: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x004a0b28    ; 08458: v_cndmask_b32_e64 v40, v40, v5, s18
    dd 0xd5010028, 0x004e0928    ; 08460: v_cndmask_b32_e64 v40, v40, v4, s19
    dd 0xbf870091    ; 08468: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00520728    ; 0846c: v_cndmask_b32_e64 v40, v40, v3, s20
    dd 0xd5010028, 0x00560528    ; 08474: v_cndmask_b32_e64 v40, v40, v2, s21
    dd 0xbf870001    ; 0847c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600029, 0x02001328    ; 08480: v_readlane_b32 s41, v40, s9
    dd 0xbe8d007e    ; 08488: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 0848c: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 08490: s_cbranch_execz 71
    dd 0x7c9a4e87    ; 08494: v_cmp_ne_u32_e32 vcc_lo, 7, v39
    dd 0xd44d0002, 0x02024e86    ; 08498: v_cmp_ne_u32_e64 s2, 6, v39
    dd 0xd44d0003, 0x02024e85    ; 084a0: v_cmp_ne_u32_e64 s3, 5, v39
    dd 0xd44d0004, 0x02024e84    ; 084a8: v_cmp_ne_u32_e64 s4, 4, v39
    dd 0xd44d0005, 0x02024e83    ; 084b0: v_cmp_ne_u32_e64 s5, 3, v39
    dd 0xd44d0006, 0x02024e82    ; 084b8: v_cmp_ne_u32_e64 s6, 2, v39
    dd 0xd44d0007, 0x02024e81    ; 084c0: v_cmp_ne_u32_e64 s7, 1, v39
    dd 0xd44d0008, 0x02024e80    ; 084c8: v_cmp_ne_u32_e64 s8, 0, v39
    dd 0xd44d0009, 0x02024e8b    ; 084d0: v_cmp_ne_u32_e64 s9, 11, v39
    dd 0xd44d000a, 0x02024e8a    ; 084d8: v_cmp_ne_u32_e64 s10, 10, v39
    dd 0xd44d000b, 0x02024e89    ; 084e0: v_cmp_ne_u32_e64 s11, 9, v39
    dd 0xd44d000c, 0x02024e88    ; 084e8: v_cmp_ne_u32_e64 s12, 8, v39
    dd 0x024242ff, 0xff800000    ; 084f0: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd5010020, 0x000a40ff, 0xff800000    ; 084f8: v_cndmask_b32_e64 v32, 0xff800000, v32, s2
    dd 0xd501001f, 0x000e3eff, 0xff800000    ; 08504: v_cndmask_b32_e64 v31, 0xff800000, v31, s3
    dd 0xd501001e, 0x00123cff, 0xff800000    ; 08510: v_cndmask_b32_e64 v30, 0xff800000, v30, s4
    dd 0xd501001b, 0x001636ff, 0xff800000    ; 0851c: v_cndmask_b32_e64 v27, 0xff800000, v27, s5
    dd 0xd501001a, 0x001a34ff, 0xff800000    ; 08528: v_cndmask_b32_e64 v26, 0xff800000, v26, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 08534: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001c, 0x002238ff, 0xff800000    ; 08540: v_cndmask_b32_e64 v28, 0xff800000, v28, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 0854c: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010024, 0x002a48ff, 0xff800000    ; 08558: v_cndmask_b32_e64 v36, 0xff800000, v36, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 08564: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010022, 0x003244ff, 0xff800000    ; 08570: v_cndmask_b32_e64 v34, 0xff800000, v34, s12
    dd 0xd62a0027, 0x046a3b1c    ; 0857c: v_max3_num_f32 v39, v28, v29, v26
    dd 0xd62a0028, 0x04823f1e    ; 08584: v_max3_num_f32 v40, v30, v31, v32
    dd 0xbf870113    ; 0858c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0037, 0x04924722    ; 08590: v_max3_num_f32 v55, v34, v35, v36
    dd 0xd62a0027, 0x04a23727    ; 08598: v_max3_num_f32 v39, v39, v27, v40
    dd 0xbf870091    ; 085a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0027, 0x04de4327    ; 085a4: v_max3_num_f32 v39, v39, v33, v55
    dd 0x2c6e4b27    ; 085ac: v_max_num_f32_e32 v55, v39, v37
    dd 0x8c7e0d7e    ; 085b0: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 085b4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e4e02fa, 0xff016137    ; 085b8: v_mov_b32_dpp v39, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c94022e    ; 085c0: v_cmp_eq_u32_e32 vcc_lo, s46, v1
    dd 0xd44d0002, 0x02024c80    ; 085c4: v_cmp_ne_u32_e64 s2, 0, v38
    dd 0xd44d0003, 0x02024c81    ; 085cc: v_cmp_ne_u32_e64 s3, 1, v38
    dd 0xd44d0004, 0x02024c82    ; 085d4: v_cmp_ne_u32_e64 s4, 2, v38
    dd 0xd44d0005, 0x02024c83    ; 085dc: v_cmp_ne_u32_e64 s5, 3, v38
    dd 0xd44d0006, 0x02024c84    ; 085e4: v_cmp_ne_u32_e64 s6, 4, v38
    dd 0xd44d0007, 0x02024c85    ; 085ec: v_cmp_ne_u32_e64 s7, 5, v38
    dd 0xd44d0008, 0x02024c86    ; 085f4: v_cmp_ne_u32_e64 s8, 6, v38
    dd 0xd44d0009, 0x02024c87    ; 085fc: v_cmp_ne_u32_e64 s9, 7, v38
    dd 0xd44d000a, 0x02024c88    ; 08604: v_cmp_ne_u32_e64 s10, 8, v38
    dd 0xd44d000b, 0x02024c89    ; 0860c: v_cmp_ne_u32_e64 s11, 9, v38
    dd 0xd44d000c, 0x02024c8a    ; 08614: v_cmp_ne_u32_e64 s12, 10, v38
    dd 0xd44d000d, 0x02024c8b    ; 0861c: v_cmp_ne_u32_e64 s13, 11, v38
    dd 0xd501003b, 0x000a58ff, 0xff800000    ; 08624: v_cndmask_b32_e64 v59, 0xff800000, v44, s2
    dd 0xd501003c, 0x000e5aff, 0xff800000    ; 08630: v_cndmask_b32_e64 v60, 0xff800000, v45, s3
    dd 0xd501003d, 0x001254ff, 0xff800000    ; 0863c: v_cndmask_b32_e64 v61, 0xff800000, v42, s4
    dd 0xd501003e, 0x001656ff, 0xff800000    ; 08648: v_cndmask_b32_e64 v62, 0xff800000, v43, s5
    dd 0xd5010026, 0x001a60ff, 0xff800000    ; 08654: v_cndmask_b32_e64 v38, 0xff800000, v48, s6
    dd 0xd5010028, 0x001e62ff, 0xff800000    ; 08660: v_cndmask_b32_e64 v40, 0xff800000, v49, s7
    dd 0xd501003f, 0x00225cff, 0xff800000    ; 0866c: v_cndmask_b32_e64 v63, 0xff800000, v46, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 08678: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a74ff, 0xff800000    ; 08684: v_cndmask_b32_e64 v65, 0xff800000, v58, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 08690: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x003272ff, 0xff800000    ; 0869c: v_cndmask_b32_e64 v67, 0xff800000, v57, s12
    dd 0xbe8200ff, 0xff800000    ; 086a8: s_mov_b32 s2, 0xff800000
    dd 0xbf8701b9    ; 086b0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24a002, 0x0d380137, 0x45002744    ; 086b4: v_dual_cndmask_b32 v68, s2, v56, s13 :: v_dual_max_num_f32 v69, v55, v39
    dd 0xcf24912f, 0x6a40012e, 0x276a3f2f    ; 086c0: v_dual_cndmask_b32 v47, v47, v64, vcc_lo :: v_dual_cndmask_b32 v39, v46, v63, vcc_lo
    dd 0xcf249131, 0x6a280130, 0x266a2628    ; 086cc: v_dual_cndmask_b32 v40, v49, v40, vcc_lo :: v_dual_cndmask_b32 v38, v48, v38, vcc_lo
    dd 0x7e7e02fa, 0xff016245    ; 086d8: v_mov_b32_dpp v63, v69 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xca527d2b, 0x312a7b2a    ; 086e0: v_dual_cndmask_b32 v49, v43, v62 :: v_dual_cndmask_b32 v42, v42, v61
    dd 0xca52792d, 0x2b2c772c    ; 086e8: v_dual_cndmask_b32 v43, v45, v60 :: v_dual_cndmask_b32 v44, v44, v59
    dd 0xca528938, 0x2d2e8739    ; 086f0: v_dual_cndmask_b32 v45, v56, v68 :: v_dual_cndmask_b32 v46, v57, v67
    dd 0xca528529, 0x2930833a    ; 086f8: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v48, v58, v65
    dd 0xbf870233    ; 08700: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0038, 0x04aa572c    ; 08704: v_max3_num_f32 v56, v44, v43, v42
    dd 0xd62a0039, 0x049e5126    ; 0870c: v_max3_num_f32 v57, v38, v40, v39
    dd 0x2c747f45    ; 08714: v_max_num_f32_e32 v58, v69, v63
    dd 0xd62a003b, 0x04ba5330    ; 08718: v_max3_num_f32 v59, v48, v41, v46
    dd 0xbf870193    ; 08720: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0038, 0x04e66338    ; 08724: v_max3_num_f32 v56, v56, v49, v57
    dd 0x7e7202fa, 0xff01643a    ; 0872c: v_mov_b32_dpp v57, v58 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870112    ; 08734: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0038, 0x04ee5f38    ; 08738: v_max3_num_f32 v56, v56, v47, v59
    dd 0x2c72733a    ; 08740: v_max_num_f32_e32 v57, v58, v57
    dd 0xbf870112    ; 08744: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c705b38    ; 08748: v_max_num_f32_e32 v56, v56, v45
    dd 0x7e7402fa, 0xff016839    ; 0874c: v_mov_b32_dpp v58, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 08754: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7602fa, 0xff016138    ; 08758: v_mov_b32_dpp v59, v56 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xcf28a139, 0x003a0138, 0x3b003b39    ; 08760: v_dual_max_num_f32 v57, v57, v58 :: v_dual_max_num_f32 v59, v56, v59
    dd 0xbf880f9f    ; 0876c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003936    ; 08770: ds_bpermute_b32 v58, v54, v57
    dd 0x7e7802fa, 0xff01623b    ; 08778: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 08780: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c76793b    ; 08784: v_max_num_f32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 08788: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 08790: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c76793b    ; 08794: v_max_num_f32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 08798: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 087a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2c76793b    ; 087a4: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 087a8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 087ac: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 087b4: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 087b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c76793b    ; 087bc: v_max_num_f32_e32 v59, v59, v60
    dd 0xbf870001    ; 087c0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd412000d, 0x02027738    ; 087c4: v_cmp_eq_f32_e64 s13, v56, v59
    dd 0xd412000c, 0x0202772d    ; 087cc: v_cmp_eq_f32_e64 s12, v45, v59
    dd 0xd412000b, 0x0202772e    ; 087d4: v_cmp_eq_f32_e64 s11, v46, v59
    dd 0xd412000a, 0x02027729    ; 087dc: v_cmp_eq_f32_e64 s10, v41, v59
    dd 0xd4120009, 0x02027730    ; 087e4: v_cmp_eq_f32_e64 s9, v48, v59
    dd 0xd4120008, 0x0202772f    ; 087ec: v_cmp_eq_f32_e64 s8, v47, v59
    dd 0xd4120007, 0x02027727    ; 087f4: v_cmp_eq_f32_e64 s7, v39, v59
    dd 0xd4120006, 0x02027728    ; 087fc: v_cmp_eq_f32_e64 s6, v40, v59
    dd 0xd4120005, 0x02027726    ; 08804: v_cmp_eq_f32_e64 s5, v38, v59
    dd 0xd4120004, 0x02027731    ; 0880c: v_cmp_eq_f32_e64 s4, v49, v59
    dd 0xd4120003, 0x0202772a    ; 08814: v_cmp_eq_f32_e64 s3, v42, v59
    dd 0xd4120002, 0x0202772b    ; 0881c: v_cmp_eq_f32_e64 s2, v43, v59
    dd 0x7c24772c    ; 08824: v_cmp_eq_f32_e32 vcc_lo, v44, v59
    dd 0xd5010038, 0x00311680    ; 08828: v_cndmask_b32_e64 v56, 0, 11, s12
    dd 0xbe8f080d    ; 08830: s_ctz_i32_b32 s15, s13
    dd 0xbf07800d    ; 08834: s_cmp_lg_u32 s13, 0
    dd 0x9845800f    ; 08838: s_cselect_b32 s69, s15, 0
    dd 0xbf8704a1    ; 0883c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010038, 0x002d1538    ; 08840: v_cndmask_b32_e64 v56, v56, 10, s11
    dd 0x810ec10d    ; 08848: s_add_co_i32 s14, s13, -1
    dd 0x8b0e0e0d    ; 0884c: s_and_b32 s14, s13, s14
    dd 0xbf870091    ; 08850: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00291338    ; 08854: v_cndmask_b32_e64 v56, v56, 9, s10
    dd 0xd5010038, 0x00251138    ; 0885c: v_cndmask_b32_e64 v56, v56, 8, s9
    dd 0xbf870091    ; 08864: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00210f38    ; 08868: v_cndmask_b32_e64 v56, v56, 7, s8
    dd 0xd5010038, 0x001d0d38    ; 08870: v_cndmask_b32_e64 v56, v56, 6, s7
    dd 0xbf870091    ; 08878: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00190b38    ; 0887c: v_cndmask_b32_e64 v56, v56, 5, s6
    dd 0xd5010038, 0x00150938    ; 08884: v_cndmask_b32_e64 v56, v56, 4, s5
    dd 0xbf870091    ; 0888c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00110738    ; 08890: v_cndmask_b32_e64 v56, v56, 3, s4
    dd 0xd5010038, 0x000d0538    ; 08898: v_cndmask_b32_e64 v56, v56, 2, s3
    dd 0xbf870091    ; 088a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x00090338    ; 088a4: v_cndmask_b32_e64 v56, v56, 1, s2
    dd 0xd5010038, 0x01a90138    ; 088ac: v_cndmask_b32_e64 v56, v56, 0, vcc_lo
    dd 0xbf870091    ; 088b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00380083, 0x3c40383b    ; 088b8: v_dual_lshlrev_b32 v59, 5, v56 :: v_dual_bitop2_b32 v60, 3, v56 bitop3:0x40
    dd 0x367676ff, 0x7fffff80    ; 088c4: v_and_b32_e32 v59, 0x7fffff80, v59
    dd 0xbf870001    ; 088cc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003b, 0x04d6773c    ; 088d0: v_or3_b32 v59, v60, v59, v53
    dd 0xbfa213a3    ; 088d8: s_cbranch_scc1 5027
    dd 0xcf289139, 0x003a010e, 0x3a0c1939    ; 088dc: v_dual_max_num_f32 v57, v57, v58 :: v_dual_cndmask_b32 v58, v14, v25, s12
    dd 0xbf870112    ; 088e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd760002f, 0x02008b3b    ; 088ec: v_readlane_b32 s47, v59, s69
    dd 0xd4120017, 0x02027337    ; 088f4: v_cmp_eq_f32_e64 s23, v55, v57
    dd 0xbf870003    ; 088fc: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd501003a, 0x002e313a    ; 08900: v_cndmask_b32_e64 v58, v58, v24, s11
    dd 0xd4120016, 0x02027325    ; 08908: v_cmp_eq_f32_e64 s22, v37, v57
    dd 0xd412000b, 0x02027324    ; 08910: v_cmp_eq_f32_e64 s11, v36, v57
    dd 0xd412000c, 0x02027323    ; 08918: v_cmp_eq_f32_e64 s12, v35, v57
    dd 0xd412000d, 0x02027322    ; 08920: v_cmp_eq_f32_e64 s13, v34, v57
    dd 0xd412000e, 0x02027321    ; 08928: v_cmp_eq_f32_e64 s14, v33, v57
    dd 0xd412000f, 0x02027320    ; 08930: v_cmp_eq_f32_e64 s15, v32, v57
    dd 0xd4120010, 0x0202731f    ; 08938: v_cmp_eq_f32_e64 s16, v31, v57
    dd 0xd4120011, 0x0202731e    ; 08940: v_cmp_eq_f32_e64 s17, v30, v57
    dd 0xd4120012, 0x0202731b    ; 08948: v_cmp_eq_f32_e64 s18, v27, v57
    dd 0xd4120013, 0x0202731a    ; 08950: v_cmp_eq_f32_e64 s19, v26, v57
    dd 0xd4120014, 0x0202731d    ; 08958: v_cmp_eq_f32_e64 s20, v29, v57
    dd 0xd4120015, 0x0202731c    ; 08960: v_cmp_eq_f32_e64 s21, v28, v57
    dd 0xd5010039, 0x002a2f3a    ; 08968: v_cndmask_b32_e64 v57, v58, v23, s10
    dd 0xd501003a, 0x00591680    ; 08970: v_cndmask_b32_e64 v58, 0, 11, s22
    dd 0xbe8a0817    ; 08978: s_ctz_i32_b32 s10, s23
    dd 0xbf078017    ; 0897c: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 08980: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00262d39    ; 08984: v_cndmask_b32_e64 v57, v57, v22, s9
    dd 0xd501003a, 0x002d153a    ; 0898c: v_cndmask_b32_e64 v58, v58, 10, s11
    dd 0x9809800a    ; 08994: s_cselect_b32 s9, s10, 0
    dd 0x812ec117    ; 08998: s_add_co_i32 s46, s23, -1
    dd 0xbf870112    ; 0899c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00222b39    ; 089a0: v_cndmask_b32_e64 v57, v57, v21, s8
    dd 0xd501003a, 0x0031133a    ; 089a8: v_cndmask_b32_e64 v58, v58, 9, s12
    dd 0x8b082e17    ; 089b0: s_and_b32 s8, s23, s46
    dd 0xbf870112    ; 089b4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001e2939    ; 089b8: v_cndmask_b32_e64 v57, v57, v20, s7
    dd 0xd501003a, 0x0035113a    ; 089c0: v_cndmask_b32_e64 v58, v58, 8, s13
    dd 0xbf870112    ; 089c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x001a2739    ; 089cc: v_cndmask_b32_e64 v57, v57, v19, s6
    dd 0xd501003a, 0x00390f3a    ; 089d4: v_cndmask_b32_e64 v58, v58, 7, s14
    dd 0xbf870112    ; 089dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00162539    ; 089e0: v_cndmask_b32_e64 v57, v57, v18, s5
    dd 0xd501003a, 0x003d0d3a    ; 089e8: v_cndmask_b32_e64 v58, v58, 6, s15
    dd 0xbf870112    ; 089f0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x00122339    ; 089f4: v_cndmask_b32_e64 v57, v57, v17, s4
    dd 0xd501003a, 0x00410b3a    ; 089fc: v_cndmask_b32_e64 v58, v58, 5, s16
    dd 0xbf870112    ; 08a04: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000e2139    ; 08a08: v_cndmask_b32_e64 v57, v57, v16, s3
    dd 0xd501003a, 0x0045093a    ; 08a10: v_cndmask_b32_e64 v58, v58, 4, s17
    dd 0xbf870112    ; 08a18: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x000a1f39    ; 08a1c: v_cndmask_b32_e64 v57, v57, v15, s2
    dd 0xd501003a, 0x0049073a    ; 08a24: v_cndmask_b32_e64 v58, v58, 3, s18
    dd 0xbf870112    ; 08a2c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02721d39    ; 08a30: v_cndmask_b32_e32 v57, v57, v14, vcc_lo
    dd 0xd501003a, 0x004d053a    ; 08a34: v_cndmask_b32_e64 v58, v58, 2, s19
    dd 0xbf870112    ; 08a3c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600030, 0x02008b39    ; 08a40: v_readlane_b32 s48, v57, s69
    dd 0xd5010039, 0x0051033a    ; 08a48: v_cndmask_b32_e64 v57, v58, 1, s20
    dd 0xbf870091    ; 08a50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010039, 0x00550139    ; 08a54: v_cndmask_b32_e64 v57, v57, 0, s21
    dd 0xcf452085, 0x00390083, 0x3b40393a    ; 08a5c: v_dual_lshlrev_b32 v58, 5, v57 :: v_dual_bitop2_b32 v59, 3, v57 bitop3:0x40
    dd 0xbf870091    ; 08a68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x367474ff, 0x7fffff80    ; 08a6c: v_and_b32_e32 v58, 0x7fffff80, v58
    dd 0xd658003a, 0x04d6753b    ; 08a74: v_or3_b32 v58, v59, v58, v53
    dd 0xbfa21361    ; 08a7c: s_cbranch_scc1 4961
    dd 0xd501003b, 0x005a1b02    ; 08a80: v_cndmask_b32_e64 v59, v2, v13, s22
    dd 0xbf870112    ; 08a88: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600031, 0x0200133a    ; 08a8c: v_readlane_b32 s49, v58, s9
    dd 0xd501003a, 0x002e193b    ; 08a94: v_cndmask_b32_e64 v58, v59, v12, s11
    dd 0xbf870091    ; 08a9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0032173a    ; 08aa0: v_cndmask_b32_e64 v58, v58, v11, s12
    dd 0xd501003a, 0x0036153a    ; 08aa8: v_cndmask_b32_e64 v58, v58, v10, s13
    dd 0xbf870091    ; 08ab0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x003a133a    ; 08ab4: v_cndmask_b32_e64 v58, v58, v9, s14
    dd 0xd501003a, 0x003e113a    ; 08abc: v_cndmask_b32_e64 v58, v58, v8, s15
    dd 0xbf870091    ; 08ac4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x00420f3a    ; 08ac8: v_cndmask_b32_e64 v58, v58, v7, s16
    dd 0xd501003a, 0x00460d3a    ; 08ad0: v_cndmask_b32_e64 v58, v58, v6, s17
    dd 0xbf870091    ; 08ad8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x004a0b3a    ; 08adc: v_cndmask_b32_e64 v58, v58, v5, s18
    dd 0xd501003a, 0x004e093a    ; 08ae4: v_cndmask_b32_e64 v58, v58, v4, s19
    dd 0xbf870091    ; 08aec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003a, 0x0052073a    ; 08af0: v_cndmask_b32_e64 v58, v58, v3, s20
    dd 0xd501003a, 0x0056053a    ; 08af8: v_cndmask_b32_e64 v58, v58, v2, s21
    dd 0xbf870001    ; 08b00: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760002e, 0x0200133a    ; 08b04: v_readlane_b32 s46, v58, s9
    dd 0xbe8d007e    ; 08b0c: s_mov_b32 s13, exec_lo
    dd 0x7d940209    ; 08b10: v_cmpx_eq_u32_e32 s9, v1
    dd 0xbfa50047    ; 08b14: s_cbranch_execz 71
    dd 0x7c9a7287    ; 08b18: v_cmp_ne_u32_e32 vcc_lo, 7, v57
    dd 0xd44d0002, 0x02027283    ; 08b1c: v_cmp_ne_u32_e64 s2, 3, v57
    dd 0xd44d0003, 0x02027284    ; 08b24: v_cmp_ne_u32_e64 s3, 4, v57
    dd 0xd44d0004, 0x02027285    ; 08b2c: v_cmp_ne_u32_e64 s4, 5, v57
    dd 0xd44d0005, 0x02027286    ; 08b34: v_cmp_ne_u32_e64 s5, 6, v57
    dd 0xd44d0006, 0x02027280    ; 08b3c: v_cmp_ne_u32_e64 s6, 0, v57
    dd 0xd44d0007, 0x02027281    ; 08b44: v_cmp_ne_u32_e64 s7, 1, v57
    dd 0xd44d0008, 0x02027282    ; 08b4c: v_cmp_ne_u32_e64 s8, 2, v57
    dd 0xd44d0009, 0x0202728b    ; 08b54: v_cmp_ne_u32_e64 s9, 11, v57
    dd 0xd44d000a, 0x02027288    ; 08b5c: v_cmp_ne_u32_e64 s10, 8, v57
    dd 0xd44d000b, 0x02027289    ; 08b64: v_cmp_ne_u32_e64 s11, 9, v57
    dd 0xd44d000c, 0x0202728a    ; 08b6c: v_cmp_ne_u32_e64 s12, 10, v57
    dd 0x024242ff, 0xff800000    ; 08b74: v_cndmask_b32_e32 v33, 0xff800000, v33, vcc_lo
    dd 0xd501001b, 0x000a36ff, 0xff800000    ; 08b7c: v_cndmask_b32_e64 v27, 0xff800000, v27, s2
    dd 0xd501001e, 0x000e3cff, 0xff800000    ; 08b88: v_cndmask_b32_e64 v30, 0xff800000, v30, s3
    dd 0xd501001f, 0x00123eff, 0xff800000    ; 08b94: v_cndmask_b32_e64 v31, 0xff800000, v31, s4
    dd 0xd5010020, 0x001640ff, 0xff800000    ; 08ba0: v_cndmask_b32_e64 v32, 0xff800000, v32, s5
    dd 0xd501001c, 0x001a38ff, 0xff800000    ; 08bac: v_cndmask_b32_e64 v28, 0xff800000, v28, s6
    dd 0xd501001d, 0x001e3aff, 0xff800000    ; 08bb8: v_cndmask_b32_e64 v29, 0xff800000, v29, s7
    dd 0xd501001a, 0x002234ff, 0xff800000    ; 08bc4: v_cndmask_b32_e64 v26, 0xff800000, v26, s8
    dd 0xd5010025, 0x00264aff, 0xff800000    ; 08bd0: v_cndmask_b32_e64 v37, 0xff800000, v37, s9
    dd 0xd5010022, 0x002a44ff, 0xff800000    ; 08bdc: v_cndmask_b32_e64 v34, 0xff800000, v34, s10
    dd 0xd5010023, 0x002e46ff, 0xff800000    ; 08be8: v_cndmask_b32_e64 v35, 0xff800000, v35, s11
    dd 0xd5010024, 0x003248ff, 0xff800000    ; 08bf4: v_cndmask_b32_e64 v36, 0xff800000, v36, s12
    dd 0xd62a0037, 0x046a3b1c    ; 08c00: v_max3_num_f32 v55, v28, v29, v26
    dd 0xd62a0039, 0x04823f1e    ; 08c08: v_max3_num_f32 v57, v30, v31, v32
    dd 0xbf870113    ; 08c10: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a003a, 0x04924722    ; 08c14: v_max3_num_f32 v58, v34, v35, v36
    dd 0xd62a0037, 0x04e63737    ; 08c1c: v_max3_num_f32 v55, v55, v27, v57
    dd 0xbf870091    ; 08c24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0037, 0x04ea4337    ; 08c28: v_max3_num_f32 v55, v55, v33, v58
    dd 0x2c6e4b37    ; 08c30: v_max_num_f32_e32 v55, v55, v37
    dd 0x8c7e0d7e    ; 08c34: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbf870001    ; 08c38: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e7202fa, 0xff016137    ; 08c3c: v_mov_b32_dpp v57, v55 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x7c940245    ; 08c44: v_cmp_eq_u32_e32 vcc_lo, s69, v1
    dd 0xd44d0002, 0x02027080    ; 08c48: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xd44d0003, 0x02027081    ; 08c50: v_cmp_ne_u32_e64 s3, 1, v56
    dd 0xd44d0004, 0x02027082    ; 08c58: v_cmp_ne_u32_e64 s4, 2, v56
    dd 0xd44d0005, 0x02027084    ; 08c60: v_cmp_ne_u32_e64 s5, 4, v56
    dd 0xd44d0006, 0x02027085    ; 08c68: v_cmp_ne_u32_e64 s6, 5, v56
    dd 0xd44d0007, 0x02027086    ; 08c70: v_cmp_ne_u32_e64 s7, 6, v56
    dd 0xd44d0008, 0x02027083    ; 08c78: v_cmp_ne_u32_e64 s8, 3, v56
    dd 0xd44d0009, 0x02027087    ; 08c80: v_cmp_ne_u32_e64 s9, 7, v56
    dd 0xd44d000a, 0x02027088    ; 08c88: v_cmp_ne_u32_e64 s10, 8, v56
    dd 0xd44d000b, 0x02027089    ; 08c90: v_cmp_ne_u32_e64 s11, 9, v56
    dd 0xd44d000c, 0x0202708a    ; 08c98: v_cmp_ne_u32_e64 s12, 10, v56
    dd 0xd44d000d, 0x0202708b    ; 08ca0: v_cmp_ne_u32_e64 s13, 11, v56
    dd 0xd5010038, 0x000a58ff, 0xff800000    ; 08ca8: v_cndmask_b32_e64 v56, 0xff800000, v44, s2
    dd 0xd501003a, 0x000e56ff, 0xff800000    ; 08cb4: v_cndmask_b32_e64 v58, 0xff800000, v43, s3
    dd 0xd501003b, 0x001254ff, 0xff800000    ; 08cc0: v_cndmask_b32_e64 v59, 0xff800000, v42, s4
    dd 0xd501003c, 0x00164cff, 0xff800000    ; 08ccc: v_cndmask_b32_e64 v60, 0xff800000, v38, s5
    dd 0xd501003d, 0x001a50ff, 0xff800000    ; 08cd8: v_cndmask_b32_e64 v61, 0xff800000, v40, s6
    dd 0xd501003e, 0x001e4eff, 0xff800000    ; 08ce4: v_cndmask_b32_e64 v62, 0xff800000, v39, s7
    dd 0xd501003f, 0x002262ff, 0xff800000    ; 08cf0: v_cndmask_b32_e64 v63, 0xff800000, v49, s8
    dd 0xd5010040, 0x00265eff, 0xff800000    ; 08cfc: v_cndmask_b32_e64 v64, 0xff800000, v47, s9
    dd 0xd5010041, 0x002a60ff, 0xff800000    ; 08d08: v_cndmask_b32_e64 v65, 0xff800000, v48, s10
    dd 0xd5010042, 0x002e52ff, 0xff800000    ; 08d14: v_cndmask_b32_e64 v66, 0xff800000, v41, s11
    dd 0xd5010043, 0x00325cff, 0xff800000    ; 08d20: v_cndmask_b32_e64 v67, 0xff800000, v46, s12
    dd 0xd5010044, 0x00365aff, 0xff800000    ; 08d2c: v_cndmask_b32_e64 v68, 0xff800000, v45, s13
    dd 0x2c727337    ; 08d38: v_max_num_f32_e32 v57, v55, v57
    dd 0xcf24912f, 0x6a400131, 0x316a3f2f    ; 08d3c: v_dual_cndmask_b32 v47, v47, v64, vcc_lo :: v_dual_cndmask_b32 v49, v49, v63, vcc_lo
    dd 0xcf249127, 0x6a3e0128, 0x286a3d3e    ; 08d48: v_dual_cndmask_b32 v62, v39, v62, vcc_lo :: v_dual_cndmask_b32 v40, v40, v61, vcc_lo
    dd 0xbf870003    ; 08d54: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e4e02fa, 0xff016239    ; 08d58: v_mov_b32_dpp v39, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x02787926    ; 08d60: v_cndmask_b32_e32 v60, v38, v60, vcc_lo
    dd 0xca52772a, 0x2a2a752b    ; 08d64: v_dual_cndmask_b32 v42, v42, v59 :: v_dual_cndmask_b32 v43, v43, v58
    dd 0x0258712c    ; 08d6c: v_cndmask_b32_e32 v44, v44, v56, vcc_lo
    dd 0xca52892d, 0x2d2e872e    ; 08d70: v_dual_cndmask_b32 v45, v45, v68 :: v_dual_cndmask_b32 v46, v46, v67
    dd 0xca528529, 0x29308330    ; 08d78: v_dual_cndmask_b32 v41, v41, v66 :: v_dual_cndmask_b32 v48, v48, v65
    dd 0xbf870233    ; 08d80: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd62a0026, 0x04aa572c    ; 08d84: v_max3_num_f32 v38, v44, v43, v42
    dd 0xd62a0038, 0x04fa513c    ; 08d8c: v_max3_num_f32 v56, v60, v40, v62
    dd 0x2c4e4f39    ; 08d94: v_max_num_f32_e32 v39, v57, v39
    dd 0xd62a0039, 0x04ba5330    ; 08d98: v_max3_num_f32 v57, v48, v41, v46
    dd 0xbf870193    ; 08da0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd62a0026, 0x04e26326    ; 08da4: v_max3_num_f32 v38, v38, v49, v56
    dd 0x7e7002fa, 0xff016427    ; 08dac: v_mov_b32_dpp v56, v39 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 08db4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0026, 0x04e65f26    ; 08db8: v_max3_num_f32 v38, v38, v47, v57
    dd 0xca947127, 0x27385b26    ; 08dc0: v_dual_max_num_f32 v39, v39, v56 :: v_dual_max_num_f32 v56, v38, v45
    dd 0xbf870111    ; 08dc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e4c02fa, 0xff016827    ; 08dcc: v_mov_b32_dpp v38, v39 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x7e7202fa, 0xff016138    ; 08dd4: v_mov_b32_dpp v57, v56 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf8700c1    ; 08ddc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xca944d27, 0x26387338    ; 08de0: v_dual_max_num_f32 v38, v39, v38 :: v_dual_max_num_f32 v57, v56, v57
    dd 0xbf880f9f    ; 08de8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x27002636    ; 08dec: ds_bpermute_b32 v39, v54, v38
    dd 0x7e7402fa, 0xff016239    ; 08df4: v_mov_b32_dpp v58, v57 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x2c727539    ; 08dfc: v_max_num_f32_e32 v57, v57, v58
    dd 0xbf870091    ; 08e00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7402fa, 0xff016439    ; 08e04: v_mov_b32_dpp v58, v57 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2c727539    ; 08e0c: v_max_num_f32_e32 v57, v57, v58
    dd 0xbf870091    ; 08e10: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e7402fa, 0xff016839    ; 08e14: v_mov_b32_dpp v58, v57 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c727539    ; 08e1c: v_max_num_f32_e32 v57, v57, v58
    dd 0xbf880f9f    ; 08e20: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3a003936    ; 08e24: ds_bpermute_b32 v58, v54, v57
    dd 0xbfc60000    ; 08e2c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 08e30: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c727539    ; 08e34: v_max_num_f32_e32 v57, v57, v58
    dd 0xbf870001    ; 08e38: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120003, 0x02027338    ; 08e3c: v_cmp_eq_f32_e64 s3, v56, v57
    dd 0xd4120002, 0x0202732d    ; 08e44: v_cmp_eq_f32_e64 s2, v45, v57
    dd 0x7c24732e    ; 08e4c: v_cmp_eq_f32_e32 vcc_lo, v46, v57
    dd 0xd4120016, 0x02027329    ; 08e50: v_cmp_eq_f32_e64 s22, v41, v57
    dd 0xd4120014, 0x02027330    ; 08e58: v_cmp_eq_f32_e64 s20, v48, v57
    dd 0xd4120013, 0x0202732f    ; 08e60: v_cmp_eq_f32_e64 s19, v47, v57
    dd 0xd4120011, 0x0202733e    ; 08e68: v_cmp_eq_f32_e64 s17, v62, v57
    dd 0xd4120010, 0x02027328    ; 08e70: v_cmp_eq_f32_e64 s16, v40, v57
    dd 0xd412000f, 0x0202733c    ; 08e78: v_cmp_eq_f32_e64 s15, v60, v57
    dd 0xd412000e, 0x02027331    ; 08e80: v_cmp_eq_f32_e64 s14, v49, v57
    dd 0xd412000c, 0x0202732a    ; 08e88: v_cmp_eq_f32_e64 s12, v42, v57
    dd 0xd412000b, 0x0202732b    ; 08e90: v_cmp_eq_f32_e64 s11, v43, v57
    dd 0xd4120007, 0x0202732c    ; 08e98: v_cmp_eq_f32_e64 s7, v44, v57
    dd 0xd5010028, 0x00091680    ; 08ea0: v_cndmask_b32_e64 v40, 0, 11, s2
    dd 0xbe850803    ; 08ea8: s_ctz_i32_b32 s5, s3
    dd 0xbf078003    ; 08eac: s_cmp_lg_u32 s3, 0
    dd 0x98468005    ; 08eb0: s_cselect_b32 s70, s5, 0
    dd 0xbf8704a1    ; 08eb4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010028, 0x01a91528    ; 08eb8: v_cndmask_b32_e64 v40, v40, 10, vcc_lo
    dd 0x8104c103    ; 08ec0: s_add_co_i32 s4, s3, -1
    dd 0x8b040403    ; 08ec4: s_and_b32 s4, s3, s4
    dd 0xbf870091    ; 08ec8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00591328    ; 08ecc: v_cndmask_b32_e64 v40, v40, 9, s22
    dd 0xd5010028, 0x00511128    ; 08ed4: v_cndmask_b32_e64 v40, v40, 8, s20
    dd 0xbf870091    ; 08edc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x004d0f28    ; 08ee0: v_cndmask_b32_e64 v40, v40, 7, s19
    dd 0xd5010028, 0x00450d28    ; 08ee8: v_cndmask_b32_e64 v40, v40, 6, s17
    dd 0xbf870091    ; 08ef0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00410b28    ; 08ef4: v_cndmask_b32_e64 v40, v40, 5, s16
    dd 0xd5010028, 0x003d0928    ; 08efc: v_cndmask_b32_e64 v40, v40, 4, s15
    dd 0xbf870091    ; 08f04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x00390728    ; 08f08: v_cndmask_b32_e64 v40, v40, 3, s14
    dd 0xd5010028, 0x00310528    ; 08f10: v_cndmask_b32_e64 v40, v40, 2, s12
    dd 0xbf870091    ; 08f18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010028, 0x002d0328    ; 08f1c: v_cndmask_b32_e64 v40, v40, 1, s11
    dd 0xd5010028, 0x001d0128    ; 08f24: v_cndmask_b32_e64 v40, v40, 0, s7
    dd 0xbf870091    ; 08f2c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf452085, 0x00280083, 0x28402829    ; 08f30: v_dual_lshlrev_b32 v41, 5, v40 :: v_dual_bitop2_b32 v40, 3, v40 bitop3:0x40
    dd 0x365252ff, 0x7fffff80    ; 08f3c: v_and_b32_e32 v41, 0x7fffff80, v41
    dd 0xbf870001    ; 08f44: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6580028, 0x04d65328    ; 08f48: v_or3_b32 v40, v40, v41, v53
    dd 0xbfa21251    ; 08f50: s_cbranch_scc1 4689
    dd 0x2c4c4f26    ; 08f54: v_max_num_f32_e32 v38, v38, v39
    dd 0xd5010019, 0x000a330e    ; 08f58: v_cndmask_b32_e64 v25, v14, v25, s2
    dd 0xbf870193    ; 08f60: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd7600045, 0x02008d28    ; 08f64: v_readlane_b32 s69, v40, s70
    dd 0xd4120017, 0x02024d37    ; 08f6c: v_cmp_eq_f32_e64 s23, v55, v38
    dd 0xbf870003    ; 08f74: s_delay_alu instid0(VALU_DEP_3)
    dd 0x02303119    ; 08f78: v_cndmask_b32_e32 v24, v25, v24, vcc_lo
    dd 0xd4120015, 0x02024d25    ; 08f7c: v_cmp_eq_f32_e64 s21, v37, v38
    dd 0xd4120012, 0x02024d24    ; 08f84: v_cmp_eq_f32_e64 s18, v36, v38
    dd 0xd412000d, 0x02024d23    ; 08f8c: v_cmp_eq_f32_e64 s13, v35, v38
    dd 0xd412000a, 0x02024d22    ; 08f94: v_cmp_eq_f32_e64 s10, v34, v38
    dd 0xd4120009, 0x02024d21    ; 08f9c: v_cmp_eq_f32_e64 s9, v33, v38
    dd 0xd4120008, 0x02024d20    ; 08fa4: v_cmp_eq_f32_e64 s8, v32, v38
    dd 0x7c244d1f    ; 08fac: v_cmp_eq_f32_e32 vcc_lo, v31, v38
    dd 0xd4120002, 0x02024d1e    ; 08fb0: v_cmp_eq_f32_e64 s2, v30, v38
    dd 0xd4120003, 0x02024d1b    ; 08fb8: v_cmp_eq_f32_e64 s3, v27, v38
    dd 0xd4120004, 0x02024d1a    ; 08fc0: v_cmp_eq_f32_e64 s4, v26, v38
    dd 0xd4120005, 0x02024d1d    ; 08fc8: v_cmp_eq_f32_e64 s5, v29, v38
    dd 0xd4120006, 0x02024d1c    ; 08fd0: v_cmp_eq_f32_e64 s6, v28, v38
    dd 0xd5010017, 0x005a2f18    ; 08fd8: v_cndmask_b32_e64 v23, v24, v23, s22
    dd 0xd5010018, 0x00551680    ; 08fe0: v_cndmask_b32_e64 v24, 0, 11, s21
    dd 0xbe960817    ; 08fe8: s_ctz_i32_b32 s22, s23
    dd 0xbf078017    ; 08fec: s_cmp_lg_u32 s23, 0
    dd 0xbf870112    ; 08ff0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010016, 0x00522d17    ; 08ff4: v_cndmask_b32_e64 v22, v23, v22, s20
    dd 0xd5010017, 0x00491518    ; 08ffc: v_cndmask_b32_e64 v23, v24, 10, s18
    dd 0x98148016    ; 09004: s_cselect_b32 s20, s22, 0
    dd 0x8148c117    ; 09008: s_add_co_i32 s72, s23, -1
    dd 0xbf870112    ; 0900c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010015, 0x004e2b16    ; 09010: v_cndmask_b32_e64 v21, v22, v21, s19
    dd 0xd5010016, 0x00351317    ; 09018: v_cndmask_b32_e64 v22, v23, 9, s13
    dd 0x8b134817    ; 09020: s_and_b32 s19, s23, s72
    dd 0xbf870112    ; 09024: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010014, 0x00462915    ; 09028: v_cndmask_b32_e64 v20, v21, v20, s17
    dd 0xd5010015, 0x00291116    ; 09030: v_cndmask_b32_e64 v21, v22, 8, s10
    dd 0xbf870112    ; 09038: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010013, 0x00422714    ; 0903c: v_cndmask_b32_e64 v19, v20, v19, s16
    dd 0xd5010014, 0x00250f15    ; 09044: v_cndmask_b32_e64 v20, v21, 7, s9
    dd 0xbf870112    ; 0904c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010012, 0x003e2513    ; 09050: v_cndmask_b32_e64 v18, v19, v18, s15
    dd 0xd5010013, 0x00210d14    ; 09058: v_cndmask_b32_e64 v19, v20, 6, s8
    dd 0xbf870112    ; 09060: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010011, 0x003a2312    ; 09064: v_cndmask_b32_e64 v17, v18, v17, s14
    dd 0xd5010012, 0x01a90b13    ; 0906c: v_cndmask_b32_e64 v18, v19, 5, vcc_lo
    dd 0xbf870112    ; 09074: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010010, 0x00322111    ; 09078: v_cndmask_b32_e64 v16, v17, v16, s12
    dd 0xd5010011, 0x00090912    ; 09080: v_cndmask_b32_e64 v17, v18, 4, s2
    dd 0xbf870112    ; 09088: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501000f, 0x002e1f10    ; 0908c: v_cndmask_b32_e64 v15, v16, v15, s11
    dd 0xd5010010, 0x000d0711    ; 09094: v_cndmask_b32_e64 v16, v17, 3, s3
    dd 0xbf870112    ; 0909c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501000e, 0x001e1d0f    ; 090a0: v_cndmask_b32_e64 v14, v15, v14, s7
    dd 0xd501000f, 0x00110510    ; 090a8: v_cndmask_b32_e64 v15, v16, 2, s4
    dd 0xbf870112    ; 090b0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600013, 0x02008d0e    ; 090b4: v_readlane_b32 s19, v14, s70
    dd 0xd501000e, 0x0015030f    ; 090bc: v_cndmask_b32_e64 v14, v15, 1, s5
    dd 0xbf870091    ; 090c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000e, 0x0019010e    ; 090c8: v_cndmask_b32_e64 v14, v14, 0, s6
    dd 0xcf452085, 0x000e0083, 0x0e400e0f    ; 090d0: v_dual_lshlrev_b32 v15, 5, v14 :: v_dual_bitop2_b32 v14, 3, v14 bitop3:0x40
    dd 0xbf870091    ; 090dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x361e1eff, 0x7fffff80    ; 090e0: v_and_b32_e32 v15, 0x7fffff80, v15
    dd 0xd658000e, 0x04d61f0e    ; 090e8: v_or3_b32 v14, v14, v15, v53
    dd 0xbfa21210    ; 090f0: s_cbranch_scc1 4624
    dd 0xd44a000b, 0x02020280    ; 090f4: v_cmp_eq_u32_e64 s11, 0, v1
    dd 0xd44a000c, 0x02020281    ; 090fc: v_cmp_eq_u32_e64 s12, 1, v1
    dd 0xd44a000e, 0x02020282    ; 09104: v_cmp_eq_u32_e64 s14, 2, v1
    dd 0xd44a000f, 0x02020283    ; 0910c: v_cmp_eq_u32_e64 s15, 3, v1
    dd 0xd44a0010, 0x02020284    ; 09114: v_cmp_eq_u32_e64 s16, 4, v1
    dd 0xd44a0011, 0x02020285    ; 0911c: v_cmp_eq_u32_e64 s17, 5, v1
    dd 0xd501000d, 0x00561b02    ; 09124: v_cndmask_b32_e64 v13, v2, v13, s21
    dd 0xd7600015, 0x0200290e    ; 0912c: v_readlane_b32 s21, v14, s20
    dd 0xd44c0007, 0x02020286    ; 09134: v_cmp_gt_u32_e64 s7, 6, v1
    dd 0xd501000e, 0x002c3880    ; 0913c: v_cndmask_b32_e64 v14, 0, s28, s11
    dd 0xd501000f, 0x002c3680    ; 09144: v_cndmask_b32_e64 v15, 0, s27, s11
    dd 0xd5010010, 0x002c3a80    ; 0914c: v_cndmask_b32_e64 v16, 0, s29, s11
    dd 0xd5010011, 0x002c3c80    ; 09154: v_cndmask_b32_e64 v17, 0, s30, s11
    dd 0xd501000c, 0x004a190d    ; 0915c: v_cndmask_b32_e64 v12, v13, v12, s18
    dd 0xd501000d, 0x0030450e    ; 09164: v_cndmask_b32_e64 v13, v14, s34, s12
    dd 0xd501000e, 0x00303f0f    ; 0916c: v_cndmask_b32_e64 v14, v15, s31, s12
    dd 0xd501000f, 0x00304710    ; 09174: v_cndmask_b32_e64 v15, v16, s35, s12
    dd 0xd5010010, 0x00304911    ; 0917c: v_cndmask_b32_e64 v16, v17, s36, s12
    dd 0xd501000b, 0x0036170c    ; 09184: v_cndmask_b32_e64 v11, v12, v11, s13
    dd 0xd501000c, 0x00384f0d    ; 0918c: v_cndmask_b32_e64 v12, v13, s39, s14
    dd 0xd501000d, 0x00384b0e    ; 09194: v_cndmask_b32_e64 v13, v14, s37, s14
    dd 0xd501000e, 0x00384d0f    ; 0919c: v_cndmask_b32_e64 v14, v15, s38, s14
    dd 0xd501000f, 0x00385110    ; 091a4: v_cndmask_b32_e64 v15, v16, s40, s14
    dd 0xd501000a, 0x002a150b    ; 091ac: v_cndmask_b32_e64 v10, v11, v10, s10
    dd 0xd501000b, 0x003c590c    ; 091b4: v_cndmask_b32_e64 v11, v12, s44, s15
    dd 0xd501000c, 0x003c530d    ; 091bc: v_cndmask_b32_e64 v12, v13, s41, s15
    dd 0xd501000d, 0x003c570e    ; 091c4: v_cndmask_b32_e64 v13, v14, s43, s15
    dd 0xd501000e, 0x003c5b0f    ; 091cc: v_cndmask_b32_e64 v14, v15, s45, s15
    dd 0xd5010009, 0x0026130a    ; 091d4: v_cndmask_b32_e64 v9, v10, v9, s9
    dd 0xd501000a, 0x0040610b    ; 091dc: v_cndmask_b32_e64 v10, v11, s48, s16
    dd 0xd501000c, 0x00405d0c    ; 091e4: v_cndmask_b32_e64 v12, v12, s46, s16
    dd 0xd501000d, 0x00405f0d    ; 091ec: v_cndmask_b32_e64 v13, v13, s47, s16
    dd 0xd501000e, 0x0040630e    ; 091f4: v_cndmask_b32_e64 v14, v14, s49, s16
    dd 0xd5010009, 0x00221109    ; 091fc: v_cndmask_b32_e64 v9, v9, v8, s8
    dd 0xd501000b, 0x0044270a    ; 09204: v_cndmask_b32_e64 v11, v10, s19, s17
    dd 0xaa888642    ; 0920c: s_mul_u64 s[8:9], s[66:67], 6
    dd 0xd501000a, 0x00448b0d    ; 09210: v_cndmask_b32_e64 v10, v13, s69, s17
    dd 0xd5010008, 0x00442b0e    ; 09218: v_cndmask_b32_e64 v8, v14, s21, s17
    dd 0x020e0f09    ; 09220: v_cndmask_b32_e32 v7, v9, v7, vcc_lo
    dd 0xbf870091    ; 09224: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x000a0d07    ; 09228: v_cndmask_b32_e64 v6, v7, v6, s2
    dd 0xd5010005, 0x000e0b06    ; 09230: v_cndmask_b32_e64 v5, v6, v5, s3
    dd 0xbf870091    ; 09238: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010004, 0x00120905    ; 0923c: v_cndmask_b32_e64 v4, v5, v4, s4
    dd 0xd5010003, 0x00160704    ; 09244: v_cndmask_b32_e64 v3, v4, v3, s5
    dd 0xbf870091    ; 0924c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010002, 0x001a0503    ; 09250: v_cndmask_b32_e64 v2, v3, v2, s6
    dd 0xd7600002, 0x02002902    ; 09258: v_readlane_b32 s2, v2, s20
    dd 0xbf870001    ; 09260: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010009, 0x0044050c    ; 09264: v_cndmask_b32_e64 v9, v12, s2, s17
    dd 0xbe832007    ; 0926c: s_and_saveexec_b32 s3, s7
    dd 0xbfa5005a    ; 09270: s_cbranch_execz 90
    dd 0xd60b0002, 0x04050d33    ; 09274: v_mad_u32_u24 v2, v51, 6, v1
    dd 0x7e060280    ; 0927c: v_mov_b32_e32 v3, 0
    dd 0xa004801c    ; 09280: s_add_f32 s4, s28, 0
    dd 0x8b057e21    ; 09284: s_and_b32 s5, s33, exec_lo
    dd 0xbf870112    ; 09288: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x30180482    ; 0928c: v_lshlrev_b32_e32 v12, 2, v2
    dd 0x50080408    ; 09290: v_add_nc_u64_e32 v[4:5], s[8:9], v[2:3]
    dd 0xa0042204    ; 09294: s_add_f32 s4, s4, s34
    dd 0xbf881f9f    ; 09298: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x00000a0c    ; 0929c: ds_store_b32 v12, v10 offset:29696
    dd 0xa0042704    ; 092a4: s_add_f32 s4, s4, s39
    dd 0x3e080882    ; 092a8: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 092ac: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa0042c04    ; 092b0: s_add_f32 s4, s4, s44
    dd 0x500c0836    ; 092b4: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 092b8: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf870599    ; 092bc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0043004    ; 092c0: s_add_f32 s4, s4, s48
    dd 0xa0041304    ; 092c4: s_add_f32 s4, s4, s19
    dd 0xbf87059b    ; 092c8: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa004ff04, 0x1e3ce508    ; 092cc: s_add_f32 s4, s4, 0x1e3ce508
    dd 0xd6fc7c03, 0x042c0804    ; 092d4: v_div_scale_f32 v3, null, s4, s4, v11
    dd 0xd6fc6a0d, 0x042c090b    ; 092dc: v_div_scale_f32 v13, vcc_lo, v11, s4, v11
    dd 0xbf8702a2    ; 092e4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e1c5503    ; 092e8: v_rcp_f32_e32 v14, v3
    dd 0x7e000000    ; 092ec: v_nop
    dd 0xd613000f, 0x23ca1d03    ; 092f0: v_fma_f32 v15, -v3, v14, 1.0
    dd 0xbf870091    ; 092f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x561c1d0f    ; 092fc: v_fmac_f32_e32 v14, v15, v14
    dd 0x101e1d0d    ; 09300: v_mul_f32_e32 v15, v13, v14
    dd 0xbf870091    ; 09304: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130010, 0x24361f03    ; 09308: v_fma_f32 v16, -v3, v15, v13
    dd 0x561e1d10    ; 09310: v_fmac_f32_e32 v15, v16, v14
    dd 0xbf870091    ; 09314: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130003, 0x24361f03    ; 09318: v_fma_f32 v3, -v3, v15, v13
    dd 0xd6370003, 0x043e1d03    ; 09320: v_div_fmas_f32 v3, v3, v14, v15
    dd 0xbf870091    ; 09328: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270003, 0x042c0903    ; 0932c: v_div_fixup_f32 v3, v3, s4, v11
    dd 0x10060647    ; 09334: v_mul_f32_e32 v3, s71, v3
    dd 0xbfa10014    ; 09338: s_cbranch_scc0 20
    dd 0xbf880f9f    ; 0933c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05000000, 0x00000006    ; 09340: global_store_b32 v[6:7], v10, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 0934c: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 09358: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0935c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380818ff, 0x00011c00    ; 09360: v_or_b32_e32 v4, 0x11c00, v12
    dd 0x4a0a18ff, 0x00011d80    ; 09368: v_add_nc_u32_e32 v5, 0x11d80, v12
    dd 0xbf881f9f    ; 09370: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000a04    ; 09374: ds_store_b32 v4, v10
    dd 0xbf880f9f    ; 0937c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000305    ; 09380: ds_store_b32 v5, v3
    dd 0xbfa00008    ; 09388: s_branch 8
    dd 0xbf880f9f    ; 0938c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05080000, 0x00000006    ; 09390: global_store_b32 v[6:7], v10, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0939c: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 093a0: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 093ac: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 093b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32060483    ; 093b4: v_lshrrev_b32_e32 v3, 3, v2
    dd 0xd5180002, 0x02010302    ; 093b8: v_lshlrev_b32_e64 v2, v2, 1
    dd 0xbf870092    ; 093c0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3606068c    ; 093c4: v_and_b32_e32 v3, 12, v3
    dd 0xd6350003, 0x040d190a    ; 093c8: v_mad_u32 v3, v10, 12, v3
    dd 0xbf880f9f    ; 093d0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8286200, 0x00000203    ; 093d4: ds_or_b32 v3, v2 offset:25088
    dd 0x8c7e037e    ; 093dc: s_or_b32 exec_lo, exec_lo, s3
    dd 0x8b040107    ; 093e0: s_and_b32 s4, s7, s1
    dd 0xbe810018    ; 093e4: s_mov_b32 s1, s24
    dd 0xbe832004    ; 093e8: s_and_saveexec_b32 s3, s4
    dd 0xbfa50052    ; 093ec: s_cbranch_execz 82
    dd 0xbf88ff83    ; 093f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b0002, 0x04050d34    ; 093f4: v_mad_u32_u24 v2, v52, 6, v1
    dd 0x7e060280    ; 093fc: v_mov_b32_e32 v3, 0
    dd 0xa004801b    ; 09400: s_add_f32 s4, s27, 0
    dd 0x8b01217e    ; 09404: s_and_b32 s1, exec_lo, s33
    dd 0xbf870112    ; 09408: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x30140482    ; 0940c: v_lshlrev_b32_e32 v10, 2, v2
    dd 0x50080408    ; 09410: v_add_nc_u64_e32 v[4:5], s[8:9], v[2:3]
    dd 0xa0041f04    ; 09414: s_add_f32 s4, s4, s31
    dd 0xbf881f9f    ; 09418: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x0000080a    ; 0941c: ds_store_b32 v10, v8 offset:29696
    dd 0xa0042504    ; 09424: s_add_f32 s4, s4, s37
    dd 0x3e080882    ; 09428: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 0942c: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa0042904    ; 09430: s_add_f32 s4, s4, s41
    dd 0x500c0836    ; 09434: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 09438: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf870599    ; 0943c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0042e04    ; 09440: s_add_f32 s4, s4, s46
    dd 0xa0020204    ; 09444: s_add_f32 s2, s4, s2
    dd 0xbf87059b    ; 09448: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa002ff02, 0x1e3ce508    ; 0944c: s_add_f32 s2, s2, 0x1e3ce508
    dd 0xd6fc7c03, 0x04240402    ; 09454: v_div_scale_f32 v3, null, s2, s2, v9
    dd 0xd6fc6a0b, 0x04240509    ; 0945c: v_div_scale_f32 v11, vcc_lo, v9, s2, v9
    dd 0xbf8702a2    ; 09464: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e185503    ; 09468: v_rcp_f32_e32 v12, v3
    dd 0x7e000000    ; 0946c: v_nop
    dd 0xd613000d, 0x23ca1903    ; 09470: v_fma_f32 v13, -v3, v12, 1.0
    dd 0xbf870091    ; 09478: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5618190d    ; 0947c: v_fmac_f32_e32 v12, v13, v12
    dd 0x101a190b    ; 09480: v_mul_f32_e32 v13, v11, v12
    dd 0xbf870091    ; 09484: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000e, 0x242e1b03    ; 09488: v_fma_f32 v14, -v3, v13, v11
    dd 0x561a190e    ; 09490: v_fmac_f32_e32 v13, v14, v12
    dd 0xbf870091    ; 09494: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130003, 0x242e1b03    ; 09498: v_fma_f32 v3, -v3, v13, v11
    dd 0xd6370003, 0x04361903    ; 094a0: v_div_fmas_f32 v3, v3, v12, v13
    dd 0xbf870091    ; 094a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270003, 0x04240503    ; 094ac: v_div_fixup_f32 v3, v3, s2, v9
    dd 0x10060647    ; 094b4: v_mul_f32_e32 v3, s71, v3
    dd 0xbeea0001    ; 094b8: s_mov_b32 vcc_lo, s1
    dd 0xbfa30015    ; 094bc: s_cbranch_vccz 21
    dd 0xbf880f9f    ; 094c0: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04000000, 0x00000006    ; 094c4: global_store_b32 v[6:7], v8, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 094d0: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 094dc: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 094e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380814ff, 0x00011c00    ; 094e4: v_or_b32_e32 v4, 0x11c00, v10
    dd 0x4a0a14ff, 0x00011d80    ; 094ec: v_add_nc_u32_e32 v5, 0x11d80, v10
    dd 0x8c017e18    ; 094f4: s_or_b32 s1, s24, exec_lo
    dd 0xbf881f9f    ; 094f8: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000804    ; 094fc: ds_store_b32 v4, v8
    dd 0xbf880f9f    ; 09504: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000305    ; 09508: ds_store_b32 v5, v3
    dd 0xbfa00009    ; 09510: s_branch 9
    dd 0xbf880f9f    ; 09514: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04080000, 0x00000006    ; 09518: global_store_b32 v[6:7], v8, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 09524: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 09528: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0x8c017e18    ; 09534: s_or_b32 s1, s24, exec_lo
    dd 0xbfc50000    ; 09538: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 0953c: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbf8704a9    ; 09540: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x91027e18    ; 09544: s_and_not1_b32 s2, s24, exec_lo
    dd 0x8b017e01    ; 09548: s_and_b32 s1, s1, exec_lo
    dd 0x8c180102    ; 0954c: s_or_b32 s24, s2, s1
    dd 0x8c7e197e    ; 09550: s_or_b32 exec_lo, exec_lo, s25
    dd 0xbe812018    ; 09554: s_and_saveexec_b32 s1, s24
    dd 0xbfa5000c    ; 09558: s_cbranch_execz 12
    dd 0xbf88ff83    ; 0955c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32060483    ; 09560: v_lshrrev_b32_e32 v3, 3, v2
    dd 0xd5180002, 0x02010302    ; 09564: v_lshlrev_b32_e64 v2, v2, 1
    dd 0xbf870092    ; 0956c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360606ff, 0x1ffffffc    ; 09570: v_and_b32_e32 v3, 0x1ffffffc, v3
    dd 0xd6350003, 0x040d1908    ; 09578: v_mad_u32 v3, v8, 12, v3
    dd 0xbf880f9f    ; 09580: s_wait_alu depctr_va_vdst(0)
    dd 0xd8286200, 0x00000203    ; 09584: ds_or_b32 v3, v2 offset:25088
    dd 0x8c7e017e    ; 0958c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 09590: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 09594: s_barrier_signal -1
    dd 0x8502823d    ; 09598: s_lshr_b32 s2, s61, 2
    dd 0x96043c3d    ; 0959c: s_mul_i32 s4, s61, s60
    dd 0xbf94ffff    ; 095a0: s_barrier_wait 0xffff
    dd 0xbe81007e    ; 095a4: s_mov_b32 s1, exec_lo
    dd 0x7d980002    ; 095a8: v_cmpx_gt_u32_e32 s2, v0
    dd 0xbfa50047    ; 095ac: s_cbranch_execz 71
    dd 0xbf88ff83    ; 095b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x161400b0    ; 095b4: v_mul_u32_u24_e32 v10, 48, v0
    dd 0xbe850080    ; 095b8: s_mov_b32 s5, 0
    dd 0x86459f44    ; 095bc: s_ashr_i32 s69, s68, 31
    dd 0x84868204    ; 095c0: s_lshl_b64 s[6:7], s[4:5], 2
    dd 0xbe830005    ; 095c4: s_mov_b32 s3, s5
    dd 0xa9860632    ; 095c8: s_add_nc_u64 s[6:7], s[50:51], s[6:7]
    dd 0xbf880f9f    ; 095cc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6200, 0x0200000a    ; 095d0: ds_load_b128 v[2:5], v10 offset:25088
    dd 0xdbfc6210, 0x0600000a    ; 095d8: ds_load_b128 v[6:9], v10 offset:25104
    dd 0xbf88ff83    ; 095e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc6220, 0x0a00000a    ; 095e4: ds_load_b128 v[10:13], v10 offset:25120
    dd 0xaa820244    ; 095ec: s_mul_u64 s[2:3], s[68:69], s[2:3]
    dd 0xbf870499    ; 095f0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x84828202    ; 095f4: s_lshl_b64 s[2:3], s[2:3], 2
    dd 0xa9820206    ; 095f8: s_add_nc_u64 s[2:3], s[6:7], s[2:3]
    dd 0xbfc60002    ; 095fc: s_wait_dscnt 0x2
    dd 0xd71e0005, 0x02010105    ; 09600: v_bcnt_u32_b32 v5, v5, 0
    dd 0xbfc60001    ; 09608: s_wait_dscnt 0x1
    dd 0xd71e0008, 0x02010108    ; 0960c: v_bcnt_u32_b32 v8, v8, 0
    dd 0xbfc60000    ; 09614: s_wait_dscnt 0x0
    dd 0xd71e000b, 0x0201010b    ; 09618: v_bcnt_u32_b32 v11, v11, 0
    dd 0xd71e0002, 0x02010102    ; 09620: v_bcnt_u32_b32 v2, v2, 0
    dd 0xd71e000c, 0x0201010c    ; 09628: v_bcnt_u32_b32 v12, v12, 0
    dd 0xd71e0009, 0x02010109    ; 09630: v_bcnt_u32_b32 v9, v9, 0
    dd 0xd71e0006, 0x02010106    ; 09638: v_bcnt_u32_b32 v6, v6, 0
    dd 0xd71e0003, 0x02010103    ; 09640: v_bcnt_u32_b32 v3, v3, 0
    dd 0xd71e000d, 0x0201010d    ; 09648: v_bcnt_u32_b32 v13, v13, 0
    dd 0xbf88ff83    ; 09650: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd71e000a, 0x0201010a    ; 09654: v_bcnt_u32_b32 v10, v10, 0
    dd 0xd71e0007, 0x02010107    ; 0965c: v_bcnt_u32_b32 v7, v7, 0
    dd 0xd71e0004, 0x02010104    ; 09664: v_bcnt_u32_b32 v4, v4, 0
    dd 0xd655000b, 0x0436170c    ; 0966c: v_add3_u32 v11, v12, v11, v13
    dd 0xbf870214    ; 09674: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550008, 0x042a1109    ; 09678: v_add3_u32 v8, v9, v8, v10
    dd 0xd6550005, 0x041e0b06    ; 09680: v_add3_u32 v5, v6, v5, v7
    dd 0xbf870214    ; 09688: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550003, 0x04120503    ; 0968c: v_add3_u32 v3, v3, v2, v4
    dd 0xd7380002, 0x02021688    ; 09694: v_lshlrev_b16 v2.l, 8, v11.l
    dd 0xbf870113    ; 0969c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7384002, 0x02020a88    ; 096a0: v_lshlrev_b16 v2.h, 8, v5.l op_sel:[0,0,1]
    dd 0xd7634003, 0x02020508    ; 096a8: v_or_b16 v3.h, v8.l, v2.l op_sel:[0,0,1]
    dd 0xbf870002    ; 096b0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd7631003, 0x02020503    ; 096b4: v_or_b16 v3.l, v3.l, v2.h op_sel:[0,1,0]
    dd 0xbf880f9f    ; 096bc: s_wait_alu depctr_va_vdst(0)
    dd 0xee068002, 0x01890000, 0x00000000    ; 096c0: global_store_b32 v0, v3, s[2:3] scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 096cc: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 096d0: s_or_b32 exec_lo, exec_lo, s1
    dd 0x964b3e4b    ; 096d4: s_mul_i32 s75, s75, s62
    dd 0xbf870009    ; 096d8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd4430001, 0x0202004b    ; 096dc: v_cmp_le_i32_e64 s1, s75, v0
    dd 0xbe82007e    ; 096e4: s_mov_b32 s2, exec_lo
    dd 0x7d88004b    ; 096e8: v_cmpx_gt_i32_e32 s75, v0
    dd 0xbfa50077    ; 096ec: s_cbranch_execz 119
    dd 0xbf88ff83    ; 096f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf448082, 0x00000080, 0x04000002    ; 096f4: v_dual_lshlrev_b32 v2, 2, v0 :: v_dual_mov_b32 v4, 0
    dd 0xbf880f9f    ; 09700: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d87400, 0x03000002    ; 09704: ds_load_b32 v3, v2 offset:29696
    dd 0xbe83007e    ; 0970c: s_mov_b32 s3, exec_lo
    dd 0x7d9a6680    ; 09710: v_cmpx_ne_u32_e32 0, v51
    dd 0xbfa50044    ; 09714: s_cbranch_execz 68
    dd 0xca100080, 0x04040080    ; 09718: v_dual_mov_b32 v4, 0 :: v_dual_mov_b32 v5, 0
    dd 0xbe8600c1    ; 09720: s_mov_b32 s6, -1
    dd 0xbe85007e    ; 09724: s_mov_b32 s5, exec_lo
    dd 0x7d9a6681    ; 09728: v_cmpx_ne_u32_e32 1, v51
    dd 0xbfa50022    ; 0972c: s_cbranch_execz 34
    dd 0xbfc60000    ; 09730: s_wait_dscnt 0x0
    dd 0xd72c0006, 0x02011903    ; 09734: v_mul_lo_u32 v6, v3, 12
    dd 0xcf212080, 0x00000086, 0x05403304    ; 0973c: v_dual_mov_b32 v4, 0 :: v_dual_bitop2_b32 v5, 6, v51 bitop3:0x40
    dd 0x7e0e0280    ; 09748: v_mov_b32_e32 v7, 0
    dd 0xbe860080    ; 0974c: s_mov_b32 s6, 0
    dd 0xbf870002    ; 09750: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e100305    ; 09754: v_mov_b32_e32 v8, v5
    dd 0xbf88ff83    ; 09758: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870114    ; 0975c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a120cff, 0x00006200    ; 09760: v_add_nc_u32_e32 v9, 0x6200, v6
    dd 0xcf410088, 0x000600c2, 0x08000806    ; 09768: v_dual_add_nc_u32 v6, 8, v6 :: v_dual_add_nc_u32 v8, -2, v8
    dd 0xbf881f9f    ; 09774: s_wait_alu depctr_va_vdst(1)
    dd 0xd8dc0100, 0x0a000009    ; 09778: ds_load_2addr_b32 v[10:11], v9 offset1:1
    dd 0x7c941080    ; 09780: v_cmp_eq_u32_e32 vcc_lo, 0, v8
    dd 0x8c06066a    ; 09784: s_or_b32 s6, vcc_lo, s6
    dd 0xbfc60000    ; 09788: s_wait_dscnt 0x0
    dd 0xd71e0007, 0x02020f0b    ; 0978c: v_bcnt_u32_b32 v7, v11, v7
    dd 0xd71e0004, 0x0202090a    ; 09794: v_bcnt_u32_b32 v4, v10, v4
    dd 0x917e067e    ; 0979c: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6ffed    ; 097a0: s_cbranch_execnz 65517
    dd 0x8c7e067e    ; 097a4: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870001    ; 097a8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a080f04    ; 097ac: v_add_nc_u32_e32 v4, v4, v7
    dd 0x7c9a0b33    ; 097b0: v_cmp_ne_u32_e32 vcc_lo, v51, v5
    dd 0x92067e6a    ; 097b4: s_or_not1_b32 s6, vcc_lo, exec_lo
    dd 0x8c7e057e    ; 097b8: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbe852006    ; 097bc: s_and_saveexec_b32 s5, s6
    dd 0xbfa50017    ; 097c0: s_cbranch_execz 23
    dd 0xcf454082, 0x00050133, 0x05000506    ; 097c4: v_dual_lshlrev_b32 v6, 2, v5 :: v_dual_sub_nc_u32 v5, v51, v5
    dd 0xbe860080    ; 097d0: s_mov_b32 s6, 0
    dd 0xbfc60000    ; 097d4: s_wait_dscnt 0x0
    dd 0xbf870001    ; 097d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6350006, 0x04191903    ; 097dc: v_mad_u32 v6, v3, 12, v6
    dd 0xbf870002    ; 097e4: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4a0a0ac1    ; 097e8: v_add_nc_u32_e32 v5, -1, v5
    dd 0xbf881f9f    ; 097ec: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d86200, 0x07000006    ; 097f0: ds_load_b32 v7, v6 offset:25088
    dd 0xbf88ff83    ; 097f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0c0c84    ; 097fc: v_add_nc_u32_e32 v6, 4, v6
    dd 0x7c940a80    ; 09800: v_cmp_eq_u32_e32 vcc_lo, 0, v5
    dd 0x8c06066a    ; 09804: s_or_b32 s6, vcc_lo, s6
    dd 0xbfc60000    ; 09808: s_wait_dscnt 0x0
    dd 0xd71e0004, 0x02020907    ; 0980c: v_bcnt_u32_b32 v4, v7, v4
    dd 0x917e067e    ; 09814: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6fff2    ; 09818: s_cbranch_execnz 65522
    dd 0x8c7e067e    ; 0981c: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870009    ; 09820: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c7e057e    ; 09824: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf8700c9    ; 09828: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x8c7e037e    ; 0982c: s_or_b32 exec_lo, exec_lo, s3
    dd 0x300a6682    ; 09830: v_lshlrev_b32_e32 v5, 2, v51
    dd 0x8b6a217e    ; 09834: s_and_b32 vcc_lo, exec_lo, s33
    dd 0xbfc60000    ; 09838: s_wait_dscnt 0x0
    dd 0xd6350003, 0x04151903    ; 0983c: v_mad_u32 v3, v3, 12, v5
    dd 0xbf880f9f    ; 09844: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d86200, 0x03000003    ; 09848: ds_load_b32 v3, v3 offset:25088
    dd 0xbfc60000    ; 09850: s_wait_dscnt 0x0
    dd 0xd6100001, 0x04050103    ; 09854: v_bfe_u32 v1, v3, 0, v1
    dd 0xbf870001    ; 0985c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd71e0001, 0x02020901    ; 09860: v_bcnt_u32_b32 v1, v1, v4
    dd 0xbfa30007    ; 09868: s_cbranch_vccz 7
    dd 0xbf88ff87    ; 0986c: s_wait_alu depctr_vm_vsrc(1)
    dd 0x4a0404ff, 0x00011f00    ; 09870: v_add_nc_u32_e32 v2, 0x11f00, v2
    dd 0xbf880f9f    ; 09878: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000102    ; 0987c: ds_store_b32 v2, v1
    dd 0xbfa00011    ; 09884: s_branch 17
    dd 0xbe850080    ; 09888: s_mov_b32 s5, 0
    dd 0x96063d4a    ; 0988c: s_mul_i32 s6, s74, s61
    dd 0x84888204    ; 09890: s_lshl_b64 s[8:9], s[4:5], 2
    dd 0xbe8a003e    ; 09894: s_mov_b32 s10, s62
    dd 0xa9880832    ; 09898: s_add_nc_u64 s[8:9], s[50:51], s[8:9]
    dd 0xbe870005    ; 0989c: s_mov_b32 s7, s5
    dd 0xbe8b0005    ; 098a0: s_mov_b32 s11, s5
    dd 0x84868206    ; 098a4: s_lshl_b64 s[6:7], s[6:7], 2
    dd 0xaa8a0a42    ; 098a8: s_mul_u64 s[10:11], s[66:67], s[10:11]
    dd 0xa9860608    ; 098ac: s_add_nc_u64 s[6:7], s[8:9], s[6:7]
    dd 0x8488820a    ; 098b0: s_lshl_b64 s[8:9], s[10:11], 2
    dd 0xbf870009    ; 098b4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9860806    ; 098b8: s_add_nc_u64 s[6:7], s[6:7], s[8:9]
    dd 0xbf880f9f    ; 098bc: s_wait_alu depctr_va_vdst(0)
    dd 0xee068006, 0x00890000, 0x00000000    ; 098c0: global_store_b32 v0, v1, s[6:7] scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 098cc: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 098d0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc10000    ; 098d4: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 098d8: s_barrier_signal -1
    dd 0x8b027e21    ; 098dc: s_and_b32 s2, s33, exec_lo
    dd 0xbf94ffff    ; 098e0: s_barrier_wait 0xffff
    dd 0xbfa10787    ; 098e4: s_cbranch_scc0 1927
    dd 0xbf08903c    ; 098e8: s_cmp_gt_u32 s60, 16
    dd 0x980280c1    ; 098ec: s_cselect_b32 s2, -1, 0
    dd 0xbf870499    ; 098f0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b030200    ; 098f4: s_and_b32 s3, s0, s2
    dd 0xbe822003    ; 098f8: s_and_saveexec_b32 s2, s3
    dd 0xbfa5001f    ; 098fc: s_cbranch_execz 31
    dd 0xbf88ff83    ; 09900: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 09904: v_mov_b32_e32 v1, 0
    dd 0x8703c14a    ; 09908: s_lshl1_add_u32 s3, s74, -1
    dd 0x8105c14a    ; 0990c: s_add_co_i32 s5, s74, -1
    dd 0x7e040203    ; 09910: v_mov_b32_e32 v2, s3
    dd 0xbf880f9f    ; 09914: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x01180002, 0x00000001    ; 09918: global_atomic_inc_u32 v2, v1, v2, s[52:53] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc00000    ; 09924: s_wait_loadcnt 0x0
    dd 0x7c9a0405    ; 09928: v_cmp_ne_u32_e32 vcc_lo, s5, v2
    dd 0xbfc50000    ; 0992c: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 09930: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50011    ; 09934: s_cbranch_execz 17
    dd 0xbf88ff83    ; 09938: s_wait_alu depctr_vm_vsrc(0)
    dd 0xee050034, 0x00080001, 0x00000001    ; 0993c: global_load_b32 v1, v1, s[52:53] scope:SCOPE_DEV
    dd 0xbfc00000    ; 09948: s_wait_loadcnt 0x0
    dd 0x7c96024a    ; 0994c: v_cmp_le_u32_e32 vcc_lo, s74, v1
    dd 0xbfa4000a    ; 09950: s_cbranch_vccnz 10
    dd 0xbf88ff83    ; 09954: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 09958: v_mov_b32_e32 v1, 0
    dd 0xbf830000    ; 0995c: s_sleep 0
    dd 0xbf880f9f    ; 09960: s_wait_alu depctr_va_vdst(0)
    dd 0xee050034, 0x00080002, 0x00000001    ; 09964: global_load_b32 v2, v1, s[52:53] scope:SCOPE_DEV
    dd 0xbfc00000    ; 09970: s_wait_loadcnt 0x0
    dd 0x7c98044a    ; 09974: v_cmp_gt_u32_e32 vcc_lo, s74, v2
    dd 0xbfa4fff8    ; 09978: s_cbranch_vccnz 65528
    dd 0x8c7e027e    ; 0997c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 09980: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 09984: s_barrier_signal -1
    dd 0xbf94ffff    ; 09988: s_barrier_wait 0xffff
    dd 0xbfc10000    ; 0998c: s_wait_storecnt 0x0
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 09990: global_inv scope:SCOPE_SE
    dd 0xbfc00000    ; 0999c: s_wait_loadcnt 0x0
    dd 0xbf08903c    ; 099a0: s_cmp_gt_u32 s60, 16
    dd 0x980280c1    ; 099a4: s_cselect_b32 s2, -1, 0
    dd 0xbf870499    ; 099a8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b022102    ; 099ac: s_and_b32 s2, s2, s33
    dd 0x8b030200    ; 099b0: s_and_b32 s3, s0, s2
    dd 0xbf870009    ; 099b4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe822003    ; 099b8: s_and_saveexec_b32 s2, s3
    dd 0xbfa50009    ; 099bc: s_cbranch_execz 9
    dd 0xbf88ff83    ; 099c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 099c4: v_mov_b32_e32 v1, 0
    dd 0x8703c14a    ; 099c8: s_lshl1_add_u32 s3, s74, -1
    dd 0xbf870009    ; 099cc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e040203    ; 099d0: v_mov_b32_e32 v2, s3
    dd 0xbf880f9f    ; 099d4: s_wait_alu depctr_va_vdst(0)
    dd 0xee0fc034, 0x01080000, 0x00000001    ; 099d8: global_atomic_inc_u32 v1, v2, s[52:53] scope:SCOPE_DEV
    dd 0xbfc50000    ; 099e4: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 099e8: s_or_b32 exec_lo, exec_lo, s2
    dd 0x850c843d    ; 099ec: s_lshr_b32 s12, s61, 4
    dd 0x8102874a    ; 099f0: s_add_co_i32 s2, s74, 7
    dd 0xbe850080    ; 099f4: s_mov_b32 s5, 0
    dd 0x960d4a0c    ; 099f8: s_mul_i32 s13, s12, s74
    dd 0x8b0eff02, 0x000001f8    ; 099fc: s_and_b32 s14, s2, 0x1f8
    dd 0x84888204    ; 09a04: s_lshl_b64 s[8:9], s[4:5], 2
    dd 0x960e0c0e    ; 09a08: s_mul_i32 s14, s14, s12
    dd 0xa98a0832    ; 09a0c: s_add_nc_u64 s[10:11], s[50:51], s[8:9]
    dd 0xbf08ff0e, 0x00000100    ; 09a10: s_cmp_gt_u32 s14, 0x100
    dd 0xbfa10222    ; 09a18: s_cbranch_scc0 546
    dd 0xbf08ff0e, 0x00000200    ; 09a1c: s_cmp_gt_u32 s14, 0x200
    dd 0xbfa10221    ; 09a24: s_cbranch_scc0 545
    dd 0xbe8200c1    ; 09a28: s_mov_b32 s2, -1
    dd 0xbf08ff0e, 0x00000300    ; 09a2c: s_cmp_gt_u32 s14, 0x300
    dd 0xbfa1009d    ; 09a34: s_cbranch_scc0 157
    dd 0xbe8f007e    ; 09a38: s_mov_b32 s15, exec_lo
    dd 0x7d98000e    ; 09a3c: v_cmpx_gt_u32_e32 s14, v0
    dd 0xbfa50098    ; 09a40: s_cbranch_execz 152
    dd 0xbe82650c    ; 09a44: s_cvt_f32_u32 s2, s12
    dd 0x81900c80    ; 09a48: s_sub_co_i32 s16, 0, s12
    dd 0x8403850c    ; 09a4c: s_lshl_b32 s3, s12, 5
    dd 0xbf8702d9    ; 09a50: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(TRANS32_DEP_1)
    dd 0xd6840002, 0x02010002    ; 09a54: v_s_rcp_f32 s2, s2
    dd 0x819103ff, 0x00000300    ; 09a5c: s_sub_co_i32 s17, 0x300, s3
    dd 0xbf88ff83    ; 09a64: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf451082, 0x00000085, 0x06000001    ; 09a68: v_dual_lshlrev_b32 v1, 2, v0 :: v_dual_lshlrev_b32 v6, 5, v0
    dd 0xcf208080, 0x00000100, 0x07000003    ; 09a74: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v7, v0
    dd 0xa202ff02, 0x4f7ffffe    ; 09a80: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbf87059b    ; 09a88: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe826702    ; 09a8c: s_cvt_u32_f32 s2, s2
    dd 0x96030210    ; 09a90: s_mul_i32 s3, s16, s2
    dd 0xbf870499    ; 09a94: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96830302    ; 09a98: s_mul_hi_u32 s3, s2, s3
    dd 0x81040302    ; 09a9c: s_add_co_i32 s4, s2, s3
    dd 0xbf870009    ; 09aa0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd6fa0004, 0x02000900    ; 09aa4: v_mad_nc_u64_u32 v[4:5], v0, s4, 0
    dd 0x84868804    ; 09aac: s_lshl_b64 s[6:7], s[4:5], 8
    dd 0xbf88ff83    ; 09ab0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8701c1    ; 09ab4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xd635000c, 0x041e0a10    ; 09ab8: v_mad_u32 v12, s16, v5, v7
    dd 0x7e046f05    ; 09ac0: v_not_b32_e32 v2, v5
    dd 0x7c980e0d    ; 09ac4: v_cmp_gt_u32_e32 vcc_lo, s13, v7
    dd 0x4a140a81    ; 09ac8: v_add_nc_u32_e32 v10, 1, v5
    dd 0xd635000d, 0x041e040c    ; 09acc: v_mad_u32 v13, s12, v2, v7
    dd 0xca600280, 0x02060eff, 0x00000100    ; 09ad4: v_dual_cndmask_b32 v2, 0, v1 :: v_dual_add_nc_u32 v7, 0x100, v7
    dd 0x4a0202ff, 0x00000400    ; 09ae0: v_add_nc_u32_e32 v1, 0x400, v1
    dd 0xd44b0002, 0x0202180c    ; 09ae8: v_cmp_le_u32_e64 s2, s12, v12
    dd 0xbf870213    ; 09af0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6520008, 0x00290502    ; 09af4: v_lshl_add_u64 v[8:9], v[2:3], 2, s[10:11]
    dd 0xd44b0003, 0x02020e0e    ; 09afc: v_cmp_le_u32_e64 s3, s14, v7
    dd 0xbf870003    ; 09b04: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010002, 0x000a1505    ; 09b08: v_cndmask_b32_e64 v2, v5, v10, s2
    dd 0x50080806    ; 09b10: v_add_nc_u64_e32 v[4:5], s[6:7], v[4:5]
    dd 0xbf880f9f    ; 09b14: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000008, 0x00000008    ; 09b18: global_load_b128 v[8:11], v[8:9], off
    dd 0xd501000c, 0x000a1b0c    ; 09b24: v_cndmask_b32_e64 v12, v12, v13, s2
    dd 0x8c050503    ; 09b2c: s_or_b32 s5, s3, s5
    dd 0x4a1a0481    ; 09b30: v_add_nc_u32_e32 v13, 1, v2
    dd 0xbf870092    ; 09b34: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd44b0002, 0x0202180c    ; 09b38: v_cmp_le_u32_e64 s2, s12, v12
    dd 0xd5010002, 0x000a1b02    ; 09b40: v_cndmask_b32_e64 v2, v2, v13, s2
    dd 0xbf870001    ; 09b48: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6350002, 0x041a0411    ; 09b4c: v_mad_u32 v2, s17, v2, v6
    dd 0xbe8200ff, 0x00002000    ; 09b54: s_mov_b32 s2, 0x2000
    dd 0xbfc00000    ; 09b5c: s_wait_loadcnt 0x0
    dd 0xbfc50000    ; 09b60: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 09b64: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf409002, 0x00060080, 0x086a0806    ; 09b68: v_dual_add_nc_u32 v6, s2, v6 :: v_dual_cndmask_b32 v8, 0, v8, vcc_lo
    dd 0xca521280, 0x090a1480    ; 09b74: v_dual_cndmask_b32 v9, 0, v9 :: v_dual_cndmask_b32 v10, 0, v10
    dd 0xbf870002    ; 09b7c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca6a1680, 0x0b0c1088    ; 09b80: v_dual_cndmask_b32 v11, 0, v11 :: v_dual_lshrrev_b32 v12, 8, v8
    dd 0xcf455088, 0x00080090, 0x0f00080d    ; 09b88: v_dual_lshlrev_b32 v13, 8, v8 :: v_dual_lshrrev_b32 v15, 16, v8
    dd 0xbe8200ff, 0x000000ff    ; 09b94: s_mov_b32 s2, 0xff
    dd 0xbf870483    ; 09b9c: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00090002, 0x0840080e    ; 09ba0: v_dual_lshrrev_b32 v14, 8, v9 :: v_dual_bitop2_b32 v8, s2, v8 bitop3:0x40
    dd 0xcf455088, 0x00090090, 0x11000910    ; 09bac: v_dual_lshlrev_b32 v16, 8, v9 :: v_dual_lshrrev_b32 v17, 16, v9
    dd 0xbe8200ff, 0x000000ff    ; 09bb8: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 09bc0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x000a0002, 0x09400912    ; 09bc4: v_dual_lshrrev_b32 v18, 8, v10 :: v_dual_bitop2_b32 v9, s2, v9 bitop3:0x40
    dd 0xcf455088, 0x000a0090, 0x14000a13    ; 09bd0: v_dual_lshlrev_b32 v19, 8, v10 :: v_dual_lshrrev_b32 v20, 16, v10
    dd 0xbe8200ff, 0x000000ff    ; 09bdc: s_mov_b32 s2, 0xff
    dd 0xcf552088, 0x000b0002, 0x15400a16    ; 09be4: v_dual_lshrrev_b32 v22, 8, v11 :: v_dual_bitop2_b32 v21, s2, v10 bitop3:0x40
    dd 0xcf455088, 0x000b0090, 0x18000b17    ; 09bf0: v_dual_lshlrev_b32 v23, 8, v11 :: v_dual_lshrrev_b32 v24, 16, v11
    dd 0x361616ff, 0x000000ff    ; 09bfc: v_and_b32_e32 v11, 0xff, v11
    dd 0x363218ff, 0x00ff0000    ; 09c04: v_and_b32_e32 v25, 0xff0000, v12
    dd 0xd6570008, 0x0421ff0d, 0x00ff0000    ; 09c0c: v_and_or_b32 v8, v13, 0xff0000, v8
    dd 0x361a1cff, 0x00ff0000    ; 09c18: v_and_b32_e32 v13, 0xff0000, v14
    dd 0xd657000a, 0x0425ff10, 0x00ff0000    ; 09c20: v_and_or_b32 v10, v16, 0xff0000, v9
    dd 0x362024ff, 0x00ff0000    ; 09c2c: v_and_b32_e32 v16, 0xff0000, v18
    dd 0xd657000c, 0x0455ff13, 0x00ff0000    ; 09c34: v_and_or_b32 v12, v19, 0xff0000, v21
    dd 0x36242cff, 0x00ff0000    ; 09c40: v_and_b32_e32 v18, 0xff0000, v22
    dd 0xd657000e, 0x042dff17, 0x00ff0000    ; 09c48: v_and_or_b32 v14, v23, 0xff0000, v11
    dd 0xd6570009, 0x0465ff0f, 0x000000ff    ; 09c54: v_and_or_b32 v9, v15, 0xff, v25
    dd 0xd657000b, 0x0435ff11, 0x000000ff    ; 09c60: v_and_or_b32 v11, v17, 0xff, v13
    dd 0xd657000d, 0x0441ff14, 0x000000ff    ; 09c6c: v_and_or_b32 v13, v20, 0xff, v16
    dd 0xd657000f, 0x0449ff18, 0x000000ff    ; 09c78: v_and_or_b32 v15, v24, 0xff, v18
    dd 0xbf882f9f    ; 09c84: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c7400, 0x00000802    ; 09c88: ds_store_b128 v2, v[8:11] offset:29696
    dd 0xbf880f9f    ; 09c90: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7410, 0x00000c02    ; 09c94: ds_store_b128 v2, v[12:15] offset:29712
    dd 0x917e057e    ; 09c9c: s_and_not1_b32 exec_lo, exec_lo, s5
    dd 0xbfa6ff83    ; 09ca0: s_cbranch_execnz 65411
    dd 0x8c7e0f7e    ; 09ca4: s_or_b32 exec_lo, exec_lo, s15
    dd 0xbe820080    ; 09ca8: s_mov_b32 s2, 0
    dd 0xbe860080    ; 09cac: s_mov_b32 s6, 0
    dd 0x8b027e02    ; 09cb0: s_and_b32 s2, s2, exec_lo
    dd 0xbfa1017f    ; 09cb4: s_cbranch_scc0 383
    dd 0xbf88ff83    ; 09cb8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380200ff, 0x00000100    ; 09cbc: v_or_b32_e32 v1, 0x100, v0
    dd 0x380e00ff, 0x00000200    ; 09cc4: v_or_b32_e32 v7, 0x200, v0
    dd 0xd44c0002, 0x0202000d    ; 09ccc: v_cmp_gt_u32_e64 s2, s13, v0
    dd 0x30040082    ; 09cd4: v_lshlrev_b32_e32 v2, 2, v0
    dd 0xbe850080    ; 09cd8: s_mov_b32 s5, 0
    dd 0xd44c0003, 0x0202020e    ; 09cdc: v_cmp_gt_u32_e64 s3, s14, v1
    dd 0x7c980e0d    ; 09ce4: v_cmp_gt_u32_e32 vcc_lo, s13, v7
    dd 0xbf8700b3    ; 09ce8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xcf449082, 0x00070080, 0x02020203    ; 09cec: v_dual_lshlrev_b32 v3, 2, v7 :: v_dual_cndmask_b32 v2, 0, v2, s2
    dd 0xbe84650c    ; 09cf8: s_cvt_f32_u32 s4, s12
    dd 0x81870c80    ; 09cfc: s_sub_co_i32 s7, 0, s12
    dd 0x02060680    ; 09d00: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xbf870099    ; 09d04: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6840004, 0x02010004    ; 09d08: v_s_rcp_f32 s4, s4
    dd 0xcf451082, 0x00020082, 0x03000302    ; 09d10: v_dual_lshlrev_b32 v2, 2, v2 :: v_dual_lshlrev_b32 v3, 2, v3
    dd 0xbf880f9f    ; 09d1c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000008, 0x00000002    ; 09d20: global_load_b128 v[8:11], v2, s[10:11]
    dd 0xa204ff04, 0x4f7ffffe    ; 09d2c: s_mul_f32 s4, s4, 0x4f7ffffe
    dd 0xbf88ff83    ; 09d34: s_wait_alu depctr_vm_vsrc(0)
    dd 0xee05c00a, 0x00000002, 0x00000003    ; 09d38: global_load_b128 v[2:5], v3, s[10:11]
    dd 0xbe846704    ; 09d44: s_cvt_u32_f32 s4, s4
    dd 0xbf87049b    ; 09d48: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96070407    ; 09d4c: s_mul_i32 s7, s7, s4
    dd 0x96870704    ; 09d50: s_mul_hi_u32 s7, s4, s7
    dd 0xbf870499    ; 09d54: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81070704    ; 09d58: s_add_co_i32 s7, s4, s7
    dd 0xd72d0006, 0x02000f00    ; 09d5c: v_mul_hi_u32 v6, v0, s7
    dd 0xbf870091    ; 09d64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c000c, 0x02001906    ; 09d68: v_mul_lo_u32 v12, v6, s12
    dd 0xcf414081, 0x00060100, 0x0c000c0d    ; 09d70: v_dual_add_nc_u32 v13, 1, v6 :: v_dual_sub_nc_u32 v12, v0, v12
    dd 0xbf8700a1    ; 09d7c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0004, 0x0202180c    ; 09d80: v_cmp_le_u32_e64 s4, s12, v12
    dd 0x4e1c180c    ; 09d88: v_subrev_nc_u32_e32 v14, s12, v12
    dd 0xcf249106, 0x040d010c, 0x0c040e06    ; 09d8c: v_dual_cndmask_b32 v6, v6, v13, s4 :: v_dual_cndmask_b32 v12, v12, v14, s4
    dd 0xbf870111    ; 09d98: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a1a0c81    ; 09d9c: v_add_nc_u32_e32 v13, 1, v6
    dd 0xd44b0004, 0x0202180c    ; 09da0: v_cmp_le_u32_e64 s4, s12, v12
    dd 0xbf870091    ; 09da8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x00121b06    ; 09dac: v_cndmask_b32_e64 v6, v6, v13, s4
    dd 0xd72c000c, 0x02001906    ; 09db4: v_mul_lo_u32 v12, v6, s12
    dd 0xbf870091    ; 09dbc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c181900    ; 09dc0: v_sub_nc_u32_e32 v12, v0, v12
    dd 0x30181885    ; 09dc4: v_lshlrev_b32_e32 v12, 5, v12
    dd 0xbf870141    ; 09dc8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd60b0006, 0x0431ff06, 0x00000300    ; 09dcc: v_mad_u32_u24 v6, v6, 0x300, v12
    dd 0xbfc00001    ; 09dd8: s_wait_loadcnt 0x1
    dd 0xcf249080, 0x02080080, 0x09020908    ; 09ddc: v_dual_cndmask_b32 v8, 0, v8, s2 :: v_dual_cndmask_b32 v9, 0, v9, s2
    dd 0xcf249080, 0x020a0080, 0x0b020b0a    ; 09de8: v_dual_cndmask_b32 v10, 0, v10, s2 :: v_dual_cndmask_b32 v11, 0, v11, s2
    dd 0xcf551088, 0x00080088, 0x0d00080c    ; 09df4: v_dual_lshrrev_b32 v12, 8, v8 :: v_dual_lshlrev_b32 v13, 8, v8
    dd 0xbe8200ff, 0x000000ff    ; 09e00: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 09e08: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00080002, 0x0840080f    ; 09e0c: v_dual_lshrrev_b32 v15, 16, v8 :: v_dual_bitop2_b32 v8, s2, v8 bitop3:0x40
    dd 0xcf551088, 0x00090088, 0x1000090e    ; 09e18: v_dual_lshrrev_b32 v14, 8, v9 :: v_dual_lshlrev_b32 v16, 8, v9
    dd 0xbe8200ff, 0x000000ff    ; 09e24: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00090002, 0x09400911    ; 09e2c: v_dual_lshrrev_b32 v17, 16, v9 :: v_dual_bitop2_b32 v9, s2, v9 bitop3:0x40
    dd 0xcf551088, 0x000a0088, 0x13000a12    ; 09e38: v_dual_lshrrev_b32 v18, 8, v10 :: v_dual_lshlrev_b32 v19, 8, v10
    dd 0xbe8200ff, 0x000000ff    ; 09e44: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 09e4c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x000a0002, 0x15400a14    ; 09e50: v_dual_lshrrev_b32 v20, 16, v10 :: v_dual_bitop2_b32 v21, s2, v10 bitop3:0x40
    dd 0xcf551088, 0x000b0088, 0x17000b16    ; 09e5c: v_dual_lshrrev_b32 v22, 8, v11 :: v_dual_lshlrev_b32 v23, 8, v11
    dd 0xbe8200ff, 0x000000ff    ; 09e68: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x000b0002, 0x0b400b18    ; 09e70: v_dual_lshrrev_b32 v24, 16, v11 :: v_dual_bitop2_b32 v11, s2, v11 bitop3:0x40
    dd 0x363218ff, 0x00ff0000    ; 09e7c: v_and_b32_e32 v25, 0xff0000, v12
    dd 0xd6570008, 0x0421ff0d, 0x00ff0000    ; 09e84: v_and_or_b32 v8, v13, 0xff0000, v8
    dd 0x361a1cff, 0x00ff0000    ; 09e90: v_and_b32_e32 v13, 0xff0000, v14
    dd 0xd657000a, 0x0425ff10, 0x00ff0000    ; 09e98: v_and_or_b32 v10, v16, 0xff0000, v9
    dd 0x362024ff, 0x00ff0000    ; 09ea4: v_and_b32_e32 v16, 0xff0000, v18
    dd 0xd657000c, 0x0455ff13, 0x00ff0000    ; 09eac: v_and_or_b32 v12, v19, 0xff0000, v21
    dd 0x36242cff, 0x00ff0000    ; 09eb8: v_and_b32_e32 v18, 0xff0000, v22
    dd 0xd657000e, 0x042dff17, 0x00ff0000    ; 09ec0: v_and_or_b32 v14, v23, 0xff0000, v11
    dd 0xd6570009, 0x0465ff0f, 0x000000ff    ; 09ecc: v_and_or_b32 v9, v15, 0xff, v25
    dd 0xd657000b, 0x0435ff11, 0x000000ff    ; 09ed8: v_and_or_b32 v11, v17, 0xff, v13
    dd 0xd657000d, 0x0441ff14, 0x000000ff    ; 09ee4: v_and_or_b32 v13, v20, 0xff, v16
    dd 0xd657000f, 0x0449ff18, 0x000000ff    ; 09ef0: v_and_or_b32 v15, v24, 0xff, v18
    dd 0xbf882f9f    ; 09efc: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c7400, 0x00000806    ; 09f00: ds_store_b128 v6, v[8:11] offset:29696
    dd 0xbf880f9f    ; 09f08: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7410, 0x00000c06    ; 09f0c: ds_store_b128 v6, v[12:15] offset:29712
    dd 0xbfc50000    ; 09f14: s_wait_xcnt 0x0
    dd 0xbe842003    ; 09f18: s_and_saveexec_b32 s4, s3
    dd 0xbfa5007c    ; 09f1c: s_cbranch_execz 124
    dd 0xbf88ff83    ; 09f20: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0006, 0x02000f01    ; 09f24: v_mul_hi_u32 v6, v1, s7
    dd 0xd44c0002, 0x0202020d    ; 09f2c: v_cmp_gt_u32_e64 s2, s13, v1
    dd 0x30100282    ; 09f34: v_lshlrev_b32_e32 v8, 2, v1
    dd 0xbf870211    ; 09f38: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010008, 0x000a1080    ; 09f3c: v_cndmask_b32_e64 v8, 0, v8, s2
    dd 0xd72c0009, 0x02001906    ; 09f44: v_mul_lo_u32 v9, v6, s12
    dd 0xbf870112    ; 09f4c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf411081, 0x00060082, 0x0800080c    ; 09f50: v_dual_add_nc_u32 v12, 1, v6 :: v_dual_lshlrev_b32 v8, 2, v8
    dd 0x4c1a1301    ; 09f5c: v_sub_nc_u32_e32 v13, v1, v9
    dd 0xbf880f9f    ; 09f60: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000008, 0x00000008    ; 09f64: global_load_b128 v[8:11], v8, s[10:11]
    dd 0xd44b0003, 0x02021a0c    ; 09f70: v_cmp_le_u32_e64 s3, s12, v13
    dd 0x4e1c1a0c    ; 09f78: v_subrev_nc_u32_e32 v14, s12, v13
    dd 0xbf870091    ; 09f7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249106, 0x030c010d, 0x0c030e06    ; 09f80: v_dual_cndmask_b32 v6, v6, v12, s3 :: v_dual_cndmask_b32 v12, v13, v14, s3
    dd 0x4a1a0c81    ; 09f8c: v_add_nc_u32_e32 v13, 1, v6
    dd 0xbf870092    ; 09f90: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd44b0003, 0x0202180c    ; 09f94: v_cmp_le_u32_e64 s3, s12, v12
    dd 0xd5010006, 0x000e1b06    ; 09f9c: v_cndmask_b32_e64 v6, v6, v13, s3
    dd 0xbf870091    ; 09fa4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c000c, 0x02001906    ; 09fa8: v_mul_lo_u32 v12, v6, s12
    dd 0x4c021901    ; 09fb0: v_sub_nc_u32_e32 v1, v1, v12
    dd 0xbf870091    ; 09fb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30020285    ; 09fb8: v_lshlrev_b32_e32 v1, 5, v1
    dd 0xd60b0001, 0x0405ff06, 0x00000300    ; 09fbc: v_mad_u32_u24 v1, v6, 0x300, v1
    dd 0xbfc00000    ; 09fc8: s_wait_loadcnt 0x0
    dd 0xbfc50000    ; 09fcc: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 09fd0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249080, 0x02080080, 0x08020906    ; 09fd4: v_dual_cndmask_b32 v6, 0, v8, s2 :: v_dual_cndmask_b32 v8, 0, v9, s2
    dd 0xcf249080, 0x020a0080, 0x0a020b09    ; 09fe0: v_dual_cndmask_b32 v9, 0, v10, s2 :: v_dual_cndmask_b32 v10, 0, v11, s2
    dd 0xbf8704a2    ; 09fec: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf551088, 0x00060088, 0x0c00060b    ; 09ff0: v_dual_lshrrev_b32 v11, 8, v6 :: v_dual_lshlrev_b32 v12, 8, v6
    dd 0xbe8200ff, 0x000000ff    ; 09ffc: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00060002, 0x0640060d    ; 0a004: v_dual_lshrrev_b32 v13, 16, v6 :: v_dual_bitop2_b32 v6, s2, v6 bitop3:0x40
    dd 0xcf551088, 0x00080088, 0x0f00080e    ; 0a010: v_dual_lshrrev_b32 v14, 8, v8 :: v_dual_lshlrev_b32 v15, 8, v8
    dd 0xbe8200ff, 0x000000ff    ; 0a01c: s_mov_b32 s2, 0xff
    dd 0xbf8704b9    ; 0a024: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00080002, 0x11400810    ; 0a028: v_dual_lshrrev_b32 v16, 16, v8 :: v_dual_bitop2_b32 v17, s2, v8 bitop3:0x40
    dd 0xcf551088, 0x00090088, 0x13000912    ; 0a034: v_dual_lshrrev_b32 v18, 8, v9 :: v_dual_lshlrev_b32 v19, 8, v9
    dd 0xbe8200ff, 0x000000ff    ; 0a040: s_mov_b32 s2, 0xff
    dd 0xcf552090, 0x00090002, 0x09400914    ; 0a048: v_dual_lshrrev_b32 v20, 16, v9 :: v_dual_bitop2_b32 v9, s2, v9 bitop3:0x40
    dd 0xcf551088, 0x000a0088, 0x16000a15    ; 0a054: v_dual_lshrrev_b32 v21, 8, v10 :: v_dual_lshlrev_b32 v22, 8, v10
    dd 0xbe8200ff, 0x000000ff    ; 0a060: s_mov_b32 s2, 0xff
    dd 0xbf870009    ; 0a068: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x000a0002, 0x18400a17    ; 0a06c: v_dual_lshrrev_b32 v23, 16, v10 :: v_dual_bitop2_b32 v24, s2, v10 bitop3:0x40
    dd 0x361616ff, 0x00ff0000    ; 0a078: v_and_b32_e32 v11, 0xff0000, v11
    dd 0xd6570008, 0x0419ff0c, 0x00ff0000    ; 0a080: v_and_or_b32 v8, v12, 0xff0000, v6
    dd 0x360c1cff, 0x00ff0000    ; 0a08c: v_and_b32_e32 v6, 0xff0000, v14
    dd 0xd657000a, 0x0445ff0f, 0x00ff0000    ; 0a094: v_and_or_b32 v10, v15, 0xff0000, v17
    dd 0x361e24ff, 0x00ff0000    ; 0a0a0: v_and_b32_e32 v15, 0xff0000, v18
    dd 0xd657000c, 0x0425ff13, 0x00ff0000    ; 0a0a8: v_and_or_b32 v12, v19, 0xff0000, v9
    dd 0x36222aff, 0x00ff0000    ; 0a0b4: v_and_b32_e32 v17, 0xff0000, v21
    dd 0xd657000e, 0x0461ff16, 0x00ff0000    ; 0a0bc: v_and_or_b32 v14, v22, 0xff0000, v24
    dd 0xd6570009, 0x042dff0d, 0x000000ff    ; 0a0c8: v_and_or_b32 v9, v13, 0xff, v11
    dd 0xd657000b, 0x0419ff10, 0x000000ff    ; 0a0d4: v_and_or_b32 v11, v16, 0xff, v6
    dd 0xd657000d, 0x043dff14, 0x000000ff    ; 0a0e0: v_and_or_b32 v13, v20, 0xff, v15
    dd 0xd657000f, 0x0445ff17, 0x000000ff    ; 0a0ec: v_and_or_b32 v15, v23, 0xff, v17
    dd 0xbf882f9f    ; 0a0f8: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c7400, 0x00000801    ; 0a0fc: ds_store_b128 v1, v[8:11] offset:29696
    dd 0xbf880f9f    ; 0a104: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7410, 0x00000c01    ; 0a108: ds_store_b128 v1, v[12:15] offset:29712
    dd 0x8c7e047e    ; 0a110: s_or_b32 exec_lo, exec_lo, s4
    dd 0xd44c0002, 0x02020e0e    ; 0a114: v_cmp_gt_u32_e64 s2, s14, v7
    dd 0xbe832002    ; 0a11c: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 0a120: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d02037e    ; 0a124: s_xor_b32 s2, exec_lo, s3
    dd 0xbfa5005c    ; 0a128: s_cbranch_execz 92
    dd 0xbe85007e    ; 0a12c: s_mov_b32 s5, exec_lo
    dd 0xbf88ff83    ; 0a130: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0006, 0x02000f07    ; 0a134: v_mul_hi_u32 v6, v7, s7
    dd 0xbfc00000    ; 0a13c: s_wait_loadcnt 0x0
    dd 0xca520480, 0x02020680    ; 0a140: v_dual_cndmask_b32 v2, 0, v2 :: v_dual_cndmask_b32 v3, 0, v3
    dd 0xca520880, 0x04000a80    ; 0a148: v_dual_cndmask_b32 v4, 0, v4 :: v_dual_cndmask_b32 v1, 0, v5
    dd 0xbf870212    ; 0a150: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf551088, 0x00020088, 0x08000205    ; 0a154: v_dual_lshrrev_b32 v5, 8, v2 :: v_dual_lshlrev_b32 v8, 8, v2
    dd 0xd72c0009, 0x02001906    ; 0a160: v_mul_lo_u32 v9, v6, s12
    dd 0xbe8300ff, 0x000000ff    ; 0a168: s_mov_b32 s3, 0xff
    dd 0xbf8704b9    ; 0a170: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00020003, 0x0240020a    ; 0a174: v_dual_lshrrev_b32 v10, 16, v2 :: v_dual_bitop2_b32 v2, s3, v2 bitop3:0x40
    dd 0xcf551088, 0x00030088, 0x0c00030b    ; 0a180: v_dual_lshrrev_b32 v11, 8, v3 :: v_dual_lshlrev_b32 v12, 8, v3
    dd 0xbe8300ff, 0x000000ff    ; 0a18c: s_mov_b32 s3, 0xff
    dd 0xcf552090, 0x00030003, 0x0340030d    ; 0a194: v_dual_lshrrev_b32 v13, 16, v3 :: v_dual_bitop2_b32 v3, s3, v3 bitop3:0x40
    dd 0xcf551088, 0x00040088, 0x0f00040e    ; 0a1a0: v_dual_lshrrev_b32 v14, 8, v4 :: v_dual_lshlrev_b32 v15, 8, v4
    dd 0xbe8300ff, 0x000000ff    ; 0a1ac: s_mov_b32 s3, 0xff
    dd 0xbf8704a9    ; 0a1b4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00040003, 0x11400410    ; 0a1b8: v_dual_lshrrev_b32 v16, 16, v4 :: v_dual_bitop2_b32 v17, s3, v4 bitop3:0x40
    dd 0xbe8300ff, 0x00ff0000    ; 0a1c4: s_mov_b32 s3, 0xff0000
    dd 0xcf412081, 0x00060003, 0x05400512    ; 0a1cc: v_dual_add_nc_u32 v18, 1, v6 :: v_dual_bitop2_b32 v5, s3, v5 bitop3:0x40
    dd 0xd6570002, 0x0409ff08, 0x00ff0000    ; 0a1d8: v_and_or_b32 v2, v8, 0xff0000, v2
    dd 0x361616ff, 0x00ff0000    ; 0a1e4: v_and_b32_e32 v11, 0xff0000, v11
    dd 0xd6570004, 0x040dff0c, 0x00ff0000    ; 0a1ec: v_and_or_b32 v4, v12, 0xff0000, v3
    dd 0x36181cff, 0x00ff0000    ; 0a1f8: v_and_b32_e32 v12, 0xff0000, v14
    dd 0xd6570008, 0x0445ff0f, 0x00ff0000    ; 0a200: v_and_or_b32 v8, v15, 0xff0000, v17
    dd 0xd6570003, 0x0415ff0a, 0x000000ff    ; 0a20c: v_and_or_b32 v3, v10, 0xff, v5
    dd 0xd6570005, 0x042dff0d, 0x000000ff    ; 0a218: v_and_or_b32 v5, v13, 0xff, v11
    dd 0x4c141307    ; 0a224: v_sub_nc_u32_e32 v10, v7, v9
    dd 0xd6570009, 0x0431ff10, 0x000000ff    ; 0a228: v_and_or_b32 v9, v16, 0xff, v12
    dd 0xbf8700b2    ; 0a234: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x7c96140c    ; 0a238: v_cmp_le_u32_e32 vcc_lo, s12, v10
    dd 0x4e16140c    ; 0a23c: v_subrev_nc_u32_e32 v11, s12, v10
    dd 0x020c2506    ; 0a240: v_cndmask_b32_e32 v6, v6, v18, vcc_lo
    dd 0xca60170a, 0x0a0a0c81    ; 0a244: v_dual_cndmask_b32 v10, v10, v11 :: v_dual_add_nc_u32 v11, 1, v6
    dd 0xbf870111    ; 0a24c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c96140c    ; 0a250: v_cmp_le_u32_e32 vcc_lo, s12, v10
    dd 0x020c1706    ; 0a254: v_cndmask_b32_e32 v6, v6, v11, vcc_lo
    dd 0xbf870091    ; 0a258: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c000a, 0x02001906    ; 0a25c: v_mul_lo_u32 v10, v6, s12
    dd 0x4c0e1507    ; 0a264: v_sub_nc_u32_e32 v7, v7, v10
    dd 0xbf870091    ; 0a268: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x300e0e85    ; 0a26c: v_lshlrev_b32_e32 v7, 5, v7
    dd 0xd60b0006, 0x041dff06, 0x00000300    ; 0a270: v_mad_u32_u24 v6, v6, 0x300, v7
    dd 0xbf880f9f    ; 0a27c: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7400, 0x00000206    ; 0a280: ds_store_b128 v6, v[2:5] offset:29696
    dd 0xd9347410, 0x00000806    ; 0a288: ds_store_b64 v6, v[8:9] offset:29712
    dd 0xbf88ff83    ; 0a290: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0c0cff, 0x00007400    ; 0a294: v_add_nc_u32_e32 v6, 0x7400, v6
    dd 0x8c7e027e    ; 0a29c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfa00005    ; 0a2a0: s_branch 5
    dd 0xbe8200c1    ; 0a2a4: s_mov_b32 s2, -1
    dd 0xbfa00109    ; 0a2a8: s_branch 265
    dd 0xbe8600c1    ; 0a2ac: s_mov_b32 s6, -1
    dd 0xbfa00001    ; 0a2b0: s_branch 1
    dd 0xbe850080    ; 0a2b4: s_mov_b32 s5, 0
    dd 0x8b6a067e    ; 0a2b8: s_and_b32 vcc_lo, exec_lo, s6
    dd 0xbfa30103    ; 0a2bc: s_cbranch_vccz 259
    dd 0xbfc00000    ; 0a2c0: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0a2c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380400ff, 0x00000100    ; 0a2c8: v_or_b32_e32 v2, 0x100, v0
    dd 0x7c98000d    ; 0a2d0: v_cmp_gt_u32_e32 vcc_lo, s13, v0
    dd 0x30060082    ; 0a2d4: v_lshlrev_b32_e32 v3, 2, v0
    dd 0xbe86650c    ; 0a2d8: s_cvt_f32_u32 s6, s12
    dd 0x81840c80    ; 0a2dc: s_sub_co_i32 s4, 0, s12
    dd 0xd44c0002, 0x0202040e    ; 0a2e0: v_cmp_gt_u32_e64 s2, s14, v2
    dd 0xbf8700a9    ; 0a2e8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6840003, 0x02010006    ; 0a2ec: v_s_rcp_f32 s3, s6
    dd 0x02060680    ; 0a2f4: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0x30060682    ; 0a2f8: v_lshlrev_b32_e32 v3, 2, v3
    dd 0xbf8705c5    ; 0a2fc: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_3)
    dd 0xa203ff03, 0x4f7ffffe    ; 0a300: s_mul_f32 s3, s3, 0x4f7ffffe
    dd 0xbf880f9f    ; 0a308: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000008, 0x00000003    ; 0a30c: global_load_b128 v[8:11], v3, s[10:11]
    dd 0xbe836703    ; 0a318: s_cvt_u32_f32 s3, s3
    dd 0x96070304    ; 0a31c: s_mul_i32 s7, s4, s3
    dd 0xbf870499    ; 0a320: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96870703    ; 0a324: s_mul_hi_u32 s7, s3, s7
    dd 0x81030703    ; 0a328: s_add_co_i32 s3, s3, s7
    dd 0xbfc50000    ; 0a32c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0a330: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0003, 0x02000700    ; 0a334: v_mul_hi_u32 v3, v0, s3
    dd 0xbf870091    ; 0a33c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c0004, 0x02001903    ; 0a340: v_mul_lo_u32 v4, v3, s12
    dd 0xcf414081, 0x00030100, 0x04000405    ; 0a348: v_dual_add_nc_u32 v5, 1, v3 :: v_dual_sub_nc_u32 v4, v0, v4
    dd 0xbf8700a1    ; 0a354: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0003, 0x0202080c    ; 0a358: v_cmp_le_u32_e64 s3, s12, v4
    dd 0x4e0e080c    ; 0a360: v_subrev_nc_u32_e32 v7, s12, v4
    dd 0xcf249103, 0x03050104, 0x04030703    ; 0a364: v_dual_cndmask_b32 v3, v3, v5, s3 :: v_dual_cndmask_b32 v4, v4, v7, s3
    dd 0xbf870111    ; 0a370: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a0a0681    ; 0a374: v_add_nc_u32_e32 v5, 1, v3
    dd 0xd44b0003, 0x0202080c    ; 0a378: v_cmp_le_u32_e64 s3, s12, v4
    dd 0x4e0e080c    ; 0a380: v_subrev_nc_u32_e32 v7, s12, v4
    dd 0xbf870091    ; 0a384: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249103, 0x03050104, 0x04030703    ; 0a388: v_dual_cndmask_b32 v3, v3, v5, s3 :: v_dual_cndmask_b32 v4, v4, v7, s3
    dd 0x30080885    ; 0a394: v_lshlrev_b32_e32 v4, 5, v4
    dd 0xbf870141    ; 0a398: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd60b0003, 0x0411ff03, 0x00000300    ; 0a39c: v_mad_u32_u24 v3, v3, 0x300, v4
    dd 0xbfc00000    ; 0a3a8: s_wait_loadcnt 0x0
    dd 0xca521080, 0x04041280    ; 0a3ac: v_dual_cndmask_b32 v4, 0, v8 :: v_dual_cndmask_b32 v5, 0, v9
    dd 0xca521480, 0x07081680    ; 0a3b4: v_dual_cndmask_b32 v7, 0, v10 :: v_dual_cndmask_b32 v8, 0, v11
    dd 0xcf551088, 0x00040088, 0x0a000409    ; 0a3bc: v_dual_lshrrev_b32 v9, 8, v4 :: v_dual_lshlrev_b32 v10, 8, v4
    dd 0xbe8300ff, 0x000000ff    ; 0a3c8: s_mov_b32 s3, 0xff
    dd 0xbf8704b9    ; 0a3d0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00040003, 0x0440040b    ; 0a3d4: v_dual_lshrrev_b32 v11, 16, v4 :: v_dual_bitop2_b32 v4, s3, v4 bitop3:0x40
    dd 0xcf551088, 0x00050088, 0x0d00050c    ; 0a3e0: v_dual_lshrrev_b32 v12, 8, v5 :: v_dual_lshlrev_b32 v13, 8, v5
    dd 0xbe8300ff, 0x000000ff    ; 0a3ec: s_mov_b32 s3, 0xff
    dd 0xcf552090, 0x00050003, 0x0540050f    ; 0a3f4: v_dual_lshrrev_b32 v15, 16, v5 :: v_dual_bitop2_b32 v5, s3, v5 bitop3:0x40
    dd 0xcf551088, 0x00070088, 0x1000070e    ; 0a400: v_dual_lshrrev_b32 v14, 8, v7 :: v_dual_lshlrev_b32 v16, 8, v7
    dd 0xbe8300ff, 0x000000ff    ; 0a40c: s_mov_b32 s3, 0xff
    dd 0xbf8704b9    ; 0a414: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00070003, 0x07400711    ; 0a418: v_dual_lshrrev_b32 v17, 16, v7 :: v_dual_bitop2_b32 v7, s3, v7 bitop3:0x40
    dd 0xcf551088, 0x00080088, 0x13000812    ; 0a424: v_dual_lshrrev_b32 v18, 8, v8 :: v_dual_lshlrev_b32 v19, 8, v8
    dd 0xbe8300ff, 0x000000ff    ; 0a430: s_mov_b32 s3, 0xff
    dd 0xcf552090, 0x00080003, 0x15400814    ; 0a438: v_dual_lshrrev_b32 v20, 16, v8 :: v_dual_bitop2_b32 v21, s3, v8 bitop3:0x40
    dd 0x361212ff, 0x00ff0000    ; 0a444: v_and_b32_e32 v9, 0xff0000, v9
    dd 0xd6570008, 0x0411ff0a, 0x00ff0000    ; 0a44c: v_and_or_b32 v8, v10, 0xff0000, v4
    dd 0x360818ff, 0x00ff0000    ; 0a458: v_and_b32_e32 v4, 0xff0000, v12
    dd 0xd657000a, 0x0415ff0d, 0x00ff0000    ; 0a460: v_and_or_b32 v10, v13, 0xff0000, v5
    dd 0x360a1cff, 0x00ff0000    ; 0a46c: v_and_b32_e32 v5, 0xff0000, v14
    dd 0xd657000c, 0x041dff10, 0x00ff0000    ; 0a474: v_and_or_b32 v12, v16, 0xff0000, v7
    dd 0x360e24ff, 0x00ff0000    ; 0a480: v_and_b32_e32 v7, 0xff0000, v18
    dd 0xd657000e, 0x0455ff13, 0x00ff0000    ; 0a488: v_and_or_b32 v14, v19, 0xff0000, v21
    dd 0xd6570009, 0x0425ff0b, 0x000000ff    ; 0a494: v_and_or_b32 v9, v11, 0xff, v9
    dd 0xd657000b, 0x0411ff0f, 0x000000ff    ; 0a4a0: v_and_or_b32 v11, v15, 0xff, v4
    dd 0xd657000d, 0x0415ff11, 0x000000ff    ; 0a4ac: v_and_or_b32 v13, v17, 0xff, v5
    dd 0xd657000f, 0x041dff14, 0x000000ff    ; 0a4b8: v_and_or_b32 v15, v20, 0xff, v7
    dd 0xbf882f9f    ; 0a4c4: s_wait_alu depctr_va_vdst(2)
    dd 0xdb7c7400, 0x00000803    ; 0a4c8: ds_store_b128 v3, v[8:11] offset:29696
    dd 0xbf880f9f    ; 0a4d0: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c7410, 0x00000c03    ; 0a4d4: ds_store_b128 v3, v[12:15] offset:29712
    dd 0xbe832002    ; 0a4dc: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 0a4e0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d03037e    ; 0a4e4: s_xor_b32 s3, exec_lo, s3
    dd 0xbfa50077    ; 0a4e8: s_cbranch_execz 119
    dd 0xd6840002, 0x02010006    ; 0a4ec: v_s_rcp_f32 s2, s6
    dd 0x7c98040d    ; 0a4f4: v_cmp_gt_u32_e32 vcc_lo, s13, v2
    dd 0x30020482    ; 0a4f8: v_lshlrev_b32_e32 v1, 2, v2
    dd 0x8c057e05    ; 0a4fc: s_or_b32 s5, s5, exec_lo
    dd 0xbf870291    ; 0a500: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0x02020280    ; 0a504: v_cndmask_b32_e32 v1, 0, v1, vcc_lo
    dd 0xa202ff02, 0x4f7ffffe    ; 0a508: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbf870511    ; 0a510: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(SALU_CYCLE_2)
    dd 0x30020282    ; 0a514: v_lshlrev_b32_e32 v1, 2, v1
    dd 0xbe826702    ; 0a518: s_cvt_u32_f32 s2, s2
    dd 0xbf880f87    ; 0a51c: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(1)
    dd 0xee05c00a, 0x00000008, 0x00000001    ; 0a520: global_load_b128 v[8:11], v1, s[10:11]
    dd 0x96040204    ; 0a52c: s_mul_i32 s4, s4, s2
    dd 0xbf870499    ; 0a530: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96840402    ; 0a534: s_mul_hi_u32 s4, s2, s4
    dd 0x81020402    ; 0a538: s_add_co_i32 s2, s2, s4
    dd 0xbfc50000    ; 0a53c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0a540: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0001, 0x02000502    ; 0a544: v_mul_hi_u32 v1, v2, s2
    dd 0xbf870091    ; 0a54c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c0003, 0x02001901    ; 0a550: v_mul_lo_u32 v3, v1, s12
    dd 0xcf414081, 0x00010102, 0x03000304    ; 0a558: v_dual_add_nc_u32 v4, 1, v1 :: v_dual_sub_nc_u32 v3, v2, v3
    dd 0xbf8700a1    ; 0a564: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0002, 0x0202060c    ; 0a568: v_cmp_le_u32_e64 s2, s12, v3
    dd 0x4e0a060c    ; 0a570: v_subrev_nc_u32_e32 v5, s12, v3
    dd 0xcf249101, 0x02040103, 0x03020501    ; 0a574: v_dual_cndmask_b32 v1, v1, v4, s2 :: v_dual_cndmask_b32 v3, v3, v5, s2
    dd 0xbf870111    ; 0a580: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a080281    ; 0a584: v_add_nc_u32_e32 v4, 1, v1
    dd 0xd44b0002, 0x0202060c    ; 0a588: v_cmp_le_u32_e64 s2, s12, v3
    dd 0xbf870091    ; 0a590: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010001, 0x000a0901    ; 0a594: v_cndmask_b32_e64 v1, v1, v4, s2
    dd 0xd72c0003, 0x02001901    ; 0a59c: v_mul_lo_u32 v3, v1, s12
    dd 0xbf870091    ; 0a5a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c040702    ; 0a5a8: v_sub_nc_u32_e32 v2, v2, v3
    dd 0x30040485    ; 0a5ac: v_lshlrev_b32_e32 v2, 5, v2
    dd 0xbf8700b1    ; 0a5b0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd60b0007, 0x0409ff01, 0x00000300    ; 0a5b4: v_mad_u32_u24 v7, v1, 0x300, v2
    dd 0xbe8200ff, 0x00007400    ; 0a5c0: s_mov_b32 s2, 0x7400
    dd 0xbfc00000    ; 0a5c8: s_wait_loadcnt 0x0
    dd 0xcf409002, 0x00070080, 0x026a0806    ; 0a5cc: v_dual_add_nc_u32 v6, s2, v7 :: v_dual_cndmask_b32 v2, 0, v8, vcc_lo
    dd 0xca521280, 0x03041480    ; 0a5d8: v_dual_cndmask_b32 v3, 0, v9 :: v_dual_cndmask_b32 v4, 0, v10
    dd 0xbf870002    ; 0a5e0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf255080, 0x6a0b0088, 0x05000201    ; 0a5e4: v_dual_cndmask_b32 v1, 0, v11, vcc_lo :: v_dual_lshrrev_b32 v5, 8, v2
    dd 0xcf455088, 0x00020090, 0x09000208    ; 0a5f0: v_dual_lshlrev_b32 v8, 8, v2 :: v_dual_lshrrev_b32 v9, 16, v2
    dd 0xbe8200ff, 0x000000ff    ; 0a5fc: s_mov_b32 s2, 0xff
    dd 0xbf870483    ; 0a604: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00030002, 0x0240020a    ; 0a608: v_dual_lshrrev_b32 v10, 8, v3 :: v_dual_bitop2_b32 v2, s2, v2 bitop3:0x40
    dd 0xcf455088, 0x00030090, 0x0c00030b    ; 0a614: v_dual_lshlrev_b32 v11, 8, v3 :: v_dual_lshrrev_b32 v12, 16, v3
    dd 0xbe8200ff, 0x000000ff    ; 0a620: s_mov_b32 s2, 0xff
    dd 0xbf870009    ; 0a628: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00040002, 0x0340030d    ; 0a62c: v_dual_lshrrev_b32 v13, 8, v4 :: v_dual_bitop2_b32 v3, s2, v3 bitop3:0x40
    dd 0xcf455088, 0x00040090, 0x0f00040e    ; 0a638: v_dual_lshlrev_b32 v14, 8, v4 :: v_dual_lshrrev_b32 v15, 16, v4
    dd 0x362008ff, 0x000000ff    ; 0a644: v_and_b32_e32 v16, 0xff, v4
    dd 0x360a0aff, 0x00ff0000    ; 0a64c: v_and_b32_e32 v5, 0xff0000, v5
    dd 0xd6570002, 0x0409ff08, 0x00ff0000    ; 0a654: v_and_or_b32 v2, v8, 0xff0000, v2
    dd 0x361414ff, 0x00ff0000    ; 0a660: v_and_b32_e32 v10, 0xff0000, v10
    dd 0xd6570004, 0x040dff0b, 0x00ff0000    ; 0a668: v_and_or_b32 v4, v11, 0xff0000, v3
    dd 0x36161aff, 0x00ff0000    ; 0a674: v_and_b32_e32 v11, 0xff0000, v13
    dd 0xd6570008, 0x0441ff0e, 0x00ff0000    ; 0a67c: v_and_or_b32 v8, v14, 0xff0000, v16
    dd 0xd6570003, 0x0415ff09, 0x000000ff    ; 0a688: v_and_or_b32 v3, v9, 0xff, v5
    dd 0xd6570005, 0x0429ff0c, 0x000000ff    ; 0a694: v_and_or_b32 v5, v12, 0xff, v10
    dd 0xbf870004    ; 0a6a0: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6570009, 0x042dff0f, 0x000000ff    ; 0a6a4: v_and_or_b32 v9, v15, 0xff, v11
    dd 0xbf881f9f    ; 0a6b0: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7c7400, 0x00000207    ; 0a6b4: ds_store_b128 v7, v[2:5] offset:29696
    dd 0xbf880f9f    ; 0a6bc: s_wait_alu depctr_va_vdst(0)
    dd 0xd9347410, 0x00000807    ; 0a6c0: ds_store_b64 v7, v[8:9] offset:29712
    dd 0x8c7e037e    ; 0a6c8: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe820080    ; 0a6cc: s_mov_b32 s2, 0
    dd 0xbf870009    ; 0a6d0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a027e    ; 0a6d4: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa3007d    ; 0a6d8: s_cbranch_vccz 125
    dd 0xbe83007e    ; 0a6dc: s_mov_b32 s3, exec_lo
    dd 0x7d98000e    ; 0a6e0: v_cmpx_gt_u32_e32 s14, v0
    dd 0xbfa50079    ; 0a6e4: s_cbranch_execz 121
    dd 0x7c98000d    ; 0a6e8: v_cmp_gt_u32_e32 vcc_lo, s13, v0
    dd 0xbf88ff83    ; 0a6ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30020082    ; 0a6f0: v_lshlrev_b32_e32 v1, 2, v0
    dd 0xbe82650c    ; 0a6f4: s_cvt_f32_u32 s2, s12
    dd 0x81840c80    ; 0a6f8: s_sub_co_i32 s4, 0, s12
    dd 0x8c057e05    ; 0a6fc: s_or_b32 s5, s5, exec_lo
    dd 0xbf8700a9    ; 0a700: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6840002, 0x02010002    ; 0a704: v_s_rcp_f32 s2, s2
    dd 0x02020280    ; 0a70c: v_cndmask_b32_e32 v1, 0, v1, vcc_lo
    dd 0x30020282    ; 0a710: v_lshlrev_b32_e32 v1, 2, v1
    dd 0xbf8705d5    ; 0a714: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_3)
    dd 0xa202ff02, 0x4f7ffffe    ; 0a718: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbfc00000    ; 0a720: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 0a724: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000002, 0x00000001    ; 0a728: global_load_b128 v[2:5], v1, s[10:11]
    dd 0xbe826702    ; 0a734: s_cvt_u32_f32 s2, s2
    dd 0x96040204    ; 0a738: s_mul_i32 s4, s4, s2
    dd 0xbf870499    ; 0a73c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96840402    ; 0a740: s_mul_hi_u32 s4, s2, s4
    dd 0x81020402    ; 0a744: s_add_co_i32 s2, s2, s4
    dd 0xbfc50000    ; 0a748: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0a74c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72d0001, 0x02000500    ; 0a750: v_mul_hi_u32 v1, v0, s2
    dd 0xbf870091    ; 0a758: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd72c0006, 0x02001901    ; 0a75c: v_mul_lo_u32 v6, v1, s12
    dd 0xcf414081, 0x00010100, 0x06000607    ; 0a764: v_dual_add_nc_u32 v7, 1, v1 :: v_dual_sub_nc_u32 v6, v0, v6
    dd 0xbf8700a1    ; 0a770: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd44b0002, 0x02020c0c    ; 0a774: v_cmp_le_u32_e64 s2, s12, v6
    dd 0x4e100c0c    ; 0a77c: v_subrev_nc_u32_e32 v8, s12, v6
    dd 0xcf249101, 0x02070106, 0x06020801    ; 0a780: v_dual_cndmask_b32 v1, v1, v7, s2 :: v_dual_cndmask_b32 v6, v6, v8, s2
    dd 0xbf870111    ; 0a78c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a0e0281    ; 0a790: v_add_nc_u32_e32 v7, 1, v1
    dd 0xd44b0002, 0x02020c0c    ; 0a794: v_cmp_le_u32_e64 s2, s12, v6
    dd 0x4e100c0c    ; 0a79c: v_subrev_nc_u32_e32 v8, s12, v6
    dd 0xbf870091    ; 0a7a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249101, 0x02070106, 0x06020801    ; 0a7a4: v_dual_cndmask_b32 v1, v1, v7, s2 :: v_dual_cndmask_b32 v6, v6, v8, s2
    dd 0x300c0c85    ; 0a7b0: v_lshlrev_b32_e32 v6, 5, v6
    dd 0xbf8700b1    ; 0a7b4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd60b0007, 0x0419ff01, 0x00000300    ; 0a7b8: v_mad_u32_u24 v7, v1, 0x300, v6
    dd 0xbe8200ff, 0x00007400    ; 0a7c4: s_mov_b32 s2, 0x7400
    dd 0xbfc00000    ; 0a7cc: s_wait_loadcnt 0x0
    dd 0xcf409002, 0x00070080, 0x026a0206    ; 0a7d0: v_dual_add_nc_u32 v6, s2, v7 :: v_dual_cndmask_b32 v2, 0, v2, vcc_lo
    dd 0xca520680, 0x03040880    ; 0a7dc: v_dual_cndmask_b32 v3, 0, v3 :: v_dual_cndmask_b32 v4, 0, v4
    dd 0xbf870002    ; 0a7e4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf255080, 0x6a050088, 0x05000201    ; 0a7e8: v_dual_cndmask_b32 v1, 0, v5, vcc_lo :: v_dual_lshrrev_b32 v5, 8, v2
    dd 0xcf455088, 0x00020090, 0x09000208    ; 0a7f4: v_dual_lshlrev_b32 v8, 8, v2 :: v_dual_lshrrev_b32 v9, 16, v2
    dd 0xbe8200ff, 0x000000ff    ; 0a800: s_mov_b32 s2, 0xff
    dd 0xbf870483    ; 0a808: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552088, 0x00030002, 0x0240020a    ; 0a80c: v_dual_lshrrev_b32 v10, 8, v3 :: v_dual_bitop2_b32 v2, s2, v2 bitop3:0x40
    dd 0xcf455088, 0x00030090, 0x0c00030b    ; 0a818: v_dual_lshlrev_b32 v11, 8, v3 :: v_dual_lshrrev_b32 v12, 16, v3
    dd 0xbe8200ff, 0x000000ff    ; 0a824: s_mov_b32 s2, 0xff
    dd 0xbf870009    ; 0a82c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552088, 0x00040002, 0x0340030d    ; 0a830: v_dual_lshrrev_b32 v13, 8, v4 :: v_dual_bitop2_b32 v3, s2, v3 bitop3:0x40
    dd 0xcf455088, 0x00040090, 0x0f00040e    ; 0a83c: v_dual_lshlrev_b32 v14, 8, v4 :: v_dual_lshrrev_b32 v15, 16, v4
    dd 0x362008ff, 0x000000ff    ; 0a848: v_and_b32_e32 v16, 0xff, v4
    dd 0x360a0aff, 0x00ff0000    ; 0a850: v_and_b32_e32 v5, 0xff0000, v5
    dd 0xd6570002, 0x0409ff08, 0x00ff0000    ; 0a858: v_and_or_b32 v2, v8, 0xff0000, v2
    dd 0x361414ff, 0x00ff0000    ; 0a864: v_and_b32_e32 v10, 0xff0000, v10
    dd 0xd6570004, 0x040dff0b, 0x00ff0000    ; 0a86c: v_and_or_b32 v4, v11, 0xff0000, v3
    dd 0x36161aff, 0x00ff0000    ; 0a878: v_and_b32_e32 v11, 0xff0000, v13
    dd 0xd6570008, 0x0441ff0e, 0x00ff0000    ; 0a880: v_and_or_b32 v8, v14, 0xff0000, v16
    dd 0xd6570003, 0x0415ff09, 0x000000ff    ; 0a88c: v_and_or_b32 v3, v9, 0xff, v5
    dd 0xd6570005, 0x0429ff0c, 0x000000ff    ; 0a898: v_and_or_b32 v5, v12, 0xff, v10
    dd 0xbf870004    ; 0a8a4: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6570009, 0x042dff0f, 0x000000ff    ; 0a8a8: v_and_or_b32 v9, v15, 0xff, v11
    dd 0xbf881f9f    ; 0a8b4: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7c7400, 0x00000207    ; 0a8b8: ds_store_b128 v7, v[2:5] offset:29696
    dd 0xbf880f9f    ; 0a8c0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9347410, 0x00000807    ; 0a8c4: ds_store_b64 v7, v[8:9] offset:29712
    dd 0x8c7e037e    ; 0a8cc: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe822005    ; 0a8d0: s_and_saveexec_b32 s2, s5
    dd 0xbfa50017    ; 0a8d4: s_cbranch_execz 23
    dd 0xbfc00000    ; 0a8d8: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0a8dc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf455088, 0x00010090, 0x03000102    ; 0a8e0: v_dual_lshlrev_b32 v2, 8, v1 :: v_dual_lshrrev_b32 v3, 16, v1
    dd 0xbe8300ff, 0x000000ff    ; 0a8ec: s_mov_b32 s3, 0xff
    dd 0xbf870099    ; 0a8f4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552088, 0x00010003, 0x01400104    ; 0a8f8: v_dual_lshrrev_b32 v4, 8, v1 :: v_dual_bitop2_b32 v1, s3, v1 bitop3:0x40
    dd 0x360808ff, 0x00ff0000    ; 0a904: v_and_b32_e32 v4, 0xff0000, v4
    dd 0xbf870112    ; 0a90c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6570001, 0x0405ff02, 0x00ff0000    ; 0a910: v_and_or_b32 v1, v2, 0xff0000, v1
    dd 0xd6570002, 0x0411ff03, 0x000000ff    ; 0a91c: v_and_or_b32 v2, v3, 0xff, v4
    dd 0xbf880f9f    ; 0a928: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380706, 0x00020106    ; 0a92c: ds_store_2addr_b32 v6, v1, v2 offset0:6 offset1:7
    dd 0x8c7e027e    ; 0a934: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 0a938: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0a93c: s_barrier_signal -1
    dd 0x8502813d    ; 0a940: s_lshr_b32 s2, s61, 1
    dd 0xbf94ffff    ; 0a944: s_barrier_wait 0xffff
    dd 0xbe8c007e    ; 0a948: s_mov_b32 s12, exec_lo
    dd 0x7d980002    ; 0a94c: v_cmpx_gt_u32_e32 s2, v0
    dd 0xbfa500ad    ; 0a950: s_cbranch_execz 173
    dd 0xbf02803c    ; 0a954: s_cmp_gt_i32 s60, 0
    dd 0xbf88ff83    ; 0a958: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30020082    ; 0a95c: v_lshlrev_b32_e32 v1, 2, v0
    dd 0x980280c1    ; 0a960: s_cselect_b32 s2, -1, 0
    dd 0x8b6a217e    ; 0a964: s_and_b32 vcc_lo, exec_lo, s33
    dd 0xbfa3004e    ; 0a968: s_cbranch_vccz 78
    dd 0x8b027e02    ; 0a96c: s_and_b32 s2, s2, exec_lo
    dd 0xbfa10081    ; 0a970: s_cbranch_scc0 129
    dd 0x810dc744    ; 0a974: s_add_co_i32 s13, s68, -7
    dd 0x810ec644    ; 0a978: s_add_co_i32 s14, s68, -6
    dd 0x810fc544    ; 0a97c: s_add_co_i32 s15, s68, -5
    dd 0x8110c444    ; 0a980: s_add_co_i32 s16, s68, -4
    dd 0x8111c344    ; 0a984: s_add_co_i32 s17, s68, -3
    dd 0x8112c244    ; 0a988: s_add_co_i32 s18, s68, -2
    dd 0xbfc00000    ; 0a98c: s_wait_loadcnt 0x0
    dd 0x7e080280    ; 0a990: v_mov_b32_e32 v4, 0
    dd 0x8113c144    ; 0a994: s_add_co_i32 s19, s68, -1
    dd 0x7e040280    ; 0a998: v_mov_b32_e32 v2, 0
    dd 0xbe940080    ; 0a99c: s_mov_b32 s20, 0
    dd 0x7e060301    ; 0a9a0: v_mov_b32_e32 v3, v1
    dd 0xbf061444    ; 0a9a4: s_cmp_eq_u32 s68, s20
    dd 0xbf880f9f    ; 0a9a8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e07774, 0x06000003    ; 0a9ac: ds_load_2addr_stride64_b32 v[6:7], v3 offset0:116 offset1:119
    dd 0x986a80c1    ; 0a9b4: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf061413    ; 0a9b8: s_cmp_eq_u32 s19, s20
    dd 0x02180504    ; 0a9bc: v_cndmask_b32_e32 v12, v4, v2, vcc_lo
    dd 0x986a80c1    ; 0a9c0: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf061412    ; 0a9c4: s_cmp_eq_u32 s18, s20
    dd 0xbf880f9f    ; 0a9c8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e07d7a, 0x04000003    ; 0a9cc: ds_load_2addr_stride64_b32 v[4:5], v3 offset0:122 offset1:125
    dd 0x980280c1    ; 0a9d4: s_cselect_b32 s2, -1, 0
    dd 0xbf061411    ; 0a9d8: s_cmp_eq_u32 s17, s20
    dd 0xd8e08380, 0x08000003    ; 0a9dc: ds_load_2addr_stride64_b32 v[8:9], v3 offset0:128 offset1:131
    dd 0x980380c1    ; 0a9e4: s_cselect_b32 s3, -1, 0
    dd 0xbf061410    ; 0a9e8: s_cmp_eq_u32 s16, s20
    dd 0xd8e08986, 0x0a000003    ; 0a9ec: ds_load_2addr_stride64_b32 v[10:11], v3 offset0:134 offset1:137
    dd 0xbf88ff83    ; 0a9f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0606ff, 0x00001800    ; 0a9f8: v_add_nc_u32_e32 v3, 0x1800, v3
    dd 0x980480c1    ; 0aa00: s_cselect_b32 s4, -1, 0
    dd 0xbf06140f    ; 0aa04: s_cmp_eq_u32 s15, s20
    dd 0x980580c1    ; 0aa08: s_cselect_b32 s5, -1, 0
    dd 0xbf06140e    ; 0aa0c: s_cmp_eq_u32 s14, s20
    dd 0xbfc60003    ; 0aa10: s_wait_dscnt 0x3
    dd 0x4a040506    ; 0aa14: v_add_nc_u32_e32 v2, v6, v2
    dd 0x980680c1    ; 0aa18: s_cselect_b32 s6, -1, 0
    dd 0xbf06140d    ; 0aa1c: s_cmp_eq_u32 s13, s20
    dd 0x980780c1    ; 0aa20: s_cselect_b32 s7, -1, 0
    dd 0xbf8704a1    ; 0aa24: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf25010c, 0x6a020107, 0x02000206    ; 0aa28: v_dual_cndmask_b32 v6, v12, v2, vcc_lo :: v_dual_add_nc_u32 v2, v7, v2
    dd 0x81148814    ; 0aa34: s_add_co_i32 s20, s20, 8
    dd 0xbf0a4a14    ; 0aa38: s_cmp_lt_u32 s20, s74
    dd 0xbfc60002    ; 0aa3c: s_wait_dscnt 0x2
    dd 0xbf870091    ; 0aa40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf250106, 0x02020104, 0x02000206    ; 0aa44: v_dual_cndmask_b32 v6, v6, v2, s2 :: v_dual_add_nc_u32 v2, v4, v2
    dd 0xcf250106, 0x03020105, 0x02000204    ; 0aa50: v_dual_cndmask_b32 v4, v6, v2, s3 :: v_dual_add_nc_u32 v2, v5, v2
    dd 0xbf8700b1    ; 0aa5c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd5010004, 0x00120504    ; 0aa60: v_cndmask_b32_e64 v4, v4, v2, s4
    dd 0xbfc60001    ; 0aa68: s_wait_dscnt 0x1
    dd 0x4a040508    ; 0aa6c: v_add_nc_u32_e32 v2, v8, v2
    dd 0xcf250104, 0x05020109, 0x02000204    ; 0aa70: v_dual_cndmask_b32 v4, v4, v2, s5 :: v_dual_add_nc_u32 v2, v9, v2
    dd 0xbfc60000    ; 0aa7c: s_wait_dscnt 0x0
    dd 0xbf870091    ; 0aa80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf250104, 0x0602010a, 0x02000204    ; 0aa84: v_dual_cndmask_b32 v4, v4, v2, s6 :: v_dual_add_nc_u32 v2, v10, v2
    dd 0xcf250104, 0x0702010b, 0x02000204    ; 0aa90: v_dual_cndmask_b32 v4, v4, v2, s7 :: v_dual_add_nc_u32 v2, v11, v2
    dd 0xbfa2ffc1    ; 0aa9c: s_cbranch_scc1 65473
    dd 0xbfa00039    ; 0aaa0: s_branch 57
    dd 0xbfc00000    ; 0aaa4: s_wait_loadcnt 0x0
    dd 0x7e040280    ; 0aaa8: v_mov_b32_e32 v2, 0
    dd 0x8b027e02    ; 0aaac: s_and_b32 s2, s2, exec_lo
    dd 0xbfa10038    ; 0aab0: s_cbranch_scc0 56
    dd 0xbe820080    ; 0aab4: s_mov_b32 s2, 0
    dd 0xbf8704a9    ; 0aab8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd6350003, 0x0405fe02, 0x00000300    ; 0aabc: v_mad_u32 v3, s2, 0x300, v1
    dd 0x81028802    ; 0aac8: s_add_co_i32 s2, s2, 8
    dd 0xbf0a4a02    ; 0aacc: s_cmp_lt_u32 s2, s74
    dd 0xbf880f9f    ; 0aad0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e07774, 0x04000003    ; 0aad4: ds_load_2addr_stride64_b32 v[4:5], v3 offset0:116 offset1:119
    dd 0xd8e07d7a, 0x06000003    ; 0aadc: ds_load_2addr_stride64_b32 v[6:7], v3 offset0:122 offset1:125
    dd 0xd8e08380, 0x08000003    ; 0aae4: ds_load_2addr_stride64_b32 v[8:9], v3 offset0:128 offset1:131
    dd 0xd8e08986, 0x0a000003    ; 0aaec: ds_load_2addr_stride64_b32 v[10:11], v3 offset0:134 offset1:137
    dd 0xbfc60003    ; 0aaf4: s_wait_dscnt 0x3
    dd 0x4a080504    ; 0aaf8: v_add_nc_u32_e32 v4, v4, v2
    dd 0xbf880f9f    ; 0aafc: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c7774, 0x00040203    ; 0ab00: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:116 offset1:119
    dd 0xbf88ff83    ; 0ab08: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040905    ; 0ab0c: v_add_nc_u32_e32 v2, v5, v4
    dd 0xbfc60003    ; 0ab10: s_wait_dscnt 0x3
    dd 0xbf870001    ; 0ab14: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a080506    ; 0ab18: v_add_nc_u32_e32 v4, v6, v2
    dd 0xbf880f9f    ; 0ab1c: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c7d7a, 0x00040203    ; 0ab20: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:122 offset1:125
    dd 0xbf88ff83    ; 0ab28: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040907    ; 0ab2c: v_add_nc_u32_e32 v2, v7, v4
    dd 0xbfc60003    ; 0ab30: s_wait_dscnt 0x3
    dd 0xbf870001    ; 0ab34: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a080508    ; 0ab38: v_add_nc_u32_e32 v4, v8, v2
    dd 0xbf880f9f    ; 0ab3c: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c8380, 0x00040203    ; 0ab40: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:128 offset1:131
    dd 0xbf88ff83    ; 0ab48: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040909    ; 0ab4c: v_add_nc_u32_e32 v2, v9, v4
    dd 0xbfc60003    ; 0ab50: s_wait_dscnt 0x3
    dd 0xbf870001    ; 0ab54: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a08050a    ; 0ab58: v_add_nc_u32_e32 v4, v10, v2
    dd 0xbf880f9f    ; 0ab5c: s_wait_alu depctr_va_vdst(0)
    dd 0xd83c8986, 0x00040203    ; 0ab60: ds_store_2addr_stride64_b32 v3, v2, v4 offset0:134 offset1:137
    dd 0xbf88ff83    ; 0ab68: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a04090b    ; 0ab6c: v_add_nc_u32_e32 v2, v11, v4
    dd 0xbfa2ffd1    ; 0ab70: s_cbranch_scc1 65489
    dd 0xbfa00007    ; 0ab74: s_branch 7
    dd 0xbfc00000    ; 0ab78: s_wait_loadcnt 0x0
    dd 0xcf208080, 0x00000080, 0x04000002    ; 0ab7c: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, 0
    dd 0xbf880f9f    ; 0ab88: s_wait_alu depctr_va_vdst(0)
    dd 0xd8347400, 0x00000401    ; 0ab8c: ds_store_b32 v1, v4 offset:29696
    dd 0xbe8200ff, 0x0000ffff    ; 0ab94: s_mov_b32 s2, 0xffff
    dd 0xbf88ff83    ; 0ab9c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf452082, 0x00000002, 0x03400201    ; 0aba0: v_dual_lshlrev_b32 v1, 2, v0 :: v_dual_bitop2_b32 v3, s2, v2 bitop3:0x40
    dd 0xbe8200ff, 0x00013400    ; 0abac: s_mov_b32 s2, 0x13400
    dd 0xbf870481    ; 0abb4: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00020002, 0x05540104    ; 0abb8: v_dual_lshrrev_b32 v4, 16, v2 :: v_dual_bitop2_b32 v5, s2, v1 bitop3:0x54
    dd 0x4a0202ff, 0x00013700    ; 0abc4: v_add_nc_u32_e32 v1, 0x13700, v1
    dd 0xbf8700d2    ; 0abcc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0xcf41008f, 0x0004008f, 0x03000304    ; 0abd0: v_dual_add_nc_u32 v4, 15, v4 :: v_dual_add_nc_u32 v3, 15, v3
    dd 0xbf882f9f    ; 0abdc: s_wait_alu depctr_va_vdst(2)
    dd 0xd8340000, 0x00000205    ; 0abe0: ds_store_b32 v5, v2
    dd 0xbf88ff83    ; 0abe8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf555084, 0x00040084, 0x03000302    ; 0abec: v_dual_lshrrev_b32 v2, 4, v4 :: v_dual_lshrrev_b32 v3, 4, v3
    dd 0x7f063902    ; 0abf8: v_mov_b16_e32 v3.h, v2.l
    dd 0xbf880f9f    ; 0abfc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000301    ; 0ac00: ds_store_b32 v1, v3
    dd 0x8c7e0c7e    ; 0ac08: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbfc60000    ; 0ac0c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0ac10: s_barrier_signal -1
    dd 0xbe870080    ; 0ac14: s_mov_b32 s7, 0
    dd 0xbf068044    ; 0ac18: s_cmp_eq_u32 s68, 0
    dd 0xbe8200c1    ; 0ac1c: s_mov_b32 s2, -1
    dd 0x980380c1    ; 0ac20: s_cselect_b32 s3, -1, 0
    dd 0x8d04c121    ; 0ac24: s_xor_b32 s4, s33, -1
    dd 0x8b6a1a7e    ; 0ac28: s_and_b32 vcc_lo, exec_lo, s26
    dd 0x8c0c0403    ; 0ac2c: s_or_b32 s12, s3, s4
    dd 0xbf94ffff    ; 0ac30: s_barrier_wait 0xffff
    dd 0xbfa402e3    ; 0ac34: s_cbranch_vccnz 739
    dd 0x8b6a027e    ; 0ac38: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa300b1    ; 0ac3c: s_cbranch_vccz 177
    dd 0xd44c0002, 0x020200a0    ; 0ac40: v_cmp_gt_u32_e64 s2, 32, v0
    dd 0x8b6a2a7e    ; 0ac48: s_and_b32 vcc_lo, exec_lo, s42
    dd 0xbfa407e5    ; 0ac4c: s_cbranch_vccnz 2021
    dd 0xbfa500ac    ; 0ac50: s_cbranch_execz 172
    dd 0xbe862002    ; 0ac54: s_and_saveexec_b32 s6, s2
    dd 0xbfa500a9    ; 0ac58: s_cbranch_execz 169
    dd 0xbf88ff83    ; 0ac5c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b0001, 0x03fd3100, 0x00013700    ; 0ac60: v_mad_u32_u24 v1, v0, 24, 0x13700
    dd 0xbfc00000    ; 0ac6c: s_wait_loadcnt 0x0
    dd 0x30040082    ; 0ac70: v_lshlrev_b32_e32 v2, 2, v0
    dd 0x7c920081    ; 0ac74: v_cmp_lt_u32_e32 vcc_lo, 1, v0
    dd 0xd4490002, 0x02020083    ; 0ac78: v_cmp_lt_u32_e64 s2, 3, v0
    dd 0xd4490003, 0x02020087    ; 0ac80: v_cmp_lt_u32_e64 s3, 7, v0
    dd 0xd4490004, 0x0202008f    ; 0ac88: v_cmp_lt_u32_e64 s4, 15, v0
    dd 0xd60b0008, 0x03fd3100, 0x00013a00    ; 0ac90: v_mad_u32_u24 v8, v0, 24, 0x13a00
    dd 0xd44a0005, 0x0202009f    ; 0ac9c: v_cmp_eq_u32_e64 s5, 31, v0
    dd 0x4a0604ff, 0x0000007c    ; 0aca4: v_add_nc_u32_e32 v3, 0x7c, v2
    dd 0x4a0804ff, 0x00000078    ; 0acac: v_add_nc_u32_e32 v4, 0x78, v2
    dd 0x4a0a04ff, 0x00000070    ; 0acb4: v_add_nc_u32_e32 v5, 0x70, v2
    dd 0xbe8d00ff, 0x00000060    ; 0acbc: s_mov_b32 s13, 0x60
    dd 0xbf870249    ; 0acc4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf41200d, 0x000200c0, 0x09140206    ; 0acc8: v_dual_add_nc_u32 v6, s13, v2 :: v_dual_bitop2_b32 v9, 64, v2 bitop3:0x14
    dd 0x361406ff, 0x0000007c    ; 0acd4: v_and_b32_e32 v10, 0x7c, v3
    dd 0x361608ff, 0x0000007c    ; 0acdc: v_and_b32_e32 v11, 0x7c, v4
    dd 0x36180aff, 0x0000007c    ; 0ace4: v_and_b32_e32 v12, 0x7c, v5
    dd 0x361a0cff, 0x0000007c    ; 0acec: v_and_b32_e32 v13, 0x7c, v6
    dd 0xbf881f9f    ; 0acf4: s_wait_alu depctr_va_vdst(1)
    dd 0xd9dc0100, 0x02000001    ; 0acf8: ds_load_2addr_b64 v[2:5], v1 offset1:1
    dd 0xbf880f9f    ; 0ad00: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d80010, 0x06000001    ; 0ad04: ds_load_b64 v[6:7], v1 offset:16
    dd 0x91077e07    ; 0ad0c: s_and_not1_b32 s7, s7, exec_lo
    dd 0x8b050c05    ; 0ad10: s_and_b32 s5, s5, s12
    dd 0xbf870009    ; 0ad14: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c070507    ; 0ad18: s_or_b32 s7, s7, s5
    dd 0xbfc60001    ; 0ad1c: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 0ad20: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf555090, 0x00020090, 0x0e000301    ; 0ad24: v_dual_lshrrev_b32 v1, 16, v2 :: v_dual_lshrrev_b32 v14, 16, v3
    dd 0xcf555090, 0x00040090, 0x1000050f    ; 0ad30: v_dual_lshrrev_b32 v15, 16, v4 :: v_dual_lshrrev_b32 v16, 16, v5
    dd 0x362204ff, 0x0000ffff    ; 0ad3c: v_and_b32_e32 v17, 0xffff, v2
    dd 0x360606ff, 0x0000ffff    ; 0ad44: v_and_b32_e32 v3, 0xffff, v3
    dd 0x360808ff, 0x0000ffff    ; 0ad4c: v_and_b32_e32 v4, 0xffff, v4
    dd 0xbe8500ff, 0x0000ffff    ; 0ad54: s_mov_b32 s5, 0xffff
    dd 0xbfc60000    ; 0ad5c: s_wait_dscnt 0x0
    dd 0xcf552090, 0x00060005, 0x05400512    ; 0ad60: v_dual_lshrrev_b32 v18, 16, v6 :: v_dual_bitop2_b32 v5, s5, v5 bitop3:0x40
    dd 0xbe8500ff, 0x0000ffff    ; 0ad6c: s_mov_b32 s5, 0xffff
    dd 0xbf8704a9    ; 0ad74: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00070005, 0x06400613    ; 0ad78: v_dual_lshrrev_b32 v19, 16, v7 :: v_dual_bitop2_b32 v6, s5, v6 bitop3:0x40
    dd 0xbe8500ff, 0x0000ffff    ; 0ad84: s_mov_b32 s5, 0xffff
    dd 0xcf412101, 0x00110005, 0x07400711    ; 0ad8c: v_dual_add_nc_u32 v17, v1, v17 :: v_dual_bitop2_b32 v7, s5, v7 bitop3:0x40
    dd 0xbf870091    ; 0ad98: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a060711    ; 0ad9c: v_add_nc_u32_e32 v3, v17, v3
    dd 0x4a1c1d03    ; 0ada0: v_add_nc_u32_e32 v14, v3, v14
    dd 0xbf870091    ; 0ada4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a08090e    ; 0ada8: v_add_nc_u32_e32 v4, v14, v4
    dd 0x4a1e1f04    ; 0adac: v_add_nc_u32_e32 v15, v4, v15
    dd 0xbf870091    ; 0adb0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0a0b0f    ; 0adb4: v_add_nc_u32_e32 v5, v15, v5
    dd 0x4a202105    ; 0adb8: v_add_nc_u32_e32 v16, v5, v16
    dd 0xbf870091    ; 0adbc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0c0d10    ; 0adc0: v_add_nc_u32_e32 v6, v16, v6
    dd 0x4a242506    ; 0adc4: v_add_nc_u32_e32 v18, v6, v18
    dd 0xbf870091    ; 0adc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e0f12    ; 0adcc: v_add_nc_u32_e32 v7, v18, v7
    dd 0x4a262707    ; 0add0: v_add_nc_u32_e32 v19, v7, v19
    dd 0xbf880f9f    ; 0add4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0100130a    ; 0add8: ds_bpermute_b32 v1, v10, v19
    dd 0xbfc60000    ; 0ade0: s_wait_dscnt 0x0
    dd 0xd5010001, 0x00010101    ; 0ade4: v_cndmask_b32_e64 v1, v1, 0, s0
    dd 0xbf870001    ; 0adec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a022701    ; 0adf0: v_add_nc_u32_e32 v1, v1, v19
    dd 0xbf880f83    ; 0adf4: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdacc0000, 0x0a00010b    ; 0adf8: ds_bpermute_b32 v10, v11, v1
    dd 0xbfc60000    ; 0ae00: s_wait_dscnt 0x0
    dd 0x02141480    ; 0ae04: v_cndmask_b32_e32 v10, 0, v10, vcc_lo
    dd 0xbf88ff83    ; 0ae08: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0ae0c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a02030a    ; 0ae10: v_add_nc_u32_e32 v1, v10, v1
    dd 0xbf880f9f    ; 0ae14: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0a00010c    ; 0ae18: ds_bpermute_b32 v10, v12, v1
    dd 0xbfc60000    ; 0ae20: s_wait_dscnt 0x0
    dd 0xd501000a, 0x000a1480    ; 0ae24: v_cndmask_b32_e64 v10, 0, v10, s2
    dd 0xbf88ff83    ; 0ae2c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0ae30: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a02030a    ; 0ae34: v_add_nc_u32_e32 v1, v10, v1
    dd 0xbf880f9f    ; 0ae38: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0a00010d    ; 0ae3c: ds_bpermute_b32 v10, v13, v1
    dd 0xbfc60000    ; 0ae44: s_wait_dscnt 0x0
    dd 0xd501000a, 0x000e1480    ; 0ae48: v_cndmask_b32_e64 v10, 0, v10, s3
    dd 0xbf88ff83    ; 0ae50: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0ae54: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a02030a    ; 0ae58: v_add_nc_u32_e32 v1, v10, v1
    dd 0xbf880f9f    ; 0ae5c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x09000109    ; 0ae60: ds_bpermute_b32 v9, v9, v1
    dd 0xbfc60000    ; 0ae68: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0ae6c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010009, 0x00121280    ; 0ae70: v_cndmask_b32_e64 v9, 0, v9, s4
    dd 0xbf870091    ; 0ae78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020309    ; 0ae7c: v_add_nc_u32_e32 v1, v9, v1
    dd 0x4c122701    ; 0ae80: v_sub_nc_u32_e32 v9, v1, v19
    dd 0xbf870111    ; 0ae84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7034002, 0x02021302    ; 0ae88: v_add_nc_u16 v2.h, v2.l, v9.l op_sel:[0,0,1]
    dd 0xcf410109, 0x00110109, 0x0300030a    ; 0ae90: v_dual_add_nc_u32 v10, v9, v17 :: v_dual_add_nc_u32 v3, v9, v3
    dd 0xcf410109, 0x000e0109, 0x0400040b    ; 0ae9c: v_dual_add_nc_u32 v11, v9, v14 :: v_dual_add_nc_u32 v4, v9, v4
    dd 0x4a181f09    ; 0aea8: v_add_nc_u32_e32 v12, v9, v15
    dd 0x7e043909    ; 0aeac: v_mov_b16_e32 v2.l, v9.l
    dd 0x4a0a0b09    ; 0aeb0: v_add_nc_u32_e32 v5, v9, v5
    dd 0x7f143903    ; 0aeb4: v_mov_b16_e32 v10.h, v3.l
    dd 0x4a062109    ; 0aeb8: v_add_nc_u32_e32 v3, v9, v16
    dd 0x7f163904    ; 0aebc: v_mov_b16_e32 v11.h, v4.l
    dd 0x4a080d09    ; 0aec0: v_add_nc_u32_e32 v4, v9, v6
    dd 0x7f183905    ; 0aec4: v_mov_b16_e32 v12.h, v5.l
    dd 0xcf410109, 0x00120109, 0x06000705    ; 0aec8: v_dual_add_nc_u32 v5, v9, v18 :: v_dual_add_nc_u32 v6, v9, v7
    dd 0xbf883f9f    ; 0aed4: s_wait_alu depctr_va_vdst(3)
    dd 0xd8380201, 0x000b0a08    ; 0aed8: ds_store_2addr_b32 v8, v10, v11 offset0:1 offset1:2
    dd 0x7f063904    ; 0aee0: v_mov_b16_e32 v3.h, v4.l
    dd 0x7f0a3906    ; 0aee4: v_mov_b16_e32 v5.h, v6.l
    dd 0xbf881f9f    ; 0aee8: s_wait_alu depctr_va_vdst(1)
    dd 0xd8380403, 0x00030c08    ; 0aeec: ds_store_2addr_b32 v8, v12, v3 offset0:3 offset1:4
    dd 0xbf880f9f    ; 0aef4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380500, 0x00050208    ; 0aef8: ds_store_2addr_b32 v8, v2, v5 offset1:5
    dd 0x8c7e067e    ; 0af00: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbe822007    ; 0af04: s_and_saveexec_b32 s2, s7
    dd 0xbfa50009    ; 0af08: s_cbranch_execz 9
    dd 0xbfc00000    ; 0af0c: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0af10: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e040280    ; 0af14: v_mov_b32_e32 v2, 0
    dd 0x7c9c023f    ; 0af18: v_cmp_ge_u32_e32 vcc_lo, s63, v1
    dd 0x020202c1    ; 0af1c: v_cndmask_b32_e32 v1, -1, v1, vcc_lo
    dd 0xbf880f9f    ; 0af20: s_wait_alu depctr_va_vdst(0)
    dd 0xee068040, 0x00800000, 0x00000002    ; 0af24: global_store_b32 v2, v1, s[64:65]
    dd 0xbfc50000    ; 0af30: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 0af34: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 0af38: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0af3c: s_barrier_signal -1
    dd 0x8405813d    ; 0af40: s_lshl_b32 s5, s61, 1
    dd 0xbf870009    ; 0af44: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8104ff05, 0x000139fe    ; 0af48: s_add_co_i32 s4, s5, 0x139fe
    dd 0x8105ff05, 0x000136fe    ; 0af50: s_add_co_i32 s5, s5, 0x136fe
    dd 0xbfc00000    ; 0af58: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0af5c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100004, 0x01020005    ; 0af60: v_dual_mov_b32 v1, s4 :: v_dual_mov_b32 v2, s5
    dd 0xbf94ffff    ; 0af68: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 0af6c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x02000002    ; 0af70: ds_load_u16 v2, v2
    dd 0xd8f00000, 0x01000001    ; 0af78: ds_load_u16 v1, v1
    dd 0xbfc60001    ; 0af80: s_wait_dscnt 0x1
    dd 0x7e040502    ; 0af84: v_readfirstlane_b32 s2, v2
    dd 0xbfc60000    ; 0af88: s_wait_dscnt 0x0
    dd 0x7e060501    ; 0af8c: v_readfirstlane_b32 s3, v1
    dd 0x81020302    ; 0af90: s_add_co_i32 s2, s2, s3
    dd 0xbf870009    ; 0af94: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf083f02    ; 0af98: s_cmp_gt_u32 s2, s63
    dd 0x980380c1    ; 0af9c: s_cselect_b32 s3, -1, 0
    dd 0x8b067e21    ; 0afa0: s_and_b32 s6, s33, exec_lo
    dd 0xbfa10223    ; 0afa4: s_cbranch_scc0 547
    dd 0x8f000301    ; 0afa8: s_nor_b32 s0, s1, s3
    dd 0xbf870009    ; 0afac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe812000    ; 0afb0: s_and_saveexec_b32 s1, s0
    dd 0xbfa508ba    ; 0afb4: s_cbranch_execz 2234
    dd 0xd635000e, 0x04007c42    ; 0afb8: v_mad_u32 v14, s66, s62, v0
    dd 0x8100ff3e, 0x0001ffff    ; 0afc0: s_add_co_i32 s0, s62, 0x1ffff
    dd 0xbe81653e    ; 0afc8: s_cvt_f32_u32 s1, s62
    dd 0x81823e80    ; 0afcc: s_sub_co_i32 s2, 0, s62
    dd 0xca220080, 0x03000082    ; 0afd0: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v0, 2, v0
    dd 0xbf8700a9    ; 0afd8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6840001, 0x02010001    ; 0afdc: v_s_rcp_f32 s1, s1
    dd 0xbf88ff83    ; 0afe4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380200ff, 0x00011c00    ; 0afe8: v_or_b32_e32 v1, 0x11c00, v0
    dd 0x4a0400ff, 0x00011f00    ; 0aff0: v_add_nc_u32_e32 v2, 0x11f00, v0
    dd 0x4a0800ff, 0x00011d80    ; 0aff8: v_add_nc_u32_e32 v4, 0x11d80, v0
    dd 0xbf870005    ; 0b000: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xa201ff01, 0x4f7ffffe    ; 0b004: s_mul_f32 s1, s1, 0x4f7ffffe
    dd 0xbf880f9f    ; 0b00c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x00000001    ; 0b010: ds_load_b32 v0, v1
    dd 0xd8d80000, 0x02000002    ; 0b018: ds_load_b32 v2, v2
    dd 0xd8d80000, 0x0f000004    ; 0b020: ds_load_b32 v15, v4
    dd 0xbe816701    ; 0b028: s_cvt_u32_f32 s1, s1
    dd 0xbf87049b    ; 0b02c: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96020102    ; 0b030: s_mul_i32 s2, s2, s1
    dd 0x96820201    ; 0b034: s_mul_hi_u32 s2, s1, s2
    dd 0xbf870499    ; 0b038: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81010201    ; 0b03c: s_add_co_i32 s1, s1, s2
    dd 0x96810100    ; 0b040: s_mul_hi_u32 s1, s0, s1
    dd 0xbf8704b9    ; 0b044: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x96023e01    ; 0b048: s_mul_i32 s2, s1, s62
    dd 0x81038101    ; 0b04c: s_add_co_i32 s3, s1, 1
    dd 0x81800200    ; 0b050: s_sub_co_i32 s0, s0, s2
    dd 0x81823e00    ; 0b054: s_sub_co_i32 s2, s0, s62
    dd 0xbfc60002    ; 0b058: s_wait_dscnt 0x2
    dd 0xbf88ff8b    ; 0b05c: s_wait_alu depctr_vm_vsrc(2)
    dd 0x30020081    ; 0b060: v_lshlrev_b32_e32 v1, 1, v0
    dd 0xbf093e00    ; 0b064: s_cmp_ge_u32 s0, s62
    dd 0x98010103    ; 0b068: s_cselect_b32 s1, s3, s1
    dd 0x98000002    ; 0b06c: s_cselect_b32 s0, s2, s0
    dd 0xbf88ff83    ; 0b070: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0802ff, 0x00013a00    ; 0b074: v_add_nc_u32_e32 v4, 0x13a00, v1
    dd 0xbf881f9f    ; 0b07c: s_wait_alu depctr_va_vdst(1)
    dd 0xd8f07400, 0x05000001    ; 0b080: ds_load_u16 v5, v1 offset:29696
    dd 0x81028101    ; 0b088: s_add_co_i32 s2, s1, 1
    dd 0xbf093e00    ; 0b08c: s_cmp_ge_u32 s0, s62
    dd 0xbf880f9f    ; 0b090: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x06000004    ; 0b094: ds_load_u16 v6, v4
    dd 0x98000102    ; 0b09c: s_cselect_b32 s0, s2, s1
    dd 0xbf88ff83    ; 0b0a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0004, 0x02021c00    ; 0b0a4: v_mul_lo_u32 v4, s0, v14
    dd 0xbfc60001    ; 0b0ac: s_wait_dscnt 0x1
    dd 0xbf870091    ; 0b0b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf550091, 0x00040102, 0x05000504    ; 0b0b4: v_dual_lshrrev_b32 v4, 17, v4 :: v_dual_add_nc_u32 v5, v2, v5
    dd 0xcf552084, 0x0005008f, 0x10400502    ; 0b0c0: v_dual_lshrrev_b32 v2, 4, v5 :: v_dual_bitop2_b32 v16, 15, v5 bitop3:0x40
    dd 0xbfc60000    ; 0b0cc: s_wait_dscnt 0x0
    dd 0xbf870091    ; 0b0d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a040d02    ; 0b0d4: v_add_nc_u32_e32 v2, v2, v6
    dd 0xd6fa000c, 0x00e9ff02, 0x000000d0    ; 0b0d8: v_mad_nc_u64_u32 v[12:13], v2, 0xd0, s[58:59]
    dd 0xbe84007e    ; 0b0e4: s_mov_b32 s4, exec_lo
    dd 0x7d942080    ; 0b0e8: v_cmpx_eq_u32_e32 0, v16
    dd 0xbfa5006f    ; 0b0ec: s_cbranch_execz 111
    dd 0x4a0202ff, 0x00013400    ; 0b0f0: v_add_nc_u32_e32 v1, 0x13400, v1
    dd 0xbf880f9f    ; 0b0f8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x01000001    ; 0b0fc: ds_load_u16 v1, v1
    dd 0xbfc60000    ; 0b104: s_wait_dscnt 0x0
    dd 0x4c100b01    ; 0b108: v_sub_nc_u32_e32 v8, v1, v5
    dd 0xbf870001    ; 0b10c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c981090    ; 0b110: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0xbf88ff83    ; 0b114: s_wait_alu depctr_vm_vsrc(0)
    dd 0x26021090    ; 0b118: v_min_u32_e32 v1, 16, v8
    dd 0xbf880f9f    ; 0b11c: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x0000000c    ; 0b120: global_store_b128 v[12:13], v[0:3], off
    dd 0xbfc50000    ; 0b12c: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 0b130: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5005d    ; 0b134: s_cbranch_execz 93
    dd 0xbf88ff83    ; 0b138: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a000283    ; 0b13c: v_add_nc_u32_e32 v0, 3, v1
    dd 0xbf8700a1    ; 0b140: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3612009c    ; 0b144: v_and_b32_e32 v9, 28, v0
    dd 0xbe80007e    ; 0b148: s_mov_b32 s0, exec_lo
    dd 0x7d980309    ; 0b14c: v_cmpx_gt_u32_e32 v9, v1
    dd 0xbfa50022    ; 0b150: s_cbranch_execz 34
    dd 0x4c0a0309    ; 0b154: v_sub_nc_u32_e32 v5, v9, v1
    dd 0x7c981090    ; 0b158: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0x7e020280    ; 0b15c: v_mov_b32_e32 v1, 0
    dd 0xbe810080    ; 0b160: s_mov_b32 s1, 0
    dd 0x02001090    ; 0b164: v_cndmask_b32_e32 v0, 16, v8, vcc_lo
    dd 0xbf870091    ; 0b168: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30000082    ; 0b16c: v_lshlrev_b32_e32 v0, 2, v0
    dd 0xd6fa0006, 0x0401ff02, 0x000000d0    ; 0b170: v_mad_nc_u64_u32 v[6:7], v2, 0xd0, v[0:1]
    dd 0xbf870091    ; 0b17c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x500c0c3a    ; 0b180: v_add_nc_u64_e32 v[6:7], s[58:59], v[6:7]
    dd 0x500c0cff, 0x00000050    ; 0b184: v_add_nc_u64_e32 v[6:7], 0x50, v[6:7]
    dd 0xbf880f9f    ; 0b18c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0b190: s_clause 0x2
    dd 0xee06807c, 0x02000000, 0xffffc006    ; 0b194: global_store_b32 v[6:7], v4, off offset:-64
    dd 0xee06807c, 0x00800000, 0x00000006    ; 0b1a0: global_store_b32 v[6:7], v1, off
    dd 0xee06807c, 0x00800000, 0x00004006    ; 0b1ac: global_store_b32 v[6:7], v1, off offset:64
    dd 0xbfc50000    ; 0b1b8: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0b1bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x500c0c84    ; 0b1c0: v_add_nc_u64_e32 v[6:7], 4, v[6:7]
    dd 0x4a0a0ac1    ; 0b1c4: v_add_nc_u32_e32 v5, -1, v5
    dd 0xbf8704a1    ; 0b1c8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c940a80    ; 0b1cc: v_cmp_eq_u32_e32 vcc_lo, 0, v5
    dd 0x8c01016a    ; 0b1d0: s_or_b32 s1, vcc_lo, s1
    dd 0x917e017e    ; 0b1d4: s_and_not1_b32 exec_lo, exec_lo, s1
    dd 0xbfa6ffec    ; 0b1d8: s_cbranch_execnz 65516
    dd 0x8c7e007e    ; 0b1dc: s_or_b32 exec_lo, exec_lo, s0
    dd 0x7c981290    ; 0b1e0: v_cmp_gt_u32_e32 vcc_lo, 16, v9
    dd 0x8b7e6a7e    ; 0b1e4: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50030    ; 0b1e8: s_cbranch_execz 48
    dd 0xcf210104, 0x000000c4, 0x11000905    ; 0b1ec: v_dual_mov_b32 v5, v4 :: v_dual_add_nc_u32 v17, -4, v9
    dd 0x7e0c0304    ; 0b1f8: v_mov_b32_e32 v6, v4
    dd 0x7c981090    ; 0b1fc: v_cmp_gt_u32_e32 vcc_lo, 16, v8
    dd 0xcf208104, 0x00000080, 0x01000007    ; 0b200: v_dual_mov_b32 v7, v4 :: v_dual_mov_b32 v1, 0
    dd 0xbe800080    ; 0b20c: s_mov_b32 s0, 0
    dd 0xbf8704c9    ; 0b210: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xbe810000    ; 0b214: s_mov_b32 s1, s0
    dd 0x02001090    ; 0b218: v_cndmask_b32_e32 v0, 16, v8, vcc_lo
    dd 0xbe820000    ; 0b21c: s_mov_b32 s2, s0
    dd 0xbe830000    ; 0b220: s_mov_b32 s3, s0
    dd 0x7e143a02    ; 0b224: v_mov_b64_e32 v[10:11], s[2:3]
    dd 0x7e103a00    ; 0b228: v_mov_b64_e32 v[8:9], s[0:1]
    dd 0xd6460000, 0x02310500    ; 0b22c: v_lshl_add_u32 v0, v0, 2, 12
    dd 0xbf870091    ; 0b234: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360000ff, 0x000000f0    ; 0b238: v_and_b32_e32 v0, 0xf0, v0
    dd 0xd6fa0000, 0x0401ff02, 0x000000d0    ; 0b240: v_mad_nc_u64_u32 v[0:1], v2, 0xd0, v[0:1]
    dd 0xbf870091    ; 0b24c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5000003a    ; 0b250: v_add_nc_u64_e32 v[0:1], s[58:59], v[0:1]
    dd 0x500000ff, 0x00000050    ; 0b254: v_add_nc_u64_e32 v[0:1], 0x50, v[0:1]
    dd 0xbf880f9f    ; 0b25c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0b260: s_clause 0x2
    dd 0xee07407c, 0x02000000, 0xffffc000    ; 0b264: global_store_b128 v[0:1], v[4:7], off offset:-64
    dd 0xee07407c, 0x04000000, 0x00000000    ; 0b270: global_store_b128 v[0:1], v[8:11], off
    dd 0xee07407c, 0x04000000, 0x00004000    ; 0b27c: global_store_b128 v[0:1], v[8:11], off offset:64
    dd 0xbfc50000    ; 0b288: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0b28c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50000090    ; 0b290: v_add_nc_u64_e32 v[0:1], 16, v[0:1]
    dd 0x4a222284    ; 0b294: v_add_nc_u32_e32 v17, 4, v17
    dd 0xbf8704a1    ; 0b298: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c92228b    ; 0b29c: v_cmp_lt_u32_e32 vcc_lo, 11, v17
    dd 0x8c00006a    ; 0b2a0: s_or_b32 s0, vcc_lo, s0
    dd 0x917e007e    ; 0b2a4: s_and_not1_b32 exec_lo, exec_lo, s0
    dd 0xbfa6ffec    ; 0b2a8: s_cbranch_execnz 65516
    dd 0x8c7e047e    ; 0b2ac: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 0b2b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30042082    ; 0b2b4: v_lshlrev_b32_e32 v2, 2, v16
    dd 0xbf870001    ; 0b2b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5000050c    ; 0b2bc: v_add_nc_u64_e32 v[0:1], v[12:13], v[2:3]
    dd 0xbf880f9f    ; 0b2c0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0b2c4: s_clause 0x2
    dd 0xee06807c, 0x02000000, 0x00001000    ; 0b2c8: global_store_b32 v[0:1], v4, off offset:16
    dd 0xee06807c, 0x07800000, 0x00005000    ; 0b2d4: global_store_b32 v[0:1], v15, off offset:80
    dd 0xee06807c, 0x07000000, 0x00009000    ; 0b2e0: global_store_b32 v[0:1], v14, off offset:144
    dd 0xbfb60003    ; 0b2ec: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 0b2f0: s_endpgm
    dd 0xbe804ec1    ; 0b2f4: s_barrier_signal -1
    dd 0xbf94ffff    ; 0b2f8: s_barrier_wait 0xffff
    dd 0xbe92007e    ; 0b2fc: s_mov_b32 s18, exec_lo
    dd 0x7d88004b    ; 0b300: v_cmpx_gt_i32_e32 s75, v0
    dd 0xbfa50635    ; 0b304: s_cbranch_execz 1589
    dd 0xbf88ff83    ; 0b308: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf408042, 0x00000080, 0x10000002    ; 0b30c: v_dual_add_nc_u32 v2, s66, v0 :: v_dual_mov_b32 v16, 0
    dd 0x7e220280    ; 0b318: v_mov_b32_e32 v17, 0
    dd 0xbe950080    ; 0b31c: s_mov_b32 s21, 0
    dd 0xbf870002    ; 0b320: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6fa000e, 0x02007b02    ; 0b324: v_mad_nc_u64_u32 v[14:15], v2, s61, 0
    dd 0xbe940015    ; 0b32c: s_mov_b32 s20, s21
    dd 0xbe960015    ; 0b330: s_mov_b32 s22, s21
    dd 0xbe970015    ; 0b334: s_mov_b32 s23, s21
    dd 0xbe980015    ; 0b338: s_mov_b32 s24, s21
    dd 0xbe990015    ; 0b33c: s_mov_b32 s25, s21
    dd 0x3410049f    ; 0b340: v_ashrrev_i32_e32 v8, 31, v2
    dd 0x7e043a14    ; 0b344: v_mov_b64_e32 v[2:3], s[20:21]
    dd 0x7e083a16    ; 0b348: v_mov_b64_e32 v[4:5], s[22:23]
    dd 0x7e0c3a18    ; 0b34c: v_mov_b64_e32 v[6:7], s[24:25]
    dd 0xbf870114    ; 0b350: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd635000f, 0x043c7b08    ; 0b354: v_mad_u32 v15, v8, s61, v15
    dd 0x7e183b06    ; 0b35c: v_mov_b64_e32 v[12:13], v[6:7]
    dd 0xbf870224    ; 0b360: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7e143b04    ; 0b364: v_mov_b64_e32 v[10:11], v[4:5]
    dd 0x7e103b02    ; 0b368: v_mov_b64_e32 v[8:9], v[2:3]
    dd 0xd652000e, 0x00c9050e    ; 0b36c: v_lshl_add_u64 v[14:15], v[14:15], 2, s[50:51]
    dd 0xbfa0002a    ; 0b374: s_branch 42
    dd 0x8c7e167e    ; 0b378: s_or_b32 exec_lo, exec_lo, s22
    dd 0xd5010014, 0x01a90280    ; 0b37c: v_cndmask_b32_e64 v20, 0, 1, vcc_lo
    dd 0x7c942685    ; 0b384: v_cmp_eq_u32_e32 vcc_lo, 5, v19
    dd 0xd44a0001, 0x02022684    ; 0b388: v_cmp_eq_u32_e64 s1, 4, v19
    dd 0xd44a0002, 0x02022683    ; 0b390: v_cmp_eq_u32_e64 s2, 3, v19
    dd 0xd44a0003, 0x02022682    ; 0b398: v_cmp_eq_u32_e64 s3, 2, v19
    dd 0xd44a0004, 0x02022681    ; 0b3a0: v_cmp_eq_u32_e64 s4, 1, v19
    dd 0xd44a0005, 0x02022680    ; 0b3a8: v_cmp_eq_u32_e64 s5, 0, v19
    dd 0x4a262911    ; 0b3b0: v_add_nc_u32_e32 v19, v17, v20
    dd 0xcf24910d, 0x6a12010c, 0x0c01120d    ; 0b3b4: v_dual_cndmask_b32 v13, v13, v18, vcc_lo :: v_dual_cndmask_b32 v12, v12, v18, s1
    dd 0xcf24910b, 0x0212010a, 0x0a03120b    ; 0b3c0: v_dual_cndmask_b32 v11, v11, v18, s2 :: v_dual_cndmask_b32 v10, v10, v18, s3
    dd 0xbf870004    ; 0b3cc: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf249109, 0x04120108, 0x08051209    ; 0b3d0: v_dual_cndmask_b32 v9, v9, v18, s4 :: v_dual_cndmask_b32 v8, v8, v18, s5
    dd 0xd5010007, 0x01a82907    ; 0b3dc: v_cndmask_b32_e64 v7, v7, s20, vcc_lo
    dd 0xd5010006, 0x00042906    ; 0b3e4: v_cndmask_b32_e64 v6, v6, s20, s1
    dd 0xd5010005, 0x00082905    ; 0b3ec: v_cndmask_b32_e64 v5, v5, s20, s2
    dd 0xd5010004, 0x000c2904    ; 0b3f4: v_cndmask_b32_e64 v4, v4, s20, s3
    dd 0xd5010003, 0x00102903    ; 0b3fc: v_cndmask_b32_e64 v3, v3, s20, s4
    dd 0xd5010002, 0x00142902    ; 0b404: v_cndmask_b32_e64 v2, v2, s20, s5
    dd 0x8c7e137e    ; 0b40c: s_or_b32 exec_lo, exec_lo, s19
    dd 0x81148114    ; 0b410: s_add_co_i32 s20, s20, 1
    dd 0x7e220313    ; 0b414: v_mov_b32_e32 v17, v19
    dd 0xbf073d14    ; 0b418: s_cmp_lg_u32 s20, s61
    dd 0xbfa10545    ; 0b41c: s_cbranch_scc0 1349
    dd 0xbf870001    ; 0b420: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c9a223e    ; 0b424: v_cmp_ne_u32_e32 vcc_lo, s62, v17
    dd 0x4a2422c1    ; 0b428: v_add_nc_u32_e32 v18, -1, v17
    dd 0x84828214    ; 0b42c: s_lshl_b64 s[2:3], s[20:21], 2
    dd 0x7e26023e    ; 0b430: v_mov_b32_e32 v19, s62
    dd 0xbf88ff83    ; 0b434: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50281c02    ; 0b438: v_add_nc_u64_e32 v[20:21], s[2:3], v[14:15]
    dd 0xa9820230    ; 0b43c: s_add_nc_u64 s[2:3], s[48:49], s[2:3]
    dd 0xd44a0001, 0x02022481    ; 0b440: v_cmp_eq_u32_e64 s1, 1, v18
    dd 0xbf887f9f    ; 0b448: s_wait_alu depctr_va_vdst(7)
    dd 0xee050002, 0x00000016, 0x00000010    ; 0b44c: global_load_b32 v22, v16, s[2:3]
    dd 0xbfc50000    ; 0b458: s_wait_xcnt 0x0
    dd 0xd44a0002, 0x02022482    ; 0b45c: v_cmp_eq_u32_e64 s2, 2, v18
    dd 0xd44a0003, 0x02022483    ; 0b464: v_cmp_eq_u32_e64 s3, 3, v18
    dd 0xbf883f9f    ; 0b46c: s_wait_alu depctr_va_vdst(3)
    dd 0xee05007c, 0x00000014, 0x00000014    ; 0b470: global_load_b32 v20, v[20:21], off
    dd 0xd44a0004, 0x02022484    ; 0b47c: v_cmp_eq_u32_e64 s4, 4, v18
    dd 0xd44a0005, 0x02022485    ; 0b484: v_cmp_eq_u32_e64 s5, 5, v18
    dd 0xd5010012, 0x00061308    ; 0b48c: v_cndmask_b32_e64 v18, v8, v9, s1
    dd 0xbf870091    ; 0b494: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010012, 0x000a1512    ; 0b498: v_cndmask_b32_e64 v18, v18, v10, s2
    dd 0xd5010012, 0x000e1712    ; 0b4a0: v_cndmask_b32_e64 v18, v18, v11, s3
    dd 0xbf8700a1    ; 0b4a8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010012, 0x00121912    ; 0b4ac: v_cndmask_b32_e64 v18, v18, v12, s4
    dd 0xbfc00000    ; 0b4b4: s_wait_loadcnt 0x0
    dd 0xcf244112, 0x050d0114, 0x12001615    ; 0b4b8: v_dual_cndmask_b32 v21, v18, v13, s5 :: v_dual_add_f32 v18, v20, v22
    dd 0xbf8704a1    ; 0b4c4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd4140001, 0x02022b12    ; 0b4c8: v_cmp_gt_f32_e64 s1, v18, v21
    dd 0x8c01016a    ; 0b4d0: s_or_b32 s1, vcc_lo, s1
    dd 0xbe932001    ; 0b4d4: s_and_saveexec_b32 s19, s1
    dd 0xbfa5ffcc    ; 0b4d8: s_cbranch_execz 65484
    dd 0x7c88223e    ; 0b4dc: v_cmp_gt_i32_e32 vcc_lo, s62, v17
    dd 0xd4430001, 0x0202223e    ; 0b4e0: v_cmp_le_i32_e64 s1, s62, v17
    dd 0xbf870091    ; 0b4e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5227c13, 0x00062280    ; 0b4ec: v_subrev_co_ci_u32_e64 v19, null, 0, v17, s1
    dd 0xd4410001, 0x02022680    ; 0b4f4: v_cmp_lt_i32_e64 s1, 0, v19
    dd 0xbf88ff83    ; 0b4fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a2826c1    ; 0b500: v_add_nc_u32_e32 v20, -1, v19
    dd 0xbf870001    ; 0b504: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd44a0002, 0x02022881    ; 0b508: v_cmp_eq_u32_e64 s2, 1, v20
    dd 0xd44a0003, 0x02022882    ; 0b510: v_cmp_eq_u32_e64 s3, 2, v20
    dd 0xd44a0004, 0x02022883    ; 0b518: v_cmp_eq_u32_e64 s4, 3, v20
    dd 0xd44a0005, 0x02022884    ; 0b520: v_cmp_eq_u32_e64 s5, 4, v20
    dd 0xd44a0006, 0x02022885    ; 0b528: v_cmp_eq_u32_e64 s6, 5, v20
    dd 0xd5010014, 0x000a1308    ; 0b530: v_cndmask_b32_e64 v20, v8, v9, s2
    dd 0xbf870091    ; 0b538: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x000e1514    ; 0b53c: v_cndmask_b32_e64 v20, v20, v10, s3
    dd 0xd5010014, 0x00121714    ; 0b544: v_cndmask_b32_e64 v20, v20, v11, s4
    dd 0xbf870091    ; 0b54c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x00161914    ; 0b550: v_cndmask_b32_e64 v20, v20, v12, s5
    dd 0xd5010014, 0x001a1b14    ; 0b558: v_cndmask_b32_e64 v20, v20, v13, s6
    dd 0xbf8704a1    ; 0b560: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd4140002, 0x02022912    ; 0b564: v_cmp_gt_f32_e64 s2, v18, v20
    dd 0x8b010201    ; 0b56c: s_and_b32 s1, s1, s2
    dd 0xbe962001    ; 0b570: s_and_saveexec_b32 s22, s1
    dd 0xbfa5ff80    ; 0b574: s_cbranch_execz 65408
    dd 0xbe970080    ; 0b578: s_mov_b32 s23, 0
    dd 0x7e280313    ; 0b57c: v_mov_b32_e32 v20, v19
    dd 0xbf870001    ; 0b580: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a2628c1    ; 0b584: v_add_nc_u32_e32 v19, -1, v20
    dd 0xd44a0001, 0x02022885    ; 0b588: v_cmp_eq_u32_e64 s1, 5, v20
    dd 0xd44a0002, 0x02022884    ; 0b590: v_cmp_eq_u32_e64 s2, 4, v20
    dd 0xd44a0003, 0x02022883    ; 0b598: v_cmp_eq_u32_e64 s3, 3, v20
    dd 0xd44a0004, 0x02022882    ; 0b5a0: v_cmp_eq_u32_e64 s4, 2, v20
    dd 0xd44a0005, 0x02022881    ; 0b5a8: v_cmp_eq_u32_e64 s5, 1, v20
    dd 0xd44a0006, 0x02022880    ; 0b5b0: v_cmp_eq_u32_e64 s6, 0, v20
    dd 0xd44c0007, 0x02022882    ; 0b5b8: v_cmp_gt_u32_e64 s7, 2, v20
    dd 0x4a2828c2    ; 0b5c0: v_add_nc_u32_e32 v20, -2, v20
    dd 0xd44a0008, 0x02022681    ; 0b5c4: v_cmp_eq_u32_e64 s8, 1, v19
    dd 0xd44a0009, 0x02022682    ; 0b5cc: v_cmp_eq_u32_e64 s9, 2, v19
    dd 0xd44a000a, 0x02022683    ; 0b5d4: v_cmp_eq_u32_e64 s10, 3, v19
    dd 0xd44a000b, 0x02022684    ; 0b5dc: v_cmp_eq_u32_e64 s11, 4, v19
    dd 0xd44a000c, 0x02022685    ; 0b5e4: v_cmp_eq_u32_e64 s12, 5, v19
    dd 0xd44a000d, 0x02022881    ; 0b5ec: v_cmp_eq_u32_e64 s13, 1, v20
    dd 0xd44a000e, 0x02022882    ; 0b5f4: v_cmp_eq_u32_e64 s14, 2, v20
    dd 0xd44a000f, 0x02022883    ; 0b5fc: v_cmp_eq_u32_e64 s15, 3, v20
    dd 0xd44a0010, 0x02022884    ; 0b604: v_cmp_eq_u32_e64 s16, 4, v20
    dd 0xd44a0011, 0x02022885    ; 0b60c: v_cmp_eq_u32_e64 s17, 5, v20
    dd 0xcf249108, 0x08090102, 0x15080314    ; 0b614: v_dual_cndmask_b32 v20, v8, v9, s8 :: v_dual_cndmask_b32 v21, v2, v3, s8
    dd 0xbf870091    ; 0b620: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249114, 0x090a0115, 0x15090414    ; 0b624: v_dual_cndmask_b32 v20, v20, v10, s9 :: v_dual_cndmask_b32 v21, v21, v4, s9
    dd 0xcf249114, 0x0a0b0115, 0x150a0514    ; 0b630: v_dual_cndmask_b32 v20, v20, v11, s10 :: v_dual_cndmask_b32 v21, v21, v5, s10
    dd 0xbf870091    ; 0b63c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249114, 0x0b0c0115, 0x150b0614    ; 0b640: v_dual_cndmask_b32 v20, v20, v12, s11 :: v_dual_cndmask_b32 v21, v21, v6, s11
    dd 0xcf249114, 0x0c0d0115, 0x150c0714    ; 0b64c: v_dual_cndmask_b32 v20, v20, v13, s12 :: v_dual_cndmask_b32 v21, v21, v7, s12
    dd 0xbf870231    ; 0b658: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xcf24910d, 0x0114010c, 0x0c02140d    ; 0b65c: v_dual_cndmask_b32 v13, v13, v20, s1 :: v_dual_cndmask_b32 v12, v12, v20, s2
    dd 0xcf24910b, 0x0314010a, 0x0a04140b    ; 0b668: v_dual_cndmask_b32 v11, v11, v20, s3 :: v_dual_cndmask_b32 v10, v10, v20, s4
    dd 0xcf249109, 0x05140108, 0x08061409    ; 0b674: v_dual_cndmask_b32 v9, v9, v20, s5 :: v_dual_cndmask_b32 v8, v8, v20, s6
    dd 0xcf249107, 0x01150106, 0x06021507    ; 0b680: v_dual_cndmask_b32 v7, v7, v21, s1 :: v_dual_cndmask_b32 v6, v6, v21, s2
    dd 0xcf249105, 0x03150104, 0x04041505    ; 0b68c: v_dual_cndmask_b32 v5, v5, v21, s3 :: v_dual_cndmask_b32 v4, v4, v21, s4
    dd 0xcf249103, 0x05150102, 0x02061503    ; 0b698: v_dual_cndmask_b32 v3, v3, v21, s5 :: v_dual_cndmask_b32 v2, v2, v21, s6
    dd 0xbf870094    ; 0b6a4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x00361308    ; 0b6a8: v_cndmask_b32_e64 v20, v8, v9, s13
    dd 0xd5010014, 0x003a1514    ; 0b6b0: v_cndmask_b32_e64 v20, v20, v10, s14
    dd 0xbf870091    ; 0b6b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x003e1714    ; 0b6bc: v_cndmask_b32_e64 v20, v20, v11, s15
    dd 0xd5010014, 0x00421914    ; 0b6c4: v_cndmask_b32_e64 v20, v20, v12, s16
    dd 0xbf870091    ; 0b6cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010014, 0x00461b14    ; 0b6d0: v_cndmask_b32_e64 v20, v20, v13, s17
    dd 0xd41b0001, 0x02022912    ; 0b6d8: v_cmp_ngt_f32_e64 s1, v18, v20
    dd 0x8c010107    ; 0b6e0: s_or_b32 s1, s7, s1
    dd 0xbf870499    ; 0b6e4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b01017e    ; 0b6e8: s_and_b32 s1, exec_lo, s1
    dd 0x8c171701    ; 0b6ec: s_or_b32 s23, s1, s23
    dd 0xbf870009    ; 0b6f0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x917e177e    ; 0b6f4: s_and_not1_b32 exec_lo, exec_lo, s23
    dd 0xbfa6ffa0    ; 0b6f8: s_cbranch_execnz 65440
    dd 0x8c7e177e    ; 0b6fc: s_or_b32 exec_lo, exec_lo, s23
    dd 0xbfa0ff1d    ; 0b700: s_branch 65309
    dd 0xbe822000    ; 0b704: s_and_saveexec_b32 s2, s0
    dd 0xbfa50020    ; 0b708: s_cbranch_execz 32
    dd 0xbf88ff83    ; 0b70c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd71f0001, 0x0201007e    ; 0b710: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe85007e    ; 0b718: s_mov_b32 s5, exec_lo
    dd 0xbe83007e    ; 0b71c: s_mov_b32 s3, exec_lo
    dd 0xbf870001    ; 0b720: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 0b724: v_cmpx_eq_u32_e32 0, v1
    dd 0xbfa50008    ; 0b728: s_cbranch_execz 8
    dd 0x7e040280    ; 0b72c: v_mov_b32_e32 v2, 0
    dd 0xbe851805    ; 0b730: s_bcnt1_i32_b32 s5, s5
    dd 0xbf870009    ; 0b734: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e060205    ; 0b738: v_mov_b32_e32 v3, s5
    dd 0xbf880f9f    ; 0b73c: s_wait_alu depctr_va_vdst(0)
    dd 0xee0d4034, 0x01980002, 0x00000002    ; 0b740: global_atomic_add_u32 v2, v2, v3, s[52:53] th:TH_ATOMIC_RETURN scope:SCOPE_DEV
    dd 0xbfc50000    ; 0b74c: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 0b750: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc00000    ; 0b754: s_wait_loadcnt 0x0
    dd 0x7e060502    ; 0b758: v_readfirstlane_b32 s3, v2
    dd 0xbf88ff83    ; 0b75c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0402ff, 0x0004b400    ; 0b760: v_mov_b32_e32 v2, 0x4b400
    dd 0x8105c14a    ; 0b768: s_add_co_i32 s5, s74, -1
    dd 0x4a020203    ; 0b76c: v_add_nc_u32_e32 v1, s3, v1
    dd 0xbf870001    ; 0b770: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c940205    ; 0b774: v_cmp_eq_u32_e32 vcc_lo, s5, v1
    dd 0xd5010001, 0x01a90280    ; 0b778: v_cndmask_b32_e64 v1, 0, 1, vcc_lo
    dd 0xbf880f9f    ; 0b780: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000102    ; 0b784: ds_store_b32 v2, v1
    dd 0x8c7e027e    ; 0b78c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc90000    ; 0b790: s_wait_storecnt_dscnt 0x0
    dd 0xbe804ec1    ; 0b794: s_barrier_signal -1
    dd 0xbf88ff83    ; 0b798: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0202ff, 0x0004b400    ; 0b79c: v_mov_b32_e32 v1, 0x4b400
    dd 0xbf94ffff    ; 0b7a4: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 0b7a8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x01000001    ; 0b7ac: ds_load_b32 v1, v1
    dd 0xbfc60000    ; 0b7b4: s_wait_dscnt 0x0
    dd 0x7c940280    ; 0b7b8: v_cmp_eq_u32_e32 vcc_lo, 0, v1
    dd 0xbfa3f873    ; 0b7bc: s_cbranch_vccz 63603
    dd 0xbfa006b7    ; 0b7c0: s_branch 1719
    dd 0xbe820080    ; 0b7c4: s_mov_b32 s2, 0
    dd 0xbe832000    ; 0b7c8: s_and_saveexec_b32 s3, s0
    dd 0xbfa5057d    ; 0b7cc: s_cbranch_execz 1405
    dd 0xbf88ff83    ; 0b7d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 0b7d4: v_mov_b32_e32 v1, 0
    dd 0xbf04813d    ; 0b7d8: s_cmp_lt_i32 s61, 1
    dd 0xbfa20012    ; 0b7dc: s_cbranch_scc1 18
    dd 0xbe8400ff, 0x00013700    ; 0b7e0: s_mov_b32 s4, 0x13700
    dd 0xbe85003d    ; 0b7e8: s_mov_b32 s5, s61
    dd 0xbf870009    ; 0b7ec: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8105c105    ; 0b7f0: s_add_co_i32 s5, s5, -1
    dd 0xbfc00000    ; 0b7f4: s_wait_loadcnt 0x0
    dd 0x7e040204    ; 0b7f8: v_mov_b32_e32 v2, s4
    dd 0x81048204    ; 0b7fc: s_add_co_i32 s4, s4, 2
    dd 0xbf068005    ; 0b800: s_cmp_eq_u32 s5, 0
    dd 0xbf880f9f    ; 0b804: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x03000002    ; 0b808: ds_load_u16 v3, v2
    dd 0xd87c0300, 0x00000102    ; 0b810: ds_store_b16 v2, v1 offset:768
    dd 0xbfc60001    ; 0b818: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 0b81c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a020701    ; 0b820: v_add_nc_u32_e32 v1, v1, v3
    dd 0xbfa1fff1    ; 0b824: s_cbranch_scc0 65521
    dd 0x8b077e0c    ; 0b828: s_and_b32 s7, s12, exec_lo
    dd 0x8c7e037e    ; 0b82c: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfa0fd01    ; 0b830: s_branch 64769
    dd 0x8b6a037e    ; 0b834: s_and_b32 vcc_lo, exec_lo, s3
    dd 0xbfa40691    ; 0b838: s_cbranch_vccnz 1681
    dd 0xbf0aff3c, 0x00000101    ; 0b83c: s_cmp_lt_u32 s60, 0x101
    dd 0x960d3c3e    ; 0b844: s_mul_i32 s13, s62, s60
    dd 0x96063d4a    ; 0b848: s_mul_i32 s6, s74, s61
    dd 0xbe870080    ; 0b84c: s_mov_b32 s7, 0
    dd 0xbe81653e    ; 0b850: s_cvt_f32_u32 s1, s62
    dd 0x980380c1    ; 0b854: s_cselect_b32 s3, -1, 0
    dd 0xbf0aff02, 0x000001c9    ; 0b858: s_cmp_lt_u32 s2, 0x1c9
    dd 0xbf8704a9    ; 0b860: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd6840001, 0x02010001    ; 0b864: v_s_rcp_f32 s1, s1
    dd 0x980280c1    ; 0b86c: s_cselect_b32 s2, -1, 0
    dd 0x8b0c0203    ; 0b870: s_and_b32 s12, s3, s2
    dd 0xbf04ff0d, 0x00000601    ; 0b874: s_cmp_lt_i32 s13, 0x601
    dd 0x980e80c1    ; 0b87c: s_cselect_b32 s14, -1, 0
    dd 0x84828206    ; 0b880: s_lshl_b64 s[2:3], s[6:7], 2
    dd 0x8106ff3e, 0x0001ffff    ; 0b884: s_add_co_i32 s6, s62, 0x1ffff
    dd 0x81873e80    ; 0b88c: s_sub_co_i32 s7, 0, s62
    dd 0x8b0e0e0c    ; 0b890: s_and_b32 s14, s12, s14
    dd 0xa98a020a    ; 0b894: s_add_nc_u64 s[10:11], s[10:11], s[2:3]
    dd 0xa201ff01, 0x4f7ffffe    ; 0b898: s_mul_f32 s1, s1, 0x4f7ffffe
    dd 0xbf87059b    ; 0b8a0: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe816701    ; 0b8a4: s_cvt_u32_f32 s1, s1
    dd 0x96070107    ; 0b8a8: s_mul_i32 s7, s7, s1
    dd 0xbf870499    ; 0b8ac: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96870701    ; 0b8b0: s_mul_hi_u32 s7, s1, s7
    dd 0x81010701    ; 0b8b4: s_add_co_i32 s1, s1, s7
    dd 0xbf870499    ; 0b8b8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96810106    ; 0b8bc: s_mul_hi_u32 s1, s6, s1
    dd 0x96073e01    ; 0b8c0: s_mul_i32 s7, s1, s62
    dd 0x810c8101    ; 0b8c4: s_add_co_i32 s12, s1, 1
    dd 0x81860706    ; 0b8c8: s_sub_co_i32 s6, s6, s7
    dd 0xbf870009    ; 0b8cc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81873e06    ; 0b8d0: s_sub_co_i32 s7, s6, s62
    dd 0xbf093e06    ; 0b8d4: s_cmp_ge_u32 s6, s62
    dd 0x9801010c    ; 0b8d8: s_cselect_b32 s1, s12, s1
    dd 0x98060607    ; 0b8dc: s_cselect_b32 s6, s7, s6
    dd 0x81078101    ; 0b8e0: s_add_co_i32 s7, s1, 1
    dd 0xbf093e06    ; 0b8e4: s_cmp_ge_u32 s6, s62
    dd 0x980c0107    ; 0b8e8: s_cselect_b32 s12, s7, s1
    dd 0x8b017e0e    ; 0b8ec: s_and_b32 s1, s14, exec_lo
    dd 0xbfa10538    ; 0b8f0: s_cbranch_scc0 1336
    dd 0xbf04810d    ; 0b8f4: s_cmp_lt_i32 s13, 1
    dd 0xbfa205fa    ; 0b8f8: s_cbranch_scc1 1530
    dd 0xbf88ff83    ; 0b8fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0001, 0x0202000c    ; 0b900: v_mul_lo_u32 v1, s12, v0
    dd 0x30040082    ; 0b908: v_lshlrev_b32_e32 v2, 2, v0
    dd 0xa9820232    ; 0b90c: s_add_nc_u64 s[2:3], s[50:51], s[2:3]
    dd 0x7e060280    ; 0b910: v_mov_b32_e32 v3, 0
    dd 0x84068a0c    ; 0b914: s_lshl_b32 s6, s12, 10
    dd 0x381000ff, 0x00000300    ; 0b918: v_or_b32_e32 v8, 0x300, v0
    dd 0xbe870080    ; 0b920: s_mov_b32 s7, 0
    dd 0x381200ff, 0x00000200    ; 0b924: v_or_b32_e32 v9, 0x200, v0
    dd 0x50080436    ; 0b92c: v_add_nc_u64_e32 v[4:5], s[54:55], v[2:3]
    dd 0x500c0438    ; 0b930: v_add_nc_u64_e32 v[6:7], s[56:57], v[2:3]
    dd 0xd72c000a, 0x0202100c    ; 0b934: v_mul_lo_u32 v10, s12, v8
    dd 0xbe8e0080    ; 0b93c: s_mov_b32 s14, 0
    dd 0xd72c000b, 0x0202120c    ; 0b940: v_mul_lo_u32 v11, s12, v9
    dd 0x381a00ff, 0x00000100    ; 0b948: v_or_b32_e32 v13, 0x100, v0
    dd 0xa9820802    ; 0b950: s_add_nc_u64 s[2:3], s[2:3], s[8:9]
    dd 0x7e180302    ; 0b954: v_mov_b32_e32 v12, v2
    dd 0x50100402    ; 0b958: v_add_nc_u64_e32 v[8:9], s[2:3], v[2:3]
    dd 0xbf870003    ; 0b95c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd72c000d, 0x02021a0c    ; 0b960: v_mul_lo_u32 v13, s12, v13
    dd 0xbfa0000d    ; 0b968: s_branch 13
    dd 0x8c7e017e    ; 0b96c: s_or_b32 exec_lo, exec_lo, s1
    dd 0x500808ff, 0x00001000    ; 0b970: v_add_nc_u64_e32 v[4:5], 0x1000, v[4:5]
    dd 0x500c0cff, 0x00001000    ; 0b978: v_add_nc_u64_e32 v[6:7], 0x1000, v[6:7]
    dd 0x501010ff, 0x00001000    ; 0b980: v_add_nc_u64_e32 v[8:9], 0x1000, v[8:9]
    dd 0xb78e0400    ; 0b988: s_addk_co_i32 s14, 0x400
    dd 0x81070607    ; 0b98c: s_add_co_i32 s7, s7, s6
    dd 0x4a1818ff, 0x00001000    ; 0b990: v_add_nc_u32_e32 v12, 0x1000, v12
    dd 0xbf040d0e    ; 0b998: s_cmp_lt_i32 s14, s13
    dd 0xbfa105d1    ; 0b99c: s_cbranch_scc0 1489
    dd 0xbf88ff83    ; 0b9a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a32000e    ; 0b9a4: v_add_nc_u32_e32 v25, s14, v0
    dd 0xbf8701c1    ; 0b9a8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xd4440003, 0x0202320d    ; 0b9ac: v_cmp_gt_i32_e64 s3, s13, v25
    dd 0x4a2832ff, 0x00000100    ; 0b9b4: v_add_nc_u32_e32 v20, 0x100, v25
    dd 0x4a1e32ff, 0x00000200    ; 0b9bc: v_add_nc_u32_e32 v15, 0x200, v25
    dd 0x4a1c32ff, 0x00000300    ; 0b9c4: v_add_nc_u32_e32 v14, 0x300, v25
    dd 0xd4440002, 0x0202280d    ; 0b9cc: v_cmp_gt_i32_e64 s2, s13, v20
    dd 0xbf870193    ; 0b9d4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd4440001, 0x02021e0d    ; 0b9d8: v_cmp_gt_i32_e64 s1, s13, v15
    dd 0x7c881c0d    ; 0b9e0: v_cmp_gt_i32_e32 vcc_lo, s13, v14
    dd 0xbfc00002    ; 0b9e4: s_wait_loadcnt 0x2
    dd 0xbf8700a3    ; 0b9e8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010002, 0x000a2880    ; 0b9ec: v_cndmask_b32_e64 v2, 0, v20, s2
    dd 0xbfc00000    ; 0b9f4: s_wait_loadcnt 0x0
    dd 0x3e200482    ; 0b9f8: v_lshlrev_b64_e32 v[16:17], 2, v[2:3]
    dd 0xd5010002, 0x00061e80    ; 0b9fc: v_cndmask_b32_e64 v2, 0, v15, s1
    dd 0xbf870191    ; 0ba04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x3e240482    ; 0ba08: v_lshlrev_b64_e32 v[18:19], 2, v[2:3]
    dd 0x50342036    ; 0ba0c: v_add_nc_u64_e32 v[26:27], s[54:55], v[16:17]
    dd 0xbfc60002    ; 0ba10: s_wait_dscnt 0x2
    dd 0x5038200a    ; 0ba14: v_add_nc_u64_e32 v[28:29], s[10:11], v[16:17]
    dd 0x50202038    ; 0ba18: v_add_nc_u64_e32 v[16:17], s[56:57], v[16:17]
    dd 0x02041c80    ; 0ba1c: v_cndmask_b32_e32 v2, 0, v14, vcc_lo
    dd 0x503c2436    ; 0ba20: v_add_nc_u64_e32 v[30:31], s[54:55], v[18:19]
    dd 0x5040240a    ; 0ba24: v_add_nc_u64_e32 v[32:33], s[10:11], v[18:19]
    dd 0x50442438    ; 0ba28: v_add_nc_u64_e32 v[34:35], s[56:57], v[18:19]
    dd 0xbf870004    ; 0ba2c: s_delay_alu instid0(VALU_DEP_4)
    dd 0x3e480482    ; 0ba30: v_lshlrev_b64_e32 v[36:37], 2, v[2:3]
    dd 0xbf880f9f    ; 0ba34: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000016, 0x0000001a    ; 0ba38: global_load_b32 v22, v[26:27], off
    dd 0xee05007c, 0x00000017, 0x0000001c    ; 0ba44: global_load_b32 v23, v[28:29], off
    dd 0xee05007c, 0x00000018, 0x00000010    ; 0ba50: global_load_b32 v24, v[16:17], off
    dd 0xee05007c, 0x00000012, 0x0000001e    ; 0ba5c: global_load_b32 v18, v[30:31], off
    dd 0xee05007c, 0x00000013, 0x00000020    ; 0ba68: global_load_b32 v19, v[32:33], off
    dd 0xbfc50004    ; 0ba74: s_wait_xcnt 0x4
    dd 0xbf88ff93    ; 0ba78: s_wait_alu depctr_vm_vsrc(4)
    dd 0x50344836    ; 0ba7c: v_add_nc_u64_e32 v[26:27], s[54:55], v[36:37]
    dd 0xbfc50003    ; 0ba80: s_wait_xcnt 0x3
    dd 0xbf88ff8f    ; 0ba84: s_wait_alu depctr_vm_vsrc(3)
    dd 0x5038480a    ; 0ba88: v_add_nc_u64_e32 v[28:29], s[10:11], v[36:37]
    dd 0xbfc50001    ; 0ba8c: s_wait_xcnt 0x1
    dd 0xbf88ff87    ; 0ba90: s_wait_alu depctr_vm_vsrc(1)
    dd 0x503c4838    ; 0ba94: v_add_nc_u64_e32 v[30:31], s[56:57], v[36:37]
    dd 0xee05007c, 0x00000015, 0x00000022    ; 0ba98: global_load_b32 v21, v[34:35], off
    dd 0xbf882f9f    ; 0baa4: s_wait_alu depctr_va_vdst(2)
    dd 0xee05007c, 0x00000002, 0x0000001a    ; 0baa8: global_load_b32 v2, v[26:27], off
    dd 0xbf881f9f    ; 0bab4: s_wait_alu depctr_va_vdst(1)
    dd 0xee05007c, 0x00000010, 0x0000001c    ; 0bab8: global_load_b32 v16, v[28:29], off
    dd 0xbf880f9f    ; 0bac4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000011, 0x0000001e    ; 0bac8: global_load_b32 v17, v[30:31], off
    dd 0xbfc50000    ; 0bad4: s_wait_xcnt 0x0
    dd 0xbe882003    ; 0bad8: s_and_saveexec_b32 s8, s3
    dd 0xbfa5004b    ; 0badc: s_cbranch_execz 75
    dd 0xbf88ff8b    ; 0bae0: s_wait_alu depctr_vm_vsrc(2)
    dd 0xee05007c, 0x0000001a, 0x00000004    ; 0bae4: global_load_b32 v26, v[4:5], off
    dd 0xee05007c, 0x0000001b, 0x00000006    ; 0baf0: global_load_b32 v27, v[6:7], off
    dd 0xbf88ff8f    ; 0bafc: s_wait_alu depctr_vm_vsrc(3)
    dd 0xee05007c, 0x0000001d, 0x00000008    ; 0bb00: global_load_b32 v29, v[8:9], off
    dd 0x4a380207    ; 0bb0c: v_add_nc_u32_e32 v28, s7, v1
    dd 0xbfc00002    ; 0bb10: s_wait_loadcnt 0x2
    dd 0xbf88ff8f    ; 0bb14: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870091    ; 0bb18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf551095, 0x001c0081, 0x1e001a1c    ; 0bb1c: v_dual_lshrrev_b32 v28, 21, v28 :: v_dual_lshlrev_b32 v30, 1, v26
    dd 0xd60b001c, 0x0479ff1c, 0x00000300    ; 0bb28: v_mad_u32_u24 v28, v28, 0x300, v30
    dd 0x4a3c3cff, 0x00013400    ; 0bb34: v_add_nc_u32_e32 v30, 0x13400, v30
    dd 0xbf881f9f    ; 0bb3c: s_wait_alu depctr_va_vdst(1)
    dd 0xd8f07400, 0x1f00001c    ; 0bb40: ds_load_u16 v31, v28 offset:29696
    dd 0xbf880f9f    ; 0bb48: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00600, 0x2000001e    ; 0bb4c: ds_load_u16 v32, v30 offset:1536
    dd 0xbf88ff83    ; 0bb54: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f00000, 0x1c00001e    ; 0bb58: ds_load_u16 v28, v30
    dd 0xbfc00001    ; 0bb60: s_wait_loadcnt 0x1
    dd 0xd834e420, 0x00001b0c    ; 0bb64: ds_store_b32 v12, v27 offset:58400
    dd 0xbfc80003    ; 0bb6c: s_wait_loadcnt_dscnt 0x3
    dd 0xbf88ff83    ; 0bb70: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a363f1d    ; 0bb74: v_add_nc_u32_e32 v27, v29, v31
    dd 0xbf8700a1    ; 0bb78: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x001b008f, 0x21401b1d    ; 0bb7c: v_dual_lshrrev_b32 v29, 4, v27 :: v_dual_bitop2_b32 v33, 15, v27 bitop3:0x40
    dd 0xbfc60002    ; 0bb88: s_wait_dscnt 0x2
    dd 0x4a3c411d    ; 0bb8c: v_add_nc_u32_e32 v30, v29, v32
    dd 0xbf870112    ; 0bb90: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a0003, 0x02024280    ; 0bb94: v_cmp_eq_u32_e64 s3, 0, v33
    dd 0x303e3c85    ; 0bb9c: v_lshlrev_b32_e32 v31, 5, v30
    dd 0xbf870001    ; 0bba0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560020, 0x047d0321    ; 0bba4: v_lshl_or_b32 v32, v33, 1, v31
    dd 0xbf880f9f    ; 0bbac: s_wait_alu depctr_va_vdst(0)
    dd 0xd87ca400, 0x00001920    ; 0bbb0: ds_store_b16 v32, v25 offset:41984
    dd 0xbfc50000    ; 0bbb8: s_wait_xcnt 0x0
    dd 0x8b7e037e    ; 0bbbc: s_and_b32 exec_lo, exec_lo, s3
    dd 0xbfa50012    ; 0bbc0: s_cbranch_execz 18
    dd 0xbf88ff83    ; 0bbc4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350019, 0x047dff1e, 0xffffffe4    ; 0bbc8: v_mad_u32 v25, v30, 0xffffffe4, v31
    dd 0xbfc60002    ; 0bbd4: s_wait_dscnt 0x2
    dd 0x7e38d71c    ; 0bbd8: v_cvt_u32_u16_e32 v28, v28.l
    dd 0xbf870091    ; 0bbdc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x001d011c, 0x1b001b1d    ; 0bbe0: v_dual_lshlrev_b32 v29, 12, v29 :: v_dual_sub_nc_u32 v27, v28, v27
    dd 0x26363690    ; 0bbec: v_min_u32_e32 v27, 16, v27
    dd 0xbf870091    ; 0bbf0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30363698    ; 0bbf4: v_lshlrev_b32_e32 v27, 24, v27
    dd 0xd658001a, 0x046a371d    ; 0bbf8: v_or3_b32 v26, v29, v27, v26
    dd 0xbf880f9f    ; 0bc00: s_wait_alu depctr_va_vdst(0)
    dd 0xd834dd00, 0x00001a19    ; 0bc04: ds_store_b32 v25, v26 offset:56576
    dd 0x8c7e087e    ; 0bc0c: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbe832002    ; 0bc10: s_and_saveexec_b32 s3, s2
    dd 0xbfa5003f    ; 0bc14: s_cbranch_execz 63
    dd 0xbfc00008    ; 0bc18: s_wait_loadcnt 0x8
    dd 0xbf88ff83    ; 0bc1c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411007, 0x000d0081, 0x1a001619    ; 0bc20: v_dual_add_nc_u32 v25, s7, v13 :: v_dual_lshlrev_b32 v26, 1, v22
    dd 0xbe8200ff, 0x00013400    ; 0bc2c: s_mov_b32 s2, 0x13400
    dd 0xbf870481    ; 0bc34: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf550095, 0x00190002, 0x1b001a19    ; 0bc38: v_dual_lshrrev_b32 v25, 21, v25 :: v_dual_add_nc_u32 v27, s2, v26
    dd 0xbf870001    ; 0bc44: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd60b001a, 0x0469ff19, 0x00000300    ; 0bc48: v_mad_u32_u24 v26, v25, 0x300, v26
    dd 0xbf880f9f    ; 0bc54: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x1900001b    ; 0bc58: ds_load_u16 v25, v27
    dd 0xbf88ff83    ; 0bc60: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f00600, 0x1b00001b    ; 0bc64: ds_load_u16 v27, v27 offset:1536
    dd 0xd8f07400, 0x1a00001a    ; 0bc6c: ds_load_u16 v26, v26 offset:29696
    dd 0xbfc00006    ; 0bc74: s_wait_loadcnt 0x6
    dd 0xd834e820, 0x0000180c    ; 0bc78: ds_store_b32 v12, v24 offset:59424
    dd 0xbfc60001    ; 0bc80: s_wait_dscnt 0x1
    dd 0x4a2e3517    ; 0bc84: v_add_nc_u32_e32 v23, v23, v26
    dd 0xbf88ff83    ; 0bc88: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0bc8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0017008f, 0x1c401718    ; 0bc90: v_dual_lshrrev_b32 v24, 4, v23 :: v_dual_bitop2_b32 v28, 15, v23 bitop3:0x40
    dd 0x4a343718    ; 0bc9c: v_add_nc_u32_e32 v26, v24, v27
    dd 0xbf870112    ; 0bca0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a0002, 0x02023880    ; 0bca4: v_cmp_eq_u32_e64 s2, 0, v28
    dd 0x30363485    ; 0bcac: v_lshlrev_b32_e32 v27, 5, v26
    dd 0xbf870001    ; 0bcb0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd656001c, 0x046d031c    ; 0bcb4: v_lshl_or_b32 v28, v28, 1, v27
    dd 0xbf880f9f    ; 0bcbc: s_wait_alu depctr_va_vdst(0)
    dd 0xd87ca400, 0x0000141c    ; 0bcc0: ds_store_b16 v28, v20 offset:41984
    dd 0x8b7e027e    ; 0bcc8: s_and_b32 exec_lo, exec_lo, s2
    dd 0xbfa50011    ; 0bccc: s_cbranch_execz 17
    dd 0xbf88ff83    ; 0bcd0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350014, 0x046dff1a, 0xffffffe4    ; 0bcd4: v_mad_u32 v20, v26, 0xffffffe4, v27
    dd 0x7e32d719    ; 0bce0: v_cvt_u32_u16_e32 v25, v25.l
    dd 0xbf870091    ; 0bce4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x00180119, 0x17001718    ; 0bce8: v_dual_lshlrev_b32 v24, 12, v24 :: v_dual_sub_nc_u32 v23, v25, v23
    dd 0x262e2e90    ; 0bcf4: v_min_u32_e32 v23, 16, v23
    dd 0xbf870091    ; 0bcf8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x302e2e98    ; 0bcfc: v_lshlrev_b32_e32 v23, 24, v23
    dd 0xd6580016, 0x045a2f18    ; 0bd00: v_or3_b32 v22, v24, v23, v22
    dd 0xbf880f9f    ; 0bd08: s_wait_alu depctr_va_vdst(0)
    dd 0xd834dd00, 0x00001614    ; 0bd0c: ds_store_b32 v20, v22 offset:56576
    dd 0x8c7e037e    ; 0bd14: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe822001    ; 0bd18: s_and_saveexec_b32 s2, s1
    dd 0xbfa5003f    ; 0bd1c: s_cbranch_execz 63
    dd 0xbfc00005    ; 0bd20: s_wait_loadcnt 0x5
    dd 0xbf88ff83    ; 0bd24: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411007, 0x000b0081, 0x16001214    ; 0bd28: v_dual_add_nc_u32 v20, s7, v11 :: v_dual_lshlrev_b32 v22, 1, v18
    dd 0xbe8100ff, 0x00013400    ; 0bd34: s_mov_b32 s1, 0x13400
    dd 0xbf870481    ; 0bd3c: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf550095, 0x00140001, 0x17001614    ; 0bd40: v_dual_lshrrev_b32 v20, 21, v20 :: v_dual_add_nc_u32 v23, s1, v22
    dd 0xbf870001    ; 0bd4c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd60b0016, 0x0459ff14, 0x00000300    ; 0bd50: v_mad_u32_u24 v22, v20, 0x300, v22
    dd 0xbf880f9f    ; 0bd5c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x14000017    ; 0bd60: ds_load_u16 v20, v23
    dd 0xbf88ff83    ; 0bd68: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f00600, 0x17000017    ; 0bd6c: ds_load_u16 v23, v23 offset:1536
    dd 0xd8f07400, 0x16000016    ; 0bd74: ds_load_u16 v22, v22 offset:29696
    dd 0xbfc00003    ; 0bd7c: s_wait_loadcnt 0x3
    dd 0xd834ec20, 0x0000150c    ; 0bd80: ds_store_b32 v12, v21 offset:60448
    dd 0xbfc60001    ; 0bd88: s_wait_dscnt 0x1
    dd 0x4a262d13    ; 0bd8c: v_add_nc_u32_e32 v19, v19, v22
    dd 0xbf88ff83    ; 0bd90: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0bd94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0013008f, 0x18401315    ; 0bd98: v_dual_lshrrev_b32 v21, 4, v19 :: v_dual_bitop2_b32 v24, 15, v19 bitop3:0x40
    dd 0x4a2c2f15    ; 0bda4: v_add_nc_u32_e32 v22, v21, v23
    dd 0xbf870112    ; 0bda8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a0001, 0x02023080    ; 0bdac: v_cmp_eq_u32_e64 s1, 0, v24
    dd 0x302e2c85    ; 0bdb4: v_lshlrev_b32_e32 v23, 5, v22
    dd 0xbf870001    ; 0bdb8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560018, 0x045d0318    ; 0bdbc: v_lshl_or_b32 v24, v24, 1, v23
    dd 0xbf880f9f    ; 0bdc4: s_wait_alu depctr_va_vdst(0)
    dd 0xd87ca400, 0x00000f18    ; 0bdc8: ds_store_b16 v24, v15 offset:41984
    dd 0x8b7e017e    ; 0bdd0: s_and_b32 exec_lo, exec_lo, s1
    dd 0xbfa50011    ; 0bdd4: s_cbranch_execz 17
    dd 0xbf88ff83    ; 0bdd8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd635000f, 0x045dff16, 0xffffffe4    ; 0bddc: v_mad_u32 v15, v22, 0xffffffe4, v23
    dd 0x7e28d714    ; 0bde8: v_cvt_u32_u16_e32 v20, v20.l
    dd 0xbf870091    ; 0bdec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x00150114, 0x13001315    ; 0bdf0: v_dual_lshlrev_b32 v21, 12, v21 :: v_dual_sub_nc_u32 v19, v20, v19
    dd 0x26262690    ; 0bdfc: v_min_u32_e32 v19, 16, v19
    dd 0xbf870091    ; 0be00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30262698    ; 0be04: v_lshlrev_b32_e32 v19, 24, v19
    dd 0xd6580012, 0x044a2715    ; 0be08: v_or3_b32 v18, v21, v19, v18
    dd 0xbf880f9f    ; 0be10: s_wait_alu depctr_va_vdst(0)
    dd 0xd834dd00, 0x0000120f    ; 0be14: ds_store_b32 v15, v18 offset:56576
    dd 0x8c7e027e    ; 0be1c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbe81206a    ; 0be20: s_and_saveexec_b32 s1, vcc_lo
    dd 0xbfa5fed1    ; 0be24: s_cbranch_execz 65233
    dd 0xbf88ff83    ; 0be28: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a1e1407    ; 0be2c: v_add_nc_u32_e32 v15, s7, v10
    dd 0xbfc00002    ; 0be30: s_wait_loadcnt 0x2
    dd 0xbf870091    ; 0be34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf455081, 0x00020095, 0x0f000f12    ; 0be38: v_dual_lshlrev_b32 v18, 1, v2 :: v_dual_lshrrev_b32 v15, 21, v15
    dd 0x4a2624ff, 0x00013400    ; 0be44: v_add_nc_u32_e32 v19, 0x13400, v18
    dd 0xbf870002    ; 0be4c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd60b0012, 0x0449ff0f, 0x00000300    ; 0be50: v_mad_u32_u24 v18, v15, 0x300, v18
    dd 0xbf880f9f    ; 0be5c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x0f000013    ; 0be60: ds_load_u16 v15, v19
    dd 0xbf88ff83    ; 0be68: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8f00600, 0x13000013    ; 0be6c: ds_load_u16 v19, v19 offset:1536
    dd 0xd8f07400, 0x12000012    ; 0be74: ds_load_u16 v18, v18 offset:29696
    dd 0xbfc00000    ; 0be7c: s_wait_loadcnt 0x0
    dd 0xd834f020, 0x0000110c    ; 0be80: ds_store_b32 v12, v17 offset:61472
    dd 0xbfc60001    ; 0be88: s_wait_dscnt 0x1
    dd 0x4a202510    ; 0be8c: v_add_nc_u32_e32 v16, v16, v18
    dd 0xbf88ff83    ; 0be90: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0be94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0010008f, 0x14401011    ; 0be98: v_dual_lshrrev_b32 v17, 4, v16 :: v_dual_bitop2_b32 v20, 15, v16 bitop3:0x40
    dd 0x4a242711    ; 0bea4: v_add_nc_u32_e32 v18, v17, v19
    dd 0xbf870112    ; 0bea8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c942880    ; 0beac: v_cmp_eq_u32_e32 vcc_lo, 0, v20
    dd 0x30262485    ; 0beb0: v_lshlrev_b32_e32 v19, 5, v18
    dd 0xbf870001    ; 0beb4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6560014, 0x044d0314    ; 0beb8: v_lshl_or_b32 v20, v20, 1, v19
    dd 0xbf880f9f    ; 0bec0: s_wait_alu depctr_va_vdst(0)
    dd 0xd87ca400, 0x00000e14    ; 0bec4: ds_store_b16 v20, v14 offset:41984
    dd 0x8b7e6a7e    ; 0becc: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5fea6    ; 0bed0: s_cbranch_execz 65190
    dd 0xbf88ff83    ; 0bed4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd635000e, 0x044dff12, 0xffffffe4    ; 0bed8: v_mad_u32 v14, v18, 0xffffffe4, v19
    dd 0x7e1ed70f    ; 0bee4: v_cvt_u32_u16_e32 v15, v15.l
    dd 0xbf870091    ; 0bee8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf45408c, 0x0011010f, 0x0f001011    ; 0beec: v_dual_lshlrev_b32 v17, 12, v17 :: v_dual_sub_nc_u32 v15, v15, v16
    dd 0x261e1e90    ; 0bef8: v_min_u32_e32 v15, 16, v15
    dd 0xbf870091    ; 0befc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x301e1e98    ; 0bf00: v_lshlrev_b32_e32 v15, 24, v15
    dd 0xd6580002, 0x040a1f11    ; 0bf04: v_or3_b32 v2, v17, v15, v2
    dd 0xbf880f9f    ; 0bf0c: s_wait_alu depctr_va_vdst(0)
    dd 0xd834dd00, 0x0000020e    ; 0bf10: ds_store_b32 v14, v2 offset:56576
    dd 0xbfa0fe94    ; 0bf18: s_branch 65172
    dd 0xbe890080    ; 0bf1c: s_mov_b32 s9, 0
    dd 0xbe980080    ; 0bf20: s_mov_b32 s24, 0
    dd 0xbe8a007e    ; 0bf24: s_mov_b32 s10, exec_lo
    dd 0x7d88664b    ; 0bf28: v_cmpx_gt_i32_e32 s75, v51
    dd 0xbfa503a7    ; 0bf2c: s_cbranch_execz 935
    dd 0xbf88ff83    ; 0bf30: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6fa0002, 0x02007b0c    ; 0bf34: v_mad_nc_u64_u32 v[2:3], v12, s61, 0
    dd 0xca220080, 0x05046a82    ; 0bf3c: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v4, 2, v53
    dd 0xd4440001, 0x0202684b    ; 0bf44: v_cmp_gt_i32_e64 s1, s75, v52
    dd 0xcf59209f, 0x000c00c0, 0x0d143506    ; 0bf4c: v_dual_ashrrev_i32 v6, 31, v12 :: v_dual_bitop2_b32 v13, 64, v53 bitop3:0x14
    dd 0xbf882f9f    ; 0bf58: s_wait_alu depctr_va_vdst(2)
    dd 0xee05c030, 0x0000000e, 0x00000004    ; 0bf5c: global_load_b128 v[14:17], v4, s[48:49]
    dd 0xbfc50000    ; 0bf68: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0bf6c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50080832    ; 0bf70: v_add_nc_u64_e32 v[4:5], s[50:51], v[4:5]
    dd 0xd5010007, 0x00066880    ; 0bf74: v_cndmask_b32_e64 v7, 0, v52, s1
    dd 0xd6350003, 0x040c7b06    ; 0bf7c: v_mad_u32 v3, v6, s61, v3
    dd 0xbf870112    ; 0bf84: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x4a0c0e42    ; 0bf88: v_add_nc_u32_e32 v6, s66, v7
    dd 0xd6520002, 0x04110502    ; 0bf8c: v_lshl_add_u64 v[2:3], v[2:3], 2, v[4:5]
    dd 0xbf870002    ; 0bf94: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6fa000a, 0x02007b06    ; 0bf98: v_mad_nc_u64_u32 v[10:11], v6, s61, 0
    dd 0x34240c9f    ; 0bfa0: v_ashrrev_i32_e32 v18, 31, v6
    dd 0xbf880f9f    ; 0bfa4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000006, 0x00000002    ; 0bfa8: global_load_b128 v[6:9], v[2:3], off
    dd 0xd635000b, 0x042c7b12    ; 0bfb4: v_mad_u32 v11, v18, s61, v11
    dd 0xbfc50000    ; 0bfbc: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0bfc0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0bfc4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x0411050a    ; 0bfc8: v_lshl_add_u64 v[2:3], v[10:11], 2, v[4:5]
    dd 0xbf880f9f    ; 0bfd0: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000002, 0x00000002    ; 0bfd4: global_load_b128 v[2:5], v[2:3], off
    dd 0xbfc00001    ; 0bfe0: s_wait_loadcnt 0x1
    dd 0xc9081d06, 0x13141f07    ; 0bfe4: v_dual_add_f32 v19, v6, v14 :: v_dual_add_f32 v20, v7, v15
    dd 0xcc29400a, 0x1a022108    ; 0bfec: v_pk_add_f32 v[10:11], v[8:9], v[16:17]
    dd 0xbf870091    ; 0bff4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0012, 0x042a2913    ; 0bff8: v_max3_num_f32 v18, v19, v20, v10
    dd 0x2c2e1712    ; 0c000: v_max_num_f32_e32 v23, v18, v11
    dd 0xbf8701c1    ; 0c004: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7e2402fa, 0xff016117    ; 0c008: v_mov_b32_dpp v18, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbfc00000    ; 0c010: s_wait_loadcnt 0x0
    dd 0xc9081d02, 0x0e0e1f03    ; 0c014: v_dual_add_f32 v14, v2, v14 :: v_dual_add_f32 v15, v3, v15
    dd 0xc9082104, 0x10102305    ; 0c01c: v_dual_add_f32 v16, v4, v16 :: v_dual_add_f32 v17, v5, v17
    dd 0x2c2a2517    ; 0c024: v_max_num_f32_e32 v21, v23, v18
    dd 0xbf870112    ; 0c028: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd62a0012, 0x04421f0e    ; 0c02c: v_max3_num_f32 v18, v14, v15, v16
    dd 0x7e2c02fa, 0xff016215    ; 0c034: v_mov_b32_dpp v22, v21 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c03c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca942312, 0x12142d15    ; 0c040: v_dual_max_num_f32 v18, v18, v17 :: v_dual_max_num_f32 v21, v21, v22
    dd 0x7e2c02fa, 0xff016112    ; 0c048: v_mov_b32_dpp v22, v18 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0c050: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3002fa, 0xff016415    ; 0c054: v_mov_b32_dpp v24, v21 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca942d12, 0x16143115    ; 0c05c: v_dual_max_num_f32 v22, v18, v22 :: v_dual_max_num_f32 v21, v21, v24
    dd 0xbf870111    ; 0c064: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3002fa, 0xff016216    ; 0c068: v_mov_b32_dpp v24, v22 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016815    ; 0c070: v_mov_b32_dpp v25, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c078: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf28a116, 0x00180115, 0x18001916    ; 0c07c: v_dual_max_num_f32 v22, v22, v24 :: v_dual_max_num_f32 v24, v21, v25
    dd 0x7e2a02fa, 0xff016416    ; 0c088: v_mov_b32_dpp v21, v22 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf881f9f    ; 0c090: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x1900180d    ; 0c094: ds_bpermute_b32 v25, v13, v24
    dd 0x2c2a2b16    ; 0c09c: v_max_num_f32_e32 v21, v22, v21
    dd 0xbf870091    ; 0c0a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e2c02fa, 0xff016815    ; 0c0a4: v_mov_b32_dpp v22, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2c2a2d15    ; 0c0ac: v_max_num_f32_e32 v21, v21, v22
    dd 0xbf880f9f    ; 0c0b0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1600150d    ; 0c0b4: ds_bpermute_b32 v22, v13, v21
    dd 0xbfc60001    ; 0c0bc: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 0c0c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2c303318    ; 0c0c4: v_max_num_f32_e32 v24, v24, v25
    dd 0xbf870001    ; 0c0c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120005, 0x02023117    ; 0c0cc: v_cmp_eq_f32_e64 s5, v23, v24
    dd 0xd4120004, 0x0202310b    ; 0c0d4: v_cmp_eq_f32_e64 s4, v11, v24
    dd 0xd4120003, 0x0202310a    ; 0c0dc: v_cmp_eq_f32_e64 s3, v10, v24
    dd 0x7c243114    ; 0c0e4: v_cmp_eq_f32_e32 vcc_lo, v20, v24
    dd 0xd41d0002, 0x02023113    ; 0c0e8: v_cmp_neq_f32_e64 s2, v19, v24
    dd 0xbe870805    ; 0c0f0: s_ctz_i32_b32 s7, s5
    dd 0xd5010017, 0x00110680    ; 0c0f4: v_cndmask_b32_e64 v23, 0, 3, s4
    dd 0xbf078005    ; 0c0fc: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 0c100: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0c104: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0c108: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000d0517    ; 0c10c: v_cndmask_b32_e64 v23, v23, 2, s3
    dd 0x8b080805    ; 0c114: s_and_b32 s8, s5, s8
    dd 0xd5010017, 0x01a90317    ; 0c118: v_cndmask_b32_e64 v23, v23, 1, vcc_lo
    dd 0xbf870091    ; 0c120: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000a2e80    ; 0c124: v_cndmask_b32_e64 v23, 0, v23, s2
    dd 0x38306b17    ; 0c12c: v_or_b32_e32 v24, v23, v53
    dd 0xbfa20696    ; 0c130: s_cbranch_scc1 1686
    dd 0xd5010019, 0x00121306    ; 0c134: v_cndmask_b32_e64 v25, v6, v9, s4
    dd 0xbf8701a2    ; 0c13c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd760000d, 0x02000d18    ; 0c140: v_readlane_b32 s13, v24, s6
    dd 0xd44a0004, 0x02020206    ; 0c148: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010018, 0x000e1119    ; 0c150: v_cndmask_b32_e64 v24, v25, v8, s3
    dd 0xbf870091    ; 0c158: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02300f18    ; 0c15c: v_cndmask_b32_e32 v24, v24, v7, vcc_lo
    dd 0xd5010018, 0x000a3106    ; 0c160: v_cndmask_b32_e64 v24, v6, v24, s2
    dd 0xbf870001    ; 0c168: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000b, 0x02000d18    ; 0c16c: v_readlane_b32 s11, v24, s6
    dd 0xbe862004    ; 0c174: s_and_saveexec_b32 s6, s4
    dd 0xbfa50014    ; 0c178: s_cbranch_execz 20
    dd 0xd44d0003, 0x02022e80    ; 0c17c: v_cmp_ne_u32_e64 s3, 0, v23
    dd 0xd44d0004, 0x02022e83    ; 0c184: v_cmp_ne_u32_e64 s4, 3, v23
    dd 0xd44d0005, 0x02022e82    ; 0c18c: v_cmp_ne_u32_e64 s5, 2, v23
    dd 0x8b026a02    ; 0c194: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870009    ; 0c198: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd5010014, 0x0009ff14, 0xff800000    ; 0c19c: v_cndmask_b32_e64 v20, v20, 0xff800000, s2
    dd 0xd5010013, 0x000e26ff, 0xff800000    ; 0c1a8: v_cndmask_b32_e64 v19, 0xff800000, v19, s3
    dd 0xd501000b, 0x001216ff, 0xff800000    ; 0c1b4: v_cndmask_b32_e64 v11, 0xff800000, v11, s4
    dd 0xd501000a, 0x001614ff, 0xff800000    ; 0c1c0: v_cndmask_b32_e64 v10, 0xff800000, v10, s5
    dd 0x8c7e067e    ; 0c1cc: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc60000    ; 0c1d0: s_wait_dscnt 0x0
    dd 0x2c2a2d15    ; 0c1d4: v_max_num_f32_e32 v21, v21, v22
    dd 0xbf870001    ; 0c1d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120005, 0x02022b12    ; 0c1dc: v_cmp_eq_f32_e64 s5, v18, v21
    dd 0xd4120004, 0x02022b11    ; 0c1e4: v_cmp_eq_f32_e64 s4, v17, v21
    dd 0xd4120003, 0x02022b10    ; 0c1ec: v_cmp_eq_f32_e64 s3, v16, v21
    dd 0x7c242b0f    ; 0c1f4: v_cmp_eq_f32_e32 vcc_lo, v15, v21
    dd 0xd41d0002, 0x02022b0e    ; 0c1f8: v_cmp_neq_f32_e64 s2, v14, v21
    dd 0xbe870805    ; 0c200: s_ctz_i32_b32 s7, s5
    dd 0xd5010015, 0x00110680    ; 0c204: v_cndmask_b32_e64 v21, 0, 3, s4
    dd 0xbf078005    ; 0c20c: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 0c210: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0c214: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0c218: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000d0515    ; 0c21c: v_cndmask_b32_e64 v21, v21, 2, s3
    dd 0x8b080805    ; 0c224: s_and_b32 s8, s5, s8
    dd 0xd5010015, 0x01a90315    ; 0c228: v_cndmask_b32_e64 v21, v21, 1, vcc_lo
    dd 0xbf870091    ; 0c230: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000a2a80    ; 0c234: v_cndmask_b32_e64 v21, 0, v21, s2
    dd 0x382c6b15    ; 0c23c: v_or_b32_e32 v22, v21, v53
    dd 0xbfa20678    ; 0c240: s_cbranch_scc1 1656
    dd 0xd5010017, 0x00120b02    ; 0c244: v_cndmask_b32_e64 v23, v2, v5, s4
    dd 0xbf8701a2    ; 0c24c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd760000e, 0x02000d16    ; 0c250: v_readlane_b32 s14, v22, s6
    dd 0xd44a0004, 0x02020206    ; 0c258: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010016, 0x000e0917    ; 0c260: v_cndmask_b32_e64 v22, v23, v4, s3
    dd 0xbf870091    ; 0c268: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x022c0716    ; 0c26c: v_cndmask_b32_e32 v22, v22, v3, vcc_lo
    dd 0xd5010016, 0x000a2d02    ; 0c270: v_cndmask_b32_e64 v22, v2, v22, s2
    dd 0xbf870001    ; 0c278: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000c, 0x02000d16    ; 0c27c: v_readlane_b32 s12, v22, s6
    dd 0xbe862004    ; 0c284: s_and_saveexec_b32 s6, s4
    dd 0xbfa50018    ; 0c288: s_cbranch_execz 24
    dd 0xd44d0003, 0x02022a80    ; 0c28c: v_cmp_ne_u32_e64 s3, 0, v21
    dd 0xd44d0004, 0x02022a82    ; 0c294: v_cmp_ne_u32_e64 s4, 2, v21
    dd 0xd44d0005, 0x02022a83    ; 0c29c: v_cmp_ne_u32_e64 s5, 3, v21
    dd 0x8b026a02    ; 0c2a4: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870149    ; 0c2a8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd501000f, 0x0009ff0f, 0xff800000    ; 0c2ac: v_cndmask_b32_e64 v15, v15, 0xff800000, s2
    dd 0xd501000e, 0x000e1cff, 0xff800000    ; 0c2b8: v_cndmask_b32_e64 v14, 0xff800000, v14, s3
    dd 0xd5010010, 0x001220ff, 0xff800000    ; 0c2c4: v_cndmask_b32_e64 v16, 0xff800000, v16, s4
    dd 0xd5010011, 0x001622ff, 0xff800000    ; 0c2d0: v_cndmask_b32_e64 v17, 0xff800000, v17, s5
    dd 0xd62a0012, 0x04421f0e    ; 0c2dc: v_max3_num_f32 v18, v14, v15, v16
    dd 0xbf870001    ; 0c2e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2c242312    ; 0c2e8: v_max_num_f32_e32 v18, v18, v17
    dd 0x8c7e067e    ; 0c2ec: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870121    ; 0c2f0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e2a02fa, 0xff016112    ; 0c2f4: v_mov_b32_dpp v21, v18 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xd62a0016, 0x042a2913    ; 0c2fc: v_max3_num_f32 v22, v19, v20, v10
    dd 0x2c2a2b12    ; 0c304: v_max_num_f32_e32 v21, v18, v21
    dd 0xbf870112    ; 0c308: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c2e1716    ; 0c30c: v_max_num_f32_e32 v23, v22, v11
    dd 0x7e2c02fa, 0xff016215    ; 0c310: v_mov_b32_dpp v22, v21 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0c318: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3002fa, 0xff016117    ; 0c31c: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xca942d15, 0x15163117    ; 0c324: v_dual_max_num_f32 v21, v21, v22 :: v_dual_max_num_f32 v22, v23, v24
    dd 0xbf870111    ; 0c32c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3002fa, 0xff016415    ; 0c330: v_mov_b32_dpp v24, v21 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016216    ; 0c338: v_mov_b32_dpp v25, v22 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c340: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca943115, 0x15163316    ; 0c344: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v22, v22, v25
    dd 0x7e3002fa, 0xff016815    ; 0c34c: v_mov_b32_dpp v24, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0c354: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3202fa, 0xff016416    ; 0c358: v_mov_b32_dpp v25, v22 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca943115, 0x15183316    ; 0c360: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v24, v22, v25
    dd 0xbf880f9f    ; 0c368: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1600150d    ; 0c36c: ds_bpermute_b32 v22, v13, v21
    dd 0x7e3202fa, 0xff016818    ; 0c374: v_mov_b32_dpp v25, v24 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0c37c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2c303318    ; 0c380: v_max_num_f32_e32 v24, v24, v25
    dd 0xbf880f9f    ; 0c384: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1900180d    ; 0c388: ds_bpermute_b32 v25, v13, v24
    dd 0xbfc60000    ; 0c390: s_wait_dscnt 0x0
    dd 0x2c303318    ; 0c394: v_max_num_f32_e32 v24, v24, v25
    dd 0xd4120005, 0x02023117    ; 0c398: v_cmp_eq_f32_e64 s5, v23, v24
    dd 0xd4120004, 0x0202310b    ; 0c3a0: v_cmp_eq_f32_e64 s4, v11, v24
    dd 0xd4120003, 0x0202310a    ; 0c3a8: v_cmp_eq_f32_e64 s3, v10, v24
    dd 0x7c243114    ; 0c3b0: v_cmp_eq_f32_e32 vcc_lo, v20, v24
    dd 0xd41d0002, 0x02023113    ; 0c3b4: v_cmp_neq_f32_e64 s2, v19, v24
    dd 0xbe870805    ; 0c3bc: s_ctz_i32_b32 s7, s5
    dd 0xd5010017, 0x00110680    ; 0c3c0: v_cndmask_b32_e64 v23, 0, 3, s4
    dd 0xbf078005    ; 0c3c8: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 0c3cc: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0c3d0: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0c3d4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000d0517    ; 0c3d8: v_cndmask_b32_e64 v23, v23, 2, s3
    dd 0x8b080805    ; 0c3e0: s_and_b32 s8, s5, s8
    dd 0xd5010017, 0x01a90317    ; 0c3e4: v_cndmask_b32_e64 v23, v23, 1, vcc_lo
    dd 0xbf8700a1    ; 0c3ec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x000a2e80    ; 0c3f0: v_cndmask_b32_e64 v23, 0, v23, s2
    dd 0xbf88ff83    ; 0c3f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38306b17    ; 0c3fc: v_or_b32_e32 v24, v23, v53
    dd 0xbfa2062e    ; 0c400: s_cbranch_scc1 1582
    dd 0xd5010019, 0x00121306    ; 0c404: v_cndmask_b32_e64 v25, v6, v9, s4
    dd 0xbf8701a2    ; 0c40c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd7600011, 0x02000d18    ; 0c410: v_readlane_b32 s17, v24, s6
    dd 0xd44a0004, 0x02020206    ; 0c418: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010018, 0x000e1119    ; 0c420: v_cndmask_b32_e64 v24, v25, v8, s3
    dd 0xbf870091    ; 0c428: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02300f18    ; 0c42c: v_cndmask_b32_e32 v24, v24, v7, vcc_lo
    dd 0xd5010018, 0x000a3106    ; 0c430: v_cndmask_b32_e64 v24, v6, v24, s2
    dd 0xbf870001    ; 0c438: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd760000f, 0x02000d18    ; 0c43c: v_readlane_b32 s15, v24, s6
    dd 0xbe862004    ; 0c444: s_and_saveexec_b32 s6, s4
    dd 0xbfa50014    ; 0c448: s_cbranch_execz 20
    dd 0xd44d0003, 0x02022e80    ; 0c44c: v_cmp_ne_u32_e64 s3, 0, v23
    dd 0xd44d0004, 0x02022e82    ; 0c454: v_cmp_ne_u32_e64 s4, 2, v23
    dd 0xd44d0005, 0x02022e83    ; 0c45c: v_cmp_ne_u32_e64 s5, 3, v23
    dd 0x8b026a02    ; 0c464: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870009    ; 0c468: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd5010014, 0x0009ff14, 0xff800000    ; 0c46c: v_cndmask_b32_e64 v20, v20, 0xff800000, s2
    dd 0xd5010013, 0x000e26ff, 0xff800000    ; 0c478: v_cndmask_b32_e64 v19, 0xff800000, v19, s3
    dd 0xd501000a, 0x001214ff, 0xff800000    ; 0c484: v_cndmask_b32_e64 v10, 0xff800000, v10, s4
    dd 0xd501000b, 0x001616ff, 0xff800000    ; 0c490: v_cndmask_b32_e64 v11, 0xff800000, v11, s5
    dd 0x8c7e067e    ; 0c49c: s_or_b32 exec_lo, exec_lo, s6
    dd 0x2c2a2d15    ; 0c4a0: v_max_num_f32_e32 v21, v21, v22
    dd 0xbf870001    ; 0c4a4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd4120005, 0x02022b12    ; 0c4a8: v_cmp_eq_f32_e64 s5, v18, v21
    dd 0xd4120004, 0x02022b11    ; 0c4b0: v_cmp_eq_f32_e64 s4, v17, v21
    dd 0xd4120003, 0x02022b10    ; 0c4b8: v_cmp_eq_f32_e64 s3, v16, v21
    dd 0x7c242b0f    ; 0c4c0: v_cmp_eq_f32_e32 vcc_lo, v15, v21
    dd 0xd41d0002, 0x02022b0e    ; 0c4c4: v_cmp_neq_f32_e64 s2, v14, v21
    dd 0xbe870805    ; 0c4cc: s_ctz_i32_b32 s7, s5
    dd 0xd5010015, 0x00110680    ; 0c4d0: v_cndmask_b32_e64 v21, 0, 3, s4
    dd 0xbf078005    ; 0c4d8: s_cmp_lg_u32 s5, 0
    dd 0x98068007    ; 0c4dc: s_cselect_b32 s6, s7, 0
    dd 0x8108c105    ; 0c4e0: s_add_co_i32 s8, s5, -1
    dd 0xbf8700a1    ; 0c4e4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000d0515    ; 0c4e8: v_cndmask_b32_e64 v21, v21, 2, s3
    dd 0x8b080805    ; 0c4f0: s_and_b32 s8, s5, s8
    dd 0xd5010015, 0x01a90315    ; 0c4f4: v_cndmask_b32_e64 v21, v21, 1, vcc_lo
    dd 0xbf870091    ; 0c4fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010015, 0x000a2a80    ; 0c500: v_cndmask_b32_e64 v21, 0, v21, s2
    dd 0x382c6b15    ; 0c508: v_or_b32_e32 v22, v21, v53
    dd 0xbfa20611    ; 0c50c: s_cbranch_scc1 1553
    dd 0xd5010017, 0x00120b02    ; 0c510: v_cndmask_b32_e64 v23, v2, v5, s4
    dd 0xbf8701a2    ; 0c518: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd7600012, 0x02000d16    ; 0c51c: v_readlane_b32 s18, v22, s6
    dd 0xd44a0004, 0x02020206    ; 0c524: v_cmp_eq_u32_e64 s4, s6, v1
    dd 0xd5010016, 0x000e0917    ; 0c52c: v_cndmask_b32_e64 v22, v23, v4, s3
    dd 0xbf870091    ; 0c534: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x022c0716    ; 0c538: v_cndmask_b32_e32 v22, v22, v3, vcc_lo
    dd 0xd5010016, 0x000a2d02    ; 0c53c: v_cndmask_b32_e64 v22, v2, v22, s2
    dd 0xbf870001    ; 0c544: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600010, 0x02000d16    ; 0c548: v_readlane_b32 s16, v22, s6
    dd 0xbe862004    ; 0c550: s_and_saveexec_b32 s6, s4
    dd 0xbfa50018    ; 0c554: s_cbranch_execz 24
    dd 0xd44d0003, 0x02022a80    ; 0c558: v_cmp_ne_u32_e64 s3, 0, v21
    dd 0xd44d0004, 0x02022a82    ; 0c560: v_cmp_ne_u32_e64 s4, 2, v21
    dd 0xd44d0005, 0x02022a83    ; 0c568: v_cmp_ne_u32_e64 s5, 3, v21
    dd 0x8b026a02    ; 0c570: s_and_b32 s2, s2, vcc_lo
    dd 0xbf870149    ; 0c574: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd501000f, 0x0009ff0f, 0xff800000    ; 0c578: v_cndmask_b32_e64 v15, v15, 0xff800000, s2
    dd 0xd501000e, 0x000e1cff, 0xff800000    ; 0c584: v_cndmask_b32_e64 v14, 0xff800000, v14, s3
    dd 0xd5010010, 0x001220ff, 0xff800000    ; 0c590: v_cndmask_b32_e64 v16, 0xff800000, v16, s4
    dd 0xd5010011, 0x001622ff, 0xff800000    ; 0c59c: v_cndmask_b32_e64 v17, 0xff800000, v17, s5
    dd 0xd62a0012, 0x04421f0e    ; 0c5a8: v_max3_num_f32 v18, v14, v15, v16
    dd 0xbf870001    ; 0c5b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2c242312    ; 0c5b4: v_max_num_f32_e32 v18, v18, v17
    dd 0x8c7e067e    ; 0c5b8: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870121    ; 0c5bc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x7e2a02fa, 0xff016112    ; 0c5c0: v_mov_b32_dpp v21, v18 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xd62a0016, 0x042a2913    ; 0c5c8: v_max3_num_f32 v22, v19, v20, v10
    dd 0x2c2a2b12    ; 0c5d0: v_max_num_f32_e32 v21, v18, v21
    dd 0xbf870112    ; 0c5d4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2c2e1716    ; 0c5d8: v_max_num_f32_e32 v23, v22, v11
    dd 0x7e2c02fa, 0xff016215    ; 0c5dc: v_mov_b32_dpp v22, v21 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0c5e4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3002fa, 0xff016117    ; 0c5e8: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xca942d15, 0x15163117    ; 0c5f0: v_dual_max_num_f32 v21, v21, v22 :: v_dual_max_num_f32 v22, v23, v24
    dd 0xbf870111    ; 0c5f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e3002fa, 0xff016415    ; 0c5fc: v_mov_b32_dpp v24, v21 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7e3202fa, 0xff016216    ; 0c604: v_mov_b32_dpp v25, v22 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0c60c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca943115, 0x15163316    ; 0c610: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v22, v22, v25
    dd 0x7e3002fa, 0xff016815    ; 0c618: v_mov_b32_dpp v24, v21 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 0c620: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e3202fa, 0xff016416    ; 0c624: v_mov_b32_dpp v25, v22 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xca943115, 0x15183316    ; 0c62c: v_dual_max_num_f32 v21, v21, v24 :: v_dual_max_num_f32 v24, v22, v25
    dd 0xbf880f9f    ; 0c634: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1600150d    ; 0c638: ds_bpermute_b32 v22, v13, v21
    dd 0x7e3202fa, 0xff016818    ; 0c640: v_mov_b32_dpp v25, v24 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0c648: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2c303318    ; 0c64c: v_max_num_f32_e32 v24, v24, v25
    dd 0xbf880f9f    ; 0c650: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1900180d    ; 0c654: ds_bpermute_b32 v25, v13, v24
    dd 0xbfc60000    ; 0c65c: s_wait_dscnt 0x0
    dd 0x2c303318    ; 0c660: v_max_num_f32_e32 v24, v24, v25
    dd 0xd4120004, 0x02023117    ; 0c664: v_cmp_eq_f32_e64 s4, v23, v24
    dd 0xd4120003, 0x0202310b    ; 0c66c: v_cmp_eq_f32_e64 s3, v11, v24
    dd 0x7c24310a    ; 0c674: v_cmp_eq_f32_e32 vcc_lo, v10, v24
    dd 0xd4120005, 0x02023114    ; 0c678: v_cmp_eq_f32_e64 s5, v20, v24
    dd 0xd4120002, 0x02023113    ; 0c680: v_cmp_eq_f32_e64 s2, v19, v24
    dd 0xbe870804    ; 0c688: s_ctz_i32_b32 s7, s4
    dd 0xd501000a, 0x000d0680    ; 0c68c: v_cndmask_b32_e64 v10, 0, 3, s3
    dd 0xbf078004    ; 0c694: s_cmp_lg_u32 s4, 0
    dd 0x98088007    ; 0c698: s_cselect_b32 s8, s7, 0
    dd 0x8106c104    ; 0c69c: s_add_co_i32 s6, s4, -1
    dd 0xbf8700a1    ; 0c6a0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd501000a, 0x01a9050a    ; 0c6a4: v_cndmask_b32_e64 v10, v10, 2, vcc_lo
    dd 0x8b060604    ; 0c6ac: s_and_b32 s6, s4, s6
    dd 0xd501000a, 0x0015030a    ; 0c6b0: v_cndmask_b32_e64 v10, v10, 1, s5
    dd 0xbf870091    ; 0c6b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000a, 0x0009010a    ; 0c6bc: v_cndmask_b32_e64 v10, v10, 0, s2
    dd 0x38146b0a    ; 0c6c4: v_or_b32_e32 v10, v10, v53
    dd 0xbfa205c8    ; 0c6c8: s_cbranch_scc1 1480
    dd 0xcf289115, 0x00160106, 0x0903090b    ; 0c6cc: v_dual_max_num_f32 v11, v21, v22 :: v_dual_cndmask_b32 v9, v6, v9, s3
    dd 0xbf870112    ; 0c6d8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600014, 0x0200110a    ; 0c6dc: v_readlane_b32 s20, v10, s8
    dd 0xd4120007, 0x02021712    ; 0c6e4: v_cmp_eq_f32_e64 s7, v18, v11
    dd 0xbf870003    ; 0c6ec: s_delay_alu instid0(VALU_DEP_3)
    dd 0x02101109    ; 0c6f0: v_cndmask_b32_e32 v8, v9, v8, vcc_lo
    dd 0xd4120006, 0x02021711    ; 0c6f4: v_cmp_eq_f32_e64 s6, v17, v11
    dd 0xd4120004, 0x02021710    ; 0c6fc: v_cmp_eq_f32_e64 s4, v16, v11
    dd 0xd4120003, 0x0202170f    ; 0c704: v_cmp_eq_f32_e64 s3, v15, v11
    dd 0x7c24170e    ; 0c70c: v_cmp_eq_f32_e32 vcc_lo, v14, v11
    dd 0xd5010007, 0x00160f08    ; 0c710: v_cndmask_b32_e64 v7, v8, v7, s5
    dd 0xd5010008, 0x00190680    ; 0c718: v_cndmask_b32_e64 v8, 0, 3, s6
    dd 0xbe850807    ; 0c720: s_ctz_i32_b32 s5, s7
    dd 0xbf078007    ; 0c724: s_cmp_lg_u32 s7, 0
    dd 0xbf870112    ; 0c728: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010006, 0x000a0d07    ; 0c72c: v_cndmask_b32_e64 v6, v7, v6, s2
    dd 0xd5010007, 0x00110508    ; 0c734: v_cndmask_b32_e64 v7, v8, 2, s4
    dd 0x98158005    ; 0c73c: s_cselect_b32 s21, s5, 0
    dd 0x8102c107    ; 0c740: s_add_co_i32 s2, s7, -1
    dd 0xbf870112    ; 0c744: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd7600013, 0x02001106    ; 0c748: v_readlane_b32 s19, v6, s8
    dd 0xd5010006, 0x000d0307    ; 0c750: v_cndmask_b32_e64 v6, v7, 1, s3
    dd 0x8b020207    ; 0c758: s_and_b32 s2, s7, s2
    dd 0xbf870091    ; 0c75c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010006, 0x01a90106    ; 0c760: v_cndmask_b32_e64 v6, v6, 0, vcc_lo
    dd 0x380c6b06    ; 0c768: v_or_b32_e32 v6, v6, v53
    dd 0xbfa205c5    ; 0c76c: s_cbranch_scc1 1477
    dd 0xd44a0005, 0x02020280    ; 0c770: v_cmp_eq_u32_e64 s5, 0, v1
    dd 0xd44a0007, 0x02020281    ; 0c778: v_cmp_eq_u32_e64 s7, 1, v1
    dd 0xd44a0008, 0x02020282    ; 0c780: v_cmp_eq_u32_e64 s8, 2, v1
    dd 0xd5010005, 0x001a0b02    ; 0c788: v_cndmask_b32_e64 v5, v2, v5, s6
    dd 0xd7600006, 0x02002b06    ; 0c790: v_readlane_b32 s6, v6, s21
    dd 0xd44c0002, 0x02020283    ; 0c798: v_cmp_gt_u32_e64 s2, 3, v1
    dd 0xd5010006, 0x00141880    ; 0c7a0: v_cndmask_b32_e64 v6, 0, s12, s5
    dd 0xd5010007, 0x00141680    ; 0c7a8: v_cndmask_b32_e64 v7, 0, s11, s5
    dd 0xd5010008, 0x00141c80    ; 0c7b0: v_cndmask_b32_e64 v8, 0, s14, s5
    dd 0xd5010009, 0x00141a80    ; 0c7b8: v_cndmask_b32_e64 v9, 0, s13, s5
    dd 0xd5010004, 0x00120905    ; 0c7c0: v_cndmask_b32_e64 v4, v5, v4, s4
    dd 0xd5010005, 0x001c2106    ; 0c7c8: v_cndmask_b32_e64 v5, v6, s16, s7
    dd 0xd5010006, 0x001c1f07    ; 0c7d0: v_cndmask_b32_e64 v6, v7, s15, s7
    dd 0xd5010007, 0x001c2508    ; 0c7d8: v_cndmask_b32_e64 v7, v8, s18, s7
    dd 0xd5010009, 0x001c2309    ; 0c7e0: v_cndmask_b32_e64 v9, v9, s17, s7
    dd 0xd5010003, 0x000e0704    ; 0c7e8: v_cndmask_b32_e64 v3, v4, v3, s3
    dd 0xaa848342    ; 0c7f0: s_mul_u64 s[4:5], s[66:67], 3
    dd 0xd501000b, 0x00202706    ; 0c7f4: v_cndmask_b32_e64 v11, v6, s19, s8
    dd 0xd5010008, 0x00200d07    ; 0c7fc: v_cndmask_b32_e64 v8, v7, s6, s8
    dd 0xd501000a, 0x00202909    ; 0c804: v_cndmask_b32_e64 v10, v9, s20, s8
    dd 0x02040503    ; 0c80c: v_cndmask_b32_e32 v2, v3, v2, vcc_lo
    dd 0xbf870091    ; 0c810: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7600003, 0x02002b02    ; 0c814: v_readlane_b32 s3, v2, s21
    dd 0xd5010009, 0x00200705    ; 0c81c: v_cndmask_b32_e64 v9, v5, s3, s8
    dd 0xbe862002    ; 0c824: s_and_saveexec_b32 s6, s2
    dd 0xbfa5047d    ; 0c828: s_cbranch_execz 1149
    dd 0xd60b0002, 0x04050733    ; 0c82c: v_mad_u32_u24 v2, v51, 3, v1
    dd 0x7e060280    ; 0c834: v_mov_b32_e32 v3, 0
    dd 0xa007800b    ; 0c838: s_add_f32 s7, s11, 0
    dd 0x8b087e21    ; 0c83c: s_and_b32 s8, s33, exec_lo
    dd 0xbf88ff83    ; 0c840: s_wait_alu depctr_vm_vsrc(0)
    dd 0x301a0482    ; 0c844: v_lshlrev_b32_e32 v13, 2, v2
    dd 0x50080404    ; 0c848: v_add_nc_u64_e32 v[4:5], s[4:5], v[2:3]
    dd 0xa0070f07    ; 0c84c: s_add_f32 s7, s7, s15
    dd 0xbf881f9f    ; 0c850: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x00000a0d    ; 0c854: ds_store_b32 v13, v10 offset:29696
    dd 0xa0071307    ; 0c85c: s_add_f32 s7, s7, s19
    dd 0x3e080882    ; 0c860: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 0c864: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa007ff07, 0x1e3ce508    ; 0c868: s_add_f32 s7, s7, 0x1e3ce508
    dd 0x500c0836    ; 0c870: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 0c874: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf870129    ; 0c878: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c03, 0x042c0e07    ; 0c87c: v_div_scale_f32 v3, null, s7, s7, v11
    dd 0xd6fc6a0e, 0x042c0f0b    ; 0c884: v_div_scale_f32 v14, vcc_lo, v11, s7, v11
    dd 0x7e1e5503    ; 0c88c: v_rcp_f32_e32 v15, v3
    dd 0x7e000000    ; 0c890: v_nop
    dd 0xbf870095    ; 0c894: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130010, 0x23ca1f03    ; 0c898: v_fma_f32 v16, -v3, v15, 1.0
    dd 0x561e1f10    ; 0c8a0: v_fmac_f32_e32 v15, v16, v15
    dd 0xbf870091    ; 0c8a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10201f0e    ; 0c8a8: v_mul_f32_e32 v16, v14, v15
    dd 0xd6130011, 0x243a2103    ; 0c8ac: v_fma_f32 v17, -v3, v16, v14
    dd 0xbf870091    ; 0c8b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56201f11    ; 0c8b8: v_fmac_f32_e32 v16, v17, v15
    dd 0xd6130003, 0x243a2103    ; 0c8bc: v_fma_f32 v3, -v3, v16, v14
    dd 0xbf870091    ; 0c8c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370003, 0x04421f03    ; 0c8c8: v_div_fmas_f32 v3, v3, v15, v16
    dd 0xd6270003, 0x042c0f03    ; 0c8d0: v_div_fixup_f32 v3, v3, s7, v11
    dd 0xbf870001    ; 0c8d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x10060647    ; 0c8dc: v_mul_f32_e32 v3, s71, v3
    dd 0xbfa1043b    ; 0c8e0: s_cbranch_scc0 1083
    dd 0xbf880f9f    ; 0c8e4: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05000000, 0x00000006    ; 0c8e8: global_store_b32 v[6:7], v10, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 0c8f4: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 0c900: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0c904: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38081aff, 0x00011c00    ; 0c908: v_or_b32_e32 v4, 0x11c00, v13
    dd 0x4a0a1aff, 0x00011d80    ; 0c910: v_add_nc_u32_e32 v5, 0x11d80, v13
    dd 0xbf881f9f    ; 0c918: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000a04    ; 0c91c: ds_store_b32 v4, v10
    dd 0xbf880f9f    ; 0c924: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000305    ; 0c928: ds_store_b32 v5, v3
    dd 0xbfa0042f    ; 0c930: s_branch 1071
    dd 0x7e120280    ; 0c934: v_mov_b32_e32 v9, 0
    dd 0xbe820080    ; 0c938: s_mov_b32 s2, 0
    dd 0xbf870009    ; 0c93c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068102    ; 0c940: s_cmp_eq_u32 s2, 1
    dd 0x986a80c1    ; 0c944: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068202    ; 0c948: s_cmp_eq_u32 s2, 2
    dd 0x02100702    ; 0c94c: v_cndmask_b32_e32 v8, v2, v3, vcc_lo
    dd 0x986a80c1    ; 0c950: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068302    ; 0c954: s_cmp_eq_u32 s2, 3
    dd 0x980180c1    ; 0c958: s_cselect_b32 s1, -1, 0
    dd 0xbf8700c1    ; 0c95c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x02100908    ; 0c960: v_cndmask_b32_e32 v8, v8, v4, vcc_lo
    dd 0xbf068402    ; 0c964: s_cmp_eq_u32 s2, 4
    dd 0x986a80c1    ; 0c968: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068502    ; 0c96c: s_cmp_eq_u32 s2, 5
    dd 0xd5010008, 0x00060b08    ; 0c970: v_cndmask_b32_e64 v8, v8, v5, s1
    dd 0x980180c1    ; 0c978: s_cselect_b32 s1, -1, 0
    dd 0x81028102    ; 0c97c: s_add_co_i32 s2, s2, 1
    dd 0xbf870099    ; 0c980: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf06023e    ; 0c984: s_cmp_eq_u32 s62, s2
    dd 0x02100d08    ; 0c988: v_cndmask_b32_e32 v8, v8, v6, vcc_lo
    dd 0xbf88ff83    ; 0c98c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0c990: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000a, 0x00060f08    ; 0c994: v_cndmask_b32_e64 v10, v8, v7, s1
    dd 0x3416149f    ; 0c99c: v_ashrrev_i32_e32 v11, 31, v10
    dd 0xbf870001    ; 0c9a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0439050a    ; 0c9a4: v_lshl_add_u64 v[10:11], v[10:11], 2, v[14:15]
    dd 0xbf880f9f    ; 0c9ac: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000008, 0x0000000a    ; 0c9b0: global_load_b32 v8, v[10:11], off
    dd 0xbfc00000    ; 0c9bc: s_wait_loadcnt 0x0
    dd 0x06121109    ; 0c9c0: v_add_f32_e32 v9, v9, v8
    dd 0xbfa1ffdd    ; 0c9c4: s_cbranch_scc0 65501
    dd 0xd72c0008, 0x02007d00    ; 0c9c8: v_mul_lo_u32 v8, v0, s62
    dd 0xbf06813e    ; 0c9d0: s_cmp_eq_u32 s62, 1
    dd 0xbf8701d2    ; 0c9d4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0x062412ff, 0x1e3ce508    ; 0c9d8: v_add_f32_e32 v18, 0x1e3ce508, v9
    dd 0xbe830080    ; 0c9e0: s_mov_b32 s3, 0
    dd 0x7e120280    ; 0c9e4: v_mov_b32_e32 v9, 0
    dd 0x980180c1    ; 0c9e8: s_cselect_b32 s1, -1, 0
    dd 0xbe82003e    ; 0c9ec: s_mov_b32 s2, s62
    dd 0x30261082    ; 0c9f0: v_lshlrev_b32_e32 v19, 2, v8
    dd 0xbf88ff83    ; 0c9f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3e141082    ; 0c9f8: v_lshlrev_b64_e32 v[10:11], 2, v[8:9]
    dd 0xaa840242    ; 0c9fc: s_mul_u64 s[4:5], s[66:67], s[2:3]
    dd 0xbf870481    ; 0ca00: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xd652000c, 0x04290404    ; 0ca04: v_lshl_add_u64 v[12:13], s[4:5], 2, v[10:11]
    dd 0xbf870001    ; 0ca0c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50141836    ; 0ca10: v_add_nc_u64_e32 v[10:11], s[54:55], v[12:13]
    dd 0x50181838    ; 0ca14: v_add_nc_u64_e32 v[12:13], s[56:57], v[12:13]
    dd 0xbfa0001e    ; 0ca18: s_branch 30
    dd 0xee06807c, 0x08080000, 0x0000000a    ; 0ca1c: global_store_b32 v[10:11], v16, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0ca28: s_wait_xcnt 0x0
    dd 0xbf880f9f    ; 0ca2c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04880000, 0x0000000c    ; 0ca30: global_store_b32 v[12:13], v9, off scope:SCOPE_DEV
    dd 0xbf88ff83    ; 0ca3c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50141484    ; 0ca40: v_add_nc_u64_e32 v[10:11], 4, v[10:11]
    dd 0xbfc50000    ; 0ca44: s_wait_xcnt 0x0
    dd 0x50181884    ; 0ca48: v_add_nc_u64_e32 v[12:13], 4, v[12:13]
    dd 0xcf410003, 0x00080084, 0x13001309    ; 0ca4c: v_dual_add_nc_u32 v9, s3, v8 :: v_dual_add_nc_u32 v19, 4, v19
    dd 0x81038103    ; 0ca58: s_add_co_i32 s3, s3, 1
    dd 0xbf870099    ; 0ca5c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf06033e    ; 0ca60: s_cmp_eq_u32 s62, s3
    dd 0x32221283    ; 0ca64: v_lshrrev_b32_e32 v17, 3, v9
    dd 0xd5180009, 0x02010309    ; 0ca68: v_lshlrev_b32_e64 v9, v9, 1
    dd 0xbf870092    ; 0ca70: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362222ff, 0x1ffffffc    ; 0ca74: v_and_b32_e32 v17, 0x1ffffffc, v17
    dd 0xd6350010, 0x04451910    ; 0ca7c: v_mad_u32 v16, v16, 12, v17
    dd 0xbf880f9f    ; 0ca84: s_wait_alu depctr_va_vdst(0)
    dd 0xd8286200, 0x00000910    ; 0ca88: ds_or_b32 v16, v9 offset:25088
    dd 0xbfa20052    ; 0ca90: s_cbranch_scc1 82
    dd 0xbf068103    ; 0ca94: s_cmp_eq_u32 s3, 1
    dd 0x986a80c1    ; 0ca98: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068203    ; 0ca9c: s_cmp_eq_u32 s3, 2
    dd 0xbf88ff83    ; 0caa0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x02120702    ; 0caa4: v_cndmask_b32_e32 v9, v2, v3, vcc_lo
    dd 0x986a80c1    ; 0caa8: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068303    ; 0caac: s_cmp_eq_u32 s3, 3
    dd 0x980280c1    ; 0cab0: s_cselect_b32 s2, -1, 0
    dd 0xbf8700c1    ; 0cab4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x02120909    ; 0cab8: v_cndmask_b32_e32 v9, v9, v4, vcc_lo
    dd 0xbf068403    ; 0cabc: s_cmp_eq_u32 s3, 4
    dd 0x986a80c1    ; 0cac0: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf068503    ; 0cac4: s_cmp_eq_u32 s3, 5
    dd 0xd5010009, 0x000a0b09    ; 0cac8: v_cndmask_b32_e64 v9, v9, v5, s2
    dd 0x980280c1    ; 0cad0: s_cselect_b32 s2, -1, 0
    dd 0x8b047e21    ; 0cad4: s_and_b32 s4, s33, exec_lo
    dd 0xbf870091    ; 0cad8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02120d09    ; 0cadc: v_cndmask_b32_e32 v9, v9, v6, vcc_lo
    dd 0xd5010010, 0x000a0f09    ; 0cae0: v_cndmask_b32_e64 v16, v9, v7, s2
    dd 0xbf870001    ; 0cae8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x3422209f    ; 0caec: v_ashrrev_i32_e32 v17, 31, v16
    dd 0xbf881f9f    ; 0caf0: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x00001013    ; 0caf4: ds_store_b32 v19, v16 offset:29696
    dd 0xd6520014, 0x04390510    ; 0cafc: v_lshl_add_u64 v[20:21], v[16:17], 2, v[14:15]
    dd 0xbf880f9f    ; 0cb04: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000009, 0x00000014    ; 0cb08: global_load_b32 v9, v[20:21], off
    dd 0xbfc00000    ; 0cb14: s_wait_loadcnt 0x0
    dd 0xd6fc7c11, 0x04262512    ; 0cb18: v_div_scale_f32 v17, null, v18, v18, v9
    dd 0xbf88ff83    ; 0cb20: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbfc50000    ; 0cb24: s_wait_xcnt 0x0
    dd 0xd6fc6a14, 0x04262509    ; 0cb28: v_div_scale_f32 v20, vcc_lo, v9, v18, v9
    dd 0xbf8702a2    ; 0cb30: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e2a5511    ; 0cb34: v_rcp_f32_e32 v21, v17
    dd 0x7e000000    ; 0cb38: v_nop
    dd 0xd6130016, 0x23ca2b11    ; 0cb3c: v_fma_f32 v22, -v17, v21, 1.0
    dd 0xbf870091    ; 0cb44: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x562a2b16    ; 0cb48: v_fmac_f32_e32 v21, v22, v21
    dd 0x102c2b14    ; 0cb4c: v_mul_f32_e32 v22, v20, v21
    dd 0xbf870091    ; 0cb50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130017, 0x24522d11    ; 0cb54: v_fma_f32 v23, -v17, v22, v20
    dd 0x562c2b17    ; 0cb5c: v_fmac_f32_e32 v22, v23, v21
    dd 0xbf870091    ; 0cb60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130011, 0x24522d11    ; 0cb64: v_fma_f32 v17, -v17, v22, v20
    dd 0xd6370011, 0x045a2b11    ; 0cb6c: v_div_fmas_f32 v17, v17, v21, v22
    dd 0xbf870091    ; 0cb74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270011, 0x04262511    ; 0cb78: v_div_fixup_f32 v17, v17, v18, v9
    dd 0xd5010009, 0x00061311    ; 0cb80: v_cndmask_b32_e64 v9, v17, v9, s1
    dd 0xbf870001    ; 0cb88: s_delay_alu instid0(VALU_DEP_1)
    dd 0x10121247    ; 0cb8c: v_mul_f32_e32 v9, s71, v9
    dd 0xbfa1ffa2    ; 0cb90: s_cbranch_scc0 65442
    dd 0xee06807c, 0x08000000, 0x0000000a    ; 0cb94: global_store_b32 v[10:11], v16, off
    dd 0xbf880f9f    ; 0cba0: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04800000, 0x0000000c    ; 0cba4: global_store_b32 v[12:13], v9, off
    dd 0x4a2226ff, 0x00011c00    ; 0cbb0: v_add_nc_u32_e32 v17, 0x11c00, v19
    dd 0x4a2826ff, 0x00011d80    ; 0cbb8: v_add_nc_u32_e32 v20, 0x11d80, v19
    dd 0xbf881f9f    ; 0cbc0: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00001011    ; 0cbc4: ds_store_b32 v17, v16
    dd 0xbf880f9f    ; 0cbcc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000914    ; 0cbd0: ds_store_b32 v20, v9
    dd 0xbfa0ff98    ; 0cbd8: s_branch 65432
    dd 0x8c7e127e    ; 0cbdc: s_or_b32 exec_lo, exec_lo, s18
    dd 0xbfa0f26b    ; 0cbe0: s_branch 62059
    dd 0xbe832002    ; 0cbe4: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 0cbe8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d0d037e    ; 0cbec: s_xor_b32 s13, exec_lo, s3
    dd 0xbfa50072    ; 0cbf0: s_cbranch_execz 114
    dd 0xbfc00000    ; 0cbf4: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0cbf8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf451083, 0x00000082, 0x02000001    ; 0cbfc: v_dual_lshlrev_b32 v1, 3, v0 :: v_dual_lshlrev_b32 v2, 2, v0
    dd 0x7c920081    ; 0cc08: v_cmp_lt_u32_e32 vcc_lo, 1, v0
    dd 0xd4490003, 0x02020083    ; 0cc0c: v_cmp_lt_u32_e64 s3, 3, v0
    dd 0xd4490004, 0x02020087    ; 0cc14: v_cmp_lt_u32_e64 s4, 7, v0
    dd 0xd4490005, 0x0202008f    ; 0cc1c: v_cmp_lt_u32_e64 s5, 15, v0
    dd 0xd44a0006, 0x0202009f    ; 0cc24: v_cmp_eq_u32_e64 s6, 31, v0
    dd 0x4a0602ff, 0x00013700    ; 0cc2c: v_add_nc_u32_e32 v3, 0x13700, v1
    dd 0x4a0804ff, 0x0000007c    ; 0cc34: v_add_nc_u32_e32 v4, 0x7c, v2
    dd 0x4a0a04ff, 0x00000078    ; 0cc3c: v_add_nc_u32_e32 v5, 0x78, v2
    dd 0x4a0c04ff, 0x00000070    ; 0cc44: v_add_nc_u32_e32 v6, 0x70, v2
    dd 0xbe8e00ff, 0x00000060    ; 0cc4c: s_mov_b32 s14, 0x60
    dd 0xbf870009    ; 0cc54: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf41200e, 0x000200c0, 0x08140207    ; 0cc58: v_dual_add_nc_u32 v7, s14, v2 :: v_dual_bitop2_b32 v8, 64, v2 bitop3:0x14
    dd 0x4a1202ff, 0x00013a00    ; 0cc64: v_add_nc_u32_e32 v9, 0x13a00, v1
    dd 0x360208ff, 0x0000007c    ; 0cc6c: v_and_b32_e32 v1, 0x7c, v4
    dd 0x36080aff, 0x0000007c    ; 0cc74: v_and_b32_e32 v4, 0x7c, v5
    dd 0x360a0cff, 0x0000007c    ; 0cc7c: v_and_b32_e32 v5, 0x7c, v6
    dd 0x360c0eff, 0x0000007c    ; 0cc84: v_and_b32_e32 v6, 0x7c, v7
    dd 0x91077e07    ; 0cc8c: s_and_not1_b32 s7, s7, exec_lo
    dd 0x8b060c06    ; 0cc90: s_and_b32 s6, s6, s12
    dd 0xbf885f9f    ; 0cc94: s_wait_alu depctr_va_vdst(5)
    dd 0xd9d80000, 0x02000003    ; 0cc98: ds_load_b64 v[2:3], v3
    dd 0x8c070607    ; 0cca0: s_or_b32 s7, s7, s6
    dd 0xbfc60000    ; 0cca4: s_wait_dscnt 0x0
    dd 0xcf555090, 0x00020090, 0x0a000307    ; 0cca8: v_dual_lshrrev_b32 v7, 16, v2 :: v_dual_lshrrev_b32 v10, 16, v3
    dd 0x361604ff, 0x0000ffff    ; 0ccb4: v_and_b32_e32 v11, 0xffff, v2
    dd 0xbf88ff83    ; 0ccbc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360606ff, 0x0000ffff    ; 0ccc0: v_and_b32_e32 v3, 0xffff, v3
    dd 0xbf870092    ; 0ccc8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf450090, 0x00020107, 0x07000b02    ; 0cccc: v_dual_lshlrev_b32 v2, 16, v2 :: v_dual_add_nc_u32 v7, v7, v11
    dd 0x4a160707    ; 0ccd8: v_add_nc_u32_e32 v11, v7, v3
    dd 0xbf870001    ; 0ccdc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a06150b    ; 0cce0: v_add_nc_u32_e32 v3, v11, v10
    dd 0xbf880f9f    ; 0cce4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x01000301    ; 0cce8: ds_bpermute_b32 v1, v1, v3
    dd 0xbfc60000    ; 0ccf0: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0ccf4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010001, 0x00010101    ; 0ccf8: v_cndmask_b32_e64 v1, v1, 0, s0
    dd 0xbf870001    ; 0cd00: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a020701    ; 0cd04: v_add_nc_u32_e32 v1, v1, v3
    dd 0xbf880f9f    ; 0cd08: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000104    ; 0cd0c: ds_bpermute_b32 v4, v4, v1
    dd 0xbfc60000    ; 0cd14: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0cd18: s_wait_alu depctr_vm_vsrc(0)
    dd 0x02080880    ; 0cd1c: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0xbf870001    ; 0cd20: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a020304    ; 0cd24: v_add_nc_u32_e32 v1, v4, v1
    dd 0xbf880f9f    ; 0cd28: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000105    ; 0cd2c: ds_bpermute_b32 v4, v5, v1
    dd 0xbfc60000    ; 0cd34: s_wait_dscnt 0x0
    dd 0xd5010004, 0x000e0880    ; 0cd38: v_cndmask_b32_e64 v4, 0, v4, s3
    dd 0xbf88ff83    ; 0cd40: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0cd44: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a020304    ; 0cd48: v_add_nc_u32_e32 v1, v4, v1
    dd 0xbf880f9f    ; 0cd4c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000106    ; 0cd50: ds_bpermute_b32 v4, v6, v1
    dd 0xbfc60000    ; 0cd58: s_wait_dscnt 0x0
    dd 0xd5010004, 0x00120880    ; 0cd5c: v_cndmask_b32_e64 v4, 0, v4, s4
    dd 0xbf88ff83    ; 0cd64: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0cd68: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a020304    ; 0cd6c: v_add_nc_u32_e32 v1, v4, v1
    dd 0xbf880f9f    ; 0cd70: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000108    ; 0cd74: ds_bpermute_b32 v4, v8, v1
    dd 0xbfc60000    ; 0cd7c: s_wait_dscnt 0x0
    dd 0xd5010004, 0x00160880    ; 0cd80: v_cndmask_b32_e64 v4, 0, v4, s5
    dd 0xbf88ff83    ; 0cd88: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 0cd8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a020304    ; 0cd90: v_add_nc_u32_e32 v1, v4, v1
    dd 0x4c080701    ; 0cd94: v_sub_nc_u32_e32 v4, v1, v3
    dd 0xbf870131    ; 0cd98: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x4a060f04    ; 0cd9c: v_add_nc_u32_e32 v3, v4, v7
    dd 0x4a0a1704    ; 0cda0: v_add_nc_u32_e32 v5, v4, v11
    dd 0xcc0a4002, 0x0a020902    ; 0cda4: v_pk_add_u16 v2, v2, v4 op_sel_hi:[1,0]
    dd 0x7f063905    ; 0cdac: v_mov_b16_e32 v3.h, v5.l
    dd 0xbf880f9f    ; 0cdb0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340000, 0x00000209    ; 0cdb4: ds_store_b64 v9, v[2:3]
    dd 0x8c7e0d7e    ; 0cdbc: s_or_b32 exec_lo, exec_lo, s13
    dd 0xbfa0f850    ; 0cdc0: s_branch 63568
    dd 0x8c7e037e    ; 0cdc4: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfa0f79b    ; 0cdc8: s_branch 63387
    dd 0x8c7e0a7e    ; 0cdcc: s_or_b32 exec_lo, exec_lo, s10
    dd 0xbfa0e764    ; 0cdd0: s_branch 59236
    dd 0xbe81007e    ; 0cdd4: s_mov_b32 s1, exec_lo
    dd 0x7d88000d    ; 0cdd8: v_cmpx_gt_i32_e32 s13, v0
    dd 0xbfa50125    ; 0cddc: s_cbranch_execz 293
    dd 0xa982ff3a, 0x00000050    ; 0cde0: s_add_nc_u64 s[2:3], s[58:59], 0x50
    dd 0xbe840080    ; 0cde8: s_mov_b32 s4, 0
    dd 0x7e0a0280    ; 0cdec: v_mov_b32_e32 v5, 0
    dd 0xbe880080    ; 0cdf0: s_mov_b32 s8, 0
    dd 0xbfa0001a    ; 0cdf4: s_branch 26
    dd 0x8c7e097e    ; 0cdf8: s_or_b32 exec_lo, exec_lo, s9
    dd 0xbf88ff83    ; 0cdfc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30082082    ; 0ce00: v_lshlrev_b32_e32 v4, 2, v16
    dd 0xbf870001    ; 0ce04: s_delay_alu instid0(VALU_DEP_1)
    dd 0x5004090e    ; 0ce08: v_add_nc_u64_e32 v[2:3], v[14:15], v[4:5]
    dd 0xbf880f9f    ; 0ce0c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x03000000, 0x00001002    ; 0ce10: global_store_b32 v[2:3], v6, off offset:16
    dd 0xbfc00000    ; 0ce1c: s_wait_loadcnt 0x0
    dd 0xbf850001    ; 0ce20: s_clause 0x1
    dd 0xee06807c, 0x00800000, 0x00005002    ; 0ce24: global_store_b32 v[2:3], v1, off offset:80
    dd 0xee06807c, 0x00000000, 0x00009002    ; 0ce30: global_store_b32 v[2:3], v0, off offset:144
    dd 0xbfc50000    ; 0ce3c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0ce40: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0000ff, 0x00000100    ; 0ce44: v_add_nc_u32_e32 v0, 0x100, v0
    dd 0xbf8704a1    ; 0ce4c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c86000d    ; 0ce50: v_cmp_le_i32_e32 vcc_lo, s13, v0
    dd 0x8c08086a    ; 0ce54: s_or_b32 s8, vcc_lo, s8
    dd 0x917e087e    ; 0ce58: s_and_not1_b32 exec_lo, exec_lo, s8
    dd 0xbfa50105    ; 0ce5c: s_cbranch_execz 261
    dd 0xd72c0004, 0x02001900    ; 0ce60: v_mul_lo_u32 v4, v0, s12
    dd 0xbf88ff83    ; 0ce68: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020305    ; 0ce6c: v_mov_b32_e32 v1, v5
    dd 0xbf870191    ; 0ce70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x3e040082    ; 0ce74: v_lshlrev_b64_e32 v[2:3], 2, v[0:1]
    dd 0xcf555091, 0x00040095, 0x04000406    ; 0ce78: v_dual_lshrrev_b32 v6, 17, v4 :: v_dual_lshrrev_b32 v4, 21, v4
    dd 0xbf870002    ; 0ce84: s_delay_alu instid0(VALU_DEP_2)
    dd 0x50100436    ; 0ce88: v_add_nc_u64_e32 v[8:9], s[54:55], v[2:3]
    dd 0x5014040a    ; 0ce8c: v_add_nc_u64_e32 v[10:11], s[10:11], v[2:3]
    dd 0x50180438    ; 0ce90: v_add_nc_u64_e32 v[12:13], s[56:57], v[2:3]
    dd 0xbf880f9f    ; 0ce94: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000002, 0x00000008    ; 0ce98: global_load_b32 v2, v[8:9], off
    dd 0xee05007c, 0x00000007, 0x0000000a    ; 0cea4: global_load_b32 v7, v[10:11], off
    dd 0xee05007c, 0x00000001, 0x0000000c    ; 0ceb0: global_load_b32 v1, v[12:13], off
    dd 0xbfc00002    ; 0cebc: s_wait_loadcnt 0x2
    dd 0x30060481    ; 0cec0: v_lshlrev_b32_e32 v3, 1, v2
    dd 0xbf870001    ; 0cec4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd60b0004, 0x040dff04, 0x00000300    ; 0cec8: v_mad_u32_u24 v4, v4, 0x300, v3
    dd 0x4a0606ff, 0x00013a00    ; 0ced4: v_add_nc_u32_e32 v3, 0x13a00, v3
    dd 0xbf881f9f    ; 0cedc: s_wait_alu depctr_va_vdst(1)
    dd 0xd8f07400, 0x04000004    ; 0cee0: ds_load_u16 v4, v4 offset:29696
    dd 0xbfc50002    ; 0cee8: s_wait_xcnt 0x2
    dd 0xbf880f83    ; 0ceec: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xd8f00000, 0x08000003    ; 0cef0: ds_load_u16 v8, v3
    dd 0xbfc80101    ; 0cef8: s_wait_loadcnt_dscnt 0x101
    dd 0x4a0e0907    ; 0cefc: v_add_nc_u32_e32 v7, v7, v4
    dd 0xbf8700a1    ; 0cf00: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xcf552084, 0x0007008f, 0x10400704    ; 0cf04: v_dual_lshrrev_b32 v4, 4, v7 :: v_dual_bitop2_b32 v16, 15, v7 bitop3:0x40
    dd 0xbfc60000    ; 0cf10: s_wait_dscnt 0x0
    dd 0x4a081104    ; 0cf14: v_add_nc_u32_e32 v4, v4, v8
    dd 0xbf870001    ; 0cf18: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6fa000e, 0x00e9ff04, 0x000000d0    ; 0cf1c: v_mad_nc_u64_u32 v[14:15], v4, 0xd0, s[58:59]
    dd 0xbe89007e    ; 0cf28: s_mov_b32 s9, exec_lo
    dd 0xbfc50000    ; 0cf2c: s_wait_xcnt 0x0
    dd 0x7d942080    ; 0cf30: v_cmpx_eq_u32_e32 0, v16
    dd 0xbfa5ffb0    ; 0cf34: s_cbranch_execz 65456
    dd 0xbf88ff83    ; 0cf38: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0606ff, 0xfffffa00    ; 0cf3c: v_add_nc_u32_e32 v3, 0xfffffa00, v3
    dd 0xbf880f9f    ; 0cf44: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x03000003    ; 0cf48: ds_load_u16 v3, v3
    dd 0xbfc60000    ; 0cf50: s_wait_dscnt 0x0
    dd 0x4c140f03    ; 0cf54: v_sub_nc_u32_e32 v10, v3, v7
    dd 0xbf870001    ; 0cf58: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c981490    ; 0cf5c: v_cmp_gt_u32_e32 vcc_lo, 16, v10
    dd 0xbf88ff83    ; 0cf60: s_wait_alu depctr_vm_vsrc(0)
    dd 0x26061490    ; 0cf64: v_min_u32_e32 v3, 16, v10
    dd 0xbf880f9f    ; 0cf68: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x01000000, 0x0000000e    ; 0cf6c: global_store_b128 v[14:15], v[2:5], off
    dd 0xbfc50000    ; 0cf78: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 0cf7c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5ff9d    ; 0cf80: s_cbranch_execz 65437
    dd 0xbf88ff83    ; 0cf84: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040683    ; 0cf88: v_add_nc_u32_e32 v2, 3, v3
    dd 0xbf8700a1    ; 0cf8c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3616049c    ; 0cf90: v_and_b32_e32 v11, 28, v2
    dd 0xbe85007e    ; 0cf94: s_mov_b32 s5, exec_lo
    dd 0x7d98070b    ; 0cf98: v_cmpx_gt_u32_e32 v11, v3
    dd 0xbfa50020    ; 0cf9c: s_cbranch_execz 32
    dd 0x4c0e070b    ; 0cfa0: v_sub_nc_u32_e32 v7, v11, v3
    dd 0x7c981490    ; 0cfa4: v_cmp_gt_u32_e32 vcc_lo, 16, v10
    dd 0xbe860080    ; 0cfa8: s_mov_b32 s6, 0
    dd 0xca120105, 0x03021490    ; 0cfac: v_dual_mov_b32 v3, v5 :: v_dual_cndmask_b32 v2, 16, v10
    dd 0xbf870091    ; 0cfb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040482    ; 0cfb8: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xd6fa0002, 0x0409ff04, 0x000000d0    ; 0cfbc: v_mad_nc_u64_u32 v[2:3], v4, 0xd0, v[2:3]
    dd 0xbf870001    ; 0cfc8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040402    ; 0cfcc: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xbf880f9f    ; 0cfd0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0cfd4: s_clause 0x2
    dd 0xee06807c, 0x03000000, 0xffffc002    ; 0cfd8: global_store_b32 v[2:3], v6, off offset:-64
    dd 0xee06807c, 0x02800000, 0x00000002    ; 0cfe4: global_store_b32 v[2:3], v5, off
    dd 0xee06807c, 0x02800000, 0x00004002    ; 0cff0: global_store_b32 v[2:3], v5, off offset:64
    dd 0xbfc50000    ; 0cffc: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0d000: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50040484    ; 0d004: v_add_nc_u64_e32 v[2:3], 4, v[2:3]
    dd 0x4a0e0ec1    ; 0d008: v_add_nc_u32_e32 v7, -1, v7
    dd 0xbf8704a1    ; 0d00c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c940e80    ; 0d010: v_cmp_eq_u32_e32 vcc_lo, 0, v7
    dd 0x8c06066a    ; 0d014: s_or_b32 s6, vcc_lo, s6
    dd 0x917e067e    ; 0d018: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6ffec    ; 0d01c: s_cbranch_execnz 65516
    dd 0x8c7e057e    ; 0d020: s_or_b32 exec_lo, exec_lo, s5
    dd 0x7c981690    ; 0d024: v_cmp_gt_u32_e32 vcc_lo, 16, v11
    dd 0x8b7e6a7e    ; 0d028: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5ff72    ; 0d02c: s_cbranch_execz 65394
    dd 0xca100106, 0x07080106    ; 0d030: v_dual_mov_b32 v7, v6 :: v_dual_mov_b32 v8, v6
    dd 0xcf210106, 0x000000c4, 0x11000b09    ; 0d038: v_dual_mov_b32 v9, v6 :: v_dual_add_nc_u32 v17, -4, v11
    dd 0x7e060305    ; 0d044: v_mov_b32_e32 v3, v5
    dd 0x7c981490    ; 0d048: v_cmp_gt_u32_e32 vcc_lo, 16, v10
    dd 0xbe850004    ; 0d04c: s_mov_b32 s5, s4
    dd 0xbe860004    ; 0d050: s_mov_b32 s6, s4
    dd 0xbe870004    ; 0d054: s_mov_b32 s7, s4
    dd 0xbe8e0080    ; 0d058: s_mov_b32 s14, 0
    dd 0x02041490    ; 0d05c: v_cndmask_b32_e32 v2, 16, v10, vcc_lo
    dd 0x7e183a06    ; 0d060: v_mov_b64_e32 v[12:13], s[6:7]
    dd 0x7e143a04    ; 0d064: v_mov_b64_e32 v[10:11], s[4:5]
    dd 0xbf870093    ; 0d068: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6460002, 0x02310502    ; 0d06c: v_lshl_add_u32 v2, v2, 2, 12
    dd 0x360404ff, 0x000000f0    ; 0d074: v_and_b32_e32 v2, 0xf0, v2
    dd 0xbf870091    ; 0d07c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0002, 0x0409ff04, 0x000000d0    ; 0d080: v_mad_nc_u64_u32 v[2:3], v4, 0xd0, v[2:3]
    dd 0x50040402    ; 0d08c: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xbf880f9f    ; 0d090: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850002    ; 0d094: s_clause 0x2
    dd 0xee07407c, 0x03000000, 0xffffc002    ; 0d098: global_store_b128 v[2:3], v[6:9], off offset:-64
    dd 0xee07407c, 0x05000000, 0x00000002    ; 0d0a4: global_store_b128 v[2:3], v[10:13], off
    dd 0xee07407c, 0x05000000, 0x00004002    ; 0d0b0: global_store_b128 v[2:3], v[10:13], off offset:64
    dd 0xbfc50000    ; 0d0bc: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0d0c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x50040490    ; 0d0c4: v_add_nc_u64_e32 v[2:3], 16, v[2:3]
    dd 0x4a222284    ; 0d0c8: v_add_nc_u32_e32 v17, 4, v17
    dd 0xbf8704a1    ; 0d0cc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c92228b    ; 0d0d0: v_cmp_lt_u32_e32 vcc_lo, 11, v17
    dd 0x8c0e0e6a    ; 0d0d4: s_or_b32 s14, vcc_lo, s14
    dd 0x917e0e7e    ; 0d0d8: s_and_not1_b32 exec_lo, exec_lo, s14
    dd 0xbfa6ffec    ; 0d0dc: s_cbranch_execnz 65516
    dd 0xbfa0ff45    ; 0d0e0: s_branch 65349
    dd 0xbfc60000    ; 0d0e4: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0d0e8: s_barrier_signal -1
    dd 0xbfc00002    ; 0d0ec: s_wait_loadcnt 0x2
    dd 0xbf88ff83    ; 0d0f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf548084, 0x00000004, 0x00000002    ; 0d0f4: v_dual_lshrrev_b32 v2, 4, v0 :: v_dual_mov_b32 v0, s4
    dd 0x7e020205    ; 0d100: v_mov_b32_e32 v1, s5
    dd 0xbf94ffff    ; 0d104: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 0d108: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f00000, 0x01000001    ; 0d10c: ds_load_u16 v1, v1
    dd 0xd8f00000, 0x00000000    ; 0d114: ds_load_u16 v0, v0
    dd 0xbfc60000    ; 0d11c: s_wait_dscnt 0x0
    dd 0x4a100101    ; 0d120: v_add_nc_u32_e32 v8, v1, v0
    dd 0xbe82007e    ; 0d124: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0d128: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d921102    ; 0d12c: v_cmpx_lt_u32_e32 v2, v8
    dd 0xbfa50052    ; 0d130: s_cbranch_execz 82
    dd 0x7c946480    ; 0d134: v_cmp_eq_u32_e32 vcc_lo, 0, v50
    dd 0xca220080, 0x03046482    ; 0d138: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v4, 2, v50
    dd 0xbe830080    ; 0d140: s_mov_b32 s3, 0
    dd 0xbf870001    ; 0d144: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e0a0303    ; 0d148: v_mov_b32_e32 v5, v3
    dd 0xbfa0001b    ; 0d14c: s_branch 27
    dd 0x8c7e017e    ; 0d150: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 0d154: s_wait_dscnt 0x0
    dd 0xd72c000b, 0x0202160c    ; 0d158: v_mul_lo_u32 v11, s12, v11
    dd 0xbf88ff83    ; 0d160: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870002    ; 0d164: s_delay_alu instid0(VALU_DEP_2)
    dd 0x50000906    ; 0d168: v_add_nc_u64_e32 v[0:1], v[6:7], v[4:5]
    dd 0x4a040490    ; 0d16c: v_add_nc_u32_e32 v2, 16, v2
    dd 0xbf881f9f    ; 0d170: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850001    ; 0d174: s_clause 0x1
    dd 0xee06807c, 0x05000000, 0x00005000    ; 0d178: global_store_b32 v[0:1], v10, off offset:80
    dd 0xee06807c, 0x04800000, 0x00009000    ; 0d184: global_store_b32 v[0:1], v9, off offset:144
    dd 0xd44e0001, 0x02021102    ; 0d190: v_cmp_ge_u32_e64 s1, v2, v8
    dd 0x320c1691    ; 0d198: v_lshrrev_b32_e32 v6, 17, v11
    dd 0x8c030301    ; 0d19c: s_or_b32 s3, s1, s3
    dd 0xbf880f9f    ; 0d1a0: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x03000000, 0x00001000    ; 0d1a4: global_store_b32 v[0:1], v6, off offset:16
    dd 0xbfc50000    ; 0d1b0: s_wait_xcnt 0x0
    dd 0x917e037e    ; 0d1b4: s_and_not1_b32 exec_lo, exec_lo, s3
    dd 0xbfa50030    ; 0d1b8: s_cbranch_execz 48
    dd 0xbf88ff83    ; 0d1bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0006, 0x02013902    ; 0d1c0: v_mul_lo_u32 v6, v2, 28
    dd 0xca220080, 0x0a060482    ; 0d1c8: v_dual_mov_b32 v10, 0 :: v_dual_lshlrev_b32 v7, 2, v2
    dd 0x7e120280    ; 0d1d0: v_mov_b32_e32 v9, 0
    dd 0xbf881f9f    ; 0d1d4: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d8dd00, 0x00000007    ; 0d1d8: ds_load_b32 v0, v7 offset:56576
    dd 0xbfc60000    ; 0d1e0: s_wait_dscnt 0x0
    dd 0x32020098    ; 0d1e4: v_lshrrev_b32_e32 v1, 24, v0
    dd 0xbf870091    ; 0d1e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd4490001, 0x02020332    ; 0d1ec: v_cmp_lt_u32_e64 s1, v50, v1
    dd 0xd501000b, 0x00066480    ; 0d1f4: v_cndmask_b32_e64 v11, 0, v50, s1
    dd 0xbf870091    ; 0d1fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30161681    ; 0d200: v_lshlrev_b32_e32 v11, 1, v11
    dd 0xd6550006, 0x042e0d07    ; 0d204: v_add3_u32 v6, v7, v6, v11
    dd 0xbf880f9f    ; 0d20c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8f0a400, 0x0b000006    ; 0d210: ds_load_u16 v11, v6 offset:41984
    dd 0xbe842001    ; 0d218: s_and_saveexec_b32 s4, s1
    dd 0xbfa50007    ; 0d21c: s_cbranch_execz 7
    dd 0xbfc60000    ; 0d220: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0d224: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca22010b, 0x09061682    ; 0d228: v_dual_mov_b32 v9, v11 :: v_dual_lshlrev_b32 v6, 2, v11
    dd 0xbf880f9f    ; 0d230: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8e420, 0x0a000006    ; 0d234: ds_load_b32 v10, v6 offset:58400
    dd 0x8c7e047e    ; 0d23c: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf88ff83    ; 0d240: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6fa0006, 0x00e9ff02, 0x000000d0    ; 0d244: v_mad_nc_u64_u32 v[6:7], v2, 0xd0, s[58:59]
    dd 0xbe81206a    ; 0d250: s_and_saveexec_b32 s1, vcc_lo
    dd 0xbfa5ffbe    ; 0d254: s_cbranch_execz 65470
    dd 0x360000ff, 0x00000fff    ; 0d258: v_and_b32_e32 v0, 0xfff, v0
    dd 0xbf880f9f    ; 0d260: s_wait_alu depctr_va_vdst(0)
    dd 0xee07407c, 0x00000000, 0x00000006    ; 0d264: global_store_b128 v[6:7], v[0:3], off
    dd 0xbfa0ffb7    ; 0d270: s_branch 65463
    dd 0x8c7e017e    ; 0d274: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfa00001    ; 0d278: s_branch 1
    dd 0x8c7e027e    ; 0d27c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbe812000    ; 0d280: s_and_saveexec_b32 s1, s0
    dd 0xbfa50006    ; 0d284: s_cbranch_execz 6
    dd 0xbf88ff83    ; 0d288: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e000280    ; 0d28c: v_mov_b32_e32 v0, 0
    dd 0xbf880f9f    ; 0d290: s_wait_alu depctr_va_vdst(0)
    dd 0xee068034, 0x00080000, 0x00000000    ; 0d294: global_store_b32 v0, v0, s[52:53] scope:SCOPE_DEV
    dd 0xbfb60003    ; 0d2a0: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 0d2a4: s_endpgm
    dd 0xbf870091    ; 0d2a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0d2ac: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0d2b8: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d2c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d2c4: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0d2c8: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d2d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d2d4: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0d2d8: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d2e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d2e4: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0d2e8: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0d2f0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0d2f4: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0d2f8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0d2fc: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0d304: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0d308: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0d30c: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0d310: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0d314: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0d31c: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0d320: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0d328: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0d32c: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0d334: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0d338: s_ctz_i32_b32 s13, s13
    dd 0x981f0d0f    ; 0d33c: s_cselect_b32 s31, s15, s13
    dd 0xbfa0e6ea    ; 0d340: s_branch 59114
    dd 0xbf870091    ; 0d344: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0d348: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 0d354: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d35c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d360: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0d364: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d36c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d370: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0d374: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d37c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d380: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0d384: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0d38c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0d390: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0d394: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0d398: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0d3a0: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0d3a4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0d3a8: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0d3ac: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c94773a    ; 0d3b0: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0d3b4: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0d3b8: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0d3c0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0d3c4: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0d3c8: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0d3cc: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0d3d0: s_cselect_b32 s9, s10, s2
    dd 0xbfa0e72f    ; 0d3d4: s_branch 59183
    dd 0xbf870091    ; 0d3d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0d3dc: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0d3e8: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d3f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d3f4: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0d3f8: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d400: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d404: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0d408: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d410: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d414: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0d418: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0d420: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0d424: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0d428: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0d42c: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0d434: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0d438: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0d43c: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0d440: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0d444: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0d44c: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0d450: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0d458: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0d45c: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0d464: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0d468: s_ctz_i32_b32 s13, s13
    dd 0x98250d0f    ; 0d46c: s_cselect_b32 s37, s15, s13
    dd 0xbfa0e83d    ; 0d470: s_branch 59453
    dd 0xbf870091    ; 0d474: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0d478: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 0d484: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d48c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d490: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0d494: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d49c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d4a0: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0d4a4: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d4ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d4b0: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0d4b4: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0d4bc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0d4c0: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0d4c4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0d4c8: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0d4d0: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0d4d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0d4d8: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0d4dc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c94773a    ; 0d4e0: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0d4e4: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0d4e8: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0d4f0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0d4f4: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0d4f8: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0d4fc: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0d500: s_cselect_b32 s9, s10, s2
    dd 0xbfa0e881    ; 0d504: s_branch 59521
    dd 0xbf870091    ; 0d508: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0d50c: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0d518: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d520: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d524: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0d528: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d530: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d534: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0d538: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d540: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d544: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0d548: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0d550: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0d554: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0d558: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0d55c: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0d564: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0d568: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0d56c: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0d570: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0d574: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0d57c: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0d580: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0d588: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0d58c: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0d594: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0d598: s_ctz_i32_b32 s13, s13
    dd 0x98290d0f    ; 0d59c: s_cselect_b32 s41, s15, s13
    dd 0xbfa0e98f    ; 0d5a0: s_branch 59791
    dd 0xbf870091    ; 0d5a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0d5a8: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 0d5b4: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d5bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d5c0: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0d5c4: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d5cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d5d0: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0d5d4: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d5dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d5e0: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0d5e4: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0d5ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0d5f0: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0d5f4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0d5f8: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0d600: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0d604: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0d608: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0d60c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c94773a    ; 0d610: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0d614: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0d618: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0d620: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0d624: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0d628: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0d62c: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0d630: s_cselect_b32 s9, s10, s2
    dd 0xbfa0e9d3    ; 0d634: s_branch 59859
    dd 0xbf870091    ; 0d638: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0d63c: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0d648: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d650: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d654: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0d658: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d660: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d664: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0d668: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d670: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d674: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0d678: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0d680: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0d684: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0d688: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0d68c: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0d694: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0d698: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0d69c: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0d6a0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0d6a4: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0d6ac: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0d6b0: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0d6b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0d6bc: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0d6c4: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0d6c8: s_ctz_i32_b32 s13, s13
    dd 0x982e0d0f    ; 0d6cc: s_cselect_b32 s46, s15, s13
    dd 0xbfa0eae1    ; 0d6d0: s_branch 60129
    dd 0xbf870091    ; 0d6d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e50ff, 0x7fffffff    ; 0d6d8: v_cndmask_b32_e64 v59, 0x7fffffff, v40, s23
    dd 0x7e7802fa, 0xff01613b    ; 0d6e4: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d6ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d6f0: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0d6f4: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d6fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d700: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0d704: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d70c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d710: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0d714: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0d71c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0d720: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0d724: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0d728: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0d730: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0d734: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0d738: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0d73c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c947728    ; 0d740: v_cmp_eq_u32_e32 vcc_lo, v40, v59
    dd 0x8b026a17    ; 0d744: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0d748: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0d750: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0d754: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0d758: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0d75c: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0d760: s_cselect_b32 s9, s10, s2
    dd 0xbfa0eb25    ; 0d764: s_branch 60197
    dd 0xbf870091    ; 0d768: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003c, 0x003676ff, 0x7fffffff    ; 0d76c: v_cndmask_b32_e64 v60, 0x7fffffff, v59, s13
    dd 0x7e7a02fa, 0xff01613c    ; 0d778: v_mov_b32_dpp v61, v60 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d780: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d784: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01623c    ; 0d788: v_mov_b32_dpp v61, v60 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d790: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d794: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01643c    ; 0d798: v_mov_b32_dpp v61, v60 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d7a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22787b3c    ; 0d7a4: v_min_i32_e32 v60, v60, v61
    dd 0x7e7a02fa, 0xff01683c    ; 0d7a8: v_mov_b32_dpp v61, v60 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0d7b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22787b3c    ; 0d7b4: v_min_i32_e32 v60, v60, v61
    dd 0xbf880f9f    ; 0d7b8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3d003c36    ; 0d7bc: ds_bpermute_b32 v61, v54, v60
    dd 0xbfc60000    ; 0d7c4: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0d7c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22787b3c    ; 0d7cc: v_min_i32_e32 v60, v60, v61
    dd 0xbf8704a1    ; 0d7d0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a000e, 0x0202793b    ; 0d7d4: v_cmp_eq_u32_e64 s14, v59, v60
    dd 0x8b0d0e0d    ; 0d7dc: s_and_b32 s13, s13, s14
    dd 0xd501003c, 0x00350280    ; 0d7e0: v_cndmask_b32_e64 v60, 0, 1, s13
    dd 0xbf8704b1    ; 0d7e8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d000d, 0x02027880    ; 0d7ec: v_cmp_ne_u32_e64 s13, 0, v60
    dd 0xbf06800d    ; 0d7f4: s_cmp_eq_u32 s13, 0
    dd 0xbe8d080d    ; 0d7f8: s_ctz_i32_b32 s13, s13
    dd 0x98450d0f    ; 0d7fc: s_cselect_b32 s69, s15, s13
    dd 0xbfa0ec36    ; 0d800: s_branch 60470
    dd 0xbf870091    ; 0d804: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501003b, 0x005e74ff, 0x7fffffff    ; 0d808: v_cndmask_b32_e64 v59, 0x7fffffff, v58, s23
    dd 0x7e7802fa, 0xff01613b    ; 0d814: v_mov_b32_dpp v60, v59 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d81c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d820: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01623b    ; 0d824: v_mov_b32_dpp v60, v59 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d82c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d830: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01643b    ; 0d834: v_mov_b32_dpp v60, v59 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d83c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2276793b    ; 0d840: v_min_i32_e32 v59, v59, v60
    dd 0x7e7802fa, 0xff01683b    ; 0d844: v_mov_b32_dpp v60, v59 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0d84c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x2276793b    ; 0d850: v_min_i32_e32 v59, v59, v60
    dd 0xbf880f9f    ; 0d854: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c003b36    ; 0d858: ds_bpermute_b32 v60, v54, v59
    dd 0xbfc60000    ; 0d860: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0d864: s_wait_alu depctr_vm_vsrc(0)
    dd 0x2276793b    ; 0d868: v_min_i32_e32 v59, v59, v60
    dd 0xbf8704a1    ; 0d86c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c94773a    ; 0d870: v_cmp_eq_u32_e32 vcc_lo, v58, v59
    dd 0x8b026a17    ; 0d874: s_and_b32 s2, s23, vcc_lo
    dd 0xd501003b, 0x00090280    ; 0d878: v_cndmask_b32_e64 v59, 0, 1, s2
    dd 0xbf8704b1    ; 0d880: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c9a7680    ; 0d884: v_cmp_ne_u32_e32 vcc_lo, 0, v59
    dd 0xbf06806a    ; 0d888: s_cmp_eq_u32 vcc_lo, 0
    dd 0xbe82086a    ; 0d88c: s_ctz_i32_b32 s2, vcc_lo
    dd 0x9809020a    ; 0d890: s_cselect_b32 s9, s10, s2
    dd 0xbfa0ec7a    ; 0d894: s_branch 60538
    dd 0xbf870091    ; 0d898: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010029, 0x000e50ff, 0x7fffffff    ; 0d89c: v_cndmask_b32_e64 v41, 0x7fffffff, v40, s3
    dd 0x7e5402fa, 0xff016129    ; 0d8a8: v_mov_b32_dpp v42, v41 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d8b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22525529    ; 0d8b4: v_min_i32_e32 v41, v41, v42
    dd 0x7e5402fa, 0xff016229    ; 0d8b8: v_mov_b32_dpp v42, v41 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d8c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22525529    ; 0d8c4: v_min_i32_e32 v41, v41, v42
    dd 0x7e5402fa, 0xff016429    ; 0d8c8: v_mov_b32_dpp v42, v41 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d8d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22525529    ; 0d8d4: v_min_i32_e32 v41, v41, v42
    dd 0x7e5402fa, 0xff016829    ; 0d8d8: v_mov_b32_dpp v42, v41 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0d8e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x22525529    ; 0d8e4: v_min_i32_e32 v41, v41, v42
    dd 0xbf880f9f    ; 0d8e8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x2a002936    ; 0d8ec: ds_bpermute_b32 v42, v54, v41
    dd 0xbfc60000    ; 0d8f4: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0d8f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x22525529    ; 0d8fc: v_min_i32_e32 v41, v41, v42
    dd 0xbf8704a1    ; 0d900: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a0004, 0x02025328    ; 0d904: v_cmp_eq_u32_e64 s4, v40, v41
    dd 0x8b030403    ; 0d90c: s_and_b32 s3, s3, s4
    dd 0xd5010029, 0x000d0280    ; 0d910: v_cndmask_b32_e64 v41, 0, 1, s3
    dd 0xbf8704b1    ; 0d918: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0003, 0x02025280    ; 0d91c: v_cmp_ne_u32_e64 s3, 0, v41
    dd 0xbf068003    ; 0d924: s_cmp_eq_u32 s3, 0
    dd 0xbe830803    ; 0d928: s_ctz_i32_b32 s3, s3
    dd 0x98460305    ; 0d92c: s_cselect_b32 s70, s5, s3
    dd 0xbfa0ed88    ; 0d930: s_branch 60808
    dd 0xbf870091    ; 0d934: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000f, 0x005e1cff, 0x7fffffff    ; 0d938: v_cndmask_b32_e64 v15, 0x7fffffff, v14, s23
    dd 0x7e2002fa, 0xff01610f    ; 0d944: v_mov_b32_dpp v16, v15 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d94c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x221e210f    ; 0d950: v_min_i32_e32 v15, v15, v16
    dd 0x7e2002fa, 0xff01620f    ; 0d954: v_mov_b32_dpp v16, v15 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d95c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x221e210f    ; 0d960: v_min_i32_e32 v15, v15, v16
    dd 0x7e2002fa, 0xff01640f    ; 0d964: v_mov_b32_dpp v16, v15 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0d96c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x221e210f    ; 0d970: v_min_i32_e32 v15, v15, v16
    dd 0x7e2002fa, 0xff01680f    ; 0d974: v_mov_b32_dpp v16, v15 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870001    ; 0d97c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x221e210f    ; 0d980: v_min_i32_e32 v15, v15, v16
    dd 0xbf880f9f    ; 0d984: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x10000f36    ; 0d988: ds_bpermute_b32 v16, v54, v15
    dd 0xbfc60000    ; 0d990: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 0d994: s_wait_alu depctr_vm_vsrc(0)
    dd 0x221e210f    ; 0d998: v_min_i32_e32 v15, v15, v16
    dd 0xbf8704a1    ; 0d99c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a0007, 0x02021f0e    ; 0d9a0: v_cmp_eq_u32_e64 s7, v14, v15
    dd 0x8b070717    ; 0d9a8: s_and_b32 s7, s23, s7
    dd 0xd501000f, 0x001d0280    ; 0d9ac: v_cndmask_b32_e64 v15, 0, 1, s7
    dd 0xbf8704b1    ; 0d9b4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0007, 0x02021e80    ; 0d9b8: v_cmp_ne_u32_e64 s7, 0, v15
    dd 0xbf068007    ; 0d9c0: s_cmp_eq_u32 s7, 0
    dd 0xbe870807    ; 0d9c4: s_ctz_i32_b32 s7, s7
    dd 0x98140716    ; 0d9c8: s_cselect_b32 s20, s22, s7
    dd 0xbfa0edc9    ; 0d9cc: s_branch 60873
    dd 0xbf880f9f    ; 0d9d0: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05080000, 0x00000006    ; 0d9d4: global_store_b32 v[6:7], v10, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0d9e0: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 0d9e4: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0d9f0: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0d9f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x32060483    ; 0d9f8: v_lshrrev_b32_e32 v3, 3, v2
    dd 0xd5180002, 0x02010302    ; 0d9fc: v_lshlrev_b32_e64 v2, v2, 1
    dd 0xbf870092    ; 0da04: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36060684    ; 0da08: v_and_b32_e32 v3, 4, v3
    dd 0xd60b0003, 0x040d190a    ; 0da0c: v_mad_u32_u24 v3, v10, 12, v3
    dd 0xbf880f9f    ; 0da14: s_wait_alu depctr_va_vdst(0)
    dd 0xd8286200, 0x00000203    ; 0da18: ds_or_b32 v3, v2 offset:25088
    dd 0x8c7e067e    ; 0da20: s_or_b32 exec_lo, exec_lo, s6
    dd 0x8b020102    ; 0da24: s_and_b32 s2, s2, s1
    dd 0xbe810080    ; 0da28: s_mov_b32 s1, 0
    dd 0xbe862002    ; 0da2c: s_and_saveexec_b32 s6, s2
    dd 0xbf870009    ; 0da30: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d02067e    ; 0da34: s_xor_b32 s2, exec_lo, s6
    dd 0xbfa5004e    ; 0da38: s_cbranch_execz 78
    dd 0xbf88ff83    ; 0da3c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd60b0002, 0x04050734    ; 0da40: v_mad_u32_u24 v2, v52, 3, v1
    dd 0x7e060280    ; 0da48: v_mov_b32_e32 v3, 0
    dd 0xa006800c    ; 0da4c: s_add_f32 s6, s12, 0
    dd 0x8b01217e    ; 0da50: s_and_b32 s1, exec_lo, s33
    dd 0xbf870112    ; 0da54: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x30140482    ; 0da58: v_lshlrev_b32_e32 v10, 2, v2
    dd 0x50080404    ; 0da5c: v_add_nc_u64_e32 v[4:5], s[4:5], v[2:3]
    dd 0xa0041006    ; 0da60: s_add_f32 s4, s6, s16
    dd 0xbf881f9f    ; 0da64: s_wait_alu depctr_va_vdst(1)
    dd 0xd8347400, 0x0000080a    ; 0da68: ds_store_b32 v10, v8 offset:29696
    dd 0xa0030304    ; 0da70: s_add_f32 s3, s4, s3
    dd 0x3e080882    ; 0da74: v_lshlrev_b64_e32 v[4:5], 2, v[4:5]
    dd 0xbf87009a    ; 0da78: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa003ff03, 0x1e3ce508    ; 0da7c: s_add_f32 s3, s3, 0x1e3ce508
    dd 0x500c0836    ; 0da84: v_add_nc_u64_e32 v[6:7], s[54:55], v[4:5]
    dd 0x50080838    ; 0da88: v_add_nc_u64_e32 v[4:5], s[56:57], v[4:5]
    dd 0xbf870129    ; 0da8c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c03, 0x04240603    ; 0da90: v_div_scale_f32 v3, null, s3, s3, v9
    dd 0xd6fc6a0b, 0x04240709    ; 0da98: v_div_scale_f32 v11, vcc_lo, v9, s3, v9
    dd 0x7e1a5503    ; 0daa0: v_rcp_f32_e32 v13, v3
    dd 0x7e000000    ; 0daa4: v_nop
    dd 0xbf870095    ; 0daa8: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000e, 0x23ca1b03    ; 0daac: v_fma_f32 v14, -v3, v13, 1.0
    dd 0x561a1b0e    ; 0dab4: v_fmac_f32_e32 v13, v14, v13
    dd 0xbf870091    ; 0dab8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x101c1b0b    ; 0dabc: v_mul_f32_e32 v14, v11, v13
    dd 0xd613000f, 0x242e1d03    ; 0dac0: v_fma_f32 v15, -v3, v14, v11
    dd 0xbf870091    ; 0dac8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x561c1b0f    ; 0dacc: v_fmac_f32_e32 v14, v15, v13
    dd 0xd6130003, 0x242e1d03    ; 0dad0: v_fma_f32 v3, -v3, v14, v11
    dd 0xbf870091    ; 0dad8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370003, 0x043a1b03    ; 0dadc: v_div_fmas_f32 v3, v3, v13, v14
    dd 0xd6270003, 0x04240703    ; 0dae4: v_div_fixup_f32 v3, v3, s3, v9
    dd 0xbf870001    ; 0daec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x10060647    ; 0daf0: v_mul_f32_e32 v3, s71, v3
    dd 0xbeea0001    ; 0daf4: s_mov_b32 vcc_lo, s1
    dd 0xbfa30015    ; 0daf8: s_cbranch_vccz 21
    dd 0xbe81007e    ; 0dafc: s_mov_b32 s1, exec_lo
    dd 0xbf880f9f    ; 0db00: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04000000, 0x00000006    ; 0db04: global_store_b32 v[6:7], v8, off
    dd 0xee06807c, 0x01800000, 0x00000004    ; 0db10: global_store_b32 v[4:5], v3, off
    dd 0xbfc50000    ; 0db1c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0db20: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380814ff, 0x00011c00    ; 0db24: v_or_b32_e32 v4, 0x11c00, v10
    dd 0x4a0a14ff, 0x00011d80    ; 0db2c: v_add_nc_u32_e32 v5, 0x11d80, v10
    dd 0xbf881f9f    ; 0db34: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000804    ; 0db38: ds_store_b32 v4, v8
    dd 0xbf880f9f    ; 0db40: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000305    ; 0db44: ds_store_b32 v5, v3
    dd 0xbfa00009    ; 0db4c: s_branch 9
    dd 0xbe81007e    ; 0db50: s_mov_b32 s1, exec_lo
    dd 0xbf880f9f    ; 0db54: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04080000, 0x00000006    ; 0db58: global_store_b32 v[6:7], v8, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0db64: s_wait_xcnt 0x0
    dd 0xee06807c, 0x01880000, 0x00000004    ; 0db68: global_store_b32 v[4:5], v3, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0db74: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 0db78: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 0db7c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b187e01    ; 0db80: s_and_b32 s24, s1, exec_lo
    dd 0x8c7e0a7e    ; 0db84: s_or_b32 exec_lo, exec_lo, s10
    dd 0xbfa0e3f6    ; 0db88: s_branch 58358
    dd 0xbf870091    ; 0db8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010019, 0x001630ff, 0x7fffffff    ; 0db90: v_cndmask_b32_e64 v25, 0x7fffffff, v24, s5
    dd 0x7e3402fa, 0xff016119    ; 0db9c: v_mov_b32_dpp v26, v25 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0dba4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0dba8: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016219    ; 0dbac: v_mov_b32_dpp v26, v25 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0dbb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0dbb8: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016419    ; 0dbbc: v_mov_b32_dpp v26, v25 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0dbc4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0dbc8: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016819    ; 0dbcc: v_mov_b32_dpp v26, v25 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0dbd4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0dbd8: v_min_i32_e32 v25, v25, v26
    dd 0xbf880f9f    ; 0dbdc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1a00190d    ; 0dbe0: ds_bpermute_b32 v26, v13, v25
    dd 0xbfc60000    ; 0dbe8: s_wait_dscnt 0x0
    dd 0x22323519    ; 0dbec: v_min_i32_e32 v25, v25, v26
    dd 0xd44a0006, 0x02023318    ; 0dbf0: v_cmp_eq_u32_e64 s6, v24, v25
    dd 0x8b050605    ; 0dbf8: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0dbfc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010019, 0x00150280    ; 0dc00: v_cndmask_b32_e64 v25, 0, 1, s5
    dd 0xbf8704b1    ; 0dc08: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02023280    ; 0dc0c: v_cmp_ne_u32_e64 s5, 0, v25
    dd 0xbf068005    ; 0dc14: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 0dc18: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0dc1c: s_cselect_b32 s6, s7, s5
    dd 0xbfa0f944    ; 0dc20: s_branch 63812
    dd 0xbf870091    ; 0dc24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x00162cff, 0x7fffffff    ; 0dc28: v_cndmask_b32_e64 v23, 0x7fffffff, v22, s5
    dd 0x7e3002fa, 0xff016117    ; 0dc34: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0dc3c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0dc40: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016217    ; 0dc44: v_mov_b32_dpp v24, v23 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0dc4c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0dc50: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016417    ; 0dc54: v_mov_b32_dpp v24, v23 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0dc5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0dc60: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016817    ; 0dc64: v_mov_b32_dpp v24, v23 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0dc6c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0dc70: v_min_i32_e32 v23, v23, v24
    dd 0xbf880f9f    ; 0dc74: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1800170d    ; 0dc78: ds_bpermute_b32 v24, v13, v23
    dd 0xbfc60000    ; 0dc80: s_wait_dscnt 0x0
    dd 0x222e3117    ; 0dc84: v_min_i32_e32 v23, v23, v24
    dd 0xd44a0006, 0x02022f16    ; 0dc88: v_cmp_eq_u32_e64 s6, v22, v23
    dd 0x8b050605    ; 0dc90: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0dc94: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010017, 0x00150280    ; 0dc98: v_cndmask_b32_e64 v23, 0, 1, s5
    dd 0xbf8704b1    ; 0dca0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02022e80    ; 0dca4: v_cmp_ne_u32_e64 s5, 0, v23
    dd 0xbf068005    ; 0dcac: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 0dcb0: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0dcb4: s_cselect_b32 s6, s7, s5
    dd 0xbfa0f962    ; 0dcb8: s_branch 63842
    dd 0xbf870091    ; 0dcbc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010019, 0x001630ff, 0x7fffffff    ; 0dcc0: v_cndmask_b32_e64 v25, 0x7fffffff, v24, s5
    dd 0x7e3402fa, 0xff016119    ; 0dccc: v_mov_b32_dpp v26, v25 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0dcd4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0dcd8: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016219    ; 0dcdc: v_mov_b32_dpp v26, v25 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0dce4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0dce8: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016419    ; 0dcec: v_mov_b32_dpp v26, v25 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0dcf4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0dcf8: v_min_i32_e32 v25, v25, v26
    dd 0x7e3402fa, 0xff016819    ; 0dcfc: v_mov_b32_dpp v26, v25 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0dd04: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x22323519    ; 0dd08: v_min_i32_e32 v25, v25, v26
    dd 0xbf880f9f    ; 0dd0c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1a00190d    ; 0dd10: ds_bpermute_b32 v26, v13, v25
    dd 0xbfc60000    ; 0dd18: s_wait_dscnt 0x0
    dd 0x22323519    ; 0dd1c: v_min_i32_e32 v25, v25, v26
    dd 0xd44a0006, 0x02023318    ; 0dd20: v_cmp_eq_u32_e64 s6, v24, v25
    dd 0x8b050605    ; 0dd28: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0dd2c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010019, 0x00150280    ; 0dd30: v_cndmask_b32_e64 v25, 0, 1, s5
    dd 0xbf8704b1    ; 0dd38: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02023280    ; 0dd3c: v_cmp_ne_u32_e64 s5, 0, v25
    dd 0xbf068005    ; 0dd44: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 0dd48: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0dd4c: s_cselect_b32 s6, s7, s5
    dd 0xbfa0f9ac    ; 0dd50: s_branch 63916
    dd 0xbf870091    ; 0dd54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010017, 0x00162cff, 0x7fffffff    ; 0dd58: v_cndmask_b32_e64 v23, 0x7fffffff, v22, s5
    dd 0x7e3002fa, 0xff016117    ; 0dd64: v_mov_b32_dpp v24, v23 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0dd6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0dd70: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016217    ; 0dd74: v_mov_b32_dpp v24, v23 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0dd7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0dd80: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016417    ; 0dd84: v_mov_b32_dpp v24, v23 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0dd8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0dd90: v_min_i32_e32 v23, v23, v24
    dd 0x7e3002fa, 0xff016817    ; 0dd94: v_mov_b32_dpp v24, v23 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0dd9c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x222e3117    ; 0dda0: v_min_i32_e32 v23, v23, v24
    dd 0xbf880f9f    ; 0dda4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1800170d    ; 0dda8: ds_bpermute_b32 v24, v13, v23
    dd 0xbfc60000    ; 0ddb0: s_wait_dscnt 0x0
    dd 0x222e3117    ; 0ddb4: v_min_i32_e32 v23, v23, v24
    dd 0xd44a0006, 0x02022f16    ; 0ddb8: v_cmp_eq_u32_e64 s6, v22, v23
    dd 0x8b050605    ; 0ddc0: s_and_b32 s5, s5, s6
    dd 0xbf88ff83    ; 0ddc4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010017, 0x00150280    ; 0ddc8: v_cndmask_b32_e64 v23, 0, 1, s5
    dd 0xbf8704b1    ; 0ddd0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0005, 0x02022e80    ; 0ddd4: v_cmp_ne_u32_e64 s5, 0, v23
    dd 0xbf068005    ; 0dddc: s_cmp_eq_u32 s5, 0
    dd 0xbe850805    ; 0dde0: s_ctz_i32_b32 s5, s5
    dd 0x98060507    ; 0dde4: s_cselect_b32 s6, s7, s5
    dd 0xbfa0f9c9    ; 0dde8: s_branch 63945
    dd 0xbf870091    ; 0ddec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000b, 0x001214ff, 0x7fffffff    ; 0ddf0: v_cndmask_b32_e64 v11, 0x7fffffff, v10, s4
    dd 0x7e2602fa, 0xff01610b    ; 0ddfc: v_mov_b32_dpp v19, v11 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0de04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 0de08: v_min_i32_e32 v11, v11, v19
    dd 0x7e2602fa, 0xff01620b    ; 0de0c: v_mov_b32_dpp v19, v11 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0de14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 0de18: v_min_i32_e32 v11, v11, v19
    dd 0x7e2602fa, 0xff01640b    ; 0de1c: v_mov_b32_dpp v19, v11 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0de24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 0de28: v_min_i32_e32 v11, v11, v19
    dd 0x7e2602fa, 0xff01680b    ; 0de2c: v_mov_b32_dpp v19, v11 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0de34: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x2216270b    ; 0de38: v_min_i32_e32 v11, v11, v19
    dd 0xbf880f9f    ; 0de3c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x13000b0d    ; 0de40: ds_bpermute_b32 v19, v13, v11
    dd 0xbfc60000    ; 0de48: s_wait_dscnt 0x0
    dd 0x2216270b    ; 0de4c: v_min_i32_e32 v11, v11, v19
    dd 0xd44a0006, 0x0202170a    ; 0de50: v_cmp_eq_u32_e64 s6, v10, v11
    dd 0x8b040604    ; 0de58: s_and_b32 s4, s4, s6
    dd 0xbf88ff83    ; 0de5c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501000b, 0x00110280    ; 0de60: v_cndmask_b32_e64 v11, 0, 1, s4
    dd 0xbf8704b1    ; 0de68: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0004, 0x02021680    ; 0de6c: v_cmp_ne_u32_e64 s4, 0, v11
    dd 0xbf068004    ; 0de74: s_cmp_eq_u32 s4, 0
    dd 0xbe840804    ; 0de78: s_ctz_i32_b32 s4, s4
    dd 0x98080407    ; 0de7c: s_cselect_b32 s8, s7, s4
    dd 0xbfa0fa12    ; 0de80: s_branch 64018
    dd 0xbf870091    ; 0de84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010007, 0x001e0cff, 0x7fffffff    ; 0de88: v_cndmask_b32_e64 v7, 0x7fffffff, v6, s7
    dd 0x7e1002fa, 0xff016107    ; 0de94: v_mov_b32_dpp v8, v7 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0de9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 0dea0: v_min_i32_e32 v7, v7, v8
    dd 0x7e1002fa, 0xff016207    ; 0dea4: v_mov_b32_dpp v8, v7 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0deac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 0deb0: v_min_i32_e32 v7, v7, v8
    dd 0x7e1002fa, 0xff016407    ; 0deb4: v_mov_b32_dpp v8, v7 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 0debc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 0dec0: v_min_i32_e32 v7, v7, v8
    dd 0x7e1002fa, 0xff016807    ; 0dec4: v_mov_b32_dpp v8, v7 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf8700d1    ; 0decc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x220e1107    ; 0ded0: v_min_i32_e32 v7, v7, v8
    dd 0xbf880f9f    ; 0ded4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0800070d    ; 0ded8: ds_bpermute_b32 v8, v13, v7
    dd 0xbfc60000    ; 0dee0: s_wait_dscnt 0x0
    dd 0x220e1107    ; 0dee4: v_min_i32_e32 v7, v7, v8
    dd 0xd44a0002, 0x02020f06    ; 0dee8: v_cmp_eq_u32_e64 s2, v6, v7
    dd 0x8b020207    ; 0def0: s_and_b32 s2, s7, s2
    dd 0xbf88ff83    ; 0def4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010007, 0x00090280    ; 0def8: v_cndmask_b32_e64 v7, 0, 1, s2
    dd 0xbf8704b1    ; 0df00: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0002, 0x02020e80    ; 0df04: v_cmp_ne_u32_e64 s2, 0, v7
    dd 0xbf068002    ; 0df0c: s_cmp_eq_u32 s2, 0
    dd 0xbe820802    ; 0df10: s_ctz_i32_b32 s2, s2
    dd 0x98150205    ; 0df14: s_cselect_b32 s21, s5, s2
    dd 0xbfa0fa15    ; 0df18: s_branch 64021
